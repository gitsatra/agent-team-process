#!/usr/bin/env bash
# Install the Agent Team Process into a project or the current user.
#
#   scripts/install.sh [--global|--project DIR]
#                      [--agent claude|codex|opencode|gemini|agents|all]
#                      [--dry-run] [--force]
#
# Idempotent. Never overwrites without a backup. Symlinks point at this repo,
# so `git pull` updates every installed copy.
set -u

SOURCE=$(cd "$(dirname "$0")/.." && pwd)
VERSION=$(cat "$SOURCE/VERSION" 2>/dev/null || printf 'unknown')
BEGIN='<!-- agent-team:begin -->'
END='<!-- agent-team:end -->'
MODE=project
PROJECT_DIR=$PWD
AGENTS=all
DRY_RUN=0
FORCE=0

usage() {
  cat <<'USAGE'
usage: install.sh [--global|--project DIR]
                  [--agent claude|codex|opencode|gemini|agents|all]
                  [--dry-run] [--force]

  --global        install into $HOME (Claude Code global, ~/.agents, ~/.codex)
  --project DIR   install into a project (default: current directory)
  --agent NAME    harness to wire (default: all)
  --dry-run       print actions, write nothing
  --force         replace conflicting entries (backup still created)
USAGE
}

die() {
  printf 'install: %s\n' "$*" >&2
  exit 2
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --global) MODE=global; shift ;;
    --project)
      [ "$#" -ge 2 ] || die "--project needs a directory"
      MODE=project
      PROJECT_DIR=$2
      shift 2
      ;;
    --agent)
      [ "$#" -ge 2 ] || die "--agent needs a value"
      AGENTS=$2
      shift 2
      ;;
    --dry-run) DRY_RUN=1; shift ;;
    --force) FORCE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
done

case "$AGENTS" in
  claude|codex|opencode|gemini|agents|all) ;;
  *) die "unknown agent: $AGENTS" ;;
esac

if [ "$MODE" = project ]; then
  [ -d "$PROJECT_DIR" ] || die "project dir not found: $PROJECT_DIR"
  PROJECT_DIR=$(cd "$PROJECT_DIR" && pwd)
  TARGET=$PROJECT_DIR
else
  [ -n "${HOME:-}" ] || die "HOME is not set"
  TARGET=$HOME
fi

STAMP=$(date +%Y%m%d-%H%M%S)
BACKUP_ROOT="$TARGET/.agent-team-backup/$STAMP"

say() { printf '%s\n' "$*"; }

