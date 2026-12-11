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
   `.agent/evidence.md`, and exits with the command's code.
3. Read the output. Exit 0 is necessary, not sufficient: confirm the test
   count or the assertion you care about.
4. Write the claim with the evidence:
   `VERIFIED: <claim> — <command> → exit 0 (<excerpt>)`.
5. If it did not run, write `UNVERIFIED: <claim> — <why>` and say it in the
   delivery.
6. If it failed, write `FAILED:` and include the failing output.

## Required wording

- `VERIFIED: ...`
- `FAILED: ...`
- `UNVERIFIED: ... — reason`

Never: "should work", "probably passes", "I believe", "the tests would pass",
"it looks correct", "definitely faster".

## Checklist

- [ ] Every code claim has a `path:line` read in this session.
- [ ] Every done/passing claim has a ledger row.
- [ ] Every number has a source and date, or is marked `estimate`.
- [ ] No invented paths, flags, APIs, versions, or benchmarks.
- [ ] Inability to verify is stated, not converted into success.
- [ ] Failures are reported with output.

## Notes

The reviewer re-runs the primary check independently. A claim that cannot be
reproduced is not evidence.
