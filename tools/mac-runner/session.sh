#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# The part of the Mac runner that needs root, kept small. setup.sh installs it, root-owned, in
# /usr/local/libexec/forge-mac-runner; mac_runner.py calls it with sudo.
#   session.sh <owner/repo> <run id> <label>   runs one job as _forgerunner (the token on standard
#                                              input), keeping the Mac awake, then clears up
#   session.sh --end                           ends a running job and clears up
# Clearing up leaves nothing of a job for the next one: the account's processes, crontab, home and
# temporary files all go.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
here=/usr/local/libexec/forge-mac-runner
user=_forgerunner
home=/var/forge-runner
[ "$(id -u)" = 0 ] || { echo "session: needs sudo" >&2; exit 2; }
uid=$(id -u "$user")

clear_up() {
  launchctl bootout "user/$uid" 2>/dev/null || true
  pkill -KILL -u "$user" 2>/dev/null || true
  crontab -u "$user" -r 2>/dev/null || true
  # -x and -delete stay on this disk and never follow a link out of these folders.
  find -x "$home" -mindepth 1 -delete || echo "session: some files are left in $home" >&2
  find -x /private/tmp /private/var/tmp /private/var/folders -user "$user" -delete 2>/dev/null || true
}

if [ "${1:-}" = --end ]; then clear_up; exit 0; fi
[[ "${1:-}" =~ ^h3ckman/[A-Za-z0-9._-]+$ && "${2:-}" =~ ^[0-9]+$ && "${3:-}" =~ ^forge-mac-[0-9a-f]{32}$ ]] ||
  { echo "usage: session.sh <h3ckman/repo> <run id> <label> | --end" >&2; exit 2; }
if pgrep -u "$user" -f Runner.Listener > /dev/null; then
  echo "session: a job is already running here; end it with mac_runner.py stop" >&2
  exit 2
fi
trap clear_up EXIT
clear_up
cd "$home"
caffeinate -is sudo -u "$user" /usr/bin/env -i HOME="$home" USER="$user" LOGNAME="$user" LANG=en_US.UTF-8 \
  PATH=/usr/bin:/bin:/usr/sbin:/sbin \
  /bin/bash "$here/one-job.sh" "$here/actions-runner.tar.gz" "$here/gate.sh" "$1" "$2" "$3"
