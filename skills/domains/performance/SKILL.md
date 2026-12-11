---
name: performance
description: Use for latency, memory, CPU, payload, or render-cost work. Requires a baseline, a budget, and a same-scenario after measurement before any "faster" claim.
---

Resolve process paths against KIT ROOT (project: `.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory containing `AGENTS.md`).

# Performance domain skill

## When to use

Any optimization, or any change suspected of regressing time, memory, CPU,
payload size, or frame time.

## Workflow

1. Read `process/domains/performance.md`.
2. Measure the baseline: named machine, scenario, dataset, build type.
3. State the budget: latency target, memory ceiling, payload size, frame time.
4. Change one thing.
5. Measure again with the same scenario and machine.
6. Report p50 and p95; separate cold and warm paths.
7. Add a benchmark or regression test for the improved path.
8. Request independent review.

## Evidence required

Command, machine, dataset, before/after table, number of runs. One run is not
a measurement.

## Checklist

- [ ] Baseline before the change.
- [ ] Budget stated.
- [ ] Same scenario and machine after.
- [ ] p50 and p95 reported.
- [ ] Cold and warm separated.
- [ ] No unbounded cache or growth.
- [ ] Correctness preserved.
- [ ] Regression test or benchmark exists.

## Notes

A performance claim without a measurement is an opinion. If the machine cannot
measure it, say `UNVERIFIED`.
