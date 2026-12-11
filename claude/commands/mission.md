---
description: Create a mission directory with the owner's words verbatim and stop for approval
argument-hint: <intent>
allowed-tools: Read, Write, Glob
---

Resolve process paths against KIT ROOT (project: `.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory containing `AGENTS.md`).

Create a mission for the intent below. Do not implement it yet.

1. Choose a slug: lowercase, hyphens, ≤ 5 words.
2. Create `.agent/missions/<slug>/` and copy `templates/mission/*.md`.
3. Fill `spec.md`:
   - `## Owner words` — the intent below, verbatim, in a quote block.
   - `## Acceptance` — testable bullets.
   - `## Non-goals` — what this will not do.
4. Leave `plan.md`, `tasks.md`, `progress.md`, `verification.md`, `review.md`,
   `retro.md` as templates; fill only what you know.
5. Set `progress.md` lane to `planned`.
6. Return the mission path and a one-paragraph summary. Ask the owner to
   confirm the spec. Do not start work.

Intent: $ARGUMENTS
