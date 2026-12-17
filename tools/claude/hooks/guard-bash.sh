#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Claude Code PreToolUse hook for Bash (h3ckman/forge#128), installed at
# ~/.claude/hooks/guard-bash.sh by tools/claude/install.sh.
# Turns twelve mistakes that have happened or that a review found into an instant, explained denial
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
#   8. git --config-env, or git -c with a key check 9 doesn't allow, among git's options before
#      the subcommand (git --no-pager -c ..., git --git-dir=x -c ...): they set config keys for one
#      command, past check 9. git -c user.name=x -c user.email=y commit passes.
#   9. git config writes, in any scope, to any key but a short list (user.name, pull.rebase,
#      branch.<name>.merge...), and git config --edit. Reads pass.
#   10. git clone -c/--config, and git clone or git init --template, abbreviations (--conf,
#      --templ=) and clusters (-qc) included: they set keys or install hooks the command runs.
#   11. Pushes the fragment's asks can't see: a force push spelled as a short-option cluster
#      with f (-uf, -fu), and a remote branch delete spelled as a :<branch> refspec.
#   12. A forced git worktree remove (plain or git -C) that would lose commits no remote has,
#      unless each is in a merged PR: push them, or get the parent's call.
#  Checks 8 to 11 find git wherever it runs: at a command's start, and after if, then, !, time,
#  nice, nohup, timeout, xargs, find -exec and the like. Checks 4 and 6 find gh the same way.
#  Checks 3, 4 and 6 to 11 read quoted text only where it runs (see gcmd below): a guarded
#  command mentioned in a grep pattern, a commit message or a heredoc fed to cat passes.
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
raw=$cmd
# One line for every check: a backslash line break and a tab become a space, and a newline, which
# separates commands, becomes "; ", so a flag on a continued line or after a tab is still seen.
cmd=$(printf '%s' "$cmd" | perl -0777 -pe 's/\\\n/ /g; s/\t/ /g; s/\n/; /g')
if [ -n "$cwd" ]; then cd "$cwd" 2>/dev/null || true; fi

