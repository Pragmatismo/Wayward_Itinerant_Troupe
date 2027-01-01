# Character Studio

Import this folder's **project.godot** into Godot 4.8 and press **F5**. Open it from the repository with the sibling `characters`, `animations`, `clothing` and `library` folders in place. The home screen shows the same adult walking twice, once with the base appearance and once in a complete outfit. Click the demo name to cycle or use the dropdown. Reroll keeps a named person's body and samples another available outfit. Groups generate a fresh adult. People reads the character collection and editable group templates. Jobs opens a separate work editor. No Blender installation is needed to run the editor.

![Mara and Leo walking in place, rendered from the shared motion](../animations/walk.webp)

The walk runs in place for one second. Its planted foot speed corresponds to approximately 1.08 m/s for Leo and 1.00 m/s for Mara at normal playback speed.

## Jobs

Open **Jobs** on the home screen. The selected demo models the uniform. **Next person** changes the preview without creating a worker. **Try uniform** rolls a fresh combination. The person keeps their own proportions, colouring, tattoos and temperament.

- **Job** sets the name, description, staff access, work need, routine interval in seconds and animation folders. Choose **New child** to specialise the saved job. The parent chain is shown beside the selector. Reset an individual field, task, pin or uniform slot to follow the parent again. **Save copy** makes a sibling with its own ID.
- **Responsibilities** links existing behaviours by ID. Add one with the picker or open **New chain**, save it, return and add it. **Graph** opens the linked file for editing. Changes to that graph affect every job that uses it. Make a copy for a private variation. The menu beside Graph changes the section, guest request ID and preferred animation folder.
- **Reactive** matches a guest request. A blank ID accepts any request. The highest eligible priority wins, with weights breaking ties. **Routine** and **Idle** use relative weights. A zero weight excludes a task. **Test roll** samples one section and traces a possible route assuming available targets. Use the graph simulator for failed targets, weather and loop tests.
- **Equipment** follows the work need, enabled responsibilities, named targets, nested calls and held props. A tick pins an extra item. Search the full library to add more. Open a graph from Jobs and the associated objects appear first with a star. The Animation button opens the matching fixture in the animation editor. A preferred task style takes precedence over job styles, then the chain style and the default folder.
- **Uniform** uses the People wardrobe picker. Keep personal clothing, replace a slot, remove it or use an optional replacement. The optional percentage controls whether to replace the personal item. The category and item weights choose the replacement. A one-piece occupies both base slots.

Definitions live under `assets_3d/jobs`. Hospitality supplies staff access, an interval and shared uniform rules. Bartender inherits those rules and adds five guest request chains, seven chores and three idle choices. Try **Mix a cocktail** to see a remembered counter, optional optics, several actions at the same counter and a shared payment chain. Try **Clear a round of tables** for a bounded loop followed by a call to wash up.

Find and Use steps can require a fixture condition. A successful Use can set or clear a condition. These flags last on the live fixture and can fall back to the fixture state, for example an Empty snack bowl. The Studio assumes a qualifying object exists unless you simulate unavailable targets. Teams, shifts and guests' requests only happen in the [sandbox](../../sandbox/README.md).

From `assets_3d`, run `python3 source/generators/bar_service.py` with Pillow to rebuild the kits and icons. Running `python3 source/generators/bar_work.py` replaces the bundled jobs, service motions and behaviour examples, so preserve local edits first. Run `godot --headless --path character_editor -s tests/jobs.gd` to check the editor and sample the tracks.

## Pastimes

Open **Pastimes** on the home screen. A [pastime](../guides/pastimes.md) is a job for somebody on holiday, so the page works like Jobs with other questions on it.

- **Pastime** sets the sticker, what they wear, short and long visits, when it can start, the biggest group, who it suits and what makes a place for it.
- **Things to do** lists the chains. A, M, E and L put each one in Arrive, Main, Easy or Leave, and it can be in several. Below them are activities and objects they use without a chain. **Test roll** picks one and traces it.
- **Equipment** shows every object it has something to do with, as the map editor highlights them.
- **Costume** asks for exact pieces instead of something from the wardrobe.

Run `godot --headless --path character_editor -s tests/pastimes.gd` to check the page, every pastime and every chain it uses.

## Clothing

