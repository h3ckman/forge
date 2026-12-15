#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Copies forge's tools/claude/check.sh to scripts/check.sh in forge and in each Forge repo cloned
# beside it, or with --check, lists the copies that differ from the source (h3ckman/forge#128).
# A repo is found by its GitHub remote, whatever its folder is called.
#
# Usage: tools/claude/sync-check.sh [--check] [--to <folder>]
#   --check        change nothing; list each repo's copy as same, differs or missing
#   --to <folder>  only this checkout or worktree, such as a worktree a session is working in
# Exit status: 0 when every copy matches (or was written), 1 when --check finds a difference,
# 2 on a usage error.
#
# Claude Code's sandbox keeps scripts/check.sh and check.repo.sh read-only, so the copies are written from a
# terminal, by Alex or with his approval. Commit each copy in its own repo.

set -u
check=0
targets=()
while [ $# -gt 0 ]; do
  case "$1" in
    --check) check=1 ;;
    --to) [ $# -ge 2 ] || { echo "usage: $0 [--check] [--to <folder>]" >&2; exit 2; }; targets+=("$2"); shift ;;
    -h|--help) sed -n '3,11s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) echo "usage: $0 [--check] [--to <folder>]" >&2; exit 2 ;;
  esac
  shift
done

forge=$(cd "$(dirname "$0")/../.." && pwd)
source_file="$forge/tools/claude/check.sh"
repos="forge forge-ios forge-android SlicerKit ViewportKit OrcaCore forge-business"

# The repos sit beside forge's main checkout, which this may be a worktree of.
if [ ${#targets[@]} -eq 0 ]; then
  main=$(cd "$(git -C "$forge" rev-parse --path-format=absolute --git-common-dir)/.." && pwd)
  targets=("$forge")
  for dir in "$main"/../*/; do targets+=("${dir%/}"); done
fi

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
  target="$dir/scripts/check.sh"
  if cmp -s "$source_file" "$target"; then
    echo "same     $name"
  elif [ "$check" = 1 ]; then
    if [ -f "$target" ]; then echo "differs  $name ($target)"; else echo "missing  $name ($target)"; fi
    differ=1
  else
    mkdir -p "$dir/scripts" && cp "$source_file" "$target" && chmod +x "$target" && echo "copied   $name ($target)"
  fi
done
exit $differ
