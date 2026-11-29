#!/usr/bin/env bash
set -euo pipefail

# Global provider-agnostic installer for https://github.com/h-waqar/workflow
#
# Smart provider detection:
#   - By default, detects which providers are installed on this machine
#     (via CLI binary OR existing config dir) and cleanly skips uninstalled ones.
#   - Pass --all-providers to pre-create symlinks for all 4 providers even
#     before installing their CLIs.
#
# Out-of-the-box setup (--full):
#   1. Symlinks all workflow skills (./skills/*) + community skills (~/.agents/skills/*)
#   2. Symlinks global rules (./rules/GLOBAL_RULES.md) into all active providers
#      INCLUDING T3 Code's isolated Antigravity profile(s)
#   3. Configures official Figma MCP (https://mcp.figma.com/mcp) in OAuth-capable
#      providers (OpenCode, Codex, Claude Code); Antigravity delegates Figma calls
#      to OpenCode inside T3 Code so Antigravity utility models stay active
#   4. Installs Sentry CLI (sentry-cli) & Atlassian CLI (acli) user-locally (no sudo)
#
# Never overwrites unrelated skills (e.g., Omarchy built-ins) and backs up any
# pre-existing non-symlink global rule file before symlinking.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
SKILLS_SRC="$REPO_DIR/skills"
RULES_SRC="$REPO_DIR/rules/GLOBAL_RULES.md"
COMMUNITY_SKILLS_DIR="$HOME/.agents/skills"

DRY_RUN=0
SKIP_RULES=0
WITH_COMMUNITY_SKILLS=0
WITH_FIGMA_MCP=0
WITH_CLIS=0
ALL_PROVIDERS=0

usage() {
  cat <<'EOF'
Usage: ./scripts/install.sh [options]

Options:
  --full                   Complete out-of-the-box install (--with-community-skills --with-figma-mcp --with-clis)
  --with-community-skills  Install community UI skills (shadcn/ui, frontend-design, Impeccable)
  --with-figma-mcp         Configure official Figma MCP (https://mcp.figma.com/mcp) in OAuth-capable providers
  --with-clis              Install sentry-cli and Atlassian acli into user PATH (no sudo)
  --all-providers          Link all 4 providers even if not yet installed on this machine
  --skip-rules             Symlink skills only; leave global rule files untouched
  --dry-run                Print planned actions without modifying anything
  -h, --help               Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --full)
      WITH_COMMUNITY_SKILLS=1
      WITH_FIGMA_MCP=1
      WITH_CLIS=1
      ;;
    --dry-run) DRY_RUN=1 ;;
    --skip-rules) SKIP_RULES=1 ;;
    --with-community-skills) WITH_COMMUNITY_SKILLS=1 ;;
    --with-figma-mcp) WITH_FIGMA_MCP=1 ;;
    --with-clis) WITH_CLIS=1 ;;
    --all-providers) ALL_PROVIDERS=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
  shift
done

log() { printf '[workflow] %s\n' "$*"; }

run_cmd() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '[dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

link_safe() {
  local src="$1"
  local dst="$2"
  local dst_dir
  dst_dir="$(dirname -- "$dst")"

  run_cmd mkdir -p "$dst_dir"

  if [[ -L "$dst" ]]; then
    local current_target
    current_target="$(readlink -f "$dst" 2>/dev/null || true)"
    local expected_target
    expected_target="$(readlink -f "$src")"
    if [[ "$current_target" == "$expected_target" ]]; then
      return 0
    fi
    log "Updating symlink: $dst -> $src"
    run_cmd ln -sfn "$src" "$dst"
  elif [[ -e "$dst" ]]; then
    local backup="${dst}.pre-workflow.$(date +%Y%m%d%H%M%S).bak"
    log "Backing up existing file/dir: $dst -> $backup"
    run_cmd mv "$dst" "$backup"
    log "Linking: $dst -> $src"
    run_cmd ln -s "$src" "$dst"
  else
    log "Linking: $dst -> $src"
    run_cmd ln -s "$src" "$dst"
  fi
}

