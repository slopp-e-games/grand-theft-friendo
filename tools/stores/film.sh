#!/bin/bash
# film.sh [out folder] -- films the clinic and the gear shop on the Decks, as stores.mp4.
#
# Needs godot 4.8 (GODOT_CMD), ffmpeg and a display; `xvfb-run -a` will do for one, and then a picture takes seconds.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
out="$(realpath -m "${1:-recordings/stores}")"
mkdir -p "$out"
REC_READY_TIMEOUT_SECONDS=1800 GODOT_SCRIPT_TIMEOUT=0 bash addons/edub_toolkit/sh/record.sh res://tools/stores/film.gd \
    --fps 30 --res 1280x720 --max-seconds 60 --out "$out" -- online=false look=2 colour=1 fitted=everything
ffmpeg -y -loglevel error -i "$out/film.mp4" -an -c:v libx264 -pix_fmt yuv420p -crf 20 -movflags +faststart "$out/stores.mp4"
echo "$out/stores.mp4"
