"""Films two copies of the game meeting, from player two's view, into one mp4.

    GODOT=/path/to/godot python3 tools/together/film.py [out folder]

Needs what `test_together.py` needs, and ffmpeg, a display (`xvfb-run` will do) and the `faketime` package. A computer
without a graphics card draws a picture in a second or so, far too slow for two games that talk to each other. So both
games run on a clock that goes SLOW times slower (FILM_SLOW, 40 unless told), and the film is as fast as life.
"""

import os
import pathlib
import sys
import tempfile
import time

from test_together import PROJECT, ListeningLab, Player
from net_lab import GODOT, problem

SLOW = float(os.environ.get("FILM_SLOW", "40"))
FAKETIME = "/usr/lib/x86_64-linux-gnu/faketime/libfaketimeMT.so.1"
SH = "lib/edub-toolkit/addons/edub_toolkit/sh"


class Slowed(Player):
    """A player on the slow clock, filmed or not."""

    def __init__(self, lab, folder, name, at, look, colour, out=None):
        """Starts the game; `out` is where its film goes."""
        self.script = pathlib.Path(folder) / f"{name}.txt"  # e.g. "Ana.txt"
        self.script.write_text("")
        self.lines = 0
        slowed = pathlib.Path(folder) / "godot"
        slowed.write_text(f'#!/bin/bash\nLD_PRELOAD={FAKETIME} FAKETIME="+0 x{1.0 / SLOW:.5f}" exec {GODOT} "$@"\n')  # e.g. FAKETIME="+0 x0.02500"
        slowed.chmod(0o755)
        words = [f"script={self.script}", f"name={name}", f"at={at}", f"look={look}", f"colour={colour}"]  # e.g. "name=Ana", "look=2"
        if out is None:
            command = [str(slowed), "--headless", "--path", str(PROJECT), "res://tools/together/play.tscn", "--", *words]
        else:
            command = ["env", f"GODOT_CMD={slowed}", "REC_READY_TIMEOUT_SECONDS=600", "GODOT_SCRIPT_TIMEOUT=0", "bash",  # e.g. "GODOT_CMD=/tmp/x/godot"
                       f"{SH}/record.sh", "res://tools/together/film.gd", "--realtime", "--max-seconds", "90", "--out", str(out), "--", *words]
        self.machine = lab.add(name, command)


def wait(lab, what, until, minutes=30):
    """Carries packets until something is so."""
    print(time.strftime("%H:%M:%S"), what, flush=True)  # e.g. "14:02:11 the join"
    if not lab.run(minutes * 60, until):
        output = "".join(f"\n--- {m.name}\n{m.output()[-3000:]}" for m in lab.machines.values())  # e.g. "\n--- Bo\nLAB {...}"
        sys.exit(f"gave up waiting: {what}{output}")  # e.g. "gave up waiting: the join\n--- Bo\n..."


def main():
    """The story: Ana paints and kicks a can, alone. Bo comes round the corner."""
    out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "recordings/together").resolve()
    os.chdir(PROJECT)
    lab = ListeningLab()
    with tempfile.TemporaryDirectory() as folder:
        try:
            ana = Slowed(lab, folder, "Ana", "238,175.1,0", 2, 0)
            wait(lab, "Ana's city", lambda: ana.now())
            ana.do("spray", "walk 233 176.6", "walk 231.8 176.5", "kick", "walk 233 179.5", "look 0", "wait 1")
            wait(lab, "Ana paints and kicks a can", lambda: ana.is_done() and not ana.now()["moving"])
            bo = Slowed(lab, folder, "Bo", "293.6,203.5,10", 0, 1, out)
            wait(lab, "Bo's city", lambda: bo.now())
            assert bo.now()["players"] == 1 and bo.now()["stamps"] == 0
            bo.do("wait 1", "run 288.6 184.2", "run 262 181.2", "run 240.5 179", "walk 238 178.4", "look_at 237 2.6 173.5", "wait 1.2")
            wait(lab, "the join", lambda: bo.now()["players"] == 2 and ana.now()["players"] == 2)
            wait(lab, "Bo sees Ana's mark", bo.is_done)
            bo.do("tell")
            wait(lab, "where the can lies", bo.is_done)
            x, _, z = [line for line in bo.machine.lines if line["event"] == "state"][-1]["cans"]["35"]["place"]
            bo.do(f"walk {x + 2.4} {z + 0.6}", f"walk {x + 0.85} {z + 0.1}", "kick", "wait 0.3")  # e.g. "walk 229.4 177.1"
            wait(lab, "Bo kicks the can", bo.is_done)
            wait(lab, "Ana's game has it lying in the same place", lambda: not bo.now()["moving"] and not ana.now()["moving"])
            bo.do("tell", "walk 233 180.5")
            wait(lab, "Bo steps back", bo.is_done)
            x, _, z = [line for line in bo.machine.lines if line["event"] == "state"][-1]["cans"]["35"]["place"]
            bo.do(f"look_at {x} 1.9 {z}")  # e.g. "look_at 225.1 1.9 176.9"
            ana.do(f"run {x + 0.3} {z + 2.6}", f"walk {x + 0.1} {z + 0.9}", "kick", "wait 2")  # e.g. "run 225.4 179.5"
            wait(lab, "Ana kicks it", ana.is_done)
            wait(lab, "it lies still", lambda: not bo.now()["moving"] and not ana.now()["moving"])
            bo.do("wait 1", "cut")
            wait(lab, "the film", lambda: not bo.machine.alive)
            ana.do("quit")
            wait(lab, "the end", lambda: not ana.machine.alive)
            print(bo.machine.output()[-400:])
        finally:
            lab.close()


if __name__ == "__main__":
    if problem() or not os.path.exists(FAKETIME):
        sys.exit("Can't film here: " + (problem() or "no faketime"))
    main()
