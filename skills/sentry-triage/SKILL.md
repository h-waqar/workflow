---
name: sentry-triage
description: >-
  Investigate and fix production errors from Sentry using CLI, REST API, or Sentry MCP.
  Pulls stack trace, release, breadcrumbs, and environment context, locates the exact code path,
  writes a regression test, and prepares a fix PR linked back to Sentry. Use when given a Sentry
  issue URL, issue ID, or asked to triage production errors.
---

# Sentry Triage & Remediation

Follow this structured loop whenever diagnosing a Sentry error.

## Step 1: Fetch Full Error Context (Hybrid: MCP or CLI/API)
Check which access method is available in the current environment:
1. **If Sentry MCP tools are connected:** Query the issue details, latest event stack trace, tags, and breadcrumbs directly.
2. **If `SENTRY_AUTH_TOKEN` is set in shell env (CLI/API fallback):**
   ```bash
   # Fetch issue summary + latest event (replace ISSUE_ID)
   curl -sS -H "Authorization: Bearer $SENTRY_AUTH_TOKEN" \
     "https://sentry.io/api/0/issues/${ISSUE_ID}/events/latest/" | jq '{
       title, message, release: .release.version,
       tags: (.tags | map({(.key): .value}) | add),
       frames: [.entries[] | select(.type=="exception") | .data.values[].stacktrace.frames[] | {filename, lineno: .lineNo, function, inApp}]
     }'
   ```
3. **If neither is configured:** Ask the user to paste the stack trace or set `SENTRY_AUTH_TOKEN` (never hardcode tokens in files).

## Step 2: Diagnose Root Cause (No Guessing)
- Map `inApp: true` frames to local files in the repository.
- Check the `release` tag or `git log` for recent commits touching those files.
- Inspect boundary conditions: null/undefined payloads, hydration mismatches, missing env vars, third-party API shape changes, or race conditions.

## Step 3: Reproduce & Fix
1. Write a focused unit/integration test reproducing the exact failing input when a test suite exists.
2. Apply the minimal, clean fix (handle root cause, not just a silent `try/catch` swallow).
3. Run the project's test, typecheck, and lint commands.

## Step 4: Link & Close the Loop
- Include the Sentry Issue ID/URL, root cause summary, and verification proof in the PR description (and optionally commit message).
- Hand off to `ship-ticket` to open the GitHub PR.
