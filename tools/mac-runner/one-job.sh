#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# One job on this Mac, as the runner's own account (session.sh starts it): unpacks a fresh copy of
# GitHub's runner, registers it for one job (--ephemeral) with a one-time label and no default
# labels, and runs it behind gate.sh. It gives up when no job passes the gate in FORGE_IDLE_SECONDS.
# Usage: one-job.sh <runner archive> <gate.sh> <owner/repo> <run id> <label>, the registration token
# on standard input, so it's never an argument, a file of ours or output.
# Exit status: 0 a job passed the gate and the runner ended; anything else, none did.
set -euo pipefail
archive=$1 gate=$2 repository=$3 run_id=$4 label=$5
idle=${FORGE_IDLE_SECONDS:-600}
IFS= read -r token
[ -n "$token" ] || { echo "one-job: no registration token on standard input" >&2; exit 2; }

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
trap 'kill -KILL -- "-$runner" 2>/dev/null || true' EXIT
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
