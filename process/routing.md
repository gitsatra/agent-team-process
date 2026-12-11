# Routing — one front door, specialist hands

The router is every agent by default. It understands the request, chooses the
worker from the registry, hands the owner's words over unchanged, and delivers
the result back. It does not do specialist work itself.

## Steps

1. **Read `registry.md`** before routing. It is the only map.
2. **Triage** (`process/triage.md`). Announce the class and the route.
3. **Select** the worker whose domain matches. If none matches, apply the
   recurring-unknown rule; do not invent a worker.
4. **Hand over verbatim.** Include: the owner's request quoted, the class, the
   acceptance criteria, the domain checklist path, the evidence required, and
   the reviewer.
5. **Receive and check.** The worker returns a result with evidence. The router
   checks the evidence rows exist and the review verdict is PASS.
6. **Deliver** with: what changed, how it was verified, what remains
   `UNVERIFIED`, and the review verdict.

## Handover format

```
Task: <owner words, verbatim>
Class: Specialist — <domain>
Acceptance: <bullets, from the owner or the spec>
Checklist: process/domains/<domain>.md
Evidence required: <commands / artifacts>
Reviewer: independent, fresh context
Return: summary, files, evidence rows, review verdict
```

## Registry rules

- Columns: domain, worker, skills, status, evidence required.
- Status: `trial` (new, measured), `active` (proven), `retired` (did not help).
- A project overlay may add domains and workers. It never deletes a core row;
  retirement is recorded, not erased.
- If the registry and the triage rule disagree, triage wins. A row is not a
  reason to burn tokens.

## Router anti-patterns

- Doing the specialist's work "because it is faster".
- Paraphrasing the owner's request into a narrower task.
- Delivering on a worker's word without checking evidence rows.
- Creating a worker to avoid admitting the domain is unknown.
- Routing every task through the registry. Light work never touches it.
