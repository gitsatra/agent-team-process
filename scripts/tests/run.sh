#!/usr/bin/env bash
# Test suite for the process tooling. No framework, no dependencies.
set -u

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
PASS=0
FAIL=0
TMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/atp-tests.XXXXXX")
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

test_evidence_hash_chain_valid_and_tamper_detected() {
  command -v python3 >/dev/null 2>&1 || { printf '  skip: python3 not found\n'; return 0; }
  local d ledger chain key
  d=$(mktemp -d "$TMP_ROOT/ev.XXXXXX")
  ledger="$d/.agent/evidence.md"
  chain="$ledger.chain"
  key="$d/ledger.key"
  AGENT_PROJECT_DIR="$d" AGENT_LEDGER_KEY_FILE="$key" \
    "$ROOT/scripts/evidence.sh" one -- bash -c 'printf "alpha\n"' >/dev/null || return 1
  AGENT_PROJECT_DIR="$d" AGENT_LEDGER_KEY_FILE="$key" \
    "$ROOT/scripts/evidence.sh" two -- bash -c 'printf "beta\n"; exit 3' >/dev/null 2>&1
  assert_file "$ledger" || return 1
  assert_file "$chain" || return 1
  [ "$(wc -l <"$chain" | tr -d ' ')" = "2" ] || { fail "chain should have 2 entries"; return 1; }
  AGENT_LEDGER_KEY_FILE="$key" python3 "$ROOT/scripts/ledger.py" verify --ledger "$ledger" >/dev/null 2>&1 \
    || { fail "fresh chain should verify"; return 1; }

  # Tampering with a row is detected.
  sed 's/alpha/omega/' "$ledger" >"$ledger.tmp" && mv "$ledger.tmp" "$ledger"
  if AGENT_LEDGER_KEY_FILE="$key" python3 "$ROOT/scripts/ledger.py" verify --ledger "$ledger" >/dev/null 2>&1; then
    fail "edited ledger row still verified"
    return 1
  fi
}

test_ledger_verify_detects_handwritten_row() {
  command -v python3 >/dev/null 2>&1 || { printf '  skip: python3 not found\n'; return 0; }
  local d ledger key
  d=$(mktemp -d "$TMP_ROOT/ev.XXXXXX")
  ledger="$d/.agent/evidence.md"
  key="$d/ledger.key"
  AGENT_PROJECT_DIR="$d" AGENT_LEDGER_KEY_FILE="$key" \
    "$ROOT/scripts/evidence.sh" one -- true >/dev/null || return 1
  printf '| 2 | fake | `true` | 0 | invented | 2030-01-01T00:00:00Z |\n' >>"$ledger"
  if AGENT_LEDGER_KEY_FILE="$key" python3 "$ROOT/scripts/ledger.py" verify --ledger "$ledger" >/dev/null 2>&1; then
    fail "hand-written row was accepted"
    return 1
  fi
  # Removing the row but keeping the chain must also fail.
}

test_legacy_ledger_adopted_by_stamp_and_verify() {
  command -v python3 >/dev/null 2>&1 || { printf '  skip: python3 not found\n'; return 0; }
  local d ledger key
  d=$(mktemp -d "$TMP_ROOT/legacy.XXXXXX")
  mkdir -p "$d/.agent"
  ledger="$d/.agent/evidence.md"
  key="$d/ledger.key"
  cat >"$ledger" <<'LEDGER'
# Evidence ledger

| # | label | command | exit | output (200 chars) | time |
|---|-------|---------|------|--------------------|------|
| 1 | old check | `pytest` | 0 | ok | 2026-12-10T00:00:00Z |
LEDGER
  AGENT_PROJECT_DIR="$d" AGENT_LEDGER_KEY_FILE="$key" \
    "$ROOT/scripts/evidence.sh" new -- true >/dev/null || return 1
  [ "$(wc -l <"$ledger.chain" | tr -d ' ')" = "2" ] || { fail "legacy rows were not adopted into the chain"; return 1; }
  AGENT_LEDGER_KEY_FILE="$key" python3 "$ROOT/scripts/ledger.py" verify --ledger "$ledger" >/dev/null 2>&1 \
    || { fail "adopted legacy chain did not verify"; return 1; }
}

