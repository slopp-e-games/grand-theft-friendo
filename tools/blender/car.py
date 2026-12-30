"""One car from the toolkit's car-gen: blender.sh car.py preset=shard tier=traffic glb=assets/models/cars/shard.traffic.glb

Owns the hand-off only: the car is built by lib/edub-toolkit/tools/car-gen. `preset` is one of this game's own cars
(config/cars/<preset>.json) or, where it has none of that name, one of car-gen's. `tier` may be left out for the hero car.
Paths are relative to the project root, which is the working folder on both the native and the Docker route.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
CAR_GEN = ROOT / "lib/edub-toolkit/tools/car-gen"
sys.path.insert(0, str(CAR_GEN))

import generate  # noqa: E402


# Builds the one car that `words` (key=value) ask for.
def main(words: list) -> None:
    args = dict(word.split("=", 1) for word in words)
    out = ROOT / args["glb"]
    out.parent.mkdir(parents=True, exist_ok=True)
    own = ROOT / "config/cars" / f"{args['preset']}.json"
    argv = ["--preset", str(own) if own.exists() else args["preset"], "--out", str(out)]
    if "tier" in args:
        argv += ["--tier", args["tier"]]
    generate.main(argv)


main(sys.argv[sys.argv.index("--") + 1:])
