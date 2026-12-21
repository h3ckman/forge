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
# gh prints its update notice on stderr after its answer, as the real one does, unless
# GH_NO_UPDATE_NOTIFIER is set, so a failure's cause must come from before it.
printf '#!/bin/bash\n"%s" "$@"; rc=$?\n[ -n "${GH_NO_UPDATE_NOTIFIER:-}" ] || echo "A new release of gh is available" >&2\nexit "$rc"\n' "$standin" > "$tmp/bin/gh"
chmod +x "$tmp/bin/gh"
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
merged=$(commit_on merged)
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
has "$out" "keep lookup-fails: GitHub couldn't be asked about its pull requests (gh exited 1: HTTP 502)" \
  "a branch GitHub can't answer for stays, naming gh's exit code and error"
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

# An origin that isn't on GitHub is named as the reason, apart from a missing gh.
git -C "$repo" remote set-url origin "$tmp/origin.git"
out=$("$prune" --no-fetch "$repo" 2>&1)
has "$out" "keep squashed: GitHub can't be asked about its pull requests: origin isn't a GitHub repo" \
  "an origin that isn't GitHub is named as the reason"
git -C "$repo" remote set-url origin https://github.com/h3ckman/demo.git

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

after="closed-only in-worktree later-commit lookup-fails main on-github open-pr other-remote unpushed "
restore() { git -C "$repo" branch -f merged "$merged"; git -C "$repo" branch -f squashed "$squashed"; }
lockdir="$repo/.git/prune-branches.lock"
# A git on PATH that does something to the delete of squashed, and passes everything else on.
git_doing() {  # git_doing <shell lines run instead of deleting squashed>
  printf '#!/bin/bash\ncase " $* " in *" update-ref -d refs/heads/squashed "*) %s ;; esac\nexec "%s" "$@"\n' "$1" "$real_git" > "$tmp/badgit/git"
}

# A delete git refuses prints git's own error, and fails the run.
git_doing 'echo "fatal: Unable to create packed-refs.lock: File exists." >&2; exit 128'
out=$(PATH="$tmp/badgit:$PATH" "$prune" --apply "$repo" 2>&1); rc=$?
same "$rc" 1 "--apply fails (exit 1) when git refuses a delete"
has "$out" "could not delete squashed: fatal: Unable to create packed-refs.lock: File exists." "a refused delete prints git's error"
restore
# A branch something else deleted meanwhile is "already gone", not a failure.
git_doing "\"$real_git\" -C \"$repo\" update-ref -d refs/heads/squashed"
out=$(PATH="$tmp/badgit:$PATH" "$prune" --apply "$repo" 2>&1); rc=$?
same "$rc" 0 "--apply exits 0 when a branch was already gone"
has "$out" "already gone squashed: something else deleted it meanwhile" "a branch deleted meanwhile is named as already gone"
has "$out" "deleted 1, 1 already gone" "--apply counts the branches already gone"
same "$(branches "$repo")" "$after" "a branch already gone leaves the same result"
restore

# A git folder it can't write: no lock can be made, so --apply fails and names why, rather than
# taking the missing lock for another run's.
chmod 555 "$repo/.git"
out=$("$prune" --apply "$repo" 2>&1); rc=$?
chmod 755 "$repo/.git"
same "$rc" 1 "--apply fails (exit 1) when it can't make the lock"
has "$out" "== forge: skipped, can't make the prune lock $repo/.git/prune-branches.lock: " "--apply names why it can't make the lock"
if grep -q "another prune is running" <<<"$out"; then fail "a lock it can't make reads as another run's"; else pass "a lock it can't make isn't taken for another run's"; fi
same "$(branches "$repo")" "$all" "--apply that can't make the lock deletes nothing"

# A live run's lock: a second --apply skips the repo without failing, and deletes nothing.
mkdir "$lockdir" && echo "$$" > "$lockdir/pid"
out=$("$prune" --apply "$repo" 2>&1); rc=$?
same "$rc" 0 "--apply while another prune holds the lock exits 0"
has "$out" "== forge: skipped, another prune is running (process $$)" "--apply while another prune runs says so and skips"
same "$(branches "$repo")" "$all" "--apply while another prune runs deletes nothing"
# A lock whose process is gone is taken over.
sleep 0 & dead=$!; wait "$dead"
echo "$dead" > "$lockdir/pid"

# --apply deletes only what the dry run listed.
out=$("$prune" --apply "$repo" 2>&1); rc=$?
same "$rc" 0 "--apply exits 0"
has "$out" "took over the lock of a prune that died, process $dead" "--apply takes over a dead prune's lock"
has "$out" "deleted squashed: its 1 commit(s)" "--apply says what it deleted and why"
has "$out" "deleted 2" "--apply counts what it deleted"
same "$(branches "$repo")" "$after" "--apply deletes only the branches the dry run listed"
out=$("$prune" --apply "$repo" 2>&1)
has "$out" "== forge: 0 to delete, 9 kept" "a second --apply finds nothing more"
if [ -e "$lockdir" ]; then fail "--apply left its lock behind"; else pass "--apply releases its lock"; fi

# Two --apply runs at once (finish-worktree.sh in several sessions): one prunes, the other skips;
# neither fails, and the result is one run's. The overlap is forced, not left to timing: run A's
# gh waits at a gate until run B has finished, so B always meets A's lock. Each wait gives up
# after 30 seconds, so a broken lock fails the test rather than hanging it.
restore
gate="$tmp/gate-open"
rm -f "$gate"
mkdir -p "$tmp/gatebin"
printf '#!/bin/bash\nfor _ in $(seq 300); do [ -e "%s" ] && break; sleep 0.1; done\nexec "%s" "$@"\n' "$gate" "$standin" > "$tmp/gatebin/gh"
chmod +x "$tmp/gatebin/gh"
PATH="$tmp/gatebin:$PATH" "$prune" --apply "$repo" > "$tmp/run1" 2>&1 & first=$!
for _ in $(seq 300); do [ -s "$lockdir/pid" ] && break; sleep 0.1; done
same "$(cat "$lockdir/pid" 2>/dev/null)" "$first" "run A holds the lock while its gh waits"
"$prune" --apply "$repo" > "$tmp/run2" 2>&1; rc2=$?
touch "$gate"
wait "$first"; rc1=$?
same "$rc1 $rc2" "0 0" "two --apply runs at once both exit 0"
run1=$(cat "$tmp/run1") run2=$(cat "$tmp/run2")
has "$run2" "== forge: skipped, another prune is running (process $first)" "of two --apply runs at once, the second skips, naming the first"
has "$run1" "deleted 2" "of two --apply runs at once, the first deletes what one run would"
if grep -q "could not delete\|already gone" <<<"$run1$run2"; then fail "two --apply runs at once raced (output: $run1 $run2)"; else pass "two --apply runs at once don't race"; fi
same "$(branches "$repo")" "$after" "two --apply runs at once leave one run's result"
if [ -e "$lockdir" ]; then fail "two --apply runs at once left the lock behind"; else pass "two --apply runs at once release the lock"; fi

# Nothing was written to GitHub: the stand-in was only asked which pull requests hold a commit.
if grep -v '"api", "--paginate", "repos/h3ckman/demo/commits/' "$FAKE_GH_LOG" | grep -q .; then
  fail "only asks GitHub about pull requests (log: $(cat "$FAKE_GH_LOG"))"
else
  pass "only asks GitHub about pull requests"
fi

exit "$failed"
