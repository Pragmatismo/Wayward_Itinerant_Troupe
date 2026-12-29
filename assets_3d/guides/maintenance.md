# Maintenance and televisions

Somebody with a toolbox goes to a piece of machinery, puts the box down, opens it, tinkers for a while, packs up and takes it away again. Nothing is ever broken and nothing gets mended.

## Set it up

Give somebody the **Maintenance** job in the People tab of the map editor. No zone is needed. Paint one if they should only look after part of the map.

They live in the staff quarters, which is any map marked `staff_only` in [game.json](projects.md).

- **On other maps** they come out of the lift with the toolbox, see to a machine or two, and take the lift back down. They are out of sight for 25 to 75 minutes. When their shift is over they go down and stay there.
- **In the staff quarters** they are around all day. They look at something every hour or two, now and then take the lift up with the toolbox for a while, and watch television in between.
- **With no lift** they stay put and find a seat.

The toolbox is one real thing. It is in their hand, open beside them, or on the floor where they left it, and they go back for it. If they are called away for the toilet or a meal, they put it down first.

## What they work on

The **Look at some machinery** behaviour lists the models and how likely each is: boilers, pumps, tanks, breakers, drains, the golf buggy, the mower, washing machines and vending machines. Change it in Character Studio. Anything can go on the list, with nothing to animate. They go for things they have not seen to lately.

The game picks a clear spot at the front, or at any side of a vehicle, and goes by size. They kneel to a drain or anything lower than about 1.35 m, and kneel and then stand for anything taller. [repairs.json](../repairs.json) says what can be done at each height, with extras for things tagged `heating`, `tank`, `motor` or `electrical`.

## Chasing off animals

*Chase off an animal* sends them running after a [visitor that is making a nuisance of itself](animals.md#trouble), whatever they were doing.

## Television

Anything tagged `television` with an `Off` state can be watched: the wall television and the portable set. It has to be on, and the seat has to face it, be in front of it, near enough, and not behind a wall.

- Maintenance staff turn a set on, take the best seat in front of it, and turn it off again when they go, unless somebody else is watching or it is urgent.
- If the button is out of reach, they manage from the sofa.
- Anybody sitting in front of a set that is on may watch it. In a seat's motions, `needs_tv` marks the ones that are only offered then.

## Steps for any job

These are choices for a Maintain step in a behaviour.

| Action | What it does |
|---|---|
| `repair` | Fetch the toolbox, find one of the step's objects and tinker with it |
| `stow` | Put the toolbox down by the television, or wherever they started the day |
| `away` | Take the lift to the staff quarters. `min` and `max` are hotel minutes |
| `errand` | The same, going up from the staff quarters |
| `television` | Turn a set on, watch it, turn it off |

A job with `"quarters": "staff"` goes home by lift when off duty.

## Where it all is

- **The job** is [maintenance.json](../jobs/maintenance.json) and its tasks are in [behaviours/maintenance_work](../behaviours/maintenance_work).
- **Motions** come from `source/generators/maintenance_motion.py`: the toolbox, `activity_repair.caj` and the portable set. Watching from a seat is in `seats()` in `pastime_scenes.py`. `activity_repair.caj` has no object. Its `face` is how far their toes are from the machine.
- **Models** are the toolbox in `tools.py`, and both televisions in `hotel_room.py`.
- **The boiler suit** is in [painted.json](../clothing/painted.json).
- **Code** is [repairs.gd](../runtime/repairs.gd) and [telly.gd](../runtime/telly.gd).

```sh
python3 assets_3d/source/generators/pastime_scenes.py
python3 assets_3d/source/generators/maintenance_motion.py
godot --headless --path sandbox --fixed-fps 60 -- --check --maintenance
```
