/**
 * Example T3 Code Durable Workflow (Effect v4)
 *
 * Location when enabled: ~/.t3/workflows/sentry-triage.ts
 * Enable in T3 Code: Settings -> Labs -> Workflows ("workflowsEnabled": true)
 *
 * Note: T3 Workflows APIs are evolving in nightly builds. Install the official
 * `t3-workflows` skill (`npx -y skills add pingdotgg/t3code --skill t3-workflows`)
 * to author and validate workflows against your installed T3 Code version.
 *
 * Concept:
 * 1. Trigger manually or on schedule with a Sentry issue ID + target project path.
 * 2. Launch an isolated worktree thread using the `sentry-triage` + `ship-ticket` skills.
 * 3. Pause for human approval before opening or merging the GitHub PR.
 */

export const WORKFLOW_SPEC = {
  name: "sentry-triage-to-pr",
  description: "Investigate a Sentry issue in an isolated worktree and stop before merge.",
  steps: [
    "Fetch Sentry stack trace via sentry-triage skill",
    "Reproduce with failing test + apply minimal fix",
    "Run verify script (typecheck, lint, test)",
    "Pause for human review before merge (full-stop)"
  ]
} as const;
