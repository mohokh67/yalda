#!/bin/sh
# PROTOTYPE, throwaway. Takes a screenshot of each design, case, mode and page from the simulator.
# Run ./run.sh one time first: it builds and installs the app.
# Usage: ./screenshots.sh [designs] [cases] [modes] [pages]
# A page is one screen of scroll. Without [pages], each screen is taken from top to bottom, then the widgets.
#   ./screenshots.sh
#   ./screenshots.sh "A" "day evening" "dark" "0 widgets"
# Needs ImageMagick (magick) to make the images smaller. The images go to screenshots/.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
out="${OUT_DIR:-$here/screenshots}"
bundle="prototype.yalda.mainscreen"
device=$(xcrun simctl list devices booted | grep "yalda-prototype (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
raw=$(mktemp -d)
mkdir -p "$out"

for case in ${2:-day evening polar noplace}; do
  # The status bar shows the time of the phone. In the Polar Night case the phone is in London.
  case $case in
    day) time=14:20 ;; evening) time=18:36 ;; polar) time=10:10 ;; noplace) time=21:30 ;;
  esac
  xcrun simctl status_bar "$device" override --time "$time" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
  for design in ${1:-A B C}; do
    for mode in ${3:-light dark}; do
      # Design B and all "No Place" screens end after two pages.
      pages="0 1 2 widgets"
      if [ "$design" = B ] || [ "$case" = noplace ]; then pages="0 1 widgets"; fi
      for page in ${4:-$pages}; do
        if [ "$page" = widgets ]; then
          args="-screen widgets"; name="$design-$case-$mode-widgets"
        else
          args="-screen main -page $page"; name="$design-$case-$mode-main-$((page + 1))"
        fi
        # shellcheck disable=SC2086
        xcrun simctl launch --terminate-running-process "$device" "$bundle" \
          -design "$design" -case "$case" -mode "$mode" $args -bar off >/dev/null
        sleep "${WAIT:-2.2}"
        xcrun simctl io "$device" screenshot "$raw/$name.png" >/dev/null 2>&1
        # The lower part of the widget screen shows only empty icons.
        crop=100%x100%; [ "$page" = widgets ] && crop=100%x57%
        magick "$raw/$name.png" -gravity north -crop "$crop+0+0" +repage -resize 603x -quality 88 "$out/$name.jpg"
        echo "$name"
      done
    done
  done
done
xcrun simctl status_bar "$device" clear
rm -rf "$raw"