provider_installed() {
  local name="$1"
  [[ "$ALL_PROVIDERS" -eq 1 ]] && return 0
  case "$name" in
    antigravity)
      command -v agy >/dev/null 2>&1 || [[ -d "$HOME/.gemini" ]] || [[ -d "$HOME/.t3/userdata/providers/antigravity" ]]
      ;;
    claude)
      command -v claude >/dev/null 2>&1 || [[ -d "$HOME/.claude" ]]
      ;;
    codex)
      command -v codex >/dev/null 2>&1 || [[ -d "$HOME/.codex" ]]
      ;;
    opencode)
      command -v opencode >/dev/null 2>&1 || [[ -d "$HOME/.config/opencode" ]]
      ;;
    *) return 1 ;;
  esac
}

merge_json_figma_mcp() {
  local file="$1"
  local jq_expr="$2"
  if ! command -v jq >/dev/null 2>&1; then
    log "Warning: jq not found; cannot auto-merge $file"
    return 0
  fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '[dry-run] merge figma MCP into %s\n' "$file"
    return 0
  fi
  mkdir -p "$(dirname -- "$file")"
  local tmp
  tmp="$(mktemp)"
  if [[ -s "$file" ]]; then
    jq "$jq_expr" "$file" > "$tmp"
  else
    jq -n "$jq_expr" > "$tmp"
  fi
  mv "$tmp" "$file"
  log "Configured Figma MCP in $file"
}

if [[ "$WITH_CLIS" -eq 1 ]]; then
  log "Ensuring Sentry CLI (sentry-cli) and Atlassian CLI (acli) are installed..."
  if ! command -v acli >/dev/null 2>&1; then
    arch="$(uname -m)"
    os="$(uname -s | tr '[:upper:]' '[:lower:]')"
    if [[ "$os" == "linux" && ( "$arch" == "x86_64" || "$arch" == "amd64" ) ]]; then
      run_cmd mkdir -p "$HOME/.local/bin"
      run_cmd curl -fsSL "https://acli.atlassian.com/linux/latest/acli_linux_amd64/acli" -o "$HOME/.local/bin/acli"
      run_cmd chmod +x "$HOME/.local/bin/acli"
      log "Installed acli -> $HOME/.local/bin/acli"
    elif [[ "$os" == "linux" && ( "$arch" == "aarch64" || "$arch" == "arm64" ) ]]; then
      run_cmd mkdir -p "$HOME/.local/bin"
      run_cmd curl -fsSL "https://acli.atlassian.com/linux/latest/acli_linux_arm64/acli" -o "$HOME/.local/bin/acli"
      run_cmd chmod +x "$HOME/.local/bin/acli"
      log "Installed acli -> $HOME/.local/bin/acli"
    else
      log "Note: install acli manually for $os/$arch (https://developer.atlassian.com/cloud/acli/)"
    fi
  else
    log "OK (already installed): acli ($(command -v acli))"
  fi

  if ! command -v sentry-cli >/dev/null 2>&1; then
    if command -v npm >/dev/null 2>&1; then
      run_cmd npm install -g --allow-scripts=@sentry/cli @sentry/cli || log "Warning: sentry-cli install failed"
    else
      log "Warning: npm not found; install sentry-cli from https://docs.sentry.io/cli/installation/"
    fi
  else
    log "OK (already installed): sentry-cli ($(command -v sentry-cli))"
  fi
fi

if [[ "$WITH_COMMUNITY_SKILLS" -eq 1 ]]; then
  if command -v npx >/dev/null 2>&1; then
    log "Installing community frontend skills (shadcn/ui, Anthropic frontend-design, Impeccable)..."
    run_cmd npx -y skills add shadcn-ui/ui -g -y || log "Warning: shadcn-ui/ui skill install skipped or failed"
    run_cmd npx -y skills add anthropics/skills/frontend-design -g -y || log "Warning: frontend-design skill install skipped or failed"
    run_cmd npx -y skills add pbakaus/impeccable -g -y || log "Warning: impeccable skill install skipped or failed"
  else
    log "Warning: npx not found; skipping --with-community-skills"
  fi
fi

# Format: id|Label|skills_dir|rules_file
PROVIDER_SPECS=(
  "antigravity|Antigravity|$HOME/.gemini/config/skills|$HOME/.gemini/config/GEMINI.md"
  "claude|Claude Code|$HOME/.claude/skills|$HOME/.claude/CLAUDE.md"
  "codex|Codex|$HOME/.codex/skills|$HOME/.codex/AGENTS.md"
  "opencode|OpenCode|$HOME/.config/opencode/skills|$HOME/.config/opencode/AGENTS.md"
)

