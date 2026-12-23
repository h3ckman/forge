#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# guard-bash: Claude Code's PreToolUse hook for Bash, one copy for every folder on this Mac (D-65,
# h3ckman/forge#217). It's registered once, in user settings or, with install.sh --managed, in
# managed settings, with "onFailure": "block". It turns mistakes that need logic a permission
# rule can't express into an instant, explained denial. GitHub's rulesets and the settings' deny
# rules hold the rest; forge's guide maps them (docs/guides/claude-config.md, "Where each guard
# lives").
# Generic checks, in every folder (fifteen):
#   1. Starting a build with under 20 GB free.
#   2. A GIT_* variable set for a command: it sets config keys or programs git runs.
#   3. git --config-env, or git -c with a key check 4 doesn't allow.
#   4. git config writes to any key but a short list.
#   5. A forced git worktree remove that would lose commits no remote has.
#   6. Pushes the asks can't see: a force push in a short-option cluster (-uf), a remote branch
#      delete written as :<branch> or -d, and --mirror by a prefix (--m).
#   7. The crossing: a git switch, checkout, merge, rebase or reset run inside the sandbox whose
#      target changes a file the sandbox won't write: Claude Code's .claude/agents, hooks,
#      skills and settings*.json, and the settings' denyWrite paths (crossing_re below). Git
#      would stop halfway; with the sandbox off it runs.
#   8. Uncommitted work: git reset --hard, checkout [<ref>] -- <path>, checkout -f,
#      switch -f/--discard-changes, restore, or stash drop/clear when they'd discard changes
#      no commit holds. checkout or restore --ours/--theirs passes when every path is unmerged,
#      and git stash drop passes for the session's own scratch entry, whose message starts
#      scratch:<the worktree's folder name>:.
#  10. A git worktree remove run inside the sandbox: it deletes most files, then stops on the
#      ones the sandbox protects and leaves the worktree half removed. With the sandbox off it
#      runs. (Numbered after 9 so the older checks keep their numbers.)
#  11. Skipping the git hooks: git commit --no-verify or -n (in a cluster too, -an), and git
#      push --no-verify.
#  12. gh or forge's track.py that isn't one plain command (after a cd, a VAR=value or a
#      wrapper; piped, chained or redirected), unless the call runs with the sandbox off.
#  13. An option that names a program git runs (--upload-pack, --receive-pack, --exec, by any
#      prefix git takes, and clone -u) on fetch, pull, push, ls-remote, clone or remote, which
#      the settings run outside the sandbox, and archive's --exec, which runs one inside it.
#  14. git clone -c or --config with a key check 4 doesn't allow, and --template on clone or init,
#      by any prefix git takes: they set what the new repo runs.
#  15. A command whose name is a variable or command substitution ($G config, $(which git)
#      config) followed by a subcommand or option the git checks read, or env -S text that holds
#      ${NAME}, which env replaces with a variable's value: it may be git, unchecked.
#  16. A zsh glob qualifier that runs code: *(e:...:) or *(+func).
# Forge checks, for h3ckman repos (one):
#   9. gh pr merge --admin, which skips CI, on a PR that changes more than docs. Keyed on the
#      PR's repo: --repo/-R, GH_REPO or a PR URL, else the folder's origin.
# Each check reads the line's simple commands by their leading words: the line is split at
# ; & | ( ) ` and newlines outside quotes, heredoc bodies are skipped and quotes dropped, so
# text inside a quoted argument or a heredoc never starts a command (h3ckman/forge#206). Each
# command's leading assignments, redirections, shell keywords and wrappers (by any path, with
# their options and values, and env -S's text read in its place) are skipped by the wrapper
# reader, which agent-guard holds an identical copy of (h3ckman/forge#298). The body of sh -c,
# bash -c and the like, and eval's words, are split and checked the same way, and git's dashed form
# (git-config, libexec/git-core/git-push) is read as git <subcommand>. What a command substitution
# leaves behind ($(...) config) is read as a command of its own (check 15).
# Not followed: text a command runs later or elsewhere ($(...) inside double quotes, find -exec,
# xargs sh -c, a heredoc fed to a shell, a script file); following it needs a shell parser
# (h3ckman/forge#199).
# It fails closed: bad input, a missing jq and any internal error exit 2, which refuses the
# command, with the reason on stderr. A denial is JSON on stdout and exit 0.
# It runs nothing a repo supplies: its own git calls turn off core.fsmonitor and take no locks.
# Input: Claude Code sends tool_input.dangerouslyDisableSandbox: true when a call runs outside
# the sandbox, and leaves it out otherwise (captured from 2.1.351's PreToolUse input on
# 2026-12-17; the hooks page lists only command, description, timeout and run_in_background).
# Tests: tools/claude/test.sh. GUARD_BASH_GH replaces gh there, and GUARD_BASH_GH_TIMEOUT
# (seconds, default 10) limits it.
set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

# Exit 2 refuses the command; any other unplanned exit (an unbound variable, say) becomes one.
broken() {
  echo "guard-bash: $1, so the command is refused (the guard fails closed). Tell the user; the guard's tests are forge's tools/claude/test.sh." >&2
  exit 2
}
# shellcheck disable=SC2329  # run by the trap below
on_exit() {
  local rc=$?
  [ "$rc" = 0 ] || [ "$rc" = 2 ] || { trap - EXIT; broken "internal error (exit $rc)"; }
}
trap on_exit EXIT

