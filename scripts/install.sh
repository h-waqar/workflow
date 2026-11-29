#!/usr/bin/env bash
set -euo pipefail

# Global provider-agnostic installer for this workflow repository.
# Symlinks all skills and global rules across:
#   - Antigravity (~/.gemini/config/skills & ~/.gemini/config/GEMINI.md)
#   - Claude Code (~/.claude/skills & ~/.claude/CLAUDE.md)
#   - Codex       (~/.codex/skills & ~/.codex/AGENTS.md)
#   - OpenCode    (~/.config/opencode/skills & ~/.config/opencode/AGENTS.md)
#
# Preserves existing unrelated skills (e.g., Omarchy built-ins) and backs up
# any pre-existing non-symlink global rule file before symlinking.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
SKILLS_SRC="$REPO_DIR/skills"
RULES_SRC="$REPO_DIR/rules/GLOBAL_RULES.md"

DRY_RUN=0
SKIP_RULES=0
WITH_COMMUNITY_SKILLS=0

usage() {
  cat <<'EOF'
Usage: ./scripts/install.sh [options]

Options:
  --dry-run                Print planned actions without modifying anything
  --skip-rules             Symlink skills only; leave global rule files untouched
  --with-community-skills  Also install optional community frontend skills via npx skills
  -h, --help               Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --skip-rules) SKIP_RULES=1 ;;
    --with-community-skills) WITH_COMMUNITY_SKILLS=1 ;;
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
      log "OK (already linked): $dst -> $src"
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

SKILL_TARGETS=(
  "$HOME/.gemini/config/skills"
  "$HOME/.claude/skills"
  "$HOME/.codex/skills"
  "$HOME/.config/opencode/skills"
)

RULE_TARGETS=(
  "$HOME/.gemini/config/GEMINI.md"
  "$HOME/.claude/CLAUDE.md"
  "$HOME/.codex/AGENTS.md"
  "$HOME/.config/opencode/AGENTS.md"
)

log "Installing workflow skills from $SKILLS_SRC"
for skill_dir in "$SKILLS_SRC"/*; do
  [[ -d "$skill_dir" && -f "$skill_dir/SKILL.md" ]] || continue
  skill_name="$(basename -- "$skill_dir")"
  for target_root in "${SKILL_TARGETS[@]}"; do
    link_safe "$skill_dir" "$target_root/$skill_name"
  done
done

if [[ "$SKIP_RULES" -eq 0 ]]; then
  log "Installing global rules from $RULES_SRC"
  for rule_target in "${RULE_TARGETS[@]}"; do
    link_safe "$RULES_SRC" "$rule_target"
  done
else
  log "Skipping global rules (--skip-rules)"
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

log "Done! Run ./scripts/doctor.sh to verify your setup across all providers."
