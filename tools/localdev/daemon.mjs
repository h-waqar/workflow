#!/usr/bin/env node
/**
 * localdev-daemon: Zero-dependency LAN *.local domain router & on-demand auto-waker.
 *
 * Watches ~/Projects for folders matching <name>.local (plus custom aliases in
 * ~/.local/share/localdev/aliases.json), publishes each domain via avahi-publish
 * for zero-config LAN mDNS resolution, and proxies HTTP + WebSockets (HMR) from
 * Caddy (:80 -> 127.0.0.1:4080) to each project's dev server (waking on demand
 * and sleeping after idle timeout) or static files.
 */

import http from "node:http";
import net from "node:net";
import fs from "node:fs";
import path from "node:path";
import os from "node:os";
import crypto from "node:crypto";
import { spawn, execFileSync } from "node:child_process";

const HOME = os.homedir();
const PROJECTS_DIR = process.env.LOCALDEV_PROJECTS_DIR || path.join(HOME, "Projects");
const DATA_DIR = process.env.LOCALDEV_DATA_DIR || path.join(HOME, ".local", "share", "localdev");
const PROXY_HOST = process.env.LOCALDEV_PROXY_HOST || "127.0.0.1";
const PROXY_PORT = Number(process.env.LOCALDEV_PROXY_PORT || 4080);
const DEFAULT_IDLE_MINUTES = Number(process.env.LOCALDEV_IDLE_MINUTES || 30);
const WAKE_TIMEOUT_MS = Number(process.env.LOCALDEV_WAKE_TIMEOUT_MS || 30000);
const STATE_FILE = path.join(DATA_DIR, "state.json");
const ALIASES_FILE = path.join(DATA_DIR, "aliases.json");
const DOMAIN_RE = /^[a-z0-9][a-z0-9-]*\.local$/i;
const PORT_MIN = 4100;
const PORT_MAX = 4899;

const MIME_TYPES = {
  ".html": "text/html; charset=utf-8",
  ".htm": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".js": "application/javascript; charset=utf-8",
  ".mjs": "application/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".webp": "image/webp",
  ".gif": "image/gif",
  ".ico": "image/x-icon",
  ".woff": "font/woff",
  ".woff2": "font/woff2",
  ".ttf": "font/ttf",
  ".txt": "text/plain; charset=utf-8",
  ".xml": "application/xml; charset=utf-8",
  ".pdf": "application/pdf",
};

fs.mkdirSync(DATA_DIR, { recursive: true });

function log(msg) {
  process.stdout.write(`[localdev ${new Date().toISOString()}] ${msg}\n`);
}

function logErr(msg) {
  process.stderr.write(`[localdev ${new Date().toISOString()}] ERROR: ${msg}\n`);
}

function readJsonSafe(file, fallback) {
  try {
    if (!fs.existsSync(file)) return fallback;
    return JSON.parse(fs.readFileSync(file, "utf8"));
  } catch {
    return fallback;
  }
}

function writeJsonAtomic(file, data) {
  const tmp = `${file}.tmp.${process.pid}`;
  fs.writeFileSync(tmp, JSON.stringify(data, null, 2) + "\n", "utf8");
  fs.renameSync(tmp, file);
}

// Persisted deterministic port assignments: { ports: { "abc.local": 4217 } }
const state = readJsonSafe(STATE_FILE, { ports: {} });
if (!state.ports || typeof state.ports !== "object") state.ports = {};

function assignPort(domain) {
  const existing = state.ports[domain];
  if (Number.isInteger(existing) && existing >= PORT_MIN && existing <= PORT_MAX) {
    return existing;
  }
  const used = new Set(Object.values(state.ports));
  const hash = crypto.createHash("sha256").update(domain).digest().readUInt32BE(0);
  const span = PORT_MAX - PORT_MIN + 1;
  let candidate = PORT_MIN + (hash % span);
  for (let i = 0; i < span; i++) {
    const p = PORT_MIN + ((candidate - PORT_MIN + i) % span);
    if (!used.has(p)) {
      state.ports[domain] = p;
      writeJsonAtomic(STATE_FILE, state);
      return p;
    }
  }
  throw new Error("Exhausted localdev port range");
}

