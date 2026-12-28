#!/bin/bash
# add_notices.sh <build folder> -- puts CREDITS.md and LICENSES.txt beside the game. Run by the toolkit's release.sh.
set -euo pipefail
out="$1"
cp CREDITS.md "$out/"
"${GODOT_CMD:-godot}" --headless --script res://tools/release/write_licenses.gd -- "$out/LICENSES.txt" > /dev/null
{ printf '\n---- G.U.I.D.E ----\n\n'; cat addons/guide/LICENSE.md; } >> "$out/LICENSES.txt"
find lib/edub-toolkit/addons/guide -iname 'OFL*' -exec sh -c 'printf "\n---- Lato ----\n\n"; cat "$1"' _ {} \; >> "$out/LICENSES.txt"