test_ledger_adopt_command() {
  command -v python3 >/dev/null 2>&1 || { printf '  skip: python3 not found\n'; return 0; }
  local d ledger key
  d=$(mktemp -d "$TMP_ROOT/adopt.XXXXXX")
  mkdir -p "$d/.agent"
  ledger="$d/.agent/evidence.md"
  key="$d/ledger.key"
  cat >"$ledger" <<'LEDGER'
# Evidence ledger
| # | label | command | exit | output (200 chars) | time |
|---|-------|---------|------|--------------------|------|
| 1 | a | `true` | 0 | ok | 2026-12-10T00:00:00Z |
| 2 | b | `true` | 0 | ok | 2026-12-10T00:00:01Z |
LEDGER
  if AGENT_LEDGER_KEY_FILE="$key" python3 "$ROOT/scripts/ledger.py" verify --ledger "$ledger" >/dev/null 2>&1; then
    fail "unchained legacy ledger verified before adoption"; return 1
  fi
  AGENT_LEDGER_KEY_FILE="$key" python3 "$ROOT/scripts/ledger.py" adopt --ledger "$ledger" >/dev/null 2>&1 \
    || { fail "adopt command failed"; return 1; }
  AGENT_LEDGER_KEY_FILE="$key" python3 "$ROOT/scripts/ledger.py" verify --ledger "$ledger" >/dev/null 2>&1 \
    || { fail "adopted chain did not verify"; return 1; }
  [ "$(wc -l <"$ledger.chain" | tr -d ' ')" = "2" ] || { fail "adopt should chain all rows"; return 1; }
  sed 's/| ok |/| edited |/' "$ledger" >"$ledger.tmp" && mv "$ledger.tmp" "$ledger"
  if AGENT_LEDGER_KEY_FILE="$key" python3 "$ROOT/scripts/ledger.py" verify --ledger "$ledger" >/dev/null 2>&1; then
    fail "editing an adopted row still verified"; return 1
  fi
}

