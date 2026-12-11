# Quality gates and lanes

Three gates stand between work and delivery. All three pass, or the work is not
delivered.

## Gate 1 — Mechanical

Build, lint, tests, types, or the domain equivalent. Exit code 0 and a summary
line in the evidence ledger. If the project has no such command, say so and
substitute the strongest available check (compile, typecheck, smoke run).

## Gate 2 — Domain checklist

Load `process/domains/<domain>.md`. Every item is either checked with evidence
or marked `UNVERIFIED` with the reason. A checklist finished by assertion is a
failed gate.

Universal items, in addition to the domain file:

- [ ] The change does one thing; no unrelated refactors.
- [ ] New behavior has a test that failed first.
- [ ] No debug output, commented-out code, or temporary scaffolding.
- [ ] No secrets, tokens, or private paths committed.
- [ ] Errors are handled, not swallowed.
- [ ] The diff is readable without the chat transcript.

## Gate 3 — Independent review

Fresh context, read-only intent, at least one check re-run. Verdict and
`file:line` findings recorded in `review.md`.

- `PASS` → deliver.
- `PASS WITH NOTES` → deliver; notes go to the owner.
- `FAIL` → fix, add an evidence row, re-review. No delivery.

## Lanes

```
planned → in_progress → for_review → approved → done
```

| Lane | Entry | Exit |
|---|---|---|
| planned | spec + acceptance criteria exist | worker claimed |
| in_progress | worker has the brief | evidence complete |
| for_review | gates 1–2 green | reviewer verdict recorded |
| approved | PASS or owner override | merged/delivered |
| done | delivered + retro written | — |

Only the reviewer moves `for_review → approved`. Only the owner or the router
acting on the owner's word moves `approved → done`. A worker never approves its
own work.

## Parallel work

Two write-capable agents never share a checkout. Each mission or work package
gets a branch or worktree. Before spawning a writer, check for uncommitted
changes and divergence from the remote. Merge is an owner action.

## Overrides

Owner override is written in `review.md`: owner words, reason, remaining risk,
date. It is visible in the delivered result. No verbal or implied override.

## Delivery format

1. What changed, with `path:line` references.
2. Evidence rows (command → exit → excerpt).
3. Checklist result, including `UNVERIFIED` items.
4. Review verdict and findings.
5. Anything the owner must decide.
