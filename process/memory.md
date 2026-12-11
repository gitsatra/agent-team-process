# Memory and handoff

The cost of a fresh session is re-explaining what was already decided. Memory
removes that cost without keeping the whole transcript.

## Location

`.agent/memory/` inside the project:

| File | Holds |
|---|---|
| `decisions.md` | decisions, why, cost if wrong, date |
| `pitfalls.md` | failures and their fixes, so they are not repeated |
| `domain-<name>.md` | domain-specific conventions and gotchas |

Append-only. Never rewrite history to look smarter.

## Entry format

```
## 2026-12-11 — Use SQLite WAL mode
Decision: enable WAL for the local cache.
Why: concurrent readers blocked under load; measured 3x p95 improvement.
Cost if wrong: extra sidecar files; backup must include -wal/-shm.
Evidence: .agent/evidence.md row 14.
```

## What to store

- Decisions that affect future work.
- Recurring failures and the fix that actually worked.
- Domain conventions that are not derivable from the code.
- Where the source of truth lives (links, `path:line`).

## What not to store

- Secrets, tokens, personal data, private URLs.
- Whole transcripts or generated files.
- Speculation presented as fact. Mark estimates.

## Handoff

Write a handoff when context is nearly full, the session ends, or another agent
takes over:

```
Goal: <one line>
Lane: <planned|in_progress|for_review|approved|done>
State: <what is true now, with evidence rows>
Files: <path:line touched>
Next: <the single next action>
Open: <questions and decisions the next agent must not guess>
```

Keep it under a page. The next agent reads `progress.md`, the handoff, and the
registry — not the chat.

## Promotion

A lesson that applies beyond one project is proposed for the core repo
(`docs/` or a process file) and lands with an owner-approved version bump. Do
not fork the global process silently in a project.
