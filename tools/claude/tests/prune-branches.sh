#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Tests for tools/claude/prune-branches.sh, offline: a throwaway repo whose origin is a local bare
# repo standing in for github.com/h3ckman/demo, and the tracking tools' stand-in gh
# (tools/github/testing/gh) answering which pull requests hold each commit.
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
# github.com/h3ckman/demo is a bare repo here: origin's configured URL names GitHub, fetches stay local.
git init -q --bare "$tmp/origin.git"
git config --global "url.$tmp/origin.git.insteadOf" https://github.com/h3ckman/demo.git

failed=0
pass() { printf 'ok    prune-branches: %s\n' "$1"; }
fail() { printf 'FAIL  prune-branches: %s\n' "$1"; failed=1; }
has() { if grep -qF -- "$2" <<<"$1"; then pass "$3"; else fail "$3 (output: $1)"; fi; }
same() { if [ "$1" = "$2" ]; then pass "$3"; else fail "$3 (got: $1)"; fi; }
branches() { git -C "$1" for-each-ref --format='%(refname:short)' refs/heads | tr '\n' ' '; }

# The clone, in ~/Development/forge so --all finds it, and its branches:
#   merged          its commit reached origin's main; its GitHub branch is gone       → goes
#   squashed        its one commit is in a merged PR (#5), on no remote branch         → goes
#   later-commit    its first commit is in merged PR #5, a later one in no PR          → stays
#   unpushed        GitHub has never seen its commit (gh's HTTP 422)                   → stays
#   closed-only     its commit is only in a PR closed without merging (#6)             → stays
#   open-pr         its tip is in an open PR (#7)                                      → stays
#   lookup-fails    gh can't answer for it                                             → stays
#   other-remote    its commit is only on another remote's branch, in no PR            → stays
#   on-github       still a branch on GitHub                                           → stays
#   in-worktree     checked out in a worktree                                          → stays
#   main            the default branch                                                 → stays
repo="$HOME/Development/forge"
git clone -q https://github.com/h3ckman/demo.git "$repo" 2>/dev/null
git -C "$repo" commit -q --allow-empty -m init
git -C "$repo" push -q origin main
git -C "$repo" remote set-head origin main
commit_on() { git -C "$repo" switch -q -c "$1" main && git -C "$repo" commit -q --allow-empty -m "$1"; git -C "$repo" rev-parse HEAD; }
commit_on merged >/dev/null
git -C "$repo" push -q origin merged:main
squashed=$(commit_on squashed)
in_pr=$(commit_on later-commit)
git -C "$repo" commit -q --allow-empty -m "later, local only"
later=$(git -C "$repo" rev-parse HEAD)
unpushed=$(commit_on unpushed)
closed=$(commit_on closed-only)
open=$(commit_on open-pr)
lookup=$(commit_on lookup-fails)
other=$(commit_on other-remote)
git init -q --bare "$tmp/other.git"
git -C "$repo" remote add someone "$tmp/other.git"
git -C "$repo" push -q someone other-remote
git -C "$repo" fetch -q someone
commit_on on-github >/dev/null
git -C "$repo" push -q origin on-github
commit_on in-worktree >/dev/null
git -C "$repo" switch -q main
git -C "$repo" merge -q --ff-only origin/main
git -C "$repo" worktree add -q "$tmp/wt" in-worktree
# The stand-in answers with what gh's --jq makes of GitHub's list: "<number> <open|merged|closed>".
# The squashed answer also prints a gh notice on stderr, which must not count as an answer.
pulls() { printf '{"match": ["repos/h3ckman/demo/commits/%s/pulls"], "stdout": "%s"' "$1" "$2"; }
cat > "$FAKE_GH_FIXTURES" <<EOF
[$(pulls "$squashed" '5 merged\n'), "stderr": "A new release of gh is available\n"},
 $(pulls "$in_pr" '5 merged\n')},
 $(pulls "$later" '')},
 $(pulls "$closed" '6 closed\n')},
 $(pulls "$open" '7 open\n')},
 {"match": ["repos/h3ckman/demo/commits/$unpushed/pulls"], "exit": 1, "stderr": "gh: No commit found for SHA: $unpushed (HTTP 422)\n"},
 {"match": ["repos/h3ckman/demo/commits/$lookup/pulls"], "exit": 1, "stderr": "HTTP 502\n"},
 $(pulls "$other" '')},
 {"match": ["/pulls"], "stdout": ""}]
EOF
all="closed-only in-worktree later-commit lookup-fails main merged on-github open-pr other-remote squashed unpushed "

# A dry run lists every branch with its reason, and deletes nothing.
out=$("$prune" "$repo" 2>&1); rc=$?
same "$rc" 0 "a dry run exits 0"
has "$out" "Dry run: nothing is deleted" "a dry run says so"
has "$out" "== forge: 2 to delete, 9 kept" "counts the branches that go and stay"
has "$out" "would delete merged: every commit is on a remote branch" "a branch merged on GitHub goes"
has "$out" "would delete squashed: its 1 commit(s) off remote branches are all in merged or open PRs" \
  "a branch fully in a merged PR goes, though gh printed a notice"