function getLanIp() {
  try {
    const out = execFileSync("ip", ["-4", "route", "get", "1.1.1.1"], {
      encoding: "utf8",
      timeout: 2000,
      stdio: ["ignore", "pipe", "ignore"],
    });
    const m = out.match(/\bsrc\s+(\d+\.\d+\.\d+\.\d+)/);
    if (m) return m[1];
  } catch {
    // Fallback below
  }
  const ifaces = os.networkInterfaces();
  for (const entries of Object.values(ifaces)) {
    for (const info of entries || []) {
      if (info.family === "IPv4" && !info.internal) return info.address;
    }
  }
  return "127.0.0.1";
}

function buildRuntimePath() {
  const extra = [
    path.dirname(process.execPath),
    path.join(HOME, ".local", "share", "mise", "shims"),
    path.join(HOME, ".local", "bin"),
    path.join(HOME, ".bun", "bin"),
    "/usr/local/bin",
    "/usr/bin",
    "/bin",
  ];
  const current = (process.env.PATH || "").split(":").filter(Boolean);
  return [...new Set([...extra, ...current])].join(":");
}

const RUNTIME_PATH = buildRuntimePath();

// Active state maps
/** @type {Map<string, any>} */
const routes = new Map();
/** @type {Map<string, { proc: import('node:child_process').ChildProcess, ip: string }>} */
const avahiProcs = new Map();
/** @type {Map<string, { proc: import('node:child_process').ChildProcess, port: number, startedAt: number, lastAccess: number, logs: string[], idleMinutes: number }>} */
const runningProcs = new Map();
/** @type {Map<string, Promise<number>>} */
const wakingPromises = new Map();
/** @type {Map<string, string[]>} */
const lastLogs = new Map();

let currentLanIp = getLanIp();

function inspectProject(domain, dir, overrides = {}) {
  const cfgPath = dir ? path.join(dir, ".localdev.json") : null;
  const projectCfg = cfgPath ? readJsonSafe(cfgPath, {}) : {};
  const merged = { ...projectCfg, ...overrides };

  if (merged.external && Number.isInteger(merged.port)) {
    return {
      domain,
      dir: dir || null,
      kind: "external",
      port: merged.port,
      idleMinutes: merged.idleMinutes || DEFAULT_IDLE_MINUTES,
      config: merged,
    };
  }

  const assignedPort = Number.isInteger(merged.port) ? merged.port : assignPort(domain);
  const pkgPath = dir ? path.join(dir, "package.json") : null;
  const pkg = pkgPath ? readJsonSafe(pkgPath, null) : null;

  if (merged.command || (pkg && pkg.scripts && pkg.scripts.dev)) {
    return {
      domain,
      dir,
      kind: "node-dev",
      port: assignedPort,
      pkg,
      command: merged.command || null,
      idleMinutes: Number(merged.idleMinutes || DEFAULT_IDLE_MINUTES),
      config: merged,
    };
  }

  // Static site detection
  const staticCandidates = [
    merged.staticDir ? path.join(dir, merged.staticDir) : null,
    dir,
    path.join(dir, "dist"),
    path.join(dir, "public"),
    path.join(dir, "out"),
    path.join(dir, "build"),
  ].filter(Boolean);

  for (const cand of staticCandidates) {
    if (fs.existsSync(path.join(cand, "index.html"))) {
      return {
        domain,
        dir,
        kind: "static",
        staticRoot: cand,
        port: assignedPort,
        idleMinutes: DEFAULT_IDLE_MINUTES,
        config: merged,
      };
    }
  }

  return {
    domain,
    dir,
    kind: "empty",
    port: assignedPort,
    idleMinutes: DEFAULT_IDLE_MINUTES,
    config: merged,
  };
}

function stopAvahi(domain) {
  const entry = avahiProcs.get(domain);
  if (!entry) return;
  avahiProcs.delete(domain);
  try {
    entry.proc.kill("SIGTERM");
  } catch {
    // ignore
  }
}

function ensureAvahi(domain, ip) {
  if (!ip || ip === "127.0.0.1") return;
  const existing = avahiProcs.get(domain);
  if (existing && existing.ip === ip && existing.proc.exitCode === null) return;
  stopAvahi(domain);

  const proc = spawn("avahi-publish", ["-a", "-R", domain, ip], {
    stdio: "ignore",
  });
  proc.on("error", (err) => {
    logErr(`avahi-publish failed for ${domain}: ${err.message}`);
  });
  proc.on("exit", () => {
    if (avahiProcs.get(domain)?.proc === proc) {
      avahiProcs.delete(domain);
    }
  });
  avahiProcs.set(domain, { proc, ip });
  log(`mDNS published: ${domain} -> ${ip}`);
}

