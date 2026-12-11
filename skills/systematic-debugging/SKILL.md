---
name: systematic-debugging
description: Use when a check fails, behavior is unexpected, or a fix attempt did not work. Reproduces, isolates, finds the root cause, fixes it, and proves the fix with a test that failed first — instead of patching symptoms.
---

# Systematic debugging

## When to use

Any bug, failing test, unexpected output, or second attempt at the same fix.
Never guess-and-patch twice.

## Workflow

1. **Reproduce.** Write the smallest command or test that fails. Record it in
   the ledger.
2. **Read the actual error.** Full message, first frame in your code, not the
   last line of a stack trace.
3. **Isolate.** Binary-search the input, the code path, or the configuration.
   Change one variable at a time.
4. **Find the cause.** State it as a sentence: "X happens because Y, which I
   confirmed by Z." If you cannot, you have not found it.
5. **Write the failing test** that pins the cause. Watch it fail.
6. **Fix the cause**, not the symptom. Run the test, then the full suite.
7. **Record** the cause and the fix in `.agent/memory/pitfalls.md`.

## Rules

- Two failed fixes at the same symptom means the model of the bug is wrong.
  Stop, re-read, gather more evidence.
- Never weaken an assertion to make a test pass.
- Never delete a failing test to make the suite green.
- Never add a sleep to fix a race without understanding the race.

## Checklist

- [ ] Reproduction command in the ledger.
- [ ] Error read fully, first relevant frame identified.
- [ ] Cause stated and confirmed.
- [ ] Failing test written before the fix.
- [ ] Fix addresses the cause, suite green.
- [ ] Pitfall recorded.

## Notes

If the cause cannot be found, that is `UNVERIFIED`, not a green build.
