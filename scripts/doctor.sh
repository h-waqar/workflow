#!/usr/bin/env bash
set -euo pipefail

# Health check for the global T3 Code + multi-provider workflow setup.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
REPO_REAL="$(readlink -f "$REPO_DIR")"
COMMUNITY_DIR="$HOME/.agents/skills"

ok()   { printf '  [OK]   %s\n' "$*"; }
info() { printf '  [INFO] %s\n' "$*"; }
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
  "Antigravity (standalone)|$HOME/.gemini/config/GEMINI.md|$HOME/.gemini|agy"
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

for ag_profile in "$HOME"/.t3/userdata/providers/antigravity/*/config; do
  [[ -d "$ag_profile" ]] || continue
  gfile="$ag_profile/GEMINI.md"
  if [[ -L "$gfile" && "$(readlink -f "$gfile" 2>/dev/null || true)" == "$REPO_REAL/rules/GLOBAL_RULES.md" ]]; then
    ok "Antigravity (T3 profile): $gfile"
  else
    miss "Antigravity (T3 profile): $gfile not linked (run ./scripts/install.sh)"
  fi
done

echo ""
echo "=== 3. Figma MCP Configuration ==="
if grep -q 'mcp\.figma\.com' "$HOME/.config/opencode/opencode.json" 2>/dev/null; then
  oc_status="$( (cd "$REPO_DIR" && opencode mcp list 2>/dev/null) | grep -i figma | head -n 1 || true )"
  if [[ "$oc_status" == *"connected"* ]]; then
    ok "OpenCode: $oc_status (also used by Antigravity via T3 delegation)"
  else
    warn "OpenCode: configured, needs OAuth -> run: opencode mcp auth figma"
  fi
else
  warn "OpenCode: Figma MCP not configured (run ./scripts/install.sh --with-figma-mcp)"
fi

if grep -q 'mcp\.figma\.com' "$HOME/.codex/config.toml" 2>/dev/null; then
  ok "Codex (~/.codex/config.toml)"
else
  info "Codex: Figma MCP not configured (optional: codex mcp add figma --url https://mcp.figma.com/mcp)"
fi

if grep -q 'mcp\.figma\.com' "$HOME/.claude.json" 2>/dev/null; then
  ok "Claude Code (~/.claude.json)"
else
  info "Claude Code: Figma MCP not configured (optional: claude mcp add --scope user --transport http figma https://mcp.figma.com/mcp)"
fi

echo ""
echo "=== 4. T3 Code Integration Checks ==="
if [[ -f "$HOME/.t3/userdata/settings.json" ]]; then
  ok "T3 Code userdata found (~/.t3/userdata/settings.json)"
else
  warn "T3 Code userdata not found at ~/.t3/userdata/settings.json"
fi

if [[ -d "$HOME/.t3/userdata/speech/models" ]] && [[ -n "$(ls -A "$HOME/.t3/userdata/speech/models" 2>/dev/null)" ]]; then
  ok "T3 Code local speech models installed (~/.t3/userdata/speech/models)"
else
  info "T3 Code local speech model not downloaded (optional if using Superwhisper/system dictation)"
fi

for ag_mcp in "$HOME"/.t3/userdata/providers/antigravity/*/config/mcp_config.json; do
  [[ -e "$ag_mcp" ]] || continue
  if [[ -s "$ag_mcp" ]]; then
    warn "Antigravity T3 profile has active MCPs ($ag_mcp) -> select OpenCode or Codex under T3 Settings -> Providers -> Utility models"
  else
    ok "Antigravity T3 profile mcp_config.json is clean (utility text generation enabled)"
  fi
done

echo ""
echo "=== 5. External Tooling & Auth Checks ==="
for tool in git gh node npx jq gpg sentry-cli acli; do
  if command -v "$tool" >/dev/null 2>&1; then
    ok "$tool ($(command -v "$tool"))"
  else
    case "$tool" in
      sentry-cli|acli) warn "$tool not installed (run ./scripts/install.sh --with-clis)" ;;
      *) miss "$tool not installed" ;;
    esac
  fi
done

if gh auth status >/dev/null 2>&1; then
  ok "GitHub auth (gh): authenticated"
else
  warn "GitHub auth (gh): run 'gh auth login'"
fi

if sentry-cli info >/dev/null 2>&1; then
  ok "Sentry auth (sentry-cli): authenticated"
else
  warn "Sentry auth (sentry-cli): run 'sentry-cli login'"
fi

if acli jira auth status >/dev/null 2>&1; then
  ok "Jira auth (acli): authenticated"
else
  warn "Jira auth (acli): run 'acli jira auth login --web'"
fi

echo ""
echo "=== 6. LocalDev LAN *.local Domains (Optional) ==="
if [[ -L "$HOME/.local/bin/localdev" ]] && systemctl --user is-active localdev.service >/dev/null 2>&1; then
  ok "localdev.service (user): active"
  if systemctl is-active caddy.service >/dev/null 2>&1; then
    ok "caddy.service (:80): active"
  else
    warn "caddy.service is not active (run ./scripts/setup-localdev.sh)"
  fi
  if systemctl is-active avahi-daemon.service >/dev/null 2>&1; then
    ok "avahi-daemon (mDNS): active"
  else
    warn "avahi-daemon is not active"
  fi
  if curl -fsS http://127.0.0.1/__localdev/health >/dev/null 2>&1; then
    ok "Caddy -> localdev health check: http://127.0.0.1/__localdev/health"
  else
    warn "Caddy -> localdev health check failed"
  fi
else
  info "localdev LAN *.local router not enabled yet (install with: ./scripts/setup-localdev.sh)"
fi