function stopProjectProcess(domain, reason = "requested") {
  const entry = runningProcs.get(domain);
  if (!entry) return false;
  runningProcs.delete(domain);
  log(`Stopping ${domain} (pid=${entry.proc.pid}, reason=${reason})`);
  try {
    process.kill(-entry.proc.pid, "SIGTERM");
  } catch {
    try {
      entry.proc.kill("SIGTERM");
    } catch {
      // ignore
    }
  }
  setTimeout(() => {
    try {
      process.kill(-entry.proc.pid, "SIGKILL");
    } catch {
      // already gone
    }
  }, 3000).unref();
  return true;
}

function discoverRoutes() {
  const discovered = new Map();

  // 1. Scan ~/Projects/*.local
  if (fs.existsSync(PROJECTS_DIR)) {
    for (const dirent of fs.readdirSync(PROJECTS_DIR, { withFileTypes: true })) {
      if (!dirent.isDirectory() && !dirent.isSymbolicLink()) continue;
      if (!DOMAIN_RE.test(dirent.name)) continue;
      const domain = dirent.name.toLowerCase();
      const fullPath = path.join(PROJECTS_DIR, dirent.name);
      try {
        if (!fs.statSync(fullPath).isDirectory()) continue;
      } catch {
        continue;
      }
      discovered.set(domain, inspectProject(domain, fullPath));
    }
  }

  // 2. Load explicit aliases from ~/.local/share/localdev/aliases.json
  const aliases = readJsonSafe(ALIASES_FILE, {});
  for (const [rawDomain, spec] of Object.entries(aliases)) {
    const domain = rawDomain.toLowerCase();
    if (!DOMAIN_RE.test(domain)) continue;
    if (typeof spec === "number") {
      discovered.set(domain, inspectProject(domain, null, { port: spec, external: true }));
    } else if (spec && typeof spec === "object") {
      const dir = spec.dir ? path.resolve(spec.dir) : null;
      if (dir && !fs.existsSync(dir)) continue;
      discovered.set(domain, inspectProject(domain, dir, spec));
    }
  }

  // Reconcile removals
  for (const oldDomain of [...routes.keys()]) {
    if (!discovered.has(oldDomain)) {
      log(`Route removed: ${oldDomain}`);
      routes.delete(oldDomain);
      stopAvahi(oldDomain);
      stopProjectProcess(oldDomain, "folder removed");
    }
  }

  // Reconcile additions & updates
  currentLanIp = getLanIp();
  for (const [domain, info] of discovered.entries()) {
    routes.set(domain, info);
    ensureAvahi(domain, currentLanIp);
  }
}

function checkPortOpen(port, host = "127.0.0.1", timeoutMs = 400) {
  return new Promise((resolve) => {
    const sock = net.createConnection({ port, host });
    const done = (ok) => {
      sock.removeAllListeners();
      sock.destroy();
      resolve(ok);
    };
    sock.setTimeout(timeoutMs);
    sock.once("connect", () => done(true));
    sock.once("timeout", () => done(false));
    sock.once("error", () => done(false));
  });
}

function detectPackageManager(dir) {
  if (fs.existsSync(path.join(dir, "pnpm-lock.yaml"))) return "pnpm";
  if (fs.existsSync(path.join(dir, "bun.lock")) || fs.existsSync(path.join(dir, "bun.lockb"))) return "bun";
  if (fs.existsSync(path.join(dir, "yarn.lock"))) return "yarn";
  return "npm";
}

