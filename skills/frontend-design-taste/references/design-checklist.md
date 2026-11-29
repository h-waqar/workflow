# Frontend Design Taste QA Checklist

Run this quick audit before declaring any UI task complete.

## Layout & Composition
- [ ] **Above the fold:** Primary headline, value proposition, and main action are immediately clear without scrolling on desktop (`1440x900`) and mobile (`390x844`).
- [ ] **Spacing rhythm:** Consistent spacing scale (e.g., `4 / 8 / 12 / 16 / 24 / 32 / 48 / 64 / 96px`). Section padding clearly exceeds intra-card spacing.
- [ ] **Alignment:** Grids, labels, icons, and baselines align optically; no orphaned single cards or uneven row heights.
- [ ] **No horizontal overflow:** Checked at `390px` mobile width.

## Typography & Color
- [ ] **Readable line length:** Body prose constrained (`max-w-prose` / ~60–70 characters).
- [ ] **Tabular numbers:** Financial figures, metrics, dates, and table columns use `tabular-nums`.
- [ ] **Contrast:** Body text and interactive labels meet WCAG AA contrast against their actual surface.
- [ ] **Disciplined accent:** Primary CTA stands out immediately; secondary actions don't compete visually.

## States & Interactions
- [ ] **Loading:** Skeletons or inline button spinners prevent layout shift.
- [ ] **Empty:** Helpful empty state with a clear next action (not a blank white box).
- [ ] **Error:** Actionable inline error messages with recovery paths.
- [ ] **Keyboard & Focus:** Interactive elements have visible `focus-visible` rings and work via Tab/Enter/Escape.
- [ ] **Motion:** Smooth, subtle (`150–250ms`), respects `prefers-reduced-motion`, zero layout jank.

## Subtraction Pass (Anti-Slop)
- [ ] Removed unnecessary nested cards, redundant borders, and cliché decorative gradients.
- [ ] Copy is concrete, specific, and human—no generic AI buzzwords ("Unlock the power of...", "Seamlessly elevate...").
