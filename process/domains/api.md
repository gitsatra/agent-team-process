# API checklist

Evidence: contract/HTTP test output, or a recorded request/response.

- [ ] Contract matches the documented schema; no undocumented fields.
- [ ] Status codes are correct: 2xx, 400 validation, 401/403 auth, 404, 409,
      422, 429, 5xx.
- [ ] Authorization checked on every route, not only authentication.
- [ ] Input validation at the boundary; unknown fields rejected or ignored
      deliberately.
- [ ] Errors are structured and safe: no stack traces, SQL, or secrets.
- [ ] Pagination is bounded; no unbounded list endpoint.
- [ ] Idempotency for retried writes; duplicate requests do not duplicate data.
- [ ] Timeouts and retries are defined; no infinite waits.
- [ ] Versioning/deprecation path is explicit.
- [ ] Tests cover success, validation failure, unauthorized, not-found, and a
      boundary case.

Common failures: 200 with an error body, authz only in the UI, missing limits,
leaking internal IDs, inconsistent error shapes.

Evidence to attach: test names + results, example requests/responses.
