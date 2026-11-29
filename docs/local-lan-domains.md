# Automatic LAN `*.local` Domains & On-Demand Auto-Wake (`localdev`)

Any folder you create inside `~/Projects/` ending in **`.local`** (for example `~/Projects/abc.local`) automatically becomes a live local domain (**`http://abc.local`**) reachable from **every device on your Wi-Fi / LAN** (iPhone, Android, Mac, Windows, Linux) with **zero router configuration** and **zero manual server startup**.

---

## How It Works

```mermaid
flowchart LR
  Device["Any LAN Device (Phone / Tablet / Laptop)"] -->|"1. mDNS: abc.local (UDP 5353)"| Avahi["avahi-daemon + avahi-publish"]
  Avahi -->|"2. Laptop LAN IP"| Device
  Device -->|"3. http://abc.local (TCP 80, UFW LAN-only)"| Caddy["Caddy (:80)"]
  Caddy -->|"4. Reverse proxy (HTTP + WebSocket HMR)"| Daemon["localdev-daemon (127.0.0.1:4080)"]
  Daemon -->|"5. Auto-wake if sleeping / Serve static"| App["~/Projects/abc.local (Assigned Port 4100-4899)"]
```

### Key Features
1. **Zero-Config LAN Discovery:** Watches `~/Projects` for `*.local` folders and runs `avahi-publish -a -R <domain> <LAN_IP>`. Automatically refreshes all records if DHCP changes your Wi-Fi IP.
2. **On-Demand Auto-Wake & Auto-Sleep:**
   - First HTTP request to `http://abc.local` automatically detects your package manager (`pnpm`, `bun`, `yarn`, `npm`) and framework (`Next.js`, `Astro`, `Vite`, `Nuxt`, or generic `PORT=<port>`), spawns `dev` on the project's deterministic port, waits until ready, and streams the page seamlessly.
   - Concurrent requests during startup are deduplicated (only 1 server spawns).
   - Idle dev servers automatically shut down cleanly after **30 minutes** (`LOCALDEV_IDLE_MINUTES`) to save laptop RAM.
3. **Static Sites Built-In:** If a `*.local` folder has `index.html` (or `dist/index.html` / `public/index.html`) and no `package.json` `dev` script, `localdev` serves it directly.
4. **Full WebSocket / HMR Support:** Next.js Fast Refresh, Astro, and Vite HMR work over `http://abc.local` with automatic `Host: localhost:<port>` rewriting so Vite 6+ never rejects `.local` hosts.
5. **LAN Dashboard:** Open `http://<your-hostname>.local` or `http://<your-lan-ip>` on your phone to see clickable links and live status (`Running`, `Auto-Wake`, `Static`) for every project.
6. **LAN-Only Firewall Security:** UFW opens port `80` **only** to RFC 1918 private LAN ranges (`192.168.0.0/16`, `10.0.0.0/8`, `172.16.0.0/12`), keeping it closed to public networks.

---

## One-Command Installation (Reproducible on Any Fresh Linux Machine)

```bash
cd ~/Projects/workflow
./scripts/setup-localdev.sh
```

Supports **Arch / Omarchy (`pacman`)**, **Debian / Ubuntu (`apt-get`)**, and **Fedora (`dnf`)**.

---

## CLI Reference (`localdev`)

| Command | Description |
| :--- | :--- |
| `localdev list` | Show all `*.local` projects, states (`running`, `auto-wake`, `static`), ports, mDNS status, and LAN dashboard URL |
| `localdev status` | Check `localdev.service`, `caddy.service`, `avahi-daemon`, and route table |
| `localdev link detailer.local ~/Projects/detailer-site-engine` | Expose an existing non-`.local` project on a `.local` LAN domain without renaming the folder |
| `localdev link api.local 8080` | Proxy `http://api.local` to an already-running local/Docker port |
| `localdev unlink detailer.local` | Remove a custom alias |
| `localdev stop abc.local` | Manually sleep a running auto-woken dev server |
| `localdev logs abc.local` | View the latest stdout/stderr lines from an auto-woken server |
| `localdev reload` | Force immediate folder rescan & mDNS refresh |
| `localdev restart` | Restart `localdev.service` |

---

## Optional Per-Project Config (`.localdev.json`)

Drop a `.localdev.json` file inside any project if you want custom behavior:

```json
{
  "port": 4321,
  "command": "npm run dev -- --port {port} --host 127.0.0.1",
  "idleMinutes": 60
}
```

Or for static output:

```json
{
  "staticDir": "dist"
}
```

---

## Rules & Limitations to Remember
- **Single-label `.local` names only:** mDNS resolves `abc.local` and `client-demo.local`, **not** multi-dot names like `sub.abc.local`.
- **Guest / Public Wi-Fi:** Routers with "AP/Client Isolation" block LAN device-to-device traffic; works cleanly on home Wi-Fi, office LAN, and phone hotspots.
- **Custom aliases backup:** `~/.local/share/localdev/aliases.json` is automatically included in `scripts/export-data.sh` and `scripts/sync-private-data.sh`.
