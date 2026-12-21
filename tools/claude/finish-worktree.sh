#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# finish-worktree: a session's last step, once its PR has merged and its parent agrees. It removes
# the session's own worktree and deletes its local branch, and refuses, changing nothing, when that
# could lose work (h3ckman/forge#269). Run it outside Claude's sandbox, typed by its ~/ path, which
# the settings fragment's excludedCommands lists:
#   ~/Development/forge/tools/claude/finish-worktree.sh [--base <ref>] <worktree>
# Inside the sandbox, git worktree remove deletes most files and then stops on the ones the sandbox
# protects, so this probes those first and refuses before deleting anything (guard-bash check 10
# refuses a bare git worktree remove there for the same reason).
# It refuses:
#   - a folder that isn't a linked worktree (a main checkout, say);
#   - uncommitted changes: modified, staged or untracked files, apart from .claude/.cc-writes/ (the
#     app's folder, which the sandbox can't delete). Ignored files (Config/Signing.local.xcconfig,
#     build output) go with the worktree;
#   - commits that aren't merged: each commit on HEAD must be in <ref> (default: origin's default
#     branch) or under the head of a merged PR. <ref> must be a remote branch (refs/remotes/...), so
#     a local name can't wave work through. It names each commit, and says whether it's on a remote.
#     A worktree cut from an integration branch names it: --base origin/feat/<wave>;
#   - commits on no remote branch and in no merged PR, whatever the base;
#   - a run where it can't write the worktree's git metadata or .claude/ settings, hooks, skills or
#     agents (the sandbox's protected files).
# Then it removes the worktree and deletes its local branch; removes the worktree's own Xcode
# DerivedData (each folder whose info.plist WorkspacePath is the worktree or under it), printing
# each one's size; runs prune-branches.sh --apply from the repo's main checkout, when that script
# sits beside this one; and prints git worktree list. Its last line says what happened.
# Exit status: 0 removed, and every later step worked; 1 refused, or the removal failed; 2 usage;
# 3 removed, but deleting the branch, removing DerivedData or the prune failed (named on the last
# line). Tests: tools/claude/test.sh, where FINISH_WORKTREE_GH replaces gh.
set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

usage="usage: $0 [--base <ref>] <worktree>"
refuse() {
  echo "finish-worktree: $1" >&2
  echo "finish-worktree: nothing was removed." >&2
  exit 1
}
gitq() { git --no-optional-locks -C "$wt" "$@"; }
# origin's GitHub owner/name, from its URL as configured (not rewritten by insteadOf).
github_slug() {
  local url
  url=$(gitq config --get remote.origin.url) || return 1
  url=${url%.git}
  case $url in
    https://github.com/?*) printf '%s\n' "${url#https://github.com/}" ;;
    git@github.com:?*) printf '%s\n' "${url#git@github.com:}" ;;
    ssh://git@github.com/?*) printf '%s\n' "${url#ssh://git@github.com/}" ;;
    *) return 1 ;;
  esac
}

base='' arg=''
while [ $# -gt 0 ]; do
  case "$1" in
    --base) [ $# -ge 2 ] || { echo "$usage" >&2; exit 2; }; base=$2; shift ;;
    -h|--help) sed -n '3,30s/^# \{0,1\}//p' "$0"; exit 0 ;;
    -*) echo "$usage" >&2; exit 2 ;;
    *) [ -z "$arg" ] || { echo "$usage" >&2; exit 2; }; arg=$1 ;;
  esac
  shift
done
[ -n "$arg" ] || { echo "$usage" >&2; exit 2; }

wt=$(git -C "$arg" rev-parse --show-toplevel 2>/dev/null) || refuse "$arg isn't in a git worktree."
gitdir=$(gitq rev-parse --path-format=absolute --git-dir) || refuse "can't read $wt's git folder."
common=$(gitq rev-parse --path-format=absolute --git-common-dir) || refuse "can't read $wt's git folder."
[ "$gitdir" != "$common" ] || refuse "$wt is a main checkout, not a linked worktree. Main checkouts stay."
main=$(gitq worktree list --porcelain | sed -n '1s/^worktree //p')
[ -n "$main" ] && [ -d "$main" ] || refuse "can't find the main checkout of $wt."
branch=$(gitq symbolic-ref -q --short HEAD) || branch=''

