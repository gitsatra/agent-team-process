---
name: data
description: Use for schema, migration, query, index, transaction, and data-privacy work. Requires migration evidence and query plans before delivery.
---

Resolve process paths against KIT ROOT (project: `.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory containing `AGENTS.md`).

# Data domain skill

## When to use

Schema changes, migrations, query changes, indexing, data imports, or anything
that touches stored state.

## Workflow

1. Read `process/domains/data.md`.
2. State the invariants and encode them as constraints.
3. Write the migration; state whether it is reversible.
4. Run it on a copy or a fresh database; record the exit code.
5. Check query plans for growing tables; add indexes that match real queries.
6. Wrap multi-step writes in a transaction.
7. Classify the data: PII, retention, logging.
8. Request independent review.

## Evidence required

- Migration run output and exit code.
- `EXPLAIN` output for changed queries.
- Row counts or dataset description. Sample data labelled sample.

## Checklist

- [ ] Constraints encode invariants.
- [ ] Migration reversible, or irreversibility stated and approved.
- [ ] Migration ran successfully on a copy.
- [ ] Indexes match real queries.
- [ ] No N+1 or unbounded scan.
- [ ] Transactions around multi-step writes.
- [ ] PII minimized and not logged.
- [ ] Backups include sidecar files.

## Notes

A destructive migration is an owner decision, not an implementation detail.
