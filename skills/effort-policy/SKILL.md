---
name: effort-policy
description: Choose reasoning effort (low/medium/high/max) and model for a task, worker, subagent, or reviewer. Use before dispatching Orca workers, Claude Code subagents, or any expensive step; default is medium and escalate only on evidence.
---

# Effort policy

Default every session, worker, subagent, and reviewer to **medium**. A strong
model such as DeepSeek V4.1 Flash 1214 does routine coding and review well at
medium; higher effort is for difficulty, not for comfort.

## Levels

- **medium** — default: routine edits, lookups, tests, reports, normal review,
  small refactors, follow-up fixes.
- **high** — escalate only when at least one is true:
  - the task spans several modules or needs a real design decision;
  - the root cause is unknown and debugging has already failed once;
  - security, auth, payments, destructive data changes, migrations, or
    concurrency are involved;
  - a critical change needs independent review beyond the usual check;
  - a worker has failed twice on the same task.
- **max** — rare: high effort already failed twice on the same task, or the
  owner explicitly asks for max/ultra. Never use max "to be safe".

After an escalated fix, go back to medium for follow-ups. Announce the chosen
effort and a one-line reason in the task brief (`Effort: high — cross-module
migration`).

## How to apply it

- **Orca workers:** pass the effort explicitly with the configured model, for
  example:

  ```bash
  orca orchestration worker-start --worktree <selector> --agent claude \
    --model opencode-go/deepseek-v4.1-flash --effort medium --spec-file <spec> --json
  ```

  Use `--effort high` or `--effort max` only under the rules above. If the
  model id differs on this machine, use the configured model id instead of
  guessing one.
- **Claude Code subagents:** the session effort applies to them; for a
  specific escalation pass the `effort` parameter on the Agent call (medium is
  the default, so omit it unless escalating). Reviewer at medium is enough
  unless the change is security/data/destructive.
- **One worker, not a chain:** do not start extra workers or reviewers just to
  get a different effort level.
