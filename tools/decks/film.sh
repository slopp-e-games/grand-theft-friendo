#!/bin/bash
# film.sh [out folder] -- films the Decks' block and joins the three shots into decks.mp4.
#
# Needs godot 4.8 (GODOT_CMD), ffmpeg and a display; `xvfb-run -a` will do for one, and then a picture takes seconds.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
out="$(realpath -m "${1:-recordings/decks}")"
mkdir -p "$out"
for shot in 1 2 3; do
    REC_READY_TIMEOUT_SECONDS=900 GODOT_SCRIPT_TIMEOUT=0 bash addons/edub_toolkit/sh/record.sh res://tools/decks/film.gd \
        --fps 30 --res 1280x720 --max-seconds 60 --out "$out/shot$shot" -- "shot=$shot" online=false look=1
    printf "file '%s'\n" "$out/shot$shot/film.mp4"  # file '/tmp/decks/shot1/film.mp4'
done > "$out/shots.txt"
ffmpeg -y -loglevel error -f concat -safe 0 -i <(grep '^file' "$out/shots.txt") -an -c:v libx264 -pix_fmt yuv420p -crf 20 -movflags +faststart "$out/decks.mp4"
echo "$out/decks.mp4"
