#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Copies forge's shared Claude Code files into each Forge repo cloned beside forge, or with --check,
# lists the copies that differ from the source (h3ckman/forge#128, h3ckman/forge#179):
#   tools/claude/check.sh                    -> scripts/check.sh (forge too)
#   tools/claude/rules/*.md                  -> .claude/rules/
#   tools/claude/skills/{start-child,child-handback,track-work}/ -> .claude/skills/
#   tools/claude/agents/*.md                 -> .claude/agents/
#   tools/claude/hooks/*.sh                  -> .claude/hooks/ (mode kept)
#   tools/claude/settings-hooks.json's hooks -> .claude/settings.json's "hooks" (forge too, not
#                                               OrcaCore), where it has one or with --hooks
# forge itself gets only scripts/check.sh and the settings: its .claude/ links to tools/claude/.
# A repo's other files in those folders, and the rest of its settings.json, are left alone and
# not listed. A repo is found by its GitHub remote, whatever its folder is called.
#
# Usage: tools/claude/sync-check.sh [--check] [--hooks] [--no-check-script] [--to <folder>]
#   --check            change nothing; list each copy as same, differs or missing
#   --hooks            also add the hooks block to a settings.json that has none (or create the
#                      file): the switch-over's first step (docs/guides/claude-config.md)
#   --no-check-script  only the .claude/ copies: scripts/check.sh is neither written nor listed,
#                      for a repo that doesn't use the repo check yet
#   --to <folder>      only this checkout or worktree, such as a worktree a session is working in
# Exit status: 0 when every copy matches (or was written), 1 when --check finds a difference,
# 2 on a usage error.
#
# Claude Code's sandbox keeps scripts/check.sh, .claude/skills and .claude/hooks read-only, so the
# copies are written from a terminal, by Alex or with his approval. --check only reads. Commit
# each copy in its own repo.

set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
command -v jq >/dev/null 2>&1 || { echo "sync-check: jq is needed (brew install jq)" >&2; exit 2; }
check=0
hooks=0
check_script=1
targets=()
while [ $# -gt 0 ]; do
  case "$1" in
    --check) check=1 ;;
    --no-check-script) check_script=0 ;;
    --to) [ $# -ge 2 ] || { echo "usage: $0 [--check] [--hooks] [--no-check-script] [--to <folder>]" >&2; exit 2; }; targets+=("$2"); shift ;;
    --hooks) hooks=1 ;;
    -h|--help) sed -n '3,24s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) echo "usage: $0 [--check] [--hooks] [--no-check-script] [--to <folder>]" >&2; exit 2 ;;
  esac
  shift
done

forge=$(cd "$(dirname "$0")/../.." && pwd)
kit="$forge/tools/claude"
repos="forge forge-ios forge-android SlicerKit ViewportKit OrcaCore forge-business"
skills="start-child child-handback track-work"

# The repos sit beside forge's main checkout, which this may be a worktree of.
if [ ${#targets[@]} -eq 0 ]; then
  main=$(cd "$(git -C "$forge" rev-parse --path-format=absolute --git-common-dir)/.." && pwd)
  targets=("$forge")
  for dir in "$main"/../*/; do targets+=("${dir%/}"); done
fi

# Pairs of "<source under tools/claude>|<copy under the repo>", one per line.
kit_files() {
  [ "$check_script" = 1 ] && echo "check.sh|scripts/check.sh"
  [ "$1" = forge ] && return
  (
    cd "$kit" || exit
    for f in rules/*.md agents/*.md hooks/*.sh; do [ -f "$f" ] && echo "$f|.claude/$f"; done
    for s in $skills; do
      [ -d "skills/$s" ] && find "skills/$s" -type f ! -name .DS_Store | sort | sed 's|.*|&\|.claude/&|'
    done
  )
}

# The hooks block in .claude/settings.json: kept in step where the settings already have a
# "hooks" key, added with --hooks. It owns the hook events it defines; a repo's own events and
# the rest of the file stay. settings_hooks <name> <folder>
settings_hooks() {
  local file="$2/.claude/settings.json" block="$kit/settings-hooks.json" has=0 current='{}'
  if jq -e --slurpfile b "$block" '.hooks as $h | all($b[0].hooks | keys[]; $h[.] == $b[0].hooks[.])' "$file" >/dev/null 2>&1; then
    echo "same     $1  .claude/settings.json hooks"
    return
  fi
  if [ -f "$file" ] && ! jq empty "$file" >/dev/null 2>&1; then
    echo "invalid  $1  .claude/settings.json"
    [ "$check" = 1 ] && differ=1 && return
    echo "sync-check: $file doesn't parse; fix it first" >&2
    exit 2
  fi
  jq -e 'has("hooks")' "$file" >/dev/null 2>&1 && has=1
  [ "$hooks" = 1 ] || [ "$has" = 1 ] || return 0
  if [ "$check" = 1 ]; then
    if [ "$has" = 1 ]; then echo "differs  $1  .claude/settings.json hooks"; else echo "missing  $1  .claude/settings.json hooks"; fi
    differ=1
  else
    [ -f "$file" ] && current=$(cat "$file")
    { mkdir -p "$2/.claude" && jq --slurpfile b "$block" '.hooks = ((.hooks // {}) + $b[0].hooks)' <<<"$current" > "$file.new" && mv "$file.new" "$file"; } \
      || { rm -f "$file.new"; echo "sync-check: can't write $file" >&2; exit 2; }
    echo "copied   $1  .claude/settings.json hooks"
  fi
}

differ=0
seen=" "
for dir in "${targets[@]}"; do
  [ -d "$dir" ] || { echo "sync-check: no folder $dir" >&2; exit 2; }
  dir=$(cd "$dir" && pwd)
  [ -e "$dir/.git" ] || continue
  url=$(git -C "$dir" remote get-url origin 2>/dev/null) || continue
  case "$url" in *github.com[:/]h3ckman/*) ;; *) continue ;; esac
  name=$(basename "${url%.git}")
  case " $repos " in *" $name "*) ;; *) continue ;; esac
  # One copy per repo: this forge checkout, not also its main checkout.
  case "$seen" in *" $name "*) continue ;; esac
  seen="$seen$name "
  while IFS='|' read -r src rel; do
    from="$kit/$src" to="$dir/$rel"
    mode_ok=1
    if [ -x "$from" ] && [ ! -x "$to" ]; then mode_ok=0; fi
    if [ ! -x "$from" ] && [ -x "$to" ]; then mode_ok=0; fi
    if [ -f "$to" ] && cmp -s "$from" "$to" && [ "$mode_ok" = 1 ]; then
      echo "same     $name  $rel"
    elif [ "$check" = 1 ]; then
      if [ -f "$to" ]; then echo "differs  $name  $rel"; else echo "missing  $name  $rel"; fi
      differ=1
    else
      mkdir -p "$(dirname "$to")" && cp "$from" "$to" || exit 2
      if [ -x "$from" ]; then chmod +x "$to"; else chmod -x "$to"; fi
      echo "copied   $name  $rel"
    fi
  done < <(kit_files "$name")
  [ "$name" = OrcaCore ] || settings_hooks "$name" "$dir"
done
exit $differ