test_stop_hook_ignores_mentions_and_code_examples() {
  command -v python3 >/dev/null 2>&1 || { printf '  skip: python3 not found\n'; return 0; }
  local d transcript hook key
  d=$(mktemp -d "$TMP_ROOT/mention.XXXXXX")
  transcript="$d/transcript.jsonl"
  hook="$ROOT/claude/hooks/require-evidence.sh"
  key="$d/ledger.key"
  mkdir -p "$d/.agent"
  # A legacy ledger with no chain must not cause false blocks on mentions.
  printf '| 1 | old | `true` | 0 | ok | now |\n' >"$d/.agent/evidence.md"
  printf '%s\n' '{"role":"user","content":"the doc says VERIFIED: examples need a row"}' >"$transcript"
  ( cd "$d" && AGENT_LEDGER_KEY_FILE="$key" printf '{"transcript_path":"%s"}\n' "$transcript" | AGENT_LEDGER_KEY_FILE="$key" "$hook" >/dev/null 2>&1 )
  assert_eq "$?" "0" || { fail "hook blocked a user mention of VERIFIED"; return 1; }

  printf '%s\n' '{"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"Example:\n```\nVERIFIED: example only (row 1)\n```\nDone."}]}}' >"$transcript"
  ( cd "$d" && printf '{"transcript_path":"%s"}\n' "$transcript" | AGENT_LEDGER_KEY_FILE="$key" "$hook" >/dev/null 2>&1 )
  assert_eq "$?" "0" || { fail "hook blocked a fenced code example"; return 1; }

  # UNVERIFIED must not be read as a VERIFIED claim.
  printf '%s\n' '{"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"Tests pass (row 1).\n**UNVERIFIED:** real Telegram delivery was not tested."}]}}' >"$transcript"
  ( cd "$d" && printf '{"transcript_path":"%s"}\n' "$transcript" | AGENT_LEDGER_KEY_FILE="$key" "$hook" >/dev/null 2>&1 )
  assert_eq "$?" "0" || { fail "hook blocked an UNVERIFIED line"; return 1; }

  # A real assistant claim on a legacy ledger blocks with adopt guidance.
  printf '%s\n' '{"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"VERIFIED: old check passes (row 1)"}]}}' >"$transcript"
  out=$( cd "$d" && printf '{"transcript_path":"%s"}\n' "$transcript" | AGENT_LEDGER_KEY_FILE="$key" "$hook" 2>&1 )
  assert_eq "$?" "2" || { fail "hook allowed a VERIFIED claim on an unchained legacy ledger"; return 1; }
  assert_contains "adopt" "$out" || return 1
  AGENT_LEDGER_KEY_FILE="$key" python3 "$ROOT/scripts/ledger.py" adopt --ledger "$d/.agent/evidence.md" >/dev/null 2>&1 || return 1
  ( cd "$d" && printf '{"transcript_path":"%s"}\n' "$transcript" | AGENT_LEDGER_KEY_FILE="$key" "$hook" >/dev/null 2>&1 )
  assert_eq "$?" "0" || { fail "hook still blocked after adopt"; return 1; }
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
  assert_file "$d/AGENTS.md" || return 1
  assert_contains "KIT ROOT: .agent-team/kit" "$(cat "$d/AGENTS.md")" || return 1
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
  assert_contains "@$h/.agent-team/kit/AGENTS.md" "$(cat "$h/.claude/CLAUDE.md")" || return 1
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

# --- review findings -------------------------------------------------------

test_evidence_pipe_escaped_once() {
  local d ledger
  d=$(mktemp -d "$TMP_ROOT/ev.XXXXXX")
  AGENT_PROJECT_DIR="$d" "$ROOT/scripts/evidence.sh" pipe -- \
    bash -c 'echo a | cat' >/dev/null
  ledger="$d/.agent/evidence.md"
  assert_contains '\|' "$(cat "$ledger")" || return 1
  if grep -q '\\\\|' "$ledger"; then
    fail "command pipe was double-escaped"
    return 1
  fi
}

test_update_falls_back_when_source_moved() {
  local d status
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  grep -v '^SOURCE=' "$d/.agent-team/install.conf" >"$d/state.tmp"
  printf 'SOURCE=/nonexistent/agent-team-process\n' >>"$d/state.tmp"
  mv "$d/state.tmp" "$d/.agent-team/install.conf"
  AGENT_TEAM_NO_PULL=1 "$ROOT/scripts/update.sh" --project "$d" >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  [ -L "$d/.claude/skills/triage" ] || { fail "update did not restore the link"; return 1; }
  assert_contains "SOURCE=$ROOT" "$(cat "$d/.agent-team/install.conf")"
}

test_update_finds_state_from_subdir() {
  local d status
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  mkdir -p "$d/src/deep"
  ( cd "$d/src/deep" && AGENT_TEAM_NO_PULL=1 "$ROOT/scripts/update.sh" ) >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  [ -L "$d/.claude/skills/triage" ] || { fail "update from subdir did not use project state"; return 1; }
}

test_update_from_subdir_keeps_global_mode() {
  local h status
  h=$(mktemp -d "$TMP_ROOT/home.XXXXXX")
  HOME="$h" "$ROOT/scripts/install.sh" --global --agent claude >/dev/null 2>&1
  mkdir -p "$h/work/deep"
  ( cd "$h/work/deep" && HOME="$h" AGENT_TEAM_NO_PULL=1 "$ROOT/scripts/update.sh" ) >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  assert_not_exists "$h/AGENTS.md" || { fail "update from a subdir wrote a project AGENTS.md into HOME"; return 1; }
  assert_not_exists "$h/CLAUDE.md" || { fail "update from a subdir wrote a project CLAUDE.md into HOME"; return 1; }
  assert_contains "MODE=global" "$(cat "$h/.agent-team/install.conf")"
}

test_uninstall_preserves_user_settings_and_hook() {
  local d
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  mkdir -p "$d/.claude"
  printf '{ "permissions": { "allow": [] } }\n' >"$d/.claude/settings.json"
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  "$ROOT/scripts/uninstall.sh" --project "$d" >/dev/null 2>&1
  assert_file "$d/.claude/settings.json" || return 1
  [ -e "$d/.claude/hooks/guard-bash.sh" ] || { fail "hook removed while settings still reference it"; return 1; }
}

test_guard_parser_is_not_greedy() {
  local out status
  out=$(printf '%s' '{"tool_input":{"command":"echo hi","description":"mentions rm -rf /"}}' | "$ROOT/claude/hooks/guard-bash.sh" 2>&1)
  status=$?
  assert_eq "$status" "0" || { fail "benign command blocked: $out"; return 1; }

  printf '%s' '{"tool_input":{"command":"rm -fr /"}}' | "$ROOT/claude/hooks/guard-bash.sh" >/dev/null 2>&1
  assert_eq "$?" "2" || { fail "rm -fr / was not blocked"; return 1; }

  printf '%s' '{"tool_input":{"command":"rm -rf \"$HOME\""}}' | "$ROOT/claude/hooks/guard-bash.sh" >/dev/null 2>&1
  assert_eq "$?" "2"
}

test_install_kit_surface() {
  local d status
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  "$ROOT/scripts/install.sh" --project "$d" --agent all >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  [ -e "$d/.agent-team/kit/process/triage.md" ] || { fail "kit has no process docs"; return 1; }
  [ -e "$d/.agent-team/kit/registry.md" ] || { fail "kit has no registry"; return 1; }
  [ -x "$d/.agent-team/kit/scripts/evidence.sh" ] || { fail "kit has no evidence script"; return 1; }
  [ -e "$d/.agent-team/kit/skills/triage/SKILL.md" ] || { fail "kit has no skills"; return 1; }
  assert_contains "KIT ROOT: .agent-team/kit" "$(cat "$d/AGENTS.md")"
}

test_install_existing_agents_import() {
  local d
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  printf '# Project rules\nUse tabs, never spaces.\n' >"$d/AGENTS.md"
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  assert_contains "Use tabs" "$(cat "$d/AGENTS.md")" || return 1
  assert_contains "KIT ROOT: .agent-team/kit" "$(cat "$d/AGENTS.md")" || return 1
  assert_contains "@AGENTS.md" "$(cat "$d/CLAUDE.md")" || return 1
  if grep -q "@$ROOT/AGENTS.md" "$d/CLAUDE.md"; then
    fail "CLAUDE.md skipped the project AGENTS.md"
    return 1
  fi
}

test_install_unterminated_block_is_safe() {
  local d
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  printf '# mine\n<!-- agent-team:begin -->\nold block\nkeep-after-marker\n' >"$d/CLAUDE.md"
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  assert_contains "keep-after-marker" "$(cat "$d/CLAUDE.md")"
}

test_install_force_replaces_conflict() {
  local d
  d=$(mktemp -d "$TMP_ROOT/in.XXXXXX")
  mkdir -p "$d/.claude/skills/triage"
  printf 'user content\n' >"$d/.claude/skills/triage/keep.txt"
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  [ -f "$d/.claude/skills/triage/keep.txt" ] || { fail "default install replaced a user directory"; return 1; }
  "$ROOT/scripts/install.sh" --project "$d" --agent claude --force >/dev/null 2>&1
  [ -L "$d/.claude/skills/triage" ] || { fail "--force did not replace the conflict"; return 1; }
}

test_install_path_with_spaces() {
  local d status
  d="$TMP_ROOT/proj one"
  mkdir -p "$d"
  "$ROOT/scripts/install.sh" --project "$d" --agent claude >/dev/null 2>&1
  status=$?
  assert_eq "$status" "0" || return 1
  python3 - "$d" <<'PY' || return 1
import json, os, sys, shlex
d = sys.argv[1]
s = json.load(open(os.path.join(d, ".claude/settings.json")))
cmd = s["hooks"]["PreToolUse"][0]["hooks"][0]["command"]
parts = shlex.split(cmd)
if len(parts) != 1 or not os.path.exists(parts[0]):
    raise SystemExit("hook command is not a single existing path: %r -> %r" % (cmd, parts))
PY
}

test_stop_hook_requires_ledger() {
  command -v python3 >/dev/null 2>&1 || { printf '  skip: python3 not found\n'; return 0; }
  local d transcript hook status key
  d=$(mktemp -d "$TMP_ROOT/stop.XXXXXX")
  transcript="$d/transcript.jsonl"
  hook="$ROOT/claude/hooks/require-evidence.sh"
  key="$d/ledger.key"
  printf '%s\n' '{"role":"assistant","content":"VERIFIED: tests pass"}' >"$transcript"
  ( cd "$d" && printf '{"transcript_path":"%s"}\n' "$transcript" | "$hook" >/dev/null 2>&1 )
  status=$?
  assert_eq "$status" "2" || { fail "stop hook allowed a claim without a ledger"; return 1; }

  ( cd "$d" && AGENT_PROJECT_DIR="$d" AGENT_LEDGER_KEY_FILE="$key" \
      "$ROOT/scripts/evidence.sh" tests -- true >/dev/null 2>&1 )
  # A ledger exists, but the claim does not cite a row.
  ( cd "$d" && printf '{"transcript_path":"%s"}\n' "$transcript" | AGENT_LEDGER_KEY_FILE="$key" "$hook" >/dev/null 2>&1 )
  status=$?
  assert_eq "$status" "2" || { fail "stop hook allowed VERIFIED without a row reference"; return 1; }

  # A cited row passes when the chain is valid.
  printf '%s\n' '{"role":"assistant","content":"VERIFIED: tests pass (row 1)"}' >"$transcript"
  ( cd "$d" && printf '{"transcript_path":"%s"}\n' "$transcript" | AGENT_LEDGER_KEY_FILE="$key" "$hook" >/dev/null 2>&1 )
  status=$?
  assert_eq "$status" "0" || { fail "stop hook blocked a valid cited row"; return 1; }

  # A missing row is blocked.
  printf '%s\n' '{"role":"assistant","content":"VERIFIED: tests pass (row 9)"}' >"$transcript"
  ( cd "$d" && printf '{"transcript_path":"%s"}\n' "$transcript" | AGENT_LEDGER_KEY_FILE="$key" "$hook" >/dev/null 2>&1 )
  status=$?
  assert_eq "$status" "2" || { fail "stop hook allowed a nonexistent row reference"; return 1; }

  # A tampered ledger blocks even a valid-looking reference.
  printf '%s\n' '{"role":"assistant","content":"VERIFIED: tests pass (row 1)"}' >"$transcript"
  ( cd "$d" && AGENT_PROJECT_DIR="$d" AGENT_LEDGER_KEY_FILE="$key" \
      "$ROOT/scripts/evidence.sh" other -- true >/dev/null 2>&1 )
  sed 's/(no output)/invented/' "$d/.agent/evidence.md" >"$d/.agent/evidence.tmp" && mv "$d/.agent/evidence.tmp" "$d/.agent/evidence.md"
  ( cd "$d" && printf '{"transcript_path":"%s"}\n' "$transcript" | AGENT_LEDGER_KEY_FILE="$key" "$hook" >/dev/null 2>&1 )
  status=$?
  assert_eq "$status" "2" || { fail "stop hook allowed VERIFIED on a tampered ledger"; return 1; }

  printf '%s\n' '{"role":"assistant","content":"Reading the files now."}' >"$transcript"
  ( cd "$d" && printf '{"transcript_path":"%s"}\n' "$transcript" | AGENT_LEDGER_KEY_FILE="$key" "$hook" >/dev/null 2>&1 )
  assert_eq "$?" "0"
}

# --- optimize.py -----------------------------------------------------------

test_optimize_applies_claude_tuning_idempotently() {
  command -v python3 >/dev/null 2>&1 || { printf '  skip: python3 not found\n'; return 0; }
  local d out
  d=$(mktemp -d "$TMP_ROOT/opt.XXXXXX")
  mkdir -p "$d/.claude"
  cat >"$d/.claude/settings.json" <<'JSON'
{
  "env": {
    "ANTHROPIC_BASE_URL": "https://example.test/anthropic",
    "ANTHROPIC_MODEL": "opencode-go/deepseek-v4.1-flash",
    "CLAUDE_AUTOCOMPACT_PCT_OVERRIDE": "18.5",
    "CLAUDE_CODE_DISABLE_1M_CONTEXT": "1",
    "CLAUDE_CODE_EFFORT_LEVEL": "high"
  },
  "autoCompactWindow": 1000000
}
JSON
  out=$(python3 "$ROOT/scripts/optimize.py" --home "$d" --no-proxy --no-orca 2>&1)
  assert_eq "$?" "0" || { printf '    %s\n' "$out"; return 1; }
  python3 - "$d/.claude/settings.json" <<'PY' || return 1
import json,sys
d=json.load(open(sys.argv[1])); e=d["env"]
assert d["effortLevel"]=="high", d.get("effortLevel")
assert d["autoCompactWindow"]==200000, d.get("autoCompactWindow")
assert e["BASH_MAX_OUTPUT_LENGTH"]=="12000"
assert e["MAX_MCP_OUTPUT_TOKENS"]=="8000"
assert e["ENABLE_TOOL_SEARCH"]=="true"
assert e["CLAUDE_CODE_DISABLE_TERMINAL_TITLE"]=="1"
assert e["CLAUDE_CODE_DISABLE_AGENT_PROGRESS_SUMMARIES"]=="1"
assert e["CLAUDE_CODE_SUBAGENT_MODEL"]=="opencode-go/deepseek-v4.1-flash"
for k in ("CLAUDE_AUTOCOMPACT_PCT_OVERRIDE","CLAUDE_CODE_DISABLE_1M_CONTEXT","CLAUDE_CODE_EFFORT_LEVEL"):
    assert k not in e, k
PY
  assert_contains "token-discipline:begin" "$(cat "$d/.claude/CLAUDE.md")" || return 1
  assert_contains "Batch 3–8 independent tool calls" "$(cat "$d/.claude/CLAUDE.md")" || return 1
  assert_contains "request-efficiency" "$(cat "$d/.claude/CLAUDE.md")" || return 1
  assert_file "$d/.claude/settings.json.bak-atp-"* 2>/dev/null || ls "$d/.claude"/settings.json.bak-atp-* >/dev/null 2>&1 || { fail "missing settings backup"; return 1; }
  [ -e "$d/.claude/skills/effort-policy/SKILL.md" ] || { fail "effort-policy skill not installed"; return 1; }
  [ -e "$d/.claude/skills/orca-foreman/SKILL.md" ] || { fail "orca-foreman skill not installed"; return 1; }
  [ -e "$d/.claude/skills/scope-guard/SKILL.md" ] || { fail "scope-guard skill not installed"; return 1; }
  [ -e "$d/.claude/skills/request-efficiency/SKILL.md" ] || { fail "request-efficiency skill not installed"; return 1; }
  [ -e "$d/.claude/skills/bot-continuity/SKILL.md" ] || { fail "bot-continuity skill not installed"; return 1; }
  [ -e "$d/.claude/skills/ui-visual-quality/SKILL.md" ] || { fail "ui-visual-quality skill not installed"; return 1; }
  # second run must not change settings and must stay exit 0
  local before after
  before=$(cat "$d/.claude/settings.json")
  out=$(python3 "$ROOT/scripts/optimize.py" --home "$d" --no-proxy --no-orca 2>&1)
  assert_eq "$?" "0" || return 1
  after=$(cat "$d/.claude/settings.json")
  assert_eq "$before" "$after" || { fail "optimizer changed settings on second run"; return 1; }
  assert_contains "already optimized" "$out" || return 1

  # dry-run in a second fresh home writes nothing
  local d2
  d2=$(mktemp -d "$TMP_ROOT/optdry.XXXXXX")
  mkdir -p "$d2/.claude"
  cp "$ROOT/claude/settings.template.json" "$d2/.claude/settings.json"
  local before2
  before2=$(cat "$d2/.claude/settings.json")
  out=$(python3 "$ROOT/scripts/optimize.py" --home "$d2" --no-proxy --no-orca --dry-run 2>&1)
  assert_eq "$?" "0" || return 1
  assert_contains "dry-run" "$out" || return 1
  assert_eq "$before2" "$(cat "$d2/.claude/settings.json")" || { fail "dry-run modified settings"; return 1; }
}

test_optimize_orca_foreman_policy_idempotent() {
  command -v python3 >/dev/null 2>&1 || { printf '  skip: python3 not found\n'; return 0; }
  local d bot fake log before after
  d=$(mktemp -d "$TMP_ROOT/orcaopt.XXXXXX")
  bot="$d/.orca/bots/demo"
  mkdir -p "$bot/skills" "$d/bin"
  printf '{"name":"Demo","agent":"claude"}\n' >"$bot/bot.json"
  cat >"$bot/SOUL.md" <<'SOULFILE'
# Demo bot
Owner custom line stays.

<!-- atp-effort-policy:begin -->
OLD POLICY
<!-- atp-effort-policy:end -->
Footer custom line stays.
SOULFILE
  log="$d/orca-cli.log"
  fake="$d/bin/orca-ide"
  cat >"$fake" <<'FAKECLI'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$FAKE_ORCA_LOG"
printf '{"ok":true}\n'
FAKECLI
  chmod +x "$fake"
  out=$(FAKE_ORCA_LOG="$log" ORCA_CLI_COMMAND="$fake" python3 "$ROOT/scripts/optimize.py" --home "$d" --no-proxy --no-claude 2>&1)
  assert_eq "$?" "0" || { printf '    %s\n' "$out"; return 1; }
  assert_contains "Owner custom line stays." "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "Footer custom line stays." "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "## Checklist" "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "Never set max yourself" "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "orca orchestration send" "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "never block on background work" "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "Intent and scope guard" "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "Sensitive changes" "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "dev/test result never defines production rules" "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "Request efficiency and quality" "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "batch 3–8 independent tool calls" "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "Persistent long chat" "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "Exact approval scope" "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "UI, visual and Telegram/channel quality gate" "$(cat "$bot/SOUL.md")" || return 1
  assert_contains "--effort high" "$(cat "$bot/SOUL.md")" || return 1
  if grep -q 'OLD POLICY' "$bot/SOUL.md"; then fail "old managed block was not replaced"; return 1; fi
  [ -e "$bot/skills/effort-policy/SKILL.md" ] || { fail "bot effort-policy skill not installed"; return 1; }
  [ -e "$bot/skills/orca-foreman/SKILL.md" ] || { fail "bot orca-foreman skill not installed"; return 1; }
  [ -e "$bot/skills/scope-guard/SKILL.md" ] || { fail "bot scope-guard skill not installed"; return 1; }
  [ -e "$bot/skills/request-efficiency/SKILL.md" ] || { fail "bot request-efficiency skill not installed"; return 1; }
  [ -e "$bot/skills/bot-continuity/SKILL.md" ] || { fail "bot bot-continuity skill not installed"; return 1; }
  [ -e "$bot/skills/ui-visual-quality/SKILL.md" ] || { fail "bot ui-visual-quality skill not installed"; return 1; }
  assert_contains '"Skill"' "$(cat "$bot/.claude/settings.json")" || { fail "bot main chat Skill tool not denied"; return 1; }
  assert_contains "bot set --bot Demo --effort high --json" "$(cat "$log")" || return 1
  [ ! -e "$d/.config/systemd/user/atp-optimize.timer" ] || { fail "timer must not be installed for a staging home"; return 1; }

  before=$(cat "$bot/SOUL.md")
  out=$(FAKE_ORCA_LOG="$log" ORCA_CLI_COMMAND="$fake" python3 "$ROOT/scripts/optimize.py" --home "$d" --no-proxy --no-claude 2>&1)
  assert_eq "$?" "0" || { printf '    %s\n' "$out"; return 1; }
  after=$(cat "$bot/SOUL.md")
  assert_eq "$before" "$after" || { fail "optimizer changed SOUL.md on second run"; return 1; }
  assert_contains "policy already current" "$out" || return 1
}

test_proxy_retries_transient_dns_failure() {
  command -v python3 >/dev/null 2>&1 || { printf '  skip: python3 not found\n'; return 0; }
  python3 - "$ROOT" <<'PY' || return 1
import http.server, importlib.util, json, os, socket, sys, threading, urllib.request

root = sys.argv[1]
class Up(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        self.rfile.read(int(self.headers.get('content-length') or 0))
        body = json.dumps({"ok": True}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def log_message(self, *a):
        pass

up = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Up)
threading.Thread(target=up.serve_forever, daemon=True).start()
os.environ.update({
    "PERMAFROST_HOST": "127.0.0.1",
    "PERMAFROST_UPSTREAM": "http://127.0.0.1:%d" % up.server_address[1],
    "PERMAFROST_MODE": "aggressive",
    "PERMAFROST_FREEZE_ENV": "0",
    "PERMAFROST_COALESCE": "0",
})
path = os.path.join(root, "claude", "permafrost", "proxy", "permafrost_proxy.py")
sys.path.insert(0, os.path.dirname(path))
spec = importlib.util.spec_from_file_location("pp", path)
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)

calls = {"n": 0}
real = mod._upstream_conn
class Bad:
    def request(self, *a, **k):
        raise socket.gaierror(-3, "Temporary failure in name resolution")
    def close(self):
        pass
def flaky(fresh=False):
    calls["n"] += 1
    return (Bad(), False) if calls["n"] <= 2 else real(fresh=fresh)
mod._upstream_conn = flaky

srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), mod.Handler)
threading.Thread(target=srv.serve_forever, daemon=True).start()
req = urllib.request.Request(
    "http://127.0.0.1:%d/v1/messages" % srv.server_address[1],
    data=b'{"x":1}', headers={"Content-Type": "application/json"})
