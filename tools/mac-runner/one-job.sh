#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# One job on this Mac, as the runner's own account, started by session.sh through launchd. It first
# checks, as that account, that the account is shut in, then unpacks a fresh copy of GitHub's runner,
# registers it for one job (--ephemeral) with a one-time label and no default labels, and runs it
# behind gate.sh. It gives up when no job passes the gate in FORGE_IDLE_SECONDS.
# Usage: one-job.sh <runner archive> <gate.sh> <token file> <status file> <owner's home>
#                   <owner/repo | check> <run id> <label> <host:port that must not answer>...
# The registration token is read from the token file, a pipe, so it's never an argument, saved or
# printed. "check" instead of a repo runs every check, lists each failure, and stops before the token
# is read; a real job stops at the first.
# The status file gets the exit status: 0 a job passed the gate and the runner ended (or the checks
# passed); anything else, none did.
set -euo pipefail
archive=$1 gate=$2 token_file=$3 status_file=$4 owner_home=$5 repository=$6 run_id=$7 label=$8
shift 8
idle=${FORGE_IDLE_SECONDS:-600}
try_seconds=${FORGE_TRY_SECONDS:-10}
runner=
finish() {
  local code=$?
  [ -z "$runner" ] || kill -KILL -- "-$runner" 2>/dev/null || true
  echo "$code" > "$status_file"
}
trap finish EXIT
failures=
refuse() {
  echo "one-job: refused: $1" >&2
  failures=1
  [ "$repository" = check ] || exit 2
}
# macOS's own way to the network, and with --background, through a service that isn't this account.
try_url() { perl -e 'alarm shift; exec @ARGV or exit 127' "$try_seconds" nscurl -m 5 "$@" < /dev/null 2>/dev/null || true; }
robots() { [[ "$(try_url "$@" https://github.com/robots.txt | tr '[:upper:]' '[:lower:]')" == *user-agent* ]]; }
answers() { nc -z -G 3 -w 3 "${1%:*}" "${1##*:}" > /dev/null 2>&1; }

[ ! -r "$owner_home" ] && [ ! -x "$owner_home" ] || refuse "this account can read or enter $owner_home"
if ! domain=$(launchctl managername); then refuse "launchctl can't say which session this is"
elif [ "$domain" != System ]; then refuse "this runs in the $domain session, not the system's"; fi
[ -z "$(pbpaste 2>/dev/null || true)" ] || refuse "this account can read the clipboard"
# Something must answer, or "nothing answered" below would prove nothing.
answers github.com:443 || refuse "github.com can't be reached"
[ $# -gt 0 ] || refuse "no blocked address to try"
for address in "$@"; do
  if answers "$address"; then refuse "this account can reach $address, which the network block should stop"; fi
done
# The same through nscurl. Whether one of these arrives is for session.sh to say, whose listeners
# (the addresses with the first one's port) record it: a request can arrive without an answer here.
# A background download can wait, and run after the job, when the block is gone. Alex accepted that:
# https://github.com/h3ckman/forge/issues/376. One that arrives while the block is on still ends the job.
if ! robots; then
  refuse "nscurl can't fetch a page from github.com, so its tries would prove nothing"
elif robots --background; then
  echo "one-job: note: macOS carries background downloads for this account, so a job could leave a request that runs after the job, when the network block is gone, and reaches the home network and this Mac's own services. Alex accepted this: https://github.com/h3ckman/forge/issues/376" >&2
else
  echo "one-job: note: macOS didn't carry a background request to github.com for this account within $try_seconds seconds, so trying it on blocked addresses proves nothing; the network block's rules name that service, but that was not tested" >&2
fi
for address in "$@"; do
  [ "${address##*:}" = "${1##*:}" ] || continue
  host=${address%:*}
  case $host in *:*) host="[$host]" ;; esac
  try_url "http://$host:${address##*:}/" > /dev/null
  try_url --background "http://$host:${address##*:}/" > /dev/null
done
if [ "$repository" = check ]; then exit $((${failures:-0} * 2)); fi

IFS= read -r token < "$token_file" || true
[ -n "$token" ] || refuse "no registration token"
work=$(mktemp -d "$HOME/job.XXXXXX")
tar -xzf "$archive" -C "$work"
cd "$work"
ACTIONS_RUNNER_INPUT_TOKEN=$token ./config.sh --unattended --ephemeral --no-default-labels --disableupdate \
  --url "https://github.com/$repository" --name "$label" --labels "$label" --work _work < /dev/null
unset token

export ACTIONS_RUNNER_HOOK_JOB_STARTED=$gate
export FORGE_RUN_ID=$run_id FORGE_REPOSITORY=$repository FORGE_GATE_OPEN=$work/gate-open
set -m   # the runner gets a process group of its own, to end it whole
./run.sh < /dev/null &
runner=$!
waited=0
while kill -0 "$runner" 2>/dev/null && [ ! -e "$FORGE_GATE_OPEN" ]; do
  if [ "$waited" -ge "$idle" ]; then
    echo "one-job: no job in $idle seconds, so the runner is off again" >&2
    exit 3
  fi
  sleep 1
  waited=$((waited + 1))
done
wait "$runner" || true   # GitHub has the job's result; mac_runner.py reads it there
[ -e "$FORGE_GATE_OPEN" ] || { echo "one-job: the runner ended before a job passed the gate" >&2; exit 4; }
