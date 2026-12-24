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
# The user id, taken once: each guard input below is built from it as a literal string, since a $(...)
# in an input would change what the case tests (h3ckman/forge#191).
uid=$(id -u)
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
# More tool_input for a call that runs with the sandbox off.
off='{"dangerouslyDisableSandbox": true}'

echo "== guard-bash: the header"
# Each section's heading says how many checks it lists, as in "Generic checks, in every folder (eight):".
for section in Generic Forge; do
  said=$(sed -n "s/^# $section checks.*(\([a-z]*\)):\$/\1/p" "$guard")
  listed=$(awk -v s="# $section checks" 'index($0, s) == 1 { on = 1; next } on && /^# [A-Za-z]/ { exit } on && /^# +[0-9]+\. / { n++ } END { print n + 0 }' "$guard")
  case "$said" in one) n=1 ;; two) n=2 ;; three) n=3 ;; four) n=4 ;; five) n=5 ;; six) n=6 ;; seven) n=7 ;; eight) n=8 ;; nine) n=9 ;; ten) n=10 ;; eleven) n=11 ;; twelve) n=12 ;; thirteen) n=13 ;; fourteen) n=14 ;; fifteen) n=15 ;; sixteen) n=16 ;; *) n=0 ;; esac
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
# Deleting scratch files passes (friction 3.1); main's hook allowed it too.
expect_guard allow "$guard" "$tmp/repo" 'rm -f $TMPDIR/install-0d7.sh'
expect_guard allow "$guard" "$tmp/repo" "rm /tmp/claude-$uid/a.sh /tmp/claude-$uid/b.sh"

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
# Kit 1.4's forms (S4): a path, xcrun in front, and the other build tools.
for c in '/usr/bin/swift build -c release' 'xcrun xcodebuild -scheme Forge build' 'xcrun swift test' \
         'xcrun -sdk macosx swift build' 'xcrun --toolchain swift /usr/bin/xcodebuild build' 'swift run sk-native' \
         'swift package resolve' './gradlew assembleDebug' 'make -j8' 'cmake --build build/arm64 --config Release' \
         '/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild build' '~/.cargo/bin/cargo build'; do
  expect_guard deny "$tmp/guard-full-disk.sh" "$tmp/repo" "$c" 'GB free on this disk'
  expect_guard allow "$guard" "$tmp/repo" "$c"
done
for c in 'swift --version' 'xcrun simctl list devices' 'xcrun' 'cmake -S . -B build' 'xcrun -sdk macosx --show-sdk-path' 'cargo fmt'; do
  expect_guard allow "$tmp/guard-full-disk.sh" "$tmp/repo" "$c"
done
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
expect_guard deny  "$guard" "$tmp/other" 'GH_REPO=h3ckman/forge gh pr merge 241 --admin --squash' 'This PR also changes' "$off"
expect_guard deny  "$guard" "$tmp/repo" 'command gh pr merge 241 --admin --squash' 'This PR also changes' "$off"
expect_guard deny  "$guard" "$tmp/repo" '/opt/homebrew/bin/gh  pr   merge 241   --admin --squash' 'This PR also changes' "$off"
expect_guard deny  "$guard" "$tmp/repo" 'cd ../forge && gh pr merge 240 --admin --squash' 'must name its repo' "$off"
expect_guard allow "$guard" "$tmp/other" 'cd x && gh pr merge 240 --admin --squash --repo h3ckman/forge' '' "$off"
expect_guard allow "$guard" "$tmp/other" 'gh pr merge 241 --admin --squash'
expect_guard deny  "$guard" "$tmp/repo" 'if true; then gh pr merge 241 --admin --squash; fi' 'This PR also changes' "$off"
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

echo "== guard-bash: skipping the git hooks (check 11)"
for c in 'git commit --no-verify -m x' 'git commit -an' 'git commit -n -m x' 'git commit -nm x' 'git commit -m x -n' \
         'git commit --no-veri -m x' 'git -C ../forge commit --no-verify -m x' 'git push --no-verify origin HEAD:refs/heads/feat/x' \
         'git -C ../forge push --no-verify' 'git status && git commit -qan' 'git commit -F msg.txt -n' \
         'for f in a; do git commit -n -m x; done' 'if true; then git push --no-verify; fi' '{ git commit -an; }'; do
  expect_guard deny  "$guard" "$tmp/repo" "$c" 'guard-bash check 11'
  expect_guard deny  "$guard" "$tmp/repo" "$c" 'guard-bash check 11' "$off"
done
for c in 'git commit -m "no -n here"' 'git commit -am x' 'git commit -m -n' 'git commit -F -n' 'git commit -uno -m x' \
         'git commit --message --no-verify' 'git commit -m x -- -n' 'git commit --amend --no-edit' 'git commit -c HEAD' \
         'git commit -C -n' 'git commit -t -n' "git commit -m 'skip with --no-verify? never'" 'git push --verbose origin x' \
         'git commit -Sx -m y' 'git log -n 3' 'grep -n -- "--no-verify" notes.md'; do
  expect_guard allow "$guard" "$tmp/repo" "$c"
done

echo "== guard-bash: options that name a program git runs (check 13, h3ckman/forge#199)"
# Each form below ran its program on git 2.49 (ls-remote --u=, fetch --upl=, push --rece= and
# --e=, clone --u= and -qu<prog>); refused inside the sandbox and outside it.
for c in 'git fetch --upload-pack=./x origin' 'git fetch --upload-pack ./x origin' 'git fetch --upl=./x origin' \
         'git pull --upload-pack=./x origin main' 'git push --receive-pack=./x origin HEAD:refs/heads/feat/x' \
         'git push --rece=./x origin x' 'git push --exec=./x origin x' 'git push --e=./x origin x' \
         'git ls-remote --upload-pack=./x origin' 'git ls-remote --u=./x origin' 'git ls-remote --exec=./x origin' \
         'git clone --upload-pack ./x https://example.com/r' 'git clone --u=./x https://example.com/r' \
         'git clone -u ./x https://example.com/r' 'git clone -qu./x https://example.com/r' 'git clone -qu ./x https://example.com/r' \
         'git -C ../forge fetch --upl=./x' 'git remote update --upload-pack=./x' 'cd x && git fetch --upload-pack=./x' \
         'git status; git ls-remote --u ./x origin' \
         'git ls-remote -b --upload-pack=./x origin' 'git ls-remote --branch --upload-pack=./x origin' \
         'git ls-remote -c --upload-pack=./x origin' 'git fetch -m --upload-pack=./x origin' \
         'git pull -j --upload-pack=./x origin main' 'git push -b --receive-pack=./x origin x' \
         'git push --branch --exec=./x origin x' 'git fetch --origin --upload-pack=./x origin' \
         'git pull --jobs --upload-pack=./x origin' 'git remote -m --upload-pack=./x update' \
         'git --attr-source HEAD ls-remote --upload-pack=./x .' 'git --attr-source=HEAD fetch --upl=./x origin'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 13'
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 13' "$off"
done
# Options that only share a first letter, values and words after --, and a quoted mention pass.
for c in 'git fetch --update-head-ok origin' 'git fetch --unshallow origin' 'git pull --rebase origin main' \
         'git push -u origin HEAD:refs/heads/feat/x' 'git push --recurse-submodules=check origin x' 'git push --repo=origin' \
         'git pull --edit origin main' 'git clone -q -b --upload-pack https://example.com/r' 'git clone -o --u https://example.com/r' \
         'git clone -c user.name=--upload-pack https://example.com/r' 'git push -o --exec=x origin x' \
         'git fetch origin -- --upload-pack' 'git commit -m "--upload-pack is refused"' "git log --grep='--receive-pack'" \
         'git fetch origin' 'git ls-remote --heads origin' 'git clone https://example.com/r' 'git merge --upload-pack x' \
         'git fetch -j 4 origin' 'git fetch --jobs 4 origin' 'git clone --branch main --origin up https://example.com/r' \
         'git ls-remote -o --exec=x origin' 'git remote add -m --exec up https://example.com/r' \
         'git --attr-source HEAD ls-remote origin' 'git -C . --attr-source HEAD fetch origin'; do
  expect_guard allow "$guard" "$tmp/repo" "$c"
done

echo "== guard-bash: clone and init options that set what the new repo runs (check 14, h3ckman/forge#199)"
for c in 'git clone --template=./t https://example.com/x' 'git clone --te ./t https://example.com/x' \
         'git clone --templ=./t https://example.com/x' 'git init --t=./t r' 'git init --template ./t r' \
         'git -C .. init -q --tem=./t r' 'git clone --config user.name=x --template=./t https://example.com/r' \
         'git clone -c user.name=x --te ./t https://example.com/r'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 14'
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 14' "$off"
done
for c in 'git clone -c core.hooksPath=./h https://example.com/r' 'git clone --co core.hooksPath=./h https://example.com/r' \
         'git clone --config=core.fsmonitor=./x https://example.com/r' 'git clone -qccore.hooksPath=./h https://example.com/r' \
         'git clone -q -c core.sshCommand=./x https://example.com/r' 'git -C .. clone --con core.pager=x https://example.com/r' \
         'git clone -b main -c core.pager=x https://example.com/r'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'sets a config key in the new repo'
done
for c in 'git clone -c user.name=Test https://example.com/r' 'git clone --config branch.main.remote=origin https://example.com/r' \
         'git clone --no-template https://example.com/r' 'git clone --tags --checkout https://example.com/r' \
         'git clone -b main -o up https://example.com/r' 'git init -q r' 'git init --bare r.git' 'git init --object-format=sha256 r'; do
  expect_guard allow "$guard" "$tmp/repo" "$c"
done

echo "== guard-bash: push --mirror by a prefix (check 6, h3ckman/forge#199)"
for c in 'git push --m origin' 'git push --mirr origin' 'git push origin --mirror' 'git -C ../x push --mi'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 6'
done
expect_guard allow "$guard" "$tmp/repo" 'git push --no-mirror origin HEAD:refs/heads/feat/x'

echo "== guard-bash: git's dashed form is git <subcommand> (h3ckman/forge#199)"
expect_guard deny  "$guard" "$tmp/repo" 'git-config core.hooksPath ./h' 'Sessions may write only'
expect_guard deny  "$guard" "$tmp/repo" '/Library/Developer/CommandLineTools/usr/libexec/git-core/git-config core.pager x' 'Sessions may write only'
expect_guard deny  "$guard" "$tmp/repo" 'git-push --m origin' 'guard-bash check 6'
expect_guard allow "$guard" "$tmp/repo" 'git-config --get user.name'
expect_guard allow "$guard" "$tmp/repo" 'git-lfs install'

echo "== guard-bash: a command named by a variable or substitution (check 15, h3ckman/forge#199)"
for c in '$G config core.hooksPath ./h' '"$G" config core.hooksPath ./h' '${GIT} push origin x' \
         '$(which git) config core.hooksPath ./h' '`which git` config core.hooksPath ./h' \
         '"$(which git)" -c core.hooksPath=./h status' '$(which git) -c core.pager=x log' \
         'git -C $(pwd) push origin -d x' '$G --config-env=core.pager=X log' '$G -C /r config core.hooksPath x' \
         'echo ok; $(command -v git) worktree remove --force ../x'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 15'
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 15' "$off"
done
for c in '$EDITOR config.yml' '"$VENV/bin/python" -c "print(1)"' '$SHELL -c "echo hi"' '$PAGER README.md' \
         'git log $(git merge-base main HEAD)..HEAD' 'git -C "$(pwd)" status' 'x=$(git rev-parse HEAD) && echo $x' \
         'for f in $(ls); do echo $f; done' '(cd sub && git status) && git log -1' 'case $x in a) git status;; esac' \
         'echo `date` done' '"$HOME/bin/git" status'; do
  expect_guard allow "$guard" "$tmp/repo" "$c"
done
# What follows a ) is still checked as a command of its own.
expect_guard deny  "$guard" "$tmp/repo" 'case $x in a) git config core.hooksPath x;; esac' 'Sessions may write only'
expect_guard deny  "$guard" "$tmp/repo" '"$HOME/bin/git" config core.hooksPath x' 'Sessions may write only'

echo "== guard-bash: zsh glob qualifiers that run code (check 16, h3ckman/forge#199)"
for c in "ls *(e:'git config core.hooksPath x':)" 'print -l *(.e{true})' 'ls *(+myfunc)' 'echo **/*(N.e:REPLY=x:)' \
         "ls -d *(/e:'git push -f origin x':)" 'echo ok && ls *(oe:REPLY=1:)'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 16'
done
for c in 'ls *(.)' 'ls *(/)' 'ls **/*.md(N)' 'ls *(.Lm+5)' 'ls *(om[1,3])' 'f() { echo hi; }' 'echo $((e+1))' \
         'a=(e x y)' 'git log --format="%(e:x)"' "grep -E 'x(e:y)' f"; do
  expect_guard allow "$guard" "$tmp/repo" "$c"
done

echo "== guard-bash: gh and track.py only as one plain command (check 12)"
track='~/Development/forge/tools/github/track.py'
for c in 'cd x && gh pr view 1' 'gh pr list | jq .' 'gh api x > f' 'gh api x >f' 'gh pr view 1 2>&1' 'gh pr view 1; echo done' \
         'GH_PAGER=cat gh pr view 1' 'command gh pr view 1' '/opt/homebrew/bin/gh pr view 1' '"gh" pr view 1' '(gh pr view 1)' \
         'gh pr view 1 &' 'echo x | gh pr comment 1 --body-file -' 'bash -c "gh pr view 1"' 'gh pr view "$(cat n)"' \
         "$(printf 'gh pr create --body-file - <<EOF\nbody\nEOF')" "$(printf 'gh pr view 1\ngh pr view 2')" 'timeout 5 gh pr view 1' \
         "cd x && $track note 199 x" "$track list | head" "python3 $track list > out" 'python3 tools/github/track.py list' \
         "$HOME/Development/forge/tools/github/track.py list" 'python tools/github/track.py list' 'echo x | xargs gh pr view' \
         'for n in 1 2; do gh pr view $n; done' 'if gh auth status; then echo ok; fi' '{ gh pr view 1; }' \
         "while true; do $track list; done"; do
  expect_guard deny  "$guard" "$tmp/repo" "$c" 'guard-bash check 12'
  expect_guard allow "$guard" "$tmp/repo" "$c" '' "$off"
done
for c in 'gh pr view 1 --json title --jq .title' '  gh pr list --json number --jq ".[] | .number"' 'gh' \
         "gh pr create --draft --title 'a; b | c > d' --body-file pr-body.md" \
         "$track note 199 \"git -c x; a | b\"" "python3 $track list" "$track" \
         'gh api -X DELETE repos/h3ckman/forge-ios/git/refs/heads/feat/helper' \
         'git commit -m "run gh pr view 1 | jq . then cd x && gh api y > f"' "rg -n 'gh pr list | jq' docs" \
         'ghostscript -q x.ps | head' 'echo "gh pr view" > notes.md'; do
  expect_guard allow "$guard" "$tmp/repo" "$c"
done
expect_guard deny "$guard" "$tmp/repo" 'cd x && gh pr view 1' 'Run it as gh <args>'
expect_guard deny "$guard" "$tmp/repo" 'cd x && gh pr view 1' 'guard-bash check 12' '{"dangerouslyDisableSandbox": false}'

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
expect_guard deny  "$guard" "$tmp/repo" 'git --attr-source HEAD -c core.pager=./x log' 'Ask Alex to set'
expect_guard deny  "$guard" "$tmp/repo" "sh -c 'git -c core.pager=./x log'"
expect_guard deny  "$guard" "$tmp/repo" 'nice -n 5 git -c core.pager=./x log'
expect_guard deny  "$guard" "$tmp/repo" 'echo x | xargs git -c core.pager=./x log'
expect_guard deny  "$guard" "$tmp/repo" '"git" "-c" core.pager=./x log'
expect_guard allow "$guard" "$tmp/repo" 'git -c user.name=Test -c user.email=t@example.com commit -m x'
expect_guard allow "$guard" "$tmp/repo" 'git -C ../copy -c user.email=t@example.com commit -m x'
expect_guard allow "$guard" "$tmp/repo" 'git commit -c HEAD'
expect_guard allow "$guard" "$tmp/repo" 'git log -c --stat'

echo "== guard-bash and agent-guard: one wrapper reader (h3ckman/forge#298)"
# The hooks are installed apart, so each holds its own copy of the reader, between the same two
# marker lines; the copies must be the same, byte for byte, and neither hook sources a file.
reader_of() { awk '/^# ---- The wrapper reader/ { on = 1 } on { print } /^# ---- End of the wrapper reader ----$/ { exit }' "$1"; }
gb_reader=$(reader_of "$guard")
ag_reader=$(reader_of "$hooks/agent-guard.sh")
if [ -n "$gb_reader" ] && [ "$gb_reader" = "$ag_reader" ] && grep -q 'End of the wrapper reader' <<<"$gb_reader"; then
  pass "guard-bash and agent-guard hold the same wrapper reader ($(wc -l <<<"$gb_reader" | tr -d ' ') lines)"
else
  fail "guard-bash's and agent-guard's wrapper readers differ or are missing: $(diff <(printf '%s\n' "$gb_reader") <(printf '%s\n' "$ag_reader") | head -5)"
fi
if grep -nE '^[[:space:]]*(source|\.)[[:space:]]' "$guard" "$hooks/agent-guard.sh"; then
  fail "a guard sources a file, but the hooks are installed apart"
else
  pass "neither guard sources a file"
fi

echo "== guard-bash: a command behind a wrapper meets the same checks (h3ckman/forge#298)"
# env's options with a value (-P, -u in a cluster, FreeBSD's -L and -U), env -S's text (an option
# in it whose value sits outside it, and its \_ escape), timeout's -s and -k, wrappers by path
# (/usr/bin/env), the other wrappers agent-guard reads, and leading redirections.
for c in 'env -P /usr/bin git config core.hooksPath ./h' 'env -iu X git config core.hooksPath ./h' \
         "env -S 'git config core.hooksPath ./h'" "env -S'git config core.hooksPath ./h'" "env -iS 'git config core.hooksPath ./h'" \
         "env --split-string='git config core.hooksPath ./h'" "env -S'-u' X git config core.hooksPath ./h" \
         "env -S 'git\\_config\\_core.hooksPath\\_./h'" "env -S '-i -P /usr/bin git config core.hooksPath ./h'" \
         'env -L alex git config core.hooksPath ./h' 'env -U alex/staff git config core.hooksPath ./h' \
         'timeout -s KILL 5 git config core.hooksPath ./h' 'timeout --signal KILL 5 git config core.hooksPath ./h' \
         'timeout -k 1 5 git config core.hooksPath ./h' 'timeout --kill-after 1 5 git config core.hooksPath ./h' \
         '/usr/bin/env git config core.hooksPath ./h' '/usr/bin/timeout 5 git config core.hooksPath ./h' \
         '/usr/bin/nice -n 5 git config core.hooksPath ./h' 'exec -a x git config core.hooksPath ./h' \
         '/usr/bin/time -o t.txt git config core.hooksPath ./h' 'caffeinate -t 5 git config core.hooksPath ./h' \
         'stdbuf -o L git config core.hooksPath ./h' 'watch -n 5 git config core.hooksPath ./h' \
         '>/dev/null git config core.hooksPath ./h' '2>/dev/null git config core.hooksPath ./h' \
         '2> err.log git config core.hooksPath ./h' '</dev/null git config core.hooksPath ./h' \
         'env -i >/dev/null git config core.hooksPath ./h' 'sudo -u alex git config core.hooksPath ./h'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'Sessions may write only'
done
for c in 'env -P /usr/bin git fetch --upload-pack=./x origin' "env -S 'git fetch --upl=./x origin'" \
         'timeout -s KILL 5 git fetch --upload-pack=./x origin' '/usr/bin/env git ls-remote --u=./x origin' \
         '>/dev/null git push --rece=./x origin x' "env -S'-u' X git fetch --upl=./x origin"; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 13'
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 13' "$off"
done
for c in 'env -P /usr/bin git -c core.pager=./x log' "env -S 'git -c core.pager=./x log'" \
         'timeout -s KILL 5 git -c core.pager=./x log' '>/dev/null git -c core.pager=./x log'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'Ask Alex to set'
done
for c in "env -S 'GIT_PAGER=./x git log'" "env -S 'X=1 GIT_PAGER=./x' git log" '>/dev/null GIT_PAGER=./x git log'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'GIT_'
done
expect_guard deny "$guard" "$tmp/repo" 'timeout -s KILL 5 git push -uf origin main' 'so Alex can approve it'
expect_guard deny "$guard" "$tmp/repo" "env -S 'git commit --no-verify -m x'" 'guard-bash check 11'
expect_guard deny "$guard" "$tmp/repo" '/usr/bin/env git worktree remove ../x' 'guard-bash check 10'
# gh behind the same wrappers isn't plain (check 12).
for c in 'env -P /usr/bin gh pr view 1' "env -S 'gh pr view 1'" 'timeout -s KILL 5 gh pr view 1' \
         '/usr/bin/env gh pr view 1' '>/dev/null gh pr view 1' "env -S'-u' X gh pr view 1" 'env -L alex gh pr view 1'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 12'
done
# The same commands typed plain, and wrappers around commands that aren't git, still pass.
for c in 'env -P /usr/bin git status' 'env -iu X git log -1' "env -S 'git fetch origin'" 'timeout -s KILL 5 git fetch origin' \
         '/usr/bin/env git status' '>/dev/null git status' '2>/dev/null git log -1' "env -S 'rg -n git' tools" \
         "env -S 'echo git config core.hooksPath x'" "env -S'-u' X git status" "env -S 'git\\_status'" \
         'env -L alex git log -1' 'timeout --signal=KILL 5 git status' 'exec -a x git status' \
         'env -S "# git config core.hooksPath x"' "env -S 'rg\\cgit config core.hooksPath x'" \
         'env -P /usr/bin rg -n "git config" tools' '/usr/bin/time -o t.txt git status'; do
  expect_guard allow "$guard" "$tmp/repo" "$c"
