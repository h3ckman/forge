#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Claude Code PreToolUse hook for Bash (h3ckman/forge#128), installed at
# ~/.claude/hooks/guard-bash.sh by tools/claude/install.sh.
# Turns nine mistakes that have happened or that a review found into an instant, explained denial
# instead of a permission prompt or a silent failure. Everything else passes through
# (exit 0 with no output = no decision; normal permission rules still apply).
#
#   1. Running scripts Claude wrote into caches or temp folders (unreviewed, unsandboxed).
#   2. Starting a build when the disk is nearly full.
#   3. Pushing from a worktree without an explicit HEAD:refs/heads/<branch> refspec,
#      or pushing to a branch that isn't named feat/, fix/, docs/, chore/... (h3ckman repos).
#   4. gh pr merge --rebase, or --merge without --match-head-commit or with main as the base:
#      merges are squash merges, except main into an umbrella or integration branch (h3ckman repos).
#   5. Running a script through bash, sh or zsh by an absolute or ~/ path, which the
#      ./scripts/* allow rule doesn't cover, so it stops for the user's approval.
#   6. gh pr merge --admin, which skips CI, on a PR that changes more than docs: .md files
#      and anything under docs/ (h3ckman repos).
#   7. Setting git's environment for a command: a GIT_CONFIG_* variable anywhere, or any other
#      GIT_* variable (GIT_SSH_COMMAND, GIT_EXTERNAL_DIFF, GIT_PAGER, GIT_EDITOR, GIT_ASKPASS...)
#      on a command line that runs git. These set config keys or programs git runs, past check 9.
#      A name in an argument, such as a grep pattern, passes.
#   8. git -c or --config-env among git's options before the subcommand (git --no-pager -c ...,
#      git --git-dir=x -c ...): they set config keys for one command, past check 9.
#   9. git config writes, in any scope, to keys that make git run a program (core.hooksPath,
#      core.fsmonitor, core.pager, include.*, alias.*, filter.*, credential helpers...), and
#      git config --edit. Reads and other keys pass.
# Tests: tools/claude/test.sh. GUARD_BASH_GH replaces gh there, and GUARD_BASH_GH_TIMEOUT
# (seconds, default 10) limits it.
set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

MIN_FREE_GB=20
BRANCH_PREFIXES='feat|fix|docs|chore|refactor|test|ci|perf|build|style|revert'

input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null) || exit 0
cwd=$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null)
[ -z "$cmd" ] && exit 0
# One line for every check: a backslash line break and a tab become a space, and a newline, which
# separates commands, becomes "; ", so a flag on a continued line or after a tab is still seen.
cmd=$(printf '%s' "$cmd" | perl -0777 -pe 's/\\\n/ /g; s/\t/ /g; s/\n/; /g')
if [ -n "$cwd" ]; then cd "$cwd" 2>/dev/null || true; fi

deny() {
  jq -nc --arg r "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $r}}'
  exit 0
}

is_h3ckman() {  # $1 = command segment (for --repo/-R), else the origin remote of cwd
  grep -qE '(--repo[ =]|-R ?)h3ckman/' <<<"$1" && return 0
  git remote get-url origin 2>/dev/null | grep -qE 'github\.com[:/]h3ckman/'
}

# 1. Scratch scripts: a script under Caches, /tmp, $TMPDIR or /var/folders in a position
#    where it runs (start of a command, after bash/sh/python/source, or assigned to a variable).
# The $ in these patterns is for grep, not the shell.
# shellcheck disable=SC2016
scratch='["'"'"']?((~|\$HOME|\$\{HOME\}|/Users/[^/ ]+)/Library/Caches/|(/private)?/tmp/|\$\{?TMPDIR\}?/|(/private)?/var/folders/)[^ ;&|"'"'"']*\.(sh|zsh|bash|py|rb|js)([^A-Za-z0-9_]|$)'
runs='(^|[;&|(]|&&|\|\|)[[:space:]]*|(bash|sh|zsh|python3?|source|exec|\.)[[:space:]]+|(^|[;&|( ])[A-Za-z_][A-Za-z0-9_]*='
if grep -qE "($runs)$scratch" <<<"$cmd"; then
  deny "Don't run helper scripts from caches or temp folders: they run unreviewed outside the sandbox and stop for the user's approval. Save the script in the worktree as scripts/<name>.sh, chmod +x it, and run it as ./scripts/<name>.sh <args>, one script per command. Put loops inside the script, not in the command."
