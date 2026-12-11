# Data checklist

Evidence: migration run output, query plan, or measurement.

- [ ] Schema matches the model; constraints encode the invariants.
- [ ] Migration is forward and backward safe, or irreversibility is stated.
- [ ] Migration tested on a copy or a fresh database.
- [ ] Indexes exist for the queries actually used; plan checked.
- [ ] No N+1 query pattern; no full scan on a growing table.
- [ ] Transactions wrap multi-step writes.
- [ ] Nulls, duplicates, and time zones have defined behavior.
- [ ] PII is minimized, access-controlled, and not logged.
- [ ] Backup/restore path includes sidecar files (WAL/SHM).
- [ ] Sample data is labelled sample; no fabricated production data.

Common failures: unbounded queries, missing indexes, migrations that lock a
large table, timestamps without a zone, destructive `DROP` without backup.

Evidence to attach: `EXPLAIN` output, migration exit code, row counts.
