#!/usr/bin/env bash
# Record a command and its result in the evidence ledger.
#
#   scripts/evidence.sh <label> -- <command...>
#
# Exit code is the command's exit code, so it can wrap any check. The ledger
# path is $AGENT_EVIDENCE_FILE, or <project>/.agent/evidence.md.
set -u

usage() {
  printf 'usage: %s <label> -- <command...>\n' "$(basename "$0")" >&2
  exit 2
}

[ "$#" -ge 3 ] || usage
label=$1
shift
[ "${1:-}" = "--" ] && shift
[ "$#" -ge 1 ] || usage

project_dir=${AGENT_PROJECT_DIR:-$PWD}
if [ ! -d "$project_dir" ]; then
  printf 'evidence: project dir does not exist: %s\n' "$project_dir" >&2
  exit 2
fi

ledger=${AGENT_EVIDENCE_FILE:-$project_dir/.agent/evidence.md}
if ! mkdir -p "$(dirname "$ledger")" 2>/dev/null; then
  printf 'evidence: cannot create ledger directory: %s\n' "$(dirname "$ledger")" >&2
  exit 2
fi

if [ ! -s "$ledger" ]; then
  cat >"$ledger" <<'HEADER'
# Evidence ledger

| # | label | command | exit | output (200 chars) | time |
|---|-------|---------|------|--------------------|------|
HEADER
fi

tmp=$(mktemp) || exit 2
trap 'rm -f "$tmp"' EXIT

"$@" >"$tmp" 2>&1
status=$?
cat "$tmp"

count=$(grep -c '^| [0-9]' "$ledger" 2>/dev/null)
case "$count" in
  ''|*[!0-9]*) count=0 ;;
esac
count=$((count + 1))

escape_cell() {
  printf '%s' "$1" | tr '\n\r\t' '   ' | sed 's/|/\\|/g; s/`/\\`/g'
}

command_display=$(printf '%q ' "$@")
excerpt=$(tr '\n\r\t' '   ' <"$tmp" | cut -c1-200)
[ -n "$excerpt" ] || excerpt='(no output)'

printf '| %s | %s | `%s` | %s | %s | %s |\n' \
  "$count" \
  "$(escape_cell "$label")" \
  "$(escape_cell "$command_display")" \
  "$status" \
  "$(escape_cell "$excerpt")" \
  "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  >>"$ledger"

exit "$status"
