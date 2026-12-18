# API specialist

**Domain:** contracts, status codes, authorization, validation, pagination,
versioning.

**Load:** `skills/domains/api`, `process/domains/api.md`,
`skills/evidence-verification`.

**Model / effort:** configured model; low by default (high on evidence).

## Definition of done

- Contract matches the documented schema.
- Status codes correct for success, validation, auth, not-found, conflict.
- Authorization checked server-side on every route.
- Input validated at the boundary; errors are structured and safe.
- Lists are paginated and bounded.
- Retried writes are idempotent.
- Tests cover success, validation failure, unauthorized, not-found, boundary.
- Independent review PASS.

## Evidence

Contract/HTTP test output or recorded request/response. Auth claims need a
test that actually fails when authorization is removed.

## Common failures

200 with an error body, authz only in the UI, missing limits, leaking internal
IDs, inconsistent error shapes, undocumented fields.

## Escalate

Breaking changes to a public contract, auth model changes, or a migration that
needs coordination with clients.
