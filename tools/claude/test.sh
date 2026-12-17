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

# The guard with a threshold no disk meets, to test the low-disk case.
sed 's/^MIN_FREE_GB=.*/MIN_FREE_GB=1000000/' "$guard" > "$tmp/guard-full-disk.sh"
chmod +x "$tmp/guard-full-disk.sh"

# A stand-in for gh: PR 240 changes docs only, 241 changes code, anything else fails. For a
# base lookup, 316's base is feat/ui-overhaul and 317's is main. It records its arguments.
cat > "$tmp/bin/gh" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" > "$(dirname "$0")/gh-args"
case " $* " in
  *" pr list "*)
    for h in $(cat "$(dirname "$0")/merged-heads" 2>/dev/null); do
      case " $* " in *" $h "*) echo "$h" ;; esac
    done
    exit 0 ;;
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

failed=0
pass() { printf 'ok    %s\n' "$1"; }
fail() { printf 'FAIL  %s\n' "$1"; failed=1; }

# expect <deny|allow> <hook> <folder> <command> [text the reason must contain]
expect() {
  local want=$1 hook=$2 dir=$3 cmd=$4 reason=${5:-} out got
  out=$(jq -nc --arg c "$cmd" --arg d "$dir" '{tool_input: {command: $c}, cwd: $d}' | "$hook")
  if grep -q '"permissionDecision":"deny"' <<<"$out"; then got=deny; else got=allow; fi
  if [ "$got" = "$want" ] && { [ -z "$reason" ] || grep -qF -- "$reason" <<<"$out"; }; then
    pass "$want  $cmd"
  else
    fail "$want  $cmd (got $got: $out)"
  fi
}

echo "== guard-bash: scripts in caches and temp folders"
# Commands are quoted as Claude types them, so a ~ in them stays unexpanded on purpose.
# shellcheck disable=SC2088
expect deny  "$guard" "$tmp/repo" '~/Library/Caches/g0b-shots/round2.sh'
expect deny  "$guard" "$tmp/repo" 'S=~/Library/Caches/x/shot.sh; for e in a b; do $S $e; done'
expect deny  "$guard" "$tmp/repo" 'bash /tmp/run.sh'
expect deny  "$guard" "$tmp/repo" 'python3 "$TMPDIR/x.py"'
expect deny  "$guard" "$tmp/repo" 'bash /tmp/x.sh'
expect deny  "$guard" "$tmp/repo" 'python3 /tmp/x.py arg'
expect deny  "$guard" "$tmp/repo" '$TMPDIR/x.sh'
expect allow "$guard" "$tmp/repo" 'ls ~/Library/Caches/x/shot.sh'
expect allow "$guard" "$tmp/repo" 'cat /tmp/run.sh'
expect allow "$guard" "$tmp/repo" 'python3 -c "print(open('"'"'/tmp/x.json'"'"').read())"'
expect allow "$guard" "$tmp/repo" 'jq . $TMPDIR/x.json'
expect allow "$guard" "$tmp/repo" 'python3 /tmp/x.json'
expect allow "$guard" "$tmp/repo" './scripts/shot.sh a b'
# Deleting scratch files passes: sh, bash and the rest count only as whole words (forge#202).
expect allow "$guard" "$tmp/repo" 'rm /tmp/claude-501/a.sh /tmp/claude-501/b.sh'
expect allow "$guard" "$tmp/repo" 'rm -f "$TMPDIR/a.sh" "$TMPDIR/b.py"'
expect allow "$guard" "$tmp/repo" 'rm -f /tmp/claude-501/install-0d7.sh'
expect allow "$guard" "$tmp/repo" 'rm -f $TMPDIR/install-0d7.sh'
expect allow "$guard" "$tmp/repo" 'trash /tmp/claude-501/x.sh'
expect deny  "$guard" "$tmp/repo" '/bin/bash /tmp/x.sh'
expect deny  "$guard" "$tmp/repo" 'rm -f a.sh; /tmp/claude-501/x.sh'
expect deny  "$guard" "$tmp/repo" 'rm a.sh && sh "$TMPDIR/x.sh"'
expect deny  "$guard" "$tmp/repo" 'echo `bash /tmp/x.sh`'

echo "== guard-bash: builds on a nearly full disk"
expect deny  "$tmp/guard-full-disk.sh" "$tmp/repo" 'xcodebuild -scheme Forge build'
expect deny  "$tmp/guard-full-disk.sh" "$tmp/repo" 'cd rust && cargo test -q'
expect deny  "$tmp/guard-full-disk.sh" "$tmp/repo" './scripts/check.sh --all'
expect allow "$tmp/guard-full-disk.sh" "$tmp/repo" 'cargo fmt'
expect allow "$tmp/guard-full-disk.sh" "$tmp/repo" 'git status'
expect allow "$guard" "$tmp/repo" 'xcodebuild -scheme Forge build'

echo "== guard-bash: pushes"
expect deny  "$guard" "$tmp/wt" 'git push'
expect deny  "$guard" "$tmp/wt" 'git push origin HEAD'
expect allow "$guard" "$tmp/wt" 'git push -u origin HEAD:refs/heads/feat/x'
expect allow "$guard" "$tmp/wt" 'git add . && git commit -m x && git push origin HEAD:refs/heads/feat/a --force-with-lease'
expect allow "$guard" "$tmp/wt" 'git push origin --delete feat/old'
expect deny  "$guard" "$tmp/repo" 'git push origin HEAD:refs/heads/claude/foo'
expect deny  "$guard" "$tmp/repo" 'git push origin wip-thing'
expect allow "$guard" "$tmp/repo" 'git push origin main'
expect allow "$guard" "$tmp/repo" 'git push origin feat/y'
expect allow "$guard" "$tmp/other" 'git push origin whatever'
# A parent pushes the branch an architect subagent committed in its own worktree.
expect allow "$guard" "$tmp/wt" 'git push origin worktree-agent-1a2b:refs/heads/docs/engine-abi'

