# Shared Wayward runtime

The [sandbox](../../sandbox/README.md) runs any [project](../guides/projects.md), and Sunward is the working example. This development layout expects a trusted full checkout. The launcher mounts repository scripts and shaders in a temporary, process-specific Godot resource pack under user storage. It keeps the scripts' original resource paths. Library data stays on disk. A standalone exported build would need to package those dependencies separately.

## Responsibilities

- **sandbox.gd** loads the selected game definition, controls cameras and possession, dispatches interactions and retains changes by map and placement ID. The level editor continues to own the plan format. No scene or game rules are written into a plan.
- **world.gd** reuses the plan renderer, terrain, materials, lighting and animated doors. It adds interactive object identities, simple collision boxes and separate ray selection for small props. Door and object changes live in memory. States share the initial blocking footprint. Something long that is dropped and has nothing to stand on lies down, on whichever side brings it lowest.
- **routes.gd** builds a 20 cm grid from painted cells and the underlying ground around objects and portals. It accounts for rotated obstacles, wall thickness, door openings and pools. A swung leaf adds a path cost so two adjacent doors need not both be open. This approximate grid suits the current maps. Large sparse maps need a different navigation strategy. Pedestrian routes stay out of pools. Moving people do not change this grid.
- Optional **World** boundaries use the same terrain and scenery as the editor. The walking grid covers the entire rectangle, including the unpainted base. Its outer row is blocked. Gates expose named arrival points in `world.portals` just inside the perimeter. Outbound travel belongs to the game.
- **swimming.gd** samples straight out-and-back lanes at load time for filled pools deeper than 1.38 m, matching the existing buoyancy threshold. Automatic trips need a walkable, near-level deck and at least 2 m of swimming room. This is simple steering for hotel pools. It does not route around obstacles in water or compensate for strong currents. Ordinary movement in deep water uses the same stroke and treading clips.
- **pawn.gd** owns a person's rig, animation clock, detail, held item, inventory and orders. The body uses the Character Studio loader and prop sampler. Movement drives idle, walk and run. Possession suspends autonomous orders and cancels an ordinary walk. Switching control during a shared action keeps its participants and clock. It also closes people's eyes for sleep, sunbathing, a massage or a kiss.
- **session.gd** reserves a slot, approaches it and synchronises the actors and fixture with the existing [CAJ graphs](../character_editor/interactions.md). Single slots can be used independently. Groups take the selected partner first, then the nearest available people. Inventory checks and rewards belong to the initiator. Temporary spawned props are for choreography. The cue signal exposes events to game code. Music, sound and location cues have no game-specific handlers here. State events can address a placed object by ID.
- **pastimes.gd** is what people do with an afternoon: choosing it, getting there, the areas, the towel, whether it is still fun. **changing.gd** is where and how they get changed, and **pastime_page.gd** the F2 page. [Pastimes](../guides/pastimes.md).
- **guests/planner.gd** is what everybody means to do: diaries, to-do lists and what becomes of them.
- **talk/** is conversations and outings: who talks, what they say, what they remember, the bubbles, going places together, taking turns and watching. [Talking](../guides/guests.md#talking).
- **events/** runs classes, quizzes and the rest from their files, and brings people to work by car, bike, taxi or lift. [Events](../guides/events.md). **trips.gd** in the same folder runs [day trips](../guides/trips.md).
- **romance/** is couples: time together, how far they go in company, and strangers falling in love. [People in love](../guides/romance.md).
- **tidy.gd** has staff put their own plates, wrappers and cans in the nearest bin, unless they are rushed or fed up. Guests take cans, bottles and wrappers to one that is near enough.
- **characters.gd** is the unique people: their files, states, own lines and relationships. [Characters](../guides/characters.md).
- **kitchen.gd** is cooked food: what the chef makes, the plates on benches and buffets, and who takes them. [The kitchen and the dining room](../guides/kitchen.md).
- **repairs.gd** is people with a toolbox: what they look at, where the box is, and the lift. **telly.gd** is televisions, who can see one and watching it. [Maintenance and televisions](../guides/maintenance.md).
- **downpour.gd** is what people do in heavy rain: run for the nearest roof and wait, or put up an umbrella. Staff carry on, pets go in, and scents wash away. **puddles.gd** is what is left on the ground.
- **cinema.gd** shows films on anything that has a screen for them. [Cinemas and malls](../guides/mall.md).
- **upstairs.gd** is somewhere up in the air to walk about, made out of the `decks` in kits. People's routes are all on the ground, so this has its own.
- **airing.gd** has whoever is near open a window on a fine day, and shut it in the evening or the rain. The same windows are opened each time, a little under half of them.
- **rounds.gd** is going round with a tray: who to offer it to, and what they do about it. It runs the Offer step. `TRAYS` has the sorts of tray there are.
- **strings.gd** plays whatever part of the tune each musician is really playing.
- **animals/** is pets, wild animals and visitors: how each one thinks, who it trusts, what it steals, what people make of it, and calling maintenance. [Animals](../guides/animals.md).
- **fireworks.gd** is fireworks, for any scene. It says when each one goes off.
- **mount.gd** makes all of this available inside a Godot project without copying it. **cut.gd** takes part of a map as it loads, and **solid.gd** gives furniture its real shape for anybody small enough to go under it. **holds.gd** finds what they can [climb, run along or swing from](../guides/holds.md). [Building another game](../guides/projects.md#building-another-game).
- **traffic.gd** keeps people out from under things on wheels, the player's buggy included. They wait for one to pass, run if they are in front of it, and dive if it is too late to run. Taxis, cars and bikes brake for people as well. Test with `--check --traffic`.
- **shop.gd** is the hotel shop: customers, the queue, the till, stock and the shutters, and market stalls. [The hotel shop](../guides/shop.md).
- **mischief.gd** works out what is off limits, who fancies it and who notices. [Being naughty](../guides/mischief.md).
- **usage.gd** logs what guests and staff use, **usage_page.gd** draws the graphs and **usage_map.gd** colours the map. [What gets used](../guides/usage.md).
- **guests/reviews.gd** keeps what stuck in each guest's mind and writes their review. **mood_chart.gd** draws everybody's mood in guest watch. [Reviews](../guides/reviews.md).
- **rest.gd** sends people to bed and wakes them. **guests/bookings.gd** keeps the hotel as full as you asked for. [Sleep](../guides/guests.md#sleep).
- **schedule.gd** holds opening hours, shifts, events and the forecast. **feelings.gd** turns activity words into energy and mood. [How both work](../guides/guests.md#energy-and-mood).
- **guests/register.gd** keeps one record per person, their party, room and stay. Spawning asks it who is next. People who take the lift come back with their needs and history. [How people are made](../guides/guests.md#who-the-guests-are).
- **hud.gd** provides the sandbox panel, inventory, commands and contextual menus.

## Game data

A project's `game.json` names its maps, where people start, the lift and the starting states. [Projects](../guides/projects.md) lists every field.

## Activities without fixtures

The three `activity_*` entries in Character Studio use empty anchors registered in `Graph.ACTIVITIES`. Their files are normal object graphs with a `here` slot. The sandbox places the anchor at the initiator on clear ground and suggests the starting actions in the E menu. The same session handles the approach, shared hand targets, repeated cycles, exits and takeover. A return to the start releases the group. The towel uses the existing draped prop motion with a breathing rest pose and a return transition. It consumes no inventory. Swim, tread and splash are basic clips driven by immersion.

## Personal space

`personal_space.gd` maintains 2.4 m neighbourhood cells at roughly 10 Hz of simulation time. A pawn steers locally, then rejoins visible points on its original route. The static grid, door checks and physics still apply. The system derives reservations from live paths, approaches, exit poses and return lanes. New activities and destinations check them when planning. They never close a route through a doorway.

CAJ files can omit all of these settings. Default walking, idle, swimming, seated and other fixed radii are 0.30, 0.35, 0.45, 0.25 and 0.36 m respectively. Fixed actors use the animated hip position. The existing `occupancy` field controls access to the fixture. Add a separate optional `personal_space` object to a graph, a node, an action or a held-prop clip. A specific override replaces the graph profile. For example the towel rest node uses

```json
"personal_space": {"step_over": true, "length": 2.25, "placement": 0.35}
```

- `radius` sets walking clearance in metres per actor, capped at 0.85. `placement` controls how close other activities may start. A positive `length` extends the reservation along local +Z from the interaction anchor.
- `step_over` removes the walking radius while retaining placement clearance. A prop clip can instead specify `step_over_frame`. Furniture still has its own collision.
- `impatient(p)` is the random choice to replace with game temperament. After two seconds of obstruction a polite walker tries a slower, narrower pass. An impatient walker barges then. At five seconds either can burst through. A short collision-checked step moves mobile NPCs aside when space allows. A recoil animation shows the push. Fixed participants and the player keep their positions.

NPC route progress is measured against successive waypoints. A trapped walker can pass through the individual open door leaf blocking them. After eight seconds the walker tries another shove and recalculates the route. At eleven seconds they ignore personal space. After fourteen seconds they release the job and try to relocate onto nearby connected, vacant dry ground or a previous safe position. If neither is available they stop and replan in place.

**Keep Clear** is optional. Low discourages lingering, Medium keeps waiting positions and spontaneous activities away, and High sends idle explorers aside. Doorways automatically count as High. All three levels allow through traffic.

**F2 → Traffic diagnostics** lists local blocked walkers, waiting guests and fixture holders. Click a row to inspect the person. Wait times use simulation seconds. Failure, reroute and rescue counts accumulate throughout the session.

The game registers toilets, public toilets and wall urinals as alternatives for the same need. The first eligible guest in the queue gets the next reachable fixture. A visit holds its reservation through departure. Anyone taking control cancels the visit. Run `godot --headless --path sandbox --fixed-fps 60 -- --check --queues` to exercise a simultaneous rush and forced recovery.

Disabling Personal space clears the neighbourhoods, reactions and timers and skips planning checks and steering. Existing interaction slot ownership remains active.

### Natural shores

Optional map field `natural_water` maps metre cell keys to absolute surface heights in metres. Bed heights still live in `heights`. The same terrain triangles drive shore rendering, depth and collisions. On load, walking routes weight shallow cells at twice the usual cost and exclude deep cells. Natural swimming lanes use the unobstructed part of the existing route grid. A small pond may allow manual swimming without enough room for an automatic trip. Swimmers use direct lines to shore, so avoid sheer banks and enclosed underwater obstacles.

In the sandbox press **E** in 10–75 cm of water to stomp. Exploring guests sometimes do this themselves. Above 75 cm, use WASD or a swimming trip. Run `godot --headless --path sandbox --fixed-fps 60 -- --check --shore` from the repository root for the temporary beach test.

## Shelter, time and weather

The shared preview builds a single ceiling mesh and a coverage texture when the scene loads. Look up `world.daylight.sheltered(world_position)` in any camera mode. The texture stores one overhead height per sample. It starts at eight samples per metre and drops resolution to fit 4096 pixels on each axis. Coverage spanning over 4096 m disables the lighting mask with a warning. Maps can omit both `ceilings` and `ceiling_parts`. A value such as `Plaster@2650` records a finish and absolute height in millimetres. Split cells follow the floor polygon convention.

The clock belongs to the sandbox. Time changes update sky and exterior colour uniforms. Opaque geometry uses a depth-based tint pass and water samples the same mask. The shadow-free light stays fixed, so no lamps or shadow maps are needed per room. The editor uses its own preview time.

Call `set_weather(index)` on the sandbox to select clear (0), light (1), steady (2), heavy rain (3), storm (4) or heavy storm (5). Weather is a session setting independent of map data and the clock. From heavy rain up, people outside run for cover. Each rainy view draws one camera-local batch of streaks. The GPU moves them and samples the same shelter texture used by exterior lighting and water. Cutaway views also mask rain against the visible surface to keep rooms readable. Clear weather hides the batch. Drop and ring animation uses shader time, independent of simulation speed. The three heaviest presets share a single rain density. Call `tick_weather(delta)` with real frame seconds on the active view to animate the cloud layers and storm light. Call `set_flashes(false)` on the sandbox to disable lightning for the session. The brief glow uses sky uniforms and the existing outdoor tint pass, including its shelter check.

## Crowd performance

- The sandbox caches imported character scenes by model path. Each guest has a separate skeleton and skin because body height changes the inverse bind poses. F5 clears the model and animation caches for subsequent loads.
- The runtime records each rig's rest transforms after applying its proportions. Character Studio reads current bone rests while editing. Rebuild the binding if a future runtime feature changes a rig's rest pose.
- Ordinary NPC gait clocks advance every simulation step. Apply the latest pose once the camera has moved, with a three-metre margin around its view. Player, interaction and prop animation stay live for hand contacts, group actions and collision spacing. Taking control applies any pending pose immediately.
- Static door frames are indexed in four-metre cells. The exact range and route crossing checks still decide whether a door opens. A stationary NPC on a flat floor can reuse a settled contact until movement, a new position, a door animation or a reset. If adding moving platforms or other dynamic obstacles, invalidate these contacts when they move.
- The animation graph caches permitted starting states per style and variant. Current occupancy and partner availability are checked at each decision.

See [the benchmark](../../sandbox/README.md#repeatable-performance-check) for the repeatable crowd and playback checks.
