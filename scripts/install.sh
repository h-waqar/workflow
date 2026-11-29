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
# Syncs:
#   1. All repository skills (./skills/*)
#   2. Any installed community skills in ~/.agents/skills/* (e.g., shadcn, impeccable)
#   3. Global rules (./rules/GLOBAL_RULES.md)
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
ALL_PROVIDERS=0

usage() {
  cat <<'EOF'
Usage: ./scripts/install.sh [options]

Options:
  --dry-run                Print planned actions without modifying anything
  --skip-rules             Symlink skills only; leave global rule files untouched
  --with-community-skills  Also install optional community frontend skills via npx skills
  --all-providers          Link all 4 providers even if not yet installed on this machine
  -h, --help               Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --skip-rules) SKIP_RULES=1 ;;
    --with-community-skills) WITH_COMMUNITY_SKILLS=1 ;;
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

ACTIVE_SKILL_DIRS=()
ACTIVE_RULE_FILES=()

for spec in "${PROVIDER_SPECS[@]}"; do
  IFS='|' read -r pid label sdir rfile <<< "$spec"
  if provider_installed "$pid"; then
    log "Provider detected: $label"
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
    # Skip symlinks (e.g., OS/Omarchy built-ins) and only propagate real installed skill directories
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
else
  log "Skipping global rules (--skip-rules)"
fi

log "Done! Run ./scripts/doctor.sh to verify your setup across all providers."
