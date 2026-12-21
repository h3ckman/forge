#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Delete local Git branches whose work is already safe on GitHub (h3ckman/forge#277).
#
# Usage: prune-branches.sh [--apply] [--no-fetch] [--all | <repo folder>...]
#   no folder     the repo the current folder is in (finish-worktree.sh runs it this way)
#   --all         every repo in tools/github/family.json that's cloned in ~/Development
#   --apply       delete what the dry run lists; without it nothing is deleted
#   --no-fetch    skip `git fetch --prune origin` first (dry runs only: --apply needs a fetch
#                 that works, and skips a repo where it fails)
#
# finish-worktree.sh runs it with --apply and no check of its own, so it is the safeguard: a branch
# is deleted only when every commit on it that isn't on an origin (or upstream) branch is in a merged or open pull
# request on GitHub (GitHub keeps those commits), and no open PR contains its tip. Always kept: main,
# master and the default branch, branches checked out in a worktree, branches that still exist on
# GitHub (in use, or kept by a ruleset), a branch with an open PR, a branch with any commit that is
# unpushed or only in a closed PR, and any branch GitHub can't be asked about (the reason names gh's
# own error). Each branch is listed with the reason it goes or stays; a delete git refuses prints
# git's error, and a branch something else deleted meanwhile is "already gone", not a failure.
# --apply holds a lock per repo (prune-branches.lock in its git folder), so runs from several
# sessions at once don't race: a second run says another prune is running and skips the repo
# without failing; a lock left by a run that died (its process is gone, or the lock is over an
# hour old, longer than any run takes) is taken over. Exits 1 if a repo fails.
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
    -h|--help) sed -n '3,24p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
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

[ "$apply" = 1 ] || printf 'Dry run: nothing is deleted. Add --apply to delete the ones marked "would delete".\n\n'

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
lock=""
trap 'rm -f "$errs"; [ -z "$lock" ] || rm -rf "$lock"' EXIT

# The last line a command wrote to $errs, or "no message": the cause to print.
last_error() {
  local line
  line=$(sed '/^[[:space:]]*$/d' "$errs" | tail -n 1)
  printf '%s' "${line:-no message}" | cut -c1-200
}

# The pull requests GitHub lists for a commit, one "<number> <open|merged|closed>" line each, in
# $prs. Returns 0 with them, 3 when GitHub doesn't have the commit (HTTP 422 "No commit found"),
# and 1 when it can't be asked, with gh's exit code and last error line in $gh_error.
prs="" gh_error=""
pulls_of() {
  local rc
  prs=$(GH_NO_UPDATE_NOTIFIER=1 gh api --paginate "repos/$slug/commits/$1/pulls" \
    --jq '.[] | "\(.number) \(if .merged_at then "merged" else .state end)"' 2>"$errs" </dev/null)
  rc=$?
  [ "$rc" = 0 ] && return 0
  grep -q "No commit found" "$errs" && return 3
  gh_error="gh exited $rc: $(last_error)"
  return 1
}

# Takes the repo's prune lock (a folder, made atomically) for an --apply run, in $lock. Returns 0
# when taken; 1, with the holder in $busy, when a live run holds it; 2, with the cause in $busy,
# when the lock can't be made at all (a git folder it can't write). A dead run's lock is taken
# over: removed and made again, then its pid read back, so of two runs taking it over at once
# the one whose pid isn't there backs off.
busy=""
take_lock() {
  local path=$1/prune-branches.lock holder
  if ! mkdir "$path" 2>"$errs"; then
    if [ ! -d "$path" ]; then
      busy="can't make the prune lock $path: $(last_error)"
      return 2
    fi
    holder=$(cat "$path/pid" 2>/dev/null)
    if [ -z "$(find "$path" -maxdepth 0 -mmin +60 2>/dev/null)" ] \
        && { [ -z "$holder" ] || ! kill -0 "$holder" 2>&1 | grep -qi 'no such process'; }; then
      busy="another prune is running${holder:+ (process $holder)}"
      return 1
    fi
    rm -rf "$path"
    if ! mkdir "$path" 2>"$errs"; then
      if [ -d "$path" ]; then busy="another prune took over a stale lock"; return 1; fi
      busy="can't make the prune lock $path: $(last_error)"
      return 2
    fi
    echo "$$" > "$path/pid"
    if [ "$(cat "$path/pid" 2>/dev/null)" != "$$" ]; then
      busy="another prune took over a stale lock"
      return 1
    fi
    echo "   (took over the lock of a prune that died${holder:+, process $holder})"
    lock=$path
    return 0
  fi
  if ! echo "$$" > "$path/pid" 2>"$errs"; then
    rm -rf "$path"
    busy="can't write the prune lock's pid in $path: $(last_error)"
    return 2
  fi
  lock=$path
}
release_lock() { [ -z "$lock" ] || rm -rf "$lock"; lock=""; }

