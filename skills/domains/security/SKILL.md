---
name: security
description: Use for security-relevant work — trust boundaries, input handling, auth, secrets, dependencies, and third-party skills. Requires a concrete audit or test, not an assurance.
---

Resolve process paths against KIT ROOT (project: `.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory containing `AGENTS.md`).

# Security domain skill

## When to use

Any change touching auth, input parsing, file/URL handling, secrets,
dependencies, or code execution — including agent skills and hooks.

## Workflow

1. Read `process/domains/security.md`.
2. Name the trust boundaries and what the attacker controls.
3. Trace each input to its sink; encode or validate for that sink.
4. Check authn/authz server-side; least privilege for tokens and files.
5. Audit new dependencies; read new skills before running them.
6. Bound public entry points; block traversal and SSRF.
7. Record the audit output or the failing test that proves the control.
8. Request independent review.

## Evidence required

- Audit command and output, or a test that fails when the protection is
  removed.
- `path:line` for each control.
- A short threat note for non-obvious boundaries.

## Checklist

- [ ] Trust boundaries named.
- [ ] Inputs encoded for their sinks.
- [ ] Authz server-side.
- [ ] Secrets out of repo, logs, errors.
- [ ] Least privilege.
- [ ] Dependencies audited.
- [ ] Rate/resource bounds.
- [ ] File/URL handling safe.
- [ ] Third-party skills read and scanned.
- [ ] Irreversible actions gated.

## Notes

"Looks secure" is not evidence. A control without a test is a hope.
