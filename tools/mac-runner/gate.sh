#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# The gate on the runner in a throwaway virtual Mac: GitHub's runner calls it before a job's first step
# (ACTIONS_RUNNER_HOOK_JOB_STARTED). It lets one job through, from the run mac_runner.py start just
# started by hand: FORGE_RUN_ID and FORGE_REPOSITORY come from guest.sh, the GITHUB_ values from
# GitHub, and a workflow's own env: reaches neither.
# A refusal kills the runner's worker, this script's parent. Failing isn't enough: the runner still
# runs a job's `if: always()` steps after a failed gate (actions/runner 2.339.1, StepsRunner.cs).
set -u
if [ -n "${FORGE_RUN_ID:-}" ] && [ -n "${FORGE_REPOSITORY:-}" ] && [ -n "${FORGE_GATE_OPEN:-}" ] &&
  [ "${GITHUB_RUN_ID:-}" = "$FORGE_RUN_ID" ] &&
  [ "${GITHUB_REPOSITORY:-}" = "$FORGE_REPOSITORY" ] &&
  [ "${GITHUB_EVENT_NAME:-}" = workflow_dispatch ] &&
  : > "$FORGE_GATE_OPEN"; then
  echo "gate: run $GITHUB_RUN_ID of $GITHUB_REPOSITORY, started by hand: let through"
  exit 0
fi
echo "gate: refused run ${GITHUB_RUN_ID:-?} of ${GITHUB_REPOSITORY:-?} (${GITHUB_EVENT_NAME:-?}); expected run ${FORGE_RUN_ID:-?} of ${FORGE_REPOSITORY:-?}, started by hand" >&2
# If the worker can't be killed, never return: no step starts while the gate is running.
kill -9 "$PPID" || while :; do sleep 60; done
exit 1
