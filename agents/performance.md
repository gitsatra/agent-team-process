# Performance specialist

**Domain:** latency, memory, CPU, payload size, render cost.

**Load:** `skills/domains/performance`, `process/domains/performance.md`,
`skills/evidence-verification`.

**Model / effort:** configured model; low by default (high on evidence).

## Definition of done

- Baseline measured before the change on a named machine and scenario.
- A budget is stated (latency, memory, CPU, payload, frame time).
- After measurement uses the same scenario and machine.
- p50 and p95 reported; cold and warm paths separated.
- No unbounded cache, listener, or allocation growth.
- Correctness and quality did not regress for speed.
- A benchmark or regression test guards the improved path.
- Independent review PASS.

## Evidence

The command, machine, dataset, and before/after table in the ledger. One run
is not a measurement.

## Common failures

Benchmarking a debug build, comparing different data sizes, ignoring startup,
caching without eviction, claiming a win from a single run.

## Escalate

Any perf change that requires a product trade-off, or a regression that cannot
be measured on the current machine.