# The text checks 3, 4 and 6 to 11 read (gcmd): the command line as one line, quotes and
# backslashes deleted, so a quoted git, -c or --merge still shows, and so does the body of
# bash -c or eval. One exception keeps quoted mentions from being refused: a command on a short
# list that never runs its arguments (grep, rg, echo, printf, test, jq, sed without an e command,
# gh, track.py, and git commit, log, show, tag and the like) has each quoted piece that holds a
# space or a shell metacharacter replaced by _, and its heredoc body dropped. Text that runs keeps
# being checked: such a command piped into anything but a plain filter, a double-quoted piece or
# an unquoted heredoc holding $( or a backtick, $(...), ${...}, backticks and <(...) themselves,
# and any quoted piece holding a quote, $(, ${ or a backtick. And it happens only on a line of
# plain commands: every command is on the inert list or a short list of others (cd, cp, mkdir,
# git, gh, perl or python3 with a file...), nothing is assigned, no word holds a substitution
# or ${...}, and nothing is piped into anything but a plain filter. Any other line (one with a
# shell, eval, xargs, trap, a loop, a function, PATH=...) is read the old way throughout, and
# so is a line the tokenizer can't parse. A comment's quotes open nothing, as in the shell, but its text is
# still checked.
read -r -d '' scrub_pl <<'PERL' || true
use strict; use warnings;
my $s = do { local $/; <STDIN> }; $s = '' unless defined $s;
my $n = length $s;
my %INERT = map { $_ => 1 } qw(grep egrep fgrep rg echo printf test [ [[ jq cat head tail wc cut tr ls uniq true false : sed gh git track.py);
my %FILTER = map { $_ => 1 } qw(grep egrep fgrep rg sed jq cat head tail wc sort uniq cut tr tee column nl fold comm paste fmt diff);
my %SHELL = map { $_ => 1 } qw(bash sh zsh dash ksh fish csh tcsh eval xargs parallel sudo su doas osascript);
my %RUNNER = (%SHELL, map { $_ => 1 } qw(source . exec alias hash enable builtin function));
my %KEYWORD = map { $_ => 1 } qw(if then else elif do while until ! { } time);
my %GIT_INERT = map { $_ => 1 } qw(commit log show tag diff stash status add rm mv restore branch describe blame shortlog rev-parse rev-list ls-files ls-tree cat-file for-each-ref merge-base check-ignore notes reflog switch);
my %GH_RUNS = map { $_ => 1 } qw(alias extension ext codespace cs config);
sub old { my $t = shift; $t =~ s/\\\n/ /g; $t =~ s/\t/ /g; $t =~ s/\n/; /g; $t =~ tr/'"\\//d; return $t; }
sub fallback { my $t = old($s); $t =~ s/ +/ /g; print $t; exit 0; }
# A function definition can give an inert name to anything: read the line the old way.
fallback() if $s =~ /(^|[\s;&|({])function\s/ || $s =~ /[\w.:+-]\s*\(\s*\)/;
sub dq_end {  # index of the " that closes a double-quoted string starting at $_[0]; runs: $( or `
  my ($i, $runs) = (shift, 0);
  while ($i < $n) {
    my $c = substr($s, $i, 1);
    if ($c eq "\\") { $i += 2; next; }
    return ($i, $runs) if $c eq '"';
    if ($c eq '$' && substr($s, $i + 1, 1) eq '(') { $i = paren_end($i + 1) + 1; $runs = 1; next; }
    if ($c eq '$' && substr($s, $i + 1, 1) eq '{') { $i = brace_end($i + 1) + 1; $runs = 1; next; }
    if ($c eq '`') { $i = tick_end($i) + 1; $runs = 1; next; }
    $i++;
  }
  die "open quote\n";
}
sub brace_end {  # index of the } matching the { at $_[0]; quotes nest inside ${...}
  my ($i, $depth) = (shift, 0);
  while ($i < $n) {
    my $c = substr($s, $i, 1);
    if ($c eq "\\") { $i += 2; next; }
    if ($c eq "'") { my $j = index($s, "'", $i + 1); die "open quote\n" if $j < 0; $i = $j + 1; next; }
    if ($c eq '"') { ($i) = dq_end($i + 1); $i++; next; }
    if ($c eq '`') { $i = tick_end($i) + 1; next; }
    if ($c eq '$' && substr($s, $i + 1, 1) eq '(') { $i = paren_end($i + 1) + 1; next; }
    $depth++ if $c eq '{';
    if ($c eq '}') { $depth--; return $i if $depth == 0; }
    $i++;
  }
  die "open brace\n";
}
sub tick_end { my $i = shift() + 1; while ($i < $n) { my $c = substr($s, $i, 1); return $i if $c eq '`'; $i += $c eq "\\" ? 2 : 1; } die "open backtick\n"; }
sub paren_end {  # index of the ) matching the ( at $_[0]
  my ($i, $depth) = (shift, 0);
  while ($i < $n) {
    my $c = substr($s, $i, 1);
    if ($c eq "\\") { $i += 2; next; }
    if ($c eq "'") { my $j = index($s, "'", $i + 1); die "open quote\n" if $j < 0; $i = $j + 1; next; }
    if ($c eq '"') { ($i) = dq_end($i + 1); $i++; next; }
    if ($c eq '`') { $i = tick_end($i) + 1; next; }
    $depth++ if $c eq '(';
    if ($c eq ')') { $depth--; return $i if $depth == 0; }
    $i++;
  }
  die "open paren\n";
}
my (@items, @pending, $word);
my $cur = { t => 'cmd', words => [], hd => [] };
sub addseg { my ($t, $v) = @_; $word //= []; if (@$word && $t eq 'u' && $word->[-1][0] eq 'u') { $word->[-1][1] .= $v } else { push @$word, [$t, $v] } }
sub endword { if (defined $word) { push @{$cur->{words}}, $word; undef $word; } }
sub endcmd { endword(); push @items, $cur if @{$cur->{words}} || @{$cur->{hd}}; $cur = { t => 'cmd', words => [], hd => [] }; }
sub sep { endcmd(); push @items, { t => 'sep', v => shift }; }
eval {
  my $i = 0;
  while ($i < $n) {
    my $c = substr($s, $i, 1);
    my $d = substr($s, $i + 1, 1);
    if ($c eq "\\") { if ($d eq "\n") { $i += 2; next; } addseg('e', $d); $i += 2; next; }
    if ($c eq "'") { my $j = index($s, "'", $i + 1); die "open quote\n" if $j < 0; addseg('s', substr($s, $i + 1, $j - $i - 1)); $i = $j + 1; next; }
    if ($c eq '$' && $d eq "'") {
      my $j = $i + 2; while ($j < $n && substr($s, $j, 1) ne "'") { $j += substr($s, $j, 1) eq "\\" ? 2 : 1; }
      die "open quote\n" if $j >= $n; addseg('s', substr($s, $i + 2, $j - $i - 2)); $i = $j + 1; next;
    }
    if ($c eq '"') { my ($j, $runs) = dq_end($i + 1); addseg($runs ? 'x' : 'd', substr($s, $i + 1, $j - $i - 1)); $i = $j + 1; next; }
    if (($c eq '$' || $c eq '<' || $c eq '>') && $d eq '(') { my $j = paren_end($i + 1); addseg('x', substr($s, $i, $j - $i + 1)); $i = $j + 1; next; }
    if ($c eq '$' && $d eq '{') { my $j = brace_end($i + 1); addseg('x', substr($s, $i, $j - $i + 1)); $i = $j + 1; next; }
    if ($c eq '`') { my $j = tick_end($i); addseg('x', substr($s, $i, $j - $i + 1)); $i = $j + 1; next; }
    if ($c eq '#' && !defined $word) {  # a comment: its quotes open nothing, its text stays checked
      my $j = index($s, "\n", $i); $j = $n if $j < 0;
      addseg('c', substr($s, $i, $j - $i)); endword(); $i = $j; next;
    }
    if ($c eq ' ' || $c eq "\t") { endword(); $i++; next; }
    if ($c eq "\n") {
      sep("\n"); $i++;
      for my $h (@pending) {
        my $body = '';
        while ($i < $n) {
          my $e = index($s, "\n", $i); $e = $n if $e < 0;
          my $line = substr($s, $i, $e - $i); $i = $e + 1;
          my $cmp = $line; $cmp =~ s/^\t+// if $h->{strip};
          last if $cmp eq $h->{delim};
          $body .= "$line\n";
        }
        push @{$h->{cmd}{hd}}, { body => $body, quoted => $h->{quoted} };
      }
      @pending = ();
      next;
    }
    if ($c eq ';') { sep(';'); $i += ($d eq ';' || $d eq '&') ? 2 : 1; next; }
    if ($c eq '&') { if ($d eq '&') { sep('&&'); $i += 2; next; } if ($d eq '>') { endword(); addseg('r', '&>'); endword(); $i += 2; next; } sep('&'); $i++; next; }
    if ($c eq '|') { if ($d eq '|') { sep('||'); $i += 2; next; } sep('|'); $i += $d eq '&' ? 2 : 1; next; }
    if ($c eq '(' || $c eq ')') { sep($c); $i++; next; }
    if ($c eq '<' && $d eq '<' && substr($s, $i + 2, 1) ne '<') {
      endword(); $i += 2;
      my $strip = 0; if (substr($s, $i, 1) eq '-') { $strip = 1; $i++; }
      $i++ while $i < $n && substr($s, $i, 1) =~ /[ \t]/;
      my ($delim, $quoted) = ('', 0);
      while ($i < $n) {
        my $e = substr($s, $i, 1);
        last if $e =~ /[\s;&|<>()]/;
        if ($e eq "'" || $e eq '"') { my $j = index($s, $e, $i + 1); die "open quote\n" if $j < 0; $delim .= substr($s, $i + 1, $j - $i - 1); $quoted = 1; $i = $j + 1; next; }
        if ($e eq "\\") { $delim .= substr($s, $i + 1, 1); $quoted = 1; $i += 2; next; }
        $delim .= $e; $i++;
      }
      die "no heredoc delimiter\n" if $delim eq '';
      push @pending, { delim => $delim, strip => $strip, quoted => $quoted, cmd => $cur };
      next;
    }
    if ($c eq '<' || $c eq '>') {
      endword(); my $op = $c; $i++;
      while ($i < $n && substr($s, $i, 1) =~ /[<>&|]/) { $op .= substr($s, $i, 1); $i++; }
      addseg('r', $op); endword(); next;
    }
    addseg('u', $c); $i++;
  }
  endcmd();
  die "open heredoc\n" if @pending;
  1;
} or fallback();
sub text { join '', map { $_->[1] } @{$_[0]} }
sub base { (my $b = shift) =~ s{.*/}{}; $b }
sub sed_runs {  # a sed script with an e command or an s///e flag (GNU sed runs it)
  for my $part (split /[;\n]/, shift) {
    $part =~ s/^\s*(?:(?:\d+|\$|\/(?:[^\/\\]|\\.)*\/)\s*(?:,\s*(?:\d+|\$|\/(?:[^\/\\]|\\.)*\/))?)?\s*!?\s*//;
    return 1 if $part =~ /^e\b/;
    if ($part =~ /^s(.)/) {
      my $q = quotemeta $1;
      return 1 unless $part =~ /^s$q(?:[^\\]|\\.)*?$q(?:[^\\]|\\.)*?$q(\w*)/;
      return 1 if $1 =~ /e/;
    }
  }
  0;
}
my @cmds = grep { $_->{t} eq 'cmd' } @items;
for my $c (@cmds) {  # the command's name, and whether it can run its own arguments
  my @w = @{$c->{words}};
  my $k = 0;
  $k++ while $k < @w && (text($w[$k]) =~ /^[A-Za-z_][A-Za-z0-9_]*(\[[^\]]*\])?\+?=/ || $w[$k][0][0] eq 'r' || $KEYWORD{text($w[$k])});
  $c->{assigns} = grep { text($_) =~ /^[A-Za-z_][A-Za-z0-9_]*(\[[^\]]*\])?\+?=/ } @w[0 .. $k - 1];
  $c->{comment} = !grep { $_->[0][0] ne 'c' } @w;
  $c->{args} = [map { text($_) } @w[$k + 1 .. $#w]] if $k < @w;
  $c->{args} //= [];
  next unless $k < @w;
  my $name = text($w[$k]);
  fallback() if grep { $_->[0] eq 'x' } @{$w[$k]};
  fallback() if $name =~ /^\$/ || $RUNNER{base($name)};
  $c->{name} = base($name);
  # A path only to the system's own tools, or to forge's track.py.
  fallback() if $name =~ m{/} && $name !~ m{^(/usr/bin|/bin|/usr/local/bin|/opt/homebrew/bin)/[^/]+$}
    && $name !~ m{^(~|\$HOME|/Users/[^/]+)/Development/forge/tools/github/track\.py$};
  fallback() if grep { text($_) =~ /^(PATH|path)\+?=/ } @w;
  fallback() if !$INERT{$c->{name}} && grep { $RUNNER{base(text($_))} } @w;
}
sub quiet {  # a command that doesn't run its arguments
  my $c = shift;
  my $nm = $c->{name} // return 0;
  return 0 unless $INERT{$nm};
  my @a = @{$c->{args}};
  return 0 if $nm eq 'printf' && grep { /^-v/ } @a;
  return 0 if $nm eq 'sed' && grep { sed_runs($_) } @a;
  return 0 if $nm eq 'gh' && grep { $GH_RUNS{$_} } @a;
  if ($nm eq 'git') {
    my $j = 0;
    while ($j < @a && $a[$j] =~ /^-/) { $j += ($a[$j] =~ /^(-C|-c|--git-dir|--work-tree|--namespace|--super-prefix|--exec-path)$/) ? 2 : 1; }
    return 0 unless $j < @a && $GIT_INERT{$a[$j]};
  }
  1;
}
# Quoted text is blanked only on a line made of plain commands: every command is on the inert
# list or a short list of others that don't run text they're given (cd, cp, git, gh, perl with a
# file...), no word holds a substitution or ${...}, nothing is assigned (PATH=, functions[x]=),
# and nothing is piped into anything but a plain filter: a line with a pipe anywhere holds only
# inert commands and filters, since a subshell or a newline can carry the pipe on. An option
# that runs a program (sort --compress-program, rg --pre) sends the line to the old way too.
# Any other line is read the old way.
my %PLAIN = map { $_ => 1 } qw(cd mkdir rmdir rm cp mv chmod touch ln sort tee diff comm paste fmt column nl fold sleep pwd basename dirname realpath mktemp date perl python3);
my $piped = 0;
my $has_pipe = grep { $_->{t} eq 'sep' && $_->{v} eq '|' } @items;
for my $x (@items) {
  if ($x->{t} eq 'sep') { $piped = $x->{v} eq '|'; next; }
  next if $x->{comment};
  my $nm = $x->{name};
  fallback() unless defined $nm && ($INERT{$nm} || $PLAIN{$nm}) && !$x->{assigns};
  fallback() if grep { grep { $_->[0] eq 'x' } @$_ } @{$x->{words}};
  fallback() if $has_pipe && !($INERT{$nm} || $FILTER{$nm});
  fallback() if grep { text($_) =~ /^--(compress-program|pre|pre-glob)(=|$)/ } @{$x->{words}};
  fallback() if $piped && !($FILTER{$nm} && !($nm eq 'sed' && grep { sed_runs($_) } @{$x->{args}}));
  $piped = 0;
}
my @pipe;
for my $x (@items, { t => 'sep', v => ';' }) {
  if ($x->{t} eq 'cmd') { push @pipe, $x; next; }
  next if $x->{v} eq '|';
  for my $p (0 .. $#pipe) {
    my $ok = quiet($pipe[$p]);
    for my $q ($p + 1 .. $#pipe) {
      my $nm = $pipe[$q]{name} // '';
      $ok = 0 unless $FILTER{$nm} && !($nm eq 'sed' && grep { sed_runs($_) } @{$pipe[$q]{args}});
    }
    $pipe[$p]{quiet} = $ok;
  }
  @pipe = ();
}
my $out = '';
for my $x (@items) {
  if ($x->{t} eq 'sep') { $out .= $x->{v} eq "\n" ? '; ' : " $x->{v} "; next; }
  my @r;
  for my $w (@{$x->{words}}) {
    push @r, join '', map {
      my ($t, $v) = @$_;
      ($x->{quiet} && ($t eq 's' || $t eq 'd') && $v =~ /[\s;&|()<>]/ && $v !~ /['"`]|\$[({]/) ? '_' : old($v)
    } @$w;
  }
  $out .= join ' ', @r;
  for my $h (@{$x->{hd}}) {
    next if $x->{quiet} && ($h->{quoted} || $h->{body} !~ /\$\(|`/);
    $out .= ' ; ' . old($h->{body});
  }
}
$out =~ tr/'"\\//d;
$out =~ s/\s+/ /g; $out =~ s/^ //; $out =~ s/ $//;
print $out;
PERL
gcmd=$(printf '%s' "$raw" | perl -e "$scrub_pl" 2>/dev/null) \
  || gcmd=$(tr -d "'\"\\\\" <<<"$cmd" | tr -s ' ')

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
#    bash, sh and the rest count only as whole words, so deleting scratch files (rm a.sh
#    /tmp/claude-501/b.sh, trash /tmp/x.sh) passes.
# The $ in these patterns is for grep, not the shell.
# shellcheck disable=SC2016
scratch='["'"'"']?((~|\$HOME|\$\{HOME\}|/Users/[^/ ]+)/Library/Caches/|(/private)?/tmp/|\$\{?TMPDIR\}?/|(/private)?/var/folders/)[^ ;&|"'"'"']*\.(sh|zsh|bash|py|rb|js)([^A-Za-z0-9_]|$)'
runs='(^|[;&|(]|&&|\|\|)[[:space:]]*|(^|[[:space:];&|({!/`"'"'"'])(bash|sh|zsh|python3?|source|exec|\.)[[:space:]]+|(^|[;&|( ])[A-Za-z_][A-Za-z0-9_]*='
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

# git as a word wherever it runs, and its own options before the subcommand, -c <key=value>
# included (gitat): checks 3 and 8 to 11 find the subcommand past them.
gitopt='(-C|-c|--git-dir|--work-tree|--namespace|--super-prefix|--exec-path)[[:space:]]+[^[:space:]-][^[:space:]]*|-[^[:space:]]+'
gitat="(^|[[:space:];&|({\`])([^[:space:];&|]*/)?git([[:space:]]+($gitopt))*[[:space:]]+"

# 3. git push from a worktree, and branch names (h3ckman repos only).
seg=$(grep -oE "${gitat}push([[:space:]][^;&|)]*)?" <<<"$gcmd" | head -1 | sed -E "s#^${gitat}#git #")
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
#    Checks 4 and 6 read gcmd, like checks 7 to 11, and find gh as a word wherever it runs
#    (command gh, /usr/bin/gh, GH_REPO=x gh); check 4 counts --merge=true, --rebase=true and
#    short clusters with m or r (-dm).
merge_seg=$(grep -oE '(^|[[:space:];&|({`])([^[:space:];&|]*/)?gh pr merge[^;&|)]*' <<<"$gcmd" | head -1 | sed -E 's/^[[:space:];&|({`]//')
# A GH_REPO=owner/repo setting names the repo as --repo does, and a cd or pushd before the merge
# means the folder the hook runs in may not be the PR's repo.
gh_repo=$(grep -oE '(^|[[:space:];&|(])GH_REPO=[^[:space:];&|)]*' <<<"$gcmd" | tail -1 | sed -E 's/^.*GH_REPO=//')
moved=0
grep -qE '(^|[;&|({] *)((command|builtin) +)?(cd|pushd)( |$)' <<<"${gcmd%%gh pr merge*}" && moved=1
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
  if [ "${#repo_flag[@]}" -eq 0 ] && [ -n "$gh_repo" ]; then
    repo_flag=(-R "$gh_repo"); repo=$gh_repo
  fi
  [[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || repo=
  view=(pr view "$pr" ${repo_flag[@]+"${repo_flag[@]}"})
fi
# An h3ckman repo: the command names one, the folder's origin is one, or a cd leaves it unknown.
merge_h3ckman() {
  is_h3ckman "$merge_seg" || [[ "$gh_repo" =~ ^([^/]+/)?h3ckman/ ]] \
    || { [ "$moved" = 1 ] && [ "${#repo_flag[@]}" -eq 0 ]; }
}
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
if [ -n "$merge_seg" ] && merge_h3ckman; then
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
if [ -n "$merge_seg" ] && merge_h3ckman && grep -qE '(^| )--admin( |$)' <<<"$merge_seg"; then
  pr_is_clear || deny "$unclear_pr"
  if [ "$moved" = 1 ] && [ "${#repo_flag[@]}" -eq 0 ]; then
    deny "An --admin merge after a cd must name its repo: gh pr merge <N> --repo <owner/repo> --admin --squash. The hook reads the PR's changed files from that repo, not from the folder it runs in."
  fi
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
#    Checks 7 to 11 read gcmd, so nothing quoted is hidden where it runs: 'git', g'it', git "-c"
#    and the body of bash -c or eval all show. A quoted mention in the text of a command that
#    doesn't run it (a commit message, a grep pattern, a gh --body) passes.
# env's options; those that take a value (-u NAME, -C DIR) are skipped with it. -S takes the
# rest of the line as the command, so what follows it is checked as one.
envopts='(([[:space:]]+(-u|-C|--unset|--chdir)[[:space:]]+[^[:space:]]+)|([[:space:]]+-[^[:space:]]*))*'
setters='(export|declare|typeset|local)([[:space:]]+-[^[:space:]]*)*'
shells='([^[:space:];&|]*/)?(bash|sh|zsh|dash|ksh)([[:space:]]+-[^[:space:]]*)*'
boundary='(^|[;&|({`]|&&|\|\||\$\()[[:space:]]*'
vars='([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*'
assign="${boundary}((env${envopts}|eval|${setters}|${shells})[[:space:]]+)?${vars}"
runs_git='(^|[[:space:];&|(/])git([[:space:]]|$)'
if grep -qE "${assign}GIT_CONFIG[A-Za-z0-9_]*=" <<<"$gcmd" \
   || grep -qE "${boundary}${setters}[[:space:]]+${vars}GIT_[A-Za-z0-9_]*=" <<<"$gcmd" \
   || { grep -qE "${assign}GIT_[A-Za-z0-9_]*=" <<<"$gcmd" && grep -qE "$runs_git" <<<"$gcmd"; }; then
  deny "Don't set GIT_* variables for a command: they set config keys or programs git runs (GIT_CONFIG_*, GIT_SSH_COMMAND, GIT_EXTERNAL_DIFF, GIT_PAGER, GIT_EDITOR, GIT_ASKPASS), and so get past the git config check. This refusal holds whether or not the sandbox is on, so there's no way around it: rewrite the command without the variable (for example --no-pager instead of GIT_PAGER=cat), or ask Alex. A quoted mention counts too: reword it, or commit from a file with git commit -F <file>."
fi

# 8. git -c or --config-env among git's own options, before the subcommand, also after other
#    options (--no-pager, --git-dir=x, -C x). -c may set only the keys check 9 lets a session
#    write (git -c user.name=x -c user.email=y commit); --config-env is always refused. Checks 8
#    to 11 find git as a word wherever it runs (gitat), not only at a command's start, so if,
#    then, !, time, nice, nohup, timeout, xargs and find -exec don't hide it.
allowed_key() {  # $1 = a config key, lowercased
  [[ "$1" =~ ^(user\.(name|email)|pull\.(rebase|ff)|push\.(default|autosetupremote)|init\.defaultbranch|core\.autocrlf|fetch\.prune)$ ]] \
    || [[ "$1" =~ ^branch\..+\.(remote|merge)$ ]]
}
# Each key a -c among git's options sets, one per line; ! for --config-env or a -c with no value.
# From the first such -c on, every -c and --config-env to the end of the line counts. And each
# -c in the command as typed must be followed by a plain key=value (letters, digits, . _ @ + -):
# a quoted or escaped value (user.name="a b", a\ b, a\;) could hide the subcommand or a later -c.
# shellcheck disable=SC2016
c_keys=$(RAW=$raw perl -ne '
  while (/(?:^|[\s;&|({`])(?:[^\s;&|]*\/)?git(?=\s|$)/g) {
    my $at = pos;
    my ($rest) = substr($_, $at) =~ /^([^;&|)]*)/;
    my @w = split " ", $rest;
    for (my $j = 0; $j < @w; $j++) {
      my $a = $w[$j];
      if ($a =~ /^(-C|--git-dir|--work-tree|--namespace|--super-prefix|--exec-path)$/) { $j++; next; }
      if ($a eq "-c" || $a =~ /^--config-env/) {
        my @all = split " ", substr($_, $at);
        for (my $k = 0; $k < @all; $k++) {
          if ($all[$k] eq "-c") { my $v = $all[++$k]; if (defined $v) { my ($key) = $v =~ /^([^=]*)/; print "$key\n"; } else { print "!\n"; } }
          print "!\n" if $all[$k] =~ /^--config-env/;
        }
        while ($ENV{RAW} =~ /(?:^|[\s;&|(`\x27"])-c(?=[\s\x27"\\]|$)[ \t]*(\S*)/g) {
          print "!\n" unless $1 =~ /^[A-Za-z][A-Za-z0-9._-]*=[A-Za-z0-9._@+-]*$/;
        }
        exit;
      }
      next if $a =~ /^-/;
      last;
    }
  }' <<<"$gcmd")
while IFS= read -r k; do
  [ -n "$k" ] || continue
  if [ "$k" = '!' ] || ! allowed_key "$(tr '[:upper:]' '[:lower:]' <<<"$k")"; then
    deny "Don't pass -c or --config-env to git, except -c with a plain key=value (no quotes, backslashes or spaces) for a key sessions may write (user.name, user.email and the others check 9 lists): the rest set config keys for the command, some of which run code. This refusal holds whether or not the sandbox is on, so there's no way around it: rewrite the command without -c (for example --no-pager instead of -c core.pager=cat), or ask Alex. A quoted mention in a command that runs it counts too: reword it, or commit from a file with git commit -F <file>."
  fi
done <<<"$c_keys"

# 9. git config writes, in any scope, to any key but a short list a session may set: user.name,
#    user.email, pull.rebase, pull.ff, push.default, push.autoSetupRemote, init.defaultBranch,
#    branch.<name>.remote, branch.<name>.merge, core.autocrlf and fetch.prune. Many other keys make
#    git run a program, and no list of those is complete. --unset, --unset-all and config unset
#    are writes; --rename-section and --remove-section are always refused. Reads pass. It fails
#    closed: --edit, an option it doesn't know (or an abbreviation), and a key it can't parse are
#    refused. Like checks 7 and 8, it reads gcmd.
config_refused="Sessions may write only these git config keys: user.name, user.email, pull.rebase, pull.ff, push.default, push.autoSetupRemote, init.defaultBranch, branch.<name>.remote, branch.<name>.merge, core.autocrlf and fetch.prune. Any other write (unset and section renames or removals included), git config --edit and forms the hook doesn't know are refused, since many keys make git run a program. Reads (--get, --list, a key alone) are fine. This refusal holds whether or not the sandbox is on: ask Alex to set this key."
config_segs=$(grep -oE "${gitat}config([[:space:]][^;&|)]*)?" <<<"$gcmd")
while IFS= read -r seg; do
  [ -n "$seg" ] || continue
  read -ra w <<<"${seg#[;&|(\{\`]}"
  # Past git and its own options to the word config.
  j=0
  while [ "$j" -lt "${#w[@]}" ] && ! [[ "${w[$j]}" =~ (^|/)git$ ]]; do j=$((j + 1)); done
  j=$((j + 1))
  while [ "$j" -lt "${#w[@]}" ] && [ "${w[$j]}" != config ]; do
    case "${w[$j]}" in
      -C|-c|--git-dir|--work-tree|--namespace|--super-prefix|--exec-path) j=$((j + 2)) ;;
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
    # A key alone is a read, unless xargs may append a value to it.
    [ "${#keys[@]}" -eq 1 ] && ! grep -qE "(^|[[:space:];&|(])xargs([[:space:]]|\$)" <<<"$gcmd" && continue
    mode="write"
  fi
  [ "$mode" = section ] && deny "$config_refused"
  [ "${#keys[@]}" -gt 0 ] || deny "$config_refused"
  key=$(tr "[:upper:]" "[:lower:]" <<<"${keys[0]}")
  allowed_key "$key" || deny "$config_refused"
done <<<"$config_segs"

# 10. git clone -c/--config sets config keys in the new repo, and a --template (clone or init)
#     copies hooks into it that the command itself then runs. git takes unique abbreviations of
#     long options (--conf, --templ=) and clusters of short ones (-qc), so those count too.
if grep -qE "${gitat}clone([[:space:]][^;&|)]*)?[[:space:]](--con[a-z-]*|-[A-Za-z]*c[^[:space:]]*)([[:space:]]|=|\$)" <<<"$gcmd" \
   || grep -qE "${gitat}(clone|init)([[:space:]][^;&|)]*)?[[:space:]]--te[a-z-]*([[:space:]]|=|\$)" <<<"$gcmd"; then
  deny "Don't pass -c/--config to git clone, or --template to git clone or git init: they set config keys or install hooks that the command runs. Clone or init plainly, then set only the keys sessions may set (check 9). This refusal holds whether or not the sandbox is on: ask Alex if you need more."
fi

# 11. Pushes the fragment's asks can't see: a force push spelled as a cluster of short options
#     with f in it (-uf, -fu, -vf), and a remote branch delete spelled as a :<branch> refspec
#     (an ask on `git push * :*` would match every push). Plain -f, --force, +refspec and
#     --delete stay asks, so Alex can approve one; --force-with-lease and --force-if-includes pass.
push_segs=$(grep -oE "${gitat}push([[:space:]][^;&|)]*)?" <<<"$gcmd")
while IFS= read -r seg; do
  [ -n "$seg" ] || continue
  read -ra w <<<"${seg#[;&|(\{\`]}"
  past=0
  for a in "${w[@]}"; do
    if [ "$past" = 0 ]; then
      [ "$a" = push ] && past=1
      continue
    fi
    if [[ "$a" =~ ^-[A-Za-z]*f[A-Za-z]*$ ]] && [ "$a" != -f ]; then
      deny "Write a force push as --force (or -f) on its own, not in a cluster like -uf, so Alex can approve it: the ask on force pushes can't see a cluster. Better still, push a new commit, or use --force-with-lease on your own branch."
    fi
    if [[ "$a" =~ ^\+?:.+ ]]; then
      deny "Delete a remote branch with git push <remote> --delete <branch>, which asks Alex: the ask can't see a :<branch> refspec."
    fi
  done
done <<<"$push_segs"

# 12. A forced git worktree remove (--force, -f, plain or git -C <repo>) that would lose commits
#     no remote has: the worktree's HEAD --not --remotes. A commit counts as kept when it is the
#     head of a merged PR in that repo, or an ancestor of one (gh pr list --state merged --search
#     <sha>). If gh can't answer in time, or the worktree can't be found, the removal is refused.
wt_segs=$(grep -oE "${gitat}worktree[[:space:]]+remove([[:space:]][^;&|)]*)?" <<<"$gcmd")
wt_moved=0
grep -qE '(^|[;&|({] *)((command|builtin) +)?(cd|pushd)( |$)' <<<"${gcmd%%worktree remove*}" && wt_moved=1
while IFS= read -r seg; do
  [ -n "$seg" ] || continue
  read -ra w <<<"${seg#[;&|(\{\`]}"
  base_dir=$PWD
  named_dir=0
  j=0
  while [ "$j" -lt "${#w[@]}" ] && ! [[ "${w[$j]}" =~ (^|/)git$ ]]; do j=$((j + 1)); done
  j=$((j + 1))
  while [ "$j" -lt "${#w[@]}" ] && [ "${w[$j]}" != worktree ]; do
    case "${w[$j]}" in
      -C)
        d=${w[$((j + 1))]:-}; d=${d/#\~/$HOME}
        if [[ "$d" == /* ]]; then base_dir=$d; else base_dir=$base_dir/$d; fi
        named_dir=1; j=$((j + 2)) ;;
      -c|--git-dir|--work-tree|--namespace|--super-prefix|--exec-path) j=$((j + 2)) ;;
      *) j=$((j + 1)) ;;
    esac
  done
  force=0
  path=
  for a in "${w[@]:$((j + 2))}"; do
    case "$a" in
      --f*|-f*) force=1 ;;
      -*) ;;
      *) [ -n "$path" ] || path=$a ;;
    esac
  done
  [ "$force" = 1 ] || continue
  wt_refused="This forced git worktree remove would lose work, so it's refused (guard-bash check 12)."
  [ -n "$path" ] || deny "$wt_refused It names no worktree."
  p=${path/#\~/$HOME}
  if [[ "$p" != /* ]]; then
    [ "$wt_moved" = 1 ] && [ "$named_dir" = 0 ] && deny "$wt_refused After a cd, name the worktree by its full path, so the hook checks the one git removes."
    p=$base_dir/$p
  fi
  wt=$(git -C "$p" rev-parse --show-toplevel 2>/dev/null)
  if [ -z "$wt" ]; then
    # A worktree named by the end of its path, as git allows.
    wt=$(git -C "$base_dir" worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p' \
      | awk -v n="$path" '{ k = length($0) - length(n); if (k >= 0 && substr($0, k + 1) == n && (k == 0 || substr($0, k, 1) == "/")) { print; exit } }')
  fi
  if [ -z "$wt" ] || [ ! -d "$wt" ]; then
    deny "$wt_refused Couldn't find the worktree '$path' to check it for unpushed commits."
  fi
  if ! unpushed=$(git -C "$wt" log --format=%H HEAD --not --remotes 2>/dev/null); then
    deny "$wt_refused Couldn't read the worktree's commits (git -C $wt log HEAD --not --remotes)."
  fi
  [ -n "$unpushed" ] || continue
  if [ "$(wc -l <<<"$unpushed")" -gt 30 ]; then
    deny "$wt_refused It has more than 30 commits on no remote. Push them (git push origin HEAD:refs/heads/<branch>), or get your parent's call."
  fi
  kept=()
  for sha in $unpushed; do
    if ! found=$(cd "$wt" && perl -e 'alarm shift; exec @ARGV or exit 127' "${GUARD_BASH_GH_TIMEOUT:-10}" \
        "${GUARD_BASH_GH:-gh}" pr list --state merged --search "$sha" --json headRefOid --jq '.[].headRefOid' 2>/dev/null); then
      deny "$wt_refused Couldn't ask GitHub in time whether its commits on no remote are merged PRs (gh pr list --state merged --search <sha>). Push them, or get your parent's call."
    fi
    grep -qx "$sha" <<<"$found" && kept+=("^$sha")
  done
  left=$(git -C "$wt" log --format='%h %s' HEAD ${kept[@]+"${kept[@]}"} --not --remotes 2>/dev/null | head -5 | tr '\n' ';')
  if [ -n "$left" ]; then
    deny "$wt_refused These commits are on no remote and in no merged PR: ${left%;}. Push them (git push origin HEAD:refs/heads/<branch>), or get your parent's call."
  fi
done <<<"$wt_segs"

exit 0
