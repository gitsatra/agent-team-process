---
name: tdd
description: Use when implementing any feature or bugfix. Write the failing test first, watch it fail for the right reason, implement the minimum that passes, then run the full suite. Prevents tests that could never fail.
---

# Test-driven development

## When to use

New behavior, bug fixes, refactors, behavior changes. Exemptions are the
owner's call, not the agent's.

## Workflow

1. **RED.** Write one minimal test for one behavior, with a clear name.
2. Run it. Confirm it fails because the behavior is missing — not because of a
   typo, import error, or wrong path.
3. **GREEN.** Write the minimum code that passes. Do not add options nobody
   asked for.
4. Run the test, then the project's full suite. Read both outputs.
5. **REFACTOR.** Clean up only while green. No new behavior.
6. Repeat for the next behavior.

## Test quality

| Good | Bad |
|---|---|
| one behavior per test | "and" in the test name |
| name says what breaks | `test1` |
| asserts behavior | asserts a mock was called |
| deterministic | sleeps and timing races |
| isolated | order-dependent shared state |

## Checklist

- [ ] Watched the test fail for the expected reason.
- [ ] Implementation is the minimum that passes.
- [ ] The new test passes.
- [ ] The full suite passes.
- [ ] Output is clean (no warnings you introduced).
- [ ] Error paths covered, not only the happy path.

## Notes

A test that passes before the implementation exists is a finding about the
test, not a success. Coverage is a smell detector, not a target.