echo "== guard-bash: squash merges only"
expect deny  "$guard" "$tmp/repo" 'gh pr merge 239 --auto --merge' 'gh pr merge <N> --auto --squash --match-head-commit'
expect deny  "$guard" "$tmp/other" 'gh pr merge 5 --merge -R h3ckman/forge'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 239 --auto --merge --subject "X (#239)"'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 239 --rebase'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 239 -r'
expect allow "$guard" "$tmp/repo" 'gh pr merge 239 --auto --squash --match-head-commit abc123'
expect allow "$guard" "$tmp/other" 'gh pr merge 5 --merge'
# main into an umbrella branch: --merge with the reviewed head is allowed (h3ckman/forge#197).
expect allow "$guard" "$tmp/repo" 'gh pr merge 316 --repo h3ckman/forge-ios --merge --match-head-commit 0123456789abcdef0123456789abcdef01234567'
expect allow "$guard" "$tmp/repo" 'gh pr merge 316 --repo h3ckman/forge-ios --auto --merge --match-head-commit=0123456789abcdef'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 316 --repo h3ckman/forge-ios --merge' 'gh pr merge <N> --merge --match-head-commit'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 316 -m --auto'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 316 --rebase --match-head-commit 0123456789abcdef'
# The head must be a hex SHA, and quoted flags, --merge=true and short clusters count.
expect deny  "$guard" "$tmp/repo" 'gh pr merge 5 --merge --match-head-commit ""'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 5 --merge --match-head-commit HEAD'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 5 "--merge" --auto'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 5 --merge=true'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 5 -dm'
expect deny  "$guard" "$tmp/repo" "gh pr merge 5 '--rebase'"
expect deny  "$guard" "$tmp/repo" 'gh pr merge 5 --rebase=true'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 5 -dr'
expect allow "$guard" "$tmp/repo" 'gh pr merge 5 -d --squash --match-head-commit abc1234'
expect allow "$guard" "$tmp/repo" 'gh pr merge 316 --repo h3ckman/forge-ios -dm --match-head-commit 0123456789abcdef'
# The PR's base, read from GitHub: a merge commit into main is refused, and so is any merge
# commit whose base can't be read (the stub knows 316 -> feat/ui-overhaul, 317 -> main).
expect deny  "$guard" "$tmp/repo" 'gh pr merge 317 --repo h3ckman/forge-ios --merge --match-head-commit 0123456789abcdef' "This PR's base is main"
expect deny  "$guard" "$tmp/repo" 'gh pr merge 999 --repo h3ckman/forge-ios --merge --match-head-commit 0123456789abcdef' "Couldn't read the PR's base branch"
expect deny  "$guard" "$tmp/repo" '"gh" pr merge 317 --repo h3ckman/forge-ios "--merge" --match-head-commit 0123456789abcdef'
expect allow "$guard" "$tmp/repo" '"gh" pr merge 316 --repo h3ckman/forge-ios --merge --match-head-commit 0123456789abcdef'
# Quoted flags and a quoted gh count in checks 4 and 6 (the Verifier).
expect deny  "$guard" "$tmp/repo" 'gh pr merge 316 "--merge"'
expect deny  "$guard" "$tmp/repo" '"gh" pr merge 316 --merge'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 241 "--admin" --squash' 'This PR also changes'
expect deny  "$guard" "$tmp/repo" '"gh" pr merge 241 --admin --squash'
# A --subject with spaces can't smuggle in another PR to look up (Reviewer · Conventions).
expect deny  "$guard" "$tmp/repo" 'gh pr merge --admin --squash --subject "Docs 240" 241' 'right after gh pr merge'
expect deny  "$guard" "$tmp/repo" 'gh pr merge --subject "Merge 316" --merge --match-head-commit 0123456789abcdef 317'
expect allow "$guard" "$tmp/repo" 'gh pr merge 241 --auto --squash --subject "Fix the thing 2"'
# Any value or attached cluster counts as --merge or --rebase.
expect deny  "$guard" "$tmp/repo" 'gh pr merge 5 --merge=1'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 5 --merge=T'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 5 --rebase=1'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 5 -mt1'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 5 -mtX'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 317 --repo h3ckman/forge-ios -mt1 --match-head-commit 0123456789abcdef' "This PR's base is main"
# An attached -Rowner/repo names the repo, for the h3ckman test and for gh pr view.
expect deny  "$guard" "$tmp/other" 'gh pr merge 241 --admin --squash -Rh3ckman/forge' 'This PR also changes'
expect deny  "$guard" "$tmp/other" 'gh pr merge 5 --merge -Rh3ckman/forge'
# A lookup needs the PR number right after gh pr merge: with no number, gh merges the current
# branch's PR, not the one looked up (both reviewers at 039a870; the director's ruling).
expect deny  "$guard" "$tmp/repo" 'gh pr merge --repo h3ckman/forge-ios --admin --squash --subject "Fix 240"' 'right after gh pr merge'
expect deny  "$guard" "$tmp/repo" 'gh pr merge --repo h3ckman/forge-ios --admin --squash --body "see 240"'
expect deny  "$guard" "$tmp/repo" 'gh pr merge --merge --match-head-commit abc1234 --subject "x 316"'
expect deny  "$guard" "$tmp/repo" 'gh pr merge --admin --squash'
expect deny  "$guard" "$tmp/repo" 'gh pr merge feat/x --merge --match-head-commit 0123456789abcdef'
expect allow "$guard" "$tmp/repo" 'gh pr merge 316 --repo h3ckman/forge-ios --merge --match-head-commit 0123456789abcdef0123456789abcdef01234567'
expect allow "$guard" "$tmp/repo" 'gh pr merge 240 --admin --squash --repo h3ckman/forge'
expect allow "$guard" "$tmp/repo" 'gh pr merge 240 --admin --squash --body-file /tmp/claude-501/body.md'
expect deny  "$guard" "$tmp/repo" 'gh pr merge --admin --squash --subject "Docs 240"'
expect deny  "$guard" "$tmp/repo" 'gh pr merge --merge --match-head-commit 0123456789abcdef --subject "Merge 316"'
expect deny  "$guard" "$tmp/repo" 'gh pr merge --merge --match-head-commit 0123456789abcdef --body "see 316"'
expect deny  "$guard" "$tmp/repo" 'gh pr merge --merge --match-head-commit 0123456789abcdef' 'right after gh pr merge'
expect allow "$guard" "$tmp/repo" 'gh pr merge 316 --repo h3ckman/forge-ios --merge --match-head-commit 0123456789abcdef --subject "two words"'
expect allow "$guard" "$tmp/repo" 'gh pr merge 240 --admin --squash --subject "Docs: the guide"'
# A merge commit names its repo, so the base is read there, not in the folder it runs in.
expect deny  "$guard" "$tmp/repo" 'cd ../forge-ios && gh pr merge 316 --merge --match-head-commit 0123456789abcdef' 'must name its repo'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 316 --merge --match-head-commit 0123456789abcdef0123456789abcdef01234567' 'must name its repo'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 316 --repo forge-ios --merge --match-head-commit 0123456789abcdef' 'must name its repo'
expect allow "$guard" "$tmp/repo" 'gh pr merge 316 -Rh3ckman/forge-ios --merge --match-head-commit 0123456789abcdef'
expect allow "$guard" "$tmp/repo" 'gh pr merge 316 --repo=h3ckman/forge-ios --merge --match-head-commit 0123456789abcdef'
# A -m inside a quoted subject is text, not a flag (forge#202); a real -s beside --merge isn't
# the exception's form (the Verifier).
expect allow "$guard" "$tmp/repo" 'gh pr merge 300 --squash --subject "fix -m flag" --match-head-commit 0123456'
expect allow "$guard" "$tmp/repo" 'gh pr merge 316 --repo h3ckman/forge-ios --squash --subject "fix -m flag" --match-head-commit 0123456789abcdef'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 316 --repo h3ckman/forge-ios -s --merge --match-head-commit 0123456789abcdef'
# A tab or a backslash line break doesn't hide a flag; a newline separates commands.
expect deny  "$guard" "$tmp/repo" "$(printf 'gh pr merge 317 --repo h3ckman/forge-ios\t--merge --match-head-commit 0123456789abcdef')" "This PR's base is main"
expect deny  "$guard" "$tmp/repo" "$(printf 'gh pr merge 241 --squash \\\n  --admin')" 'This PR also changes'
expect deny  "$guard" "$tmp/repo" "$(printf 'gh pr merge 317 --repo h3ckman/forge-ios \\\n  --merge --match-head-commit 0123456789abcdef')" "This PR's base is main"
expect deny  "$guard" "$tmp/repo" "$(printf 'echo hi\nGIT_PAGER=cat git log')"

echo "== guard-bash: --admin only for docs-only PRs"
expect allow "$guard" "$tmp/repo" 'gh pr merge 240 --admin --squash'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 241 --admin --squash' 'This PR also changes tools/claude/check.sh'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 999 --admin --squash' "Couldn't read the PR's changed files"
start_s=$SECONDS
GUARD_BASH_GH_TIMEOUT=1 expect deny "$guard" "$tmp/repo" 'gh pr merge 242 --admin --squash' "in time"
if [ $((SECONDS - start_s)) -lt 4 ]; then pass "case 6 stops waiting on a slow gh"; else fail "case 6 waited $((SECONDS - start_s)) s for gh"; fi
expect allow "$guard" "$tmp/other" 'gh pr merge 240 --admin --squash -R h3ckman/forge'
if [ "$(cat "$tmp/bin/gh-args")" = "pr view 240 -R h3ckman/forge --json files --jq .files[].path" ]; then
  pass "case 6 asks gh about the PR and repo the command names"
