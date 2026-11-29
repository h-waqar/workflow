---
name: ship-ticket
description: >-
  End-to-end engineering delivery workflow inspired by Theo's tstack (full-stop / full-send):
  gather Jira or Sentry context, plan, implement in an isolated branch/worktree, verify with
  checks and visual QA, run pre-PR self-review, and open a clean GitHub PR. Use when the user
  asks to ship a ticket, fix a bug end-to-end, or says "full stop" or "full send".
---

# Ship Ticket Workflow (`full-stop` / `full-send`)

Follow this deterministic delivery pipeline for feature tickets and bugfixes.

## Mode Selection
- **`full-stop` (Default — Safe):** Execute the entire loop and **pause before merging** so the human performs final approval/merge.
- **`full-send` (Explicitly Requested Only):** Only auto-merge if the user explicitly says `"full send"` *and* all local checks, CI checks, and reviews pass cleanly.

## Step 1: Gather Context
1. If a **Jira key** (e.g., `WEB-142`) is provided, read it using the `jira-workflow` skill (`acli`, Jira MCP, or pasted details). Extract acceptance criteria and edge cases.
2. If a **Sentry issue** URL/ID is provided, follow the `sentry-triage` skill to pull the stack trace, breadcrumbs, release version, and affected users.
3. Inspect `git status`, current branch, and `AGENTS.md` / `package.json` to know the exact verification commands.

## Step 2: Lock Scope & Plan
- If the task touches >2 files or has non-obvious UX/architectural choices, write a concise 3–6 bullet plan (files to touch, approach, verification strategy) before editing.
- For new UI pages, redesigns, or major visual work, run the `figma-design-first` approval gate first, then load `frontend-design-taste` before writing markup/CSS.

## Step 3: Isolate Branch & Implement Cleanly
- **Never commit directly to `main`/`master`.** Confirm you are in a dedicated worktree/branch with a semantic prefix: `feat/`, `fix/`, `docs/`, `chore/`, or `refactor/` (e.g., `feat/KAN-42-hero-redesign` or `fix/sentry-null-guard`). If still on `main`, create the semantic branch before committing.
- Keep edits tightly scoped to the ticket—do not mix unrelated formatting or refactors.
- For bugfixes, add or update a regression test that fails before the fix and passes after whenever a test runner exists.
- Write clean **Conventional Commits** (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`).

## Step 4: Prove It Works (Hard Gate)
Run the repo's verification commands (e.g., typecheck, lint, unit/integration tests, build):
- Fix every reported error before re-running.
- If the change touches UI and a dev server is available, verify desktop and mobile layouts and interactive states (loading, empty, error).

## Step 5: Self-Review & Security Check
Before opening a PR, inspect `git diff`:
- Confirm zero stray `console.log`, commented-out dead code, or unintended lockfile churn.
- Confirm zero secrets, API keys, tokens, or `.env` files are staged.
- For high-risk or large diffs, run the `code-review-council` skill.

## Step 6: Open & Babysit GitHub PR
1. Push branch (`git push -u origin HEAD`).
2. Create a concise PR (via T3 Code PR tools if available, otherwise `gh pr create`):
   - **Title:** Clear, imperative, prefixed with ticket key if applicable (e.g., `WEB-142: Fix checkout tax rounding`).
   - **Body:** Problem / Root Cause, What Changed (brief), Verification Performed, Linked Jira/Sentry references.
3. Monitor CI checks. If CI fails on a legitimate issue, fix and push.
4. **Stop before merging** unless `"full send"` was explicitly instructed. When merging, keep `main` linear and clean with squash-merge and branch cleanup (`gh pr merge --squash --delete-branch`).
