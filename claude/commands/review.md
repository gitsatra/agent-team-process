---
description: Dispatch an independent reviewer against the current diff and evidence
argument-hint: [spec path or mission slug]
allowed-tools: Read, Grep, Glob, Bash, Task
---

Resolve process paths against KIT ROOT (project: `.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory containing `AGENTS.md`).

Dispatch the `reviewer` subagent with a fresh context. Give it:

- The spec: $ARGUMENTS (or the active mission's `spec.md`).
- The diff: `git diff` against the mission base, or `git diff HEAD` if no base.
- The evidence ledger: `.agent/evidence.md`.
- The domain checklist from `process/domains/`.
- The plan's Review Focus items, if a plan exists.

Do not include your own conclusions. The reviewer must re-run at least one
check.

Return the reviewer's verdict verbatim, then list any FAIL findings that need
work. Do not deliver on FAIL.