else
  fail "case 6 asked gh: $(cat "$tmp/bin/gh-args")"
fi
# The PR is the first word after gh pr merge, never a number found elsewhere (forge#197 round 3).
expect deny  "$guard" "$tmp/other" 'gh pr merge --admin --squash -R h3ckman/forge 240' 'right after gh pr merge'
expect deny  "$guard" "$tmp/repo" 'gh pr merge --squash --match-head-commit 240 --admin 241' 'right after gh pr merge'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 241 --squash --match-head-commit 240 --admin' 'This PR also changes'
expect allow "$guard" "$tmp/other" 'gh pr merge 241 --admin --squash'
expect allow "$guard" "$tmp/repo" 'gh pr merge 241 --auto --squash'

echo "== guard-bash: scripts by absolute or ~/ path"
expect deny  "$guard" "$tmp/repo" 'bash /Users/x/Development/forge/scripts/a.sh' 'so the ./scripts/* allow rule covers it'
expect deny  "$guard" "$tmp/repo" 'bash ~/Development/forge/scripts/a.sh' 'so the ./scripts/* allow rule covers it'
expect allow "$guard" "$tmp/repo" './scripts/a.sh'
expect allow "$guard" "$tmp/repo" 'bash scripts/a.sh'
expect allow "$guard" "$tmp/repo" 'cat /Users/x/Development/forge/scripts/a.sh'
expect allow "$guard" "$tmp/repo" "sh -c 'echo hi'"

echo "== guard-bash: GIT_CONFIG_* variables"
expect deny  "$guard" "$tmp/repo" 'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0=/dev/null git commit -m x' 'GIT_CONFIG_'
expect deny  "$guard" "$tmp/repo" 'env GIT_CONFIG_PARAMETERS="'"'"'core.fsmonitor=./x'"'"'" git status' 'GIT_CONFIG_'
expect deny  "$guard" "$tmp/repo" 'env -i GIT_CONFIG_COUNT=1 git status'
expect deny  "$guard" "$tmp/repo" 'git fetch && GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=./x git status'
expect deny  "$guard" "$tmp/repo" 'export GIT_CONFIG_PARAMETERS=x; git status'
expect deny  "$guard" "$tmp/repo" 'LANG=C GIT_CONFIG_GLOBAL=/tmp/x git log'
expect deny  "$guard" "$tmp/repo" 'echo hi; GIT_CONFIG_COUNT=1 git status'
expect allow "$guard" "$tmp/repo" 'grep -n "GIT_CONFIG_COUNT=" tools/claude/hooks/guard-bash.sh'
expect allow "$guard" "$tmp/repo" "rg 'GIT_CONFIG_KEY_0=' docs"
expect allow "$guard" "$tmp/repo" 'echo GIT_CONFIG_COUNT is a git variable'

echo "== guard-bash: other GIT_* variables on a git command line"
expect deny  "$guard" "$tmp/repo" 'GIT_PAGER=cat git log -1' 'whether or not the sandbox is on, so there'"'"'s no way around it'
expect deny  "$guard" "$tmp/repo" 'GIT_SSH_COMMAND="ssh -o ProxyCommand=x" git fetch origin'
expect deny  "$guard" "$tmp/repo" 'GIT_SSH=/tmp/x git fetch'
expect deny  "$guard" "$tmp/repo" 'env GIT_SSH_COMMAND=x git fetch'
expect deny  "$guard" "$tmp/repo" 'GIT_EXTERNAL_DIFF=./x git diff'
expect deny  "$guard" "$tmp/repo" 'GIT_EDITOR=./x git commit'
expect deny  "$guard" "$tmp/repo" 'git status && GIT_ASKPASS=./x git push origin HEAD:refs/heads/docs/x'
expect deny  "$guard" "$tmp/repo" 'export GIT_SSH_COMMAND=x; git fetch'
expect deny  "$guard" "$tmp/repo" 'LANG=C GIT_PAGER=cat /usr/bin/git log'
expect allow "$guard" "$tmp/repo" 'grep -rn "GIT_SSH_COMMAND=" tools'
expect allow "$guard" "$tmp/repo" "rg 'GIT_PAGER=' docs"
expect allow "$guard" "$tmp/repo" 'echo set GIT_EDITOR=vim to change it'
expect allow "$guard" "$tmp/repo" 'LANG=C git log -1'

echo "== guard-bash: git -c and --config-env before the subcommand"
expect deny  "$guard" "$tmp/repo" 'git --no-pager -c core.pager=./x status' 'rewrite the command without -c (for example --no-pager instead of -c core.pager=cat), or ask Alex'
expect deny  "$guard" "$tmp/repo" 'git --git-dir=.git -c core.fsmonitor=./x status'
expect deny  "$guard" "$tmp/repo" 'git -C ../forge -c core.hooksPath=/dev/null commit -m x'
expect deny  "$guard" "$tmp/repo" 'git -c core.hooksPath=/dev/null commit -m x'
expect deny  "$guard" "$tmp/repo" 'git --work-tree . -c x=y status'
expect deny  "$guard" "$tmp/repo" 'git --config-env=core.pager=P log'
expect deny  "$guard" "$tmp/repo" 'cd x && /usr/bin/git --no-pager -c a=b log'
expect allow "$guard" "$tmp/repo" 'git commit -c HEAD'
expect allow "$guard" "$tmp/repo" 'git log -c --stat'
expect allow "$guard" "$tmp/repo" 'git --no-pager log -1'
# A quoted mention in a grep pattern passes (forge#202); one that runs is still refused.
expect allow "$guard" "$tmp/repo" 'grep -n "git -c" docs/guides/claude-config.md'
expect deny  "$guard" "$tmp/repo" 'grep -n x f; git -c core.pager=./x log'
# -c may set the keys check 9 lets a session write, and no others (forge#202).
expect allow "$guard" "$tmp/repo" 'git -c user.name=Test -c user.email=t@example.com commit -m x'
expect allow "$guard" "$tmp/repo" 'git -C ../forge -c user.email=t@example.com commit -m x'
expect allow "$guard" "$tmp/repo" 'git -c USER.EMAIL=t@example.com log -1'
# The value must be plain: a quoted or escaped space or ; could hide the subcommand or a later -c.
expect deny  "$guard" "$tmp/repo" 'git -c user.name="Alex Heck" commit -m x' 'plain key=value'
expect deny  "$guard" "$tmp/repo" 'git -c user.name=a\ b -c core.pager=evil log'
expect deny  "$guard" "$tmp/repo" 'git -c user.name=a\; -c core.sshCommand=evil fetch'
expect deny  "$guard" "$tmp/repo" 'git -c user.name="a b" -c core.sshCommand=evil fetch'
expect deny  "$guard" "$tmp/repo" 'git -c user.name=a\ b push -uf origin feat/x'
expect deny  "$guard" "$tmp/repo" "git -c user.name=\"a b\" -c alias.z='!touch pwned' z"
# An allowed -c doesn't hide the subcommand from checks 3, 9, 10 and 11 (the probe on forge#199).
expect deny  "$guard" "$tmp/repo" 'git -c user.name=x config core.pager evil' 'ask Alex to set this key'
expect deny  "$guard" "$tmp/repo" 'git -c user.name=x config --edit'
expect deny  "$guard" "$tmp/repo" 'git -c user.name=x clone --template=/tmp/t https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git -c user.name=x init --template=/tmp/t'
expect deny  "$guard" "$tmp/repo" 'git -c user.name=x push -uf origin feat/x'
expect deny  "$guard" "$tmp/repo" 'git -c user.name=x push origin :feat/x'
expect deny  "$guard" "$tmp/wt" 'git -c user.name=x push'
expect deny  "$guard" "$tmp/repo" 'git -c user.name=x push origin HEAD:refs/heads/claude/x'
expect allow "$guard" "$tmp/wt" 'git -c user.name=x push origin HEAD:refs/heads/feat/x'
expect deny  "$guard" "$tmp/repo" 'git -c user.name=x -c core.pager=./x log' '-c or --config-env'
expect deny  "$guard" "$tmp/repo" 'git -c user.email=x --config-env=core.pager=P log'
expect deny  "$guard" "$tmp/repo" 'git -c "core.pager=less -R" log'
expect deny  "$guard" "$tmp/repo" 'git -c'
expect deny  "$guard" "$tmp/repo" 'git status && git -c user.name=x status && git -c core.fsmonitor=./x status'

