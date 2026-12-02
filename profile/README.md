<div align="center">
  <a href="https://svetozar-skalper-corporation.io"><img src="media/island/hero-island.svg" alt="Svetozar Skalper Corporation: a cyber-mafia crew on a neon island at night, a holographic diamond rising over the ocean, with the Svetozar Skalper Corporation wordmark" width="100%" /></a>

**No guest list, no names, one door. The line moves fast if you bring a hard problem.**

*The club sits on an island that isn't on any chart. You arrive by sea, you leave before dawn.*

<a href="https://svetozar-skalper-corporation.io"><img src="media/street/enter.svg" alt="Enter the club at svetozar-skalper-corporation.io" width="340" /></a>

![street: Svetozar](https://img.shields.io/badge/street-Svetozar-3DF2FF)
![island: off the map](https://img.shields.io/badge/island-off%20the%20map-8040FF)
![doors: open late](https://img.shields.io/badge/doors-open%20late-8040FF)
![ID: not checked](https://img.shields.io/badge/ID-not%20checked-FF4FC0)
![perfect: 404](https://img.shields.io/badge/perfect-404%20not%20found-FFB347)
![status: always learning](https://img.shields.io/badge/status-always%20learning-9AA3B5)

<a href="#queue">The queue</a> •
<a href="#scan">The scan</a> •
<a href="#bar">The bar</a> •
<a href="#alley">The alley</a> •
<a href="#door-policy">Door policy</a> •
<a href="#team">The team</a> •
<a href="#back-door">The back door</a>

</div>

> [!NOTE]
> **Svetozar Skalper Corporation is fictional. The work is not.**

<div align="center">
  <img src="media/svetozar-skalper-corporation.gif" alt="Street cam footage: an anonymous handshake, four kinds of regulars, trading signals mined into a blockchain, data becoming models, apps and cloud, a red-team path closed by a shield, the build-ship-break-fix loop and an honest learning curve, ending on the diamond" width="100%" />

  <sub>📹 Street cam, last night. Every frame is drawn by an <a href="https://github.com/anomalyco/opentui">OpenTUI</a> program and stitched into a GIF with Swift.</sub>
</div>

<a id="queue"></a>

## <img src="media/street/h-queue.svg" alt="🕶️ The queue" height="56" />

Stand in line outside long enough and you hear who's going in.

> 🧙 **Wizard, third in line:** "The bouncer's certificate expires Thursday. I'll tell him after."
>
> 🤓 **Nerd, reading the fire code:** "Capacity is 180. Counting the bots by the bar, we're at 212."
>
> 🍷 **Life lover, already dancing:** "Nobody said we can't deploy from the dancefloor."
>
> 🫠 **Dumb ass, at the front:** "Why is there a rope? …No, really. Why is there a rope?"

The last one is how we found the bug in the rope. Every regular answers to the same name on the street, so the work gets judged before the person does. Behind it is one crew that builds in blockchain, trading, apps, data, AI, cloud and infrastructure, then turns around and attacks what it built.

<a id="scan"></a>

## <img src="media/street/h-scan.svg" alt="📡 The scan" height="56" />

We pointed a scanner at our own street. Every open port is something we do for real.

```console
$ nmap -sV svetozar.street
Nmap scan report for svetozar.street (10.13.37.1)
Host is up (0.0042s latency). Also seen in three other cities.

PORT      STATE     SERVICE        VERSION
22/tcp    open      ssh            anonymous handshake, keys stay in the pocket
443/tcp   open      https          apps: terminal, web, mobile, desktop
4096/tcp  open      opencode-venice-central   agent squads, MCP tools, evals, human approval gates
5432/tcp  open      postgresql     data: ETL, feature stores, forecasts, plots without spin
6443/tcp  open      kube-apiserver cloud: clusters, functions, regions that fail over
8200/tcp  open      vault          infra and security: Terraform/OpenTofu, Vault/OpenBao, hardening
8333/tcp  open      bitcoin        blockchain: nodes we run, contracts we audit, wallets, chain forensics
8888/tcp  open      jupyter        quant engineering, math and hard sciences
9878/tcp  open      fix            algo trading: tape reading, smart routing, position sizing
11434/tcp open      ollama         LLMs, local and uncensored, no leash
31337/tcp open      elite          red teaming, pentesting, CTFs, reverse engineering
1/tcp     filtered  perfection     never seen it open
Service Info: Langs: Rust, Python, PowerShell; Backers: Microsoft, Linux Foundation, GitHub, open source

1 service unrecognized: whatever we pick up next.
Nmap done: 1 IP address (1 host up) scanned in 0.42 seconds
```

The squads on port 4096 run on [**opencode-venice-central**](https://github.com/svetozar-skalper-corporation/opencode-venice-central) — our open-source agent setup for OpenCode, where routing, permissions and gates are code, and an agent that gets blocked stops and tells you instead of quietly working around the denial.

> [!CAUTION]
> **We only scan our own street.** Anyone else's street needs the owner's signature on paper first. Every attack we run, from a pentest to a full red-team campaign, has a signed scope behind it.

<img src="media/island/beach-club.svg" alt="A neon beach at dusk: palms leaning over turquoise water, a striped umbrella, a surfboard and a holographic diamond sun" width="100%" />

<a id="bar"></a>

## <img src="media/street/h-bar.svg" alt="🍸 The bar" height="56" />

Order by what you walked in with. Every drink is tested on us before it's poured for you.

| | Cocktail | You pour in | You walk out with |
|:---:|---|---|---|
| 🍸 | **Napkin Negroni** | an idea on a napkin | a shipped, hardened app: terminal, web, mobile or desktop |
| 🥃 | **Sharpe Spritz** | a trading thesis | a strategy that is backtested, risk-limited and wired to execution |
| ⛓️ | **Merkle Mule** | a chain, a token or a protocol | nodes, contracts, wallets and analytics, attacked before mainnet |
| 🧪 | **Pipeline Punch** | a pile of data | clean pipelines, models that generalize, dashboards that don't lie |
| 🤖 | **Prompt Injection** *(shot)* | an LLM idea | agents and tools with guardrails, approval gates and evaluations |
| ☁️ | **Cloud Nine Collins** | a cloud setup that scares you | infrastructure as code you can read, rebuild and sleep through |
| 🩸 | **Red Team Mary** | a network you trust | a report on why you shouldn't, and exactly how to fix it |

<div align="center">
  <img src="media/liquidite-parrot.png" alt="The house parrot: a faceted crystal parrot in a gold chain raises one feather and shouts LI-QUI-DI-TÉ at a terminal where bitcoin candles rally" width="460" />

  <sub>The parrot works the bar. Whatever you order, it only ever shouts one word back.</sub>
</div>

<details open>
<summary><b>🌙 After hours</b> (already open, nobody's checking)</summary>

<br />

- 🎛️ **145 BPM until sunrise.** Psytrance is the house sound, and the bassline reviews the code.
- 🍄 **Networks grow underground.** We back psychedelics for growing new neural pathways. 🍄🕸️🧠🌈
- 🎲 **Odds are just math.** We bet the way we trade: sized, logged and provably fair.
- ☔ **Tonight's forecast:** heavy bitcoin showers after midnight. When it pours, throw one more. ₿
- 💃 **Gorgeous company, full dancefloor, no last call.** Ask the parrot.

| <a href="https://svetozar-skalper-corporation.io/#casino">🎰 Casino</a> | <a href="https://svetozar-skalper-corporation.io/#dancefloor">🪩 Dancefloor</a> | <a href="https://svetozar-skalper-corporation.io/#garden">🌱 Garden</a> | <a href="https://svetozar-skalper-corporation.io/#vault">💎 Vault</a> |
|:---:|:---:|:---:|:---:|
| <a href="https://svetozar-skalper-corporation.io/#casino"><img src="media/island/afterhours/casino.svg" width="150" alt="The casino" /></a> | <a href="https://svetozar-skalper-corporation.io/#dancefloor"><img src="media/island/afterhours/dancefloor.svg" width="150" alt="The dancefloor" /></a> | <a href="https://svetozar-skalper-corporation.io/#garden"><img src="media/island/afterhours/garden.svg" width="150" alt="The garden" /></a> | <a href="https://svetozar-skalper-corporation.io/#vault"><img src="media/island/afterhours/vault.svg" width="150" alt="The vault" /></a> |

The rest of the house is inside, floor by floor: [the casino](https://svetozar-skalper-corporation.io/#casino), [the dancefloor](https://svetozar-skalper-corporation.io/#dancefloor), [the garden](https://svetozar-skalper-corporation.io/#garden), [the vault](https://svetozar-skalper-corporation.io/#vault) and [after hours](https://svetozar-skalper-corporation.io/#afterhours).

</details>

<a id="alley"></a>

## <img src="media/street/h-alley.svg" alt="🌱 The alley" height="56" />

Every club loses things in the alley out back. We keep a lost and found, so we only lose each thing once.

| | Lost | Found |
|:---:|---|---|
| 🧠 | the urge to look smart in meetings | the dumb question, asked out loud, early |
| 🌙 | a weekend to one missing character | a linter that runs before we do |
| 🐛 | a bug's element of surprise | the test that pins it down for good |
| 🗝️ | a secret in a commit (someone else's, we swear) | secret scanning on every push we make |
| 🕶️ | our ego, in a 3 a.m. code review | a better design and a second reviewer |
| 🧭 | certainty that we know the stack | release notes, read before every upgrade |

Nobody gets blamed in the alley. When something breaks, we change the process, write down what happened and go back inside.

<a id="door-policy"></a>

## <img src="media/street/h-door-policy.svg" alt="📜 Door policy" height="56" />

The bouncer doesn't check a list. It runs this config.

```nginx
server {
    listen      443 ssl;
    server_name svetozar.street;

    # names stay on the street; the work signs for us
    proxy_hide_header X-Real-Name;
    add_header X-Signed-By "Svetozar Skalper" always;

    # every question gets in, the dumb ones first
    location /questions { allow all; }

    # targets are ours, or yours in writing
    location /targets { auth_request /written-permission; }

    # we leave nothing behind but good code
    access_log off;

    # when it breaks, we fix it and ship it again
    error_page 500 502 503 504 = /fix-it-and-ship;

    # serious about the work, never about ourselves
    limit_req zone=ego burst=0;

    # the backlog keeps; the night doesn't
    location /backlog { expires 30d; }

    location / { return 301 https://svetozar-skalper-corporation.io; }
}
```

<a id="team"></a>

## <img src="media/street/h-team.svg" alt="🎭 The Skalper Team" height="56" />

The roster stays anonymous. These two are the exception — the founding crew, and the club's worst-kept secret.

| <img src="media/team/asim-gajic.webp" width="230" alt="Asim Gajić, the founding crew's grinning big-nosed character" /> | <img src="media/team/asame-gucevic.webp" width="230" alt="Asame Gučević, the founding crew's fanged wizard character" /> |
|:---:|:---:|
| **Asim Gajić** · Nº 001 · *The Grin* | **Asame Gučević** · Nº 002 · *The Wizard* |
| *last seen grinning* · 🍄 💊 🍸 🎉 ✨ 🎧 💃 | *last seen scheming* · 🍄 💊 🍸 🎊 ✨ 🔮 🕺 |
| **Superpower:** makes the impossible look scheduled | **Superpower:** debugs by vibe, fixes by proof |
| **Weakness:** can't leave a working thing alone | **Weakness:** rewrites the whole thing at 3am |

Everyone else stays a rumour. The work carries the signature; these two are the reason there's a club at all.

<img src="media/island/palm-divider.svg" alt="A palm-frond divider around the Svetozar diamond" width="100%" />

<a id="back-door"></a>

## <img src="media/street/h-back-door.svg" alt="💎 The back door" height="56" />

<div align="center">
  <img src="media/island/diamond-crest.svg" alt="Svetozar Skalper diamond crest" width="240" />

  <a href="https://svetozarskalper.io"><img src="media/svetozar_skalper.png" alt="Svetozar Skalper Corporation" width="380" /></a>

  **Svetozar Skalper Corporation is a Sci-Fi VIP member.**

  Knock twice. Bring a problem worth solving or a system worth breaking. Leave your name outside.

  📡 <a href="mailto:svetozar@svetozar-skalper-corporation.io"><b>svetozar@svetozar-skalper-corporation.io</b></a> &nbsp;•&nbsp; 🌐 <a href="https://svetozar-skalper-corporation.io"><b>svetozar-skalper-corporation.io</b></a>

  <sub>By the time you read this, we've already moved. Catch us if you can.</sub>
</div>

<img src="media/island/island-skyline.svg" alt="The Svetozar Skalper island seen from the sea: a neon skyline, palms and a holographic diamond over dark water" width="100%" />
