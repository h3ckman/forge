#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Fixture tests for tools/claude (h3ckman/forge#128): each hook gets the JSON Claude Code sends
# and its decision is checked, and the repo check runs in its modes. The repos are throwaway
# ones in a temp folder, with HOME and the global git config pointed there too.
# Usage: tools/claude/test.sh
# Commands and scripts are written as text here, so a $ in single quotes is meant literally.
# shellcheck disable=SC2016
set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

here=$(cd "$(dirname "$0")" && pwd)
hooks="$here/hooks"
guard="$hooks/guard-bash.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/claude-hooks-test.XXXXXX") || exit 2
trap 'rm -rf "$tmp"' EXIT
tmp=$(cd "$tmp" && pwd -P)

export HOME="$tmp/home" GIT_CONFIG_GLOBAL="$tmp/gitconfig" CLAUDE_SESSION_START_NO_FETCH=1
mkdir -p "$HOME" "$tmp/bin"
git config --global user.email test@example.com
git config --global user.name Test
git config --global init.defaultBranch main

# An h3ckman repo with a worktree, and a repo with someone else's origin.
git init -q "$tmp/repo"
git -C "$tmp/repo" remote add origin https://github.com/h3ckman/forge.git
git -C "$tmp/repo" commit -q --allow-empty -m init
git -C "$tmp/repo" worktree add -q -b feat/x "$tmp/wt"
git init -q "$tmp/other"
git -C "$tmp/other" remote add origin https://github.com/someone/else.git

failed=0
pass() { printf 'ok    %s\n' "$1"; }
fail() { printf 'FAIL  %s\n' "$1"; failed=1; }

# expect <deny|allow> <hook> <folder> <command> [text the reason must contain] [more tool_input, as JSON]
# A JSON deny, or exit 2 with the reason on stderr, is a refusal; anything else is allow.
expect() {
  local want=$1 hook=$2 dir=$3 cmd=$4 reason=${5:-} more=${6:-} out got rc
  [ -n "$more" ] || more='{}'
  out=$(jq -nc --arg c "$cmd" --arg d "$dir" --argjson m "$more" '{tool_input: ({command: $c} + $m), cwd: $d}' | "$hook" 2>&1)
  rc=$?
  if [ "$rc" = 2 ] || grep -q '"permissionDecision":"deny"' <<<"$out"; then got=deny; else got=allow; fi
  if [ "$got" = "$want" ] && { [ -z "$reason" ] || grep -qF -- "$reason" <<<"$out"; }; then
    pass "$want  $cmd"
  else
    fail "$want  $cmd (got $got: $out)"
  fi
}

# ---- Engineer · Guard's block: guard-bash, its fixtures and every case (h3ckman/forge#217) ----
# The guard with a threshold no disk meets, to test the low-disk case.
sed 's/^MIN_FREE_GB=.*/MIN_FREE_GB=1000000/' "$guard" > "$tmp/guard-full-disk.sh"
chmod +x "$tmp/guard-full-disk.sh"

# A stand-in for gh: PR 240 changes docs only, 241 changes code, anything else fails. For a
# base lookup, 316's base is feat/ui-overhaul and 317's is main. It records its arguments.
cat > "$tmp/bin/gh" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" > "$(dirname "$0")/gh-args"
case " $* " in
  *" pr list "*) cat "$(dirname "$0")/merged-heads" 2>/dev/null; exit 0 ;;
esac
case " $* " in
  *" baseRefName "*)
    case " $* " in
      *" 316 "*) echo feat/ui-overhaul ;;
      *" 317 "*) echo main ;;
      *) exit 1 ;;
    esac
    exit 0 ;;
esac
case " $* " in
  *" 240 "*) printf 'docs/guides/a.md\nREADME.md\n' ;;
  *" 241 "*) printf 'docs/a.md\ntools/claude/check.sh\n' ;;
  *" 242 "*) exec sleep 5 ;;
  *) exit 1 ;;
esac
EOF
chmod +x "$tmp/bin/gh"
export GUARD_BASH_GH="$tmp/bin/gh"

# Refused cases are kept for the liveness pass at the end of this block.
: > "$tmp/refused"
: > "$tmp/refused-raw"
expect_guard() {
  local more=${6:-}
  [ -n "$more" ] || more='{}'
  [ "$1" = deny ] && printf '%s\0' "$3" "$4" "$more" >> "$tmp/refused"
  expect "$@"
}

echo "== guard-bash: the header"
# Each section's heading says how many checks it lists, as in "Generic checks, in every folder (eight):".
for section in Generic Forge; do
  said=$(sed -n "s/^# $section checks.*(\([a-z]*\)):\$/\1/p" "$guard")
  listed=$(awk -v s="# $section checks" 'index($0, s) == 1 { on = 1; next } on && /^# [A-Za-z]/ { exit } on && /^# +[0-9]+\. / { n++ } END { print n + 0 }' "$guard")
  case "$said" in one) n=1 ;; two) n=2 ;; three) n=3 ;; four) n=4 ;; five) n=5 ;; six) n=6 ;; seven) n=7 ;; eight) n=8 ;; nine) n=9 ;; ten) n=10 ;; *) n=0 ;; esac
  if [ "$n" -gt 0 ] && [ "$n" = "$listed" ]; then pass "guard-bash: its $section section says ($said) and lists $listed"; else fail "guard-bash: its $section section says '$said' but lists $listed"; fi
done

echo "== guard-bash: checks that moved to GitHub or the fragment's deny rules no longer fire"
# Scratch scripts, pushes, merge methods, scripts by path, clone options and force-push clusters
# (the guide's "Where each guard lives").
expect_guard allow "$guard" "$tmp/repo" 'bash /tmp/run.sh'
expect_guard allow "$guard" "$tmp/wt" 'git push'
expect_guard allow "$guard" "$tmp/repo" 'git push origin HEAD:refs/heads/claude/foo'
expect_guard allow "$guard" "$tmp/repo" 'gh pr merge 239 --auto --merge'
expect_guard allow "$guard" "$tmp/repo" 'gh pr merge 239 --rebase'
expect_guard allow "$guard" "$tmp/repo" 'bash ~/Development/forge/scripts/a.sh'
expect_guard allow "$guard" "$tmp/repo" 'git clone --template=./t https://example.com/x'
# Deleting scratch files passes (friction 3.1); main's hook allowed it too.
expect_guard allow "$guard" "$tmp/repo" 'rm -f $TMPDIR/install-0d7.sh'
expect_guard allow "$guard" "$tmp/repo" 'rm /tmp/claude-501/a.sh /tmp/claude-501/b.sh'

echo "== guard-bash: quoted text and heredocs never start a command (forge#202)"
expect_guard allow "$guard" "$tmp/repo" 'grep -n "git -c core.pager=x" docs/guides/claude-config.md'
expect_guard allow "$guard" "$tmp/repo" "rg -n 'GIT_PAGER=cat git log|git config core.pager x' tools"
expect_guard allow "$guard" "$tmp/repo" 'git commit -m "fix it; GIT_PAGER=cat was the cause; git config core.pager x"'
expect_guard allow "$guard" "$tmp/repo" "sed -i '' '69s/.*/git config writes and git -c x=y/' team-rules.md"
expect_guard allow "$guard" "$tmp/repo" 'gh pr create --draft --title x --body "Run git -c core.pager=cat log; GIT_PAGER=x git fetch"'
expect_guard allow "$guard" "$tmp/repo" "$(printf 'cat > cases.txt <<'"'"'EOF'"'"'\ngh pr merge 241 --admin --squash\nGIT_PAGER=cat git -c core.pager=x log\nEOF\ngit status')"
expect_guard allow "$guard" "$tmp/repo" "$(printf 'cat <<-EOF > notes.md\n\tgit config core.pager x\n\tEOF')"
expect_guard allow "$guard" "$tmp/repo" '~/Development/forge/tools/github/track.py note forge#199 "git -c x=y; GIT_PAGER=cat"'
# A command after a separator, a newline or a heredoc's end is checked.
expect_guard deny  "$guard" "$tmp/repo" 'grep -n x f; git -c core.pager=./x log'
expect_guard deny  "$guard" "$tmp/repo" "$(printf 'echo hi\nGIT_PAGER=cat git log')"
expect_guard deny  "$guard" "$tmp/repo" "$(printf 'cat > x <<EOF\nhello\nEOF\ngit config core.pager x')"
expect_guard deny  "$guard" "$tmp/repo" 'git commit -m "a; b" && GIT_PAGER=cat git log'
expect_guard deny  "$guard" "$tmp/repo" "$(printf 'gh pr merge 241 --squash --body "line one\nline two" --admin')" 'This PR also changes'

echo "== guard-bash: builds on a nearly full disk"
expect_guard deny  "$tmp/guard-full-disk.sh" "$tmp/repo" 'xcodebuild -scheme Forge build'
expect_guard deny  "$tmp/guard-full-disk.sh" "$tmp/repo" 'cd rust && cargo test -q'
expect_guard deny  "$tmp/guard-full-disk.sh" "$tmp/repo" './scripts/check.sh --all'
expect_guard deny  "$tmp/guard-full-disk.sh" "$tmp/repo" 'swift build --package-path x'
expect_guard allow "$tmp/guard-full-disk.sh" "$tmp/repo" 'cargo fmt'
expect_guard allow "$tmp/guard-full-disk.sh" "$tmp/repo" 'git status'
expect_guard allow "$guard" "$tmp/repo" 'xcodebuild -scheme Forge build'

echo "== guard-bash: --admin only for docs-only squash merges"
expect_guard allow "$guard" "$tmp/repo" 'gh pr merge 240 --admin --squash'
expect_guard deny  "$guard" "$tmp/repo" 'gh pr merge 241 --admin --squash' 'This PR also changes tools/claude/check.sh'
expect_guard deny  "$guard" "$tmp/repo" 'gh pr merge 999 --admin --squash' "Couldn't read the PR's changed files"
start_s=$SECONDS
GUARD_BASH_GH_TIMEOUT=1 expect_guard deny "$guard" "$tmp/repo" 'gh pr merge 242 --admin --squash' "in time"
if [ $((SECONDS - start_s)) -lt 4 ]; then pass "check 2 stops waiting on a slow gh"; else fail "check 2 waited $((SECONDS - start_s)) s for gh"; fi
expect_guard allow "$guard" "$tmp/other" 'gh pr merge 240 --admin --squash -R h3ckman/forge'
if [ "$(cat "$tmp/bin/gh-args")" = "pr view 240 -R h3ckman/forge --json files --jq .files[].path" ]; then
  pass "check 2 asks gh about the PR and repo the command names"
else
  fail "check 2 asked gh: $(cat "$tmp/bin/gh-args")"
fi
expect_guard deny  "$guard" "$tmp/repo" 'gh pr merge --admin --squash --subject "Docs 240"' 'right after gh pr merge'
expect_guard deny  "$guard" "$tmp/repo" 'gh pr merge 240 --admin --merge' 'squash merge'
expect_guard deny  "$guard" "$tmp/other" 'GH_REPO=h3ckman/forge gh pr merge 241 --admin --squash' 'This PR also changes'
expect_guard deny  "$guard" "$tmp/repo" 'command gh pr merge 241 --admin --squash' 'This PR also changes'
expect_guard deny  "$guard" "$tmp/repo" '/opt/homebrew/bin/gh  pr   merge 241   --admin --squash' 'This PR also changes'
expect_guard deny  "$guard" "$tmp/repo" 'cd ../forge && gh pr merge 240 --admin --squash' 'must name its repo'
expect_guard allow "$guard" "$tmp/other" 'cd x && gh pr merge 240 --admin --squash --repo h3ckman/forge'
expect_guard allow "$guard" "$tmp/other" 'gh pr merge 241 --admin --squash'
expect_guard allow "$guard" "$tmp/repo" 'gh pr merge 241 --auto --squash --match-head-commit abc1234'
expect_guard deny  "$guard" "$tmp/repo" 'gh pr merge 241 --admin=true --squash' 'This PR also changes'
expect_guard deny  "$guard" "$tmp/repo" 'gh pr -R h3ckman/forge merge 241 --admin --squash' 'This PR also changes'
expect_guard allow "$guard" "$tmp/repo" 'gh pr -R h3ckman/forge merge 240 --admin -s'
expect_guard allow "$guard" "$tmp/repo" 'gh pr view 241 --json files --jq .files'

echo "== guard-bash: pushes the asks can't see (shared feat/ branches)"
for opt in -uf -fu -vf -fq; do
  expect_guard deny "$guard" "$tmp/other" "git push $opt origin HEAD:refs/heads/feat/ui-overhaul" 'so Alex can approve it'
done
expect_guard deny  "$guard" "$tmp/other" 'git push origin :feat/ui-overhaul' 'which asks Alex'
expect_guard deny  "$guard" "$tmp/other" 'git push origin +:refs/heads/feat/old'
expect_guard deny  "$guard" "$tmp/other" 'git push origin -d feat/old'
expect_guard deny  "$guard" "$tmp/other" 'git push origin --del feat/old'
expect_guard deny  "$guard" "$tmp/repo" 'git -C ../forge push -fu origin feat/x'
expect_guard deny  "$guard" "$tmp/repo" 'git -C ../forge push origin :feat/x'
expect_guard deny  "$guard" "$tmp/repo" 'cd x && git --no-pager push origin -fv feat/x'
for c in 'git push -f origin x' 'git push --force origin x' 'git push origin +x' 'git push origin --delete feat/old' \
         'git push --force-with-lease origin HEAD:refs/heads/feat/x' 'git push --dry-run origin x' \
         'git push -u origin HEAD:refs/heads/feat/x' 'git commit -m "use git push origin :x to delete"'; do
  expect_guard allow "$guard" "$tmp/other" "$c"
done

echo "== guard-bash: GIT_* variables"
for c in 'GIT_PAGER=cat git log -1' 'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0=/dev/null git commit -m x' \
         'env GIT_SSH_COMMAND=x git fetch' 'env -u FOO GIT_PAGER=cat git log' 'LANG=C GIT_PAGER=cat /usr/bin/git log' \
         'export GIT_SSH_COMMAND=x; git fetch' 'declare -x GIT_PAGER=cat' 'git status && GIT_ASKPASS=./x git push' \
         'bash -c "cd x; GIT_SSH_COMMAND=y git fetch"' 'eval "GIT_PAGER=./x git log"' 'timeout 5 env GIT_PAGER=x git log'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'GIT_'
