#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Installs forge's Claude Code kit for this user: the settings fragment and guard-bash, which runs
# for every Bash command in every folder (D-65), and until the switch-over the hooks, rules, agents
# and skills; and turns on the git hooks in every Forge repo beside forge (h3ckman/forge#128, D-64,
# D-66). Guide: docs/guides/claude-config.md.
#
# Usage: tools/claude/install.sh [--release kit-vX.Y.Z] [--yes]
#        tools/claude/install.sh --check
#        tools/claude/install.sh --managed [--undo] [--release kit-vX.Y.Z] [--yes]
#        tools/claude/install.sh --switch-over [--dry-run] [--yes]
#   (default)      show a diff of every file that changes, ask, back up what's there to
#                  ~/.claude/backups/<time>/, copy, merge the settings fragment and validate it
#                  (restoring the backup if it doesn't parse), record the install in
#                  ~/.claude/kit-install.json, then set core.hooksPath. guard-bash goes in
#                  ~/.claude/hooks/ and is registered in settings.json, unless a managed
#                  registration holds it (--managed), when the user copy and entry are removed.
#   --release <tag>  install that kit release, read from forge's tag, not this checkout, and
#                  record its version. With a managed registration, the root-owned guard-bash is
#                  replaced, with sudo, only when the release changes it.
#   --check        change nothing: report the recorded release and whether a newer one changes the
#                  user part (the fragment and guard-bash); guard-bash's blob against the record;
#                  for a managed registration, that this user can read its file and run its
#                  script; anything installed that differs from what was installed; any fragment
#                  entry missing from settings.json and any retired entry still in it; any repo
#                  without core.hooksPath; and any repo whose kit copies differ from its pin
#                  (.claude/kit.json), or before its first release from tools/claude/check.sh.
#                  Sessions may run this.
#   --managed      register guard-bash in Claude Code's managed settings, which nothing below them
#                  can turn off (D-65): with sudo, write the template managed-settings.json and the
#                  script into /Library/Application Support/ClaudeCode/ (root:wheel, 0644 and
#                  0755), after showing the diff and backing up what's there; the script only
#                  when it changed. Then the user copy and entry are removed, as above.
#   --undo         with --managed: put back the managed file the last --managed replaced, or
#                  with none, remove the file and the script; then register guard-bash for the
#                  user again
#   --switch-over  once every Forge repo's .claude/settings.json registers the hooks
#                  (settings-hooks.json), remove the kit's hooks, rules, agents and skills from
#                  ~/.claude and its hooks from settings.json, after a backup; guard-bash and its
#                  registration stay. It refuses while a repo lacks the block
#   --dry-run      with --switch-over: show what it would remove, and change nothing
#   --yes          don't ask first
# Exit status: 0 when done or nothing differs, 1 when --check finds drift or the install
# fails, 2 on a usage error.
#
# The merge never removes your own settings: arrays become a union that keeps their order, and
# the fragment owns only the hook events it defines. Entries this tool used to install and no
# longer does are listed in `retired` below and removed. Once this checkout's .claude/settings.json
# registers the hooks (after the switch-over), the hooks, rules, agents and skills load from each
# repo's .claude/, so the install merges only the fragment's permissions, sandbox and guard-bash.
# For tests: CLAUDE_INSTALL_HOME replaces ~/.claude, FORGE_REPOS_DIR the folder of the repos,
# CLAUDE_MANAGED_DIR the managed folder (and the template's path to it), CLAUDE_INSTALL_SUDO
# sudo, and CLAUDE_INSTALL_OWNER the owner --check expects of managed files.

set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

check=0
yes=0
switch=0
dry=0
managed_flag=0
undo=0
release=""
version=""
commit=""
usage="usage: $0 [--release kit-vX.Y.Z] [--yes] | --check | --managed [--undo] [--release kit-vX.Y.Z] [--yes] | --switch-over [--dry-run] [--yes]"
args=("$@")
while [ $# -gt 0 ]; do
  case "$1" in
    --check) check=1 ;;
    --yes) yes=1 ;;
    --switch-over) switch=1 ;;
    --dry-run) dry=1 ;;
    --managed) managed_flag=1 ;;
    --undo) undo=1 ;;
    --release) [ $# -ge 2 ] || { echo "$usage" >&2; exit 2; }; release=$2; shift ;;
    --version) [ $# -ge 2 ] || { echo "$usage" >&2; exit 2; }; version=$2; shift ;;  # set by --release
    --commit) [ $# -ge 2 ] || { echo "$usage" >&2; exit 2; }; commit=$2; shift ;;    # set by --release
    -h|--help) sed -n '3,48s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) echo "$usage" >&2; exit 2 ;;
  esac
  shift
done
if { [ "$switch" = 1 ] && [ $((check + managed_flag)) -gt 0 ]; } || { [ "$dry" = 1 ] && [ "$switch" = 0 ]; } \
   || { [ "$check" = 1 ] && [ $((managed_flag + undo)) -gt 0 ]; } || { [ "$undo" = 1 ] && [ "$managed_flag" = 0 ]; } \
   || { [ -n "$release" ] && { [ $((check + switch + undo)) -gt 0 ] || ! [[ $release =~ ^kit-v[0-9]+\.[0-9]+\.[0-9]+$ ]]; }; }; then
  echo "$usage" >&2
  exit 2
