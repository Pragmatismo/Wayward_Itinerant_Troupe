# Character Studio

Import this folder's **project.godot** into Godot 4 and press **F5**. Open it from the repository with the sibling `characters`, `animations` and `library` folders in place. The editor starts with Mara walking. Change to Leo at any point to see the same pose on the second body. No Blender installation is needed to run the editor.

![Mara and Leo walking in place, rendered from the shared motion](../animations/walk.webp)

This earlier preview shows the shared gait before the detail upgrade. The editor shows one body at a time. The walk runs in place for one second. Its planted foot speed corresponds to approximately 1.08 m/s for Leo and 1.00 m/s for Mara at normal playback speed.

## Compare character detail

Choose **Detail** under the character selector. The readout shows the active mesh and triangle count. Pause on a frame or leave the animation playing and switch between High, Medium and Low. **Face** frames the current head position. Use **Front** or **¾** to return to a full-body view.

| Detail | Mara | Leo | Portrait | Automatic distance |
|---|---:|---:|---:|---|
| High | 66,176 | 65,908 | 1024 × 1024 | Under 3 m |
| Medium | 15,936 | 15,780 | 512 × 512 | 3–15 m |
| Low | 3,932 | 3,836 | 256 × 256 | Beyond 15 m |

Automatic measures the camera's distance from the hips. A 5% overlap in either direction prevents repeated switches during a stride. Manual choices stay fixed as you zoom. These controls only affect the preview.

The studio keeps the selected character's three meshes in memory, drawing one at a time on the same skin and skeleton. A game can load a single level from the character JSON. The original GLB names still select Medium. Keep the High glTF and its four matching numbered binary buffers together. Copy the entire characters folder when moving the studio.

## Try an interaction

Open **Examples** on the top bar. Each example plays immediately and can be edited or saved under another name.

| Example | What to inspect |
|---|---|
| [Drink beer](../animations/beer.json) | The bottle follows the mouth socket. Its rim meets the lips at frame 25. The right hand tracks the bottle as the head tips back. |
| [Golf putt](../animations/putt.json) | Both hands follow separate points on one putter. At frame 36 the club meets the second prop, a ball with its own rolling track. |
| [Lay out towel](../animations/towel.json) | The hands lower the striped beach towel, let go and move away. At frame 58 the cloth is flat. The character steps onto it, sits and reclines. |

The towel uses a simple bend from the held edge to the floor. The ball follows authored keys. Neither requires a physics simulation.

## Props and hands

1. Toggle **Props** above the viewport. **Rig** adds orange markers at attachment points. Select a library variant and click **Add**. Each instance has its own track in **In this clip**. An item exists for the entire clip.
2. Pick **Attach to**. A hand carries the item automatically. The stage stays fixed as the body moves. Changing the parent snaps the item's offsets back to zero at the current frame. Edit the offsets and rotation to fine-tune it.
3. For a held item, adjust **Grip** to place the contact point on the handle. This changes the selected hand's grip for the whole clip. Attachments reference the existing library asset. Edits stay in the animation.
4. For two hands, attach to the stage or a body socket. Set both **Hand reach** values to 1 and edit each grip separately. The arm solver bends the elbows and keeps arm lengths fixed. If a hand cannot reach, reposition the prop or pose the torso. A value of 0 uses the joint animation and intermediate values blend between the two. Use one controlling prop per hand.
5. Use **Release** to key the current world pose on the stage with free hands. For a prop already on stage with reach enabled, put a key just before release to control the duration of the blend. Releasing midair leaves the item there until another key moves it.
6. With Props open the timeline diamonds, key buttons and previous/next controls use the selected prop track. Select a joint to return to posing. Undo and redo cover both kinds of edits.

## Prop JSON contract

The optional `props` array extends existing clips. Omit it for ordinary joint animation. Each item uses an ID, variant and state from the sibling `library/props` catalogue. This example carries a bottle in the right hand.

```json
{
  "asset": "beer_bottle",
  "variant": "Default",
  "state": "Default",
  "grip_R": [0, 0.09, 0, 0, 0, 0],
  "grip_L": [0, 0.09, 0, 0, 0, 0],
  "keys": [
    [0, "hand_R", 0, 0, 0, 0, 0, 0, 0, 0]
  ]
}
```

- Grips are prop-local `[x, y, z, rx, ry, rz]` in metres and degrees. An identity grip places the thumb along the object's +Y. Props retain their physical size across bodies.
- Each key is `[frame, socket, x, y, z, rx, ry, rz, reach_R, reach_L]`. The offset follows the socket, with grip alignment applied first for hand sockets. A hand carrying the item ignores its own reach value. Position, angle and reach interpolate between keys on the same socket. Different sockets switch at the new frame.
- Socket names are `hand_R`, `hand_L`, `stage`, `mouth`, `chest`, `back`, `hip_R`, `hip_L`, `head` and `root`. [attachments.gd](attachments.gd) defines the offsets from the reference skeleton. Socket offsets scale with the body. Stage coordinates stay in metres.
- The Beach variant of `towel` accepts `"drape": true`. Use stage coordinates with zero pitch and roll. Raise its Y to lift the hem at local Z −0.92 m. Return Y to zero to lay it flat.
- The 24-joint adult rig preserves the original 20 joints and adds `fingers_L`, `tips_L`, `fingers_R`, `tips_R`. Each pair curls four fingers together. Positive Z closes the right hand, negative Z the left. Gripping automatically blends these joints toward a curled pose. The thumb stays fixed.