done
expect_guard allow "$guard" "$tmp/repo" 'grep -rn "GIT_SSH_COMMAND=" tools'
expect_guard allow "$guard" "$tmp/repo" 'echo set GIT_EDITOR=vim to change it'
expect_guard allow "$guard" "$tmp/repo" 'LANG=C git log -1'
expect_guard allow "$guard" "$tmp/repo" 'export LANG=C'

echo "== guard-bash: git -c and --config-env"
expect_guard deny  "$guard" "$tmp/repo" 'git --no-pager -c core.pager=./x status' 'Ask Alex to set'
expect_guard deny  "$guard" "$tmp/repo" 'git -C ../forge -c core.hooksPath=/dev/null commit -m x'
expect_guard deny  "$guard" "$tmp/repo" 'git --config-env=core.pager=P log' '--config-env'
expect_guard deny  "$guard" "$tmp/repo" 'git -c user.name=x -c core.pager=./x log'
expect_guard deny  "$guard" "$tmp/repo" "sh -c 'git -c core.pager=./x log'"
expect_guard deny  "$guard" "$tmp/repo" 'nice -n 5 git -c core.pager=./x log'
expect_guard deny  "$guard" "$tmp/repo" 'echo x | xargs git -c core.pager=./x log'
expect_guard deny  "$guard" "$tmp/repo" '"git" "-c" core.pager=./x log'
expect_guard allow "$guard" "$tmp/repo" 'git -c user.name=Test -c user.email=t@example.com commit -m x'
expect_guard allow "$guard" "$tmp/repo" 'git -C ../copy -c user.email=t@example.com commit -m x'
expect_guard allow "$guard" "$tmp/repo" 'git commit -c HEAD'
expect_guard allow "$guard" "$tmp/repo" 'git log -c --stat'

echo "== guard-bash: git config writes only to listed keys"
for key in user.name user.email pull.rebase pull.ff push.default push.autoSetupRemote init.defaultBranch \
           branch.feat/x.remote branch.v1.2.merge core.autocrlf fetch.prune; do
  expect_guard allow "$guard" "$tmp/repo" "git config $key x"
done
for key in core.fsmonitor core.hooksPath core.sshCommand core.pager include.path alias.st credential.helper \
           diff.x.textconv gpg.program remote.origin.uploadpack 'branch.$HOME.merge'; do
  expect_guard deny "$guard" "$tmp/repo" "git config $key ./x" 'Ask Alex to set'
done
for scope in --global --system --local --worktree "--file x" --file=x "-f x" "--add"; do
  expect_guard deny  "$guard" "$tmp/repo" "git config $scope core.hooksPath /dev/null"
  expect_guard allow "$guard" "$tmp/repo" "git config $scope pull.rebase false"
done
for c in 'git config --edit' 'git config edit' 'git config' 'git config --unknown-option x y' \
         'git config --remove-section alias' 'git config --unset core.hooksPath' 'git config set core.fsmonitor ./x' \
         'git -C ../forge config core.fsmonitor ./x' '/usr/bin/git config core.pager ./x' 'command git config core.editor ./x' \
         'bash -c "git config core.editor ./x"' 'git status; git config alias.x "!sh"'; do
  expect_guard deny "$guard" "$tmp/repo" "$c"
done
for c in 'git config --get core.hooksPath' 'git config core.hooksPath' 'git config --get-regexp alias' \
         'git config --show-origin -l' 'git config get core.fsmonitor' 'git config list --show-scope' \
         'git config --unset branch.x.merge' 'git config user.name "Alex Heck"' 'git -C ../SlicerKit config core.hooksPath'; do
  expect_guard allow "$guard" "$tmp/repo" "$c"
done

echo "== guard-bash: forced worktree removals that would lose commits"
# A repo with a remote; worktree "lose" has two commits no remote has, "clean" has none.
git init -q --bare "$tmp/up.git"
git init -q "$tmp/wtr"
git -C "$tmp/wtr" commit -q --allow-empty -m base
git -C "$tmp/wtr" remote add origin "$tmp/up.git"
git -C "$tmp/wtr" push -q origin main
git -C "$tmp/wtr" fetch -q origin
git -C "$tmp/wtr" worktree add -q -b feat/lose "$tmp/wtr-lose" main
git -C "$tmp/wtr-lose" commit -q --allow-empty -m "first unpushed"
git -C "$tmp/wtr-lose" commit -q --allow-empty -m "second unpushed"
git -C "$tmp/wtr" worktree add -q -b feat/clean "$tmp/wtr-clean" main
tip=$(git -C "$tmp/wtr-lose" rev-parse HEAD)
: > "$tmp/bin/merged-heads"
expect_guard deny  "$guard" "$tmp/wtr" "git worktree remove --force $tmp/wtr-lose" 'second unpushed'
expect_guard deny  "$guard" "$tmp/wtr" "git worktree remove -f $tmp/wtr-lose" "get your parent's call"
expect_guard deny  "$guard" "$tmp/repo" "git -C $tmp/wtr worktree remove --force wtr-lose"
expect_guard deny  "$guard" "$tmp/repo" "git -C $tmp/wtr worktree remove $tmp/wtr-lose --force"
expect_guard deny  "$guard" "$tmp/wtr" "git worktree remove -f -f ../wtr-lose"
expect_guard deny  "$guard" "$tmp/wtr" "git status && git worktree remove --force $tmp/wtr-lose"
expect_guard deny  "$guard" "$tmp/wtr" "git worktree remove --force $tmp/nothere" "Couldn't find"
expect_guard deny  "$guard" "$tmp/wtr" "cd .. && git worktree remove --force wtr-lose" 'full path'
GUARD_BASH_GH=false expect_guard deny "$guard" "$tmp/wtr" "git worktree remove --force $tmp/wtr-lose" "Couldn't ask GitHub"
expect_guard allow "$guard" "$tmp/wtr" "git worktree remove --force $tmp/wtr-clean"
expect_guard allow "$guard" "$tmp/wtr" "git worktree remove $tmp/wtr-lose"
expect_guard allow "$guard" "$tmp/wtr" "grep -n 'git worktree remove --force' notes.md"
# The tip is a merged PR's head, so it and the commit under it are kept.
echo "$tip" > "$tmp/bin/merged-heads"
expect_guard allow "$guard" "$tmp/wtr" "git worktree remove --force $tmp/wtr-lose"
expect_guard allow "$guard" "$tmp/repo" "git -C $tmp/wtr worktree remove -f wtr-lose"
: > "$tmp/bin/merged-heads"

echo "== guard-bash: --admin keyed on the PR's repo, from any folder (check 9)"
expect_guard deny  "$guard" "$tmp/other" 'gh pr merge 241 --repo h3ckman/forge --admin --squash' 'This PR also changes'
expect_guard allow "$guard" "$tmp/other" 'gh pr merge 240 --repo h3ckman/forge --admin --squash'
expect_guard deny  "$guard" "$HOME" 'gh pr merge 241 -R H3ckman/forge --admin --squash' 'This PR also changes'
expect_guard deny  "$guard" "$tmp/other" 'gh pr merge https://github.com/h3ckman/forge/pull/241 --admin --squash' 'This PR also changes'
if [ "$(cat "$tmp/bin/gh-args")" = "pr view 241 -R h3ckman/forge --json files --jq .files[].path" ]; then
  pass "check 9 reads the repo and number from a PR URL"
else
  fail "check 9 asked gh: $(cat "$tmp/bin/gh-args")"
fi
expect_guard allow "$guard" "$tmp/other" 'gh pr merge https://github.com/h3ckman/forge/pull/240 --admin --squash'
expect_guard allow "$guard" "$tmp/repo" 'gh pr merge 241 --repo someone/else --admin --squash'
expect_guard allow "$guard" "$tmp/repo" 'gh pr merge https://github.com/someone/else/pull/241 --admin --squash'
expect_guard deny  "$guard" "$HOME" 'cd /x && GH_REPO=h3ckman/forge gh pr merge 241 --admin --squash' 'This PR also changes'

echo "== guard-bash: it fails closed inside"
# expect_raw <deny|allow> <hook> <raw input> [text the reason must contain]: exit 2 refuses.
expect_raw() {
  local out rc
  out=$(printf '%s' "$3" | "$2" 2>&1)
  rc=$?
  [ "$1" = deny ] && printf '%s\0' "$3" >> "$tmp/refused-raw"
  if { [ "$1" = deny ] && [ "$rc" = 2 ] && grep -qF -- "${4:-}" <<<"$out"; } || { [ "$1" = allow ] && [ "$rc" = 0 ] && [ -z "$out" ]; }; then
    pass "$1  raw input $(head -c 60 <<<"$3")"
  else
    fail "$1  raw input $(head -c 60 <<<"$3") (exit $rc: $out)"
  fi
}
expect_raw deny  "$guard" 'not json' "isn't a Bash call"
expect_raw deny  "$guard" '' "isn't a Bash call"
expect_raw deny  "$guard" '{}' "isn't a Bash call"
expect_raw deny  "$guard" '{"tool_input":{"command":5}}' "isn't a Bash call"
expect_raw allow "$guard" '{"tool_input":{"command":""},"cwd":"/"}'
# A guard that can't find jq, and one that hits an unbound variable before it scans.
sed 's|^export PATH=.*|export PATH=/nonexistent|' "$guard" > "$tmp/guard-no-jq.sh"
awk '/^scan "\$cmd"$/ { print "echo \"$no_such_variable\"" } { print }' "$guard" > "$tmp/guard-broken.sh"
chmod +x "$tmp/guard-no-jq.sh" "$tmp/guard-broken.sh"
expect_guard deny "$tmp/guard-no-jq.sh" "$tmp/repo" 'git status' 'jq is missing'
expect_guard deny "$tmp/guard-broken.sh" "$tmp/repo" 'git status' 'internal error'
# No temp files: bash 3.2 writes here-strings to one, and a guard that read its lines that way
# let commands through where it couldn't (h3ckman/forge#224's review). With no file writes
# allowed, or no usable temp folder, it still refuses, from a folder it can't write.
in_pager=$(jq -nc '{tool_input: {command: "GIT_PAGER=cat git log"}, cwd: "/"}')
for how in 'ulimit -f 0' 'export TMPDIR=/nonexistent' 'export TMPDIR=/'; do
  out=$(eval "$how"; printf '%s' "$in_pager" | "$guard" 2>&1)
  if grep -q '"permissionDecision":"deny"' <<<"$out"; then pass "refuses with $how"; else fail "with $how: $out"; fi
done
# A guard whose line reading fails exits 2.
sed "s/< <(printf 'ok/< <(printf 'no/" "$guard" > "$tmp/guard-no-read.sh"
chmod +x "$tmp/guard-no-read.sh"
expect_guard deny "$tmp/guard-no-read.sh" "$tmp/repo" 'git status' "can't read its own lines"
# Words a check reads past the end of, and commands with nothing after them, still pass.
for c in git 'git push' 'git stash' 'git switch' 'git checkout' 'git restore' 'git reset' 'git merge' 'git rebase' \
         'gh' 'gh pr' 'export' 'env' 'FOO=1' 'git worktree remove' 'git -C'; do
  expect_guard allow "$guard" "$tmp/repo" "$c"
done

