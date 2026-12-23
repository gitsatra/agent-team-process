# Orca bot guide — foreman, workers, cost and effort

`scripts/optimize.py` configures Orca bots so each bot acts as a reliable
foreman in a permanent chat: it plans large work, splits it into worker briefs,
verifies the plan checklist, and handles new owner prompts while workers keep
running.

## What optimize.py installs for each bot

For every folder in `~/.orca/bots/<name>/` that has `bot.json`:

1. **Skills** — `skills/effort-policy`, `skills/orca-foreman`,
   `skills/scope-guard`, `skills/request-efficiency`, `skills/bot-continuity`
   and `skills/ui-visual-quality` linked into the bot's `skills/` folder
   (copied on Windows).
2. **SOUL.md managed block** — `<!-- atp-effort-policy:begin --> ... -->end`
   with the foreman, continuity, scope, UI-quality, effort, concurrency and
   cost rules. `SOUL.md` is owner-owned; Orca rewrites `AGENTS.md` and
   `CLAUDE.md`, not `SOUL.md`, so the block survives Orca updates. The
   owner's own SOUL text is preserved; only the marked block is replaced on
   re-runs. Per Orca's own guidance, **standing owner rules belong in
   SOUL.md** (binding instructions) and MEMORY.md holds facts only.
3. **Bot default effort** — `orca-ide bot set --bot <name> --effort high` when
   the Orca CLI is found, so the bot's own default is `high`. Open chats pick
   up the bot's default on their next turn; restart a chat only if a session
   still uses an old setting.

## Effort: what the bot sets for workers

**Current owner policy: everything runs at `high`** (DeepSeek V4.1 Flash 1214
budget 75) — bot, every worker, subagent, reviewer and follow-up. `low` is not
used anywhere. `max` (100) is only with the owner's explicit approval.
`medium`/`xhigh` are aliases for 75 (same as `high`) and are never used as a
separate tier.

| Work | Effort | Reason |
|---|---|---|
| Bot planning, triage, status replies | high | current owner default |
| Routine worker task, small fix, report, test | high | current owner default |
| Heavy/complex or multi-module work | high | current owner default |
| Risky/production changes | high | current owner default |
| Max / ultra | **owner approval only** | bot asks first; never sets it alone |

The bot writes the chosen effort and a one-line reason in each worker brief.

Worker start command (pass the configured model id if different):

```bash
orca orchestration worker-start --environment local \
  --worktree <selector> --agent claude \
  --model opencode-go/deepseek-v4.1-flash --effort high \
  --spec-file <spec.md> --json
```

## Foreman workflow

1. **Plan before dispatch.** For substantial work the bot saves
   `.agent/plans/<slug>.md` (template: `templates/orca/plan.md`) with the
   owner's request quoted verbatim, details/constraints, work packages, risks,
   and a final `## Checklist` of `- [ ]` items, each with the evidence that
   proves it. Every plan ends with that checklist.
2. **Self-contained worker briefs.** Workers do not see the bot chat, so each
   brief repeats the goal, relevant owner words verbatim, paths, constraints,
   request budget/efficiency rules, done-criteria, effort and required
   evidence. Each brief tells the worker to batch independent tool calls, use
   Read/Edit instead of shell read/edit loops, verify once at the end, and stop
   with a handoff at ~40 requests or ~140k context or after two failures on the
   same error.
3. **Parallel dispatch.** Independent workers start from one shell command,
   each with `--spec-file` (up to about 4 at once). Then the bot ends its turn;
   Orca wakes it when workers report or users write.
