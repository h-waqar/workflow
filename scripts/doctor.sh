#!/usr/bin/env bash
set -euo pipefail

# Health check for the global T3 Code + multi-provider workflow setup.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
REPO_REAL="$(readlink -f "$REPO_DIR")"

ok()   { printf '  [OK]   %s\n' "$*"; }
warn() { printf '  [WARN] %s\n' "$*"; }
miss() { printf '  [MISS] %s\n' "$*"; }

echo "=== 1. Skills Symlinks (Global Across Providers) ==="
PROVIDERS=(
  "Antigravity|$HOME/.gemini/config/skills"
  "Claude Code|$HOME/.claude/skills"
  "Codex|$HOME/.codex/skills"
  "OpenCode|$HOME/.config/opencode/skills"
)

expected_skills=()
for d in "$REPO_DIR/skills"/*; do
  [[ -d "$d" && -f "$d/SKILL.md" ]] && expected_skills+=("$(basename -- "$d")")
done

for entry in "${PROVIDERS[@]}"; do
  label="${entry%%|*}"
  dir="${entry#*|}"
  linked=0
  for s in "${expected_skills[@]}"; do
    if [[ -L "$dir/$s" && "$(readlink -f "$dir/$s" 2>/dev/null || true)" == "$REPO_REAL/skills/$s" ]]; then
      linked=$((linked + 1))
    fi
  done
  if [[ "$linked" -eq "${#expected_skills[@]}" ]]; then
    ok "$label: $linked/${#expected_skills[@]} skills linked in $dir"
  else
    warn "$label: $linked/${#expected_skills[@]} skills linked in $dir (run ./scripts/install.sh)"
  fi
done

echo ""
echo "=== 2. Global Rules Symlinks ==="
RULES=(
  "Antigravity|$HOME/.gemini/config/GEMINI.md"
  "Claude Code|$HOME/.claude/CLAUDE.md"
  "Codex|$HOME/.codex/AGENTS.md"
  "OpenCode|$HOME/.config/opencode/AGENTS.md"
)
for entry in "${RULES[@]}"; do
  label="${entry%%|*}"
  file="${entry#*|}"
  if [[ -L "$file" && "$(readlink -f "$file" 2>/dev/null || true)" == "$REPO_REAL/rules/GLOBAL_RULES.md" ]]; then
    ok "$label: $file"
  elif [[ -e "$file" ]]; then
    warn "$label: $file exists but is not linked to this repo"
  else
    miss "$label: $file not linked"
  fi
done

echo ""
echo "=== 3. T3 Code Integration Checks ==="
if [[ -f "$HOME/.t3/userdata/settings.json" ]]; then
  ok "T3 Code userdata found (~/.t3/userdata/settings.json)"
else
  warn "T3 Code userdata not found at ~/.t3/userdata/settings.json"
fi

if [[ -d "$HOME/.t3/userdata/speech/models" ]] && [[ -n "$(ls -A "$HOME/.t3/userdata/speech/models" 2>/dev/null)" ]]; then
  ok "T3 Code local speech models installed (~/.t3/userdata/speech/models)"
else
  warn "No local T3 Code speech model downloaded yet (Settings -> Voice -> Local -> Parakeet 0.6B)"
fi

for ag_mcp in "$HOME"/.t3/userdata/providers/antigravity/*/config/mcp_config.json; do
  [[ -e "$ag_mcp" ]] || continue
  if [[ -s "$ag_mcp" ]]; then
    warn "Antigravity T3 profile has non-empty mcp_config.json ($ag_mcp) -> set another provider for T3 Utility Models"
  else
    ok "Antigravity T3 profile mcp_config.json is clean (utility text generation enabled)"
  fi
done

echo ""
echo "=== 4. External Tooling & Backup CLIs ==="
for tool in git gh node npx jq gpg sentry-cli acli; do
  if command -v "$tool" >/dev/null 2>&1; then
    ok "$tool ($(command -v "$tool"))"
  else
    case "$tool" in
      sentry-cli|acli) warn "$tool not installed (optional; install if using CLI mode for Sentry/Jira)" ;;
      *) miss "$tool not installed" ;;
    esac
  fi
done
