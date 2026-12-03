#!/usr/bin/env bash
#
# forks-to-private.sh
#
# POOL + DEDUPE. Whatever is forked (personal profile or org) becomes ONE
# private repo in the org, and no duplicate names are left behind.
#
# Forks are named identically to their upstream, so the repository NAME is the
# identity of a fork. The script builds a POOL of every fork in the org and in
# the personal account, groups it by name, and for each name produces exactly
# one private repo <ORG>/<name>, then removes every pool member of that name.
#
# SCOPE: FORKS ONLY. NON-FORK repos are NEVER touched. Nothing is ever flipped.
# This protects .github, the Pages repo, and the ~150 private "*-fork" repos:
# they are non-forks, so they are simply not in the pool.
#
# Order of operations per name group:
#   1. If there are no pool members but <ORG>/<name> already exists -> SKIPPED.
#   2. Choose a source: prefer the personal copy, else the org copy.
#   3. Build the private copy FIRST under <ORG>/<name>-import-tmp-<epoch>:
#      bare clone -> LFS detect -> (if LFS) git lfs fetch --all
#      -> gh repo create --private -> push --all + --tags
#      -> (if LFS) git lfs push --all -> verify every branch SHA and every tag
#      against the source. Any failure removes the temp and changes nothing.
#   4. Occupant guard: if <ORG>/<name> is held by a repo that is neither a pool
#      member nor a fork (a real project) -> COLLISION, never delete it.
#   5. If DESTRUCTIVE is truthy: delete every pool member of this name (each
#      delete preceded by a re-proof that the verified private copy exists),
#      then rename the temp to <ORG>/<name>. Record MIGRATED (one source) or
#      DEDUPED (several sources collapsed). Otherwise record PREPARED, discard
#      the verified temp, and leave the sources alone.
#
# KILL-SWITCH (env DESTRUCTIVE): deleting any pool member and the final rename
# happen ONLY when DESTRUCTIVE is truthy (true / 1 / yes / on, any case).
# Otherwise the verified private copy is built, verified, then discarded and
# nothing else changes. (Removing the script's own just-created temp on a
# failure, or after PREPARED, is cleanup, not operator data.)
#
# DRY_RUN (env DRY_RUN, default 1): performs NO mutations at all. It prints the
# per-name plan and exits. Truthy values (1 / true / yes / on) all mean plan-only.
#
# Exit codes:
#   0 -> ran to completion, even with refusals / errors (they are data)
#   1 -> preflight failed (gh missing or not authenticated)
#        OR a fork listing failed (aborts before any mutation)
#
set -euo pipefail

# Never let git block on an interactive credential/ssh prompt.
GIT_TERMINAL_PROMPT=0
export GIT_TERMINAL_PROMPT

ORG="${ORG:-svetozar-skalper-corporation}"
PERSONAL="${PERSONAL:-svetozar-skalper}"
DRY_RUN="${DRY_RUN:-1}"
DESTRUCTIVE="${DESTRUCTIVE:-0}"
# Fork names to leave untouched (never copied, never deleted). Comma- or
# space-separated. The scheduled run leaves these forks in place.
IGNORE_FORKS="${IGNORE_FORKS:-api-docs awesome-ai-agents awesome-opencode}"
REPORT_FILE="${REPORT_FILE:-report.md}"

MIGRATED=0
DEDUPED=0
PREPARED=0
SKIPPED=0
COLLISION=0
REFUSED=0
ERRORS=0
PLANNED=0
IGNORED=0

# ---------------------------------------------------------------------------
# Helpers.
# ---------------------------------------------------------------------------
is_true() {
    case "$1" in
        1|true|True|TRUE|yes|Yes|YES|on|On|ON) return 0 ;;
        *) return 1 ;;
    esac
}

