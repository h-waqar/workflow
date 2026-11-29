# T3 Code Provider-Agnostic AI Workflow

A **portable, single-source-of-truth workflow repository** for designing in **Figma first** (`https://mcp.figma.com/mcp`), building high-craft web applications (Next.js / Astro, Tailwind CSS v4, shadcn/ui, Motion), integrating **GitHub, Sentry, and Jira**, and running **freelance sales / cold-outreach ops**—designed to work identically across **Antigravity**, **Claude Code**, **Codex**, and **OpenCode** inside **[T3 Code](https://github.com/pingdotgg/t3code)**.

Inspired by Theo Browne's (`t3.gg`) parallel worktree + `SKILL.md` (`t3dotgg/tstack`) workflow, generalized so **you can hand this GitHub URL to any AI agent on a fresh machine and recreate the entire setup in minutes**.

---

## Quickstart: Recreate on Any Machine

### Option A — Hand This Repo to an AI Agent
Paste this prompt into **Antigravity, Claude Code, Codex, or OpenCode** (inside T3 Code or any terminal):

```text
Clone https://github.com/h-waqar/workflow into ~/Projects/workflow, read BOOTSTRAP.md, and follow it step-by-step
to install my global workflow across all installed providers, verify with ./scripts/doctor.sh, and report
anything that needs my login or API token.
```

### Option B — Run Manually
```bash
git clone https://github.com/h-waqar/workflow ~/Projects/workflow
cd ~/Projects/workflow
./scripts/install.sh --full                 # One-shot: skills + community UI skills + Figma MCP + sentry-cli + acli across all installed providers
./scripts/setup-localdev.sh                 # Optional (Linux): auto ~/Projects/*.local LAN domains + on-demand auto-wake (Caddy + Avahi)
./scripts/doctor.sh                         # Verify symlinks, Figma MCP, T3 Code config, CLIs, and localdev
```

---

## How the Whole Workflow Works (Diagrams)

### 1. End-to-End Engineering Loop (Theo / T3 Code Style)
Every ticket or bug runs in its own **isolated Git worktree** so parallel agents never collide. Skills enforce planning, frontend design taste, verification, code review, and clean PRs.

```mermaid
flowchart LR
  Trigger["Trigger: Jira Ticket / Sentry Error / Feature"] --> Worktree["New T3 Code Thread (Git Worktree)"]
  Worktree --> Context["Context Skill (jira-workflow / sentry-triage)"]
  Context --> Plan["Lock Scope (/plan or /grill-me)"]
  Plan --> DesignCheck{"UI / Website Design?"}
  DesignCheck -- Yes --> Figma["figma-design-first: Design & Verify in Figma MCP"]
  Figma --> Approve{"User Approved Figma?"}
  Approve -- Revise --> Figma
  Approve -- Approved --> Build["Implement + frontend-design-taste"]
  DesignCheck -- No --> Build
  Build --> Verify["Checks (typecheck, lint, test) + /browser Visual QA"]
  Verify --> Council["Review (code-review-council / Review Guides)"]
  Council --> PR["ship-ticket: Push + Open GitHub PR + CI Check"]
  PR --> Merge{"full-stop (Human Merge) or full-send"}
```

### 2. Provider-Agnostic Global Architecture
You maintain **one folder** (`~/Projects/workflow`). `./scripts/install.sh` **auto-detects installed providers** (cleanly skipping uninstalled ones unless `--all-providers` is passed) and symlinks all 9 workflow skills, any installed community skills from `~/.agents/skills/` (`shadcn`, `impeccable`, `migrate-radix-to-base`), and global rules without touching unrelated or OS-bundled skills (e.g., Omarchy skills).

```mermaid
flowchart TD
  Repo["~/Projects/workflow (Single Source of Truth)"]
  Comm["~/.agents/skills (Community: shadcn, impeccable)"]
  Repo --> Skills["skills/*/SKILL.md (9 Workflow Skills)"]
  Repo --> Rules["rules/GLOBAL_RULES.md"]
  Repo --> Templates["templates/ (t3.json, AGENTS.md, freelance-ops)"]
  Repo --> MCP["mcp/ (Figma + Optional Sentry/Jira/GitHub MCPs)"]

  Skills --> AG["Antigravity (~/.gemini/config/skills -> T3 Profile)"]
  Skills --> CC["Claude Code (~/.claude/skills)"]
  Skills --> CX["Codex (~/.codex/skills)"]
  Skills --> OC["OpenCode (~/.config/opencode/skills)"]

  Comm --> AG
  Comm --> CC
  Comm --> CX
  Comm --> OC

  Rules --> AGR["~/.gemini/config/GEMINI.md + T3 Profile GEMINI.md"]
  Rules --> CCR["~/.claude/CLAUDE.md"]
  Rules --> CXR["~/.codex/AGENTS.md"]
  Rules --> OCR["~/.config/opencode/AGENTS.md"]
```

### 3. Freelance Sales & Cold-Outreach Pipeline
Run a **separate private workspace** (e.g., `~/Projects/freelance-ops`, bootstrapped from `templates/freelance-ops/`) so real lead emails, phone numbers, and client notes never enter this public repo.

```mermaid
flowchart LR
  Leads["Target Companies / URLs"] --> Research["prospect-research (Find 1 Concrete UX/Speed Signal)"]
  Research --> Score{"ICP Fit High?"}
  Score -- No --> Skip["Skip / Archive"]
  Score -- Yes --> Outreach["cold-outreach (<100w Email + 2 Follow-ups + Call Card)"]
  Outreach --> CRM["Update Private crm/leads.csv & pipeline.md"]
  CRM --> Call["Discovery Booked -> call-prep (1-Page Brief)"]
  Call --> Proposal["Post-Call Notes -> Follow-up Email + Proposal"]
  CRM --> Remind["/schedule Daily Follow-Up Check"]
```

### 4. OS Reinstall / New Machine Export & Restore
Public workflow logic lives in this GitHub repo; personal settings, T3 Code preferences, workflows, and private sales data move safely via **GPG-encrypted archive** and/or a **separate private Git repo**.

```mermaid
flowchart LR
  OldOS["Current Machine"] --> PublicRepo["Public Repo: workflow (Skills, Rules, Scripts, Templates)"]
  OldOS --> Export["./scripts/export-data.sh -> backup.tar.gz.gpg"]
  OldOS --> PrivateGit["./scripts/sync-private-data.sh push (Private Data Repo)"]

  PublicRepo --> NewOS["Fresh OS / New Machine"]
  Export --> Restore["./scripts/restore-data.sh backup.tar.gz.gpg"]
  PrivateGit --> Pull["./scripts/sync-private-data.sh pull"]
  Restore --> NewOS
  Pull --> NewOS
  NewOS --> Install["./scripts/install.sh && ./scripts/doctor.sh"]
```

---

## Reference Tables

### 1. Skills Catalog (`skills/`)

| Skill | Trigger / When to Use | What It Does | External Tools Used |
| :--- | :--- | :--- | :--- |
| **`ship-ticket`** | *"Ship ticket"*, *"full stop"*, *"full send"* | End-to-end delivery loop: fetch context $\rightarrow$ plan $\rightarrow$ build $\rightarrow$ verify $\rightarrow$ self-review $\rightarrow$ open GitHub PR (stops before merge by default). | `gh`, `git`, Jira/Sentry skills |
| **`code-review-council`** | *"Council"*, *"review this PR"*, *"audit diff"* | 4-lens pre-merge review (Correctness, Security, Architecture, Frontend Taste) with severity ratings and 1–10 score. | `git diff` (+ optional T3 multi-model delegates) |
| **`figma-design-first`** | Any new website, client demo, or UI redesign | Enforces **Plan → Figma AI / Figma MCP → Verify & Approve → Code**. Blocks UI coding until Figma frame & tokens are approved. | Official Figma MCP (`https://mcp.figma.com/mcp`) |
| **`frontend-design-taste`** | Any Next.js / Astro / UI / landing page / dashboard build | Anti-slop art direction, typography scale, Tailwind v4 tokens, `shadcn/ui` reuse, restrained `motion/react`, and desktop/mobile QA checklist. | Figma tokens, `shadcn` CLI, T3 `/browser` preview |
| **`sentry-triage`** | Given a Sentry issue URL/ID or production error | Pulls stack trace/breadcrumbs, maps `inApp` frames, writes failing test, applies root-cause fix, links PR to Sentry. | `sentry-cli` / Sentry REST API / optional Sentry MCP |
| **`jira-workflow`** | Given a Jira key (e.g., `WEB-123`) | Reads ticket & acceptance criteria, enforces `feat/WEB-123-...` branch naming, links PRs, and optionally updates status. | `acli` / Jira REST API / optional Jira MCP |
| **`prospect-research`** | Qualifying leads or auditing prospect sites | Audits live sites for 1–2 concrete conversion/UX/speed signals and outputs a qualified lead brief. | Web search / T3 Preview browser |
| **`cold-outreach`** | Drafting cold emails, DMs, or cold calls | Writes <100-word signal-hook emails, 2 follow-ups, and a structured cold-call card (opener, bridge question, objection pivots). | Private `offers/case-studies.md` |
| **`call-prep`** | Before or right after a sales/discovery call | Generates a 1-page pre-call sheet (questions, pricing anchors, objections) and turns post-call notes into a proposal & pipeline update. | Private `crm/pipeline.md` |

### 2. Provider Global Path Matrix (Synced by `scripts/install.sh`)

| Provider | Global Skills Directory | Global Rules File | Optional MCP Config Path |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/config/skills/` *(symlinked by T3 Code)* | `~/.gemini/config/GEMINI.md` | `~/.t3/userdata/providers/antigravity/<hash>/config/mcp_config.json` *(T3)* or `~/.gemini/config/mcp_config.json` |
| **Claude Code** | `~/.claude/skills/` | `~/.claude/CLAUDE.md` | `~/.claude.json` (`claude mcp add ...`) |
| **Codex** | `~/.codex/skills/` | `~/.codex/AGENTS.md` | `~/.codex/config.toml` |
| **OpenCode** | `~/.config/opencode/skills/` | `~/.config/opencode/AGENTS.md` | `~/.config/opencode/opencode.json` |

### 3. External Tools Strategy (Figma MCP-First + Hybrid CLI/MCP)

| Tool | Primary (Default) | Optional Alternative | Why This Split Wins |
| :--- | :--- | :--- | :--- |
| **Figma** | Official Remote Figma MCP (`https://mcp.figma.com/mcp`, browser OAuth) | Figma link + exported tokens/screenshots | Powers design-first planning, token extraction, and frame verification before coding. |
| **GitHub** | `gh` CLI + T3 Code's native PR & CI checks | `@modelcontextprotocol/server-github` or `api.githubcopilot.com/mcp/readonly` | Zero extra context overhead; works offline-friendly across all 4 providers. |
| **Sentry** | `sentry-cli` + `curl` REST API (`$SENTRY_AUTH_TOKEN`) | `https://mcp.sentry.dev/mcp/<org>/<project>` | CLI keeps Antigravity utility text generation enabled in T3 Code; MCP is one copy-paste away. |
| **Jira** | `acli` (Atlassian CLI) + REST API (`$JIRA_API_TOKEN`) | `mcp-remote https://mcp.atlassian.com/v1/sse` | Fast ticket lookup & transitions without OAuth bridge flakiness. |

> **Antigravity + Figma MCP in T3 Code:** `https://mcp.figma.com/mcp` requires OAuth 2.1, which **OpenCode, Codex, and Claude Code** support natively—while Antigravity CLI lacks an interactive MCP OAuth flow and disables T3 Code utility models whenever its profile `mcp_config.json` is non-empty. Our `figma-design-first` skill solves both cleanly: keep Antigravity's T3 `mcp_config.json` empty (preserving T3 utility models) and let Antigravity delegate live Figma MCP calls to **OpenCode** via T3 Code's `delegate_task`. See [`mcp/README.md`](./mcp/README.md).

### 4. Default Frontend Stack & Design Taste Toolkit

| Layer | Default Choice | Why |
| :--- | :--- | :--- |
| **Design Gate** | Figma AI + Official Figma MCP (`https://mcp.figma.com/mcp`) | Design & approve frames/tokens in Figma before writing UI code (`figma-design-first`). |
| **Framework** | Next.js (App Router) or Astro + TypeScript (`strict`) | Full-stack type safety + ultra-fast client demo sites. |
| **Styling** | Tailwind CSS v4 (`@theme` semantic tokens) | Inline utility speed for agents with strict design token discipline. |
| **Primitives** | `shadcn/ui` (Radix / Base UI) + `lucide-react` | Accessible, owned in-repo components—no black-box UI overrides. |
| **Motion** | `motion/react` (formerly Framer Motion) | Purposeful, restrained micro-interactions (`150–250ms`, reduced-motion safe). |
| **Built-in Taste Skills** | `skills/figma-design-first` + `skills/frontend-design-taste` | Works immediately across all active providers with zero extra installs. |
| **Community Skills** | `shadcn-ui/ui`, `anthropics/skills/frontend-design`, `pbakaus/impeccable` | Installed via `./scripts/install.sh --with-community-skills` and propagated to all active providers. |

### 5. Data Privacy, Export & OS-Reinstall Matrix

| Data Category | Public `workflow` Repo | Encrypted Archive (`export-data.sh`) | Private Git Sync (`sync-private-data.sh`) |
| :--- | :---: | :---: | :---: |
| Skills, rules, scripts, templates, docs | **Yes** | Via git clone | Via git clone |
| T3 Code settings, keybindings, themes, `~/.t3/workflows/` | No | **Yes** | **Yes** |
| Provider non-secret configs (`config.toml`, `opencode.json`) | No | **Yes** | **Yes** |
| Private freelance CRM (`leads.csv`, `pipeline.md`, case studies) | **NEVER** | **Yes** (`--extra-dir`) | **Yes** (`--extra-dir`) |
| MCP configs containing local keys | **NEVER** | Optional (`--include-mcp`) | **NEVER** |
| Provider OAuth sessions (`~/.t3/userdata/secrets/`, `auth.json`) | **NEVER** | Excluded (re-login cleanly on new OS) | **NEVER** |

### 6. Git Branching, Worktrees & Clean History Policy

Every repo using this workflow enforces `defaultThreadEnvMode: "worktree"` (via `t3.json`) and **never commits directly to `main`**:

| Prefix | When to Use | Example Branch / Worktree | Commit Style |
| :--- | :--- | :--- | :--- |
| **`feat/`** | New features, pages, or skills | `feat/KAN-14-pricing-calculator` | `feat: add pricing calculator` |
| **`fix/`** | Bug fixes & Sentry remediations | `fix/KAN-22-null-checkout-guard` | `fix: guard empty checkout payload` |
| **`docs/`** | README, playbooks, architecture docs | `docs/figma-mcp-setup` | `docs: document Figma MCP bridge` |
| **`chore/`** | Tooling, scripts, dependencies, CI | `chore/update-installer-checks` | `chore: add Jira auth check to doctor` |
| **`refactor/`** | Internal cleanup without behavior change | `refactor/extract-lead-scorer` | `refactor: simplify lead scoring pipeline` |

Merge PRs with **squash-merge + branch deletion** (`gh pr merge --squash --delete-branch`) so `main` maintains a clean, linear commit history.

---

## Repository Structure

```text
workflow/
├── README.md                          # Complete guide, diagrams, and reference tables
├── BOOTSTRAP.md                       # Step-by-step instructions for an AI agent recreating this setup
├── rules/
│   ├── GLOBAL_RULES.md                # Symlinked globally to Antigravity, Claude Code, Codex, OpenCode
│   └── PROJECT_AGENTS_TEMPLATE.md     # Drop-in AGENTS.md template for Next.js web projects
├── skills/
│   ├── figma-design-first/            # Plan -> Figma AI/MCP -> Verify & Approve -> Code gate
│   ├── ship-ticket/                   # Theo-style full-stop / full-send PR workflow
│   ├── code-review-council/           # 4-lens pre-merge code & UI audit
│   ├── frontend-design-taste/         # Anti-slop Next.js + Tailwind v4 + shadcn/ui + Motion skill + QA checklist
│   ├── sentry-triage/                 # Sentry stack trace -> regression test -> fix PR
│   ├── jira-workflow/                 # Jira ticket intake, branch naming, and status sync
│   ├── prospect-research/             # Signal-based freelance lead auditing
│   ├── cold-outreach/                 # <100-word cold emails, follow-ups, and cold-call cards
│   └── call-prep/                     # 1-page discovery brief + post-call proposal & CRM update
├── templates/
│   ├── t3.json                        # Drop-in T3 Code worktree + lifecycle script config
│   ├── freelance-ops/                 # Clean starter kit for a private freelance-ops workspace
│   └── workflows/                     # Example T3 Code durable workflow (~/.t3/workflows/)
├── mcp/                               # Figma + optional Sentry, Jira, GitHub MCP templates for all 4 providers
├── docs/
│   ├── architecture.md                # Deep dive: Theo's workflow + Figma-first + multi-provider sync
│   ├── frontend-taste-guide.md        # Figma-first + frontend craft, typography, Motion & anti-slop handbook
│   ├── local-lan-domains.md           # Automatic ~/Projects/*.local LAN domains & on-demand auto-wake guide
│   ├── sales-outreach-playbook.md     # Freelance cold email, cold call, and CRM playbook
│   └── backup-and-restore.md          # Complete OS-reinstall export & restore guide
├── tools/
│   └── localdev/                      # Zero-dependency Node mDNS + on-demand auto-wake proxy, CLI & Caddy/systemd templates
└── scripts/
    ├── install.sh                     # Smart multi-provider installer (auto-detects providers + propagates community skills)
    ├── setup-localdev.sh              # One-command Linux installer for Caddy + Avahi + UFW + localdev.service
    ├── uninstall.sh                   # Safely removes only symlinks owned by this repo
    ├── doctor.sh                      # Verifies workflow & community symlinks, T3 Code setup, and external CLIs
    ├── export-data.sh                 # Creates GPG-encrypted backup (.tar.gz.gpg) of settings & private data
    ├── restore-data.sh                # Safely restores GPG-encrypted backup with pre-restore safety copy
    └── sync-private-data.sh           # Syncs non-secret personal config & CRM data to a private Git repo
```

---

## Detailed Guides
- **[Agent Bootstrap Playbook (`BOOTSTRAP.md`)](./BOOTSTRAP.md)** — Exact checklist any AI agent follows to recreate this environment from scratch.
- **[Architecture & Theo's Workflow (`docs/architecture.md`)](./docs/architecture.md)** — How worktrees, skills, slash commands, `t3.json`, and durable workflows fit together.
- **[Frontend Taste Guide (`docs/frontend-taste-guide.md`)](./docs/frontend-taste-guide.md)** — Avoiding AI slop with Next.js, Tailwind v4, shadcn/ui, Motion, and visual browser QA.
- **[Automatic LAN `*.local` Domains (`docs/local-lan-domains.md`)](./docs/local-lan-domains.md)** — Turn any `~/Projects/abc.local` folder into a zero-config LAN URL (`http://abc.local`) with on-demand dev server auto-wake.
- **[Sales & Cold Outreach Playbook (`docs/sales-outreach-playbook.md`)](./docs/sales-outreach-playbook.md)** — Running personal freelance prospecting, cold calling, and CRM hygiene inside T3 Code.
- **[Backup, Export & OS Reinstall Guide (`docs/backup-and-restore.md`)](./docs/backup-and-restore.md)** — Exporting and restoring your complete T3 Code + personal data setup safely.