fi

command -v jq >/dev/null 2>&1 || { echo "install: jq is needed (brew install jq)" >&2; exit 1; }

src=$(cd "$(dirname "$0")" && pwd)
forge=$(cd "$src/../.." && pwd)
dest=${CLAUDE_INSTALL_HOME:-"$HOME/.claude"}
settings="$dest/settings.json"
record="$dest/kit-install.json"
fragment="$src/settings-fragment.json"
hooks_block="$src/settings-hooks.json"
if [ -n "${FORGE_REPOS_DIR:-}" ]; then
  repos_dir=$FORGE_REPOS_DIR
else
  repos_dir=$(cd "$(git -C "$forge" rev-parse --path-format=absolute --git-common-dir)/../.." && pwd) \
    || { echo "install: can't find the folder of the repos; set FORGE_REPOS_DIR" >&2; exit 1; }
fi
# Matched by the origin's name; sampo-3d's clones may still name ViewportKit or forge-core.
forge_repos="forge forge-ios forge-android SlicerKit sampo-3d ViewportKit forge-core OrcaCore forge-business"
# The repos with the kit's .claude/ copies, whose settings register the hooks after the switch-over.
kit_repos="forge forge-ios forge-android SlicerKit sampo-3d ViewportKit forge-core forge-business"
default_managed="/Library/Application Support/ClaudeCode"
managed_dir=${CLAUDE_MANAGED_DIR:-$default_managed}
managed_file="$managed_dir/managed-settings.json"
managed_guard="$managed_dir/hooks/guard-bash.sh"
sudo=${CLAUDE_INSTALL_SUDO:-sudo}
owner=${CLAUDE_INSTALL_OWNER:-root}

# --release: run the tag's own install.sh from its files, with the version and commit it names.
if [ -n "$release" ]; then
  sha=$(git -C "$forge" rev-parse -q --verify "refs/tags/$release^{commit}") \
    || { echo "install: no tag $release in $forge; run git -C $forge fetch --tags origin" >&2; exit 1; }
  tree=$(mktemp -d "${TMPDIR:-/tmp}/kit-install.XXXXXX") || exit 1
  trap 'rm -rf "$tree"' EXIT
  git -C "$forge" archive "$sha" tools/claude | tar -x -C "$tree" || { echo "install: can't read $release" >&2; exit 1; }
  rest=()
  skip_next=0
  for a in "${args[@]}"; do
    if [ "$skip_next" = 1 ]; then skip_next=0; continue; fi
    case "$a" in --release) skip_next=1 ;; *) rest+=("$a") ;; esac
  done
  FORGE_REPOS_DIR=$repos_dir "$tree/tools/claude/install.sh" ${rest[@]+"${rest[@]}"} --version "${release#kit-v}" --commit "$sha"
  exit $?
fi
if [ -z "$commit" ]; then
  commit=$(git -C "$forge" rev-parse HEAD 2>/dev/null) || commit=unknown
fi

# Entries earlier versions installed, removed from settings.json by the merge.
retired='{
  "permissions": {"allow": ["mcp__ccd_session_mgmt__get_session", "mcp__ccd_session_mgmt__list_sessions",
    "mcp__ccd_session_mgmt__list_events", "mcp__ccd_session_mgmt__get_usage", "mcp__ccd_pr__get_status",
    "mcp__ccd_settings__get_settings"],
    "ask": ["Edit(**/scripts/claude-check.sh)",
    "Bash(git config *)", "Bash(git -c *)", "Bash(git -C * -c *)", "Bash(git worktree remove *)",
    "Bash(git branch -D *)", "Bash(git branch * -D *)", "Bash(git branch -f *)", "Bash(git branch --force *)",
    "Bash(git commit --amend*)", "Bash(git commit * --amend*)", "Bash(git reset --hard*)",
    "Bash(gh * *skip-snapshots*)", "Edit(**/tools/github/**)", "Bash(git push * :*)",
    "Bash(git worktree remove * --force*)", "Bash(git worktree remove --force *)", "Bash(git worktree remove -f *)",
    "Bash(git worktree remove * -f*)", "Bash(git -C * worktree remove *--force*)",
    "Bash(git -C * worktree remove -f *)", "Bash(git -C * worktree remove * -f)"],
    "deny": ["Bash(bash /tmp/*)", "Bash(bash /private/tmp/*)", "Bash(bash /var/folders/*)", "Bash(bash ~/Library/Caches/*)",
    "Bash(sh /tmp/*)", "Bash(sh /private/tmp/*)", "Bash(sh /var/folders/*)", "Bash(sh ~/Library/Caches/*)",
    "Bash(zsh /tmp/*)", "Bash(zsh /private/tmp/*)", "Bash(zsh /var/folders/*)", "Bash(zsh ~/Library/Caches/*)",
    "Bash(git push *:refs/heads/main)", "Bash(git push *:main)", "Bash(git push origin main)",
    "Bash(git push *:refs/heads/main *)", "Bash(git push *:main *)", "Bash(git push origin main *)",
    "Bash(git -C * push *:refs/heads/main)", "Bash(git -C * push *:main)", "Bash(git -C * push origin main)",
    "Bash(git -C * push *:refs/heads/main *)", "Bash(git -C * push *:main *)", "Bash(git -C * push origin main *)"]},
  "sandbox": {"filesystem": {"denyWrite": ["~/Development/**/scripts/claude-check.sh"]}}
}'

