# Agent Team Process v2 Implementation Plan

> **For agentic workers:** Execute inline (owner requested immediate execution). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a portable, versioned agent-team process that keeps token spend low while making every "done" claim evidence-backed, with domain quality gates that work in Claude Code CLI, Codex, OpenCode, and other AGENTS.md-aware agents.

**Architecture:** The repo is the single source of truth. `AGENTS.md` is the only always-loaded document and points to `process/` for detail (progressive disclosure). Roles live in `agents/`, reusable procedures in `skills/` (Agent Skills format), Claude Code-native wiring in `claude/`, and shell tooling in `scripts/` (`evidence.sh`, `verify.sh`, `install.sh`, `update.sh`). Installation creates symlinks so `git pull` updates every machine; project overlays add a `registry.md` without forking the core.

**Tech Stack:** Markdown, POSIX/Bash shell, git. No runtime dependencies beyond `bash`, `git`, coreutils. Windows via WSL/Git Bash.

**Spec:** Owner requirements in the thread plus `README.md` and `registry.md` v1 in this repo.

## Global Constraints

- `AGENTS.md` stays ≤ 200 lines; every other rule is referenced, not repeated.
- Every completion claim is bound to a recorded command + exit code + output excerpt. The only accepted proof is the evidence ledger written by `scripts/evidence.sh`.
- Facts about code require a tool read in the current session and a `path:line` citation; unverifiable statements are labelled `UNVERIFIED`, never asserted.
- Installation is idempotent, backs up before overwrite, supports `--dry-run`, and never deletes user files.
- Skills use the Agent Skills layout: `skills/<name>/SKILL.md` with `name` and `description` frontmatter.
- Claude Code integration uses native surfaces only: `CLAUDE.md` import, `.claude/agents/`, `.claude/skills/`, `.claude/commands/`, `settings.json` hooks.
- No secrets, tokens, or private paths in the repo. Version starts at `2.0.0`.
- Token discipline: no researcher for Light work; subagents only for a named reason; model/effort routed by role.

## Review Focus

1. Installer overwriting an existing `settings.json`, `CLAUDE.md`, `AGENTS.md`, or skill with the same name.
2. Symlinked skills when the repo moves or is cloned to another path; `update.sh` must detect a stale link.
3. Evidence ledger missing, unwritable, or written outside the project; failure path must still exit with the command's code.
4. Reviewer subagent with write capability or no fresh context; it must be able to falsify, and must re-run at least one check.
5. Docs that grow the always-loaded context; a 40 KB `AGENTS.md` defeats the token goal.
6. Hook that blocks legitimate commands or fails open silently.
7. Skill name collisions across project/global installs; last install wins silently.

---

### Task 1: Skeleton, canonical `AGENTS.md`, `VERSION`, `README.md`

**Files:**
- Create: `VERSION`, `AGENTS.md`
- Modify: `README.md`
- Create: `process/` (directory)

**Interfaces:**
- Produces: the canonical process entry point that every other file references.

- [ ] **Step 1: Write `VERSION`** containing `2.0.0`.
- [ ] **Step 2: Write `AGENTS.md`** with sections: Triage, Registry, Roles, Evidence rules (E1–E8), Mission flow, Quality gates, Memory/handoff, Escalation, Pointers. Keep ≤ 200 lines.
- [ ] **Step 3: Rewrite `README.md`** with: what it is, 60-second install, update, layout, design principles, provenance summary, limitations.
- [ ] **Step 4: Verify** `wc -l AGENTS.md` ≤ 200 and every `process/*.md` referenced exists (after Task 2).
- [ ] **Step 5: Commit** `feat: canonical process entry point`.

### Task 2: Process documents

**Files:**
- Create: `process/triage.md`, `process/routing.md`, `process/verification.md`, `process/quality-gates.md`, `process/missions.md`, `process/memory.md`, `process/metrics.md`
- Create: `process/domains/` checklists for ui-ux, api, data, security, performance, testing, docs

**Interfaces:**
- Consumes: `AGENTS.md` section names.
- Produces: exact rules referenced by skills and agents.

