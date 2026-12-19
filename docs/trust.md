# Trust and anti-hallucination setup

No system can prove an LLM is truthful 100% of the time. The goal here is to
make unfounded claims hard to deliver and cheap to catch, while keeping extra
API cost near zero for routine work.

## What is enforced

| Layer | Runs where | API cost | What it catches |
|---|---|---|---|
| Hash-chained evidence ledger (`scripts/evidence.sh` + `scripts/ledger.py`) | locally | zero | hand-written rows, silent edits, stale chains |
| `Stop` hook (`claude/hooks/require-evidence.sh`) | locally | zero | `VERIFIED:` claims without a real exit-0 `(row N)` |
| Rules E1–E10 (`process/verification.md`, `AGENTS.md`, skill) | static prompt prefix (cached) | ~zero | unsourced numbers, mental math, single-run benchmark claims, ghost tests |
| Combined finish check (`scripts/verify.sh` or one command via `evidence.sh`) | in the task turn | one tool turn | unrun or partial verification |
| Risk-gated reviewer + repeated noisy runs | only risky/noisy work | real requests | design/security/data mistakes, benchmark noise |

The ledger chain is HMAC-SHA256 over each table row, chained to the previous
row, with a local key at `~/.agent-team/ledger.key` (override with
`AGENT_LEDGER_KEY_FILE`). It is **tamper-evident**: an agent that edits the
ledger without re-running the command and re-chaining fails verification. An
agent with shell access and the key could still forge a chain; this is a guard
against mistakes and casual shortcuts, not a sandbox.

## How to phrase claims

```
VERIFIED: tests pass — `python3 -m unittest` → exit 0 (row 3)
FAILED: lint — 3 errors in src/a.ts (row 4)
UNVERIFIED: benchmark cost — single run only; repeat 3 times
```

A `VERIFIED:` line must cite an existing ledger row with exit `0`. The Stop
hook checks the chain and every cited row before letting the reply finish. It
only evaluates assistant text outside fenced code blocks, so docs or user
messages that merely mention `VERIFIED:` do not trigger ledger checks. A legacy
ledger without a chain blocks once with adopt guidance; `ledger.py adopt` (or
the next `scripts/evidence.sh` run) seeds the chain for existing rows and every
change after that is detected.

## When to spend extra requests

| Situation | Verification |
|---|---|
| Routine edit / lookup / report | one combined local check through `evidence.sh`; no reviewer |
| Multi-file or design change | mechanical + domain checklist + fresh reviewer |
| Security, auth, payments, destructive data, migrations | fresh reviewer; high effort |
| Benchmark, timing, cost, flaky test claim | ≥3 runs, median + range, primary source checked first |
| Deterministic unit tests | run once; do not repeat "to be safe" |
| LLM judge / multi-agent debate on every reply | do not use; high cost, no guarantee |

## Cost notes

- Rules live in static files (`AGENTS.md`, `CLAUDE.md`, `process/`) so the
  cached prompt prefix stays stable. Keep additions short.
- Local scripts and hooks make zero model requests.
- Compute numbers with a script instead of asking the model to do arithmetic.
- Fold finish checks into one shell command so they take one tool turn.
- A fresh reviewer repeats the spec/diff/ledger context; spend it on missions
  and risky changes, not Light tasks.

## Commands

```bash
# run a check and hash-chain the ledger row
scripts/evidence.sh tests -- python3 -m unittest

# verify the chain manually (the Stop hook does this automatically)
python3 scripts/ledger.py verify

# migrate a legacy ledger created before hash-chaining (explicit, once)
python3 scripts/ledger.py adopt

# full repository self-test
bash scripts/tests/run.sh
```

## Windows

The ledger helper is pure Python. The shell wrapper (`scripts/evidence.sh`)
and Stop hook run under Git Bash (bundled with Git for Windows), which Claude
Code uses for Bash hooks. Python detection tries `%PYTHON%`, then `python3`,
`python`, and the Windows `py -3` launcher; if none works, set `PYTHON` to your
Python executable. Windows paths in the hook's transcript JSON are normalized
to `C:/...` form. Legacy ledgers from before hash-chaining still need one
explicit `python scripts/ledger.py adopt` (or the next `evidence.sh` run) per
project; new ledgers and adopted ones need nothing further. The timer is
Linux-only; on Windows re-run `scripts/optimize.py` after major Orca/Claude
updates.
