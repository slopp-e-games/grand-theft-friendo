"""Two copies of the game on pretend machines: they find each other, share one world and part again.

Run it on Linux, with Godot 4.8 and the submodules in place (README, "Run it"):
    GODOT=/path/to/godot python3 tools/together/test_together.py

Each copy is the whole game without a window, in a network of its own (the toolkit's net lab). Player one is Ana,
player two is Bo. A script moves the characters; nothing tells either game about the other. What is compared at each
step is what the two games have in their worlds, not a picture.
"""

import math
import os
import pathlib
import sys
import tempfile
import unittest

HERE = pathlib.Path(__file__).resolve().parent
PROJECT = HERE.parent.parent
sys.path.insert(0, str(PROJECT / "lib/edub-toolkit/tools/net-lab"))

from lab_test import LabTest, last  # noqa: E402
from net_lab import GODOT, Lab, problem  # noqa: E402

# How far apart two games may have the same thing at rest.
SAME_PLACE_M = 0.01
SAME_TURN_DEGREES = 1.0
# And a character or a rolling can that one game moves and the other shows, at the same moment.
SAME_MOVING_M = 0.35

OTHERS = 2  # LooseThings.Mover: another machine moves it

# A street of the city: Ana's wall and can on its south side, another can across from it, and Bo up the street.
ANA_AT = "237,188.9,180"
BO_AT = "300,186.4,90"
ANAS_CAN = "34"
BOS_CAN = "35"


class ListeningLab(Lab):
    """The lab's network, counting the UDP packets that each machine sends."""

    def __init__(self):
        """Starts at zero."""
        super().__init__()
        self.udp = {}

    def _thrown_away(self, frame):
        """Sees every packet that is sent."""
        ipv4 = frame[12:14] == b"\x08\x00" and frame[23] == 17
        ipv6 = frame[12:14] == b"\x86\xdd" and frame[20] == 17
        if ipv4 or ipv6:
            name = self._macs[frame[6:12]].name
            self.udp[name] = self.udp.get(name, 0) + 1
        return super()._thrown_away(frame)


class Player:
    """One copy of the game and the file that tells its character what to do."""

    def __init__(self, lab, folder, name, at, *arguments, scene="play"):
        """Starts the game, in the city or with `scene="play_decks"` in the Decks."""
        self.script = pathlib.Path(folder) / f"{name}.txt"  # e.g. "ana.txt"
        self.script.write_text("")
        self.lines = 0
        self.machine = lab.add(name, [
            GODOT, "--headless", "--path", str(PROJECT), f"res://tools/together/{scene}.tscn", "--",  # e.g. "res://tools/together/play.tscn"
            f"script={self.script}", f"name={name}", f"at={at}", *arguments])  # e.g. "name=ana", "at=237,188.9,180"

    def do(self, *lines):
        """Adds lines to what the character does. Gives the number of the last one."""
        with self.script.open("a") as file:
            file.write("".join(line + "\n" for line in lines))
        self.lines += len(lines)
        return self.lines

    def is_done(self):
        """Whether it has done everything."""
        return last(self.machine, "done").get("line", 0) >= self.lines

    def now(self):
        """The newest line of its running log."""
        return last(self.machine, "at")

    def log(self):
        """All of them."""
        return [line for line in self.machine.lines if line["event"] == "at"]


def turned_apart(a, b):
    """The angle between two rotations, in degrees."""
    return math.degrees(2.0 * math.acos(min(1.0, abs(sum(x * y for x, y in zip(a, b))))))