done

# A redirection's & or | stays in its word, a target after >& or <& is skipped, and inside double
# quotes a backslash goes only before $ ` " \ (the review of 4427e54).
for c in '2>&1 git config core.hooksPath ./h' '>&/dev/null git config core.hooksPath ./h' '2>|err git config core.hooksPath ./h' \
         '>& /dev/null git config core.hooksPath ./h' '2>& 1 git config core.hooksPath ./h' '<& 0 git config core.hooksPath ./h' \
         'env -S "git\_config\_core.hooksPath\_./h"' 'true; 2>&1 git config core.hooksPath ./h'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'Sessions may write only'
done
for c in '2>&1 gh pr view 1' '>& /dev/null gh pr view 1' 'env -S "gh\_pr\_view\_1"'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 12'
done
for c in 'git switch main 2>&1' 'git status 2>&1 | head -3' 'git log -1 >&2' 'git fetch origin 2>&1 && git status' \
         'git status &>/dev/null; git log -1' 'git log -1 2>|err' 'git commit -m "path C:\temp\new"' 'git log --grep="a\|b"' \
         'echo "\$HOME and \"quoted\"" > x.txt' 'git status |& head -3'; do
  expect_guard allow "$guard" "$tmp/repo" "$c"
done
expect_guard deny "$guard" "$tmp/repo" 'git status 2>&1 && git config core.hooksPath ./h' 'Sessions may write only'
expect_guard deny "$guard" "$tmp/repo" 'git status |& git config core.hooksPath ./h' 'Sessions may write only'
expect_guard deny "$guard" "$tmp/repo" '"git" commit -m "a\"b" --no-verify' 'guard-bash check 11'
# An escaped \> or \< is a plain character, so the & or | after it runs in the background or pipes
# (the review of 91d739b); an escaped backslash before > leaves the redirection as it is.
for c in 'echo \>& git config core.hooksPath ./h' 'echo \<& git config core.hooksPath ./h' \
         'echo \>| git config core.hooksPath ./h' 'echo a\\\>& git config core.hooksPath ./h'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'Sessions may write only'
done
expect_guard allow "$guard" "$tmp/repo" 'echo \\>& git config core.hooksPath ./h'
# env -S replaces ${NAME} with the variable's value, so the guard can't know what its text runs.
for c in "env -S '\${X}' git config core.hooksPath ./h" "env -S '\${X}' gh pr view 1" "env -S 'git \${X} config core.hooksPath ./h'" \
         "env -S'\${G}' config core.hooksPath ./h"; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 15'
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 15' "$off"
done
expect_guard allow "$guard" "$tmp/repo" "rg -n 'env -S \${X}' tools"

echo "== guard-bash: git archive --exec (check 13, h3ckman/forge#298)"
for c in 'git archive --remote=origin --exec=./x HEAD' 'git archive --remote origin --exec ./x HEAD' \
         'git archive --remote=origin --e=./x HEAD' 'git archive --exe=./x --remote=origin HEAD' \
         'git -C .. archive --format=tar --exec=./x --remote=origin HEAD' 'env -S "git archive --exec=./x --remote=o HEAD"'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 13'
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 13' "$off"
done
for c in '$G archive --remote=origin --exec=./x HEAD' '$(which git) archive --remote=origin HEAD'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'guard-bash check 15'
done
for c in 'git archive --format=tar HEAD' 'git archive -o out.tar HEAD' 'git archive --remote=origin HEAD' \
         'git archive -o --exec=x HEAD' 'git archive HEAD -- --exec' 'git archive --prefix=x/ HEAD'; do
  expect_guard allow "$guard" "$tmp/repo" "$c"
done

echo "== guard-bash: clone -c by any spelling (check 14, h3ckman/forge#298)"
# The first-words deny rules (git clone *-c *, *--con*) miss these; check 14 reads them.
for c in 'git clone -ccore.sshCommand=./x https://example.com/r' 'git clone -qc core.sshCommand=./x https://example.com/r' \
         'git clone --co=core.sshCommand=./x https://example.com/r' 'git clone -qccore.sshCommand=./x https://example.com/r' \
         'git clone --c core.sshCommand=./x https://example.com/r' 'timeout -s KILL 5 git clone -ccore.sshCommand=./x https://example.com/r'; do
  expect_guard deny "$guard" "$tmp/repo" "$c" 'sets a config key in the new repo'
  expect_guard deny "$guard" "$tmp/repo" "$c" 'sets a config key in the new repo' "$off"
done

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

echo "== guard-bash: forced worktree removals that would lose commits (check 5)"
# Check 10 refuses every remove inside the sandbox, so the cases check 5 lets through run with it off.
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
expect_guard deny  "$guard" "$tmp/wtr" "git worktree remove --force $tmp/wtr-lose" 'second unpushed' "$off"
expect_guard allow "$guard" "$tmp/wtr" "git worktree remove --force $tmp/wtr-clean" '' "$off"
expect_guard allow "$guard" "$tmp/wtr" "git worktree remove $tmp/wtr-lose" '' "$off"
expect_guard allow "$guard" "$tmp/wtr" "grep -n 'git worktree remove --force' notes.md"
# The tip is a merged PR's head, so it and the commit under it are kept.
echo "$tip" > "$tmp/bin/merged-heads"
expect_guard allow "$guard" "$tmp/wtr" "git worktree remove --force $tmp/wtr-lose" '' "$off"
expect_guard allow "$guard" "$tmp/repo" "git -C $tmp/wtr worktree remove -f wtr-lose" '' "$off"
: > "$tmp/bin/merged-heads"

echo "== guard-bash: a worktree remove inside the sandbox (check 10)"
# Inside the sandbox every remove is refused, forced or not, with or without a folder named;
# the same command with the sandbox off passes (check 5 above still applies to it).
for c in "git worktree remove $tmp/wtr-clean" "git worktree remove --force $tmp/wtr-clean" \
         "git -C $tmp/wtr worktree remove wtr-clean" "cd $tmp/wtr && git worktree remove $tmp/wtr-clean" \
         "git status; git worktree remove $tmp/wtr-clean" "sh -c 'git worktree remove $tmp/wtr-clean'" \
         'git worktree remove'; do
  expect_guard deny  "$guard" "$tmp/wtr" "$c" 'Re-run the same command with the sandbox off'
  expect_guard allow "$guard" "$tmp/wtr" "$c" '' "$off"
done
expect_guard deny  "$guard" "$tmp/wtr" "git worktree remove $tmp/wtr-clean" 'finish-worktree.sh' '{"dangerouslyDisableSandbox": false}'
# The rest of git worktree, and a mention in quotes, still pass inside the sandbox.
expect_guard allow "$guard" "$tmp/wtr" 'git worktree list'
expect_guard allow "$guard" "$tmp/wtr" "git worktree add $tmp/wtr-new main"
expect_guard allow "$guard" "$tmp/wtr" "git worktree prune"
expect_guard allow "$guard" "$tmp/wtr" "git commit -m 'git worktree remove is refused in the sandbox'"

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
expect_guard deny  "$guard" "$HOME" 'cd /x && GH_REPO=h3ckman/forge gh pr merge 241 --admin --squash' 'This PR also changes' "$off"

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
         'gh' 'gh pr' 'export' 'env' 'FOO=1' 'git worktree' 'git -C'; do
  expect_guard allow "$guard" "$tmp/repo" "$c"
done

echo "== guard-bash: the crossing, a sandboxed checkout over protected files (check 7)"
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
# A merge writes only what the target changed since the merge base and HEAD doesn't already hold
# (Alex, 2026-12-18; forge-ios's umbrella, where both branches took Kit 1.0.0 in their own PRs).
kit_repo "$tmp/kit-same" https://github.com/h3ckman/forge-ios.git
for b in umbrella finish other; do git -C "$tmp/kit-same" switch -q -c "$b" main; done
for b in umbrella:release finish:release other:different; do
  git -C "$tmp/kit-same" switch -q "${b%%:*}"
  mkdir -p "$tmp/kit-same/.claude/agents"
  echo "${b#*:}" > "$tmp/kit-same/.claude/agents/e.md"
  echo "${b%%:*}" > "$tmp/kit-same/docs/${b%%:*}.md"
  git -C "$tmp/kit-same" add -A && git -C "$tmp/kit-same" commit -q -m "Kit on ${b%%:*}"
done
git -C "$tmp/kit-same" switch -q umbrella
expect_guard allow "$guard" "$tmp/kit-same" 'git merge --no-ff finish'
expect_guard allow "$guard" "$tmp/kit-same" 'git merge main'
expect_guard deny  "$guard" "$tmp/kit-same" 'git merge --no-ff other' '.claude/agents/e.md'
expect_guard deny  "$guard" "$tmp/kit-same" 'git merge agents' '.claude/agents/e.md'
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
# The scripts the fragment allows unprompted: a main checkout's are refused, a worktree's own pass.
for r in "$frag" "$deep"; do
  git -C "$r" switch -q -c prune-edit main
  mkdir -p "$r/tools/claude"
  echo 'echo pruned' > "$r/tools/claude/prune-branches.sh"
  git -C "$r" add tools/claude/prune-branches.sh
  git -C "$r" commit -q -m prune-edit
  git -C "$r" switch -q main
done
expect_guard deny  "$guard" "$frag" 'git switch prune-edit' 'tools/claude/prune-branches.sh'
expect_guard allow "$guard" "$frag" 'git switch prune-edit' '' "$off"
expect_guard allow "$guard" "$deep" 'git switch prune-edit'
# The director's pull in a main checkout runs outside the sandbox (excludedCommands), and passes.
expect_guard allow "$guard" "$frag" 'git pull --ff-only'
if jq -e '.sandbox.excludedCommands | index("git pull *")' "$here/settings-fragment.json" >/dev/null; then
  pass "settings fragment: git pull runs outside the sandbox, so a main checkout still takes its tools/claude/ updates"
else
  fail "settings fragment: git pull isn't excluded from the sandbox"
fi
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
  expect_guard deny "$guard" "$tmp/work" "$c" 'scratch:<worktree folder name>: <why>'
done
expect_guard deny "$guard" "$tmp/work" 'git checkout HEAD -- a.txt' "Don't write those files another way (git show ... >, cp, an editor) to get past this"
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
# Resolving one's own merge conflict (#202): --ours or --theirs passes when every path is
# unmerged and nothing else under them would be lost.
git init -q -b main "$tmp/conflict"
printf 'base\n' > "$tmp/conflict/c.txt"
printf 'base\n' > "$tmp/conflict/d.txt"
git -C "$tmp/conflict" add -A && git -C "$tmp/conflict" commit -q -m base
git -C "$tmp/conflict" switch -q -c other
printf 'other\n' > "$tmp/conflict/c.txt" && git -C "$tmp/conflict" commit -q -am other
git -C "$tmp/conflict" switch -q main
printf 'main\n' > "$tmp/conflict/c.txt" && git -C "$tmp/conflict" commit -q -am main
git -C "$tmp/conflict" merge -q other >/dev/null 2>&1
for c in 'git checkout --ours c.txt' 'git checkout --theirs -- c.txt' 'git restore --ours c.txt' 'git restore --theirs -- c.txt' \
         'git checkout --theirs .'; do
  expect_guard allow "$guard" "$tmp/conflict" "$c"
done
printf 'edit\n' >> "$tmp/conflict/d.txt"
for c in 'git checkout --ours c.txt d.txt' 'git checkout --theirs -- c.txt d.txt' 'git restore --ours c.txt d.txt' \
         'git restore --theirs -- c.txt d.txt' 'git checkout --theirs .' 'git checkout --ours d.txt' 'git checkout -- c.txt' 'git checkout -- d.txt'; do
  expect_guard deny "$guard" "$tmp/conflict" "$c" 'guard-bash check 8'
done
git -C "$tmp/conflict" merge --abort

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
# The session's own scratch entry drops, tagged with its worktree's folder name, work (S3);
# another worktree's (work-2, whose name only starts the same) and an untagged one don't.
git -C "$tmp/work" stash clear
rm -f "$tmp/work/u.txt"
for m in 'scratch:work: try a fix' 'scratch:work-2: theirs' 'notes: scratch:work: not first'; do
  printf '%s\n' "$m" >> "$tmp/work/a.txt"
  git -C "$tmp/work" stash push -q -m "$m" -- a.txt
done
for c in 'git stash drop stash@{2}' 'git stash drop -q stash@{2}' 'git stash drop 2' "git -C $tmp/work stash drop stash@{2}"; do
  expect_guard allow "$guard" "$tmp/work" "$c"
done
expect_guard deny  "$guard" "$tmp/work" 'git stash drop stash@{1}' 'Apply it first'
expect_guard deny  "$guard" "$tmp/work" 'git stash drop' 'scratch:<worktree folder name>: <why>'
expect_guard deny  "$guard" "$tmp/work" 'git stash drop' "the folder name of the worktree you work in is work."
expect_guard deny  "$guard" "$tmp/work" 'git stash clear' 'Apply it first'
# The tag is matched against the worktree the session works in, never a git -C target: work-2,
# a worktree of the same repo, drops its own entry, and neither drops the other's by naming it.
git -C "$tmp/work" worktree add -q --detach "$tmp/work-2"
expect_guard allow "$guard" "$tmp/work-2" 'git stash drop stash@{1}'
expect_guard deny  "$guard" "$tmp/work" "git -C ../work-2 stash drop stash@{1}" 'Apply it first'
expect_guard deny  "$guard" "$tmp/work" "git -C $tmp/work-2 stash drop stash@{1}" 'Apply it first'
expect_guard deny  "$guard" "$tmp/work-2" "git -C ../work stash drop stash@{2}" 'Apply it first'
expect_guard deny  "$guard" "$tmp/work-2" "cd ../work && git stash drop stash@{2}" 'Apply it first'
git -C "$tmp/work" worktree remove --force "$tmp/work-2"
git -C "$tmp/work" stash clear

echo "== guard-bash: the corpus (h3ckman/forge#202's false positives, the research's incidents)"
# #202's false positives pass.
for c in 'grep -n "ask on git\|git config ask\|git -c ask\|asks" tools/claude/hooks/guard-bash.sh; grep -n "skip-snapshots\|git config\|git -c\|\.permissions" tools/claude/test.sh | head -60' \
         "$(printf 'cat > "$TMPDIR/shape.pl" <<'"'"'EOF'"'"'\ns/x/"Bash(git push --force*)"/\nEOF\nperl -0pi "$TMPDIR/shape.pl" tools/claude/test.sh && echo ok')" \
         "$(printf 'cat > "$TMPDIR/cases.txt" <<'"'"'EOF'"'"'\ngh pr merge 317 --merge --admin\nEOF')" \
         'git -C $TMPDIR/copy -c user.email=x@x -c user.name=x commit -qm c' \
         'rm -f scripts/a.sh $TMPDIR/install-0d7.sh' \
         "sed -i '' '69s/.*/Sessions refuse \`git config\` writes outside the allowlist and \`git -c\`./' ~/.claude/briefs/x/team-rules.md" \
         "for c in 'trash /tmp/claude-$uid/x.sh'; do echo \"\$c\"; done" \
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
# Kit 1.3.0's allow list (h3ckman/forge#275): exactly this reviewed list of read-only commands, and
# from kit 1.4.0 the kit's two clean-up scripts by their ~/ paths, as the exclusions type them,
# each of which refuses work it could lose by itself (Alex, 2026-12-20: auto mode had refused a
# prune --apply). The exact list is the guarantee; the pattern below only catches an interpreter
# (a .sh extension isn't one) or gh api slipping in, and nothing a deny or ask rule names may be
# allowed. magick identify is left out: it runs Ghostscript on PS, EPS and PDF files. Of the app's
# own tools (mcp__ccd_*), which keep their prompts (Alex, 2026-12-19), only set_monitor is allowed,
# so a child turns on Auto-fix for its own PR (Alex, 2026-12-23).
if jq -e '. as $r | .permissions.allow as $a
          | $a == ["Bash(xcrun xcresulttool get *)", "Bash(xcrun simctl list *)", "Bash(gh event listen *)",
                  "Bash(~/Development/forge/tools/claude/finish-worktree.sh *)",
                  "Bash(~/Development/forge/tools/claude/prune-branches.sh *)",
                  "mcp__ccd_pr__set_monitor"]
            and [$a[] | select(startswith("mcp__"))] == ["mcp__ccd_pr__set_monitor"]
            and ([$a[] | select(test("python|node|ruby|perl|(?<!\\.)\\b(ba|z)?sh\\b|eval|gh api"))] | length) == 0
            and ([$a[] as $x | ($r.permissions.deny + $r.permissions.ask) | index($x) | select(. != null)] | length) == 0' \
     "$here/settings-fragment.json" >/dev/null; then
  pass "settings fragment: allows only its read-only commands, the two clean-up scripts by their ~/ paths and, of the app's tools, only set_monitor"
else
  fail "settings fragment: permissions.allow is $(jq -c .permissions.allow "$here/settings-fragment.json")"
fi
# Item 12 of kit 1.2.0: gh, the build tools and track.py by its ~/ path run outside the sandbox;
# kit 1.3.0 adds finish-worktree.sh by its ~/ path, and kit 1.4.0 prune-branches.sh.
# An entry matches the command as typed and ~ isn't expanded, so none names an absolute home path.
if jq -e '.sandbox.excludedCommands as $e
          | (["gh *", "xcodebuild *", "swift *", "xcrun *", "cargo *", "~/Development/forge/tools/github/track.py *",
              "python3 ~/Development/forge/tools/github/track.py *",
              "~/Development/forge/tools/claude/finish-worktree.sh *", "~/Development/forge/tools/claude/prune-branches.sh *"] - $e) == []
            and ($e | map(select(test("/Users/|/home/"))) | length) == 0' "$here/settings-fragment.json" >/dev/null; then
  pass "settings fragment: excludes gh, the build tools, track.py, finish-worktree.sh and prune-branches.sh by their ~/ paths, and names no home folder"
else
  fail "settings fragment: excludedCommands is $(jq -c .sandbox.excludedCommands "$here/settings-fragment.json")"
fi