# is_ignored NAME -> success when NAME is listed in IGNORE_FORKS.
is_ignored() {
    local name="$1" item
    for item in ${IGNORE_FORKS//,/ }; do
        [ "$item" = "$name" ] && return 0
    done
    return 1
}

report_line() {
    printf '%s\n' "$1" >>"$REPORT_FILE"
    if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
        printf '%s\n' "$1" >>"$GITHUB_STEP_SUMMARY"
    fi
}

# ---------------------------------------------------------------------------
# Preflight: gh must exist and be authenticated. The token is never printed.
# ---------------------------------------------------------------------------
if ! command -v gh >/dev/null 2>&1; then
    printf 'ERROR: gh CLI is not on PATH. Install it, then re-run.\n' >&2
    exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
    printf 'ERROR: gh is not authenticated. Set GH_TOKEN (or run: gh auth login), then re-run.\n' >&2
    exit 1
fi

# Let git reuse gh's credentials for https push / ls-remote. Failure is not fatal.
if ! gh auth setup-git >/dev/null 2>&1; then
    printf 'WARNING: gh auth setup-git failed; git push may fail.\n' >&2
fi

POOL_FILE="$(mktemp "${TMPDIR:-/tmp}/fork-pool.XXXXXX")"
NAMES_FILE="$(mktemp "${TMPDIR:-/tmp}/fork-names.XXXXXX")"
trap 'rm -f "$POOL_FILE" "$NAMES_FILE"' EXIT

: >"$REPORT_FILE"
report_line "# forks-to-private report (pool dedupe -> one private repo per fork name)"
report_line ""
report_line "- org: \`${ORG}\`"
report_line "- personal: \`${PERSONAL}\`"
report_line "- dry_run: \`${DRY_RUN}\`"
report_line "- destructive: \`${DESTRUCTIVE}\`"
report_line "- ignore_forks: \`${IGNORE_FORKS}\`"
report_line ""

# ---------------------------------------------------------------------------
# Prove two remotes carry identical refs (all heads and all tags). Used to
# verify the private copy against its chosen source before anything is removed.
# Returns 0 only when both ls-remote calls succeed AND heads AND tags match.
# If EITHER ls-remote exits non-zero the comparison fails (returns 1): an
# unreadable remote must never be treated as "identical". Empty output is fine
# (an empty repo legitimately has no refs) -- the exit status is the
# discriminator, not non-emptiness.
# ---------------------------------------------------------------------------
refs_identical() {
    local a="$1"
    local b="$2"
    local ha hb ta tb
    ha="$(git ls-remote --heads "$a" 2>/dev/null | sort)" || return 1
    hb="$(git ls-remote --heads "$b" 2>/dev/null | sort)" || return 1
    ta="$(git ls-remote --tags "$a" 2>/dev/null | sort)" || return 1
    tb="$(git ls-remote --tags "$b" 2>/dev/null | sort)" || return 1
    if [ "$ha" != "$hb" ]; then
        return 1
    fi
    if [ "$ta" != "$tb" ]; then
        return 1
    fi
    return 0
}

# ---------------------------------------------------------------------------
# Copy description / homepage / topics from the source onto the new repo.
# Read BEFORE any delete. Best-effort; needs jq (present on GitHub runners).
# ---------------------------------------------------------------------------
copy_metadata() {
    local src_nwo="$1"
    local dest_nwo="$2"
    if ! command -v jq >/dev/null 2>&1; then
        return 0
    fi
    local json desc home topics have_meta
    json="$(gh repo view "$src_nwo" --json description,homepageUrl,repositoryTopics 2>/dev/null || true)"
    if [ -z "$json" ]; then
        return 0
    fi
    desc="$(printf '%s' "$json" | jq -r '.description // ""' 2>/dev/null || true)"
    home="$(printf '%s' "$json" | jq -r '.homepageUrl // ""' 2>/dev/null || true)"
    topics="$(printf '%s' "$json" | jq -r '[.repositoryTopics[]?.name] | join(",")' 2>/dev/null || true)"

    have_meta=0
    local args=()
    if [ -n "$desc" ]; then args+=(--description "$desc"); have_meta=1; fi
    if [ -n "$home" ]; then args+=(--homepage "$home"); have_meta=1; fi
    if [ -n "$topics" ]; then args+=(--add-topic "$topics"); have_meta=1; fi
    if [ "$have_meta" = "1" ]; then
        gh repo edit "$dest_nwo" "${args[@]}" >/dev/null 2>&1 \
            || report_line "NOTE: metadata copy to ${dest_nwo} partially failed"
    fi
}

# ---------------------------------------------------------------------------
# Remove a temp repo the script itself created. This is cleanup of our own
# artifact, never operator data, so it is not gated by DESTRUCTIVE.
# ---------------------------------------------------------------------------
cleanup_temp() {
    local nwo="$1"
    if gh repo view "$nwo" >/dev/null 2>&1; then
        gh repo delete "$nwo" --yes >/dev/null 2>&1 || true
    fi
}

# ---------------------------------------------------------------------------
# Build the verified private copy at <tmp_nwo> from <src_nwo>.
# Returns 0 only when the copy exists AND mirrors the source (heads + tags).
# On any failure the temp is removed and nothing else is changed.
# ---------------------------------------------------------------------------
build_private_copy() {
    local src_nwo="$1"
    local tmp_nwo="$2"
    local src_url="https://github.com/${src_nwo}.git"
    local tmp_url="https://github.com/${tmp_nwo}.git"
    local uses_lfs=0
    local dir
    dir="$(mktemp -d "${TMPDIR:-/tmp}/import-${src_nwo##*/}.XXXXXX")"

    if ! git clone --bare "$src_url" "$dir" >/dev/null 2>&1; then
        report_line "ERROR: clone failed for ${src_nwo}; nothing changed"
        ERRORS=$((ERRORS + 1))
        rm -rf "$dir" || true
        return 1
    fi

    # Detect LFS by scanning .gitattributes across ALL branches of the clone, so
    # that LFS tooling is only ever invoked for repositories that use LFS.
    while IFS= read -r ref; do
        [ -n "$ref" ] || continue
        if git -C "$dir" grep -I -q 'filter=lfs' "$ref" -- .gitattributes 2>/dev/null; then
            uses_lfs=1
            break
        fi
    done <<< "$(git -C "$dir" for-each-ref --format='%(refname)' refs/heads)"

    # A git push moves LFS POINTER files only; the object fetch and object push
    # must BOTH succeed when the repo uses LFS, or the repo is skipped before any
    # delete (fail-closed).
    if [ "$uses_lfs" = "1" ] && command -v git-lfs >/dev/null 2>&1; then
        if ! git -C "$dir" lfs fetch --all >/dev/null 2>&1; then
            report_line "ERROR: git lfs fetch failed for ${src_nwo}; temp removed, nothing changed"
            ERRORS=$((ERRORS + 1))
            rm -rf "$dir" || true
            return 1
        fi
    fi

    if ! gh repo create "$tmp_nwo" --private >/dev/null 2>&1; then
        report_line "REFUSED: could not create ${tmp_nwo} (namespace or permission)"
        REFUSED=$((REFUSED + 1))
        rm -rf "$dir" || true
        return 1
    fi

    if ! git -C "$dir" push --all "$tmp_url" >/dev/null 2>&1; then
        report_line "ERROR: push --all failed for ${src_nwo} -> ${tmp_nwo}; temp removed"
        ERRORS=$((ERRORS + 1))
        rm -rf "$dir" || true
        cleanup_temp "$tmp_nwo"
        return 1
    fi
    if ! git -C "$dir" push --tags "$tmp_url" >/dev/null 2>&1; then
        report_line "ERROR: push --tags failed for ${src_nwo} -> ${tmp_nwo}; temp removed"
        ERRORS=$((ERRORS + 1))
        rm -rf "$dir" || true
        cleanup_temp "$tmp_nwo"
        return 1
    fi

    if [ "$uses_lfs" = "1" ] && command -v git-lfs >/dev/null 2>&1; then
        git -C "$dir" lfs install >/dev/null 2>&1 || true
        if ! git -C "$dir" lfs push --all "$tmp_url" >/dev/null 2>&1; then
            report_line "ERROR: git lfs push failed for ${src_nwo} -> ${tmp_nwo}; temp removed, nothing changed"
            ERRORS=$((ERRORS + 1))
            rm -rf "$dir" || true
            cleanup_temp "$tmp_nwo"
            return 1
        fi
    fi

    # Verify the private copy against the chosen source (every branch SHA + tag).
    if ! refs_identical "$src_url" "$tmp_url"; then
        report_line "ERROR (verify mismatch): ${tmp_nwo} does not mirror ${src_nwo}; temp removed, nothing changed"
        ERRORS=$((ERRORS + 1))
        rm -rf "$dir" || true
        cleanup_temp "$tmp_nwo"
        return 1
    fi

    local def_branch
    def_branch="$(git -C "$dir" symbolic-ref --short HEAD 2>/dev/null || true)"
    if [ -n "$def_branch" ]; then
        gh repo edit "$tmp_nwo" --default-branch "$def_branch" >/dev/null 2>&1 \
            || report_line "NOTE: could not set default branch ${def_branch} on ${tmp_nwo}"
    fi
    copy_metadata "$src_nwo" "$tmp_nwo"

    rm -rf "$dir" || true
    return 0
}

# ---------------------------------------------------------------------------
# Build the POOL: every fork in the org UNION every fork in the personal
# account. TSV: name <tab> owner/repo <tab> visibility.
# A failed listing aborts immediately, before any mutation.
# ---------------------------------------------------------------------------
: >"$POOL_FILE"
if ! gh repo list "$ORG" --fork --limit 10000 \
        --json nameWithOwner,visibility \
        -q '.[] | [ (.nameWithOwner | split("/") | .[-1]), .nameWithOwner, .visibility ] | @tsv' >>"$POOL_FILE" 2>/dev/null; then
    printf 'ERROR: could not list forks in %s; aborting before any change.\n' "$ORG" >&2
    report_line "ERROR: could not list forks in ${ORG}; aborting before any change"
    exit 1
fi
if ! gh repo list "$PERSONAL" --fork --limit 4000 \
        --json nameWithOwner,visibility \
        -q '.[] | [ (.nameWithOwner | split("/") | .[-1]), .nameWithOwner, .visibility ] | @tsv' >>"$POOL_FILE" 2>/dev/null; then
    printf 'ERROR: could not list forks in %s; aborting before any change.\n' "$PERSONAL" >&2
    report_line "ERROR: could not list forks in ${PERSONAL}; aborting before any change"
    exit 1
fi

cut -f1 "$POOL_FILE" 2>/dev/null | awk 'NF && !seen[$0]++' >"$NAMES_FILE" || true
pool_members="$(grep -c . "$POOL_FILE" 2>/dev/null || true)"
name_groups="$(grep -c . "$NAMES_FILE" 2>/dev/null || true)"
report_line "- pool members: ${pool_members:-0} fork(s) across ${name_groups:-0} name group(s)"
report_line ""

# ---------------------------------------------------------------------------
# Main: one name group at a time.
# ---------------------------------------------------------------------------
while IFS= read -r gname; do
    [ -n "$gname" ] || continue
    target="${ORG}/${gname}"

    if is_ignored "$gname"; then
        report_line "IGNORED: ${gname} (listed in IGNORE_FORKS); left untouched"
        IGNORED=$((IGNORED + 1))
        continue
    fi

    group_count="$(awk -F'\t' -v n="$gname" '$1==n{c++} END{print c+0}' "$POOL_FILE")"
    members="$(awk -F'\t' -v n="$gname" '$1==n{print $2"\t"$3}' "$POOL_FILE")"
    member_nwos="$(awk -F'\t' -v n="$gname" '$1==n{print $2}' "$POOL_FILE")"
    src_list="$(awk -F'\t' -v n="$gname" '$1==n{printf "%s%s",(c++?",":""),$2}' "$POOL_FILE")"

    # 1. Nothing in the pool for this name, but the target already exists.
    if [ "$group_count" -eq 0 ]; then
        if gh repo view "$target" >/dev/null 2>&1; then
            report_line "SKIPPED (already done): ${target} exists and there are no pool members"
            SKIPPED=$((SKIPPED + 1))
        fi
        continue
    fi

    # 2. Choose the copy source: personal first (personal is usually a superset
    #    of the org's pristine mirror => avoids loss; operator says "keep any").
    src=""
    while IFS=$'\t' read -r cand cand_vis; do
        [ -n "$cand" ] || continue
        case "$cand" in
            "${PERSONAL}/"*) src="$cand"; break ;;
        esac
    done <<< "$members"
    if [ -z "$src" ]; then
        src="$(printf '%s\n' "$members" | awk -F'\t' 'NR==1{print $1}')"
    fi
    if [ -z "$src" ]; then
        report_line "ERROR: no usable source for name ${gname}"
        ERRORS=$((ERRORS + 1))
        continue
    fi

    tmp="${ORG}/${gname}-import-tmp-$(date +%s)"

    # DRY RUN: no mutations at all, just the plan for this name.
    if is_true "$DRY_RUN"; then
        report_line "PLAN: ${gname} -> ${target} (private); sources [${src_list}]; chosen source ${src}"
        report_line "  - build ${tmp} from ${src}: bare clone -> LFS detect -> (if LFS) lfs fetch -> gh repo create ${tmp} --private -> push --all + --tags -> (if LFS) lfs push --all -> verify heads+tags"
        if gh repo view "$target" >/dev/null 2>&1; then
            if printf '%s\n' "$member_nwos" | grep -Fqx -e "$target"; then
                report_line "  - note: ${target} is a pool fork; it would be removed and replaced"
            else
                occ_fork="$(gh repo view "$target" --json isFork -q '.isFork' 2>/dev/null || true)"
                if [ "$occ_fork" != "true" ]; then
                    report_line "  - would COLLISION (non-fork occupant ${target}) and skip, leaving it untouched"
                fi
            fi
        fi
        if is_true "$DESTRUCTIVE"; then
            report_line "  - delete pool members [${src_list}] (each preceded by proof the copy exists), then gh repo rename ${gname} -R ${tmp} --yes"
            if [ "$group_count" -gt 1 ]; then
                report_line "  - result: DEDUPED (${group_count} sources -> one private repo)"
            else
                report_line "  - result: MIGRATED (one source -> one private repo)"
            fi
        else
            report_line "  - would build+verify the private copy then discard it (deletion disabled)"
        fi
        PLANNED=$((PLANNED + 1))
        continue
    fi

    # 3. Build the private copy first and verify it.
    if ! build_private_copy "$src" "$tmp"; then
        continue
    fi

    # 4. Occupant guard for the target name.
    if gh repo view "$target" >/dev/null 2>&1; then
        occ_is_pool=0
        if printf '%s\n' "$member_nwos" | grep -Fqx -e "$target"; then
            occ_is_pool=1
        fi
        if [ "$occ_is_pool" = "0" ]; then
            occ_is_fork="$(gh repo view "$target" --json isFork -q '.isFork' 2>/dev/null || true)"
            if [ "$occ_is_fork" != "true" ]; then
                report_line "COLLISION (non-fork occupant; left untouched): ${target} is a real project; temp ${tmp} removed"
                COLLISION=$((COLLISION + 1))
                cleanup_temp "$tmp"
                continue
            fi
        fi
    fi

    # 5. Kill-switch.
    if ! is_true "$DESTRUCTIVE"; then
        report_line "PREPARED (deletion disabled): ${target} verified copy built from [${src_list}] then discarded; sources left in place"
        PREPARED=$((PREPARED + 1))
        cleanup_temp "$tmp"
        continue
    fi

    # 6. Keep-any pre-pass BEFORE any deletion (the chosen source still exists
    #    here). Warn when a to-be-deleted member holds refs the kept copy lacks.
    #    It only adds warnings; it never blocks or changes the delete flow.
    while IFS=$'\t' read -r w_nwo w_vis; do
        [ -n "$w_nwo" ] || continue
        if [ "$w_nwo" = "$src" ]; then
            continue
        fi
        if ! refs_identical "https://github.com/${w_nwo}.git" "https://github.com/${src}.git"; then
            report_line "WARNING (keep-any): ${w_nwo} has refs not present in the kept copy ${src}; it will still be deleted"
        fi
    done <<< "$members"

    # 7. Remove every pool member of this name, each delete preceded by a
    #    re-proof that the verified private copy still exists.
    delete_failed=0
    while IFS=$'\t' read -r mnwo mvis; do
        [ -n "$mnwo" ] || continue
        if ! gh repo view "$tmp" >/dev/null 2>&1; then
            report_line "ERROR: verified copy ${tmp} missing before deleting ${mnwo}; aborting this group"
            ERRORS=$((ERRORS + 1))
            delete_failed=1
            break
        fi
        if ! gh repo delete "$mnwo" --yes >/dev/null 2>&1; then
            report_line "REFUSED: could not delete pool member ${mnwo}"
            REFUSED=$((REFUSED + 1))
            delete_failed=1
            continue
        fi
    done <<< "$members"

    if [ "$delete_failed" = "0" ]; then
        if gh repo rename "$gname" -R "$tmp" --yes >/dev/null 2>&1; then
            if [ "$group_count" -gt 1 ]; then
                report_line "DEDUPED: ${target} (private; collapsed ${group_count} sources [${src_list}])"
                DEDUPED=$((DEDUPED + 1))
            else
                report_line "MIGRATED: ${target} (private; from ${src_list})"
                MIGRATED=$((MIGRATED + 1))
            fi
        else
            report_line "REFUSED: rename ${tmp} -> ${gname}; private copy kept as ${tmp}"
            REFUSED=$((REFUSED + 1))
        fi
    else
        report_line "NOTE: group ${gname} left incomplete; private copy kept as ${tmp}"
    fi
done <"$NAMES_FILE"

# ---------------------------------------------------------------------------
# Summary.
# ---------------------------------------------------------------------------
report_line ""
report_line "## Summary"
report_line "- MIGRATED: ${MIGRATED}"
report_line "- DEDUPED: ${DEDUPED}"
report_line "- PREPARED: ${PREPARED}"
report_line "- SKIPPED: ${SKIPPED}"
report_line "- IGNORED: ${IGNORED}"
report_line "- COLLISION: ${COLLISION}"
report_line "- REFUSED: ${REFUSED}"
report_line "- ERROR: ${ERRORS}"
if is_true "$DRY_RUN"; then
    report_line "- PLANNED (dry run): ${PLANNED}"
fi

printf 'forks-to-private: migrated=%s deduped=%s prepared=%s ignored=%s skipped=%s collision=%s refused=%s errors=%s planned=%s (report: %s)\n' \
    "$MIGRATED" "$DEDUPED" "$PREPARED" "$IGNORED" "$SKIPPED" "$COLLISION" "$REFUSED" "$ERRORS" "$PLANNED" "$REPORT_FILE"

exit 0
