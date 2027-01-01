# CLAUDE.md: Grand Theft Friendo

A city game in Godot 4.8, put together from what the other games already make: buildings from city-gen, MakeHuman people, cars from the toolkit's car-gen. Do not write a new generator for something one of those already does.

- Mainline is `main`.
- The toolkit is the submodule `lib/edub-toolkit`; its [CLAUDE.md](lib/edub-toolkit/CLAUDE.md) applies here too. Toolkit changes are committed and pushed there first, then the pin moves. Its open branches were all merged on 2026-12-31. The pin is still the toolkit branch `wip/traversal` and moves to the toolkit's `main` next. Until then a toolkit file this project has may be older than the one on `main`; start new toolkit work from `main`, never from `wip/traversal`.
- city-gen is the submodule `lib/city-gen`, under the same rule. Its class docs say what is safe on a worker thread.
- Models are not in git. A new one is a section in `built_models.cfg`, built by the editor ([manual](lib/edub-toolkit/docs/tools/blender/built-models.md)). The exception is `assets/models/people/`: finished MakeHuman people, built by hand from `config/characters/` (README, "Characters").
- Cars are `config/cars/` (README, "Cars"). New ones are hard-edged like those; the seven smooth ones from the toolkit still build, but don't drive in the city.
- This repository is public and the toolkit is private: link to toolkit code, never copy it in.
- What anybody can change in the world goes through `CityPlay.changes` (the toolkit's `WorldChanges`), loose things through its `LooseThings`: then everybody has it, and it stays when players meet and part. After a change there, run `tools/together/test_together.py` (README, "Test it").
- How the player gets about besides walking is a list of moves in `scripts/play/ways.gd`. A new one is a class that extends the toolkit's `TraversalMove` and a line there; its keys, poses and what others see come along. How: `lib/edub-toolkit/addons/edub_toolkit/traversal/README.md`. A player can lose or get one while the game runs: `CityPlay.traversal.allow(id, on)`.
- What the clinic and the gear shop have is a row in `scripts/play/fit/fittings.json`: its slots, its store, and the moves of `ways.gd` it switches on. How it looks on a figure is in `fit_marks.gd`, and on a shelf in `scripts/decks/store_stock.gd`. A new player has every move until they fit something; keep it so. Rules and why: `docs/augments-and-stores.md`. After a change there: `tests/unit/test_fittings.gd`, `tools/stores/test_stores.tscn`.
- To make something grindable on skates, put a `RailLine` along its top (`scripts/play/skates/rail_line.gd`); which of a place's own edges count is in `place_rails.gd` there. The rules of the skates and why: `docs/street-skates.md`; of the hoverboard: `docs/hoverboard.md`. After a change there: `godot --headless --path . --fixed-fps 60 -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit`, and `tools/skates/run.tscn` must still get round the yard.
- A place to walk around in is a scene whose root extends `PlayPlace` (`scripts/city/play_place.gd`), with `CityPlay` under it, and a line in `CityPlay.PLACES`.
- The city must come out the same from the same seed on every computer. Raise `CityPlay.NETWORK_VERSION` when what is sent changes.
- Physics is Jolt (`project.godot`). No physics of our own.
- Releases: `.github/workflows/release.yml`, started by hand (README, "Make a release"). Anything brought in from someone else goes in `CREDITS.md` in the same commit.
- An agent checks that things run; how they look and feel is the human's call.
