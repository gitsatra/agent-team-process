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

# --- install.sh / update.sh / uninstall.sh ---------------------------------

assert_not_exists() {
  [ ! -e "$1" ] && [ ! -L "$1" ] || fail "expected not to exist: $1"
}

test_install_project_creates_surface() {
  local d status
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  [ -L "$d/.claude/skills/triage" ] || fail "missing skill symlink" || return 1
  assert_eq "$(readlink "$d/.claude/skills/triage")" "$ROOT/skills/triage" || return 1
  [ -L "$d/.claude/skills/ui-ux" ] || fail "missing domain skill symlink" || return 1
  [ -L "$d/.claude/agents/reviewer.md" ] || fail "missing reviewer agent" || return 1
  [ -L "$d/.claude/commands/verify.md" ] || fail "missing verify command" || return 1
  [ -x "$d/.claude/hooks/guard-bash.sh" ] || fail "hook not executable" || return 1
  [ -L "$d/AGENTS.md" ] || fail "AGENTS.md not linked" || return 1
  assert_contains "agent-team:begin" "$(cat "$d/CLAUDE.md")" || return 1
  assert_file "$d/.claude/settings.json" || return 1
  python3 -c "import json;json.load(open('$d/.claude/settings.json'))" || return 1
  assert_file "$d/.agent-team/install.conf"
}

test_install_is_idempotent() {
  local d count status
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  count=$(grep -c 'agent-team:begin' "$d/CLAUDE.md")
  assert_eq "$count" "1" || return 1
  assert_eq "$(readlink "$d/.claude/skills/triage")" "$ROOT/skills/triage"
}

test_install_backs_up_existing_file() {
  local d backup
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  printf '# mine\nkeep this line\n' >"$d/CLAUDE.md"
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  assert_contains "keep this line" "$(cat "$d/CLAUDE.md")" || return 1
  assert_contains "agent-team:begin" "$(cat "$d/CLAUDE.md")" || return 1
  backup=$(find "$d/.agent-team-backup" -name CLAUDE.md -print -quit)
  [ -n "$backup" ] || fail "no backup of CLAUDE.md" || return 1
  assert_contains "keep this line" "$(cat "$backup")"
}

test_install_dry_run_writes_nothing() {
  local d status
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  "$ROOT/scripts/install.sh" --project "$d" --agent all --dry-run >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  assert_not_exists "$d/.claude" || return 1
  assert_not_exists "$d/CLAUDE.md" || return 1
  assert_not_exists "$d/.agent-team"
}

test_install_global_uses_home() {
  local h status
  h=$(mktemp -d "$TMP_ROOT/home.XXXXXX")
  HOME="$h" "$ROOT/scripts/install.sh" --global --agent all >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  [ -L "$h/.claude/skills/triage" ] || fail "missing global skill" || return 1
  [ -L "$h/.claude/agents/reviewer.md" ] || fail "missing global agent" || return 1
  [ -L "$h/.agents/skills/triage" ] || fail "missing .agents skill" || return 1
  assert_contains "@$ROOT/AGENTS.md" "$(cat "$h/.claude/CLAUDE.md")" || return 1
  assert_file "$h/.codex/AGENTS.md"
}

test_uninstall_removes_links_and_block() {
  local d status
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  printf '# mine\n' >"$d/CLAUDE.md"
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  "$ROOT/scripts/uninstall.sh" --project "$d" >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  assert_not_exists "$d/.claude/skills/triage" || return 1
  assert_not_exists "$d/CLAUDE.md.agent-team" || return 1
  assert_contains "mine" "$(cat "$d/CLAUDE.md")" || return 1
  if grep -q 'agent-team:begin' "$d/CLAUDE.md"; then
    fail "managed block left behind"
    return 1
  fi
  assert_not_exists "$d/.agent-team/install.conf"
}

test_update_repairs_broken_symlink() {
  local d status
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  rm "$d/.claude/skills/triage"
  AGENT_TEAM_NO_PULL=1 "$ROOT/scripts/update.sh" --project "$d" >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  [ -L "$d/.claude/skills/triage" ] || fail "update did not repair the skill link"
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
run_test "install: project surface" test_install_project_creates_surface
run_test "install: idempotent" test_install_is_idempotent
run_test "install: backs up existing file" test_install_backs_up_existing_file
run_test "install: dry run writes nothing" test_install_dry_run_writes_nothing
run_test "install: global uses HOME" test_install_global_uses_home
run_test "uninstall: removes links and block" test_uninstall_removes_links_and_block
run_test "update: repairs broken symlink" test_update_repairs_broken_symlink
run_test "structure: files, links, names, size" bash "$ROOT/scripts/tests/check-structure.sh"

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
