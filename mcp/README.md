# MCP Templates (Figma Design-First + Optional Sentry / Jira / GitHub)

This workflow uses a **Hybrid** integration strategy:

- **Figma (MCP-First):** Official remote Figma MCP (`https://mcp.figma.com/mcp`) powers the **Plan → Figma → Approve → Code** design gate (`figma-design-first` skill). Authenticates via browser OAuth—no static personal access token needed.
- **GitHub, Sentry & Jira (CLI-First + Optional MCP):** Start with `gh`, `sentry-cli`, and `acli` (works identically across all 4 providers with zero persistent token overhead), and enable their MCPs whenever you want deep interactive querying.

## Quick Official Setup Commands for Figma MCP

| Provider | One-Line Setup / Config |
| :--- | :--- |
| **Claude Code** | `claude plugin install figma@claude-plugins-official` *(or `claude mcp add --scope user --transport http figma https://mcp.figma.com/mcp`)* |
| **Codex** | `codex mcp add figma --url https://mcp.figma.com/mcp` *(then `codex mcp login figma` if needed)* |
| **OpenCode** | Add the `figma` block from [opencode.example.json](./opencode.example.json) to `~/.config/opencode/opencode.json` |
| **Antigravity** | Add the `figma` block from [antigravity.mcp_config.example.json](./antigravity.mcp_config.example.json) to `mcp_config.json` *(see T3 Code note below)* |

## Important Antigravity + T3 Code Gotcha

When running **Antigravity inside T3 Code**:
1. T3 Code launches Antigravity with an isolated `--gemini-dir` under `~/.t3/userdata/providers/antigravity/<profile-hash>/`.
2. While `skills/` is symlinked to `~/.gemini/config/skills/`, `mcp_config.json` is a **separate file** at:
   `~/.t3/userdata/providers/antigravity/<profile-hash>/config/mcp_config.json`
3. T3 Code's `isAntigravityTextGenerationAvailable` check disables Antigravity for **utility tasks** (auto commit messages, PR descriptions, review guides, and voice transcript cleanup) whenever that profile's `mcp_config.json` or `hooks.json` is non-empty.

**Recommended Setup When Using Figma MCP in T3 Code:**
- Add `figma` (`https://mcp.figma.com/mcp`) to your Antigravity T3 profile `mcp_config.json` **and** open T3 Code **Settings → Providers → Utility models** to set **Codex**, **Claude Code**, or **OpenCode** for commit messages / PR descriptions / voice cleanup.
- Or run your Figma design-planning threads in Codex/Claude Code/OpenCode while keeping Antigravity `mcp_config.json` empty.

## Provider Template Files

| Provider | Target Config Path | Template |
| :--- | :--- | :--- |
| **Antigravity (standalone)** | `~/.gemini/config/mcp_config.json` | [antigravity.mcp_config.example.json](./antigravity.mcp_config.example.json) |
| **Antigravity (inside T3 Code)** | `~/.t3/userdata/providers/antigravity/<hash>/config/mcp_config.json` | [antigravity.mcp_config.example.json](./antigravity.mcp_config.example.json) |
| **Claude Code** | `~/.claude.json` or `claude mcp add ...` | [claude.mcp.example.json](./claude.mcp.example.json) |
| **Codex** | `~/.codex/config.toml` | [codex.config.example.toml](./codex.config.example.toml) |
| **OpenCode** | `~/.config/opencode/opencode.json` | [opencode.example.json](./opencode.example.json) |

> **Never commit real tokens.** Replace placeholder values (`YOUR_*`) locally or inject secrets via shell environment variables.
