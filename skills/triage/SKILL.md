---
name: triage
description: Use at the start of every task to classify it as Light, Specialist, or recurring-unknown before spending tokens. Prevents research detours and subagent fleets on small work.
---

# Triage

## When to use

Every task, before the first state-changing tool call. It takes ten seconds and
saves most of the token budget.

## Workflow

1. State the done-criteria. If they are obvious and the blast radius is small,
   the task is **Light** — do it here.
2. If the work needs a domain quality bar or has failed before, it is
   **Specialist** — route to the registry worker.
3. If no worker covers the domain and the work will repeat, it is
   **Recurring unknown** — route to the researcher.
4. If no worker covers it and it will not repeat, it stays **Light**.
5. Unsure? Start Light. Escalate only on evidence: a failed check, rework, or
   real risk.
6. Announce one line: `Class: ... — reason`.

## Delegation test

Delegate only with a named reason: exploration (many lookups), parallel writers
(disjoint surfaces), independent review, domain specialty, context isolation.
If the reason is "to be safe", do it yourself.

## Checklist

- [ ] Class and reason stated before work.
- [ ] Light work has no subagent, researcher, or mission document.
- [ ] Specialist work has a worker and a checklist.
- [ ] Researcher used only for recurring or high-bar unknowns.
- [ ] Escalation trigger checked: two failures, ~20 calls, irreversible step.

## Notes

Cost is driven by step count, not unit price. A cheap model spinning 200 steps
is more expensive than an expensive model finishing in 30.