- [ ] **Step 1: `triage.md`** — Light / Specialist / Recurring-unknown; token budgets; named delegation reasons (exploration, parallel writers, independent review, domain specialty, context isolation); escalation triggers (2 failed attempts, > ~20 tool calls, irreversible action).
- [ ] **Step 2: `routing.md`** — router duties, registry read, handover format (owner words verbatim), no specialist work by router.
- [ ] **Step 3: `verification.md`** — E1–E8 evidence rules; ledger schema; red flags; required phrasing (`verified`, `unverified`, `failed`); reviewer falsification checklist.
- [ ] **Step 4: `quality-gates.md`** — universal DoD + per-domain evidence requirements; lane model `planned → in_progress → for_review → approved → done`.
- [ ] **Step 5: `missions.md`** — when a mission is warranted; files `spec.md`, `plan.md`, `tasks.md`, `progress.md`, `verification.md`, `review.md`, `retro.md`; light work skips all.
- [ ] **Step 6: `memory.md`** — `.agent/memory/{decisions,pitfalls,domain-*}.md`; handoff format; pruning rule.
- [ ] **Step 7: `metrics.md`** — rework rounds, failed checks, review findings, time-to-done, tokens; retire rule.
- [ ] **Step 8: domain checklists** — one file per domain with pass/fail evidence and common failure modes.
- [ ] **Step 9: Commit** `feat(process): triage, evidence, gates, memory, metrics`.

### Task 3: Registry

**Files:**
- Modify: `registry.md`

**Interfaces:**
- Produces: domain → worker → skills → status table consumed by router.

- [ ] **Step 1: Rewrite registry** with rows: UI/UX, API, Data, Security, Performance, Testing, Docs, Research; columns worker/skills/status/evidence; status `trial|active|retired`.
- [ ] **Step 2: Add overlay rule** — project `registry.md` extends, never deletes, core domains.
- [ ] **Step 3: Commit** `feat(registry): domain map with trial/active/retired`.

### Task 4: Agents and skills

**Files:**
- Create: `agents/{router,implementer,reviewer,researcher,ui-ux,api,data,security,testing}.md`
- Create: `skills/{triage,evidence-verification,mission-spec,code-review,systematic-debugging,tdd,handoff-memory,skill-vetting}/SKILL.md`
- Create: `skills/domains/{ui-ux,api,data,security,performance,testing,docs}/SKILL.md`
- Modify: `skills/_template/SKILL.md`

**Interfaces:**
- Consumes: process rules; domain checklists.
- Produces: personas and procedures discoverable by any Agent Skills harness.

- [ ] **Step 1: Personas** — router, implementer, reviewer (read-only intent, re-runs checks), researcher (vetting workflow), specialists (load domain skill, own DoD, reviewer).
- [ ] **Step 2: Core skills** — triage, evidence-verification, mission-spec, code-review, systematic-debugging, tdd, handoff-memory, skill-vetting. Each with crisp workflow + checklist.
- [ ] **Step 3: Domain skills** — UI/UX, API, data, security, performance, testing, docs; each encodes the matching `process/domains/` checklist.
- [ ] **Step 4: Template** — update `skills/_template/SKILL.md` with provenance, license, trial fields.
- [ ] **Step 5: Verify** every `SKILL.md` has `name` and `description`; names match directory.
- [ ] **Step 6: Commit** `feat: roles and agent skills`.

### Task 5: Claude Code layer

**Files:**
- Create: `CLAUDE.md`, `claude/agents/*.md`, `claude/commands/{triage,mission,verify,review,handoff}.md`
- Create: `claude/settings.template.json`, `claude/hooks/guard-bash.sh`
- Create: `docs/claude-code.md`

**Interfaces:**
- Consumes: `AGENTS.md`, agents, skills.
- Produces: Claude Code-native install surface.

- [ ] **Step 1: `CLAUDE.md`** — thin: `@AGENTS.md` plus Claude-specific execution rules (subagent model routing, verification command).
- [ ] **Step 2: Subagents** — `router`, `reviewer`, `researcher`, `explorer`, `implementer` with `name`, `description`, `tools`, `model`; reviewer read-only-ish and fresh-context.
- [ ] **Step 3: Commands** — `/triage`, `/mission`, `/verify`, `/review`, `/handoff`.
- [ ] **Step 4: Hook** — `guard-bash.sh` blocks `rm -rf /`, `git push --force`, `git reset --hard`, `mkfs`, `dd of=/dev/`, `DROP TABLE`, fork bombs; exits 2 with reason; fails closed only for those patterns.
- [ ] **Step 5: Settings template** — permissions + `PreToolUse` Bash hook; documented as merge-not-overwrite.
- [ ] **Step 6: `docs/claude-code.md`** — install project/global, model/effort routing table, token tips (progressive disclosure, subagent isolation, cache-stable docs), hook enablement, troubleshooting.
- [ ] **Step 7: Commit** `feat(claude): native subagents, commands, hook`.

### Task 6: Evidence and verification tooling (TDD)

