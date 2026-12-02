# Detach public forks to private (pool dedupe)

An automation package for the `svetozar-skalper-corporation` organization. It
runs daily in the cloud on a GitHub Actions `ubuntu-latest` runner and enforces
one rule:

> **Whatever is forked (personal profile or org) becomes ONE private repo in the
> org, with no duplicate names left behind.**

> **This job is DESTRUCTIVE.** When the kill-switch is enabled it deletes the
> fork copies it has deduplicated. Deletion is gated by the kill-switch and by
> verify-before-delete safety rails. Read this document before enabling it.

## The pool + dedupe model

Forks are named identically to their upstream, so the repository **name** is the
identity of a fork. The script builds a **pool**:

- every **fork** in the org (`gh repo list "<org>" --fork`), **union**
- every **fork** in the personal account (`gh repo list "<personal>" --fork`).

If either listing fails, the script aborts immediately, before any mutation.

It groups the pool by **name**. For each name it produces exactly **one private
repo `<org>/<name>`** and then removes every pool member of that name:

1. **No pool members, target exists** → `SKIPPED (already done)`.
2. **Choose a source** → the **personal** copy if present, else the org copy
   (personal is usually a superset of the org's pristine mirror, which avoids
   loss; the operator's rule is "keep any").
3. **Build the private copy first**, under the temporary name
   `<org>/<name>-import-tmp-<epoch>`: bare clone → LFS detect → (if LFS)
   `git lfs fetch --all` → `gh repo create --private` → `push --all` +
   `push --tags` → (if LFS) `git lfs push --all` → **verify every branch SHA and
   every tag against the source** with `git ls-remote`. Any failure records
   `ERROR`, removes the temp, and changes nothing else.
4. **Occupant guard** for `<org>/<name>`: if it is held by a repo that is
   neither a pool member nor a fork (a real project), it is never deleted →
   `COLLISION (non-fork occupant; left untouched)`, temp removed.
5. With `DESTRUCTIVE` truthy: delete **every** pool member of this name (each
   delete preceded by a re-proof that the verified private copy exists), then
   `gh repo rename "<name>" -R "<org>/<temp>" --yes`. Result: **`MIGRATED`** (one
   source) or **`DEDUPED`** (several sources collapsed). With the kill-switch
   off: **`PREPARED (deletion disabled)`** — the verified temp is **discarded**
   and the sources are left in place.

Before any deletion the script runs a **keep-any pre-pass**: for every member
that is not the chosen source, it compares that member's refs against the kept
copy and emits
`WARNING (keep-any): <nwo> has refs not present in the kept copy <src>; it will still be deleted`
when they differ. It only warns; it never blocks the flow.

## Scope: forks only, non-forks never touched

Only **forks** are in the pool. **Non-fork repos are NEVER touched, and nothing
is ever flipped.** This protects `svetozar-skalper-corporation/.github`, the
Pages repo, and the ~150 private `*-fork` repos: they are not forks, so they are
not in the pool and are never modified or deleted.

## What is copied

- A **bare clone** of the source. **All branches** (`refs/heads/*`) and **all
  tags** (`refs/tags/*`) are pushed to the new repo. **Other custom refs**
  (for example `refs/notes/*`) are **NOT copied**.
- **Description**, **homepage URL**, and **topics** are copied onto the new repo.

## Git LFS

LFS is detected from `.gitattributes` across all branches. When the repository
uses LFS, **both** the LFS object fetch and the LFS object push must succeed, or
that repository is skipped **before any delete** — so LFS content is never lost.
When the repository does not use LFS, LFS tooling is not invoked at all.

## The `ALLOW_DESTRUCTIVE` kill-switch

- **`DESTRUCTIVE`** must be truthy (`true` / `1` / `yes` / `on`) before any pool
  member is deleted or any rename is performed. With it off, the script still
  builds and verifies the private copy, then records `PREPARED`, discards the
  temp copy, and leaves everything else alone.
- **Scheduled runs:** the daily run performs the real run (`DRY_RUN=0`,
  `DESTRUCTIVE=1`) **only** when the repo/org variable `ALLOW_DESTRUCTIVE` is
  literally `true`. Otherwise the scheduled run is plan-only (`DRY_RUN=1`, no
  mutations). An unattended schedule with the variable unset can never delete
  anything.
- **Manual runs** follow their `dry_run` (default `true`) and `destructive`
  (default `false`) inputs exactly.
- `DRY_RUN` (default `1`) performs **no mutations at all** — it prints the
  per-name plan and exits. Truthy values (`1` / `true` / `yes` / `on`) all mean
  plan-only.

## What is PERMANENTLY LOST

A git copy carries only git data. The following do **not** survive and are gone
once the originals are deleted:

- Issues and their comments.
- Pull requests and review history, including merged change history/discussion.
- GitHub Releases (they are downgraded to plain tags).
- Wiki.
- Stars and watchers.
- Branch protection rules and rulesets.
- Actions secrets and variables.
- Webhooks.
- Collaborators and team access.

## Expected result for the current org

With the kill-switch enabled, the current pool collapses to:

- `api-docs` → **`MIGRATED`** (one private repo `<org>/api-docs`).
- `opencode` → **`MIGRATED`** (one private repo `<org>/opencode`).
- `awesome-opencode` → **`MIGRATED`** (one private repo `<org>/awesome-opencode`).
- `awesome-cli-apps` → **`MIGRATED`** (one private repo `<org>/awesome-cli-apps`).
- `awesome-ai-agents` → **`DEDUPED`**: the personal copy is kept and the org's
  pristine fork is removed, leaving exactly one private repo
  `<org>/awesome-ai-agents`.

## Credential requirement

The workflow authenticates with the secret `ORG_ADMIN_TOKEN`, which must be:

- a **CLASSIC personal access token** with scopes **`repo` + `delete_repo`**
  (required because the job spans the personal account **and** the org), or
- a **GitHub App installation token** with **Administration: write** (including
  delete) on **both** the org and the personal account.

No other scopes are needed. Store it as a repository secret on
`svetozar-skalper-corporation/.github` (consumed as `secrets.ORG_ADMIN_TOKEN`),
and never in a file, prompt, log, or commit message. The workflow's own
`GITHUB_TOKEN` is limited to `contents: read` (checkout only) and is not
persisted, so it cannot override `ORG_ADMIN_TOKEN` for git-over-https pushes.

## How to run

**Manual dry run (default, safe):** Actions → **"Detach public forks to private
(copy then delete)"** → **Run workflow**, leave `dry_run = true`. It prints the
per-name plan and changes nothing.

**Manual real run (destructive):** same, with `dry_run = false` and
`destructive = true`.

**Unattended schedule:** plan-only unless the variable `ALLOW_DESTRUCTIVE` is set
to `true`.

The job has a **60-minute timeout**; a timeout can `SIGKILL` the run mid-way and
leave a group half-done. That is safe — the verified temp copy persists — but for
large batches prefer a manual run you can watch.

## The zero-loss alternative

Changing a fork's visibility directly, with no copying and no deletion, is
sometimes refused by GitHub for forks. The zero-loss way to get there is to ask
**GitHub Support** to **detach** the fork from its upstream; once detached it can
be flipped to private **in place**, preserving every issue, PR, release, wiki,
star, and setting. This job exists for when that route is not available and the
metadata loss above is acceptable.

## Files and where they land

These files are committed to the org repository
`svetozar-skalper-corporation/.github` at exactly these paths:

| File | Path inside `svetozar-skalper-corporation/.github` |
| --- | --- |
| Shell script | `scripts/forks-to-private.sh` |
| Workflow | `.github/workflows/forks-to-private.yml` |
| This document | `scripts/forks-to-private.md` |

## Reading the report

The run writes `report.md`, appends it to the GitHub Actions **job summary**, and
uploads it as the **`forks-to-private-report`** artifact. A final step also emits
`::notice::` / `::warning::` annotations with the outcome counts. Per-name
outcomes:

- `MIGRATED` — one source became the single private `<org>/<name>`.
- `DEDUPED` — several sources collapsed into the single private `<org>/<name>`.
- `PREPARED` — verified private copy built then discarded; deletion disabled by
  the kill-switch, sources left in place.
- `SKIPPED` — already done (target exists, no pool members).
- `COLLISION` — the name is held by a non-fork project; left untouched.
- `REFUSED` — GitHub rejected an operation; the error text follows.
- `ERROR` — clone / push / verify / LFS fetch / LFS push failure; nothing else
  changed.

## Exit codes

- `0` — ran to completion, even with refusals / errors (they are data).
- `1` — preflight failed (gh missing or not authenticated), **or** a fork
  listing failed (which aborts before any mutation).
