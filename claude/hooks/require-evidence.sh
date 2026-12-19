#!/usr/bin/env bash
# Stop hook: a reply that claims VERIFIED must cite a real, unmodified ledger
# row with exit code 0. Exit 2 blocks stopping and tells the agent what to do.
set -u

input=$(cat)
transcript=$(printf '%s' "$input" \
  | sed -n 's/.*"transcript_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' \
  | head -n 1)
# Normalize escaped Windows separators (C:\\Users\\... -> C:/Users/...).
transcript=$(printf '%s' "$transcript" | sed 's/\\\\/\\/g' | tr '\\' '/')

[ -n "$transcript" ] || exit 0
[ -f "$transcript" ] || exit 0

# Cheap prefilter; ledger.py decides whether the assistant actually claimed
# VERIFIED (outside code blocks). Texts that merely mention the word do not
# trigger a ledger check.
tail -n 400 "$transcript" | grep -Eq '(^|[^[:alpha:]])VERIFIED:' || exit 0

project_dir=${AGENT_PROJECT_DIR:-$PWD}
ledger=${AGENT_EVIDENCE_FILE:-$project_dir/.agent/evidence.md}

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

run_py() {
  if [ -n "${PYTHON:-}" ] && "$PYTHON" -c 'import sys' >/dev/null 2>&1; then
    "$PYTHON" "$@"; return $?
  fi
  if command -v python3 >/dev/null 2>&1 && python3 -c 'import sys' >/dev/null 2>&1; then
    python3 "$@"; return $?
  fi
  if command -v python >/dev/null 2>&1 && python -c 'import sys' >/dev/null 2>&1; then
    python "$@"; return $?
  fi
  if command -v py >/dev/null 2>&1 && py -3 -c 'import sys' >/dev/null 2>&1; then
    py -3 "$@"; return $?
  fi
  return 127
}
if [ -z "$verifier" ] || ! run_py -c 'pass' >/dev/null 2>&1; then
  printf 'BLOCKED: cannot verify the evidence ledger (python or ledger.py not found).\n' >&2
  printf 'Install the kit or set AGENT_LEDGER_VERIFIER to scripts/ledger.py, then restate the claim.\n' >&2
  exit 2
fi

check_out=$(run_py "$verifier" stop-check --transcript "$transcript" --ledger "$ledger" 2>&1)
status=$?
if [ "$status" -eq 0 ]; then
  exit 0
fi

printf 'BLOCKED: %s\n' "$check_out" >&2
case "$check_out" in
  *"hash chain missing"*)
    printf 'Legacy ledger without a chain: run `python3 scripts/ledger.py adopt` once (or re-run a check through scripts/evidence.sh), then restate.\n' >&2
    ;;
esac
printf 'Cite an existing exit-0 ledger row as "(row N)" — e.g. VERIFIED: <claim> — <command> → exit 0 (row <N>).\n' >&2
printf 'If a check could not run or failed, write UNVERIFIED / FAILED and say why.\n' >&2
exit 2