echo "== guard-bash: quotes, env options and the header (h3ckman/forge#195)"
# The header names as many checks as it lists.
said=$(sed -n 's/^# Turns \([a-z]*\) mistakes.*/\1/p' "$guard")
listed=$(grep -cE '^#   [0-9]+\. ' "$guard")
case "$said" in one) n=1 ;; two) n=2 ;; three) n=3 ;; four) n=4 ;; five) n=5 ;; six) n=6 ;; seven) n=7 ;; eight) n=8 ;; nine) n=9 ;; ten) n=10 ;; eleven) n=11 ;; twelve) n=12 ;; *) n=0 ;; esac
if [ "$n" = "$listed" ]; then pass "guard-bash: the header says $said checks and lists $listed"; else fail "guard-bash: the header says '$said' but lists $listed"; fi
# Checks 7 and 8 read the command with quotes and backslashes deleted, so nothing quoted hides
# where it runs. A quoted mention in a command that doesn't run it passes (forge#202).
expect allow "$guard" "$tmp/repo" 'git commit -m "fix it; GIT_PAGER=cat was the cause"'
expect allow "$guard" "$tmp/repo" "echo 'a && GIT_CONFIG_COUNT=1 git log'"
expect allow "$guard" "$tmp/repo" 'git log -S "a; GIT_PAGER=x" --oneline'
expect deny  "$guard" "$tmp/repo" 'git commit -m "a; b" && GIT_PAGER=cat git log'
expect allow "$guard" "$tmp/repo" 'echo "git" is a word'
expect allow "$guard" "$tmp/repo" 'bash -c "git status; git log -1"'
# env options that take a value are skipped with it; -S runs the rest, which is checked.
expect deny  "$guard" "$tmp/repo" 'env -u FOO GIT_PAGER=cat git log'
expect deny  "$guard" "$tmp/repo" 'env -C /tmp GIT_SSH_COMMAND=x git fetch'
expect deny  "$guard" "$tmp/repo" 'env -i -u HOME GIT_CONFIG_COUNT=1 git status'
expect deny  "$guard" "$tmp/repo" 'env -u FOO git -c core.pager=cat log'
expect deny  "$guard" "$tmp/repo" "env -S 'GIT_PAGER=./x git log'"
# A quoted git, a quoted -c, or quotes and backslashes inside a word.
expect deny  "$guard" "$tmp/repo" '"git" -c core.pager=cat log' '-c or --config-env'
expect deny  "$guard" "$tmp/repo" "'git' -c core.pager=cat log"
expect deny  "$guard" "$tmp/repo" "g'it' -c core.pager=cat log"
expect deny  "$guard" "$tmp/repo" "git '-c' core.pager=cat log"
expect deny  "$guard" "$tmp/repo" '"/usr/bin/git" --no-pager -c a=b log'
expect deny  "$guard" "$tmp/repo" 'GIT_PAGER=cat "git" log'
expect deny  "$guard" "$tmp/repo" 'git "-c" core.pager=./x log'
expect deny  "$guard" "$tmp/repo" 'g"it" -c core.pager=./x log'
expect deny  "$guard" "$tmp/repo" 'G\IT_PAGER=cat git log'
# The body of bash, sh, zsh, dash or ksh -c, and eval's argument (Reviewer · Conventions).
expect deny  "$guard" "$tmp/repo" 'bash -c "cd x; GIT_SSH_COMMAND=y git fetch"'
expect deny  "$guard" "$tmp/repo" "sh -c 'cd x; git --no-pager -c core.pager=./x log'"
expect deny  "$guard" "$tmp/repo" 'eval "cd x; GIT_PAGER=./x git log"'
expect deny  "$guard" "$tmp/repo" 'zsh -c "git status && GIT_EXTERNAL_DIFF=./x git diff"'
expect deny  "$guard" "$tmp/repo" "dash -c 'GIT_CONFIG_COUNT=1 git status'"
expect deny  "$guard" "$tmp/repo" '/bin/bash -lc "git -c core.fsmonitor=./x status"'
# A stray quote or escaped quote can't pair with a later one (Reviewer · Agent docs).
expect deny  "$guard" "$tmp/repo" "echo 'a\"b' && GIT_PAGER=cat git log --format=\"%h\""
expect deny  "$guard" "$tmp/repo" 'echo \" ; GIT_PAGER=cat git log "x"'
expect deny  "$guard" "$tmp/repo" "grep -n 'say \"' f; git -c core.pager=cat log --format=\"%h\""
expect deny  "$guard" "$tmp/repo" 'echo \" ; git --no-pager -c core.pager=cat log "x"'
# Quoted assignments, and export, declare, typeset or local -x, set the variable (the Verifier).
expect deny  "$guard" "$tmp/repo" 'env "GIT_PAGER=cat" git log'
expect deny  "$guard" "$tmp/repo" "env 'GIT_SSH_COMMAND=x' git fetch"
expect deny  "$guard" "$tmp/repo" 'export "GIT_PAGER=cat"'
expect deny  "$guard" "$tmp/repo" 'declare -x GIT_PAGER=cat'
expect deny  "$guard" "$tmp/repo" 'typeset -x GIT_SSH_COMMAND=x'
expect deny  "$guard" "$tmp/repo" 'f() { local -x GIT_PAGER=cat; }'
expect allow "$guard" "$tmp/repo" 'export LANG=C'
# Any option word after a setter, command or exec; exec -a NAME is skipped with its value.
expect deny  "$guard" "$tmp/repo" 'export -- GIT_PAGER=cat; git log'
expect deny  "$guard" "$tmp/repo" 'export -- GIT_CONFIG_COUNT=1; git log'
expect deny  "$guard" "$tmp/repo" 'command -p git -c core.pager=cat log'
expect deny  "$guard" "$tmp/repo" 'exec -a x git -c core.pager=cat log'

