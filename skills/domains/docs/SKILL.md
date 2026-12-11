---
name: docs
description: Use when writing or changing documentation. Requires copy-pasteable commands that were actually run, resolving links, and version-accurate behavior.
---

Resolve process paths against KIT ROOT (project: `.agent-team/kit`; global: `~/.agent-team/kit`; otherwise the directory containing `AGENTS.md`).

# Documentation domain skill

## When to use

READMEs, guides, runbooks, API docs, install instructions, or examples.

## Workflow

1. Read `process/domains/docs.md`.
2. Identify the reader and the task they are trying to complete.
3. Write the steps; run every command as written.
4. Capture the actual output for examples.
5. Check links and relative paths.
6. Mark version-specific behavior and historical screenshots.
7. Request independent review when the doc is a deliverable.

## Evidence required

- The command output from running the documented steps.
- Link check result.

## Checklist

- [ ] Commands ran as written.
- [ ] Paths, flags, env vars match the code.
- [ ] Examples have input and expected output.
- [ ] Links resolve.
- [ ] Screenshots current or marked historical.
- [ ] Security-sensitive steps flagged.
- [ ] No unsourced performance or quality claims.

## Notes

Stale docs are worse than no docs: they are confidently wrong.
