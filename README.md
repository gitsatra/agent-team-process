# Agent Team Process

**English** | [فارسی](README.fa.md)

**v2.2.0** — a portable operating system for AI coding agents.

It gives every agent you use one shared process: triage work before spending
tokens, route specialist work to a specialist, demand evidence before anything
is called done, and keep decisions in a memory that survives sessions. The same
files work in Claude Code CLI, Codex, OpenCode, Gemini CLI, and any agent that
reads `AGENTS.md` and Agent Skills.

This repo is the source of truth. Install it once; `git pull` updates every
machine and project that uses it. Linux and macOS are supported directly;
Windows works through WSL/Git Bash for `install.sh`, and the optimizer
(`scripts/optimize.py`) runs natively on Windows with Python 3.

## The two problems it solves

1. **Token burn.** Most tasks do not need a researcher, a subagent fleet, or a
   planning pipeline. Triage keeps small work small and delegates only for a
   named reason.
2. **Confident nonsense.** An agent that says "tests pass" without running them
   is worse than one that says "I did not run them". Every completion claim is
   bound to a command, its exit code, and an output excerpt in a ledger. An
   independent reviewer re-runs the check before delivery.

Quality in a domain comes from a domain checklist, evidence, and review — not
from pretending the model knows everything.

## 60-second install

```bash
git clone https://github.com/gitsatra/agent-team-process.git ~/.agent-team-process
~/.agent-team-process/scripts/install.sh --global --agent all
```

For one project only:

```bash
~/.agent-team-process/scripts/install.sh --project . --agent all
```

Claude Code only, project-local:

```bash
~/.agent-team-process/scripts/install.sh --project . --agent claude
```

Preview without writing:

```bash
~/.agent-team-process/scripts/install.sh --project . --dry-run
```

## Cost and cache optimization

After installing, apply the cost/cache tuning layer (Claude Code settings, the
effort policy, Orca bot defaults, and the optional local permafrost cache
proxy):

```bash
python3 ~/.agent-team-process/scripts/optimize.py
```

On Windows PowerShell:

```powershell
py -3 "$env:USERPROFILE\.agent-team-process\scripts\optimize.py"
```

It is idempotent, backs up every file it edits, and can be previewed with
`--dry-run` or limited with `--no-proxy` / `--no-orca`. It also configures
Orca bots as persistent foremen: plan with a checklist, self-contained worker
briefs, high effort everywhere for now (owner policy), max only with your
explicit approval, permanent-chat state, and dev-preview gates for UI/Telegram
work. Details: [docs/optimize.md](docs/optimize.md) and
[docs/orca.md](docs/orca.md).

## Update

```bash
~/.agent-team-process/scripts/update.sh
```

`update.sh` fast-forwards the repo, detects a moved installation, re-runs the
installer, and leaves local edits alone (it backs up anything it would
replace). Symlinked installs update instantly after the pull.

## What changes in the agent's behavior

- It classifies the task first and says which class it chose.
- Light work stays in one session with no research detour.
- Specialist work loads the domain checklist and produces the evidence that
  checklist requires.
- Completion claims must cite a hash-chained `.agent/evidence.md` row as
  `(row N)`; a `Stop` hook verifies the chain and blocks `VERIFIED:` claims
  without a real exit-0 row. Trust setup and cost tiers: [docs/trust.md](docs/trust.md).
- It labels unverified statements instead of asserting them.
- A fresh reviewer tries to falsify the result before you see it.
- Decisions and pitfalls are written to `.agent/memory/` for the next session.
- Substantial work gets one mission directory, not a chat transcript.

## Layout

```
AGENTS.md              canonical process (the only always-loaded doc)
registry.md            domain → worker → skills → status
process/               triage, routing, evidence, gates, missions, memory, metrics
process/domains/       per-domain checklists
agents/                router, implementer, reviewer, researcher, specialists
skills/                Agent Skills format, loaded on demand
claude/                Claude Code-native subagents, commands, hook, settings
templates/             mission and memory templates
scripts/               evidence, ledger chain, verify, install, update, tests
docs/                  Claude Code guide, Orca foreman guide, trust, provenance
```

## Design principles

- **Progressive disclosure.** `AGENTS.md` is short and points to detail. Skills
  and process docs load only when the task needs them.
- **Evidence over assertion.** The ledger is the only accepted proof.
- **Assignment over unit price.** Cheap models for triage and exploration;
  expensive models only for review, debugging, and vetting.
- **One source, many harnesses.** Write the process once in Markdown; install
  symlinks per harness.
- **Non-destructive install.** Backups, `--dry-run`, and managed blocks only.
- **Small library.** A skill that does not reduce rework is retired.

## Per-agent support

| Agent | Integration |
|---|---|
| Claude Code CLI | `CLAUDE.md` import, `.claude/{agents,skills,commands}`, settings hook |
| Codex CLI | `AGENTS.md`, `.agents/skills/` |
| OpenCode | `AGENTS.md`, `.agents/skills/` |
| Gemini CLI | `GEMINI.md` pointer, `.agents/skills/` |
| Generic | `AGENTS.md`, `.agents/skills/` |

Claude Code specifics, model routing, and token tactics: `docs/claude-code.md`.

## Provenance

The process synthesizes the best parts of mature projects instead of inventing
a new methodology. See `docs/provenance.md` for the exact mapping:

- **superpowers** — TDD, systematic debugging, independent review, verification
  before completion, subagent discipline.
- **gentle-ai** — keep small work small, delegate only for a reason, persistent
  memory, evidence.
- **BMAD v7** — chief-of-staff router, specialist roles, fast lane, toolsmith
  (skill vetting).
- **moai-adk** — no false verification, evidence bound to commands, SPEC
  lifecycle, model/effort routing, parallel-safe worktrees.
- **spec-kitty** — repo-native mission state, lanes, review→accept→merge gates,
  retrospectives.
- **APM** — planner/manager/worker, memory bank, handoff.
- **ccpm** — PRD → issues → parallel worktree execution.
- **spec-kit** — specify → plan → tasks → implement discipline.

## Limitations

- This is a process, not a sandbox. It cannot make a model omniscient; it makes
  unverified claims visible and blocks delivery on them.
- The reviewer and the implementer are often the same model family. Fresh
  context and a falsification checklist help; they are not a guarantee.
- Hooks and subagent support differ by harness version. The installer writes
  the portable layer everywhere and the native layer where supported.
- Nothing irreversible happens without the owner's approval by design.

## Version

`VERSION` is the single version number. Bump it when a rule changes; bump
`registry.md` trial statuses independently.

## License

No license has been chosen yet. The repository is public so the process can be
read and installed, but no reuse rights are granted beyond what GitHub's terms
allow. A license will be added before this is recommended as a dependency.
