#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Inside a virtual Mac: builds the app at a commit of main with Xcode's build cache on, and leaves the
# cache, the downloaded packages and a simulator that has started once. The folders and the options are
# those of the test job in forge-ios's apple.yml, because the cache only helps the same build.
# Usage: prepare-forge-ios.sh <commit>
set -euo pipefail
commit=$1
xcode=27.2 ios=27.2 device="iPhone 18 Pro Max"
work="$HOME/actions-runner/_work"   # GitHub's runner builds here
cache="$HOME/forge-cache"           # a job turns the cache on when this folder is there

sudo xcode-select -s "/Applications/Xcode_$xcode.app"
xcodebuild -version
rm -rf "$work" "$cache"
mkdir -p "$work/_temp" "$cache"
git clone --quiet https://github.com/h3ckman/forge-ios.git "$work/forge-ios/forge-ios"
cd "$work/forge-ios/forge-ios"
git checkout --quiet --detach "$commit"

simulator=$(xcrun simctl list devices available -j | python3 -Ic '
import json, sys
name, ios = sys.argv[1:]
found = [d["udid"] for r, ds in json.load(sys.stdin)["devices"].items() if r.endswith("iOS-" + ios.replace(".", "-")) for d in ds if d["name"] == name]
if not found: sys.exit("prepare: no " + name + " on iOS " + ios)
print(found[0])' "$device" "$ios")

xcodebuild build-for-testing -quiet -project Forge.xcodeproj -scheme Forge -testPlan Forge \
  -destination "platform=iOS Simulator,id=$simulator" -derivedDataPath "$work/_temp/dd" \
  ARCHS=arm64 COMPILATION_CACHE_ENABLE_CACHING=YES COMPILATION_CACHE_CAS_PATH="$cache/xcode"
[ -n "$(ls -A "$cache/xcode")" ] || { echo "prepare: the build left no cache" >&2; exit 1; }

xcrun simctl bootstatus "$simulator" -b > /dev/null
xcrun simctl shutdown "$simulator"
echo "$commit" > "$cache/commit"
cd "$HOME"
rm -rf "$work"
