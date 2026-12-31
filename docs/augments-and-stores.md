# Augments and stores

An augment changes how somebody plays, not how strong they are: each opens a way to do things and costs one. Gear does the same, worn or held. A clinic has the first, a gear shop the second. This is the first version: one of each on the Decks, three things in either, all of it free. Both are rooms in the feet of the towers along the deck's street, with what they have on shelves (`scripts/decks/deck_stores.gd`; the goods are `store_stock.gd`). The two shops in the middle of the deck are bodegas (`bodegas.gd`): Use there hands over a coffee or a beer, and that is all it does so far. The code is `scripts/play/fit/`, and `scripts/play/eyes/` for Paint Eyes.

## What there is

| | Slots | Gives | Costs |
|---|---|---|---|
| Loft | body, legs, and nothing on the back | flying and hovering | 15 m/s at most, and it glows |
| Threadwrists | arms | swinging on lines | needs something overhead |
| Paint Eyes | head | a look out of any tag within 90 m, anybody's | the body stands, unseen by its player |
| Grapple | hand | up to an edge, or over it | one pull at a time |
| Parachute | back | a way down from anything | only down |
| Wingpack | back | jets, wings and a parachute in one | five seconds of fuel, full again on the ground |

Everybody runs, climbs, sprays, skates and rides the hoverboard without any of it. The feet are a slot too, kept for when the board is sold.

## The rules

1. **One thing to a slot.** Fitting something takes out whatever is in its slots. A store's screen says so before.
2. **Everything until you choose.** A new player has every move at full strength, as before there were stores. The first thing fitted starts a set of their own. **Everything at once**, in the stores and under Esc, **Augments**, goes back and forth; the own set is kept.
3. **It is kept** on the player's own computer (`Loadout`, through the toolkit's persistence), and goes along into every place.
4. **It shows.** Rings at the ankles, bands at the wrists, a strip over the eyes, a hook at the hip, a pack on the back. Other games work that out from the moves a player has, which they are told anyway (`TraversalState.owned`), so nothing more is sent.
5. **Nobody else pays for it.** Nothing here moves, slows or blinds another player. The world goes on while somebody is in a store.

## Paint Eyes

The player's own camera goes to the paint, a step out from the wall, so the city is never drawn twice. Which tags are near is worked out once, when the key goes down. Another player's tag is as good as one's own, so paint tells on whoever sprayed it.

## Trying it

`fitted=loft,grapple` after `--` starts with these, `fitted=everything` with all, and neither is kept. `tests/unit/test_fittings.gd` holds the rules, `tools/stores/test_stores.tscn` goes to both stores on foot, `tools/together/test_together.py -k swap_at` has a second player watch, and `tools/stores/film.sh` films it.

## Not here

Money, owning things, a back-room clinic, and the other seven augments of the design.
