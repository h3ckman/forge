#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Claude Code SubagentStop hook (kit 1.4, S19): a role agent that stops without delivering its
# report is sent back, once, to deliver it with SubagentHandback. Reports used to be lost
# silently when an agent finished without the tool (h3ckman/forge#287).
# It acts only on the kit's role agents (agent_type architect, engineer, researcher, reviewer or
# verifier); the settings' matcher names them too. It reads the agent's own transcript
# (agent_transcript_path) for a SubagentHandback tool call:
#   - one is there: the agent stops;
#   - none, and no stop hook has sent it back yet (stop_hook_active false): it blocks the stop
#     with the reason "Deliver your report with SubagentHandback, then stop.";
#   - none, but it was already sent back once (stop_hook_active true): the agent stops;
#   - the transcript can't be read: the agent stops, and the user sees why it wasn't checked.
# Input: the hook's JSON on stdin (code.claude.com/docs/en/hooks, SubagentStop). Output: a block
# decision or a systemMessage as JSON, or nothing. Tests: tools/claude/test.sh.
set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

command -v jq >/dev/null 2>&1 || { echo "subagent-handback: jq is missing, so the report wasn't checked" >&2; exit 0; }
input=$(cat)
agent=$(jq -r '.agent_type // ""' <<<"$input" 2>/dev/null) || agent=''
case "$agent" in architect|engineer|researcher|reviewer|verifier) ;; *) exit 0 ;; esac
[ "$(jq -r '.stop_hook_active // false' <<<"$input")" = true ] && exit 0

transcript=$(jq -r '.agent_transcript_path // ""' <<<"$input")
case "$transcript" in "~/"*) transcript=$HOME/${transcript#"~/"} ;; esac
if [ -z "$transcript" ] || [ ! -r "$transcript" ]; then
  jq -nc --arg m "subagent-handback: couldn't read the $agent agent's transcript (${transcript:-none given}), so it didn't check that the agent delivered its report." \
    '{systemMessage: $m}'
  exit 0
fi

# A tool_use block named SubagentHandback anywhere in the transcript's lines; a line that isn't
# JSON is skipped. grep first keeps a long transcript cheap.
if grep -q '"SubagentHandback"' "$transcript" \
   && jq -enR '[inputs | fromjson? | .. | objects | select(.type? == "tool_use" and .name? == "SubagentHandback")] | length > 0' \
      "$transcript" >/dev/null 2>&1; then
  exit 0
fi
jq -nc '{decision: "block", reason: "Deliver your report with SubagentHandback, then stop."}'