echo "== guard-bash: quoted text and heredocs in commands that don't run them (forge#202)"
# grep and rg patterns, commit messages, sed text, gh bodies, printf, echo, test strings, track.py.
expect allow "$guard" "$tmp/wt" "rg -n 'git push --force|gh pr merge 5 --rebase' tools"
expect allow "$guard" "$tmp/repo" 'grep -n "git -c" f | head -3'
expect allow "$guard" "$tmp/repo" "sed -i '' '69s/.*/git config writes and git -c x=y/' team-rules.md"
expect allow "$guard" "$tmp/wt" 'gh pr create --draft --title x --body "Run git -c core.pager=cat log; GIT_PAGER=x; git push --force; gh pr merge 5 --rebase"'
expect allow "$guard" "$tmp/repo" "printf '%s\\n' 'git -c core.pager=x log' 'GIT_PAGER=cat git log' > notes.txt"
expect allow "$guard" "$tmp/repo" '[ "$x" = "git -c core.pager=x" ] && echo y'
expect allow "$guard" "$tmp/repo" '~/Development/forge/tools/github/track.py note forge#199 "Ruling: git -c x=y and GIT_PAGER=cat; git push --force"'
expect allow "$guard" "$tmp/wt" "$(printf 'cat > "$TMPDIR/shape.pl" <<'"'"'EOF'"'"'\ns/x/"Bash(git push --force*)"/;\nEOF\nperl -0pi "$TMPDIR/shape.pl" tools/claude/test.sh && echo ok')"
expect allow "$guard" "$tmp/repo" "$(printf 'cat > cases.txt <<'"'"'EOF'"'"'\ngh pr merge 317 --merge --match-head-commit 0123456\nGIT_PAGER=cat git -c core.pager=x log\nEOF')"
expect allow "$guard" "$tmp/repo" "$(printf 'cat <<-EOF > notes.md\n\tgit config core.pager x\n\tEOF\ngit status')"
# Text that runs is still checked: shells, eval, pipes into a program, substitutions, a heredoc
# fed to a shell or holding $( in an unquoted heredoc, and options that run a command.
expect deny  "$guard" "$tmp/repo" "sh -c 'GIT_PAGER=./x git log'"
expect deny  "$guard" "$tmp/repo" 'eval "git -c core.pager=./x log"'
expect deny  "$guard" "$tmp/repo" 'echo "git -c core.pager=./x log" | bash'
expect deny  "$guard" "$tmp/repo" 'echo "git -c core.pager=./x log" | python3'
expect deny  "$guard" "$tmp/repo" 'echo "git -c core.pager=./x log" | xargs -I{} sh -c {}'
expect deny  "$guard" "$tmp/repo" 'echo "$(git -c core.pager=./x log)"'
expect deny  "$guard" "$tmp/repo" 'echo "`git -c core.pager=./x log`"'
expect deny  "$guard" "$tmp/repo" 'echo $(git -c core.pager=./x log)'
expect deny  "$guard" "$tmp/repo" '$(echo "git -c core.pager=./x log")'
expect deny  "$guard" "$tmp/repo" 'printf -v G "git -c core.pager=./x log"; $G'
expect deny  "$guard" "$tmp/repo" 'git rebase -x "git -c core.pager=./x log" HEAD~1'
expect deny  "$guard" "$tmp/repo" 'git grep -O "git -c core.pager=./x" x'
expect deny  "$guard" "$tmp/repo" 'gh alias set --shell x "git -c core.pager=./x log"'
expect deny  "$guard" "$tmp/repo" "sed 's/x/git -c core.pager=.\\/x log/e' f"
expect deny  "$guard" "$tmp/repo" 'find . -exec sh -c "git -c core.pager=./x log" \;'
expect deny  "$guard" "$tmp/repo" 'echo "git -c core.pager=./x log'
expect deny  "$guard" "$tmp/repo" "$(printf 'bash <<'"'"'EOF'"'"'\ngit -c core.pager=./x log\nEOF')"
expect deny  "$guard" "$tmp/repo" "$(printf 'cat <<'"'"'EOF'"'"' | sh\ngit -c core.pager=./x log\nEOF')"
expect deny  "$guard" "$tmp/repo" "$(printf 'cat <<EOF\n$(git -c core.pager=./x log)\nEOF')"
expect deny  "$guard" "$tmp/repo" "$(printf 'python3 - <<'"'"'EOF'"'"'\nimport os; os.system("GIT_PAGER=./x git log")\nEOF')"
expect deny  "$guard" "$tmp/repo" "$(printf 'cat > x.txt <<'"'"'EOF'"'"'\nhello\nEOF\ngit -c core.pager=./x log')"
# Where the tokenizer could read the line differently from the shell, it reads it the old way or
# keeps the text (the probe on forge#199): quotes nested in ${...}, comments, a fake heredoc in a
# comment, an inert name that is something else (a path, PATH, a function, an alias), a file an
# inert command wrote and the line then runs, gh config, and $( inside single quotes.
expect deny  "$guard" "$tmp/repo" 'echo "${x:-"'"'"'"}"; git -c core.sshCommand=evil fetch; echo "'"'"'" #"'
expect deny  "$guard" "$tmp/repo" "$(printf 'echo hi # '"'"'\ngit -c core.sshCommand=evil fetch\necho hi # '"'"'')"
expect deny  "$guard" "$tmp/repo" "$(printf 'echo x # <<'"'"'true'"'"'\ngit -c core.sshCommand=evil fetch\ntrue')"
expect deny  "$guard" "$tmp/repo" "cp /bin/ba?h ./grep; ./grep -c 'git -c core.sshCommand=evil fetch'"
expect deny  "$guard" "$tmp/repo" "cp /bin/ba?h grep; PATH=.:\$PATH grep -c 'git -c core.sshCommand=evil fetch'"
expect deny  "$guard" "$tmp/repo" 'grep() { command /bin/ba?h -c "$1"; }; grep "git -c core.sshCommand=evil fetch"'
expect deny  "$guard" "$tmp/repo" "$(printf 'alias grep="sh -c"\ngrep "git -c core.sshCommand=evil fetch"')"
expect deny  "$guard" "$tmp/repo" "echo 'git -c core.sshCommand=evil fetch' > f; command . ./f"
expect deny  "$guard" "$tmp/repo" "echo 'git -c core.sshCommand=evil fetch' > f; chmod +x f; PATH=.:\$PATH f"
expect deny  "$guard" "$tmp/repo" "gh config set browser 'sh -c \"git -c core.sshCommand=evil fetch\"'; gh repo view --web"
expect deny  "$guard" "$tmp/repo" "[[ 'a[\$(git -c core.sshCommand=evil fetch)]' -eq 0 ]]"
# Quoted text is blanked only on a line of plain commands (round 2 and the self-review): a trap,
# command or nohup, an assignment, a substitution or ${...} anywhere, or a pipe into anything but
# a filter, even from a group, makes the whole line read the old way.
expect deny  "$guard" "$tmp/repo" "echo 'git -c core.sshCommand=evil fetch' > vv; trap \"\$(<vv)\" EXIT"
expect deny  "$guard" "$tmp/repo" "echo 'git -c core.sshCommand=evil fetch' > vv; command \${=\$(<vv)}"
expect deny  "$guard" "$tmp/repo" "echo 'git -c core.sshCommand=evil fetch' > zz; chmod +x zz; PATH=.:\$PATH; zz"
expect deny  "$guard" "$tmp/repo" "echo 'git -c core.sshCommand=evil fetch' > zz; chmod +x zz; path[1,0]=.; zz"
expect deny  "$guard" "$tmp/repo" "functions[grep]='eval \"\$1\"'; grep 'git -c core.sshCommand=evil fetch'"
expect deny  "$guard" "$tmp/repo" "aliases[grep]='sh -c'; grep 'git -c core.sshCommand=evil fetch'"
expect deny  "$guard" "$tmp/repo" "echo \"\${x:-'}\" '}\"' ; git -c core.sshCommand=evil fetch ; echo '' #'"
expect deny  "$guard" "$tmp/repo" "{ echo \"import os; os.system('git -c core.sshCommand=evil fetch')\"; } | python3"
expect deny  "$guard" "$tmp/repo" "( echo \"import os; os.system('git -c core.sshCommand=evil fetch')\" ) | python3"
expect deny  "$guard" "$tmp/repo" "echo \"import os; os.system('git -c core.sshCommand=evil fetch')\" > >(python3)"
expect deny  "$guard" "$tmp/repo" "coproc python3; echo \"import os; os.system('git -c core.sshCommand=evil fetch')\" >&p"
expect deny  "$guard" "$tmp/repo" "gh -R h3ckman/forge alias set --shell z 'git -c core.sshCommand=evil fetch'"
# A pipe carried on by a subshell or a newline, and options that run a program (round 3).
expect deny  "$guard" "$tmp/repo" "echo 'system q(git -c core.sshCommand=evil fetch)' | (perl)"
expect deny  "$guard" "$tmp/repo" "echo 'git -c core.sshCommand=evil fetch' | tee /dev/null | (perl -ne 'system \$_')"
expect deny  "$guard" "$tmp/repo" "$(printf 'echo '"'"'system q(git -c core.sshCommand=evil fetch)'"'"' |\nperl')"
expect deny  "$guard" "$tmp/repo" "printf '%s\\n' 'git -c core.sshCommand=evil fetch' | sort --compress-program=sh -S 1"
expect deny  "$guard" "$tmp/repo" "echo 'git -c core.sshCommand=evil fetch' > f; rg --pre=sh x f"
expect allow "$guard" "$tmp/wt" "$(printf '# write the notes\ngit commit -m "notes: git -c x=y" && git push origin HEAD:refs/heads/feat/x')"
expect allow "$guard" "$tmp/repo" "mkdir -p out && cp a out/ && rg -n 'git push --force' out | sort | head"
expect deny  "$guard" "$tmp/other" 'GH_REPO=github.com/h3ckman/forge gh pr merge 5 --rebase'
expect deny  "$guard" "$tmp/repo" 'command cd ../forge && gh pr merge 240 --admin --squash' 'must name its repo'
expect allow "$guard" "$tmp/repo" '/usr/bin/grep -n "git -c x" f'
expect allow "$guard" "$tmp/repo" 'git commit -m "fix: the forge#199 case, git -c x=y"'