function buildDevCommand(route) {
  const { dir, port, pkg, command } = route;
  if (command) {
    const expanded = command.replaceAll("{port}", String(port));
    return { cmd: "bash", args: ["-lc", expanded] };
  }

  const pm = detectPackageManager(dir);
  const devScript = String(pkg?.scripts?.dev || "");
  const deps = { ...(pkg?.dependencies || {}), ...(pkg?.devDependencies || {}) };

  let extraArgs = [];
  if (/\bnext\b/.test(devScript) || deps.next) {
    extraArgs = ["--port", String(port), "--hostname", "127.0.0.1"];
  } else if (/\bastro\b/.test(devScript) || deps.astro) {
    extraArgs = ["--port", String(port), "--host", "127.0.0.1"];
  } else if (/\bvite\b/.test(devScript) || deps.vite) {
    extraArgs = ["--port", String(port), "--host", "127.0.0.1", "--strictPort"];
  } else if (/\bnuxt\b/.test(devScript) || deps.nuxt) {
    extraArgs = ["--port", String(port), "--host", "127.0.0.1"];
  }

  if (pm === "npm") {
    return {
      cmd: "npm",
      args: extraArgs.length ? ["run", "dev", "--", ...extraArgs] : ["run", "dev"],
    };
  }
  if (pm === "pnpm") {
    return {
      cmd: "pnpm",
      args: extraArgs.length ? ["run", "dev", "--", ...extraArgs] : ["run", "dev"],
    };
  }
  if (pm === "yarn") {
    return { cmd: "yarn", args: ["dev", ...extraArgs] };
  }
  return { cmd: "bun", args: ["run", "dev", ...extraArgs] };
}

function appendLog(domain, chunk) {
  const lines = chunk.toString("utf8").split(/\r?\n/).filter(Boolean);
  if (!lines.length) return;
  const buf = lastLogs.get(domain) || [];
  for (const line of lines) {
    buf.push(line);
    if (buf.length > 80) buf.shift();
  }
  lastLogs.set(domain, buf);
  const running = runningProcs.get(domain);
  if (running) running.logs = buf;
}

async function ensureServerRunning(route) {
  const { domain, port } = route;

  if (route.kind === "external") {
    return port;
  }

  // Already running (either spawned by us or started manually on the assigned port)
  const existing = runningProcs.get(domain);
  if (existing && existing.proc.exitCode === null) {
    existing.lastAccess = Date.now();
    if (await checkPortOpen(port)) return port;
  } else if (await checkPortOpen(port)) {
    return port;
  }

  // Deduplicate concurrent wake requests for the same domain
  if (wakingPromises.has(domain)) {
    return wakingPromises.get(domain);
  }

  const wakePromise = (async () => {
    const { cmd, args } = buildDevCommand(route);
    log(`Auto-waking ${domain} in ${route.dir} on port ${port}: ${cmd} ${args.join(" ")}`);
    lastLogs.set(domain, [`$ ${cmd} ${args.join(" ")}`]);

    const proc = spawn(cmd, args, {
      cwd: route.dir,
      detached: true,
      stdio: ["ignore", "pipe", "pipe"],
      env: {
        ...process.env,
        PATH: RUNTIME_PATH,
        PORT: String(port),
        HOST: "127.0.0.1",
        BROWSER: "none",
      },
    });

    const entry = {
      proc,
      port,
      startedAt: Date.now(),
      lastAccess: Date.now(),
      logs: lastLogs.get(domain),
      idleMinutes: route.idleMinutes,
    };
    runningProcs.set(domain, entry);

    let exitedEarly = false;
    let exitInfo = "";

    proc.stdout.on("data", (d) => appendLog(domain, d));
    proc.stderr.on("data", (d) => appendLog(domain, d));
    proc.on("exit", (code, sig) => {
      exitedEarly = true;
      exitInfo = `code=${code} signal=${sig}`;
      if (runningProcs.get(domain)?.proc === proc) {
        runningProcs.delete(domain);
      }
      log(`Process exited for ${domain} (${exitInfo})`);
    });

    const deadline = Date.now() + WAKE_TIMEOUT_MS;
    while (Date.now() < deadline) {
      if (exitedEarly) {
        throw new Error(`Dev server exited before listening (${exitInfo})`);
      }
      if (await checkPortOpen(port, "127.0.0.1", 250)) {
        entry.lastAccess = Date.now();
        log(`Ready: ${domain} -> 127.0.0.1:${port} (${Date.now() - entry.startedAt}ms)`);
        return port;
      }
      await new Promise((r) => setTimeout(r, 150));
    }

    stopProjectProcess(domain, "wake timeout");
    throw new Error(`Timed out after ${WAKE_TIMEOUT_MS / 1000}s waiting for port ${port}`);
  })();

  wakingPromises.set(domain, wakePromise);
  try {
    return await wakePromise;
  } finally {
    wakingPromises.delete(domain);
  }
}

