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

# A stand-in for gh: PR 240 changes docs only, 241 changes code, anything else fails. It
# records its arguments.
cat > "$tmp/bin/gh" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" > "$(dirname "$0")/gh-args"
case " $* " in
  *" 240 "*) printf 'docs/guides/a.md\nREADME.md\n' ;;
  *" 241 "*) printf 'docs/a.md\ntools/claude/check.sh\n' ;;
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
expect allow "$guard" "$tmp/repo" 'ls ~/Library/Caches/x/shot.sh'
expect allow "$guard" "$tmp/repo" 'cat /tmp/run.sh'
expect allow "$guard" "$tmp/repo" './scripts/shot.sh a b'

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

echo "== guard-bash: squash merges only"
expect deny  "$guard" "$tmp/repo" 'gh pr merge 239 --auto --merge' 'gh pr merge <N> --auto --squash --match-head-commit'
expect deny  "$guard" "$tmp/other" 'gh pr merge 5 --merge -R h3ckman/forge'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 239 --auto --merge --subject "X (#239)"'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 239 --rebase'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 239 -r'
expect allow "$guard" "$tmp/repo" 'gh pr merge 239 --auto --squash --match-head-commit abc123'
expect allow "$guard" "$tmp/other" 'gh pr merge 5 --merge'

echo "== guard-bash: --admin only for docs-only PRs"
expect allow "$guard" "$tmp/repo" 'gh pr merge 240 --admin --squash'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 241 --admin --squash' 'This PR also changes tools/claude/check.sh'
expect deny  "$guard" "$tmp/repo" 'gh pr merge 999 --admin --squash' "Couldn't read the PR's changed files"
expect allow "$guard" "$tmp/other" 'gh pr merge --admin --squash -R h3ckman/forge 240'
if [ "$(cat "$tmp/bin/gh-args")" = "pr view 240 -R h3ckman/forge --json files --jq .files[].path" ]; then
  pass "case 6 asks gh about the PR and repo the command names"
else
  fail "case 6 asked gh: $(cat "$tmp/bin/gh-args")"
fi
expect deny  "$guard" "$tmp/repo" 'gh pr merge --squash --match-head-commit 240 --admin 241' 'This PR also changes'
expect allow "$guard" "$tmp/other" 'gh pr merge 241 --admin --squash'
expect allow "$guard" "$tmp/repo" 'gh pr merge 241 --auto --squash'

echo "== guard-bash: scripts by absolute or ~/ path"
expect deny  "$guard" "$tmp/repo" 'bash /Users/x/Development/forge/scripts/a.sh' 'so the ./scripts/* allow rule covers it'
expect deny  "$guard" "$tmp/repo" 'bash ~/Development/forge/scripts/a.sh' 'so the ./scripts/* allow rule covers it'
expect allow "$guard" "$tmp/repo" './scripts/a.sh'
expect allow "$guard" "$tmp/repo" 'bash scripts/a.sh'
expect allow "$guard" "$tmp/repo" 'cat /Users/x/Development/forge/scripts/a.sh'
expect allow "$guard" "$tmp/repo" "sh -c 'echo hi'"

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
printf '# Local settings\nConfig/Signing.local.xcconfig\n/Config/Catalog.local.xcconfig\n../escape\n' > "$tmp/ios/.worktreeinclude"
git -C "$tmp/ios" add -A && git -C "$tmp/ios" commit -q -m init
echo "TEAM = X" > "$tmp/ios/Config/Signing.local.xcconfig"
echo "CATALOG = Y" > "$tmp/ios/Config/Catalog.local.xcconfig"
git -C "$tmp/ios" worktree add -q -b feat/y "$tmp/ios-wt"

out=$(session_start "$tmp/ios-wt" CLAUDE_CONFIG_FORGE="$tmp/none")
if [ "$(git -C "$tmp/ios" config core.hooksPath)" = .githooks ]; then pass "session-start: sets core.hooksPath"; else fail "session-start: core.hooksPath is '$(git -C "$tmp/ios" config core.hooksPath)'"; fi
if cmp -s "$tmp/ios/Config/Signing.local.xcconfig" "$tmp/ios-wt/Config/Signing.local.xcconfig" \
   && cmp -s "$tmp/ios/Config/Catalog.local.xcconfig" "$tmp/ios-wt/Config/Catalog.local.xcconfig"; then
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

out=$(session_start "$tmp/plain" CLAUDE_SESSION_START_MIN_FREE_GB=1000000)
if grep -q 'Disk: only' <<<"$out" && jq -e '.hookSpecificOutput.additionalContext' >/dev/null <<<"$out"; then
  pass "session-start: warns when the disk is low"
else
  fail "session-start: no disk warning: $out"
fi
out=$(session_start "$tmp/plain" CLAUDE_SESSION_START_MIN_FREE_GB=0)
if [ -z "$out" ]; then pass "session-start: says nothing when all is well"; else fail "session-start: said: $out"; fi

# Drift: a forge whose origin/main holds a hook, a rule and a settings fragment.
git init -q "$tmp/forge"
git -C "$tmp/forge" remote add origin https://github.com/h3ckman/forge.git
mkdir -p "$tmp/forge/tools/claude/hooks" "$tmp/forge/tools/claude/rules"
echo 'echo hook' > "$tmp/forge/tools/claude/hooks/a.sh"
echo '# rule' > "$tmp/forge/tools/claude/rules/r.md"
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
cp "$tmp/forge/tools/claude/hooks/a.sh" "$HOME/.claude/hooks/a.sh"
cp "$tmp/forge/tools/claude/rules/r.md" "$HOME/.claude/rules/r.md"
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
if grep -q '# mine' "$inst"/backups/*/hooks/guard-bash.sh 2>/dev/null; then pass "install: backs up what it replaces"; else fail "install: no backup"; fi
if jq -e '.model == "x" and (.permissions.allow | index("Bash(mine)") == 0) and (.permissions.allow | index("Bash(./tools/claude/test.sh*)"))
          and .hooks.Notification and .hooks.SessionStart and (.permissions.ask | index("Edit(**/scripts/claude-check.sh)") | not)' \
     "$inst/settings.json" >/dev/null; then
  pass "install: merges the fragment, keeps your own entries, drops retired ones"
else
  fail "install: settings.json is $(cat "$inst/settings.json")"
fi
if [ "$(git -C "$tmp/repos/SlicerKit" config core.hooksPath)" = .githooks ]; then pass "install: turns on git hooks beside forge"; else fail "install: core.hooksPath not set"; fi
if out=$(env "${install_env[@]}" "$install" --check); then pass "install --check: matches after the install"; else fail "install --check: $out"; fi
out=$(env "${install_env[@]}" "$install" --yes)
if grep -q 'already matches' <<<"$out"; then pass "install: a second run changes nothing"; else fail "install: a second run changed something"; fi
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
cat > "$tmp/chk/scripts/check.local.sh" <<'EOF'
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

if [ "$failed" -ne 0 ]; then
  echo "test.sh: failed"
  exit 1
fi
echo "test.sh: passed"