has "$out" "keep later-commit: commit ${later:0:9} is in no merged or open PR" "a branch with a commit after its merged PR stays"
has "$out" "keep unpushed: commit ${unpushed:0:9} is unpushed" "a branch with an unpushed commit stays"
has "$out" "keep closed-only: commit ${closed:0:9} is in no merged or open PR" "a branch only in a closed PR stays"
has "$out" "keep open-pr: it has an open PR (#7)" "a branch with an open PR stays"
has "$out" "keep lookup-fails: GitHub couldn't be asked" "a branch GitHub can't answer for stays, and says why"
has "$out" "keep other-remote: commit ${other:0:9} is in no merged or open PR" "a commit on another remote's branch only isn't safe"
has "$out" "keep on-github: still a branch on GitHub" "a branch still on GitHub stays"
has "$out" "keep in-worktree: checked out in a worktree" "a worktree's branch stays"
has "$out" "keep main: main" "main stays"
same "$(branches "$repo")" "$all" "a dry run deletes nothing"

# The default branch stays whatever its name: here origin's HEAD names merged.
git -C "$repo" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/merged
out=$("$prune" --no-fetch "$repo" 2>&1)
has "$out" "keep merged: the default branch" "the default branch stays, whatever its name"
git -C "$repo" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main

# Its working folder is the repo when no folder is given, as finish-worktree.sh runs it.
out=$(cd "$tmp/wt" && "$prune" --no-fetch 2>&1)
has "$out" "would delete squashed" "with no folder, prunes the repo the current folder is in"
out=$(cd "$tmp" && "$prune" 2>&1); rc=$?
same "$rc" 2 "outside a repo with no folder, refuses (exit 2)"

# --all finds the family's repos that are cloned.
out=$("$prune" --all --no-fetch 2>&1)
has "$out" "== forge: 2 to delete" "--all reads family.json and finds ~/Development/forge"
has "$out" "Not cloned in ~/Development, skipped: forge-ios" "--all names the family repos that aren't cloned"

out=$("$prune" --bogus 2>&1); rc=$?
same "$rc" 2 "an unknown option is refused (exit 2)"
out=$("$prune" --all "$repo" 2>&1); rc=$?
same "$rc" 2 "--all with a folder is refused (exit 2)"

# --apply works only from a fresh fetch: with --no-fetch, or when the fetch fails, it skips the repo.
out=$("$prune" --apply --no-fetch "$repo" 2>&1); rc=$?
same "$rc" 1 "--apply --no-fetch fails (exit 1)"
has "$out" "== forge: skipped, --apply needs a fetch" "--apply --no-fetch skips the repo"
mv "$tmp/origin.git" "$tmp/origin.gone"
out=$("$prune" --apply "$repo" 2>&1); rc=$?
mv "$tmp/origin.gone" "$tmp/origin.git"
same "$rc" 1 "--apply with a failed fetch fails (exit 1)"
has "$out" "== forge: skipped, the fetch from origin failed" "--apply with a failed fetch skips the repo"
same "$(branches "$repo")" "$all" "a skipped --apply deletes nothing"

# When git can't list the worktrees, the repo is skipped: a checked-out branch must never look unused.
# A git on PATH that fails `worktree list` and passes everything else to the real one stands in.
real_git=$(command -v git)
mkdir -p "$tmp/badgit"
printf '#!/bin/bash\ncase " $* " in *" worktree list "*) exit 128 ;; esac\nexec "%s" "$@"\n' "$real_git" > "$tmp/badgit/git"
chmod +x "$tmp/badgit/git"
out=$(PATH="$tmp/badgit:$PATH" "$prune" --apply "$repo" 2>&1); rc=$?
same "$rc" 1 "--apply fails (exit 1) when git can't list the worktrees"
has "$out" "== forge: skipped, git couldn't list its worktrees" "a repo whose worktrees can't be listed is skipped"
same "$(branches "$repo")" "$all" "a repo whose worktrees can't be listed loses nothing"

# --apply deletes only what the dry run listed.
out=$("$prune" --apply "$repo" 2>&1); rc=$?
same "$rc" 0 "--apply exits 0"
has "$out" "deleted squashed: its 1 commit(s)" "--apply says what it deleted and why"
has "$out" "deleted 2" "--apply counts what it deleted"
same "$(branches "$repo")" "closed-only in-worktree later-commit lookup-fails main on-github open-pr other-remote unpushed " \
  "--apply deletes only the branches the dry run listed"
out=$("$prune" --apply "$repo" 2>&1)
has "$out" "== forge: 0 to delete, 9 kept" "a second --apply finds nothing more"

# Nothing was written to GitHub: the stand-in was only asked which pull requests hold a commit.
if grep -v '"api", "--paginate", "repos/h3ckman/demo/commits/' "$FAKE_GH_LOG" | grep -q .; then
  fail "only asks GitHub about pull requests (log: $(cat "$FAKE_GH_LOG"))"
else
  pass "only asks GitHub about pull requests"
fi

exit "$failed"
