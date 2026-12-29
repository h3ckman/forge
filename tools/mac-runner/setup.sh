#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Sets this Mac up as an optional GitHub runner, or takes it all away. Alex runs it, with sudo:
#   sudo ./tools/mac-runner/setup.sh            install
#   sudo ./tools/mac-runner/setup.sh --remove   undo
# Install: downloads the runner config.json pins and checks its size and checksum; makes a hidden
# account, _forgerunner, that has no password and isn't an administrator; checks that it can't read
# the caller's folders; and copies the scripts, root-owned, to /usr/local/libexec/forge-mac-runner.
# It registers nothing with GitHub and starts nothing, now or at login.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
source_folder=$(cd "$(dirname "$0")" && pwd)
installed=/usr/local/libexec/forge-mac-runner
user=_forgerunner
id=471
home=/var/forge-runner
fail() { echo "setup: $1" >&2; exit 1; }
[ "$(uname)" = Darwin ] || fail "this is for a Mac"
[ "$(id -u)" = 0 ] && [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != root ] || fail "run it with sudo, from your own account"

remove() {
  if id "$user" > /dev/null 2>&1; then
    pkill -KILL -u "$user" 2>/dev/null || true
    crontab -u "$user" -r 2>/dev/null || true
    dscl . -delete "/Users/$user"
  fi
  if dscl . -read "/Groups/$user" > /dev/null 2>&1; then dscl . -delete "/Groups/$user"; fi
  rm -rf "$home" "$installed"
}
if [ "${1:-}" = --remove ]; then remove; echo "setup: the runner, its account and its files are gone"; exit 0; fi
[ $# = 0 ] || fail "usage: sudo $0 [--remove]"
if id "$user" > /dev/null 2>&1 || [ -e "$installed" ]; then fail "already set up; to start over: sudo $0 --remove"; fi
[ -z "$(dscl . -list /Users UniqueID | awk -v id="$id" '$2 == id')" ] || fail "user number $id is taken"
[ -z "$(dscl . -list /Groups PrimaryGroupID | awk -v id="$id" '$2 == id')" ] || fail "group number $id is taken"

value() { plutil -extract "runner.$1" raw "$source_folder/config.json"; }
download=$(mktemp -d)
trap 'rm -rf "$download"' EXIT
curl -fsSL -o "$download/runner.tar.gz" "$(value url)"
[ "$(stat -f %z "$download/runner.tar.gz")" = "$(value size)" ] || fail "the download's size isn't the one config.json names"
[ "$(shasum -a 256 "$download/runner.tar.gz" | cut -d ' ' -f 1)" = "$(value sha256)" ] || fail "the download's checksum isn't the one config.json names"

trap 'rm -rf "$download"; remove; echo "setup: stopped, and everything it made is gone" >&2' EXIT
# A group of its own: in staff, like people's accounts, it could read what they share with staff.
dscl . -create "/Groups/$user" PrimaryGroupID "$id"
dscl . -create "/Users/$user" UniqueID "$id"
dscl . -create "/Users/$user" PrimaryGroupID "$id"
dscl . -create "/Users/$user" RealName "Forge Mac runner"
dscl . -create "/Users/$user" NFSHomeDirectory "$home"
dscl . -create "/Users/$user" UserShell /usr/bin/false
dscl . -create "/Users/$user" IsHidden 1
dscl . -create "/Users/$user" Password '*'
install -d -o "$user" -g "$user" -m 700 "$home"

owner_home=$(dscl . -read "/Users/$SUDO_USER" NFSHomeDirectory | awk '{print $2}')
for folder in "" /Development /Documents /Desktop /Library /.ssh /.config /.claude /.cargo; do
  if [ -e "$owner_home$folder" ] && sudo -u "$user" test -r "$owner_home$folder"; then
    fail "the runner's account could read $owner_home$folder; close that folder to other accounts first"
  fi
done

install -d -o root -g wheel -m 755 "$(dirname "$installed")" "$installed"
install -o root -g wheel -m 755 "$source_folder"/{gate.sh,one-job.sh,session.sh} "$installed"
install -o root -g wheel -m 644 "$source_folder/config.json" "$installed"
install -o root -g wheel -m 644 "$download/runner.tar.gz" "$installed/actions-runner.tar.gz"
trap 'rm -rf "$download"' EXIT
echo "setup: ready, and off. Nothing is registered with GitHub."
