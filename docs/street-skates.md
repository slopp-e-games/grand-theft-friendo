# Street skates: the design

Street movement that should feel like Jet Set Radio, without what players and reviewers fault in the two newer games in its footsteps. First what the sources say about why the original works, then what was built from it. How it feels is a human's call. The code is `scripts/play/skates/`; the practice yard is `scenes/skate_yard.tscn`.

## What makes the original feel good

- **Rails don't slow you down.** The game was found by accident: a bug kept characters from losing speed on a rail, and the team saw that this was the game ([USgamer's interview with the makers](https://www.usgamer.net/articles/jet-set-radio-20-year-anniversary-sega-feature-interview)).
- **You stick at once.** No balance meter. The skill is the angle you come in at and when you jump off ([Goomba Stomp](https://goombastomp.com/why-jet-set-radio-feels-so-good-to-master/)).
- **Your speed is yours to look after.** You carry onto a rail what you had before it, and the timing of your jumps raises or wastes it (same article).
- **Weight.** Skates that slide and carry on, "a sense of powerful inertia" ([GamesRadar](https://www.gamesradar.com/why-i-love-jet-set-radios-skates)).
- **The city loops.** Nearly every area has rails and walls you can link for ever, and the low ones lead to the high ones (Goomba Stomp).
- **The sequel** made a trick or a boost on a rail add speed ([fan wiki](https://jetsetradio.fandom.com/wiki/Grinding)), and let you tag with one press while boosting costs paint ([GameSpot](https://www.gamespot.com/jsrf-jet-set-radio-future/reviews/jet-set-radio-future-review-2850394/)).

## What the two newer games get wrong

**Bomb Rush Cyberfunk**

- **Nothing can go wrong.** A fall costs nothing and keeps the combo, and it's mastered in two hours ([Steam reviews](https://steamcommunity.com/app/1353230/negativereviews/?p=1&browsefilter=mostrecent)).
- **Tricks and tags are only points**, so they "don't really serve much purpose" ([Slant](https://slantmagazine.com/games/bomb-rush-cyberfunk-review)).
- **Rails catch you when you didn't mean it**, and jumps float (Steam reviews).
- **The city is a skatepark**, laid out for you, often with one way through (Slant, Steam reviews).
- **It interrupts you.** Cutscenes end your run ([NookGaming](https://www.nookgaming.com/bomb-rush-cyberfunk-review/)).

In fairness, reviewers liked its flow and its air dash, and some players prefer it to the sequel.

**Parcel Corps**

- **The controls fight you.** You hold the stick, mash a button for speed, and the same buttons do two things, "killing your built-up momentum" ([Push Square](https://www.pushsquare.com/reviews/ps5/parcel-corps), [players on Steam](https://steamcommunity.com/app/2015960/discussions/0/6853996208328890243/)).
- **A crash takes about five seconds** ([WorthPlaying](https://www.worthplaying.com/article/2024/11/11/reviews/144160-ps5-review-parcel-corps)).
- **Walls stop you.** Trim and columns stick out where you want to ride, and streets end dead ([Steam reviews](https://steamcommunity.com/app/2015960/negativereviews/?l=english&browsefilter=toprated)).

## What gets built

**One idea: speed is the score.** Everything you do well makes you faster, everything you do badly makes you slower, and nothing takes the controls away. No points, no meter to watch: you see how well you're doing by how fast the street goes by.

1. **Skating:** push to about 36 km/h. Above that you coast, and lose it slowly. The faster you go, the wider you turn.
2. **Rails:** no slowing down on the flat, faster downhill, slower uphill. A ring shows the rail you're about to land on, so it never surprises you. You catch it only when you're falling onto it and heading roughly its way. If you'd miss it by a little you're helped onto it, unless you steer away.
3. **Walls:** come at one side-on in the air and you ride along it, then kick off higher than you came. On the ground you slide along it. Trim up to a hand wide doesn't count.
4. **Links:** each new rail, wall or trick without touching the street in between raises your top speed, up to about 80 km/h. The same rail twice counts once. Rolling on the street for a second and a half ends the run.
5. **Tricks:** one button, and the stick picks which. Bigger ones take longer and pay more speed. Land before it's finished and you stumble: half your speed and the whole run gone, but you keep rolling and steering.
6. **Tags:** one press paints the wall beside you as you pass, without stopping or aiming. A fresh spot fills one of three cans, and a can is one boost. So you route past clean walls to go faster, and what you leave behind is there for everyone.
7. **Boost:** one can, one shove forward, on the street, on a rail or in the air.

**What it borrows:** the rails of the first game, and the tags and the boost of the second. **What is its own:** speed in place of points, a trick that can fail, the ring on the rail, and paint that pays for speed.

### Keys

Walking and the flying moves keep theirs, and all of these can be changed in the Esc menu.

| | Keyboard | Gamepad |
|---|---|---|
| Skates on and off | Z | D-pad left |
| Steer; pull back to brake | W A S D | left stick |
| Jump, off a rail, off a wall | Space | A |
| Boost, uses a can | Shift | left stick click |
| Trick in the air, picked by the stick | E | RT |
| Tag the wall you go past | F | B |

The tricks: no direction is a grab, left and right are spins, forward and back are flips. The view turns along with you until you move it yourself.

### Not in it

- **The hoverboard.** Its slot is open, and it waits for Surfer's code. Rails, walls, links, tags and boost are kept apart from the skates, so a board can use them. The board is one more entry in the same list of ways to get about.
- **Police or rivals.** In the original, tagging is what brings trouble. There is nobody to bring yet.
- **Sound.** The moves raise the events that sounds hang on; the game has no sounds yet.
