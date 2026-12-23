# Plan — <slug>

Status: active · updated <date>

## Owner request (verbatim)

> <Exact words from the owner, in the owner's language. Do not paraphrase.>

## Intent contract

- **Goal:** <one plain sentence of what the owner wants true.>
- **Golden example:** <input → expected output; for money: original price, final price, what is struck through, which fields change.>
- **In scope:** <minimum change.>
- **Non-goals (do not touch):** <pricing/payment/auth/unrelated modules/production data/behavior the owner did not ask to change.>
- **Allowed files / surfaces:** <minimum allowlist; extra file needs foreman approval.>
- **Invariants & reference truth:** <current owner-approved behavior, production state + backup, existing approved tests.>
- **Unknowns:** <anything that could change money, data, production, or UX; ask owner before dispatch if it does.>

## Details and constraints

- <Paths, versions, files, style, data, limits the owner stated.>
- <Anything a worker must know but would not see from the chat.>
- Request budget: each worker targets <=25 requests (normal <=40); batch
  independent tool calls, verify once at the end, and stop with a handoff at
  40 requests / ~140k context or after two failures on the same error. All
  acceptance tests must pass at high effort.
- UI/visual work: include golden before/after and real dev preview evidence
  (`skills/ui-visual-quality`).

## Work packages

| # | Worker / dispatch | Task | Workspace | Done when | Effort |
|---|---|---|---|---|---|
| 1 | <dispatch id / agent> | <atomic deliverable> | <workspace> | <command or artifact> | high |

## Sensitive-change gate (if production, DB, channel, pricing, auth, destructive)

- [ ] High effort for investigation + implementation + verification
- [ ] Read-only pre-state + backup path + 2–3 real before records
- [ ] Before/after table computed and owner approved exact target values
- [ ] Minimal allowed-file diff; rollback path known

## Risks and rollback

- <Risk — mitigation; rollback.>

## Checklist

- [ ] <Deliverable 1> — <command/artifact that proves it>
- [ ] <Deliverable 2> — <command/artifact that proves it>
- [ ] <Owner acceptance criteria covered — how>
