#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# The steps virtual_mac.py takes inside a throwaway virtual Mac, as its signed-in user. That user is
# an administrator without a password there, so nothing here holds a job in: Softnet, outside, does.
complain() { echo "guest: $1" >&2; return 1; }
answers() { nc -z -G 3 -w 3 "$1" "$2" > /dev/null 2>&1; }

# The image's password is public.
lock_down() {
  local service _
  for service in com.openssh.sshd com.apple.screensharing; do
    sudo launchctl disable "system/$service"
    sudo launchctl bootout "system/$service" 2>/dev/null
  done
  for _ in {1..10}; do
    if ! answers 127.0.0.1 22 && ! answers 127.0.0.1 5900; then return 0; fi
    sleep 1
  done
  complain "remote login or screen sharing is still on"
}

# The image prefers 34 languages, and its simulators have the same list. iOS then makes every line of text
# tall enough for all their scripts, Thai and Arabic too, so screens differ from pictures made in English.
in_english() {
  defaults write -g AppleLanguages -array en || return 1
  xcrun simctl shutdown all
  xcrun simctl erase all || complain "the simulators can't be wiped"   # a wiped one takes the Mac's languages
}

# network <this Mac's test port> <host|port that must not answer>...
network() {
  local port=$1 gateway interface address host reached
  shift
  [ $# -gt 0 ] || complain "no blocked address to try" || return 1
  gateway=$(route -n get default | awk '/gateway:/ { print $2 }')
  interface=$(route -n get default | awk '/interface:/ { print $2 }')
  [ -n "$gateway" ] && [ -n "$interface" ] || complain "no network" || return 1
  # What must answer comes first, with the same tool, or silence would prove nothing.
  answers github.com 443 || complain "github.com can't be reached" || return 1
  for address in https://github.com/robots.txt https://broker.actions.githubusercontent.com/; do
    curl -sS -m 15 -o /dev/null "$address" || complain "$address doesn't answer" || return 1
  done
  reached=$(
    for address in "$@" "$gateway|$port"; do
      host=${address%|*}
      case $host in (fe80:*) host="$host%$interface" ;; esac
      (
        if answers "$host" "${address##*|}"; then echo "$host port ${address##*|}"; fi
        echo x | nc -u -w 1 "$host" "${address##*|}" > /dev/null 2>&1   # this Mac's test port counts it
      ) &
    done
    wait
  )
  [ -z "$reached" ] || complain "it can reach what it mustn't: $reached"
}

# install_runner <archive> <its SHA-256> <gate.sh>: in place of the image's own, older one
install_runner() {
  [ "$(shasum -a 256 "$1" | cut -d ' ' -f 1)" = "$2" ] || complain "the runner didn't arrive whole" || return 1
  rm -rf "$HOME/actions-runner" && mkdir "$HOME/actions-runner" && tar -xzf "$1" -C "$HOME/actions-runner" && rm "$1" || return 1
  mv "$3" "$HOME/forge-gate.sh" && chmod +x "$HOME/forge-gate.sh"
}

# run <run id> <owner/repo>: one job. GitHub's single-use pass comes in on standard input, and the
# runner takes it from its environment, so it's never an argument, here either.
run() {
  local pass
  IFS= read -r pass
  [ -n "$pass" ] || complain "no pass for the runner" || return 1
  cd "$HOME/actions-runner" || return 1
  export LANG=en_US.UTF-8 ACTIONS_RUNNER_HOOK_JOB_STARTED="$HOME/forge-gate.sh"
  export FORGE_RUN_ID=$1 FORGE_REPOSITORY=$2 FORGE_GATE_OPEN="$HOME/forge-gate-open"
  ACTIONS_RUNNER_INPUT_JITCONFIG=$pass ./run.sh < /dev/null
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  step=$1
  shift
  case $step in
    lock-down) lock_down ;;
    in-english) in_english ;;
    network) network "$@" ;;
    install) install_runner "$@" ;;
    run) run "$@" ;;
    prepare) /bin/bash "$@" ;;
    shut-down) sudo shutdown -h now ;;
    *) complain "unknown step $step" ;;
  esac
fi
