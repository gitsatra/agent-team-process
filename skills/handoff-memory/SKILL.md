---
name: handoff-memory
description: Use when a session ends, context is nearly full, or another agent takes over. Writes durable decisions, pitfalls, and a one-page handoff so the next session starts from state instead of re-deriving it from the chat.
---

# Handoff and memory

## When to use

Context pressure, session end, agent switch, or a decision future work depends
on.

## Workflow

1. Append decisions to `.agent/memory/decisions.md` with:
   date, decision, why, cost if wrong, evidence reference.
2. Append recurring failures to `.agent/memory/pitfalls.md` with the fix that
   actually worked.
3. Write the handoff (under one page):

   ```
   Goal: <one line>
   Lane: <planned|in_progress|for_review|approved|done>
   State: <what is true now, with evidence rows>
   Files: <path:line touched>
   Next: <the single next action>
   Open: <questions the next agent must not guess>
   ```

4. Point at the mission `progress.md` instead of copying it.
5. Prune stale entries; keep the memory useful, not exhaustive.

## What not to store

- Secrets, tokens, personal data, private URLs.
- Whole transcripts or generated files.
- Speculation presented as fact; mark estimates.

## Checklist

- [ ] Decisions have why and cost-if-wrong.
- [ ] Handoff answers goal, state, next, open.
- [ ] Evidence references resolve.
- [ ] No secrets.
- [ ] Under one page.

## Notes

Memory is for the next session, not for the owner's review. The review gets
evidence, not a diary.
