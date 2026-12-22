# Orca bot guide — foreman, workers, cost and effort

`scripts/optimize.py` configures Orca bots so each bot acts as a low-cost
foreman: it plans large work, splits it into worker briefs, verifies the plan
checklist, and handles new owner prompts while workers keep running.

## What optimize.py installs for each bot

For every folder in `~/.orca/bots/<name>/` that has `bot.json`:

1. **Skills** — `skills/effort-policy`, `skills/orca-foreman`,
   `skills/scope-guard` and `skills/request-efficiency` linked into the bot's
   `skills/` folder (copied on Windows).
2. **SOUL.md managed block** — `<!-- atp-effort-policy:begin --> ... -->end`
   with the foreman, effort, concurrency and cost rules. `SOUL.md` is
   owner-owned; Orca rewrites `AGENTS.md` and `CLAUDE.md`, not `SOUL.md`, so
   the block survives Orca updates. The owner's own SOUL text is preserved;
   only the marked block is replaced on re-runs.
3. **Bot default effort** — `orca-ide bot set --bot <name> --effort low` when
   the Orca CLI is found, so the bot's own default is `low`. Open chats pick
   up the bot's default on their next turn; restart a chat if a session still
   uses an old setting.

## Effort: what the bot sets for workers

DeepSeek V4.1 Flash 1214 tiers: `low` = budget 50, `high` = 75, `max` = 100.
`medium` and `xhigh` are aliases for 75 (same as `high`) and are never used as
a cheaper middle tier.

| Work | Effort | Reason |
|---|---|---|
| Bot planning, triage, status replies | low | bot default |
| Routine worker task, small fix, report, test | low | default; strong enough |
| Very heavy/complex task (multi-module, architecture, design) | high | needs deeper reasoning |
| Risky change (security/auth/payments/data/destructive/migrations) | high | higher cost of error |
| Deep debugging after a failed low attempt | high | root cause unknown |
| Low worker failed a check or returned incomplete work | high | re-run that work once |
| Max / ultra | **owner approval only** | bot asks first; never sets it alone |

The bot writes the chosen effort and a one-line reason in each worker brief.
A follow-up goes back to `low` unless it meets a `high` criterion.

Worker start command (pass the configured model id if different):

```bash
orca orchestration worker-start --environment local \
  --worktree <selector> --agent claude \
  --model opencode-go/deepseek-v4.1-flash --effort low \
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

## Cost rules baked into the bot block

- Default `low`; no extra workers or reviewers without a named reason.
- No polling, sleeping, watch loops, or reading worker terminals — Orca wakes
  the bot; polling burns requests for no gain.
- Keep replies short; delegate once with a complete brief; do not redo a
  worker's job.
- Re-run checks only for a gap or contradiction.
- Batch independent tool calls (3–8 per turn), use Read/Edit tools, verify once
  at the end, and stop at the request budget with a handoff. Low effort must
  still pass every test.
- `max` requires explicit owner approval.

## Surviving updates and persistence

- **Claude Code:** settings live in `~/.claude/settings.json`, managed token
  rules in `~/.claude/CLAUDE.md`, skills in `~/.claude/skills/`. Claude
  updates do not overwrite the user settings file; re-run `optimize.py` after
  a major update to restore anything you changed manually.
- **Orca:** policy lives in owner-owned `SOUL.md`, bot `skills/`, and the bot
  effort setting — never in Orca-managed `AGENTS.md`/`CLAUDE.md`.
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
