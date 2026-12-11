---
name: testing
description: Use when designing or changing tests. Enforces test-first, meaningful assertions, deterministic behavior, and full-suite verification.
---

Resolve process paths against KIT ROOT (project: `.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory containing `AGENTS.md`).

# Testing domain skill

## When to use

New tests, test refactors, or any feature that needs proof.

## Workflow

1. Read `process/domains/testing.md`.
2. Write one failing test for one behavior.
3. Run it; confirm the failure is the expected one.
4. Implement the minimum; run the test.
5. Run the full suite, not only the new file.
6. Cover error paths and boundaries.
7. Record both RED and GREEN runs in the ledger.

## Evidence required

- The RED run: command, exit code, expected failure message.
- The GREEN run: command, exit code, pass summary.

## Checklist

- [ ] Test failed first for the right reason.
- [ ] One behavior per test; descriptive name.
- [ ] Assertions check behavior, not mocks.
- [ ] Edge cases and error paths covered.
- [ ] Deterministic; no sleeps or order dependence.
- [ ] Full suite green.
- [ ] No coverage theater.

## Notes

A test that has never failed has not been proven to be able to fail.
