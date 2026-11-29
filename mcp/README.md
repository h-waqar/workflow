# Optional MCP Templates (Hybrid Setup)

By default, this workflow uses a **Hybrid (CLI-first + Optional MCP)** strategy:

- **Start with CLIs (`gh`, `sentry-cli`, `acli`)**: Works identically across Antigravity, Claude Code, Codex, and OpenCode, uses zero persistent MCP token overhead, and avoids auth-bridge quirks.
- **Enable MCPs when you want deep interactive querying** (e.g., live JQL search in Jira or interactive Sentry event exploration).

## Important Antigravity + T3 Code Gotcha

When running **Antigravity inside T3 Code**:
1. T3 Code launches Antigravity with an isolated `--gemini-dir` under `~/.t3/userdata/providers/antigravity/<profile-hash>/`.
2. While `skills/` is symlinked to `~/.gemini/config/skills/`, `mcp_config.json` is a **separate file** at:
   `~/.t3/userdata/providers/antigravity/<profile-hash>/config/mcp_config.json`
3. T3 Code's `isAntigravityTextGenerationAvailable` check disables Antigravity for **utility tasks** (auto commit messages, PR descriptions, review guides, and voice transcript cleanup) whenever that profile's `mcp_config.json` or `hooks.json` is non-empty.

**Workaround if you enable MCPs inside Antigravity:** Open T3 Code **Settings → Providers** and select another provider (such as Codex, Claude Code, or OpenCode) for your **Utility / Cleanup models**, OR keep Antigravity `mcp_config.json` empty and use the CLI-first skills (`gh`, `sentry-cli`, `acli`).

## Provider Template Files

| Provider | Target Config Path | Template |
| :--- | :--- | :--- |
| **Antigravity (standalone)** | `~/.gemini/config/mcp_config.json` | [antigravity.mcp_config.example.json](./antigravity.mcp_config.example.json) |
| **Antigravity (inside T3 Code)** | `~/.t3/userdata/providers/antigravity/<hash>/config/mcp_config.json` | [antigravity.mcp_config.example.json](./antigravity.mcp_config.example.json) |
| **Claude Code** | `~/.claude.json` or `claude mcp add ...` | [claude.mcp.example.json](./claude.mcp.example.json) |
| **Codex** | `~/.codex/config.toml` | [codex.config.example.toml](./codex.config.example.toml) |
| **OpenCode** | `~/.config/opencode/opencode.json` | [opencode.example.json](./opencode.example.json) |

> **Never commit real tokens.** Replace placeholder values (`YOUR_*`) locally or inject secrets via shell environment variables.
