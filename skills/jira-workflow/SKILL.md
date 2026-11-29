---
name: jira-workflow
description: >-
  Read, plan, link, and update Jira Cloud issues using Atlassian CLI (acli), REST API, or
  Jira MCP. Extracts acceptance criteria, enforces ticket-key branch naming, and keeps Jira
  tickets synchronized with GitHub PRs. Use when given a Jira issue key (e.g. WEB-123) or
  asked to pick up, summarize, or update a Jira ticket.
---

# Jira Workflow (Hybrid CLI / MCP)

Use this workflow to connect Jira tickets cleanly to T3 Code worktrees and GitHub PRs.

## Step 1: Read Ticket Details
Use the first available integration:
1. **Atlassian CLI (`acli`):**
   ```bash
   acli jira auth status
   acli jira project list --limit 10
   acli jira workitem view KAN-12
   ```
2. **Jira MCP (if enabled in current provider):** Fetch the issue summary, description, acceptance criteria, comments, and linked issues.
3. **Jira REST API fallback (if `JIRA_BASE_URL`, `JIRA_EMAIL`, `JIRA_API_TOKEN` are set):**
   ```bash
   curl -sS -u "$JIRA_EMAIL:$JIRA_API_TOKEN" \
     "$JIRA_BASE_URL/rest/api/3/issue/WEB-123" | jq '{key, summary: .fields.summary, status: .fields.status.name}'
   ```

## Step 2: Extract Structured Scope
Summarize in 4–6 lines before editing code:
- **Goal:** What user problem is solved?
- **Acceptance Criteria:** Concrete, testable checklist items.
- **Out of Scope:** Anything explicitly excluded to prevent scope creep.

## Step 3: Branch & PR Linking
- Name branches with the ticket key: `feat/WEB-123-short-slug` or `fix/WEB-123-short-slug`.
- Prefix PR titles with the key: `WEB-123: <concise imperative summary>`.
- Include the Jira ticket URL in the PR description.

## Step 4: Status Update (With User Confirmation)
Once the PR is opened, optionally transition the ticket (e.g., to *In Review*) or add a PR link comment via `acli jira workitem transition` / `acli jira workitem comment` or Jira MCP. Never close or transition a ticket to *Done* before the PR is merged unless explicitly asked.
