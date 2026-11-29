# Global AI Agent Rules (Provider-Agnostic)

These global guidelines apply across **Antigravity**, **Claude Code**, **Codex**, and **OpenCode** inside **T3 Code**. Project-level `AGENTS.md` / `CLAUDE.md` / `GEMINI.md` files take precedence for repository-specific details.

## 1. Core Engineering Workflow (Theo / T3 Code Style)
- **Worktree & Branch Discipline (Never Push Directly to `main`):** Every task runs in its own isolated Git worktree and semantic branch—never commit or push directly to `main`/`master` on established repos.
  - Use semantic branch prefixes: `feat/<slug>`, `fix/<slug>`, `docs/<slug>`, `chore/<slug>`, `refactor/<slug>` (include Jira key when applicable, e.g. `feat/KAN-12-hero-redesign`).
- **Clean Git History:** Use clear, atomic **Conventional Commits** (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`), open a GitHub PR, and prefer **squash-merge + delete branch** so `main` stays linear and readable.
- **Plan Before Large Edits:** For changes spanning 3+ files or architectural decisions, present a concise plan first or wait for approval when in Plan mode.
- **Verify Everything:** Never declare a task done without running the project's actual checks (typecheck, lint, build, tests). If a check cannot run, explicitly state why.
- **Concise, High-Signal PRs:** Explain the *problem*, *root cause*, and *verification performed*—not a bloated file-by-file inventory.
- **No Secrets Ever:** Before staging or opening a PR, verify no API keys, tokens, `.env` values, or private client/lead data are included.

## 2. Frontend Taste & Figma-First Craft Defaults
When building web interfaces (default stack: **Next.js or Astro + TypeScript + Tailwind CSS v4 + shadcn/ui + Motion**):
- **Figma Design-First Gate:** For new pages, client demos, or major UI redesigns, plan and verify the design in **Figma** (Figma AI / Figma MCP `https://mcp.figma.com/mcp`) first. Wait for explicit user approval before writing UI code (unless the user explicitly says to skip Figma or the task is a small tweak/bugfix).
- **Reject "AI Slop":** Avoid generic purple-to-blue gradients, monotonous Inter-only defaults, uniform 3-card grids with meaningless icons, and overcrowded navbars.
- **Intentional Hierarchy:** Establish a deliberate typographic scale, generous whitespace, crisp surface contrast, and one disciplined accent color.
- **Real Component Reuse:** Inspect existing UI components (`src/components/ui/` or `components/ui/`) before writing new ones. Never hallucinate component props.
- **Complete States:** Every interactive view must handle loading, empty, error, and mobile responsive states cleanly.
- **Visual Verification:** For UI tasks where a dev server is running, inspect rendered output at both desktop and mobile viewports (e.g., via T3 Code's Preview browser when requested or during visual QA).

## 3. External Tools (Hybrid CLI-First + Figma MCP Policy)
- **Figma:** Use the official Figma MCP (`https://mcp.figma.com/mcp`) during the design/plan phase to inspect frames, tokens, and approved layouts before coding.
- **GitHub:** Prefer `gh` CLI (or T3 Code's built-in PR/CI tools when available) for reading issues, opening PRs, and inspecting CI failures.
- **Sentry:** Prefer `sentry-cli` or scoped Sentry API/MCP calls to inspect stack traces before guessing root causes.
- **Jira:** Prefer `acli` (Atlassian CLI) or configured Jira MCP to read ticket acceptance criteria and reference the ticket key in branches and PRs.

## 4. Freelance & Sales Ops Hygiene
- Keep real lead lists, emails, phone numbers, and client notes strictly inside a private workspace (never in public repos).
- Cold outreach must be short (<100 words), signal-driven (tied to a real observation about the prospect), free of buzzwords, and end with a single low-friction CTA.
