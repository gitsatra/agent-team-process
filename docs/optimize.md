# Cost and cache optimization (Claude Code + Orca)

`scripts/optimize.py` is the single, idempotent entry point. It works on Linux,
macOS and Windows with Python 3 only (no bash required) and backs up every file
it changes (`*.bak-atp-<timestamp>`).

```bash
# preview first (writes nothing)
python3 scripts/optimize.py --dry-run

# apply everything it can detect
python3 scripts/optimize.py
```

Windows PowerShell:

```powershell
py -3 scripts\optimize.py --dry-run
py -3 scripts\optimize.py
# or: .\scripts\optimize.ps1
```

## What it applies

1. **Claude Code settings** (`~/.claude/settings.json`):
   - `effortLevel: "high"` (current owner policy: everything runs at high;
     `low` is not used anywhere). `max` still requires the owner's explicit
     approval. DeepSeek 1214 tiers: high=75, max=100; `medium`/`xhigh` map to
     75 and equal `high`.
   - `autoCompactWindow: 200000`.
   - Removes conflicting keys: `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`,
     `CLAUDE_CODE_DISABLE_1M_CONTEXT`, `CLAUDE_CODE_EFFORT_LEVEL` (the last one
     would block per-task escalation).
   - `env`: `BASH_MAX_OUTPUT_LENGTH=12000`, `MAX_MCP_OUTPUT_TOKENS=8000`,
     `CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1`,
     `CLAUDE_CODE_DISABLE_AGENT_PROGRESS_SUMMARIES=1`,
     `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`,
     `CLAUDE_CODE_ATTRIBUTION_HEADER=0`, `ENABLE_TOOL_SEARCH=true`, and
     `CLAUDE_CODE_SUBAGENT_MODEL` copied from `ANTHROPIC_MODEL` when missing.
2. **Claude Code `CLAUDE.md`**: the managed token-discipline block
   (`<!-- token-discipline:begin --> ... <!-- token-discipline:end -->`):
   short answers, narrow reads, bounded tool output, parallel tool calls,
   combined final verification, high effort everywhere.
3. **Policy skills**: `skills/effort-policy`, `skills/orca-foreman`,
   `skills/scope-guard`, `skills/request-efficiency`, `skills/bot-continuity`
   and `skills/ui-visual-quality` linked into `~/.claude/skills/` and into
   every Orca bot's `skills/` folder. The request-efficiency skill encodes the
   request budget, tool batching, Read/Edit-only rule and one-time verification
   rules; bot-continuity keeps the permanent bot chat reliable across
   compaction; ui-visual-quality gates UI/Telegram/channel changes with real
   dev previews.
4. **Orca bots** (`~/.orca/bots/*`, when present):
   - replaces the managed foreman/quality/continuity/effort block in each
     bot's `SOUL.md` (Orca owns `AGENTS.md`/`CLAUDE.md`, so binding rules live
     in `SOUL.md` and the skills; Orca updates do not overwrite `SOUL.md`);
   - runs `orca-ide bot set --bot "<name>" --effort high --json` when the
     Orca CLI can be found, so the bot itself defaults to high; open chats
     pick up the bot default on their next turn;
   - **current owner policy: high (DeepSeek 1214 budget 75) for everything** —
     bot, every worker, subagent, reviewer and follow-up; `low` is not used.
     `--effort max` (100) **only with the owner's explicit approval** — the
     bot asks first and never sets max on its own. `medium`/`xhigh` equal
     `high` on 1214, so they are never used as a cheaper middle tier;
   - bots pass `--model <configured-model> --effort high` explicitly to
     `orca orchestration worker-start --environment local ...`;
   - bots plan big tasks, save a plan ending in a checklist, send
     self-contained worker briefs, keep `.agent/STATE.md` for permanent-chat
     continuity, delegate all repo writes to workers, keep approvals
     exact-scope (no giant bundled releases), gate UI/visual work on a real
     dev preview, and act on new owner messages immediately without waiting
     on running workers. Details: `docs/orca.md`.
5. **Permafrost cache proxy** (vendored MIT copy in `claude/permafrost/`,
   upstream in `claude/permafrost/NOTICE.md`):
   - installs the proxy to `~/.agent-team/permafrost/` and config
     `~/.agent-team/permafrost.json`;
   - auto-picks a free port starting at `8787` (skips ports already used by
     other apps, e.g. a panel);
   - keeps DeepSeek's prefix cache stable: deterministic tool order, canonical
     JSON, volatile env relocation, `cache_control` stripping, subagent
     coalescing;
   - starts through a `SessionStart` hook
     (`claude/hooks/ensure-permafrost.py` copied to `~/.agent-team/hooks/`)
     that is quiet on stdout and works on Windows and POSIX; on Linux it also
     installs a `systemd --user` unit `atp-permafrost.service` when systemd is
     available;
   - sets `ANTHROPIC_BASE_URL=http://127.0.0.1:<port>` while saving the original
     upstream URL (`https://opencode.ai/inference/anthropic` here) in
     `permafrost.json` / the systemd unit.
   - Idle keepalive is **off** by default (`--keepalive-s 0`) because it replays
     the last request and spends real output tokens; enable it only if idle
     cache eviction costs more than that.
   - Transient DNS/TCP-connect failures are retried up to three times with short
     backoff before returning `502 upstream unreachable`; a 502 means the
     upstream really could not be reached (for example a momentary network/DNS
     drop on the machine), not a Claude/Orca failure.
   - When the installed proxy files change, `optimize.py` restarts
     `atp-permafrost.service` so the running process loads the new code.
