# AI Agent Bootstrap Instructions (`BOOTSTRAP.md`)

> **For AI Coding Agents (Antigravity, Claude Code, Codex, OpenCode):**
> When the user gives you this repository URL and asks you to recreate their workflow on a new or freshly installed machine, execute the steps below in order. Never guess paths or overwrite unrelated files without backing them up.

## Step 1: Verify Repository Location
Ensure this repository (`https://github.com/h-waqar/workflow`) is cloned at `~/Projects/workflow` (or the user's preferred projects directory). If not yet cloned, clone it now and `cd` into it.

## Step 2: Run the Global Multi-Provider Installer
1. First preview changes:
   ```bash
   ./scripts/install.sh --full --dry-run
   ```
2. Install everything out-of-the-box across all detected/installed providers (skills, community UI skills, global rules, Figma MCP `https://mcp.figma.com/mcp`, `sentry-cli`, and `acli`; uninstalled providers are skipped automatically, or pass `--all-providers` to pre-link all 4):
   ```bash
   ./scripts/install.sh --full
   ```
3. Set up automatic LAN `*.local` domains + on-demand auto-wake (`~/Projects/abc.local` → `http://abc.local` reachable on any LAN device; requires sudo once for Caddy + LAN-only UFW rules):
   ```bash
   ./scripts/setup-localdev.sh
   ```

## Step 3: Restore Personal Data (If Migrating / Reinstalling OS)
Ask the user if they have either:
- **A GPG-encrypted backup archive (`*.tar.gz.gpg`):**
  ```bash
  ./scripts/restore-data.sh /path/to/t3-workflow-backup.tar.gz.gpg --list
  ./scripts/restore-data.sh /path/to/t3-workflow-backup.tar.gz.gpg
  ```
- **A separate private data Git repository:**
  ```bash
  ./scripts/sync-private-data.sh pull --repo ~/Projects/workflow-data
  ```
- **Fresh start for Freelance Ops (no prior backup):**
  Copy `templates/freelance-ops/` to a **private** folder (e.g., `~/Projects/freelance-ops`), rename `*.template.*` files by dropping `.template`, and remind the user never to push real lead data to a public repo.

## Step 4: Verify External Tooling & T3 Code Health
Run:
```bash
./scripts/doctor.sh
```
Check the report and guide the user through any missing items:
1. **Figma MCP (Design-First Gate):** Help connect the official remote Figma MCP (`https://mcp.figma.com/mcp`) for the user's active provider(s) using `mcp/README.md` (`claude mcp add --scope user --transport http figma https://mcp.figma.com/mcp`, `codex mcp add figma --url https://mcp.figma.com/mcp`, or `mcp_config.json` / `opencode.json`).
2. **GitHub CLI (`gh`):** Confirm `gh auth status` is authenticated.
2. **Sentry (optional CLI or MCP):** Install `sentry-cli` or export `SENTRY_AUTH_TOKEN` in shell profile (or copy template from `mcp/`).
3. **Jira (optional CLI or MCP):** Install `acli` (Atlassian CLI) or configure Jira env vars / MCP from `mcp/`.
4. **T3 Code Local Voice-to-Text (Free & Offline):** Remind the user to open **Settings → Voice → Transcribe with → Local Machine** and download a CPU-friendly model such as **`Parakeet Unified English 0.6B`** (~731 MB) if not already installed.
5. **Antigravity MCP Warning:** If the user adds MCP servers to `~/.t3/userdata/providers/antigravity/<hash>/config/mcp_config.json`, remind them to set another provider for **T3 Code Utility / Cleanup models** under **Settings → Providers**.

## Step 5: Per-Project Setup (When Starting a Web Repo)
When onboarding a web application repository into this workflow:
1. Copy `templates/t3.json` to `<project>/t3.json` (adjust package manager if not `pnpm`).
2. Copy `rules/PROJECT_AGENTS_TEMPLATE.md` to `<project>/AGENTS.md` and fill in the project's aesthetic direction, fonts, accent color, and verify commands.

## Step 6: Report Final Status
Summarize to the user:
- Which providers were linked (Antigravity, Claude Code, Codex, OpenCode)
- Output of `./scripts/doctor.sh`
- Any manual logins still needed (`gh auth login`, `sentry-cli login`, `acli`, provider OAuth in T3 Code)