echo "== agent-guard"
ag="$hooks/agent-guard.sh"
# The stand-in for the sandbox's temp folder: a real folder, as the hook requires.
mkdir -p "$tmp/sandbox-tmp"
# ag_expect <role> <deny|allow> <tool> <input key> <input value>: the agent works in $tmp/wt.
ag_expect() {
  local role=$1 want=$2 tool=$3 key=$4 value=$5 out got
  out=$(jq -nc --arg t "$tool" --arg d "$tmp/wt" --arg k "$key" --arg v "$value" \
    '{tool_name: $t, cwd: $d, tool_input: {($k): $v}}' \
    | TMPDIR="$tmp/agent-tmp" AGENT_GUARD_SANDBOX_TMP="${ag_sandbox_tmp-$tmp/sandbox-tmp}" "$ag" "$role")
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
# The sandbox's temp folder, which the verifier's Bash sees as $TMPDIR, and its /private form; the hook's
# own default, with the test's stand-in (AGENT_GUARD_SANDBOX_TMP) left empty.
ag_sandbox_tmp= ag_expect verifier allow Write file_path "/tmp/claude-$uid/verify/check-3.log"
ag_sandbox_tmp= ag_expect verifier allow Write file_path "/private/tmp/claude-$uid/check-3.log"
ag_sandbox_tmp= ag_expect verifier deny  Write file_path "/tmp/claude-$uid"
ag_sandbox_tmp= ag_expect verifier deny  Write file_path "/tmp/claude-$uid-other/x.log"
ag_sandbox_tmp= ag_expect verifier deny  Write file_path "/tmp/claude-$((uid + 1))/x.log"
ag_sandbox_tmp= ag_expect verifier deny  Write file_path "/tmp/claude-$uid/../x.log"
# The harness's own files there stay off limits; a file that only names tasks passes.
ag_sandbox_tmp= ag_expect verifier deny  Write file_path "/tmp/claude-$uid/claude-settings-0123abcd.json"
ag_sandbox_tmp= ag_expect verifier deny  Write file_path "/tmp/claude-$uid/-Users-x-wt/0b1c/tasks/b1.output"
ag_sandbox_tmp= ag_expect verifier deny  Edit  file_path "/private/tmp/claude-$uid/tasks/b2.output"
ag_sandbox_tmp= ag_expect verifier allow Write file_path "/tmp/claude-$uid/verify/notes-tasks.md"
ag_expect verifier deny  Write file_path "$tmp/sandbox-tmp/x/tasks/b3.output"
# The stand-in counts only as an existing folder under /tmp, /private/tmp or /var/folders.
ag_sandbox_tmp=/ ag_expect verifier deny  Write file_path "/etc/x.conf"
ag_sandbox_tmp=/usr ag_expect verifier deny  Write file_path "/usr/x.log"
ag_sandbox_tmp=/tmp/no-such-folder-$uid ag_expect verifier deny  Write file_path "/tmp/no-such-folder-$uid/x.log"
ag_sandbox_tmp=/tmp ag_expect verifier deny  Write file_path "/tmp/x.log"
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

# Harness tools that write nothing pass for every role (S1); any other tool not on the list is
# still denied to the architect and reviewer.
for role in architect engineer reviewer verifier; do
  for t in SubagentHandback ToolSearch Skill TodoWrite; do
    ag_expect "$role" allow "$t" message 'x'
  done
done
for role in architect reviewer; do
  ag_expect "$role" deny MysteryTool message 'x'
  ag_expect "$role" deny Agent prompt 'start a session'
done

# The architect and reviewer search with rg and git grep (S17): metacharacters only in a quoted
# pattern, and none of the options that run a program.
for role in architect reviewer; do
  for c in 'rg -n "gh pr|git push" tools' "rg -n 'a\$|b>c' docs" 'rg -n -e foo -e bar' 'rg --files' 'rg' \
           'git grep -n "x|y" -- docs' 'git grep -e foo' "git grep -n 'semi;colon & amp'" 'rg -n "a\"b" .'; do
    ag_expect "$role" allow Bash command "$c"
  done
  for c in 'rg --pre cat x' 'rg --pre=cat x' "rg --pre-glob '*.pdf' x" 'rg --hostname-bin=./x --hyperlink-format=default x' \
           'git grep -O x' 'git grep --open-files-in-pager=vi x' 'git grep --open x' 'git grep -iO x' 'git grep --textconv x' \
           'rg x | head' 'rg x > out' 'rg x < in' 'rg "$(rm -rf x)" .' 'rg "`id`" .' 'rg x; rm y' 'rg x $HOME' \
           "rg 'unclosed" 'git grep x && git push' "$(printf 'rg x\nrm y')" 'rg x (y)'; do
    ag_expect "$role" deny Bash command "$c"
  done
done
ag_expect engineer allow Bash command 'rg --pre cat x'

# gh is read by its leading words (S10, h3ckman/forge#189): a mention passes, a run is denied.
ag_expect architect allow Bash command 'git commit -m "Plan: when gh is down, the parent waits"'
ag_expect reviewer  allow Bash command 'rg -n "gh pr view" tools'
ag_expect engineer  allow Bash command 'git commit -m "Run gh from the parent" -- a.swift'
ag_expect engineer  allow Bash command 'rg -n "gh api" tools | head -5'
ag_expect verifier  allow Bash command "grep -rn 'gh pr create' tools"
ag_expect verifier  allow Bash command 'ls ~/.config/ghostty'
ag_expect engineer  allow Bash command 'for f in a b; do rg -n "gh pr" "$f"; done'
ag_expect engineer  allow Bash command 'if true; then git commit -m "gh is the parent'"'"'s"; fi'
ag_expect engineer  allow Bash command 'echo 1 | xargs -I {} rg -n gh {}'
ag_expect verifier  allow Bash command "find . -name '*.md' -exec grep -l 'gh pr' {} +"
ag_expect engineer  allow Bash command 'rg -n gh tools 2>&1 | head -3'
ag_expect engineer  allow Bash command 'echo gh >/dev/null 2>&1'
ag_expect verifier  allow Bash command "env -S 'rg -n gh' tools"
ag_expect verifier  allow Bash command 'swift test 2>&1 | tail -5'
ag_expect verifier  allow Bash command "env -S '-i rg -n gh' tools"
ag_expect engineer  allow Bash command 'rg -n gh tools 2>|err.log'
for role in architect engineer reviewer verifier; do
  for c in 'gh pr view 1' 'env FOO=1 gh pr view 1' 'echo 1 | xargs gh pr view' 'bash -c "gh pr view 1"' \
           "sh -c 'cd x && gh api user'" 'eval gh pr view 1' 'echo "$(gh pr view 1)"' 'echo `gh pr view 1`' \
           'timeout 5 gh pr view 1' "$(printf 'true\ngh pr view 1')" 'find . -maxdepth 0 -exec gh pr create --fill \;' \
           'find . -execdir /opt/homebrew/bin/gh pr view 1 {} +' 'find . -ok gh api user \;' 'watch -n 5 gh pr checks 1' \
           'parallel gh pr view ::: 1 2' 'caffeinate -i gh run watch 1' \
           'for n in 1 2; do gh pr checks $n; done' 'if true; then gh pr view 1; fi' '{ gh pr view 1; }' \
           'echo 1 | xargs -I {} gh pr view {}' 'env -u X gh pr view 1' "find . -exec sh -c 'gh api user' \\;" \
           'while true; do gh run watch 1; done' 'if gh auth status; then echo ok; fi' '! gh pr view 1' \
           'sudo -u alex gh pr view 1' 'timeout -s KILL 5 gh pr view 1' 'nice -n 5 gh pr view 1' \
           'find . -exec bash -lc "cd x && gh api user" \;' 'env -S gh pr view 1' "env -S 'gh pr view 1'" \
           "env --split-string='gh pr view 1'" "env -S'gh pr view 1'" '/usr/bin/env gh pr view 1' \
           'echo 1 | /usr/bin/xargs gh pr view' '>/dev/null gh pr view 1' '2>&1 gh pr view 1' '2> err.log gh pr view 1' \
           '&>/dev/null gh pr view 1' 'env -i >/dev/null gh pr view 1' 'echo 1 | xargs -S 255 gh pr view' \
           "env -iS 'gh pr view 1'" 'env -iu X gh pr view 1' "env --split='gh pr view 1'" "env --s='gh pr view 1'" \
           "env --split 'gh pr view 1'" "env -S '-i gh pr view 1'" "env -S '-u X gh pr view 1'" 'env -P /usr/bin gh pr view 1' \
           'env --unset X gh pr view 1' 'env --un=X gh pr view 1' '2>|err gh pr view 1' '2>| err gh pr view 1' \
           "env -S'-u' X gh pr view 1" "env -S '-u' X gh pr view 1" "env -S 'gh\\_pr\\_view'" "env -S 'gh\\_pr\\_view\\_1'" \
           'env -L alex gh pr view 1' 'env -U alex gh pr view 1' 'env -L alex/staff gh pr view 1' 'env -iL alex gh pr view 1' \
           "env -S '-L alex' gh pr view 1" 'timeout --signal KILL 5 gh pr view 1' 'timeout -k 1 5 gh pr view 1' \
           'exec -a x gh pr view 1' '/usr/bin/time -o t.txt gh pr view 1' 'sudo -T 5 gh pr view 1' \
           '>& /dev/null gh pr view 1' '2>& 1 gh pr view 1' '<& 0 gh pr view 1' 'env -S "gh\_pr\_view\_1"' \
           'echo \>& gh pr view 1' 'echo \<& gh pr view 1' 'echo \>| gh pr view 1' "env -S '\${X}' gh pr view 1" \
           "env -S'\${G}h' pr view 1"; do
    ag_expect "$role" deny Bash command "$c"
  done
done
# What env -S's text holds is read in its place, so a command that isn't gh still passes.
ag_expect engineer allow Bash command "env -S'-u' X rg -n gh tools"
ag_expect engineer allow Bash command "env -S 'rg\\_-n\\_gh' tools"
ag_expect engineer allow Bash command 'env -L alex rg -n gh tools'
ag_expect engineer allow Bash command "env -S 'rg -n x \\c gh pr view 1'"
ag_expect engineer allow Bash command "env -S '# gh pr view 1' rg -n x"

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

echo "== subagent-handback"
sh_hook="$hooks/subagent-handback.sh"
mkdir -p "$tmp/sub"
# Transcripts built here in the shape Claude Code writes: a hand-back is a tool_use, and its
# outcome a tool_result with the same tool_use_id. none has no hand-back; refused has one a hook
# refused (is_error true); done has one delivered (is_error false), after a line that isn't JSON;
# unanswered has a hand-back with no result yet (a delivered one's success result is the last
# record, and may not be on disk when SubagentStop fires); mixed has a refused one, then a
# delivered one.
sub_use() { printf '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"%s","name":"%s","input":{"message":"DONE"}}]}}\n' "$1" "$2"; }
sub_result() { printf '{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"%s","is_error":%s,"content":[{"type":"text","text":%s}]}]}}\n' "$1" "$2" "$3"; }
refused_text='"PreToolUse:SubagentHandback hook error: [agent-guard.sh reviewer]: SubagentHandback isn'"'"'t one of its tools."'
{ printf '%s\n' '{"type":"user","message":{"content":"Deliver this with SubagentHandback as your last step."}}'; sub_use t1 Bash; sub_result t1 false '"ok"'; } > "$tmp/sub/none.jsonl"
{ cat "$tmp/sub/none.jsonl"; sub_use t2 SubagentHandback; sub_result t2 true "$refused_text"; } > "$tmp/sub/refused.jsonl"
{ cat "$tmp/sub/none.jsonl"; echo 'not json'; sub_use t3 SubagentHandback; sub_result t3 false '"{\"success\":true}"'; } > "$tmp/sub/done.jsonl"
{ cat "$tmp/sub/none.jsonl"; sub_use t4 SubagentHandback; } > "$tmp/sub/unanswered.jsonl"
{ cat "$tmp/sub/refused.jsonl"; sub_use t5 SubagentHandback; sub_result t5 false '"{\"success\":true}"'; } > "$tmp/sub/mixed.jsonl"
# A refused hand-back beside another tool's success: that success isn't the hand-back's.
{ cat "$tmp/sub/none.jsonl"; sub_use t6 SubagentHandback; sub_result t6 true "$refused_text"; sub_result t1 false '"{\"success\":true}"'; } > "$tmp/sub/other-id.jsonl"
sub_case() {  # sub_case <want: none|block|notice> <name> <agent_type> <transcript> [stop_hook_active]
  local out got
  out=$(jq -nc --arg a "$3" --arg t "$4" --argjson s "${5:-false}" \
    '{hook_event_name: "SubagentStop", agent_type: $a, agent_transcript_path: $t, stop_hook_active: $s, last_assistant_message: "Done."}' | "$sh_hook")
  if [ -z "$out" ]; then got=none
  elif jq -e '.decision == "block" and .reason == "Deliver your report with SubagentHandback, then stop."' >/dev/null <<<"$out"; then got=block
  elif jq -e '.systemMessage' >/dev/null <<<"$out"; then got=notice
  else got="other: $out"; fi
  if [ "$got" = "$1" ]; then pass "subagent-handback: $2 ($got)"; else fail "subagent-handback: $2 (got $got, want $1)"; fi
}
for a in architect engineer researcher reviewer verifier; do
  sub_case block "$a without a report is sent back" "$a" "$tmp/sub/none.jsonl"
  sub_case none "$a with its report delivered stops" "$a" "$tmp/sub/done.jsonl"
done
sub_case block "a refused hand-back isn't a report" reviewer "$tmp/sub/refused.jsonl"
sub_case none "a hand-back with no result on disk yet counts as delivered" engineer "$tmp/sub/unanswered.jsonl"
sub_case block "a refused hand-back beside another tool's success is still refused" verifier "$tmp/sub/other-id.jsonl"
sub_case none "a refused hand-back, then a delivered one" architect "$tmp/sub/mixed.jsonl"
sub_case none "sent back once already, it stops" reviewer "$tmp/sub/none.jsonl" true
out=$(jq -nc --arg t "$tmp/sub/none.jsonl" '{hook_event_name: "SubagentStop", agent_type: "reviewer", agent_transcript_path: $t}' | "$sh_hook")
if [ -z "$out" ]; then pass "subagent-handback: no stop_hook_active in the input, so it never blocks"; else fail "subagent-handback: without stop_hook_active it said: $out"; fi
sub_case none "other agents are left alone" Explore "$tmp/sub/none.jsonl"
sub_case none "an empty agent type (an internal agent) is left alone" '' "$tmp/sub/none.jsonl"
sub_case notice "a transcript it can't read: stops, and says so" engineer "$tmp/sub/missing.jsonl"
mkdir -p "$HOME/sub" && cp "$tmp/sub/done.jsonl" "$HOME/sub/done.jsonl"
sub_case none "a ~/ path is read from HOME" verifier '~/sub/done.jsonl'
# Registered on SubagentStop for exactly the role agents, in the fragment and the repos' block.
for f in settings-fragment.json settings-hooks.json; do
  if jq -e '.hooks.SubagentStop | length == 1 and .[0].matcher == "^(architect|engineer|researcher|reviewer|verifier)$"
            and (.[0].hooks[0].command | test("/\\.claude/hooks/subagent-handback\\.sh"))' "$here/$f" >/dev/null; then
    pass "$f: subagent-handback on SubagentStop for the role agents"
  else
    fail "$f: SubagentStop is $(jq -c '.hooks.SubagentStop' "$here/$f")"
  fi
done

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
# Its instructions as forge DOC-14 lays them out: AGENTS.md, and CLAUDE.md as the one line @AGENTS.md.
echo '# Agent guide' > "$tmp/ss-ios/AGENTS.md"
echo '@AGENTS.md' > "$tmp/ss-ios/CLAUDE.md"
git -C "$tmp/ss-ios" add -A && git -C "$tmp/ss-ios" commit -q -m init
echo "TEAM = X" > "$tmp/ss-ios/Config/Signing.local.xcconfig"
git -C "$tmp/ss-ios" worktree add -q -b feat/y "$tmp/ss-ios-wt"

# A user-level guard-bash, so the guard's warning stays out of the cases that aren't about it.
mkdir -p "$HOME/.claude/hooks"
printf '#!/bin/sh\nexit 0\n' > "$HOME/.claude/hooks/guard-bash.sh"
chmod +x "$HOME/.claude/hooks/guard-bash.sh"
ss_env=(CLAUDE_SESSION_START_MIN_FREE_GB=0)
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if [ "$(git -C "$tmp/ss-ios" config core.hooksPath)" = .githooks ]; then pass "session-start: sets core.hooksPath"; else fail "session-start: core.hooksPath is '$(git -C "$tmp/ss-ios" config core.hooksPath)'"; fi
# Claude Code copies .worktreeinclude's files into the worktrees it creates (forge#185, fix 3).
if [ ! -e "$tmp/ss-ios-wt/Config/Signing.local.xcconfig" ]; then
  pass "session-start: leaves .worktreeinclude to Claude Code"
else
  fail "session-start: copied .worktreeinclude's files"
fi
# Before the first kit release reaches a repo it has no kit.json: one line, and nothing blocks.
if [ "$(jq -r '.hookSpecificOutput.additionalContext' <<<"$out" | wc -l | tr -d ' ')" = 1 ] \
   && grep -q 'forge-ios has no .claude/kit.json yet' <<<"$out"; then
  pass "session-start: says in one line that a kit repo has no pin yet"
else
  fail "session-start: no-pin line: $out"
fi
# sampo-3d's clones may still have an origin named for ViewportKit or forge-core: each is a kit repo.
for n in sampo-3d ViewportKit forge-core; do
  git init -q "$tmp/ss-3d-$n"
  git -C "$tmp/ss-3d-$n" remote add origin "https://github.com/h3ckman/$n.git"
  git -C "$tmp/ss-3d-$n" commit -q --allow-empty -m init
  out=$(session_start "$tmp/ss-3d-$n" "${ss_env[@]}")
  if grep -q "$n has no .claude/kit.json yet" <<<"$out"; then pass "session-start: an origin named $n is a kit repo"; else fail "session-start: origin $n: $out"; fi
done

git init -q "$tmp/plain"
git -C "$tmp/plain" remote add origin https://github.com/someone/else.git
mkdir -p "$tmp/plain/.githooks"
session_start "$tmp/plain" >/dev/null
if [ -z "$(git -C "$tmp/plain" config core.hooksPath)" ]; then pass "session-start: leaves other people's repos alone"; else fail "session-start: set core.hooksPath outside h3ckman"; fi

# The hook puts /usr/bin first, so a stand-in xcrun can't run; check the order in the source.
if awk '/xcrun --kill-cache/ { k = NR } /! metal_compiles/ { m = NR } END { exit !(k && m && k <= m) }' "$start" \
   && grep -qF 'xcrun -sdk iphonesimulator metal -c "$dir/probe.metal" -o "$dir/probe.air"' "$start"; then
  pass "session-start: clears xcrun's cache, then compiles one line of Metal, as forge-ios's check does"
else
  fail "session-start: the Metal probe isn't the one-line compile after xcrun --kill-cache"
fi

out=$(session_start "$tmp/plain" CLAUDE_SESSION_START_MIN_FREE_GB=1000000)
if grep -q 'Disk: only' <<<"$out" && jq -e '.hookSpecificOutput.additionalContext' >/dev/null <<<"$out"; then
  pass "session-start: warns when the disk is low"
else
  fail "session-start: no disk warning: $out"
fi
out=$(session_start "$tmp/plain" "${ss_env[@]}")
if [ -z "$out" ]; then pass "session-start: says nothing when all is well"; else fail "session-start: said: $out"; fi

# After a compaction: the one reminder, with every other check skipped (a low disk included).
compacted=$(jq -nc --arg d "$tmp/plain" '{cwd: $d, source: "compact", hook_event_name: "SessionStart"}' \
  | CLAUDE_SESSION_START_MIN_FREE_GB=1000000 "$start")
if [ "$(jq -r '.hookSpecificOutput.additionalContext' <<<"$compacted")" = "Context was compacted: re-read your brief (its path is in your first message) and your issue's latest note before the next step." ]; then
  pass "session-start: after a compaction, says only to re-read the brief and the issue"
else
  fail "session-start: compaction: $compacted"
fi
out=$(session_start "$tmp/plain" CLAUDE_SESSION_START_MIN_FREE_GB=1000000)
if grep -q 'Disk: only' <<<"$out" && ! grep -q 'Context was compacted' <<<"$out"; then
  pass "session-start: on startup, checks as before and doesn't mention compaction"
else
  fail "session-start: startup after the compaction case: $out"
fi

# guard-bash (D-65): the record install.sh writes names the script and its blob.
gb="$HOME/.claude/hooks/guard-bash.sh"
jq -n --arg p "$gb" --arg b "$(git hash-object --no-filters "$gb")" \
  '{version: "1.0.0", commit: "c", registration: "user", guard: {path: $p, blob: $b}, fragment: "f"}' > "$HOME/.claude/kit-install.json"
out=$(session_start "$tmp/plain" "${ss_env[@]}")
if [ -z "$out" ]; then pass "session-start: a guard-bash matching its record says nothing"; else fail "session-start: guard matching its record: $out"; fi
echo '# replaced' >> "$gb"
out=$(session_start "$tmp/plain" "${ss_env[@]}")
if grep -q "guard-bash: $gb differs from the one install.sh put there (kit-v1.0.0)" <<<"$out"; then pass "session-start: warns when guard-bash differs from its record"; else fail "session-start: missed a replaced guard-bash: $out"; fi
chmod -x "$gb"
out=$(session_start "$tmp/plain" "${ss_env[@]}")
if grep -q 'missing or not executable, so every Bash command is refused' <<<"$out"; then pass "session-start: warns when guard-bash isn't executable"; else fail "session-start: missed an unexecutable guard-bash: $out"; fi
rm -f "$gb"
out=$(session_start "$tmp/plain" "${ss_env[@]}")
if grep -q 'missing or not executable, so every Bash command is refused' <<<"$out"; then pass "session-start: warns when guard-bash is missing"; else fail "session-start: missed a missing guard-bash: $out"; fi
rm -f "$HOME/.claude/kit-install.json"
out=$(session_start "$tmp/plain" "${ss_env[@]}" CLAUDE_MANAGED_DIR="$tmp/no-managed")
if grep -q "guard-bash isn't installed for this user" <<<"$out"; then pass "session-start: with no record, warns when no guard-bash is installed"; else fail "session-start: missed an absent guard-bash: $out"; fi
printf '#!/bin/sh\nexit 0\n' > "$gb" && chmod +x "$gb"

# The pin (D-66): the main checkout's copies against its .claude/kit.json, by mode and blob, and
# settings.json's hooks against the release's block.
main_ios="$tmp/ss-ios"
mkdir -p "$main_ios/.claude/hooks" "$main_ios/.claude/rules" "$main_ios/scripts"
printf '#!/bin/sh\necho hook\n' > "$main_ios/.claude/hooks/a.sh" && chmod +x "$main_ios/.claude/hooks/a.sh"
echo '# rule' > "$main_ios/.claude/rules/r.md"
echo '# check' > "$main_ios/scripts/check.sh"
echo '{"Stop": [{"hooks": [{"type": "command", "command": "a"}]}]}' > "$tmp/ss-block.json"
jq -n --arg a "$(git hash-object --no-filters "$main_ios/.claude/hooks/a.sh")" --arg r "$(git hash-object --no-filters "$main_ios/.claude/rules/r.md")" \
  --arg c "$(git hash-object --no-filters "$main_ios/scripts/check.sh")" --slurpfile h "$tmp/ss-block.json" \
  '{version: "1.2.3", commit: "c", files: {".claude/hooks/a.sh": {mode: "100755", blob: $a}, ".claude/rules/r.md": {mode: "100644", blob: $r},
    "scripts/check.sh": {mode: "100644", blob: $c}}, hooks: $h[0]}' > "$main_ios/.claude/kit.json"
jq -n --slurpfile h "$tmp/ss-block.json" '{permissions: {deny: ["x"]}, hooks: $h[0]}' > "$main_ios/.claude/settings.json"
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if [ -z "$out" ]; then pass "session-start: no warning once the main checkout matches its pin"; else fail "session-start: pinned and matching, but said: $out"; fi
echo changed >> "$main_ios/.claude/rules/r.md"
chmod -x "$main_ios/.claude/hooks/a.sh"
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if grep -q 'differs from its pin, kit 1.2.3 (.claude/hooks/a.sh .claude/rules/r.md)' <<<"$out" && grep -q 'kit release' <<<"$out" \
   && ! grep -q 'scripts/check.sh\|settings.json' <<<"$out"; then
  pass "session-start: names a changed copy and one without its executable bit, against the pin"
else
  fail "session-start: drift against the pin: $out"
