#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Sets this Mac up as an optional GitHub runner, or takes it all away. Alex runs it, with sudo, from
# a clean main:
#   sudo ./tools/mac-runner/setup.sh            install
#   sudo ./tools/mac-runner/setup.sh --remove   undo (first: mac_runner.py stop <repo>)
# Install: downloads the runner config.json pins and checks its size and checksum; makes a hidden
# account, _forgerunner, that has no password and isn't an administrator; copies the scripts,
# root-owned, to /usr/local/libexec/forge-mac-runner; and runs the checks every start runs
# (session.sh --check). If anything fails, it takes away what it made.
# It registers nothing with GitHub and starts nothing, now or at login.
source_folder=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/mac-runner/session.sh
source "$source_folder/session.sh"
installed=$here
fail() { echo "setup: $1" >&2; exit 1; }

# Asks the directory itself: id can go on giving an old answer for a while.
exists() { [[ "$(dscl . -read "$1" RecordName 2>&1)" != *eDSRecordNotFound* ]]; }

delete_record() {   # prints why it's still there
  local why
  exists "$1" || return 0
  why=$(dscl . -delete "$1" 2>&1)
  dscacheutil -flushcache 2>/dev/null
  exists "$1" || return 0
  echo "$1: ${why:-dscl gave no reason}"
  echo "(if macOS asks whether this app may administer your computer, it needs Allow; after a Deny, run --remove from Apple's Terminal app)"
}

make_account() {
  # A group of its own: in staff, like people's accounts, it could read what they share with staff.
  dscl . -create "/Groups/$user" PrimaryGroupID "$uid"
  dscl . -create "/Users/$user" UniqueID "$uid"
  dscl . -create "/Users/$user" PrimaryGroupID "$uid"
  dscl . -create "/Users/$user" RealName "Forge Mac runner"
  dscl . -create "/Users/$user" NFSHomeDirectory "$home"
  dscl . -create "/Users/$user" UserShell /usr/bin/false
  dscl . -create "/Users/$user" IsHidden 1
  dscl . -create "/Users/$user" Password '*'
  # The rest of macOS can take a moment to know a new account.
  local _
  for _ in {1..60}; do
    dscacheutil -flushcache
    if [ "$(id -u "$user" 2>/dev/null)" = "$uid" ] && [ "$(id -gn "$user" 2>/dev/null)" = "$user" ]; then return 0; fi
    sleep 0.5
  done
  fail "macOS doesn't know the new account $user after 30 seconds"
}

nothing_there() {
  if exists "/Users/$user" || exists "/Groups/$user" || [ -e "$installed" ] || [ -e "$home" ]; then
    fail "it, or part of it, is already set up; to start over: sudo $0 --remove"
  fi
}

# Every step runs, whatever the one before it did; what's left is listed at the end.
remove() {
  if job_running; then
    echo "setup: a job is running here; first: ./tools/mac-runner/mac_runner.py stop <repo>" >&2
    return 1
  fi
  local left='' path record why
  if end_processes; then
    remove_files
    left=$(leftovers 2>&1)
    firewall_off || left="$left
the network block (pf anchor $anchor)"
  else
    left="processes of $user, and the network block, which stays while they run"
  fi
  for record in "/Users/$user" "/Groups/$user"; do
    why=$(delete_record "$record")
    [ -z "$why" ] || left="$left
$why"
  done
  rm -rf "$home" "$installed" "$run"
  for path in "$home" "$installed" "$run"; do
    [ ! -e "$path" ] || left="$left
$path"
  done
  kept
  [ -z "$left" ] || { printf 'setup: still here:\n%s\n' "$left" >&2; return 1; }
}

undo() {
  rm -rf "$download"
  if remove; then echo "setup: stopped, and everything it made is gone, except what macOS keeps, if named above" >&2; fi
  exit 1
}

main() {
  set -euo pipefail
  [ "$(uname)" = Darwin ] || fail "this is for a Mac"
  [ "$(id -u)" = 0 ] && [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != root ] || fail "run it with sudo, from your own account"
  if [ "${1:-}" = --remove ]; then
    remove || exit 1
    echo "setup: the runner, its account and its files are gone, except what macOS keeps, if named above"
    exit 0
  fi
  [ $# = 0 ] || fail "usage: sudo $0 [--remove]"
  nothing_there
  [ -z "$(dscl . -list /Users UniqueID | awk -v id="$uid" '$2 == id')" ] || fail "user number $uid is taken"
  [ -z "$(dscl . -list /Groups PrimaryGroupID | awk -v id="$uid" '$2 == id')" ] || fail "group number $uid is taken"

  echo "setup: before anything is made: macOS gives the new account a temporary folder under /private/var/folders, and may not let anyone delete it. After --remove, that folder may stay on this Mac, empty except for folders that macOS protects."

  value() { plutil -extract "runner.$1" raw "$source_folder/config.json"; }
  download=$(mktemp -d)
  trap 'rm -rf "$download"' EXIT
  curl -fsSL -o "$download/runner.tar.gz" "$(value url)"
  [ "$(stat -f %z "$download/runner.tar.gz")" = "$(value size)" ] || fail "the download's size isn't the one config.json names"
  [ "$(shasum -a 256 "$download/runner.tar.gz" | cut -d ' ' -f 1)" = "$(value sha256)" ] || fail "the download's checksum isn't the one config.json names"

  trap undo EXIT
  make_account
  install -d -o "$user" -g "$user" -m 700 "$home"
  install -d -o root -g wheel -m 755 "$(dirname "$installed")" "$installed"
  install -o root -g wheel -m 755 "$source_folder"/{gate.sh,one-job.sh,session.sh} "$installed"
  install -o root -g wheel -m 644 "$source_folder"/{config.json,firewall.conf} "$installed"
  install -o root -g wheel -m 644 "$download/runner.tar.gz" "$installed/actions-runner.tar.gz"
  "$installed/session.sh" --check || fail "the checks every start runs didn't pass here"
  trap 'rm -rf "$download"' EXIT
  echo "setup: ready, and off. Nothing is registered with GitHub."
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then main "$@"; fi
