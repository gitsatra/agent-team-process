#!/usr/bin/env bash
# Structural checks: required files, Markdown links, skill names, size budget.
set -u

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
cd "$ROOT" || exit 2

ERRORS=0
err() {
  printf '  FAIL: %s\n' "$*"
  ERRORS=$((ERRORS + 1))
}

required="
VERSION
README.md
AGENTS.md
CLAUDE.md
registry.md
process/triage.md
process/routing.md
process/verification.md
process/quality-gates.md
process/missions.md
process/memory.md
process/metrics.md
agents/router.md
agents/reviewer.md
agents/researcher.md
agents/implementer.md
skills/triage/SKILL.md
skills/evidence-verification/SKILL.md
skills/effort-policy/SKILL.md
skills/orca-foreman/SKILL.md
skills/scope-guard/SKILL.md
skills/request-efficiency/SKILL.md
skills/code-review/SKILL.md
skills/skill-vetting/SKILL.md
claude/settings.template.json
claude/hooks/guard-bash.sh
claude/hooks/require-evidence.sh
templates/mission/spec.md
templates/mission/verification.md
templates/mission/plan.md
templates/orca/plan.md
docs/claude-code.md
docs/orca.md
docs/provenance.md
docs/trust.md
scripts/evidence.sh
scripts/ledger.py
scripts/verify.sh
scripts/install.sh
scripts/update.sh
scripts/uninstall.sh
"

for f in $required; do
  [ -e "$f" ] || err "missing required file: $f"
done

# AGENTS.md is the always-loaded context: keep it short.
lines=$(wc -l <AGENTS.md 2>/dev/null || printf '9999')
[ "$lines" -le 200 ] || err "AGENTS.md is $lines lines (limit 200)"

# Every skill directory name matches its frontmatter name.
while IFS= read -r f; do
  dir=$(basename "$(dirname "$f")")
  [ "$dir" = _template ] && continue
  name=$(sed -n 's/^name:[[:space:]]*//p' "$f" | head -n 1)
  [ "$name" = "$dir" ] || err "skill name mismatch: $f says [$name], dir [$dir]"
  grep -q '^description:' "$f" || err "skill has no description: $f"
done < <(find skills -name SKILL.md -print)

# Claude subagents need name + description frontmatter.
while IFS= read -r f; do
  grep -q '^name:' "$f" || err "agent has no name: $f"
  grep -q '^description:' "$f" || err "agent has no description: $f"
done < <(find claude/agents -name '*.md' -print)

# Registry references resolve.
while IFS= read -r p; do
  [ -f "$p" ] || err "registry points at missing worker: $p"
done < <(sed -n 's/.*`\(agents\/[a-z0-9-]*\.md\)`.*/\1/p' registry.md | sort -u)

while IFS= read -r p; do
  [ -d "$p" ] || err "registry points at missing skill: $p"
done < <(sed -n 's/.*`\(skills\/[a-z0-9\/-]*\)`.*/\1/p' registry.md | sort -u)

# Relative Markdown links resolve.
while IFS= read -r file; do
  while IFS= read -r link; do
    case "$link" in
      http://*|https://*|mailto:*|'#'*) continue ;;
    esac
    target=${link%%#*}
    [ -z "$target" ] && continue
    case "$target" in
      /*) candidate=$ROOT$target ;;
      *) candidate=$(dirname "$file")/$target ;;
    esac
    [ -e "$candidate" ] || err "broken link in $file: $link"
  done < <(grep -oE '\]\([^)]+\)' "$file" | sed -e 's/^](//' -e 's/)$//')
done < <(find . -path ./.git -prune -o -path ./.superpowers -prune -o -name '*.md' -print)

# No machine-specific absolute paths in shipped docs.
if grep -rn '/home/erin' --include='*.md' . 2>/dev/null | grep -v '^./.superpowers' >/dev/null; then
  err "absolute /home/erin path found in docs"
fi

if [ "$ERRORS" -eq 0 ]; then
  printf 'structure: ok\n'
  exit 0
fi
printf 'structure: %d error(s)\n' "$ERRORS"
exit 1
