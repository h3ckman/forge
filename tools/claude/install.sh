#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Installs forge's Claude Code hooks, rules, agents, skills and settings fragment into ~/.claude, and
# turns on the git hooks in every Forge repo beside forge (h3ckman/forge#128, D-64).
# Guide: docs/guides/claude-config.md.
#
# Usage: tools/claude/install.sh [--check] [--yes]
#        tools/claude/install.sh --switch-over [--dry-run] [--yes]
#   (default)      show a diff of every file that changes, ask, back up what's there to
#                  ~/.claude/backups/<time>/, copy, merge the settings fragment and validate it
#                  (restoring the backup if it doesn't parse), then set core.hooksPath
#   --check        change nothing: report anything installed that differs from this checkout,
#                  any fragment entry missing from settings.json, any retired entry still in it,
#                  any repo without core.hooksPath, and any repo's scripts/check.sh that differs
#                  from tools/claude/check.sh. Sessions may run this.
#   --switch-over  once every Forge repo's .claude/settings.json registers the hooks
#                  (settings-hooks.json), remove the kit's hooks, rules, agents and skills from
#                  ~/.claude and its hooks from settings.json, after a backup; it refuses while
#                  a repo lacks the block
#   --dry-run      with --switch-over: show what it would remove, and change nothing
#   --yes          don't ask first
# Exit status: 0 when done or nothing differs, 1 when --check finds drift or the install
# fails, 2 on a usage error.
#
# The merge never removes your own settings: arrays become a union that keeps their order, and
# the fragment owns only the hook events it defines. Entries this tool used to install and no
# longer does are listed in `retired` below and removed. Once this checkout's .claude/settings.json
# registers the hooks (after the switch-over), the hooks, rules, agents and skills load from each
# repo's .claude/, so the install merges only the fragment's permissions and sandbox.
# For tests: CLAUDE_INSTALL_HOME replaces ~/.claude, FORGE_REPOS_DIR the folder of the repos.

set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

check=0
yes=0
switch=0
dry=0
usage="usage: $0 [--check] [--yes] | --switch-over [--dry-run] [--yes]"
for arg in "$@"; do
  case "$arg" in
    --check) check=1 ;;
    --yes) yes=1 ;;
    --switch-over) switch=1 ;;
    --dry-run) dry=1 ;;
    -h|--help) sed -n '3,30s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) echo "$usage" >&2; exit 2 ;;
  esac
done
if { [ "$switch" = 1 ] && [ "$check" = 1 ]; } || { [ "$dry" = 1 ] && [ "$switch" = 0 ]; }; then
  echo "$usage" >&2
  exit 2
fi

command -v jq >/dev/null 2>&1 || { echo "install: jq is needed (brew install jq)" >&2; exit 1; }

src=$(cd "$(dirname "$0")" && pwd)
forge=$(cd "$src/../.." && pwd)
dest=${CLAUDE_INSTALL_HOME:-"$HOME/.claude"}
settings="$dest/settings.json"
fragment="$src/settings-fragment.json"
hooks_block="$src/settings-hooks.json"
if [ -n "${FORGE_REPOS_DIR:-}" ]; then
  repos_dir=$FORGE_REPOS_DIR
else
  repos_dir=$(cd "$(git -C "$forge" rev-parse --path-format=absolute --git-common-dir)/../.." && pwd)
fi
forge_repos="forge forge-ios forge-android SlicerKit ViewportKit OrcaCore forge-business"
# The repos with the kit's .claude/ copies, whose settings register the hooks after the switch-over.
kit_repos="forge forge-ios forge-android SlicerKit ViewportKit forge-business"

