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
carrier=242   # _nsurlsessiond, macOS's background downloads; in firewall.conf too
home=/var/forge-runner
run=/var/run/forge-mac-runner
service=app.thingforge.mac-runner
anchor=com.apple/forge-mac-runner   # macOS's own /etc/pf.conf evaluates com.apple/*
checking=        # set by --check, which goes on past a failure
failures=
writer=
limit=2700   # seconds; SlicerKit's core job stops at 30 minutes by itself
probe_port=47101
# The places any account can write to. Only this account's own files are removed there.
folders=/private/var/folders   # where macOS makes each account a temporary folder
delete_errors=
shared=(/Users/Shared /private/tmp /private/var/tmp /private/var/folders /private/var/at/jobs /Library/Caches)

# --- The network block

firewall_active() {
  # Compared sorted: they all only block, so their order doesn't matter, and pfctl has its own.
  local expected="block return out quick inet proto tcp from any to <forge_blocked> user = $uid
block return out quick inet proto udp from any to <forge_blocked> user = $uid
block return out quick inet proto tcp from any to <forge_blocked> user = $carrier
block return out quick inet proto udp from any to <forge_blocked> user = $carrier
block return out quick inet6 proto tcp from any to <forge_blocked> user = $carrier
block return out quick inet6 proto udp from any to <forge_blocked> user = $carrier
block return out quick inet6 proto tcp all user = $uid
block return out quick inet6 proto udp all user = $uid"
  [[ "$(pfctl -s info 2>/dev/null)" == *"Status: Enabled"* ]] &&
    [[ "$(pfctl -s rules 2>/dev/null)" == *'anchor "com.apple/*"'* ]] &&
    [ "$(pfctl -a "$anchor" -s rules 2>/dev/null | sort)" = "$(sort <<< "$expected")" ] &&
    pfctl -a "$anchor" -t forge_blocked -T test 127.0.0.1 10.0.0.1 100.64.0.1 169.254.0.1 172.16.0.1 192.168.0.1 224.0.0.251 ::1 fd00::1 fe80::1 ff02::fb > /dev/null 2>&1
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

# Succeeds if there are any, or if pgrep can't tell: only its status 1 means none.
processes() {
  local flag status
  for flag in -u -U; do
    pgrep "$flag" "$uid"
    status=$?
    [ "$status" != 0 ] || return 0
    [ "$status" = 1 ] || { echo "unknown: pgrep failed with status $status"; return 0; }
  done
  return 1
}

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
  # macOS marks each account's own temporary folder sunlnk, "can't be deleted"; root may clear that.
  find "$home" "${shared[@]}" -xdev -user "$uid" -exec chflags -h nouchg,nosunlnk {} + 2>/dev/null
  find "$home" -xdev -mindepth 1 -delete 2>/dev/null
  delete_errors=$(find "${shared[@]}" -xdev -user "$uid" -delete 2>&1 | grep -e '-delete:')
  return 0   # leftovers says what's still there
}

# Whether macOS refuses even to describe a path. Any other failure isn't an answer.
refused() {
  local why
  why=$(stat -f %u "$1" 2>&1) && return 1
  [[ "$why" == *": Operation not permitted" ]]
}

