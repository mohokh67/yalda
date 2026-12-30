#!/usr/bin/env bash
#
# Runs all checks of this repo. This is the one source of truth: GitHub Actions
# only calls this script. GitHub uses Linux, so a difference between macOS and
# Linux shows only there.
#
# Usage:
#   scripts/ci.sh
#
# It works from any folder, on macOS (with Xcode) and on Linux (with Swift).
# It does not use the network. It stops with a non-zero status at the first failure.

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# The Command Line Tools alone cannot run the tests, so use Xcode. This changes
# only this script, not the setting of xcode-select.
if [[ "$(uname)" == "Darwin" ]]; then
  export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
fi

echo "==> Astronomy Engine tests"
swift test --package-path Packages/AstronomyEngine
