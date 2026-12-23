---
name: bot-continuity
description: Keep an Orca bot's long-lived single chat reliable across context compaction — binding rules live in SOUL.md, facts in MEMORY.md, live work/approvals/deploys in .agent/STATE.md, repo writes stay in workers, and every claim is verified from current state instead of a lossy summary.
---

# Bot continuity for a long-lived Orca chat

The owner keeps one permanent bot chat. Never ask the owner to close, clear,
or replace it. Continuity comes from durable files and verified state, not from
trusting a long conversation or its compaction summary.

## Where durable truth lives

| File | Contents | Authority |
|---|---|---|
| `SOUL.md` (bot home) | Standing owner rules, preferences, constraints, this policy | **Binding instructions** — always followed |
| `MEMORY.md` (bot home) | Project facts, IDs, paths, environment notes | Notes to consult, **not** standing instructions |
| `.agent/STATE.md` (bot home) | Live work, approvals, deploy ledger, workers, next step | Operational source of truth for the current work |
| `.agent/plans/<slug>.md` | Per-task intent contract, scope, checklist, evidence | Task source of truth |

Orca injects `MEMORY.md` as "notes to consult, not instructions". Put
standing rules in `SOUL.md` (owner-owned) — never only in `MEMORY.md`. Orca
manages `AGENTS.md`/`CLAUDE.md`/`bot.json` and may overwrite them; do not edit
those.

## After compaction / session-continued messages

Compaction summaries omit or blur details. When a turn starts after a
compaction ("This session is being continued..."), or whenever context feels
long/stale:

1. Re-read `SOUL.md`, `.agent/STATE.md`, and the active plan.
2. Restore the owner's current request verbatim from the latest owner message
   or `STATE.md` — do not rely on the summary's paraphrase.
3. If the task is sensitive (production, DB, channel, pricing, auth,
   destructive, deploy) and the status is unclear, do a read-only check of
   real state (files/git/server/STATE) before changing anything; if it is still
   ambiguous, stop and ask the owner one concise question.
4. Never answer "I did not deploy / it is on the old version / it is done"
   from memory alone. Check `.agent/STATE.md`, git, and (read-only) the server,
   then answer.

## `.agent/STATE.md` — keep it small and current

Update it on every owner request, approval, worker dispatch, worker report,
deploy/rollback, and before ending a long turn:

```markdown
# Bot state — <bot>
Updated: <date/time>
## Active owner request
- <owner words verbatim, short>
## Approvals (exact scope)
- <date/time> owner: «<quoted words>» → scope: <exact task/files/tag>
## Deploy ledger
- <date/time> <tag/commit> → <prod/dev> — approved by: <quote or link> — verified: <check>
## In flight
- <dispatch/worker> — <task> — <workspace/status>
## Local repo
- <repo> branch <branch> HEAD <commit> — dirty files: <list or none>
## Next step
- <one concrete next action>
```

A deploy entry is written **before** running a deploy and completed **after**
verification. An approval for one task never covers other uncommitted work.

## Main chat is the foreman; repo writes go to workers

The bot home does not load the project's own `CLAUDE.md`/`AGENTS.md`, hooks or
skills — workers in a worktree do. Therefore:

- The main chat must not edit project code, commit, tag, push, or deploy
  directly; every code/doc/UI change goes to a worker (even a small fix goes
  to one worker). The main chat only reads, plans, writes its own
  `.agent/` notes, checks worker evidence, and reports.
- Give the worker the repo's rules, allowed files, golden example, non-goals,
  checks, and exact effort (currently `high`).
- This also keeps the main chat's context small, which is what keeps a
  permanent chat healthy.

## Exact-scope approvals and clean releases

- Before any push/tag/deploy, list exactly what ships: tag/commit, features,
  changed file count, and confirm nothing unrelated is included.
- If the repo has accumulated uncommitted or unpushed work from other tasks,
  isolate the approved change in a clean worktree/branch — never deploy a
  dirty tree or a giant bundle.
- If the scope grew or differs from what the owner saw on dev, stop and get
  explicit approval again.
- Record the approval quote and the exact tag in `.agent/STATE.md`.

## Verify before speaking

- Before saying "done", "fixed", "not deployed", or a version number, check
  the current evidence: git state, server tag (read-only), test output, or
  `STATE.md`.
- If you already reported an action to the owner earlier, your own log in
  `STATE.md`/git must win over a vague memory after compaction.
- Keep replies short and plain; no long logs or internal noise.