# 1. Uncommitted changes. Ignored files go with the worktree; .claude/.cc-writes/ is the app's.
status=$(gitq status --porcelain=v1 --untracked-files=all) || refuse "can't read $wt's status."
force=0 left=''
while IFS= read -r line; do
  [ -n "$line" ] || continue
  case "$line" in
    '?? .claude/.cc-writes/'*) force=1 ;;
    *) left+="  $line"$'\n' ;;
  esac
done < <(printf '%s\n' "$status")
[ -z "$left" ] || refuse "$wt has changes no commit holds:
${left%$'\n'}
Commit and push them, or move them aside, then run this again; if they're stale copies, get your parent's call."

# 2. Commits that aren't merged.
gitq fetch --quiet origin 2>/dev/null || echo "finish-worktree: couldn't fetch origin; comparing with the refs already here." >&2
if [ -z "$base" ]; then
  base=$(gitq symbolic-ref -q --short refs/remotes/origin/HEAD) || base=origin/main
fi
gitq rev-parse -q --verify "$base^{commit}" >/dev/null || refuse "no ref $base to compare with. Name the remote branch the work merged into: --base origin/<branch>."
case "$(gitq rev-parse --symbolic-full-name "$base" 2>/dev/null)" in
  refs/remotes/?*) ;;
  *) refuse "--base $base isn't a remote branch. Name the remote branch the work merged into: --base origin/<branch>." ;;
esac
outside=$(gitq rev-list HEAD --not "$base") || refuse "can't read $wt's commits."
unpushed=$(gitq rev-list HEAD --not --remotes) || refuse "can't read $wt's commits."
if [ -n "$outside" ] || [ -n "$unpushed" ]; then
  # Name origin's repo: left to itself, gh picks a remote called upstream (a fork's source) first.
  slug=$(github_slug) || refuse "origin isn't a GitHub repo, so it can't ask which PRs have merged, and HEAD has commits that aren't in $base."
  heads=$("${FINISH_WORKTREE_GH:-gh}" pr list --repo "$slug" --state merged --limit 200 --json headRefOid --jq '.[].headRefOid' 2>/dev/null) \
    || refuse "couldn't ask GitHub which of $slug's PRs have merged, and HEAD has commits that aren't in $base."
  kept=()
  for sha in $heads; do
    gitq cat-file -e "$sha^{commit}" 2>/dev/null && kept+=("^$sha")
  done
  unmerged=$(gitq rev-list HEAD ${kept[@]+"${kept[@]}"} --not "$base") || refuse "can't read $wt's commits."
  # Commits no remote branch holds must be under a merged PR's head, whatever the base says.
  lost=$(gitq rev-list HEAD ${kept[@]+"${kept[@]}"} --not --remotes) || refuse "can't read $wt's commits."
  unmerged=$(printf '%s\n%s\n' "$unmerged" "$lost" | awk 'NF && !seen[$0]++')
  if [ -n "$unmerged" ]; then
    list=''
    for sha in $unmerged; do
      where="pushed, not merged"
      grep -qx "$sha" <<<"$unpushed" && where="on no remote"
      list+="  $(gitq log -1 --format='%h %s' "$sha") ($where)"$'\n'
    done
    refuse "$wt has commits that aren't in $base, or on a remote, and in no merged PR:
${list%$'\n'}
Push them and get them merged, or name the remote branch they merged into with --base origin/<branch>; if they're no longer wanted, get your parent's call."
  fi
fi

