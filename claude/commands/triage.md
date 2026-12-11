---
description: Classify a task as Light, Specialist, or recurring-unknown without doing it
argument-hint: <task>
allowed-tools: Read, Grep, Glob
---

Resolve process paths against KIT ROOT (project: `.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory containing `AGENTS.md`).

Classify the task below using `skills/triage/SKILL.md`. Do not perform the task.

Task: $ARGUMENTS

Return exactly:

```
Class: <Light|Specialist|Recurring unknown> — <reason>
Route: <inline|agents/<worker>.md|agents/researcher.md>
Why not heavier: <one line>
Acceptance: <bullets, if obvious>
Evidence needed: <commands/artifacts>
```
