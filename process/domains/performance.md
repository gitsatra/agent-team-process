# Performance checklist

No measurement, no claim. "Faster" without a number is an opinion.

- [ ] Baseline measured before the change, on a named machine and scenario.
- [ ] Budget exists: latency, memory, CPU, payload size, or frame time.
- [ ] After measurement uses the same scenario and machine.
- [ ] p50 and p95 reported; averages hide the tail.
- [ ] Cold path and warm path separated.
- [ ] Work is not moved to the main thread or to every request.
- [ ] Allocations bounded; no unbounded cache or listener growth.
- [ ] Queries, fetches, and renders batched where it matters.
- [ ] The change did not trade correctness or quality for speed.
- [ ] Regression test or benchmark exists for the improved path.

Common failures: benchmarking a debug build, comparing different data sizes,
ignoring startup, caching without eviction, claiming a win from one run.

Evidence to attach: command, machine, dataset, before/after table.