4. **New prompt while workers run.** The bot acts on the new message in that
   turn instead of waiting: if it is related to a running worker, it sends the
   addition with `orca orchestration send --to dispatch:<id>` (add
   `--interrupt` only when the owner wants the worker's current turn stopped);
   if it is an independent task, it starts a new worker/plan right away and
   leaves the existing workers running.
5. **Checklist verification.** On `worker_done`, the bot matches the report and
   evidence against each checklist item, re-runs a check only for a gap or
   contradiction, sends fixes to the same worker (or a new worker for the
   gap), and reports which boxes are checked and anything still `UNVERIFIED`.

Full protocol: `skills/orca-foreman/SKILL.md`. Effort rules:
`skills/effort-policy/SKILL.md`. Intent contracts, non-goals, contradiction
stops, and the sensitive-change gate (production, DB, channel, pricing,
auth): `skills/scope-guard/SKILL.md`. Request-count reduction without lower
quality: `skills/request-efficiency/SKILL.md`.

## Permanent chat continuity (`bot-continuity`)

The owner keeps one permanent bot chat. Do not close or reset it. Instead:

- **Binding rules live in `SOUL.md`**; `MEMORY.md` holds facts only (Orca
  injects it as "notes to consult, not instructions", so owner rules kept only
  there weaken over a long chat).
- **`.agent/STATE.md` in the bot home** keeps the live owner request verbatim,
  exact approvals (quote/scope/time), a deploy ledger, in-flight workers, local
  branch/commit, and the next step. Re-read `SOUL.md`, `STATE.md` and the
  active plan at each owner turn and after any compaction message.
- **The main chat is foreman only**: it never edits project code, commits,
  tags, pushes or deploys directly. Every change goes to a worker (even small
  fixes) because workers load the repo's own rules, hooks and skills, and the
  main chat context stays small. This is also the workaround recommended on
  Orca issue #49799.
- **Exact-scope approval**: an approval covers only the exact task/files/tag
  named; never bundle unrelated uncommitted work or deploy a dirty tree. If
  scope grew, ask again.
- **UI/visual/Telegram work** follows `ui-visual-quality`: golden before/after,
  real dev/test preview (screenshot or safe test-channel render), RTL/link/
  spacing checks, show the owner on dev and wait for approval before
  production.

## Cost rules baked into the bot block

- Current default `high`; no extra workers or reviewers without a named reason.
- No polling, sleeping, watch loops, or reading worker terminals — Orca wakes
  the bot; polling burns requests for no gain.
- Keep replies short; delegate once with a complete brief; do not redo a
  worker's job.
- Re-run checks only for a gap or contradiction.
- Batch independent tool calls (3–8 per turn), use Read/Edit tools, verify once
  at the end, and stop at the request budget with a handoff. Every test and
  the owner's golden example must pass at high effort.
- `max` requires explicit owner approval.

## Surviving updates and persistence

- **Claude Code:** settings live in `~/.claude/settings.json`, managed token
  rules in `~/.claude/CLAUDE.md`, skills in `~/.claude/skills/`. Claude
  updates do not overwrite the user settings file; re-run `optimize.py` after
  a major update to restore anything you changed manually.
- **Orca:** policy lives in owner-owned `SOUL.md`, bot `skills/`, and the bot
  effort setting — never in Orca-managed `AGENTS.md`/`CLAUDE.md`. Standing
  owner rules should be in `SOUL.md` (binding), not only `MEMORY.md` (facts).
- **Periodic re-apply (Linux):** `optimize.py` installs
  `atp-optimize.service` + `atp-optimize.timer` as user units (every 6 hours
  and 2 minutes after boot, `Persistent=true`). Check with
  `systemctl --user list-timers atp-optimize.timer`.
- **Windows/macOS:** no timer is installed; re-run `scripts/optimize.py` (or
  `scripts\optimize.ps1`) after a major Claude/Orca update. Settings persist
  in the same user files between updates.
- **Disable timer:** `python3 scripts/optimize.py --no-timer`, or
  `systemctl --user disable --now atp-optimize.timer`.

## Verify

```bash
python3 scripts/optimize.py --dry-run     # nothing left to change
bash scripts/tests/run.sh                 # repo self-tests
```

Restart open Orca bot chats / Claude sessions after changing the policy so
they load the new text.
