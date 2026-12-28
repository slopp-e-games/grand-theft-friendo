# Grand Theft Friendo

![The test street, with generated cars driving on it](docs/street.png)

A Godot 4.8 city game. So far it holds one thing: a test street where cars from the toolkit's car generator drive past.

## Run it

```bash
git submodule update --init lib/edub-toolkit
bash lib/edub-toolkit/addons/edub_toolkit/sh/link-addons.sh
```

Then open the project in Godot 4.8. The first time it opens, the editor builds the seven cars from their scripts, which needs Blender 5.3.1 or Docker (`docker-compose.yml` holds the version). Press Play for `scenes/car_street.tscn`.

The toolkit repository is private, so the first command needs an account that can read it.

## Make a release

1. Raise `config/version` in `project.godot` and push it to `main`. The first release is already set to 0.1.0.
2. On GitHub, open **Actions**, pick **Release**, and press **Run workflow**.

GitHub builds the cars and the Windows game, starts the game once on a Windows machine, and publishes it as a release named after the version, with a zip to download. It stops before publishing if a car is missing or the game does not start. Turn **Publish** off to only build and test: the zip then stays on the run's page for a week.

Needed once, because the repositories in `lib/` are private: a secret named `TOOLKIT_TOKEN` in this repository (**Settings > Secrets and variables > Actions**). It holds a fine-grained personal access token that can only read `slopp-e-games/edub-toolkit` and `slopp-e-games/city-gen` (**Contents: Read-only**). Another private submodule later means adding its repository to that token.

The build itself is `tools/release/build.sh`, which also runs on any Linux machine; its first lines say what it needs.

## What is where

| Path | What |
|---|---|
| `built_models.cfg` | Which cars there are, and what each is made from |
| `tools/blender/car.py` | Hands a car to the toolkit's `tools/car-gen` |
| `export_presets.cfg`, `.etk/release.d/`, `tools/release/` | How the Windows game is built |
| `CREDITS.md` | What the game ships that someone else made |
| `scenes/car_street.tscn`, `scripts/car_street.gd` | The test street |

## Not here yet

City blocks and buildings (from city-gen) and people.
