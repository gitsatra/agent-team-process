---
name: scope-guard
description: Prevent misunderstanding and scope creep on owner tasks — write an intent contract with non-goals and golden examples, stop on ambiguity/contradiction, and gate sensitive changes (production, pricing/payments, data, auth). Use before any non-trivial task or risky change.
---

# Scope guard

Use before any non-trivial task, especially when money/pricing, production
data/deployments, auth/security, destructive operations, or a bug report about
existing behavior is involved.

## 1. Intent contract (before code or dispatch)

Write the contract into the plan or task notes, keeping owner words verbatim:

- **Owner goal:** verbatim quote + one plain sentence of what they want true.
- **Golden example:** concrete input → expected output. For prices/discounts
  write exact original price, final price, what is struck through, and which
  fields change. Compute with code or a calculator, never mentally.
- **In scope:** the minimum change needed. List allowed files/paths for the
  worker; anything else is out of bounds without foreman approval.
- **Non-goals:** things that must NOT change — pricing/payment math, unrelated
  modules, production data, existing behavior the owner did not ask to change.
- **Invariants and reference truth:** existing behavior that must stay
  identical, grounded in owner words, current production state + backup, or
  existing owner-approved tests. Current owner-approved behavior is the
  reference, not a bug.
- **Unknowns:** every assumption that could alter money, data, production, or
  user-visible behavior.
- **Checks:** exact commands and the owner's golden example; tests written
  from the contract before implementation.

If an unknown could change money, production, or irreversible behavior, STOP
and ask the owner one concise question with concrete options. Never implement
a guessed business rule.

## 2. Scope discipline

- Fix only what the owner asked. Do not "fix" adjacent bugs, refactor
  pricing/billing/auth/schemas, or redesign UI/format on your own.
- If an investigation calls existing owner-approved behavior a bug, report the
  facts and ask before changing it.
- A dev/test result proves rendering or test behavior only. It never defines
  production rules. If dev differs from production/backup, surface the
  conflict and wait for the owner's decision.
- If a worker needs a file outside the allowed list, it stops and asks; no
  silent scope expansion.
- One coherent task per worker. If scope grows or the task cannot finish within
  one context window, stop and report so the foreman splits it. After any
  context compaction, re-read the contract, non-goals, and allowed files before
  editing.
- Approval is exact-scope: it covers only the task, files/features and version
  the owner was shown and named. Before push/tag/deploy, list exactly what
  ships; never bundle other uncommitted/unpushed work from the repo or a dirty
  tree. If scope grew, stop and ask again.
- UI/visual/Telegram/channel changes need a real rendered dev/test preview
  (screenshot or safe test-channel message) and the owner's approval before
  production; follow `skills/ui-visual-quality`.

## 3. Sensitive-change gate

Applies to production data/DB/channel/service changes, deployments/restores,
pricing/payments/discounts/billing, auth/security, and destructive operations.
All must be true before execution:

1. Effort is **high** for investigation, implementation, and verification (see
   `effort-policy`).
2. Read-only pre-state captured: backup path, 2–3 real records with exact
   current values, and the files being replaced.
3. Before/after table for those real records computed from the owner-approved
   rule. If any observed number differs from expectation — including
   "unchanged" when a change was expected — treat it as a contradiction and
   stop before reporting done.
4. Owner explicitly approved the exact target values/scope, not just "fix it".
   Never infer production scope from a dev test or from approval of a dev
   sample.
5. Minimal deployment: only allowed files; preserve unrelated local/server
   changes; back up first; write down rollback steps.
6. After: verify real state (DB, post, service) against the before/after table
   and report failures honestly.

## 4. Contradiction stop list

Stop, do not guess, and ask one concrete question when:

- dev and production disagree;
- a check passes but a golden example fails or looks weird;
- a file or behavior must change that the owner did not mention;
- "fixing" X would change money, existing data, public posts, or another
  feature;
- context compacted or you already failed once on the same sensitive issue.

## 5. When corrected by the owner

Acknowledge the concrete correction once, state what will be reverted/changed,
execute the verified fix, and report evidence. No repeated apologies and no
defensive explanations.
