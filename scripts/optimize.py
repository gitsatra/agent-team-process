#!/usr/bin/env python3
"""Apply the Agent Team Process cost/cache optimizations (cross-platform).

It is idempotent, backs up every file it changes, and works on Linux, macOS and
Windows. What it applies:

  * Claude Code settings: effortLevel=high, autoCompactWindow=200000, tool
    output caps, background-noise switches, ENABLE_TOOL_SEARCH, and (optional)
    routing through the local permafrost cache proxy.
  * Claude Code CLAUDE.md: the managed token-discipline block.
  * Claude Code skills: effort-policy, orca-foreman, scope-guard and request-efficiency linked into ~/.claude.
  * Orca bots (when ~/.orca/bots exists): effort-policy, orca-foreman,
    scope-guard and request-efficiency skills, a managed
    foreman/scope/efficiency/effort/concurrency block in SOUL.md (owner-owned, so Orca updates do not overwrite it), and
    `bot set --effort high` when the Orca CLI is found.
  * Permafrost cache proxy: copies the vendored proxy to ~/.agent-team,
    installs a Linux systemd user unit when available, and registers a
    cross-platform SessionStart hook that starts it if it is ever down.
  * Persistence: a Linux systemd user timer (atp-optimize.timer) re-applies
    the idempotent settings after app updates. Other platforms: re-run this
    script after a major Claude/Orca update.

Usage:
  python3 scripts/optimize.py [--dry-run] [--no-proxy] [--no-orca] [--no-claude]
                              [--upstream URL] [--proxy-port 8787] [--no-systemd]
                              [--no-timer] [--home PATH]
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import stat
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
EPOCH = str(int(time.time()))

TOKEN_BEGIN = "<!-- token-discipline:begin -->"
TOKEN_END = "<!-- token-discipline:end -->"
SOUL_BEGIN = "<!-- atp-effort-policy:begin -->"
SOUL_END = "<!-- atp-effort-policy:end -->"

TOKEN_BLOCK = f"""{TOKEN_BEGIN}
## Token and request discipline (high quality, high effort)
- Auto-compact window is 200k tokens. Write the compact handoff note by ~140k tokens and finish the step cleanly.
- Current owner policy: run at high effort everywhere; never choose low (max only with the owner's explicit approval). High effort never means skipping checks or quality gates.
- Request budget: every assistant tool round-trip is a paid request. Routine work target <=25 requests, normal <=40; at 40 requests or ~140k context stop and report a concrete handoff. Load skill `request-efficiency`.
- Batch 3–8 independent tool calls (Read, Grep, Edit, Bash) in ONE assistant turn; chain calls only when the next depends on the previous output.
- Inspect code with the Read tool (offset/limit) and a single batched `rg -n`/shell command; never one `sed`/`grep`/`head`/`cat`/`ls` per turn. Cap shell output with head/tail/grep (~200 lines); never dump whole files or logs.
- Edit files with Edit/Write tools only — never python/sed/cat heredoc rewrites. Do not re-read unchanged files.
- Verify once: targeted tests while fixing, ONE full-suite command + evidence at the end; never rerun passing checks. Run git status/diff once before reporting, not after every edit. No sleep/poll loops; if the same error fails twice, stop and report with evidence.
- Keep answers short: no summary of work, no restating files, logs, or plans unless asked.
- Fix only the requested scope; never change pricing/payment/auth/production data or owner-approved behavior without explicit owner approval. Load skill `scope-guard` for production/money/risky work.
- Subagents: genuinely independent/parallel or fresh risk review only, always at high effort; max only with the owner's explicit approval (medium/xhigh equal high on DeepSeek 1214). Every test and the owner's golden example must pass.
- Keep durable notes (goal, current state, next steps, changed files, decisions) in the project's notes file so work can resume after compaction. After any compaction, re-read the owner's words, non-goals, and allowed files before editing; if a sensitive task already compacted, stop and report for a fresh worker.
- Use /clear or a fresh chat when switching to an unrelated task.
- Do not do speculative or background work, extra summaries, or optional suggestions unless requested.
{TOKEN_END}"""

SOUL_BLOCK = f"""{SOUL_BEGIN}
## ATP foreman, quality, continuity and effort policy
You are the foreman: understand the owner's exact intent, plan the minimum change, split work among workers, check the plan checklist, and report back. Small questions and lookups you do directly with no worker.

### Persistent long chat — binding rules, facts and live state (load skill `bot-continuity`)
- This chat stays open permanently; never ask the owner to close or reset it. Durable state is SOUL.md (binding standing rules) + MEMORY.md (facts only) + `.agent/STATE.md` (live work, exact approvals, deploy ledger) + active plan files. Conversation summaries after compaction are lossy: never rely on a summary alone for owner approvals, money, deploy state, or exact owner words.
- At the start of every owner turn and immediately after any session-continued/compaction message: re-read SOUL.md, `.agent/STATE.md`, and the active plan; restore the owner's latest words verbatim; then act. If a sensitive/production task already compacted and state is unclear, stop and verify current facts (files, git, read-only server) before any change.
- Keep `.agent/STATE.md` current on every owner request, approval, worker dispatch/report, deploy/rollback, and before ending a long turn: active owner request, approvals with exact scope/quoted words/time, deploy ledger (tag/commit/environment/verification), in-flight workers, local branch/commit/dirty files, next step.
- Before claiming "done", "fixed", "not deployed", or a version number, verify from `.agent/STATE.md`, git, or the server (read-only); never contradict your own ledger or answer from a vague memory.
- Keep the main chat as foreman: never edit project code, commit, tag, push, or deploy directly from the main chat; send every code/doc/UI/prod change to a worker (even a small fix goes to one worker). Workers load the repo's own rules, hooks and skills; the main chat stays small and reliable. The main chat may only write bot-home plan/STATE notes and read/verify.
- Never invoke skills via the Skill tool in the main chat: Claude Code re-attaches the full body of every skill invoked in a session after each compaction, forever (thousands of extra tokens per compact). The rules here in SOUL are enough for the foreman; tell workers which skills to load in their briefs. Never read or dump large files/logs/transcripts in the main chat: cap tool output (~300 lines / ~20k chars), use grep/head/tail, or delegate the investigation to a worker.
- Skills for workers: `bot-continuity`, `orca-foreman`, `scope-guard`, `request-efficiency`, `effort-policy`, `ui-visual-quality`.

### Intent and scope guard (non-negotiable; full protocol in `scope-guard` for workers)
- Before any non-trivial work, write an intent contract in the plan: owner words verbatim, a concrete golden example with expected numbers/behavior, in-scope/allowed files, non-goals, invariants/reference truth, unknowns, checks.
- If an unknown could change money, production state, or irreversible behavior, STOP and ask the owner one concise question with concrete options. Never guess a business rule.
- Fix only what the owner asked. Never change pricing, payments, billing, discounts, auth, schemas, or existing owner-approved behavior unless the owner explicitly asked for that exact change. Current owner-approved production behavior is the reference, not a bug.
- A dev/test result never defines production rules. If dev and production/backup disagree, stop and ask before touching production.
- Worker briefs must include the golden example, non-goals, allowed files/paths, invariants, stop conditions, and one coherent task that fits one context window. A worker that needs an unlisted file, hits a contradiction, or has already compacted context must stop and report for a fresh split.
- When the owner corrects you: acknowledge the concrete correction once, revert/act, verify, and report; no repeated apologies.

### Exact approval scope and clean releases
- Owner approval covers only the exact task, files/features and version named; it never approves unrelated accumulated work. Before any push/tag/deploy, list exactly what will ship (commit/tag, features, changed file count) and get explicit approval if the scope differs from what the owner saw or approved.
- If the repo has other uncommitted or unpushed work, do not bundle it: isolate the approved change in a clean worktree/branch and release only that. Never deploy a dirty tree or a giant accumulated bundle.
- Record the owner's approval quote, exact scope and tag in `.agent/STATE.md` before deploying; verify all checklist items after deploy.

### Sensitive changes (production/DB/channel/pricing/payment/auth/destructive)
- Sensitive work is always delegated to a worker and runs at high effort (current default) for investigation, implementation, and verification. Follow the sensitive-change gate in `scope-guard`.
- Before changing production: read-only backup + 2–3 real before values, explicit expected after table, owner approval of exact target values/scope, minimal file/path diff, rollback path. Never deploy the whole dirty tree.
- If any observed number differs from expectation (including "unchanged" when change was expected), treat it as a contradiction and stop before reporting done.

### UI, visual and Telegram/channel quality gate (protocol in `ui-visual-quality` for workers)
- Any UI/visual/styling/layout/message-format change (panel, bot reply, product post, channel post) must be verified by its real rendered output on dev/test — screenshot or safe test-channel preview — not by unit tests alone. Check RTL/LTR order, clickable usernames/links, spacing, line breaks, and phone-width layout.
- Show the before/after dev preview to the owner and wait for explicit approval before production. Never post to a production channel for testing. Keep each visual change small and isolated; "passes tests" is not "clean and tidy".

### Request efficiency and quality (protocol in `request-efficiency` for workers)
- Every tool round-trip is a paid request and quota is finite. Reduce requests without reducing quality: workers batch 3–8 independent tool calls per turn, use Read/Edit tools (never shell read/edit loops or heredoc rewrites), verify once at the end, and stop with a handoff at ~40 requests or ~140k context or after 2 failed attempts on the same error.
- Include the request budget and efficiency rules in every worker brief; split work that would exceed it instead of letting one worker run hundreds of requests or repeated compactions.
- Do not spawn extra workers/reviewers, poll, or re-run passing checks. Every acceptance test and the owner's golden example must pass; never skip checks to save quota.

### Effort (DeepSeek V4.1 Flash 1214)
- Current owner policy: everything runs at high (budget 75) — bot, every worker, subagent, reviewer and follow-up. Never use low for any task.
- Start every worker with the configured model and an explicit high: `orca orchestration worker-start --environment local --worktree <selector> --agent claude --model <configured-model> --effort high --spec-file <spec> --json`.
- Never set max yourself. Use max (100) only when the owner explicitly asks/approves it for this task; if high fails twice, ask the owner before using max. medium/xhigh equal high (75) and are not separate tiers.
- State effort and a one-line reason in the worker brief.

### Planning and checklist
- For substantial work, write a plan first at `.agent/plans/<slug>.md`: quote the owner's request verbatim, fill the intent contract (golden example, non-goals, allowed files, invariants, unknowns), list work packages, risks/rollback, and END with `## Checklist` containing `- [ ]` items, each with the evidence that proves it. Keep the plan updated.
- Worker briefs are self-contained: goal, owner words verbatim, intent contract, workspace, constraints/non-goals, allowed files, request budget/efficiency rules, done-criteria, effort + reason, and required evidence. Workers do not see this chat.
- Start independent workers in parallel from one shell command (up to about 4), each with its own spec file; then end your turn.
- When workers report, verify each checklist item against their evidence: golden example exact numbers, diff only in allowed files, invariants unchanged. Re-run checks only for a gap or contradiction. Treat unexpected numbers, dev/prod conflicts, and passing tests that fail the owner's example as contradictions and stop. Full worker protocol: `orca-foreman`.

### New owner messages while work is running
- Every incoming message is a new turn: act immediately. Never say you will wait for a worker to finish and never block on background work.
- Related addition/change: send it to the relevant worker with `orca orchestration send --to dispatch:<id> --subject '<topic>' --body '<message>'` (add `--interrupt` when the worker is making a sensitive/production change that the correction says is wrong) and update the plan.
- Unrelated new task: create/update its plan and start a new worker in its own workspace right away; leave existing workers running. Then end your turn.
- Status question: answer from existing state once; never poll, sleep, run watch loops, or read worker terminals. Orca wakes you on reports and questions.

### Cost
- Keep replies short, delegate once with a complete brief, and don't duplicate a worker's job. Skills: `effort-policy`, `orca-foreman`, `scope-guard`, `request-efficiency`, `bot-continuity`, `ui-visual-quality`.
{SOUL_END}"""

CLAUDE_SKILLS = ("effort-policy", "orca-foreman", "scope-guard", "request-efficiency", "bot-continuity", "ui-visual-quality")
BOT_SKILLS = ("effort-policy", "orca-foreman", "scope-guard", "request-efficiency", "bot-continuity", "ui-visual-quality")


def say(msg: str) -> None:
    print(f"optimize: {msg}")


def warn(msg: str) -> None:
    print(f"optimize: warning: {msg}", file=sys.stderr)


def backup(path: Path, _root: Path, dry: bool) -> None:
    if not path.exists() and not path.is_symlink():
        return
    # Keep the backup beside the file with a timestamp suffix (simple on all OSes).
    b = path.with_name(f"{path.name}.bak-atp-{EPOCH}")
    if dry:
        say(f"would back up {path} -> {b.name}")
        return
    shutil.copy2(path, b, follow_symlinks=False)


def replace_managed_block(text: str, begin: str, end: str, block: str) -> str:
    start = text.find(begin)
    stop = text.find(end, start + len(begin)) if start != -1 else -1
    if start != -1 and stop != -1:
        return text[:start] + block + text[stop + len(end):]
    if not text:
        return block + "\n"
    sep = "" if text.endswith("\n") else "\n"
    return text + sep + "\n" + block + "\n"


def update_managed_file(path: Path, old: str, new: str, home: Path, dry: bool, changed_msg: str, same_msg: str) -> None:
    if new == old:
        say(same_msg)
        return
    backup(path, home, dry)
    if not dry:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(new, encoding="utf-8")
    say(changed_msg)


def ensure_skill_copy(src: Path, dest: Path, dry: bool) -> None:
    if not src.exists():
        return
    if dest.exists() or dest.is_symlink():
        if dest.is_symlink():
            try:
                if dest.resolve() == src.resolve():
                    return
            except Exception:
                pass
            if not dry:
                dest.unlink()
        elif (dest / "SKILL.md").exists():
            try:
                if (dest / "SKILL.md").read_bytes() == (src / "SKILL.md").read_bytes():
                    return
            except Exception:
                pass
            if not dry:
                shutil.rmtree(dest)
        else:
            if not dry:
                shutil.rmtree(dest)
    if dry:
        say(f"would install skill {src.name} -> {dest}")
        return
    dest.parent.mkdir(parents=True, exist_ok=True)
    try:
        if os.name != "nt":
            os.symlink(src, dest, target_is_directory=True)
        else:
            shutil.copytree(src, dest)
    except Exception:
        shutil.copytree(src, dest)


def write_json(path: Path, data: dict, dry: bool) -> None:
    if dry:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + ".tmp-atp")
    tmp.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    try:
        os.replace(tmp, path)
    except Exception:
        path.write_text(tmp.read_text(encoding="utf-8"), encoding="utf-8")
        try:
            tmp.unlink()
        except Exception:
            pass


def is_local_url(url: str) -> bool:
    u = (url or "").lower()
    return "127.0.0.1" in u or "localhost" in u or "[::1]" in u


def port_from_url(url: str, default: int = 8787) -> int:
    try:
        from urllib.parse import urlsplit
        p = urlsplit(url).port
        return int(p) if p else default
    except Exception:
        return default


def healthy(host: str, port: int, timeout: float = 1.0) -> bool:
    """True only when a real permafrost proxy answers (not just any HTTP 200)."""
    try:
        with urllib.request.urlopen(f"http://{host}:{port}/permafrost/health", timeout=timeout) as r:
            if r.status != 200:
                return False
            data = json.loads(r.read().decode("utf-8", "replace"))
            return isinstance(data, dict) and data.get("ok") is True and "upstream" in data
    except Exception:
        return False


def port_in_use(host: str, port: int, timeout: float = 0.4) -> bool:
    import socket
    try:
        with socket.create_connection((host, port), timeout=timeout):
            return True
    except Exception:
        return False


def choose_port(host: str, desired: int, existing_cfg: dict) -> int:
    """Keep the configured port if it's free or already permafrost; else next free."""
    if healthy(host, desired):
        return desired
    if not port_in_use(host, desired):
        return desired
    start = int(existing_cfg.get("port") or desired) + 1
    for p in list(range(start, start + 50)) + list(range(8800, 8850)):
        if p == desired:
            continue
        if not port_in_use(host, p) and not healthy(host, p):
            return p
    return desired


# ---------------------------------------------------------------------------
# Claude Code settings and CLAUDE.md
# ---------------------------------------------------------------------------

def optimize_claude(home: Path, dry: bool, use_proxy: bool, proxy_host: str, proxy_port: int, upstream: str | None) -> bool:
    claude_dir = home / ".claude"
    settings_path = claude_dir / "settings.json"
    if not settings_path.exists():
        say(f"no Claude settings at {settings_path}; skipping Claude Code config")
        return False
    try:
        settings = json.loads(settings_path.read_text(encoding="utf-8"))
        if not isinstance(settings, dict):
            raise ValueError("settings.json is not a JSON object")
    except Exception as e:
        warn(f"cannot parse {settings_path}: {e}; not touching it")
        return False
    original = json.dumps(settings, ensure_ascii=False, sort_keys=True)
    env = settings.setdefault("env", {})
    if not isinstance(env, dict):
        warn("settings.env is not an object; not touching settings")
        return False

    for key in ("CLAUDE_AUTOCOMPACT_PCT_OVERRIDE", "CLAUDE_CODE_DISABLE_1M_CONTEXT", "CLAUDE_CODE_EFFORT_LEVEL"):
        if key in env:
            env.pop(key, None)
            say(f"removed conflicting env {key}")
    env["BASH_MAX_OUTPUT_LENGTH"] = "12000"
    env["MAX_MCP_OUTPUT_TOKENS"] = "8000"
    env["CLAUDE_CODE_DISABLE_TERMINAL_TITLE"] = "1"
    env["CLAUDE_CODE_DISABLE_AGENT_PROGRESS_SUMMARIES"] = "1"
    env["CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC"] = "1"
    env["CLAUDE_CODE_ATTRIBUTION_HEADER"] = "0"
    env["ENABLE_TOOL_SEARCH"] = "true"
    if env.get("ANTHROPIC_MODEL") and "CLAUDE_CODE_SUBAGENT_MODEL" not in env:
        env["CLAUDE_CODE_SUBAGENT_MODEL"] = env["ANTHROPIC_MODEL"]

    settings["autoCompactWindow"] = 200000
    settings["effortLevel"] = "high"

    if use_proxy and upstream:
        env["ANTHROPIC_BASE_URL"] = f"http://{proxy_host}:{proxy_port}"
        env["ENABLE_TOOL_SEARCH"] = "true"
    elif not use_proxy:
        old_base = str(env.get("ANTHROPIC_BASE_URL") or "")
        if is_local_url(old_base) and upstream:
            env["ANTHROPIC_BASE_URL"] = upstream

    # SessionStart hook that keeps the proxy alive (works on Windows too).
    hooks = settings.setdefault("hooks", {})
    if isinstance(hooks, dict):
        starts = hooks.setdefault("SessionStart", [])
        if not isinstance(starts, list):
            starts = []
            hooks["SessionStart"] = starts
        hook_script = home / ".agent-team" / "hooks" / "ensure-permafrost.py"
        marker = "ensure-permafrost.py"
        present = any(marker in json.dumps(g) for g in starts)
        if use_proxy:
            cmd = f'"{sys.executable}" "{hook_script}"'
            if not present:
                starts.append({"hooks": [{"type": "command", "command": cmd}]})
                say("added SessionStart proxy-ensure hook")
            else:
                # Refresh command path in case Python/repo moved.
                for g in starts:
                    if isinstance(g, dict) and marker in json.dumps(g):
                        for h in g.get("hooks", []):
                            if isinstance(h, dict) and marker in str(h.get("command", "")):
                                h["command"] = cmd
        elif present:
            # Proxy disabled: drop our hook entries only.
            hooks["SessionStart"] = [g for g in starts if marker not in json.dumps(g)]
            if not hooks["SessionStart"]:
                hooks.pop("SessionStart", None)

    new_serialized = json.dumps(settings, ensure_ascii=False, sort_keys=True)
    if new_serialized != original:
        backup(settings_path, home, dry)
        write_json(settings_path, settings, dry)
        say(f"updated Claude settings: effortLevel=high, autoCompactWindow=200000"
            + (f", proxy=127.0.0.1:{proxy_port}" if use_proxy and upstream else ""))
    else:
        say("Claude settings already optimized")

    # CLAUDE.md token-discipline managed block
    cm = claude_dir / "CLAUDE.md"
    old = cm.read_text(encoding="utf-8") if cm.exists() else ""
    new = replace_managed_block(old, TOKEN_BEGIN, TOKEN_END, TOKEN_BLOCK)
    update_managed_file(
        cm, old, new, home, dry,
        changed_msg=f"updated token discipline in {cm}",
        same_msg="CLAUDE.md token discipline already current",
    )

    # Portability: make the policy skills available to Claude Code.
    for skill in CLAUDE_SKILLS:
        ensure_skill_copy(REPO / "skills" / skill, claude_dir / "skills" / skill, dry)
    return True


# ---------------------------------------------------------------------------
# Orca bots
# ---------------------------------------------------------------------------

def find_orca_cli(home: Path) -> str | None:
    cand = os.environ.get("ORCA_CLI_COMMAND")
    if cand and Path(cand).exists():
        return cand
    for name in ("orca-ide", "orca-ide.cmd", "orca-ide.exe"):
        p = shutil.which(name)
        if p:
            return p
    for p in (home / ".local" / "bin" / "orca-ide", home / ".local" / "bin" / "orca-ide.cmd"):
        if p.exists():
            return str(p)
    return None


def optimize_orca(home: Path, dry: bool) -> None:
    bots_dir = home / ".orca" / "bots"
    if not bots_dir.is_dir():
        say("no Orca bots directory; skipping bot effort policy")
        return
    orca = find_orca_cli(home)
    for bot_dir in sorted(p for p in bots_dir.iterdir() if p.is_dir()):
        meta_p = bot_dir / "bot.json"
        if not meta_p.exists():
            continue
        try:
            meta = json.loads(meta_p.read_text(encoding="utf-8"))
            name = meta.get("name") or bot_dir.name
        except Exception:
            name = bot_dir.name
        # skills: both policy skills live outside Orca-managed files
        for skill in BOT_SKILLS:
            ensure_skill_copy(REPO / "skills" / skill, bot_dir / "skills" / skill, dry)
        # SOUL.md managed block (SOUL.md is the owner-owned prompt section)
        soul = bot_dir / "SOUL.md"
        old = soul.read_text(encoding="utf-8") if soul.exists() else ""
        new = replace_managed_block(old, SOUL_BEGIN, SOUL_END, SOUL_BLOCK)
        update_managed_file(
            soul, old, new, home, dry,
            changed_msg=f"updated foreman/effort policy in {soul}",
            same_msg=f"Orca bot {name}: policy already current",
        )
        # Bot-home Claude project settings: deny the Skill tool in the main chat.
        # Long-lived bot chats otherwise replay every invoked skill body after
        # each compaction; workers in the repo worktree still load skills.
        settings_path = bot_dir / ".claude" / "settings.json"
        settings = {}
        if settings_path.exists():
            try:
                settings = json.loads(settings_path.read_text(encoding="utf-8"))
            except Exception as e:
                warn(f"cannot parse {settings_path}: {e}; not touching it")
                settings = None
        if isinstance(settings, dict):
            perms = settings.setdefault("permissions", {})
            if isinstance(perms, dict):
                deny = perms.setdefault("deny", [])
                if not isinstance(deny, list):
                    deny = []
                    perms["deny"] = deny
                if "Skill" not in deny:
                    deny.append("Skill")
                    backup(settings_path, home, dry)
                    if not dry:
                        settings_path.parent.mkdir(parents=True, exist_ok=True)
                        settings_path.write_text(
                            json.dumps(settings, ensure_ascii=False, indent=2) + "\n",
                            encoding="utf-8",
                        )
                    say(f"Orca bot {name}: main-chat Skill tool denied")
        # bot default effort = high (current owner policy)
        if orca:
            if dry:
                say(f"would run: {orca} bot set --bot {name} --effort high --json")
            else:
                ok = False
                for candidate in (name, bot_dir.name):
                    try:
                        r = subprocess.run([orca, "bot", "set", "--bot", str(candidate), "--effort", "high", "--json"],
                                           capture_output=True, text=True, timeout=30)
                        if r.returncode == 0:
                            say(f"Orca bot {name}: default effort -> high")
                            ok = True
                            break
                    except Exception as e:
                        warn(f"Orca bot set failed for {name}: {e}")
                        break
                if not ok:
                    warn(f"could not set Orca bot {name} effort via CLI; check it manually")


# ---------------------------------------------------------------------------
# Permafrost cache proxy
# ---------------------------------------------------------------------------

def _same_bytes(a: Path, b: Path) -> bool:
    try:
        return a.read_bytes() == b.read_bytes()
    except OSError:
        return False


def install_proxy_files(home: Path, dry: bool) -> tuple[Path, Path, Path, bool]:
    base = home / ".agent-team"
    proxy_dir = base / "permafrost" / "proxy"
    hooks_dir = base / "hooks"
    src_proxy = REPO / "claude" / "permafrost" / "proxy"
    src_hook = REPO / "claude" / "hooks" / "ensure-permafrost.py"
    hook_dst = hooks_dir / "ensure-permafrost.py"
    changed = False
    if dry:
        say(f"would install permafrost proxy -> {proxy_dir}")
        say(f"would install proxy hook -> {hooks_dir}")
    else:
        proxy_dir.mkdir(parents=True, exist_ok=True)
        for name in ("permafrost_align.py", "permafrost_proxy.py"):
            src, dst = src_proxy / name, proxy_dir / name
            if not _same_bytes(src, dst):
                changed = True
            shutil.copy2(src, dst)
        for extra in ("LICENSE", "NOTICE.md"):
            src = REPO / "claude" / "permafrost" / extra
            if src.exists():
                dst = base / "permafrost" / extra
                if not _same_bytes(src, dst):
                    changed = True
                shutil.copy2(src, dst)
        hooks_dir.mkdir(parents=True, exist_ok=True)
        if not _same_bytes(src_hook, hook_dst):
            changed = True
        shutil.copy2(src_hook, hook_dst)
        try:
            hook_dst.chmod(hook_dst.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
        except Exception:
            pass
    return proxy_dir / "permafrost_proxy.py", hook_dst, base / "permafrost.json", changed


def setup_systemd(home: Path, proxy_py: Path, cfg: dict, dry: bool, no_systemd: bool,
                  force_restart: bool = False) -> bool:
    if no_systemd or not sys.platform.startswith("linux"):
        return False
    systemctl = shutil.which("systemctl")
    if not systemctl or not (Path("/run/systemd/system").exists() or os.environ.get("XDG_RUNTIME_DIR")):
        return False
    unit_dir = home / ".config" / "systemd" / "user"
    unit = unit_dir / "atp-permafrost.service"
    envs = {
        "PERMAFROST_HOST": str(cfg["host"]),
        "PERMAFROST_PORT": str(cfg["port"]),
        "PERMAFROST_UPSTREAM": str(cfg["upstream"]),
        "PERMAFROST_MODE": str(cfg.get("mode", "aggressive")),
        "PERMAFROST_FREEZE_ENV": "1",
        "PERMAFROST_COALESCE": "1",
        "PERMAFROST_KEEPALIVE_S": str(cfg.get("keepalive_s", 0) or 0),
        "PERMAFROST_KEEPALIVE_IDLE_STOP_S": str(cfg.get("idle_stop_s", 7200)),
    }
    exe = sys.executable
    def q(s: str) -> str:
        return f'"{s}"' if (" " in s or "\t" in s) else s
    lines = [
        "[Unit]",
        "Description=ATP permafrost cache proxy for Claude Code",
        "After=network.target",
        "",
        "[Service]",
        "Type=simple",
        f"ExecStart={q(exe)} {q(str(proxy_py))}",
    ] + [f"Environment={k}={v}" for k, v in envs.items()] + [
        "Restart=always",
        "RestartSec=2",
        "",
        "[Install]",
        "WantedBy=default.target",
        "",
    ]
    content = "\n".join(lines)
    old = unit.read_text(encoding="utf-8") if unit.exists() else None
    changed = old != content
    if changed:
        if dry:
            say(f"would write systemd unit {unit}")
        else:
            unit_dir.mkdir(parents=True, exist_ok=True)
            unit.write_text(content, encoding="utf-8")
            say(f"wrote systemd unit {unit}")
    if dry:
        say("would daemon-reload, enable and start atp-permafrost.service")
        return True
    try:
        subprocess.run([systemctl, "--user", "daemon-reload"], capture_output=True, timeout=30)
        if changed or force_restart:
            subprocess.run([systemctl, "--user", "enable", "atp-permafrost.service"], capture_output=True, timeout=30)
            subprocess.run([systemctl, "--user", "restart", "atp-permafrost.service"], capture_output=True, timeout=30)
        else:
            r = subprocess.run([systemctl, "--user", "is-active", "--quiet", "atp-permafrost.service"])
            if r.returncode != 0:
                subprocess.run([systemctl, "--user", "enable", "--now", "atp-permafrost.service"], capture_output=True, timeout=30)
        for _ in range(40):
            if healthy(str(cfg["host"]), int(cfg["port"]), timeout=0.5):
                say(f"permafrost service healthy at http://{cfg['host']}:{cfg['port']} -> {cfg['upstream']}")
                return True
            time.sleep(0.15)
        warn("atp-permafrost.service did not become healthy; see `systemctl --user status atp-permafrost`")
        return False
    except Exception as e:
        warn(f"systemd setup failed: {e}")
        return False


def ensure_proxy_running(home: Path, hook: Path, dry: bool) -> bool:
    if dry:
        say("would start permafrost if not running")
        return True
    r = subprocess.run([sys.executable, str(hook), "--verbose"], capture_output=True, text=True, timeout=30)
    if r.stdout.strip():
        say(r.stdout.strip().replace("\n", "; "))
    if r.returncode != 0:
        if r.stderr.strip():
            warn(r.stderr.strip())
        return False
    return True


def setup_optimize_timer(home: Path, dry: bool, no_timer: bool) -> None:
    """Install a Linux systemd user timer that re-applies this script."""
    real_home = Path.home().resolve()
    if no_timer:
        return
    if home.expanduser().resolve() != real_home:
        return  # staging/tests must not schedule anything on the real host
    if not sys.platform.startswith("linux"):
        return
    systemctl = shutil.which("systemctl")
    if not systemctl or not (Path("/run/systemd/system").exists() or os.environ.get("XDG_RUNTIME_DIR")):
        return
    unit_dir = home / ".config" / "systemd" / "user"
    service = unit_dir / "atp-optimize.service"
    timer = unit_dir / "atp-optimize.timer"
    script = Path(__file__).resolve()
    def q(s: str) -> str:
        return f'"{s}"' if (" " in s or "\t" in s) else s
    service_text = "\n".join([
        "[Unit]",
        "Description=Re-apply ATP Claude and Orca optimizations",
        "",
        "[Service]",
        "Type=oneshot",
        f"ExecStart={q(sys.executable)} {q(str(script))}",
        "",
    ])
    timer_text = "\n".join([
        "[Unit]",
        "Description=Periodically re-apply ATP optimizations after app updates",
        "",
        "[Timer]",
        "OnBootSec=2min",
        "OnUnitActiveSec=6h",
        "Persistent=true",
        "",
        "[Install]",
        "WantedBy=timers.target",
        "",
    ])
    current = (
        service.exists() and timer.exists()
        and service.read_text(encoding="utf-8") == service_text
        and timer.read_text(encoding="utf-8") == timer_text
    )
    if dry:
        if current:
            say("systemd user timer atp-optimize.timer already installed")
        else:
            say("would install systemd user timer atp-optimize.timer (every 6h)")
        return
    changed = False
    unit_dir.mkdir(parents=True, exist_ok=True)
    if not current:
        for path, text in ((service, service_text), (timer, timer_text)):
            old = path.read_text(encoding="utf-8") if path.exists() else None
            if old != text:
                path.write_text(text, encoding="utf-8")
                changed = True
    try:
        subprocess.run([systemctl, "--user", "daemon-reload"], capture_output=True, timeout=30)
        r = subprocess.run([systemctl, "--user", "is-active", "--quiet", "atp-optimize.timer"])
        if changed or r.returncode != 0:
            subprocess.run([systemctl, "--user", "enable", "--now", "atp-optimize.timer"], capture_output=True, timeout=30)
            say("installed systemd user timer atp-optimize.timer (every 6h)")
        else:
            say("systemd user timer atp-optimize.timer already installed")
    except Exception as e:
        warn(f"optimize timer setup failed: {e}")


def optimize_proxy(home: Path, dry: bool, args: argparse.Namespace, settings_base: str | None) -> tuple[bool, str | None, str, int]:
    proxy_py, hook, cfg_path, proxy_changed = install_proxy_files(home, dry)
    existing: dict = {}
    if cfg_path.exists():
        try:
            existing = json.loads(cfg_path.read_text(encoding="utf-8"))
        except Exception:
            existing = {}
    host = str(existing.get("host", "127.0.0.1"))
    desired_port = int(args.proxy_port or existing.get("port") or port_from_url(settings_base or "", 8787))
    upstream = args.upstream
    if not upstream:
        if settings_base and not is_local_url(settings_base):
            upstream = settings_base
        else:
            upstream = existing.get("upstream")
    if not upstream:
        warn("no non-local ANTHROPIC_BASE_URL / --upstream found; skipping permafrost proxy")
        return False, None, host, desired_port
    port = desired_port
    if not dry and healthy(host, port):
        # already served by permafrost on the requested/existing port
        pass
    elif not dry and port_in_use(host, port):
        port = choose_port(host, desired_port, existing)
        say(f"port {desired_port} is busy; using free port {port} for permafrost")
    cfg = {
        "host": host,
        "port": port,
        "upstream": upstream,
        "mode": args.proxy_mode,
        "keepalive_s": args.keepalive_s,
        "idle_stop_s": args.keepalive_idle_stop,
        "managed_by": "agent-team-process/scripts/optimize.py",
    }
    if dry:
        say(f"would write proxy config {cfg_path} -> upstream={upstream} port={port}")
    else:
        cfg_path.parent.mkdir(parents=True, exist_ok=True)
        cfg_path.write_text(json.dumps(cfg, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        try:
            cfg_path.chmod(0o600)
        except Exception:
            pass

    ok = setup_systemd(home, proxy_py, cfg, dry, args.no_systemd, force_restart=proxy_changed)
    if not ok and not dry:
        ok = ensure_proxy_running(home, hook, dry)
    if ok and not dry:
        if not healthy(host, port, timeout=2.0):
            # One more attempt via the hook (e.g. systemd unit started old config)
            ok = ensure_proxy_running(home, hook, dry)
    return True, upstream, host, port


# ---------------------------------------------------------------------------

def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Apply ATP cost/cache optimizations")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--no-claude", action="store_true")
    ap.add_argument("--no-orca", action="store_true")
    ap.add_argument("--no-proxy", action="store_true")
    ap.add_argument("--no-systemd", action="store_true")
    ap.add_argument("--no-timer", action="store_true", help="do not install the Linux systemd re-apply timer")
    ap.add_argument("--upstream", default=None, help="non-local Anthropic-compatible base URL for the proxy")
    ap.add_argument("--proxy-port", type=int, default=None)
    ap.add_argument("--proxy-mode", default="aggressive", choices=("off", "safe", "aggressive"))
    ap.add_argument("--keepalive-s", type=int, default=0, help="idle keepalive interval; 0 = off (recommended)")
    ap.add_argument("--keepalive-idle-stop", type=int, default=7200)
    ap.add_argument("--home", default=None, help="home directory (default: current user's home)")
    args = ap.parse_args(argv)

    home = Path(args.home).expanduser() if args.home else Path.home()
    dry = args.dry_run
    say(f"home={home} repo={REPO}" + (" (dry-run)" if dry else ""))

    # Read what Claude currently points at before rewriting settings.
    settings_base = None
    settings_path = home / ".claude" / "settings.json"
    if settings_path.exists():
        try:
            settings_base = (json.loads(settings_path.read_text(encoding="utf-8")).get("env") or {}).get("ANTHROPIC_BASE_URL")
        except Exception:
            settings_base = None
    if not settings_base:
        settings_base = os.environ.get("ANTHROPIC_BASE_URL")

    use_proxy = False
    upstream = None
    proxy_host, proxy_port = "127.0.0.1", int(args.proxy_port or 8787)
    if not args.no_proxy:
        use_proxy, upstream, proxy_host, proxy_port = optimize_proxy(home, dry, args, settings_base)
    else:
        # For --no-proxy, remember the saved upstream so Claude can be restored.
        cfgp = home / ".agent-team" / "permafrost.json"
        if cfgp.exists():
            try:
                upstream = json.loads(cfgp.read_text(encoding="utf-8")).get("upstream")
            except Exception:
                upstream = None

    if not args.no_claude:
        optimize_claude(home, dry, use_proxy, proxy_host, proxy_port, upstream)
    if not args.no_orca:
        optimize_orca(home, dry)
    setup_optimize_timer(home, dry, args.no_timer)

    say("done" + (" (dry-run: nothing written)" if dry else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
