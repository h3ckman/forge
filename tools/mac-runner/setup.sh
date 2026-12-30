#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Gets this Mac ready to run a chosen GitHub job in a throwaway virtual Mac, or takes it all away.
# Alex runs it, without sudo; it asks for his password once:
#   ./tools/mac-runner/setup.sh            install, or finish an install that stopped
#   ./tools/mac-runner/setup.sh --remove   undo, the 94 GB image included, whoever downloaded it
# A stopped download goes on where it was, unless Ctrl-C stopped it: then Tart throws it away. So does
# any Tart command but pull, so nothing here runs one before the download is whole.
# config.json pins every download. The password is for one file: Softnet, which keeps a virtual Mac
# away from the home network and this Mac, needs administrator rights to start. So a copy goes in a
# folder only an administrator can change, and gets those rights after its fingerprint is checked.
# Each run of Softnet changes one entry of this Mac's network settings, "bootpd": how long virtual
# machines keep an address. The settings are saved first, and --remove puts that entry back.
# Nothing is registered with GitHub, and nothing starts now or at login.
# As root, only the system's own programs, from the first one on.
if [ "${1:-}" = --as-root ]; then export PATH=/usr/bin:/bin:/usr/sbin:/sbin; fi
source_folder=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root_folder=/usr/local/libexec/forge-mac-runner
settings=/Library/Preferences/SystemConfiguration/com.apple.InternetSharing.default.plist
support="$HOME/Library/Application Support/forge-mac-runner"
tart_home=${TART_HOME:-$HOME/.tart}
tab=$'\t'
newline=$'\n'
spare_gb=20   # stays free for builds
say() { echo "setup: $1"; }
complain() { echo "setup: $1" >&2; return 1; }
# has_line <lines> <line>. In bash itself: a here-string is a temporary file, and on a full disk it comes out empty.
has_line() { case "$newline$1$newline" in *"$newline$2$newline"*) return 0 ;; esac; return 1; }
sum() { shasum -a 256 "$1" | cut -d ' ' -f 1; }

# --- With the password: these run as root, from "setup.sh --as-root"

# A real folder that belongs to root and that no one else can change.
trusted() { [ -n "$(find "$1" -maxdepth 0 -type d -user 0 ! -perm -g+w ! -perm -o+w 2>/dev/null)" ]; }

# A file of root's that no one else can change, with administrator rights.
has_rights() { [ -n "$(find "$1" -maxdepth 0 -type f -user 0 -perm -4000 ! -perm -g+w ! -perm -o+w 2>/dev/null)" ]; }
settings_saved() { [ -e "$root_folder/settings-before.plist" ] || [ -e "$root_folder/no-settings-before" ]; }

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
  if settings_saved; then return 0; fi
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
  if ! settings_saved; then
    [ ! -e "$root_folder/softnet" ] || complain "Softnet is in $root_folder, but the network settings from before it weren't saved" || return 1
    rm -rf "$root_folder"   # set-up or removal stopped halfway, and Softnet can't have run since
    return
  fi
  rm -f "$root_folder/softnet" "$root_folder/softnet.new" || return 1
  restore_settings || complain "couldn't put the network settings back; $root_folder keeps the ones from before" || return 1
  rm -rf "$root_folder"
}

# --- Without it

value() { python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))[sys.argv[2]][sys.argv[3]])' "$source_folder/config.json" "$1" "$2"; }
free_gb() { df -g "$HOME" | awk 'NR == 2 { print $4 }'; }
# What a stopped download already takes of the room the image needs.
used_gb() { du -sg "$tart_home/tmp" 2>/dev/null | awk '{ print $1 }'; }
tart_program() { echo "$support/tart-$(value tart version)/tart.app/Contents/MacOS/tart"; }
# Without TART_NO_AUTO_PRUNE, Tart may delete other images when space is short.
tart() { TART_HOME="$tart_home" TART_NO_AUTO_PRUNE=1 "$(tart_program)" "$@"; }
# Fails only if Tart answers without that name; if Tart doesn't answer, everything stops.
listed() {
  local names
  names=$(tart list --quiet) || { complain "Tart can't list its virtual Macs"; exit 1; }
  has_line "$names" "$1"
}
# Where Tart 2.43.0 keeps an image, and where it puts one it's still downloading.
image_folder() { echo "$tart_home/cache/OCIs/${1/@//}"; }
partial_folder() { echo "$tart_home/tmp/$(md5 -q -s "$1")"; }
as_root() { sudo /bin/bash -p "$source_folder/setup.sh" --as-root "$@"; }

# Adds a line to $support/made, before the thing it names is made; --remove works from it. A line is
# <image or excluded>, a tab, a Tart folder and, for an image, a tab and its name.
record() {
  local lines=''
  if [ -e "$support/made" ]; then lines=$(cat "$support/made") || complain "can't read $support/made" || return 1; fi
  if has_line "$lines" "$1"; then return 0; fi
  if echo "$1" >> "$support/made" && lines=$(cat "$support/made") && has_line "$lines" "$1"; then return 0; fi
  complain "can't write to $support/made"
}

