# Grand Theft Friendo

![A street in the city, with people on the sidewalk and buildings around it](docs/city.png)

A Godot 4.8 city game. So far: a city laid out by city-gen each time the game starts, with cars from the toolkit's car generator and people on the sidewalks; a character to walk around in it, who can spray paint walls and kick trash cans; and other players on your own network, who are in your city as soon as they come near.

## Run it

```bash
git submodule update --init lib/edub-toolkit lib/city-gen
bash lib/edub-toolkit/addons/edub_toolkit/sh/link-addons.sh
```

Then open the project in Godot 4.8. The first time it opens, the editor builds the cars from their scripts, which takes some minutes and needs Blender 5.3.1 or Docker (`docker-compose.yml` holds the version). Press Play for the city, `scenes/city.tscn`; `scenes/decks.tscn` is the first block of the Decks, and Esc, **Place** goes from one to the other. `scenes/car_street.tscn` shows the cars on their own, at night: fly around with the right mouse button and W A S D.

| Keys | |
|---|---|
| W A S D, mouse, Shift, Space, Ctrl | walk, look, run, jump, crouch |
| F | spray paint the wall in front of you |
| C | kick what is in front of you |
| X | fly, and stop flying: look where you want to go, Shift is fast, Space and Ctrl go up and down |
| Space, again in the air and held | jetpack; with the wingsuit open it drives the wings |
| R in the air | wingsuit: W dives, S pulls up, A and D bank |
| T in the air | parachute: A and D turn, S brakes |
| right mouse button, held | web swing, where there is something above to stick to; Space leaps off |
| Q, hold to aim | grapple hook to the marked edge, over a railing too; hold Space on the way to be thrown past it |
| Z | street skates, on and off: W A S D steers, Shift uses a can of paint as a boost, F tags the wall you go past |
| B | hoverboard, on and off: A and D lean, W is the motor, hold Space and let go to pop, ride straight at a wall to go up it |
| E in the air on the board | slam down: height becomes speed |
| E in the air on skates | a trick, picked by W A S D: land it for speed, or stumble |
| G | look out of a tag nearby (Paint Eyes): the mouse looks around, A and D go to the next tag, G stops |
| E in a store on the Decks | see what it has, and swap |
| V | fly over the city, and back: right mouse button to look, W A S D, E and Q for up and down |
| Esc | settings, every key, Network, Augments, and Place |

Every move works from the start. Whoever fits something at the clinic or the gear shop on the Decks then has what is in their slots instead, and Esc, **Augments**, **Everything at once** gives all of them back: [augments and stores](docs/augments-and-stores.md).

`scenes/skate_yard.tscn` is a yard to try the skates in (F6 in the editor): rails, walls, a deck, and a loop through all of it. In the Decks the pipes along the old street's curbs, the edge of the opening, the spiral's walls and the fast road's can be ground on, in the city the handrails along some curbs. What they're after and why: [street skates](docs/street-skates.md), [hoverboard](docs/hoverboard.md).

A gamepad works too; the Esc menu lists its buttons.

The repositories in `lib/` are private, so the first command needs an account that can read them.

## Make a release

1. Raise `config/version` in `project.godot` and push it to `main`. The first release is already set to 0.1.0.
2. On GitHub, open **Actions**, pick **Release**, and press **Run workflow**.

GitHub builds the cars and the Windows game, starts the game once on a Windows machine, and publishes it as a release named after the version, with a zip to download. It stops before publishing if a car is missing or the game does not start. Turn **Publish** off to only build and test, which leaves nothing to download.

Needed once, because the repositories in `lib/` are private: a secret named `TOOLKIT_TOKEN` in this repository (**Settings > Secrets and variables > Actions**). It holds a fine-grained personal access token that can only read `slopp-e-games/edub-toolkit` and `slopp-e-games/city-gen` (**Contents: Read-only**). Another private submodule later means adding its repository to that token.

The build itself is `tools/release/build.sh`, which also runs on any Linux machine; its first lines say what it needs.

## Playing together

