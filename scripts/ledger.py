#!/usr/bin/env python3
"""Tamper-evident hash chain for the evidence ledger.

    ledger.py stamp --ledger .agent/evidence.md
    ledger.py verify [--ledger .agent/evidence.md]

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
import os
import re
import sys
from pathlib import Path

ROW_RE = re.compile(rb"^\| [0-9]+ \|")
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


def stamp(ledger: Path) -> int:
    rows = ledger_rows(ledger)
    if not rows:
        print("ledger: no table rows to stamp", file=sys.stderr)
        return 1
    n = len(rows)
    path = chain_path(ledger)
    try:
        entries = chain_entries(path)
    except ValueError as e:
        print(f"ledger: {e}", file=sys.stderr)
        return 1
    prev = entries[-1][1] if entries else GENESIS
    key = load_key(create=True)
    assert key is not None
    d = digest(key, prev, rows[-1])
    with path.open("a", encoding="utf-8", newline="\n") as f:
        f.write(f"{n}\t{d}\n")
    return 0


def verify(ledger: Path) -> int:
    rows = ledger_rows(ledger)
    path = chain_path(ledger)
    if not rows:
        print(f"ledger: no evidence rows in {ledger}", file=sys.stderr)
        return 1
    try:
        entries = chain_entries(path)
    except ValueError as e:
        print(f"ledger: {e}", file=sys.stderr)
        return 1
    if not entries:
        print("ledger: hash chain missing; re-run checks through evidence.sh", file=sys.stderr)
        return 1
    if len(entries) != len(rows):
        print(f"ledger: row/chain count mismatch ({len(rows)} rows, {len(entries)} chain entries)", file=sys.stderr)
        return 1
    key = load_key(create=False)
    if key is None:
        print(f"ledger: key file missing: {key_path()}", file=sys.stderr)
        return 1
    prev = GENESIS
    for i, (row, (n, stored)) in enumerate(zip(rows, entries), start=1):
        if n != i:
            print(f"ledger: chain numbering broken at row {i} (found {n})", file=sys.stderr)
            return 1
        expected = digest(key, prev, row)
        if not hmac.compare_digest(expected, stored):
            print(f"ledger: hash mismatch at row {i}; ledger was edited or chain is stale", file=sys.stderr)
            return 1
        prev = stored
    print(f"ledger: ok ({len(rows)} rows)")
    return 0


def parse_ledger_arg(args: list[str]) -> Path:
    if "--ledger" in args:
        i = args.index("--ledger")
        if i + 1 >= len(args):
            raise SystemExit("ledger.py: --ledger needs a path")
        return Path(args[i + 1])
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
    print(f"ledger.py: unknown command {cmd!r}", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
