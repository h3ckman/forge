#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Gets this Mac ready to run a chosen GitHub job in a throwaway virtual Mac, or takes it all away.
# Alex runs it, without sudo; it asks for his password once:
#   ./tools/mac-runner/setup.sh            install, or finish an install that stopped
#   ./tools/mac-runner/setup.sh --remove   undo, the 94 GB image included
# config.json pins every download. The password is for one file: Softnet, which keeps a virtual Mac
# away from the home network and this Mac, needs administrator rights to start. So a copy goes in a
# folder only an administrator can change, and gets those rights after its fingerprint is checked.
# Each run of Softnet changes one entry of this Mac's network settings, "bootpd": how long virtual
# machines keep an address. The settings are saved first, and --remove puts that entry back.
# Nothing is registered with GitHub, and nothing starts now or at login.
source_folder=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root_folder=/usr/local/libexec/forge-mac-runner
settings=/Library/Preferences/SystemConfiguration/com.apple.InternetSharing.default.plist
support="$HOME/Library/Application Support/forge-mac-runner"
tart_home=${TART_HOME:-$HOME/.tart}
spare_gb=20   # stays free for builds
say() { echo "setup: $1"; }
complain() { echo "setup: $1" >&2; return 1; }
sum() { shasum -a 256 "$1" | cut -d ' ' -f 1; }

# --- With the password: these run as root, from "setup.sh --as-root"

# A real folder that belongs to root and that no one else can change.
trusted() { [ -n "$(find "$1" -maxdepth 0 -type d -user 0 ! -perm -g+w ! -perm -o+w 2>/dev/null)" ]; }

# install_as_root <Softnet's file> <its SHA-256>
install_as_root() {
  local folder new="$root_folder/softnet.new"
  for folder in "$(dirname "$root_folder")" "$root_folder"; do
    trusted "$(dirname "$folder")" || complain "$(dirname "$folder") isn't a folder that only an administrator can change" || return 1
    [ -e "$folder" ] || install -d -o root -g wheel -m 755 "$folder" || return 1
    trusted "$folder" || complain "$folder isn't a folder that only an administrator can change" || return 1
  done
  save_settings || return 1
  install -o root -g wheel -m 600 "$1" "$new" || return 1
  if [ "$(sum "$new")" != "$2" ]; then
    rm -f "$new"
    complain "Softnet's fingerprint isn't the one config.json names, so it got no rights"
    return 1
  fi
  mv -f "$new" "$root_folder/softnet" && give_rights "$root_folder/softnet"
}

# Whoever starts this file runs it as root.
give_rights() {
  if chmod 4755 "$1" && [ -u "$1" ]; then return 0; fi
  complain "$1 didn't get administrator rights"
}

# Once only: after Softnet has run, the settings are no longer the ones from before.
save_settings() {
  if [ -e "$root_folder/settings-before.plist" ] || [ -e "$root_folder/no-settings-before" ]; then return 0; fi
  [ ! -e "$root_folder/softnet" ] || complain "Softnet is in $root_folder, but the network settings from before it aren't" || return 1
  if [ -e "$settings" ]; then
    cp -p "$settings" "$root_folder/settings-before.plist.new" && mv "$root_folder/settings-before.plist.new" "$root_folder/settings-before.plist"
  else
    install -m 644 /dev/null "$root_folder/no-settings-before"
  fi
}

# Puts back the one entry that Softnet writes, so that later changes by anyone else stay.
restore_settings() {
  local before="$root_folder/settings-before.plist" entry="$root_folder/bootpd.plist" edit=/usr/libexec/PlistBuddy
  [ -e "$before" ] || [ -e "$root_folder/no-settings-before" ] || complain "the network settings from before weren't saved" || return 1
  if [ ! -e "$settings" ]; then
    [ ! -e "$before" ] || cp -p "$before" "$settings"
    return
  fi
  plutil -lint -s "$settings" || return 1
  if plutil -extract bootpd xml1 -o /dev/null "$settings" > /dev/null 2>&1; then
    "$edit" -c "Delete :bootpd" "$settings" || return 1
  fi
  if [ -e "$before" ]; then
    if plutil -extract bootpd xml1 -o "$entry" "$before" > /dev/null 2>&1; then
      "$edit" -c "Add :bootpd dict" -c "Merge $entry :bootpd" "$settings" > /dev/null || return 1
    fi
  elif [ "$(plutil -convert json -o - "$settings")" = "{}" ]; then
    rm "$settings"
  fi
}

remove_as_root() {
  [ -e "$root_folder" ] || return 0
  rm -f "$root_folder/softnet" "$root_folder/softnet.new" || return 1
  restore_settings || complain "couldn't put the network settings back; $root_folder keeps the ones from before" || return 1
  rm -rf "$root_folder"
}

# --- Without it

value() { python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))[sys.argv[2]][sys.argv[3]])' "$source_folder/config.json" "$1" "$2"; }
free_gb() { df -g "$HOME" | awk 'NR == 2 { print $4 }'; }
# Without this setting, Tart may delete other images when space is short.
tart() { TART_NO_AUTO_PRUNE=1 "$support/tart-$(value tart version)/tart.app/Contents/MacOS/tart" "$@"; }
# Fails only if Tart answers without that name; if Tart doesn't answer, everything stops.
listed() {
  local names
  names=$(tart list --quiet) || { complain "Tart can't list its virtual Macs"; exit 1; }
  grep -q -x -F -- "$1" <<< "$names"
}
as_root() { sudo /bin/bash "$source_folder/setup.sh" --as-root "$@"; }

