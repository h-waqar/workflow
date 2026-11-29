# MCP Templates (Figma Design-First + Optional Sentry / Jira / GitHub)

This workflow uses a **Hybrid** integration strategy:

- **Figma (MCP-First):** Official remote Figma MCP (`https://mcp.figma.com/mcp`) powers the **Plan → Figma → Approve → Code** design gate (`figma-design-first` skill). Authenticates via browser OAuth 2.1—no static personal access token needed.
- **GitHub, Sentry & Jira (CLI-First + Optional MCP):** Start with `gh`, `sentry-cli`, and `acli` (works identically across all 4 providers with zero persistent token overhead), and enable their MCPs whenever you want deep interactive querying.

## Quick Official Setup Commands for Figma MCP

| Provider | One-Line Setup / Config | Auth Notes |
| :--- | :--- | :--- |
| **OpenCode** | `./scripts/install.sh --with-figma-mcp` *(adds `figma` to `~/.config/opencode/opencode.json`)* | Run `opencode mcp auth figma` (native OAuth 2.1) |
| **Codex** | `codex mcp add figma --url https://mcp.figma.com/mcp` | Run `codex mcp login figma` (native OAuth 2.1) |
| **Claude Code** | `claude plugin install figma@claude-plugins-official` *(or `claude mcp add --scope user --transport http figma https://mcp.figma.com/mcp`)* | Native OAuth 2.1 in browser |
| **Antigravity (inside T3 Code)** | **Recommended:** Keep Antigravity's T3 `mcp_config.json` empty and let `figma-design-first` delegate Figma MCP steps to **OpenCode** via T3 Code's `delegate_task` | Antigravity CLI lacks interactive OAuth 2.1 for `mcp.figma.com`, and a non-empty `mcp_config.json` disables Antigravity utility models in T3 Code |

## Why Antigravity Delegates Figma MCP to OpenCode in T3 Code

When running **Antigravity inside T3 Code**:
1. T3 Code launches Antigravity with an isolated `--gemini-dir` under `~/.t3/userdata/providers/antigravity/<profile-hash>/`.
2. `https://mcp.figma.com/mcp` requires OAuth 2.1 dynamic client registration, which **OpenCode, Codex, and Claude Code** support natively—whereas Antigravity CLI's `agy mcp` has no OAuth login command.
3. Furthermore, T3 Code's `isAntigravityTextGenerationAvailable` disables Antigravity for **utility tasks** (auto commit messages, PR descriptions, review guides, and voice transcript cleanup) whenever that profile's `mcp_config.json` is non-empty.

By connecting Figma MCP in **OpenCode** (`opencode mcp auth figma`) and letting Antigravity delegate Figma calls to OpenCode via `delegate_task`, you get **live Figma MCP access AND keep Antigravity utility models 100% enabled**.

*(Optional PAT fallback if you ever want standalone Antigravity Figma access outside T3 Code: use a stdio server like `figma-developer-mcp` with a Figma Personal Access Token in `~/.gemini/config/mcp_config.json`.)*

## Provider Template Files

| Provider | Target Config Path | Template |
| :--- | :--- | :--- |
| **OpenCode** | `~/.config/opencode/opencode.json` | [opencode.example.json](./opencode.example.json) |
| **Codex** | `~/.codex/config.toml` | [codex.config.example.toml](./codex.config.example.toml) |
| **Claude Code** | `~/.claude.json` or `claude mcp add ...` | [claude.mcp.example.json](./claude.mcp.example.json) |
| **Antigravity (optional)** | `~/.gemini/config/mcp_config.json` | [antigravity.mcp_config.example.json](./antigravity.mcp_config.example.json) |

> **Never commit real tokens.** Replace placeholder values (`YOUR_*`) locally or inject secrets via shell environment variables.
