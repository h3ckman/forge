#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Writes a kit release into Forge repos, or with --check, lists the copies that differ from it
# (D-66, h3ckman/forge#220). The kit is forge's tools/claude/, tools/docs/ and tools/github/templates/:
#   tools/claude/check.sh                    -> scripts/check.sh
#   tools/docs/check.py, checks/*.py         -> scripts/docs-check/ (not forge, which runs tools/docs/)
#   tools/claude/rules/*.md                  -> .agents/rules/, the rules' home for every agent, and
#                                               .claude/rules/<name>.md as a link to ../../.agents/rules/<name>.md,
#                                               which is how Claude Code loads them (h3ckman/forge#386)
#   tools/claude/skills/{start-child,child-handback,track-work,docs-lookup,merge-slice,kit-release,debugging}/
#                                            -> .claude/skills/
#   tools/claude/agents/*.md                 -> .claude/agents/
#   tools/claude/hooks/*.sh                  -> .claude/hooks/ (mode kept), except guard-bash.sh,
#                                               which install.sh registers once, for the user (D-65)
#   tools/github/templates/ISSUE_TEMPLATE/*.yml, pull_request_template.md
#                                            -> .github/ (OrcaCore keeps its own ISSUE_TEMPLATE/config.yml,
#                                               which links to upstream OrcaSlicer, and its core_build.yml)
#   tools/claude/settings-hooks.json's hooks -> .claude/settings.json's "hooks" (not OrcaCore),
#                                               where it has one or with --hooks
#   the pin's format (2), the version, forge's commit, and each copy's mode and git blob SHA, and each
#   link's mode (120000), the blob of its text and its target -> .claude/kit.json
# forge is treated like the other repos: its .claude/ gets copies and the rules' links, and any other
# link where a copy goes is replaced.
# A file an earlier release wrote (its kit.json) that this one doesn't, and .claude/hooks/guard-bash.sh,
# is removed. A repo's other files in those folders, and the rest of its settings.json, are left
# alone and not listed. A repo is found by its GitHub remote, whatever its folder is called.
#
# Usage: tools/claude/sync-check.sh [--check] [--hooks] [--no-check-script] [--to <folder>]...
#                                   [--version X.Y.Z | --release kit-vX.Y.Z]
#        tools/claude/sync-check.sh --targets
#   --check            change nothing; list each copy as same, differs or missing, and each file
#                      to remove
#   --hooks            also add the hooks block to a settings.json that has none (or create the
#                      file): the switch-over's first step (docs/guides/claude-config.md)
#   --no-check-script  only the .claude/ copies: neither scripts/check.sh nor scripts/docs-check/,
#                      for a repo that doesn't use the repo check yet
#   --to <folder>      only this checkout or worktree; repeat for more
#   --version X.Y.Z    the version kit.json names, for files from this checkout (the release
#                      workflow's dry run); without it, HEAD must be a kit-vX.Y.Z tag
#   --release <tag>    write that release's files, read from forge's tag, whatever is checked out:
#                      how forge-business and OrcaCore are synced by hand
#   --targets          print the release workflow's targets as JSON, [{"repo", "branch"}]: each
#                      public kit repo's main, and nothing else (Alex, 2026-12-19, forge#273). Other
#                      branches take a release when they next merge main. Needs gh (SYNC_CHECK_GH
#                      for tests), to check that each main exists.
# Exit status: 0 when every copy matches (or was written), 1 when --check finds a difference or
# --targets can't list them, 2 on a usage error.
#
# Claude Code's sandbox keeps scripts/check.sh, .claude/skills and .claude/hooks read-only, so the
# copies are written by the release workflow on GitHub, or from a terminal. --check only reads.

