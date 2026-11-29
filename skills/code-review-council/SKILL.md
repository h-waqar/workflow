---
name: code-review-council
description: >-
  Structured multi-perspective code and UI review before opening or merging a Pull Request.
  Audits correctness, edge cases, security, performance, and frontend design quality, and can
  optionally delegate cross-model reviews in T3 Code. Use when asked to "council", "review this PR",
  "audit my diff", or before merging critical changes.
---

# Code Review Council

Perform a rigorous, multi-angle review of the current branch diff against the base branch before shipping.

## Step 1: Collect Diff Context
Run `git status` and `git diff <base>...HEAD` (default base: `origin/main` or `main`). Understand the intent of the change first.

## Step 2: Review Across 4 Lenses
Evaluate the diff systematically—or in T3 Code, optionally delegate parallel review perspectives to different models when explicitly requested by the user:

1. **Correctness & Edge Cases**
   - Null/undefined handling, race conditions, async cleanup, error boundaries, stale closures.
   - Off-by-one errors, timezone/currency bugs, schema validation mismatches.
2. **Security & Data Hygiene**
   - Auth/permission checks on server actions/API routes.
   - XSS/injection vectors, unsafe `dangerouslySetInnerHTML`, exposed secrets or PII in logs/client bundles.
3. **Architecture & Maintainability**
   - Unnecessary abstractions, duplicated logic, overly wide TypeScript `any` casts, broken server/client boundaries in Next.js.
4. **Frontend Taste & UX (if UI touched)**
   - Visual hierarchy, spacing consistency, responsive breakpoints, keyboard accessibility, loading/empty/error states, and absence of generic "AI slop".

## Step 3: Score & Report
Classify findings strictly by severity:
- **Blocker (Must Fix):** Bugs, broken builds, security flaws, broken responsive layouts.
- **Important (Should Fix):** Maintainability risks, missing edge-case handling, noticeable UX friction.
- **Nit (Optional):** Minor naming or style polish.

Output a concise summary table with a **Readiness Score (1–10)** and exact `file:line` references. Fix all Blockers before marking the PR ready.
