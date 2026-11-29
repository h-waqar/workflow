#!/usr/bin/env bash
set -euo pipefail

# Health check for the global T3 Code + multi-provider workflow setup.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
REPO_REAL="$(readlink -f "$REPO_DIR")"
COMMUNITY_DIR="$HOME/.agents/skills"

ok()   { printf '  [OK]   %s\n' "$*"; }
warn() { printf '  [WARN] %s\n' "$*"; }
skip() { printf '  [SKIP] %s\n' "$*"; }
miss() { printf '  [MISS] %s\n' "$*"; }

echo "=== 1. Skills Symlinks (Global Across Providers) ==="
PROVIDERS=(
  "Antigravity|$HOME/.gemini/config/skills|$HOME/.gemini|agy"
  "Claude Code|$HOME/.claude/skills|$HOME/.claude|claude"
  "Codex|$HOME/.codex/skills|$HOME/.codex|codex"
  "OpenCode|$HOME/.config/opencode/skills|$HOME/.config/opencode|opencode"
)

expected_skills=()
for d in "$REPO_DIR/skills"/*; do
  [[ -d "$d" && -f "$d/SKILL.md" ]] && expected_skills+=("$(basename -- "$d")")
done

community_skills=()
if [[ -d "$COMMUNITY_DIR" ]]; then
  for d in "$COMMUNITY_DIR"/*; do
    [[ ! -L "$d" && -d "$d" && -f "$d/SKILL.md" ]] && community_skills+=("$(basename -- "$d")")
  done
fi

for entry in "${PROVIDERS[@]}"; do
  IFS='|' read -r label dir base_dir bin_name <<< "$entry"
  if [[ ! -d "$base_dir" ]] && ! command -v "$bin_name" >/dev/null 2>&1; then
    skip "$label not installed on this machine"
    continue
  fi
  linked=0
  for s in "${expected_skills[@]}"; do
    if [[ -L "$dir/$s" && "$(readlink -f "$dir/$s" 2>/dev/null || true)" == "$REPO_REAL/skills/$s" ]]; then
      linked=$((linked + 1))
    fi
  done
  comm_linked=0
  for c in "${community_skills[@]}"; do
    if [[ -L "$dir/$c" && "$(readlink -f "$dir/$c" 2>/dev/null || true)" == "$(readlink -f "$COMMUNITY_DIR/$c")" ]]; then
      comm_linked=$((comm_linked + 1))
    fi
  done
  if [[ "$linked" -eq "${#expected_skills[@]}" && "$comm_linked" -eq "${#community_skills[@]}" ]]; then
    ok "$label: $linked/${#expected_skills[@]} workflow + $comm_linked/${#community_skills[@]} community skills in $dir"
  else
    warn "$label: $linked/${#expected_skills[@]} workflow + $comm_linked/${#community_skills[@]} community skills in $dir (run ./scripts/install.sh)"
  fi
done

echo ""
echo "=== 2. Global Rules Symlinks ==="
RULES=(
  "Antigravity|$HOME/.gemini/config/GEMINI.md|$HOME/.gemini|agy"
  "Claude Code|$HOME/.claude/CLAUDE.md|$HOME/.claude|claude"
  "Codex|$HOME/.codex/AGENTS.md|$HOME/.codex|codex"
  "OpenCode|$HOME/.config/opencode/AGENTS.md|$HOME/.config/opencode|opencode"
)
for entry in "${RULES[@]}"; do
  IFS='|' read -r label file base_dir bin_name <<< "$entry"
  if [[ ! -d "$base_dir" ]] && ! command -v "$bin_name" >/dev/null 2>&1; then
    skip "$label not installed"
    continue
  fi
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
