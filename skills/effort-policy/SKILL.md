---
name: effort-policy
description: Choose reasoning effort (low/high/max) and model for a task, worker, subagent, or reviewer. Use before dispatching Orca workers, Claude Code subagents, or any expensive step; default is low and escalate only on evidence.
---

# Effort policy (DeepSeek V4.1 Flash 1214)

Default every session, worker, subagent, and reviewer to **low**. A strong
model such as DeepSeek V4.1 Flash 1214 does routine coding and review well at
low; higher effort is for difficulty, not for comfort.

## What the model actually understands

DeepSeek V4.1 Flash 1214 has a numeric reasoning budget (1–100) with these
tiers:

| Name | Budget | Notes |
|---|---|---|
| `low` | 50 | the only real cheap tier |
| `high` | 75 | also the default when unset |
| `max` | 100 | rare, expensive |

`medium` and `xhigh` are accepted only as OpenAI-style aliases and map to
**75 — exactly the same as `high`**. Do not use `medium` as a cheaper middle
tier; it costs the same as `high`. Use `low` for cheap, `high` when needed,
and `max` rarely.

## Levels

- **low** — default: routine edits, lookups, tests, reports, normal review,
  small refactors, follow-up fixes.
- **high** — escalate only when at least one is true:
  - the task spans several modules or needs a real design decision;
  - the root cause is unknown and debugging has already failed once;
  - security, auth, payments, destructive data changes, migrations, or
    concurrency are involved;
  - a critical change needs independent review beyond the usual check;
  - a low-effort worker failed a check, returned an incomplete result, or failed
    once on the same task.
- **max** — rare: high effort already failed twice on the same task, or the
  owner explicitly asks for max/ultra. Never use max "to be safe".

After an escalated fix, go back to low for follow-ups. Announce the chosen
effort and a one-line reason in the task brief (`Effort: high — cross-module
migration`).

## How to apply it

- **Orca workers:** pass the effort explicitly with the configured model, for
  example:

  ```bash
  orca orchestration worker-start --worktree <selector> --agent claude \
    --model opencode-go/deepseek-v4.1-flash --effort low --spec-file <spec> --json
  ```

  Use `--effort high` or `--effort max` only under the rules above. If the
  model id differs on this machine, use the configured model id instead of
  guessing one.
- **Claude Code subagents:** they inherit the session effort; for a specific
  escalation pass the `effort` parameter on the Agent call (`low` is the
  default, so omit it unless escalating). Reviewer at low is enough unless the
  change is security/data/destructive.
- **One worker, not a chain:** do not start extra workers or reviewers just to
  get a different effort level.
