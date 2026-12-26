#!/usr/bin/env bash
set -euo pipefail

# Screenshot helper using grim + slurp + wl-copy.
if ! command -v grim >/dev/null 2>&1 || ! command -v slurp >/dev/null 2>&1; then
    notify-send -u critical "Screenshot Failed" "grim/slurp are not installed."
    exit 1
fi

dir="$HOME/Pictures/Screenshots"
mkdir -p "$dir"
file="$dir/$(date +%Y%m%d_%H%M%S).png"

mode="${1:-region}"
if [ "$mode" = "full" ]; then
    grim "$file"
else
    region="$(slurp)" || exit 0
    [ -z "$region" ] && exit 0
    grim -g "$region" "$file"
fi

if command -v wl-copy >/dev/null 2>&1; then
    wl-copy < "$file"
fi
notify-send "Screenshot Saved" "$file" -i "$file"
