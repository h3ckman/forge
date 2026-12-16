#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# PreToolUse hook for the architect subagent (tools/claude/agents/architect.md), which runs in
# its own worktree. It may write only under docs/plans/ and docs/decisions/ of that worktree,
# and run only git status, diff, log, add, commit and switch -c. Everything else is denied: the
# parent pushes the branch and opens the PR.
# Input: the hook's JSON on stdin. Output: a deny decision as JSON, or nothing (no decision).

set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

reason="The architect writes only under docs/plans/ and docs/decisions/, and runs only git status, diff, log, add, commit and switch -c, one command at a time. No push, no PR: return the branch to your parent."

deny() {
  jq -nc --arg r "$reason${1:+ ($1)}" \
    '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $r}}'
  exit 0
}

command -v jq >/dev/null 2>&1 || { echo "architect-guard: jq is missing, so the call is denied" >&2; exit 2; }
input=$(cat)
tool=$(jq -r '.tool_name // ""' <<<"$input")
cwd=$(jq -r '.cwd // ""' <<<"$input")

case "$tool" in
  Read|Grep|Glob|WebFetch|WebSearch) exit 0 ;;

  Write|Edit)
    path=$(jq -r '.tool_input.file_path // ""' <<<"$input")
    [ -n "$path" ] || deny "no file path"
    case "$path" in /*) ;; *) path="$cwd/$path" ;; esac
    case "/$path/" in */../*|*/./*) deny "the path has . or .. in it" ;; esac
    top=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || deny "not in a git worktree"
    case "$path" in
      "$top"/docs/plans/?*|"$top"/docs/decisions/?*) exit 0 ;;
      *) deny "$path is outside docs/plans/ and docs/decisions/" ;;
    esac
    ;;

  Bash)
    cmd=$(jq -r '.tool_input.command // ""' <<<"$input")
    # One plain git command: no chaining, pipes, redirects, substitution or new lines.
    case "$cmd" in *[\;\&\|\`\$\<\>]*|*$'\n'*) deny "one command at a time" ;; esac
    if ! grep -qE '^git (status|diff|log|add|commit|switch -c)( |$)' <<<"$cmd"; then
      deny "not an allowed git command"
    fi
    # Options that write files or skip the checks.
    if grep -qE '(^| )(--output|--no-verify)(=| |$)' <<<"$cmd" || grep -qE '^git commit( .*)? -n( |$)' <<<"$cmd"; then
      deny "that option isn't allowed"
    fi
    exit 0
    ;;

  *) deny "$tool isn't allowed" ;;
esac