# Entries earlier versions installed, removed from settings.json by the merge.
retired='{
  "permissions": {"ask": ["Edit(**/scripts/claude-check.sh)",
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
# The fragment's hook commands, which the switch-over takes out of settings.json.
kit_commands=$(jq -c '[.hooks[][].hooks[].command]' "$fragment")

# The files to install: "<source> <destination>" pairs, relative to tools/claude and ~/.claude.
pairs() {
  local f
  for f in "$src"/hooks/*.sh "$src"/rules/*.md "$src"/agents/*.md; do
    printf '%s\n' "${f#"$src"/}"
  done
  (cd "$src" && find skills -type f | sort)
}

merged_settings() {  # the settings after the merge, on stdout
  local current='{}'
  [ -f "$settings" ] && current=$(cat "$settings")
  jq --argjson f "$(cat "$fragment")" --argjson r "$retired" --argjson switched "$switched" '
    def union(a; b): (a // []) + ((b // []) - (a // []));
    (if $switched == 1 then . else .hooks = ((.hooks // {}) + $f.hooks) end)
    | .permissions.allow = union(.permissions.allow; $f.permissions.allow)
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

# After the switch-over, forge registers the hooks and ~/.claude holds none of the kit: this
# checkout's settings say so, or forge's main checkout's, when this is an older worktree.
switched=0
if repo_runs_hooks "$forge"; then
  switched=1
else
  while read -r name dir; do
    [ "$name" = forge ] && repo_runs_hooks "$dir" && switched=1
  done < <(forge_repo_dirs)
fi

if [ "$check" = 1 ]; then
  drift=0
  while IFS= read -r rel; do
    if [ "$switched" = 1 ]; then
      if [ -e "$dest/$rel" ]; then
        echo "leftover ~/.claude/$rel (install.sh --switch-over removes it)"
        drift=1
      fi
    elif ! cmp -s "$src/$rel" "$dest/$rel"; then
      echo "differs  ~/.claude/$rel"
      drift=1
    fi
  done < <(pairs)
  if [ ! -f "$settings" ]; then
    echo "missing  ~/.claude/settings.json"
    drift=1
  else
    missing=$(jq -r --argjson f "$(cat "$fragment")" --argjson switched "$switched" '
      . as $s
      | ([["permissions","allow"], ["permissions","ask"], ["permissions","deny"],
          ["sandbox","filesystem","denyWrite"], ["sandbox","excludedCommands"]][]
         | . as $p
         | ((($f | getpath($p)) // []) - (($s | getpath($p)) // []))[] as $e
         | "\($p | join(".")): \($e)"),
        (select($switched == 0) | $f.hooks | keys[] | select($f.hooks[.] != ($s.hooks[.] // null)) | "hooks.\(.)")
      ' "$settings") || { echo "invalid  ~/.claude/settings.json"; drift=1; }
    while IFS= read -r m; do
      [ -n "$m" ] || continue
      echo "missing  settings.json $m"
      drift=1
    done <<<"$missing"
    # Retired entries still in the settings: the install would remove them.
    stale=$(jq -r --argjson r "$retired" '
      . as $s
      | [["permissions","allow"], ["permissions","ask"], ["permissions","deny"],
         ["sandbox","filesystem","denyWrite"], ["sandbox","excludedCommands"]][]
      | . as $p
      | ((($s | getpath($p)) // []) - ((($s | getpath($p)) // []) - (($r | getpath($p)) // [])))[] as $e
      | "\($p | join(".")): \($e)"
      ' "$settings") || { echo "invalid  ~/.claude/settings.json"; drift=1; }
    while IFS= read -r m; do
      [ -n "$m" ] || continue
      echo "retired  settings.json $m"
      drift=1
    done <<<"$stale"
    # After the switch-over, the kit's hooks run from the repos, so none stays here.
    if [ "$switched" = 1 ]; then
      left=$(jq -r --argjson k "$kit_commands" '.hooks // {} | .[][]?.hooks[]?.command | select(. as $c | any($k[]; . == $c))' "$settings")
      while IFS= read -r m; do
        [ -n "$m" ] || continue
        echo "leftover settings.json hook $m (install.sh --switch-over removes it)"
        drift=1
      done <<<"$left"
    fi
  fi
  while read -r name dir; do
    if [ -d "$dir/.githooks" ] && [ "$(git -C "$dir" config core.hooksPath)" != .githooks ]; then
      echo "hooks    $name: core.hooksPath isn't .githooks"
      drift=1
    fi
    if [ -f "$dir/scripts/check.sh" ] && ! cmp -s "$src/check.sh" "$dir/scripts/check.sh"; then
      echo "differs  $name/scripts/check.sh (tools/claude/sync-check.sh copies it)"
      drift=1
    fi
    if [ "$switched" = 1 ] && case " $kit_repos " in *" $name "*) true ;; *) false ;; esac && ! repo_hooks "$dir"; then
      echo "hooks    $name: .claude/settings.json doesn't register the hooks (tools/claude/sync-check.sh --hooks writes them)"
      drift=1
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
    echo "install --switch-over: land the hooks block in each repo first (tools/claude/sync-check.sh --hooks, then a PR) and pull each main checkout; nothing changed" >&2
    exit 1
  fi

  remove=()
  while IFS= read -r rel; do
    if [ -e "$dest/$rel" ] || [ -L "$dest/$rel" ]; then remove+=("$rel"); fi
  done < <(pairs)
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
    echo "install --switch-over: ~/.claude holds none of the kit's copies or hooks; nothing to do"
    exit 0
  fi
  summary="${#remove[@]} files to remove"
  [ "$settings_change" = 1 ] && summary="$summary, and the kit's hooks to take out of settings.json"
  echo "install --switch-over: $summary"
  if [ "$dry" = 1 ]; then
    echo "install --switch-over --dry-run: nothing changed"
    exit 0
  fi
  confirm "Switch over?"

  backup="$dest/backups/$(date +%Y-%m-%d-%H%M%S)-switch-over"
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
  echo "install --switch-over: in a new Claude Code session, /hooks lists each of the four hooks once, from project settings."
  exit 0
fi

merged_settings > "$work/settings.json" || { echo "install: the settings merge failed" >&2; exit 1; }

# What will change. After the switch-over the repos hold the files, so only the settings change.
changes=()
while IFS= read -r rel; do
  if ! cmp -s "$src/$rel" "$dest/$rel"; then
    changes+=("$rel")
    if [ -f "$dest/$rel" ]; then diff -u "$dest/$rel" "$src/$rel"; else diff -u /dev/null "$src/$rel"; fi
  fi
done < <([ "$switched" = 1 ] || pairs)
if ! { [ -f "$settings" ] && jq -e --slurpfile n "$work/settings.json" '. == $n[0]' "$settings" >/dev/null; }; then
  changes+=(settings.json)
  if [ -f "$settings" ]; then jq -S . "$settings" > "$work/before.json"; else : > "$work/before.json"; fi
  jq -S . "$work/settings.json" > "$work/after.json"
  diff -u --label "$settings" --label "$settings (merged, keys sorted)" "$work/before.json" "$work/after.json"
fi

if [ ${#changes[@]} -eq 0 ]; then
  echo "install: ~/.claude already matches"
else
  echo
  echo "install: ${#changes[@]} to change: ${changes[*]}"
  confirm "Install?"

  # Back up what will be replaced, and note what will be new, so a failure can undo both.
  backup="$dest/backups/$(date +%Y-%m-%d-%H%M%S)"
  mkdir -p "$backup"
  created=()
  for rel in "${changes[@]}"; do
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

  for rel in "${changes[@]}"; do
    [ "$rel" = settings.json ] && continue
    { mkdir -p "$dest/$(dirname "$rel")" && cp "$src/$rel" "$dest/$rel"; } || restore "copying $rel failed"
    case "$rel" in hooks/*) chmod +x "$dest/$rel" ;; esac
  done
  case " ${changes[*]} " in
    *" settings.json "*)
      { cp "$work/settings.json" "$dest/settings.json.new" && mv "$dest/settings.json.new" "$settings"; } \
        || restore "writing settings.json failed"
      jq empty "$settings" 2>/dev/null || restore "the merged settings.json doesn't parse"
      ;;
  esac
  echo "install: done; the previous copies are in $backup"
fi

# Git hooks: on in every Forge repo that has .githooks/.
while read -r name dir; do
  if [ -d "$dir/.githooks" ] && [ "$(git -C "$dir" config core.hooksPath)" != .githooks ]; then
    git -C "$dir" config core.hooksPath .githooks && echo "install: $name: core.hooksPath set to .githooks"
  fi
done < <(forge_repo_dirs)

echo "install: in Claude Code, run /hooks to see the four hooks, and claude doctor to check the settings."
