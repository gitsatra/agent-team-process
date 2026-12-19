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

# Cheap prefilter; ledger.py decides whether the assistant actually claimed
# VERIFIED (outside code blocks). Texts that merely mention the word do not
# trigger a ledger check.
tail -n 400 "$transcript" | grep -q 'VERIFIED:' || exit 0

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

py=${PYTHON:-}
if [ -z "$py" ]; then
  py=$(command -v python3 2>/dev/null || command -v python 2>/dev/null || true)
fi
if [ -z "$py" ] || [ -z "$verifier" ]; then
  printf 'BLOCKED: cannot verify the evidence ledger (python or ledger.py not found).\n' >&2
  printf 'Install the kit or set AGENT_LEDGER_VERIFIER to scripts/ledger.py, then restate the claim.\n' >&2
  exit 2
fi

check_out=$("$py" "$verifier" stop-check --transcript "$transcript" --ledger "$ledger" 2>&1)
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