# Does a repo's .claude/settings.json hold the block? It owns the hook events it defines, so a
# repo may register other events of its own. repo_hooks <folder>
repo_hooks() {
  jq -e --slurpfile b "$hooks_block" '.hooks as $h | all($b[0].hooks | keys[]; $h[.] == $b[0].hooks[.])' \
    "$1/.claude/settings.json" >/dev/null 2>&1
}
# Does a repo's settings run any hook from its own .claude/hooks/? That is what the switch-over
# leaves behind, whatever this checkout's settings-hooks.json says. repo_runs_hooks <folder>
repo_runs_hooks() {
  jq -e '[.hooks // {} | .[][]?.hooks[]?.command | strings | select(test("CLAUDE_PROJECT_DIR}?\"?/\\.claude/hooks/"))] | length > 0' \
    "$1/.claude/settings.json" >/dev/null 2>&1
}
# The fragment's hook commands other than guard-bash's, which the switch-over takes out of
# settings.json; guard-bash's entry is the fragment's PreToolUse, which stays.
kit_commands=$(jq -c '[.hooks | del(.PreToolUse)[][].hooks[].command]' "$fragment")
blob() { git hash-object --no-filters "$1" 2>/dev/null; }

# A managed registration: the managed file registers guard-bash.
managed=0
if jq -e '[.hooks.PreToolUse[]?.hooks[]?.command | strings | select(test("/hooks/guard-bash\\.sh"))] | length > 0' "$managed_file" >/dev/null 2>&1; then
  managed=1
fi

