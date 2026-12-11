#!/usr/bin/env bash
# Remove the Agent Team Process links and managed blocks. Leaves user content,
# the evidence ledger, and memory untouched.
#
#   scripts/uninstall.sh [--global|--project DIR] [--dry-run]
set -u

SOURCE=$(cd "$(dirname "$0")/.." && pwd)
BEGIN='<!-- agent-team:begin -->'
END='<!-- agent-team:end -->'
MODE=project
PROJECT_DIR=$PWD
DRY_RUN=0

usage() {
  cat <<'USAGE'
usage: uninstall.sh [--global|--project DIR] [--dry-run]
USAGE
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --global) MODE=global; shift ;;
    --project)
      [ "$#" -ge 2 ] || { printf 'uninstall: --project needs a directory\n' >&2; exit 2; }
      MODE=project
      PROJECT_DIR=$2
      shift 2
      ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'uninstall: unknown option: %s\n' "$1" >&2; exit 2 ;;
  esac
done

if [ "$MODE" = project ]; then
  [ -d "$PROJECT_DIR" ] || { printf 'uninstall: project dir not found: %s\n' "$PROJECT_DIR" >&2; exit 2; }
  PROJECT_DIR=$(cd "$PROJECT_DIR" && pwd)
  TARGET=$PROJECT_DIR
  STATE="$PROJECT_DIR/.agent-team/install.conf"
else
  [ -n "${HOME:-}" ] || { printf 'uninstall: HOME is not set\n' >&2; exit 2; }
  TARGET=$HOME
  STATE="$HOME/.agent-team/install.conf"
fi

if [ -f "$STATE" ]; then
  saved=$(sed -n 's/^SOURCE=//p' "$STATE" | head -n 1)
  [ -n "$saved" ] && SOURCE=$saved
fi

STAMP=$(date +%Y%m%d-%H%M%S)
BACKUP_ROOT="$TARGET/.agent-team-backup/$STAMP"
say() { printf '%s\n' "$*"; }

backup_file() {
  local file=$1 dest rel
  [ -e "$file" ] || return 0
  if [ "$DRY_RUN" = 1 ]; then
    say "would back up: $file"
    return 0
  fi
  rel=${file#"$TARGET"/}
  dest="$BACKUP_ROOT/$rel"
  mkdir -p "$(dirname "$dest")"
  cp -a "$file" "$dest"
}

remove_link() {
  local file=$1 target
  [ -L "$file" ] || return 0
  target=$(readlink "$file")
  case "$target" in
    "$SOURCE"/*)
      say "remove: $file"
      [ "$DRY_RUN" = 1 ] || rm -f "$file"
      ;;
  esac
}

strip_block() {
  local file=$1 tmp
  [ -f "$file" ] || return 0
  grep -qF "$BEGIN" "$file" || return 0
  say "remove block: $file"
  [ "$DRY_RUN" = 1 ] && return 0
  backup_file "$file"
  tmp=$(mktemp)
  awk -v b="$BEGIN" -v e="$END" '
    $0 == b { inb = 1; next }
    $0 == e { inb = 0; next }
    !inb { print }
  ' "$file" >"$tmp"
  mv "$tmp" "$file"
}

for dir in "$TARGET"/.claude/skills/* "$TARGET"/.claude/agents/* \
           "$TARGET"/.claude/commands/* "$TARGET"/.agents/skills/*; do
  [ -e "$dir" ] || [ -L "$dir" ] || continue
  remove_link "$dir"
done
remove_link "$TARGET/.claude/hooks/guard-bash.sh"

for file in "$TARGET"/CLAUDE.md "$TARGET"/AGENTS.md "$TARGET"/GEMINI.md \
            "$TARGET"/.claude/CLAUDE.md "$TARGET"/.gemini/GEMINI.md \
            "$TARGET"/.codex/AGENTS.md; do
  if [ -L "$file" ]; then
    remove_link "$file"
  else
    strip_block "$file"
  fi
done

if [ -f "$TARGET/.claude/settings.agent-team.json" ]; then
  say "remove: $TARGET/.claude/settings.agent-team.json"
  [ "$DRY_RUN" = 1 ] || rm -f "$TARGET/.claude/settings.agent-team.json"
fi

if [ -f "$STATE" ]; then
  say "remove: $STATE"
  [ "$DRY_RUN" = 1 ] || rm -f "$STATE"
  [ "$DRY_RUN" = 1 ] || rmdir "$(dirname "$STATE")" 2>/dev/null || true
fi

say "uninstalled (backups: $BACKUP_ROOT)"
[ "$DRY_RUN" = 1 ] && say "dry run: nothing was removed"
exit 0