backup_file() {
  local file=$1 dest rel
  { [ -e "$file" ] || [ -L "$file" ]; } || return 0
  if [ "$DRY_RUN" = 1 ]; then
    say "would back up: $file"
    return 0
  fi
  rel=${file#"$TARGET"/}
  dest="$BACKUP_ROOT/$rel"
  mkdir -p "$(dirname "$dest")"
  cp -a "$file" "$dest"
  say "backup: $dest"
}

link_item() {
  local src=$1 dst=$2
  if [ -L "$dst" ]; then
    if [ "$(readlink "$dst")" = "$src" ]; then
      return 0
    fi
    say "relink: $dst"
    backup_file "$dst"
    [ "$DRY_RUN" = 1 ] && return 0
    rm -f "$dst"
    ln -s "$src" "$dst"
  elif [ -e "$dst" ]; then
    say "replace with link: $dst"
    backup_file "$dst"
    [ "$DRY_RUN" = 1 ] && return 0
    rm -rf "$dst"
    ln -s "$src" "$dst"
  else
    say "link: $dst -> $src"
    [ "$DRY_RUN" = 1 ] && return 0
    mkdir -p "$(dirname "$dst")"
    ln -s "$src" "$dst"
  fi
}

block_content() {
  printf '%s\n%s\n%s\n' "$BEGIN" "$1" "$END"
}

# Add or replace the managed block in a file. Idempotent: an unchanged block
# is left untouched (and not backed up).
ensure_block() {
  local file=$1 content=$2 tmp blockfile
  if [ ! -e "$file" ]; then
    say "write: $file"
    [ "$DRY_RUN" = 1 ] && return 0
    mkdir -p "$(dirname "$file")"
    printf '%s\n' "$content" >"$file"
    return 0
  fi

  if grep -qF "$BEGIN" "$file"; then
    tmp=$(mktemp)
    blockfile=$(mktemp)
    printf '%s\n' "$content" >"$blockfile"
    awk -v b="$BEGIN" -v e="$END" -v bf="$blockfile" '
      $0 == b { while ((getline line < bf) > 0) print line; close(bf); inb = 1; next }
      $0 == e { inb = 0; next }
      !inb { print }
    ' "$file" >"$tmp"
    if cmp -s "$tmp" "$file"; then
      rm -f "$tmp" "$blockfile"
      return 0
    fi
    say "update block: $file"
    backup_file "$file"
    if [ "$DRY_RUN" = 0 ]; then
      mv "$tmp" "$file"
    fi
    rm -f "$tmp" "$blockfile"
  else
    say "add block: $file"
    backup_file "$file"
    [ "$DRY_RUN" = 1 ] && return 0
    { printf '\n'; printf '%s\n' "$content"; } >>"$file"
  fi
}

want() { [ "$AGENTS" = all ] || [ "$AGENTS" = "$1" ]; }

# Install every skill, including nested domain skills, by directory name.
install_skills() {
  local dest_root=$1 f name
  while IFS= read -r f; do
    name=$(basename "$(dirname "$f")")
    [ "$name" = _template ] && continue
    link_item "$(dirname "$f")" "$dest_root/$name"
  done < <(find "$SOURCE/skills" -name SKILL.md -print | sort)
}

# --- AGENTS.md entry point -------------------------------------------------

if [ "$MODE" = project ]; then
  if [ ! -e "$PROJECT_DIR/AGENTS.md" ] && [ ! -L "$PROJECT_DIR/AGENTS.md" ]; then
    link_item "$SOURCE/AGENTS.md" "$PROJECT_DIR/AGENTS.md"
  elif [ -L "$PROJECT_DIR/AGENTS.md" ] && \
       [ "$(readlink "$PROJECT_DIR/AGENTS.md")" = "$SOURCE/AGENTS.md" ]; then
    :
  else
    ensure_block "$PROJECT_DIR/AGENTS.md" "$(block_content "## Agent Team Process
This project follows the Agent Team Process. Read and follow the canonical
process before starting work:
@$SOURCE/AGENTS.md")"
  fi
fi

# --- Claude Code -----------------------------------------------------------

if want claude; then
  if [ "$MODE" = project ]; then
    CLAUDE_FILE="$PROJECT_DIR/CLAUDE.md"
    if [ -L "$PROJECT_DIR/AGENTS.md" ] && \
       [ "$(readlink "$PROJECT_DIR/AGENTS.md")" = "$SOURCE/AGENTS.md" ]; then
      CLAUDE_IMPORT='@AGENTS.md'
    else
      CLAUDE_IMPORT="@$SOURCE/AGENTS.md"
    fi
  else
    CLAUDE_FILE="$TARGET/.claude/CLAUDE.md"
    CLAUDE_IMPORT="@$SOURCE/AGENTS.md"
  fi
  ensure_block "$CLAUDE_FILE" "$(block_content "## Agent Team Process
$CLAUDE_IMPORT")"

  for f in "$SOURCE"/claude/agents/*.md; do
    [ -e "$f" ] || continue
    link_item "$f" "$TARGET/.claude/agents/$(basename "$f")"
  done
  for f in "$SOURCE"/claude/commands/*.md; do
    [ -e "$f" ] || continue
    link_item "$f" "$TARGET/.claude/commands/$(basename "$f")"
  done
  link_item "$SOURCE/claude/hooks/guard-bash.sh" "$TARGET/.claude/hooks/guard-bash.sh"
  if [ -f "$TARGET/.claude/hooks/guard-bash.sh" ]; then
    chmod +x "$TARGET/.claude/hooks/guard-bash.sh" 2>/dev/null || true
  fi

  install_skills "$TARGET/.claude/skills"

  json_escape() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
  hook_abs=$(json_escape "$TARGET/.claude/hooks/guard-bash.sh")
  settings_body=$(cat <<EOF
{
  "\$schema": "https://json.schemastore.org/claude-code-settings.json",
  "permissions": {
    "allow": ["Read", "Grep", "Glob"],
    "deny": []
  },
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          { "type": "command", "command": "$hook_abs" }
        ]
      }
    ]
  }
}
EOF
)
  if [ ! -e "$TARGET/.claude/settings.json" ]; then
    say "write: $TARGET/.claude/settings.json"
    if [ "$DRY_RUN" = 0 ]; then
      mkdir -p "$TARGET/.claude"
      printf '%s\n' "$settings_body" >"$TARGET/.claude/settings.json"
    fi
  else
    say "settings exists: $TARGET/.claude/settings.json (not touched)"
    say "merge hook from: $TARGET/.claude/settings.agent-team.json"
    if [ "$DRY_RUN" = 0 ]; then
      printf '%s\n' "$settings_body" >"$TARGET/.claude/settings.agent-team.json"
    fi
  fi
fi

# --- Portable skills (Codex, OpenCode, Gemini, generic) --------------------

if [ "$AGENTS" != claude ]; then
  install_skills "$TARGET/.agents/skills"
fi

# --- Gemini ----------------------------------------------------------------

if want gemini || [ "$AGENTS" = all ]; then
  if [ "$MODE" = project ]; then
    GEMINI_FILE="$PROJECT_DIR/GEMINI.md"
  else
    GEMINI_FILE="$TARGET/.gemini/GEMINI.md"
  fi
  ensure_block "$GEMINI_FILE" "$(block_content "@$SOURCE/AGENTS.md")"
fi

# --- Codex global ----------------------------------------------------------

if [ "$MODE" = global ] && { want codex || [ "$AGENTS" = all ]; }; then
  ensure_block "$TARGET/.codex/AGENTS.md" "$(block_content "@$SOURCE/AGENTS.md")"
fi

# --- State -----------------------------------------------------------------

if [ "$DRY_RUN" = 0 ]; then
  mkdir -p "$TARGET/.agent-team"
  cat >"$TARGET/.agent-team/install.conf" <<EOF
VERSION=$VERSION
MODE=$MODE
PROJECT=$PROJECT_DIR
AGENTS=$AGENTS
SOURCE=$SOURCE
EOF
fi

say "installed Agent Team Process $VERSION ($MODE, agent=$AGENTS)"
[ "$DRY_RUN" = 1 ] && say "dry run: nothing was written"
exit 0
