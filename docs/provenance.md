# Provenance — what came from where

This process is a synthesis, not an invention. Each source contributed a
mechanism that earned its place; the rest was left out on purpose.

## superpowers (`obra/superpowers`, MIT)

Adopted:

- **Test-first discipline** — `skills/tdd/SKILL.md`.
- **Systematic debugging** — reproduce, isolate, state the cause, test the fix:
  `skills/systematic-debugging/SKILL.md`.
- **Independent review as a fresh context** — `agents/reviewer.md`,
  `skills/code-review/SKILL.md`.
- **Verification before completion** — the evidence ledger and required
  phrasing, `skills/evidence-verification/SKILL.md`.
- **Subagent discipline** — isolation and review are named reasons, not "look
  thorough": `process/triage.md`.

Left out: the full skill suite and every workflow that assumes the whole
library is loaded. We keep the three procedures that change outcomes and load
them on demand.

## gentle-ai (`Gentleman-Programming/gentle-ai`, MIT)

Adopted:

- **Keep small work small** — the Light class and its budget:
  `process/triage.md`, `AGENTS.md §1`.
- **Delegate for a reason** — the named-reason table with thresholds:
  `process/triage.md`.
- **Persistent memory** — `.agent/memory/` and handoff:
  `process/memory.md`, `skills/handoff-memory/SKILL.md`.
- **Evidence as the product of a session** — `process/verification.md`.

Left out: the full harness/installer and Engram implementation. Our memory is
plain files so it survives any agent.

## BMAD Method v7 (`bmad-code-org/BMAD-METHOD`, MIT)

Adopted:

- **Chief of Staff / router** — `agents/router.md`.
- **Named specialist roles** — `agents/ui-ux.md`, `agents/api.md`,
  `agents/data.md`, `agents/security.md`, `agents/testing.md`,
  `agents/performance.md`.
- **Fast lane vs full depth** — Light vs mission:
  `process/triage.md`, `process/missions.md`.
- **Toolsmith** — the researcher who vets and adapts skills:
  `agents/researcher.md`, `skills/skill-vetting/SKILL.md`.
- **Customization without forking** — the project registry overlay:
  `registry.md`, `process/routing.md`.

Left out: the module ecosystem and mandatory install ceremony. A one-line edit
stays a one-line edit.

## moai-adk (`modu-ai/moai-adk`, Apache-2.0)

Adopted:

- **No false verification** — a completion claim is bound to the command and
  its output: `AGENTS.md §4`, `process/verification.md`.
- **SPEC lifecycle** — plan → run → sync becomes the mission files:
  `process/missions.md`, `templates/mission/`.
- **TRUST 5-style gates** — `process/quality-gates.md`.
- **Model/effort routing** — `docs/claude-code.md`, `AGENTS.md §9`.
- **Parallel-safe worktrees** — `process/quality-gates.md` (parallel work),
  `process/missions.md`.
- **Self-improvement loop with approval** — `process/metrics.md`.

Left out: the Go CLI, MCP server, and external state database. We do not want a
second orchestrator; the harness already is one.

## spec-kitty (`spec-kitty/spec-kitty`, MIT)

Adopted:

- **Repo-native mission state** — `.agent/missions/`:
  `process/missions.md`.
- **Lanes** — `planned → in_progress → for_review → approved → done`:
  `process/quality-gates.md`.
- **Review → accept → merge gates** — Gate 3 and the lane transition rules.
- **Retrospective per mission** — `templates/mission/retro.md`,
  `process/metrics.md`.
- **Multi-agent command parity** — the installer writes the same skills to
  `.claude/` and `.agents/`: `scripts/install.sh`.

Left out: the CLI and release-candidate runtime. Our state is files an agent can
read without a tool.

## APM (`sdi2200262/agentic-project-management`, MPL-2.0)

Adopted:

- **Planner / Manager / Worker separation** — the router, mission spec, and
  specialist workers.
- **Memory Bank** — `.agent/memory/`.
- **Handoff on context fill** — `skills/handoff-memory/SKILL.md`.
- **Human-mediated coordination** — the owner approves irreversible steps.

Left out: the message bus and multi-conversation protocol. It adds a second
state machine; the mission files already carry state.

## ccpm (`automazeio/ccpm`, MIT)

Adopted:

- **Spec → issues → parallel execution** — mission tasks with lanes and
  worktrees.
- **"No vibe coding"** — acceptance criteria before implementation.
- **Disjoint work packages for parallel agents** — `process/quality-gates.md`.

Left out: the GitHub Issues dependency. Not every project wants its plan in an
issue tracker.

## spec-kit (`github/spec-kit`, MIT)

Adopted:

- **Specify → plan → tasks → implement** — the mission flow.
- **A project constitution** — `AGENTS.md` is that constitution.
- **Process over prompt improvisation** — the always-loaded entry point.

Left out: the command set beyond the five that earn their keep.

## What we deliberately did not adopt

- Heavy ceremony for small work.
- A mandatory subagent per task.
- A second orchestrator or state database.
- A SaaS dependency.
- Paid verification or evaluation tiers.
- Any promise of "zero hallucination". The process makes unverified claims
  visible and blocks delivery on them; it cannot make a model omniscient.
