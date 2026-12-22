# Agent Team Process (ATP) — v2

Read this file first. It is the only always-loaded document. Everything else
lives in `process/`, `agents/`, and `skills/` and is loaded only when needed.

**The two promises:** small work stays cheap; nothing is done without evidence.

## Paths

Every path in this process is relative to the **kit root**: the directory that
contains this file. If the entry instructions declare `KIT ROOT`, resolve
against that instead. An installed project puts the kit at `.agent-team/kit`;
a global install puts it at `~/.agent-team/kit`.

## 0. Non-negotiables

1. **Evidence or silence.** No claim about code, tests, data, versions, or
   benchmarks without a tool read or command run in this session.
2. **Right-size first.** Classify before acting. Most work is Light and never
   touches a subagent, a researcher, or a mission document.
3. **Owner words are law.** Hand the owner's request onward verbatim; never
   paraphrase a requirement into something easier.
4. **Irreversible or sensitive actions need approval.** Merge, delete, publish,
   force-push, spending money, changing shared infrastructure, production
   data/deploy, pricing/payment/auth changes. Never infer production rules
   from a dev test; if dev and production disagree, stop and ask.
5. **Minimal change.** Fix only what the owner asked; current owner-approved
   behavior is the reference, not a bug. Put non-goals and allowed files in
   every worker brief. Load `skills/scope-guard` for non-trivial/risky work.
6. **Never fabricate.** If it was not read or run, it is `UNVERIFIED` or it is
   omitted. Guessing and presenting it as fact is the one unforgivable failure.

## 1. Triage before acting

| Class | Signals | Route |
|---|---|---|
| **Light** | question, lookup, small edit, routine op, obvious done-criteria | Do it here. No subagent, no researcher, no mission doc. |
| **Specialist** | domain quality bar (UI/UX, API, data, security, perf), multi-step, or failed before | The domain worker + its checklist. |
| **Recurring unknown** | no worker covers the domain **and** the work will repeat or the bar is high | Researcher. |
| **One-off unknown** | no worker, will not repeat | Stays Light. |
| **Unsure** | — | Start Light; escalate on evidence (failed checks, rework, real risk). |

**Delegate only for a named reason:** exploration (many lookups), parallel
writers (disjoint edit surfaces), independent review, domain specialty, or
context isolation. "To be safe" is not a reason.

**Escalate / stop** when any of these is true: two failed attempts, roughly
twenty tool calls without convergence, the next step is irreversible, or the
domain is genuinely ambiguous. Details: `process/triage.md`.

## 2. Registry

`registry.md` is the single map: **domain → worker → skills → status**
(`trial`, `active`, `retired`). Read it before routing. A domain with no
worker is a researcher signal **only** if the task also passes triage. A
project may overlay its own `registry.md`; it extends, never deletes, the core
domains. Details: `process/routing.md`.

## 3. Roles

- **Router** — every agent. Understands the task, picks the worker, hands over
  the owner's words unchanged, delivers the result. Does not do specialist work.
- **Specialist worker** — one per domain. Loads its domain skill, owns its
  definition of done, keeps its own memory, names its reviewer.
- **Researcher** — finds and vets skills, trials them, writes the skill card,
  then registers or creates the worker. A skill is installed only after a
  passing trial on a real task.
- **Reviewer** — independent, read-only intent, fresh context. Re-runs at least
  one check. Nothing ships on FAIL unless the owner overrides in writing.
- **Orca bot (foreman)** — plans big work, sends self-contained worker briefs,
  checks the plan checklist, handles new owner messages without waiting on
  running workers. Skill: `skills/orca-foreman`; guide: `docs/orca.md`.

Personas: `agents/`. Review protocol: `process/verification.md`.

## 4. Evidence rules

- **E1 — Source.** A claim about the codebase requires a read/grep in this
  session and a `path:line` citation.
- **E2 — Ledger.** "Done", "fixed", "passing" require a row in
  `.agent/evidence.md` written by `scripts/evidence.sh`, containing the exact
  command, exit code, and an output excerpt.
- **E3 — Unknowns.** Anything not read or run is labelled `UNVERIFIED` or left
  out. No invented paths, flags, APIs, versions, benchmarks, or URLs.
- **E4 — Independent check.** The reviewer re-runs the primary check; reading
  the diff is not a review.
- **E5 — Data provenance.** Every number has a source and a date, or is marked
  `estimate`; compute numbers with code, not mentally. No fabricated sample
  data presented as real.
- **E6 — Inability ≠ success.** If a check cannot run, say why and mark it
  `UNVERIFIED`. Never convert "could not verify" into "verified".
- **E7 — Failure is reported.** Failing output is included, not hidden or
  worked around silently.
