#!/usr/bin/env bash
set -euo pipefail

# Installs and configures automatic ~/Projects/*.local LAN domains + on-demand
# dev server auto-wake on Linux (Arch/Omarchy, Debian/Ubuntu, Fedora).
#
# What this sets up:
#   1. Caddy (:80 -> 127.0.0.1:4080) with HTTP + WebSocket (HMR) proxying
#   2. Avahi mDNS daemon (publishes every ~/Projects/<name>.local on your LAN)
#   3. LAN-only UFW firewall rules (TCP 80 from RFC1918 private subnets + UDP 5353)
#   4. User systemd service (~/.config/systemd/user/localdev.service)
#   5. `localdev` CLI symlinked at ~/.local/bin/localdev

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
LOCALDEV_DIR="$REPO_DIR/tools/localdev"
PROJECTS_DIR="${LOCALDEV_PROJECTS_DIR:-$HOME/Projects}"
SUDO_PASS_FILE=""
SKIP_SYSTEM=0

usage() {
  cat <<'EOF'
Usage: ./scripts/setup-localdev.sh [options]

Options:
  --projects-dir <path>      Directory to watch for *.local projects (default: ~/Projects)
  --skip-system              Skip system-level setup (Caddy, Avahi, UFW); only install user service & CLI
  --sudo-pass-file <file>    Read sudo password from file (for non-interactive agent setup)
  -h, --help                 Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --projects-dir) PROJECTS_DIR="${2:?Missing path}"; shift ;;
    --skip-system) SKIP_SYSTEM=1 ;;
    --sudo-pass-file) SUDO_PASS_FILE="${2:?Missing file}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
  shift
done

log() { printf '[localdev-setup] %s\n' "$*"; }

run_sudo() {
  if [[ -n "$SUDO_PASS_FILE" ]]; then
    sudo -S -p '' "$@" < "$SUDO_PASS_FILE"
  else
    sudo "$@"
  fi
}

chmod +x "$LOCALDEV_DIR/daemon.mjs" "$LOCALDEV_DIR/localdev"

NODE_BIN="$(command -v node || true)"
[[ -n "$NODE_BIN" ]] || { echo "Error: node is required on PATH." >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "Error: jq is required on PATH." >&2; exit 1; }

if [[ "$SKIP_SYSTEM" -eq 0 ]]; then
  # 1. Install caddy and avahi-publish if missing
  need_caddy=0
  need_avahi=0
  command -v caddy >/dev/null 2>&1 || need_caddy=1
  command -v avahi-publish >/dev/null 2>&1 || need_avahi=1

  if [[ "$need_caddy" -eq 1 || "$need_avahi" -eq 1 ]]; then
    log "Installing missing system packages (caddy=$need_caddy, avahi=$need_avahi)..."
    if command -v pacman >/dev/null 2>&1; then
      pkgs=()
      [[ "$need_caddy" -eq 1 ]] && pkgs+=(caddy)
      [[ "$need_avahi" -eq 1 ]] && pkgs+=(avahi nss-mdns)
      run_sudo pacman -S --needed --noconfirm "${pkgs[@]}"
    elif command -v apt-get >/dev/null 2>&1; then
      pkgs=()
      [[ "$need_caddy" -eq 1 ]] && pkgs+=(caddy)
      [[ "$need_avahi" -eq 1 ]] && pkgs+=(avahi-daemon avahi-utils libnss-mdns)
      run_sudo apt-get update -y
      run_sudo apt-get install -y "${pkgs[@]}"
    elif command -v dnf >/dev/null 2>&1; then
      pkgs=()
      [[ "$need_caddy" -eq 1 ]] && pkgs+=(caddy)
      [[ "$need_avahi" -eq 1 ]] && pkgs+=(avahi avahi-tools nss-mdns)
      run_sudo dnf install -y "${pkgs[@]}"
    else
      echo "Unsupported package manager. Install caddy and avahi manually, then re-run with --skip-system." >&2
      exit 1
    fi
  else
    log "OK: caddy and avahi-publish already installed."
  fi

  # 2. Configure /etc/caddy/Caddyfile safely
  if [[ -f /etc/caddy/Caddyfile ]] && ! cmp -s "$LOCALDEV_DIR/Caddyfile.template" /etc/caddy/Caddyfile; then
    backup="/etc/caddy/Caddyfile.pre-localdev.$(date +%Y%m%d%H%M%S).bak"
    log "Backing up existing /etc/caddy/Caddyfile -> $backup"
    run_sudo cp /etc/caddy/Caddyfile "$backup"
  fi
  run_sudo install -d -m 755 /etc/caddy
  run_sudo install -m 644 "$LOCALDEV_DIR/Caddyfile.template" /etc/caddy/Caddyfile
  run_sudo caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile

  # 3. Enable & start avahi-daemon and caddy
  run_sudo systemctl enable --now avahi-daemon.service
  run_sudo systemctl enable --now caddy.service
  run_sudo systemctl reload-or-restart caddy.service

  # 4. Configure LAN-only UFW rules (private RFC1918 subnets only; never public WAN)
  if command -v ufw >/dev/null 2>&1; then
    if run_sudo ufw status | grep -q "Status: active"; then
      log "Applying LAN-only UFW firewall rules (TCP 80 from RFC1918 subnets + UDP 5353 mDNS)..."
      for subnet in 192.168.0.0/16 10.0.0.0/8 172.16.0.0/12; do
        run_sudo ufw allow from "$subnet" to any port 80 proto tcp comment "localdev LAN HTTP"
      done
      run_sudo ufw allow 5353/udp comment "localdev mDNS"
    else
      log "UFW installed but inactive; skipping firewall rules."
    fi
  fi
fi

# 5. Symlink CLI into ~/.local/bin/localdev
mkdir -p "$HOME/.local/bin" "$PROJECTS_DIR" "$HOME/.local/share/localdev"
ln -sfn "$LOCALDEV_DIR/localdev" "$HOME/.local/bin/localdev"
log "Linked CLI: $HOME/.local/bin/localdev -> $LOCALDEV_DIR/localdev"

# 6. Install & enable systemd user service
SERVICE_DIR="$HOME/.config/systemd/user"
SERVICE_FILE="$SERVICE_DIR/localdev.service"
mkdir -p "$SERVICE_DIR"

NODE_DIR="$(dirname -- "$NODE_BIN")"
RUNTIME_PATH="${NODE_DIR}:${HOME}/.local/share/mise/shims:${HOME}/.local/bin:${HOME}/.bun/bin:/usr/local/bin:/usr/bin:/bin"

sed \
  -e "s|__NODE_BIN__|${NODE_BIN}|g" \
  -e "s|__DAEMON_PATH__|${LOCALDEV_DIR}/daemon.mjs|g" \
  -e "s|__PROJECTS_DIR__|${PROJECTS_DIR}|g" \
  -e "s|__RUNTIME_PATH__|${RUNTIME_PATH}|g" \
  "$LOCALDEV_DIR/localdev.service.template" > "$SERVICE_FILE"

systemctl --user daemon-reload
systemctl --user enable --now localdev.service
systemctl --user restart localdev.service
sleep 1

# 7. Verify end-to-end health through Caddy (:80 -> 127.0.0.1:4080)
if curl -fsS http://127.0.0.1/__localdev/health >/dev/null 2>&1; then
  log "SUCCESS: Caddy (:80) -> localdev-daemon (:4080) is healthy!"
else
  log "WARNING: http://127.0.0.1/__localdev/health did not respond yet; check 'systemctl --user status localdev.service' and 'systemctl status caddy.service'."
fi

"$HOME/.local/bin/localdev" status
