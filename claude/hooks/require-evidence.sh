#!/usr/bin/env bash
# Stop hook: a reply that claims VERIFIED must cite a real, unmodified ledger
# row with exit code 0. Exit 2 blocks stopping and tells the agent what to do.
set -u

input=$(cat)
transcript=$(printf '%s' "$input" \
  | sed -n 's/.*"transcript_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' \
  | head -n 1)

[ -n "$transcript" ] || exit 0
[ -f "$transcript" ] || exit 0

# Only the tail matters; old verified claims from earlier turns are fine.
tail -n 400 "$transcript" | grep -q 'VERIFIED:' || exit 0

project_dir=${AGENT_PROJECT_DIR:-$PWD}
ledger=${AGENT_EVIDENCE_FILE:-$project_dir/.agent/evidence.md}
if [ ! -s "$ledger" ] || ! grep -q '^| [0-9]' "$ledger" 2>/dev/null; then
  printf 'BLOCKED: the reply claims VERIFIED but no evidence ledger rows exist.\n' >&2
  printf 'Run the checks through scripts/evidence.sh (or /verify), then restate the claim as:\n' >&2
  printf '  VERIFIED: <claim> — <command> → exit 0 (row <N>)\n' >&2
  printf 'If a check could not run, write UNVERIFIED and say why.\n' >&2
  exit 2
fi

hook_dir=$(cd "$(dirname "$0")" 2>/dev/null && pwd || dirname "$0")
verifier=${AGENT_LEDGER_VERIFIER:-}
if [ -z "$verifier" ]; then
  for cand in \
    "$hook_dir/../../scripts/ledger.py" \
    "${HOME:-}/.agent-team/kit/scripts/ledger.py" \
    "$project_dir/.agent-team/kit/scripts/ledger.py" \
    "$project_dir/scripts/ledger.py"; do
    if [ -f "$cand" ]; then verifier=$cand; break; fi
  done
fi
if [ -z "$verifier" ] && [ -L "$0" ]; then
  target=$(readlink "$0" 2>/dev/null || true)
  if [ -n "$target" ]; then
    cand="$(dirname "$target")/../../scripts/ledger.py"
    [ -f "$cand" ] && verifier=$cand
  fi
fi

py=${PYTHON:-}
if [ -z "$py" ]; then
  py=$(command -v python3 2>/dev/null || command -v python 2>/dev/null || true)
fi
if [ -z "$py" ] || [ -z "$verifier" ]; then
  printf 'BLOCKED: cannot verify the evidence ledger (python or ledger.py not found).\n' >&2
  printf 'Install the kit or set AGENT_LEDGER_VERIFIER to scripts/ledger.py, then restate the claim.\n' >&2
  exit 2
fi

if ! verify_out=$("$py" "$verifier" verify --ledger "$ledger" 2>&1); then
  printf 'BLOCKED: evidence ledger failed its integrity check: %s\n' "$verify_out" >&2
  printf 'Re-run the checks through scripts/evidence.sh (never hand-edit ledger rows), then restate.\n' >&2
  exit 2
fi

check_out=$("$py" - "$transcript" "$ledger" <<'PY' 2>&1
import json, re, sys
from pathlib import Path

transcript, ledger = Path(sys.argv[1]), Path(sys.argv[2])

def assistant_texts(obj):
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

lines = transcript.read_text(errors="replace").splitlines()[-400:]
texts = []
for line in lines:
    try:
        obj = json.loads(line)
    except Exception:
        continue
    texts.extend(assistant_texts(obj))

claims = []
for text in texts:
    for ln in text.splitlines():
        if "VERIFIED:" in ln:
            claims.append(ln.strip())
if not claims:
    sys.exit(0)

exits = {}
for line in ledger.read_text(errors="replace").splitlines():
    if not re.match(r"^\| [0-9]+ \|", line):
        continue
    parts = re.split(r"(?<!\\)\|", line)
    if len(parts) < 6:
        continue
    try:
        n = int(parts[1].strip())
    except ValueError:
        continue
    exits[n] = parts[4].strip()

problems = []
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
    for p in problems:
        print(p, file=sys.stderr)
    sys.exit(10)
PY
)
check_status=$?
if [ "$check_status" -ne 0 ]; then
  printf 'BLOCKED: VERIFIED claim failed the evidence check:\n%s\n' "$check_out" >&2
  printf 'Cite an existing ledger row with exit 0 as "(row N)" — e.g.\n' >&2
  printf '  VERIFIED: <claim> — <command> → exit 0 (row <N>)\n' >&2
  printf 'If a check could not run or failed, write UNVERIFIED / FAILED and say why.\n' >&2
  exit 2
fi

exit 0
