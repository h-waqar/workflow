---
name: frontend-design-taste
description: >-
  High-craft frontend engineering and anti-slop UI design skill for Next.js, Tailwind CSS v4,
  shadcn/ui, and Motion. Enforces intentional art direction, typography, spacing rhythm,
  accessible primitives, and visual QA. Use whenever designing, building, refactoring, or
  polishing web pages, landing pages, dashboards, or UI components.
---

# Frontend Design Taste & Engineering (`Next.js + Tailwind v4 + shadcn/ui + Motion`)

Build interfaces that look designed by a senior product designer—not generated from generic LLM templates.

## Phase 0: Figma Design-First Check
For new websites, landing pages, client demos, or major redesigns, invoke `figma-design-first` **before writing any UI code**: design/verify in Figma first, get explicit approval, then pull the approved tokens and layout into code. Skip only for minor tweaks/bugfixes or when explicitly instructed to skip Figma.

## Phase 1: Commit to a Design Direction Before Coding
Before writing JSX or CSS, define 4 explicit decisions (either from the project's `AGENTS.md` or tailored to the user's product):
1. **Aesthetic Direction:** Pick *one* coherent lane (e.g., *Editorial Minimalist*, *Crisp Technical Utility*, *Warm Tactile Studio*, *High-Contrast Brutalist*, *Refined Luxury*). Never blend clichés.
2. **Visual Density Dial:**
   - **Landing / Marketing:** Spacious vertical rhythm, 1 clear focal point per viewport, crisp section transitions.
   - **Web App / Dashboard:** Compact, scannable density, aligned numeric columns (`tabular-nums`), clear primary vs. secondary actions.
3. **Color & Surface System:**
   - Define semantic tokens in Tailwind v4 (`@theme` / CSS variables): background, elevated surface, subtle border, primary text, muted text, and **one disciplined primary accent**.
   - Avoid default purple-to-indigo SaaS gradients, neon glows on dark cards, or low-contrast gray-on-gray text.
4. **Typography System:**
   - Choose an intentional pairing (e.g., `Geist` + `JetBrains Mono`, `Plus Jakarta Sans` + `Instrument Serif`, or `Satoshi` / `DM Sans`).
   - Use clear scale contrast: tight tracking (`tracking-tight`) on large display headings, comfortable line-height (`leading-relaxed`) on body copy capped at ~60–70ch.

## Phase 2: Component & Library Discipline
- **shadcn/ui First:** Inspect `components.json` and `src/components/ui/` first. Reuse installed Radix/Base UI primitives and install missing primitives cleanly (`npx shadcn@latest add <component>`) instead of reinventing modals, dropdowns, or popovers.
- **Tailwind CSS v4:** Use clean utility classes and semantic tokens. Avoid arbitrary magic pixels unless aligning optical geometry.
- **Motion (`motion/react`):**
  - Motion must clarify state changes (layout transitions, drawer/dialog entrance, subtle hover/tap feedback), never distract.
  - Prefer short, crisp curves (`150–250ms`, ease-out or spring with no excessive bounce).
  - Respect `prefers-reduced-motion`.
- **Icons & Media:** Use consistent stroke weight (`lucide-react` or Phosphor). Never place decorative filler icons in every single card header if text hierarchy communicates better.

## Phase 3: Anti-Slop Guardrails
Reject these patterns unless explicitly requested:
- Generic centered hero + "Get Started / Learn More" dual buttons + floating 3-column icon-box feature grid.
- Decorative gradient text on every heading.
- Fake metrics, placeholder "Lorem ipsum", or unaligned multi-card heights.
- Missing interactive states (every button, form, table, and route needs hover, focus-visible, disabled, loading, empty, and error states).

## Phase 4: Visual & Technical QA Gate
Before finishing, walk through [references/design-checklist.md](./references/design-checklist.md):
1. Verify TypeScript & lint pass cleanly.
2. Check desktop (`1440px`) and mobile (`390px`) layouts—no horizontal overflow, clipped text, or awkward wrapping.
3. Verify WCAG AA contrast, keyboard navigation, and focus states.
4. Do one final **"subtract before adding"** pass: remove redundant borders, badges, or wrapper boxes that add visual noise.