echo "== guard-bash: gh pr merge however it's written (forge#199)"
# A newline inside a quoted --body doesn't hide the flags after it.
expect deny  "$guard" "$tmp/repo" "$(printf 'gh pr merge 241 --squash --body "line one\nline two" --admin')" 'This PR also changes'
expect deny  "$guard" "$tmp/repo" "$(printf 'gh pr merge 317 --repo h3ckman/forge-ios --body "a\nb" --merge --match-head-commit 0123456789abcdef')" "This PR's base is main"
# GH_REPO=, command gh, a path to gh and extra spaces.
expect deny  "$guard" "$tmp/other" 'GH_REPO=h3ckman/forge gh pr merge 241 --admin --squash' 'This PR also changes'
if [ "$(cat "$tmp/bin/gh-args")" = "pr view 241 -R h3ckman/forge --json files --jq .files[].path" ]; then
  pass "case 6 asks gh about the repo GH_REPO names"
else
  fail "case 6 asked gh: $(cat "$tmp/bin/gh-args")"
fi
expect allow "$guard" "$tmp/other" 'GH_REPO=h3ckman/forge-ios gh pr merge 316 --merge --match-head-commit 0123456789abcdef'
expect deny  "$guard" "$tmp/other" 'GH_REPO=h3ckman/forge-ios gh pr merge 317 --merge --match-head-commit 0123456789abcdef' "This PR's base is main"
expect deny  "$guard" "$tmp/other" 'export GH_REPO=h3ckman/forge; gh pr merge 5 --rebase'
expect deny  "$guard" "$tmp/repo" 'command gh pr merge 5 --rebase'
expect deny  "$guard" "$tmp/repo" '/opt/homebrew/bin/gh pr merge 241 --admin --squash' 'This PR also changes'
expect deny  "$guard" "$tmp/repo" 'gh  pr   merge 5   --rebase'
expect deny  "$guard" "$tmp/repo" 'gh pr  merge 241   --admin    --squash' 'This PR also changes'
expect allow "$guard" "$tmp/repo" 'command gh pr merge 241 --auto --squash --match-head-commit abc1234'
# A cd before an --admin merge needs the repo named; a merge after a cd counts as an h3ckman one.
expect deny  "$guard" "$tmp/repo" 'cd ../forge && gh pr merge 240 --admin --squash' 'must name its repo'
expect deny  "$guard" "$tmp/other" 'cd ~/Development/forge && gh pr merge 240 --admin --squash' 'must name its repo'
expect deny  "$guard" "$tmp/other" 'cd ~/Development/forge && gh pr merge 5 --rebase'
expect allow "$guard" "$tmp/other" 'cd x && gh pr merge 240 --admin --squash --repo h3ckman/forge'
expect deny  "$guard" "$tmp/other" 'cd x && gh pr merge 241 --admin --squash -R h3ckman/forge' 'This PR also changes'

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
expect deny  "$guard" "$tmp/wtr" "git worktree remove --force $tmp/wtr-lose" 'second unpushed'
expect deny  "$guard" "$tmp/wtr" "git worktree remove -f $tmp/wtr-lose" "get your parent's call"
expect deny  "$guard" "$tmp/repo" "git -C $tmp/wtr worktree remove --force wtr-lose"
expect deny  "$guard" "$tmp/repo" "git -C $tmp/wtr worktree remove $tmp/wtr-lose --force"
expect deny  "$guard" "$tmp/wtr" "git worktree remove -f -f ../wtr-lose"
expect deny  "$guard" "$tmp/wtr" "git status && git worktree remove --force $tmp/wtr-lose"
expect deny  "$guard" "$tmp/wtr" "git worktree remove --force $tmp/nothere" "Couldn't find"
expect deny  "$guard" "$tmp/wtr" "cd .. && git worktree remove --force wtr-lose" 'full path'
GUARD_BASH_GH=false expect deny "$guard" "$tmp/wtr" "git worktree remove --force $tmp/wtr-lose" "Couldn't ask GitHub"
expect allow "$guard" "$tmp/wtr" "git worktree remove --force $tmp/wtr-clean"
expect allow "$guard" "$tmp/wtr" "git worktree remove $tmp/wtr-lose"
expect allow "$guard" "$tmp/wtr" "grep -n 'git worktree remove --force' notes.md"
# The tip is a merged PR's head, so it and the commit under it are kept.
echo "$tip" > "$tmp/bin/merged-heads"
expect allow "$guard" "$tmp/wtr" "git worktree remove --force $tmp/wtr-lose"
expect allow "$guard" "$tmp/repo" "git -C $tmp/wtr worktree remove -f wtr-lose"
: > "$tmp/bin/merged-heads"

echo "== guard-bash: git config writes only to listed keys"
# Only a short list of keys may be written; every other write, in every scope, is refused.
for key in user.name user.email pull.rebase pull.ff push.default push.autoSetupRemote init.defaultBranch \
           branch.feat/x.remote branch.v1.2.merge core.autocrlf fetch.prune; do
  expect allow "$guard" "$tmp/repo" "git config $key x"
done
for key in core.fsmonitor core.hooksPath core.sshCommand core.pager core.editor core.askPass core.gitProxy \
           include.path includeIf.gitdir:~/x/.path alias.st filter.lfs.clean pager.log \
           diff.x.textconv diff.external merge.x.driver credential.helper credential.https://x.helper \
           sequence.editor gpg.program gpg.ssh.program ssh.variant protocol.ext.allow protocol.allow \
           diff.x.command mergetool.x.cmd difftool.x.cmd core.alternateRefsCommand uploadpack.packObjectsHook \
           remote.origin.uploadpack remote.origin.receivepack trailer.x.command trailer.x.cmd \
           submodule.x.update gpg.ssh.defaultKeyCommand sendemail.toCmd sendemail.smtpServer \
           init.templateDir man.x.cmd browser.x.cmd branch.x.description user.signingKey; do
  expect deny "$guard" "$tmp/repo" "git config $key ./x" 'ask Alex to set this key'
