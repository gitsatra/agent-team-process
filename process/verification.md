# Verification — evidence, or it did not happen

The ledger is the only accepted proof. A claim that is not in the ledger is a
rumor, even when it is true.

## The ledger

`scripts/evidence.sh <label> -- <command...>` runs the command, records it, and
exits with the command's exit code. Rows are appended to `.agent/evidence.md`:

```
| # | label | command | exit | output (200 chars) | time |
|---|-------|---------|------|--------------------|------|
| 1 | tests | `pnpm test` | 0 | 142 passed in 8.2s | 2026-12-11T09:14:02Z |
| 2 | lint  | `pnpm lint .` | 1 | 3 errors ... | 2026-12-11T09:15:11Z |
```

Rules:

- Run the real command. Never hand-write a row.
- A failure row stays in the ledger. Fixing it adds a new row; it does not
  delete the old one.
- The excerpt is truncated by the tool, not rewritten by the agent.

## Evidence rules

- **E1 — Source.** A claim about code requires a read/grep in this session and a
  `path:line` citation. Memory of the codebase is not a source.
- **E2 — Ledger.** "Done", "fixed", "passing", "faster", "smaller" require a
  ledger row with the command, exit code, and excerpt.
- **E3 — Unknowns.** Not read or not run means `UNVERIFIED` or omitted. Never
  invent paths, flags, APIs, versions, benchmarks, package names, or URLs.
- **E4 — Independent check.** The reviewer re-runs at least the primary check.
  Reading the diff is not a review.
- **E5 — Data provenance.** Every number names its source and date, or is
  marked `estimate`. Sample data is labelled as sample. Never fabricate data to
  fill a table, chart, test, or demo.
- **E6 — Inability ≠ success.** If a check cannot run, state why and mark
  `UNVERIFIED`. "Could not verify" never becomes "verified".
- **E7 — Failure is reported.** Include failing output. Do not hide it, narrow
  the check, or silently work around it.
- **E8 — No ghost tests.** Never claim a test, build, lint, benchmark, or
  screenshot exists unless the ledger row or artifact exists.

## Required phrasing

```
VERIFIED: migration is reversible — `pnpm test migrations` → exit 0
FAILED: lint — 3 errors in src/a.ts (row 2)
UNVERIFIED: cold-start time — could not run the benchmark on this machine
```

Avoid: "should work", "probably passes", "I believe", "the tests would pass",
"it looks correct", "this is definitely faster".

## Reviewer protocol

The reviewer gets a fresh context, the spec, the diff, and the ledger. Tools
should be read-only in intent. It must:

1. Re-run the primary check (or the domain equivalent) itself.
2. Try to falsify every completion claim against a `path:line`.
3. Scan for: stubs and mocks left in production paths, `TODO`/`FIXME`, hardcoded
   data, swallowed errors, missing tests for new behavior, scope creep,
   secrets, destructive changes, unverified claims presented as fact.
4. Check the domain checklist item by item, not in aggregate.
5. Return a verdict: `PASS`, `PASS WITH NOTES`, or `FAIL`, with `file:line`
   findings. FAIL blocks delivery.

A reviewer that only reads the diff and says "looks good" has not reviewed.

## Overrides

Only the owner may override a FAIL. The override is written in `review.md` with
the owner's words, the reason, and the remaining risk. No silent override.

## Red flags in your own output

- A claim with no citation.
- A number with no source.
- A command you did not run.
- A file path you did not open.
- A test name you did not see in output.
- "All good" after a warning you skipped.
