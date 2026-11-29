#!/usr/bin/env bash
set -euo pipefail

# Safely removes ONLY symlinks pointing into this workflow repository.
# Leaves all other skills (e.g., Omarchy built-ins) and personal files untouched.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
REPO_REAL="$(readlink -f "$REPO_DIR")"

DRY_RUN=0
if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=1
fi

log() { printf '[workflow] %s\n' "$*"; }

remove_if_owned() {
  local path="$1"
  [[ -L "$path" ]] || return 0
  local resolved
  resolved="$(readlink -f "$path" 2>/dev/null || true)"
  if [[ "$resolved" == "$REPO_REAL/"* ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      printf '[dry-run] rm %s (pointed to %s)\n' "$path" "$resolved"
    else
      rm "$path"
      log "Removed symlink: $path"
    fi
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

for target_root in "${SKILL_TARGETS[@]}"; do
  [[ -d "$target_root" ]] || continue
  for entry in "$target_root"/*; do
    [[ -e "$entry" || -L "$entry" ]] || continue
    remove_if_owned "$entry"
  done
done

for rule_target in "${RULE_TARGETS[@]}"; do
  remove_if_owned "$rule_target"
done

for ag_profile in "$HOME"/.t3/userdata/providers/antigravity/*/config/GEMINI.md; do
  [[ -L "$ag_profile" ]] || continue
  remove_if_owned "$ag_profile"
done

log "Uninstall complete."