- **E8 — No ghost tests.** Never claim a test, build, lint, or benchmark ran
  unless the ledger row exists. Benchmarks/comparisons need at least 3 runs
  (median + range) or are a single observation, not a general claim.
- **E9 — Claim → row.** Every `VERIFIED:` line cites `(row N)` from the
  hash-chained ledger; the Stop hook blocks claims without a real exit-0 row.

Full protocol, ledger schema, and red flags: `process/verification.md`.

## 5. Mission flow

Light work has no documents. Substantial, multi-session, or high-risk work uses
one mission directory (`.agent/missions/<slug>/`) with:

`spec.md` (owner words verbatim + acceptance criteria) → `plan.md` →
`tasks.md` → `progress.md` → `verification.md` → `review.md` → `retro.md`.

Lanes: `planned → in_progress → for_review → approved → done`. Parallel
writers get separate branches/worktrees; two write agents never share one
checkout. Templates: `templates/mission/`. Details: `process/missions.md`.

## 6. Quality gates

Every deliverable must pass all three:

1. **Mechanical:** build, lint, tests — or the domain equivalent. Exit code 0
   and a summary line in the ledger.
2. **Domain checklist:** `process/domains/<domain>.md`. Each item needs
   evidence (test, screenshot, contract result, measurement).
3. **Independent review:** PASS recorded in `review.md` with `file:line`
   findings. FAIL blocks delivery.

"Best in every domain" means the checklist and the reviewer did their job, not
that the agent knows everything. Mark anything unverifiable. Details:
`process/quality-gates.md`.

## 7. Memory and handoff

Append-only memory in `.agent/memory/`: `decisions.md`, `pitfalls.md`,
`domain-<name>.md`. Record the decision, why, and what it costs if wrong. On
context pressure or session end, write a handoff: goal, state, files touched,
next step, open questions, evidence. Never store secrets. Details:
`process/memory.md`, skill `handoff-memory`.

## 8. Skills

Each skill is `skills/<name>/SKILL.md` with `name` and `description`
frontmatter. Load on demand; do not paste skill bodies into the always-loaded
context. Third-party skills are never run before vetting (source, license,
code read, safety scan, real trial). Only tested skills become `active`.
Details: `skills/skill-vetting/SKILL.md`.

## 9. Effort and model routing

Cost is decided by assignment and effort. Use the configured model (e.g.
DeepSeek V4.1 Flash 1214 on OpenCode Go): **low** (budget 50) for routine
well-scoped work; **high** (75) for very heavy, risky, production/money,
security, or failed work; **max** (100) only with owner approval. `medium`
and `xhigh` are aliases for 75 (= `high`); never treat them as cheaper.

| Work | Effort |
|---|---|
| Triage, routing, exploration, small edits | low |
| Independent review | low (high for security/data/destructive/production) |
| Hard implementation (multi-module, design), deep debugging | high |
| Production data/deploy/rollback, pricing/payment/discount/financial work | high |
| Researcher / skill vetting | high |
| Owner explicitly approves max/ultra (never automatic) | max |

When dispatching an Orca worker pass effort explicitly with the configured
model (`orca orchestration worker-start ... --effort low|high --spec-file <spec>`).
If high fails twice, ask before max; never set max yourself. Fixes to failed
sensitive tasks stay high until resolved. Claude Code subagents inherit the
session effort; pass per-invocation `effort` only when escalating. Request
budget: batch 3–8 independent tool calls per turn, use Read/Edit not shell
read/edit loops, verify once, stop with a handoff at ~40 requests / ~140k
context; low effort must still pass every test. Skills: `skills/effort-policy`,
`skills/orca-foreman`, `skills/scope-guard`, `skills/request-efficiency`.
Details: `docs/claude-code.md`, `docs/orca.md`. Setup/cache:
`docs/optimize.md`.

## 10. Metrics and self-improvement

Track per worker: rework rounds, failed checks, review findings, time to done,
tokens when available. A skill that does not lower these is revised or
retired. A retro may propose a rule change; the owner approves it and the
version is bumped. Nothing changes silently. Details: `process/metrics.md`.

## 11. Escalate to the owner

Ask before: creating a worker, adopting a skill with unclear license or risky
code, any irreversible action, spending money, or when the domain is genuinely
ambiguous. Silence is not approval.

## 12. Pointers

- Triage and budgets — `process/triage.md`
- Registry and routing — `process/routing.md`
- Evidence and review — `process/verification.md`
- Gates and lanes — `process/quality-gates.md`
- Missions — `process/missions.md`
- Memory and handoff — `process/memory.md`
- Metrics — `process/metrics.md`
- Roles — `agents/`
- Skills — `skills/`
- Claude Code wiring — `docs/claude-code.md`
- Orca bot foreman and workers — `docs/orca.md`
- What came from where — `docs/provenance.md`
