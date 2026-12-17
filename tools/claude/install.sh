#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Installs forge's Claude Code hooks, rules, agents, skills and settings fragment into ~/.claude, and
# turns on the git hooks in every Forge repo beside forge (h3ckman/forge#128, D-64).
# Guide: docs/guides/claude-config.md.
#
# Usage: tools/claude/install.sh [--check] [--yes]
#   (default)  show a diff of every file that changes, ask, back up what's there to
#              ~/.claude/backups/<time>/, copy, merge the settings fragment and validate it
#              (restoring the backup if it doesn't parse), then set core.hooksPath
#   --check    change nothing: report anything installed that differs from this checkout,
#              any fragment entry missing from settings.json, any retired entry still in it,
#              any repo without core.hooksPath, and any repo's scripts/check.sh that differs
#              from tools/claude/check.sh. Sessions may run this.
#   --yes      don't ask before installing
# Exit status: 0 when done or nothing differs, 1 when --check finds drift or the install
# fails, 2 on a usage error.
#
# The merge never removes your own settings: arrays become a union that keeps their order, and
# the fragment owns only the hook events it defines. Entries this tool used to install and no
# longer does are listed in `retired` below and removed.
# For tests: CLAUDE_INSTALL_HOME replaces ~/.claude, FORGE_REPOS_DIR the folder of the repos.

set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

check=0
yes=0
for arg in "$@"; do
  case "$arg" in
    --check) check=1 ;;
    --yes) yes=1 ;;
    -h|--help) sed -n '3,22s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) echo "usage: $0 [--check] [--yes]" >&2; exit 2 ;;
  esac
done

command -v jq >/dev/null 2>&1 || { echo "install: jq is needed (brew install jq)" >&2; exit 1; }

src=$(cd "$(dirname "$0")" && pwd)
forge=$(cd "$src/../.." && pwd)
dest=${CLAUDE_INSTALL_HOME:-"$HOME/.claude"}
settings="$dest/settings.json"
fragment="$src/settings-fragment.json"
if [ -n "${FORGE_REPOS_DIR:-}" ]; then
  repos_dir=$FORGE_REPOS_DIR
else
  repos_dir=$(cd "$(git -C "$forge" rev-parse --path-format=absolute --git-common-dir)/../.." && pwd)
fi
forge_repos="forge forge-ios forge-android SlicerKit ViewportKit OrcaCore forge-business"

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
    "Bash(zsh /tmp/*)", "Bash(zsh /private/tmp/*)", "Bash(zsh /var/folders/*)", "Bash(zsh ~/Library/Caches/*)"]},
  "sandbox": {"filesystem": {"denyWrite": ["~/Development/**/scripts/claude-check.sh"]}}
}'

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
  jq --argjson f "$(cat "$fragment")" --argjson r "$retired" '
    def union(a; b): (a // []) + ((b // []) - (a // []));
    .hooks = ((.hooks // {}) + $f.hooks)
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

if [ "$check" = 1 ]; then
  drift=0
  while IFS= read -r rel; do
    if ! cmp -s "$src/$rel" "$dest/$rel"; then
      echo "differs  ~/.claude/$rel"
      drift=1
    fi
  done < <(pairs)
  if [ ! -f "$settings" ]; then
    echo "missing  ~/.claude/settings.json"
    drift=1
  else
    missing=$(jq -r --argjson f "$(cat "$fragment")" '
      . as $s
      | ([["permissions","allow"], ["permissions","ask"], ["permissions","deny"],
          ["sandbox","filesystem","denyWrite"], ["sandbox","excludedCommands"]][]
         | . as $p
         | ((($f | getpath($p)) // []) - (($s | getpath($p)) // []))[] as $e
         | "\($p | join(".")): \($e)"),
        ($f.hooks | keys[] | select($f.hooks[.] != ($s.hooks[.] // null)) | "hooks.\(.)")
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
merged_settings > "$work/settings.json" || { echo "install: the settings merge failed" >&2; exit 1; }

# What will change.
changes=()
while IFS= read -r rel; do
  if ! cmp -s "$src/$rel" "$dest/$rel"; then
    changes+=("$rel")
    if [ -f "$dest/$rel" ]; then diff -u "$dest/$rel" "$src/$rel"; else diff -u /dev/null "$src/$rel"; fi
  fi
done < <(pairs)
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
  if [ "$yes" = 0 ]; then
    if [ ! -t 0 ]; then echo "install: run it in a terminal to confirm, or pass --yes" >&2; exit 1; fi
    printf 'Install? [y/N] '
    read -r answer
    case "$answer" in y|Y|yes) ;; *) echo "install: nothing changed"; exit 1 ;; esac
  fi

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
