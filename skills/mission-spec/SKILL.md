---
name: mission-spec
description: Use when work spans sessions, writers, external waits, or high risk. Creates a mission directory with the owner's words verbatim, acceptance criteria, plan, tasks, progress, evidence, review, and retro, so work survives context loss.
---

Resolve process paths against KIT ROOT (project: `.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory containing `AGENTS.md`).

# Mission spec

## When to use

Substantial work only: multi-session, multiple writers, external waits,
irreversible changes, or requirements too long to survive compaction. Light
work gets none of this.

## Workflow

1. Create `.agent/missions/<slug>/` from `templates/mission/`.
2. `spec.md`: quote the owner's request verbatim. Add acceptance criteria and
   non-goals. Do not improve the requirement silently.
3. `plan.md`: the decisions an implementer cannot make alone — files,
   interfaces, order, risks.
4. `tasks.md`: atomic tasks, each independently reviewable, with done-criteria.
5. `progress.md`: current lane, state, blockers, next action.
6. Execute one task at a time; append evidence rows.
7. `review.md`: independent verdict with `file:line` findings.
8. `retro.md`: metrics and one proposed rule change. The owner approves; the
   version is bumped.

## Lane model

`planned → in_progress → for_review → approved → done`

- Worker moves to `for_review` only with evidence complete.
- Reviewer moves to `approved`.
- The owner or the router acting on the owner's word moves to `done`.

## Checklist

- [ ] Owner words are quoted, not paraphrased.
- [ ] Acceptance criteria are testable.
- [ ] Non-goals listed.
- [ ] Tasks are atomic and independently reviewable.
- [ ] Handoff replaces memory of the chat.
- [ ] Parallel writers have separate branches/worktrees.

## Notes

A plan longer than the code it describes has written the code. Record
decisions, not transcripts.
