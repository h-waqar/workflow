# Architecture & How Theo's T3 Code Workflow Works

## The Core Philosophy
Traditional AI coding fails at scale when multiple prompts mutate the same working directory, when agents jump straight into coding unapproved layouts, or when instructions have to be repeated every session.

This workflow combines **six layers** popularized in the T3 Code / `t3dotgg/tstack` ecosystem, extended with a **Figma Design-First gate**:

| Layer | File / Mechanism | Role |
| :--- | :--- | :--- |
| **1. Isolation** | `t3.json` (`defaultThreadEnvMode: "worktree"`) | Every thread gets its own Git worktree and branch so parallel tasks never collide. |
| **2. Always-On Guardrails** | `rules/GLOBAL_RULES.md` + per-repo `AGENTS.md` | Short, high-signal conventions loaded automatically (kept lean to protect context budget). |
| **3. Progressive Skills** | `skills/*/SKILL.md` (9 workflow skills + community UI skills) | Multi-step runbooks loaded *on demand* only when triggered—zero context waste when idle. |
| **4. Figma Design-First Gate** | `skills/figma-design-first` + Official Figma MCP (`https://mcp.figma.com/mcp`) | New websites, client demos, and UI redesigns are designed and verified in Figma **before writing UI code**. |
| **5. Visual & Automated Proof** | Verify scripts + T3 `/browser` Preview + `code-review-council` | Proves both logic (typecheck/lint/test) and visual craft (desktop & mobile inspection against approved Figma frames) before PRs open. |
| **6. Durable Automation** | T3 Code `/schedule` + optional `~/.t3/workflows/*.ts` | Recurring follow-up reminders and checkpointed Effect v4 workflows when needed. |

## How Global Multi-Provider Sync Works
Different agent harnesses read global skills and rules from different home directories:

- **Antigravity:** `~/.gemini/config/skills/` and `~/.gemini/config/GEMINI.md`
  *(T3 Code's isolated Antigravity profile automatically symlinks its `skills/` directory to `~/.gemini/config/skills/`.)*
- **Claude Code:** `~/.claude/skills/` and `~/.claude/CLAUDE.md`
- **Codex:** `~/.codex/skills/` and `~/.codex/AGENTS.md`
- **OpenCode:** `~/.config/opencode/skills/` and `~/.config/opencode/AGENTS.md`

`./scripts/install.sh` handles all four cleanly:
1. **Auto-detects installed providers** (checks CLI binaries and config directories) and skips uninstalled providers cleanly so your `$HOME` stays uncluttered. Pass `--all-providers` to pre-link all four anyway.
2. **Symlinks all workflow skills** from `~/Projects/workflow/skills/` and `rules/GLOBAL_RULES.md` into every active provider—editing a skill once updates all providers immediately.
3. **Propagates community skills** installed in `~/.agents/skills/` (such as `shadcn`, `impeccable`, `migrate-radix-to-base`) into every active provider, while preserving OS-bundled skills (e.g., Omarchy).

## Recommended Daily Cadence in T3 Code
1. **Pick a task** (Jira ticket, Sentry error, or client feature).
2. **Start a worktree thread** (`t3.json` auto-installs dependencies via `runOnWorktreeCreate`).
3. **Use `/plan` or `/grill-me`** for non-trivial features or UI layouts.
4. **Design in Figma first (UI tasks):** Run `figma-design-first` via Figma MCP (`https://mcp.figma.com/mcp`), review the desktop & mobile frames, and get explicit approval before coding.
5. **Implement** using `frontend-design-taste` (for UI) or `sentry-triage` / `jira-workflow` (for tickets).
6. **Verify visually** using `/browser` (T3 Code Preview browser) and run the project's `Verify` script.
7. **Ship with `ship-ticket` (`full-stop`)**: runs `code-review-council`, opens a concise GitHub PR, watches CI, and pauses for your final merge.
