# Shared Wayward runtime

The [sandbox](../../sandbox/README.md) runs any [project](../guides/projects.md), and Sunward is the working example. This development layout expects a trusted full checkout. The launcher mounts repository scripts and shaders in a temporary, process-specific Godot resource pack under user storage. It keeps the scripts' original resource paths. Library data stays on disk. A standalone exported build would need to package those dependencies separately.

## Responsibilities

- **sandbox.gd** loads the selected game definition, controls cameras and possession, dispatches interactions and retains changes by map and placement ID. The level editor continues to own the plan format. No scene or game rules are written into a plan.
- **world.gd** reuses the plan renderer, terrain, materials, lighting and animated doors. It adds interactive object identities, simple collision boxes and separate ray selection for small props. Door and object changes live in memory. States share the initial blocking footprint.
- **routes.gd** builds a 20 cm grid from painted cells and the underlying ground around objects and portals. It accounts for rotated obstacles, wall thickness, door openings and pools. A swung leaf adds a path cost so two adjacent doors need not both be open. This approximate grid suits the current maps. Large sparse maps need a different navigation strategy. Pedestrian routes stay out of pools. Moving people do not change this grid.
- Optional **World** boundaries use the same terrain and scenery as the editor. The walking grid covers the entire rectangle, including the unpainted base. Its outer row is blocked. Gates expose named arrival points in `world.portals` just inside the perimeter. Outbound travel belongs to the game.
- **swimming.gd** samples straight out-and-back lanes at load time for filled pools deeper than 1.38 m, matching the existing buoyancy threshold. Automatic trips need a walkable, near-level deck and at least 2 m of swimming room. This is simple steering for hotel pools. It does not route around obstacles in water or compensate for strong currents. Ordinary movement in deep water uses the same stroke and treading clips.
- **pawn.gd** owns a person's rig, animation clock, detail, held item, inventory and orders. The body uses the Character Studio loader and prop sampler. Movement drives idle, walk and run. Possession suspends autonomous orders and cancels an ordinary walk. Switching control during a shared action keeps its participants and clock.
- **session.gd** reserves a slot, approaches it and synchronises the actors and fixture with the existing [CAJ graphs](../character_editor/interactions.md). Single slots can be used independently. Groups take the selected partner first, then the nearest available people. Inventory checks and rewards belong to the initiator. Temporary spawned props are for choreography. The cue signal exposes events to game code. Music, sound and location cues have no game-specific handlers here. State events can address a placed object by ID.
- **guests/planner.gd** is what everybody means to do: diaries, to-do lists and what becomes of them.
- **talk/** is conversations and outings: who talks, what they say, what they remember, the bubbles, going places together, taking turns and watching. [Talking](../guides/guests.md#talking).
- **events/** runs classes, quizzes and the rest from their files, and brings people to work by car, bike, taxi or lift. [Events](../guides/events.md). **trips.gd** in the same folder runs [day trips](../guides/trips.md).
- **romance/** is couples: time together, how far they go in company, and strangers falling in love. [People in love](../guides/romance.md).
- **pawn.gd** also closes people's eyes for sleep, sunbathing, a massage or a kiss. Guests get a face to match the age in the register.
- **tidy.gd** has staff put their own plates, wrappers and cans in the nearest bin, unless they are rushed or fed up.
- **characters.gd** is the unique people: their files, states, own lines and relationships. [Characters](../guides/characters.md).
- **kitchen.gd** is cooked food: what the chef makes, the plates on benches and buffets, and who takes them. [The kitchen and the dining room](../guides/kitchen.md).
- **shop.gd** is the hotel shop: customers, the queue, the till, stock and the shutters. [The hotel shop](../guides/shop.md).
- **mischief.gd** works out what is off limits, who fancies it and who notices. [Being naughty](../guides/mischief.md).
- **usage.gd** logs what guests and staff use, **usage_page.gd** draws the graphs and **usage_map.gd** colours the map. [What gets used](../guides/usage.md).
- **guests/reviews.gd** keeps what stuck in each guest's mind and writes their review. **mood_chart.gd** draws everybody's mood in guest watch. [Reviews](../guides/reviews.md).
- **rest.gd** sends people to bed and wakes them. **guests/bookings.gd** keeps the hotel as full as you asked for. [Sleep](../guides/guests.md#sleep).
- **schedule.gd** holds opening hours, shifts, events and the forecast. **feelings.gd** turns activity words into energy and mood. [How both work](../guides/guests.md#energy-and-mood).
- **guests/register.gd** keeps one record per person, their party, room and stay. Spawning asks it who is next. People who take the lift come back with their needs and history. [How people are made](../guides/guests.md#who-the-guests-are).
- **hud.gd** provides the sandbox panel, inventory, commands and contextual menus. The helper setup in Sunward is data-driven so it can be replaced for another game.

## Game data

Use a start map key, a maps dictionary with file, name and spawn [x,z] in metres, and a cast of name, model and style records. Model IDs correspond to character definitions. Animation styles resolve by file with a default fallback. The lift key is a shared portal name. Optional setups list a target map and ordered seats with role, at [x,z], yaw in degrees and optional prop. The player occupies the first seat.

All new runtime code and idle and run clips are original contributions for reuse, modification and distribution in Wayward and forks. No external assets were added.


## Activities without fixtures

The three `activity_*` entries in Character Studio use empty anchors registered in `Graph.ACTIVITIES`. Their files are normal object graphs with a `here` slot. The sandbox places the anchor at the initiator on clear ground and suggests the starting actions in the E menu. The same session handles the approach, shared hand targets, repeated cycles, exits and takeover. A return to the start releases the group. The towel uses the existing draped prop motion with a breathing rest pose and a return transition. It consumes no inventory. Swim, tread and splash are basic clips driven by immersion.

These animation tracks and extensions are original Wayward contributions for reuse, modification and redistribution in the project and its forks.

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

Sunward registers toilets, public toilets and wall urinals as alternatives for the same need. The first eligible guest in the queue gets the next reachable fixture. A visit holds its reservation through departure. Anyone taking control cancels the visit. Run `godot --headless --fixed-fps 60 -- --check --queues` from the Sunward project to exercise a simultaneous rush and forced recovery.

Disabling Personal space clears the neighbourhoods, reactions and timers and skips planning checks and steering. Existing interaction slot ownership remains active. These changes are original Wayward contributions for reuse, modification and redistribution in the project and forks.

### Natural shores

Optional map field `natural_water` maps metre cell keys to absolute surface heights in metres. Bed heights still live in `heights`. The same terrain triangles drive shore rendering, depth and collisions. On load, walking routes weight shallow cells at twice the usual cost and exclude deep cells. Natural swimming lanes use the unobstructed part of the existing route grid. A small pond may allow manual swimming without enough room for an automatic trip. Swimmers use direct lines to shore, so avoid sheer banks and enclosed underwater obstacles.

In the sandbox press **E** in 10–75 cm of water to stomp. Exploring guests sometimes do this themselves. Above 75 cm, use WASD or a swimming trip. Run `godot --headless --path sandbox --fixed-fps 60 -- --check --shore` from the repository root for the temporary beach test.

## Shelter, time and weather

The shared preview builds a single ceiling mesh and a coverage texture when the scene loads. Look up `world.daylight.sheltered(world_position)` in any camera mode. The texture stores one overhead height per sample. It starts at eight samples per metre and drops resolution to fit 4096 pixels on each axis. Coverage spanning over 4096 m disables the lighting mask with a warning. Version 3 plans can omit both `ceilings` and `ceiling_parts`. A value such as `Plaster@2650` records a finish and absolute height in millimetres. Split cells follow the floor polygon convention.

The clock belongs to the sandbox. Time changes update sky and exterior colour uniforms. Opaque geometry uses a depth-based tint pass and water samples the same mask. The shadow-free light stays fixed, so no lamps or shadow maps are needed per room. The editor uses its own preview time.

Call `set_weather(index)` on the sandbox to select clear (0), light (1), steady (2), heavy rain (3), storm (4) or heavy storm (5). Weather is a session setting independent of map data and the clock. Each rainy view draws one camera-local batch of streaks. The GPU moves them and samples the same shelter texture used by exterior lighting and water. Cutaway views also mask rain against the visible surface to keep rooms readable. Clear weather hides the batch. Drop and ring animation uses shader time, independent of simulation speed. The three heaviest presets share a single rain density. Call `tick_weather(delta)` with real frame seconds on the active view to animate the cloud layers and storm light. Call `set_flashes(false)` on the sandbox to disable lightning for the session. The brief glow uses sky uniforms and the existing outdoor tint pass, including its shelter check.

## Crowd performance

- The sandbox caches imported character scenes by model path. Each guest has a separate skeleton and skin because body height changes the inverse bind poses. F5 clears the model and animation caches for subsequent loads.
- The runtime records each rig's rest transforms after applying its proportions. Character Studio reads current bone rests while editing. Rebuild the binding if a future runtime feature changes a rig's rest pose.
- Ordinary NPC gait clocks advance every simulation step. Apply the latest pose once the camera has moved, with a three-metre margin around its view. Player, interaction and prop animation stay live for hand contacts, group actions and collision spacing. Taking control applies any pending pose immediately.
- Static door frames are indexed in four-metre cells. The exact range and route crossing checks still decide whether a door opens. A stationary NPC on a flat floor can reuse a settled contact until movement, a new position, a door animation or a reset. If adding moving platforms or other dynamic obstacles, invalidate these contacts when they move.
- The animation graph caches permitted starting states per style and variant. Current occupancy and partner availability are checked at each decision.

See [Sunward's benchmark](../../sandbox/README.md#repeatable-performance-check) for the repeatable crowd and playback checks.
