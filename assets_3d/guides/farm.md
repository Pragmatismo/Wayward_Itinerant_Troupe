# Farms

Everything works on any map. The pieces are under **Farm** in Architecture, Equipment and Vehicles, and **Kitchen garden** in Landscaping. The animals come with what they live in or by painting an **Animal area** for them. [What the animals do](animals.md#big-ones).

| | |
|---|---|
| **Loose box** | A stable with a horse in it, in the coat its variant is named after, or **Empty**. Three in a row is a stable block. Open the door and the horse goes for a walk |
| **Milking stall** | The same with a cow. Somebody can sit down and milk her |
| **Post and rail fence** and **Dry stone wall** | 3 metres to a piece, with a **Five-bar gate** and a **Stile** to go in the gaps. A monkey runs along them and a sheepdog goes over them |
| **Barn with a loft** | Right through from front to back, with beams across it and a loft at one end |
| **Hay barn** | A tin roof on posts with bales under it. **Hay** comes round, in a loose heap, stacked, or as a cart load |
| **Farmhouse** | Only an outside |
| **Dog kennel** | One sheepdog each, in the coat of the variant |
| **Jump for a horse** | Poles, barrels or a wall. The horses go round it |
| **Tractor**, trailer, wind pump, trough, scarecrow | All parked |
| **Vegetables in a row**, compost, beehives, fruit trees, picking ladder | For a kitchen garden. The **Gardener** hoses them |
| **Picnic on a rug** | With the hamper open and everything out. Room for four |
| **Bicycles, leant up** | Two, on each other |
| **Picnic for two** | A quilt, two cushions, strawberries and champagne, for [a couple](romance.md). It faces the way the cushions do, which is where the water wants to be |
| **Harvest display** | Sheaves, a marrow, pumpkins and what was left over |
| **Duck house** | In the lake, at the height of the water, with [ducks](animals.md#on-the-water) |
| **Little jetty**, **Lily pads**, **Bulrushes** | Under **Lakeside** in Landscaping. Lily pads go at the height of the water |

Ground for it is in `farm_ground.py`: meadow, pasture, farm track and stubble.

## Who works there

**Farmer**, **Milkmaid** and **Stable hand** are jobs like any other, in [farm_work](../behaviours/farm_work), and none of them needs a zone. They milk, groom, muck out, fork hay, throw corn about, straighten churns, kick the tractor and look at the sky. Each thing is only done where there is something to do it with. The farmer also tells the [sheepdogs](animals.md#working-together) what to do.

The **Horsewoman** is a job too, and it is not clear who gave it to her. She is in boots, jodhpurs, a black jacket and a velvet hat (the outfit **Out riding**), and she goes round the stables and the jumps tapping her boot with a riding crop, pulling her gloves on, telling horses about their posture and practising her rising trot without one. In the [monkey game](../../minigames/WaywardMonkeys/README.md#furrows-end) the crop is for monkeys.

## Visitors

**A picnic** is a [pastime](pastimes.md). Put down a **Picnic on a rug** and people come and sit on it, eat what is there, lie in the sun, wave at a wasp, lean on a gate to look at the cows, give a horse a carrot, and step in something. People with an interest in the **countryside** do the last few whatever they came for.

If there is a dog about they call it over, throw a ball for it, wipe their hand afterwards, make a fuss of it and rub its belly. They pat the horses. [Any animal](animals.md#people) will do.

## A barn dance

Under **Party** in Décor there are **Bales to sit on**, a **Beam to swing from** and **Churns to drum on**, for monkeys, who know what to do with them. [How a kit says so](animals.md#dancing).

## Making more of it

A kit that an animal can jump over has `leap`, its height in metres. Anything thin and long with that in it counts as a fence, whichever way it is turned. A box for some other animal wants [keeps](animals.md#in-a-cage), a **Shut** and an **Open**, and `out` far enough in front that something as long as a horse can turn round.

```sh
python3 assets_3d/source/generators/farm_goods.py
python3 assets_3d/source/generators/farm_ground.py
python3 assets_3d/source/generators/farm.py
python3 assets_3d/source/generators/farm_motion.py
python3 assets_3d/source/generators/lakeside.py
python3 assets_3d/source/generators/lakeside_motion.py
python3 assets_3d/source/generators/riding.py
python3 assets_3d/source/generators/harvest.py
```
