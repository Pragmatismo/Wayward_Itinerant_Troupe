# Character Animation JSON

A CAJ file is UTF-8 JSON. Basic and prop clips retain [wayward-motion-1](README.md#writing-clips-by-hand-or-with-an-ai). Fixed objects use `wayward-interaction-1`. Use lowercase identifiers with underscores for filenames, styles, roles, points, nodes and actions. Actual kit variant and state names are case sensitive. See the [golf kiosk](../animations/default/object/golf_kiosk.caj) and [wardrobe](../animations/default/object/wardrobe.caj).

## Minimal interaction

```json
{
  "format": "wayward-interaction-1",
  "asset": "jukebox",
  "roles": ["guest"],
  "slots": {"front": {"guest": [0, 0, 0.8, 180]}},
  "occupancy": "exclusive",
  "start": "standing",
  "variants": {},
  "nodes": {
    "standing": {"frames": 48, "roles": {}}
  },
  "actions": {
    "nod": {
      "label": "Nod to the beat",
      "from": "standing",
      "to": "standing",
      "frames": 25,
      "roles": {"guest": {"head": [[6, 14, 0, 0], [18, 14, 0, 0]]}},
      "events": [{"frame": 6, "type": "music", "id": "record_one"}]
    }
  }
}
```

## Placement and time

- Each slot is a complete arrangement for the group. Each role has a local `[x,y,z,yaw]` entry. Use metres, Y up, +Z forward and degrees. Yaw 180 faces the front of an object from positive Z. Approach and exit share the starting pose. The game can reserve a single point, multiple participants' places or the exclusive object via `single`, `multiple` or `exclusive`. Use exclusive for moving the whole object.
- A node is an idle and an action is a transition that can repeat its middle when both endpoints are the same node. Both have `frames` (2–3600), optional `fps` (1–120, default 24) and a `roles` dictionary of role ID to ordinary motion joint tracks. Omitted roles rest on nodes and interpolate between their endpoint poses on actions. Only store interior joint keys on transitions. Frame 0 and frame count minus one always derive from the two node poses at frame 0. Use the root for object-space travel in the slot's axes. The preview compensates for shorter bodies when sitting and lying. Contact poses still need inspection on both bodies.
- Optional `props` maps each role to an array of ordinary [prop tracks](README.md#prop-json-contract). A released prop's stage is relative to that role's slot. Optional `contacts` maps each role to `L` or `R` hand tracks with rows `[frame,x,y,z,reach]`. Positions use object coordinates and reach is 0–1. Hand targets apply after prop IK. Avoid competing targets on one hand. Use zero reach at entry and exit for a smooth blend.
- A variant may set `enabled`, `offset` (XYZ and yaw applied to all slots), `nodes` or `actions`. Override individual nodes or actions with complete replacements. Omitted values use the common definitions. The variant offset transforms the roles, while part pivots and contact targets stay fixed to the object.
- Optional action fields `state`, `model_state` and `result` mean required starting kit state, shape to animate and final persistent kit state. The wardrobe always animates the closed geometry, even when closing it. Its reverse keys start with the doors rotated open.

## Looped activities

A **node** is a situation with a looping idle pose. An **action** goes from one node to another, or back to itself. Use a marked section within a same-node action for a sustained activity. For example, get into a bath once, relax for a variable time, then climb out once. Never repeat the climb, picking up a magazine or putting in the coin on every cycle.

| Stage | Example at 24 fps | What to author |
|---|---|---|
| Current idle | 0 | The engine supplies the source node's frame-zero joint pose. |
| Intro | 1–23 | Settle into the movement once. |
| Loop start | 24 | Explicit keys at the first repeatable pose. |
| Activity | 25–95 | Animate a complete cycle, easing towards the return. |
| Loop return | 96 | Match frame 24. While repeating, playback wraps here to frame 24 with any fractional overshoot. |
| Outro | 97–119 | Finish once, put down props, release contacts and relax. |
| Animation end | 120 | For 121 frames the last index is 120. The engine supplies the destination node's frame-zero joint pose. |

Here is a complete timing example using the existing jukebox ID for validation. Save it **outside** the library for practice. It demonstrates leaning in, listening with repeated head turns and straightening up. The next decision can return the actor to standing. Replace the poses and dimensions for the real object.

```json
{
  "format": "wayward-interaction-1",
  "asset": "jukebox",
  "roles": ["guest"],
  "slots": {"front": {"guest": [0, 0, 0.8, 180]}},
  "occupancy": "exclusive",
  "start": "standing",
  "variants": {},
  "nodes": {
    "standing": {"frames": 48, "roles": {}},
    "listening": {"frames": 48, "roles": {"guest": {"chest": [[0, 6, 0, 0]]}}}
  },
  "actions": {
    "lean_in": {
      "label": "Lean in", "from": "standing", "to": "listening",
      "frames": 25, "roles": {"guest": {"head": [[12, 5, 0, 0]]}}
    },
    "listen": {
      "label": "Listen", "from": "listening", "to": "listening",
      "frames": 121, "fps": 24, "loop_start": 24, "loop_end": 96,
      "repeat_seconds": [15, 40],
      "roles": {"guest": {"head": [
        [12, 2, -3, 0], [24, 4, -6, 0], [42, 7, 0, 0],
        [60, 4, 6, 0], [78, 7, 0, 0], [96, 4, -6, 0], [108, 2, -3, 0]
      ]}}
    },
    "straighten": {
      "label": "Stand normally", "from": "listening", "to": "standing",
      "frames": 25, "roles": {}
    }
  }
}
```

### Rules that affect playback

- Both markers must be integers with `0 <= loop_start < loop_end < frames`. Allow space on both sides. At 24 fps, (96 − 24) / 24 gives a three-second cycle. Supply both fields or omit both. Omitting markers can repeat the entire action when a duration is requested.
- A marked action must have the same node ID in `from` and `to`. To finish in another pose, add an ordinary transition like straighten above, then choose it separately. Use a behaviour sequence if order must be guaranteed. A node alone can loop an idle indefinitely but does not specify the length of a visit.
- Leave joint endpoints out of action tracks. [interactions.gd](interactions.gd) samples **frame zero** of each connected node, regardless of its current idle time. Keep idle variations subtle. Root and hips include translation after rotation. For every participant match position, rotation and movement direction across the seam. Check explicit endpoints and seam keys for props, attachments, reach, parts and screen tracks too. These are not joint keys. Make the last visible sample lead naturally into the first.
- Put timed events, inventory consumption, grants and persistent object results on separate one-shot transitions. They are invalid on marked loops, even if the event falls in the intro. Keep a safe way home from every node without requirements or side effects. Cancellation can cut the action short and route from its source. Never depend on the outro for essential cleanup.
- Markers describe **where** to loop. The caller decides **how long**. In [the game sessions](../runtime/session.gd), ordinary automatic choices use `repeat_seconds` as a positive [minimum, maximum] in simulation seconds, including the intro. The timer expiring allows the current cycle and outro to finish. Without a duration request the action plays through once. A scripted sequence, staff idle or appointment may supply its own timing. Markers alone do not make a preview repeat.
- Optional `replay_chance` (0–1, requires repeat_seconds) is for another complete automatic attempt **after** the outro. It counts against the session decision limit. See [Turbo Luke](../animations/default/object/arcade_redline.caj) for an intro, race, crash and optional fresh coin. Use it only when another full attempt makes sense.

### Review a loop

Validate the file using [the contribution checks](../guides/objects.md#checking-a-contribution). In Studio scrub the frame before, at and after each marker, including the wrap from 95 to 24 here. In the game use a long enough automatic session for two wraps. Confirm the intro and outro each play once, then test the next action and an early cancellation. Check both bodies for feet sliding, hands missing targets and geometry passing through the actor. Validation checks structure, not visual continuity.

## Named parts

Add optional `moving_parts` to the kit generator's asset call. Each name maps to a local pivot and zero-based shape indices, for example `{"left_door":{"pivot":[-0.545,0,0.275],"indices":[31,32]}}`. Indices must be disjoint and refer to the same parts in every state and variant. The reserved name `object` moves the whole fixture. Unassigned shapes stay fixed relative to it. Existing kits need no additions for whole-object movement or state switches.

A node or action's `parts` maps names to sorted keys `[frame,x,y,z,pitch,yaw,roll]`. Offsets are relative to rest. Rotation is about the pivot. Outside the keyed interval the closest key holds. Temporary movement clears when the next clip begins. Author both ends of part, prop and contact tracks explicitly.

## Effects

`requires`, `consumes` and `gives` are optional arrays of prop IDs, with duplicates representing quantity. Consumed items must also be available. Test inventory is shared by the group. The ignore switch bypasses inventory checks only.

Each action may supply an `events` array. All entries require an integer `frame`, a `type` from the table below and a nonempty string `id`. Put events in frame order.

| Type | ID and additional data | Test behaviour |
|---|---|---|
| sound, music | Sound or track ID | Log a cue |
| set_state | Linked instance or group name, plus `value` for the desired state | Log a cue |
| location | Destination including entrance | Log a cue |
| spawn_prop | Prop ID plus `position` as local XYZ | Show its first variant and state |
| remove_prop | Prop ID | Hide the first matching spawned prop |
| give, take | Prop ID | Log the cue and settle one item on completion |

Test catches events across skipped frames. Scrubbing in Edit never executes them. Completion applies inventory and object-state changes once. Interrupt rolls back unfinished spawns and removals and discards pending rewards. It first snaps to the source pose, then takes the shortest available effect-free path to start at double speed. Without one it snaps to start. Previously completed actions stay committed until Reset. No game data is written during testing.

The sample motions are original Wayward content for modification, reuse and distribution in Wayward and forks.

## Helpers who may or may not be there

- `optional_roles` lists roles after the first that the interaction can do without. The hairdresser's chair is a seat for one until a stylist joins. If a helper is missing, their tracks are left out.
- `needs` on an action lists the optional roles it cannot do without. The action is hidden when one of them is missing. `seat_entry` still works when every role but the first is optional.
- `only` on an action lists the kit variants that offer it, such as a haircut on the Hairdresser chair and a pedicure on the Pedicure chair.
- `needs_tv` on an action offers it only in front of a television that is on. [Televisions](../guides/maintenance.md#television).
- `story: true` keeps guests from choosing the object by themselves. The player and scripts can still use it.

In the game a selected person joins as the first helper. To cast a scene from code, pass the helpers in role order: `interact(patient, table, "", false, {}, {}, [surgeon, nurse])`. Then `patient.job.choose("operate", 60.)` repeats the operation for a minute. The operating table goes `get_on`, `examine`, `put_under`, `operate`, `stitch`, `wake`, `get_off`.

Keep a tool on the `stage` anchor with full reach while it must meet something, as the scalpel, scissors and varnish brush do. The hand follows the tool, so its tip stays in place for tall and short people. To hide a prop, put it at `["root",0,-9,-9,…]`, which is underground whether the person stands, sits or lies on their back. A change of anchor is a cut, so it never slides through the floor.

## Shared seating and activity previews

A variant may override the complete `slots` dictionary. The bar table uses the common two-seat layout for the round table and separate four-seat and six-seat layouts. **Roles and points** edits the selected layout. Adding or removing a participant updates all layouts. The optional variant offset still applies. Use `single` occupancy for independently reserved points on stationary furniture. Moving a fixture requires exclusive use.

The optional `seat_entry` flag is for one required role with a `seated` node. Its first root key locates the seat relative to the approach. the game tries the approach first, then checks for clearance beside the seat. The seated pose stays fixed while the start and end of the motion adapt to the walkable position. `grounded` keeps a character's feet on the terrain when the object sits on a worktop. The coffee machine uses a nominal 81 cm worktop in Studio. Key hand contacts relative to the machine.

An action can use `excluded_states` to prevent it on specific kit states. For example, a bare bar table has no chairs. Buffet actions instead use the existing `state` requirement to match the food on display. A treadmill uses looping walking and running nodes with transitions to switch speed or stop.

All new motions are original Wayward content for reuse and modification in the project and its forks. The editable CAJ files are the source. To validate the default graphs, switch through variants and sample them on both bodies, run

```sh
godot --headless --path assets_3d/character_editor --script tests/library_actions.gd
```

## Fittings, shower spray and worktops

A wall-mounted kit with an object CAJ uses the existing fitting transform and collider. Positive Z points away from the wall. Set `grounded` on the graph and put the nominal negative mount height in the slot Y so the Studio preview places the actor below the fixture. The sandbox uses the actual ground. An optional prop flag `fixture_height: true` shifts its stage keys by the difference between actual and nominal mounting heights. Hand contacts already use fixture coordinates.

An optional `spray` on a node or action holds `[first_frame, last_frame, x, y, z]` in fixture coordinates. The animated drops follow the shared frame clock in Studio and the game. For example, the double shower uses the head on the open side of the screen. Leave the field off to stop the spray.

## Bedding

A kit with a `quilt` part can have its duvet moved by an optional `bedding` track on a node or action. Each row is `[frame, turn, corner, mess, lift]`. The first row is at frame zero and values ease between rows. See [hotel_bed.caj](../animations/default/object/hotel_bed.caj).

| Value | Meaning |
|---|---|
| turn | Metres of cloth folded back from the top edge, across the full width |
| corner | Extra metres folded back on the approach side (−X) |
| mess | 0 for smooth, 1 for a slept-in bed |
| lift | Metres of air under the duvet when it is shaken out or settles |

The cloth also rests on the hips, legs and, when lying down, the torso of the first participant. Arms never push it, so keep hands above it or near the pillow. Someone standing beside the bed or sitting on its edge does not lift it. Without a track the duvet returns to the shape stored in the kit state.

End a getting-in action with the untidy state as its `result`, then use `model_state` with the made shape on every position and action in bed. The way out needs no result, which keeps cancellation safe. Match the bedding and pillow values at the end of each transition to the state or position that follows. All three hotel beds share a 520 mm mattress top and keep the sleeper 460 mm from the approach edge, so a variant only overrides its slot.

## Mud

A `mud` part in a kit is a bath of warm mud with slow bubbles and optional steam. An optional `mud` track on a node or action coats whoever has been in it. Each role has rows of `[frame, cover, top]`, starting at frame zero. Cover is 0 for clean and 1 for thick. Top is the height the mud reaches in metres on a standing body, so 0.3 is shin deep and 1.46 is up to the neck.

- The coat lies over skin, tattoos and painted clothes. Hair and faces stay clear, so use the `mud_mask` prop for a face.
- To rinse, lower the top and thin the cover over the same action.
- Every node somebody can be muddy in needs the track. Give the last action home a rinse. The coat is always removed when the visit ends.

A prop with `"match": true` takes the finish of the object it is used with. The handful, pail and mask of the mud bath are always the colour of its mud. See [mud_bath.caj](../animations/default/object/mud_bath.caj).

Both sizes of pool table use two participants and the Clear surface during play. The numbered tracks move the cues and three loose balls through a scripted pair of corner shots. Each new frame resets the balls and releasing the table restores its map state.

The new motions and kit designs are original Wayward contributions for modification, reuse and redistribution in the project and forks. The editable sources for the matching kits are `bar.py`, `billiards.py`, `kitchen.py` and `guest_room.py` under `assets_3d/source/generators`.