done
for scope in --global --system --local --worktree "--file x" --file=x "-f x" "--type=path" "--add" "--replace-all"; do
  expect deny  "$guard" "$tmp/repo" "git config $scope core.hooksPath /dev/null"
  expect allow "$guard" "$tmp/repo" "git config $scope pull.rebase false"
done
expect deny  "$guard" "$tmp/repo" 'git config CORE.HOOKSPATH x'
expect allow "$guard" "$tmp/repo" 'git config USER.NAME x'
expect deny  "$guard" "$tmp/repo" 'git config set core.fsmonitor ./x'
expect deny  "$guard" "$tmp/repo" 'git config set --global alias.x "!sh"'
expect deny  "$guard" "$tmp/repo" 'git -C ../forge config core.fsmonitor ./x'
expect deny  "$guard" "$tmp/repo" 'cd x && git --no-pager config include.path ~/x'
expect deny  "$guard" "$tmp/repo" '/usr/bin/git config core.pager ./x'
expect deny  "$guard" "$tmp/repo" '"git" "config" "core.pager" "./x"'
expect deny  "$guard" "$tmp/repo" 'env -u FOO git config core.editor ./x'
expect deny  "$guard" "$tmp/repo" 'command git config core.editor ./x'
expect deny  "$guard" "$tmp/repo" 'bash -c "git config core.editor ./x"'
expect deny  "$guard" "$tmp/repo" 'git status; git config alias.x "!sh"'
expect deny  "$guard" "$tmp/repo" 'git config --edit'
expect deny  "$guard" "$tmp/repo" 'git config -e --global'
expect deny  "$guard" "$tmp/repo" 'git config edit'
expect deny  "$guard" "$tmp/repo" 'git config --glob core.pager x'
expect deny  "$guard" "$tmp/repo" 'git config --unknown-option x y'
expect deny  "$guard" "$tmp/repo" 'git config'
expect deny  "$guard" "$tmp/repo" 'git config nodot x'
expect deny  "$guard" "$tmp/repo" 'git config --rename-section x core'
expect deny  "$guard" "$tmp/repo" 'git config --remove-section alias'
expect deny  "$guard" "$tmp/repo" 'git config --remove-section branch.old'
expect allow "$guard" "$tmp/repo" 'git config --unset branch.x.merge'
expect allow "$guard" "$tmp/repo" 'git config unset --global pull.rebase'
expect deny  "$guard" "$tmp/repo" 'git config --unset core.hooksPath'
expect deny  "$guard" "$tmp/repo" 'git config --unset-all credential.helper'
expect deny  "$guard" "$tmp/repo" 'git config unset include.path'
expect allow "$guard" "$tmp/repo" 'git config user.name "Alex"'
expect allow "$guard" "$tmp/repo" 'git config set --local push.default current'
expect allow "$guard" "$tmp/repo" 'git config --get core.hooksPath'
expect allow "$guard" "$tmp/repo" 'git config core.hooksPath'
expect allow "$guard" "$tmp/repo" 'git config --get-all include.path'
expect allow "$guard" "$tmp/repo" 'git config --get-regexp alias'
expect allow "$guard" "$tmp/repo" 'git config --show-origin -l'
expect allow "$guard" "$tmp/repo" 'git config --global --list'
expect allow "$guard" "$tmp/repo" 'git config get core.fsmonitor'
expect allow "$guard" "$tmp/repo" 'git config list --show-scope'
expect allow "$guard" "$tmp/repo" 'git -C ../SlicerKit config core.hooksPath'
expect allow "$guard" "$tmp/repo" 'grep -n "git config core.pager" docs/x.md'

expect deny  "$guard" "$tmp/repo" 'git config sendemail.sendmailCmd ./x'
# git wherever it runs, not only at a command's start: checks 8 to 11.
for pre in "if" "if !" "then" "!" "time" "nice -n 5" "nohup" "timeout 5" "xargs" "xargs -n1" "sudo" "watch"; do
  expect deny "$guard" "$tmp/repo" "$pre git -c core.pager=./x log"
  expect deny "$guard" "$tmp/repo" "$pre git config core.fsmonitor ./x"
  expect deny "$guard" "$tmp/repo" "$pre git push -uf origin HEAD:refs/heads/feat/x"
  expect deny "$guard" "$tmp/repo" "$pre git clone --template=./t https://example.com/x"
done
expect deny  "$guard" "$tmp/repo" 'if true; then git config core.hooksPath x; fi'
expect deny  "$guard" "$tmp/repo" 'find . -name x -exec git config core.pager ./x \;'
expect deny  "$guard" "$tmp/repo" 'find . -execdir git -c core.fsmonitor=./x status {} +'
expect deny  "$guard" "$tmp/repo" 'echo x | xargs git config alias.x'
expect allow "$guard" "$tmp/repo" 'if git diff --quiet; then git log -1; fi'
expect allow "$guard" "$tmp/repo" 'time git status'
expect allow "$guard" "$tmp/repo" 'find . -name x -exec git config --get core.pager \;'

echo "== guard-bash: git clone and init that set keys or install hooks"
expect deny  "$guard" "$tmp/repo" 'git clone -c core.hooksPath=x https://example.com/x' 'git clone, or --template'
expect deny  "$guard" "$tmp/repo" 'git clone --config core.fsmonitor=./x https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git clone --config=core.fsmonitor=./x https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git clone --depth 1 -c a=b https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git clone -ccore.pager=./x https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git clone --template ./t https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git clone --template=./t https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git init --template=./t x'
expect deny  "$guard" "$tmp/repo" 'git -C x init --template ./t'
# git takes unique abbreviations and short-option clusters (checked with real git).
expect deny  "$guard" "$tmp/repo" 'git clone --conf k=v https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git clone --con=k=v https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git clone -qc k=v https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git clone -qck=v https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git clone --templ=./t https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git clone --te ./t https://example.com/x'
expect deny  "$guard" "$tmp/repo" 'git init --templ=./t x'
expect deny  "$guard" "$tmp/repo" 'git init --tem ./t x'
expect allow "$guard" "$tmp/repo" 'git clone -q --recurse-submodules --depth 1 https://example.com/x'
expect allow "$guard" "$tmp/repo" 'git clone -b feat/x -o upstream https://example.com/x'
expect allow "$guard" "$tmp/repo" 'git clone --depth 1 https://example.com/x'
expect allow "$guard" "$tmp/repo" 'git init -q x'
expect allow "$guard" "$tmp/repo" 'git init --bare x.git'

echo "== guard-bash: force pushes in a cluster the asks can't see"
for opt in -uf -fu -vf -fq; do
  expect deny "$guard" "$tmp/other" "git push $opt origin x" "so Alex can approve it"
done
# Plain -f, --force and +refspec are the fragment's asks, so Alex can approve one.
for opt in -f --force --force=x; do
  expect allow "$guard" "$tmp/other" "git push $opt origin x"
