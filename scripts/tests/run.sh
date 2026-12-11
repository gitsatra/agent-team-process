#!/usr/bin/env bash
# Test suite for the process tooling. No framework, no dependencies.
set -u

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
PASS=0
FAIL=0
TMP_ROOT=$(mktemp -d)
trap 'rm -rf "$TMP_ROOT"' EXIT

fail() {
  printf '  FAIL: %s\n' "$*"
  return 1
}

assert_eq() {
  [ "$1" = "$2" ] || fail "expected [$2], got [$1]"
}

assert_contains() {
  case "$2" in
    *"$1"*) return 0 ;;
    *) fail "expected to contain [$1]"; printf '    in: %s\n' "$(printf '%s' "$2" | head -c 400)"; return 1 ;;
  esac
}

assert_file() {
  [ -f "$1" ] || fail "expected file: $1"
}

run_test() {
  local name=$1
  shift
  printf 'test: %s\n' "$name"
  if "$@"; then
    PASS=$((PASS + 1))
    printf '  ok\n'
  else
    FAIL=$((FAIL + 1))
  fi
}

# --- evidence.sh -----------------------------------------------------------

test_evidence_success_row() {
  local d ledger
  d=$(mktemp -d "$TMP_ROOT/ev.XXXXXX")
  AGENT_PROJECT_DIR="$d" "$ROOT/scripts/evidence.sh" build -- \
    bash -c 'printf "hello world\n"' >/dev/null
  ledger="$d/.agent/evidence.md"
  assert_file "$ledger" || return 1
  assert_contains "| build |" "$(cat "$ledger")" || return 1
  assert_contains "| 0 |" "$(cat "$ledger")" || return 1
  assert_contains "hello world" "$(cat "$ledger")"
}

test_evidence_failure_keeps_exit_code() {
  local d out status
  d=$(mktemp -d "$TMP_ROOT/ev.XXXXXX")
  out=$(AGENT_PROJECT_DIR="$d" "$ROOT/scripts/evidence.sh" tests -- \
    bash -c 'printf "boom\n" >&2; exit 7' 2>&1)
  status=$?
  assert_eq "$status" "7" || return 1
  assert_contains "boom" "$out" || return 1
  assert_contains "| 7 |" "$(cat "$d/.agent/evidence.md")"
}

test_evidence_truncates_excerpt() {
  local d ledger
  d=$(mktemp -d "$TMP_ROOT/ev.XXXXXX")
  AGENT_PROJECT_DIR="$d" "$ROOT/scripts/evidence.sh" big -- \
    bash -c 'printf "%0300d\n" 0' >/dev/null
  ledger="$d/.agent/evidence.md"
  if grep -q '000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000' "$ledger"; then
    fail "excerpt was not truncated to 200 chars"
    return 1
  fi
  assert_contains "| big |" "$(cat "$ledger")"
}

test_evidence_path_override() {
  local d target
  d=$(mktemp -d "$TMP_ROOT/ev.XXXXXX")
  target="$d/custom/ledger.md"
  AGENT_PROJECT_DIR="$d" AGENT_EVIDENCE_FILE="$target" \
    "$ROOT/scripts/evidence.sh" custom -- true >/dev/null
  assert_file "$target" || return 1
  assert_contains "| custom |" "$(cat "$target")"
}

test_evidence_missing_project_dir() {
  local d status
  d=$(mktemp -d "$TMP_ROOT/ev.XXXXXX")
  AGENT_PROJECT_DIR="$d/does-not-exist" \
    "$ROOT/scripts/evidence.sh" x -- true >/dev/null 2>&1
  status=$?
  assert_eq "$status" "2"
}

# --- verify.sh -------------------------------------------------------------

test_verify_override_command() {
  local d status
  d=$(mktemp -d "$TMP_ROOT/vf.XXXXXX")
  AGENT_PROJECT_DIR="$d" AGENT_TEAM_VERIFY_CMD='printf "ok\n"' \
    "$ROOT/scripts/verify.sh" >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  assert_contains "| verify |" "$(cat "$d/.agent/evidence.md")"
}

test_verify_cargo_detection() {
  local d bin log status
  d=$(mktemp -d "$TMP_ROOT/vf.XXXXXX")
  bin="$d/bin"
  log="$d/cargo.log"
  mkdir -p "$bin"
  printf '[package]\nname = "x"\n' >"$d/Cargo.toml"
  cat >"$bin/cargo" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >>"$log"
exit 0
EOF
  chmod +x "$bin/cargo"
  PATH="$bin:$PATH" AGENT_PROJECT_DIR="$d" \
    "$ROOT/scripts/verify.sh" >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  assert_contains "check" "$(cat "$log")" || return 1
  assert_contains "test" "$(cat "$log")"
}

test_verify_pnpm_detection_and_failure() {
  local d bin log status
  d=$(mktemp -d "$TMP_ROOT/vf.XXXXXX")
  bin="$d/bin"
  log="$d/pnpm.log"
  mkdir -p "$bin"
  cat >"$d/package.json" <<'EOF'
{ "scripts": { "lint": "true", "test": "true" } }
EOF
  : >"$d/pnpm-lock.yaml"
  cat >"$bin/pnpm" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >>"$log"
case "\$*" in *test*) exit 1 ;; esac
exit 0
EOF
  chmod +x "$bin/pnpm"
  PATH="$bin:$PATH" AGENT_PROJECT_DIR="$d" \
    "$ROOT/scripts/verify.sh" >/dev/null 2>&1
  status=$?
  [ "$status" -ne 0 ] || fail "expected verify to fail when pnpm test fails" || return 1
  assert_contains "lint" "$(cat "$log")" || return 1
  assert_contains "test" "$(cat "$log")" || return 1
  assert_contains "| 1 |" "$(cat "$d/.agent/evidence.md")"
}

test_verify_undetectable_project() {
  local d status
  d=$(mktemp -d "$TMP_ROOT/vf.XXXXXX")
  AGENT_PROJECT_DIR="$d" "$ROOT/scripts/verify.sh" >/dev/null 2>&1
  status=$?
  assert_eq "$status" "2"
}

# --- run -------------------------------------------------------------------

run_test "evidence: success row" test_evidence_success_row
run_test "evidence: failure keeps exit code" test_evidence_failure_keeps_exit_code
run_test "evidence: truncates excerpt" test_evidence_truncates_excerpt
run_test "evidence: path override" test_evidence_path_override
run_test "evidence: missing project dir" test_evidence_missing_project_dir
run_test "verify: override command" test_verify_override_command
run_test "verify: cargo detection" test_verify_cargo_detection
run_test "verify: pnpm detection and failure" test_verify_pnpm_detection_and_failure
run_test "verify: undetectable project" test_verify_undetectable_project

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