# 3. The sandbox: probe each protected place before deleting anything. Opening a file to append
# without writing changes nothing; a probe file in a folder is removed at once.
blocked=''
probe_dir() { local f; f=$(mktemp "$1/.finish-worktree-probe.XXXXXX" 2>/dev/null) && rm -f "$f" || blocked+=" $1"; }
probe_file() { (: >> "$1") 2>/dev/null || blocked+=" $1"; }
# The worktree's own git folder and the folder holding it: removing deletes one from the other,
# and the sandbox keeps .git/worktrees read-only apart from a session's own entry.
probe_dir "$gitdir"
probe_dir "$common/worktrees"
for d in .claude/hooks .claude/skills .claude/agents .claude/.cc-writes .githooks scripts/docs-check; do
  [ -d "$wt/$d" ] && probe_dir "$wt/$d"
done
for f in "$wt"/.claude/settings*.json "$wt/scripts/check.sh" "$wt/scripts/check.repo.sh" "$wt/.mcp.json"; do
  [ -f "$f" ] && probe_file "$f"
done
[ -z "$blocked" ] || refuse "it can't write${blocked}, so git would stop halfway. Run it with the sandbox off (dangerouslyDisableSandbox: true), typed by its ~/ path."

# 4. Remove the worktree, then its branch. From here on the worktree is gone, so a step that fails
# is named in $not_done and the run ends with exit 3, not 1.
not_done=()
echo "finish-worktree: removing $wt${branch:+ and its branch $branch}"
if [ "$force" = 1 ]; then
  git -C "$main" worktree remove --force "$wt" || { echo "finish-worktree: git worktree remove failed; see above. Nothing else was done." >&2; exit 1; }
else
  git -C "$main" worktree remove "$wt" || { echo "finish-worktree: git worktree remove failed; see above. Nothing else was done." >&2; exit 1; }
fi
if [ -n "$branch" ]; then
  git -C "$main" branch -D "$branch" || not_done+=("deleting its branch $branch")
fi

# 5. The worktree's own Xcode build output: each DerivedData folder whose info.plist names the
# worktree, or a project or package inside it, as its WorkspacePath. Never a bare prefix match:
# finishing .../foo leaves .../foo-bar's folder alone.
dd="$HOME/Library/Developer/Xcode/DerivedData"
# shellcheck disable=SC2016
own_dd='
import os, plistlib, sys
wt = sys.argv[1]
for f in sys.argv[2:]:
    try:
        with open(f, "rb") as h:
            p = plistlib.load(h).get("WorkspacePath", "")
    except (OSError, ValueError, plistlib.InvalidFileException):
        continue
    if isinstance(p, str) and (p == wt or p.startswith(wt + "/")):
        print(os.path.dirname(f))
'
if [ -d "$dd" ]; then
  if folders=$(python3 -I -c "$own_dd" "$wt" "$dd"/*/info.plist); then
    while IFS= read -r folder; do
      [ -n "$folder" ] || continue
      echo "finish-worktree: removing its DerivedData, $(du -sh "$folder" 2>/dev/null | cut -f1): $folder"
      rm -rf "$folder" || not_done+=("removing all of $folder")
    done < <(printf '%s\n' "$folders")
  else
    not_done+=("reading $dd for its DerivedData (python3 failed)")
  fi
fi

# 6. The repo's other local branches that are already on GitHub or in a PR, when forge's
# prune-branches.sh sits beside this script: run from the repo's main checkout.
prune="$(dirname "$0")/prune-branches.sh"
if [ -x "$prune" ]; then
  (cd "$main" && "$prune" --apply)
  rc=$?
  [ "$rc" = 0 ] || not_done+=("prune-branches.sh --apply (exit $rc)")
fi
git -C "$main" worktree list
if [ "${#not_done[@]}" -eq 0 ]; then
  echo "finish-worktree: done: removed $wt${branch:+ and its branch $branch}."
  exit 0
fi
printf -v failed '%s; ' "${not_done[@]}"
echo "finish-worktree: removed $wt, but these failed (see above): ${failed%; }. Exit 3."
exit 3