Three-dimensional clothes are built in [outerwear_mesh.gd](outerwear_mesh.gd), and everything for the sea in [seawear.gd](seawear.gd): sailors' caps, blouses and bell-bottoms, oilskins, sou'westers, jerseys, flat caps and headscarves. What people wear to a garden party is in [partywear.gd](partywear.gd): enormous hats, fascinators, frocks, ball gowns, morning dress, blazers, a mayor's robe and livery, along with what goes round the neck or in the eye, such as a chain of office, a fox fur, medals and a monocle. What they wear to the shops in 1988 is in [mallwear.gd](mallwear.gd). Whole outfits to try are in [outfits.json](../clothing/outfits.json). Nobody wears a new piece until their group, their job or they themselves allow it.

Open **Clothing** from Studio to create and edit individual pieces. Switch the model on the left to try the same pieces on another body. **Back** or Escape returns to the previous editor.

Click the pose name to cycle through Relaxed, Arms out, Show wrists and Catwalk, or choose from the arrow menu. The catwalk uses the shared walk clip and turns at both ends. **Follow slot** zooms in and tracks the selected attachment. Right drag to orbit, middle drag to pan and scroll to zoom. Front, Side, Back and ¾ restore a full-length view.

Under **Jewellery**, choose a slot and click a piece to wear it. Earrings come in pairs. The two necklace heights can be worn together. Each wrist holds a bracelet or a watch. Fitting a watch clears a watch on the other wrist. Rings and anklets have separate left and right slots. **Remove** clears only the current slot.

- Main and accent colours, detail size, polish, colourfulness and condition update the preview. Bands fit the model independently of ornament size.
- Choose **Locked** for a single value or **Range** for a minimum and maximum. Click **Reroll** to try the ranges and colour palettes together. Select **Fixed colour** for the colour picker.
- Each piece has five suitability flags and one feminine to masculine preference. All items are available on every model.
- **Overwrite** saves a local replacement for the same ID. **Save as new variant** keeps the original and creates a separate piece. **Discard** restores the last saved version. Leaving with unsaved changes offers the same choices. Named outfits are separate from this editor.

The [catalogue](../clothing/jewellery.json) holds stable IDs and shared defaults. [jewellery.gd](jewellery.gd) builds original procedural meshes in metres for reuse in Wayward and its forks. Each piece follows a joint in the adult rig. Jewellery is rigid, so loose chains and long hair can intersect. The preview does not run cloth physics or modify the sandbox.

Run `godot --headless --script res://tests/wardrobe.gd` from this directory for the fitting and local save checks.

### Base Layer

In **Clothing → Base Layer**, click the body diagram or a slot button, then choose a family or expand it and select a design. Tops and bottoms mix freely. **Match set** puts on the other half of a stock bikini. A one-piece replaces both separates. Socks stay on underneath trousers.

**Edit Design** opens the current pattern. The model shows just that garment until you save or cancel. Switch models, orbit, or run Catwalk while you work. **Front ⇄ Back** switches the drawing panel and rotates a stationary model to match. On the shirt, the two outer columns are sleeves. The dashed line on long bottoms marks where the legs separate. Use **Follow slot** for a closer look.

- Left-click or drag directly on the model to paint the corresponding area on the pattern. Use right drag to orbit. The panel switches to the side you hit. Catwalk pauses during the stroke and resumes on release. Brush and eraser can cross between panels. Keep lines, lettering and stamps on a single panel. A stroke shares the same undo history in both views.
- Roll the wheel over the pattern to zoom, middle-drag to pan and press **Fit** to reset. Right-click to pick a colour.
- Draw with **Brush** or drag a **Line**. **Recolour** replaces a matching colour across both panels. **Eraser** removes fabric and the brush can add it back.
- Choose **Text**, type a short caption and click or drag to position it. The block font supports A–Z, numbers and basic punctuation. **Import PNG** loads a stamp with transparency preserved. The size slider controls stamp width or height, whichever is longer.
- Undo or redo artwork changes with the buttons or Ctrl+Z and Ctrl+Y while outside a text field. Condition and colourfulness affect the live appearance.

**Save as new variant** stores one local file under `user://wardrobe/clothing/` including both painted panels as a compressed PNG and the item's settings. The source image isn't needed afterwards. Starred items are local. **Overwrite** updates one in place. No outfit or character data is saved.