matches() { [ -f "$1" ] && [ "$(wc -c < "$1" | tr -d ' ')" = "$2" ] && [ "$(sum "$1")" = "$3" ]; }

# fetch <address> <file> <size> <SHA-256>
fetch() {
  if matches "$2" "$3" "$4"; then return 0; fi
  if curl -fsSL -o "$2.new" "$1" && matches "$2.new" "$3" "$4"; then mv -f "$2.new" "$2"; return; fi
  rm -f "$2.new"
  complain "$1 didn't arrive, or isn't the file config.json names"
}

# Where a download is kept, by its name in config.json.
download() {
  case $1 in
    runner) echo "$support/downloads/$(basename "$(value runner url)")" ;;
    *) echo "$support/downloads/$1-$(value "$1" version).tar.gz" ;;
  esac
}

# unpack <archive> <folder> <a file it must hold>
unpack() {
  [ ! -e "$2/$3" ] || return 0
  rm -rf "$2" "$2.new"
  if mkdir -p "$2.new" && tar -xzf "$1" -C "$2.new" && [ -e "$2.new/$3" ] && mv "$2.new" "$2"; then return 0; fi
  complain "couldn't unpack $1"
}

image() { echo "$(value image name)@$(value image digest)"; }

set_up() {
  local name image needed
  image=$(image) || return 1
  mkdir -p "$support/downloads" "$tart_home" || return 1
  for name in tart softnet runner; do
    fetch "$(value $name url)" "$(download $name)" "$(value $name size)" "$(value $name sha256)" || return 1
  done
  unpack "$(download tart)" "$support/tart-$(value tart version)" tart.app/Contents/MacOS/tart || return 1
  unpack "$(download softnet)" "$support/softnet-$(value softnet version)" softnet || return 1
  if ! listed "$image"; then
    needed=$(($(value image disk_gb) + spare_gb))
    [ "$(free_gb)" -ge "$needed" ] || complain "the image needs $needed GB free, and this Mac has $(free_gb)" || return 1
  fi

  say "your password is for Softnet, the filter that keeps a virtual Mac off your network"
  as_root install "$support/softnet-$(value softnet version)/softnet" "$(value softnet binary_sha256)" || complain "Softnet isn't installed" || return 1
  # The image can be downloaded again, so it stays out of backups.
  tmutil addexclusion "$tart_home" || complain "couldn't leave $tart_home out of Time Machine" || return 1
  if ! listed "$image"; then
    say "downloading the virtual Mac, 77 GB; if it stops, run this again"
    tart pull "$image" || return 1
    listed "$image" || complain "Tart doesn't list $image" || return 1
  fi
  say "ready, and off. Nothing is registered with GitHub."
}

# Copies are named forge-mac-<label>, and the ones with a build cache forge-mac-prepared-<repo>.
take_away() {
  local names='' name
  if [ -x "$support/tart-$(value tart version)/tart.app/Contents/MacOS/tart" ]; then
    names=$(tart list --quiet) || complain "Tart can't list its virtual Macs" || return 1
    if grep '^forge-mac-' <<< "$names" | grep -q -v '^forge-mac-prepared-'; then
      complain "a run has a virtual Mac here; first: ./tools/mac-runner/mac_runner.py stop <repo>"
      return 1
    fi
    names=$(grep -x -e 'forge-mac-prepared-.*' -e "$(image)" <<< "$names")
  elif [ -n "$(find "$tart_home" -mindepth 2 -maxdepth 2 -not -name '.*' 2>/dev/null | head -n 1)" ]; then
    complain "Tart isn't in $support, so its virtual Macs can't be listed; run $0 first"
    return 1
  fi
  say "your password is for taking Softnet away"
  as_root remove || return 1
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    tart delete "$name" < /dev/null
    ! listed "$name" || complain "$name is still here" || return 1
  done <<< "$names"
  [ ! -e "$tart_home" ] || tmutil removeexclusion "$tart_home"
  rm -rf "$support" || return 1
  say "gone: the tools, Softnet, the virtual Macs and their image. $tart_home itself stays."
}

main() {
  [ "$(uname)" = Darwin ] || complain "this is for a Mac" || return 1
  if [ "${1:-}" = --as-root ]; then
    [ "$(id -u)" = 0 ] || complain "--as-root is for setup.sh itself" || return 1
    PATH=/usr/bin:/bin:/usr/sbin:/sbin
    umask 022
    case "$2:$#" in
      install:4) install_as_root "$3" "$4" ;;
      remove:2) remove_as_root ;;
      *) return 2 ;;
    esac
    return
  fi
  [ "$(id -u)" != 0 ] || complain "run it without sudo; it asks for your password itself" || return 1
  case "$*" in
    "") set_up ;;
    --remove) take_away ;;
    *) complain "usage: $0 [--remove]" ;;
  esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then main "$@"; fi
