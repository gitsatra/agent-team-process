---
name: effort-policy
description: Choose reasoning effort for a task, worker, subagent or reviewer. Owner policy for now (DeepSeek V4.1 Flash 1214): everything runs at high; max only with the owner's explicit approval.
---

# Effort policy (DeepSeek V4.1 Flash 1214)

**Current owner policy: run everything at `high`.** The bot, every worker,
subagent, reviewer and follow-up uses `high` for now — there is no low tier
in use. Higher effort is mandatory even for small edits; do not downgrade to
save quota.

## What the model understands

DeepSeek V4.1 Flash 1214 has a numeric reasoning budget (1–100):

| Name | Budget | Use |
|---|---|---|
| `high` | 75 | the default for every task right now |
| `max` | 100 | **owner explicit approval only**; never automatic |

`medium` and `xhigh` are OpenAI-style aliases that map to **75 — the same as
`high`**. Do not mention or use them as a separate tier. Do not request or
pass `low` for any worker, subagent or task while this policy is active.

## Rules

- Bot default, Claude Code session, every Orca worker, every subagent and
  every reviewer: **high**.
- `max` only when the owner explicitly asks/approves it for this task (for
  example says "use max" or "ultra"). If high fails twice, ask the owner
  before using max; never set max yourself.
- Announce the effort and one-line reason in every task brief
  (`Effort: high — current owner default`).
- Do not start extra workers or reviewers just to get a different effort
  level.

## Orca worker configuration

The working directory is set by `--worktree`; start a worker only with a
self-contained spec file and explicit `high`:

```bash
orca orchestration worker-start --environment local \
  --worktree <selector> --agent claude \
  --model opencode-go/deepseek-v4.1-flash --effort high \
  --spec-file <spec.md> --json
```

Use the configured model id from your launch prompt if it differs.

## Request efficiency (mandatory)

High effort does not mean burning requests. Follow
`skills/request-efficiency`: batch 3–8 independent tool calls per turn, use
Read/Edit tools instead of shell read/edit loops, verify once at the end, and
stop with a handoff at the request budget (~25 routine / ~40 normal requests).
Never cut tests or quality to save tokens: every acceptance test and the
owner's golden example must pass at high effort too.

## Claude Code subagents

They inherit the high session effort; pass `effort: high` explicitly when a
subagent/tool call needs it, and `max` only after the owner's explicit
approval. Reviewer stays in a fresh context with the spec, diff and evidence.
