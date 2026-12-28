#!/bin/bash
# build.sh -- makes the Windows download, build/GrandTheftFriendo-<version>-windows.zip, on Linux.
#
# The release workflow (.github/workflows/release.yml) runs this; it works the same on any Linux machine with
#   godot 4.8 on PATH (or GODOT_CMD) and its Windows export template
#   Blender 5.3.1 at $ETK_BLENDER_HOME/5.3.1/blender, or Docker
#   the submodules in lib/ checked out
# The version is config/version in project.godot.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

SH=lib/edub-toolkit/addons/edub_toolkit/sh
export GODOT_CMD="${GODOT_CMD:-$(command -v godot)}"
export ETK_RELEASE_SKIP_TEMPLATE_CHECK=1   # it looks in %APPDATA%, which is Windows only
version="$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)"
[ -n "$version" ] || { echo "build.sh: no config/version in project.godot" >&2; exit 1; }

# The toolkit is committed from Windows, so its scripts arrive without the executable bit.
git -C lib/edub-toolkit config core.fileMode false
for path in $(git config -f .gitmodules --get-regexp '\.path$' | cut -d' ' -f2); do
    [ -n "$(ls -A "$path" 2> /dev/null)" ] || { echo "build.sh: $path is empty; run git submodule update --init" >&2; exit 1; }
done
chmod +x "$SH"/*.sh

echo "=== addons and cars ==="
bash "$SH/link-addons.sh"
# Without the class list, which Godot itself only writes at the import, a fresh checkout prints a page of errors here.
mkdir -p .godot
[ -f .godot/global_script_class_cache.cfg ] ||
    python3 -I "$SH/lib/class_cache_gen.py" . .godot/global_script_class_cache.cfg
"$GODOT_CMD" --headless --script res://tools/release/build_cars.gd

echo "=== import ==="
"$GODOT_CMD" --headless --editor --import 2>&1 | tee build-import.log
! grep -E 'SCRIPT ERROR|Parse Error|is not built' build-import.log || { echo "build.sh: the import had errors" >&2; exit 1; }
rm build-import.log

echo "=== export ==="
bash "$SH/release.sh" windows

zip="GrandTheftFriendo-$version-windows.zip"
rm -f "build/$zip"
(cd build/windows && python3 -m zipfile -c "../$zip" ./*)
echo "built build/$zip"
