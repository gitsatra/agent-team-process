# Verification — evidence, or it did not happen

The ledger is the only accepted proof. A claim that is not in the ledger is a
rumor, even when it is true.

## The ledger

`scripts/evidence.sh <label> -- <command...>` runs the command, records it, and
exits with the command's exit code. Rows are appended to `.agent/evidence.md`
and chained into `.agent/evidence.md.chain` (HMAC-SHA256, local key at
`~/.agent-team/ledger.key`). `python3 scripts/ledger.py verify` checks the chain;
the Stop hook runs it automatically. A hand-written or edited row fails the
chain even when the table looks normal. Legacy ledgers created before chaining
are migrated once with `python3 scripts/ledger.py adopt` (or automatically on
the next `evidence.sh` stamp); hooks never auto-adopt, so deleting a chain file
cannot reset trust. The hook reads only assistant claim lines outside fenced
code blocks.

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
  marked `estimate`. Compute numbers with code, not mentally. Sample data is
  labelled as sample. Never fabricate data to fill a table, chart, test, or
  demo.
- **E6 — Inability ≠ success.** If a check cannot run, state why and mark
  `UNVERIFIED`. "Could not verify" never becomes "verified".
- **E7 — Failure is reported.** Include failing output. Do not hide it, narrow
  the check, or silently work around it.
- **E8 — No ghost tests.** Never claim a test, build, lint, benchmark, or
  screenshot exists unless the ledger row or artifact exists.
- **E9 — Claim → row.** Every `VERIFIED:` line cites an existing exit-0 ledger
  row as `(row N)`. The Stop hook verifies the chain and the citation; a claim
  without a row, with a missing row, with a non-zero exit, or on a tampered
  ledger blocks the reply.
- **E10 — Repeats for noise, not for certainty.** Deterministic tests run once.
  Benchmarks, timings, cost comparisons, and flaky tests need at least 3 runs
  (or 3 designated runs) and report median + range; a single run is one
  observation, not a general claim. Check the primary source (docs, template,
  API) before making a causal claim.

## Required phrasing

```
VERIFIED: migration is reversible — `pnpm test migrations` → exit 0 (row 1)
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

The fresh-context reviewer is worth its cost on missions and risky changes
(security, data/destructive, multi-module, critical claims). For a Light edit
the mechanical check plus hash-chained ledger is enough; do not spawn a
reviewer just to be safe.

A reviewer that only reads the diff and says "looks good" has not reviewed.

## Verification cost policy

Spend verification tokens in this order; stop when the claim is proven.

1. **Local, zero-API checks (always):** run tests/build/lint/typecheck through
   `scripts/evidence.sh`; compute numbers with a script; read the source for
   `path:line` citations. Local scripts and hooks cost no model requests.
2. **In-turn checks (default):** fold the finish checks into one combined
   command so they take one tool turn, not several. Keep tool output bounded
   (200-char ledger excerpt, `head`/`tail`/`grep` for logs).
3. **Fresh reviewer / repeated runs (risk-gated):** only for missions, risky
   changes, or noisy claims (benchmarks/cost/timing). Do not use an LLM judge
   on every reply; self-review and multi-agent debate add requests without
   guaranteeing truth.

Do not repeat deterministic tests three times. Do not spawn a fresh reviewer for
a Light task. Keep the rules in static files so the cached prompt prefix stays
stable; rules injected per turn cost tokens on every request.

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
