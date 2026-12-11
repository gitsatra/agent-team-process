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

| Agent | When | Model |
|---|---|---|
| `router` | at the start of a non-trivial task | sonnet |
| `explorer` | more than ~5 sequential lookups | sonnet |
| `implementer` | specialist work without a domain persona | sonnet |
| `reviewer` | before any non-trivial delivery | opus |
| `researcher` | recurring unknown domain, after triage | opus |

Rules:

- Do not spawn a subagent for a Light task.
- Give the reviewer the spec, the diff, and the evidence ledger — never your
  own conclusion.
- The reviewer must be a fresh context. Do not reuse the implementer's.
- A subagent's summary is not evidence; check its ledger rows.

## Model routing

Triage and routing on Haiku/Sonnet low; exploration Sonnet low; implementation
Sonnet medium; review, deep debugging, and research Opus high. Escalate on
evidence, not by default.

## Evidence

- Run checks through `scripts/evidence.sh <label> -- <command>` when the project
  has it; otherwise run the command and quote its output.
- The final answer must not contain a completion claim without a command and
  its result behind it.
- Use `/verify` before claiming done.

## Commands

`/triage` · `/mission` · `/verify` · `/review` · `/handoff`

## Safety

- The `PreToolUse` hook blocks a short list of destructive commands. The
  `Stop` hook blocks a `VERIFIED:` reply when no ledger rows exist. They are
  guards, not a sandbox.
- Merge, publish, force-push, and delete remain owner decisions.
