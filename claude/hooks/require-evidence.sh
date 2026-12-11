#!/usr/bin/env bash
# Stop hook: a reply that claims VERIFIED must have a ledger behind it.
# Exit 2 blocks stopping and tells the agent what to do.
set -u

input=$(cat)
transcript=$(printf '%s' "$input" \
  | sed -n 's/.*"transcript_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' \
  | head -n 1)

[ -n "$transcript" ] || exit 0
[ -f "$transcript" ] || exit 0

# Only the tail matters; old verified claims from earlier turns are fine.
tail -n 400 "$transcript" | grep -q 'VERIFIED:' || exit 0

ledger=${AGENT_EVIDENCE_FILE:-$PWD/.agent/evidence.md}
if [ -s "$ledger" ] && grep -q '^| [0-9]' "$ledger" 2>/dev/null; then
  exit 0
fi

printf 'BLOCKED: the reply claims VERIFIED but no evidence ledger rows exist.\n' >&2
printf 'Run the checks through scripts/evidence.sh (or /verify), then restate the claim.\n' >&2
printf 'If a check could not run, write UNVERIFIED and say why.\n' >&2
exit 2