fi
echo '# rule' > "$main_ios/.claude/rules/r.md" && chmod +x "$main_ios/.claude/hooks/a.sh"
rm "$main_ios/scripts/check.sh"
jq '.hooks.Stop = []' "$main_ios/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$main_ios/.claude/settings.json"
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if grep -q '(scripts/check.sh settings.json hooks)' <<<"$out"; then pass "session-start: names a missing copy and a hooks block that differs from the pin"; else fail "session-start: missing copy or hooks block: $out"; fi
echo '{' > "$main_ios/.claude/kit.json"
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if grep -q '(.claude/kit.json' <<<"$out"; then pass "session-start: names a kit.json that doesn't parse"; else fail "session-start: broken kit.json: $out"; fi
# A pinned link (h3ckman/forge#386): .claude/rules/<name>.md -> ../../.agents/rules/<name>.md, pinned
# as 120000 with the blob of its text, is a match only as that link.
mkdir -p "$main_ios/.agents/rules"
echo '# linked rule' > "$main_ios/.agents/rules/l.md"
ln -s ../../.agents/rules/l.md "$main_ios/.claude/rules/l.md"
echo '# check' > "$main_ios/scripts/check.sh"
jq -n --arg r "$(git hash-object --no-filters "$main_ios/.claude/rules/r.md")" --arg l "$(git hash-object --no-filters "$main_ios/.agents/rules/l.md")" \
  --arg t "$(printf '%s' ../../.agents/rules/l.md | git hash-object --stdin)" --arg c "$(git hash-object --no-filters "$main_ios/scripts/check.sh")" \
  --arg a "$(git hash-object --no-filters "$main_ios/.claude/hooks/a.sh")" --slurpfile h "$tmp/ss-block.json" \
  '{format: 2, version: "1.6.0", commit: "c", files: {".claude/hooks/a.sh": {mode: "100755", blob: $a}, ".claude/rules/r.md": {mode: "100644", blob: $r},
    ".agents/rules/l.md": {mode: "100644", blob: $l}, ".claude/rules/l.md": {mode: "120000", blob: $t, target: "../../.agents/rules/l.md"},
    "scripts/check.sh": {mode: "100644", blob: $c}}, hooks: $h[0]}' > "$main_ios/.claude/kit.json"
jq -n --slurpfile h "$tmp/ss-block.json" '{permissions: {deny: ["x"]}, hooks: $h[0]}' > "$main_ios/.claude/settings.json"
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if [ -z "$out" ]; then pass "session-start: a pinned link that matches says nothing"; else fail "session-start: pinned link, but said: $out"; fi
ln -sf ../../.agents/rules/other.md "$main_ios/.claude/rules/l.md"
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if grep -q 'differs from its pin, kit 1.6.0 (.claude/rules/l.md)' <<<"$out"; then pass "session-start: names a pinned link that points elsewhere"; else fail "session-start: retargeted link: $out"; fi
rm "$main_ios/.claude/rules/l.md" && cp "$main_ios/.agents/rules/l.md" "$main_ios/.claude/rules/l.md"
out=$(session_start "$tmp/ss-ios-wt" "${ss_env[@]}")
if grep -q 'differs from its pin, kit 1.6.0 (.claude/rules/l.md)' <<<"$out"; then pass "session-start: names a pinned link replaced by a file"; else fail "session-start: link replaced by a file: $out"; fi
# forge's origin/main is no longer read: a session in a pinned repo needs no forge beside it.
if ! grep -q 'origin/main\|CLAUDE_CONFIG_FORGE' "$start"; then pass "session-start: reads no forge checkout"; else fail "session-start: still reads forge's origin/main"; fi
rm -rf "$main_ios/.claude" "$main_ios/.agents" "$main_ios/scripts"

# The instructions (h3ckman/forge#386, forge DOC-14): in a kit repo, AGENTS.md and a CLAUDE.md that
# imports it. A missing file or import is said loudly: to Claude and, as systemMessage, to the person.
ag="$tmp/ss-agents"
git init -q "$ag"
git -C "$ag" remote add origin https://github.com/h3ckman/forge-android.git
git -C "$ag" commit -q --allow-empty -m init
echo '# Agent guide' > "$ag/AGENTS.md"
echo '@AGENTS.md' > "$ag/CLAUDE.md"
instructions_case() {  # instructions_case <name> <text both outputs must contain, or empty for none>
  local name=$1 want=$2 got
  got=$(session_start "$ag" "${ss_env[@]}")
  if [ -z "$want" ]; then
    if ! grep -q 'Instructions:' <<<"$got"; then pass "session-start: $name"; else fail "session-start: $name: $got"; fi
  elif jq -e --arg w "$want" '(.systemMessage | contains($w)) and (.hookSpecificOutput.additionalContext | contains($w))' <<<"$got" >/dev/null 2>&1; then
    pass "session-start: $name"
  else
    fail "session-start: $name: $got"
  fi
}
instructions_case "AGENTS.md and a one-line CLAUDE.md say nothing" ""
printf '# CLAUDE.md\n\n@AGENTS.md\nmore\n' > "$ag/CLAUDE.md"
instructions_case "a CLAUDE.md that imports AGENTS.md and holds more is the docs check's, not the hook's" ""
rm "$ag/CLAUDE.md"
instructions_case "warns, loudly, when there's no CLAUDE.md" "Instructions: this repo has no CLAUDE.md"
printf '# CLAUDE.md\n\nRead AGENTS.md first.\n@AGENTS.md\n' > "$ag/CLAUDE.md"
instructions_case "warns, loudly, when CLAUDE.md doesn't import AGENTS.md first" "Instructions: CLAUDE.md doesn't import AGENTS.md"
printf '# CLAUDE.md\n\nThe instructions.\n' > "$ag/CLAUDE.md"
rm "$ag/AGENTS.md"
instructions_case "warns, loudly, when there's no AGENTS.md, and says CLAUDE.md's instructions loaded" "Instructions: this repo has no AGENTS.md, the one instructions file (forge DOC-14); its instructions are still in CLAUDE.md, which loaded."
rm "$ag/CLAUDE.md"
instructions_case "warns, loudly, when there's neither file" "Instructions: this repo has neither AGENTS.md nor CLAUDE.md, so no project instructions loaded."
echo '@AGENTS.md' > "$ag/CLAUDE.md"
echo '# Agent guide' > "$ag/AGENTS.md"
out=$(session_start "$tmp/plain" "${ss_env[@]}")
if ! grep -q 'Instructions:' <<<"$out"; then pass "session-start: says nothing of instructions outside the kit repos"; else fail "session-start: instructions outside the kit repos: $out"; fi

echo "== rules and skills: test first, debugging, re-reviews (h3ckman/forge#375, h3ckman/forge#181)"
# Test first (h3ckman/forge#375): the rule's four points, after "Contract first", as Alex approved them.
rule="$here/rules/engineering.md"
if grep -qF -- '- **Test first:**' "$rule" && grep -qF 'run and seen failing' "$rule" && grep -qF 'done-when list' "$rule" \
   && grep -qF 'committed before the code that makes them pass' "$rule" && grep -qF 'failing output in the PR' "$rule" \
   && grep -qF 'A review checks the order' "$rule" \
   && awk '/^- \*\*Contract first/ { c = NR } /^- \*\*Test first:/ { t = NR } END { exit !(c && t == c + 1) }' "$rule"; then
  pass "rules/engineering.md: test first, its four points, right after contract first"
else
  fail "rules/engineering.md: the test-first bullet is missing, short of a point, or not after contract first"
fi
# Every role that writes code is asked for it, and every role that checks code checks the order.
missing=""
for f in agents/engineer.md agents/reviewer.md skills/start-child/templates/engineer.md \
         skills/start-child/templates/reviewer.md skills/child-handback/SKILL.md; do
  grep -qF '`engineering.md`, "Test first"' "$here/$f" || missing="$missing $f"
done
for f in agents/reviewer.md skills/start-child/templates/reviewer.md skills/child-handback/SKILL.md; do
  grep -qF 'the failing tests came first' "$here/$f" || missing="$missing $f(order)"
done
if [ -z "$missing" ]; then pass "agents, templates and child-handback: ask for test first, and the checkers check the order"; else fail "test first not asked for or checked in:$missing"; fi
# The debugging skill (h3ckman/forge#181): four phases, the boundary, the sandbox, a stop after 3 failed fixes.
d="$here/skills/debugging/SKILL.md"
if [ -f "$d" ] && [ "$(awk 'NR == 2' "$d")" = 'name: debugging' ] && grep -q '^description: .' "$d" \
   && grep -qF '## 1. Reproduce' "$d" && grep -qF '## 2. Isolate' "$d" && grep -qF '## 3. Fix, test first' "$d" \
   && grep -qF '## 4. Confirm' "$d" && grep -qF 'boundary' "$d" && grep -qF 'sandbox-and-commands.md' "$d" \
   && grep -qF '3 failed fixes' "$d"; then
  pass "skills/debugging: four phases, the boundary, the sandbox's rule, a stop after 3 failed fixes"
else
  fail "skills/debugging: missing, or short of a phase, the boundary, the sandbox's rule or the stop"
fi
if grep -qE '^skills="([^"]* )?debugging( [^"]*)?"$' "$here/sync-check.sh" \
   && grep -qF '`docs-lookup`, `merge-slice`, `kit-release`, `debugging`; the list is `sync-check.sh`'"'"'s' "$here/../../docs/guides/claude-config.md"; then
  pass "skills/debugging: listed in sync-check.sh and the guide"
else
  fail "skills/debugging: not in sync-check.sh's skills= line or the guide's list"
fi
# Each change has its evals beside it: two or three prompts, each with what a good answer does.
for e in skills/debugging/evals.md agents/evals/reviewer.md; do
  n=$(grep -c '^## Prompt ' "$here/$e" 2>/dev/null || true)
  g=$(grep -c '^\*\*A good answer:\*\*' "$here/$e" 2>/dev/null || true)
  if [ "${n:-0}" -ge 2 ] && [ "${n:-0}" -le 3 ] && [ "$n" = "$g" ]; then pass "$e: $n prompts, each with what a good answer does"; else fail "$e: missing, or not 2-3 prompts each with a good answer"; fi
done
# Re-reviews (h3ckman/forge#181): each earlier finding marked, and the two lists the parent settles.
missing=""
for f in agents/reviewer.md skills/start-child/templates/reviewer.md skills/child-handback/SKILL.md; do
  for w in 'ADDRESSED' 'NOT ADDRESSED' "Can't verify from the diff" 'Declined to judge'; do
    grep -qF "$w" "$here/$f" || missing="$missing $f($w)"
  done
done
grep -qF 'high, medium or low' "$here/agents/reviewer.md" || missing="$missing agents/reviewer.md(confidence)"
if [ -z "$missing" ]; then pass "reviewer, its template and child-handback: re-reviews mark each finding, with the two lists"; else fail "re-review lists missing:$missing"; fi
# Bodies go in a file (files-and-output.md): no review is posted with an inline --body.
inline=$(grep -nE 'gh pr (review|comment)[^`]*--body "' "$here/agents/reviewer.md" "$here/skills/start-child/SKILL.md" \
  "$here/skills/start-child/templates/reviewer.md" "$here/skills/child-handback/SKILL.md" || true)
if [ -z "$inline" ] && grep -qF -- '--body-file' "$here/agents/reviewer.md" && grep -qF -- '--body-file' "$here/skills/child-handback/SKILL.md"; then
  pass "reviews are posted with --body-file, never an inline --body"
else
  fail "a review posted with an inline --body: $inline"
fi
# The engineer agent self-reviews, and says nothing it can't know about its search tools.
a="$here/agents/engineer.md"
if grep -qF 'Self-review' "$a" && grep -qF 'git diff origin/<branch>...HEAD' "$a" && ! grep -qF 'gets no Grep or Glob tool' "$a"; then
  pass "agents/engineer.md: self-reviews its diff; no claim about Grep and Glob"
else
  fail "agents/engineer.md: no self-review, or the Grep and Glob claim is back"
fi
# The docs check is the worktree's own, never forge's live one (D-66).
live=$(grep -rnF '~/Development/forge/tools/docs/check.py' "$here/rules" "$here/skills" "$here/agents" || true)
if [ -z "$live" ]; then pass "rules, skills and agents: the docs check is the worktree's own"; else fail "forge's live docs check named: $live"; fi
# The Roles table: a reviewer agent returns the entry and a reviewer session posts it.
if grep -qF 'returns or posts' "$here/rules/coordinating-sessions.md"; then pass "rules/coordinating-sessions.md: a reviewer returns or posts its entry"; else fail "rules/coordinating-sessions.md: the reviewer only posts"; fi
# The guide names what the guards do since h3ckman/forge#298.
g="$here/../../docs/guides/claude-config.md"
if grep -qF 'and `git archive --exec`, which runs one inside it' "$g" && grep -qF 'a wrapper reader that `agent-guard` holds an identical copy of' "$g" \
   && grep -qF "FreeBSD's \`env -L\`/\`-U\`" "$g"; then
  pass "guide: check 13's git archive --exec, the shared wrapper reader, env -L and -U"
else
  fail "guide: Engineer · Guards' three edits are missing"
fi

echo "== install.sh"
# The install before the switch-over, from a copy of the kit in a checkout whose settings register
# no hooks: forge's own settings register them, which would make it the install after it.
mkdir -p "$tmp/inst-forge/tools"
cp -R "$here" "$tmp/inst-forge/tools/claude"
install="$tmp/inst-forge/tools/claude/install.sh"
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
if grep -qF 'gh pr review {{pr number}} --comment --body-file' "$t" && grep -qF 'Approved at <full 40-char SHA>. <one-line summary>' "$t" \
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
   && grep -qF '10 sessions building at once (Xcode, Swift, Rust) across every session on the Mac' "$here/skills/start-child/SKILL.md"; then
  pass "rules/coordinating-sessions.md: at most 3,596 bytes; its moved detail is in start-child"
else
  fail "rules/coordinating-sessions.md: over 3,596 bytes (500 under the 4 KB cap), or start-child lost its moved detail"
fi
# Every session loads every rule: none grows past 59 lines (sandbox-and-commands' length on
# 2026-12-19, h3ckman/forge#275); detail moves to forge's docs/guides/claude-config.md.
long=''
for f in "$here"/rules/*.md; do [ "$(wc -l < "$f")" -le 59 ] || long+=" ${f##*/}"; done
if [ -z "$long" ]; then pass "rules: none is over 59 lines"; else fail "rules: over 59 lines:$long"; fi
# The files-and-output rule: short, covering its points, linked to the guide's section.
rule="$here/rules/files-and-output.md"
guide="$here/../../docs/guides/claude-config.md"
if [ -f "$rule" ] && [ "$(wc -l < "$rule")" -le 30 ] \
   && grep -qF '"Writing files and output"' "$rule" && grep -qx '## Writing files and output' "$guide" \
   && grep -qF 'Big files go in sections' "$rule" && grep -qF 'Full paths in file tools' "$rule" \
   && grep -qF 'Docs stay in size' "$rule" && grep -qF 'Read long output in ranges' "$rule" \
   && grep -qF 'Fences that nest' "$rule" && grep -qF 'Commands for a person paste cleanly' "$rule"; then
  pass "rules/files-and-output.md: at most 30 lines, its six points, linked to the guide's section"
else
  fail "rules/files-and-output.md: missing, over 30 lines, a point missing, or not linked to claude-config's section"
fi
# No kit file or guide names a fixed user id in the sandbox's temp folder: it's /tmp/claude-<uid>, or
# the id read at run time (h3ckman/forge#191). The changelog records history, so it's left out.
fixed_uid=$(grep -rnE '/tmp/claude-[0-9]' "$here" "$here/../../docs/guides" 2>/dev/null \
  | grep -v "^$here/CHANGELOG.md:" || true)
if [ -z "$fixed_uid" ]; then
  pass "kit and guides: no /tmp/claude-<digits> path names a fixed user id"
else
  fail "kit and guides: a /tmp/claude- path names a fixed user id: $fixed_uid"
fi
if grep -qF 'a manager starts its own children: by a card (`start_session`, `own_initiative`) or on Alex'"'"'s word in its session. The director starts only managers and its own direct children.' \
     "$here/skills/start-child/SKILL.md"; then
  pass "start-child: a manager starts its own children; the director only managers and its direct children"
else
  fail "start-child: who starts whose children is missing"
fi
# The Xcode lane (kit 1.2.0 item 10): managers start interactive UI work; the rule carries the lane.
if grep -qF "Interactive UI work is a manager's to start too" "$here/skills/start-child/SKILL.md" \
   && grep -qF '**The Xcode lane**' "$here/rules/sandbox-and-commands.md" \
   && grep -qF '10. **Our rules win over the server' "$here/rules/sandbox-and-commands.md" \
   && ! grep -rqF "unless the brief"' asks' "$here/rules" "$here/skills"; then
  pass "rules: the Xcode lane and its ten rules; managers start interactive UI work"
else
  fail "rules: the Xcode lane, its rules or start-child's line is missing, or the old Simulator rule is back"
fi
if grep -q '# mine' "$inst"/backups/*/hooks/guard-bash.sh 2>/dev/null; then pass "install: backs up what it replaces"; else fail "install: no backup"; fi
if jq -e '.model == "x" and .permissions.allow[0] == "Bash(mine)" and (.permissions.allow | index("Bash(gh event listen *)")) and (.permissions.ask | index("Bash(avrdude *)"))
          and .hooks.Notification and .hooks.SessionStart and (.permissions.ask | index("Edit(**/scripts/claude-check.sh)") | not)' \
     "$inst/settings.json" >/dev/null; then
  pass "install: merges the fragment, keeps your own entries, drops retired ones"
else
  fail "install: settings.json is $(cat "$inst/settings.json")"
fi
if [ "$(git -C "$tmp/repos/SlicerKit" config core.hooksPath)" = .githooks ]; then pass "install: turns on git hooks beside forge"; else fail "install: core.hooksPath not set"; fi
if out=$(env "${install_env[@]}" "$install" --check); then pass "install --check: matches after the install"; else fail "install --check: $out"; fi
# A repo at a release with pinned links (h3ckman/forge#386): --check reads a link as a link, not
# the file it points at, and names one replaced by a file.
mkdir -p "$tmp/repos-links"
git init -q "$tmp/repos-links/SlicerKit"
git -C "$tmp/repos-links/SlicerKit" remote add origin https://github.com/h3ckman/SlicerKit.git
links_env=(CLAUDE_INSTALL_HOME="$inst" FORGE_REPOS_DIR="$tmp/repos-links")
"$here/sync-check.sh" --no-check-script --version 1.6.0 --to "$tmp/repos-links/SlicerKit" >/dev/null 2>&1
out=$(env "${links_env[@]}" "$install" --check 2>&1)
if ! grep -q 'differs  SlicerKit' <<<"$out"; then pass "install --check: a repo with its pinned links matches"; else fail "install --check: pinned links read as differing: $out"; fi
rm "$tmp/repos-links/SlicerKit/.claude/rules/ci.md"
printf '%s' ../../.agents/rules/ci.md > "$tmp/repos-links/SlicerKit/.claude/rules/ci.md"
out=$(env "${links_env[@]}" "$install" --check 2>&1)
if grep -q 'differs  SlicerKit: from its pin, kit 1.6.0: .claude/rules/ci.md (pull it)' <<<"$out"; then
  pass "install --check: names a pinned link replaced by a file"
else
  fail "install --check: link replaced by a file: $out"
fi
rm -rf "$tmp/repos-links"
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
        and .permissions.allow == (["Bash(mine)"] + $f[0].permissions.allow)
        and (.permissions.deny | index("Read(**/.env*)")) and ($f[0].permissions.deny - .permissions.deny == [])
        and (.sandbox.filesystem.denyWrite | sort) == (.sandbox.filesystem.denyWrite | sort)
        and .sandbox.excludedCommands == ["git fetch *", "git pull *", "git push *", "git ls-remote *",
                                          "git worktree *", "git remote *", "gh *", "xcodebuild *",
                                          "git -C * fetch *", "git -C * ls-remote *", "git -C * worktree *",
                                          "~/Development/forge/tools/claude/finish-worktree.sh *", "~/Development/forge/tools/claude/prune-branches.sh *", "swift *", "xcrun *", "cargo *", "~/Development/forge/tools/github/track.py *",
                                          "python3 ~/Development/forge/tools/github/track.py *"]' \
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
# A retired allow entry is removed on install, as retired asks and denies are (h3ckman/forge#275):
# the app's tools, once allowed by an unreleased fragment, go, but set_monitor, which the fragment
# allows (Alex, 2026-12-23), is installed; your own entries stay.
cp -R "$inst" "$tmp/inst-ra"
jq '.permissions.allow = (.permissions.allow - ["mcp__ccd_pr__set_monitor"]
                          + ["mcp__ccd_session_mgmt__get_session", "mcp__ccd_settings__get_settings"])' \
  "$inst/settings.json" > "$tmp/inst-ra/settings.json"
if CLAUDE_INSTALL_HOME="$tmp/inst-ra" FORGE_REPOS_DIR="$tmp/repos" "$install" --yes >/dev/null 2>&1 \
   && jq -e '[.permissions.allow[] | select(startswith("mcp__ccd_"))] == ["mcp__ccd_pr__set_monitor"]
             and (.permissions.allow | index("Bash(mine)"))' "$tmp/inst-ra/settings.json" >/dev/null; then
  pass "install: removes a retired allow entry, installs set_monitor and keeps your own"
else
  fail "install: a retired allow entry: $(jq -c .permissions.allow "$tmp/inst-ra/settings.json" 2>&1)"
fi
# forge's .claude/hooks/ links into tools/claude/hooks/, so a main checkout's hook sources are
# protected like the links: no session edits the hooks it runs under.
if jq -e '(.permissions.deny | index("Edit(~/Development/*/tools/claude/hooks/**)"))
          and (.sandbox.filesystem.denyWrite | index("~/Development/*/tools/claude/hooks"))' "$here/settings-fragment.json" >/dev/null; then
  pass "settings fragment: a main checkout's tools/claude/hooks is protected like its .claude/hooks"
