# UI/UX checklist

Evidence: screenshots or a recorded run. A description is not evidence.

- [ ] Every state exists: empty, loading, error, success, partial data.
- [ ] Keyboard-only path works: tab order, focus visible, no traps, Escape.
- [ ] Labels and roles: inputs labelled, buttons named, images have alt text.
- [ ] Contrast passes for text and meaningful UI (WCAG AA).
- [ ] Responsive at the project's breakpoints; no horizontal scroll.
- [ ] No layout shift after data loads; reserved space for images/skeletons.
- [ ] Long text, long names, and RTL/Arabic do not break layout.
- [ ] Destructive actions confirm and are hard to trigger by accident.
- [ ] Interaction stays responsive; no blocking main-thread work over ~50 ms.
- [ ] Matches existing design tokens and components; no one-off colors.

Common failures: happy-path-only screens, hover-only affordances, unlabeled
icon buttons, modals without focus management, spinners that never stop.

Evidence to attach: before/after screenshot, a11y check output, viewport list.