MIN_FREE_GB=20
command -v jq >/dev/null 2>&1 || broken "jq is missing (brew install jq)"
command -v perl >/dev/null 2>&1 || broken "perl is missing"
# The guard reads lines through pipes and process substitution, never here-strings: bash 3.2
# writes a here-string to a temp file, and where it can't (a full disk, a folder it can't
# write) a loop would read nothing and let the command through. This probe proves that works.
probe=''
IFS= read -r probe < <(printf 'ok\n') 2>/dev/null
[ "$probe" = ok ] || broken "it can't read its own lines (process substitution failed)"
input=$(cat) || broken "couldn't read its input"
fields=$(printf '%s' "$input" | jq -er '(.tool_input.command | if type == "string" then . else error("no command") end) as $c
  | @sh "cmd=\($c) cwd=\(.cwd // "" | tostring) sandbox_off=\(.tool_input.dangerouslyDisableSandbox == true)"' 2>/dev/null) \
  || broken "its input isn't a Bash call it can read (no tool_input.command)"
cmd='' cwd='' sandbox_off=''
eval "$fields"
[ -z "$cmd" ] && exit 0
if [ -n "$cwd" ]; then cd "$cwd" 2>/dev/null || true; fi
# The folder the session works in, before any cd or git -C on the line.
session_dir=$PWD

deny() {
  jq -nc --arg r "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $r}}' \
    || broken "couldn't write its decision"
  exit 0
}
# gh with a time limit: a slow GitHub mustn't let the hook time out and the command through.
gh_run() {
  perl -e 'alarm shift; exec @ARGV or exit 127' "${GUARD_BASH_GH_TIMEOUT:-10}" "${GUARD_BASH_GH:-gh}" "$@" 2>/dev/null
}
# git for the guard's own reads, in the folder the command runs in.
gitq() { git --no-optional-locks -c core.fsmonitor=false -C "$base_dir" "$@" 2>/dev/null; }
h3ckman_origin() { gitq remote get-url origin | grep -qiE 'github\.com[:/]h3ckman/'; }
allowed_key() {  # $1 = a git config key; the keys a session may set
  local k
  k=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
  [[ "$k" =~ ^(user\.(name|email)|pull\.(rebase|ff)|push\.(default|autosetupremote)|init\.defaultbranch|core\.autocrlf|fetch\.prune)$ ]] \
    || [[ "$k" =~ ^branch\.[A-Za-z0-9._/-]+\.(remote|merge)$ ]]
}
config_refused="Sessions may write only these git config keys, with git config or git -c: user.name, user.email, pull.rebase, pull.ff, push.default, push.autoSetupRemote, init.defaultBranch, branch.<name>.remote, branch.<name>.merge, core.autocrlf and fetch.prune. Many other keys make git run a program. Reads (--get, --list, a key alone) are fine. Ask Alex to set any other key."

# One simple command per line. A blank inside quotes or after a backslash is written as \x1f,
# so a quoted word ("/path with spaces") stays one word; check_seg turns it back into a space.
# The & or | of a redirection (2>&1, >&2, &>file, 2>|file; not after an escaped \> or \<) stays
# in its word, and inside double quotes a backslash is dropped only before $ ` " \ or a line
# break, as the shell drops it.
# What follows a closing ) or backquote starts a line of its own with the word \x1e (check 15),
# and a zsh glob qualifier that runs code, a ( right after a word whose qualifiers hold
# e<delimiter> or +<name>, becomes a line holding \x1d (check 16).
# shellcheck disable=SC2016
split_cmd() {
  printf '%s' "$1" | perl -e '
    my $s = do { local $/; <STDIN> }; my ($o, $q, $bt, @hd) = ("", "", 0);
    sub kept { my $c = shift; $c =~ /[ \t\n]/ ? "\x1f" : $c }
    sub unesc { my $j = shift; my $n = 0; $n++ while $j - $n > 0 && substr($s, $j - 1 - $n, 1) eq "\\"; $n % 2 == 0 }
    for (my $i = 0; $i < length $s; $i++) {
      my $c = substr($s, $i, 1);
      if ($q) { if ($c eq $q) { $q = "" } elsif ($c eq "\\" && $q eq "\"") { my $d = substr($s, ++$i, 1); $o .= ($d =~ /[\$`"\\\n]/ ? "" : "\\") . kept($d) } else { $o .= kept($c) } next }
      if ($c eq "\x27" || $c eq "\"") { $q = $c; next }
      if ($c eq "\\") { my $d = substr($s, ++$i, 1); $o .= $d eq "\n" ? " " : kept($d); next }
      if (substr($s, $i, 3) ne "<<<" && substr($s, $i) =~ /^<<-?[ \t]*([\x27"]?)([^\s\x27"<>;&|()]+)\1/) { push @hd, $2; $o .= " "; $i += length($&) - 1; next }
      if ($c eq "\n") {
        $o .= "\n";
        for my $d (@hd) { while ($i + 1 < length $s) { my $e = index($s, "\n", $i + 1); $e = length $s if $e < 0; (my $l = substr($s, $i + 1, $e - $i - 1)) =~ s/^\t+//; $i = $e; last if $l eq $d } }
        @hd = (); next;
      }
      if ($c eq "(" && $i > 0 && substr($s, $i - 1, 1) =~ /[^\s\$<>=(|&;`]/ && substr($s, $i + 1) =~ /^(?:#q)?[^\s()]*?(?:e[^\w\s()]|\+[A-Za-z_])/) { $o .= "\n\x1d\n"; next }
      if ($c eq "&" && (($i > 0 && substr($s, $i - 1, 1) =~ /[<>]/ && unesc($i - 1)) || substr($s, $i + 1, 1) eq ">")) { $o .= $c; next }
      if ($c eq "|" && $i > 0 && substr($s, $i - 1, 1) eq ">" && unesc($i - 1)) { $o .= $c; next }
      if ($c eq ")" || ($c eq "`" && $bt)) { $bt = 0 if $c eq "`"; $o .= "\n\x1e "; next }
      $bt = 1 if $c eq "`";
      $o .= $c =~ /[;&|()`]/ ? "\n" : $c;
    }
    print $o;'
}

# moved: a cd came earlier on the line. here_dir follows a cd to a folder it names; lost_dir
# says one went somewhere it can't tell ($X, -).
moved=0 here_dir=$PWD lost_dir=0
scan() {  # checks every simple command in $1
  local seg segs
  segs=$(split_cmd "$1") || broken "couldn't split the command into simple commands"
  while IFS= read -r seg; do check_seg "$seg"; done < <(printf '%s\n' "$segs")
}

# ---- The wrapper reader (h3ckman/forge#298): the same in guard-bash.sh and agent-guard.sh ----
# The hooks are installed apart, so neither may source a file of the other's: each holds this copy,
# and tools/claude/test.sh fails when the two differ. Change one, then copy it to the other.
#
# skip_wrappers reads the words of one simple command, the array w, and sets k to the index of
# the command they run (${#w[@]} when there's none). It skips assignments (X=1), redirections
# (>/dev/null, 2>&1, 2> err.log, >& file), shell keywords (if, then, do, {, and the like), and wrappers
# named by any path (env, timeout, xargs, sudo, /usr/bin/env...) with their options and the
# options' values. env's -S text (--split-string, by any prefix) is split the way env splits it
# and put in w in its place, so what it holds is read like the words around it: env -S'-u' X gh
# is env -u X gh. It returns 1 when it can't split that text, and 2 when the text holds ${NAME},
# which env replaces with the variable's value, so what it runs can't be known; the caller
# refuses the command either way.
skip_wrappers() {
  local wr='' o out sw=() IFS=$' \t\n'
  k=0
  while [ "$k" -lt "${#w[@]}" ]; do
    o=${w[$k]}
    case "$o" in
      if|then|else|elif|fi|do|done|while|until|\{|\}) wr='' ;;
      [A-Za-z_]*=*) ;;
      # A redirection: its target is in the word (>/dev/null, 2>&1, 2>|err) or the next one (2> err.log).
      [0-9]*[\<\>]*|[\<\>]*|\&[\<\>]*) case "$o" in *[\<\>]|*\>\||*[\<\>]\&) k=$((k + 1)) ;; esac ;;
      -*) [ -n "$wr" ] || break
          if [ "$wr" = env ]; then
            env_opt "$o" "${w[$((k + 1))]:-}"
            if [ "$env_s" = 1 ]; then
              case "$env_split" in *'${'*) return 2 ;; esac
              out=$(printf '%s' "$env_split" | env_split_words) || return 1
              IFS=$'\x1f'
              set -f
              # shellcheck disable=SC2206
              sw=($out)
              set +f
              IFS=$' \t\n'
              w=(${w[@]+"${w[@]:0:$k}"} ${sw[@]+"${sw[@]}"} ${w[@]+"${w[@]:$((k + 1 + env_next))}"})
              continue
            fi
            [ "$env_next" = 1 ] && k=$((k + 1))
          else
            case "$o" in --*=*) ;; *) wrapper_value "$wr" "$o" && k=$((k + 1)) ;; esac
          fi ;;
      [0-9]*) [ -n "$wr" ] || break ;;
      *) case "${o##*/}" in
           env|command|builtin|time|nice|nohup|timeout|exec|noglob|xargs|sudo|watch|parallel|caffeinate|stdbuf|\!) wr=${o##*/} ;;
           *) break ;;
         esac ;;
    esac
    k=$((k + 1))
  done
  # A redirection last, with no target after it (2> at a line's end), mustn't leave k past the words.
  [ "$k" -le "${#w[@]}" ] || k=${#w[@]}
  return 0
}

# Whether a wrapper's option takes the next word as its value: wrapper_value <wrapper> <option>.
# timeout's long options by any prefix (--s is --signal, --k --kill-after), as getopt takes them.
wrapper_value() {
  case "$1:$2" in
    xargs:-[ILnPsEdaJRS]|parallel:-[jSadEILnP]|nice:-n|nice:--adjustment|watch:-n|watch:--interval) return 0 ;;
    timeout:-[sk]|timeout:--s*|timeout:--k*|sudo:-[ugChpUrtDTR]|caffeinate:-[tw]) return 0 ;;
    stdbuf:-[ioe]|exec:-a|time:-[of]|time:--output|time:--format) return 0 ;;
  esac
  return 1
}

# env's option word $1, with the next word $2. env_s is 1 for -S (--split-string, by any prefix:
# --s, --split=), with env_split its text; env_next is 1 when the option's value is the next word.
# A short cluster reads to its first option that takes a value (-iS 'gh ...', -iu X); -u, -C,
# -P and -a take one, as do FreeBSD's -L and -U, and --unset, --chdir and --argv0 by any prefix.
env_s=0 env_split='' env_next=0
env_opt() {
  local o=$1 name rest c long
  env_s=0 env_split='' env_next=0
  case "$o" in
    --) return 0 ;;
    --*)
      name=${o#--}
      name=${name%%=*}
      case "split-string" in
        "$name"*) env_s=1; if [[ "$o" == *=* ]]; then env_split=${o#*=}; else env_split=${2:-}; env_next=1; fi; return 0 ;;
      esac
      for long in unset chdir argv0; do
        case "$long" in "$name"*) [[ "$o" == *=* ]] || env_next=1; return 0 ;; esac
      done
      return 0 ;;
  esac
  rest=${o#-}
  while [ -n "$rest" ]; do
    c=${rest:0:1}
    rest=${rest:1}
    case "$c" in
      S) env_s=1; if [ -n "$rest" ]; then env_split=$rest; else env_split=${2:-}; env_next=1; fi; return 0 ;;
      u|C|P|a|L|U) [ -n "$rest" ] || env_next=1; return 0 ;;
    esac
  done
}

# The words env -S makes of its text, each followed by \x1f: split at blanks outside quotes;
# single quotes keep their text (but \' and \\); a backslash escape anywhere else: \_ is a blank
# inside double quotes and ends the word outside them, \c ends the text, \t \n \r \f \v are
# those characters, and any other escaped character stands for itself; a # starting a word
# makes the rest a comment. skip_wrappers refuses text that holds ${NAME} before it gets here.
# shellcheck disable=SC2016
env_split_words() {
  perl -e '
    my $s = do { local $/; <STDIN> }; my ($o, $w, $q) = ("", undef, "");
    my %esc = (f => "\f", n => "\n", r => "\r", t => "\t", v => "\x0b");
    sub add { $w = "" unless defined $w; $w .= shift }
    sub done { if (defined $w) { $o .= "$w\x1f"; undef $w } }
    for (my $i = 0; $i < length $s; $i++) {
      my $c = substr($s, $i, 1);
      if ($q eq "\x27") {
        if ($c eq "\x27") { $q = "" }
        elsif ($c eq "\\" && substr($s, $i + 1, 1) =~ /[\x27\\]/) { add(substr($s, ++$i, 1)) }
        else { add($c) }
        next;
      }
      if ($c eq "\\") {
        my $d = substr($s, ++$i, 1);
        last if $d eq "c";
        if ($d eq "_") { if ($q) { add(" ") } else { done() } next }
        add(exists $esc{$d} ? $esc{$d} : $d);
        next;
      }
      if ($q) { if ($c eq "\"") { $q = "" } else { add($c) } next }
      if ($c eq "\x27" || $c eq "\"") { $q = $c; add(""); next }
      if ($c =~ /[ \t\n]/) { done(); next }
      last if $c eq "#" && !defined $w;
      add($c);
    }
    done();
    print $o;'
}
# ---- End of the wrapper reader ----

# The words of the simple command being checked, and for git: the folder it runs in, its
# subcommand and the words after it.
w=() name='' base_dir='' named_dir=0 sub='' args=()

check_seg() {
  local k i a j d kv
  # Words split at blanks with globbing off: no I/O, so this can't fail open.
  set -f
  # shellcheck disable=SC2206
  w=($1)
  set +f
  [ "${#w[@]}" -gt 0 ] || return 0
  w=("${w[@]//$'\x1f'/ }")
  [ "${w[0]}" = $'\x1d' ] && deny "A zsh glob qualifier that runs code, *(e:...:) or *(+func), runs its text as a command the guard can't check, so it's refused (guard-bash check 16). List the files another way (find, or a plain glob) and run the command on them by name."
  if [ "${w[0]}" = $'\x1e' ]; then
    w=(${w[@]+"${w[@]:1}"})
    [ "${#w[@]}" -gt 0 ] || return 0
    # shellcheck disable=SC2016  # the name shown in the denial
    check_expansion '$(...)' "${w[@]}"
  fi
  # Leading assignments, redirections, shell keywords and wrappers (env -u X, timeout -s KILL 5,
  # /usr/bin/env, env -S '...') aren't the command: the wrapper reader above finds it.
  skip_wrappers || {
    [ "$?" = 2 ] && deny "env -S's text holds \${NAME}, which env replaces with a variable's value, so the guard can't tell what it runs; it may be git, unchecked (guard-bash check 15). Write the command out in full, without env -S, or ask Alex."
    broken "couldn't split env -S's text into words"
  }
  for ((i = 0; i < k; i++)); do
    case "${w[$i]}" in
      GIT_*=*) deny "Don't set GIT_* variables for a command: they set config keys or programs git runs (GIT_CONFIG_*, GIT_SSH_COMMAND, GIT_PAGER, GIT_EDITOR...), past the git config check. Rewrite the command without the variable (for example --no-pager instead of GIT_PAGER=cat), or ask Alex." ;;
    esac
  done
  [ "$k" -lt "${#w[@]}" ] || return 0
  w=("${w[@]:$k}")
  name=${w[0]##*/}
  [[ "$name" == *['$`']* ]] && check_expansion "${w[0]}" ${w[@]+"${w[@]:1}"}
  # git's dashed form, git-config or libexec/git-core/git-push, is git <subcommand>.
  if [[ "$name" == git-?* ]]; then w=(git "${name#git-}" ${w[@]+"${w[@]:1}"}); name=git; fi
  case "$name" in
    cd|pushd)
      moved=1
      d=${w[1]:-$HOME}
      case "$d" in
        -*|*'$'*|*'`'*) lost_dir=1 ;;
        *) d=${d/#\~/$HOME}; [[ "$d" == /* ]] || d=$here_dir/$d; here_dir=$d ;;
      esac ;;
    eval) scan "${w[*]:1}"; return 0 ;;
    bash|sh|zsh|dash|ksh)
      for ((i = 1; i < ${#w[@]}; i++)); do
        [[ "${w[$i]}" =~ ^-[A-Za-z]*c[A-Za-z]*$ ]] && { scan "${w[*]:$((i + 1))}"; return 0; }
        [[ "${w[$i]}" == -* ]] || break
      done ;;
    export|declare|typeset|local)
      for a in "${w[@]:1}"; do
        [[ "$a" == GIT_* ]] && deny "Don't export GIT_* variables: they set config keys or programs git runs, past the git config check. Ask Alex if you need one."
      done ;;
  esac

  check_build
  check_plain "$k"
  [ "$name" = gh ] && check_admin
  [ "$name" = git ] || return 0

  # git's own options before the subcommand: -C <dir>, and check 3's -c and --config-env.
  base_dir=$here_dir
  named_dir=0
  j=1
  while [ "$j" -lt "${#w[@]}" ] && [[ "${w[$j]}" == -* ]]; do
    case "${w[$j]}" in
      -C) d=${w[$((j + 1))]:-}; d=${d/#\~/$HOME}
          if [[ "$d" == /* ]]; then base_dir=$d; else base_dir=$base_dir/$d; fi
          named_dir=1; j=$((j + 2)) ;;
      -c) kv=${w[$((j + 1))]:-}; allowed_key "${kv%%=*}" || deny "$config_refused"; j=$((j + 2)) ;;
      --config-env*) deny "Don't pass --config-env to git: it sets config keys for the command, some of which run code. Ask Alex." ;;
      --git-dir|--work-tree|--namespace|--exec-path|--attr-source) j=$((j + 2)) ;;
      *) j=$((j + 1)) ;;
    esac
  done
  sub=${w[$j]:-}
  args=()
  [ $((j + 1)) -ge "${#w[@]}" ] || args=("${w[@]:$((j + 1))}")

  case "$sub" in
    config) check_config ;;
    worktree) check_worktree_remove; check_worktree_sandbox ;;
    push) check_push ;;
    commit) check_commit ;;
    clone|init) check_new_repo ;;
  esac
  case "$sub" in
    fetch|pull|push|ls-remote|clone|remote|archive) check_programs ;;
    switch|checkout|merge|rebase|reset|restore|stash) check_tree ;;
  esac
}

# ---- Generic checks ----

# 1. Low disk: refuse to start a build that will fill it.
#    A build is xcodebuild, swift build|test|run|package, cargo's building subcommands, gradlew,
#    make, cmake --build or a repo's scripts/check.sh, by any path, and xcodebuild or swift
#    through xcrun (after its -sdk and -toolchain options).
check_build() {
  local free_kb tool i targs=() build=0
  tool=$name
  [ "${#w[@]}" -gt 1 ] && targs=("${w[@]:1}")
  if [ "$tool" = xcrun ]; then
    i=0
    while [ "$i" -lt "${#targs[@]}" ]; do
      case "${targs[$i]}" in
        -sdk|--sdk|-toolchain|--toolchain) i=$((i + 2)) ;;
        -*) i=$((i + 1)) ;;
        *) break ;;
      esac
    done
    tool=${targs[$i]:-}
    tool=${tool##*/}
    targs=(${targs[@]+"${targs[@]:$((i + 1))}"})
  fi
  case "$tool" in
    xcodebuild|gradlew|make) build=1 ;;
    swift) [[ "${targs[0]:-}" =~ ^(build|test|run|package)$ ]] && build=1 ;;
    cargo) [[ "${targs[0]:-}" =~ ^(build|test|clippy|run|bench|nextest)$ ]] && build=1 ;;
    cmake) [[ " ${targs[*]-} " == *" --build "* ]] && build=1 ;;
  esac
  [[ "${w[0]}" =~ (^|/)scripts/check\.sh$ ]] && build=1
  if [ "$build" = 1 ]; then
    free_kb=$(df -k . 2>/dev/null | awk 'NR==2 {print $4}')
    if [ -n "$free_kb" ] && [ "$free_kb" -lt $((MIN_FREE_GB * 1024 * 1024)) ]; then
      deny "Only $((free_kb / 1024 / 1024)) GB free on this disk (minimum $MIN_FREE_GB GB for builds). Don't start the build and don't delete anything yourself. Tell the user the disk is nearly full; the fix is archiving merged worktrees along with their DerivedData and Rust target folders."
    fi
  fi
}

# 12. gh and forge's track.py run outside the sandbox only as typed plain, matching the settings'
#     excludedCommands; anything else runs inside it, where gh can't read its login. Plain is one
#     command whose first word is gh or ~/Development/forge/tools/github/track.py (or python3 and
#     that path), with nothing before it (no cd, VAR=value, wrapper, path to gh or quotes around
#     it) and nothing after it outside quotes (no pipe, chain, redirect, heredoc, subshell or
#     second line). With the sandbox off, where they work, any form passes. $1 is how many
#     leading words (assignments, wrappers) check_seg stripped.
# shellcheck disable=SC2088  # the settings match it as typed, tilde and all
track_path='~/Development/forge/tools/github/track.py'
check_plain() {
  local t first
  case "$name" in
    gh) first=gh ;;
    track.py) [[ "${w[0]}" == *tools/github/track.py ]] || return 0; first=$track_path ;;
    python|python3) [[ "${w[1]:-}" == *tools/github/track.py ]] || return 0; first=python3 ;;
    *) return 0 ;;
  esac
  [ "$sandbox_off" = true ] && return 0
  t=${cmd#"${cmd%%[![:space:]]*}"}
  if [ "$1" = 0 ] && [ "${w[0]}" = "$first" ] && { [ "$first" != python3 ] || [ "${w[1]:-}" = "$track_path" ]; } \
     && [[ "$t" == "$first" || "$t" == "$first"[[:space:]]* ]] && ! unquoted_extra "$t"; then
    return 0
  fi
  deny "gh and track.py run outside the sandbox only as one plain command, typed as the settings list them; anything else runs inside it, where gh can't read its login, so this one is refused (guard-bash check 12). Plain means nothing before it (no cd, VAR=value, command, or path to gh) and nothing after it (no pipe, chain or redirect). Run it as gh <args> (shape the output with --jq or --template, and put a long body in --body-file <file>), or as $track_path <args>; or re-run this command with the sandbox off (dangerouslyDisableSandbox: true)."
}
# Whether $1 has, outside quotes and not escaped, anything that makes it more than one plain
# command: ; & | < > ( ) a backquote or a line break.
# shellcheck disable=SC2016
unquoted_extra() {
  printf '%s' "$1" | perl -e '
    my $s = do { local $/; <STDIN> }; my $q = "";
    for (my $i = 0; $i < length $s; $i++) {
      my $c = substr($s, $i, 1);
      if ($q) { if ($c eq $q) { $q = "" } elsif ($c eq "\\" && $q eq "\"") { $i++ } elsif ($q eq "\"" && ($c eq "`" || substr($s, $i, 2) eq "\$(")) { exit 0 } next }
      if ($c eq "\x27" || $c eq "\"") { $q = $c; next }
      if ($c eq "\\") { $i++; next }
      exit 0 if $c =~ /[;&|<>()`\n]/;
    }
    exit 1;'
}

# 4. git config writes, in any scope, to any key but the short list; --edit and options it
#    doesn't know are refused. A key alone, --get, --list and the like are reads.
check_config() {
  local mode='' keys=() i
  for ((i = 0; i < ${#args[@]}; i++)); do
    case "${args[$i]}" in
      --global|--system|--local|--worktree|--includes|--no-includes|--show-origin|--show-scope|--name-only|-z|--null|--bool|--int|--bool-or-int|--path|--expiry-date|--fixed-value|--*=*) ;;
      --file|-f|--blob|--type|-t|--default|--comment) i=$((i + 1)) ;;
      --get|--get-all|--get-regexp|--get-urlmatch|--get-color|--get-colorbool|-l|--list|get|list) [ -n "$mode" ] || mode="read" ;;
      --add|--replace-all|--unset|--unset-all|set|unset) [ -n "$mode" ] || mode="write" ;;
      -*|edit|rename-section|remove-section) [ "$mode" = read ] || deny "$config_refused" ;;
      *) keys+=("${args[$i]}") ;;
    esac
  done
  [ "$mode" = read ] && return 0
  [ "${#keys[@]}" -gt 0 ] || deny "$config_refused"
  [ -z "$mode" ] && [ "${#keys[@]}" -eq 1 ] && return 0
  allowed_key "${keys[0]}" || deny "$config_refused"
}

# 5. A forced git worktree remove (--force or -f) that would lose commits no remote has. A
#    commit counts as kept when it's the head of a merged PR or under one.
check_worktree_remove() {
  local force=0 path='' a refused p wt unpushed heads kept=() sha left
  [ "${args[0]:-}" = remove ] || return 0
  for a in "${args[@]:1}"; do
    case "$a" in --f*|-f*) force=1 ;; -*) ;; *) [ -n "$path" ] || path=$a ;; esac
  done
  [ "$force" = 1 ] || return 0
  refused="This forced git worktree remove would lose work, so it's refused (guard-bash check 5)."
  [ -n "$path" ] || deny "$refused It names no worktree."
  p=${path/#\~/$HOME}
  if [[ "$p" != /* ]]; then
    [ "$moved" = 1 ] && [ "$named_dir" = 0 ] && deny "$refused After a cd, name the worktree by its full path."
    p=$base_dir/$p
  fi
  wt=$(git -C "$p" rev-parse --show-toplevel 2>/dev/null)
  # Or a worktree named by the end of its path, as git allows.
  [ -n "$wt" ] || wt=$(gitq worktree list --porcelain | sed -n 's/^worktree //p' | grep -E "(^|/)${path//./\\.}\$" | head -1)
  [ -n "$wt" ] && [ -d "$wt" ] || deny "$refused Couldn't find the worktree '$path' to check it for unpushed commits."
  unpushed=$(git -C "$wt" log --format=%H HEAD --not --remotes 2>/dev/null) || deny "$refused Couldn't read its commits."
  [ -n "$unpushed" ] || return 0
  # One gh call, the heads of the last 200 merged PRs, keeps the hook inside its 20 s.
  heads=$(cd "$wt" && gh_run pr list --state merged --limit 200 --json headRefOid --jq '.[].headRefOid') \
    || deny "$refused Couldn't ask GitHub in time whether its commits on no remote are merged PRs. Push them, or get your parent's call."
  for sha in $unpushed; do
    printf '%s\n' "$heads" | grep -qx "$sha" && kept+=("^$sha")
  done
  left=$(git -C "$wt" log --format='%h %s' HEAD ${kept[@]+"${kept[@]}"} --not --remotes 2>/dev/null | head -5 | tr '\n' ';')
  [ -z "$left" ] || deny "$refused These commits are on no remote and in no merged PR: ${left%;}. Push them (git push origin HEAD:refs/heads/<branch>), or get your parent's call."
}

# 10. git worktree remove inside the sandbox. Check 5 runs first, so a remove that would lose
#     commits is refused for that, with or without the sandbox.
check_worktree_sandbox() {
  [ "${args[0]:-}" = remove ] || return 0
  [ "$sandbox_off" = true ] && return 0
  deny "Remove a worktree with ~/Development/forge/tools/claude/finish-worktree.sh <worktree>, sandbox off. A raw git worktree remove must run with the sandbox off, so this one is refused (guard-bash check 10). Re-run the same command with the sandbox off (dangerouslyDisableSandbox: true)."
}

# 6. Pushes the asks can't see. Plain -f, --force, +<ref> and --delete stay asks, so Alex can
#    approve one; --force-with-lease and --force-if-includes pass.
check_push() {
  local a
  for a in ${args[@]+"${args[@]}"}; do
    [[ "$a" == --no-veri* ]] && deny "$skip_checks"
    if [[ "$a" =~ ^-[A-Za-z]*f[A-Za-z]*$ && "$a" != -f ]]; then
      deny "Write a force push as --force (or -f) on its own, not in a cluster like -uf, so Alex can approve it: the ask on force pushes can't see a cluster. Better still, push a new commit, or use --force-with-lease on your own branch."
    fi
    if [[ "$a" =~ ^\+?: || "$a" =~ ^-[A-Za-z]*d[A-Za-z]*$ || ( "$a" == --d* && "$a" != --delete && "$a" != --dry-run ) ]]; then
      deny "Delete a remote branch with git push <remote> --delete <branch>, which asks Alex: the ask can't see a :<branch> refspec or -d."
    fi
    if [[ "$a" == --m* ]]; then
      case "mirror" in "${a#--}"*) deny "git push $a is --mirror: it makes every branch on the remote match this repo's, deleting the rest, so it's refused (guard-bash check 6). Push the branch you mean: git push origin HEAD:refs/heads/<branch>." ;; esac
    fi
  done
}

# 11. git commit --no-verify, or n in a short-option cluster (-an), skips the repo's pre-commit
#     check. Values of -m, -F, -c, -C and -t (and of their long forms) aren't options, so a
#     message that says "-n" passes; -u and -S take their value attached (-uno). git accepts a
#     long option's unique prefix, so --no-veri and longer count.
skip_checks="Don't skip the repo's checks: --no-verify (or -n on git commit) skips the git hooks, so it's refused (guard-bash check 11). Fix what the check reports and commit or push again; if a failure has nothing to do with your change, say so plainly and stop."
check_commit() {
  local i a rest c
  for ((i = 0; i < ${#args[@]}; i++)); do
    a=${args[$i]}
    case "$a" in
      --) return 0 ;;
      --no-veri*) deny "$skip_checks" ;;
      --message|--file|--reuse-message|--reedit-message|--template|--author|--date|--cleanup|--fixup|--squash|--trailer|--pathspec-from-file) i=$((i + 1)) ;;
      --*) ;;
      -?*)
        rest=${a#-}
        while [ -n "$rest" ]; do
          c=${rest:0:1}
          rest=${rest:1}
          case "$c" in
            n) deny "$skip_checks" ;;
            m|F|c|C|t) [ -n "$rest" ] || i=$((i + 1)); break ;;
            u|S) break ;;
          esac
        done ;;
    esac
  done
}

# 13. Options that name a program git runs, on the subcommands the settings run outside the
#     sandbox (fetch, pull, push, ls-remote, clone, remote): --upload-pack, --receive-pack and
#     --exec, by any prefix git would take (git 2.49 runs ls-remote --u=<prog>, fetch --upl=,
#     push --rece= and --e=), and clone's -u, in a short-option cluster too (-qu<prog>). A word
#     that's a prefix of one of those names can only be that option or one git refuses as
#     ambiguous, so refusing it costs nothing. Nothing after -- is an option, nor the value of an
#     option that takes the next word on that subcommand (program_value); elsewhere the same letter
#     takes none (ls-remote -b is --branches, fetch -m --multiple, pull -j only -j<n>), so the next
#     word is read as an option. Skipping too few values only refuses more. git archive --remote
#     runs its --exec program too, inside the sandbox; archive has no other option those prefixes
#     name, so only --exec's are read there (--e, --ex...).
programs_refused="names a program git runs, and the settings run git fetch, pull, push, ls-remote, clone and remote outside the sandbox, so it's refused (guard-bash check 13). Drop the option and use the remote's own; if a remote really needs one, ask Alex."
# Whether option $1 takes the next word as its value on this subcommand ($sub, and git remote's
# own subcommand, args[0]).
program_value() {
  case "$sub:$1" in
    *:-o) return 0 ;;
    clone:-b|clone:-c|clone:-j|fetch:-j) return 0 ;;
    clone:--branch|clone:--origin|clone:--config|clone:--jobs|fetch:--jobs) return 0 ;;
    clone:--server-option|fetch:--server-option|pull:--server-option|ls-remote:--server-option|push:--push-option) return 0 ;;
    remote:-m) [ "${args[0]:-}" = add ] && return 0 ;;
  esac
  return 1
}
check_programs() {
  local i a name rest c
  for ((i = 0; i < ${#args[@]}; i++)); do
    a=${args[$i]}
    case "$a" in
      --) return 0 ;;
      -?*) if [[ "$a" != *=* ]] && program_value "$a"; then i=$((i + 1)); continue; fi ;;
    esac
    case "$a" in
      --?*)
        name=${a#--}
        name=${name%%=*}
        if [ "$sub" = archive ]; then
          case "exec" in "$name"*) deny "git archive $a names a program git runs (with --remote), inside the sandbox too, so it's refused (guard-bash check 13). Drop the option and use the remote's own; if a remote really needs one, ask Alex." ;; esac
          continue
        fi
        case "upload-pack" in "$name"*) deny "git $sub $a $programs_refused" ;; esac
        case "receive-pack" in "$name"*) deny "git $sub $a $programs_refused" ;; esac
        case "exec" in "$name"*) deny "git $sub $a $programs_refused" ;; esac ;;
      -?*)
        [ "$sub" = clone ] || continue
        rest=${a#-}
        while [ -n "$rest" ]; do
          c=${rest:0:1}
          rest=${rest:1}
          case "$c" in
            u) deny "git clone $a (-u is --upload-pack) $programs_refused" ;;
            o|b|c|j) [ -n "$rest" ] || i=$((i + 1)); break ;;
          esac
        done ;;
    esac
  done
}

# 14. git clone's -c and --config (by any prefix git takes, and c in a short-option cluster, -qc
#     <key=value>) with a key outside check 4's list, and --template on clone or init, whose hooks
#     git copies into the new repo. A word that's a prefix of --config or --template can only be
#     that option or one git refuses as ambiguous (clone --c, --t), so reading it so costs nothing.
check_new_repo() {
  local i a n v rest c
  for ((i = 0; i < ${#args[@]}; i++)); do
    a=${args[$i]}
    case "$a" in
      --) return 0 ;;
      --?*)
        n=${a#--}
        n=${n%%=*}
        case "template" in "$n"*) deny "git $sub $a copies hooks from a template folder into the new repo, and git runs them, so it's refused (guard-bash check 14). Drop the option; if a repo really needs one, ask Alex." ;; esac
        [ "$sub" = clone ] || continue
        case "config" in
          "$n"*)
            if [[ "$a" == *=* ]]; then v=${a#*=}; else i=$((i + 1)); v=${args[$i]:-}; fi
            allowed_key "${v%%=*}" || deny "git clone $a sets a config key in the new repo. $config_refused"
            continue ;;
        esac
        [[ "$a" != *=* ]] && program_value "$a" && i=$((i + 1)) ;;
      -?*)
        [ "$sub" = clone ] || continue
        rest=${a#-}
        while [ -n "$rest" ]; do
          c=${rest:0:1}
          rest=${rest:1}
          case "$c" in
            c) v=$rest; [ -n "$v" ] || { i=$((i + 1)); v=${args[$i]:-}; }
               allowed_key "${v%%=*}" || deny "git clone $a sets a config key in the new repo. $config_refused"
               break ;;
            o|b|j|u) [ -n "$rest" ] || i=$((i + 1)); break ;;
          esac
        done ;;
    esac
  done
}

# 15. A command whose name is a variable or a command substitution: $G config, "$(which git)"
#     config, or what a substitution leaves behind ($(which git) config, git -C $(pwd) push, read
#     as a command of their own). It may be git, so the words after it are read as git's: an
#     option -c <section.key=value> or --config-env, or a first word that's a subcommand the git
#     checks read, is refused. $1 is the name, the rest are its words.
git_guarded='config|push|commit|worktree|fetch|pull|ls-remote|clone|init|remote|archive|switch|checkout|merge|rebase|reset|restore|stash'
check_expansion() {
  local what=$1 i=1 a
  shift
  while [ "$i" -le "$#" ]; do
    a=${!i}
    case "$a" in
      -C|--git-dir|--work-tree|--namespace|--exec-path) i=$((i + 2)) ;;
      -c) i=$((i + 1)); [[ "${!i:-}" =~ ^[A-Za-z][A-Za-z0-9-]*\.[^=]*= ]] && break; i=$((i + 1)) ;;
      --config-env*) break ;;
      -*) i=$((i + 1)) ;;
      *) [[ "$a" =~ ^($git_guarded)$ ]] && break; return 0 ;;
    esac
  done
  [ "$i" -le "$#" ] || return 0
  deny "A variable or command substitution ($what) stands where the guard reads a command and its first words, followed by git's $a, so it may be git and the guard can't check it (guard-bash check 15). Write git by name (git $a ..., not \$G or \$(which git)), and quote a substitution among its arguments (git -C \"\$(pwd)\" ...); or ask Alex."
}

# Checks 7 and 8 read the command's target. split_args sorts the words after the
# subcommand into options (an option's value joined to it with =), words before -- and words
# after it; $1 is a regex of the options that take the next word as their value.
opts=() pos=() after=() dashdash=0
split_args() {
  local i a
  opts=() pos=() after=() dashdash=0
  for ((i = 0; i < ${#args[@]}; i++)); do
    a=${args[$i]}
    if [ "$dashdash" = 1 ]; then after+=("$a"); continue; fi
    case "$a" in
      --) dashdash=1 ;;
      -) pos+=("$a") ;;
      -*) if [[ "$a" =~ ^($1)$ ]]; then i=$((i + 1)); opts+=("$a=${args[$i]:-}"); else opts+=("$a"); fi ;;
      *) pos+=("$a") ;;
    esac
  done
}
has_opt() { local o; for o in ${opts[@]+"${opts[@]}"}; do [[ "$o" =~ ^($1)(=.*)?$ ]] && return 0; done; return 1; }
opt_val() { local o; for o in ${opts[@]+"${opts[@]}"}; do [[ "$o" =~ ^($1)=(.*)$ ]] && { echo "${BASH_REMATCH[2]}"; return 0; }; done; return 1; }
EMPTY_TREE=4b825dc642cb6eb9a060e54bf8d69288fbee4904
# The commit a word names, as git switch would read it: a commit, - for the last branch, or a
# branch on exactly one remote.
commit_of() {
  local r=$1 c
  [ "$r" = - ] && r='@{-1}'
  c=$(gitq rev-parse -q --verify "$r^{commit}") && { echo "$c"; return 0; }
  c=$(gitq for-each-ref --format='%(objectname)' "refs/remotes/*/$r")
  [ -n "$c" ] && [[ "$c" != *$'\n'* ]] && echo "$c"
}
head_or_empty() { gitq rev-parse -q --verify 'HEAD^{commit}' || echo "$EMPTY_TREE"; }

# The files the sandbox won't let git write in this repo, keyed as the sandbox applies them:
# - every repo: Claude Code's own protected paths, .claude/agents, hooks, skills, settings*.json;
# - a repo anywhere under ~/Development: the fragment's ~/Development/**/ denyWrite entries,
#   .githooks/, scripts/check.sh, scripts/check.repo.sh and scripts/docs-check/ (the kit's
#   pinned docs check, D-66), at any depth;
# - a main checkout, ~/Development/<repo>: its ~/Development/*/ entries, .mcp.json,
#   tools/github/ and tools/claude/ (its scripts run outside the sandbox, two of them without a
#   prompt; .claude/hooks and settings are already above);
# The source is forge's tools/claude/settings-fragment.json, sandbox.filesystem.denyWrite; a
# test.sh case fails when it gains a repo path this list misses. .git/config isn't tracked, so
# no target's diff can change it; --no-track keeps a switch from writing it.
crossing_re() {
  local top re='^\.claude/(agents|hooks|skills)/|^\.claude/settings[^/]*\.json$'
  top=$(gitq rev-parse --show-toplevel)
  case "$top/" in
    "$HOME/Development/"*)
      re="$re|(^|/)\.githooks/|(^|/)scripts/check(\.repo)?\.sh$|(^|/)scripts/docs-check/"
      [ "${top%/*}" = "$HOME/Development" ] && re="$re|^\.mcp\.json$|^tools/github/|^tools/claude/" ;;
  esac
  echo "$re"
}
# add_crossing <commit>... [-- <path>...] adds the protected files that differ between two
# commits, or between one and the working tree (none: the index), to $crossing.
crossing=
add_crossing() {
  local names re refs=()
  # After a cd it can't follow, it can't prove a crossing, so it adds nothing.
  [ "$lost_dir" = 1 ] && [ "$named_dir" = 0 ] && return 0
  while [ "$#" -gt 0 ] && [ "$1" != -- ]; do refs+=("$1"); shift; done
  [ "$#" -gt 0 ] && shift
  [ "$#" -gt 0 ] || set -- ':(top).claude' ':(top,glob)**/scripts/**' ':(top,glob)**/.githooks/**' ':(top).mcp.json' ':(top)tools'
  re=$(crossing_re)
  names=$(gitq diff --no-ext-diff --no-relative --name-only ${refs[@]+"${refs[@]}"} -- "$@") || return 0
  crossing+=$(printf '%s\n' "$names" | grep -E "$re")$'\n'
}
# add_crossing_merge <base> <head> <target>: a merge writes a file only when the target changed
# it since the merge base and it differs from HEAD, so only files in both diffs cross. A kit file
# identical at both tips (each branch took the same release) crosses nothing.
add_crossing_merge() {
  local before=$crossing theirs ours f
  crossing=; add_crossing "$1" "$3"; theirs=$crossing
  crossing=; add_crossing "$2" "$3"; ours=$crossing
  crossing=$before
  while IFS= read -r f; do
    [ -n "$f" ] && printf '%s\n' "$ours" | grep -qxF -- "$f" && crossing+="$f"$'\n'
  done < <(printf '%s\n' "$theirs")
  return 0
}

# Tracked files with changes no commit holds: --unstaged for changes the index doesn't hold either.
# Check 8 calls lost_here first: after a cd it can't follow, it refuses rather than guess.
lost_here() {
  [ "$lost_dir" = 1 ] && [ "$named_dir" = 0 ] || return 0
  deny "After a cd to a folder the guard can't read (a variable, cd -), name the repo instead: git -C <folder> $sub ... (guard-bash check 8 reads that repo's uncommitted changes)."
}
dirty() {
  if [ "${1:-}" = --unstaged ]; then shift; gitq diff --no-ext-diff --name-only -- "$@"
  else gitq status --porcelain --untracked-files=no -- "$@" | cut -c4-; fi
}
# Resolving one's own merge conflict: --ours or --theirs writes each path from its own stage, so
# when every path is unmerged and every unstaged change under them is a conflict, nothing else is lost.
conflict_only() {
  local p d unmerged
  has_opt '--ours|--theirs' || return 1
  [ "$#" -gt 0 ] || return 1
  for p in "$@"; do [ -n "$(gitq ls-files -u -- "$p")" ] || return 1; done
  unmerged=$(gitq diff --no-ext-diff --name-only --diff-filter=U -- "$@") || return 1
  while IFS= read -r d; do
    [ -z "$d" ] || printf '%s\n' "$unmerged" | grep -qxF -- "$d" || return 1
  done < <(dirty --unstaged "$@")
}
# How a session parks throwaway work and drops it again: check 8 passes a drop of an entry whose
# message starts scratch:<the worktree's folder name>: (git stash names it "On <branch>: <message>").
park_scratch='park them with git stash push -m "scratch:<worktree folder name>: <why>" -- <paths>, read the entry'"'"'s stash@{n} with git stash list just before, and drop it by that (git refuses a SHA)'
keep_work="To overwrite them on purpose, first move the local changes aside: commit them, or $park_scratch. Then re-run the same command. Don't write those files another way (git show ... >, cp, an editor) to get past this; if unsure, ask your parent."
# The folder name of the worktree the session works in, for the scratch tag: never a git -C
# target or a cd's, so a session can't drop another worktree's scratch entry by naming it.
own_folder() {
  local t
  t=$(git --no-optional-locks -c core.fsmonitor=false -C "$session_dir" rev-parse --show-toplevel 2>/dev/null) && printf '%s' "${t##*/}"
}

# Does the working tree already hold stash entry $1's changes (applied, and maybe committed since)?
stash_applied() {
  local s=$1 top f files specs=()
  top=$(gitq rev-parse --show-toplevel) || return 1
  files=$(gitq diff --no-ext-diff --name-only "$s^1" "$s") || return 1
  while IFS= read -r f; do [ -n "$f" ] && specs+=(":(top,literal)$f"); done < <(printf '%s\n' "$files")
  if [ "${#specs[@]}" -gt 0 ]; then gitq diff --no-ext-diff --quiet "$s" -- "${specs[@]}" || return 1; fi
  # Untracked files saved with -u sit in a third parent; compare them file by file.
  gitq rev-parse -q --verify "$s^3" >/dev/null || return 0
  files=$(gitq ls-tree -r --name-only "$s^3") || return 1
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    [ -f "$top/$f" ] && [ "$(gitq hash-object -- "$top/$f")" = "$(gitq rev-parse "$s^3:$f")" ] || return 1
  done < <(printf '%s\n' "$files")
}

# 7 and 8: what a switch, checkout, merge, rebase, reset, restore or stash would overwrite.
check_tree() {
  local t c d s paths lost entries e n head base refs
  crossing=
  lost=
  case "$sub" in
    switch)
      split_args '-c|-C|--create|--force-create|--orphan'
      # --discard-changes (-f) throws away uncommitted changes.
      if has_opt '-f|--force|--discard-changes'; then lost_here; lost=$(dirty); fi
      if has_opt '--orphan'; then add_crossing "$(head_or_empty)" "$EMPTY_TREE"
      elif [ "${#pos[@]}" -gt 0 ]; then t=$(commit_of "${pos[0]}") && [ -n "$t" ] && add_crossing "$(head_or_empty)" "$t"
      fi ;;
    checkout)
      split_args '-b|-B|--orphan|--conflict|--pathspec-from-file'
      t=
      paths=()
      if [ "$dashdash" = 1 ]; then
        [ "${#pos[@]}" -gt 0 ] && t=${pos[0]}
        paths=(${after[@]+"${after[@]}"})
      elif [ "${#pos[@]}" -gt 0 ] && [ -n "$(commit_of "${pos[0]}")" ]; then
        t=${pos[0]}
        paths=("${pos[@]:1}")
      elif [ "$lost_dir" = 1 ] && [ "$named_dir" = 0 ] && [ "${#pos[@]}" -eq 1 ]; then
        # After a cd it can't follow, one word is read as a branch: it can't tell, and a
        # branch switch keeps uncommitted changes.
        t=${pos[0]}
      else
        paths=(${pos[@]+"${pos[@]}"})
      fi
      has_opt '--pathspec-from-file' && paths=(.)
      if [ "${#paths[@]}" -gt 0 ]; then
        # Paths from the index (no ref) lose unstaged changes; from a ref, any.
        lost_here
        if [ -n "$t" ]; then
          lost=$(dirty "${paths[@]}")
          c=$(commit_of "$t") && [ -n "$c" ] && add_crossing "$c" -- "${paths[@]}"
        else
          conflict_only "${paths[@]}" || lost=$(dirty --unstaged "${paths[@]}")
          add_crossing -- "${paths[@]}"
        fi
      else
        # -f throws away uncommitted changes, with or without a branch.
        if has_opt '-f|--force'; then lost_here; lost=$(dirty); fi
        if has_opt '--orphan'; then add_crossing "$(head_or_empty)" "$EMPTY_TREE"
        elif [ -n "$t" ]; then c=$(commit_of "$t") && [ -n "$c" ] && add_crossing "$(head_or_empty)" "$c"
        fi
      fi ;;
    restore)
      split_args '-s|--source|--conflict|--pathspec-from-file'
      paths=(${pos[@]+"${pos[@]}"} ${after[@]+"${after[@]}"})
      has_opt '--pathspec-from-file' && paths=(.)
      # --staged alone writes only the index. From the index, only unstaged changes are lost.
      if has_opt '--staged|-[A-Za-z]*S[A-Za-z]*' && ! has_opt '--worktree|-[A-Za-z]*W[A-Za-z]*'; then return 0; fi
      [ "${#paths[@]}" -gt 0 ] || return 0
      lost_here
      if has_opt '-s|--source|--staged|-[A-Za-z]*S[A-Za-z]*'; then lost=$(dirty "${paths[@]}")
      elif ! conflict_only "${paths[@]}"; then lost=$(dirty --unstaged "${paths[@]}"); fi ;;
    merge)
      split_args '-m|-F|--file|-s|--strategy|-X|--strategy-option|--into-name'
      has_opt '--abort|--quit|--continue' && return 0
      refs=(${pos[@]+"${pos[@]}"})
      [ "${#refs[@]}" -gt 0 ] || refs=('@{upstream}')
      head=$(head_or_empty)
      for t in "${refs[@]}"; do
        c=$(commit_of "$t") && [ -n "$c" ] || continue
        base=$(gitq merge-base "$head" "$c") || base=$head
        add_crossing_merge "$base" "$head" "$c"
      done ;;
    rebase)
      split_args '--onto|-s|--strategy|-X|--strategy-option|-x|--exec'
      has_opt '--continue|--abort|--skip|--quit|--edit-todo|--show-current-patch' && return 0
      head=$(head_or_empty)
      # Rebasing checks out its base, then the branch it names, before replaying.
      if t=$(opt_val '--onto'); then :; elif [ "${#pos[@]}" -gt 0 ]; then t=${pos[0]}; elif has_opt '--root'; then t=$EMPTY_TREE; else t='@{upstream}'; fi
      if [ "$t" = "$EMPTY_TREE" ]; then add_crossing "$head" "$t"; else c=$(commit_of "$t") && [ -n "$c" ] && add_crossing "$head" "$c"; fi
      if [ "${#pos[@]}" -gt 1 ]; then c=$(commit_of "${pos[1]}") && [ -n "$c" ] && add_crossing "$head" "$c"; fi ;;
    reset)
      split_args '--pathspec-from-file'
      has_opt '--hard|--merge|--keep' || return 0
      if has_opt '--hard'; then lost_here; lost=$(dirty); fi
      t=HEAD
      [ "${#pos[@]}" -gt 0 ] && t=${pos[0]}
      c=$(commit_of "$t") && [ -n "$c" ] && add_crossing "$c" ;;
    stash)
      case "${args[0]:-}" in drop|clear) lost_here ;; esac
      case "${args[0]:-}" in
        drop)
          e='stash@{0}'
          for a in "${args[@]:1}"; do case "$a" in -*) ;; *) e=$a ;; esac; done
          [[ "$e" =~ ^[0-9]+$ ]] && e="stash@{$e}"
          # A SHA isn't a stash entry, and git refuses it; an entry is checked as it is now.
          c=$(gitq rev-parse -q --verify "$e") || return 0
          # The session's own scratch entry, tagged with its worktree's folder name.
          # Its message follows git's "On <branch>: " (a branch name has no colon).
          s=$(gitq log -1 --format=%s "$c")
          d=$(own_folder) && [ -n "$d" ] && [[ "$s" == "On "*": "* && "${s#*: }" == "scratch:$d:"* ]] && return 0
          entries=$c ;;
        clear) entries=$(gitq stash list --format=%H) ;;
        *) return 0 ;;
      esac
      n=0
      for e in $entries; do
        n=$((n + 1))
        stash_applied "$e" || deny "This git stash ${args[0]} would drop a stash entry ($(gitq log -1 --format='%h %s' "$e")) whose changes the working tree doesn't hold, so it's refused (guard-bash check 8). The stash is shared by every worktree of this repo, so it may be another session's. Apply it first (git stash apply <sha>) and drop only that entry, or ask your parent. To park your own throwaway changes, $park_scratch; the folder name of the worktree you work in is $(own_folder)."
      done
      return 0 ;;
  esac
  lost=$(printf '%s\n' "$lost" | grep -v '^$' | head -5 | tr '\n' ' ')
  [ -z "$lost" ] || deny "This git $sub would discard uncommitted changes in ${lost% }, which no commit holds, so it's refused (guard-bash check 8). $keep_work"
  [ "$sandbox_off" = true ] && return 0
  crossing=$(printf '%s\n' "$crossing" | grep -v '^$' | sort -u | head -5 | tr '\n' ' ')
  [ -z "$crossing" ] || deny "This git $sub changes files Claude Code protects inside the sandbox (${crossing% }), so git would stop halfway and leave them at the old content (guard-bash check 7). Re-run the same command with the sandbox off (dangerouslyDisableSandbox: true), or ask Alex."
}

# ---- Forge checks ----

# 9. --admin skips the required checks, so in an h3ckman repo it's only for a docs-only squash
#    merge: every changed file is a .md file or under docs/. The PR is the word right after
#    merge (gh pr -R x merge <N> too), a number or a PR URL, and --admin=<anything> counts.
check_admin() {
  local pr='' repo='' merge=0 i files code
  [ "${w[1]:-}" = pr ] && [[ " ${w[*]} " =~ \ --admin(=[^ ]*)?\  ]] || return 0
  for ((i = 2; i < ${#w[@]}; i++)); do
    case "${w[$i]}" in
      -R|--repo) repo=${w[$((i + 1))]:-}; i=$((i + 1)) ;;
      --repo=*) repo=${w[$i]#--repo=} ;;
      -R?*) repo=${w[$i]#-R} ;;
      merge) [ "$merge" = 1 ] || { merge=1; pr=${w[$((i + 1))]:-}; } ;;
      -*) ;;
      *) [ "$merge" = 1 ] || return 0 ;;
    esac
  done
  [ "$merge" = 1 ] || return 0
  if [[ "$pr" =~ ^https?://[^/]+/([^/]+/[^/]+)/pull/([0-9]+)/?$ ]]; then
    [ -n "$repo" ] || repo=${BASH_REMATCH[1]}
    pr=${BASH_REMATCH[2]}
  fi
  [ -n "$repo" ] || repo=$(printf '%s\n' "$cmd" | sed -nE 's/(^|.*[[:space:];&|(])GH_REPO=([^[:space:];&|)]+).*/\2/p' | tail -1)
  if [ -n "$repo" ]; then
    [[ "$repo" =~ (^|/)[Hh]3[Cc][Kk][Mm][Aa][Nn]/ ]] || return 0
  elif [ "$moved" = 1 ]; then
    deny "An --admin merge after a cd must name its repo: gh pr merge <N> --repo <owner/repo> --admin --squash. The hook reads the PR's changed files from that repo, not from the folder it runs in."
  else
    base_dir=$PWD
    h3ckman_origin || return 0
  fi
  [[ "$pr" =~ ^[0-9]+$ ]] || deny "An --admin merge must name the PR number right after gh pr merge: gh pr merge <N> --admin --squash. The hook looks that PR up on GitHub."
  [[ " ${w[*]} " =~ \ (--squash|-s)\  ]] || deny "An --admin merge is a squash merge: gh pr merge <N> --admin --squash."
  files=$(gh_run pr view "$pr" ${repo:+-R "$repo"} --json files --jq '.files[].path')
  [ -n "$files" ] || deny "Couldn't read the PR's changed files in time to check that it's docs-only (gh pr view $pr --json files). --admin skips CI, so merge with gh pr merge <N> --auto --squash --match-head-commit <the SHA you reviewed>."
  code=$(printf '%s\n' "$files" | grep -vE '\.md$|(^|/)docs/' | head -3 | tr '\n' ' ')
  [ -z "$code" ] || deny "--admin skips CI, so it's only for docs-only PRs (.md files and anything under docs/). This PR also changes ${code% }. Use: gh pr merge <N> --auto --squash --match-head-commit <the SHA you reviewed>."
}

scan "$cmd"
exit 0
