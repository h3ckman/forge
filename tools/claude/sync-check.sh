#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Copies forge's shared Claude Code files into each Forge repo cloned beside forge, or with --check,
# lists the copies that differ from the source (h3ckman/forge#128, h3ckman/forge#179):
#   tools/claude/check.sh                    -> scripts/check.sh (forge too)
#   tools/claude/rules/*.md                  -> .claude/rules/
#   tools/claude/skills/{start-child,child-handback,track-work}/ -> .claude/skills/
#   tools/claude/agents/*.md                 -> .claude/agents/
#   tools/claude/hooks/*.sh                  -> .claude/hooks/ (mode kept)
# forge itself gets only scripts/check.sh: its .claude/ links to tools/claude/. A repo's other
# files in those folders are left alone and not listed. A repo is found by its GitHub remote,
# whatever its folder is called.
#
# Usage: tools/claude/sync-check.sh [--check] [--no-check-script] [--to <folder>]
#   --check            change nothing; list each copy as same, differs or missing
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
check=0
check_script=1
targets=()
while [ $# -gt 0 ]; do
  case "$1" in
    --check) check=1 ;;
    --no-check-script) check_script=0 ;;
    --to) [ $# -ge 2 ] || { echo "usage: $0 [--check] [--no-check-script] [--to <folder>]" >&2; exit 2; }; targets+=("$2"); shift ;;
    -h|--help) sed -n '3,20s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) echo "usage: $0 [--check] [--no-check-script] [--to <folder>]" >&2; exit 2 ;;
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
done
exit $differ