with urllib.request.urlopen(req, timeout=10) as r:
    body = r.read().decode()
assert r.status == 200 and json.loads(body) == {"ok": True}, (r.status, body)
assert calls["n"] == 3, "expected 2 DNS retries then success, got %d attempts" % calls["n"]
PY
}

# --- run -------------------------------------------------------------------

run_test "evidence: success row" test_evidence_success_row
run_test "evidence: failure keeps exit code" test_evidence_failure_keeps_exit_code
run_test "evidence: truncates excerpt" test_evidence_truncates_excerpt
run_test "evidence: path override" test_evidence_path_override
run_test "evidence: missing project dir" test_evidence_missing_project_dir
run_test "evidence: hash chain and tamper detection" test_evidence_hash_chain_valid_and_tamper_detected
run_test "evidence: handwritten row rejected" test_ledger_verify_detects_handwritten_row
run_test "evidence: legacy ledger adopted by stamp" test_legacy_ledger_adopted_by_stamp_and_verify
run_test "evidence: adopt command" test_ledger_adopt_command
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
run_test "review: evidence pipe escaped once" test_evidence_pipe_escaped_once
run_test "review: update falls back when source moved" test_update_falls_back_when_source_moved
run_test "review: update finds state from subdir" test_update_finds_state_from_subdir
run_test "review: update from subdir keeps global mode" test_update_from_subdir_keeps_global_mode
run_test "review: uninstall keeps user settings hook" test_uninstall_preserves_user_settings_and_hook
run_test "review: guard parser is not greedy" test_guard_parser_is_not_greedy
run_test "review: install kit surface" test_install_kit_surface
run_test "review: existing AGENTS import" test_install_existing_agents_import
run_test "review: unterminated block safe" test_install_unterminated_block_is_safe
run_test "review: force replaces conflict" test_install_force_replaces_conflict
run_test "review: path with spaces" test_install_path_with_spaces
run_test "review: stop hook requires ledger" test_stop_hook_requires_ledger
run_test "review: stop hook ignores mentions and code examples" test_stop_hook_ignores_mentions_and_code_examples
run_test "optimize: claude tuning idempotent" test_optimize_applies_claude_tuning_idempotently
run_test "optimize: orca foreman policy idempotent" test_optimize_orca_foreman_policy_idempotent
run_test "proxy: retries transient DNS failures" test_proxy_retries_transient_dns_failure

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
