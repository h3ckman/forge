#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# The part of the Mac runner that needs root. setup.sh installs it, root-owned, in
# /usr/local/libexec/forge-mac-runner; mac_runner.py calls it with sudo.
#   session.sh --check                         does everything but the job: clears up, puts the network
#                                              block in place, and runs one-job.sh's checks
#   session.sh <owner/repo> <run id> <label>   the same, then one job (the token on standard input)
#   session.sh --end                           ends a running job and clears up
# The job runs as _forgerunner in a temporary launchd job of the system domain, outside every login
# session. While it runs, firewall.conf's rules are loaded; it ends at the time limit or when the
# rules are gone. Afterwards the account's processes, crontab and files go, then the rules. If a
# process can't be ended, the rules and $run stay, and the next start refuses.
# Nothing here survives a restart of the Mac: not the launchd job, the rules or $run.
# Exit status: 0 the job ran (or the checks passed); 5 something couldn't be cleared up; else it didn't.
# Tests and setup.sh source this file for its functions.
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
here=/usr/local/libexec/forge-mac-runner
user=_forgerunner
uid=471   # firewall.conf's rules name this number too
home=/var/forge-runner
run=/var/run/forge-mac-runner
service=app.thingforge.mac-runner
anchor=com.apple/forge-mac-runner   # macOS's own /etc/pf.conf evaluates com.apple/*
limit=2700   # seconds; SlicerKit's core job stops at 30 minutes by itself
probe_port=47101
# The places any account can write to. Only this account's own files are removed there.
shared=(/Users/Shared /private/tmp /private/var/tmp /private/var/folders /private/var/at/jobs /Library/Caches)

# --- The network block

firewall_active() {
  local expected="block return out quick inet proto tcp from any to <forge_blocked> user = $uid
block return out quick inet proto udp from any to <forge_blocked> user = $uid
block return out quick inet6 proto tcp all user = $uid
block return out quick inet6 proto udp all user = $uid"
  [[ "$(pfctl -s info 2>/dev/null)" == *"Status: Enabled"* ]] &&
    [[ "$(pfctl -s rules 2>/dev/null)" == *'anchor "com.apple/*"'* ]] &&
    [ "$(pfctl -a "$anchor" -s rules 2>/dev/null)" = "$expected" ] &&
    pfctl -a "$anchor" -t forge_blocked -T test 127.0.0.1 10.0.0.1 100.64.0.1 169.254.0.1 172.16.0.1 192.168.0.1 224.0.0.251 > /dev/null 2>&1
}

firewall_on() {
  pfctl -a "$anchor" -f "$here/firewall.conf" 2>/dev/null || return 1
  # -E counts who needs the firewall on; -X with this number gives up our claim and no one else's.
  pfctl -E 2>&1 | sed -n 's/^Token : *//p' > "$run/firewall-token"
  [ -s "$run/firewall-token" ] && firewall_active
}

firewall_off() {
  pfctl -a "$anchor" -F rules 2>/dev/null
  pfctl -a "$anchor" -F Tables 2>/dev/null
  if [ -s "$run/firewall-token" ]; then
    pfctl -X "$(cat "$run/firewall-token")" 2>/dev/null && rm -f "$run/firewall-token"
  fi
  [ -z "$(pfctl -a "$anchor" -s rules 2>/dev/null)" ] && [ ! -s "$run/firewall-token" ]
}

# --- Clearing up

processes() { pgrep -u "$uid" || pgrep -U "$uid"; }

end_processes() {
  local _
  for _ in {1..50}; do
    launchctl bootout "system/$service" 2>/dev/null
    launchctl bootout "user/$uid" 2>/dev/null
    # Stopped first, so that a process that keeps forking can't outrun the kill.
    pkill -STOP -u "$uid" 2>/dev/null
    pkill -KILL -u "$uid" 2>/dev/null
    pkill -KILL -U "$uid" 2>/dev/null
    processes > /dev/null || return 0
    sleep 0.2
  done
  return 1
}

# Only once no process of the account is left: nothing can then swap a folder for a link.
remove_files() {
  crontab -u "$user" -r 2>/dev/null
  find "$home" "${shared[@]}" -xdev -user "$uid" -exec chflags -h nouchg {} + 2>/dev/null
  find "$home" -xdev -mindepth 1 -delete 2>/dev/null
  find "${shared[@]}" -xdev -user "$uid" -delete 2>/dev/null
  return 0   # leftovers says what's still there
}

