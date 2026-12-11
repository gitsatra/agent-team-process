---
description: Write durable memory and a one-page handoff before the context ends
allowed-tools: Read, Write, Glob
---

Resolve process paths against KIT ROOT (project: `.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory containing `AGENTS.md`).

Write a handoff now, following `skills/handoff-memory/SKILL.md`.

1. Append decisions to `.agent/memory/decisions.md` (date, decision, why, cost
   if wrong, evidence row).
2. Append recurring failures to `.agent/memory/pitfalls.md`.
3. Write `.agent/missions/<slug>/progress.md` or `.agent/HANDOFF.md` with:

   ```
   Goal: <one line>
   Lane: <planned|in_progress|for_review|approved|done>
   State: <what is true now, with evidence rows>
   Files: <path:line touched>
   Next: <the single next action>
   Open: <questions that must not be guessed>
   ```

4. Keep it under one page. No secrets, no transcript.

Return the file path and the "Next" line.
