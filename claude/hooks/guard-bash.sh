#!/usr/bin/env bash
# PreToolUse guard for Bash. Blocks a short list of destructive commands.
# Hook input arrives as JSON on stdin. Exit 2 blocks the call and shows stderr.
# This is a guard, not a sandbox: it only catches known-dangerous patterns.
set -u

input=$(cat)
cmd=$(printf '%s' "$input" \
  | sed -nE 's/.*"command"[[:space:]]*:[[:space:]]*"((\\.|[^"\\])*)".*/\1/p' \
  | head -n 1)
cmd=$(printf '%s' "$cmd" | sed 's/\\"/"/g')

deny() {
  printf 'BLOCKED by agent-team guard: %s\n' "$1" >&2
  printf 'This command is destructive. Ask the owner to run it explicitly.\n' >&2
  exit 2
}

matches() {
  printf '%s' "$cmd" | grep -Eq "$1"
}

# Recursive delete of root, home, or wildcard. Covers -rf and -fr.
if matches 'rm[[:space:]]+-[a-zA-Z]*([rR][a-zA-Z]*[fF]|[fF][a-zA-Z]*[rR])[a-zA-Z]*[[:space:]]+(--no-preserve-root[[:space:]]+)?(/|\*|~|\$HOME|"\$HOME")([[:space:]]|$)'; then
  deny "recursive delete of root or home"
fi

if matches 'git[[:space:]]+push[[:space:]]+(-f|--force)'; then
  deny "force push"
fi

if matches 'git[[:space:]]+reset[[:space:]]+--hard'; then
  deny "hard reset"
fi

if matches 'git[[:space:]]+clean[[:space:]]+-[a-zA-Z]*[fF][a-zA-Z]*[dD]'; then
  deny "clean of untracked and ignored files"
fi

if matches '(mkfs\.|dd[[:space:]].*of=/dev/)'; then
  deny "device formatting or raw write"
fi

if matches '(DROP|TRUNCATE)[[:space:]]+TABLE'; then
  deny "destructive database statement"
fi

if matches 'chmod[[:space:]]+-R[[:space:]]+777[[:space:]]+/'; then
  deny "world-writable root"
fi

case "$cmd" in
  *":(){ :|:& };"*) deny "fork bomb" ;;
esac

exit 0