Start the game on two computers on the same network, or twice on one. That is all: whoever comes within 50 m of you is in your world, and past 90 m you are each in your own again. No menu, no address, no server.

- **What you share:** each other's characters, the paint on the walls, and the trash cans, which the engine's Jolt physics moves on one of the computers while the others show it.
- **When you meet** the two worlds are added together: you see what they did before, and they see what you did. If you both moved the same can, the one whose world it became decides.
- **When you part** each of you keeps everything you had in common, because you both saw it.
- **Not shared yet:** the cars and the people of the city. Each computer moves its own. Those of the Decks are the same on every computer.

It is on unless you turn it off (Esc, **Network**), and then the game opens no port and sends nothing. It never goes further than your own network. Windows may ask whether to let the game through its firewall: say yes for private networks.

For one run, after `--`: `online=false`, `view=fly`, `name=Ana`, `at=X,Z` or, where levels lie above each other, `at=X,Z,DEGREES,HEIGHT`. The networking itself is the toolkit's [multiplayer](lib/edub-toolkit/addons/edub_toolkit/multiplayer/README.md).

### Test it

```bash
GODOT=/path/to/godot python3 tools/together/test_together.py
```

Needs Linux, `ip`, and root or user namespaces. It starts two copies of the game as two pretend computers, walks their characters by script, and compares what the two games have in their worlds: paint and a can from before they met, each other's characters, cans that either of them kicks, and what is left when they part. It fails when a can at rest is more than 1 cm or 1 degree off. A second test checks that switched off means silent, and a third meets on two levels of the Decks. `-k decks` runs only that one. Another sees that every way to get about looks the same in both games: which one, how fast, and what a rope hangs on. `tools/together/film.py` films the same thing from the second player's view.

## What is where

| Path | What |
|---|---|
| `built_models.cfg` | Which cars are built, and what each is made from |
| `config/cars/` | The city's own cars, one file each |
| `tools/blender/car.py` | Hands a car to the toolkit's `tools/car-gen` |
| `export_presets.cfg`, `.etk/release.d/`, `tools/release/` | How the Windows game is built |
| `CREDITS.md` | What the game ships that someone else made |
| `scenes/city.tscn`, `scripts/city/` | The city: city-gen lays it out when the game starts, and this draws it and drives the cars |
| `scenes/decks.tscn`, `scripts/decks/` | The first block of the Decks (below) |
| `tools/decks/` | Its walking test and its film |
| `scripts/play/` | The player: the character, spray paint, trash cans, the other players, and how they are wired (`city_play.gd`) |
| `scripts/play/skates/` | The street skates: how they move, what there is to grind (`rail_line.gd`), the practice yard |
| `scripts/play/board/` | The hoverboard |
| `scripts/play/fit/` | Augments and gear: what there is (`fittings.json`), the slots, the stores' screens, what shows on a figure |
| `scripts/play/eyes/` | Paint Eyes, looking out of a tag |
| `tests/unit/` | Tests of the skates, the board and the slots, run with GUT |
| `tools/skates/` | A scripted loop through the yard, and the film of a run through the Decks (`film.sh`) |
| `tools/board/` | The film of a run on the hoverboard (`film.sh`) |
| `tools/together/` | The test and the film of two games meeting |
| `tools/ways/` | The film of every way to get about, played in the Decks |
| `scripts/people/` | The people: MakeHuman characters and box figures on the toolkit's skeleton, where they walk and how they move |
| `config/characters/` | What the MakeHuman people look like |
| `scripts/traffic_cars.gd` | Loads, paints and lights a car, and says which are met where |
| `scenes/car_street.tscn`, `scripts/car_street.gd` | The test street: every car parked, and traffic |
| `tools/cars/film.gd` | Films the cars there |

## The city

It is made fresh each time the game starts, in two to three seconds. `city_seed`, `city_size`, `car_count` and `person_count` on the `City` node change it. With most seeds city-gen runs a few streets past the edge of the ground; 31, 14 and 7 stay on it.