else
  fail "settings fragment: tools/claude/hooks isn't protected in main checkouts"
fi
# A main checkout's tools/claude/ scripts run outside the sandbox, finish-worktree.sh and
# prune-branches.sh without a prompt, so no session edits or adds one there; a worktree's own
# tools/claude/ sits deeper and stays writable.
if jq -e '(.permissions.deny | index("Edit(~/Development/*/tools/claude/**)"))
          and (.sandbox.filesystem.denyWrite | index("~/Development/*/tools/claude"))
          and (.permissions.allow | map(select(test("tools/claude/"))) | length) == 2
          and all(.permissions.allow[] | select(test("tools/claude/")); test("^Bash\\(~/Development/forge/tools/claude/[a-z-]+\\.sh \\*\\)$"))' \
     "$here/settings-fragment.json" >/dev/null; then
  pass "settings fragment: a main checkout's tools/claude/ is protected, since two of its scripts run without a prompt"
else
  fail "settings fragment: tools/claude/ isn't protected in main checkouts, or its allowed scripts changed"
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
# is the fragment's hooks with the scripts in the repo's .claude/hooks/, so the two can't drift,
# except guard-bash, which install.sh registers once, for the user (D-65).
if jq -e --slurpfile f "$here/settings-fragment.json" '
     .hooks == ($f[0].hooks | del(.PreToolUse)
                | walk(if type == "string" then sub("\\$HOME/\\.claude/hooks/"; "$CLAUDE_PROJECT_DIR/.claude/hooks/") else . end))
     and (keys == ["hooks"])' "$here/settings-hooks.json" >/dev/null \
   && ! grep -q 'guard-bash' "$here/settings-hooks.json"; then
  pass "settings-hooks.json: the fragment's hooks but guard-bash, run from \$CLAUDE_PROJECT_DIR/.claude/hooks/"
else
  fail "settings-hooks.json differs from the fragment's hooks, or registers guard-bash"
fi
missing_hooks=""
while IFS= read -r c; do
  h=$(sed -nE 's#.*/\.claude/hooks/([A-Za-z0-9_-]+\.sh).*#\1#p' <<<"$c")
  { [ -n "$h" ] && [ -x "$hooks/$h" ]; } || missing_hooks+=" [$c]"
done < <(jq -r '.hooks[][].hooks[].command' "$here/settings-hooks.json" "$here/settings-fragment.json")
if [ -z "$missing_hooks" ]; then pass "settings: each hook command names an executable hook in tools/claude/hooks/"; else fail "settings name missing hooks:$missing_hooks"; fi
# guard-bash's user entry fails closed (D-65): "onFailure": "block" covers a crash or a timeout,
# which a test can't run, and the wrapper denies with exit 2 when the script is missing or not
# executable, where a plain path would exit 126 or 127. Run it as Claude Code does (sh -c).
guard_hook=$(jq -c '.hooks.PreToolUse' "$here/settings-fragment.json")
if jq -e 'length == 1 and .[0].matcher == "Bash" and (.[0].hooks | length == 1)
          and .[0].hooks[0].onFailure == "block" and .[0].hooks[0].timeout == 20 and .[0].hooks[0].type == "command"
          and (.[0].hooks[0].command | startswith("g=\"$HOME/.claude/hooks/guard-bash.sh\"; [ -x \"$g\" ] || {"))' <<<"$guard_hook" >/dev/null; then
  pass "settings fragment: guard-bash's entry is Bash only, timeout 20, \"onFailure\": \"block\", behind the exit-2 wrapper"
else
  fail "settings fragment: guard-bash's entry: $guard_hook"
fi
guard_cmd=$(jq -r '.[0].hooks[0].command' <<<"$guard_hook")
mkdir -p "$tmp/entry-empty" "$tmp/entry-home/.claude/hooks"
err=$(echo '{}' | HOME="$tmp/entry-empty" sh -c "$guard_cmd" 2>&1 >/dev/null)
rc=$?
if [ "$rc" = 2 ] && grep -q 'is denied' <<<"$err"; then pass "settings fragment: guard-bash's entry denies when the script is missing"; else fail "settings fragment: missing guard-bash gave exit $rc: $err"; fi
cp "$guard" "$tmp/entry-home/.claude/hooks/guard-bash.sh"
chmod -x "$tmp/entry-home/.claude/hooks/guard-bash.sh"
echo '{}' | HOME="$tmp/entry-home" sh -c "$guard_cmd" >/dev/null 2>&1
rc=$?
if [ "$rc" = 2 ]; then pass "settings fragment: guard-bash's entry denies when the script isn't executable"; else fail "settings fragment: unexecutable guard-bash gave exit $rc"; fi
chmod +x "$tmp/entry-home/.claude/hooks/guard-bash.sh"
out=$(jq -nc --arg d "$tmp/repo" '{tool_input: {command: "GIT_DIR=x git status"}, cwd: $d}' | HOME="$tmp/entry-home" sh -c "$guard_cmd")
if grep -q '"permissionDecision":"deny"' <<<"$out"; then pass "settings fragment: guard-bash's entry runs the script with the hook's input"; else fail "settings fragment: guard-bash's entry didn't run the script: $out"; fi
# The install records the release, where guard-bash went and its blob, for --check and session-start.
if jq -e --arg p "$inst/hooks/guard-bash.sh" --arg b "$(git hash-object --no-filters "$guard")" \
     '.version == null and .registration == "user" and .guard.path == $p and .guard.blob == $b and (.fragment | length == 40)' \
     "$inst/kit-install.json" >/dev/null 2>&1; then
  pass "install: records the user registration, guard-bash's path and blob in kit-install.json"
else
  fail "install: kit-install.json is $(cat "$inst/kit-install.json" 2>/dev/null)"
fi
cp -R "$inst" "$tmp/inst-guard"
echo '# replaced' >> "$tmp/inst-guard/hooks/guard-bash.sh"
out=$(CLAUDE_INSTALL_HOME="$tmp/inst-guard" FORGE_REPOS_DIR="$tmp/repos" "$install" --check)
if [ $? = 1 ] && grep -q "^guard    $tmp/inst-guard/hooks/guard-bash.sh differs from the one install.sh recorded" <<<"$out"; then
  pass "install --check: names a guard-bash that differs from its record"
else
  fail "install --check: missed a replaced guard-bash: $out"
fi
rm "$tmp/inst-guard/hooks/guard-bash.sh"
out=$(CLAUDE_INSTALL_HOME="$tmp/inst-guard" FORGE_REPOS_DIR="$tmp/repos" "$install" --check)
if grep -q 'guard-bash.sh is missing or not executable, so every Bash command is refused' <<<"$out"; then
  pass "install --check: names a missing guard-bash"
else
  fail "install --check: missed a missing guard-bash: $out"
fi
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
check_case 0 "--skip leaves a check out" --skip json,secrets,licenses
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
# The repo's .github/actionlint.yaml holds in --staged mode, whose copy has no .git for actionlint to find it by.
if command -v actionlint >/dev/null 2>&1; then
  mkdir -p "$tmp/chk/.github/workflows"
  printf 'on: push\njobs:\n  a:\n    runs-on: ubuntu-latest\n    permissions:\n      vulnerability-alerts: read\n    steps:\n      - run: echo hi\n' > "$tmp/chk/.github/workflows/weekly.yml"
  git -C "$tmp/chk" add .github/workflows/weekly.yml
  check_case 1 "--staged: an unknown permission scope fails with no actionlint.yaml" --staged --only workflows
  printf '%s\n' 'paths:' '  .github/workflows/weekly.yml:' '    ignore:' "      - '^unknown permission scope \"vulnerability-alerts\"\\. '" > "$tmp/chk/.github/actionlint.yaml"
  git -C "$tmp/chk" add .github/actionlint.yaml
  check_case 0 "--staged: .github/actionlint.yaml's exception holds" --staged --only workflows
  check_case 0 "the whole branch: .github/actionlint.yaml's exception holds" --only workflows
  git -C "$tmp/chk" rm -rq --cached .github
  rm -rf "$tmp/chk/.github"
else
  echo "skip  check.sh: actionlint isn't installed"
fi

# xcode: stand-ins for xcodebuild and the process tools, and two DerivedData folders for the
# project, the older-looking one built last. plutil and PlistBuddy are macOS's, so on Linux (the
# release workflow's check job) these cases are skipped by name.
if [ "$(uname)" != Darwin ]; then
  echo "skip  check.sh: the xcode cases (macOS only: plutil, PlistBuddy)"
else
stubs="$tmp/stubs"
mkdir -p "$stubs" "$tmp/chk/App.xcodeproj/xcshareddata/xcschemes" "$tmp/chk/Sources"
printf '<Scheme><BuildableReference BuildableName = "App.app"/></Scheme>\n' > "$tmp/chk/App.xcodeproj/xcshareddata/xcschemes/App.xcscheme"
echo 'let a = 1' > "$tmp/chk/Sources/a.swift"
# With $tmp/xcodebuild-out there, the build prints it and fails.
printf '#!/bin/bash\nprintf "%%s\\n" "$*" > "%s/xcodebuild-args"\n[ -f "%s/xcodebuild-out" ] || exit 0\ncat "%s/xcodebuild-out"\nexit 65\n' "$tmp" "$tmp" "$tmp" > "$stubs/xcodebuild"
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
  (cd "$tmp/chk" && PATH="$stubs:$PATH" CHECK_DERIVED_DATA_ROOTS="$tmp/dd" SANDBOX_RUNTIME="${in_sandbox:-0}" "$check" --only xcode) > "$tmp/check-out" 2>&1
  if eval "$2"; then pass "check.sh: $1"; else fail "check.sh: $1: $(cat "$tmp/check-out") $(cat "$tmp/xcodebuild-args" 2>/dev/null)"; fi
}
xcode_case "xcode builds in the DerivedData folder built last" 'grep -q -- "-derivedDataPath $tmp/dd/B " "$tmp/xcodebuild-args"'
touch "$tmp/busy"
xcode_case "xcode skips while a build for this checkout runs" '[ ! -f "$tmp/xcodebuild-args" ] && grep -q "skip  xcode" "$tmp/check-out"'
rm -f "$tmp/busy"
# Inside the sandbox, a failure that's the sandbox's is a skip with its reason; anything else, or
# the same failure outside the sandbox, fails.
for sig in "xcodebuild: error: Could not resolve package dependencies:\n  Failed to clone repository https://github.com/h3ckman/sampo-3d.git:" \
           "error: Failed to clone repository https://github.com/h3ckman/sampo-3d.git" \
           "error: cannot execute tool 'metal' due to missing Metal Toolchain" "error: unable to find utility \"metal\", not a developer tool or in PATH" \
           "error: couldn't create cache file: Operation not permitted"; do
  printf '%b\n' "$sig" > "$tmp/xcodebuild-out"
  in_sandbox=1 xcode_case "xcode in the sandbox skips on: $sig" \
    'grep -q "^skip  xcode .*in the sandbox; check-before-stop builds it outside" "$tmp/check-out" && grep -q "^check: passed" "$tmp/check-out"'
  in_sandbox=0 xcode_case "xcode outside the sandbox fails on: $sig" 'grep -q "^FAIL  xcode" "$tmp/check-out"'
done
printf "Sources/a.swift:1:5: error: cannot find 'b' in scope\n" > "$tmp/xcodebuild-out"
in_sandbox=1 xcode_case "xcode in the sandbox fails on a compile error" 'grep -q "^FAIL  xcode" "$tmp/check-out" && grep -q "cannot find" "$tmp/check-out"'
printf "warning: couldn't write cache: Operation not permitted\nSources/a.swift:1:5: error: cannot find 'b' in scope\n" > "$tmp/xcodebuild-out"
in_sandbox=1 xcode_case "xcode in the sandbox fails on a compile error beside a sandbox line" 'grep -q "^FAIL  xcode" "$tmp/check-out"'
# Errors with no file:line:col are the code's too, beside a sandbox warning; and a resolution
# failure with no clone or fetch failure (a version conflict) isn't the sandbox's.
for out in "warning: couldn't write cache: Operation not permitted\nUndefined symbols for architecture arm64:\nclang: error: linker command failed with exit code 1" \
           "warning: couldn't write cache: Operation not permitted\n<unknown>:0: error: unable to load standard library" \
           "warning: couldn't write cache: Operation not permitted\nerror: Build input file cannot be found: '/x/a.swift'" \
           "xcodebuild: error: Could not resolve package dependencies:\n  Dependencies could not be resolved because root depends on 'a' 1.0.0..<2.0.0." \
           "warning: couldn't write cache: Operation not permitted\nxcodebuild: error: Could not resolve package dependencies:\n  Dependencies could not be resolved because root depends on 'b'."; do
  printf '%b\n' "$out" > "$tmp/xcodebuild-out"
  in_sandbox=1 xcode_case "xcode in the sandbox fails on: $(printf '%b' "$out" | tail -1)" 'grep -q "^FAIL  xcode" "$tmp/check-out"'
done
rm -f "$tmp/xcodebuild-out"
in_sandbox=1 xcode_case "xcode in the sandbox passes a good build" 'grep -q "^ok    xcode" "$tmp/check-out"'
fi

# sync-check.sh: a forge-ios clone gets the kit's copies and its pin, and --check sees each difference.
sync="$here/sync-check.sh"
git init -q "$tmp/ios"
git -C "$tmp/ios" remote add origin git@github.com:h3ckman/forge-ios.git
mkdir -p "$tmp/ios/.claude/skills/mockups" "$tmp/ios/.claude/hooks"
echo own > "$tmp/ios/.claude/skills/mockups/SKILL.md"
# The repos' own guard-bash copy from before D-65, which the release takes out.
cp "$guard" "$tmp/ios/.claude/hooks/guard-bash.sh"
sync_case() {  # sync_case <name> <expected exit> <test on the output> <sync-check args...>
  local name=$1 want=$2 test=$3; shift 3
  "$sync" "$@" --to "$tmp/ios" > "$tmp/sync-out" 2>&1
  local got=$?
  if [ "$got" = "$want" ] && eval "$test"; then pass "sync-check: $name"; else fail "sync-check: $name (exit $got): $(cat "$tmp/sync-out")"; fi
}
blob_of() { git hash-object --no-filters "$1"; }
sync_case "--check lists a fresh repo's copies, the docs check and the pin as missing, and guard-bash to remove" 1 \
  'grep -q "^missing  forge-ios  .claude/rules/coordinating-sessions.md" "$tmp/sync-out" && grep -q "^missing  forge-ios  .claude/skills/track-work/SKILL.md" "$tmp/sync-out" \
   && grep -q "^missing  forge-ios  scripts/docs-check/check.py" "$tmp/sync-out" && grep -q "^missing  forge-ios  scripts/docs-check/checks/core.py" "$tmp/sync-out" \
   && grep -q "^missing  forge-ios  .claude/kit.json" "$tmp/sync-out" && grep -q "^remove   forge-ios  .claude/hooks/guard-bash.sh" "$tmp/sync-out" \
   && ! grep -q "missing.*guard-bash" "$tmp/sync-out" && [ -f "$tmp/ios/.claude/hooks/guard-bash.sh" ]' --check
