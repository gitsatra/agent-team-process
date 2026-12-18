---
name: evidence-verification
description: Use before claiming anything is done, fixed, passing, faster, or safe. Binds every claim to a command, exit code, and output excerpt in the evidence ledger, and blocks unverified statements from being delivered as fact.
---

# Evidence verification

## When to use

Before any completion claim, review, or delivery. Also when you notice yourself
about to write "should", "probably", "I believe", or a number with no source.

## Workflow

Resolve `scripts/` and other process paths against KIT ROOT (project:
`.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory that
contains `AGENTS.md`).

1. Identify the claim. "Tests pass" is a claim; "I fixed the parser" is a claim.
2. Find or run the command that proves it, through the ledger:

   ```bash
   scripts/evidence.sh tests -- pnpm test
   ```

   The script records the command, exit code, and a 200-character excerpt in
   `.agent/evidence.md`, hash-chains the row in `.agent/evidence.md.chain`
   (local, zero API cost), and exits with the command's code.
3. Read the output. Exit 0 is necessary, not sufficient: confirm the test
   count or the assertion you care about.
4. Write the claim with the evidence and ledger row:
   `VERIFIED: <claim> — <command> → exit 0 (row N)`.
5. If it did not run, write `UNVERIFIED: <claim> — <why>` and say it in the
   delivery.
6. If it failed, write `FAILED:` and include the failing output.

## Required wording

- `VERIFIED: <claim> — <command> → exit 0 (row N)`
- `FAILED: <claim> — <why> (row N)`
- `UNVERIFIED: <claim> — reason`

The Stop hook checks the ledger hash chain and that every `VERIFIED:` line cites
an existing exit-0 row. Hand-editing `.agent/evidence.md` breaks the chain; re-run
the command through `scripts/evidence.sh`.

Never: "should work", "probably passes", "I believe", "the tests would pass",
"it looks correct", "definitely faster".

## Checklist

- [ ] Every code claim has a `path:line` read in this session.
- [ ] Every done/passing claim has a ledger row.
- [ ] Every number has a source and date, or is marked `estimate`; it was
      computed with code, not mentally.
- [ ] No invented paths, flags, APIs, versions, or benchmarks. A benchmark or
      comparison claim has at least 3 runs (median + range) or is labelled a
      single observation.
- [ ] Deterministic checks were not needlessly repeated; noisy checks were.
- [ ] Inability to verify is stated, not converted into success.
- [ ] Failures are reported with output.

## Notes

The reviewer re-runs the primary check independently. A claim that cannot be
reproduced is not evidence.
