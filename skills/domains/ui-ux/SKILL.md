---
name: ui-ux
description: Use for interface work — layout, states, accessibility, responsiveness, and visual consistency. Carries the UI/UX quality checklist and the evidence required before delivery.
---

Resolve process paths against KIT ROOT (project: `.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory containing `AGENTS.md`).

# UI/UX domain skill

## When to use

Any change to a screen, component, interaction, or visual state.

## Workflow

1. Read `process/domains/ui-ux.md`.
2. Enumerate every state before coding: empty, loading, error, success, partial.
3. Implement with existing design tokens/components; no one-off styles.
4. Check keyboard path, focus, labels, contrast.
5. Check breakpoints and long/RTL text.
6. Capture evidence: before/after screenshots, a11y output, viewport list.
7. Request independent review. For Telegram bots, replies, product/channel
   posts and any user-visible message layout, also load
   `skills/ui-visual-quality` (RTL, clickable links, spacing, real dev preview).

## Evidence required

- Screenshots of every state, desktop and mobile, light and dark where
  relevant.
- Accessibility check output if the project has one.
- A note for anything not verifiable (for example, a device not available).

## Checklist

- [ ] States complete.
- [ ] Keyboard and focus work.
- [ ] Contrast and labels pass.
- [ ] Responsive; no horizontal scroll; no layout shift.
- [ ] Long text and RTL do not break.
- [ ] Destructive actions confirm.
- [ ] Design tokens respected.

## Notes

"Looks fine" is not evidence. A screenshot you did not take is a claim you
cannot make.
