# Rivers, and lying about on them

Everything works on any map with natural water in it. Dig a river or a lake with **Landscaping** in the map editor ([how](../map_editor/README.md#natural-water-and-beaches)), put some things on top of it, and people come.

**Which way it goes.** Water that runs off two edges of the map is a river. It comes in from the west, or the north, and goes out at the other, and carries on across the country as far as anybody can see. Anything else is a pond. Nobody has to mark it. The current goes round islands and is slower at the sides.

| On it | Put these at the height of the water |
|---|---|
| **Rubber ring** | Red stripes, a doughnut, a watermelon or a duck. **Lorry inner tube** is the big black one, and has more bounce in it |
| **Air bed** | Two sorts of stripes, an ice lolly or a slice of pizza |
| **Raft for two** | A back to lean on, somewhere for the drinks, and only one way off it |
| **Raft made of logs**, **Swimming platform** | Tied to the bottom. They go up and down but not along, and can be sunbathed on |

| **Drinks, floating** | Five drinks and an umbrella. It comes round |

They drift about within a few metres of where they were put, and keep off each other and the banks.

| Over it and in it | |
|---|---|
| **Big tree over the water** | A plane, a willow, or one that fell half over. The front of it goes over the water, and its boughs are level and thin enough to run along. The two highest are 4.7 m up and reach 6 m out |
| **Hanging vine** | Put its top where it hangs from. 2.5 to 5 m |
| **Rope swing** | The same, for people. Its front is the way they go. They want somewhere dry to stand about 2 m behind it, and 1.2 m of water 3 m in front |
| **Creeper from tree to tree** | A line between two high boughs. 6, 8 or 10 m |
| **Fallen trunk**, **Rocks in the water** | Dry feet. The rocks go at the height of the water |
| **What is left of a jetty** | Three posts, at the height of the water. The tallest is 2.3 m and flat on top, for a [gulls' nest](animals.md#swooping) |
| **Shopping trolley, at the bottom** | Goes on the bottom of a deep part. There is a [pike](#what-lives-in-it) in it |

| Beside it | |
|---|---|
| **Sun lounger** | Under Seating. Feet to the water, and people lie on them and turn over at half time |
| **Changing tent** | The roof is stretched tight, so a monkey bounces off it |
| **Lifeguard’s chair** | For a **Lifeguard**, who goes up it and blows his whistle |
| **Somebody’s fishing things** | A stool to sit on, a rod, a flask and maggots. **Gone fishing** is a [pastime](pastimes.md), one person to each |
| **Cool box**, **Life ring on a post**, **Notice to bathers**, **Punt, upside down** | |

**River bed** and **Muddy bank** are floor tiles, for underneath and round the edge.

## Who goes in

**A day on the river** is a [pastime](pastimes.md). People put a towel down and then go in, by inches or by jumping off the bank. A bank that drops to 1.2 m within 3 m of the edge is one to jump off. In the water they swim four different ways, float on their backs, stand on their hands, splash each other, dive for sticks they have thrown in, talk, swing in on a rope, and find something to lie on. Then they come out wherever is nearest, have a lie down, and do it again. Anybody who goes for a swim in a pond or a lake of any size does a bit of the same.

Some keep their hats and sunglasses on. A hat comes off when they go under, and floats away.

What they say is in [river.txt](../people/voices/river.txt).

A **Lifeguard** is a job. He goes along the bank, or round a pool, up his chair if he has one, and does not like the look of it.

## What lives in it

**A pike**, if there is a shopping trolley. It has nothing to do with people beyond a nibble at somebody's foot now and then, which gets them on to the nearest thing that floats. In the [monkey game](../../minigames/WaywardMonkeys/README.md#lower-dabbling) it comes for anything that is in the water and out of its depth, and for anything that stands about too long on something that floats and is not tied down. The numbers are `lurks` in [pike.json](../animals/pike.json), and [lurker.gd](../runtime/animals/lurker.gd) says what each thing it hunts is asked.

| | |
|---|---|
| `deep` `sees` `range` | How far down it keeps, how far off it notices something, and how far from home it goes |
| `notices` `quickens` | Seconds before it does anything, and then before it is at full speed |
| `snaps` `shove` `up` | How near it has to be, and how hard it throws what it bites |
| `waits` `bumps` `full` | Seconds going round under something that has got out, seconds before it pushes up whatever that is standing on, and seconds before it is hungry again |
| `nips` | Seconds between one foot and the next |

**Anything small that is dropped in** floats off with the current until it catches on the bank. `wash()` in afloat.gd. Leaves go the same way, fish rise, and there are dragonflies wherever something has `reeds` or `lily` in its tags.

## Making more of it

Something floats if its kit says `floats`, with the surface of the water at 0 in the model:

| | |
|---|---|
| `how` | `ring`, `bed` or `raft`, which is how they lie on it. Anything else is for looking at |
| `seats` | `[x, y, z, which way]` for each person, with their feet forwards. y is 0 for a ring with the water where it should be, and for an air bed 16 cm thick |
| `wide` | Metres across, to keep off things |
| `solid` | What a monkey lands on: `[radius, height, y]` for a disc, or `[x, y, z, width, height, depth]` |
| `bounce` | How much it gives back. 0 is not at all |
| `heavy` `stiff` `catches` | How little it minds being landed on, how quickly it bobs, and how much of the current it feels |
| `moored` | Tied to where it is |

`vine` is how long something that hangs is, in metres, or a length for each variant. `people` beside it means people can use it.

| In [runtime/water](../runtime/water) | |
|---|---|
| `reach.gd` | One stretch of water: where it goes, how near the side is, and the current |
| `afloat.gd` | Everything on top of it. `struck()` and `dunk()` are for something landing on a raft or a head, and `follow()` keeps something solid under each for a game with a monkey in it |
| `dip.gd` | One person, from the edge of the bank until they are back on it |
| `vines.gd` | What hangs |
| `ripples.gd` | Rings, leaves and dragonflies |

In a behaviour chain, `Swim` with `about ring|about` goes in for a ring, or failing that a swim. The words are the ones at the top of `dip.gd`.

Every clip takes the surface to be 1.22 m above the feet. Those are made by `swim_motion.py`. A new way to jump in is a clip called `jump_something` and its name in `dip.gd`.

```sh
python3 assets_3d/source/generators/river.py
python3 assets_3d/source/generators/swim_motion.py
python3 assets_3d/source/generators/lifeguard.py
python3 assets_3d/source/generators/river_bank.py
python3 assets_3d/source/generators/river_bank_motion.py
python3 assets_3d/source/generators/river_ground.py
python3 assets_3d/source/generators/river_sounds.py
python3 assets_3d/source/generators/pike.py
```
