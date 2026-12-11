# Claude Code CLI guide

This is the Claude Code-specific layer. The process itself is portable; this
page covers how to make Claude Code execute it cheaply and reliably.

## Install

Global (all projects, all sessions):

```bash
~/.agent-team-process/scripts/install.sh --global --agent claude
```

Project-local (only this repo):

```bash
~/.agent-team-process/scripts/install.sh --project . --agent claude
```

Preview first:

```bash
~/.agent-team-process/scripts/install.sh --project . --agent claude --dry-run
```

### What lands where

| Target | Project install | Global install |
|---|---|---|
| kit | `.agent-team/kit/` (AGENTS, process, registry, agents, skills, templates, scripts) | `~/.agent-team/kit/` |
| process entry | `CLAUDE.md` imports `AGENTS.md`; `AGENTS.md` declares `KIT ROOT` | managed block in `~/.claude/CLAUDE.md` |
| subagents | `.claude/agents/*.md` | `~/.claude/agents/*.md` |
| skills | `.claude/skills/<name>` symlink | `~/.claude/skills/<name>` symlink |
| commands | `.claude/commands/*.md` | `~/.claude/commands/*.md` |
| hooks | `.claude/hooks/{guard-bash,require-evidence}.sh` | `~/.claude/hooks/*.sh` |
| settings | `settings.json` if absent, else `settings.agent-team.json` | same |

The kit is what makes the evidence scripts and domain checklists reachable
from an installed project. Resolve process paths against `KIT ROOT`.

The installer never overwrites an existing `settings.json`. If one exists, it
writes `settings.agent-team.json` next to it; merge the `hooks` block by hand.
Anything it would replace is backed up under `.agent-team-backup/<timestamp>/`.

## Model and effort routing

Cost is decided by assignment. Triage on a cheap model, review on an expensive
one, implementation in between.

| Work | Model | Effort | Why |
|---|---|---|---|
| Triage / routing | Haiku | low | classification is cheap |
| Exploration / mapping | Sonnet | low | breadth, not depth |
| Implementation | Sonnet | medium | the default workhorse |
| Hard implementation | Opus | medium | only with evidence of difficulty |
| Independent review | Opus | high | judgment, fresh context |
| Deep debugging | Opus | high | causal reasoning |
| Research / vetting | Opus | high | rare, high stakes |

Use the session model for the outer loop; set `model:` in each subagent file.
Do not run the reviewer on the implementer's model and context: that is the
same blind spot twice.

## Token tactics

1. **Progressive disclosure.** `AGENTS.md` is short and points to `process/`.
   Load a process file or a skill only when the task needs it. Never preload
   `skills/`.
2. **Do not re-read what is already in context.** `AGENTS.md` is imported into
   `CLAUDE.md`; reading it again is waste.
3. **Search before reading.** Grep/Glob to the region, then Read with
   offset/limit. Avoid whole-repo reads.
4. **Subagents for isolation, not size.** A subagent is worth it when its
   output would otherwise flood the main context, or when review must be fresh.
5. **Keep tool output out of the answer.** Quote the one line that matters.
6. **Stable prompt prefix.** Keep `CLAUDE.md`/`AGENTS.md` stable within a
   session; prompt caching only helps when the prefix does not churn.
7. **One mission per clean session.** Start substantial work with `/clear` and
   read the handoff; do not carry two unrelated missions in one context.
8. **Disable unused MCP servers.** Every tool schema is paid on every turn.
9. **The reviewer gets the spec, diff, and ledger — not your narrative.**

## Subagents

Installed under `.claude/agents/`:

- `router` — classify and route, no work.
- `explorer` — read-only map with `path:line`.
- `implementer` — test-first implementation.
- `reviewer` — fresh-context falsification.
- `researcher` — skill vetting, only after triage.

Invoke by name: "Use the router subagent on this request." Claude Code may
choose them automatically from their `description`; the descriptions are
written to trigger on the right work.

## Slash commands

| Command | Does |
|---|---|
| `/triage <task>` | classify only, no work |
| `/mission <intent>` | create a mission spec and stop for approval |
| `/verify` | run checks and record evidence |
| `/review [spec]` | dispatch the independent reviewer |
| `/handoff` | write memory and a one-page handoff |

## Hooks

`claude/hooks/guard-bash.sh` is a `PreToolUse` guard. It blocks a short list:
recursive delete of root or home (`-rf` or `-fr`), force push, hard reset,
`git clean -fdx`, `mkfs`, `dd` to a device, `DROP/TRUNCATE TABLE`, world-
writable root, fork bombs. Exit code 2 blocks the call and shows its message.

`claude/hooks/require-evidence.sh` is a `Stop` hook. If the reply claims
`VERIFIED:` and no `.agent/evidence.md` rows exist, it blocks stopping and
tells the agent to run the checks or restate as `UNVERIFIED`. It is the one
mechanical enforcement of the evidence rule; it is deliberately narrow.

They are guards, not a sandbox. They do not catch everything, and they should
not be the only protection. Test the guard:

```bash
echo '{"tool_input":{"command":"git push --force"}}' | ~/.claude/hooks/guard-bash.sh; echo "exit=$?"
# expect exit=2
```

## Verify the install

```bash
ls -l .claude/skills | head          # symlinks into the repo
ls .claude/agents/*.md               # router, reviewer, ...
head -5 CLAUDE.md                    # @AGENTS.md import
```

In a Claude Code session, ask: "Use the router subagent to classify: rename a
variable in one file." It should answer `Light` and no subagent work.

## Troubleshooting

- **Skills or commands do not appear:** start a new session; Claude Code loads
  these at session start.
- **Hook does not run:** check the executable bit
  (`chmod +x ~/.claude/hooks/guard-bash.sh`) and that the path in
  `settings.json` is absolute.
- **Broken symlinks after moving the repo:** run
  `~/.agent-team-process/scripts/update.sh`; it detects stale links and
  re-creates them.
- **Settings conflict:** the installer refuses to overwrite. Merge
  `settings.agent-team.json` into your own settings.
- **Reviewer too expensive:** use `PASS WITH NOTES` only for trivial changes,
  and keep the reviewer fresh for anything that touches behavior.

## Update

```bash
~/.agent-team-process/scripts/update.sh
```

Fast-forwards the repo and re-runs the installer. Symlinked skills and agents
pick up changes immediately; copied managed blocks are re-generated.
