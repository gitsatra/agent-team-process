@AGENTS.md

# Claude Code execution rules

`AGENTS.md` above is canonical. This file only covers how to run it well inside
Claude Code.

## Context budget

- `AGENTS.md` is already loaded. Do not re-read it.
- Load `process/<file>.md` or `skills/<name>/SKILL.md` only when the task needs
  that skill. Do not preload the whole library.
- Read files with offset/limit; search with Grep/Glob before opening.
- Keep tool output out of the answer. Quote the one line that matters.

## Subagents

Use the ones installed in `.claude/agents/`:

| Agent | When | Model / effort |
|---|---|---|
| `router` | at the start of a non-trivial task | inherit / session effort (low) |
| `explorer` | more than ~5 sequential lookups | inherit / session effort (low) |
| `implementer` | specialist work without a domain persona | inherit / session effort (low) |
| `reviewer` | before any non-trivial delivery | inherit / session effort (low; high for risky changes) |
| `researcher` | recurring unknown domain, after triage | inherit / high |

Rules:

- Do not spawn a subagent for a Light task.
- Give the reviewer the spec, the diff, and the evidence ledger — never your
  own conclusion.
- The reviewer must be a fresh context. Do not reuse the implementer's.
- A subagent's summary is not evidence; check its ledger rows.

## Effort routing

Default is `low` (DeepSeek V4.1 Flash 1214 budget 50). Use `high` (75) only for
hard implementation, deep debugging, risky changes, or after a low-effort
attempt failed or was incomplete; `max` (100) only with the owner's explicit
approval — never self-set max. On DeepSeek
1214, `medium`/`xhigh` are aliases for `high` (75) and are not cheaper. Escalate
on evidence, not by default. Skill: `skills/effort-policy`.

## Evidence

- Run checks through `scripts/evidence.sh <label> -- <command>` when the project
  has it; otherwise run the command and quote its output. It hash-chains the
  ledger; never hand-edit a ledger row.
- The final answer must not contain a completion claim without a command and
  its result behind it. Write `VERIFIED: <claim> — <command> → exit 0 (row N)`
  citing the real ledger row; the Stop hook checks the chain and citation.
- Compute numbers with code and cite their source. Benchmarks/comparisons need
  at least 3 runs (median + range) or say it is one observation.
- Use `/verify` before claiming done.

## Commands

`/triage` · `/mission` · `/verify` · `/review` · `/handoff`

## Safety

- The `PreToolUse` hook blocks a short list of destructive commands. The
  `Stop` hook blocks a `VERIFIED:` reply when the ledger is missing, tampered,
  or the cited `(row N)` is absent or non-zero. They are guards, not a sandbox.
- Merge, publish, force-push, and delete remain owner decisions.