# 0 if Time Machine leaves the folder out, 1 if it doesn't, 2 if it won't say.
excluded() {
  case "$(tmutil isexcluded "$1")" in
    "[Excluded]"*) return 0 ;;
    "[Included]"*) return 1 ;;
  esac
  return 2
}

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
  local name image needed free
  image=$(image) || return 1
  mkdir -p "$support/downloads" "$tart_home" || return 1
  for name in tart softnet runner; do
    fetch "$(value $name url)" "$(download $name)" "$(value $name size)" "$(value $name sha256)" || return 1
  done
  unpack "$(download tart)" "$support/tart-$(value tart version)" tart.app/Contents/MacOS/tart || return 1
  unpack "$(download softnet)" "$support/softnet-$(value softnet version)" softnet || return 1
  record "image$tab$tart_home$tab$image" || return 1
  if [ ! -e "$(image_folder "$image")/config.json" ]; then
    needed=$(($(value image disk_gb) + spare_gb))
    free=$(($(free_gb) + $(used_gb || true) + 0))
    [ "$free" -ge "$needed" ] || complain "the image needs $needed GB, and this Mac has $free" || return 1
  fi

  if ! softnet_ready; then
    say "your password is for Softnet, the filter that keeps a virtual Mac off your network"
    as_root install "$support/softnet-$(value softnet version)/softnet" "$(value softnet binary_sha256)" || complain "Softnet isn't installed" || return 1
  fi
  # The image can be downloaded again, so it stays out of backups. An exclusion from before isn't ours to remove.
  excluded "$tart_home" || {
    [ $? = 1 ] || complain "Time Machine doesn't say whether it backs up $tart_home" || return 1
    record "excluded$tab$tart_home" || return 1
    tmutil addexclusion "$tart_home" || complain "couldn't leave $tart_home out of Time Machine" || return 1
  }
  if [ ! -e "$(image_folder "$image")/config.json" ]; then
    say "downloading the virtual Mac, 77 GB. If it stops, run this again and it goes on; Ctrl-C throws it away"
    tart pull "$image" || return 1
  fi
  listed "$image" || complain "Tart doesn't list $image" || return 1
  say "ready, and off. Nothing is registered with GitHub."
}

softnet_ready() {
  settings_saved && trusted "$root_folder" && has_rights "$root_folder/softnet" && [ "$(sum "$root_folder/softnet")" = "$(value softnet binary_sha256)" ]
}

# Everything is checked and named before anything goes. Copies are named forge-mac-<label>, and the
# ones with a build cache forge-mac-prepared-<repo>.
take_away() {
  local IFS=$newline tart_home lines='' line homes='' names name image doomed='' left=0
  if [ ! -e "$support" ] && [ ! -e "$root_folder" ]; then say "nothing to remove"; return 0; fi
  if [ -e "$support/made" ]; then lines=$(cat "$support/made") || complain "can't read $support/made" || return 1; fi
  for line in $lines; do
    tart_home=${line#*"$tab"}
    tart_home=${tart_home%%"$tab"*}
    has_line "$homes" "$tart_home" || homes="$homes$newline$tart_home"
  done
  [ -z "$homes" ] || [ -x "$(tart_program)" ] || complain "Tart isn't in $support, so its virtual Macs can't be listed; run $0 first" || return 1

  for tart_home in $homes; do
    if [ ! -d "$tart_home" ]; then
      [ -d "$(dirname "$tart_home")" ] || complain "$tart_home isn't there; if it's on another disk, plug that in" || return 1
      continue   # someone deleted it, and what was in it
    fi
    names=$(tart list --quiet) || complain "Tart can't list its virtual Macs in $tart_home" || return 1   # this also clears a stopped download
    for name in $names; do
      case $name in
        forge-mac-prepared-*) doomed="$doomed$newline$tart_home$tab$name" ;;
        forge-mac-*)
          complain "a run has a virtual Mac here; first: ./tools/mac-runner/mac_runner.py stop <repo>"
          return 1
          ;;
        *) if has_line "$lines" "image$tab$tart_home$tab$name"; then doomed="$doomed$newline$tart_home$tab$name"; fi ;;
      esac
    done
    for line in $lines; do
      image=${line##*"$tab"}
      [ "$line" = "image$tab$tart_home$tab$image" ] || continue
      [ ! -e "$(partial_folder "$image")" ] || complain "$image is still downloading; stop that first" || return 1
    done
  done
  say "this goes: Softnet, $support"
  for line in $doomed; do say "this goes: ${line#*"$tab"}, in ${line%%"$tab"*}"; done

  if [ -e "$root_folder" ]; then
    say "your password is for taking Softnet away"
    as_root remove || return 1
  fi
  for line in $doomed; do
    tart_home=${line%%"$tab"*}
    name=${line#*"$tab"}
    tart delete "$name" < /dev/null
    ! listed "$name" || complain "$name is still here" || return 1
  done
  for tart_home in $homes; do
    if [ -d "$tart_home" ] && has_line "$lines" "excluded$tab$tart_home"; then
      if excluded "$tart_home"; then tmutil removeexclusion "$tart_home"; fi
      excluded "$tart_home"
      [ $? = 1 ] || complain "Time Machine still leaves $tart_home out, or doesn't say" || left=1
    fi
  done
  [ "$left" = 0 ] || return 1
  rm -rf "$support" || return 1
  say "gone. The Tart folder itself stays."
}

main() {
  [ "$(uname)" = Darwin ] || complain "this is for a Mac" || return 1
  if [ "${1:-}" = --as-root ]; then
    [ "$(id -u)" = 0 ] || complain "--as-root is for setup.sh itself" || return 1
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
