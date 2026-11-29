# Project Rules (`AGENTS.md`)

> Drop this file into the root of any Next.js / React web project and customize the bracketed sections.

## Stack & Commands
- **Framework:** Next.js (App Router) + TypeScript (`strict: true`)
- **Styling:** Tailwind CSS v4 (`@theme` tokens in `src/app/globals.css`)
- **UI Primitives:** `shadcn/ui` (`src/components/ui/`) + `lucide-react`
- **Motion:** `motion/react` (restrained micro-interactions and layout transitions)
- **Package Manager:** `pnpm` (adjust if `npm` or `bun`)

### Required Verification Commands
```bash
pnpm typecheck
pnpm lint
pnpm test
pnpm build
```

## Architecture & Conventions
- Prefer Server Components by default; add `"use client"` only when interactivity, hooks, or Motion animations require it.
- Keep business logic out of React components; isolate data fetching and validation (`zod`) in `src/lib/` or server actions / API routes.
- Never install duplicate UI component libraries when a `shadcn/ui` primitive already exists.

## Frontend Design Direction
- **Figma Design-First Gate:** For new pages, client demos, or major UI redesigns, create/verify the layout in Figma (`figma-design-first` + Figma MCP `https://mcp.figma.com/mcp`) and get explicit approval before writing UI code.
- **Aesthetic:** `[e.g., Editorial Minimalist / Crisp Technical SaaS / Warm Tactile Studio]`
- **Typography:** Display `[e.g., Geist / Plus Jakarta Sans / Instrument Serif]`, Body `[e.g., Geist / Satoshi]`, Mono `[JetBrains Mono]`
- **Color System:** Neutral background/surface tokens + 1 primary brand accent `[#HEX]`. Avoid unrequested rainbow gradients or glassmorphism clutter.
- **Density:** `[Spacious marketing / Balanced app / Dense dashboard]`
- **QA Gate:** Verify desktop (`1440px`) and mobile (`390px`), keyboard focus rings, dark/light contrast (WCAG AA), and empty/loading/error states.

## Git, Branching, Worktrees, Jira & Sentry Workflow
- **Never push directly to `main`.** Always work in an isolated T3 Code worktree on a semantic branch:
  - `feat/<key>-<slug>` | `fix/<key>-<slug>` | `docs/<slug>` | `chore/<slug>` | `refactor/<slug>`
- Use Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`), open a PR, and squash-merge (`--squash --delete-branch`) to keep `main` history linear and clean.
- Reference Jira keys (`PROJ-123`) and Sentry issue IDs in PR descriptions.
- Keep commits atomic and never commit `.env*` files or credentials.
