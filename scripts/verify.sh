#!/usr/bin/env bash
# Run the project's checks and record each result in the evidence ledger.
#
# Detection order:
#   1. AGENT_TEAM_VERIFY_CMD (explicit override, run with bash -c)
#   2. Cargo.toml     -> cargo check, cargo test
#   3. package.json   -> <pm> run lint / <pm> test when the scripts exist
#
# Exit 0 only when every check ran and passed; 2 when nothing could be run.
set -u

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
project_dir=${AGENT_PROJECT_DIR:-$PWD}

if [ ! -d "$project_dir" ]; then
  printf 'verify: project dir does not exist: %s\n' "$project_dir" >&2
  exit 2
fi
cd "$project_dir" || exit 2

status=0
run_check() {
  local label=$1
  shift
  printf '==> %s: %s\n' "$label" "$*"
  AGENT_PROJECT_DIR="$project_dir" \
    bash "$SCRIPT_DIR/evidence.sh" "$label" -- "$@" || status=1
}

if [ -n "${AGENT_TEAM_VERIFY_CMD:-}" ]; then
  run_check verify bash -c "$AGENT_TEAM_VERIFY_CMD"
  exit "$status"
fi

if [ -f Cargo.toml ]; then
  run_check cargo-check cargo check
  run_check cargo-test cargo test
  exit "$status"
fi

if [ -f package.json ]; then
  manager=npm
  [ -f pnpm-lock.yaml ] && manager=pnpm
  [ -f yarn.lock ] && [ ! -f pnpm-lock.yaml ] && manager=yarn

  has_script() {
    grep -q "\"$1\"[[:space:]]*:" package.json 2>/dev/null
  }

  ran=0
  if has_script lint; then
    run_check lint "$manager" run lint
    ran=1
  fi
  if has_script test; then
    run_check test "$manager" test
    ran=1
  fi
  if [ "$ran" -eq 0 ]; then
    printf 'verify: package.json has no lint or test script\n' >&2
    exit 2
  fi
  exit "$status"
fi

printf 'verify: cannot detect a project type (Cargo.toml or package.json)\n' >&2
printf 'verify: set AGENT_TEAM_VERIFY_CMD to run explicit checks\n' >&2
exit 2
