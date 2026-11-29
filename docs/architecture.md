# Architecture & How Theo's T3 Code Workflow Works

## The Core Philosophy
Traditional AI coding fails at scale when multiple prompts mutate the same working directory, when agents skip verification, or when instructions have to be repeated every session.

This workflow combines **five layers** popularized in the T3 Code / `t3dotgg/tstack` ecosystem:

| Layer | File / Mechanism | Role |
| :--- | :--- | :--- |
| **1. Isolation** | `t3.json` (`defaultThreadEnvMode: "worktree"`) | Every thread gets its own Git worktree and branch so parallel tasks never collide. |
| **2. Always-On Guardrails** | `rules/GLOBAL_RULES.md` + per-repo `AGENTS.md` | Short, high-signal conventions loaded automatically (kept lean to protect context budget). |
| **3. Progressive Skills** | `skills/*/SKILL.md` | Multi-step runbooks loaded *on demand* only when triggered—zero context waste when idle. |
| **4. Visual & Automated Proof** | Verify scripts + T3 `/browser` Preview + `code-review-council` | Proves both logic (typecheck/lint/test) and visual craft (desktop & mobile inspection) before PRs open. |
| **5. Durable Automation** | T3 Code `/schedule` + optional `~/.t3/workflows/*.ts` | Recurring follow-up reminders and checkpointed Effect v4 workflows when needed. |

## How Global Multi-Provider Sync Works
Different agent harnesses read global skills and rules from different home directories:

- **Antigravity:** `~/.gemini/config/skills/` and `~/.gemini/config/GEMINI.md`
  *(T3 Code's isolated Antigravity profile automatically symlinks its `skills/` directory to `~/.gemini/config/skills/`.)*
- **Claude Code:** `~/.claude/skills/` and `~/.claude/CLAUDE.md`
- **Codex:** `~/.codex/skills/` and `~/.codex/AGENTS.md`
- **OpenCode:** `~/.config/opencode/skills/` and `~/.config/opencode/AGENTS.md`

Instead of duplicating files across four folders, `./scripts/install.sh` symlinks every skill in `~/Projects/workflow/skills/` and `rules/GLOBAL_RULES.md` into all four locations. Editing a skill once updates **every provider immediately**.

## Recommended Daily Cadence in T3 Code
1. **Pick a task** (Jira ticket, Sentry error, or client feature).
2. **Start a worktree thread** (`t3.json` auto-installs dependencies via `runOnWorktreeCreate`).
3. **Use `/plan` or `/grill-me`** for non-trivial features or UI layouts.
4. **Implement** using `frontend-design-taste` (for UI) or `sentry-triage` / `jira-workflow` (for tickets).
5. **Verify visually** using `/browser` (T3 Code Preview browser) and run the project's `Verify` script.
6. **Ship with `ship-ticket` (`full-stop`)**: runs `code-review-council`, opens a concise GitHub PR, watches CI, and pauses for your final merge.
