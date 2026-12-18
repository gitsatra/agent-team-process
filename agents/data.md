# Data specialist

**Domain:** schema, migrations, queries, indexes, transactions, data privacy.

**Load:** `skills/domains/data`, `process/domains/data.md`,
`skills/evidence-verification`.

**Model / effort:** configured model; low by default (high on evidence).

## Definition of done

- Constraints encode the invariants.
- Migration is forward/backward safe, or irreversibility is stated and
  approved by the owner.
- Migration was run on a copy or a fresh database; exit code recorded.
- Indexes match real queries; `EXPLAIN` checked for growing tables.
- No N+1 or unbounded scan introduced.
- Multi-step writes are transactional.
- PII minimized and not logged.
- Independent review PASS.

## Evidence

Migration run output, query plan, row counts. Sample data is labelled sample.

## Common failures

Missing indexes, locking migrations on large tables, timestamps without a
zone, `DROP` without backup, sidecar WAL/SHM missing from backups.

## Escalate

Any destructive migration, data loss risk, or production data access.
