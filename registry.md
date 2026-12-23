# Registry — domain → worker → skills → status

Read this before routing specialist work. Routine (Light) work never touches
this table.

Status: `trial` (new, measured) · `active` (proven) · `retired` (did not help;
kept for history).

## Core domains

| Domain | Worker | Skills | Status | Evidence required |
|---|---|---|---|---|
| UI/UX | `agents/ui-ux.md` | `skills/domains/ui-ux`, `skills/ui-visual-quality`, `skills/code-review` | trial | screenshots + dev preview, a11y output |
| API design | `agents/api.md` | `skills/domains/api`, `skills/code-review` | trial | contract tests, example I/O |
| Data | `agents/data.md` | `skills/domains/data` | trial | migration run, query plan |
| Security | `agents/security.md` | `skills/domains/security` | trial | audit output, `path:line` |
| Performance | `agents/performance.md` | `skills/domains/performance` | trial | before/after measurement |
| Testing | `agents/testing.md` | `skills/domains/testing`, `skills/tdd` | trial | RED run + GREEN run |
| Documentation | `agents/implementer.md` | `skills/domains/docs` | trial | documented commands run |
| Research (skill scout) | `agents/researcher.md` | `skills/skill-vetting` | trial | trial task + skill card |

## Rules

- A domain with a worker: route specialist work there.
- A domain without a worker: route to the researcher **only** if the task is
  recurring or high-bar (see triage).
- A worker is not a permission slip to spend tokens. Triage decides first.
- Policy skills apply to every task: `skills/effort-policy`,
  `skills/orca-foreman`, `skills/scope-guard` (intent contract, non-goals,
  sensitive-change gate), `skills/request-efficiency` (fewer requests
  without lower quality), `skills/bot-continuity` (long-lived Orca chat state)
  and `skills/ui-visual-quality` (clean UI/Telegram delivery and dev preview).
- Retired workers stay in the table with a reason; deletion loses history.
- A worker that produces a FAIL review twice in a row goes back to `trial` and
  its checklist is revised.

## Project overlay

A project may add `.agent/registry.md` or a root `registry.md` with extra
domains and workers. It extends the core table and never deletes a core row.
On conflict, the core wins; record the project's exception in its own file.

## Adding a worker

1. The domain repeats and has a quality bar (triage says so).
2. The researcher finds or writes a skill and trials it on a real task.
3. The worker persona names its domain, skills, definition of done, and
   reviewer.
4. Status starts at `trial`; it becomes `active` only after measured benefit.

## Measurement

Each worker's rows feed `process/metrics.md`: rework rounds, failed checks,
review findings. A worker that does not lower these is revised or retired.
