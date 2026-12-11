#!/usr/bin/env bash
# Update an installed copy: fast-forward the repo, then re-run the installer
# with the recorded mode and agent selection. Broken symlinks (for example
# after the repo moved) are repaired.
#
#   scripts/update.sh [--global|--project DIR] [--dry-run]
#
# Set AGENT_TEAM_NO_PULL=1 to skip the git pull (offline or tests).
set -u

SELF_SOURCE=$(cd "$(dirname "$0")/.." && pwd)
MODE=
PROJECT_DIR=
DRY_RUN=0

usage() {
  cat <<'USAGE'
usage: update.sh [--global|--project DIR] [--dry-run]
USAGE
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --global) MODE=global; shift ;;
    --project)
      [ "$#" -ge 2 ] || { printf 'update: --project needs a directory\n' >&2; exit 2; }
      MODE=project
      PROJECT_DIR=$2
      shift 2
      ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'update: unknown option: %s\n' "$1" >&2; exit 2 ;;
  esac
done

if [ -z "$MODE" ]; then
  probe=$PWD
  while :; do
    if [ -f "$probe/.agent-team/install.conf" ]; then
      # A global install keeps its state at $HOME/.agent-team/install.conf,
      # which is also the top of the project walk-up. Treat HOME as global,
      # otherwise the walk-up would "find" a project at HOME and reinstall
      # into the home directory.
      saved_mode=$(sed -n 's/^MODE=//p' "$probe/.agent-team/install.conf" | head -n 1)
      if [ "$saved_mode" = global ] ||
         { [ -z "$saved_mode" ] && [ -n "${HOME:-}" ] && [ "$probe" = "$HOME" ]; }; then
        MODE=global
      else
        MODE=project
        PROJECT_DIR=$probe
      fi
      break
    fi
    [ "$probe" = "/" ] && break
    probe=$(dirname "$probe")
  done
fi

if [ -z "$MODE" ] && [ -n "${HOME:-}" ] && [ -f "$HOME/.agent-team/install.conf" ]; then
  MODE=global
fi

if [ -z "$MODE" ]; then
  printf 'update: no installation found here; pass --global or --project DIR\n' >&2
  exit 2
fi

if [ "$MODE" = project ]; then
  [ -d "$PROJECT_DIR" ] || { printf 'update: project dir not found: %s\n' "$PROJECT_DIR" >&2; exit 2; }
  PROJECT_DIR=$(cd "$PROJECT_DIR" && pwd)
  STATE="$PROJECT_DIR/.agent-team/install.conf"
  TARGET=$PROJECT_DIR
else
  [ -n "${HOME:-}" ] || { printf 'update: HOME is not set\n' >&2; exit 2; }
  STATE="$HOME/.agent-team/install.conf"
  TARGET=$HOME
fi

[ -f "$STATE" ] || { printf 'update: state file not found: %s\n' "$STATE" >&2; exit 2; }

SOURCE=$(sed -n 's/^SOURCE=//p' "$STATE" | head -n 1)
AGENTS=$(sed -n 's/^AGENTS=//p' "$STATE" | head -n 1)
[ -n "$AGENTS" ] || AGENTS=all
if [ -z "$SOURCE" ] || [ ! -d "$SOURCE" ]; then
  printf 'update: recorded source is gone; using %s\n' "$SELF_SOURCE" >&2
  SOURCE=$SELF_SOURCE
fi
[ -d "$SOURCE" ] || { printf 'update: source not found: %s\n' "$SOURCE" >&2; exit 2; }
[ -x "$SOURCE/scripts/install.sh" ] || [ -f "$SOURCE/scripts/install.sh" ] || {
  printf 'update: installer not found in %s\n' "$SOURCE" >&2
  exit 2
}

if [ "${AGENT_TEAM_NO_PULL:-0}" != 1 ] && [ -d "$SOURCE/.git" ]; then
  printf 'pull: %s\n' "$SOURCE"
  if ! GIT_TERMINAL_PROMPT=0 git -C "$SOURCE" pull --ff-only; then
    printf 'update: pull failed; continuing with the local checkout\n' >&2
  fi
fi

if [ "$MODE" = project ]; then
  exec bash "$SOURCE/scripts/install.sh" --project "$PROJECT_DIR" --agent "$AGENTS" \
    $( [ "$DRY_RUN" = 1 ] && printf '%s' '--dry-run' )
fi
exec bash "$SOURCE/scripts/install.sh" --global --agent "$AGENTS" \
  $( [ "$DRY_RUN" = 1 ] && printf '%s' '--dry-run' )
