# Metrics and self-improvement

A skill that does not lower rework is decoration. Measure, then retire.

## Per task

Record in the mission's `retro.md`, or in `.agent/metrics.csv` for ongoing
work:

| Metric | Definition |
|---|---|
| rework rounds | number of times a reviewer or owner rejected the same deliverable |
| failed checks | ledger rows with non-zero exit |
| review findings | findings by severity in `review.md` |
| time to done | wall-clock from claim to `done` |
| tokens | only if the harness reports them; never estimate silently |

Quality gates come first. A lower token count with a failed gate is not a win.

## Skill lifecycle

- `trial` — installed after a passing trial on a real task; measured for a small
  number of uses.
- `active` — lowered rework, failed checks, or review findings across uses.
- `retired` — did not help, or created new failure modes. Record why; keep the
  card.

A third-party skill enters the library only with a card: source, license,
version, trial task, result, when not to use. Local skills carry the same
fields so provenance is never lost.

## Review cadence

After each substantial mission, run a five-minute retro:

1. Which triage class was chosen, and was it right?
2. Which checks failed, and were they caught before delivery?
3. Which claims were `UNVERIFIED`, and did any reach the owner as fact?
4. Which skill or rule helped, and which added work without value?
5. One proposed change, with expected effect and cost if wrong.

## Self-improvement rule

A retro proposes; the owner approves; `VERSION` is bumped; the change lands in
the repo. Nothing is applied silently. Recurring failure patterns become a
rule, a checklist item, or a skill — not a longer prompt.

## Reporting

The router's delivery includes: evidence summary, review verdict, and open
`UNVERIFIED` items. Metrics are for improving the process, not for marketing
the result.