failed=0 slug=""
prune() {
  local repo=$1 name default branch sha commit rc reason open listed common deleted=0 gone=0
  local -a go=() go_sha=() why_go=() keep=() worktree_branches=() local_commits=()
  name=$(basename "$repo")
  if ! git -C "$repo" rev-parse --git-dir >/dev/null 2>&1; then
    echo "== $name: not a Git repo, skipped"
    failed=1
    return
  fi
  # One --apply per repo at a time: the lock is taken before the fetch, which also moves refs.
  if [ "$apply" = 1 ]; then
    if ! common=$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir 2>"$errs"); then
      echo "== $name: skipped, git couldn't find its git folder: $(last_error)"
      failed=1
      return
    fi
    take_lock "$common"; rc=$?
    if [ "$rc" = 1 ]; then
      echo "== $name: skipped, $busy; it prunes the same branches"
      return
    elif [ "$rc" != 0 ]; then
      echo "== $name: skipped, $busy"
      failed=1
      return
    fi
  fi
  # Deleting reads origin's branches, so --apply works only from a fresh fetch; a dry run may use what's there.
  if [ "$fetch" = 0 ] || ! git -C "$repo" fetch --prune --quiet origin 2>/dev/null; then
    if [ "$apply" = 1 ]; then
      if [ "$fetch" = 0 ]; then echo "== $name: skipped, --apply needs a fetch (drop --no-fetch)"
      else echo "== $name: skipped, the fetch from origin failed"; fi
      failed=1
      return
    fi
    [ "$fetch" = 0 ] || echo "   (fetch failed in $name; using what's already fetched)"
  fi
  default=$(git -C "$repo" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)
  default=${default#origin/}
  # Without the worktree list a checked-out branch would look unused: skip the repo instead.
  local worktrees
  if ! worktrees=$(git -C "$repo" worktree list --porcelain 2>/dev/null); then
    echo "== $name: skipped, git couldn't list its worktrees"
    [ "$apply" = 0 ] || failed=1
    return
  fi
  while IFS= read -r branch; do [ -n "$branch" ] && worktree_branches+=("$branch"); done \
    < <(sed -n 's|^branch refs/heads/||p' <<<"$worktrees")
  slug=$(github_slug "$repo") || slug=""
  while read -r branch sha; do
    reason=""
    case $branch in main|master) reason="$branch" ;; esac
    [ -z "$reason" ] && [ -n "$default" ] && [ "$branch" = "$default" ] && reason="the default branch"
    [ -z "$reason" ] && printf '%s\n' "${worktree_branches[@]+"${worktree_branches[@]}"}" | grep -qxF -- "$branch" \
      && reason="checked out in a worktree"
    [ -z "$reason" ] && git -C "$repo" rev-parse --verify --quiet "refs/remotes/origin/$branch" >/dev/null \
      && reason="still a branch on GitHub"
    if [ -z "$reason" ] && [ -z "$slug" ]; then
      reason="GitHub can't be asked about its pull requests: origin isn't a GitHub repo"
    elif [ -z "$reason" ] && ! command -v gh >/dev/null; then
      reason="GitHub can't be asked about its pull requests: gh isn't installed"
    fi
    if [ -z "$reason" ]; then
      pulls_of "$sha"; rc=$?
      if [ "$rc" = 1 ]; then
        reason="GitHub couldn't be asked about its pull requests ($gh_error)"
      elif open=$(awk '$2 == "open" { printf "%s#%s", sep, $1; sep = ", " }' <<<"$prs") && [ -n "$open" ]; then
        reason="it has an open PR ($open)"
      fi
    fi
    if [ -z "$reason" ]; then
      # Commits on no branch of origin (or upstream, a fork's source) still need a PR to be safe.
      local_commits=()
      if listed=$(git -C "$repo" rev-list "$sha" --not --remotes=origin --remotes=upstream 2>/dev/null); then
        while IFS= read -r commit; do [ -n "$commit" ] && local_commits+=("$commit"); done <<<"$listed"
      else
        reason="git couldn't list its commits"
      fi
      for commit in "${local_commits[@]+"${local_commits[@]}"}"; do
        pulls_of "$commit"; rc=$?
        case $rc in
          3) reason="commit ${commit:0:9} is unpushed (GitHub doesn't have it)" ;;
          1) reason="GitHub couldn't be asked about commit ${commit:0:9} ($gh_error)" ;;
          *) awk '$2 == "open" || $2 == "merged" { found = 1 } END { exit !found }' <<<"$prs" \
               || reason="commit ${commit:0:9} is in no merged or open PR" ;;
        esac
        [ -n "$reason" ] && break
      done
      if [ -z "$reason" ]; then
        go+=("$branch")
        go_sha+=("$sha")
        if [ "${#local_commits[@]}" -eq 0 ]; then
          why_go+=("every commit is on a remote branch")
        else
          why_go+=("its ${#local_commits[@]} commit(s) off remote branches are all in merged or open PRs")
        fi
        continue
      fi
    fi
    keep+=("$branch: $reason")
  done < <(git -C "$repo" for-each-ref --format='%(refname:lstrip=2) %(objectname)' refs/heads)
  echo "== $name: ${#go[@]} to delete, ${#keep[@]} kept"
  for reason in "${keep[@]+"${keep[@]}"}"; do echo "   keep $reason"; done
  local i
  for ((i = 0; i < ${#go[@]}; i++)); do
    if [ "$apply" = 0 ]; then
      echo "   would delete ${go[$i]}: ${why_go[$i]}"
    elif git -C "$repo" update-ref -d "refs/heads/${go[$i]}" "${go_sha[$i]}" 2>"$errs"; then
      echo "   deleted ${go[$i]}: ${why_go[$i]}"
      deleted=$((deleted + 1))
    elif ! git -C "$repo" rev-parse --verify --quiet "refs/heads/${go[$i]}" >/dev/null; then
      echo "   already gone ${go[$i]}: something else deleted it meanwhile"
      gone=$((gone + 1))
    else
      echo "   could not delete ${go[$i]}: $(last_error)"
      failed=1
    fi
  done
  if [ "$apply" = 1 ]; then
    if [ "$gone" = 0 ]; then echo "   deleted $deleted"; else echo "   deleted $deleted, $gone already gone"; fi
  fi
}

for repo in "${repos[@]}"; do prune "$repo"; release_lock; done
exit "$failed"
