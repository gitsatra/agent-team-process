#!/usr/bin/env python3
"""Tamper-evident hash chain and Stop-hook checks for the evidence ledger.

    ledger.py stamp  --ledger .agent/evidence.md
    ledger.py verify [--ledger .agent/evidence.md]
    ledger.py adopt  [--ledger .agent/evidence.md] [--force]
    ledger.py stop-check --transcript session.jsonl --ledger .agent/evidence.md

The chain lives next to the ledger as ``<ledger>.chain``. Each line is
``<n>\\t<digest>`` where digest = HMAC-SHA256(key, prev_digest + "\\n" + row)[:32].
The key is created on first use at ``$AGENT_LEDGER_KEY_FILE`` or
``~/.agent-team/ledger.key`` (mode 600).

This is tamper-evident, not tamper-proof: an agent with shell access and the
key file could re-chain a forged row. It reliably catches accidental edits,
hand-written rows, and silent rewrites without the key.
"""
from __future__ import annotations

import hashlib
import hmac
import json
import os
import re
import sys
from pathlib import Path

ROW_RE = re.compile(rb"^\| [0-9]+ \|")
ROW_TEXT_RE = re.compile(r"^\| [0-9]+ \|")
GENESIS = "0" * 32
DIGEST_LEN = 32


def default_ledger() -> Path:
    env_file = os.environ.get("AGENT_EVIDENCE_FILE")
    if env_file:
        return Path(env_file)
    base = Path(os.environ.get("AGENT_PROJECT_DIR") or os.getcwd())
    return base / ".agent" / "evidence.md"


def chain_path(ledger: Path) -> Path:
    return Path(str(ledger) + ".chain")


def key_path() -> Path:
    env = os.environ.get("AGENT_LEDGER_KEY_FILE")
    if env:
        return Path(env)
    return Path.home() / ".agent-team" / "ledger.key"


def load_key(create: bool) -> bytes | None:
    path = key_path()
    try:
        data = path.read_bytes().strip()
        if data:
            return data
    except FileNotFoundError:
        pass
    if not create:
        return None
    path.parent.mkdir(parents=True, exist_ok=True)
    key = os.urandom(32).hex().encode("ascii")
    tmp = path.with_name(f".{path.name}.{os.getpid()}.tmp")
    tmp.write_bytes(key + b"\n")
    try:
        os.chmod(tmp, 0o600)
    except OSError:
        pass
    try:
        os.replace(tmp, path)
    except OSError:
        tmp.unlink(missing_ok=True)
        return load_key(False)
    # Another process may have raced us; always read the final file.
    return path.read_bytes().strip()


def ledger_rows(ledger: Path) -> list[bytes]:
    try:
        data = ledger.read_bytes()
    except FileNotFoundError:
        return []
    return [line for line in data.splitlines() if ROW_RE.match(line)]


def chain_entries(path: Path) -> list[tuple[int, str]]:
    try:
        text = path.read_text(encoding="utf-8")
    except FileNotFoundError:
        return []
    out: list[tuple[int, str]] = []
    for line in text.splitlines():
        if not line.strip():
            continue
        parts = line.split("\t")
        if len(parts) != 2 or not parts[0].isdigit():
            raise ValueError(f"malformed chain line: {line[:60]!r}")
        out.append((int(parts[0]), parts[1]))
    return out


def digest(key: bytes, prev: str, row: bytes) -> str:
    msg = prev.encode("ascii") + b"\n" + row
    return hmac.new(key, msg, hashlib.sha256).hexdigest()[:DIGEST_LEN]


def compute_chain(key: bytes, rows: list[bytes]) -> list[str]:
    prev = GENESIS
    out: list[str] = []
    for row in rows:
        prev = digest(key, prev, row)
        out.append(prev)
    return out


