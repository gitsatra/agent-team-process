# Missions — durable state for substantial work

A mission exists so work survives a cleared context. It is not a ceremony for
small changes.

## When a mission is warranted

Any of:

- the work spans more than one session or a context compaction;
- it waits on something external (review, deploy, owner decision);
- it has multiple writers or work packages;
- it is irreversible or high-risk;
- the requirements are too long to survive compaction.

Light work gets none of this. A one-line edit does not get a spec, a plan, and
a retro.

## Directory

`.agent/missions/<slug>/`

| File | Responsibility |
|---|---|
| `spec.md` | owner words verbatim, acceptance criteria, non-goals |
| `plan.md` | approach, interfaces, risks, task breakdown |
| `tasks.md` | atomic tasks with done-criteria and owner |
| `progress.md` | current lane, state, blockers, next action |
| `verification.md` | evidence ledger (or a link to `.agent/evidence.md`) |
| `review.md` | verdict, findings, overrides |
| `retro.md` | what worked, what failed, metrics, proposed changes |

Templates live in `templates/mission/`. Copy them, do not edit them in place.

## Lifecycle

1. **Spec** — quote the owner. Do not improve the requirement silently. List
   acceptance criteria and what is out of scope.
2. **Plan** — the decisions an implementer cannot make alone: files,
   interfaces, order, risks. Every plan ends with a `## Checklist` of
   checkable deliverables (see `templates/mission/plan.md`).
3. **Tasks** — each one independently reviewable and testable.
4. **Execute** — one task at a time, evidence per task.
5. **Review** — fresh context; verdict in `review.md`.
6. **Retro** — metrics and lessons; propose rule changes, never apply them
   silently.

## Parallel work

One branch or worktree per writer, disjoint edit surfaces, no shared checkout.
Record the branch in `progress.md`. Before merging, the primary checkout is
clean and the remote state is known.

## Handoff

When a session ends or context fills, `progress.md` must answer: goal, current
lane, state, files touched, evidence rows, next action, open questions. The next
session reads it first and never re-derives from the transcript.

## Archiving

When `done`, keep the mission under `.agent/missions/archive/<slug>/` if it is
useful context for the next mission; otherwise delete it after the retro. The
evidence and review stay with the delivered commit.
