# Triage — spend tokens where they change the outcome

Triage happens before any tool call that changes state. Answer four questions
silently, then announce the class and route in one line.

1. Are the done-criteria obvious and the blast radius small?
2. Does the work need a domain quality bar or a domain checklist?
3. Will it repeat, or is it a one-off?
4. Does it span sessions, writers, or irreversible actions?

## Classes

| Class | Signals | Route | Forbidden |
|---|---|---|---|
| **Light** | question, lookup, small edit, routine op, obvious done | do it here | subagent, researcher, mission doc |
| **Specialist** | domain bar, multi-step, failed before | domain worker + checklist | research unless triage allows |
| **Recurring unknown** | no worker **and** repeats or high bar | researcher | blind third-party skill execution |
| **One-off unknown** | no worker, will not repeat | stays Light | building a worker for one task |
| **Unsure** | — | start Light, escalate on evidence | "research to be safe" |

## Budget heuristics

- **Light:** one conversation, no subagent, no mission directory. If it crosses
  roughly 20 tool calls or fails twice, re-triage.
- **Specialist:** one worker, one checklist, evidence for each checklist item.
  A mission directory only when the work spans sessions or writers.
- **Recurring unknown:** researcher budget is explicit — search, read, trial,
  card. If the trial fails, stop; do not install a skill that did not pass.

Token cost is dominated by step count, not by per-token price. A cheap model
spinning 200 steps costs more than an expensive model finishing in 30. Routing
the right model and the right context to the task is the main lever.

## Delegation — only for a named reason

A subagent pays a fresh session, uncached reads, and a handoff. Delegate only
when you can name the reason:

| Reason | Threshold / condition |
|---|---|
| **Exploration** | understanding needs more than one inline batch (about 3 calls / 10k tokens) or more than about five sequential lookups |
| **Parallel writers** | two or more independent units with disjoint edit surfaces, each several minutes of work |
| **Independent review** | a deliverable where a fresh, read-only context can falsify the claims |
| **Domain specialty** | the domain has a worker and a checklist the router does not carry |
| **Context isolation** | the work would flood the router's context with output it will not need again |

Not reasons: "to be safe", "it is a big task", "more agents are better",
"the user might want it".

## Escalation triggers

Stop and escalate (or re-triage) when any is true:

- two failed attempts at the same fix;
- roughly twenty tool calls without convergence;
- the next step is irreversible (merge, delete, publish, force-push, spend);
- the domain is genuinely ambiguous and the cost of guessing is high;
- a check cannot run and the result would be delivered as if it had.

## Anti-patterns

- Researching a specialty for one small task.
- Writing a mission document for a typo.
- Dispatching a reviewer for a trivial change; the ledger row is enough.
- Adding a worker because a domain sounds important, not because it repeats.
- Continuing after a failed check by narrowing the check until it passes.
