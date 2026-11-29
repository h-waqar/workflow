---
name: figma-design-first
description: >-
  Enforces a Figma-first design workflow using the official Figma MCP (https://mcp.figma.com/mcp)
  and Figma AI during the planning phase. Whenever work involves new website designs, landing
  pages, redesigns, or major UI layouts, design and verify in Figma first, get explicit user
  approval, and only then implement in code matching Figma tokens and layout. Use before coding
  any significant frontend/design task.
---

# Figma Design-First Gate (Plan -> Figma -> Approve -> Code)

Never jump straight into writing UI code for a new page, client demo, or visual redesign. Lock the visual direction in **Figma** first so iterations are cheap and the final code matches an approved design.

## When This Gate Applies
- **REQUIRED:** New websites, client demo sites, landing pages, redesigns, new multi-section pages, or major layout/brand changes.
- **EXEMPT (go straight to code):** Small bugfixes, copy edits, backend/API logic, or when the user explicitly says *"skip Figma"*.

## Phase 1: Design & Plan in Figma (No UI Code Yet)
1. **Access Figma MCP (`https://mcp.figma.com/mcp`):**
   - **OpenCode / Claude Code / Codex:** Use the connected `figma` MCP tools directly (OAuth 2.1 supported natively; authenticate once via `opencode mcp auth figma`, `codex mcp login figma`, or `/plugin`).
   - **Antigravity inside T3 Code:** Because Antigravity CLI does not support interactive OAuth 2.1 for `mcp.figma.com` directly, **delegate Figma MCP inspection/token extraction to `opencode`** via T3 Code's `delegate_task` (`target: { providerInstanceId: "opencode", model: "opencode/beam-free" }` or another available OpenCode model from `orchestrator_capabilities`). This keeps Antigravity's `mcp_config.json` clean so T3 Code utility models remain active while giving full live Figma MCP access.
   - **Fallback (no MCP connected):** Work with the Figma link, exported tokens, or screenshots shared by the user.
2. **Define Design Specs in Figma:**
   - Desktop (`1440px`) and mobile (`390px`) frame composition.
   - Typography pairing & scale, surface hierarchy, and disciplined brand accent tokens.
   - Core sections, CTAs, and interactive states (hover, empty, loading, form states).

## Phase 2: Verification & Explicit Approval Gate (HARD STOP)
Before creating or editing UI source files:
1. Share the Figma frame/node link (and key token summary: fonts, colors, spacing, sections) with the user.
2. Audit the design against anti-slop principles (`frontend-design-taste`): clear hierarchy, authentic copy, no generic AI gradients/card clutter, clean mobile stacking.
3. **Wait for explicit user approval** (e.g., *"approved, code it"*). Do not start implementing UI code before approval.

## Phase 3: Implement Faithfully from Approved Figma Frame
Once approved:
1. Pull design context, tokens, spacing, and assets via Figma MCP (directly or via OpenCode delegation) or the approved spec.
2. Map Figma variables cleanly into Tailwind CSS v4 `@theme` tokens and reuse `shadcn/ui` primitives + restrained `motion/react` (or the project's framework, e.g., Astro/Next.js).
3. Load `frontend-design-taste` for implementation discipline and run a side-by-side visual QA check (desktop `1440px` + mobile `390px`) against the approved Figma frame before opening a PR.