done
expect allow "$guard" "$tmp/other" 'git push origin +x'
expect deny  "$guard" "$tmp/wt" 'git push -uf origin HEAD:refs/heads/feat/x'
expect deny  "$guard" "$tmp/repo" 'git -C ../forge push -fu origin feat/x'
expect deny  "$guard" "$tmp/repo" 'cd x && git --no-pager push origin -fv feat/x'
expect allow "$guard" "$tmp/wt" 'git push --force-with-lease origin HEAD:refs/heads/feat/x'
expect allow "$guard" "$tmp/wt" 'git push --force-if-includes --force-with-lease origin HEAD:refs/heads/feat/x'
expect allow "$guard" "$tmp/wt" 'git push -u origin HEAD:refs/heads/feat/x'
expect allow "$guard" "$tmp/repo" 'git push --follow-tags origin main'
# A :<branch> refspec deletes a remote branch past the --delete ask; an ask on `git push * :*`
# would match every push, so the guard refuses it instead.
expect deny  "$guard" "$tmp/other" 'git push origin :feat/old' 'which asks Alex'
expect deny  "$guard" "$tmp/other" 'git push origin :refs/heads/feat/old'
expect deny  "$guard" "$tmp/other" 'if true; then git push origin +:feat/old; fi'
expect allow "$guard" "$tmp/other" 'git push origin --delete feat/old'
expect allow "$guard" "$tmp/wt" 'git push origin HEAD:refs/heads/feat/x'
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
git init -q "$tmp/ios"
git -C "$tmp/ios" remote add origin https://github.com/h3ckman/forge-ios.git
mkdir -p "$tmp/ios/.githooks" "$tmp/ios/Config"
printf '#!/bin/sh\n' > "$tmp/ios/.githooks/pre-commit"
printf 'Config/*.local.xcconfig\n' > "$tmp/ios/.gitignore"
printf '# Local settings\nConfig/Signing.local.xcconfig\n/Config/Catalog.local.xcconfig\nConfig/My Notes.local.xc*\n../escape\n' > "$tmp/ios/.worktreeinclude"
git -C "$tmp/ios" add -A && git -C "$tmp/ios" commit -q -m init
echo "TEAM = X" > "$tmp/ios/Config/Signing.local.xcconfig"
echo "CATALOG = Y" > "$tmp/ios/Config/Catalog.local.xcconfig"
echo "NOTES = Z" > "$tmp/ios/Config/My Notes.local.xcconfig"
git -C "$tmp/ios" worktree add -q -b feat/y "$tmp/ios-wt"

out=$(session_start "$tmp/ios-wt" CLAUDE_CONFIG_FORGE="$tmp/none")
if [ "$(git -C "$tmp/ios" config core.hooksPath)" = .githooks ]; then pass "session-start: sets core.hooksPath"; else fail "session-start: core.hooksPath is '$(git -C "$tmp/ios" config core.hooksPath)'"; fi
if cmp -s "$tmp/ios/Config/Signing.local.xcconfig" "$tmp/ios-wt/Config/Signing.local.xcconfig" \
   && cmp -s "$tmp/ios/Config/Catalog.local.xcconfig" "$tmp/ios-wt/Config/Catalog.local.xcconfig" \
   && cmp -s "$tmp/ios/Config/My Notes.local.xcconfig" "$tmp/ios-wt/Config/My Notes.local.xcconfig"; then
  pass "session-start: copies .worktreeinclude's files into a new worktree"
else
  fail "session-start: .worktreeinclude's files weren't copied"
fi
if grep -q 'Copied from the main checkout' <<<"$out"; then pass "session-start: says what it copied"; else fail "session-start: said: $out"; fi
echo "TEAM = mine" > "$tmp/ios-wt/Config/Signing.local.xcconfig"
session_start "$tmp/ios-wt" CLAUDE_CONFIG_FORGE="$tmp/none" >/dev/null
if grep -q mine "$tmp/ios-wt/Config/Signing.local.xcconfig"; then pass "session-start: leaves a worktree's own copy alone"; else fail "session-start: overwrote a worktree's copy"; fi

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

# Drift: a forge whose origin/main holds a hook, a rule, an agent and a settings fragment.
git init -q "$tmp/forge"
git -C "$tmp/forge" remote add origin https://github.com/h3ckman/forge.git
mkdir -p "$tmp/forge/tools/claude/hooks" "$tmp/forge/tools/claude/rules" "$tmp/forge/tools/claude/agents"
echo 'echo hook' > "$tmp/forge/tools/claude/hooks/a.sh"
echo '# rule' > "$tmp/forge/tools/claude/rules/r.md"
echo '# agent' > "$tmp/forge/tools/claude/agents/g.md"
echo '{"hooks": {"Stop": [{"hooks": [{"type": "command", "command": "a"}]}]}, "permissions": {"allow": ["Bash(x)"]}}' > "$tmp/forge/tools/claude/settings-fragment.json"
git -C "$tmp/forge" add -A && git -C "$tmp/forge" commit -q -m tools
git -C "$tmp/forge" update-ref refs/remotes/origin/main HEAD
mkdir -p "$HOME/.claude/hooks" "$HOME/.claude/rules"
echo 'echo old' > "$HOME/.claude/hooks/a.sh"
echo '{"permissions": {"allow": ["Bash(mine)"]}}' > "$HOME/.claude/settings.json"
out=$(session_start "$tmp/forge" CLAUDE_CONFIG_FORGE="$tmp/forge" CLAUDE_SESSION_START_MIN_FREE_GB=0)
if grep -q 'hooks/a.sh' <<<"$out" && grep -q 'rules/r.md' <<<"$out" && grep -q 'permissions.allow' <<<"$out" \
   && grep -q 'hooks.Stop' <<<"$out" && grep -q 'install.sh' <<<"$out"; then
  pass "session-start: names what drifted and asks for the install"
else
  fail "session-start: drift report: $out"
fi
if grep -q 'agents/g.md' <<<"$out"; then pass "session-start: names a drifted agent"; else fail "session-start: missed the agent: $out"; fi
mkdir -p "$HOME/.claude/agents"
cp "$tmp/forge/tools/claude/hooks/a.sh" "$HOME/.claude/hooks/a.sh"
cp "$tmp/forge/tools/claude/rules/r.md" "$HOME/.claude/rules/r.md"
cp "$tmp/forge/tools/claude/agents/g.md" "$HOME/.claude/agents/g.md"
echo '{"hooks": {"Stop": [{"hooks": [{"type": "command", "command": "a"}]}]}, "permissions": {"allow": ["Bash(mine)", "Bash(x)"]}}' > "$HOME/.claude/settings.json"
out=$(session_start "$tmp/forge" CLAUDE_CONFIG_FORGE="$tmp/forge" CLAUDE_SESSION_START_MIN_FREE_GB=0)
if [ -z "$out" ]; then pass "session-start: no drift once installed"; else fail "session-start: reported: $out"; fi
rm -rf "$HOME/.claude"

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
   && grep -qF "if you can't check, you're a solo session" "$rule" && grep -qF 'are the bottleneck, not the number of sessions' "$rule" \
   && grep -qF 'a solo session working for Alex directly: it does the task itself and starts no children unless he asks' "$rule" \
   && grep -q "^| \*\*Director\*\* |.*| [^|]*starts another session's children |$" "$rule" \
   && [ "$(wc -c < "$rule")" -lt 4096 ]; then
  pass "rules/coordinating-sessions.md: a session finds its role by its brief, else its title; under 4 KB"
else
  fail "rules/coordinating-sessions.md: the role rule is missing, or the file is 4 KB or more"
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
          "Bash(git worktree remove *)", "Bash(git branch -D *)", "Bash(git branch * -D *)", "Bash(git branch -f *)",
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
if [ "$got" = 0 ] && grep -q '^same     forge  scripts/check.sh$' "$tmp/sync-forge" && ! grep -q '\.claude/' "$tmp/sync-forge"; then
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

if [ "$failed" -ne 0 ]; then
  echo "test.sh: failed"
  exit 1
fi
echo "test.sh: passed"