def write_chain(path: Path, digests: list[str]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    text = "".join(f"{i}\t{d}\n" for i, d in enumerate(digests, start=1))
    tmp = path.with_name(f".{path.name}.{os.getpid()}.tmp")
    tmp.write_text(text, encoding="utf-8", newline="\n")
    try:
        os.replace(tmp, path)
    except OSError:
        path.write_text(text, encoding="utf-8", newline="\n")
        tmp.unlink(missing_ok=True)


def verify_error(rows: list[bytes], path: Path) -> str | None:
    """Return None when valid, else a short human-readable reason."""
    if not rows:
        return "no evidence rows"
    try:
        entries = chain_entries(path)
    except ValueError as e:
        return str(e)
    if not entries:
        return "hash chain missing; re-run checks through evidence.sh or run ledger.py adopt"
    if len(entries) != len(rows):
        return f"row/chain count mismatch ({len(rows)} rows, {len(entries)} chain entries)"
    key = load_key(create=False)
    if key is None:
        return f"key file missing: {key_path()}"
    prev = GENESIS
    for i, (row, (n, stored)) in enumerate(zip(rows, entries), start=1):
        if n != i:
            return f"chain numbering broken at row {i} (found {n})"
        expected = digest(key, prev, row)
        if not hmac.compare_digest(expected, stored):
            return f"hash mismatch at row {i}; ledger was edited or chain is stale"
        prev = stored
    return None


def validate_prefix(key: bytes, rows: list[bytes], entries: list[tuple[int, str]]) -> str | None:
    prev = GENESIS
    for i, (row, (n, stored)) in enumerate(zip(rows, entries), start=1):
        if n != i:
            return f"chain numbering broken at row {i} (found {n})"
        expected = digest(key, prev, row)
        if not hmac.compare_digest(expected, stored):
            return f"chain mismatch at row {i}"
        prev = stored
    return None


def stamp(ledger: Path) -> int:
    """Extend the chain by the newest row (seeds the chain for a legacy ledger)."""
    rows = ledger_rows(ledger)
    if not rows:
        print("ledger: no table rows to stamp", file=sys.stderr)
        return 1
    path = chain_path(ledger)
    try:
        entries = chain_entries(path)
    except ValueError as e:
        print(f"ledger: {e}", file=sys.stderr)
        return 1
    key = load_key(create=True)
    assert key is not None
    if not entries:
        # New ledger or a legacy ledger created before hash-chaining existed:
        # adopt the existing rows into the chain once, then verify normally.
        write_chain(path, compute_chain(key, rows))
        return 0
    if len(entries) == len(rows):
        err = validate_prefix(key, rows, entries)
        if err:
            print(f"ledger: {err}", file=sys.stderr)
            return 1
        return 0
    if len(entries) == len(rows) - 1:
        err = validate_prefix(key, rows, entries)
        if err:
            print(f"ledger: {err}", file=sys.stderr)
            return 1
        prev = entries[-1][1] if entries else GENESIS
        d = digest(key, prev, rows[-1])
        with path.open("a", encoding="utf-8", newline="\n") as f:
            f.write(f"{len(rows)}\t{d}\n")
        return 0
    print("ledger: unchained rows before the newest row; run ledger.py adopt after checking them", file=sys.stderr)
    return 1


def verify(ledger: Path) -> int:
    rows = ledger_rows(ledger)
    err = verify_error(rows, chain_path(ledger))
    if err:
        print(f"ledger: {err}", file=sys.stderr)
        return 1
    print(f"ledger: ok ({len(rows)} rows)")
    return 0


def adopt(ledger: Path, force: bool = False) -> int:
    """Create a chain for a legacy ledger (explicit migration, never automatic in hooks)."""
    rows = ledger_rows(ledger)
    if not rows:
        print("ledger: no table rows to adopt", file=sys.stderr)
        return 1
    path = chain_path(ledger)
    if path.exists() and not force:
        try:
            entries = chain_entries(path)
        except ValueError as e:
            print(f"ledger: existing chain is malformed ({e}); use --force to rebuild it", file=sys.stderr)
            return 1
        if entries and validate_prefix(load_key(create=False) or b"", rows, entries) is None and len(entries) == len(rows):
            print(f"ledger: chain already valid ({len(rows)} rows)")
            return 0
        print("ledger: chain already exists but is invalid; use --force only after checking the ledger", file=sys.stderr)
        return 1
    key = load_key(create=True)
    assert key is not None
    write_chain(path, compute_chain(key, rows))
    print(f"ledger: adopted {len(rows)} existing rows into the hash chain")
    return 0


# ---------------------------------------------------------------------------
# Stop-hook claim check
# ---------------------------------------------------------------------------

def assistant_texts(obj: object) -> list[str]:
    if not isinstance(obj, dict):
        return []
    if obj.get("type") == "assistant" or obj.get("role") == "assistant":
        msg = obj.get("message", obj)
        content = msg.get("content") if isinstance(msg, dict) else None
        if isinstance(content, str):
            return [content]
        if isinstance(content, list):
            return [b.get("text", "") for b in content if isinstance(b, dict) and b.get("type") == "text"]
    return []


def extract_claims(transcript: Path) -> list[str]:
    """Assistant claim lines containing VERIFIED: outside fenced code blocks."""
    try:
        lines = transcript.read_text(errors="replace").splitlines()[-400:]
    except OSError:
        return []
    texts: list[str] = []
    for line in lines:
        try:
            obj = json.loads(line)
        except Exception:
            continue
        texts.extend(assistant_texts(obj))
    claims: list[str] = []
    for text in texts:
        in_fence = False
        for ln in text.splitlines():
            stripped = ln.lstrip()
            if stripped.startswith("```") or stripped.startswith("~~~"):
                in_fence = not in_fence
                continue
            if not in_fence and re.search(r"(?<![A-Za-z0-9_])VERIFIED:", ln):
                claims.append(ln.strip())
    return claims


def row_exits(ledger: Path) -> dict[int, str]:
    exits: dict[int, str] = {}
    try:
        lines = ledger.read_text(errors="replace").splitlines()
    except OSError:
        return exits
    for line in lines:
        if not ROW_TEXT_RE.match(line):
            continue
        parts = re.split(r"(?<!\\)\|", line)
        if len(parts) < 6:
            continue
        try:
            n = int(parts[1].strip())
        except ValueError:
            continue
        exits[n] = parts[4].strip()
    return exits


def stop_check(transcript: Path, ledger: Path) -> int:
    claims = extract_claims(transcript)
    if not claims:
        return 0
    rows = ledger_rows(ledger)
    if not rows:
        print("the reply claims VERIFIED but no evidence ledger rows exist", file=sys.stderr)
        return 10
    err = verify_error(rows, chain_path(ledger))
    if err:
        print(f"evidence ledger failed its integrity check: {err}", file=sys.stderr)
        return 10
    exits = row_exits(ledger)
    problems: list[str] = []
    for claim in claims:
        refs = [int(m.group(1)) for m in re.finditer(r"row\s*#?(\d+)", claim, re.I)]
        if not refs:
            problems.append(f"claim has no row reference: {claim[:140]}")
            continue
        for n in refs:
            if n not in exits:
                problems.append(f"row {n} does not exist: {claim[:140]}")
            elif exits[n] != "0":
                problems.append(f"row {n} has exit {exits[n]}, not 0: {claim[:140]}")
    if problems:
        print("VERIFIED claim failed the evidence check:", file=sys.stderr)
        for p in problems:
            print(p, file=sys.stderr)
        return 10
    return 0


def parse_flag(args: list[str], flag: str) -> str | None:
    if flag in args:
        i = args.index(flag)
        if i + 1 >= len(args):
            raise SystemExit(f"ledger.py: {flag} needs a value")
        return args[i + 1]
    return None


def parse_ledger_arg(args: list[str]) -> Path:
    value = parse_flag(args, "--ledger")
    if value:
        return Path(value)
    rest = [a for a in args if not a.startswith("-")]
    if rest:
        return Path(rest[0])
    return default_ledger()


def main(argv: list[str]) -> int:
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__.strip())
        return 0
    cmd, rest = argv[0], argv[1:]
    if cmd == "stamp":
        return stamp(parse_ledger_arg(rest))
    if cmd == "verify":
        return verify(parse_ledger_arg(rest))
    if cmd == "adopt":
        return adopt(parse_ledger_arg(rest), force="--force" in rest)
    if cmd == "stop-check":
        transcript = parse_flag(rest, "--transcript")
        if not transcript:
            print("ledger.py: stop-check needs --transcript", file=sys.stderr)
            return 2
        return stop_check(Path(transcript), parse_ledger_arg(rest))
    print(f"ledger.py: unknown command {cmd!r}", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