The [starter designs](../clothing/painted.json), [pattern generator](garment.gd), block lettering and [fabric shader](fabric.gdshader) are original work for use, modification and redistribution in Wayward and its forks. Use artwork you have permission to share when distributing your variants. The shader uses the adult mesh's neutral coordinates and runs on the Wardrobe preview only. Painted garments follow the skin and cannot add loose fabric or change the silhouette.

Run `godot --headless --script res://tests/clothing.gd` to check the catalogue, fittings, painting, import and local save round trips.

### Attached Clothing

Select **Head**, **Body**, **Legs** or **Feet** to see the available 3D garments. Choosing a colourway replaces just that slot. **Remove** reveals whatever you fitted underneath. Try a printed T-shirt under an open jacket, then add a skirt over shorts or boots over socks. The four optional selections are independent of the painted layer and last for the Studio session. Editing a base variant temporarily hides the outer pieces and jewellery.

**Edit Design** lets you paint on the moving garment or its two unrolled sheets. Each section uses a strip. The sleeves and smaller jacket details share the second sheet. Adjust roughness and metallic finish to change how the material reflects light. Local variants live under `user://wardrobe/attached/`.

Use **Main** and **Accent** for palette inks. A linked ink recolours pixels matching its exact RGB across both sheets. Choose a distinct colour for fixed artwork, or uncheck **Linked** for an entire ink. Run `godot --headless --script res://tests/pieces.gd` to check variant persistence and model painting.

The [attached catalogue](../clothing/attached.json) and [mesh generator](outerwear_mesh.gd) contain original work for reuse, modification and redistribution with Wayward and its forks. Hats tuck hair on a local copy of the preview mesh. Jackets, skirts and boots follow the existing rig using skin weights. These pieces use no cloth simulation. Extreme proportions or poses can still cause clipping.

When changing the painted layout, keep [model picking](model_paint.gd) in sync with the pattern coordinates in [fabric.gdshader](fabric.gdshader). Run `godot --headless --script res://tests/layers.gd` for layering, model painting and undo checks.

## Animation library

Choose **Animation** for the current demo and style. The opening graph includes Walk, Run and Start dancing. Click a position’s Preview button to jump to its idle, or choose a highlighted action to transition. **Edit pose** opens the current track. Use **Graph / Test** to return.

Use **+ Action** for a movement that returns to the same idle. Drag its output to a different position or empty space to turn it into a transition. Drag the top port to start a new transition directly. **+ Position** connects a new position to the active one. The editor copies the starting pose, creates a tween and offers a return called Revert. Use **…** to rename actions and the pencil to edit them. Transitions take their endpoints from frame zero of the linked positions.

Basic and prop graphs start as copies of the selected style’s motions. Save keeps these graphs in `animations/<style>/studio/` for Studio testing. They do not replace the game’s standalone motions. **Edit source clip** opens the original basic or prop motion separately. Object graphs save to their original interaction files.

Use **Select Action** to browse **Basic**, **Prop** or **Object**. The searchable library includes thumbnails from the kits. Enter a comma-separated style order such as `drunk, greaser`. Studio looks for the first matching file and falls back to `default`. With this example the jukebox uses the greaser file and the wardrobe uses default. The lookup resolves a whole file. It never merges unrelated graphs.

- **Open** edits the displayed source. **Customise** makes an independent copy in the first style before editing. A new style folder is created when you first write to it.
- **Missing** shows assets without an animation in the chain. **Create** starts an editable file. For a new basic clip, type a lowercase ID in the bottom field.
- The basic and prop editors also read old standalone motion JSON. Save reusable files as `animations/<style>/<basic|prop|object>/<id>.caj`. Use the kit ID for a prop or object.

## Object interaction workshop

Open **Select Action → Object → Sun lounger**. Click Sit down, Lie back and Sleep. Interrupt to return via safe transitions at double speed. Add a beer bottle through Inventory to try drinking while seated. Reset clears the test inventory and restores the first object state. The graph highlights the current position in green, reachable positions in blue, blocked choices in red and a playing transition in amber. Pan and zoom the graph or drag its nodes to inspect a path. Save keeps dragged positions. Paired transitions share a single two-way link.

| Example | Try |
|---|---|
| Sun lounger | Switch between all three variants before testing. Compare backrest angles and seating heights. |
| Jukebox | Compare default and greaser. The latter can slap the cabinet and lean against it. |
| Wardrobe | Select a closed or open, tidy or messy state in Test. Both handles move with the doors. Completed changes persist within the test. |
| Golf kiosk | Switch left and right points. Collect a putter and ball, then return them. |
| Massage couch | Select guest or therapist and assign either character to each. Play both roles on the same clock. |

