#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Delete local Git branches whose work is already safe on GitHub (h3ckman/forge#277).
#
# Usage: prune-branches.sh [--apply] [--no-fetch] [--all | <repo folder>...]
#   no folder     the repo the current folder is in (finish-worktree.sh runs it this way)
#   --all         every repo in tools/github/family.json that's cloned in ~/Development
#   --apply       delete what the dry run lists as safe; without it nothing is deleted
#   --no-fetch    skip `git fetch --prune origin` first
#
# A branch is safe to delete when its latest commit is on GitHub: on a branch there
# (`git branch -r --contains`), or in a pull request, merged, closed or open (GitHub keeps every
# PR's commits). Never touched: main, master and the default branch, branches checked out in a
# worktree, branches that still exist on GitHub (still in use, or kept by a ruleset), and anything
# with commits only on this Mac (listed as "keep", with the count). Exits 1 if a repo fails.
set -u

here=$(cd "$(dirname "$0")" && pwd)
family="$here/../github/family.json"
apply=0 fetch=1 all=0
repos=()
for arg in "$@"; do
  case $arg in
    --apply) apply=1 ;;
    --no-fetch) fetch=0 ;;
    --all) all=1 ;;
    -h|--help) sed -n '3,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "prune-branches: unknown option $arg (see --help)" >&2; exit 2 ;;
    *) repos+=("$arg") ;;
  esac
done

if [ "$all" = 1 ] && [ "${#repos[@]}" -gt 0 ]; then
  echo "prune-branches: give --all or repo folders, not both" >&2
  exit 2
fi
if [ "$all" = 1 ]; then
  command -v jq >/dev/null || { echo "prune-branches: --all needs jq to read $family" >&2; exit 2; }
  missing=()
  while IFS= read -r dir; do
    if [ -d "$HOME/Development/$dir" ]; then repos+=("$HOME/Development/$dir"); else missing+=("$dir"); fi
  done < <(jq -r '.repos | to_entries[] | .value.localDir // .key' "$family")
  [ "${#missing[@]}" -eq 0 ] || echo "Not cloned in ~/Development, skipped: ${missing[*]}"
elif [ "${#repos[@]}" -eq 0 ]; then
  top=$(git rev-parse --show-toplevel 2>/dev/null) || {
    echo "prune-branches: $(pwd) is not in a Git repo; give a repo folder or --all" >&2
    exit 2
  }
  repos=("$top")
fi

[ "$apply" = 1 ] || printf 'Dry run: nothing is deleted. Add --apply to delete the branches listed as safe.\n\n'

# The GitHub owner/name from origin's URL as configured (not rewritten by insteadOf).
github_slug() {
  local url
  url=$(git -C "$1" config --get remote.origin.url 2>/dev/null) || return 1
  url=${url%.git}
  case $url in
    https://github.com/*) printf '%s\n' "${url#https://github.com/}" ;;
    git@github.com:*) printf '%s\n' "${url#git@github.com:}" ;;
    ssh://git@github.com/*) printf '%s\n' "${url#ssh://git@github.com/}" ;;
    *) return 1 ;;
  esac
}

errs=$(mktemp "${TMPDIR:-/tmp}/prune-branches.XXXXXX") || exit 2
trap 'rm -f "$errs"' EXIT

failed=0
prune() {
  local repo=$1 name default slug branch sha only count deleted=0
  local -a safe=() keep=() worktree_branches=()
  name=$(basename "$repo")
  if ! git -C "$repo" rev-parse --git-dir >/dev/null 2>&1; then
    echo "== $name: not a Git repo, skipped"
    failed=1
    return
  fi
  if [ "$fetch" = 1 ] && ! git -C "$repo" fetch --prune --quiet origin 2>/dev/null; then
    echo "   (fetch failed in $name; using what's already fetched)"
  fi
  default=$(git -C "$repo" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)
  default=${default#origin/}
  while IFS= read -r branch; do worktree_branches+=("$branch"); done \
    < <(git -C "$repo" worktree list --porcelain | sed -n 's|^branch refs/heads/||p')
  slug=$(github_slug "$repo") || slug=""
  while read -r branch sha; do
    case $branch in main|master) continue ;; esac
    [ -n "$default" ] && [ "$branch" = "$default" ] && continue
    printf '%s\n' "${worktree_branches[@]+"${worktree_branches[@]}"}" | grep -qxF -- "$branch" && continue
    git -C "$repo" rev-parse --verify --quiet "refs/remotes/origin/$branch" >/dev/null && continue
    if [ -n "$(git -C "$repo" branch -r --contains "$sha" 2>/dev/null)" ]; then
      safe+=("$branch")
      continue
    fi
    if [ -n "$slug" ] && command -v gh >/dev/null; then
      # GitHub answers 422 "No commit found" for a commit it doesn't have: then it's in no PR.
      if count=$(gh api "repos/$slug/commits/$sha/pulls" --jq 'length' 2>"$errs" </dev/null); then
        if [ "${count:-0}" -gt 0 ]; then safe+=("$branch"); continue; fi
      elif ! grep -q "No commit found" "$errs"; then
        keep+=("$branch (GitHub couldn't be asked about its pull requests)")
        continue
      fi
    fi
    only=$(git -C "$repo" rev-list --count "$sha" --not --remotes 2>/dev/null || echo "?")
    keep+=("$branch ($only commits only on this Mac)")
  done < <(git -C "$repo" for-each-ref --format='%(refname:short) %(objectname)' refs/heads)
  echo "== $name: ${#safe[@]} safe to delete, ${#keep[@]} kept"
  for k in "${keep[@]+"${keep[@]}"}"; do echo "   keep $k"; done
  [ "${#safe[@]}" -gt 0 ] || return
  if [ "$apply" = 0 ]; then
    echo "   safe: ${safe[*]}"
    return
  fi
  for branch in "${safe[@]}"; do
    if git -C "$repo" branch -D --quiet "$branch" >/dev/null 2>&1; then
      deleted=$((deleted + 1))
    else
      echo "   could not delete $branch"
      failed=1
    fi
  done
  echo "   deleted $deleted"
}

for repo in "${repos[@]}"; do prune "$repo"; done
exit "$failed"