leftovers() {
  processes | sed 's/^/process /'
  if crontab -u "$user" -l > /dev/null 2>&1; then echo "the crontab of $user"; fi
  [ ! -d "$home" ] || find "$home" -xdev -mindepth 1
  local folder
  for folder in "${shared[@]}"; do [ ! -d "$folder" ] || find "$folder" -xdev -user "$uid"; done
}

shutdown() {
  if ! end_processes; then
    echo "session: a process of $user can't be ended, so its network block stays; try mac_runner.py stop, or restart the Mac" >&2
    return 1
  fi
  remove_files
  local left
  left=$(leftovers 2>&1)
  if ! firewall_off; then echo "session: the network block for $user couldn't be taken away; try mac_runner.py stop" >&2; return 1; fi
  rm -rf "$run"
  [ -z "$left" ] || { printf 'session: still here after clearing up:\n%s\n' "$left" >&2; return 1; }
}

# --- The job

session_pid() {
  local pid
  pid=$(cat "$run/pid" 2>/dev/null) && [[ "$(ps -o command= -p "$pid")" == *session.sh* ]] && echo "$pid"
}

job_running() { session_pid > /dev/null || launchctl print "system/$service" > /dev/null 2>&1; }

xml() { printf '%s' "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'; }

# job_plist <owner's home> <one-job.sh's arguments from the repo on>...
job_plist() {
  local argument
  cat <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>Label</key><string>$service</string>
<key>UserName</key><string>$user</string>
<key>GroupName</key><string>$user</string>
<key>SessionCreate</key><true/>
<key>RunAtLoad</key><true/>
<key>ProcessType</key><string>Interactive</string>
<key>WorkingDirectory</key><string>$home</string>
<key>StandardOutPath</key><string>$run/log</string>
<key>StandardErrorPath</key><string>$run/log</string>
<key>EnvironmentVariables</key><dict>
<key>HOME</key><string>$home</string>
<key>USER</key><string>$user</string>
<key>LOGNAME</key><string>$user</string>
<key>LANG</key><string>en_US.UTF-8</string>
<key>PATH</key><string>/usr/bin:/bin:/usr/sbin:/sbin</string>
</dict>
<key>ProgramArguments</key><array>
PLIST
  for argument in /bin/bash "$here/one-job.sh" "$here/actions-runner.tar.gz" "$here/gate.sh" "$run/token" "$run/status" "$@"; do
    echo "<string>$(xml "$argument")</string>"
  done
  echo "</array></dict></plist>"
}

# Prints the addresses the account must not reach. Each one answers root now, so that a refused
# connection shows the block at work: this Mac's own, and the router's, over the home network.
probes() {
  local interface address gateway port
  interface=$(route -n get default 2>/dev/null | awk '/interface:/ {print $2}')
  gateway=$(route -n get default 2>/dev/null | awk '/gateway:/ {print $2}')
  for address in 127.0.0.1 ::1 $(ipconfig getifaddr "$interface" 2>/dev/null); do
    nc -d -k -l "$address" "$probe_port" > /dev/null 2>&1 &
    echo $! >> "$run/listeners"
    for _ in {1..20}; do nc -z -G 1 -w 1 "$address" "$probe_port" > /dev/null 2>&1 && break; sleep 0.1; done
    nc -z -G 1 -w 1 "$address" "$probe_port" > /dev/null 2>&1 || return 1
    echo "$address:$probe_port"
  done
  for port in 53 80 443; do
    if [ -n "$gateway" ] && nc -z -G 1 -w 1 "$gateway" "$port" > /dev/null 2>&1; then echo "$gateway:$port"; fi
  done
}

close_listeners() { [ ! -s "$run/listeners" ] || xargs kill < "$run/listeners" 2>/dev/null; rm -f "$run/listeners"; }

bootstrap_job() {
  local tries=0
  # launchd can still be unloading the last job of this name.
  until launchctl bootstrap system "$run/job.plist"; do
    tries=$((tries + 1))
    [ "$tries" -lt 10 ] || return 1
    sleep 1
  done
  # The pipe hands the token over once one-job.sh's checks have passed; the listeners go then too.
  if [ -n "$token" ]; then { printf '%s\n' "$token" > "$run/token"; close_listeners; } & fi
}

job_status() {
  local status
  status=$(head -c 4 "$run/status" 2>/dev/null)
  [[ "$status" =~ ^[0-9]{1,3}$ ]] || return 1
  echo "$status"
}

watch_job() {
  local began=$SECONDS missing=0 status
  bootstrap_job || { echo "session: launchd didn't take the job" >&2; return 1; }
  while :; do
    firewall_active || { echo "session: the network block is gone, so the job was ended" >&2; return 1; }
    if status=$(job_status); then return "$status"; fi
    [ $((SECONDS - began)) -lt "$limit" ] || { echo "session: the job reached its time limit of $limit seconds and was ended" >&2; return 1; }
    launchctl print "system/$service" > "$run/state" 2>/dev/null
    if grep -q 'pid = ' "$run/state"; then missing=0; else missing=$((missing + 1)); fi
    [ "$missing" -lt 10 ] || { echo "session: the job stopped without a result" >&2; return 1; }
    sleep 1
  done
}

finish() {
  local code=$?
  trap '' INT TERM HUP
  if [ "$code" != 0 ] && [ -s "$run/log" ]; then
    echo "session: the end of the runner's log:" >&2
    tail -n 20 "$run/log" | LC_ALL=C tr -cd '[:print:]\n' >&2
  fi
  close_listeners
  shutdown || code=5
  exit "$code"
}

main() {
  [ "$(id -u)" = 0 ] || { echo "session: needs sudo" >&2; exit 2; }
  [ "$(id -u "$user" 2>/dev/null)" = "$uid" ] || { echo "session: $user isn't set up; run setup.sh" >&2; exit 2; }
  umask 022
  local token='' owner_home pid _
  if [ "${1:-}" = --end ]; then
    if pid=$(session_pid); then
      kill -TERM "$pid"
      for _ in {1..120}; do session_pid > /dev/null || break; sleep 1; done
    fi
    shutdown || exit 5
    exit 0
  fi
  if [ "${1:-}" = --check ] && [ $# = 1 ]; then
    set -- check 0 check
    limit=120
  elif [[ $# = 3 && "$1" =~ ^h3ckman/[A-Za-z0-9._-]+$ && "$2" =~ ^[0-9]+$ && "$3" =~ ^forge-mac-[0-9a-f]{32}$ ]]; then
    IFS= read -r token || true
    [ -n "$token" ] || { echo "session: no registration token on standard input" >&2; exit 2; }
  else
    echo "usage: session.sh --check | <h3ckman/repo> <run id> <label> | --end" >&2
    exit 2
  fi
  owner_home=$(dscl . -read "/Users/${SUDO_USER:-root}" NFSHomeDirectory | sed 's/^NFSHomeDirectory: *//')
  [ "${SUDO_USER:-root}" != root ] && [ -d "$owner_home" ] || { echo "session: run it with sudo, from your own account" >&2; exit 2; }

  mkdir "$run" 2>/dev/null || { echo "session: a job is running here, or the last one couldn't be cleared up: mac_runner.py stop" >&2; exit 2; }
  trap finish EXIT
  trap 'exit 130' INT TERM HUP
  echo $$ > "$run/pid"
  end_processes || { echo "session: a process of $user is left from before and can't be ended" >&2; exit 2; }
  remove_files
  [ -z "$(leftovers 2>&1)" ] || { echo "session: something of $user is left from before:" >&2; leftovers >&2; exit 2; }
  firewall_on || { echo "session: the network block isn't active, so nothing starts" >&2; exit 2; }
  probes > "$run/probes" || { echo "session: can't set up the test of the network block" >&2; exit 2; }
  mkfifo -m 600 "$run/token"
  install -m 600 /dev/null "$run/log"
  install -m 600 /dev/null "$run/status"
  chown "$user" "$run/token" "$run/log" "$run/status"
  # shellcheck disable=SC2046  # one address a word
  job_plist "$owner_home" "$@" $(cat "$run/probes") > "$run/job.plist"
  caffeinate -is -w $$ &
  watch_job || exit $?
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then main "$@"; fi