fi

# 2. Low disk: refuse to start a build that will fill it.
if grep -qE '(^|[;&|(]|&&)[[:space:]]*(xcodebuild|swift (build|test)|cargo (build|test|clippy|run|bench|nextest)|(\./)?scripts/check\.sh)([[:space:]]|$)' <<<"$cmd"; then
  free_kb=$(df -k . 2>/dev/null | awk 'NR==2 {print $4}')
  if [ -n "$free_kb" ] && [ "$free_kb" -lt $((MIN_FREE_GB * 1024 * 1024)) ]; then
    deny "Only $((free_kb / 1024 / 1024)) GB free on this disk (minimum $MIN_FREE_GB GB for builds). Don't start the build and don't delete anything yourself. Tell the user the disk is nearly full; the fix is archiving merged worktrees along with their DerivedData and Rust target folders."
  fi
fi

# 3. git push from a worktree, and branch names (h3ckman repos only).
seg=$(grep -oE '(^|[;&|(])[[:space:]]*git push[^;&|)]*' <<<"$cmd" | head -1 | sed -E 's/^[;&|( ]*//')
if [ -n "$seg" ] && is_h3ckman "$seg" && ! grep -qE '(^| )(--delete|-d|--tags|--dry-run|-n)( |$)' <<<"$seg"; then
  read -ra words <<<"$seg"
  args=()
  for w in "${words[@]:2}"; do [[ "$w" == -* ]] || args+=("$w"); done
  specs=("${args[@]:1}")   # drop the remote name
  gd=$(git rev-parse --path-format=absolute --git-dir 2>/dev/null)
  cd_=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
  has_colon=0
  # ${specs[@]+...}: a bare `git push` leaves specs empty, which macOS's bash 3.2 calls unbound
  # under set -u, and the hook would then exit without denying.
  for s in ${specs[@]+"${specs[@]}"}; do [[ "$s" == *:* ]] && has_colon=1; done
  if [ -n "$gd" ] && [ "$gd" != "$cd_" ] && [ "$has_colon" -eq 0 ]; then
    deny "From a worktree, push with an explicit refspec: git push origin HEAD:refs/heads/<branch>, then check that the PR's head SHA matches git rev-parse HEAD. A plain git push from a worktree has silently pushed nothing before."
  fi
  for s in ${specs[@]+"${specs[@]}"}; do
    dst=${s##*:}; dst=${dst#+}; dst=${dst#refs/heads/}
    [ -z "$dst" ] || [ "$dst" = "HEAD" ] || [ "$dst" = "main" ] && continue
    if ! grep -qE "^($BRANCH_PREFIXES)/" <<<"$dst"; then
      deny "Branch '$dst' doesn't follow the naming rule. Push to a Conventional Commits name instead, such as refs/heads/feat/<name>, fix/, docs/ or chore/. Never push claude/ branches, and never rename the head branch of an open PR (that closes it)."
    fi
  done
fi

# 4. Merges are squash merges: one commit on main titled "<PR title> (#N)" (h3ckman repos only).
#    One exception: a PR that merges main into an umbrella or integration branch uses --merge,
#    so the branch records main as a parent. It must name the reviewed head
#    (--match-head-commit <hex SHA>), and the PR's base, read from GitHub, mustn't be main.
#    Checks 4 and 6 read the command with quotes and backslashes deleted, like checks 7 and 8,
#    and check 4 counts --merge=true, --rebase=true and short clusters with m or r (-dm).
merge_seg=$(tr -d "'\"\\\\" <<<"$cmd" | grep -oE '(^|[;&|(])[[:space:]]*gh pr merge[^;&|)]*' | head -1 | sed -E 's/^[;&|( ]*//')
# The PR the merge names and its --repo, as "gh pr view" arguments. The PR has a fixed place: the
# first word after gh pr merge, all digits. No other word is ever taken for it, so a number in a
# --subject or --body can't be looked up instead, and without one gh would merge the current
# branch's PR. --merge and --admin, which look the PR up, need it.
# repo is the --repo or -R value when it names owner/repo: a merge commit needs one, so its base
# is read from that repo and not from whichever folder the command runs in.
view=()
pr=
repo=
if [ -n "$merge_seg" ]; then
  read -ra words <<<"$merge_seg"
  [[ "${words[3]:-}" =~ ^[0-9]+$ ]] && pr=${words[3]}
  repo_flag=()
  i=3
  while [ "$i" -lt "${#words[@]}" ]; do
    w=${words[$i]}
    case "$w" in
      -R|--repo) repo_flag=("$w" "${words[$((i + 1))]:-}"); repo=${words[$((i + 1))]:-}; i=$((i + 1)) ;;
      --repo=*) repo_flag=("$w"); repo=${w#--repo=} ;;
      -R?*) repo_flag=("$w"); repo=${w#-R} ;;
    esac
    i=$((i + 1))
  done
  [[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || repo=
  view=(pr view "$pr" ${repo_flag[@]+"${repo_flag[@]}"})
fi
unclear_pr="A merge commit or an --admin merge must name the PR number right after gh pr merge: gh pr merge <N> ... The hook looks that PR up on GitHub, and takes the PR from that place only."
pr_is_clear() {
  [ -n "$pr" ]
}
# gh pr view <PR> --json <field>, limited to GUARD_BASH_GH_TIMEOUT seconds: a slow GitHub mustn't
# let the hook time out, which would let the merge through (perl's alarm, since macOS has no
# timeout command).
gh_view() {
  perl -e 'alarm shift; exec @ARGV or exit 127' "${GUARD_BASH_GH_TIMEOUT:-10}" \
    "${GUARD_BASH_GH:-gh}" "${view[@]}" --json "$1" --jq "$2" 2>/dev/null
}
squash_only="Merges are squash merges, and the repo settings turn the others off. Use: gh pr merge <N> --auto --squash --match-head-commit <the SHA you reviewed>. A docs-only PR (.md files and docs/) uses gh pr merge <N> --admin --squash. The one exception, a PR that merges main into an umbrella or integration branch, uses gh pr merge <N> --merge --match-head-commit <the SHA you reviewed>."
if [ -n "$merge_seg" ] && is_h3ckman "$merge_seg"; then
  if grep -qE '(^| )(--rebase(=[^ ]*)?|-[a-z]*r[^ ]*)( |$)' <<<"$merge_seg"; then
    deny "$squash_only"
  fi
  if grep -qE '(^| )(--merge(=[^ ]*)?|-[a-z]*m[^ ]*)( |$)' <<<"$merge_seg"; then
    # A squash flag beside a merge flag names two methods (gh refuses that too), or the merge
    # flag came from quoted text: either way the command isn't the exception's form.
    if grep -qE '(^| )(--squash(=[^ ]*)?|-[a-z]*s[^ ]*)( |$)' <<<"$merge_seg"; then
      deny "$squash_only"
    fi
    if ! grep -qE '(^| )--match-head-commit[ =][0-9a-f]{7,40}( |$)' <<<"$merge_seg"; then
      deny "$squash_only"
    fi
    pr_is_clear || deny "$unclear_pr"
    [ -n "$repo" ] || deny "A merge commit must name its repo: gh pr merge <N> --repo <owner/repo> --merge --match-head-commit <the SHA you reviewed>. The hook reads the PR's base from that repo, not from the folder the command runs in."
    base=$(gh_view baseRefName .baseRefName)
    if [ -z "$base" ]; then
      deny "Couldn't read the PR's base branch in time (gh ${view[*]} --json baseRefName), so a merge commit can't be allowed. Re-run the command, or ask Alex."
    fi
    if [ "$base" = main ]; then
      deny "This PR's base is main, which takes squash merges only: a merge commit is only for main into an umbrella or integration branch. Use: gh pr merge <N> --auto --squash --match-head-commit <the SHA you reviewed>."
    fi
  fi
fi

# 5. A script run through bash, sh or zsh by an absolute or ~/ path, flags allowed before it.
#    A relative path (bash scripts/x.sh) and reading a script (cat /path/x.sh) pass.
# shellcheck disable=SC2016
by_path='(^|[;&|(]|&&|\|\|)[[:space:]]*(bash|sh|zsh)[[:space:]]+(-[A-Za-z]+[[:space:]]+)*["'"'"']?(/|~/|\$HOME/|\$\{HOME\}/)'
if grep -qE "$by_path" <<<"$cmd"; then
  deny "Run it from the worktree root as ./scripts/<name>.sh after chmod +x, so the ./scripts/* allow rule covers it."
fi

# 6. --admin skips the required checks, so it's only for PRs CI has nothing to check: every
#    changed file is a .md file or under docs/ (h3ckman repos only).
if [ -n "$merge_seg" ] && is_h3ckman "$merge_seg" && grep -qE '(^| )--admin( |$)' <<<"$merge_seg"; then
  pr_is_clear || deny "$unclear_pr"
  files=$(gh_view files '.files[].path')
  if [ -z "$files" ]; then
    deny "Couldn't read the PR's changed files in time to check that it's docs-only (gh ${view[*]} --json files). --admin skips CI, so merge with gh pr merge <N> --auto --squash --match-head-commit <the SHA you reviewed>."
  fi
  code=$(grep -vE '\.md$|(^|/)docs/' <<<"$files" | head -3 | tr '\n' ' ')
  if [ -n "$code" ]; then
    deny "--admin skips CI, so it's only for docs-only PRs (.md files and anything under docs/). This PR also changes ${code% }. Use: gh pr merge <N> --auto --squash --match-head-commit <the SHA you reviewed>."
  fi
fi

# 7. A GIT_* assignment where the shell takes it as one: at the start of a command (after
#    ; & | ( && || or a newline), after env and its options, after eval, after bash, sh, zsh,
#    dash or ksh and their options (a -c body), or after other assignments in the same prefix.
#    GIT_CONFIG_* is refused on any command line; the other GIT_* names where git runs. A GIT_*
#    name set with export, or declare, typeset or local -x, is refused on any command line.
#    Checks 7 and 8 read the command with every quote and backslash deleted, so nothing
#    quoted is hidden: 'git', g'it', git "-c" and the body of bash -c or eval all show. The
#    accepted cost: a quoted mention, such as a commit message containing "; GIT_PAGER=", is
#    refused too; reword it, or commit from a file with git commit -F <file>.
gcmd=$(tr -d "'\"\\\\" <<<"$cmd")
# env's options; those that take a value (-u NAME, -C DIR) are skipped with it. -S takes the
# rest of the line as the command, so what follows it is checked as one.
envopts='(([[:space:]]+(-u|-C|--unset|--chdir)[[:space:]]+[^[:space:]]+)|([[:space:]]+-[^[:space:]]*))*'
setters='(export|declare|typeset|local)([[:space:]]+-[^[:space:]]*)*'
shells='([^[:space:];&|]*/)?(bash|sh|zsh|dash|ksh)([[:space:]]+-[^[:space:]]*)*'
# command and exec with their options; exec -a NAME is skipped with its value.
runners='(command([[:space:]]+-[^[:space:]]*)*|exec(([[:space:]]+-a[[:space:]]+[^[:space:]]+)|([[:space:]]+-[^[:space:]]*))*)'
boundary='(^|[;&|({`]|&&|\|\||\$\()[[:space:]]*'
vars='([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*'
assign="${boundary}((env${envopts}|eval|${setters}|${shells})[[:space:]]+)?${vars}"
runs_git='(^|[[:space:];&|(/])git([[:space:]]|$)'
if grep -qE "${assign}GIT_CONFIG[A-Za-z0-9_]*=" <<<"$gcmd" \
   || grep -qE "${boundary}${setters}[[:space:]]+${vars}GIT_[A-Za-z0-9_]*=" <<<"$gcmd" \
   || { grep -qE "${assign}GIT_[A-Za-z0-9_]*=" <<<"$gcmd" && grep -qE "$runs_git" <<<"$gcmd"; }; then
  deny "Don't set GIT_* variables for a command: they set config keys or programs git runs (GIT_CONFIG_*, GIT_SSH_COMMAND, GIT_EXTERNAL_DIFF, GIT_PAGER, GIT_EDITOR, GIT_ASKPASS), and so get past the git config check. This refusal holds whether or not the sandbox is on, so there's no way around it: rewrite the command without the variable (for example --no-pager instead of GIT_PAGER=cat), or ask Alex. A quoted mention counts too: reword it, or commit from a file with git commit -F <file>."
fi

# 8. git -c or --config-env among git's own options, before the subcommand: the git -c asks
#    match by prefix, so an option before it (--no-pager, --git-dir=x, -C x) hides it.
gitopt='(-C|--git-dir|--work-tree|--namespace|--super-prefix|--exec-path)[[:space:]]+[^[:space:]-][^[:space:]]*|-[^[:space:]]+'
if grep -qE "${boundary}((env${envopts}|${runners}|eval|${shells})[[:space:]]+)?${vars}([^[:space:];&|]*/)?git([[:space:]]+($gitopt))*[[:space:]]+(-c|--config-env)([[:space:]]|=|\$)" <<<"$gcmd"; then
  deny "Don't pass -c or --config-env to git: they set config keys for the command, some of which run code, which check 9 refuses through git config too. This refusal holds whether or not the sandbox is on, so there's no way around it: rewrite the command without -c (for example --no-pager instead of -c core.pager=cat), or ask Alex. A quoted mention counts too: reword it, or commit from a file with git commit -F <file>."
fi

# 9. git config writes, in any scope, to keys that make git run a program: core.fsmonitor,
#    hooksPath, sshCommand, pager, editor, askPass and gitProxy; include.* and includeIf.*;
#    alias.*; filter.*; pager.*; diff.*.textconv, diff.external and merge.*.driver; credential
#    helpers; sequence.editor; gpg programs; ssh.variant; protocol.*.allow. Reads and every other
#    key pass. It fails closed: --edit, an option it doesn't know (or an abbreviation), and a
#    key it can't parse are refused. Like checks 7 and 8, it reads the quote-deleted text.
risky_key() {  # $1 = a config key, lowercased
  [[ "$1" =~ ^core\.(fsmonitor|hookspath|sshcommand|pager|editor|askpass|gitproxy)$ ]] \
    || [[ "$1" =~ ^(include|includeif|alias|filter|pager)\. ]] \
    || [[ "$1" =~ ^diff\.(.+\.textconv|external)$ ]] || [[ "$1" =~ ^merge\..+\.driver$ ]] \
    || [[ "$1" =~ ^credential\.(.+\.)?helper$ ]] || [[ "$1" =~ ^sequence\.editor$ ]] \
    || [[ "$1" =~ ^gpg\.(.+\.)?program$ ]] || [[ "$1" =~ ^ssh\.variants?$ ]] \
    || [[ "$1" =~ ^protocol\.(.+\.)?allow$ ]]
}
risky_section() {  # $1 = a section name, lowercased, for --rename-section and --remove-section
  [[ "$1" =~ ^(core|include|includeif|alias|filter|pager|diff|merge|credential|sequence|gpg|ssh|protocol)(\.|$) ]]
}
config_refused="Don't write git config keys that make git run a program (core.hooksPath, core.fsmonitor, core.pager, core.editor, core.sshCommand, include.*, alias.*, filter.*, credential helpers and the like), and don't use git config --edit or options the hook doesn't know. Reads (--get, --list) and other keys are fine. This refusal holds whether or not the sandbox is on: if a key really needs changing, ask Alex."
config_segs=$(grep -oE "${boundary}((env${envopts}|${runners}|eval|${shells})[[:space:]]+)?${vars}([^[:space:];&|]*/)?git([[:space:]]+($gitopt))*[[:space:]]+config([[:space:]][^;&|)]*)?" <<<"$gcmd")
while IFS= read -r seg; do
  [ -n "$seg" ] || continue
  read -ra w <<<"$seg"
  # Past git and its own options to the word config.
  j=0
  while [ "$j" -lt "${#w[@]}" ] && ! [[ "${w[$j]}" =~ (^|/)git$ ]]; do j=$((j + 1)); done
  j=$((j + 1))
  while [ "$j" -lt "${#w[@]}" ] && [ "${w[$j]}" != config ]; do
    case "${w[$j]}" in
      -C|--git-dir|--work-tree|--namespace|--super-prefix|--exec-path) j=$((j + 2)) ;;
      *) j=$((j + 1)) ;;
    esac
  done
  j=$((j + 1))
  mode=
  keys=()
  while [ "$j" -lt "${#w[@]}" ]; do
    a=${w[$j]}
    case "$a" in
      --global|--system|--local|--worktree|--includes|--no-includes|--show-origin|--show-scope|--name-only|-z|--null|--bool|--int|--bool-or-int|--path|--expiry-date|--fixed-value) ;;
      --file|-f|--blob|--type|-t|--default|--comment) j=$((j + 1)) ;;
      --file=*|--blob=*|--type=*|--default=*|--comment=*) ;;
      --get|--get-all|--get-regexp|--get-urlmatch|--get-color|--get-colorbool|-l|--list) mode="read" ;;
      --add|--replace-all|--unset|--unset-all) mode="write" ;;
      --rename-section|--remove-section) mode=section ;;
      -*) deny "$config_refused" ;;
      *)
        if [ -z "$mode" ] && [ "${#keys[@]}" -eq 0 ]; then
          case "$a" in
            get|list) mode="read"; j=$((j + 1)); continue ;;
            set|unset) mode="write"; j=$((j + 1)); continue ;;
            rename-section|remove-section) mode=section; j=$((j + 1)); continue ;;
            edit) deny "$config_refused" ;;
          esac
        fi
        keys+=("$a") ;;
    esac
    j=$((j + 1))
  done
  [ "$mode" = read ] && continue
  if [ -z "$mode" ]; then
    [ "${#keys[@]}" -eq 0 ] && deny "$config_refused"
    [ "${#keys[@]}" -eq 1 ] && continue   # a key alone is a read
    mode="write"
  fi
  [ "${#keys[@]}" -gt 0 ] || deny "$config_refused"
  if [ "$mode" = section ]; then
    for k in "${keys[@]}"; do
      risky_section "$(tr "[:upper:]" "[:lower:]" <<<"$k")" && deny "$config_refused"
    done
    continue
  fi
  key=$(tr "[:upper:]" "[:lower:]" <<<"${keys[0]}")
  [[ "$key" =~ ^[a-z0-9-]+(\..+)?\.[a-z0-9-]+$ ]] || deny "$config_refused"
  risky_key "$key" && deny "$config_refused"
done <<<"$config_segs"

exit 0