12 of the 70 people are MakeHuman characters and the rest are box figures; `body_share` on the `Crowd` node changes that. Any `.glb` in `assets/models/people/` with a character on the same skeleton (`pelvis`, `thigh_l`, `upperarm_l`, ...) is used.

![The four MakeHuman people walking in the city](docs/people.png)

### Cars

Ten, made for a city built on top of an older one. How often each is met on which level is in `scripts/traffic_cars.gd`; today's city has one level, so it mixes the old streets and the deck, and the Decks have all three.

| Car | What it is | At home |
|---|---|---|
| Barrow | three-wheeled courier | old streets |
| Relic | saloon kept alive with odd panels | old streets |
| Crate | delivery van with an advert for a side | old streets, deck |
| Ox | six-wheeled freight truck | old streets |
| Douser | fire engine on the Ox's chassis | old streets |
| Lantern | taxi | everywhere |
| Bailiff | police wagon | everywhere |
| Ledger | long saloon for executives, doors that open away from each other | deck, fast road |
| Skiff | open two-seater | deck, fast road |
| Shard | wedge with doors that go up | fast road |

A car is one file in `config/cars/` (what can go in it: [car-gen's manual, Hull cars](lib/edub-toolkit/tools/car-gen/docs/manual.md#hull-cars)) and two sections in `built_models.cfg`, the full model and the light one for traffic. A file can `extends` another, as the Douser does.

To drive one, take the full model: `VehicleParts.read(car)` gives its wheels (place, size, which steer, how far they travel), its seats with their door and where you stand after getting out, and its collision shapes. `scripts/car_street.gd` parks them that way.

```bash
bash addons/edub_toolkit/sh/record.sh tools/cars/film.gd --max-seconds 400 --out screenshots/cars
```

### Characters

Each file in `config/characters/` describes one person for the toolkit's MakeHuman builder. Building them takes Blender 5.3.1, MPFB 2.0.18 (MakeHuman's Blender add-on) and MakeHuman's standard assets; the toolkit's `docs/tools/blender/mpfb-human.md` says how to set those up. The finished models are kept in git, because the release build has none of that.

```bash
bash addons/edub_toolkit/sh/blender.sh addons/edub_toolkit/blender/mh_human.py assets/models/people config/characters/*.json
```

## The Decks

A block of the city to come, on three levels: an old street with shops and a jam, a city street on a deck 14 m above it, and a fast road 14 m above that. The Coil, a spiral road, joins all three; stairs in the alley go up to the deck, and a stair tower goes on to the fast road. On skates the quick way up is along the pipes at the old street's curbs, which climb to the edge of the opening on either side. Everything is built from code when the scene starts, in about three seconds. All sizes are in `scripts/decks/decks_plan.gd` and are proposals until a car has driven them.

- **Its cars and its crowd are the same for everybody:** where each one is follows from the clock that a session shares, so nothing is sent. The cars of the jam are solid; the people are not.
- **Surfaces** are named in one place, `scripts/decks/decks_materials.gd`, for the toolkit's own to go in later.
- **Heavy for a small graphics card:** about 590 lamps and 780 draw calls in view. The frame rate has not been measured on a real one.

```bash
godot --headless --fixed-fps 60 --script res://tools/decks/test_walk.gd -- online=false    # walks all seven ways between the levels
godot --headless --fixed-fps 60 --script res://tools/decks/test_solid.gd -- online=false   # is what is drawn solid, roofs and towers too
godot --headless --fixed-fps 60 res://tools/decks/test_moves.tscn -- online=false          # up the pipes on skates, off a roof with the wingsuit
godot --headless --fixed-fps 60 res://tools/stores/test_stores.tscn -- online=false        # into the clinic, the gear shop and a bodega, and what works afterwards
godot --headless --script res://tools/decks/test_places.gd -- online=false                 # from the city to the Decks and back
bash tools/decks/film.sh                                                                   # films it; needs ffmpeg and a display
```

## Not here yet

Cars to drive, traffic and people that are the same for everybody in the city, building interiors, sounds, and a city that grows as you travel. When two worlds meet, things snap into place. Cars and people pass through each other now and then at tight corners, and through the player.
