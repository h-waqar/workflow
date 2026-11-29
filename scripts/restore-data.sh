#!/usr/bin/env bash
set -euo pipefail

# Restores personal settings & data from a GPG-encrypted archive created by
# ./scripts/export-data.sh. Automatically backs up any existing target files
# before overwriting.

ARCHIVE=""
DRY_RUN=0
LIST_ONLY=0

usage() {
  cat <<'EOF'
Usage: ./scripts/restore-data.sh <backup.tar.gz.gpg> [options]

Options:
  --list      Decrypt in memory/temp and show manifest + file list only
  --dry-run   Show what would be restored without touching $HOME
  -h, --help  Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list) LIST_ONLY=1 ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "Unknown option: $1" >&2; usage; exit 1 ;;
    *) ARCHIVE="$1" ;;
  esac
  shift
done

if [[ -z "$ARCHIVE" || ! -f "$ARCHIVE" ]]; then
  echo "Error: provide a valid .tar.gz.gpg archive path." >&2
  usage
  exit 1
fi

command -v gpg >/dev/null 2>&1 || { echo "Error: gpg is required." >&2; exit 1; }

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

echo "[workflow] Decrypting $ARCHIVE..."
gpg --decrypt --output "$WORK_DIR/payload.tar.gz" "$ARCHIVE"
tar -C "$WORK_DIR" -xzf "$WORK_DIR/payload.tar.gz"

echo ""
echo "=== Backup Manifest ==="
cat "$WORK_DIR/manifest.json"
echo ""

if [[ "$LIST_ONLY" -eq 1 ]]; then
  echo "=== Archived Files ==="
  (cd "$WORK_DIR/home" && find . -mindepth 1 | sort)
  exit 0
fi

SAFETY_BACKUP="$HOME/.t3-restore-backup-$(date +%Y%m%d-%H%M%S)"
restored=0

while IFS= read -r rel_path; do
  rel="${rel_path#./}"
  src="$WORK_DIR/home/$rel"
  dst="$HOME/$rel"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] restore ~/$rel"
    continue
  fi
  if [[ -e "$dst" ]]; then
    mkdir -p "$SAFETY_BACKUP/$(dirname -- "$rel")"
    cp -a "$dst" "$SAFETY_BACKUP/$rel"
  fi
  mkdir -p "$(dirname -- "$dst")"
  cp -a "$src" "$dst"
  restored=$((restored + 1))
done < <(cd "$WORK_DIR/home" && find . -mindepth 1 -type f | sort)

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "[workflow] Dry run complete. No files were modified."
else
  echo "[workflow] Restored $restored files into $HOME."
  [[ -d "$SAFETY_BACKUP" ]] && echo "[workflow] Pre-existing files backed up to: $SAFETY_BACKUP"
  echo "[workflow] Next: run ./scripts/install.sh and re-authenticate your CLIs/providers."
fi