ACTIVE_IDS=()
ACTIVE_SKILL_DIRS=()
ACTIVE_RULE_FILES=()

for spec in "${PROVIDER_SPECS[@]}"; do
  IFS='|' read -r pid label sdir rfile <<< "$spec"
  if provider_installed "$pid"; then
    log "Provider detected: $label"
    ACTIVE_IDS+=("$pid")
    ACTIVE_SKILL_DIRS+=("$sdir")
    ACTIVE_RULE_FILES+=("$rfile")
  else
    log "Skipping $label (not installed; pass --all-providers to pre-link anyway)"
  fi
done

if [[ "${#ACTIVE_SKILL_DIRS[@]}" -eq 0 ]]; then
  log "No installed providers detected. Re-run with --all-providers to pre-create global links."
  exit 0
fi

log "Syncing workflow skills from $SKILLS_SRC..."
for skill_dir in "$SKILLS_SRC"/*; do
  [[ -d "$skill_dir" && -f "$skill_dir/SKILL.md" ]] || continue
  skill_name="$(basename -- "$skill_dir")"
  for target_root in "${ACTIVE_SKILL_DIRS[@]}"; do
    link_safe "$skill_dir" "$target_root/$skill_name"
  done
done

# Propagate community skills installed as real directories in ~/.agents/skills/*
# (e.g., shadcn, impeccable, migrate-radix-to-base, frontend-design) to ALL active providers.
if [[ -d "$COMMUNITY_SKILLS_DIR" ]]; then
  log "Propagating community skills from $COMMUNITY_SKILLS_DIR..."
  for comm_dir in "$COMMUNITY_SKILLS_DIR"/*; do
    [[ ! -L "$comm_dir" && -d "$comm_dir" && -f "$comm_dir/SKILL.md" ]] || continue
    comm_name="$(basename -- "$comm_dir")"
    for target_root in "${ACTIVE_SKILL_DIRS[@]}"; do
      link_safe "$comm_dir" "$target_root/$comm_name"
    done
  done
fi

if [[ "$SKIP_RULES" -eq 0 ]]; then
  log "Syncing global rules from $RULES_SRC..."
  for rule_target in "${ACTIVE_RULE_FILES[@]}"; do
    link_safe "$RULES_SRC" "$rule_target"
  done
  # Also link GEMINI.md into T3 Code's isolated Antigravity profile(s), which
  # symlink skills/ but not GEMINI.md by default.
  for ag_profile in "$HOME"/.t3/userdata/providers/antigravity/*/config; do
    [[ -d "$ag_profile" ]] || continue
    link_safe "$RULES_SRC" "$ag_profile/GEMINI.md"
  done
else
  log "Skipping global rules (--skip-rules)"
fi

if [[ "$WITH_FIGMA_MCP" -eq 1 ]]; then
  log "Configuring official Figma MCP (https://mcp.figma.com/mcp) across OAuth-capable providers..."
  for pid in "${ACTIVE_IDS[@]}"; do
    case "$pid" in
      antigravity)
        log "Note (Antigravity): Remote Figma MCP uses OAuth 2.1, which Antigravity CLI lacks natively."
        log "  Keeping Antigravity T3 mcp_config.json clean (preserves T3 utility models); Antigravity delegates Figma steps to OpenCode."
        ;;
      opencode)
        merge_json_figma_mcp "$HOME/.config/opencode/opencode.json" \
          '.["$schema"] = (.["$schema"] // "https://opencode.ai/config.json") | .mcp = ((.mcp // {}) + {figma: {type: "remote", url: "https://mcp.figma.com/mcp", enabled: true, oauth: {}}})'
        ;;
      codex)
        if command -v codex >/dev/null 2>&1; then
          if ! grep -q '\[mcp_servers\.figma\]' "$HOME/.codex/config.toml" 2>/dev/null; then
            run_cmd codex mcp add figma --url https://mcp.figma.com/mcp || log "Warning: codex mcp add figma failed"
          else
            log "OK (already configured): Figma MCP in ~/.codex/config.toml"
          fi
        fi
        ;;
      claude)
        merge_json_figma_mcp "$HOME/.claude.json" \
          '.mcpServers = ((.mcpServers // {}) + {figma: {type: "http", url: "https://mcp.figma.com/mcp"}})'
        ;;
    esac
  done
fi

log "Done! Run ./scripts/doctor.sh to verify your setup across all providers."