# Every skill in tools/claude/skills/ ships with a release: sync-check's list leaves none out.
unlisted=""
for s in "$here"/skills/*/; do
  s=$(basename "$s")
  grep -q "^missing  forge-ios  .claude/skills/$s/SKILL.md" "$tmp/sync-out" || unlisted="$unlisted $s"
done
if [ -z "$unlisted" ]; then pass "sync-check: copies every kit skill"; else fail "sync-check: skills a release wouldn't copy:$unlisted"; fi
# A release's re-run tests the tagged commit, where sync-check rightly writes without --version.
if head_tag=$(git -C "$here/../.." describe --tags --exact-match --match 'kit-v*' HEAD 2>/dev/null); then
  pass "sync-check: without --version, refuses to write from a checkout that isn't a kit tag (skipped: HEAD is $head_tag)"
else
  sync_case "without --version, refuses to write from a checkout that isn't a kit tag" 2 \
    'grep -q "isn.t a kit-vX.Y.Z tag" "$tmp/sync-out" && [ ! -e "$tmp/ios/.claude/kit.json" ] && [ ! -e "$tmp/ios/scripts/check.sh" ]'
fi
sync_case "--version takes X.Y.Z only" 2 '[ ! -e "$tmp/ios/.claude/kit.json" ]' --version 1.2
sync_case "writes every copy, the docs check and the pin, and removes the repo's guard-bash" 0 \
  '[ -x "$tmp/ios/.claude/hooks/agent-guard.sh" ] && [ ! -x "$tmp/ios/.claude/rules/coordinating-sessions.md" ] && cmp -s "$here/agents/reviewer.md" "$tmp/ios/.claude/agents/reviewer.md" \
   && cmp -s "$here/../docs/check.py" "$tmp/ios/scripts/docs-check/check.py" && [ ! -e "$tmp/ios/scripts/docs-check/tests" ] \
   && [ ! -e "$tmp/ios/.claude/hooks/guard-bash.sh" ] && grep -q "^removed  forge-ios  .claude/hooks/guard-bash.sh" "$tmp/sync-out"' --version 1.2.3
if jq -e --arg c "$(blob_of "$here/check.sh")" --arg r "$(blob_of "$here/rules/coordinating-sessions.md")" --arg d "$(blob_of "$here/../docs/checks/core.py")" \
     --arg l "$(printf '%s' ../../.agents/rules/coordinating-sessions.md | git hash-object --stdin)" '
     .format == 2 and .version == "1.2.3" and (.commit | test("^[0-9a-f]{40}(-dirty)?$"))
     and .files["scripts/check.sh"] == {mode: "100755", blob: $c}
     and .files[".agents/rules/coordinating-sessions.md"] == {mode: "100644", blob: $r}
     and .files[".claude/rules/coordinating-sessions.md"] == {mode: "120000", blob: $l, target: "../../.agents/rules/coordinating-sessions.md"}
     and .files["scripts/docs-check/checks/core.py"].blob == $d
     and (.files | has(".claude/hooks/guard-bash.sh") | not) and (.files | has(".claude/skills/mockups/SKILL.md") | not)
     and (has("hooks") | not)' "$tmp/ios/.claude/kit.json" >/dev/null; then
  pass "sync-check: kit.json names the version, forge's commit and each copy's mode and blob, and no hooks block where settings.json has none"
else
  fail "sync-check: kit.json is $(cat "$tmp/ios/.claude/kit.json")"
fi
# The rules' home is .agents/rules/; each .claude/rules/ copy is a link to it (h3ckman/forge#386).
rules_ok=1
for f in "$here"/rules/*.md; do
  n=$(basename "$f")
  { cmp -s "$f" "$tmp/ios/.agents/rules/$n" && [ ! -L "$tmp/ios/.agents/rules/$n" ] && [ -L "$tmp/ios/.claude/rules/$n" ] \
    && [ "$(readlink "$tmp/ios/.claude/rules/$n")" = "../../.agents/rules/$n" ]; } || rules_ok=0
done
if [ "$rules_ok" = 1 ]; then pass "sync-check: writes each rule to .agents/rules/ and links .claude/rules/ to it"; else fail "sync-check: rules layout: $(ls -l "$tmp/ios/.claude/rules" "$tmp/ios/.agents/rules" 2>&1)"; fi
# A link's pinned blob is the one git records for it.
git -C "$tmp/ios" add .claude/rules/ci.md
staged=$(git -C "$tmp/ios" ls-files -s -- .claude/rules/ci.md)
if jq -e --arg m "${staged%% *}" --arg b "$(awk '{print $2}' <<<"$staged")" '.files[".claude/rules/ci.md"] | .mode == $m and .blob == $b' "$tmp/ios/.claude/kit.json" >/dev/null; then
  pass "sync-check: a link's pin is the mode and blob git records for it"
else
  fail "sync-check: link pin vs git: $staged"
fi
git -C "$tmp/ios" rm -q --cached .claude/rules/ci.md
sync_case "--check finds them the same, and leaves the repo's own skills out" 0 \
  '! grep -qv "^same " "$tmp/sync-out" && ! grep -q mockups "$tmp/sync-out" && grep -q "^same     forge-ios  .claude/skills/start-child/SKILL.md" "$tmp/sync-out" \
   && grep -q "^same     forge-ios  .claude/kit.json (1.2.3)" "$tmp/sync-out"' --check
chmod -x "$tmp/ios/.claude/hooks/agent-guard.sh"
sync_case "--check sees a hook without its executable bit" 1 'grep -q "^differs  forge-ios  .claude/hooks/agent-guard.sh" "$tmp/sync-out"' --check
echo changed >> "$tmp/ios/.agents/rules/plan-and-docs-passes.md"
sync_case "--check sees a changed rule" 1 'grep -q "^differs  forge-ios  .agents/rules/plan-and-docs-passes.md" "$tmp/sync-out" && ! grep -q "^differs  forge-ios  .claude/rules/plan-and-docs-passes.md" "$tmp/sync-out"' --check
rm "$tmp/ios/.claude/rules/ci.md" && cp "$here/rules/ci.md" "$tmp/ios/.claude/rules/ci.md"
ln -sfn ../../.agents/rules/ci.md "$tmp/ios/.claude/rules/dependencies.md"
sync_case "--check names a file where a link belongs, and a link to the wrong rule" 1 \
  'grep -q "^differs  forge-ios  .claude/rules/ci.md (a file; a release writes a link)" "$tmp/sync-out" \
   && grep -q "^differs  forge-ios  .claude/rules/dependencies.md (links to ../../.agents/rules/ci.md; a release links to ../../.agents/rules/dependencies.md)" "$tmp/sync-out"' --check
sync_case "puts the links back" 0 '[ "$(readlink "$tmp/ios/.claude/rules/ci.md")" = ../../.agents/rules/ci.md ] && [ "$(readlink "$tmp/ios/.claude/rules/dependencies.md")" = ../../.agents/rules/dependencies.md ]' --version 1.2.3
# A repo at an earlier release (rules as files in .claude/rules/, pinned as files): --check says
# each becomes a link and lists nothing to remove; the sync makes them links.
cp -R "$tmp/ios" "$tmp/ios-old"
for f in "$tmp/ios-old"/.claude/rules/*.md; do n=$(basename "$f"); rm "$f"; cp "$here/rules/$n" "$f"; done
rm -rf "$tmp/ios-old/.agents"
jq '.files |= (with_entries(select(.key | startswith(".agents/") | not))
               | with_entries(if (.key | startswith(".claude/rules/")) then .value = {mode: "100644", blob: "old"} else . end))
    | del(.format)' "$tmp/ios-old/.claude/kit.json" > "$tmp/k.json" && mv "$tmp/k.json" "$tmp/ios-old/.claude/kit.json"
"$sync" --check --to "$tmp/ios-old" > "$tmp/sync-old" 2>&1
if grep -q "^differs  forge-ios  .claude/rules/ci.md (a file; a release writes a link)" "$tmp/sync-old" && grep -q "^missing  forge-ios  .agents/rules/ci.md" "$tmp/sync-old" \
   && ! grep -q '^remove ' "$tmp/sync-old"; then
  pass "sync-check: --check on an earlier release's layout names each rule to link and removes nothing"
else
  fail "sync-check: earlier layout --check: $(cat "$tmp/sync-old")"
fi
"$sync" --version 1.2.3 --to "$tmp/ios-old" > "$tmp/sync-old" 2>&1
if [ "$(readlink "$tmp/ios-old/.claude/rules/ci.md")" = ../../.agents/rules/ci.md ] && cmp -s "$here/rules/ci.md" "$tmp/ios-old/.agents/rules/ci.md" \
   && "$sync" --check --to "$tmp/ios-old" >/dev/null 2>&1; then
  pass "sync-check: an earlier release's rules become links"
else
  fail "sync-check: earlier layout sync: $(cat "$tmp/sync-old")"
fi
rm -rf "$tmp/ios-old"
# A file an earlier release wrote and this one doesn't is removed.
echo '# old' > "$tmp/ios/.claude/rules/retired-rule.md"
jq '.files[".claude/rules/retired-rule.md"] = {mode: "100644", blob: "x"}' "$tmp/ios/.claude/kit.json" > "$tmp/k.json" && mv "$tmp/k.json" "$tmp/ios/.claude/kit.json"
sync_case "--check lists a file the release dropped to remove" 1 'grep -q "^remove   forge-ios  .claude/rules/retired-rule.md" "$tmp/sync-out"' --check
sync_case "removes a file the release dropped, and puts the copies back" 0 \
  '[ ! -e "$tmp/ios/.claude/rules/retired-rule.md" ] && [ -x "$tmp/ios/.claude/hooks/agent-guard.sh" ] && ! jq -e ".files | has(\".claude/rules/retired-rule.md\")" "$tmp/ios/.claude/kit.json" >/dev/null' --version 1.2.3

# forge pins itself like the others (D-66): its links into tools/claude/ become copies, the links'
# targets stay as they were, and it gets no scripts/docs-check/ (it runs tools/docs/).
fg="$tmp/fg"
git init -q "$fg"
git -C "$fg" remote add origin https://github.com/h3ckman/forge.git
mkdir -p "$fg/elsewhere/track-work" "$fg/.claude/rules" "$fg/.claude/skills"
echo '# the link target' > "$fg/elsewhere/rule.md"
echo '# the skill target' > "$fg/elsewhere/track-work/SKILL.md"
ln -s ../../elsewhere/rule.md "$fg/.claude/rules/coordinating-sessions.md"
ln -s ../../elsewhere/track-work "$fg/.claude/skills/track-work"
"$sync" --check --to "$fg" > "$tmp/sync-fg" 2>&1
got=$?
if [ "$got" = 1 ] && grep -q '^differs  forge  .claude/rules/coordinating-sessions.md (links to ../../elsewhere/rule.md; a release links to ../../.agents/rules/coordinating-sessions.md)' "$tmp/sync-fg" \
   && grep -q '^differs  forge  .claude/skills/track-work/SKILL.md (a link' "$tmp/sync-fg" && ! grep -q 'docs-check' "$tmp/sync-fg"; then
  pass "sync-check: --check names forge's links as differing, and gives forge no docs-check copy"
else
  fail "sync-check: forge's links (exit $got): $(cat "$tmp/sync-fg")"
fi
"$sync" --version 1.2.3 --to "$fg" > "$tmp/sync-fg" 2>&1
got=$?
if [ "$got" = 0 ] && [ "$(readlink "$fg/.claude/rules/coordinating-sessions.md")" = ../../.agents/rules/coordinating-sessions.md ] && [ ! -L "$fg/.claude/skills/track-work" ] \
   && cmp -s "$here/rules/coordinating-sessions.md" "$fg/.agents/rules/coordinating-sessions.md" \
   && cmp -s "$here/skills/track-work/SKILL.md" "$fg/.claude/skills/track-work/SKILL.md" \
   && [ "$(cat "$fg/elsewhere/rule.md")" = '# the link target' ] && [ "$(cat "$fg/elsewhere/track-work/SKILL.md")" = '# the skill target' ] \
   && [ ! -e "$fg/scripts/docs-check" ] && [ -x "$fg/scripts/check.sh" ] && jq -e '.version == "1.2.3"' "$fg/.claude/kit.json" >/dev/null; then
  pass "sync-check: forge's links become the kit's: copies, and its rules' links to .agents/rules/, their old targets untouched, with a pin and no docs-check copy"
else
  fail "sync-check: forge as copies (exit $got): $(cat "$tmp/sync-fg")"
fi

# --no-check-script: a repo without the repo check gets the kit, and neither scripts/check.sh
# nor the docs check.
git init -q "$tmp/sk"
git -C "$tmp/sk" remote add origin https://github.com/h3ckman/SlicerKit.git
"$sync" --no-check-script --version 1.2.3 --to "$tmp/sk" > "$tmp/sync-sk" 2>&1
got=$?
if [ "$got" = 0 ] && [ -f "$tmp/sk/.claude/rules/coordinating-sessions.md" ] && [ -x "$tmp/sk/.claude/hooks/session-start.sh" ] \
   && [ ! -e "$tmp/sk/scripts" ] && ! grep -q 'scripts/' "$tmp/sync-sk"; then
  pass "sync-check: --no-check-script writes the kit and no scripts/"
else
  fail "sync-check: --no-check-script writes the kit and no scripts/ (exit $got): $(cat "$tmp/sync-sk")"
fi
"$sync" --check --no-check-script --to "$tmp/sk" > "$tmp/sync-sk" 2>&1
got=$?
if [ "$got" = 0 ] && ! grep -q 'scripts/' "$tmp/sync-sk" && ! grep -qv '^same ' "$tmp/sync-sk"; then
  pass "sync-check: --check --no-check-script ignores missing scripts/"
else
  fail "sync-check: --check --no-check-script ignores missing scripts/ (exit $got): $(cat "$tmp/sync-sk")"
fi
# sampo-3d's clones may still have an origin named for ViewportKit or forge-core: each gets the kit.
for n in sampo-3d ViewportKit forge-core; do
  git init -q "$tmp/s3d-$n"
  git -C "$tmp/s3d-$n" remote add origin "https://github.com/h3ckman/$n.git"
  "$sync" --no-check-script --version 1.2.3 --to "$tmp/s3d-$n" > "$tmp/sync-s3d" 2>&1
  got=$?
  if [ "$got" = 0 ] && [ -f "$tmp/s3d-$n/.claude/rules/coordinating-sessions.md" ]; then
    pass "sync-check: an origin named $n gets the kit"
  else
    fail "sync-check: an origin named $n (exit $got): $(cat "$tmp/sync-s3d")"
  fi
done

# The issue forms and the PR template travel with the kit (docs/guides/github.md, "Templates"):
# a forge-ios clone gets them, pinned, and so do forge-business and OrcaCore; OrcaCore keeps its own
# ISSUE_TEMPLATE/config.yml (links to upstream OrcaSlicer) and core_build.yml, unpinned.
forms_ok=1
for f in "$here"/../github/templates/ISSUE_TEMPLATE/*.yml "$here/../github/templates/pull_request_template.md"; do
  rel=".github/${f#"$here"/../github/templates/}"
  cmp -s "$f" "$tmp/ios/$rel" && jq -e --arg p "$rel" --arg b "$(blob_of "$f")" '.files[$p].blob == $b' "$tmp/ios/.claude/kit.json" >/dev/null || forms_ok=0
done
if [ "$forms_ok" = 1 ] && grep -q '^type: Task$' "$tmp/ios/.github/ISSUE_TEMPLATE/task.yml"; then
  pass "sync-check: a repo gets the issue forms and the PR template, pinned in kit.json"
else
  fail "sync-check: the forms in forge-ios: $(ls -R "$tmp/ios/.github" 2>&1)"
fi
oc="$tmp/forms-OrcaCore"
git init -q "$oc"
git -C "$oc" remote add origin https://github.com/h3ckman/OrcaCore.git
mkdir -p "$oc/.github/ISSUE_TEMPLATE"
echo 'contact_links: [{name: OrcaSlicer, url: "https://github.com/SoftFever/OrcaSlicer"}]' > "$oc/.github/ISSUE_TEMPLATE/config.yml"
echo 'name: Core build' > "$oc/.github/ISSUE_TEMPLATE/core_build.yml"
cp "$oc/.github/ISSUE_TEMPLATE/config.yml" "$tmp/oc-config.yml"
"$sync" --no-check-script --version 1.2.3 --to "$oc" > "$tmp/sync-forms" 2>&1
got=$?
if [ "$got" = 0 ] && cmp -s "$here/../github/templates/ISSUE_TEMPLATE/bug.yml" "$oc/.github/ISSUE_TEMPLATE/bug.yml" \
   && cmp -s "$here/../github/templates/pull_request_template.md" "$oc/.github/pull_request_template.md" \
   && cmp -s "$tmp/oc-config.yml" "$oc/.github/ISSUE_TEMPLATE/config.yml" && [ "$(cat "$oc/.github/ISSUE_TEMPLATE/core_build.yml")" = 'name: Core build' ] \
   && jq -e '.files | has(".github/ISSUE_TEMPLATE/task.yml") and has(".github/pull_request_template.md")
             and (has(".github/ISSUE_TEMPLATE/config.yml") | not) and (has(".github/ISSUE_TEMPLATE/core_build.yml") | not)' "$oc/.claude/kit.json" >/dev/null; then
  pass "sync-check: OrcaCore gets the forms and the PR template, pinned, and keeps its own config.yml and core_build.yml"
else
  fail "sync-check: OrcaCore's forms (exit $got): $(cat "$tmp/sync-forms")"
fi
git init -q "$tmp/forms-business"
git -C "$tmp/forms-business" remote add origin https://github.com/h3ckman/forge-business.git
"$sync" --no-check-script --version 1.2.3 --to "$tmp/forms-business" > "$tmp/sync-forms" 2>&1
got=$?
if [ "$got" = 0 ] && cmp -s "$here/../github/templates/ISSUE_TEMPLATE/task.yml" "$tmp/forms-business/.github/ISSUE_TEMPLATE/task.yml" \
   && jq -e '.files | has(".github/pull_request_template.md")' "$tmp/forms-business/.claude/kit.json" >/dev/null; then
  pass "sync-check: forge-business gets the forms, which it had none of"
else
  fail "sync-check: forge-business's forms (exit $got): $(cat "$tmp/sync-forms")"
fi

# sync-check and the hooks block: left alone where settings.json has no hooks, added with
# --hooks (keeping the file's other keys), kept in step once it's there, and recorded in the pin.
echo '{"permissions": {"deny": ["mcp__x"]}}' > "$tmp/ios/.claude/settings.json"
sync_case "--check leaves a settings.json without hooks out" 0 '! grep -q "settings.json" "$tmp/sync-out"' --check
sync_case "--hooks --check lists the hooks block as missing" 1 'grep -q "^missing  forge-ios  .claude/settings.json hooks" "$tmp/sync-out"' --check --hooks
sync_case "--hooks writes the block, keeps the other keys, and pins the block" 0 \
  'jq -e --slurpfile b "$here/settings-hooks.json" ".hooks == \$b[0].hooks and .permissions.deny == [\"mcp__x\"]" "$tmp/ios/.claude/settings.json" >/dev/null \
   && jq -e --slurpfile b "$here/settings-hooks.json" ".hooks == \$b[0].hooks" "$tmp/ios/.claude/kit.json" >/dev/null' --hooks --version 1.2.3
jq '.hooks.Stop = []' "$tmp/ios/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$tmp/ios/.claude/settings.json"
sync_case "--check sees a hooks block that differs" 1 'grep -q "^differs  forge-ios  .claude/settings.json hooks" "$tmp/sync-out"' --check
cp "$tmp/ios/.claude/settings.json" "$tmp/ios-settings.json"
echo '{' > "$tmp/ios/.claude/settings.json"
sync_case "--check names a settings.json that doesn't parse" 1 'grep -q "^invalid  forge-ios  .claude/settings.json" "$tmp/sync-out"' --check
cp "$tmp/ios-settings.json" "$tmp/ios/.claude/settings.json"
# A repo-level guard-bash entry from before D-65, beside the repo's own event.
jq '.hooks.Notification = [{"hooks": [{"type": "command", "command": "own"}]}]
    | .hooks.PreToolUse = [{"matcher": "Bash", "hooks": [{"type": "command", "command": "g=\"$CLAUDE_PROJECT_DIR/.claude/hooks/guard-bash.sh\"; exec \"$g\""}]}]' \
  "$tmp/ios/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$tmp/ios/.claude/settings.json"
sync_case "--check sees a repo-level guard-bash entry" 1 'grep -q "^differs  forge-ios  .claude/settings.json hooks" "$tmp/sync-out"' --check
sync_case "brings a hooks block back in step without --hooks, and drops a repo-level guard-bash entry" 0 \
  'grep -q "^copied   forge-ios  .claude/settings.json hooks" "$tmp/sync-out" && jq -e --slurpfile b "$here/settings-hooks.json" ".hooks.Stop == \$b[0].hooks.Stop and (.hooks | has(\"PreToolUse\") | not)" "$tmp/ios/.claude/settings.json" >/dev/null' --version 1.2.3
sync_case "keeps a repo's own hook events" 0 'jq -e ".hooks.Notification[0].hooks[0].command == \"own\"" "$tmp/ios/.claude/settings.json" >/dev/null && grep -q "^same     forge-ios  .claude/settings.json hooks" "$tmp/sync-out"' --check

# --targets: each public kit repo's main and nothing else (forge#273); it reads no ruleset, and a
# repo without main is left out. A stand-in gh answers from files and records ruleset reads.
tg="$tmp/targets"
mkdir -p "$tg"
cat > "$tg/gh" <<'EOF'
#!/bin/bash
d=$(dirname "$0")
case "$2" in
  repos/h3ckman/forge-ios/branches) [ -f "$d/fail" ] && exit 1; cat "$d/branches-forge-ios" ;;
  repos/h3ckman/*/branches) r=${2#repos/h3ckman/}; r=${r%/branches}; cat "$d/branches-$r" 2>/dev/null || echo main ;;
  repos/h3ckman/*/rulesets*) echo "$2" >> "$d/ruleset-reads"; exit 1 ;;
  *) exit 1 ;;
esac
EOF
chmod +x "$tg/gh"
printf 'main\nfeat/ui-overhaul\nclaude/x\n' > "$tg/branches-forge"
printf 'main\nfeat/ui-overhaul\nfeat/baseline-finish\n' > "$tg/branches-forge-ios"
printf 'trunk\n' > "$tg/branches-forge-android"
out=$(SYNC_CHECK_GH="$tg/gh" "$sync" --targets 2>"$tmp/targets-err")
want='[{"repo":"SlicerKit","branch":"main"},{"repo":"forge","branch":"main"},{"repo":"forge-ios","branch":"main"},{"repo":"sampo-3d","branch":"main"}]'
if [ "$(jq -c 'sort_by(.repo, .branch)' <<<"$out")" = "$(jq -c 'sort_by(.repo, .branch)' <<<"$want")" ] \
   && grep -q 'forge-android has no branch main' "$tmp/targets-err" && [ ! -e "$tg/ruleset-reads" ]; then
  pass "sync-check: --targets lists each repo's main only, reads no ruleset, and leaves out a repo without main"
else
  fail "sync-check: --targets gave $out $(cat "$tmp/targets-err") (ruleset reads: $(cat "$tg/ruleset-reads" 2>/dev/null))"
fi
touch "$tg/fail"
if out=$(SYNC_CHECK_GH="$tg/gh" "$sync" --targets 2>&1); then fail "sync-check: --targets passed when GitHub didn't answer"; else pass "sync-check: --targets fails when GitHub doesn't answer"; fi

# Every file a release writes into a target names forge's docs as forge's: a target with a docs
# layout runs the docpath check over them, and has none of forge's docs (the Kit 1.6.0 dry run).
dp="$tmp/docpath/forge-android"
git init -q "$dp"
git -C "$dp" remote add origin https://github.com/h3ckman/forge-android.git
mkdir -p "$dp/docs"
echo '# Docs' > "$dp/docs/README.md"
printf 'version = 1\nfail = ["docpath"]\n' > "$dp/docs/layout.toml"
"$sync" --hooks --version 1.2.3 --to "$dp" >/dev/null 2>&1
git -C "$dp" add -A && git -C "$dp" commit -q -m "Kit 1.2.3"
docpath=$(cd "$dp" && python3 scripts/docs-check/check.py . 2>&1 | grep -F '[docpath]')
if [ -f "$dp/scripts/docs-check/check.py" ] && [ -z "$docpath" ]; then
  pass "sync-check: a release's files name no doc path a target lacks"
else
  fail "sync-check: a release's files name doc paths a target lacks: $docpath"
fi

echo "== kit-release.yml: target code never runs where the App token is"
wf="$here/../../.github/workflows/kit-release.yml"
release_job=$(sed -n '/^  release:/,$p' "$wf")
check_job=$(sed -n '/^  check:/,/^  release:/p' "$wf")
if [ -n "$release_job" ] && ! grep -qE 'scripts/check(\.repo)?\.sh|setup-git' <<<"$release_job" \
   && [ "$(grep -c 'persist-credentials: false' "$wf")" = "$(grep -c 'uses: actions/checkout@' "$wf")" ] \
   && ! grep -qE 'secrets\.[A-Z_]' <<<"$check_job" && grep -q 'no_token git -C "$dir"' <<<"$check_job" \
   && grep -q 'scripts/check.sh --only docs,kit --all' <<<"$check_job"; then
  pass "kit-release.yml: targets are checked only in the secret-free job, which proves it holds no token; the release job runs no target script and sets up no job-wide git credentials"
else
  fail "kit-release.yml: target code could run where the App token is"
fi
if grep -q 'moved since the check' <<<"$release_job" && grep -q 'sha: \$s' <<<"$check_job"; then
  pass "kit-release.yml: the release builds each PR on the commit the check job checked, or leaves the target out"
else
  fail "kit-release.yml: the release doesn't pin each target to its checked commit"
fi

echo "== check.sh: the docs check from the pin, and the kit check"
# A repo laid out with docs reads its docs check from the kit release; without one it fails,
# naming the fix, and never falls back to a forge beside it (D-66).
kc="$tmp/kc"
git init -q "$kc"
git -C "$kc" remote add origin https://github.com/h3ckman/forge-android.git
mkdir -p "$kc/docs" "$tmp/forge/tools/docs"
echo '# Docs' > "$kc/docs/README.md"
cp "$here/../docs/check.py" "$tmp/forge/tools/docs/check.py"
git -C "$kc" add -A && git -C "$kc" commit -q -m init
kit_check() {  # kit_check <want exit> <name> <args...>
  local want=$1 name=$2 out rc
  shift 2
  out=$(cd "$kc" && "$check" "$@" 2>&1)
  rc=$?
  printf '%s\n' "$out" > "$tmp/kc-out"
  if [ "$rc" = "$want" ]; then pass "check.sh: $name"; else fail "check.sh: $name (exit $rc, want $want): $out"; fi
}
kit_check 1 "docs fails in a repo with docs and no docs check" --only docs --all
if grep -q 'FAIL  docs' "$tmp/kc-out" && grep -q 'take the latest kit release' "$tmp/kc-out"; then
  pass "check.sh: the docs failure names the fix, with forge beside the repo all the same"
else
  fail "check.sh: docs failure: $(cat "$tmp/kc-out")"
fi
FORGE_DOCS_CHECK="$here/../docs/check.py" kit_check 1 "FORGE_DOCS_CHECK is no way round it" --only docs --all
kit_check 0 "kit is a note, not a failure, before the first release" --only kit --all --skip licenses
if grep -q 'skip  kit .*no .claude/kit.json yet' "$tmp/kc-out"; then pass "check.sh: says the repo has no pin yet"; else fail "check.sh: no-pin note: $(cat "$tmp/kc-out")"; fi
# A release's files: what the workflow's per-target check runs.
"$here/sync-check.sh" --hooks --version 1.2.3 --to "$kc" >/dev/null 2>&1
git -C "$kc" add -A && git -C "$kc" commit -q -m "Kit 1.2.3"
kit_check 0 "docs and kit pass on a release's files (the workflow's check)" --only docs,kit --all
if grep -q 'ok    docs' "$tmp/kc-out" && grep -q 'ok    kit       copies match kit 1.2.3' "$tmp/kc-out"; then
  pass "check.sh: runs the pinned docs check and the kit check"
else
  fail "check.sh: pinned run: $(cat "$tmp/kc-out")"
fi
echo edited >> "$kc/.agents/rules/coordinating-sessions.md"
chmod -x "$kc/.claude/hooks/session-start.sh"
kit_check 1 "kit fails on an edited copy and a lost executable bit" --only kit --all
if grep -q '.agents/rules/coordinating-sessions.md: error: differs from kit 1.2.3' "$tmp/kc-out" \
   && grep -q '.claude/hooks/session-start.sh: error: differs from kit 1.2.3 (want 100755' "$tmp/kc-out" && grep -q 'never edit them here' "$tmp/kc-out"; then
  pass "check.sh: kit names each copy that differs, and the fix"
else
  fail "check.sh: kit failure: $(cat "$tmp/kc-out")"
fi
kit_check 0 "kit --staged reads what's staged, not the working tree" --staged --only kit
git -C "$kc" add .agents/rules/coordinating-sessions.md
kit_check 1 "kit --staged fails on an edited copy once it's staged" --staged --only kit
git -C "$kc" reset -q --hard
rm "$kc/scripts/docs-check/checks/core.py"
kit_check 1 "kit fails on a missing copy" --only kit --all
git -C "$kc" checkout -q -- scripts
jq '.hooks.Stop = []' "$kc/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$kc/.claude/settings.json"
kit_check 1 "kit fails when settings.json's hooks differ from the pin" --only kit --all
git -C "$kc" checkout -q -- .claude/settings.json
echo '{' > "$kc/.claude/kit.json"
kit_check 1 "kit fails on a kit.json that doesn't parse" --only kit --all
git -C "$kc" checkout -q -- .claude/kit.json
kit_check 0 "kit passes again once the copies are back" --only kit --all
# The rules' links (h3ckman/forge#386): each one the pin lists is that link, to a file that's there.
kit_link_case() {  # kit_link_case <name> <text the output must contain>
  kit_check 1 "$1" --only kit --all
  if grep -qF -- "$2" "$tmp/kc-out" && grep -q 'never edit them here' "$tmp/kc-out"; then pass "check.sh: $1, named"; else fail "check.sh: $1: $(cat "$tmp/kc-out")"; fi
  git -C "$kc" reset -q --hard
}
rm "$kc/.claude/rules/ci.md" && cp "$kc/.agents/rules/ci.md" "$kc/.claude/rules/ci.md"
kit_link_case "kit fails on a link replaced by a file" '.claude/rules/ci.md: error: is a file, not a link to ../../.agents/rules/ci.md'
rm "$kc/.claude/rules/ci.md" && printf '%s' ../../.agents/rules/ci.md > "$kc/.claude/rules/ci.md"
kit_link_case "kit fails on a link checked out as a plain file" '.claude/rules/ci.md: error: is a link checked out as a plain file (core.symlinks is off, as on Windows): turn it on and check out again'
ln -sfn ../../.agents/rules/dependencies.md "$kc/.claude/rules/ci.md"
kit_link_case "kit fails on a link to another rule" '.claude/rules/ci.md: error: links to ../../.agents/rules/dependencies.md, want ../../.agents/rules/ci.md'
rm "$kc/.claude/rules/ci.md"
kit_link_case "kit fails on a missing link" '.claude/rules/ci.md: error: is missing'
rm "$kc/.agents/rules/ci.md"
kit_link_case "kit fails on a link to a file that isn't there" ".claude/rules/ci.md: error: links to a file that isn't there"
mkdir -p "$kc/docs/conventions" && echo '# Own' > "$kc/docs/conventions/own.md"
ln -s ../../docs/conventions/own.md "$kc/.claude/rules/own.md"
kit_check 0 "kit leaves a repo's own rule link alone" --only kit --all
git -C "$kc" add .claude/rules/own.md docs/conventions/own.md
kit_check 0 "kit --staged passes the release's links and a repo's own link" --staged --only kit
git -C "$kc" reset -q --hard
rm -rf "$kc/docs/conventions" "$kc/.claude/rules/own.md"
# A repo still at a format-1 pin (kit 1.5.0: no "format", the rules as plain files in .claude/rules/,
# no .agents/) passes this check, staged and not: readers accept older versions.
k1="$tmp/kc-format1"
cp -R "$kc" "$k1"
for f in "$k1"/.claude/rules/*.md; do n=$(basename "$f"); rm "$f"; cp "$here/rules/$n" "$f"; done
rm -rf "$k1/.agents"
jq --slurpfile p "$k1/.claude/kit.json" -n '$p[0] | del(.format) | .files |= (with_entries(select(.key | startswith(".agents/") | not)))' > "$tmp/k1.json"
for f in "$k1"/.claude/rules/*.md; do
  rel=".claude/rules/$(basename "$f")"
  jq --arg p "$rel" --arg b "$(git hash-object --no-filters "$f")" '.files[$p] = {mode: "100644", blob: $b}' "$tmp/k1.json" > "$tmp/k1.next" && mv "$tmp/k1.next" "$tmp/k1.json"
done
mv "$tmp/k1.json" "$k1/.claude/kit.json"
git -C "$k1" add -A
for mode in --staged --all; do
  [ "$mode" = --all ] && git -C "$k1" commit -q -m "Kit 1.5.0's layout"
  out=$(cd "$k1" && "$check" --only kit "$mode" 2>&1)
  rc=$?
  if [ "$rc" = 0 ] && grep -q '^ok    kit' <<<"$out" && ! jq -e 'has("format")' "$k1/.claude/kit.json" >/dev/null; then
    pass "check.sh: kit passes a format-1 pin with the rules as plain files ($mode)"
  else
    fail "check.sh: format-1 pin ($mode, exit $rc): $out"
  fi
done
rm -rf "$k1"
jq '.hooks.Stop = []' "$kc/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$kc/.claude/settings.json"
kit_check 0 "kit --staged reads settings.json as staged" --staged --only kit
git -C "$kc" checkout -q -- .claude/settings.json
# disableAllHooks: true turns off the user's hooks too, so the kit check fails on it: in the
# committed settings.json (as staged with --staged) and the main checkout's settings.local.json.
jq '.disableAllHooks = true' "$kc/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$kc/.claude/settings.json"
kit_check 1 "kit fails when settings.json turns hooks off" --only kit --all
if grep -q '.claude/settings.json: error: sets disableAllHooks: true' "$tmp/kc-out" && grep -q 'remove the key' "$tmp/kc-out"; then
  pass "check.sh: the hooks-off failure names the file and the fix"
else
  fail "check.sh: hooks-off failure: $(cat "$tmp/kc-out")"
fi
kit_check 0 "kit --staged reads disableAllHooks as staged" --staged --only kit
git -C "$kc" add .claude/settings.json
kit_check 1 "kit --staged fails once disableAllHooks is staged" --staged --only kit
git -C "$kc" reset -q --hard
jq '.disableAllHooks = false' "$kc/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$kc/.claude/settings.json"
kit_check 0 "kit passes with disableAllHooks: false" --only kit --all
git -C "$kc" checkout -q -- .claude/settings.json
echo '{"disableAllHooks": true}' > "$kc/.claude/settings.local.json"
kit_check 1 "kit fails when the main checkout's settings.local.json turns hooks off" --only kit --all
if grep -q "$kc/.claude/settings.local.json: error: sets disableAllHooks: true" "$tmp/kc-out"; then
  pass "check.sh: names the main checkout's settings.local.json"
else
  fail "check.sh: settings.local.json failure: $(cat "$tmp/kc-out")"
fi
echo '{"permissions": {"allow": []}}' > "$kc/.claude/settings.local.json"
kit_check 0 "kit passes with a settings.local.json that leaves hooks on" --only kit --all
rm -f "$kc/.claude/settings.local.json"
# A sync without scripts/ keeps the scripts an earlier full sync wrote.
"$here/sync-check.sh" --no-check-script --version 1.2.3 --to "$kc" >/dev/null 2>&1
if [ -f "$kc/scripts/check.sh" ] && [ -f "$kc/scripts/docs-check/check.py" ]; then
  pass "sync-check: --no-check-script leaves scripts an earlier release wrote"
else
  fail "sync-check: --no-check-script removed scripts/"
fi
git -C "$kc" checkout -q -- . && git -C "$kc" clean -qfd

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
"$so/forge/tools/claude/sync-check.sh" --hooks --no-check-script --version 1.0.0 --to "$so/forge" --to "$so/forge-ios" >/dev/null
out=$(so_install --switch-over --dry-run 2>&1)
if grep -q '^remove   ~/.claude/hooks/session-start.sh$' <<<"$out" && ! grep -q 'guard-bash.sh' <<<"$out" && grep -q '^remove   ~/.claude/rules/coordinating-sessions.md$' <<<"$out" \
   && grep -q '^remove   ~/.claude/skills/start-child/SKILL.md$' <<<"$out" && ! grep -q 'mine.md' <<<"$out" \
   && grep -q 'nothing changed' <<<"$out" && diff -r "$tmp/so-before" "$so_home" >/dev/null; then
  pass "install --switch-over --dry-run: lists the kit's copies but guard-bash, and the settings change, and changes nothing"
else
  fail "install --switch-over --dry-run: $out"
fi
if so_install --switch-over < /dev/null >/dev/null 2>&1; then fail "install --switch-over: ran without a terminal or --yes"; else pass "install --switch-over: asks first"; fi
out=$(so_install --switch-over --yes 2>&1)
backup=$(sed -n 's/^install --switch-over: done; what it removed is in //p' <<<"$out")
if [ "$(ls "$so_home/hooks")" = guard-bash.sh ] && [ ! -e "$so_home/agents" ] && [ ! -e "$so_home/skills/start-child" ] && [ -d "$so_home/skills/drafts" ] \
   && [ -f "$so_home/rules/mine.md" ] && [ ! -e "$so_home/rules/coordinating-sessions.md" ] \
   && jq -e --slurpfile f "$here/settings-fragment.json" '.model == "x" and (.hooks | keys) == ["Notification", "PreToolUse"]
             and .hooks.PreToolUse == $f[0].hooks.PreToolUse and (.permissions.deny | index("Bash(bash /*)"))' "$so_home/settings.json" >/dev/null \
   && [ -n "$backup" ] && [ -f "$backup/hooks/session-start.sh" ] && [ ! -e "$backup/hooks/guard-bash.sh" ] && [ -f "$backup/settings.json" ]; then
  pass "install --switch-over: removes the kit's copies but guard-bash, the hooks but its entry, and their emptied folders; keeps your own (an empty folder too) and the permissions; backs up first"
else
  fail "install --switch-over: $out $(cd "$so_home" && find . -type f | tr '\n' ' ')"
fi
if out=$(so_install --check); then pass "install --check: matches after the switch-over"; else fail "install --check after the switch-over: $out"; fi
out=$(so_install --yes 2>&1)
if [ "$(ls "$so_home/hooks")" = guard-bash.sh ] && [ "$(jq -c '.hooks | keys' "$so_home/settings.json")" = '["Notification","PreToolUse"]' ] && grep -q 'already matches' <<<"$out"; then
  pass "install: after the switch-over, copies only guard-bash and adds only its hook"
else
  fail "install after the switch-over: $out"
fi
# A routine install never undoes the switch-over: not when forge registers a hook of its own as
# well, and not when the checkout it runs from has a newer settings-hooks.json.
jq '.hooks.Notification = [{"hooks": [{"type": "command", "command": "\"$CLAUDE_PROJECT_DIR/.claude/hooks/own.sh\""}]}]' \
  "$so/forge/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$so/forge/.claude/settings.json"
so_install --yes >/dev/null 2>&1
if [ "$(ls "$so_home/hooks")" = guard-bash.sh ] && [ "$(jq -c '.hooks | keys' "$so_home/settings.json")" = '["Notification","PreToolUse"]' ]; then
  pass "install: forge's own extra hook doesn't undo the switch-over"
else
  fail "install: forge's extra hook undid the switch-over: $(cd "$so_home" && find . -path ./backups -prune -o -type f -print | tr '\n' ' ')"
fi
cp "$so/forge/tools/claude/settings-hooks.json" "$tmp/block-saved.json"
jq '.hooks.Stop[0].hooks[0].timeout = 901' "$tmp/block-saved.json" > "$so/forge/tools/claude/settings-hooks.json"
so_install --yes >/dev/null 2>&1
if [ "$(ls "$so_home/hooks")" = guard-bash.sh ] && [ "$(jq -c '.hooks | keys' "$so_home/settings.json")" = '["Notification","PreToolUse"]' ]; then
  pass "install: a changed settings-hooks.json in the checkout doesn't undo the switch-over"
else
  fail "install: a changed settings-hooks.json undid the switch-over"
fi
cp "$tmp/block-saved.json" "$so/forge/tools/claude/settings-hooks.json"
cp "$here/hooks/session-start.sh" "$so_home/hooks/session-start.sh"
out=$(so_install --check)
if grep -q '^leftover ~/.claude/hooks/session-start.sh' <<<"$out" && ! grep -q '^leftover.*guard-bash' <<<"$out"; then
  pass "install --check: names a copy left in ~/.claude after the switch-over, and not guard-bash"
else
  fail "install --check: missed a leftover: $out"
fi
rm -f "$so_home/hooks/session-start.sh"
jq '.hooks = {}' "$so/forge-ios/.claude/settings.json" > "$tmp/s.json" && mv "$tmp/s.json" "$so/forge-ios/.claude/settings.json"
out=$(so_install --check)
if grep -q '^hooks    forge-ios: .claude/settings.json' <<<"$out"; then pass "install --check: names a repo whose settings don't register the hooks"; else fail "install --check: missed forge-ios's settings: $out"; fi
out=$(so_install --switch-over --yes 2>&1)
if grep -q 'forge-ios (' <<<"$out"; then pass "install --switch-over: a second run still checks the repos"; else fail "install --switch-over: second run: $out"; fi
"$so/forge/tools/claude/sync-check.sh" --no-check-script --version 1.0.0 --to "$so/forge-ios" >/dev/null
out=$(so_install --switch-over --yes 2>&1)
if grep -q 'nothing to do' <<<"$out"; then pass "install --switch-over: a second run changes nothing"; else fail "install --switch-over: second run: $out"; fi
if [ -n "$backup" ] && [ -d "$backup" ] && cp -Rp "$backup/." "$so_home/" && diff -r -x backups "$tmp/so-before" "$so_home" >/dev/null; then
  pass "install --switch-over: its undo command puts back what it removed"
else
  fail "install --switch-over: the undo left $(diff -r -x backups "$tmp/so-before" "$so_home")"
fi

echo "== install.sh --release and --managed"
# A forge with three kit releases: 1.1.0 changes guard-bash, 1.1.1 only a rule. A home to install
# into, and stand-ins for sudo (it runs the command, but only logs chown) and the managed folder,
# so nothing touches /Library or needs a password.
rel="$tmp/rel"
mkdir -p "$rel/forge/tools"
cp -R "$here" "$rel/forge/tools/claude"
cp -R "$here/../docs" "$rel/forge/tools/docs"
rk="$rel/forge/tools/claude"
git -C "$rel/forge" init -q
git -C "$rel/forge" remote add origin https://github.com/h3ckman/forge.git
git -C "$rel/forge" add -A && git -C "$rel/forge" commit -q -m one && git -C "$rel/forge" tag kit-v1.0.0
echo '# 1.1.0' >> "$rk/hooks/guard-bash.sh"
git -C "$rel/forge" commit -q -am two && git -C "$rel/forge" tag kit-v1.1.0
echo '# 1.1.1' >> "$rk/rules/plan-and-docs-passes.md"
git -C "$rel/forge" commit -q -am three && git -C "$rel/forge" tag kit-v1.1.1
rel_home="$tmp/rel-home"
managed="$tmp/managed"
cat > "$tmp/fake-sudo" <<EOF
#!/bin/bash
printf '%s\n' "\$*" >> "$tmp/sudo-log"
[ "\$1" = chown ] && exit 0
exec "\$@"
EOF
chmod +x "$tmp/fake-sudo"
rel_install() {
  CLAUDE_INSTALL_HOME="$rel_home" FORGE_REPOS_DIR="$rel" CLAUDE_MANAGED_DIR="$managed" CLAUDE_INSTALL_SUDO="$tmp/fake-sudo" \
    CLAUDE_INSTALL_OWNER="$(id -un)" "$rk/install.sh" "$@"
}
mode_of() { stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1"; }
tag_blob() { git -C "$rel/forge" rev-parse "$1:tools/claude/$2"; }

# --release installs the tag's files, not the working tree's, and records the version.
echo '# not released' >> "$rk/hooks/guard-bash.sh"
if out=$(rel_install --release kit-v1.0.0 --yes 2>&1) \
   && [ "$(git hash-object --no-filters "$rel_home/hooks/guard-bash.sh")" = "$(tag_blob kit-v1.0.0 hooks/guard-bash.sh)" ] \
   && jq -e --arg c "$(git -C "$rel/forge" rev-parse kit-v1.0.0)" --arg b "$(tag_blob kit-v1.0.0 hooks/guard-bash.sh)" \
        '.version == "1.0.0" and .commit == $c and .registration == "user" and .guard.blob == $b' "$rel_home/kit-install.json" >/dev/null; then
  pass "install --release: installs the tag's guard-bash, not the working tree's, and records kit-v1.0.0"
else
  fail "install --release kit-v1.0.0: $out $(cat "$rel_home/kit-install.json" 2>/dev/null)"
fi
git -C "$rel/forge" checkout -q -- tools/claude/hooks/guard-bash.sh
out=$(rel_install --check)
if [ $? = 1 ] && grep -q '^kit      installed: kit-v1.0.0, guard-bash registered for the user' <<<"$out" \
   && grep -q '^newer    kit-v1.1.1 changes the user part: run tools/claude/install.sh --release kit-v1.1.1' <<<"$out" \
   && ! grep -q '^differs' <<<"$out"; then
  pass "install --check: reports the recorded release, and a newer one that changes the user part"
else
  fail "install --check after --release kit-v1.0.0: $out"
fi
rel_install --release kit-v1.1.0 --yes >/dev/null 2>&1
out=$(rel_install --check)
if [ $? = 0 ] && grep -q '^kit      kit-v1.1.1 is out; it doesn'"'"'t change the user part' <<<"$out"; then
  pass "install --check: a newer release that leaves the user part alone is a note, not drift"
else
  fail "install --check after --release kit-v1.1.0: $out"
fi
if out=$(rel_install --release kit-v9.9.9 --yes 2>&1); then fail "install --release: installed a tag that doesn't exist"; elif grep -q 'no tag kit-v9.9.9' <<<"$out"; then pass "install --release: refuses a tag that doesn't exist"; else fail "install --release kit-v9.9.9: $out"; fi
if rel_install --release v1.0.0 --yes >/dev/null 2>&1; then fail "install --release: took a tag not named kit-vX.Y.Z"; else pass "install --release: takes kit-vX.Y.Z only"; fi

# --managed: the template and the script, root-owned, through sudo; the user copy and entry go.
: > "$tmp/sudo-log"
if out=$(rel_install --managed --yes 2>&1); then pass "install --managed --yes"; else fail "install --managed: $out"; fi
if [ "$(mode_of "$managed/managed-settings.json")" = 644 ] && [ "$(mode_of "$managed/hooks/guard-bash.sh")" = 755 ] \
   && cmp -s "$rk/hooks/guard-bash.sh" "$managed/hooks/guard-bash.sh" \
   && grep -qxF "chown root:wheel $managed/managed-settings.json.new" "$tmp/sudo-log" \
   && grep -qxF "chown root:wheel $managed/hooks/guard-bash.sh.new" "$tmp/sudo-log" \
   && jq -e --arg g "$managed/hooks/guard-bash.sh" --slurpfile t "$rk/managed-settings.json" '(.hooks.PreToolUse[0].hooks[0] | (.command | contains($g)) and .onFailure == "block")
        and .parentSettingsBehavior == $t[0].parentSettingsBehavior' "$managed/managed-settings.json" >/dev/null \
   && ! grep -q '/Library' "$managed/managed-settings.json"; then
  pass "install --managed: writes the file 0644 and the script 0755, owned by root:wheel through sudo, at the managed folder"
else
  fail "install --managed: $(ls -l "$managed" "$managed/hooks" 2>&1) $(cat "$tmp/sudo-log")"
fi
if [ ! -e "$rel_home/hooks/guard-bash.sh" ] && [ -x "$rel_home/hooks/session-start.sh" ] \
   && ! grep -q 'guard-bash' "$rel_home/settings.json" && jq -e '.hooks.SessionStart' "$rel_home/settings.json" >/dev/null \
   && jq -e --arg g "$managed/hooks/guard-bash.sh" '.registration == "managed" and .guard.path == $g' "$rel_home/kit-install.json" >/dev/null \
   && [ -f "$(cat "$rel_home/backups/managed-last")/none" ]; then
  pass "install --managed: removes the user copy and entry, keeps the other hooks, records the managed registration, notes there was no file before"
else
  fail "install --managed: the user part: $(jq -c . "$rel_home/settings.json") $(cat "$rel_home/kit-install.json")"
fi
# The managed entry fails closed like the user one: a missing or unexecutable script denies (exit 2).
mguard_cmd=$(jq -r '.hooks.PreToolUse[0].hooks[0].command' "$managed/managed-settings.json")
mv "$managed/hooks/guard-bash.sh" "$tmp/mguard"
err=$(echo '{}' | sh -c "$mguard_cmd" 2>&1 >/dev/null)
rc=$?
if [ "$rc" = 2 ] && grep -q 'is denied' <<<"$err"; then pass "install --managed: its entry denies when the script is missing"; else fail "install --managed: missing script gave exit $rc: $err"; fi
mv "$tmp/mguard" "$managed/hooks/guard-bash.sh"
chmod -x "$managed/hooks/guard-bash.sh"
echo '{}' | sh -c "$mguard_cmd" >/dev/null 2>&1
rc=$?
if [ "$rc" = 2 ]; then pass "install --managed: its entry denies when the script isn't executable"; else fail "install --managed: unexecutable script gave exit $rc"; fi
chmod 755 "$managed/hooks/guard-bash.sh"
out=$(jq -nc --arg d "$tmp/repo" '{tool_input: {command: "GIT_DIR=x git status"}, cwd: $d}' | sh -c "$mguard_cmd")
if grep -q '"permissionDecision":"deny"' <<<"$out"; then pass "install --managed: its entry runs the script with the hook's input"; else fail "install --managed: its entry didn't run the script: $out"; fi
if out=$(rel_install --check); then pass "install --check: a managed registration this user can read and run matches"; else fail "install --check with --managed: $out"; fi
out=$(CLAUDE_INSTALL_HOME="$rel_home" FORGE_REPOS_DIR="$rel" CLAUDE_MANAGED_DIR="$managed" CLAUDE_INSTALL_OWNER=root "$rk/install.sh" --check)
if grep -q "^managed  $managed/managed-settings.json is owned by $(id -un), not root" <<<"$out"; then pass "install --check: names managed files not owned by root"; else fail "install --check: missed the owner: $out"; fi
chmod 000 "$managed/managed-settings.json"
out=$(rel_install --check)
if [ "$(id -u)" = 0 ]; then
  pass "install --check: an unreadable managed file (skipped: root reads everything)"
elif grep -q "can't be read or doesn't parse; Claude Code skips it" <<<"$out"; then
  pass "install --check: names a managed file this user can't read (Claude Code would skip it)"
else
  fail "install --check: missed an unreadable managed file: $out"
fi
chmod 644 "$managed/managed-settings.json"
: > "$tmp/sudo-log"
out=$(rel_install --managed --yes 2>&1)
if grep -q 'already matches' <<<"$out" && [ ! -s "$tmp/sudo-log" ]; then pass "install --managed: a second run needs no sudo"; else fail "install --managed: second run: $out $(cat "$tmp/sudo-log")"; fi
rel_install --yes >/dev/null 2>&1
if [ ! -e "$rel_home/hooks/guard-bash.sh" ] && ! grep -q 'guard-bash' "$rel_home/settings.json"; then
  pass "install: with a managed registration, the plain install doesn't register guard-bash for the user"
else
  fail "install: the plain install brought the user guard-bash back beside the managed one"
fi
# A release that leaves guard-bash alone needs no sudo; one that changes it replaces the managed copy.
: > "$tmp/sudo-log"
rel_install --release kit-v1.1.1 --yes >/dev/null 2>&1
if [ ! -s "$tmp/sudo-log" ] && jq -e '.version == "1.1.1" and .registration == "managed"' "$rel_home/kit-install.json" >/dev/null; then
  pass "install --release: no sudo when the release leaves guard-bash alone"
else
  fail "install --release kit-v1.1.1 with --managed: $(cat "$tmp/sudo-log")"
fi
rel_install --release kit-v1.0.0 --yes >/dev/null 2>&1
if grep -q 'chown root:wheel' "$tmp/sudo-log" && [ "$(git hash-object --no-filters "$managed/hooks/guard-bash.sh")" = "$(tag_blob kit-v1.0.0 hooks/guard-bash.sh)" ] \
   && [ "$(mode_of "$managed/hooks/guard-bash.sh")" = 755 ] && ! rel_install --check | grep -q '^guard\|^managed'; then
  pass "install --release: replaces the managed guard-bash through sudo when the release changes it"
else
  fail "install --release kit-v1.0.0 with --managed: $(cat "$tmp/sudo-log") $(rel_install --check)"
fi
# --undo with no earlier file removes both, and registers guard-bash for the user again.
if out=$(rel_install --managed --undo --yes 2>&1) && [ ! -e "$managed/managed-settings.json" ] && [ ! -e "$managed/hooks/guard-bash.sh" ] \
   && [ -x "$rel_home/hooks/guard-bash.sh" ] && jq -e --slurpfile f "$rk/settings-fragment.json" '.hooks.PreToolUse == $f[0].hooks.PreToolUse' "$rel_home/settings.json" >/dev/null \
   && jq -e '.registration == "user"' "$rel_home/kit-install.json" >/dev/null; then
  pass "install --managed --undo: removes the file and the script, and puts the user copy and entry back"
else
  fail "install --managed --undo: $out"
fi
# With a managed file already there: kept, merged, backed up, and put back exactly by the undo.
mkdir -p "$managed"
echo '{"permissions": {"deny": ["Bash(curl *)"]}}' > "$managed/managed-settings.json"
cp "$managed/managed-settings.json" "$tmp/managed-before.json"
rel_install --managed --yes >/dev/null 2>&1
if jq -e '.permissions.deny == ["Bash(curl *)"] and (.hooks.PreToolUse | length == 1)' "$managed/managed-settings.json" >/dev/null; then
  pass "install --managed: keeps an existing managed file's settings"
else
  fail "install --managed: merged file is $(cat "$managed/managed-settings.json")"
fi
rel_install --managed --undo --yes >/dev/null 2>&1
if cmp -s "$tmp/managed-before.json" "$managed/managed-settings.json" && [ ! -e "$managed/hooks/guard-bash.sh" ] && [ -x "$rel_home/hooks/guard-bash.sh" ]; then
  pass "install --managed --undo: puts the earlier file back as it was, and removes the script it added"
else
  fail "install --managed --undo: $(cat "$managed/managed-settings.json"); script: $(ls "$managed/hooks" 2>&1)"
fi
# A template that wouldn't fail closed is refused before anything is written.
rm -f "$managed/managed-settings.json"
cp "$rk/managed-settings.json" "$tmp/template-saved.json"
jq 'del(.hooks.PreToolUse[0].hooks[0].onFailure)' "$tmp/template-saved.json" > "$rk/managed-settings.json"
: > "$tmp/sudo-log"
if out=$(rel_install --managed --yes 2>&1); then
  fail "install --managed: wrote a template without onFailure"
elif grep -q 'onFailure' <<<"$out" && [ ! -e "$managed/managed-settings.json" ] && [ ! -s "$tmp/sudo-log" ]; then
  pass "install --managed: refuses a template without \"onFailure\": \"block\", and writes nothing"
else
  fail "install --managed: broken template: $out"
fi
cp "$tmp/template-saved.json" "$rk/managed-settings.json"
if CLAUDE_INSTALL_HOME="$tmp/no-home" FORGE_REPOS_DIR="$rel" CLAUDE_MANAGED_DIR="$managed" CLAUDE_INSTALL_SUDO="$tmp/fake-sudo" "$rk/install.sh" --managed --undo --yes >/dev/null 2>&1; then
  fail "install --managed --undo: ran with no backup"
else
  pass "install --managed --undo: refuses with no backup from --managed"
fi

# The docs-lookup skill's script, offline on saved responses (h3ckman/forge#230, D-68).
if out=$(python3 -B "$here/skills/docs-lookup/test_lookup.py" 2>&1); then
  pass "docs-lookup: lookup.py's offline tests"
else
  fail "docs-lookup: lookup.py's offline tests: $out"
fi

echo "== finish-worktree"
# fw: a repo with a remote, main pushed, and worktrees in each state the helper sorts. Its origin
# names github.com/h3ckman/fw (a bare repo here, through insteadOf), and it has an upstream remote
# too, as a fork's checkout does. The gh stand-in answers pr list from $tmp/bin/merged-heads, and
# fails unless --repo names origin's repo: gh left to itself would pick upstream.
fw_bin="$here/finish-worktree.sh"
fw=$tmp/fw
git init -q --bare "$tmp/fw-up.git"
git config --global "url.$tmp/fw-up.git.insteadOf" https://github.com/h3ckman/fw.git
git init -q "$fw"
git -C "$fw" commit -q --allow-empty -m base
git -C "$fw" remote add origin https://github.com/h3ckman/fw.git
git -C "$fw" remote add upstream https://github.com/someone-else/fw.git
cat > "$tmp/bin/fw-gh" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" > "$(dirname "$0")/fw-gh-args"
case " $* " in
  *" pr list "*"--repo h3ckman/fw "*) cat "$(dirname "$0")/merged-heads"; exit 0 ;;
  *) echo "fw-gh: expected pr list --repo h3ckman/fw, got: $*" >&2; exit 1 ;;
esac
EOF
chmod +x "$tmp/bin/fw-gh"
git -C "$fw" push -q origin main
git -C "$fw" fetch -q origin
fw_wt() {  # fw_wt <name> [<commit subject>...]: a worktree on feat/<name> with those commits
  local n=$1 s
  shift
  git -C "$fw" worktree add -q -b "feat/$n" "$tmp/fw-$n" origin/main
  for s in "$@"; do git -C "$tmp/fw-$n" commit -q --allow-empty -m "$s"; done
}
fw_case() {  # fw_case <want: removed|partly|refused> <name> <worktree> <text the output must contain> [args...]
  local want=$1 name=$2 dir=$3 text=$4 out rc got
  shift 4
  out=$(FINISH_WORKTREE_GH="${FINISH_WORKTREE_GH:-$tmp/bin/fw-gh}" "$fw_bin" "$@" "$dir" 2>&1)
  rc=$?
  fw_last=$(tail -n 1 <<<"$out")
  if [ "$rc" = 0 ] && [ ! -e "$dir" ]; then got=removed
  elif [ "$rc" = 3 ] && [ ! -e "$dir" ]; then got=partly
  elif [ "$rc" = 1 ] && [ -d "$dir" ]; then got=refused
  else got="exit $rc, folder $([ -e "$dir" ] && echo kept || echo gone)"; fi
  if [ "$got" = "$want" ] && grep -qF -- "$text" <<<"$out"; then pass "finish-worktree: $name"; else fail "finish-worktree: $name (got $got: $out)"; fi
}
: > "$tmp/bin/merged-heads"
# Merged: its commit was pushed and is a merged PR's head; the app's .claude/.cc-writes/ stays behind.
fw_wt merged "merged work"
git -C "$tmp/fw-merged" push -q origin HEAD:refs/heads/feat/merged
git -C "$tmp/fw-merged" rev-parse HEAD > "$tmp/bin/merged-heads"
mkdir -p "$tmp/fw-merged/.claude/.cc-writes" && : > "$tmp/fw-merged/.claude/.cc-writes/x"
fw_case removed "removes a merged worktree, deletes its branch and lists the rest" "$tmp/fw-merged" "$fw "
if [ "$fw_last" = "finish-worktree: done: removed $tmp/fw-merged and its branch feat/merged." ]; then
  pass "finish-worktree: its last line says what it did"
else
  fail "finish-worktree: last line: $fw_last"
fi
if git -C "$fw" rev-parse -q --verify refs/heads/feat/merged >/dev/null; then fail "finish-worktree: left the branch feat/merged"; else pass "finish-worktree: deleted the branch feat/merged"; fi
case " $(cat "$tmp/bin/fw-gh-args") " in
  *" --repo h3ckman/fw "*) pass "finish-worktree: asks gh about origin's repo (--repo), not upstream's" ;;
  *) fail "finish-worktree: asked gh: $(cat "$tmp/bin/fw-gh-args")" ;;
esac
: > "$tmp/bin/merged-heads"
# Nothing of its own: no GitHub call is needed, so a gh that fails doesn't matter.
fw_wt idle
out=$(FINISH_WORKTREE_GH=false "$fw_bin" "$tmp/fw-idle" 2>&1) && [ ! -e "$tmp/fw-idle" ] \
  && pass "finish-worktree: removes a worktree with no commits of its own without asking GitHub" \
  || fail "finish-worktree: a worktree with no commits of its own: $out"
# Unpushed, and pushed but not merged: refused, naming each commit and where it is.
fw_wt lose "first unpushed" "second unpushed"
fw_case refused "refuses unpushed commits and names them" "$tmp/fw-lose" 'second unpushed (on no remote)'
fw_case refused "refuses with the base named, too" "$tmp/fw-lose" 'first unpushed (on no remote)' --base origin/main
fw_wt open "open PR"
git -C "$tmp/fw-open" push -q origin HEAD:refs/heads/feat/open
fw_case refused "refuses pushed commits that aren't merged" "$tmp/fw-open" 'open PR (pushed, not merged)'
FINISH_WORKTREE_GH=false fw_case refused "refuses when it can't ask GitHub" "$tmp/fw-open" "couldn't ask GitHub"
git -C "$fw" remote set-url origin "$tmp/fw-up.git"
fw_case refused "refuses when origin isn't on GitHub and it must ask about PRs" "$tmp/fw-open" "origin isn't a GitHub repo"
git -C "$fw" remote set-url origin https://github.com/h3ckman/fw.git
# Uncommitted work: a modified file, a staged one, an untracked one.
fw_wt dirty
echo a > "$tmp/fw-dirty/a.txt"
fw_case refused "refuses an untracked file" "$tmp/fw-dirty" '?? a.txt'
git -C "$tmp/fw-dirty" add a.txt
fw_case refused "refuses a staged file" "$tmp/fw-dirty" 'A  a.txt'
git -C "$tmp/fw-dirty" commit -q -m "a" && git -C "$tmp/fw-dirty" push -q origin HEAD:refs/heads/main && git -C "$fw" fetch -q origin
echo b > "$tmp/fw-dirty/a.txt"
fw_case refused "refuses a modified file" "$tmp/fw-dirty" ' M a.txt'
# --base must be a remote branch: HEAD or a local branch would wave unpushed commits through.
fw_case refused "refuses --base HEAD" "$tmp/fw-lose" "isn't a remote branch" --base HEAD
fw_case refused "refuses --base <local branch>" "$tmp/fw-lose" "isn't a remote branch" --base feat/lose
fw_case refused "refuses --base <commit>" "$tmp/fw-lose" "isn't a remote branch" --base "$(git -C "$tmp/fw-lose" rev-parse HEAD)"
# A detached HEAD at a merged commit: removed, with no branch to delete.
git -C "$fw" worktree add -q --detach "$tmp/fw-detached" origin/main
fw_case removed "removes a detached worktree" "$tmp/fw-detached" 'worktree'
# A path with spaces.
git -C "$fw" worktree add -q -b feat/spaced "$tmp/fw spaced dir" origin/main
fw_case removed "removes a worktree whose path has spaces" "$tmp/fw spaced dir" 'feat/spaced'
# A worktree cut from an integration branch: its base is named, and then it passes.
git -C "$fw" push -q origin origin/main:refs/heads/feat/wave
git -C "$fw" worktree add -q -b feat/wave-child "$tmp/fw-wave" origin/main
git -C "$tmp/fw-wave" commit -q --allow-empty -m "wave work"
git -C "$tmp/fw-wave" push -q origin HEAD:refs/heads/feat/wave
fw_case refused "refuses an integration branch's commits against main" "$tmp/fw-wave" 'wave work (pushed, not merged)'
fw_case removed "removes it with --base origin/feat/wave" "$tmp/fw-wave" 'worktree' --base origin/feat/wave
# Its own DerivedData goes (S5): the folders whose info.plist WorkspacePath is the worktree or a
# project inside it. A sibling whose path only starts the same (fw-dd-bar), another project and
# a plist it can't read stay.
dd="$HOME/Library/Developer/Xcode/DerivedData"
dd_folder() {  # dd_folder <name> <WorkspacePath, or - for a broken plist>
  mkdir -p "$dd/$1/Build"
  echo built > "$dd/$1/Build/x"
  if [ "$2" = - ]; then echo 'not a plist' > "$dd/$1/info.plist"; return; fi
  printf '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0">\n<dict>\n\t<key>LastAccessedDate</key>\n\t<date>2026-12-20T18:56:27Z</date>\n\t<key>WorkspacePath</key>\n\t<string>%s</string>\n</dict>\n</plist>\n' "$2" > "$dd/$1/info.plist"
}
fw_wt dd
dd_folder Pkg-own "$tmp/fw-dd"
dd_folder App-own "$tmp/fw-dd/App.xcodeproj"
dd_folder Pkg-sibling "$tmp/fw-dd-bar"
dd_folder App-other "$tmp/elsewhere/App.xcodeproj"
dd_folder Broken -
fw_case removed "removes its own DerivedData, naming each one's size" "$tmp/fw-dd" "removing its DerivedData"
if [ ! -e "$dd/Pkg-own" ] && [ ! -e "$dd/App-own" ] && [ -d "$dd/Pkg-sibling" ] && [ -d "$dd/App-other" ] && [ -d "$dd/Broken" ]; then
  pass "finish-worktree: took its own DerivedData, left fw-dd-bar's, another project's and an unreadable one"
else
  fail "finish-worktree: DerivedData left: $(ls "$dd" | tr '\n' ' ')"
fi
rm -rf "$HOME/Library"
# It removes only its own branch (h3ckman/forge#339): a prune-branches.sh beside it isn't run, and
# another local branch whose work is already on GitHub stays.
mkdir -p "$tmp/fwk"
cp "$fw_bin" "$tmp/fwk/finish-worktree.sh"
printf '#!/bin/bash\necho "$PWD $*" > "%s/prune-args"\n' "$tmp" > "$tmp/fwk/prune-branches.sh"
chmod +x "$tmp/fwk/finish-worktree.sh" "$tmp/fwk/prune-branches.sh"
fw_saved=$fw_bin
fw_bin=$tmp/fwk/finish-worktree.sh
git -C "$fw" branch feat/other-pushed origin/main
fw_wt own
fw_case removed "removes its own worktree and branch" "$tmp/fw-own" 'feat/own'
if [ -e "$tmp/prune-args" ]; then fail "finish-worktree: ran prune-branches.sh: $(cat "$tmp/prune-args")"; else pass "finish-worktree: doesn't run prune-branches.sh"; fi
if git -C "$fw" rev-parse -q --verify refs/heads/feat/other-pushed >/dev/null; then pass "finish-worktree: left another local branch alone"; else fail "finish-worktree: deleted another local branch, feat/other-pushed"; fi
git -C "$fw" branch -D -q feat/other-pushed
fw_bin=$fw_saved
# When deleting its branch fails (a lock git can't take), the worktree is still removed and it
# exits 3, naming the step.
fw_wt locked
: > "$fw/.git/refs/heads/feat/locked.lock"
fw_case partly "a branch it can't delete doesn't undo the removal, and exits 3" "$tmp/fw-locked" 'deleting its branch feat/locked'
if [ "$fw_last" = "finish-worktree: removed $tmp/fw-locked, but these failed (see above): deleting its branch feat/locked. Exit 3." ]; then
  pass "finish-worktree: its last line names the step that failed"
else
  fail "finish-worktree: last line after a failed branch delete: $fw_last"
fi
rm -f "$fw/.git/refs/heads/feat/locked.lock"
git -C "$fw" branch -D -q feat/locked
# A protected file it can't write stands in for the sandbox: refused before anything is deleted.
fw_wt boxed
mkdir -p "$tmp/fw-boxed/.claude"
echo '{}' > "$tmp/fw-boxed/.claude/settings.json"
git -C "$tmp/fw-boxed" add .claude/settings.json && git -C "$tmp/fw-boxed" commit -q -m settings
git -C "$tmp/fw-boxed" push -q origin HEAD:refs/heads/main
git -C "$fw" fetch -q origin
chmod 444 "$tmp/fw-boxed/.claude/settings.json"
fw_case refused "refuses when it can't write a protected file, before deleting anything" "$tmp/fw-boxed" 'sandbox off'
if [ -f "$tmp/fw-boxed/.claude/settings.json" ]; then pass "finish-worktree: left the refused worktree whole"; else fail "finish-worktree: deleted files before refusing"; fi
chmod 644 "$tmp/fw-boxed/.claude/settings.json"
# The sandbox keeps .git/worktrees read-only apart from a session's own entry: refused there too.
chmod 555 "$fw/.git/worktrees"
fw_case refused "refuses when it can't write .git/worktrees, before deleting anything" "$tmp/fw-boxed" "$fw/.git/worktrees"
chmod 755 "$fw/.git/worktrees"
# Not a linked worktree, or bad arguments.
fw_case refused "refuses a main checkout" "$fw" 'main checkout'
fw_case refused "refuses a folder outside git" "$tmp/home" "isn't in a git worktree"
if "$fw_bin" >/dev/null 2>&1; [ "$?" = 2 ]; then pass "finish-worktree: no worktree is a usage error"; else fail "finish-worktree: no worktree didn't exit 2"; fi
mode=$(stat -c %a "$fw_bin" 2>/dev/null || stat -f %Lp "$fw_bin")
if [ "$mode" = 755 ] && sed -n 2p "$fw_bin" | grep -q '^# SPDX-License-Identifier: MPL-2.0$'; then
  pass "finish-worktree: executable, with its SPDX line"
else
  fail "finish-worktree: mode $mode, or no SPDX line on line 2"
fi

# The kit's other test scripts, each run with this one's HOME and git config: tests/*.sh (such as
# prune-branches.sh's) and the weekly run's, when they exist.
for t in "$here"/tests/*.sh "$here/weekly/test.sh"; do
  [ -f "$t" ] || continue
  echo "== ${t#"$here"/}"
  if bash "$t"; then pass "${t#"$here"/} passed"; else fail "${t#"$here"/} failed"; fi
done

if [ "$failed" -ne 0 ]; then
  echo "test.sh: failed"
  exit 1
fi
echo "test.sh: passed"
