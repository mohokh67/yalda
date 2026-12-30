#!/bin/sh
# PROTOTYPE, throwaway. Builds the app, installs it on its own simulator and starts it.
# Usage: ./run.sh [launch arguments]
#   ./run.sh
#   ./run.sh -design B -case evening -mode dark -screen widgets
# Arguments: -design A|B|C  -case day|evening|polar|noplace  -mode light|dark  -screen main|widgets  -page 0|1|2  -bar on|off
set -eu
here=$(cd "$(dirname "$0")" && pwd)
build="${BUILD_DIR:-$here/build}"
name="yalda-prototype"
bundle="prototype.yalda.mainscreen"

device=$(xcrun simctl list devices | grep "$name (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
if [ -z "$device" ]; then
  device=$(xcrun simctl create "$name" "iPhone 18 Pro")
fi
xcodebuild -quiet -project "$here/YaldaPrototype.xcodeproj" -scheme YaldaPrototype \
  -destination "id=$device" -derivedDataPath "$build" build
xcrun simctl bootstatus "$device" -b >/dev/null
[ "${HEADLESS:-}" = 1 ] || open -a Simulator --args -CurrentDeviceUDID "$device"
xcrun simctl install "$device" "$build/Build/Products/Debug-iphonesimulator/YaldaPrototype.app"
xcrun simctl launch --terminate-running-process "$device" "$bundle" "$@"
