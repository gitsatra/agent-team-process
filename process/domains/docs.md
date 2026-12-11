# Documentation checklist

Docs are code: they are wrong the moment they are stale, and wrong docs are
worse than none.

- [ ] Commands are copy-pasteable and were run as written.
- [ ] Paths, flags, and environment variables match the current code.
- [ ] Version-specific behavior is labelled with the version.
- [ ] Examples have inputs and expected outputs.
- [ ] Links resolve; no dead relative paths.
- [ ] Screenshots match the current UI or are marked historical.
- [ ] Security-sensitive steps call out the risk.
- [ ] The doc says what it is not for, where that matters.
- [ ] No claims about performance or quality without evidence.

Common failures: stale install steps, invented flags, screenshots from an older
UI, examples that silently require a missing file.

Evidence to attach: the command output from running the documented steps.
