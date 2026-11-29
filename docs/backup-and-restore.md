# Data Export, Backup & OS-Reinstall Restore Guide

Because this `workflow` repository is designed to be **public on GitHub**, it strictly separates:
1. **Public Workflow Logic (this repo):** Skills, global rules, templates, scripts, and docs.
2. **Personal State & Private Data (never committed here):** T3 Code settings, keybindings, themes, `~/.t3/workflows/`, provider preferences, and private freelance CRM/lead workspaces.

You have **two complementary backup mechanisms**—use either one or both together.

---

## Method 1: GPG-Encrypted Portable Archive (Recommended Before Any OS Reinstall)

Creates a single AES-256 encrypted file (`*.tar.gz.gpg`) you can store on a USB stick, external drive, or cloud storage.

### Export Before Wiping / Switching Machines
```bash
cd ~/Projects/workflow

# Standard export (T3 Code settings, keybindings, themes, workflows, provider configs)
./scripts/export-data.sh

# Include private freelance/lead folders too (repeatable --extra-dir)
./scripts/export-data.sh \
  --extra-dir ~/Projects/freelance-ops \
  --extra-dir ~/Projects/cold-reach-leads

# Optional: also include local mcp_config.json files inside the encrypted archive
./scripts/export-data.sh --include-mcp --extra-dir ~/Projects/freelance-ops

# Optional: encrypt to a specific GPG public key instead of symmetric passphrase
./scripts/export-data.sh --recipient you@example.com
```

Archives are written to `./backups/` (which is `.gitignore`d so it can never be pushed accidentally).

### Restore on a Fresh OS / New Machine
```bash
git clone https://github.com/h-waqar/workflow ~/Projects/workflow
cd ~/Projects/workflow

# 1. Inspect manifest and files before touching $HOME
./scripts/restore-data.sh /path/to/t3-workflow-backup-YYYYMMDD-HHMMSS.tar.gz.gpg --list
./scripts/restore-data.sh /path/to/t3-workflow-backup-YYYYMMDD-HHMMSS.tar.gz.gpg --dry-run

# 2. Restore (automatically copies any pre-existing files to ~/.t3-restore-backup-*/)
./scripts/restore-data.sh /path/to/t3-workflow-backup-YYYYMMDD-HHMMSS.tar.gz.gpg

# 3. Re-link all global skills & rules across Antigravity, Claude Code, Codex, OpenCode
./scripts/install.sh

# 4. Verify everything
./scripts/doctor.sh
```

---

## Method 2: Ongoing Sync via a Separate Private Git Repo

Great for continuous day-to-day sync across multiple machines without manually transferring archives.

### One-Time Setup
1. Create a **PRIVATE** repository on GitHub (e.g., `workflow-data`).
2. Clone it locally to `~/Projects/workflow-data`.

### Push Personal State
```bash
cd ~/Projects/workflow
./scripts/sync-private-data.sh push \
  --repo ~/Projects/workflow-data \
  --extra-dir ~/Projects/freelance-ops
```

### Pull Personal State on Another Machine
```bash
# Replace with your own private companion repo URL if you forked this workflow
git clone git@github.com:h-waqar/workflow-data.git ~/Projects/workflow-data
cd ~/Projects/workflow
./scripts/sync-private-data.sh pull --repo ~/Projects/workflow-data
./scripts/install.sh
./scripts/doctor.sh
```

---

## What Is Excluded by Design (Security Boundary)

To prevent leaking long-lived session tokens across machines, the following are **intentionally excluded** from backups so you re-authenticate cleanly on a fresh OS:
- `~/.t3/userdata/secrets/` (T3 Code encrypted secret store & API keys)
- `~/.codex/auth.json`, `~/.claude/` OAuth tokens, `~/.gemini/` OAuth tokens
- `.env`, `.env.*`, `*.key`, `*.pem`
- Heavy recreatable caches (`node_modules/`, `.next/`, `~/.t3/userdata/speech/models/` — re-download local speech models in T3 Code **Settings → Voice** in 1 click).

## Post-Restore Re-Authentication Checklist
After restoring on a fresh OS:
1. Sign into **T3 Code** providers (Antigravity, Claude Code, Codex, OpenCode).
2. Run `gh auth login` (GitHub CLI).
3. Authenticate **Figma MCP** (`https://mcp.figma.com/mcp`) via browser OAuth in your chosen provider(s) (see `mcp/README.md`).
4. Set `SENTRY_AUTH_TOKEN` / `sentry-cli login` and `acli` (if using Sentry/Jira CLI).
5. Re-download your local T3 Code voice model (**Settings → Voice → Local Machine → Parakeet Unified English 0.6B**).