**Files:**
- Create: `scripts/evidence.sh`, `scripts/verify.sh`, `scripts/tests/run.sh`

**Interfaces:**
- Produces: `evidence.sh <label> -- <command...>` runs the command, appends a Markdown row to `.agent/evidence.md`, exits with the command's code. `verify.sh` auto-detects `pnpm`/`npm`/`cargo` and runs lint+test, falling back to `AGENTS.md`-declared commands.

- [ ] **Step 1: Write failing tests** in `scripts/tests/run.sh` for: success row, failure row keeps exit code, excerpt truncation, missing project dir, ledger path override.
- [ ] **Step 2: Run tests** — expected FAIL (scripts absent).
- [ ] **Step 3: Implement `evidence.sh`** with `set -uo pipefail` (not `-e`, must capture failures), temp capture, 200-char excerpt, ISO timestamp, shell-quoted command.
- [ ] **Step 4: Implement `verify.sh`** with detection and explicit failure output.
- [ ] **Step 5: Run tests** — expected PASS.
- [ ] **Step 6: Commit** `feat(tooling): evidence ledger and verify`.

### Task 7: Installer and updater (TDD)

**Files:**
- Create: `scripts/install.sh`, `scripts/update.sh`, `scripts/uninstall.sh`
- Modify: `scripts/tests/run.sh`

**Interfaces:**
- `install.sh [--global|--project DIR] [--agent claude|codex|opencode|gemini|agents|all] [--dry-run] [--force]`
- Symlinks skills/agents/commands; creates or appends managed blocks in `CLAUDE.md` / `AGENTS.md` / `GEMINI.md`; backs up replaced files to `.agent-team-backup/<timestamp>/`.
- `update.sh` pulls `--ff-only`, detects stale symlinks/moved repo, re-runs install.

- [ ] **Step 1: Write failing tests** — project install creates expected links; second install is idempotent; existing file backed up; `--dry-run` writes nothing; global install under temp `HOME`; managed block appears once.
- [ ] **Step 2: Run tests** — FAIL.
- [ ] **Step 3: Implement `install.sh`** with per-agent target maps and safe helpers.
- [ ] **Step 4: Implement `update.sh` and `uninstall.sh`**; uninstall removes only managed links/blocks.
- [ ] **Step 5: Run tests** — PASS; also `shellcheck` if available, else `bash -n`.
- [ ] **Step 6: Commit** `feat: idempotent installer, updater, uninstaller`.

### Task 8: Mission and memory templates, provenance

**Files:**
- Create: `templates/mission/{spec,plan,tasks,progress,verification,review,retro}.md`
- Create: `templates/memory/{decisions,pitfalls}.md`
- Create: `docs/provenance.md`

**Interfaces:**
- Produces: copy-ready artifacts used by `/mission` and memory skill.

- [ ] **Step 1: Mission templates** — spec captures owner words verbatim; verification template mirrors ledger schema; review template has verdict + file:line findings.
- [ ] **Step 2: Memory templates** — append-only decision and pitfall logs with date and source.
- [ ] **Step 3: `docs/provenance.md`** — table: source project → adopted idea → file. Cover gentle-ai, BMAD v7, moai-adk, spec-kitty, APM, ccpm, spec-kit, superpowers.
- [ ] **Step 4: Commit** `docs: mission templates and provenance`.

### Task 9: Structure tests, validation, push

**Files:**
- Create: `scripts/tests/check-structure.sh`
- Modify: `scripts/tests/run.sh`

- [ ] **Step 1: Structure test** — required files exist; every relative Markdown link resolves; every skill has frontmatter; `AGENTS.md` ≤ 200 lines.
- [ ] **Step 2: Run all tests** (`bash scripts/tests/run.sh`) and `bash -n` every script.
- [ ] **Step 3: Commit** `test: structure and link checks`.
- [ ] **Step 4: Merge to `main` and push**; if credentials are unavailable, request a scoped token from the owner and push once, then remove the credential.
- [ ] **Step 5: Report** what changed, install commands per agent, and how to verify.

## Self-Review

- Spec coverage: triage/token → Task 2; anti-hallucination → Tasks 2/6; domain quality → Tasks 2/4; multi-harness → Tasks 4/5/7; Claude Code optimization → Task 5; repo updates/portability → Tasks 7/9; "best of each" → Task 8.
- Types/names consistent: `evidence.sh`, `.agent/evidence.md`, `verification.md`, statuses `trial|active|retired`.
- Review Focus items each have a test in Task 6/7/9.
- No step is undecided: install paths and frontmatter fields are specified.
