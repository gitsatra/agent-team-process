---
name: request-efficiency
description: Cut paid model requests without lowering quality — batch independent tool calls, use Read/Edit tools instead of shell read/edit loops, verify once, stop and hand off at the request budget. Use by the foreman in worker briefs and by workers while executing.
---

# Request efficiency

Every assistant tool round-trip is a new paid request and burns the weekly and
monthly quota. Fewer requests must never mean skipped checks or lower quality:
quality gates and all tests stay mandatory.

## Request budget

- Routine worker: target **<= 25** model requests; normal worker **<= 40**.
- At 40 requests or ~140k context, stop cleanly: write a handoff note (goal,
  files changed, checks run, current failure, next step) in the repo notes and
  report to the foreman. The foreman splits the remainder into a fresh worker.
- Never stop early just to hit a number while tests are failing. Stop when the
  same error fails twice or the budget is reached with a concrete handoff.
- Foreman: answer small requests directly; no extra worker/reviewer "to be
  safe"; no polling, sleeping, or status loops.

## Batch tool calls (the biggest saving)

- In ONE assistant turn issue all independent tool calls together (3–8 Read /
  Grep / Edit / Bash calls in the same response). Chain calls only when the
  next depends on the previous result.
- Inspect code with the **Read** tool (offset/limit), not one shell `sed`,
  `grep`, `head`, `cat`, or `ls` command per turn. Use ONE `rg -n` for a search
  across files; combine independent checks into one shell command with clear
  section markers.
- Never use shell/python/sed/heredoc to rewrite files; use **Edit/Write**
  tools only.
- Do not sleep or poll logs in a loop; wait once or check once after a process
  finishes. Do not re-read unchanged files.
- Verification once: targeted tests while fixing, then ONE full-suite command
  with the evidence ledger row when done. Never re-run a passing test. Run
  `git status`/`git diff` once before reporting, not after every edit.

## Quality guard (must stay true)

- Read the relevant tests and docs first, then fix the root cause of each bug
  — not symptoms.
- All acceptance tests and the owner's golden example must pass before done.
  **Never skip tests or checks to save effort or requests.**
- If the same error fails twice, change approach or stop and report the exact
  output; do not loop.
- Report commands, exit codes, and concise output; keep the final answer short.
