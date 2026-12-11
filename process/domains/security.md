# Security checklist

Evidence: audit output, test, or a read `path:line`. "Looks secure" is not
evidence.

- [ ] Trust boundaries are named: what is attacker-controlled.
- [ ] Input validated and encoded for its sink (SQL, shell, HTML, path, URL).
- [ ] Authentication and authorization checked server-side.
- [ ] Secrets come from the environment or a secret store, never the repo.
- [ ] Least privilege for tokens, services, and file permissions.
- [ ] Dependencies audited; new dependency justified and licensed.
- [ ] Errors and logs do not leak secrets or personal data.
- [ ] Rate limits and resource bounds exist on public entry points.
- [ ] File and URL handling blocks traversal and SSRF.
- [ ] For agent skills/tools: no prompt injection, no blind `curl | sh`, no
      destructive command, network access explained.
- [ ] Irreversible actions require explicit approval.

Common failures: auth in the client only, secrets in logs, unvalidated redirect,
unpinned dependencies, `eval`, shell interpolation.

Evidence to attach: audit command + result, relevant `path:line`, threat notes.
