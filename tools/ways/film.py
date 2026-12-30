"""Films every way to get about, one after the other, into one mp4.

    GODOT=/path/to/godot python3 tools/ways/film.py [out folder] [part ...]

Needs ffmpeg and a display (`xvfb-run` will do). Each part is a script for `tools/together/driver.gd`, played in the Decks
and recorded by the toolkit's `record.sh`. For a quick, coarse try:
FILM_RES=480x270 FILM_FPS=10. On Linux the toolkit's scripts first need `chmod +x`, as in `tools/release/build.sh`.
"""

import concurrent.futures
import os
import pathlib
import subprocess
import sys

PROJECT = pathlib.Path(__file__).resolve().parent.parent.parent
GODOT = os.environ.get("GODOT", "godot")
RES = os.environ.get("FILM_RES", "1280x720")
FPS = os.environ.get("FILM_FPS", "30")
AT_ONCE = int(os.environ.get("FILM_AT_ONCE", "2"))

# Everything is played in the Decks: a deck at 14 m between towers, north is look 0, east look -90 and west look 90.
# name: (words on screen, where it starts as `at` takes it, script)
PARTS = {
    "flight": ("Flight/X on and off, Shift fast, Space up, Ctrl down", "0,100,0,14.2", [
        "wait 0.6", "press flight", "hold up", "wait 1.3", "loose up", "stick 0 1", "look 0 -10", "wait 1.2", "hold fast",
        "look 0 -28", "wait 1.2", "look 0 16", "wait 1.2", "look 0 8", "loose fast", "stick 0 0", "look 60 10", "wait 0.4"]),
    "jetpack": ("Jetpack/Space again in the air, hold it", "0,12,0,0.2", [
        "wait 0.4", "jump", "hold up", "wait 0.35", "press jetpack", "look 0 0", "wait 1.2", "stick 0 1", "wait 1", "release jetpack",
        "loose up", "wait 0.5", "press jetpack", "wait 0.4", "release jetpack", "until ground", "stick 0 0", "wait 0.6"]),
    "base": ("Base jump and parachute/run off a roof, Shift dives, T opens and cuts loose", "0,100,0,14.2", [
        "put -24 131 -35", "look -90 14", "until ground", "wait 0.3", "stick 0 1", "hold fast", "until air", "loose fast",
        "wait 1", "stick 0 0", "look 180 34", "hold fast", "stick 0 1", "wait 0.6", "stick 0.4 1", "wait 1", "stick 0 1", "until under 60",
        "loose fast", "press parachute", "look 180 14", "wait 1.4", "stick 0.7 0.3", "wait 0.7", "stick -0.7 0.3", "wait 0.8",
        "stick 0 0", "until under 18", "stick 0 -1", "until ground", "stick 0 0", "wait 0.6"]),
    "wingsuit": ("Wingsuit/R in the air, W dives, S pulls up", "0,100,0,14.2", [
        "put 0 112 165", "look 0 20", "wait 0.6", "press wingsuit", "wait 1.6", "stick 0 1", "wait 1.6", "stick 0 0",
        "wait 0.6", "stick 0 -1", "wait 1.6", "stick 0 0", "wait 0.4"]),
    "joined": ("Wingsuit with the jetpack/hold Space while gliding", "0,100,0,14.2", [
        "put 0 78 160", "look 0 14", "wait 0.3", "press wingsuit", "wait 1.2", "press jetpack", "wait 1.4", "look 0 -26",
        "wait 1.4", "look -25 -6", "wait 0.9", "release jetpack", "wait 0.6"]),
    "swing": ("Web swinging/hold the right mouse button, Space leaps off", "0,106,0,14.2", [
        "stick 0 1", "hold fast", "wait 0.8", "press web_swing", "wait 1.6", "release web_swing", "wait 0.4", "press web_swing",
        "wait 1.6", "release web_swing", "wait 0.4", "press web_swing", "wait 1.4", "hold up", "wait 0.2", "loose up",
        "wait 1.2"]),
    "grapple": ("Grapple hook/hold Q to aim, let go to shoot. Hold Space to fly on past the edge", "13,13,0,14.2", [
        "wait 0.2", "look -40 -46", "press grapple", "wait 0.9", "release grapple", "wait 0.9", "look -50 16", "wait 1.4",
        "put 0 1 8", "look 0 -30", "press grapple", "wait 0.7", "hold up", "release grapple", "wait 2.4", "loose up",
        "until ground", "wait 0.4"]),
    "all": ("All in one go", "0,100,0,14.2", [
        "put 0 84 165", "press flight", "look 0 14", "stick 0 1", "hold fast", "wait 0.9", "loose fast", "press wingsuit",
        "wait 1.2", "press jetpack", "wait 0.6", "release jetpack", "stick 0 1", "wait 0.6", "press web_swing", "wait 1",
        "hold up", "wait 0.2", "loose up", "wait 0.8", "press parachute", "look 0 14", "wait 0.9", "stick -0.7 0.4", "wait 0.8", "stick 0.4 1", "wait 0.6", "stick 0 1",
        "until under 30.5", "stick 0 -1", "until ground",
        "stick 0 0", "wait 0.8"]),
}

# Seconds left out at the start: the roofs of the Decks are drawn 1.1 m above their solid top, so the camera and feet dip into them.
SKIP = {"base": 3.2}


def film(name, out):
    """Records one part."""
    words, where, lines = PARTS[name]
    folder = out / name
    folder.mkdir(parents=True, exist_ok=True)
    script = folder / "script.txt"
    script.write_text("\n".join(lines + ["cut"]) + "\n")
    done = subprocess.run(
        ["bash", "lib/edub-toolkit/addons/edub_toolkit/sh/record.sh", "res://tools/ways/film.gd", "--fps", FPS, "--res", RES,
         "--max-seconds", "60", "--out", str(folder), "--", f"script={script}", f"at={where}", "look=1", "online=false",  # e.g. "at=0,100,0,14.2"
         "words=" + words.replace(" ", "_")],
        cwd=PROJECT, env=os.environ | {"GODOT_CMD": GODOT, "GODOT_SCRIPT_TIMEOUT": "0"}, capture_output=True, text=True)
    (folder / "log.txt").write_text(done.stdout + done.stderr)
    print(name, "done" if done.returncode == 0 else f"failed, see {folder}/log.txt", flush=True)  # e.g. "swing failed, see /tmp/film/swing/log.txt"
    return folder / "film.mp4"


def main():
    """Films the parts, then puts them one after the other."""
    out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "recordings/ways").resolve()
    names = sys.argv[2:] or list(PARTS)
    with concurrent.futures.ThreadPoolExecutor(AT_ONCE) as pool:
        films = list(pool.map(lambda name: film(name, out), names))
    if names != list(PARTS):
        return
    listed = out / "parts.txt"
    listed.write_text("".join(f"file '{path}'\ninpoint {SKIP.get(path.parent.name, 0)}\n" for path in films))  # e.g. "file '/tmp/film/swing/film.mp4'"
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", str(listed), "-an", "-c:v", "libx264",
                    "-crf", "21", "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(out / "ways.mp4")], check=True)
    print(out / "ways.mp4")


if __name__ == "__main__":
    main()
