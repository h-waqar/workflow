#!/usr/bin/env bash
set -euo pipefail

# Exports personal T3 Code settings, provider configs, workflows, and optional
# private directories (e.g., ~/Projects/freelance-ops) into a GPG-encrypted
# portable archive (.tar.gz.gpg) for OS reinstalls or new machines.
#
# By default, sensitive OAuth/token credential stores (like ~/.t3/userdata/secrets
# or ~/.codex/auth.json) are EXCLUDED so you re-authenticate cleanly on a new OS.
# Pass --include-mcp if you also want to include mcp_config.json files inside the
# encrypted archive.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
OUT_DIR="$REPO_DIR/backups"
OUT_FILE=""
RECIPIENT=""
INCLUDE_MCP=0
EXTRA_DIRS=()

usage() {
  cat <<'EOF'
Usage: ./scripts/export-data.sh [options]

Options:
  -o, --output <file>      Output path (default: ./backups/t3-workflow-backup-YYYYMMDD-HHMMSS.tar.gz.gpg)
  -r, --recipient <id>     Encrypt for a GPG key ID/email instead of symmetric passphrase
  --include-mcp            Include mcp_config.json files (encrypted inside archive)
  --extra-dir <path>       Additional private dir to include (repeatable, e.g. ~/Projects/freelance-ops)
  -h, --help               Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -o|--output) OUT_FILE="${2:?Missing output path}"; shift ;;
    -r|--recipient) RECIPIENT="${2:?Missing GPG recipient}"; shift ;;
    --include-mcp) INCLUDE_MCP=1 ;;
    --extra-dir) EXTRA_DIRS+=("${2:?Missing directory path}"); shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
  shift
done

command -v gpg >/dev/null 2>&1 || { echo "Error: gpg is required for encrypted exports." >&2; exit 1; }
command -v tar >/dev/null 2>&1 || { echo "Error: tar is required." >&2; exit 1; }

STAMP="$(date +%Y%m%d-%H%M%S)"
if [[ -z "$OUT_FILE" ]]; then
  mkdir -p "$OUT_DIR"
  OUT_FILE="$OUT_DIR/t3-workflow-backup-${STAMP}.tar.gz.gpg"
else
  mkdir -p "$(dirname -- "$OUT_FILE")"
fi

STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT

HOME_STAGE="$STAGE_DIR/home"
mkdir -p "$HOME_STAGE"
INCLUDED=()

copy_home_rel() {
  local rel="$1"
  local src="$HOME/$rel"
  if [[ -e "$src" ]]; then
    mkdir -p "$HOME_STAGE/$(dirname -- "$rel")"
    cp -a "$src" "$HOME_STAGE/$rel"
    INCLUDED+=("~/$rel")
  fi
}

# 1. T3 Code non-secret configuration, UI/voice preferences, keybindings, themes, workflows
copy_home_rel ".t3/userdata/settings.json"
copy_home_rel ".t3/userdata/client-settings.json"
copy_home_rel ".t3/userdata/desktop-settings.json"
copy_home_rel ".t3/userdata/keybindings.json"
copy_home_rel ".t3/userdata/themes"
copy_home_rel ".t3/workflows"

# 2. Provider lightweight configs (excluding auth/session databases)
copy_home_rel ".codex/config.toml"
copy_home_rel ".config/opencode/opencode.json"
copy_home_rel ".config/opencode/cli.json"
copy_home_rel ".gemini/config/config.json"
copy_home_rel ".local/share/localdev/aliases.json"
copy_home_rel ".local/share/localdev/state.json"

if [[ "$INCLUDE_MCP" -eq 1 ]]; then
  copy_home_rel ".gemini/config/mcp_config.json"
  for ag_mcp in "$HOME"/.t3/userdata/providers/antigravity/*/config/mcp_config.json; do
    [[ -f "$ag_mcp" && -s "$ag_mcp" ]] || continue
    rel="${ag_mcp#"$HOME"/}"
    copy_home_rel "$rel"
  done
fi

# 3. Optional extra private directories (e.g., ~/Projects/freelance-ops)
for dir in "${EXTRA_DIRS[@]}"; do
  abs_dir="$(readlink -f "$dir" 2>/dev/null || true)"
  if [[ -z "$abs_dir" || ! -e "$abs_dir" ]]; then
    echo "Warning: --extra-dir not found, skipping: $dir" >&2
    continue
  fi
  if [[ "$abs_dir" == "$HOME/"* ]]; then
    rel="${abs_dir#"$HOME"/}"
    mkdir -p "$HOME_STAGE/$(dirname -- "$rel")"
    tar -C "$(dirname -- "$abs_dir")" \
      --exclude='node_modules' --exclude='.next' --exclude='.git/objects' \
      -cf - "$(basename -- "$abs_dir")" | tar -C "$HOME_STAGE/$(dirname -- "$rel")" -xf -
    INCLUDED+=("~/$rel")
  else
    echo "Warning: --extra-dir must be inside \$HOME ($HOME): $dir" >&2
  fi
done

# 4. Write manifest
{
  printf '{\n'
  printf '  "createdAt": "%s",\n' "$(date -Is)"
  printf '  "hostname": "%s",\n' "$(hostname)"
  printf '  "os": "%s",\n' "$(uname -srm)"
  printf '  "includeMcp": %s,\n' "$([[ "$INCLUDE_MCP" -eq 1 ]] && echo true || echo false)"
  printf '  "items": [\n'
  for i in "${!INCLUDED[@]}"; do
    comma=","
    [[ "$i" -eq $((${#INCLUDED[@]} - 1)) ]] && comma=""
    printf '    "%s"%s\n' "${INCLUDED[$i]}" "$comma"
  done
  printf '  ]\n'
  printf '}\n'
} > "$STAGE_DIR/manifest.json"

echo "[workflow] Packaging ${#INCLUDED[@]} paths into encrypted archive..."
TMP_TAR="$STAGE_DIR/payload.tar.gz"
tar -C "$STAGE_DIR" -czf "$TMP_TAR" manifest.json home

if [[ -n "$RECIPIENT" ]]; then
  gpg --yes --encrypt --recipient "$RECIPIENT" --output "$OUT_FILE" "$TMP_TAR"
else
  gpg --yes --symmetric --cipher-algo AES256 --output "$OUT_FILE" "$TMP_TAR"
fi

chmod 600 "$OUT_FILE"
echo "[workflow] Encrypted backup created: $OUT_FILE"
echo "[workflow] Store this file safely (USB / encrypted cloud). Never commit it to a public repo."
