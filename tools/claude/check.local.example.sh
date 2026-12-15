# SPDX-License-Identifier: MPL-2.0
# shellcheck shell=bash disable=SC2034
# An example layer for the repo check. Copy it to scripts/check.local.sh and keep only what the
# repo needs. scripts/check.sh sources it from the repo's root, so it sets variables and defines
# functions; it doesn't run anything itself. See tools/claude/check.sh for every variable and
# helper.

# Build for the simulator the repo's sessions use, so the check reuses their builds.
# session-start.sh reads the simulator's name from this line to warn when it isn't installed.
CHECK_XCODE_DESTINATION="platform=iOS Simulator,name=iPhone 17 Pro"
CHECK_XCODE_ARCHS=arm64

# Build only the main app; the second app builds in repo_checks when its folder changed.
CHECK_XCODE_SCHEMES="App"

# Checks to leave out, comma-separated.
CHECK_SKIP=""

# Runs last, after the base's checks, except with --staged.
repo_checks() {
  if changed '^Gallery/'; then
    xcode_build App.xcodeproj Gallery
  fi
  if changed '^rust/' && have cargo; then
    run clippy "rust" cargo clippy --manifest-path rust/Cargo.toml --workspace --quiet -- -D warnings
    run tests "rust" cargo test --manifest-path rust/Cargo.toml --workspace --quiet
  fi
}
