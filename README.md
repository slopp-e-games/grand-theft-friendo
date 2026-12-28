# Grand Theft Friendo

![A street in the city, with people on the sidewalk and buildings around it](docs/city.png)

A Godot 4.8 city game. So far it holds a city to fly around in: streets and buildings laid out by city-gen each time the game starts, cars from the toolkit's car generator driving through it, and people walking the sidewalks. There is no one to play as yet.

## Run it

```bash
git submodule update --init lib/edub-toolkit lib/city-gen
bash lib/edub-toolkit/addons/edub_toolkit/sh/link-addons.sh
```

Then open the project in Godot 4.8. The first time it opens, the editor builds the seven cars from their scripts, which needs Blender 5.3.1 or Docker (`docker-compose.yml` holds the version). Press Play for the city, `scenes/city.tscn`: hold the right mouse button to look around, W/A/S/D to fly, E and Q for up and down, Shift for faster. `scenes/car_street.tscn` shows the cars on their own.

The repositories in `lib/` are private, so the first command needs an account that can read them.

## Make a release

1. Raise `config/version` in `project.godot` and push it to `main`. The first release is already set to 0.1.0.
2. On GitHub, open **Actions**, pick **Release**, and press **Run workflow**.

GitHub builds the cars and the Windows game, starts the game once on a Windows machine, and publishes it as a release named after the version, with a zip to download. It stops before publishing if a car is missing or the game does not start. Turn **Publish** off to only build and test, which leaves nothing to download.

Needed once, because the repositories in `lib/` are private: a secret named `TOOLKIT_TOKEN` in this repository (**Settings > Secrets and variables > Actions**). It holds a fine-grained personal access token that can only read `slopp-e-games/edub-toolkit` and `slopp-e-games/city-gen` (**Contents: Read-only**). Another private submodule later means adding its repository to that token.

The build itself is `tools/release/build.sh`, which also runs on any Linux machine; its first lines say what it needs.

## What is where

| Path | What |
|---|---|
| `built_models.cfg` | Which cars there are, and what each is made from |
| `tools/blender/car.py` | Hands a car to the toolkit's `tools/car-gen` |
| `export_presets.cfg`, `.etk/release.d/`, `tools/release/` | How the Windows game is built |
| `CREDITS.md` | What the game ships that someone else made |
| `scenes/city.tscn`, `scripts/city/` | The city: city-gen lays it out when the game starts, and this draws it and drives the cars |
| `scripts/people/` | The people: MakeHuman characters and box figures on the toolkit's skeleton, where they walk and how they move |
| `config/characters/` | What the MakeHuman people look like |
| `scripts/traffic_cars.gd` | Loads and paints a car, for the city and the test street |
| `scenes/car_street.tscn`, `scripts/car_street.gd` | The test street ([picture](docs/street.png)) |

## The city

It is made fresh each time the game starts, in two to three seconds. `city_seed`, `city_size`, `car_count` and `person_count` on the `City` node change it. With most seeds city-gen runs a few streets past the edge of the ground; 31, 14 and 7 stay on it.

12 of the 70 people are MakeHuman characters and the rest are box figures; `body_share` on the `Crowd` node changes that. Any `.glb` in `assets/models/people/` with a character on the same skeleton (`pelvis`, `thigh_l`, `upperarm_l`, ...) is used.

![The four MakeHuman people walking in the city](docs/people.png)

### Characters

Each file in `config/characters/` describes one person for the toolkit's MakeHuman builder. Building them takes Blender 5.3.1, MPFB 2.0.18 (MakeHuman's Blender add-on) and MakeHuman's standard assets; the toolkit's `docs/tools/blender/mpfb-human.md` says how to set those up. The finished models are kept in git, because the release build has none of that.

The files use `under_clothes` and `pixels`, which the builder has on the toolkit's branch `upstream/human-under-clothes` and not yet in the version this game is pinned to.

```bash
bash addons/edub_toolkit/sh/blender.sh addons/edub_toolkit/blender/mh_human.py assets/models/people config/characters/*.json
```

## Not here yet

Someone to play as, building interiors, and a city that grows as you travel. Cars and people pass through each other now and then at tight corners.
