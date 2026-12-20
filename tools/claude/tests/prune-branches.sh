#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Tests for tools/claude/prune-branches.sh, offline: a throwaway repo whose origin is a local bare
# repo standing in for github.com/h3ckman/demo, and the tracking tools' stand-in gh
# (tools/github/testing/gh) answering which commits are in a pull request.
# Usage: tools/claude/tests/prune-branches.sh (tools/claude/test.sh runs it too)
set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

here=$(cd "$(dirname "$0")/.." && pwd)
prune="$here/prune-branches.sh"
standin="$here/../github/testing/gh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/prune-branches-test.XXXXXX") || exit 2
trap 'rm -rf "$tmp"' EXIT
tmp=$(cd "$tmp" && pwd -P)

export HOME="$tmp/home" GIT_CONFIG_GLOBAL="$tmp/gitconfig"
mkdir -p "$HOME/Development" "$tmp/bin"
ln -s "$standin" "$tmp/bin/gh"
export PATH="$tmp/bin:$PATH" FAKE_GH_LOG="$tmp/gh.log" FAKE_GH_FIXTURES="$tmp/gh.json"
git config --global user.email test@example.com
git config --global user.name Test
git config --global init.defaultBranch main
git config --global advice.detachedHead false
# github.com/h3ckman/demo is a bare repo here: origin's configured URL names GitHub, fetches stay local.
git init -q --bare "$tmp/origin.git"
git config --global "url.$tmp/origin.git.insteadOf" https://github.com/h3ckman/demo.git

failed=0
pass() { printf 'ok    prune-branches: %s\n' "$1"; }
fail() { printf 'FAIL  prune-branches: %s\n' "$1"; failed=1; }
has() { if grep -qF -- "$2" <<<"$1"; then pass "$3"; else fail "$3 (output: $1)"; fi; }
lacks() { if grep -qF -- "$2" <<<"$1"; then fail "$3 (output: $1)"; else pass "$3"; fi; }
same() { if [ "$1" = "$2" ]; then pass "$3"; else fail "$3 (got: $1)"; fi; }
branches() { git -C "$1" for-each-ref --format='%(refname:short)' refs/heads | tr '\n' ' '; }

# The clone, in ~/Development/forge so --all finds it, and its branches:
#   merged          its commit reached origin's main; its GitHub branch is gone       → safe
#   squashed        its commit is on no remote branch, but in a pull request           → safe
#   local-only      a commit on this Mac only, in no pull request                      → keep
#   on-github       still a branch on GitHub                                           → not listed
#   in-worktree     checked out in a worktree                                          → not listed
#   never-pushed    GitHub has never seen its commit (gh's HTTP 422)                   → keep
#   lookup-fails    gh can't answer for it                                             → keep
repo="$HOME/Development/forge"
git clone -q https://github.com/h3ckman/demo.git "$repo" 2>/dev/null
git -C "$repo" commit -q --allow-empty -m init
git -C "$repo" push -q origin main
git -C "$repo" remote set-head origin main
commit_on() { git -C "$repo" switch -q -c "$1" main && git -C "$repo" commit -q --allow-empty -m "$1"; git -C "$repo" rev-parse HEAD; }
commit_on merged >/dev/null
git -C "$repo" push -q origin merged:main
squashed=$(commit_on squashed)
local_only=$(commit_on local-only)
lookup=$(commit_on lookup-fails)
never=$(commit_on never-pushed)
commit_on on-github >/dev/null
git -C "$repo" push -q origin on-github
commit_on in-worktree >/dev/null
git -C "$repo" switch -q main
git -C "$repo" merge -q --ff-only origin/main
git -C "$repo" worktree add -q "$tmp/wt" in-worktree
cat > "$FAKE_GH_FIXTURES" <<EOF
[{"match": ["repos/h3ckman/demo/commits/$squashed/pulls"], "stdout": "1\n", "stderr": "A new release of gh is available\n"},
 {"match": ["repos/h3ckman/demo/commits/$local_only/pulls"], "stdout": "0\n"},
 {"match": ["repos/h3ckman/demo/commits/$lookup/pulls"], "exit": 1, "stderr": "HTTP 502\n"},
 {"match": ["repos/h3ckman/demo/commits/$never/pulls"], "exit": 1, "stderr": "gh: No commit found for SHA: $never (HTTP 422)\n"}]
EOF
all="in-worktree local-only lookup-fails main merged never-pushed on-github squashed "

# A dry run lists and deletes nothing.
out=$("$prune" "$repo" 2>&1); rc=$?
same "$rc" 0 "a dry run exits 0"
has "$out" "Dry run: nothing is deleted" "a dry run says so"
has "$out" "== forge: 2 safe to delete, 3 kept" "counts safe and kept branches"
has "$out" "safe: merged squashed" "a branch merged on GitHub and one in a pull request are safe"
has "$out" "keep local-only (1 commits only on this Mac)" "a branch with local-only commits is kept, with the count"
has "$out" "keep never-pushed (1 commits only on this Mac)" "a branch GitHub has never seen is kept as local-only"
has "$out" "keep lookup-fails (GitHub couldn't be asked" "a branch GitHub can't answer for is kept, and says why"
lacks "$out" "on-github" "a branch still on GitHub is left alone"
lacks "$out" "in-worktree" "a worktree's branch is left alone"
same "$(branches "$repo")" "$all" "a dry run deletes nothing"

# Its working folder is the repo when no folder is given, as finish-worktree.sh runs it.
out=$(cd "$tmp/wt" && "$prune" --no-fetch 2>&1)
has "$out" "safe: merged squashed" "with no folder, prunes the repo the current folder is in"
out=$(cd "$tmp" && "$prune" 2>&1); rc=$?
same "$rc" 2 "outside a repo with no folder, refuses (exit 2)"

# --all finds the family's repos that are cloned.
out=$("$prune" --all --no-fetch 2>&1)
has "$out" "== forge: 2 safe to delete" "--all reads family.json and finds ~/Development/forge"
has "$out" "Not cloned in ~/Development, skipped: forge-ios" "--all names the family repos that aren't cloned"

out=$("$prune" --bogus 2>&1); rc=$?
same "$rc" 2 "an unknown option is refused (exit 2)"
out=$("$prune" --all "$repo" 2>&1); rc=$?
same "$rc" 2 "--all with a folder is refused (exit 2)"

# --apply deletes only the safe ones.
out=$("$prune" --apply "$repo" 2>&1); rc=$?
same "$rc" 0 "--apply exits 0"
has "$out" "deleted 2" "--apply reports what it deleted"
want="in-worktree local-only lookup-fails main never-pushed on-github "
same "$(branches "$repo")" "$want" "--apply deletes only the safe branches"
out=$("$prune" --apply "$repo" 2>&1)
has "$out" "== forge: 0 safe to delete, 3 kept" "a second --apply finds nothing more"

# Nothing was written to GitHub: the stand-in was only asked which commits are in a pull request.
if grep -v '"api", "repos/h3ckman/demo/commits/' "$FAKE_GH_LOG" | grep -q .; then
  fail "only asks GitHub about pull requests (log: $(cat "$FAKE_GH_LOG"))"
else
  pass "only asks GitHub about pull requests"
fi

exit "$failed"
