# Testing checklist

Test-first unless the owner explicitly exempts it. A test written after the
code passes immediately and proves less.

- [ ] The test failed before the implementation existed.
- [ ] The failure was for the expected reason, not a typo or import error.
- [ ] One behavior per test; the name says what breaks if it fails.
- [ ] Assertions check behavior, not mock calls.
- [ ] Edge cases: empty, boundary, invalid, duplicate, concurrent where relevant.
- [ ] Error paths assert the error, not just "does not throw".
- [ ] No sleeps for timing; use deterministic waits or fake clocks.
- [ ] Tests are isolated: order-independent, no shared mutable state.
- [ ] The full suite passes, not only the new file.
- [ ] Coverage is a smell detector, not a target.

Common failures: testing the mock, assertions on internals, flaky timing,
snapshot churn without review, a green test that never could fail.

Evidence to attach: the RED run and the GREEN run.
