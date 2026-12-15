# Character Studio

Import this folder's **project.godot** into Godot 4 and press **F5**. Open it from the repository with the sibling `characters` and `animations` folders in place. The editor starts with Mara walking. Change to Leo at any point to see the same pose on the second body. No Blender installation is needed to run the editor.

![Mara and Leo walking in place, rendered from the shared motion](../animations/walk.webp)

This is a preview of the exported meshes posed with the Godot sampler. The editor shows one body at a time. The walk runs in place for one second. Its planted foot speed corresponds to approximately 1.08 m/s for Leo and 1.00 m/s for Mara at normal playback speed.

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

The character files hold the mesh, materials, skeleton and skin. The JSON sidecar records the rig ID, model, reference scale, height and triangle count. Mara is about 1.69 m tall and Leo about 1.82 m. Both use the same 20 joint names and hierarchy. The sampler in [motion.gd](motion.gd) handles differences in the underlying bone axes. It takes a frame as an argument so another preview can use the same clock later. The v1 file describes a single skeleton. Clothing, props, interactions and navigation are outside this editor.

Run these from the repository root. The validator accepts multiple paths after the double dash, relative to the Godot project or absolute.

```sh
godot --headless --path assets_3d/character_editor --import
godot --headless --path assets_3d/character_editor --script check_clip.gd -- ../animations/walk.json
godot --headless --path assets_3d/character_editor --script tests/studio.gd
```

To rebuild the two GLBs and their sidecars, use a dedicated Blender 4.3.2 background process. The [generator](../source/generators/people.py) clears its Blender scene.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets_3d/source/generators/people.py
```

The meshes, materials, rig, walk and preview were made for Wayward. They may be distributed, modified and reused in Wayward and its forks. No external character models or motion capture files are included.