# The files to install: paths relative to tools/claude and ~/.claude. Before the switch-over, the
# hooks, rules, agents and skills; after it, only guard-bash; with a managed registration, never it.
all_pairs() {
  local f
  for f in "$src"/hooks/*.sh "$src"/rules/*.md "$src"/agents/*.md; do
    printf '%s\n' "${f#"$src"/}"
  done
  (cd "$src" && find skills -type f | sort)
}
pairs() {
  local rel
  while IFS= read -r rel; do
    if [ "$rel" = hooks/guard-bash.sh ]; then
      [ "$managed" = 1 ] || echo "$rel"
    elif [ "$switched" = 0 ]; then
      echo "$rel"
    fi
  done < <(all_pairs)
}

merged_settings() {  # the settings after the merge, on stdout
  local current='{}'
  [ -f "$settings" ] && current=$(cat "$settings")
  jq --argjson f "$(cat "$fragment")" --argjson r "$retired" --argjson switched "$switched" --argjson managed "$managed" '
    def union(a; b): (a // []) + ((b // []) - (a // []));
    def guard: test("/\\.claude/hooks/guard-bash\\.sh");
    .hooks = ((.hooks // {})
              + (if $switched == 1 then {} else ($f.hooks | del(.PreToolUse)) end)
              + (if $managed == 1 then {} else {PreToolUse: $f.hooks.PreToolUse} end))
    # With a managed registration, no user-level guard-bash entry stays.
    | if $managed == 1 then
        .hooks |= (with_entries(.value |= (map(.hooks |= map(select((.command // "") | guard | not)))
                                           | map(select(.hooks | length > 0))))
                   | with_entries(select(.value | length > 0)))
      else . end
    | if .hooks == {} then del(.hooks) else . end
    # An allow entry the fragment lists is never retired: mcp__ccd_pr__set_monitor stays allowed
    # while the other tools of the Claude app keep their prompts (Alex, 2026-12-23).
    | .permissions.allow = union(.permissions.allow; $f.permissions.allow) - (($r.permissions.allow // []) - $f.permissions.allow)
    | .permissions.ask   = union(.permissions.ask;   $f.permissions.ask) - $r.permissions.ask
    | .permissions.deny  = union(.permissions.deny;  $f.permissions.deny) - ($r.permissions.deny // [])
    | .sandbox.filesystem.denyWrite = union(.sandbox.filesystem.denyWrite; $f.sandbox.filesystem.denyWrite) - $r.sandbox.filesystem.denyWrite
    | .sandbox.excludedCommands     = union(.sandbox.excludedCommands;     $f.sandbox.excludedCommands)
  ' <<<"$current"
}

# Each Forge repo beside forge, by its GitHub remote: "<name> <folder>".
forge_repo_dirs() {
  local dir url name
  for dir in "$repos_dir"/*/; do
    dir=${dir%/}
    [ -e "$dir/.git" ] || continue
    url=$(git -C "$dir" remote get-url origin 2>/dev/null) || continue
    case "$url" in *github.com[:/]h3ckman/*) ;; *) continue ;; esac
    name=$(basename "${url%.git}")
    case " $forge_repos " in *" $name "*) printf '%s %s\n' "$name" "$dir" ;; esac
  done
}

# After the switch-over, forge registers the hooks and ~/.claude holds none of the kit but
# guard-bash: this checkout's settings say so, or forge's main checkout's, when this is an older
# worktree or a release's files.
switched=0
if repo_runs_hooks "$forge"; then
  switched=1
else
  while read -r name dir; do
    [ "$name" = forge ] && repo_runs_hooks "$dir" && switched=1
  done < <(forge_repo_dirs)
fi

# The guard-bash this install registers: its path and the script it should hold.
guard_path() { if [ "$managed" = 1 ]; then echo "$managed_guard"; else echo "$dest/hooks/guard-bash.sh"; fi; }

if [ "$check" = 1 ]; then
  drift=0
  say() { echo "$1"; drift=1; }
  # What was installed: the recorded release's files, when this checkout has its tag.
  cmp_src=$src
  rec_version=$(jq -r '.version // empty' "$record" 2>/dev/null)
  if [ ! -f "$record" ]; then
    say "record   no ~/.claude/kit-install.json: install.sh hasn't recorded an install here"
  else
    if [ -n "$rec_version" ]; then installed="kit-v$rec_version"; else installed="a checkout ($(jq -r '.commit' "$record"))"; fi
    echo "kit      installed: $installed, guard-bash registered for the $(jq -r '.registration' "$record")"
    if [ -n "$rec_version" ] && rec_sha=$(git -C "$forge" rev-parse -q --verify "refs/tags/kit-v$rec_version^{commit}"); then
      cmp_tree=$(mktemp -d "${TMPDIR:-/tmp}/kit-check.XXXXXX") || exit 1
      trap 'rm -rf "$cmp_tree"' EXIT
      git -C "$forge" archive "$rec_sha" tools/claude | tar -x -C "$cmp_tree" && cmp_src="$cmp_tree/tools/claude"
    fi
    # A newer release that changes the user part: the fragment or guard-bash.
    newest=$(git -C "$forge" tag -l 'kit-v*' --sort=-v:refname 2>/dev/null | head -1)
    if [ -n "$newest" ] && [ "$newest" != "kit-v$rec_version" ]; then
      if [ "$(git -C "$forge" rev-parse -q --verify "$newest:tools/claude/settings-fragment.json")" != "$(jq -r '.fragment' "$record")" ] \
         || [ "$(git -C "$forge" rev-parse -q --verify "$newest:tools/claude/hooks/guard-bash.sh")" != "$(jq -r '.guard.blob' "$record")" ]; then
        say "newer    $newest changes the user part: run tools/claude/install.sh --release $newest"
      else
        echo "kit      $newest is out; it doesn't change the user part"
      fi
    fi
  fi
  # guard-bash: where it's registered, its blob against the record, and a managed one readable.
  g=$(guard_path)
  if [ ! -f "$g" ] || [ ! -x "$g" ]; then
    say "guard    $g is missing or not executable, so every Bash command is refused"
  elif [ -f "$record" ] && [ "$(blob "$g")" != "$(jq -r '.guard.blob' "$record")" ]; then
    say "guard    $g differs from the one install.sh recorded"
  elif [ -f "$record" ] && [ "$(jq -r '.guard.path' "$record")" != "$g" ]; then
    say "guard    install.sh recorded $(jq -r '.guard.path' "$record"), but guard-bash is registered at $g"
  fi
  if [ -e "$managed_file" ]; then
    if [ ! -r "$managed_file" ] || ! jq empty "$managed_file" 2>/dev/null; then
      say "managed  $managed_file can't be read or doesn't parse; Claude Code skips it, so its guard-bash doesn't run"
    elif [ "$managed" = 1 ]; then
      if ! jq -e '[.hooks.PreToolUse[]?.hooks[]? | select((.command // "") | test("/hooks/guard-bash\\.sh")) | select(.onFailure == "block")] | length > 0' "$managed_file" >/dev/null; then
        say "managed  $managed_file registers guard-bash without \"onFailure\": \"block\""
      fi
      for f in "$managed_file" "$managed_guard"; do
        o=$(stat -c %U "$f" 2>/dev/null || stat -f %Su "$f" 2>/dev/null)
        [ "$o" = "$owner" ] || say "managed  $f is owned by $o, not $owner, so it can be changed without sudo"
      done
      [ -r "$managed_guard" ] || say "managed  $managed_guard can't be read by $(id -un)"
      if jq -e '[.hooks.PreToolUse[]?.hooks[]?.command | strings | select(test("/\\.claude/hooks/guard-bash\\.sh"))] | length > 0' "$settings" >/dev/null 2>&1; then
        say "leftover settings.json registers guard-bash for the user too (install.sh removes it)"
      fi
    fi
  fi
  while IFS= read -r rel; do
    if ! cmp -s "$cmp_src/$rel" "$dest/$rel"; then
      say "differs  ~/.claude/$rel"
    fi
  done < <(pairs)
  while IFS= read -r rel; do
    if [ -e "$dest/$rel" ]; then
      if [ "$rel" = hooks/guard-bash.sh ]; then
        say "leftover ~/.claude/$rel (a managed registration holds guard-bash; install.sh removes it)"
      else
        say "leftover ~/.claude/$rel (install.sh --switch-over removes it)"
      fi
    fi
  done < <(comm -23 <(all_pairs | sort) <(pairs | sort))
  if [ ! -f "$settings" ]; then
    say "missing  ~/.claude/settings.json"
  else
    missing=$(jq -r --argjson f "$(cat "$cmp_src/settings-fragment.json")" --argjson switched "$switched" --argjson managed "$managed" '
      . as $s
      | ([["permissions","allow"], ["permissions","ask"], ["permissions","deny"],
          ["sandbox","filesystem","denyWrite"], ["sandbox","excludedCommands"]][]
         | . as $p
         | ((($f | getpath($p)) // []) - (($s | getpath($p)) // []))[] as $e
         | "\($p | join(".")): \($e)"),
        ($f.hooks | keys[]
         | select(if . == "PreToolUse" then $managed == 0 else $switched == 0 end)
         | select($f.hooks[.] != ($s.hooks[.] // null)) | "hooks.\(.)")
      ' "$settings") || say "invalid  ~/.claude/settings.json"
    while IFS= read -r m; do
      [ -n "$m" ] && say "missing  settings.json $m"
    done <<<"$missing"
    # Retired entries still in the settings: the install would remove them. One the fragment
    # lists isn't retired.
    stale=$(jq -r --argjson r "$retired" --argjson f "$(cat "$cmp_src/settings-fragment.json")" '
      . as $s
      | [["permissions","allow"], ["permissions","ask"], ["permissions","deny"],
         ["sandbox","filesystem","denyWrite"], ["sandbox","excludedCommands"]][]
      | . as $p
      | ((($s | getpath($p)) // []) - ((($s | getpath($p)) // [])
           - ((($r | getpath($p)) // []) - (($f | getpath($p)) // []))))[] as $e
      | "\($p | join(".")): \($e)"
      ' "$settings") || say "invalid  ~/.claude/settings.json"
    while IFS= read -r m; do
      [ -n "$m" ] && say "retired  settings.json $m"
    done <<<"$stale"
    # After the switch-over, the kit's hooks run from the repos, so none but guard-bash stays here.
    if [ "$switched" = 1 ]; then
      left=$(jq -r --argjson k "$kit_commands" '.hooks // {} | .[][]?.hooks[]?.command | select(. as $c | any($k[]; . == $c))' "$settings")
      while IFS= read -r m; do
        [ -n "$m" ] && say "leftover settings.json hook $m (install.sh --switch-over removes it)"
      done <<<"$left"
    fi
  fi
  while read -r name dir; do
    if [ -d "$dir/.githooks" ] && [ "$(git -C "$dir" config core.hooksPath)" != .githooks ]; then
      say "hooks    $name: core.hooksPath isn't .githooks"
    fi
    # A repo's kit copies match its pin; before its first release, its check matches the source.
    if [ -f "$dir/.claude/kit.json" ]; then
      # A pinned link (120000, h3ckman/forge#386) is compared as a link: hash-object would read the
      # file it points at.
      bad=$(jq -r '.files | to_entries[] | [.key, .value.blob, .value.mode, (.value.target // "")] | @tsv' "$dir/.claude/kit.json" 2>/dev/null | while IFS=$'\t' read -r rel b m target; do
        if [ "$m" = 120000 ]; then
          [ -L "$dir/$rel" ] && [ "$(readlink "$dir/$rel")" = "$target" ] || printf ' %s' "$rel"
        else
          [ ! -L "$dir/$rel" ] && [ "$(blob "$dir/$rel")" = "$b" ] || printf ' %s' "$rel"
        fi
      done)
      [ -z "$bad" ] || say "differs  $name: from its pin, kit $(jq -r .version "$dir/.claude/kit.json"):$bad (pull it)"
    elif [ -f "$dir/scripts/check.sh" ] && ! cmp -s "$src/check.sh" "$dir/scripts/check.sh"; then
      say "differs  $name/scripts/check.sh (no kit release here yet; tools/claude/sync-check.sh copies it)"
    fi
    if [ "$switched" = 1 ] && case " $kit_repos " in *" $name "*) true ;; *) false ;; esac && ! repo_hooks "$dir"; then
      say "hooks    $name: .claude/settings.json doesn't register the hooks (a kit release writes them)"
    fi
  done < <(forge_repo_dirs)
  if [ "$drift" = 0 ]; then
    echo "install --check: everything matches"
  else
    echo "install --check: differs; run tools/claude/install.sh from a terminal"
  fi
  exit $drift
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/claude-install.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
jq empty "$fragment" || { echo "install: $fragment doesn't parse" >&2; exit 1; }
if [ -f "$settings" ] && ! jq empty "$settings" 2>/dev/null; then
  echo "install: $settings doesn't parse; fix it first" >&2
  exit 1
fi

confirm() {  # confirm <question>: carry on with --yes or a yes from the terminal, else exit 1
  [ "$yes" = 1 ] && return 0
  if [ ! -t 0 ]; then echo "install: run it in a terminal to confirm, or pass --yes" >&2; exit 1; fi
  printf '%s [y/N] ' "$1"
  read -r answer
  case "$answer" in y|Y|yes) ;; *) echo "install: nothing changed"; exit 1 ;; esac
}
stamp=$(date +%Y-%m-%d-%H%M%S)

# Write a root-owned copy with sudo: put <file> <destination> <mode>
put() {
  "$sudo" mkdir -p "$(dirname "$2")" && "$sudo" cp "$1" "$2.new" && "$sudo" chown root:wheel "$2.new" \
    && "$sudo" chmod "$3" "$2.new" && "$sudo" mv "$2.new" "$2"
}

if [ "$managed_flag" = 1 ] && [ "$undo" = 1 ]; then
  last=$(cat "$dest/backups/managed-last" 2>/dev/null)
  if [ -z "$last" ] || [ ! -d "$last" ]; then
    echo "install --managed --undo: no backup from --managed in $dest/backups; nothing changed" >&2
    exit 1
  fi
  if [ -f "$last/managed-settings.json" ]; then
    echo "install --managed --undo: put back $managed_file from $last"
    diff -u "$managed_file" "$last/managed-settings.json"
  else
    echo "install --managed --undo: there was no managed file before; remove $managed_file and $managed_guard"
  fi
  confirm "Undo the managed registration (with sudo)?"
  if [ -f "$last/managed-settings.json" ]; then
    put "$last/managed-settings.json" "$managed_file" 0644 || { echo "install --managed --undo: writing $managed_file failed" >&2; exit 1; }
    if [ -f "$last/guard-bash.sh" ]; then
      put "$last/guard-bash.sh" "$managed_guard" 0755 || { echo "install --managed --undo: writing $managed_guard failed" >&2; exit 1; }
    else
      "$sudo" rm -f "$managed_guard" || { echo "install --managed --undo: removing $managed_guard failed" >&2; exit 1; }
    fi
  else
    "$sudo" rm -f "$managed_file" "$managed_guard" || { echo "install --managed --undo: removing them failed" >&2; exit 1; }
  fi
  echo "install --managed --undo: done; now registering guard-bash for the user again"
  extra=()
  [ "$yes" = 1 ] && extra+=(--yes)
  [ -n "$version" ] && extra+=(--version "$version" --commit "$commit")
  "$0" ${extra[@]+"${extra[@]}"}
  exit $?
fi

if [ "$managed_flag" = 1 ]; then
  template="$src/managed-settings.json"
  [ -f "$template" ] || { echo "install --managed: $template is missing" >&2; exit 1; }
  # The template names the default folder; a test's folder replaces it.
  jq --arg from "$default_managed" --arg to "$managed_dir" 'walk(if type == "string" then split($from) | join($to) else . end)' \
    "$template" > "$work/template.json" || { echo "install --managed: $template doesn't parse" >&2; exit 1; }
  current='{}'
  if [ -e "$managed_file" ]; then
    current=$(cat "$managed_file") && jq empty <<<"$current" 2>/dev/null \
      || { echo "install --managed: $managed_file can't be read or doesn't parse; fix it first" >&2; exit 1; }
  fi
  # The template's keys win; its PreToolUse groups replace any earlier guard-bash entry, and any
  # other managed hook stays.
  jq --slurpfile t "$work/template.json" '
    . as $c | ($c * ($t[0] | del(.hooks)))
    | .hooks = (($c.hooks // {}) + {PreToolUse: ((($c.hooks.PreToolUse // [])
                 | map(.hooks |= map(select((.command // "") | test("/hooks/guard-bash\\.sh") | not)))
                 | map(select(.hooks | length > 0))) + $t[0].hooks.PreToolUse)})' <<<"$current" > "$work/managed.json" \
    || { echo "install --managed: the merge failed" >&2; exit 1; }
  if ! jq -e '[.hooks.PreToolUse[]?.hooks[]? | select((.command // "") | test("/hooks/guard-bash\\.sh")) | select(.onFailure == "block")] | length == 1' \
       "$work/managed.json" >/dev/null; then
    echo "install --managed: the result doesn't register guard-bash once with \"onFailure\": \"block\"; nothing changed" >&2
    exit 1
  fi
  file_change=0
  script_change=0
  jq -e --slurpfile n "$work/managed.json" '. == $n[0]' "$managed_file" >/dev/null 2>&1 || file_change=1
  cmp -s "$src/hooks/guard-bash.sh" "$managed_guard" || script_change=1
  if [ "$file_change" = 1 ]; then
    if [ -e "$managed_file" ]; then jq -S . "$managed_file" > "$work/before.json"; else : > "$work/before.json"; fi
    jq -S . "$work/managed.json" > "$work/after.json"
    diff -u --label "$managed_file" --label "$managed_file (new, keys sorted)" "$work/before.json" "$work/after.json"
  fi
  if [ "$script_change" = 1 ]; then
    if [ -f "$managed_guard" ]; then diff -u "$managed_guard" "$src/hooks/guard-bash.sh"; else echo "new      $managed_guard"; fi
  fi
  if [ "$file_change" = 1 ] || [ "$script_change" = 1 ]; then
    confirm "Write the managed registration (with sudo)?"
    # The backup the undo puts back; "none" when there was no managed file.
    mkdir -p "$dest/backups" && backup=$(mktemp -d "$dest/backups/$stamp-managed.XXXXXX") \
      && printf '%s\n' "$backup" > "$dest/backups/managed-last" || exit 1
    if [ -e "$managed_file" ]; then
      cp -p "$managed_file" "$backup/managed-settings.json" && { [ ! -f "$managed_guard" ] || cp -p "$managed_guard" "$backup/guard-bash.sh"; } \
        || { echo "install --managed: the backup failed; nothing changed" >&2; exit 1; }
    else
      echo none > "$backup/none"
    fi
    if [ "$script_change" = 1 ]; then
      put "$src/hooks/guard-bash.sh" "$managed_guard" 0755 || { echo "install --managed: writing $managed_guard failed; nothing else changed" >&2; exit 1; }
    fi
    if [ "$file_change" = 1 ]; then
      put "$work/managed.json" "$managed_file" 0644 || { echo "install --managed: writing $managed_file failed; undo with install.sh --managed --undo" >&2; exit 1; }
    fi
    echo "install --managed: done; the earlier state is in $backup (install.sh --managed --undo puts it back)"
  else
    echo "install --managed: the managed registration already matches"
  fi
  managed=1
fi

if [ "$switch" = 1 ]; then
  # Every repo with the kit registers the hooks first, so no session runs without them.
  not_ready=()
  repo_hooks "$forge" || not_ready+=("forge ($forge)")
  while read -r name dir; do
    case " $kit_repos " in *" $name "*) ;; *) continue ;; esac
    [ "$dir" -ef "$forge" ] && continue
    repo_hooks "$dir" || not_ready+=("$name ($dir)")
  done < <(forge_repo_dirs)
  if [ ${#not_ready[@]} -gt 0 ]; then
    echo "install --switch-over: these checkouts' .claude/settings.json doesn't register the hooks in tools/claude/settings-hooks.json:" >&2
    printf '  %s\n' "${not_ready[@]}" >&2
    echo "install --switch-over: land the hooks block in each repo first (the first kit release, or tools/claude/sync-check.sh --hooks and a PR) and pull each main checkout; nothing changed" >&2
    exit 1
  fi

  # The kit's copies, but not guard-bash, which stays registered for every folder (D-65).
  remove=()
  while IFS= read -r rel; do
    [ "$rel" = hooks/guard-bash.sh ] && continue
    if [ -e "$dest/$rel" ] || [ -L "$dest/$rel" ]; then remove+=("$rel"); fi
  done < <(all_pairs)
  settings_change=0
  if [ -f "$settings" ]; then
    jq --argjson k "$kit_commands" '
      if has("hooks") then
        .hooks |= (with_entries(.value |= (map(.hooks = ((.hooks // []) | map(select(.command as $c | any($k[]; . == $c) | not))))
                                           | map(select(.hooks | length > 0))))
                   | with_entries(select(.value | length > 0)))
        | if .hooks == {} then del(.hooks) else . end
      else . end' "$settings" > "$work/settings.json" || { echo "install --switch-over: the settings change failed" >&2; exit 1; }
    if ! jq -e --slurpfile n "$work/settings.json" '. == $n[0]' "$settings" >/dev/null; then
      settings_change=1
      jq -S . "$settings" > "$work/before.json"
      jq -S . "$work/settings.json" > "$work/after.json"
      diff -u --label "$settings" --label "$settings (the kit's hooks removed, keys sorted)" "$work/before.json" "$work/after.json"
    fi
  fi
  for rel in ${remove[@]+"${remove[@]}"}; do echo "remove   ~/.claude/$rel"; done
  if [ ${#remove[@]} -eq 0 ] && [ "$settings_change" = 0 ]; then
    echo "install --switch-over: ~/.claude holds none of the kit's copies or hooks but guard-bash; nothing to do"
    exit 0
  fi
  summary="${#remove[@]} files to remove"
  [ "$settings_change" = 1 ] && summary="$summary, and the kit's hooks to take out of settings.json"
  echo "install --switch-over: $summary; guard-bash and its registration stay"
  if [ "$dry" = 1 ]; then
    echo "install --switch-over --dry-run: nothing changed"
    exit 0
  fi
  confirm "Switch over?"

  backup="$dest/backups/$stamp-switch-over"
  mkdir -p "$backup" || exit 1
  for rel in ${remove[@]+"${remove[@]}"}; do
    { mkdir -p "$backup/$(dirname "$rel")" && cp -pP "$dest/$rel" "$backup/$rel"; } \
      || { echo "install --switch-over: backing up $rel failed; nothing removed" >&2; exit 1; }
  done
  if [ "$settings_change" = 1 ]; then
    cp -p "$settings" "$backup/settings.json" || { echo "install --switch-over: backing up settings.json failed; nothing removed" >&2; exit 1; }
    { cp "$work/settings.json" "$dest/settings.json.new" && mv "$dest/settings.json.new" "$settings" && jq empty "$settings" 2>/dev/null; } || {
      cp -p "$backup/settings.json" "$settings"
      echo "install --switch-over: writing settings.json failed; restored it, nothing removed" >&2
      exit 1
    }
  fi
  # The files, then the folders they leave empty, deepest first; other folders stay.
  for rel in ${remove[@]+"${remove[@]}"}; do rm -f "$dest/$rel"; done
  while IFS= read -r d; do
    while [ "$d" != . ] && rmdir "$dest/$d" 2>/dev/null; do d=$(dirname "$d"); done
  done < <(for rel in ${remove[@]+"${remove[@]}"}; do dirname "$rel"; done | sort -ru)
  echo "install --switch-over: done; what it removed is in $backup"
  echo "install --switch-over: to undo it, run: cp -Rp \"$backup/.\" \"$dest/\""
  echo "install --switch-over: in a new Claude Code session, /hooks lists guard-bash once, from user (or managed) settings, and the other three hooks from project settings."
  exit 0
fi

merged_settings > "$work/settings.json" || { echo "install: the settings merge failed" >&2; exit 1; }

# What will change: files to copy, the user copy of guard-bash to remove under a managed
# registration, and settings.json.
changes=()
removals=()
while IFS= read -r rel; do
  if ! cmp -s "$src/$rel" "$dest/$rel"; then
    changes+=("$rel")
    if [ -f "$dest/$rel" ]; then diff -u "$dest/$rel" "$src/$rel"; else diff -u /dev/null "$src/$rel"; fi
  fi
done < <(pairs)
if [ "$managed" = 1 ] && [ -e "$dest/hooks/guard-bash.sh" ]; then
  removals+=(hooks/guard-bash.sh)
  echo "remove   ~/.claude/hooks/guard-bash.sh (the managed registration runs guard-bash)"
fi
if ! { [ -f "$settings" ] && jq -e --slurpfile n "$work/settings.json" '. == $n[0]' "$settings" >/dev/null; }; then
  changes+=(settings.json)
  if [ -f "$settings" ]; then jq -S . "$settings" > "$work/before.json"; else : > "$work/before.json"; fi
  jq -S . "$work/settings.json" > "$work/after.json"
  diff -u --label "$settings" --label "$settings (merged, keys sorted)" "$work/before.json" "$work/after.json"
fi

if [ $((${#changes[@]} + ${#removals[@]})) -eq 0 ]; then
  echo "install: ~/.claude already matches"
else
  echo
  echo "install: $((${#changes[@]} + ${#removals[@]})) to change: ${changes[*]-} ${removals[*]-}"
  confirm "Install?"

  # Back up what will be replaced or removed, and note what will be new, so a failure can undo both.
  backup="$dest/backups/$stamp"
  mkdir -p "$backup"
  created=()
  for rel in ${changes[@]+"${changes[@]}"} ${removals[@]+"${removals[@]}"}; do
    if [ -f "$dest/$rel" ]; then
      mkdir -p "$backup/$(dirname "$rel")" && cp -p "$dest/$rel" "$backup/$rel"
    else
      created+=("$rel")
    fi
  done
  restore() {
    echo "install: $1; restoring $backup and removing the new files" >&2
    (cd "$backup" && find . -type f) | while IFS= read -r f; do cp -p "$backup/$f" "$dest/$f"; done
    for f in ${created[@]+"${created[@]}"}; do rm -f "$dest/$f"; done
    exit 1
  }

  for rel in ${changes[@]+"${changes[@]}"}; do
    [ "$rel" = settings.json ] && continue
    { mkdir -p "$dest/$(dirname "$rel")" && cp "$src/$rel" "$dest/$rel"; } || restore "copying $rel failed"
    case "$rel" in hooks/*) chmod +x "$dest/$rel" ;; esac
  done
  case " ${changes[*]-} " in
    *" settings.json "*)
      { cp "$work/settings.json" "$dest/settings.json.new" && mv "$dest/settings.json.new" "$settings"; } \
        || restore "writing settings.json failed"
      jq empty "$settings" 2>/dev/null || restore "the merged settings.json doesn't parse"
      ;;
  esac
  for rel in ${removals[@]+"${removals[@]}"}; do rm -f "$dest/$rel" || restore "removing $rel failed"; done
  echo "install: done; the previous copies are in $backup"
fi

# --release with a managed registration: the root-owned guard-bash follows the release, with sudo
# only when the release changes it. The managed file itself changes only with --managed.
if [ "$managed" = 1 ] && [ "$managed_flag" = 0 ] && ! cmp -s "$src/hooks/guard-bash.sh" "$managed_guard"; then
  if [ -f "$managed_guard" ]; then diff -u "$managed_guard" "$src/hooks/guard-bash.sh"; fi
  confirm "Replace the managed guard-bash (with sudo)?"
  mkdir -p "$dest/backups/$stamp-managed-guard" && { [ ! -f "$managed_guard" ] || cp -p "$managed_guard" "$dest/backups/$stamp-managed-guard/"; } \
    && put "$src/hooks/guard-bash.sh" "$managed_guard" 0755 \
    || { echo "install: replacing $managed_guard failed" >&2; exit 1; }
  echo "install: replaced $managed_guard"
fi

# The record session-start and --check compare with.
g=$(guard_path)
jq -n --arg v "$version" --arg c "$commit" --arg reg "$([ "$managed" = 1 ] && echo managed || echo user)" \
  --arg p "$g" --arg b "$(blob "$src/hooks/guard-bash.sh")" --arg f "$(blob "$fragment")" \
  '{version: (if $v == "" then null else $v end), commit: $c, registration: $reg, guard: {path: $p, blob: $b}, fragment: $f}' \
  > "$record.new" && mv "$record.new" "$record" || { echo "install: writing $record failed" >&2; exit 1; }
if [ -n "$version" ]; then echo "install: recorded kit-v$version in $record"; else echo "install: recorded this checkout ($commit) in $record"; fi

# Git hooks: on in every Forge repo that has .githooks/.
while read -r name dir; do
  if [ -d "$dir/.githooks" ] && [ "$(git -C "$dir" config core.hooksPath)" != .githooks ]; then
    git -C "$dir" config core.hooksPath .githooks && echo "install: $name: core.hooksPath set to .githooks"
  fi
done < <(forge_repo_dirs)

echo "install: in Claude Code, run /hooks to see guard-bash, and claude doctor to check the settings."