6. **Persistence timer (Linux)**: installs `atp-optimize.service` and
   `atp-optimize.timer` as systemd user units (every 6 hours, `Persistent=true`)
   to re-apply these idempotent settings after Claude/Orca updates. It is
   skipped for staging `--home` paths. On Windows/macOS re-run `optimize.py`
   after major app updates. Disable with `--no-timer` or
   `systemctl --user disable --now atp-optimize.timer`.

## Request-count optimization and context-mode evaluation

Recent SPD worker transcripts (20–22 Dec, after scope-guard) showed the main
request-count driver was execution style, not the proxy: in the largest worker
session 437 of 568 Bash calls were one-off `sed`/`grep`/`head`/`cat` reads and
only 38% of requests batched multiple tool calls. The policy therefore now
requires: batch 3–8 independent tool calls per turn, use Read/Edit tools
instead of shell read/edit loops, verify once at the end, no sleep/poll loops,
and stop with a handoff at ~40 requests or ~140k context or after two failures
on the same error. Quality gates are unchanged: all acceptance tests and the
golden example must pass at high effort (current policy).

Historical note: the benchmark below was measured under the earlier
low-effort policy before the owner switched everything to high.

Low-effort benchmark on the harness task (12 public + 7 hidden tests, low
effort, DeepSeek V4.1 Flash 1214, 22 Dec 2026) measured the policy change:
before it: 10 API requests, 194,560 cache-read tokens, 3,569 output tokens,
estimated cost $0.00517, score 100. After two runs with the new policy:
6–7 API requests (median 6.5, −35%), 110–132k cache-read tokens,
2,735–3,272 output tokens, $0.00479–$0.00498, score 100 both runs (all 19
tests passed). Single-day observation, not a general guarantee; monitor the
next worker sessions.

**Context Mode (mksglu/context-mode, v2.2.23) trial — not enabled by default.**
It was tested on the low-effort DeepSeek V4.1 Flash 1214 harness benchmark
(12 public + 7 hidden tests) before/after install with Node 24.24.0:
both runs scored 100 with all tests passing, and both took 10 model requests,
but Context Mode raised cache-read tokens 194,560 → 201,728 (+3.7%), uncached
input 25,872 → 27,411 (+5.9%), output 3,569 → 4,075 (+14.2%), estimated cost
$0.00517 → $0.00554 (+7.2%). It did cut the largest raw tool output
(2.24 MB → 6.7 KB), but `BASH_MAX_OUTPUT_LENGTH=12000` already capped that in
the baseline, while Context Mode's forced Read/Edit flow and MCP instructions
added tokens/requests. The plugin was disabled/uninstalled. It needs Node
>=24.15.0; revisit only for log-heavy tasks with a measured A/B win.

## Useful flags

| Flag | Effect |
|---|---|
| `--dry-run` | print every action, write nothing |
| `--no-proxy` | leave `ANTHROPIC_BASE_URL` and the proxy alone (restores the non-local upstream if currently routed locally) |
| `--no-orca` | skip Orca bot SOUL/skill/effort updates |
| `--no-claude` | skip Claude settings/CLAUDE.md updates |
| `--no-systemd` | never install a systemd unit; use the cross-platform hook only |
| `--no-timer` | do not install the Linux `atp-optimize.timer` re-apply job |
| `--upstream URL` | explicit non-local Anthropic-compatible upstream for the proxy |
| `--proxy-port N` | preferred port (a busy port is auto-skipped) |
| `--home PATH` | target another home directory (tests/staging) |

## Agent checklist for a new machine (including Windows)

When the owner says "set up this machine from `agent-team-process`", do:

1. Clone/pull the repo:
   - Linux/macOS/Git Bash/WSL: `git clone https://github.com/gitsatra/agent-team-process.git ~/.agent-team-process`
   - Windows: `git clone https://github.com/gitsatra/agent-team-process.git "$env:USERPROFILE\.agent-team-process"`
2. Install the process kit:
   - Linux/macOS/WSL/Git Bash: `~/.agent-team-process/scripts/install.sh --global --agent all`
   - Native Windows without bash: the optimizer below still applies Claude/Orca
     settings, effort policy and the proxy; install the kit with Git Bash/WSL
     (`bash scripts/install.sh --global --agent all`) when available.
3. Run the optimizer (idempotent):
   - Linux/macOS: `python3 ~/.agent-team-process/scripts/optimize.py`
   - Windows: `py -3 "$env:USERPROFILE\.agent-team-process\scripts\optimize.py"`
   - Or `.\scripts\optimize.ps1` from PowerShell.
4. Verify:
   - `python3 scripts/optimize.py --dry-run` reports Claude settings already
     optimized, bot policies already current, and the timer already installed.
   - `~/.agent-team/permafrost.json` exists and points at the non-local upstream.
   - `curl http://127.0.0.1:<port>/permafrost/health` returns `{"ok": true, ...}`.
   - `~/.claude/settings.json` has `effortLevel: "high"`,
     `autoCompactWindow: 200000`, `ENABLE_TOOL_SEARCH: "true"`, and the local
     `ANTHROPIC_BASE_URL`.
   - `~/.orca/bots/*/SOUL.md` contains `<!-- atp-effort-policy:begin -->` and
     the `effort-policy`, `orca-foreman`, `scope-guard`,
     `request-efficiency`, `bot-continuity` and `ui-visual-quality` skills
     are installed for each bot.
   - On Linux: `systemctl --user list-timers atp-optimize.timer` shows the
     re-apply timer; on other OSes re-run the optimizer after app updates.
   - Restart open Claude Code / Orca chats so they read the new settings.

## Reverting the proxy only

Run `python3 scripts/optimize.py --no-proxy` (restores the upstream base URL and
removes the managed SessionStart hook) and, on Linux, `systemctl --user disable
--now atp-permafrost.service`. Every settings edit also leaves a timestamped
`.bak-atp-*` file next to it.