function escapeHtml(s) {
  return String(s)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function renderHtml(res, status, title, bodyHtml) {
  res.writeHead(status, { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-store" });
  res.end(`<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width,initial-scale=1" />
<title>${escapeHtml(title)}</title>
<style>
  :root { color-scheme: dark light; }
  body { font-family: ui-sans-serif, system-ui, -apple-system, sans-serif; margin: 0; padding: 24px; max-width: 820px; margin-inline: auto; line-height: 1.5; background: #0b0d12; color: #e6eaf2; }
  h1 { font-size: 1.35rem; margin: 0 0 6px; letter-spacing: -0.02em; }
  p.sub { color: #94a3b8; margin: 0 0 20px; font-size: 0.92rem; }
  .card { background: #131722; border: 1px solid #242b3d; border-radius: 12px; padding: 14px 16px; margin-bottom: 12px; display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; }
  a.domain { color: #7dd3fc; font-weight: 600; text-decoration: none; font-size: 1.02rem; }
  a.domain:hover { text-decoration: underline; }
  .meta { color: #94a3b8; font-size: 0.82rem; font-family: ui-monospace, monospace; }
  .badge { font-size: 0.75rem; font-weight: 600; padding: 3px 9px; border-radius: 999px; }
  .running { background: #052e16; color: #4ade80; border: 1px solid #166534; }
  .sleeping { background: #1e293b; color: #cbd5e1; border: 1px solid #334155; }
  .static { background: #172554; color: #93c5fd; border: 1px solid #1d4ed8; }
  .empty { background: #3b0764; color: #e9d5ff; border: 1px solid #6b21a8; }
  pre { background: #090b10; border: 1px solid #242b3d; border-radius: 10px; padding: 14px; overflow-x: auto; font-size: 0.82rem; color: #fca5a5; white-space: pre-wrap; }
</style>
</head>
<body>${bodyHtml}</body>
</html>`);
}

function serveStatic(route, req, res) {
  const urlPath = new URL(req.url || "/", `http://${route.domain}`).pathname;
  let rel = decodeURIComponent(urlPath).replace(/^\/+/, "");
  if (!rel) rel = "index.html";
  const resolved = path.resolve(route.staticRoot, rel);
  if (!resolved.startsWith(path.resolve(route.staticRoot))) {
    res.writeHead(403);
    res.end("Forbidden");
    return;
  }
  let target = resolved;
  if (fs.existsSync(target) && fs.statSync(target).isDirectory()) {
    target = path.join(target, "index.html");
  }
  if (!fs.existsSync(target) || !fs.statSync(target).isFile()) {
    renderHtml(res, 404, `404 — ${route.domain}`, `<h1>404 Not Found</h1><p class="sub">${escapeHtml(urlPath)} not found in ${escapeHtml(route.staticRoot)}</p>`);
    return;
  }
  const ext = path.extname(target).toLowerCase();
  res.writeHead(200, { "Content-Type": MIME_TYPES[ext] || "application/octet-stream" });
  fs.createReadStream(target).pipe(res);
}

function proxyHttp(req, res, port, domain) {
  const headers = { ...req.headers };
  headers.host = `localhost:${port}`;
  headers["x-forwarded-host"] = domain;
  headers["x-forwarded-proto"] = "http";

  const upstream = http.request(
    {
      hostname: "127.0.0.1",
      port,
      method: req.method,
      path: req.url,
      headers,
    },
    (upRes) => {
      res.writeHead(upRes.statusCode || 502, upRes.headers);
      upRes.pipe(res);
    }
  );

  upstream.on("error", (err) => {
    if (!res.headersSent) {
      const logs = (lastLogs.get(domain) || []).slice(-30).join("\n");
      renderHtml(
        res,
        502,
        `Upstream Error — ${domain}`,
        `<h1>Could not reach ${escapeHtml(domain)}</h1>
         <p class="sub">Proxy error on 127.0.0.1:${port}: ${escapeHtml(err.message)}</p>
         ${logs ? `<pre>${escapeHtml(logs)}</pre>` : ""}`
      );
    }
  });

  req.pipe(upstream);
}

function getRequestHost(req) {
  const raw = String(req.headers["x-forwarded-host"] || req.headers.host || "").split(",")[0].trim();
  return raw.replace(/:\d+$/, "").toLowerCase();
}

function renderDashboard(res) {
  const items = [...routes.values()].sort((a, b) => a.domain.localeCompare(b.domain));
  const rows = items.length
    ? items
        .map((r) => {
          const isRunning = runningProcs.has(r.domain);
          const badgeClass =
            r.kind === "static"
              ? "static"
              : r.kind === "empty"
                ? "empty"
                : isRunning
                  ? "running"
                  : "sleeping";
          const badgeText =
            r.kind === "static"
              ? "Static"
              : r.kind === "empty"
                ? "No Dev Script"
                : r.kind === "external"
                  ? `External :${r.port}`
                  : isRunning
                    ? `Running :${r.port}`
                    : `Auto-Wake :${r.port}`;
          return `<div class="card">
            <div>
              <a class="domain" href="http://${escapeHtml(r.domain)}">http://${escapeHtml(r.domain)}</a>
              <div class="meta">${escapeHtml(r.dir || `port ${r.port}`)}</div>
            </div>
            <span class="badge ${badgeClass}">${escapeHtml(badgeText)}</span>
          </div>`;
        })
        .join("")
    : `<div class="card"><div><strong>No <code>*.local</code> projects found yet</strong><div class="meta">Create a folder like ${escapeHtml(path.join(PROJECTS_DIR, "abc.local"))}</div></div></div>`;

  renderHtml(
    res,
    200,
    `LocalDev Dashboard — ${os.hostname()}`,
    `<h1>LocalDev LAN Dashboard</h1>
     <p class="sub">Host: <strong>${escapeHtml(os.hostname())}.local</strong> · LAN IP: <strong>${escapeHtml(currentLanIp)}</strong> · Watching <code>${escapeHtml(PROJECTS_DIR)}/*.local</code></p>
     ${rows}`
  );
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url || "/", "http://127.0.0.1");

  // Internal control API
  if (url.pathname === "/__localdev/health") {
    const list = [...routes.values()].map((r) => ({
      domain: r.domain,
      kind: r.kind,
      dir: r.dir,
      port: r.port,
      running: runningProcs.has(r.domain),
      avahiPublished: avahiProcs.has(r.domain),
      lastAccess: runningProcs.get(r.domain)?.lastAccess || null,
    }));
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(
      JSON.stringify(
        {
          ok: true,
          hostname: os.hostname(),
          lanIp: currentLanIp,
          projectsDir: PROJECTS_DIR,
          proxyPort: PROXY_PORT,
          idleMinutes: DEFAULT_IDLE_MINUTES,
          routes: list,
        },
        null,
        2
      )
    );
    return;
  }

  if (url.pathname === "/__localdev/reload" && req.method === "POST") {
    discoverRoutes();
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(JSON.stringify({ ok: true, count: routes.size, lanIp: currentLanIp }));
    return;
  }

  if (url.pathname === "/__localdev/stop" && req.method === "POST") {
    const d = (url.searchParams.get("domain") || "").toLowerCase();
    const stopped = stopProjectProcess(d, "manual stop");
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(JSON.stringify({ ok: true, domain: d, stopped }));
    return;
  }

  if (url.pathname === "/__localdev/logs") {
    const d = (url.searchParams.get("domain") || "").toLowerCase();
    res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
    res.end((lastLogs.get(d) || ["(no logs yet)"]).join("\n") + "\n");
    return;
  }

  const host = getRequestHost(req);
  const route = routes.get(host);

  if (!route) {
    renderDashboard(res);
    return;
  }

  if (route.kind === "static") {
    serveStatic(route, req, res);
    return;
  }

  if (route.kind === "empty") {
    renderHtml(
      res,
      503,
      `${route.domain} — Ready for Code`,
      `<h1>${escapeHtml(route.domain)} is active on your LAN</h1>
       <p class="sub">Folder: <code>${escapeHtml(route.dir)}</code></p>
       <p>Add an <code>index.html</code> (static) or a <code>package.json</code> with a <code>"dev"</code> script (auto-wake on port ${route.port}) and refresh.</p>`
    );
    return;
  }

  try {
    const port = await ensureServerRunning(route);
    proxyHttp(req, res, port, route.domain);
  } catch (err) {
    const logs = (lastLogs.get(route.domain) || []).slice(-40).join("\n");
    renderHtml(
      res,
      502,
      `Failed to start ${route.domain}`,
      `<h1>Auto-wake failed for ${escapeHtml(route.domain)}</h1>
       <p class="sub">${escapeHtml(err.message)}</p>
       ${logs ? `<pre>${escapeHtml(logs)}</pre>` : ""}`
    );
  }
});

// WebSocket upgrade proxying (Next.js Fast Refresh, Astro, Vite HMR)
server.on("upgrade", async (req, clientSocket, head) => {
  const host = getRequestHost(req);
  const route = routes.get(host);
  if (!route || (route.kind !== "node-dev" && route.kind !== "external")) {
    clientSocket.destroy();
    return;
  }
  try {
    const port = await ensureServerRunning(route);
    const upstream = net.connect(port, "127.0.0.1", () => {
      const headerLines = [`${req.method} ${req.url} HTTP/${req.httpVersion}`];
      for (let i = 0; i < req.rawHeaders.length; i += 2) {
        const k = req.rawHeaders[i];
        const v = req.rawHeaders[i + 1];
        if (k.toLowerCase() === "host") {
          headerLines.push(`Host: localhost:${port}`);
        } else {
          headerLines.push(`${k}: ${v}`);
        }
      }
      upstream.write(headerLines.join("\r\n") + "\r\n\r\n");
      if (head && head.length) upstream.write(head);
      upstream.pipe(clientSocket);
      clientSocket.pipe(upstream);
    });
    upstream.on("error", () => clientSocket.destroy());
    clientSocket.on("error", () => upstream.destroy());
  } catch {
    clientSocket.destroy();
  }
});

// Idle reaper: sleep auto-woken dev servers after idleMinutes
setInterval(() => {
  const now = Date.now();
  for (const [domain, entry] of [...runningProcs.entries()]) {
    const idleMs = entry.idleMinutes * 60 * 1000;
    if (now - entry.lastAccess > idleMs) {
      stopProjectProcess(domain, `idle > ${entry.idleMinutes}m`);
    }
  }
}, 60000).unref();

// Watch ~/Projects and aliases file for instant updates
let rescanTimer = null;
function scheduleRescan() {
  if (rescanTimer) clearTimeout(rescanTimer);
  rescanTimer = setTimeout(() => {
    rescanTimer = null;
    discoverRoutes();
  }, 250);
}

if (fs.existsSync(PROJECTS_DIR)) {
  try {
    fs.watch(PROJECTS_DIR, () => scheduleRescan());
  } catch (err) {
    logErr(`fs.watch(${PROJECTS_DIR}) failed: ${err.message}`);
  }
}
try {
  fs.watch(DATA_DIR, (_ev, fname) => {
    if (fname === "aliases.json") scheduleRescan();
  });
} catch {
  // ignore
}

// Watch IP changes via ip monitor + periodic reconcile fallback
let ipMonProc = null;
try {
  ipMonProc = spawn("ip", ["monitor", "address"], { stdio: ["ignore", "pipe", "ignore"] });
  ipMonProc.stdout.on("data", () => scheduleRescan());
  ipMonProc.on("error", () => {
    ipMonProc = null;
  });
} catch {
  ipMonProc = null;
}

setInterval(() => {
  const nextIp = getLanIp();
  if (nextIp !== currentLanIp) {
    log(`LAN IP changed: ${currentLanIp} -> ${nextIp}; republishing mDNS records`);
    currentLanIp = nextIp;
  }
  discoverRoutes();
}, 15000).unref();

function shutdown(sig) {
  log(`Shutting down (${sig})...`);
  if (ipMonProc) {
    try {
      ipMonProc.kill("SIGTERM");
    } catch {
      // ignore
    }
  }
  for (const domain of [...avahiProcs.keys()]) stopAvahi(domain);
  for (const domain of [...runningProcs.keys()]) stopProjectProcess(domain, "daemon shutdown");
  server.close(() => process.exit(0));
  setTimeout(() => process.exit(0), 2000).unref();
}

process.on("SIGINT", () => shutdown("SIGINT"));
process.on("SIGTERM", () => shutdown("SIGTERM"));

discoverRoutes();
server.listen(PROXY_PORT, PROXY_HOST, () => {
  log(`Listening on http://${PROXY_HOST}:${PROXY_PORT} (LAN IP: ${currentLanIp}, projects: ${PROJECTS_DIR})`);
});
