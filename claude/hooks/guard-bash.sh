#!/usr/bin/env bash
# PreToolUse guard for Bash. Blocks a short list of destructive commands.
# Hook input arrives as JSON on stdin. Exit 2 blocks the call and shows stderr.
# This is a guard, not a sandbox: it only catches known-dangerous patterns.
set -u

input=$(cat)
cmd=$(printf '%s' "$input" \
  | sed -n 's/.*"command"[[:space:]]*:[[:space:]]*"\(.*\)".*/\1/p' \
  | head -n 1)

deny() {
  printf 'BLOCKED by agent-team guard: %s\n' "$1" >&2
  printf 'This command is destructive. Ask the owner to run it explicitly.\n' >&2
  exit 2
}

case "$cmd" in
  *"rm -rf /"*|*"rm -rf ~"*|*"rm -rf \$HOME"*) deny "recursive delete of home or root" ;;
  *"git push --force"*|*"git push -f"*) deny "force push" ;;
  *"git reset --hard"*) deny "hard reset" ;;
  *"git clean -fdx"*) deny "clean of untracked and ignored files" ;;
  *"mkfs."*|*"dd of=/dev/"*) deny "device formatting or raw write" ;;
  *"DROP TABLE"*|*"TRUNCATE TABLE"*) deny "destructive database statement" ;;
  *":(){ :|:& };"*) deny "fork bomb" ;;
esac

exit 0
