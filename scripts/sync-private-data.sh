#!/usr/bin/env bash
set -euo pipefail

# Syncs non-secret personal settings, T3 Code configs/workflows, and optional
# private freelance-ops data with a SEPARATE PRIVATE Git repository.
#
# Never point this at a public GitHub repository.
#
# Usage:
#   ./scripts/sync-private-data.sh push --repo ~/Projects/workflow-data [--extra-dir ~/Projects/freelance-ops]
#   ./scripts/sync-private-data.sh pull --repo ~/Projects/workflow-data

MODE="${1:-}"
shift || true

DATA_REPO=""
EXTRA_DIRS=()
COMMIT_MSG="sync: $(hostname) $(date +%Y-%m-%d_%H:%M)"

usage() {
  cat <<'EOF'
Usage:
  ./scripts/sync-private-data.sh push --repo <private-git-repo-dir> [--extra-dir <path>]...
  ./scripts/sync-private-data.sh pull --repo <private-git-repo-dir>

Notes:
  - Target repo MUST be a private Git repository.
  - Auth tokens, secrets/, *.env, *.key, and mcp_config.json are intentionally excluded.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo) DATA_REPO="${2:?Missing --repo path}"; shift ;;
    --extra-dir) EXTRA_DIRS+=("${2:?Missing --extra-dir path}"); shift ;;
    -m|--message) COMMIT_MSG="${2:?Missing message}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
  shift
done

if [[ "$MODE" != "push" && "$MODE" != "pull" ]]; then
  usage
  exit 1
fi

if [[ -z "$DATA_REPO" || ! -d "$DATA_REPO/.git" ]]; then
  echo "Error: --repo must point to an initialized PRIVATE git repository." >&2
  exit 1
fi

NON_SECRET_FILES=(
  ".t3/userdata/settings.json"
  ".t3/userdata/client-settings.json"
  ".t3/userdata/desktop-settings.json"
  ".t3/userdata/keybindings.json"
  ".codex/config.toml"
  ".config/opencode/opencode.json"
  ".gemini/config/config.json"
  ".local/share/localdev/aliases.json"
  ".local/share/localdev/state.json"
)

if [[ "$MODE" == "push" ]]; then
  mkdir -p "$DATA_REPO/home"
  for rel in "${NON_SECRET_FILES[@]}"; do
    if [[ -f "$HOME/$rel" ]]; then
      mkdir -p "$DATA_REPO/home/$(dirname -- "$rel")"
      cp -a "$HOME/$rel" "$DATA_REPO/home/$rel"
    fi
  done
  if [[ -d "$HOME/.t3/workflows" ]]; then
    mkdir -p "$DATA_REPO/home/.t3"
    cp -a "$HOME/.t3/workflows" "$DATA_REPO/home/.t3/"
  fi
  for dir in "${EXTRA_DIRS[@]}"; do
    abs_dir="$(readlink -f "$dir" 2>/dev/null || true)"
    [[ -d "$abs_dir" && "$abs_dir" == "$HOME/"* ]] || continue
    rel="${abs_dir#"$HOME"/}"
    mkdir -p "$DATA_REPO/home/$(dirname -- "$rel")"
    tar -C "$(dirname -- "$abs_dir")" \
      --exclude='.git' --exclude='node_modules' --exclude='.env*' --exclude='*.key' --exclude='*.pem' \
      -cf - "$(basename -- "$abs_dir")" | tar -C "$DATA_REPO/home/$(dirname -- "$rel")" -xf -
  done

  (
    cd "$DATA_REPO"
    git add -A
    if git diff --cached --quiet; then
      echo "[workflow] No changes to sync."
    else
      git commit -m "$COMMIT_MSG"
      if git remote get-url origin >/dev/null 2>&1; then
        git push
        echo "[workflow] Pushed private state to origin."
      else
        echo "[workflow] Committed locally in $DATA_REPO (add a PRIVATE git remote to push)."
      fi
    fi
  )
else
  (
    cd "$DATA_REPO"
    git remote get-url origin >/dev/null 2>&1 && git pull --ff-only
  )
  if [[ ! -d "$DATA_REPO/home" ]]; then
    echo "Error: $DATA_REPO/home not found." >&2
    exit 1
  fi
  while IFS= read -r rel_path; do
    rel="${rel_path#./}"
    mkdir -p "$HOME/$(dirname -- "$rel")"
    cp -a "$DATA_REPO/home/$rel" "$HOME/$rel"
  done < <(cd "$DATA_REPO/home" && find . -mindepth 1 -type f | sort)
  echo "[workflow] Pulled private state into $HOME."
fi
