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
- A node is an idle and an action is a one-shot transition. Both have `frames` (2–3600), optional `fps` (1–120, default 24) and a `roles` dictionary of role ID to ordinary motion joint tracks. Omitted roles rest on nodes and interpolate between their endpoint poses on actions. Only store interior joint keys on transitions. Frame 0 and frame count minus one always derive from the two node poses at frame 0. Use the root for object-space travel in the slot's axes. The preview compensates for shorter bodies when sitting and lying. Contact poses still need inspection on both bodies.
- Optional `props` maps each role to an array of ordinary [prop tracks](README.md#prop-json-contract). A released prop's stage is relative to that role's slot. Optional `contacts` maps each role to `L` or `R` hand tracks with rows `[frame,x,y,z,reach]`. Positions use object coordinates and reach is 0–1. Hand targets apply after prop IK. Avoid competing targets on one hand. Use zero reach at entry and exit for a smooth blend.
- A variant may set `enabled`, `offset` (XYZ and yaw applied to all slots), `nodes` or `actions`. Override individual nodes or actions with complete replacements. Omitted values use the common definitions. The variant offset transforms the roles, while part pivots and contact targets stay fixed to the object.
- Optional action fields `state`, `model_state` and `result` mean required starting kit state, shape to animate and final persistent kit state. The wardrobe always animates the closed geometry, even when closing it. Its reverse keys start with the doors rotated open.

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

## Shared seating and activity previews

A variant may override the complete `slots` dictionary. The bar table uses the common two-seat layout for the round table and separate four-seat and six-seat layouts. **Roles and points** edits the selected layout. Adding or removing a participant updates all layouts. The optional variant offset still applies. Use `single` occupancy for independently reserved points on stationary furniture. Moving a fixture requires exclusive use.

The optional `seat_entry` flag is for a single role with a `seated` node. Its first root key locates the seat relative to the approach. Sunward tries the approach first, then checks for clearance beside the seat. The seated pose stays fixed while the start and end of the motion adapt to the walkable position. `grounded` keeps a character's feet on the terrain when the object sits on a worktop. The coffee machine uses a nominal 81 cm worktop in Studio. Key hand contacts relative to the machine.

An action can use `excluded_states` to prevent it on specific kit states. For example, a bare bar table has no chairs. Buffet actions instead use the existing `state` requirement to match the food on display. A treadmill uses looping walking and running nodes with transitions to switch speed or stop.

All new motions are original Wayward content for reuse and modification in the project and its forks. The editable CAJ files are the source. To validate the default graphs, switch through variants and sample them on both bodies, run

```sh
godot --headless --path assets_3d/character_editor --script tests/library_actions.gd
```

## Fittings, shower spray and worktops

A wall-mounted kit with an object CAJ uses the existing fitting transform and collider. Positive Z points away from the wall. Set `grounded` on the graph and put the nominal negative mount height in the slot Y so the Studio preview places the actor below the fixture. The sandbox uses the actual ground. An optional prop flag `fixture_height: true` shifts its stage keys by the difference between actual and nominal mounting heights. Hand contacts already use fixture coordinates.

An optional `spray` on a node or action holds `[first_frame, last_frame, x, y, z]` in fixture coordinates. The animated drops follow the shared frame clock in Studio and Sunward. For example, the double shower uses the head on the open side of the screen. Leave the field off to stop the spray.

Both sizes of pool table use two participants and the Clear surface during play. The numbered tracks move the cues and three loose balls through a scripted pair of corner shots. Each new frame resets the balls and releasing the table restores its map state.

The new motions and kit designs are original Wayward contributions for modification, reuse and redistribution in the project and forks. The editable sources for the matching kits are `bar.py`, `billiards.py`, `kitchen.py` and `guest_room.py` under `assets_3d/source/generators`.