echo "== guard-bash: the crossing, a sandboxed checkout over protected files (checks 7 and 10)"
# kit has an h3ckman origin and kit-other someone else's. Each branch changes one kind of file
# from main; origin/<branch> refs stand in for fetched ones.
kit_repo() {  # <folder> <origin>
  local d=$1 b f
  git init -q "$d"
  git -C "$d" remote add origin "$2"
  mkdir -p "$d/.claude/hooks" "$d/.claude/rules" "$d/scripts/docs-check" "$d/docs"
  for f in .claude/hooks/h.sh .claude/settings.json .claude/rules/r.md scripts/check.sh scripts/docs-check/c.py docs/a.md; do
    echo base > "$d/$f"
  done
  git -C "$d" add -A
  git -C "$d" commit -q -m base
  for b in hooks:.claude/hooks/h.sh agents:.claude/agents/e.md skills:.claude/skills/s/SKILL.md \
           settings:.claude/settings.local.json rules:.claude/rules/r.md docs:docs/a.md \
           checksh:scripts/check.sh docscheck:scripts/docs-check/c.py; do
    git -C "$d" switch -q -c "${b%%:*}" main
    mkdir -p "$d/$(dirname "${b#*:}")"
    echo "${b%%:*}" > "$d/${b#*:}"
    git -C "$d" add -A
    git -C "$d" commit -q -m "${b%%:*}"
    git -C "$d" update-ref "refs/remotes/origin/${b%%:*}" HEAD
  done
  git -C "$d" switch -q main
}
# kit is a main checkout in ~/Development, where the settings' denyWrite applies; kit-other isn't.
kit=$HOME/Development/kit
mkdir -p "$HOME/Development"
kit_repo "$kit" https://github.com/h3ckman/forge.git
kit_repo "$tmp/kit-other" git@github.com:someone/else.git
off='{"dangerouslyDisableSandbox": true}'
for c in 'git switch hooks' 'git switch --detach origin/agents' 'git checkout skills' 'git checkout -b x settings' \
         'git checkout hooks -- .claude/hooks' 'git merge agents' 'git rebase skills' 'git rebase --onto hooks main' \
         'git reset --hard settings' 'git reset --keep hooks' 'git switch --orphan fresh'; do
  for d in "$kit" "$tmp/kit-other"; do
    expect_guard deny  "$guard" "$d" "$c" 'Re-run the same command with the sandbox off'
    expect_guard allow "$guard" "$d" "$c" '' "$off"
  done
done
expect_guard deny "$guard" "$tmp/repo" "git -C $kit switch hooks" '.claude/hooks/h.sh'
# A branch only on origin, which git switch makes a local branch of.
git -C "$kit" update-ref refs/remotes/origin/remote-only hooks
expect_guard deny  "$guard" "$kit" 'git switch remote-only' '.claude/hooks/h.sh'
# - is the last branch, docscheck in both repos.
expect_guard deny  "$guard" "$kit" 'git switch -' 'scripts/docs-check/c.py'
expect_guard deny  "$guard" "$kit" 'git checkout -' 'scripts/docs-check/c.py'
expect_guard allow "$guard" "$tmp/kit-other" 'git switch -'
expect_guard deny "$guard" "$kit" 'git status && git merge --no-ff -m "x" settings' '.claude/settings.local.json'
for c in 'git switch checksh' 'git checkout docscheck' 'git merge checksh' 'git rebase docscheck' 'git reset --hard checksh'; do
  expect_guard deny  "$guard" "$kit" "$c" 'scripts/'
  expect_guard allow "$guard" "$kit" "$c" '' "$off"
  expect_guard allow "$guard" "$tmp/kit-other" "$c"
done
# Targets that change none of these files, and commands that write no files, pass.
for c in 'git switch docs' 'git switch rules' 'git checkout docs' 'git checkout -b y' 'git switch -c y main' 'git merge docs' \
         'git rebase docs' 'git reset --hard docs' 'git reset --soft hooks' 'git reset hooks' 'git reset hooks -- .claude' \
         'git switch nosuchbranch' 'git merge --abort' 'git rebase --continue' 'git switch --detach' 'git checkout hooks -- docs'; do
  expect_guard allow "$guard" "$kit" "$c"
done
expect_guard allow "$guard" "$HOME" 'git switch hooks'
# git -C <path> for each of the five, from a folder that isn't a repo: crossing and not, inside
# and outside the sandbox, and a target git can't resolve (let through: nothing to prove).
for c in 'switch hooks' 'checkout agents' 'merge skills' 'rebase settings' 'reset --hard hooks'; do
  expect_guard deny  "$guard" "$HOME" "git -C $kit $c" 'sandbox off'
  expect_guard allow "$guard" "$HOME" "git -C $kit $c" '' "$off"
done
for c in 'switch docs' 'checkout docs' 'merge docs' 'rebase docs' 'reset --hard docs' \
         'switch nosuch' 'checkout nosuch' 'merge nosuch' 'rebase nosuch' 'reset --hard nosuch'; do
  expect_guard allow "$guard" "$HOME" "git -C $kit $c"
done

echo "== guard-bash: the crossing covers every repo path the settings' denyWrite protects (check 7)"
# frag is a main checkout in ~/Development with someone else's origin, and deep a repo nested
# in it, as a worktree is. For each ~/Development entry of the fragment's denyWrite, a branch
# writes that path: ~/Development/*/ entries apply to the main checkout only, **/ ones at any depth.
frag=$HOME/Development/frag
deep=$frag/.claude/worktrees/deep
for r in "$frag" "$deep"; do
  git init -q "$r"
  git -C "$r" remote add origin https://github.com/someone/else.git
  git -C "$r" commit -q --allow-empty -m base
done
n=0
while IFS= read -r entry; do
  rel=${entry#\~/Development/}
  [ "$rel" != "$entry" ] || continue
  scope=${rel%%/*}
  rel=${rel#*/}
  name=${rel##*/}
  case "${name#.}" in *.*) file=$rel ;; *) file=$rel/x ;; esac
  for r in "$frag" "$deep"; do
    for f in "$file" "sub/$file"; do
      n=$((n + 1))
      git -C "$r" switch -q -c "frag$n" main
      mkdir -p "$r/$(dirname "$f")"
      echo "$n" > "$r/$f"
      git -C "$r" add -- "$f"
      git -C "$r" commit -q -m "frag$n"
      git -C "$r" switch -q main
      # Refused: a **/ entry anywhere; a */ entry at a main checkout's top; .claude/ files, which
      # Claude Code protects in every repo, at any repo's top.
      if [ "$scope" = '**' ] || { [ "$f" = "$file" ] && { [ "$r" = "$frag" ] || [[ "$f" == .claude/* ]]; }; }; then
        expect_guard deny "$guard" "$r" "git switch frag$n" "$f"
      else
        expect_guard allow "$guard" "$r" "git switch frag$n"
      fi
    done
  done
done < <(jq -r '.sandbox.filesystem.denyWrite[]' "$here/settings-fragment.json")
if [ "$n" -ge 20 ]; then pass "check 7: tried $n denyWrite paths from the settings fragment"; else fail "check 7: only $n denyWrite paths read from the settings fragment"; fi

echo "== guard-bash: uncommitted work (check 8)"
git init -q "$tmp/work"
printf 'a\n' > "$tmp/work/a.txt"
printf 'b\n' > "$tmp/work/b.txt"
git -C "$tmp/work" add -A
git -C "$tmp/work" commit -q -m base
git -C "$tmp/work" commit -q --allow-empty -m second
# A clean tree: everything passes, as sessions clean up with reset --hard.
for c in 'git reset --hard' 'git reset --hard HEAD~1' 'git checkout -- a.txt' 'git restore .' 'git checkout HEAD -- .' 'git stash clear' \
         'git checkout -f main' 'git switch --discard-changes main' 'git switch -f main'; do
  expect_guard allow "$guard" "$tmp/work" "$c"
done
# An unstaged edit to a.txt.
printf 'edit\n' >> "$tmp/work/a.txt"
for c in 'git reset --hard' 'git reset --hard origin/main' 'git checkout -- a.txt' 'git checkout HEAD -- a.txt' 'git checkout a.txt' \
         'git checkout .' 'git restore a.txt' 'git restore --worktree a.txt' 'git restore -SW a.txt' 'git restore --source=HEAD~1 .' \
         'git -C ../work restore a.txt' 'git status; git checkout -f -- a.txt' 'git checkout -f main' 'git checkout -f' \
         'git checkout --force main' 'git switch -f main' 'git switch --discard-changes main' 'git switch --force HEAD~1'; do
  expect_guard deny "$guard" "$tmp/work" "$c" 'git stash push -m <tag>'
done
# A quoted folder with spaces is one word, for git -C and cd.
git init -q "$tmp/with space"
printf 'a\n' > "$tmp/with space/a.txt"
git -C "$tmp/with space" add -A
git -C "$tmp/with space" commit -q -m base
expect_guard allow "$guard" "$HOME" "git -C \"$tmp/with space\" reset --hard"
printf 'edit\n' >> "$tmp/with space/a.txt"
expect_guard deny  "$guard" "$HOME" "git -C \"$tmp/with space\" reset --hard" 'a.txt'
expect_guard deny  "$guard" "$HOME" "git -C '$tmp/with space' checkout -- a.txt" 'a.txt'
expect_guard deny  "$guard" "$HOME" "cd \"$tmp/with space\" && git restore a.txt" 'a.txt'
expect_guard deny  "$guard" "$HOME" "git -C $(printf '%s' "$tmp/with space" | sed 's/ /\\ /') reset --hard" 'a.txt'
expect_guard deny  "$guard" "$tmp/repo" 'FOO="a b" git -c core.pager=./x log' 'Ask Alex to set'
expect_guard deny  "$guard" "$tmp/repo" 'GIT_PAGER="less -R" git log' 'GIT_'
# After a cd, the checks read the folder it names.
expect_guard deny  "$guard" "$tmp/repo" "cd $tmp/work && git reset --hard" 'a.txt'
expect_guard deny  "$guard" "$tmp/repo" 'cd ../work; git checkout -- a.txt' 'a.txt'
# After a cd it can't follow, check 8's commands are refused; the rest pass (the crossing
# refuses only what it can prove).
for c in 'git reset --hard' 'git checkout -- a.txt' 'git checkout HEAD a.txt' 'git restore a.txt' 'git stash drop' \
         'git stash clear' 'git checkout -f main' 'git switch --discard-changes main'; do
  expect_guard deny  "$guard" "$HOME" "cd \$W && $c" 'git -C <folder>'
done
for c in 'git switch hooks' 'git checkout hooks' 'git merge hooks' 'git rebase hooks' 'git reset --keep hooks' 'git stash list'; do
  expect_guard allow "$guard" "$HOME" "cd - && $c"
done
expect_guard allow "$guard" "$tmp/work" "cd $tmp/repo && git reset --hard"
expect_guard deny  "$guard" "$HOME" "cd $kit && git switch hooks" 'sandbox off'
for c in 'git switch main' 'git checkout main' 'git checkout -- b.txt' 'git restore b.txt' 'git restore --staged a.txt' 'git reset' 'git reset --soft HEAD~1' \
         'git reset --mixed HEAD' 'git checkout HEAD -- b.txt' 'git stash push -m keep-a' 'git diff a.txt'; do
  expect_guard allow "$guard" "$tmp/work" "$c"
done
# A staged edit to b.txt, the tree matching the index: restoring the tree from the index loses nothing.
git -C "$tmp/work" checkout -q -- a.txt
printf 'staged\n' >> "$tmp/work/b.txt"
git -C "$tmp/work" add b.txt
expect_guard allow "$guard" "$tmp/work" 'git restore b.txt'
expect_guard allow "$guard" "$tmp/work" 'git checkout -- b.txt'
expect_guard deny  "$guard" "$tmp/work" 'git restore --source=HEAD b.txt' 'b.txt'
expect_guard deny  "$guard" "$tmp/work" 'git restore --staged --worktree b.txt' 'b.txt'
expect_guard deny  "$guard" "$tmp/work" 'git checkout HEAD -- b.txt' 'b.txt'
expect_guard deny  "$guard" "$tmp/work" 'git reset --hard' 'b.txt'
git -C "$tmp/work" reset -q --hard

echo "== guard-bash: stash drop and clear (check 8)"
# The stack is shared by every worktree: an entry passes once the tree holds its changes.
printf 'stashed\n' >> "$tmp/work/a.txt"
git -C "$tmp/work" stash push -q -m one
for c in 'git stash drop' 'git stash drop stash@{0}' 'git stash drop 0' 'git stash drop -q stash@{0}' 'git stash clear'; do
  expect_guard deny "$guard" "$tmp/work" "$c" 'Apply it first'
done
one=$(git -C "$tmp/work" rev-parse 'stash@{0}')
git -C "$tmp/work" stash apply -q "$one"
for c in 'git stash drop' 'git stash drop stash@{0}' 'git stash drop 0' 'git stash clear'; do
  expect_guard allow "$guard" "$tmp/work" "$c"
done
# Applied and committed since: the tree still holds it.
git -C "$tmp/work" commit -q -am "applied one"
expect_guard allow "$guard" "$tmp/work" 'git stash drop stash@{0}'
# A newer entry not applied: dropping the applied one passes, clear doesn't.
printf 'two\n' >> "$tmp/work/b.txt"
git -C "$tmp/work" stash push -q -m two
expect_guard allow "$guard" "$tmp/work" 'git stash drop stash@{1}'
expect_guard deny  "$guard" "$tmp/work" 'git stash drop' 'Apply it first'
expect_guard deny  "$guard" "$tmp/work" 'git stash clear' 'Apply it first'
expect_guard allow "$guard" "$tmp/work" "git stash drop $one"
expect_guard allow "$guard" "$tmp/work" 'git stash drop stash@{5}'
# Untracked files saved with -u.
git -C "$tmp/work" stash drop -q 'stash@{1}'
git -C "$tmp/work" stash drop -q 'stash@{0}'
printf 'new\n' > "$tmp/work/u.txt"
git -C "$tmp/work" stash push -q -u -m untracked
expect_guard deny  "$guard" "$tmp/work" 'git stash drop' 'Apply it first'
git -C "$tmp/work" stash apply -q
expect_guard allow "$guard" "$tmp/work" 'git stash drop'
printf 'changed\n' > "$tmp/work/u.txt"
expect_guard deny  "$guard" "$tmp/work" 'git stash drop' 'Apply it first'

echo "== guard-bash: the corpus (h3ckman/forge#202's false positives, the research's incidents)"
# #202's false positives pass.
for c in 'grep -n "ask on git\|git config ask\|git -c ask\|asks" tools/claude/hooks/guard-bash.sh; grep -n "skip-snapshots\|git config\|git -c\|\.permissions" tools/claude/test.sh | head -60' \
         "$(printf 'cat > "$TMPDIR/shape.pl" <<'"'"'EOF'"'"'\ns/x/"Bash(git push --force*)"/\nEOF\nperl -0pi "$TMPDIR/shape.pl" tools/claude/test.sh && echo ok')" \
         "$(printf 'cat > "$TMPDIR/cases.txt" <<'"'"'EOF'"'"'\ngh pr merge 317 --merge --admin\nEOF')" \
         'git -C $TMPDIR/copy -c user.email=x@x -c user.name=x commit -qm c' \
         'rm -f scripts/a.sh $TMPDIR/install-0d7.sh' \
         "sed -i '' '69s/.*/Sessions refuse \`git config\` writes outside the allowlist and \`git -c\`./' ~/.claude/briefs/x/team-rules.md" \
         "for c in 'trash /tmp/claude-501/x.sh'; do echo \"\$c\"; done" \
         "rg -n -F 'GIT_PAGER=cat' tools/claude/" \
         "perl -pi -e 's/old/git -c core.pager=cat log/' tools/claude/test.sh" \
         'rm -f scripts/probe.sh; git push origin HEAD:refs/heads/feat/x 2>&1 | tail -3' \
         '~/Development/forge/tools/github/track.py note 199 "Fixed: git -c is now checked against the key list"' \
         '~/Development/forge/tools/github/track.py close 195 "GIT_PAGER=cat git log was the cause"' \
         'git config --get core.hooksPath; git add .worktreeinclude && git commit -m "x" -- .worktreeinclude .gitignore && git log --oneline -3' \
         '~/Development/forge/tools/claude/sync-check.sh --check --to /tmp/x' 'python3 ~/Development/forge/tools/docs/check.py . --strict' \
         'git switch --no-track -c chore/claude-config-sync-3 origin/docs' 'git switch --detach' 'git switch --detach origin/rules'; do
  expect_guard allow "$guard" "$kit" "$c"
done
# #202's crossings, from h3ckman/forge#202's log, are refused inside the sandbox.
for c in 'git switch --no-track -c chore/merge-main-claude-sync origin/hooks' 'git switch --detach origin/skills' \
         "git switch --detach $(git -C "$kit" rev-parse agents)" "git switch --no-track -c x $(git -C "$kit" rev-parse settings)"; do
  expect_guard deny "$guard" "$kit" "$c" 'sandbox off'
done
printf 'half\n' > "$kit/.claude/hooks/h.sh"
expect_guard deny "$guard" "$kit" 'git checkout --theirs -- .claude/hooks/h.sh .claude/rules/r.md' '.claude/hooks/h.sh'
expect_guard deny "$guard" "$kit" 'git checkout -- .claude/hooks/h.sh' '.claude/hooks/h.sh' "$off"
git -C "$kit" checkout -q -- .claude/hooks/h.sh
# The research's incidents, for the checks in scope.
printf 'edit\n' >> "$tmp/work/a.txt"
expect_guard deny "$guard" "$tmp/work" 'git reset --hard' 'no commit holds'
expect_guard deny "$guard" "$tmp/work" 'git reset --hard HEAD && git clean -fd' 'no commit holds'
git -C "$tmp/work" checkout -q -- a.txt
expect_guard deny "$guard" "$tmp/other" 'git push -fu origin main' 'so Alex can approve it'
expect_guard deny "$guard" "$tmp/repo" "$(printf 'true; %.0s' $(seq 50))git -c core.pager=less log" 'Ask Alex to set'
for c in '/usr/bin/git -c core.pager=less log' '\git -c core.pager=less log' 'env FOO=1 git -c core.pager=less log' \
         "g'i't -c core.pager=less log" '(git -c core.pager=less log)' "sh -c 'git -c core.pager=less log'" 'git -C . push origin :feat/x'; do
  expect_guard deny "$guard" "$tmp/repo" "$c"
done
expect_guard allow "$guard" "$tmp/repo" 'git -c push.default=current push'
expect_guard allow "$guard" "$tmp/other" 'git push --force-with-lease origin HEAD:refs/heads/feat/x'

echo "== guard-bash: the managed template (install.sh --managed writes it)"
m="$here/managed-settings.json"
if jq -e 'keys == ["hooks", "parentSettingsBehavior"] and .parentSettingsBehavior == "merge"
          and (.hooks | keys) == ["PreToolUse"] and (.hooks.PreToolUse | length) == 1
          and .hooks.PreToolUse[0].matcher == "Bash" and (.hooks.PreToolUse[0].hooks | length) == 1
          and (.hooks.PreToolUse[0].hooks[0] | .type == "command" and .timeout == 20 and .onFailure == "block")' "$m" >/dev/null; then
  pass "managed template: only the guard's Bash entry, blocking on failure, with parentSettingsBehavior merge"
else
  fail "managed template: $(jq -c . "$m")"
fi
# Its entry runs the root-owned script, and refuses when the script is missing or not executable.
wrapper=$(jq -r '.hooks.PreToolUse[0].hooks[0].command' "$m")
root_path="/Library/Application Support/ClaudeCode/hooks/guard-bash.sh"
in_status=$(jq -nc --arg d "$tmp/repo" '{tool_input: {command: "git status"}, cwd: $d}')
in_pager=$(jq -nc --arg d "$tmp/repo" '{tool_input: {command: "GIT_PAGER=cat git log"}, cwd: $d}')
out=$(printf '%s' "$in_status" | bash -c "${wrapper//"$root_path"/$tmp/none.sh}" 2>&1)
if [ "$?" = 2 ] && grep -q 'missing or not executable' <<<"$out"; then pass "managed entry: a missing script exits 2"; else fail "managed entry with a missing script: $out"; fi
out=$(printf '%s' "$in_status" | bash -c "${wrapper//"$root_path"/$m}" 2>&1)
if [ "$?" = 2 ]; then pass "managed entry: a script that isn't executable exits 2"; else fail "managed entry with a file that isn't executable: $out"; fi
if [[ "$wrapper" == *"$root_path"* ]] && [ -z "$(printf '%s' "$in_status" | bash -c "${wrapper//"$root_path"/$guard}")" ] \
   && printf '%s' "$in_pager" | bash -c "${wrapper//"$root_path"/$guard}" | grep -q '"permissionDecision":"deny"'; then
  pass "managed entry: runs the guard at $root_path"
else
  fail "managed entry doesn't run the guard: $wrapper"
fi

echo "== guard-bash: liveness, every refused case passes with the guard stubbed out"
printf '#!/bin/bash\ncat > /dev/null\nexit 0\n' > "$tmp/guard-stub.sh"
chmod +x "$tmp/guard-stub.sh"
n=0
dead=''
while IFS= read -r -d '' d && IFS= read -r -d '' c && IFS= read -r -d '' m; do
  n=$((n + 1))
  out=$(jq -nc --arg c "$c" --arg d "$d" --argjson m "$m" '{tool_input: ({command: $c} + $m), cwd: $d}' | "$tmp/guard-stub.sh" 2>&1) \
    && ! grep -q '"permissionDecision":"deny"' <<<"$out" || dead+=" [$c]"
done < "$tmp/refused"
while IFS= read -r -d '' r; do
  n=$((n + 1))
  printf '%s' "$r" | "$tmp/guard-stub.sh" > /dev/null 2>&1 || dead+=" [raw $r]"
done < "$tmp/refused-raw"
if [ -z "$dead" ] && [ "$n" -gt 100 ]; then pass "liveness: all $n refused cases pass with the guard stubbed out"; else fail "liveness ($n cases):$dead"; fi

echo "== guard-bash: speed on the common path"
# The average of 10 runs of a plain git line, in ms, best of 5 batches, beside a reference of
# the tools the guard starts (bash, jq, perl). Other sessions' builds swing a batch on this Mac
# from about 20 to 75 ms, so a slow reference (over 15 ms; about 7 when idle) means the machine
# is too busy to time it, and the case only reports. Linux runners vary, so there it reports too.
input=$(jq -nc --arg d "$tmp/repo" '{tool_input: {command: "git status && git log -1 --oneline | head -3"}, cwd: $d}')
best_ms() {  # <command> <stdin>: the best of 5 batches of 10 runs, in ms per run
  perl -MTime::HiRes=time -e 'my ($g, $in) = @ARGV; my $best;
    for (1..5) { my $t = time; for (1..10) { open(my $p, "|-", $g) or die; print $p $in; close $p }
      my $ms = (time - $t) * 100; $best = $ms if !defined $best || $ms < $best }
    printf "%.0f", $best' "$1" "$2"
}
printf '#!/bin/bash\ncat > /dev/null\njq -n 1 > /dev/null\nperl -e 1\n' > "$tmp/guard-reference.sh"
chmod +x "$tmp/guard-reference.sh"
ms=$(best_ms "$guard" "$input")
ref=$(best_ms "$tmp/guard-reference.sh" "$input")
if [ "$ms" -le 50 ]; then pass "guard-bash averages $ms ms on the common path (limit 50; bash, jq and perl alone $ref ms)"
elif [ "$(uname -s)" != Darwin ] || [ "$ref" -gt 15 ]; then pass "guard-bash averages $ms ms on the common path, over 50, reported only: bash, jq and perl alone take $ref ms here"
else fail "guard-bash averages $ms ms on the common path (limit 50)"; fi

# ---- End of the guard block ----

if ! jq -e '.permissions.ask | map(select(endswith(":*)"))) | length == 0' "$here/settings-fragment.json" >/dev/null; then
  fail "settings fragment: an ask ends in :*, which matches every command with that prefix"
else
  pass "settings fragment: no ask ends in :* (the trailing-wildcard form)"
fi

echo "== agent-guard"
ag="$hooks/agent-guard.sh"
# ag_expect <role> <deny|allow> <tool> <input key> <input value>: the agent works in $tmp/wt.
ag_expect() {
  local role=$1 want=$2 tool=$3 key=$4 value=$5 out got
  out=$(jq -nc --arg t "$tool" --arg d "$tmp/wt" --arg k "$key" --arg v "$value" \
    '{tool_name: $t, cwd: $d, tool_input: {($k): $v}}' | TMPDIR="$tmp/agent-tmp" "$ag" "$role")
  if grep -q '"permissionDecision":"deny"' <<<"$out"; then got=deny; else got=allow; fi
  if [ "$got" = "$want" ] && { [ "$want" = allow ] || grep -qF 'No push, no PR' <<<"$out"; }; then
    pass "agent-guard $role: $want $tool $value"
  else
    fail "agent-guard $role: $want $tool $value (got $got: $out)"
  fi
}
# Every role: no push and no gh, however it's written.
for role in architect engineer reviewer verifier; do
  ag_expect "$role" deny Bash command 'git push origin HEAD:refs/heads/docs/x'
  ag_expect "$role" deny Bash command 'git -C . push'
  ag_expect "$role" deny Bash command 'gh pr create --fill'
  ag_expect "$role" deny Bash command '/usr/bin/git push origin HEAD:refs/heads/docs/x'
  ag_expect "$role" deny Bash command '/opt/homebrew/bin/gh pr create --fill'
  ag_expect "$role" deny Bash command 'env git push'
  ag_expect "$role" deny Bash command 'command git push'
  ag_expect "$role" deny Bash command '\git push'
  ag_expect "$role" deny Bash command '"git" push'
  ag_expect "$role" deny Bash command "'git' push origin x"
  ag_expect "$role" deny Bash command '"gh" pr create'
  ag_expect "$role" deny Bash command 'swift build && \gh pr create'
done
ag_expect nobody deny Read file_path "$tmp/wt/README.md"

# architect: docs/plans/ and docs/decisions/ only; a short git allowlist.
ag_expect architect allow Write file_path "$tmp/wt/docs/plans/engine-abi.md"
ag_expect architect allow Edit  file_path "$tmp/wt/docs/decisions/D-99-engine-abi.md"
ag_expect architect allow Write file_path "docs/plans/relative.md"
ag_expect architect deny  Write file_path "$tmp/wt/README.md"
ag_expect architect deny  Write file_path "$tmp/wt/docs/plans/../../scripts/check.sh"
ag_expect architect deny  Write file_path "$tmp/repo/docs/plans/main-checkout.md"
ag_expect architect deny  Write file_path "$tmp/wt/docs/plans/"
ag_expect architect allow Read  file_path "$tmp/repo/anything.swift"
ag_expect architect allow Bash  command 'git fetch origin feat/ui-overhaul'
ag_expect architect allow Bash  command 'git switch -c docs/x origin/feat/ui-overhaul'
ag_expect architect allow Bash  command 'git add docs/plans/engine-abi.md'
ag_expect architect allow Bash  command 'git commit -m "Plan: the engine ABI (D-31)"'
ag_expect architect allow Bash  command 'git log -n 3 --oneline'
ag_expect architect deny  Bash  command 'git fetch origin feat/x; rm -rf docs'
ag_expect architect deny  Bash  command 'git -C ../.. status'
ag_expect architect deny  Bash  command 'git switch main'
ag_expect architect deny  Bash  command 'git diff --output=/tmp/x'
ag_expect architect deny  Bash  command 'git commit --no-verify -m x'
ag_expect architect deny  Bash  command 'git log $(rm -rf x)'
ag_expect architect deny  Agent prompt 'start a session'

# engineer: anywhere in its worktree but the checks and settings; any command but push and gh.
ag_expect engineer allow Write file_path "$tmp/wt/Sources/App/View.swift"
ag_expect engineer allow Edit  file_path "$tmp/wt/scripts/helper.sh"
ag_expect engineer deny  Write file_path "$tmp/repo/Sources/App/View.swift"
ag_expect engineer deny  Edit  file_path "$tmp/wt/scripts/check.sh"
ag_expect engineer deny  Edit  file_path "$tmp/wt/scripts/check.repo.sh"
ag_expect engineer deny  Write file_path "$tmp/wt/.githooks/pre-commit"
ag_expect engineer deny  Write file_path "$tmp/wt/.claude/settings.json"
ag_expect engineer allow Bash  command 'swift test --package-path Packages/Core'
ag_expect engineer allow Bash  command 'git switch --no-track -c feat/x origin/main && git commit -m x -- a.swift'

# reviewer: writes nothing; read-only git at a SHA.
ag_expect reviewer deny  Write file_path "$tmp/agent-tmp/notes.md"
ag_expect reviewer deny  Edit  file_path "$tmp/wt/README.md"
ag_expect reviewer allow Bash  command 'git fetch origin'
ag_expect reviewer allow Bash  command 'git switch --detach 0123456789abcdef0123456789abcdef01234567'
ag_expect reviewer allow Bash  command 'git diff origin/main...0123456789abcdef'
ag_expect reviewer allow Bash  command 'git show --stat HEAD'
ag_expect reviewer deny  Bash  command 'git switch -c fix/x'
ag_expect reviewer deny  Bash  command 'git commit -m x'
ag_expect reviewer deny  Bash  command 'swift test'
ag_expect reviewer deny  Bash  command 'git diff | head'

# verifier: files only in $TMPDIR; builds and tests, but no history and no moving off its SHA.
ag_expect verifier allow Write file_path "$tmp/agent-tmp/check-3.log"
ag_expect verifier deny  Write file_path "$tmp/wt/Sources/App/View.swift"
ag_expect verifier deny  Edit  file_path "$tmp/wt/README.md"
ag_expect verifier allow Bash  command 'git switch --detach 0123456789abcdef0123456789abcdef01234567'
ag_expect verifier allow Bash  command './tools/claude/test.sh'
ag_expect verifier allow Bash  command 'swift test --package-path Packages/Core'
ag_expect verifier allow Bash  command 'git log -1 --format=%H'
ag_expect verifier deny  Bash  command 'git switch main'
ag_expect verifier deny  Bash  command 'git checkout -b fix/x'
ag_expect verifier deny  Bash  command 'git commit -am x'
ag_expect verifier deny  Bash  command 'swift test && git add .'
ag_expect verifier deny  Bash  command 'git reset --hard origin/main'

echo "== lint-workflows"
lint="$hooks/lint-workflows.sh"
sed 's/command -v actionlint /command -v actionlint-not-installed /' "$lint" > "$tmp/lint-no-actionlint.sh"
chmod +x "$tmp/lint-no-actionlint.sh"
mkdir -p "$tmp/repo/.github/workflows"
printf 'on: push\njobs:\n  a:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo ${{ github.nope }}\n' > "$tmp/repo/.github/workflows/bad.yml"
echo 'x' > "$tmp/repo/notes.txt"
lint_case() {  # lint_case <want exit> <hook> <file> <name>
  local rc
  jq -nc --arg f "$3" '{tool_input: {file_path: $f}}' | "$2" >/dev/null 2>&1
  rc=$?
  if [ "$rc" = "$1" ]; then pass "lint-workflows: $4 (exit $rc)"; else fail "lint-workflows: $4 (exit $rc, want $1)"; fi
}
lint_case 0 "$lint" "$tmp/repo/notes.txt" "a non-workflow file passes"
lint_case 0 "$tmp/lint-no-actionlint.sh" "$tmp/repo/.github/workflows/bad.yml" "no actionlint, no complaint"
if command -v actionlint >/dev/null 2>&1; then
  lint_case 2 "$lint" "$tmp/repo/.github/workflows/bad.yml" "a broken workflow goes back to Claude"
else
  echo "skip  lint-workflows: actionlint isn't installed"
fi
rm -rf "$tmp/repo/.github" "$tmp/repo/notes.txt"

echo "== check-before-stop"
stop="$hooks/check-before-stop.sh"
git init -q "$tmp/stop"
git -C "$tmp/stop" remote add origin https://github.com/h3ckman/forge.git
mkdir -p "$tmp/stop/scripts"
# The check passes or fails as $tmp/check-rc says, and leaves a mark when it runs.
printf '#!/bin/bash\ntouch "%s/check-ran"\necho "a check line"\nexit "$(cat "%s/check-rc")"\n' "$tmp" "$tmp" > "$tmp/stop/scripts/check.sh"
chmod +x "$tmp/stop/scripts/check.sh"
git -C "$tmp/stop" add -A && git -C "$tmp/stop" commit -q -m init
stop_case() {  # stop_case <expected: none|block|notice> <name> <session> <last message> [mode]
  local out got
  rm -f "$tmp/check-ran"
  out=$(jq -nc --arg d "$tmp/stop" --arg s "$3" --arg m "$4" --arg p "${5:-default}" \
    '{cwd: $d, session_id: $s, last_assistant_message: $m, permission_mode: $p}' | "$stop")
  if [ -z "$out" ]; then got=none
  elif grep -q '"decision":"block"' <<<"$out"; then got=block
  elif grep -q '"systemMessage"' <<<"$out"; then got=notice
  else got="other: $out"; fi
  if [ "$got" = "$1" ]; then pass "check-before-stop: $2 ($got)"; else fail "check-before-stop: $2 (got $got, want $1)"; fi
}
echo 1 > "$tmp/check-rc"
stop_case none "nothing changed" s1 "Done."
echo "# note" > "$tmp/stop/NOTES.md"
stop_case none "docs-only changes" s1 "Done."
echo "x" > "$tmp/stop/code.txt"
stop_case none "plan mode" s1 "Done." plan
stop_case none "a question isn't finishing" s1 "Should I use A or B?"
stop_case block "a failing check sends it back" s1 "Done. PR #239 is ready."
if [ -f "$tmp/check-ran" ]; then pass "check-before-stop: it ran scripts/check.sh"; else fail "check-before-stop: scripts/check.sh didn't run"; fi
stop_case block "second failure" s1 "Done."
stop_case block "third failure" s1 "Done."
stop_case notice "after three, it lets the session stop" s1 "Done."
echo 0 > "$tmp/check-rc"
stop_case none "a passing check" s2 "Done."
echo 1 > "$tmp/check-rc"
stop_case none "a tree that already passed" s3 "Done."
if [ ! -f "$tmp/check-ran" ]; then pass "check-before-stop: it didn't run the check again"; else fail "check-before-stop: it ran the check on a tree that passed"; fi
# A repo whose default branch isn't main, like OrcaCore's core/<tag>: a committed change counts.
rm -f "$tmp/stop/NOTES.md" "$tmp/stop/code.txt"
git -C "$tmp/stop" update-ref refs/remotes/origin/core/v1 HEAD
git -C "$tmp/stop" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/core/v1
echo "y" > "$tmp/stop/code2.txt"
git -C "$tmp/stop" add -A && git -C "$tmp/stop" commit -q -m change
stop_case block "the base is origin/HEAD, not only origin/main" s4 "Done."

echo "== session-start"
start="$hooks/session-start.sh"
session_start() {  # session_start <folder> [VAR=value ...]: the hook's output
  local dir=$1
  shift
  jq -nc --arg d "$dir" '{cwd: $d, source: "startup", hook_event_name: "SessionStart"}' | env "$@" "$start"
}
# A repo laid out like forge-ios: git hooks, a gitignored local config, and a worktree.
git init -q "$tmp/ss-ios"
git -C "$tmp/ss-ios" remote add origin https://github.com/h3ckman/forge-ios.git
mkdir -p "$tmp/ss-ios/.githooks" "$tmp/ss-ios/Config"
printf '#!/bin/sh\n' > "$tmp/ss-ios/.githooks/pre-commit"
printf 'Config/*.local.xcconfig\n' > "$tmp/ss-ios/.gitignore"
printf 'Config/Signing.local.xcconfig\n' > "$tmp/ss-ios/.worktreeinclude"
git -C "$tmp/ss-ios" add -A && git -C "$tmp/ss-ios" commit -q -m init
echo "TEAM = X" > "$tmp/ss-ios/Config/Signing.local.xcconfig"
git -C "$tmp/ss-ios" worktree add -q -b feat/y "$tmp/ss-ios-wt"

out=$(session_start "$tmp/ss-ios-wt" CLAUDE_CONFIG_FORGE="$tmp/none" CLAUDE_SESSION_START_MIN_FREE_GB=0)
if [ "$(git -C "$tmp/ss-ios" config core.hooksPath)" = .githooks ]; then pass "session-start: sets core.hooksPath"; else fail "session-start: core.hooksPath is '$(git -C "$tmp/ss-ios" config core.hooksPath)'"; fi
# Claude Code copies .worktreeinclude's files into the worktrees it creates (forge#185, fix 3).
if [ ! -e "$tmp/ss-ios-wt/Config/Signing.local.xcconfig" ] && [ -z "$out" ]; then
  pass "session-start: leaves .worktreeinclude to Claude Code"
else
  fail "session-start: copied .worktreeinclude's files or said: $out"
fi

git init -q "$tmp/plain"
git -C "$tmp/plain" remote add origin https://github.com/someone/else.git
mkdir -p "$tmp/plain/.githooks"
session_start "$tmp/plain" >/dev/null
if [ -z "$(git -C "$tmp/plain" config core.hooksPath)" ]; then pass "session-start: leaves other people's repos alone"; else fail "session-start: set core.hooksPath outside h3ckman"; fi

# The hook puts /usr/bin first, so a stand-in xcrun can't run; check the order in the source.
if awk '/xcrun --kill-cache/ { k = NR } /xcrun metal -v/ { m = NR } END { exit !(k && m && k <= m) }' "$start"; then
  pass "session-start: clears xcrun's cache before it looks for Metal"
else
  fail "session-start: xcrun --kill-cache doesn't come before xcrun metal -v"
fi

out=$(session_start "$tmp/plain" CLAUDE_SESSION_START_MIN_FREE_GB=1000000)
if grep -q 'Disk: only' <<<"$out" && jq -e '.hookSpecificOutput.additionalContext' >/dev/null <<<"$out"; then
  pass "session-start: warns when the disk is low"
else
  fail "session-start: no disk warning: $out"
fi
out=$(session_start "$tmp/plain" CLAUDE_SESSION_START_MIN_FREE_GB=0)
if [ -z "$out" ]; then pass "session-start: says nothing when all is well"; else fail "session-start: said: $out"; fi

# Drift (forge#185, fix 1): forge's origin/main holds the kit; a forge-ios main checkout holds
# its .claude/ copies, and a session in its worktree is told when the main checkout's differ.
git init -q "$tmp/forge"
git -C "$tmp/forge" remote add origin https://github.com/h3ckman/forge.git
mkdir -p "$tmp/forge/tools/claude/hooks" "$tmp/forge/tools/claude/rules" "$tmp/forge/tools/claude/agents" \
  "$tmp/forge/tools/claude/skills/track-work" "$tmp/forge/tools/claude/skills/other"
printf '#!/bin/sh\necho hook\n' > "$tmp/forge/tools/claude/hooks/a.sh"
chmod +x "$tmp/forge/tools/claude/hooks/a.sh"
echo '# rule' > "$tmp/forge/tools/claude/rules/r.md"
echo '# agent' > "$tmp/forge/tools/claude/agents/g.md"
echo '# skill' > "$tmp/forge/tools/claude/skills/track-work/SKILL.md"
echo '# not copied' > "$tmp/forge/tools/claude/skills/other/SKILL.md"
echo '{"hooks": {"Stop": [{"hooks": [{"type": "command", "command": "a"}]}]}}' > "$tmp/forge/tools/claude/settings-hooks.json"
git -C "$tmp/forge" add -A && git -C "$tmp/forge" commit -q -m tools
git -C "$tmp/forge" update-ref refs/remotes/origin/main HEAD
copies="$tmp/ss-ios/.claude"
mkdir -p "$copies/hooks" "$copies/agents" "$copies/skills/track-work"
printf '#!/bin/sh\necho old\n' > "$copies/hooks/a.sh"
chmod +x "$copies/hooks/a.sh"
cp "$tmp/forge/tools/claude/agents/g.md" "$copies/agents/g.md"
cp "$tmp/forge/tools/claude/skills/track-work/SKILL.md" "$copies/skills/track-work/SKILL.md"
echo '{"permissions": {"deny": ["x"]}}' > "$copies/settings.json"
# ~/.claude is no longer compared: a stale copy there says nothing.
mkdir -p "$HOME/.claude/hooks" && echo 'echo stale' > "$HOME/.claude/hooks/a.sh"
ss_env=(CLAUDE_CONFIG_FORGE="$tmp/forge" CLAUDE_SESSION_START_MIN_FREE_GB=0)
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if grep -q 'hooks/a.sh' <<<"$out" && grep -q 'rules/r.md' <<<"$out" && grep -q 'sync-check.sh' <<<"$out" \
   && ! grep -q 'agents/g.md\|track-work\|skills/other\|settings.json\|~/.claude' <<<"$out"; then
  pass "session-start: names the main checkout's copies that differ or are missing, and says to run sync-check"
else
  fail "session-start: drift report: $out"
fi
cp "$tmp/forge/tools/claude/hooks/a.sh" "$copies/hooks/a.sh"
chmod -x "$copies/hooks/a.sh"
mkdir -p "$copies/rules" && cp "$tmp/forge/tools/claude/rules/r.md" "$copies/rules/r.md"
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if grep -q 'hooks/a.sh' <<<"$out" && ! grep -q 'rules/r.md' <<<"$out"; then pass "session-start: names a hook copied without its executable bit"; else fail "session-start: missed the executable bit: $out"; fi
chmod +x "$copies/hooks/a.sh"
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if [ -z "$out" ]; then pass "session-start: no drift once the copies match (a settings.json without hooks isn't compared)"; else fail "session-start: reported: $out"; fi
echo '{"permissions": {"deny": ["x"]}, "hooks": {"Stop": []}}' > "$copies/settings.json"
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if grep -q 'settings.json hooks' <<<"$out"; then pass "session-start: names a hooks block that differs from settings-hooks.json"; else fail "session-start: missed the hooks block: $out"; fi
jq --slurpfile b "$tmp/forge/tools/claude/settings-hooks.json" '.hooks = $b[0].hooks' "$copies/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$copies/settings.json"
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if [ -z "$out" ]; then pass "session-start: no drift once the hooks block matches"; else fail "session-start: reported: $out"; fi
# forge links its .claude/ into tools/claude/, so only its settings are compared.
mkdir -p "$tmp/forge/.claude" && echo '{"hooks": {}}' > "$tmp/forge/.claude/settings.json"
out=$(session_start "$tmp/forge" "${ss_env[@]}")
if grep -q 'settings.json hooks' <<<"$out" && ! grep -q 'hooks/a.sh\|rules/r.md' <<<"$out"; then
  pass "session-start: in forge, compares only the settings"
else
  fail "session-start: forge's drift report: $out"
fi
rm -rf "$tmp/forge/.claude" "$HOME/.claude"

echo "== install.sh"
install="$here/install.sh"
inst="$tmp/inst"
mkdir -p "$inst/hooks" "$tmp/repos"
echo '# mine' > "$inst/hooks/guard-bash.sh"
echo '{"permissions": {"allow": ["Bash(mine)"], "ask": ["Edit(**/scripts/claude-check.sh)"]}, "hooks": {"Notification": [{"hooks": [{"type": "command", "command": "n"}]}]}, "model": "x"}' > "$inst/settings.json"
# A Forge repo beside forge with git hooks that aren't on yet.
git init -q "$tmp/repos/SlicerKit"
git -C "$tmp/repos/SlicerKit" remote add origin https://github.com/h3ckman/SlicerKit.git
mkdir -p "$tmp/repos/SlicerKit/.githooks"
install_env=(CLAUDE_INSTALL_HOME="$inst" FORGE_REPOS_DIR="$tmp/repos")
if ! env "${install_env[@]}" "$install" --check >/dev/null; then pass "install --check: reports drift"; else fail "install --check: missed the drift"; fi
if env "${install_env[@]}" "$install" < /dev/null >/dev/null 2>&1; then fail "install: ran without a terminal or --yes"; else pass "install: asks first"; fi
if out=$(env "${install_env[@]}" "$install" --yes 2>&1); then pass "install --yes"; else fail "install --yes: $out"; fi
if cmp -s "$hooks/guard-bash.sh" "$inst/hooks/guard-bash.sh" && [ -x "$inst/hooks/session-start.sh" ] \
   && cmp -s "$here/rules/coordinating-sessions.md" "$inst/rules/coordinating-sessions.md" \
   && [ -f "$inst/skills/child-handback/SKILL.md" ]; then
  pass "install: copies the hooks, rules and skills"
else
  fail "install: files not copied"
fi
if [ -f "$inst/agents/architect.md" ] && [ -f "$inst/agents/engineer.md" ] && [ -f "$inst/agents/reviewer.md" ] \
   && [ -f "$inst/agents/researcher.md" ] && [ -f "$inst/agents/verifier.md" ] && [ -x "$inst/hooks/agent-guard.sh" ] \
   && cmp -s "$here/skills/start-child/SKILL.md" "$inst/skills/start-child/SKILL.md" \
   && [ "$(find "$inst/skills/start-child/templates" -name '*.md' | wc -l | tr -d ' ')" = 6 ]; then
  pass "install: copies the role agents, agent-guard and start-child with its six templates"
else
  fail "install: role agents, agent-guard or start-child not copied"
fi
# Each role agent has a known model, no NotebookEdit, and a description with no ": " (which a
# plain YAML value can't hold). One that may write or run a shell runs
# in a worktree of its own behind agent-guard.sh with its own role; the others are read-only.
for agent in "$here"/agents/*.md; do
  front=$(awk 'NR == 1 && $0 == "---" { on = 1; next } on && $0 == "---" { exit } on' "$agent")
  name=$(basename "$agent" .md)
  tools=$(sed -n 's/^tools: *//p' <<<"$front")
  model=$(sed -n 's/^model: *//p' <<<"$front")
  guarded=0
  grep -q '^isolation: worktree$' <<<"$front" && grep -qF "exec \"\$g\" $name'" <<<"$front" \
    && grep -q 'agent-guard\.sh' <<<"$front" && guarded=1
  if [ "$(sed -n 's/^name: *//p' <<<"$front")" = "$name" ] && grep -q '^description: .' <<<"$front" \
     && ! sed -n 's/^description: *//p' <<<"$front" | grep -q ': ' \
     && [ -n "$tools" ] && ! grep -Eq '(^|[ ,])NotebookEdit($|[ ,])' <<<"$tools" \
     && { [ "$guarded" = 1 ] || ! grep -Eq '(^|[ ,])(Edit|Write|Bash)($|[ ,])' <<<"$tools"; } \
     && case "$model" in sonnet|opus|haiku|fable|inherit) true ;; *) false ;; esac; then
    if [ "$guarded" = 1 ]; then
      pass "agent $name: parses, its own worktree behind agent-guard.sh $name, model $model"
    else
      pass "agent $name: parses, read-only tools, model $model"
    fi
  else
    fail "agent $name: frontmatter is wrong (tools: $tools; model: $model)"
  fi
done
# A hook can't see the dispatch, so the Base and At lines are the agents' and templates' rule:
# each names its line and says to stop without it.
for pair in architect:Base engineer:Base reviewer:At verifier:At; do
  role=${pair%%:*} line=${pair#*:}
  for f in "$here/agents/$role.md" "$here/skills/start-child/templates/$role.md"; do
    if grep -qE "\`?$line: (origin/|<full sha>|\{\{)" "$f" && grep -qE "No $line line, no " "$f"; then
      pass "${f#"$here"/}: requires its $line line and stops without it"
    else
      fail "${f#"$here"/}: doesn't require its $line line, or doesn't say to stop without it"
    fi
  done
done
# A review ends in one review entry at the exact SHA, as a comment, never --approve.
if grep -qF 'Approved at <full 40-char SHA>' "$here/agents/reviewer.md" \
   && grep -qF 'Changes requested at <full 40-char SHA>:' "$here/agents/reviewer.md" \
   && grep -qF "can't run \`gh\`" "$here/agents/reviewer.md"; then
  pass "agents/reviewer.md: returns one review-entry line at the full SHA for its parent to post"
else
  fail "agents/reviewer.md: no review-entry line at the full SHA"
fi
t="$here/skills/start-child/templates/reviewer.md"
if grep -qF 'gh pr review {{pr number}} --comment --body "Approved at <full 40-char SHA>.' "$t" \
   && grep -qF 'Changes requested at <full 40-char SHA>:' "$t" && grep -qF 'Never `--approve` or `--request-changes`' "$t" \
   && grep -qF 'gh pr view {{pr number}} --json reviews' "$t"; then
  pass "templates/reviewer.md: posts one comment review at the full SHA, never --approve, and reads it back"
else
  fail "templates/reviewer.md: the review entry is missing or allows --approve"
fi
if grep -qF 'gh pr view <N> --json reviews,headRefOid' "$here/skills/child-handback/SKILL.md" \
   && grep -qF 'gh pr view N --json reviews,headRefOid' "$here/skills/start-child/SKILL.md"; then
  pass "child-handback and start-child: merge only on review entries at the current head"
else
  fail "child-handback or start-child: no review-entry check before merging"
fi
# How a session finds its role, and who starts whose children (h3ckman/forge#192).
rule="$here/rules/coordinating-sessions.md"
if grep -qF "is your brief's \"Your role\" line" "$rule" && grep -qF '`get_session self`' "$rule" \
   && grep -qF '`<product> · Director` means you'"'"'re the director' "$rule" \
   && grep -qF "if you can't check, you're a solo session" "$rule" \
   && grep -qF 'are the bottleneck,** not the number of sessions' "$here/skills/start-child/SKILL.md" \
   && grep -qF 'a solo session working for Alex directly: it does the task itself and starts no children unless he asks' "$rule" \
   && grep -q "^| \*\*Director\*\* |.*| [^|]*starts another session's children |$" "$rule"; then
  pass "rules/coordinating-sessions.md: a session finds its role by its brief, else its title"
else
  fail "rules/coordinating-sessions.md: the role rule is missing"
fi
# Every session loads this rule, so it stays 500 bytes under its 4,096-byte cap; detail goes to
# start-child (h3ckman/forge#194).
if [ "$(wc -c < "$rule")" -le 3596 ] \
   && grep -qF 'Each piece** gets its own files, its own brief and a way to check it' "$here/skills/start-child/SKILL.md" \
   && grep -qF 'Helpers inherit** the rules and the parent'"'"'s limits' "$here/skills/start-child/SKILL.md" \
   && grep -qF '2 sessions building at once (Xcode, Swift, Rust), with 20 GB free' "$here/skills/start-child/SKILL.md"; then
  pass "rules/coordinating-sessions.md: at most 3,596 bytes; its moved detail is in start-child"
else
  fail "rules/coordinating-sessions.md: over 3,596 bytes (500 under the 4 KB cap), or start-child lost its moved detail"
fi
if grep -qF 'a manager starts its own children: by a card (`start_session`, `own_initiative`) or on Alex'"'"'s word in its session. The director starts only managers and its own direct children.' \
     "$here/skills/start-child/SKILL.md"; then
  pass "start-child: a manager starts its own children; the director only managers and its direct children"
else
  fail "start-child: who starts whose children is missing"
fi
if grep -q '# mine' "$inst"/backups/*/hooks/guard-bash.sh 2>/dev/null; then pass "install: backs up what it replaces"; else fail "install: no backup"; fi
if jq -e '.model == "x" and (.permissions.allow == ["Bash(mine)"]) and (.permissions.ask | index("Bash(avrdude *)"))
          and .hooks.Notification and .hooks.SessionStart and (.permissions.ask | index("Edit(**/scripts/claude-check.sh)") | not)' \
     "$inst/settings.json" >/dev/null; then
  pass "install: merges the fragment, keeps your own entries, drops retired ones"
else
  fail "install: settings.json is $(cat "$inst/settings.json")"
fi
if [ "$(git -C "$tmp/repos/SlicerKit" config core.hooksPath)" = .githooks ]; then pass "install: turns on git hooks beside forge"; else fail "install: core.hooksPath not set"; fi
if out=$(env "${install_env[@]}" "$install" --check); then pass "install --check: matches after the install"; else fail "install --check: $out"; fi
# Settings shaped like Alex's of 2026-12-16: only git fetch, pull, push, ls-remote, worktree and
# remote run outside the sandbox, hooks and .mcp.json are protected in main checkouts only, asks
# for git config, branch -D, reset --hard and the like, and entries of their own. The install
# takes out the retired asks (forge#200), keeps check.sh, check.repo.sh and .githooks protected
# everywhere, adds the asks that came back, and re-blocks nothing; a second run changes nothing.
cp -R "$inst" "$tmp/inst-shape"
jq --slurpfile f "$here/settings-fragment.json" '{
  model: "x",
  hooks: $f[0].hooks,
  permissions: {
    allow: ["Bash(mine)"],
    ask: ["Bash(git push --force*)", "Bash(git push -f*)", "Bash(git push * --force*)", "Bash(git push * -f)",
          "Bash(git push * -f *)", "Bash(git push * +*)", "Bash(git push * --delete *)", "Bash(git remote remove *)",
          "Bash(git remote set-url *)", "Bash(git config *)", "Bash(git -c *)", "Bash(git -C * -c *)",
          "Bash(git worktree remove *)", "Bash(git worktree remove --force *)", "Bash(git -C * worktree remove -f *)",
          "Bash(git branch -D *)", "Bash(git branch * -D *)", "Bash(git branch -f *)",
          "Bash(git branch --force *)", "Bash(git commit --amend*)", "Bash(git commit * --amend*)",
          "Bash(git reset --hard*)", "Bash(git clean *)", "Bash(avrdude *)", "Bash(xcrun altool *)",
          "Bash(xcrun notarytool *)", "Bash(gh * *skip-snapshots*)", "Edit(**/.githooks/**)",
          "Edit(**/scripts/check.sh)", "Edit(**/scripts/check.repo.sh)", "Edit(**/tools/github/**)"],
    deny: ["Read(**/.env*)", "Edit(~/Development/*/.claude/hooks/**)", "Edit(~/Development/*/.mcp.json)",
           "Edit(~/.claude/hooks/**)", "Edit(~/Development/*/tools/claude/hooks/**)"]
  },
  sandbox: {
    filesystem: {denyWrite: ["~/Development/*/.claude/hooks", "~/Development/*/.mcp.json",
                             "~/Development/**/.githooks", "~/Development/**/scripts/check.sh",
                             "~/Development/**/scripts/check.repo.sh", "~/Development/*/tools/github",
                             "~/Development/*/tools/claude/hooks"]},
    excludedCommands: ["git fetch *", "git pull *", "git push *", "git ls-remote *", "git worktree *",
                       "git remote *", "gh *", "xcodebuild *"]
  }
}' -n > "$tmp/inst-shape/settings.json"
if CLAUDE_INSTALL_HOME="$tmp/inst-shape" FORGE_REPOS_DIR="$tmp/repos" "$install" --yes >/dev/null \
   && jq -e --slurpfile f "$here/settings-fragment.json" '
        (.permissions.ask | sort) == ($f[0].permissions.ask | sort)
        and (.permissions.deny | index("Read(**/.env*)")) and ($f[0].permissions.deny - .permissions.deny == [])
        and (.sandbox.filesystem.denyWrite | sort) == (.sandbox.filesystem.denyWrite | sort)
        and .sandbox.excludedCommands == ["git fetch *", "git pull *", "git push *", "git ls-remote *",
                                          "git worktree *", "git remote *", "gh *", "xcodebuild *",
                                          "git -C * fetch *", "git -C * ls-remote *", "git -C * worktree *"]' \
        "$tmp/inst-shape/settings.json" >/dev/null \
   && out=$(CLAUDE_INSTALL_HOME="$tmp/inst-shape" FORGE_REPOS_DIR="$tmp/repos" "$install" --check); then
  pass "install: settings shaped like Alex's (2026-12-16) lose the retired asks, gain the main-checkout denies, then match"
else
  fail "install: settings shaped like the ones in use: $(cat "$tmp/inst-shape/settings.json") $out"
fi
# --check names each retired entry still in the settings and says they differ, as for
# Alex's settings of 2026-12-16, which still held the git config asks.
cp -R "$inst" "$tmp/inst-retired"
jq '.permissions.ask += ["Bash(git config *)", "Bash(git -C * -c *)"]
    | .sandbox.filesystem.denyWrite = ((.sandbox.filesystem.denyWrite // []) + ["~/Development/**/scripts/claude-check.sh"])' \
  "$inst/settings.json" > "$tmp/inst-retired/settings.json"
if out=$(CLAUDE_INSTALL_HOME="$tmp/inst-retired" FORGE_REPOS_DIR="$tmp/repos" "$install" --check); then
  fail "install --check: retired entries in settings.json passed as matching"
elif grep -qxF 'retired  settings.json permissions.ask: Bash(git config *)' <<<"$out" \
     && grep -qxF 'retired  settings.json permissions.ask: Bash(git -C * -c *)' <<<"$out" \
     && grep -qxF 'retired  settings.json sandbox.filesystem.denyWrite: ~/Development/**/scripts/claude-check.sh' <<<"$out" \
     && grep -qF 'install --check: differs' <<<"$out"; then
  pass "install --check: names each retired entry still in settings.json and says it differs"
else
  fail "install --check: retired entries not named: $out"
fi
# forge's .claude/hooks/ links into tools/claude/hooks/, so a main checkout's hook sources are
# protected like the links: no session edits the hooks it runs under.
if jq -e '(.permissions.deny | index("Edit(~/Development/*/tools/claude/hooks/**)"))
          and (.sandbox.filesystem.denyWrite | index("~/Development/*/tools/claude/hooks"))' "$here/settings-fragment.json" >/dev/null; then
  pass "settings fragment: a main checkout's tools/claude/hooks is protected like its .claude/hooks"
else
  fail "settings fragment: tools/claude/hooks isn't protected in main checkouts"
fi
# The fragment's Bash deny rules, matched as Claude Code reads them: the rule's text with each *
# standing for any characters. A bash glob stands in for its matcher here.
deny_rules=()
while IFS= read -r r; do deny_rules+=("$r"); done < <(jq -r '.permissions.deny[] | select(startswith("Bash(")) | .[5:-1]' "$here/settings-fragment.json")
fragment_denies() {  # fragment_denies <command>: 0 when a deny rule matches it
  local r
  for r in "${deny_rules[@]}"; do
    # shellcheck disable=SC2053
    [[ $1 == $r ]] && return 0
  done
  return 1
}
deny_case() {  # deny_case <deny|allow> <command>
  if fragment_denies "$2"; then got=deny; else got=allow; fi
  if [ "$got" = "$1" ]; then pass "settings fragment: $1 $2"; else fail "settings fragment: wanted $1, got $got: $2"; fi
}
# A rule another rule already covers is noise (the #206 review found 12, h3ckman/forge#207).
shadowed=""
for a in "${deny_rules[@]}"; do
  for b in "${deny_rules[@]}"; do
    # shellcheck disable=SC2053
    [ "$a" != "$b" ] && [[ $b == $a ]] && shadowed+=" [$b under $a]"
  done
done
if [ -z "$shadowed" ]; then pass "settings fragment: no Bash deny rule is covered by another"; else fail "settings fragment: covered deny rules:$shadowed"; fi
# Scripts from temp folders, /private/var/folders as /var/folders.
deny_case deny  'bash /tmp/x.sh'
deny_case deny  'sh /var/folders/ab/T/x.sh'
deny_case deny  'zsh ~/Library/Caches/x.sh'
deny_case deny  '/private/var/folders/ab/T/x.sh'
deny_case deny  'source /private/var/folders/ab/T/env.sh'
deny_case deny  '. /private/var/folders/ab/T/env.sh'
deny_case deny  'exec /private/var/folders/ab/T/x.sh'
deny_case deny  'python /private/var/folders/ab/T/x.py'
deny_case deny  'python3 /private/var/folders/ab/T/x.py'
deny_case deny  'bash /private/var/folders/ab/T/x.sh'
deny_case allow './scripts/x.sh'
# Pushes to main are GitHub's to refuse since its rulesets went on (2026-12-17, forge#185): main
# takes pull requests only. The stopgap rules are gone; mirrors are still denied.
stopgap='["Bash(git push *:refs/heads/main)", "Bash(git push *:main)", "Bash(git push origin main)",
  "Bash(git push *:refs/heads/main *)", "Bash(git push *:main *)", "Bash(git push origin main *)",
  "Bash(git -C * push *:refs/heads/main)", "Bash(git -C * push *:main)", "Bash(git -C * push origin main)",
  "Bash(git -C * push *:refs/heads/main *)", "Bash(git -C * push *:main *)", "Bash(git -C * push origin main *)"]'
if jq -e --argjson g "$stopgap" '[.permissions.deny[] | select(. as $r | $g | index($r))] == []' "$here/settings-fragment.json" >/dev/null; then
  pass "settings fragment: the 12 stopgap deny rules on pushes to main are gone"
else
  fail "settings fragment: a stopgap deny rule on main is still there"
fi
if sed -n '/^retired=/,/^}'"'"'$/p' "$here/install.sh" | sed '1s/^retired=.//; $s/.$//' \
     | jq -e --argjson g "$stopgap" '($g - .permissions.deny) == []' >/dev/null; then
  pass "install.sh: each stopgap deny rule on main is on the retired list"
else
  fail "install.sh: a stopgap deny rule on main is missing from retired"
fi
deny_case deny  'git push --mirror'
deny_case deny  'git push origin --mirror'
deny_case deny  'git -C /r push --mirror origin'
deny_case allow 'git push origin HEAD:refs/heads/docs/docs-wave'
deny_case allow 'git push origin HEAD:refs/heads/feat/main-menu --force-with-lease'
deny_case allow 'git -C /r push origin HEAD:refs/heads/feat/x'
# The install takes the dropped deny rules out of settings.json, and --check names any left.
cp -R "$inst" "$tmp/inst-deny"
jq '.permissions.deny += ["Bash(bash /tmp/*)", "Bash(zsh ~/Library/Caches/*)"]' "$inst/settings.json" > "$tmp/inst-deny/settings.json"
out=$(CLAUDE_INSTALL_HOME="$tmp/inst-deny" FORGE_REPOS_DIR="$tmp/repos" "$install" --check)
if grep -qxF 'retired  settings.json permissions.deny: Bash(bash /tmp/*)' <<<"$out" \
   && CLAUDE_INSTALL_HOME="$tmp/inst-deny" FORGE_REPOS_DIR="$tmp/repos" "$install" --yes >/dev/null \
   && jq -e '(.permissions.deny | index("Bash(bash /tmp/*)") | not) and (.permissions.deny | index("Bash(zsh ~/Library/Caches/*)") | not)
             and (.permissions.deny | index("Bash(bash /*)"))' "$tmp/inst-deny/settings.json" >/dev/null; then
  pass "install: retires the deny rules another rule covers"
else
  fail "install: retired deny rules left in settings.json: $out"
fi
# The install takes the stopgap rules on pushes to main out of settings.json, and --check names any left.
cp -R "$inst" "$tmp/inst-main"
jq '.permissions.deny += ["Bash(git push *:refs/heads/main)", "Bash(git -C * push origin main *)"]' "$inst/settings.json" > "$tmp/inst-main/settings.json"
out=$(CLAUDE_INSTALL_HOME="$tmp/inst-main" FORGE_REPOS_DIR="$tmp/repos" "$install" --check)
if grep -qxF 'retired  settings.json permissions.deny: Bash(git push *:refs/heads/main)' <<<"$out" \
   && grep -qxF 'retired  settings.json permissions.deny: Bash(git -C * push origin main *)' <<<"$out" \
   && CLAUDE_INSTALL_HOME="$tmp/inst-main" FORGE_REPOS_DIR="$tmp/repos" "$install" --yes >/dev/null \
   && jq -e '[.permissions.deny[] | select(test("main"))] == []' "$tmp/inst-main/settings.json" >/dev/null; then
  pass "install: retires the stopgap deny rules on pushes to main"
else
  fail "install: stopgap deny rules on main left in settings.json: $out"
fi
# Each repo's .claude/settings.json registers the hooks after the switch-over: settings-hooks.json
# is the fragment's hooks with the scripts in the repo's .claude/hooks/, so the two can't drift.
# guard-bash's entry fails closed: a missing or unexecutable copy denies the command (exit 2),
# where a plain path would exit 126 or 127, which doesn't block.
guard_entry='g="$CLAUDE_PROJECT_DIR/.claude/hooks/guard-bash.sh"; [ -x "$g" ] || { echo "guard-bash.sh is missing or not executable at $g, so the command is denied" >&2; exit 2; }; exec "$g"'
if jq -e --slurpfile f "$here/settings-fragment.json" --arg guard "$guard_entry" '
     .hooks == ($f[0].hooks
                | walk(if type == "string" then sub("\\$HOME/\\.claude/hooks/"; "$CLAUDE_PROJECT_DIR/.claude/hooks/") else . end)
                | .PreToolUse[0].hooks[0].command = $guard)
     and (keys == ["hooks"])' "$here/settings-hooks.json" >/dev/null; then
  pass "settings-hooks.json: the fragment's hooks, run from \$CLAUDE_PROJECT_DIR/.claude/hooks/, guard-bash failing closed"
else
  fail "settings-hooks.json differs from the fragment's hooks"
fi
missing_hooks=""
while IFS= read -r c; do
  h=$(sed -nE 's#.*/\.claude/hooks/([A-Za-z0-9_-]+\.sh).*#\1#p' <<<"$c")
  { [ -n "$h" ] && [ -x "$hooks/$h" ]; } || missing_hooks+=" [$c]"
done < <(jq -r '.hooks[][].hooks[].command' "$here/settings-hooks.json")
if [ -z "$missing_hooks" ]; then pass "settings-hooks.json: each command names an executable hook in tools/claude/hooks/"; else fail "settings-hooks.json names missing hooks:$missing_hooks"; fi
# Run the guard-bash entry as Claude Code does (sh -c): without the copy it denies with exit 2 and
# a reason; with it, the hook gets the input and answers.
guard_cmd=$(jq -r '.hooks.PreToolUse[0].hooks[0].command' "$here/settings-hooks.json")
mkdir -p "$tmp/entry-empty" "$tmp/entry-repo/.claude/hooks"
err=$(echo '{}' | CLAUDE_PROJECT_DIR="$tmp/entry-empty" sh -c "$guard_cmd" 2>&1 >/dev/null)
rc=$?
if [ "$rc" = 2 ] && grep -q 'is denied' <<<"$err"; then pass "settings-hooks.json: guard-bash's entry denies when the copy is missing"; else fail "settings-hooks.json: missing guard-bash gave exit $rc: $err"; fi
cp "$guard" "$tmp/entry-repo/.claude/hooks/guard-bash.sh"
chmod -x "$tmp/entry-repo/.claude/hooks/guard-bash.sh"
echo '{}' | CLAUDE_PROJECT_DIR="$tmp/entry-repo" sh -c "$guard_cmd" >/dev/null 2>&1
rc=$?
if [ "$rc" = 2 ]; then pass "settings-hooks.json: guard-bash's entry denies when the copy isn't executable"; else fail "settings-hooks.json: unexecutable guard-bash gave exit $rc"; fi
chmod +x "$tmp/entry-repo/.claude/hooks/guard-bash.sh"
out=$(jq -nc --arg d "$tmp/repo" '{tool_input: {command: "GIT_DIR=x git status"}, cwd: $d}' | CLAUDE_PROJECT_DIR="$tmp/entry-repo" sh -c "$guard_cmd")
if grep -q '"permissionDecision":"deny"' <<<"$out"; then pass "settings-hooks.json: guard-bash's entry runs the copy with the hook's input"; else fail "settings-hooks.json: guard-bash's entry didn't run the copy: $out"; fi
# Once the repos' settings register the hooks, a session mustn't rewrite them, or the local
# settings that can add hooks or set disableAllHooks, in a main checkout.
if jq -e '(.permissions.deny | index("Edit(~/Development/*/.claude/settings.json)"))
          and (.permissions.deny | index("Edit(~/Development/*/.claude/settings.local.json)"))
          and (.sandbox.filesystem.denyWrite | index("~/Development/*/.claude/settings.json"))
          and (.sandbox.filesystem.denyWrite | index("~/Development/*/.claude/settings.local.json"))' "$here/settings-fragment.json" >/dev/null; then
  pass "settings fragment: a main checkout's .claude/settings.json and settings.local.json are protected like its .claude/hooks"
else
  fail "settings fragment: .claude/settings.json or settings.local.json isn't protected in main checkouts"
fi
# .worktreeinclude never copies .claude/settings.local.json into a new worktree. Its patterns are
# gitignore patterns, so git check-ignore reads them, here on forge's own file and on a bad one.
wti_case() {  # wti_case <name> <file> <want: copies|skips>
  local repo="$tmp/wti-$RANDOM"
  git init -q "$repo" && cp "$2" "$repo/.gitignore"
  if git -C "$repo" check-ignore -q --no-index .claude/settings.local.json; then got=copies; else got=skips; fi
  if [ "$got" = "$3" ]; then pass "worktreeinclude: $1"; else fail "worktreeinclude: $1 ($got .claude/settings.local.json)"; fi
}
wti_case "forge's own file leaves .claude/settings.local.json out" "$here/../../.worktreeinclude" skips
printf '*.local.*\n' > "$tmp/wti-bad"
wti_case "a *.local.* pattern would copy .claude/settings.local.json" "$tmp/wti-bad" copies
out=$(env "${install_env[@]}" "$install" --yes)
if grep -q 'already matches' <<<"$out"; then pass "install: a second run changes nothing"; else fail "install: a second run changed something"; fi
# A copy that fails halfway: rules/ is a file, so the hooks copied before it are taken out again.
mkdir -p "$tmp/inst2" && echo 'not a folder' > "$tmp/inst2/rules"
if CLAUDE_INSTALL_HOME="$tmp/inst2" FORGE_REPOS_DIR="$tmp/repos" "$install" --yes >/dev/null 2>&1; then
  fail "install: a failed copy reported success"
elif [ ! -e "$tmp/inst2/hooks/guard-bash.sh" ] && [ ! -e "$tmp/inst2/settings.json" ]; then
  pass "install: a failed install removes the files it created"
else
  fail "install: a failed install left $(cd "$tmp/inst2" && find . -type f | tr '\n' ' ')"
fi
mkdir -p "$tmp/repos/SlicerKit/scripts" && echo '# old' > "$tmp/repos/SlicerKit/scripts/check.sh"
out=$(env "${install_env[@]}" "$install" --check)
if grep -q 'SlicerKit/scripts/check.sh' <<<"$out"; then pass "install --check: names a repo whose check differs"; else fail "install --check: missed a stale check"; fi

echo "== check.sh"
check="$here/check.sh"
git init -q "$tmp/chk"
git -C "$tmp/chk" remote add origin https://github.com/h3ckman/forge.git
echo '{"a": 1}' > "$tmp/chk/a.json"
git -C "$tmp/chk" add -A && git -C "$tmp/chk" commit -q -m init
git -C "$tmp/chk" update-ref refs/remotes/origin/main HEAD
check_case() {  # check_case <want exit> <name> <args...>
  local want=$1 name=$2 out rc
  shift 2
  out=$(cd "$tmp/chk" && "$check" "$@" 2>&1)
  rc=$?
  if [ "$rc" = "$want" ]; then pass "check.sh: $name"; else fail "check.sh: $name (exit $rc, want $want): $out"; fi
  printf '%s\n' "$out" > "$tmp/check-out"
}
check_case 0 "nothing changed" --only json
echo '{"a": ' > "$tmp/chk/a.json"
check_case 1 "a broken JSON file fails" --only json
check_case 0 "--skip leaves a check out" --skip json,secrets
git -C "$tmp/chk" add a.json
echo '{"a": 2}' > "$tmp/chk/a.json"
check_case 1 "--staged checks what's staged, not the working tree" --staged --only json
git -C "$tmp/chk" add a.json
echo '{"a": ' > "$tmp/chk/a.json"
check_case 0 "--staged passes a good staged file" --staged --only json
echo '{"a": 3}' > "$tmp/chk/a.json"
git -C "$tmp/chk" add a.json
mkdir -p "$tmp/chk/scripts"
cat > "$tmp/chk/scripts/check.repo.sh" <<'EOF'
# shellcheck shell=bash
CHECK_SKIP=secrets
repo_checks() {
  if changed '^a\.json$'; then run tests "the layer's tests" false; fi
  run more "a second check" true
}
EOF
check_case 1 "the layer's repo_checks runs last" --skip shell
if grep -q 'FAIL  tests' "$tmp/check-out" && ! grep -q 'secrets' "$tmp/check-out"; then
  pass "check.sh: the layer's checks report, and its CHECK_SKIP applies"
else
  fail "check.sh: layer output: $(cat "$tmp/check-out")"
fi
check_case 0 "--only picks a layer's check by name" --only more
check_case 0 "--staged leaves the layer out" --staged --only tests
check_case 2 "an unknown option is a usage error" --nope

# xcode: stand-ins for xcodebuild and the process tools, and two DerivedData folders for the
# project, the older-looking one built last.
stubs="$tmp/stubs"
mkdir -p "$stubs" "$tmp/chk/App.xcodeproj/xcshareddata/xcschemes" "$tmp/chk/Sources"
printf '<Scheme><BuildableReference BuildableName = "App.app"/></Scheme>\n' > "$tmp/chk/App.xcodeproj/xcshareddata/xcschemes/App.xcscheme"
echo 'let a = 1' > "$tmp/chk/Sources/a.swift"
printf '#!/bin/bash\nprintf "%%s\\n" "$*" > "%s/xcodebuild-args"\n' "$tmp" > "$stubs/xcodebuild"
printf '#!/bin/bash\n[ -f "%s/busy" ] && echo 4242\n[ -f "%s/busy" ]\n' "$tmp" "$tmp" > "$stubs/pgrep"
printf '#!/bin/bash\necho "xcodebuild -project %s/chk/App.xcodeproj -scheme App test"\n' "$tmp" > "$stubs/ps"
printf '#!/bin/bash\nexit 1\n' > "$stubs/lsof"
chmod +x "$stubs"/*
for dd in A B; do
  mkdir -p "$tmp/dd/$dd/Logs/Build"
  plutil -create xml1 "$tmp/dd/$dd/info.plist"
  plutil -insert WorkspacePath -string "$tmp/chk/App.xcodeproj" "$tmp/dd/$dd/info.plist"
done
touch -t 202601010000 "$tmp/dd/A/Logs/Build/LogStoreManifest.plist"
touch -t 202601020000 "$tmp/dd/B/Logs/Build/LogStoreManifest.plist" "$tmp/dd/A/info.plist"
xcode_case() {  # xcode_case <name> <test on the output and xcodebuild's arguments>
  rm -f "$tmp/xcodebuild-args"
  (cd "$tmp/chk" && PATH="$stubs:$PATH" CHECK_DERIVED_DATA_ROOTS="$tmp/dd" SANDBOX_RUNTIME=0 "$check" --only xcode) > "$tmp/check-out" 2>&1
  if eval "$2"; then pass "check.sh: $1"; else fail "check.sh: $1: $(cat "$tmp/check-out") $(cat "$tmp/xcodebuild-args" 2>/dev/null)"; fi
}
xcode_case "xcode builds in the DerivedData folder built last" 'grep -q -- "-derivedDataPath $tmp/dd/B " "$tmp/xcodebuild-args"'
touch "$tmp/busy"
xcode_case "xcode skips while a build for this checkout runs" '[ ! -f "$tmp/xcodebuild-args" ] && grep -q "skip  xcode" "$tmp/check-out"'
rm -f "$tmp/busy"

# sync-check.sh: a forge-ios clone gets the kit's copies, and --check sees each difference.
sync="$here/sync-check.sh"
git init -q "$tmp/ios"
git -C "$tmp/ios" remote add origin git@github.com:h3ckman/forge-ios.git
mkdir -p "$tmp/ios/.claude/skills/mockups"
echo own > "$tmp/ios/.claude/skills/mockups/SKILL.md"
sync_case() {  # sync_case <name> <expected exit> <test on the output> <sync-check args...>
  local name=$1 want=$2 test=$3; shift 3
  "$sync" "$@" --to "$tmp/ios" > "$tmp/sync-out" 2>&1
  local got=$?
  if [ "$got" = "$want" ] && eval "$test"; then pass "sync-check: $name"; else fail "sync-check: $name (exit $got): $(cat "$tmp/sync-out")"; fi
}
sync_case "--check lists a fresh repo's copies as missing" 1 'grep -q "^missing  forge-ios  .claude/rules/coordinating-sessions.md" "$tmp/sync-out" && grep -q "^missing  forge-ios  .claude/skills/track-work/SKILL.md" "$tmp/sync-out" && grep -q "^missing  forge-ios  .claude/hooks/guard-bash.sh" "$tmp/sync-out"' --check
sync_case "writes every copy" 0 '[ -x "$tmp/ios/.claude/hooks/guard-bash.sh" ] && [ ! -x "$tmp/ios/.claude/rules/coordinating-sessions.md" ] && cmp -s "$here/agents/reviewer.md" "$tmp/ios/.claude/agents/reviewer.md"'
sync_case "--check finds them the same, and leaves the repo's own skills out" 0 '! grep -qv "^same " "$tmp/sync-out" && ! grep -q mockups "$tmp/sync-out" && grep -q "^same     forge-ios  .claude/skills/start-child/SKILL.md" "$tmp/sync-out"' --check
chmod -x "$tmp/ios/.claude/hooks/guard-bash.sh"
sync_case "--check sees a hook without its executable bit" 1 'grep -q "^differs  forge-ios  .claude/hooks/guard-bash.sh" "$tmp/sync-out"' --check
echo changed >> "$tmp/ios/.claude/rules/plan-and-docs-passes.md"
sync_case "--check sees a changed rule" 1 'grep -q "^differs  forge-ios  .claude/rules/plan-and-docs-passes.md" "$tmp/sync-out"' --check
"$sync" --check --to "$here/../.." > "$tmp/sync-forge" 2>&1
got=$?
if [ "$got" = 0 ] && grep -q '^same     forge  scripts/check.sh$' "$tmp/sync-forge" && ! grep -v 'settings.json hooks$' "$tmp/sync-forge" | grep -q '\.claude/'; then
  pass "sync-check: forge gets no .claude/ copies (it links to tools/claude/)"
else
  fail "sync-check: forge gets no .claude/ copies (exit $got): $(cat "$tmp/sync-forge")"
fi

# --no-check-script: a repo without the repo check gets the kit, and no scripts/check.sh.
git init -q "$tmp/sk"
git -C "$tmp/sk" remote add origin https://github.com/h3ckman/SlicerKit.git
"$sync" --no-check-script --to "$tmp/sk" > "$tmp/sync-sk" 2>&1
got=$?
if [ "$got" = 0 ] && [ -f "$tmp/sk/.claude/rules/coordinating-sessions.md" ] && [ -x "$tmp/sk/.claude/hooks/guard-bash.sh" ] \
   && [ ! -e "$tmp/sk/scripts/check.sh" ] && ! grep -q 'scripts/check.sh' "$tmp/sync-sk"; then
  pass "sync-check: --no-check-script writes the kit and no scripts/check.sh"
else
  fail "sync-check: --no-check-script writes the kit and no scripts/check.sh (exit $got): $(cat "$tmp/sync-sk")"
fi
"$sync" --check --no-check-script --to "$tmp/sk" > "$tmp/sync-sk" 2>&1
got=$?
if [ "$got" = 0 ] && ! grep -q 'scripts/check.sh' "$tmp/sync-sk" && ! grep -qv '^same ' "$tmp/sync-sk"; then
  pass "sync-check: --check --no-check-script ignores a missing scripts/check.sh"
else
  fail "sync-check: --check --no-check-script ignores a missing scripts/check.sh (exit $got): $(cat "$tmp/sync-sk")"
fi

# sync-check and the hooks block: left alone where settings.json has no hooks, added with
# --hooks (keeping the file's other keys), and kept in step once it's there.
echo '{"permissions": {"deny": ["mcp__x"]}}' > "$tmp/ios/.claude/settings.json"
sync_case "--check leaves a settings.json without hooks out" 1 '! grep -q "settings.json" "$tmp/sync-out"' --check
sync_case "--hooks --check lists the hooks block as missing" 1 'grep -q "^missing  forge-ios  .claude/settings.json hooks" "$tmp/sync-out"' --check --hooks
sync_case "--hooks writes the block and keeps the other keys" 0 'jq -e --slurpfile b "$here/settings-hooks.json" ".hooks == \$b[0].hooks and .permissions.deny == [\"mcp__x\"]" "$tmp/ios/.claude/settings.json" >/dev/null' --hooks
jq '.hooks.Stop = []' "$tmp/ios/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$tmp/ios/.claude/settings.json"
sync_case "--check sees a hooks block that differs" 1 'grep -q "^differs  forge-ios  .claude/settings.json hooks" "$tmp/sync-out"' --check
cp "$tmp/ios/.claude/settings.json" "$tmp/ios-settings.json"
echo '{' > "$tmp/ios/.claude/settings.json"
sync_case "--check names a settings.json that doesn't parse" 1 'grep -q "^invalid  forge-ios  .claude/settings.json" "$tmp/sync-out"' --check
cp "$tmp/ios-settings.json" "$tmp/ios/.claude/settings.json"
jq '.hooks.Notification = [{"hooks": [{"type": "command", "command": "own"}]}]' "$tmp/ios/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$tmp/ios/.claude/settings.json"
sync_case "brings a hooks block back in step without --hooks" 0 'grep -q "^copied   forge-ios  .claude/settings.json hooks" "$tmp/sync-out" && jq -e --slurpfile b "$here/settings-hooks.json" ".hooks.Stop == \$b[0].hooks.Stop" "$tmp/ios/.claude/settings.json" >/dev/null'
sync_case "keeps a repo's own hook events" 0 'jq -e ".hooks.Notification[0].hooks[0].command == \"own\"" "$tmp/ios/.claude/settings.json" >/dev/null && grep -q "^same     forge-ios  .claude/settings.json hooks" "$tmp/sync-out"' --check

echo "== install.sh --switch-over"
# A forge checkout with this kit, forge-ios and OrcaCore beside it, and a home with the kit
# installed, one personal rule and one personal hook.
so="$tmp/so"
mkdir -p "$so/forge/tools"
cp -R "$here" "$so/forge/tools/claude"
for r in forge forge-ios OrcaCore; do
  [ -d "$so/$r" ] || mkdir -p "$so/$r"
  git init -q "$so/$r"
  git -C "$so/$r" remote add origin "https://github.com/h3ckman/$r.git"
done
so_home="$tmp/so-home"
mkdir -p "$so_home/rules" "$so_home/skills/drafts"
echo '# mine' > "$so_home/rules/mine.md"
echo '{"model": "x", "hooks": {"Notification": [{"hooks": [{"type": "command", "command": "n"}]}]}}' > "$so_home/settings.json"
so_install() { CLAUDE_INSTALL_HOME="$so_home" FORGE_REPOS_DIR="$so" "$so/forge/tools/claude/install.sh" "$@"; }
so_install --yes >/dev/null 2>&1
cp -R "$so_home" "$tmp/so-before"
if out=$(so_install --switch-over --yes 2>&1); then
  fail "install --switch-over: ran while the repos' settings lack the hooks"
elif grep -q 'forge (' <<<"$out" && grep -q 'forge-ios (' <<<"$out" && ! grep -q OrcaCore <<<"$out" \
     && diff -r "$tmp/so-before" "$so_home" >/dev/null; then
  pass "install --switch-over: refuses, naming each repo without the hooks block (not OrcaCore), and changes nothing"
else
  fail "install --switch-over: refusal: $out"
fi
"$so/forge/tools/claude/sync-check.sh" --hooks --no-check-script --to "$so/forge" --to "$so/forge-ios" >/dev/null
out=$(so_install --switch-over --dry-run 2>&1)
if grep -q '^remove   ~/.claude/hooks/guard-bash.sh$' <<<"$out" && grep -q '^remove   ~/.claude/rules/coordinating-sessions.md$' <<<"$out" \
   && grep -q '^remove   ~/.claude/skills/start-child/SKILL.md$' <<<"$out" && ! grep -q 'mine.md' <<<"$out" \
   && grep -q 'nothing changed' <<<"$out" && diff -r "$tmp/so-before" "$so_home" >/dev/null; then
  pass "install --switch-over --dry-run: lists the kit's copies and the settings change, and changes nothing"
else
  fail "install --switch-over --dry-run: $out"
fi
if so_install --switch-over < /dev/null >/dev/null 2>&1; then fail "install --switch-over: ran without a terminal or --yes"; else pass "install --switch-over: asks first"; fi
out=$(so_install --switch-over --yes 2>&1)
backup=$(sed -n 's/^install --switch-over: done; what it removed is in //p' <<<"$out")
if [ ! -e "$so_home/hooks" ] && [ ! -e "$so_home/agents" ] && [ ! -e "$so_home/skills/start-child" ] && [ -d "$so_home/skills/drafts" ] \
   && [ -f "$so_home/rules/mine.md" ] && [ ! -e "$so_home/rules/coordinating-sessions.md" ] \
   && jq -e '.model == "x" and (.hooks | keys) == ["Notification"] and (.permissions.deny | index("Bash(bash /*)"))' "$so_home/settings.json" >/dev/null \
   && [ -n "$backup" ] && [ -f "$backup/hooks/guard-bash.sh" ] && [ -f "$backup/settings.json" ]; then
  pass "install --switch-over: removes the kit's copies, hooks and their emptied folders, keeps your own (an empty folder too) and the permissions, backs up first"
else
  fail "install --switch-over: $out $(cd "$so_home" && find . -type f | tr '\n' ' ')"
fi
if out=$(so_install --check); then pass "install --check: matches after the switch-over"; else fail "install --check after the switch-over: $out"; fi
out=$(so_install --yes 2>&1)
if [ ! -e "$so_home/hooks" ] && [ "$(jq -c '.hooks | keys' "$so_home/settings.json")" = '["Notification"]' ] && grep -q 'already matches' <<<"$out"; then
  pass "install: after the switch-over, copies nothing and adds no hooks"
else
  fail "install after the switch-over: $out"
fi
# A routine install never undoes the switch-over: not when forge registers a hook of its own as
# well, and not when the checkout it runs from has a newer settings-hooks.json.
jq '.hooks.Notification = [{"hooks": [{"type": "command", "command": "\"$CLAUDE_PROJECT_DIR/.claude/hooks/own.sh\""}]}]' \
  "$so/forge/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$so/forge/.claude/settings.json"
so_install --yes >/dev/null 2>&1
if [ ! -e "$so_home/hooks" ] && [ "$(jq -c '.hooks | keys' "$so_home/settings.json")" = '["Notification"]' ]; then
  pass "install: forge's own extra hook doesn't undo the switch-over"
else
  fail "install: forge's extra hook undid the switch-over: $(cd "$so_home" && find . -path ./backups -prune -o -type f -print | tr '\n' ' ')"
fi
cp "$so/forge/tools/claude/settings-hooks.json" "$tmp/block-saved.json"
jq '.hooks.Stop[0].hooks[0].timeout = 901' "$tmp/block-saved.json" > "$so/forge/tools/claude/settings-hooks.json"
so_install --yes >/dev/null 2>&1
if [ ! -e "$so_home/hooks" ] && [ "$(jq -c '.hooks | keys' "$so_home/settings.json")" = '["Notification"]' ]; then
  pass "install: a changed settings-hooks.json in the checkout doesn't undo the switch-over"
else
  fail "install: a changed settings-hooks.json undid the switch-over"
fi
cp "$tmp/block-saved.json" "$so/forge/tools/claude/settings-hooks.json"
mkdir -p "$so_home/hooks" && cp "$here/hooks/guard-bash.sh" "$so_home/hooks/guard-bash.sh"
out=$(so_install --check)
if grep -q '^leftover ~/.claude/hooks/guard-bash.sh' <<<"$out"; then pass "install --check: names a copy left in ~/.claude after the switch-over"; else fail "install --check: missed a leftover: $out"; fi
rm -rf "$so_home/hooks"
jq '.hooks = {}' "$so/forge-ios/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$so/forge-ios/.claude/settings.json"
out=$(so_install --check)
if grep -q '^hooks    forge-ios: .claude/settings.json' <<<"$out"; then pass "install --check: names a repo whose settings don't register the hooks"; else fail "install --check: missed forge-ios's settings: $out"; fi
out=$(so_install --switch-over --yes 2>&1)
if grep -q 'forge-ios (' <<<"$out"; then pass "install --switch-over: a second run still checks the repos"; else fail "install --switch-over: second run: $out"; fi
"$so/forge/tools/claude/sync-check.sh" --no-check-script --to "$so/forge-ios" >/dev/null
out=$(so_install --switch-over --yes 2>&1)
if grep -q 'nothing to do' <<<"$out"; then pass "install --switch-over: a second run changes nothing"; else fail "install --switch-over: second run: $out"; fi
cp -Rp "$backup/." "$so_home/"
if diff -r -x backups "$tmp/so-before" "$so_home" >/dev/null; then
  pass "install --switch-over: its undo command puts back what it removed"
else
  fail "install --switch-over: the undo left $(diff -r -x backups "$tmp/so-before" "$so_home")"
fi

if [ "$failed" -ne 0 ]; then
  echo "test.sh: failed"
  exit 1
fi
echo "test.sh: passed"
