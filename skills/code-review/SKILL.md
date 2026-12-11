---
name: code-review
description: Use to perform an independent, falsification-first review of a diff or deliverable against its spec, evidence ledger, and domain checklist. Produces a verdict with file:line findings; never approves on the author's summary.
---

# Code review

## When to use

Before delivery of any non-trivial change, and whenever a second opinion is
cheaper than a regression.

## Workflow

1. Read the spec and acceptance criteria. The diff is not the spec.
2. Re-run at least the primary check yourself. Read the output.
3. Verify each completion claim against a `path:line` and a ledger row.
4. Walk the domain checklist item by item.
5. Hunt for: stubs, mocks in production paths, `TODO`/`FIXME`, hardcoded data,
   swallowed errors, missing tests, scope creep, secrets, unverified claims,
   unrequested refactors.
6. Check that the change does what it says without doing more.
7. Write the verdict and findings.

## Verdicts

- `PASS` — every claim verified; checklist complete.
- `PASS WITH NOTES` — deliverable; list non-blocking notes.
- `FAIL` — unverified claim, red gate, or real defect. Blocks delivery.

## Findings format

```
[severity] file:line — what is wrong — failure scenario — suggested direction
```

Severity: `critical`, `important`, `minor`. A finding without a failure
scenario is a preference, not a finding.

## Checklist

- [ ] Primary check re-run, output read.
- [ ] Every claim mapped to evidence.
- [ ] Domain checklist walked item by item.
- [ ] Regression surface checked outside the stated scope.
- [ ] Verdict written, not implied.
- [ ] No code edited by the reviewer.

## Notes

Independence is the point. A reviewer that only reads the diff and says "looks
good" has not reviewed; it has agreed.