set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
usage="usage: $0 [--check] [--hooks] [--no-check-script] [--to <folder>]... [--version X.Y.Z | --release kit-vX.Y.Z] | --targets"
command -v jq >/dev/null 2>&1 || { echo "sync-check: jq is needed (brew install jq)" >&2; exit 2; }
check=0
hooks=0
check_script=1
targets=()
version=""
release=""
commit=""
list_targets=0
args=("$@")
while [ $# -gt 0 ]; do
  case "$1" in
    --check) check=1 ;;
    --no-check-script) check_script=0 ;;
    --to) [ $# -ge 2 ] || { echo "$usage" >&2; exit 2; }; targets+=("$2"); shift ;;
    --hooks) hooks=1 ;;
    --version) [ $# -ge 2 ] || { echo "$usage" >&2; exit 2; }; version=$2; shift ;;
    --release) [ $# -ge 2 ] || { echo "$usage" >&2; exit 2; }; release=$2; shift ;;
    --commit) [ $# -ge 2 ] || { echo "$usage" >&2; exit 2; }; commit=$2; shift ;;  # set by --release
    --targets) list_targets=1 ;;
    -h|--help) sed -n '3,40s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) echo "$usage" >&2; exit 2 ;;
  esac
  shift
done
if [ -n "$version" ] && ! [[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "sync-check: --version takes X.Y.Z, such as 1.0.0" >&2; exit 2
fi
if [ -n "$release" ] && { [ -n "$version" ] || ! [[ $release =~ ^kit-v[0-9]+\.[0-9]+\.[0-9]+$ ]]; }; then
  echo "$usage" >&2; exit 2
fi

forge=$(cd "$(dirname "$0")/../.." && pwd)
kit="$forge/tools/claude"
# A repo is matched by its origin's name; sampo-3d's clones may still name ViewportKit or forge-core.
repos="forge forge-ios forge-android SlicerKit sampo-3d ViewportKit forge-core OrcaCore forge-business"
# The repos the release workflow writes; forge-business and OrcaCore are synced by hand.
release_repos="forge forge-ios forge-android SlicerKit sampo-3d"
skills="start-child child-handback track-work docs-lookup merge-slice kit-release debugging"

if [ "$list_targets" = 1 ]; then
  gh=${SYNC_CHECK_GH:-gh}
  out="[]"
  for repo in $release_repos; do
    branches=$("$gh" api "repos/h3ckman/$repo/branches" --paginate --jq '.[].name') \
      || { echo "sync-check: can't list h3ckman/$repo's branches" >&2; exit 1; }
    if ! grep -qxF -- main <<<"$branches"; then
      echo "sync-check: h3ckman/$repo has no branch main; left out" >&2
      continue
    fi
    out=$(jq -c --arg r "$repo" '. + [{repo: $r, branch: "main"}] | unique' <<<"$out")
  done
  printf '%s\n' "$out"
  exit 0
fi

# The repos sit beside forge's main checkout, which this may be a worktree of.
if [ ${#targets[@]} -eq 0 ]; then
  main=$(cd "$(git -C "$forge" rev-parse --path-format=absolute --git-common-dir)/.." && pwd) \
    || { echo "sync-check: can't find forge's main checkout; name the folders with --to" >&2; exit 2; }
  targets=("$forge")
  for dir in "$main"/../*/; do targets+=("${dir%/}"); done
fi

# --release: run this script again from the tag's files, with the version and commit it names.
if [ -n "$release" ]; then
  sha=$(git -C "$forge" rev-parse -q --verify "refs/tags/$release^{commit}") \
    || { echo "sync-check: no tag $release in $forge; run git -C $forge fetch --tags origin" >&2; exit 2; }
  tree=$(mktemp -d "${TMPDIR:-/tmp}/kit-release.XXXXXX") || exit 2
  trap 'rm -rf "$tree"' EXIT
  # A release from before kit 1.5 has no forms in the kit; git archive takes only what the tag holds.
  paths=(tools/claude tools/docs)
  git -C "$forge" cat-file -e "$sha:tools/github/templates" 2>/dev/null && paths+=(tools/github/templates)
  git -C "$forge" archive "$sha" "${paths[@]}" | tar -x -C "$tree" || { echo "sync-check: can't read $release" >&2; exit 2; }
  rest=()
  skip_next=0
  for a in "${args[@]}"; do
    if [ "$skip_next" = 1 ]; then skip_next=0; continue; fi
    case "$a" in --release|--to) skip_next=1 ;; *) rest+=("$a") ;; esac
  done
  to_args=()
  for t in "${targets[@]}"; do to_args+=(--to "$(cd "$t" 2>/dev/null && pwd || echo "$t")"); done
  "$tree/tools/claude/sync-check.sh" ${rest[@]+"${rest[@]}"} "${to_args[@]}" --version "${release#kit-v}" --commit "$sha"
  exit $?
fi

# The version and commit kit.json names.
if [ -z "$version" ]; then
  tag=$(git -C "$forge" describe --tags --exact-match --match 'kit-v*' HEAD 2>/dev/null)
  version=${tag#kit-v}
fi
if [ -z "$version" ] && [ "$check" = 0 ]; then
  echo "sync-check: forge's HEAD isn't a kit-vX.Y.Z tag; pass --release kit-vX.Y.Z (or --version X.Y.Z for a dry run)" >&2
  exit 2
fi
if [ -z "$commit" ]; then
  commit=$(git -C "$forge" rev-parse HEAD 2>/dev/null) || commit=unknown
  if [ "$commit" != unknown ] && [ -n "$(git -C "$forge" status --porcelain -- tools/claude tools/docs tools/github/templates 2>/dev/null)" ]; then
    commit="$commit-dirty"
  fi
fi

# "<source under forge>|<copy under the repo>|" for a copy, and "|<link under the repo>|<its target>" for
# a link, one per line. kit_files <repo name>
kit_files() {
  (
    cd "$forge" || exit
    if [ "$check_script" = 1 ]; then
      echo "tools/claude/check.sh|scripts/check.sh|"
      if [ "$1" != forge ]; then
        for f in tools/docs/check.py tools/docs/checks/*.py; do echo "$f|scripts/docs-check/${f#tools/docs/}|"; done
      fi
    fi
    for f in tools/claude/rules/*.md; do
      [ -f "$f" ] || continue
      n=$(basename "$f")
      echo "$f|.agents/rules/$n|"
      echo "|.claude/rules/$n|../../.agents/rules/$n"
    done
    for f in tools/claude/agents/*.md tools/claude/hooks/*.sh; do
      [ -f "$f" ] && [ "$f" != tools/claude/hooks/guard-bash.sh ] && echo "$f|.claude/${f#tools/claude/}|"
    done
    for s in $skills; do
      [ -d "tools/claude/skills/$s" ] && find "tools/claude/skills/$s" -type f ! -name .DS_Store | sort | sed 's|^tools/claude/\(.*\)|&\|.claude/\1\||'
    done
    # The issue forms and the PR template (docs/guides/github.md, "Templates").
    for f in tools/github/templates/ISSUE_TEMPLATE/*.yml tools/github/templates/pull_request_template.md; do
      [ "$1" = OrcaCore ] && [ "$f" = tools/github/templates/ISSUE_TEMPLATE/config.yml ] && continue
      [ -f "$f" ] && echo "$f|.github/${f#tools/github/templates/}|"
    done
  )
}

# Is the hooks block in .claude/settings.json, with no repo-level guard-bash entry left from
# before D-65? It owns the hook events it defines; a repo's own events stay. has_block <settings>
has_block() {
  jq -e --slurpfile b "$kit/settings-hooks.json" '
    .hooks as $h
    | all($b[0].hooks | keys[]; $h[.] == $b[0].hooks[.])
    and ([$h // {} | .[][]?.hooks[]?.command | strings | select(test("/\\.claude/hooks/guard-bash\\.sh"))] | length == 0)' \
    "$1" >/dev/null 2>&1
}

# The hooks block in .claude/settings.json: kept in step where the settings already have a
# "hooks" key, added with --hooks. settings_hooks <name> <folder>
settings_hooks() {
  local file="$2/.claude/settings.json" block="$kit/settings-hooks.json" has=0 current='{}'
  if has_block "$file"; then
    echo "same     $1  .claude/settings.json hooks"
    return
  fi
  if [ -f "$file" ] && ! jq empty "$file" >/dev/null 2>&1; then
    echo "invalid  $1  .claude/settings.json"
    [ "$check" = 1 ] && differ=1 && return
    echo "sync-check: $file doesn't parse; fix it first" >&2
    exit 2
  fi
  jq -e 'has("hooks")' "$file" >/dev/null 2>&1 && has=1
  [ "$hooks" = 1 ] || [ "$has" = 1 ] || return 0
  if [ "$check" = 1 ]; then
    if [ "$has" = 1 ]; then echo "differs  $1  .claude/settings.json hooks"; else echo "missing  $1  .claude/settings.json hooks"; fi
    differ=1
  else
    [ -f "$file" ] && current=$(cat "$file")
    # A guard-bash entry from before D-65 goes, with the groups and events it leaves empty.
    { mkdir -p "$2/.claude" && jq --slurpfile b "$block" '
        .hooks = ((.hooks // {}) + $b[0].hooks)
        | .hooks |= (with_entries(.value |= (map(.hooks |= map(select((.command // "") | test("/\\.claude/hooks/guard-bash\\.sh") | not)))
                                             | map(select(.hooks | length > 0))))
                     | with_entries(select(.value | length > 0)))' <<<"$current" > "$file.new" && mv "$file.new" "$file"; } \
      || { rm -f "$file.new"; echo "sync-check: can't write $file" >&2; exit 2; }
    echo "copied   $1  .claude/settings.json hooks"
  fi
}

# Replace a link at the copy's path, or at a folder on the way to it, with the real thing.
unlink_path() {  # unlink_path <repo folder> <path under it>
  local p=$1 part
  local IFS=/
  for part in $2; do
    p="$p/$part"
    if [ -L "$p" ]; then rm -f "$p" || return 1; fi
  done
}
# Does the copy's path, or a folder on the way to it, go through a link? linked <repo folder> <path>
linked() {
  local p=$1 part
  local IFS=/
  for part in $2; do
    p="$p/$part"
    [ -L "$p" ] && return 0
  done
  return 1
}

differ=0
seen=" "
for dir in "${targets[@]}"; do
  [ -d "$dir" ] || { echo "sync-check: no folder $dir" >&2; exit 2; }
  dir=$(cd "$dir" && pwd)
  [ -e "$dir/.git" ] || continue
  url=$(git -C "$dir" remote get-url origin 2>/dev/null) || continue
  case "$url" in *github.com[:/]h3ckman/*) ;; *) continue ;; esac
  name=$(basename "${url%.git}")
  case " $repos " in *" $name "*) ;; *) continue ;; esac
  # One copy per repo: this forge checkout, not also its main checkout.
  case "$seen" in *" $name "*) continue ;; esac
  seen="$seen$name "
  files='{}'
  while IFS='|' read -r src rel target; do
    to="$dir/$rel"
    if [ -n "$target" ]; then
      # A link: pinned as 120000 with the blob of its text, which is what git records for it.
      files=$(jq -c --arg p "$rel" --arg s "$(printf '%s' "$target" | git hash-object --stdin)" --arg t "$target" \
        '. + {($p): {mode: "120000", blob: $s, target: $t}}' <<<"$files")
      if [ -L "$to" ] && [ "$(readlink "$to")" = "$target" ] && ! linked "$dir" "$(dirname "$rel")"; then
        echo "same     $name  $rel"
      elif [ "$check" = 1 ]; then
        if [ -L "$to" ]; then echo "differs  $name  $rel (links to $(readlink "$to"); a release links to $target)"
        elif [ -e "$to" ]; then echo "differs  $name  $rel (a file; a release writes a link)"
        else echo "missing  $name  $rel"; fi
        differ=1
      else
        { unlink_path "$dir" "$rel" && mkdir -p "$(dirname "$to")" && rm -f "$to" && ln -s "$target" "$to"; } || exit 2
        echo "linked   $name  $rel -> $target"
      fi
      continue
    fi
    from="$forge/$src"
    mode=100644
    [ -x "$from" ] && mode=100755
    files=$(jq -c --arg p "$rel" --arg m "$mode" --arg s "$(git hash-object --no-filters "$from")" '. + {($p): {mode: $m, blob: $s}}' <<<"$files")
    mode_ok=1
    if [ -x "$from" ] && [ ! -x "$to" ]; then mode_ok=0; fi
    if [ ! -x "$from" ] && [ -x "$to" ]; then mode_ok=0; fi
    if ! linked "$dir" "$rel" && [ -f "$to" ] && cmp -s "$from" "$to" && [ "$mode_ok" = 1 ]; then
      echo "same     $name  $rel"
    elif [ "$check" = 1 ]; then
      if linked "$dir" "$rel"; then echo "differs  $name  $rel (a link; a release writes a copy)"
      elif [ -f "$to" ]; then echo "differs  $name  $rel"
      else echo "missing  $name  $rel"; fi
      differ=1
    else
      { unlink_path "$dir" "$rel" && mkdir -p "$(dirname "$to")" && cp "$from" "$to"; } || exit 2
      if [ -x "$from" ]; then chmod +x "$to"; else chmod -x "$to"; fi
      echo "copied   $name  $rel"
    fi
  done < <(kit_files "$name")

  # What an earlier release wrote and this one doesn't, and the repos' copy of guard-bash (D-65).
  old=()
  [ -f "$dir/.claude/kit.json" ] && while IFS= read -r p; do old+=("$p"); done \
    < <(jq -r --argjson n "$files" --argjson s "$check_script" '.files // {} | keys[] | select(. as $p | $n | has($p) | not)
          | select($s == 1 or (startswith("scripts/") | not))' "$dir/.claude/kit.json" 2>/dev/null)
  for rel in ${old[@]+"${old[@]}"} .claude/hooks/guard-bash.sh; do
    [ -e "$dir/$rel" ] || [ -L "$dir/$rel" ] || continue
    if [ "$check" = 1 ]; then
      echo "remove   $name  $rel"
      differ=1
    else
      rm -f "$dir/$rel" || exit 2
      echo "removed  $name  $rel"
    fi
  done

  [ "$name" = OrcaCore ] || settings_hooks "$name" "$dir"

  # The pin: the version, forge's commit, each copy and, where settings.json has it, the hooks block.
  record=$(jq -n --arg v "$version" --arg c "$commit" --argjson f "$files" '{format: 2, version: $v, commit: $c, files: $f}')
  if [ "$name" != OrcaCore ] && jq -e 'has("hooks")' "$dir/.claude/settings.json" >/dev/null 2>&1; then
    record=$(jq --slurpfile b "$kit/settings-hooks.json" '. + {hooks: $b[0].hooks}' <<<"$record")
  fi
  pin="$dir/.claude/kit.json"
  if [ "$check" = 1 ]; then
    # The version and commit say where the copies came from; the files and hooks are compared.
    if [ ! -f "$pin" ]; then
      echo "missing  $name  .claude/kit.json"
      differ=1
    elif jq -e --argjson r "$record" '.files == $r.files and .hooks == $r.hooks' "$pin" >/dev/null 2>&1; then
      echo "same     $name  .claude/kit.json ($(jq -r '.version' "$pin"))"
    else
      echo "differs  $name  .claude/kit.json"
      differ=1
    fi
  elif jq -e --argjson r "$record" '. == $r' "$pin" >/dev/null 2>&1; then
    echo "same     $name  .claude/kit.json"
  else
    { unlink_path "$dir" .claude/kit.json && mkdir -p "$dir/.claude" && printf '%s\n' "$record" > "$pin.new" && mv "$pin.new" "$pin"; } \
      || { rm -f "$pin.new"; echo "sync-check: can't write $pin" >&2; exit 2; }
    echo "copied   $name  .claude/kit.json ($version)"
  fi
done
exit $differ
