---
name: effort-policy
description: Choose reasoning effort (low/high/max) and model for a task, worker, subagent, or reviewer. Use before dispatching Orca workers, Claude Code subagents, or any expensive step; default is low, high for heavy work, max only with the owner's explicit permission.
---

# Effort policy (DeepSeek V4.1 Flash 1214)

Default routine, well-scoped work to **low**. Use **high** for difficult,
ambiguous, or sensitive work (production data, money/pricing, security,
destructive changes). Higher effort is for risk and difficulty, not comfort.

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

- **low** — routine, well-scoped work with a clear contract: lookups, docs,
  small edits, test runs, reports, simple implementation with explicit
  allowed files and golden examples, normal review.
- **high** — when at least one is true:
  - the task is very heavy: spans several modules, needs a real architecture
    or design decision, or has a long dependency chain;
  - production data, databases, channel posts, deployments, restores, or
    production incident investigation/rollback are involved (even read-only
    investigation of a production financial bug);
  - pricing, payments, discounts, billing, financial rules, or owner-approved
    behavior about money are involved;
  - security, auth, destructive data changes, migrations, or concurrency are
    involved;
  - the root cause is unknown and debugging has already failed once;
  - a critical change needs independent review beyond the usual check;
  - a low-effort worker failed a check, returned an incomplete result, or
    failed once on the same task;
  - "fixing" the request could alter existing owner-approved behavior unless
    verified against the scope-guard intent contract.
- **max** — **only with the owner's explicit permission** (for example the
  owner says "use max" or "ultra" for this task). If high failed twice and you
  think max is needed, ask the owner first and wait for their answer. The bot
  never sets `max` on its own initiative.

Follow-ups return to low only when the escalated risk is gone. Fixes to a
failed sensitive task (production, money, security, destructive) stay high
until resolved. Announce the chosen effort and a one-line reason in the task
brief (`Effort: high — production pricing change`).

## Request efficiency (mandatory)

Low effort is only cheap when execution is efficient. Follow
`skills/request-efficiency`: batch 3–8 independent tool calls in one turn, use
Read/Edit tools instead of shell read/edit loops, verify once at the end, and
stop with a handoff at the request budget (~25 routine / ~40 normal requests).
Never cut tests or quality to save tokens: every acceptance test and the
owner's golden example must pass at **low** effort too.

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
| Normal implementation with a clear contract | low |
| Heavy/complex implementation, design, migration | high |
| Production data/DB/channel/deploy/restore investigation, change, or rollback | high |
| Pricing, payment, discount, billing, financial logic, or money-related bug | high |
| Security/auth/destructive changes | high |
| Deep debugging after a failed low attempt | high |
| Low worker failed a check or was incomplete | high (re-run once) |
| Max / ultra | ask the owner first; use only after explicit approval |

- A worker gets one effort; do not start extra workers or reviewers just to
  get a different effort level.
- A small follow-up to an existing worker goes to low only if the escalated
  risk is gone and the high criteria above are not met.
- The foreman must not approve a production change based only on a dev test or
  a low-effort investigation; follow `skills/scope-guard`.

## Claude Code subagents

They inherit the session effort (`effortLevel: low`); for a specific escalation
pass the `effort` parameter on the Agent call (`low` is the default, so omit it
unless escalating). Reviewer at low is enough unless the change is
security/data/destructive. `max` still needs the owner's explicit approval.
