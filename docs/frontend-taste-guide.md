# Frontend Design Taste & Figma-First Engineering Guide

This guide codifies how to consistently ship **agency-grade web frontends** (Next.js or Astro) with AI coding agents instead of generic "AI slop".

## 1. The Figma Design-First Gate (`Plan → Figma → Approve → Code`)

For any new website, client demo, landing page, or major UI redesign, **do not write UI code first**:
1. **Plan & Design in Figma:** Use Figma AI / Figma Make + the official remote **Figma MCP** (`https://mcp.figma.com/mcp`) to create or inspect desktop (`1440px`) and mobile (`390px`) frames, typography scale, and semantic brand tokens.
2. **Verify & Approve (Hard Stop):** Audit the Figma frames against anti-slop criteria and get explicit user approval before writing components or CSS.
3. **Code Faithfully from Approved Specs:** Pull exact design context, spacing, and variables via Figma MCP into Tailwind CSS v4 `@theme` tokens and `shadcn/ui` primitives.

*(Exemptions: small bugfixes, copy tweaks, backend work, or when the user explicitly says `"skip Figma"`.)*

## 2. Default Modern Frontend Stack

| Category | Library | Notes |
| :--- | :--- | :--- |
| **Design Source** | Figma AI + Official Figma MCP (`https://mcp.figma.com/mcp`) | Single source of truth for approved layouts, spacing, and design tokens. |
| **Framework** | Next.js (App Router) or Astro + TypeScript | Server-first rendering; `"use client"` / client islands only at interactive leaves. |
| **Styling** | Tailwind CSS v4 | Define brand tokens in `@theme` (`globals.css`) rather than hardcoded hex values everywhere. |
| **UI Primitives** | `shadcn/ui` (Radix UI / Base UI) | Owned directly in `src/components/ui/`; accessible keyboard & ARIA behavior out of the box. |
| **Icons** | `lucide-react` (or `@phosphor-icons/react`) | Keep stroke width and sizing consistent across the app. |
| **Motion** | `motion/react` | Restrained `150–250ms` transitions, layout animations, and `prefers-reduced-motion` support. |
| **Forms & Validation** | `react-hook-form` + `zod` | Type-safe validation with clear inline field errors. |
| **Data & Feedback** | `@tanstack/react-table`, `recharts`, `sonner` | Dense scannable dashboards with `tabular-nums` and crisp toasts. |

## 3. Anti-Slop Principles (What Separates Great UI from LLM Defaults)

| Generic AI Slop (Avoid) | Intentional Design Craft (Prefer) |
| :--- | :--- |
| Default Inter font everywhere with weak size contrast | Deliberate font pairing (`Geist` + `JetBrains Mono`, or `Instrument Serif` + `Plus Jakarta Sans`) with tight display tracking (`tracking-tight`). |
| Unprompted purple-blue gradients & glowing dark cards | Clean neutral surfaces, crisp hairline borders, and **one disciplined primary accent**. |
| Identical 3-column icon-in-a-box feature cards | Varied composition (editorial split, asymmetric bento, live UI preview, or clean typography-led rows). |
| Generic copy (*"Elevate your workflow seamlessly"*) | Concrete, domain-specific copy and realistic sample data. |
| Desktop-only happy path | Tested at `1440px` and `390px` with loading skeletons, helpful empty states, and actionable errors. |

## 4. Recommended Skill Stack (Synced Across All Active Providers)
1. **Built into this repo (always linked):**
   - `skills/figma-design-first` — enforces the Figma-first planning & approval gate.
   - `skills/frontend-design-taste` + `references/design-checklist.md` — enforces design craft and QA.
2. **Community additions (`./scripts/install.sh --with-community-skills`):**
   - **`shadcn-ui/ui`** (`shadcn` + `migrate-radix-to-base`): Runs `shadcn info --json` so agents use your project's exact Tailwind/Radix/Base UI setup without hallucinating props.
   - **`anthropics/skills/frontend-design`**: Strong art-direction prompting before coding.
   - **`pbakaus/impeccable`**: Extra critique commands (`polish`, `bolder`, `critique`) and anti-slop audits.
   - Re-running `./scripts/install.sh` automatically propagates installed community skills from `~/.agents/skills/` into **Antigravity, Claude Code, Codex, and OpenCode**.

## 5. The Visual Verification Loop in T3 Code
Never ship CSS blind:
1. Start the project dev server via the `Dev Server` script in `t3.json`.
2. Ask the agent to inspect the live route via T3 Code's `/browser` preview tools at desktop (`1440px`) and mobile (`390px`), comparing against the approved Figma frame.
3. Run one final **subtraction pass**: remove redundant borders, nested boxes, and clutter before opening the PR.
