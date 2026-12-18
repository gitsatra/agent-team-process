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

tmp=$(mktemp "${TMPDIR:-/tmp}/atp-evidence.XXXXXX") || exit 2
lock="$ledger.lock"
locked=0
cleanup() {
  rm -f "$tmp"
  [ "$locked" = 1 ] && rmdir "$lock" 2>/dev/null
}
trap cleanup EXIT

"$@" >"$tmp" 2>&1
status=$?
cat "$tmp"

# Serialize the numbering and append so parallel checks do not collide.
i=0
while [ "$i" -lt 100 ]; do
  if mkdir "$lock" 2>/dev/null; then
    locked=1
    break
  fi
  sleep 0.02 2>/dev/null || sleep 1
  i=$((i + 1))
done

count=$(grep -c '^| [0-9]' "$ledger" 2>/dev/null)
case "$count" in
  ''|*[!0-9]*) count=0 ;;
esac
count=$((count + 1))

escape_cell() {
  printf '%s' "$1" | tr '\n\r\t' '   ' | sed 's/|/\\|/g'
}

# %q already backslash-escapes spaces and pipes; escape only backticks so the
# Markdown code span stays intact.
command_display=$(printf '%q ' "$@")
command_display=$(printf '%s' "$command_display" | sed 's/`/\\`/g')
excerpt=$(tr '\n\r\t' '   ' <"$tmp" | cut -c1-200)
[ -n "$excerpt" ] || excerpt='(no output)'

printf '| %s | %s | `%s` | %s | %s | %s |\n' \
  "$count" \
  "$(escape_cell "$label")" \
  "$command_display" \
  "$status" \
  "$(escape_cell "$excerpt")" \
  "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  >>"$ledger"

# Stamp the row into the tamper-evident chain (local, no network).
script_dir=$(cd "$(dirname "$0")" && pwd)
py=${PYTHON:-}
if [ -z "$py" ]; then
  py=$(command -v python3 2>/dev/null || command -v python 2>/dev/null || true)
fi
if [ -n "$py" ] && [ -f "$script_dir/ledger.py" ]; then
  AGENT_EVIDENCE_FILE="$ledger" "$py" "$script_dir/ledger.py" stamp --ledger "$ledger" >/dev/null || \
    printf 'evidence: warning: could not stamp ledger hash chain\n' >&2
else
  printf 'evidence: warning: python not found; ledger row is not hash-chained\n' >&2
fi

exit "$status"
