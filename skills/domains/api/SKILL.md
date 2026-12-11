---
name: api
description: Use for HTTP/API work — contracts, status codes, authorization, validation, pagination, idempotency, and versioning. Carries the API checklist and required contract evidence.
---

Resolve process paths against KIT ROOT (project: `.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory containing `AGENTS.md`).

# API domain skill

## When to use

Any endpoint, RPC method, webhook, or contract change.

## Workflow

1. Read `process/domains/api.md`.
2. Write the contract first: request, response, errors, status codes.
3. Implement validation at the boundary and authorization on the route.
4. Bound lists and define idempotency for retried writes.
5. Test success, validation failure, unauthorized, not-found, and a boundary.
6. Record the test output as evidence.
7. Request independent review.

## Evidence required

- Contract/HTTP test output, or a recorded request/response pair.
- An authorization test that fails when authz is removed.
- The exact schema for anything the owner will consume.

## Checklist

- [ ] Contract matches the documented schema.
- [ ] Status codes correct.
- [ ] Authz server-side on every route.
- [ ] Validation at the boundary.
- [ ] Bounded pagination.
- [ ] Idempotent retried writes.
- [ ] Safe structured errors.
- [ ] Contract tests cover the error paths.

## Notes

A 200 with an error body is a broken API, not a convenience.
