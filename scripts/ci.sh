#!/usr/bin/env bash
#
# Runs all checks of this repo. This is the one source of truth: GitHub Actions
# only installs tools and calls this script. GitHub runs it on Linux and on a Mac,
# so it also finds a difference between the two.
#
# Usage:
#   scripts/ci.sh
#
# It works from any folder, on macOS (with Xcode) and on Linux (with Swift).
# Linux cannot build the app, so it skips that check.
# The lint of the shell scripts needs shellcheck, and the lint of the GitHub workflow
# needs actionlint. Without them, the script skips these checks and says so. To
# install them on a Mac: brew install shellcheck actionlint
# The script does not use the network. The checks run at the same time. The script shows
# the output of each check that fails, and stops with a non-zero status.

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# The Command Line Tools alone cannot run the tests, so use Xcode. This changes
# only this script, not the setting of xcode-select.
if [[ "$(uname)" == "Darwin" ]]; then
  export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
fi

logs="$(mktemp -d)"
# Also stops the checks that still run, for example after Ctrl-C.
trap 'kill $(jobs -p) 2>/dev/null || true; rm -rf "$logs"' EXIT
names=()
pids=()

# start <name> <command...>: runs a check in the background. Each check needs its own build folder.
start() {
  echo "==> Start: $1"
  "${@:2}" >"$logs/${#names[@]}" 2>&1 &
  names+=("$1")
  pids+=("$!")
}

# start_tool <name> <tool> <arguments...>: as start, but skips the check if the tool is not installed.
start_tool() {
  if command -v "$2" >/dev/null; then
    start "$@"
  else
    echo "==> SKIPPED: $1. Install $2 to run it."
  fi
}

# To correct the format: swift format --in-place --recursive .
# Do not give it a list of folders, because it does not report a folder that is missing.
start "Swift format" swift format lint --strict --recursive --parallel .
start_tool "Shell script lint" shellcheck scripts/*.sh
start_tool "Workflow lint" actionlint
start "Astronomy Engine tests" swift test --package-path Packages/AstronomyEngine
start "Sky Report tests" swift test --package-path Packages/SkyReports
if [[ "$(uname)" == "Darwin" ]]; then
  start "App build for the iOS simulator" xcodebuild build -quiet \
    -project Yalda.xcodeproj -scheme Yalda -derivedDataPath .build/app \
    -destination "generic/platform=iOS Simulator" ARCHS="$(uname -m)" CODE_SIGNING_ALLOWED=NO
else
  echo "==> SKIPPED: App build. It needs macOS with Xcode, so run this script on a Mac also."
fi

failed=0
for i in "${!names[@]}"; do
  if wait "${pids[$i]}"; then
    echo "==> Passed: ${names[$i]}"
    grep "Test run with .* passed" "$logs/$i" || true
  else
    failed=1
    echo "==> FAILED: ${names[$i]}"
    cat "$logs/$i"
  fi
done
exit "$failed"
