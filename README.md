# Grand Theft Friendo

A Godot 4.7 city game. So far it holds one thing: a test street where cars from the toolkit's car generator drive past.

## Run it

```bash
git submodule update --init lib/edub-toolkit
bash lib/edub-toolkit/addons/edub_toolkit/sh/link-addons.sh
```

Then open the project in Godot 4.7. The first time it opens, the editor builds the seven cars from their scripts, which needs Blender 5.3.1 or Docker (`docker-compose.yml` holds the version). Press Play for `scenes/car_street.tscn`.

The toolkit repository is private, so the first command needs an account that can read it.

## What is where

| Path | What |
|---|---|
| `built_models.cfg` | Which cars there are, and what each is made from |
| `tools/blender/car.py` | Hands a car to the toolkit's `tools/car-gen` |
| `scenes/car_street.tscn`, `scripts/car_street.gd` | The test street |

## Not here yet

City blocks and buildings (from city-gen) and people.