Choose **Edit pose** or the pencil beside an action to return to the timeline. The four selectors above the stage are variant, interaction point, participant and track. The selected point is marked in green with a facing line and partners in amber. Camera movement is independent of the object.

1. Use **Edit → Roles and points** to set each participant's start transform and occupancy. Duplicate a point to offer another location on the same asset. Use the root joint to move away from the start.
2. **New position** captures all roles' current joint poses. Its looping clip defines the idle. Frame zero supplies the joint keys at both ends of every connected action. Edit those endpoints on the positions. Props, hand targets and moving parts have independent keys.
3. **New transition** connects positions. Choose the same position twice for an activity. Set the duration, menu text, requirements and resulting state in **Transition / timing**. Reverse creates an independent action without copying events or inventory changes.
4. Scrub to a frame. Pose joints and props as usual. **Moving part key** sets the entire object's transform or a named part. **Hand target** blends a palm toward an object-local coordinate. Blue ticks mark part and hand keys. Coral ticks mark timed events.
5. **Variants** enables appearances and adjusts placement. Make a separate copy of a selected pose or action to override it for just one variant. An asterisk beside a track indicates a variant override.
6. **Save** writes the entire graph. Pose and prop undo history is local to the current track. Changing tracks or applying a form starts a new history. Drafts can have missing return paths. **Validate paths** checks them before release.

Test mode simulates inventory, temporary props, object states and playback. Sound, music, other map targets and travel are logged as cues. The game supplies those. See the [CAJ reference](interactions.md) for the data contract and cancellation rules.

## Compare character detail

Choose **Detail** above the joints list. The readout shows the active mesh and triangle count. Pause on a frame or leave the animation playing and switch between High, Medium and Low. **Face** frames the current head position. Use **Front** or **¾** to return to a full-body view.

| Detail | Mara | Leo | Portrait | Automatic distance |
|---|---:|---:|---:|---|
| High | 66,176 | 65,908 | 1024 × 1024 | Under 3 m |
| Medium | 15,936 | 15,780 | 512 × 512 | 3–15 m |
| Low | 3,932 | 3,836 | 256 × 256 | Beyond 15 m |

Automatic measures the camera's distance from the hips. A 5% overlap in either direction prevents repeated switches during a stride. Manual choices stay fixed as you zoom. These controls only affect the preview.

The studio keeps the selected character's three meshes in memory, drawing one at a time on the same skin and skeleton. A game can load a single level from the character JSON. The original GLB names still select Medium. Keep the High glTF and its four matching numbered binary buffers together. Copy the entire characters folder when moving the studio.

## Standalone prop examples

Open **Select Action** and choose Basic or Prop.

