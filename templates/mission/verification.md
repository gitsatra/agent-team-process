# Verification — <mission slug>

Ledger: `.agent/evidence.md`

## Claims

| Claim | Evidence row | Command | Exit | Status |
|---|---|---|---|---|
| <behavior works> | 1 | `<command>` | 0 | VERIFIED |
| <faster> | — | — | — | UNVERIFIED — <why> |

## Checklist

- [ ] Gate 1: build / lint / tests green, ledger rows exist.
- [ ] Gate 2: domain checklist complete or explicitly unverified.
- [ ] No secrets or debug output in the diff.
- [ ] Failures reported with output, not summarized away.

## Notes

<What could not be verified and why.>
