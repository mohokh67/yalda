#!/bin/sh
# PROTOTYPE, throwaway. Puts the most important screens and widgets of each design in one image.
# Run ./screenshots.sh first. Needs ImageMagick (magick).
# Usage: ./overview.sh
set -eu
cd "$(dirname "$0")/screenshots"
font=/System/Library/Fonts/Helvetica.ttc

# column <label> <main screenshot> <widget screenshot> <output>
column() {
  magick -background white \
    \( -size 440x44 -fill '#222222' -font "$font" -pointsize 24 -gravity center "caption:$1" \) \
    \( "$2" -resize 440x \) \( -size 440x16 xc:white \) \( "$3" -resize 440x \) -append -bordercolor white -border 10x10 "$4"
}
for design in A B C; do
  tmp=$(mktemp -d)
  column "Normal day, light" "$design-day-light-main-1.jpg" "$design-day-light-widgets.jpg" "$tmp/1.png"
  column "Lower part (widgets: dark)" "$design-day-light-main-2.jpg" "$design-day-dark-widgets.jpg" "$tmp/2.png"
  column "After Sunset, dark" "$design-evening-dark-main-1.jpg" "$design-evening-dark-widgets.jpg" "$tmp/3.png"
  column "Polar Night, light" "$design-polar-light-main-1.jpg" "$design-polar-light-widgets.jpg" "$tmp/4.png"
  column "No Place, dark" "$design-noplace-dark-main-1.jpg" "$design-noplace-dark-widgets.jpg" "$tmp/5.png"
  magick "$tmp"/?.png +append +repage -depth 8 "../overview-$design.png"
  rm -rf "$tmp"
done