class TogetherTest(LabTest):

    def setUp(self):
        """An empty network, and a folder for the scripts."""
        self.lab = ListeningLab()
        self.addCleanup(self.lab.close)
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = folder.name

    def start(self, *players, scene="play"):
        """Starts copies of the game, and waits until each has its city and says that it is the same one."""
        out = [Player(self.lab, self.folder, *player, scene=scene) for player in players]
        self.wait("the cities stand", 60, lambda: all(last(p.machine, "ready") and p.now() for p in out))
        for player in out:
            ready = last(player.machine, "ready")
            self.assertEqual(ready["physics"], "JoltPhysicsDirectBodyState3D", "the engine's Jolt runs")
            self.assertEqual(ready["city"], last(out[0].machine, "ready")["city"], "the same buildings")
            self.assertEqual(ready["cans"], last(out[0].machine, "ready")["cans"], "the same cans")
        return out

    def both_do(self, *work, seconds=30):
        """Lets characters do things and waits until they have."""
        for player, *lines in work:
            player.do(*lines)
        self.wait("done: " + str(work), seconds, lambda: all(player.is_done() for player, *_ in work))

    def world(self, player):
        """What a game has in its world now: stamps and moved cans."""
        self.both_do((player, "tell"))
        return last(player.machine, "state")

    def assert_same_world(self, a, b):
        """The two games' worlds are the same: the same stamps, and the same cans lying the same way."""
        self.wait("nothing rolls", 20, lambda: not a.now()["moving"] and not b.now()["moving"])
        here, there = self.world(a), self.world(b)
        self.assertEqual(here["stamps"], there["stamps"], "the same stamps in the same places")
        self.assertEqual(here["cans"].keys(), there["cans"].keys(), "the same cans were moved")
        for number, can in here["cans"].items():
            other = there["cans"][number]
            apart = math.dist(can["place"], other["place"])
            turned = turned_apart(can["turned"], other["turned"])
            print(f"  can {number}: {apart * 1000:.2f} mm and {turned:.3f} degrees apart")  # e.g. "  can 34: 0.00 mm and 0.000 degrees apart"
            self.assertLess(apart, SAME_PLACE_M, f"can {number}")  # e.g. "can 34"
            self.assertLess(turned, SAME_TURN_DEGREES, f"can {number}")  # e.g. "can 34"
            self.assertTrue(can["asleep"] and other["asleep"], f"can {number} lies still in both")  # e.g. "can 34 lies still in both"
        return here

    def together(self, a, b):
        """Waits until both are in one session. Nobody told either of them to."""
        self.wait("they are together", 15, lambda: a.now()["players"] == 2 and b.now()["players"] == 2)
        self.assertEqual(a.now()["session"], b.now()["session"])

    def check_seen(self, owner, viewer, where_owner, where_viewer, within=SAME_MOVING_M):
        """Compares where one game had a moving thing with where the other showed it, moment by moment."""
        truth = [(line["t"], where_owner(line)) for line in owner.log() if where_owner(line)]
        gaps = []
        for line in viewer.log():
            shown = where_viewer(line)
            # Shown a tenth of a second late.
            when = line["t"] - 100
            after = next((i for i, (t, _) in enumerate(truth) if t >= when), 0)
            if shown and after > 0:
                (t0, p0), (t1, p1) = truth[after - 1], truth[after]
                if t1 - t0 < 400:
                    part = (when - t0) / (t1 - t0)
                    gaps.append(math.dist([p + (q - p) * part for p, q in zip(p0, p1)], shown))
        gaps.sort()
        self.assertGreater(len(gaps), 5, "seen on its way")
        print(f"  seen {len(gaps)} times, half within {gaps[len(gaps) // 2] * 100:.0f} cm")  # e.g. "  seen 41 times, half within 4 cm"
        self.assertLess(gaps[len(gaps) // 2], within)

    def kick(self, kicker, watcher, number, *way):
        """One character kicks a can. The other game must show it moving, and lying in the same place after."""
        before = len(watcher.log())
        self.both_do((kicker, *way))
        self.wait(f"can {number} rolls out", 25, lambda: number not in kicker.now()["moving"])  # e.g. "can 35 rolls out"
        seen = [line["moving"][number] for line in watcher.log()[before:] if number in line["moving"]]
        self.assertTrue(seen and all(mover == OTHERS for _, mover in seen), "the other game shows it")
        self.check_seen(kicker, watcher, lambda line: line["moving"].get(number, [None])[0],
                        lambda line: line["moving"].get(number, [None])[0])

    def test_two_games_become_one_world_and_part_again(self):
        """Paint, a can, player one in sight, physics both ways, and apart again."""
        ana, bo = self.start(("ana", ANA_AT), ("bo", BO_AT))

        print("1. ana paints a wall and knocks a can over, alone")
        self.both_do((ana, "spray", "walk 236 187.4", "walk 232.9 187.4", "kick", "walk 233 185"))
        self.wait("the can lies still", 20, lambda: not ana.now()["moving"])
        hers = self.world(ana)
        self.assertEqual(len(hers["stamps"]), 1)
        self.assertEqual(list(hers["cans"]), [ANAS_CAN])
        self.assertGreater(math.dist(hers["cans"][ANAS_CAN]["place"], last(ana.machine, "ready")["cans"][int(ANAS_CAN)]), 0.3)

        print("2. bo is in the same city, hears of ana's game, and has neither")
        self.wait("they hear each other", 10, lambda: ana.now()["worlds"] == 1 and bo.now()["worlds"] == 1)
        his = self.world(bo)
        self.assertEqual((his["stamps"], his["cans"], bo.now()["players"], bo.now()["others"]), ({}, {}, 1, {}))
        self.assertNotEqual(ana.now()["session"], bo.now()["session"])

        print("3. bo walks up the street; that is all it takes")
        bo.do("run 262 186.4")
        self.together(ana, bo)
        self.assert_same_world(ana, bo)
        self.assertEqual(self.world(bo)["stamps"], hers["stamps"], "what ana painted before they met")
        self.wait("they see each other", 5, lambda: "ana" in bo.now()["others"] and "bo" in ana.now()["others"])
        self.both_do((ana, "walk 226 180"), (bo, "run 236 184"))
        for owner, viewer, name in ((ana, bo, "ana"), (bo, ana, "bo")):
            self.check_seen(owner, viewer, lambda line: line["place"], lambda line, who=name: line["others"].get(who))

        print("4. bo knocks the can across the street over, and ana sees it")
        self.kick(bo, ana, BOS_CAN, "walk 235 176.7", "walk 231.8 176.6", "kick", "walk 232 182")
        self.assert_same_world(ana, bo)

        print("5. ana kicks her can again, and bo sees it")
        x, _, z = self.world(ana)["cans"][ANAS_CAN]["place"]
        self.kick(ana, bo, ANAS_CAN, f"walk {x} {z - 3}", f"walk {x} {z - 0.9}", "kick", "walk 228 184")  # e.g. "walk 229.2 184.4"
        self.assert_same_world(ana, bo)

        print("6. bo paints too, and ana has it")
        self.both_do((bo, "walk 240 188.8", "look 180", "spray"))
        self.assertTrue(last(bo.machine, "done")["sprayed"])
        self.wait("ana has both stamps", 5, lambda: ana.now()["stamps"] == 2)
        shared = self.assert_same_world(ana, bo)

        print("7. far apart, each goes on in a world of its own, with everything they had in common")
        self.both_do((bo, "run 262 186.4", "run 322 186.4"), seconds=40)
        self.wait("they are apart", 15, lambda: ana.now()["players"] == 1 and bo.now()["players"] == 1)
        self.assertNotEqual(ana.now()["session"], bo.now()["session"])
        self.assert_same_world(ana, bo)
        self.both_do((ana, "walk 234.5 188.8", "look 180", "spray"))
        self.lab.run(2)
        self.assertEqual(len(self.world(ana)["stamps"]), 3)
        self.assertEqual(self.world(bo)["stamps"], shared["stamps"], "what ana does now is hers alone")

        print("8. and near again they are together again, nothing twice")
        self.both_do((bo, "run 262 186.4"), seconds=40)
        self.together(ana, bo)
        self.wait("bo has all three", 5, lambda: bo.now()["stamps"] == 3)
        self.assertEqual(len(self.assert_same_world(ana, bo)["stamps"]), 3)

    def test_each_sees_how_the_other_gets_about(self):
        """Flying faster than anybody could before, a glide on the jets, a rope and what it hangs on: the other game shows
        the same, and somebody who flies past stays in the same world."""
        ana, bo = self.start(("ana", ANA_AT), ("bo", "250,186.4,90"))
        self.together(ana, bo)
        session = bo.now()["session"]

        print("1. ana flies off and back, fast")
        before = len(bo.log())
        self.both_do((ana, "press flight", "hold up", "wait 2.5", "loose up", "look 90 -14", "hold fast", "stick 0 1", "wait 3.5",
                      "look -90 -14", "wait 4", "stick 0 0", "loose fast", "wait 0.5"), seconds=60)
        far = [math.dist(line["place"], bo.now()["place"]) for line in ana.log()]
        self.assertGreater(max(far), 95, "out of reach for a while")
        self.assertEqual({line["session"] for line in bo.log()[before:]}, {session}, "one world all the while")
        self.assertTrue(all("ana" in line["others"] for line in bo.log()[before:]), "and never out of sight")
        self.check_seen(ana, bo, lambda line: line["place"], lambda line: line["others"].get("ana"), within=1.0)

        print("2. ana goes from one move to the next, and bo sees each")
        self.both_do((ana, "put 262 66 186.4", "wait 1.3", "press jetpack", "wait 0.8", "release jetpack",
                      "press wingsuit", "wait 0.6", "press parachute", "wait 0.8", "look 90 -14", "wait 1", "look -90 -14", "until ground"),
                     seconds=60)
        numbers = {"fall": 1, "flight": 3, "jetpack": 4, "wingsuit": 5, "parachute": 6}
        for move, number in numbers.items():
            self.assertTrue(any(line["move"] == move for line in ana.log()), move)
            self.assertTrue(any(line["seen"].get("ana", [0])[0] == number for line in bo.log()), "bo sees " + move)  # e.g. "bo sees fall"

        print("3. the hook takes ana to the same edge in both")
        self.both_do((ana, "put 237 3 183", "until ground", "look 0 -35", "wait 0.3", "press grapple", "wait 0.3", "release grapple", "wait 0.2"))
        line = ana.now()
        self.assertEqual(line["move"], "grapple")
        self.wait("bo sees the hook", 5, lambda: any(at["seen"].get("ana", [0])[0] == 8 for at in bo.log()[-20:]))
        held = [at["seen"]["ana"][1] for at in bo.log() if at["seen"].get("ana", [0])[0] == 8][-1]
        self.assertLess(math.dist(held, line["hangs_on"]), 0.3, "on the same edge")

    def test_street_skates_are_seen(self):
        """Bo skates past ana, jumps, and tags a wall in passing. Ana's game shows all of it, and has the tag."""
        ana, bo = self.start(("ana", ANA_AT), ("bo", "262,186.4,90"))
        self.together(ana, bo)
        bo.do("press skates", "push 230 189 3.2", "spray", "push 200 188.6 0.2", "jump", "push 200 186.6 1.2")
        self.wait("bo is past", 20, bo.is_done)
        self.lab.run(1)
        seen = {pose for line in ana.log() for pose in line["poses"].get("bo", [])}
        self.assertLessEqual({"skate_push", "skate_air"}, seen, "how bo gets about")
        fast = [line for line in bo.log() if line["place"][0] < 250]
        self.assertGreater(math.dist(fast[0]["place"], fast[8]["place"]) / (fast[8]["t"] - fast[0]["t"]) * 1000, 7.5)
        self.check_seen(bo, ana, lambda line: line["place"], lambda line: line["others"].get("bo"))
        self.assertTrue(any(line.get("sprayed") for line in bo.machine.lines), "a wall in passing")
        self.wait("ana has the tag", 5, lambda: ana.now()["stamps"] == 1)

    def test_the_hoverboard_is_seen(self):
        """Bo rides past ana, up the wall of a house and down again, and slams. Ana's game shows all of it."""
        ana, bo = self.start(("ana", ANA_AT), ("bo", "262,186.4,90"))
        self.together(ana, bo)
        bo.do("press board", "look 90 -14", "stick 0 1", "wait 1.6", "look -90 -14", "stick 1 1", "wait 0.5", "stick 0 1", "wait 1.8",
              "stick 0 0", "wait 0.6", "hold up", "wait 0.7", "loose up", "wait 0.4", "press skate_trick", "wait 0.6")
        self.wait("bo is done", 30, bo.is_done)
        self.lab.run(1)
        seen = {pose for line in ana.log() for pose in line["poses"].get("bo", [])}
        self.assertLessEqual({"board_ride", "board_low", "board_wall", "board_slam"}, seen, "how bo gets about")
        self.check_seen(bo, ana, lambda line: line["place"], lambda line: line["others"].get("bo"), within=1.0)

    def test_a_swap_at_the_stores_is_seen(self):
        """Ana swaps at the gear shop and looks out of a tag that bo sprayed. Bo's game shows what she has now."""
        ana, bo = self.start(("ana", "18.8,-29.45,-90,14.15", "fitted=loft,paint_eyes"), ("bo", "-19.6,-10,90,14.15", "fitted=threadwrists"), scene="play_decks")
        self.together(ana, bo)
        self.wait("each sees what the other has", 10, lambda: bo.now()["wears"].get("ana") == ["loft", "paint_eyes"]
                  and ana.now()["wears"].get("bo") == ["threadwrists"])
        self.both_do((ana, "walk 23.5 -29.45", "store", "fit wingpack", "done"), (bo, "spray"))
        self.assertTrue(last(bo.machine, "done")["sprayed"])
        self.wait("bo sees the pack and no Loft", 5, lambda: sorted(bo.now()["wears"]["ana"]) == ["paint_eyes", "wingpack"])
        self.wait("ana has the tag", 5, lambda: ana.now()["stamps"] == 1)
        self.both_do((ana, "press paint_eyes", "wait 0.5"))
        self.assertEqual(ana.now()["move"], "paint_eyes", "out of somebody else's tag")
        self.wait("bo sees her do it", 5, lambda: "paint_eyes" in bo.now()["poses"]["ana"])
        self.both_do((ana, "press paint_eyes", "wait 0.2"))
        self.assertEqual(ana.now()["move"], "")

    def test_the_decks_on_two_levels(self):
        """One in the old street, one on the deck above: the same block, paint and cans for both, and the jam's cars
        in the same places."""
        ana, bo = self.start(("ana", "7.6,32,90"), ("bo", "-7.9,24,0,14.15"), scene="play_decks")
        self.together(ana, bo)
        self.both_do((ana, "spray"), (bo, "walk -7.9 20"))
        self.assertTrue(last(ana.machine, "done")["sprayed"])
        self.wait("bo has the stamp", 5, lambda: bo.now()["stamps"] == 1)
        self.assertAlmostEqual(ana.now()["others"]["bo"][1], 14.15, delta=0.1)
        self.assertAlmostEqual(bo.now()["others"]["ana"][1], 0.15, delta=0.1)
        self.assert_same_world(ana, bo)
        here, there = self.world(ana), self.world(bo)
        self.assertGreater(len(here["jam"]), 50)
        # A car does 2.4 m/s at most, and the two were asked a moment apart.
        room = 0.3 + 2.4 * abs(here["t"] - there["t"]) / 1000.0
        far = sorted(math.dist(a, b) for a, b in zip(here["jam"], there["jam"]))
        print(f"  {len(far)} cars, asked {abs(here['t'] - there['t'])} ms apart, the furthest {far[-4]:.2f} m off")  # e.g. "  87 cars, asked 120 ms apart, the furthest 0.05 m off"
        # One a lane may be on its way from the end of the line back to the start.
        self.assertLess(far[-4], room)

    def sockets(self, player):
        """How many UDP sockets are open on a player's machine."""
        count = 0
        for table in ("udp", "udp6"):
            path = pathlib.Path(f"/proc/{player.machine.pid}/net/{table}")  # e.g. "/proc/4711/net/udp"
            if path.exists():
                count += len(path.read_text().splitlines()) - 1
        return count

    def test_switched_off_it_is_silent(self):
        """The setting ends a session in the middle and leaves no port open and no packet sent; so does starting with
        it off."""
        ana, bo, cy = self.start(("ana", ANA_AT), ("bo", "240,186.4,90"), ("cy", "232,186.4,90", "online=false"))
        self.together(ana, bo)
        self.assertGreater(self.sockets(ana), 0)
        self.assertEqual((self.lab.udp.get("cy", 0), self.sockets(cy)), (0, 0), "never a port or a packet")
        self.both_do((bo, "online false"))
        self.wait("ana is alone", 5, lambda: ana.now()["players"] == 1)
        self.lab.run(1)
        self.assertEqual(self.sockets(bo), 0, "no port is open")
        self.assertFalse(bo.now()["running"], "nothing runs for it")
        sent = dict(self.lab.udp)
        self.lab.run(6)
        self.assertEqual(self.lab.udp["bo"], sent["bo"], "not a packet in six seconds, with ana asking")
        self.assertGreater(self.lab.udp["ana"], sent["ana"])
        self.assertEqual((bo.now()["players"], self.lab.udp.get("cy", 0)), (1, 0))
        self.both_do((bo, "online true"))
        self.together(ana, bo)


if __name__ == "__main__":
    if not os.path.exists(PROJECT / ".godot"):
        sys.exit("Import the project first: godot --headless --path . --import")
    if problem():
        sys.exit("Can't run here: " + problem())
    unittest.main(verbosity=2)
