---
name: effort-policy
description: Choose reasoning effort (low/high/max) and model for a task, worker, subagent, or reviewer. Use before dispatching Orca workers, Claude Code subagents, or any expensive step; default is low, high for heavy work, max only with the owner's explicit permission.
---

# Effort policy (DeepSeek V4.1 Flash 1214)

Default every session, bot, worker, subagent, and reviewer to **low**. A strong
model such as DeepSeek V4.1 Flash 1214 does routine coding and review well at
low; higher effort is for difficulty, not for comfort.

## What the model actually understands

DeepSeek V4.1 Flash 1214 has a numeric reasoning budget (1–100) with these
tiers:

| Name | Budget | Notes |
|---|---|---|
| `low` | 50 | the default and the only cheap tier |
| `high` | 75 | heavy/complex work only |
| `max` | 100 | **owner permission required**; never automatic |

`medium` and `xhigh` are accepted only as OpenAI-style aliases and map to
**75 — exactly the same as `high`**. Do not use `medium` as a cheaper middle
tier; it costs the same as `high`. Use `low` by default, `high` when needed,
and `max` only when the owner explicitly approves it.

## Levels

- **low** — default: routine edits, lookups, tests, reports, normal review,
  small refactors, follow-up fixes, simple worker tasks.
- **high** — only when at least one is true:
  - the task is very heavy: spans several modules, needs a real architecture
    or design decision, or has a long dependency chain;
  - the root cause is unknown and debugging has already failed once;
  - security, auth, payments, destructive data changes, migrations, or
    concurrency are involved;
  - a critical change needs independent review beyond the usual check;
  - a low-effort worker failed a check, returned an incomplete result, or
    failed once on the same task.
- **max** — **only with the owner's explicit permission** (for example the
  owner says "use max" or "ultra" for this task). If high failed twice and you
  think max is needed, ask the owner first and wait for their answer. The bot
  never sets `max` on its own initiative.

After an escalated fix, go back to low for follow-ups. Announce the chosen
effort and a one-line reason in the task brief (`Effort: high — cross-module
migration`).

## Orca worker configuration

The working directory is set by `--worktree`; start a worker only with a
self-contained spec file:

```bash
orca orchestration worker-start --environment local \
  --worktree <selector> --agent claude \
  --model opencode-go/deepseek-v4.1-flash --effort low \
  --spec-file <spec.md> --json
```

Use the configured model id from your launch prompt if it differs. Pick the
effort per worker:

| Task | Effort |
|---|---|
| Triage, lookup, small edit, test run, report | low |
| Normal implementation, refactor, follow-up fix | low |
| Heavy/complex implementation, design, migration | high |
| Deep debugging after a failed low attempt | high |
| Low worker failed a check or was incomplete | high (re-run once) |
| Max / ultra | ask the owner first; use only after explicit approval |

- A worker gets one effort; do not start extra workers or reviewers just to
  get a different effort level.
- A small follow-up to an existing worker goes to low unless it meets the high
  criteria.

## Claude Code subagents

They inherit the session effort (`effortLevel: low`); for a specific escalation
pass the `effort` parameter on the Agent call (`low` is the default, so omit it
unless escalating). Reviewer at low is enough unless the change is
security/data/destructive. `max` still needs the owner's explicit approval.