## Make a motion

1. Choose **New** for the neutral standing pose, or **Open** an existing JSON clip. Set the name, frame count, FPS and loop switch. Playback speed only affects the preview.
2. Right drag to orbit, middle drag to pan and scroll to zoom. A view preset resets the framing. Choose a joint from the list or turn on **Rig** and click a dot. The selected joint turns amber.
3. Scrub to a frame. Change a rotation or, on the root or hips, an offset. Editing sets a key on that joint. **Set joint key** also captures an interpolated pose without changing it. For a held pose, put the same values at each end of the hold.
4. Diamonds show keys for the selected joint. The previous and next key buttons wrap through that track. **Delete joint key** lets the neighbours interpolate through the frame. **Key neutral pose for joint** explicitly records zero rotation and offset. To shorten a clip, first remove any keys outside the new range.
5. Use Space to play or pause, arrows to step and Ctrl+Z or Ctrl+Y to undo or redo when the viewport has focus. **Save as** writes a JSON file. Use a different filename to keep the original walk. The GLBs are unchanged.

## Writing clips by hand or with an AI

Start from [walk.json](../animations/walk.json) or this complete nod. Save plain JSON in the animations folder. Only give the assistant the clip and this contract for simple edits. It can change one track at a time.

```json
{
  "format": "wayward-motion-1",
  "rig": "wayward_adult_v1",
  "name": "Nod",
  "fps": 24,
  "frames": 18,
  "loop": false,
  "tracks": {
    "head": [
      [0, 0, 0, 0],
      [6, 14, 0, 0],
      [12, -2, 0, 0],
      [17, 0, 0, 0]
    ]
  }
}
```

- Each row is `[frame, x, y, z]`. Angles are degrees from the neutral pose, between −180 and 180. The neutral axes are +Y up, +Z forward and +X the character's left. Positive X nods the head forward or bends a knee. Negative X brings a thigh forward. Rotation order is Godot YXZ. Rotation inherits the parent's movement.
- Only `root` and `hips` may also use `[frame, x, y, z, dx, dy, dz]`. Offsets use metres on the reference body, scaled by the character's sidecar. Each component ranges from −10 to 10. Root moves the whole body from the ground. Hips move the pelvis and descendants.
- Use 1–3600 frames at 1–120 FPS. Key frames are whole numbers from zero to frame count minus one, strictly increasing on each track. Omitted joints stay at rest relative to their parent. Omit empty tracks.
- Each component interpolates linearly with the shortest angle between rotations. Add intermediate keys for easing or long turns. Loops interpolate across the seam. For a 24-frame loop the next frame after 23 is 0. Non-looping tracks hold their first and last keys outside the keyed interval.
- The central joints are `root`, `hips`, `spine`, `chest`, `neck`, `head`. Append `_L` or `_R` to each of `upper_arm`, `forearm`, `hand`, `thigh`, `shin`, `foot`, `toe`. Side is always the character's own.

## Reuse and checks

The character files hold the mesh, materials, skeleton and skin. The JSON sidecar records the rig ID, model, reference scale, height and triangle count. Mara is about 1.69 m tall and Leo about 1.82 m. Both use the same 24 joint names and hierarchy. The sampler in [motion.gd](motion.gd) handles differences in the underlying bone axes. It takes a frame as an argument so another preview can use the same clock later. The v1 file describes a single skeleton. All prop tracks share the character clock. Clothing, fixed scenery interactions and navigation remain separate.

Run these from the repository root. The validator accepts multiple paths after the double dash, relative to the Godot project or absolute.

```sh
godot --headless --path assets_3d/character_editor --import
godot --headless --path assets_3d/character_editor --script check_clip.gd -- ../animations/walk.json
godot --headless --path assets_3d/character_editor --script tests/studio.gd
godot --headless --path assets_3d/character_editor --script tests/props.gd
godot --headless --path assets_3d/character_editor --script tests/detail.gd
```

To rebuild all six models, use a dedicated Blender 4.3.2 background process with Node.js 18+ on PATH. The [Blender generator](../source/generators/people.py) clears its scene and creates temporary rigged control meshes. The [detail generator](../source/generators/people_lod.mjs) subdivides and shapes each body, sculpts the face, hair and extremities and paints the portrait. It samples these surfaces at lower densities, collapses short edges and filters the portrait in linear light. It uses only built-in Node modules. The exported models need neither tool for playback.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets_3d/source/generators/people.py
```

The meshes, materials, rig, motion clips and preview were made for Wayward. They may be distributed, modified and reused in Wayward and its forks. No external character models or motion capture files are included.
