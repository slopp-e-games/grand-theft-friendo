"""One car from the toolkit's car-gen: blender.sh car.py preset=sedan tier=traffic glb=assets/models/cars/sedan.traffic.glb

Owns the hand-off only: the car itself is lib/edub-toolkit/tools/car-gen. `tier` may be left out for the hero car.
Paths are relative to the project root, which is the working folder on both the native and the Docker route.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
CAR_GEN = ROOT / "lib/edub-toolkit/tools/car-gen"
sys.path.insert(0, str(CAR_GEN))

import generate  # noqa: E402


def main(words: list) -> None:
    args = dict(word.split("=", 1) for word in words)
    out = ROOT / args["glb"]
    out.parent.mkdir(parents=True, exist_ok=True)
    argv = ["--preset", args["preset"], "--out", str(out)]
    if "tier" in args:
        argv += ["--tier", args["tier"]]
    generate.main(argv)


main(sys.argv[sys.argv.index("--") + 1:])
