# Holding on: scrambling, rails and edges

`runtime/holds.gd` works out where something small and nimble can hold on: thin things to run along, edges and bars to hang from, and what can be scrambled up. It reads the models and the map as they are, so a new chair or a new wall works without being marked. [Wayward Monkeys](../../minigames/WaywardMonkeys/README.md) uses it, and any other game can.

| | What counts |
|---|---|
| Rail | A straight top 20 cm wide or less, with nothing against either side and room above it: the back of a bench, a barrier, a wall standing alone, a fence |
| Edge | Any other top with an open side and nothing on it there: a table, a counter, the rim of a parasol, the edge of a roof |
| Scramble | Any side that is not slippery |

People can walk round and under all of it. The [outdoor shower, fingerpost, clothes stall, washing line and workout bars](../source/generators/seaside.py) were made with this in mind: arms and rails between 1.4 and 2.2 m up, about 1 to 2 m from something to jump off, and nothing in the way underneath.

| What it is made of | How a part says so, thirteenth in its row |
|---|---|
| `canvas` | Stretched tight. Whatever lands on it can go up again. It has edges to hang from but is never a rail |
| `line` | A rope or a wire. As solid as anything, but a camera can look past it |
| `loose` | Hung up, and gives way. There is nothing there to hold |

The [harbour](../source/generators/harbour.py) uses all three.

Each part of a model is taken as its box, or as a disc or cone for `round` and `cone`. Boards in a line are joined into one. Balls and loose shapes are left out.

Anything within reach of the floor is not worth holding on to, so it is not counted. A model with part of it below its own nought is taken to hang from something or stick out of a wall, and for that one it is the floor underneath that matters.

**Poles to swing along** go 3.2 metres apart, level, and sticking out the same way. Up from a ledge, a pole wants to be 1.9 metres away and 1.1 higher, with the next ledge about 3.3 metres beyond it, 1.1 lower and 1.2 long to stop on.

## What is slippery

Everything is `rough` unless something says otherwise. [grip.json](../grip.json) lists the exceptions by words in the wall finish, the object's ID or its category.

| Grip | |
|---|---|
| `easy` | Trees, trellis, hedges, bales, chain-link. Hang on all day |
| `rough` | Wood, brick, stone, most furniture. Up it for as long as the breath lasts |
| `none` | Tiles, paint, steel, glass, appliances, vehicles. Slides off |

To settle one model, put `"climb":"easy"`, `"rough"` or `"none"` at the top of its kit, with `climb=` in its generator. Doors and windows in a wall are always slippery. An open window can be jumped through, and its sill is something to hold on to.

## Using it

`solid.gd` makes the shapes and owns the holds, as `solid.holds`. Only what is near the player is there, measured from the outside of a thing and not its middle, so a house counts. A body has the meta `canvas` or `line` if that is what it is, and lines are on the layer `FINE`. The holds on big models are worked out in the background as a map opens.

- `near(at, reach, rails_only)` gives `[distance, hold, nearest point, how far along]` for each, nearest first. A hold has ends `a` and `b`, `rail`, `out` for the open side of an edge, `ring` for part of a round rim, and `in` for the safe side of a fence at the edge of the world.
- `within(at)` says whether somewhere is in the middle of something solid, such as a house that is only a front. It goes by the blocks a kit is made of that are 0.9 m or more every way.
- `grip(hit)` takes what a ray found and gives `NONE`, `ROUGH` or `EASY`.

Ceilings are solid from above as well as below, so a roof is a floor for whoever gets up there.