# Whether this is what macOS may keep of the account: the temporary folder it made for it, or one of
# the four folders in that. System Integrity Protection marks them, and root may not be able to
# delete them. Each must be a real folder with that mark, and empty, apart from what macOS puts in
# 0 and C and won't describe.
kept_by_macos() (
  shopt -s dotglob nullglob
  inside=${1#"$folders"/}
  [ "$inside" != "$1" ] && [ -d "$1" ] && [ ! -L "$1" ] && [ "$(stat -f %u "$1" 2>/dev/null)" = "$uid" ] &&
    [ "$(xattr -p com.apple.rootless "$1" 2>/dev/null)" = folders ] || return 1
  case $inside in
    */*/*/*) return 1 ;;
    */*/[0C]) for item in "$1"/*; do refused "$item" || return 1; done ;;
    */*/[TX]) for item in "$1"/*; do return 1; done ;;
    */*/*) return 1 ;;
    */*) for item in "$1"/*; do kept_by_macos "$item" || return 1; done ;;
    *) return 1 ;;
  esac
)

why_not_deleted() { grep -F -- "($1)" <<< "$delete_errors" | head -n 1; }

# Names what stays because macOS keeps it.
kept() {
  local path item why
  find "$folders" -xdev -mindepth 2 -maxdepth 2 -user "$uid" 2>/dev/null | while IFS= read -r path; do
    kept_by_macos "$path" || continue
    why=$(why_not_deleted "$path")
    echo "macOS keeps the empty temporary folder it made for $user: $path${why:+ ($why)}"
    for item in "$path"/[0C]/* "$path"/[0C]/.[!.]*; do
      if refused "$item"; then echo "macOS keeps a protected folder of its own in it: $item"; fi
    done
  done
}

# Reads find's errors, and passes on each one that could hide something of the account. The shared
# places hold folders that macOS keeps even from root. One that it describes must belong to someone
# else, with no write permission for its group or others; an access list that grants writing isn't
# seen. One that it won't describe passes even if others could write in it, since that can't be
# known. Neither may be in a folder of the account's, except as kept_by_macos says.
unexplained() {
  local line path about parent
  while IFS= read -r line; do
    path=${line#find: }
    path=${path%: *}
    case $line in
      *": No such file or directory")   # deleted while find was looking
        if [ ! -e "$path" ] && [ ! -L "$path" ]; then continue; fi ;;
      *": Operation not permitted")
        parent=$(dirname "$path")
        if about=$(stat -f %u "$parent" 2>/dev/null); then
          if [ "$about" = "$uid" ]; then
            case ${parent#"$folders"/} in
              */*/*/*) ;;
              */*/[0C]) if refused "$path" && kept_by_macos "$parent"; then continue; fi ;;
            esac
          elif refused "$path"; then continue
          elif about=$(stat -f '%u %Lp' "$path" 2>/dev/null) && [ "${about% *}" != "$uid" ] &&
            (( (8#${about#* } & 8#022) == 0 )); then continue
          fi
        fi ;;
    esac
    printf '%s\n' "$line"
  done
}

# search <folder> <find's arguments>...: what find finds, and its errors apart. It never fails silently.
search() {
  local errors status
  { errors=$(find "$@" 2>&1 >&3); status=$?; } 3>&1
  if [ -n "$errors" ]; then printf '%s\n' "$errors" >&2
  elif [ "$status" != 0 ]; then echo "find: $1: failed with status $status and no reason" >&2; fi
}

leftovers() {
  processes | sed 's/^/process /'
  if crontab -u "$user" -l > /dev/null 2>&1; then echo "the crontab of $user"; fi
  [ ! -d "$home" ] || search "$home" -xdev -mindepth 1
  local folder path why
  for folder in "${shared[@]}"; do
    [ -d "$folder" ] || continue
    { search "$folder" -xdev -user "$uid" 2>&1 >&3 | unexplained >&2; } 3>&1 | while IFS= read -r path; do
      kept_by_macos "$path" && continue
      why=$(why_not_deleted "$path")
      printf '%s\n' "$path${why:+ ($why)}"
    done
  done
}

shutdown() {
  if ! end_processes; then
    echo "session: a process of $user can't be ended, so its network block stays; try mac_runner.py stop, or restart the Mac" >&2
    return 1
  fi
  remove_files
  local left
  left=$(leftovers 2>&1)
  kept >&2
  if ! firewall_off; then echo "session: the network block for $user couldn't be taken away; try mac_runner.py stop, or restart the Mac, which clears the rules" >&2; return 1; fi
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
# This Mac's listeners also record what they're sent in $run/hits, for a request that some macOS
# service carries for the account: one-job.sh can't see that arrive, and watch_job can.
probes() {
  local interface address gateway port bad=0
  interface=$(route -n get default 2>/dev/null | awk '/interface:/ {print $2}')
  gateway=$(route -n get default 2>/dev/null | awk '/gateway:/ {print $2}')
  for address in 127.0.0.1 ::1 $(ipconfig getifaddr "$interface" 2>/dev/null); do
    nc -d -k -l "$address" "$probe_port" >> "$run/hits" 2>/dev/null &
    echo $! >> "$run/listeners"
    for _ in {1..20}; do nc -z -G 1 -w 1 "$address" "$probe_port" > /dev/null 2>&1 && break; sleep 0.1; done
    echo "from root" | nc -G 1 -w 1 "$address" "$probe_port" > /dev/null 2>&1
    for _ in {1..20}; do [ ! -s "$run/hits" ] || break; sleep 0.1; done
    [ -s "$run/hits" ] || { echo "session: the listener on $address:$probe_port recorded nothing" >&2; bad=1; continue; }
    : > "$run/hits"
    echo "$address:$probe_port"
  done
  for port in 53 80 443; do
    if [ -n "$gateway" ] && nc -z -G 1 -w 1 "$gateway" "$port" > /dev/null 2>&1; then echo "$gateway:$port"; fi
  done
  return "$bad"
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
  # The pipe opens once one-job.sh's own checks have passed. It gets the token only if no request
  # got past the block either; the listeners go then too.
  if [ -n "$token" ]; then
    { [ -s "$run/hits" ] || printf '%s\n' "$token"; close_listeners; } > "$run/token" &
    writer=$!
  fi
}

job_status() {
  local status
  status=$(head -c 4 "$run/status" 2>/dev/null)
  [[ "$status" =~ ^[0-9]{1,3}$ ]] || return 1
  echo "$status"
}

# A check goes on past a hole in the block, so that one-job.sh's other tries still get their say.
watch_job() {
  local began=$SECONDS missing=0 status ended gone='' hit=''
  bootstrap_job || { echo "session: launchd didn't take the job" >&2; return 1; }
  while :; do
    if [ -z "$gone" ] && ! firewall_active; then
      [ -n "$checking" ] || { echo "session: the network block is gone, so the job was ended" >&2; return 1; }
      gone=1
      problem "the network block isn't active while the checks run"
    fi
    # The status first: a request sent before it was written has been recorded by now.
    if status=$(job_status); then ended=1; else ended=; fi
    if [ -z "$hit" ] && [ -s "$run/hits" ]; then
      [ -n "$checking" ] || { echo "session: a request got past the network block, so the job was ended" >&2; return 1; }
      hit=1
      problem "a request got past the network block"
    fi
    [ -z "$ended" ] || return "$status"
    [ $((SECONDS - began)) -lt "$limit" ] || { echo "session: the job reached its time limit of $limit seconds and was ended" >&2; return 1; }
    launchctl print "system/$service" > "$run/state" 2>/dev/null
    if grep -q 'pid = ' "$run/state"; then missing=0; else missing=$((missing + 1)); fi
    [ "$missing" -lt 10 ] || { echo "session: the job stopped without a result" >&2; return 1; }
    sleep 1
  done
}

# A start ends at the first problem; a check notes it and goes on.
problem() {
  echo "session: $1" >&2
  failures=1
  [ -n "$checking" ] || exit 2
}

# Clears what an earlier job left, unless one of its processes is still there to use it.
clear_before() {
  local left
  end_processes || { problem "a process of $user is left from before and can't be ended, so nothing was deleted"; return 0; }
  remove_files
  left=$(leftovers 2>&1)
  [ -z "$left" ] || problem "something of $user is left from before:
$left"
}

finish() {
  local code=$?
  if [ "$code" = 0 ] && [ -n "$failures" ]; then code=2; fi
  trap '' INT TERM HUP
  if { [ "$code" != 0 ] || [ -n "$checking" ]; } && [ -s "$run/log" ]; then
    echo "session: the end of the runner's log:" >&2
    tail -n 60 "$run/log" | LC_ALL=C tr -cd '[:print:]\n' >&2
  else   # the checks' notes, which come before anything the job writes
    grep -m 2 '^one-job: note: ' "$run/log" 2>/dev/null | LC_ALL=C tr -cd '[:print:]\n' >&2
  fi
  # one-job.sh may have refused before it opened the pipe, which leaves this one waiting for ever.
  if [ -n "$writer" ]; then kill "$writer" 2>/dev/null; wait "$writer" 2>/dev/null; fi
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
    checking=1
    limit=240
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
  [ "$(id -u _nsurlsessiond 2>/dev/null)" = "$carrier" ] || problem "_nsurlsessiond isn't user $carrier here, so firewall.conf's rules miss it"
  clear_before
  firewall_on || problem "the network block isn't active, so nothing may start"
  probes > "$run/probes" || problem "can't set up all of the test of the network block"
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