| Example | What to inspect |
|---|---|
| [Drink beer](../animations/default/prop/beer_bottle.caj) | The bottle follows the mouth socket. Its rim meets the lips at frame 25. The right hand tracks the bottle as the head tips back. |
| [Golf putt](../animations/default/prop/golf_putter.caj) | Both hands follow separate points on one putter. At frame 36 the club meets the second prop, a ball with its own rolling track. |
| [Lay out towel](../animations/default/prop/towel.caj) | The hands lower the striped beach towel, let go and move away. At frame 58 the cloth is flat. The character steps onto it, sits and reclines. |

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
- Socket names are `hand_R`, `hand_L`, `stage`, `mouth`, `chest`, `back`, `hip_R`, `hip_L`, `head`, `root`, `foot_R`, `foot_L`, `wrist_R`, `wrist_L` and `waist`. [attachments.gd](attachments.gd) defines the offsets from the reference skeleton. Socket offsets scale with the body. Stage coordinates stay in metres.
- An optional `cloth` array poses a piece whose kit variant contains a `cloth` part, such as the bath and beach towels. Keep one identity `stage` row in `keys`. See [cloth tracks](#cloth-tracks).
- The Beach variant of `towel` accepts `"drape": true`. Use stage coordinates with zero pitch and roll. Raise its Y to lift the hem at local Z −0.92 m. Return Y to zero to lay it flat.
- The 24-joint adult rig preserves the original 20 joints and adds `fingers_L`, `tips_L`, `fingers_R`, `tips_R`. Each pair curls four fingers together. Positive Z closes the right hand, negative Z the left. Gripping automatically blends these joints toward a curled pose. The thumb stays fixed.

- An optional kit field `grip` gives the default hold `[x, y, z, rx, ry, rz]` for a prop, used when it is picked up or added in Studio.
- An optional `flex` array bends a kit that contains a `lash` or `bow` part. See [flex tracks](#flex-tracks).

## Flex tracks

Rows start at frame zero, ease linearly and all have the same length.

| Part | Row | Meaning |
|---|---|---|
| lash | `[frame, x1, y1, z1, x2, y2, z2, …]` | 3 to 20 points on the stage in metres, starting where the lash leaves the handle. The first point follows the hand on other body sizes |
| bow | `[frame, draw, arrow]` | `draw` above zero hooks the string to the right palm. `arrow` 1 shows an arrow on the string |

Put the bow on the stage with `reach_L` 1 so it stays aimed. See [whip crack](../animations/default/prop/whip_crack.caj) and the [archery range](../animations/default/object/archery_lane.caj).

## Cloth tracks

Each row is `[frame, mode, x, y, z, rx, ry, rz, open, fold, crease, rumple]`. The cloth follows the hands and body in the current pose, and neighbouring rows blend point by point. It is posed geometry without physics, so scrubbing and looping stay exact.

| Mode | Shape and use of the offsets |
|---|---|
| hands | Hangs between both palms. rx tilts it away from the body, 90 is level. The offset moves the held edge |
| hand_R, hand_L | Bunched over one hand for rubbing |
| arm_L | Draped over the left forearm |
| back | Passes behind the body from palm to palm. y is the height from hips 0 to chest 1 |
| head, neck | Over the head or round the neck |
| wrap | Wound round the body and closed at the front. y as for back |
| heap | Dropped on a surface at x, y, z. `open` scales it. Only for kits whose cloth part has a `heap` |
| stage | Flat on a surface. x, y, z is the middle of its first edge and the angles turn it |

`open` is the share of the full width, `fold` goes to 1 for halved and 2 for quartered lengthways, `crease` to 1 folds the width and `rumple` adds creases. See the [bath towel](../animations/default/prop/dry_off_bath.caj), [beach towel folding](../animations/default/prop/fold_beach_towel.caj) and [ironing board](../animations/default/object/ironing_board.caj).

A prop kit can offer several clips for each variant with `uses`, for example `{"Bath":[["dry_off_bath","Dry off"]]}`. The game lists them as buttons in the bag. The held design replaces the one in the clip.

## Make a motion

1. Choose **New** for the neutral standing pose, or **Open** an existing JSON clip. Set the name, frame count, FPS and loop switch. Playback speed only affects the preview.
2. Right drag to orbit, middle drag to pan and scroll to zoom. A view preset resets the framing. Choose a joint from the list or turn on **Rig** and click a dot. The selected joint turns amber.
3. Scrub to a frame. Change a rotation or, on the root or hips, an offset. Editing sets a key on that joint. **Set joint key** also captures an interpolated pose without changing it. For a held pose, put the same values at each end of the hold.
4. Diamonds show keys for the selected joint. The previous and next key buttons wrap through that track. **Delete joint key** lets the neighbours interpolate through the frame. **Key neutral pose for joint** explicitly records zero rotation and offset. To shorten a clip, first remove any keys outside the new range.
5. Use Space to play or pause, arrows to step and Ctrl+Z or Ctrl+Y to undo or redo when the viewport has focus. **Save as** writes a JSON file. Use a different filename to keep the original walk. The GLBs are unchanged.

## Writing clips by hand or with an AI

Start from [walk.json](../animations/default/basic/walk.caj) or this complete nod. Save plain JSON in the animations folder. Only give the assistant the clip and this contract for simple edits. It can change one track at a time.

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

The character files hold the mesh, materials, skeleton and skin. The JSON sidecar records the rig ID, model, reference scale, height and triangle count. Mara is about 1.69 m tall and Leo about 1.82 m. Both use the same 24 joint names and hierarchy. The sampler in [motion.gd](motion.gd) handles differences in the underlying bone axes. The file describes a single skeleton. All prop tracks share the character clock. Clothing, fixed scenery interactions and navigation remain separate.

Run these from the repository root. The validator accepts multiple paths after the double dash, relative to the Godot project or absolute.

```sh
godot --headless --path assets_3d/character_editor --import
godot --headless --path assets_3d/character_editor --script check_clip.gd -- ../animations/default/basic/walk.caj
godot --headless --path assets_3d/character_editor --script tests/studio.gd
godot --headless --path assets_3d/character_editor --script tests/props.gd
godot --headless --path assets_3d/character_editor --script tests/detail.gd
godot --headless --path assets_3d/character_editor --script tests/interactions.gd
godot --headless --path assets_3d/character_editor --script tests/authoring.gd
(cd assets_3d/character_editor && godot --headless --script check_clip.gd -- ../animations/*/*/*.caj)
```

To rebuild all six models, use a dedicated Blender 4.3.2 background process with Node.js 18+ on PATH. The [Blender generator](../source/generators/people.py) clears its scene and creates temporary rigged control meshes. The [detail generator](../source/generators/people_lod.mjs) subdivides and shapes each body, sculpts the face, hair and extremities and paints the portrait. It samples these surfaces at lower densities, collapses short edges and filters the portrait in linear light. It uses only built-in Node modules. The exported models need neither tool for playback.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets_3d/source/generators/people.py
```

[Whose work this is](../CONTRIBUTING.md#whose-work-this-is).

## People

Choose **People** from the home screen. Roll an adult, or choose a frame and adjust the sliders. The height scale is limited to 96–104% of each original height to keep existing contacts close. The height readout is in metres. Use Walk to check the silhouette, and Face to inspect facial proportions. **Body** includes independent chest, butt and hand size controls. **Foot length** extends or retracts the forefoot by up to 3.5 cm at template scale while keeping the heel, sole height and width fixed. Existing recipes keep the same `feet` value. Build, waist and hips leave the wrists and lower arms in place. Build and muscle extend to 1.65. The butt slider shapes the left and right sides separately and updates shading across the hips and upper thighs.

**Hair** has a clickable preview list. For a unique person, click the current hairstyle to cycle or use the arrow to pick directly. Both frames support Original, Shaved, Crop, Side sweep, Bob, High ponytail, Curls, Long ponytail, Pigtails, Spiky, Salon bun, Salon waves and French twist. Original keeps the frame's authored hair. All styles follow the head at every detail level. Longer styles have no independent collision or hair physics.

**Skin** includes ten swatches, a custom colour picker, shading intensity, freckles, moles and a button to shuffle the pattern without changing the build. Adjust body hair density separately for arms, legs, belly, chest and pubic area. Zero hides the hair in that region. A shared mipmapped texture of tapered strands follows the neutral body through animation. Increasing the density introduces finer layers and short curls on the torso. Under **Skin → Body hair colour**, pick Match head or a separate natural shade. Groups can weight each colour independently for each frame. Zeroing all weights matches the head. The skin shader draws body hair over freckles, moles, ink and PNG tattoos. Older characters default to Original, unchanged proportions and zero body hair.

**Looks**, further down the Skin page of a unique person, has age, make-up, stubble and eye colour. Left alone they follow the rest of the person: grey hair looks older, brows match the hair, and blue eyes mostly turn up with fair skin. **Let these follow the person** goes back to that. Groups do not have them, because the hotel gives everybody it rolls a face to match their age. The recipe fields are `age`, `makeup` and `beard` from 0 to 1, and `eyes` as a colour. All are optional.

**Tattoos** pauses the walk and uses a neutral pose. Right drag to orbit, middle drag to pan and scroll to zoom. Choose one of six tintable stamps or a colour PNG, then adjust width, angle and opacity. Ink colour applies to the tintable stamps. Hover on skin to preview, then left click. To change a placed design select it in the lower list, click Move / edit, adjust the controls and click its new location. Cancel preserves the original. More than eight placements use a separate data texture. Large numbers of visible tattoos increase shading cost. Smaller designs work best on wrists, ankles and strongly curved areas.

**Import PNG** accepts transparent images with visible artwork up to 32 MB, 24 megapixels and 8192 pixels per side. The editor keeps their colours, transparency and aspect ratio. The two supplied colour designs, Hibiscus and Sunset Wave, were generated for Wayward and imported with the same PNG reader.

- **Use once** selects the picture for a single placement. You can still move, resize or remove it later.
- **Add to collection** also saves a reduced copy under Character Studio's Godot user data folder (`user://tattoos`). It appears in the chooser on future launches. Your personal collection stays outside the repository.

Use **Open** to choose a Unique person or Group. **New** creates a fresh design. **Save** updates the open file and **Save copy** creates another. Unique people are saved in the chosen [project](../guides/projects.md), or in `characters/collection` without one. Their story, relationships, dialogue and states are in the same file. [Characters](../guides/characters.md). Group templates live in `characters/groups`. The Open dialog also allows confirmed deletion of a unique character.

Groups use ranges for appearance. Drag either end of a highlighted bar to set the limits, or double-click a number and press Enter. Toggle the padlock to fix a value. Click the coloured button beside Test roll to cycle through **Both**, **Female** and **Male**. Pink and blue show the individual intervals, with teal where they overlap. **Both** displays the outer limits. Editing a control in Both applies that control to both frames. Test roll in Both follows Shuffle model. Older templates start with their existing settings on both frames.

On **Hair**, click a palette or hairstyle to preview it. Each list uses relative weights from 0 to 100. Two options at 100 and 50 are chosen about two thirds and one third of the time. Zero excludes an option. All zero in a list keeps the fixed preview. Clicking a solid colour swatch clears the palette weights for the selected frames. Hair and Wardrobe probability bars show the shared amount in green and the excess in pink (female) or blue (male). Only the active value has a handle. When values differ, Both shows both numbers and starts the handle at their average. Moving it sets both values together. Wardrobe membership stays shared while slot chances, category weights and individual item weights can differ.

On **Personality**, edit eight traits and two location preferences. Groups share these ranges across frames. The right column shows the latest roll. They affect how people behave in the game.

On **Tattoos**, select a green area preset or paint and erase on the model. Green marks eligible tattoo centres. Toggle the overlay to inspect the artwork. Select Mono, Full colour or both. The first percentage rolls whether to start. Each successful **Chance of another** roll adds a placement until the maximum or available space runs out. Enter a maximum above 100 manually if needed. Small regions may fit fewer tattoos. **Test roll** redraws the person from the rules while keeping the current view. Skin hides tattoos. Wardrobe also rolls clothing.

In **Wardrobe**, select an area around the figure. Green boxes control the base layer, gold boxes control jewellery and purple boxes control 3D clothing. A number counts the available pieces. Checking a category allows future additions too. Individual checks override the category. Switching a category applies to all its items and clears those exceptions. Filters only affect the list. **Try outfit** samples the allowed items. Checking a single item previews it immediately. The % button shows or hides three levels of controls.

- Slot chance is absolute. Attached body defaults to 35%, head 30%, legs 50%, boots 75%, socks 70% and one-piece 35%. Other slots default to 100%. A chosen one-piece replaces separates.
- Category and item weights are relative and default to 100. Two categories weighted 100 and 50 split the slot roughly two to one, regardless of the number of designs in each. Zero removes a choice from random rolls without taking it out of the wardrobe.
- Use the home-screen demo to try saved profiles. The game follows the same rules.

Older people without wardrobe data use the previous home screen recipes until saved with their own choices.

Run `godot --headless -s tests/people.gd` to check template generation, item exceptions, fitting and saving.

In the sandbox **F2 → Spawn & inspect** adds saved people and groups. **Reload library** there picks up new files while the game is running and leaves people already there alone.

### How appearance works

The surface comes from [skin.py](../source/generators/skin.py), which draws eight pictures into `characters/skin`: pores, age lines, and the bumps, blood colour, brows and lips of each body. Run it again after a change. It takes a couple of minutes. [skin.gdshader](skin.gdshader) mixes them with each person's own colours and lets light spread a little under the skin. Eyes are worked out in the shader, so everybody blinks and glances about at their own pace. Set the instance parameter `shut` to 1 to close somebody's eyes, or to -1 to hold them open.

The two stylised adult templates retain their skeletons, three mesh levels and original portraits. Body volumes deform in neutral coordinates. Scale changes are applied to the skin bind transforms and the skeleton as well as vertex positions. The renderer uses neutral coordinates for procedural skin shading and markings, so arms can take different tattoos without mirrored UVs. Hit testing maps deformed triangles back to their template via barycentric coordinates. Tattoo transforms and ink settings are stored in the recipe. Each PNG placement embeds reduced PNG data (up to 252 pixels on the long side) in the character JSON, so the sandbox and other machines need no access to the original file. Share only designs you have permission to distribute. The six monochrome designs still use shared stamp IDs. Matching recipes share meshes during play. Wardrobe fittings and transient skin effects are separate from the saved base character.

Working out somebody's shape is the slowest part of making them. `Appearance.prepare(designs)` gets a start on several at once, on whatever processor cores are free, and `apply()` picks each one up when it is wanted. Nothing looks any different without it.

From the repository root run

```sh
godot --headless --path assets_3d/character_editor --script res://tests/designer.gd
godot --headless --path sandbox --fixed-fps 60 -- --check --collection
```

## Suitability and saved recipes

Choose swimming, sleeping, rain, relaxing or formal directly below the selected piece. Save the piece to keep its choices. These settings belong to each item. The wardrobe no longer edits named recipes. The title screen can still use existing combinations in the shared catalogue and local `wardrobe/outfits.json`. Run `godot --headless --script res://tests/outfits.gd` to check recipe loading.

## Behaviour

Open **Behaviour** beside Animation. Pick a chain on the left. Select a node to edit its title and properties, drag its header to move it and drag an output onto another node's left port. The green output continues on success or yes. Coral handles failure or no. Leaving coral disconnected propagates failure to the calling chain. Finish returns successfully. New starts with a Finish node. Add a step, make it the start and wire it to Finish. Save copy creates a new ID. Library files are plain JSON under ../behaviours/<need>/*.beh. Renaming a saved chain keeps its ID and location stable for callers.

- **Use** approaches and interacts. Choose objects and optionally append comma-separated action IDs from their default animation graphs. The actions must form a valid sequence starting at the entry pose. Blank lets the normal interaction logic choose. A weight of zero excludes a model. Weights bias distance scores alongside weather and area preferences. **Find** remembers a target without reserving it. **Move** walks near a remembered object. A blank memory name uses the most recent target. In Find or Use, enter a model ID, map object ID, $booth for an earlier memory called booth, #tag or /category prefix. Sequence mode sorts matching objects by variant, using the visit number to advance. Use one course per selection.
- **Service** uses game-defined providers and existing queue logic. Choose hunger to collect food, eat for a seat with standing fallback, thirst for drinks or toilet for facilities. Optional model filters narrow the initial choice. Queues can redirect to another suitable provider. **Activity** randomly chooses a starting move for an in-place activity. **Swim** requests a pool route. **Duty** checks the current role's service stations.
- **Chance** adds the rain level times its modifier and the difference between a trait and 50 times its bias to the base percentage. Min and max count passes at that decision per run. **Check** tests rain, a need, a carried prop or a trait threshold. **Wait** takes seconds. **Change** accepts instructions such as `flag hunger`, `clear thirst`, `give golf_ball`, `take golf_ball`, `drop golf_ball` or `dress` to restore pre-swim clothes. The game schedules hunger, thirst and toilet. **Call** runs another chain by file ID with shared memories. Runs have a 256-step budget and eight nested calls.
- **Step**, **Run** and **×1,000** simulate decisions with the Studio demo character and selected weather. The simulation assumes external steps succeed unless unavailable targets are enabled. It does not simulate a map, travel, animation or queues. Runs report completion and visits per step. Test in the sandbox for actual interactions.
- A chain with the need `pastime` has a few steps of its own: Act, Stroll, Spot, Share, Place and scenes. [What they do](../guides/pastimes.md#chains-for-pastimes). Click an empty part of the graph to set what it counts as and whether company joins in.
- **Offer** sends somebody round with a silver tray. `Champagne thirst 6` is what is on it, which need it sees to and how many people before going back. It finds whoever is standing about with nothing in their hands, in the team's zone if there is one, and does not trouble the same person again for a while. [rounds.gd](../runtime/rounds.gd) runs it.
- In the sandbox, in **F2 → Spawn & inspect**, choose **Reload library** after saving. Pick a free role NPC, select a chain and click Run. Inspect history for decisions. Stop after step lets the current interaction finish. Try chains automatically is off by default. It samples eligible chains for needs, occasional entertainment and bartender shifts with a cooldown, retaining ordinary planning as fallback. Map changes clear active chains.

Checks are `godot --headless -s tests/chains.gd` in this folder and `godot --headless --path sandbox -- --check --chains` from the repository root.
