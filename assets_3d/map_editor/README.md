# Wayward Map Editor

Import **assets_3d/map_editor/project.godot** in standard Godot 4 and press **F5**. From the repository root you can also run `godot --path assets_3d/map_editor`. Use Godot 4.8. Keep the editor beside the **library** directory. It reads the shared catalogue.

## World edges

Leave **World → Outdoor boundaries** off for enclosed maps such as the basement. Old maps open with no change. Enabling it fits a six-metre margin around existing content, or starts a blank map at 40 × 30 metres. **Fit** frames the play area.

A side with **Beach** or **Ocean** scenery can have a **Jetty**. Switch it on and slide it along the shore. Boats for [day trips](../guides/trips.md) tie up at the end. A fenced side gets a gap for it. A road gate with **Continue beyond edge** switched on lets traffic come and go along that road into the distance.

1. Drag a perimeter line or corner in top-down or angled edit mode. The box snaps to whole metres. You can also enter west/east X and north/south Z coordinates. Each side must span at least 4 m. The sandbox navigation limit is 150,000 m².
2. Choose the base texture for unpainted areas. Painted floors, pools and slopes remain intact. The editor refuses a resize through existing content. Drawing beyond the boundary expands it automatically. If that exceeds the navigation limit the editor preserves your work and disables boundaries.
3. Select **N**, **E**, **S** or **W**, or click a line. Choose a preset, adjust the scenery and fence independently, then set density and seed. **Copy edge to all sides** leaves gate positions alone. **Save to world library** creates a new shared preset with a unique name. Each map keeps a copy of its choices.
4. Choose **New entrance** and select **Foot** (1 m), **Small road** (3 m) or **Double road** (7 m). Press **+ Place gate** and click the centre tile on an edge. Existing 2 m arches stay in place until you change their type.
5. Select the gate in the edge list. Pick **Open**, **Gate** or **Barrier**, choose **Continue beyond edge**, then press **Save gate**. Offsets are measured from the west on horizontal edges and north on vertical edges. New centres snap to half metres to align with floor tiles. The entire opening must fit between corners and other entrances.
6. Paint the inside with the matching straight brick, gravel or flagstone path, or plain asphalt or weathered road tiles. For a marked road put a centre dash or white line tile down the middle. Rotate the tiles for east/west travel. The matching strip extends 300 m beyond the fence as scenery. Gates and barriers are static. The perimeter remains impassable.
7. Try **3D view → Walk**. The scenery is decorative. NPC routes cover unpainted ground within the box. Disabling the box hides the scenery and keeps the settings in the map.

**Wild visitors** at the bottom sets how often each [animal](../guides/animals.md) calls in and which edges it comes over.

Run `godot --headless --path assets_3d/map_editor -s tests/world.gd` and `godot --headless --path sandbox -- --check --world` from the repository root.

## Drawing and painting

| Tab | How to use it |
|---|---|
| Region | Click corners, then press Enter or click the first corner. Name the region in Properties. New regions take a contrasting colour from a palette, accounting for the distance to existing regions. Click **Region colour** to choose your own. |
| Overlays | Choose an everyday area, a job, a [pastime](../guides/pastimes.md) or a layer of your own. Paint a strength or choose None to erase. |
| Floor | Select a tile. Click or hold and drag to paint. Choose a 1, 3 or 5 metre square brush, drag a **Line**, or use **Fill** on a connected material. Empty ground can be filled inside a region, closed walls or a border of painted tiles. Fill stops at wall edges and at 65,536 cells per operation. Select **Eraser** to clear tiles with the same tools. Each stroke is one undo step. |
| Wall | **Build** lays an unfinished run between two clicks. Choose Full (2.65 m), Half (1.2 m) or Low (0.6 m). Draw to an endpoint or into the middle of a run to join it. Crossing runs also connect. |
| Ceilings | Choose **Fill enclosed room** and click inside an enclosed wall loop. Use **Brush** or **Rectangle** for open spaces and **Erase** for gaps. |
| Tower | The floors above. Click round the part of the building that goes up, along its outside walls, then press Enter or click the first corner. Say how many floors and choose the walls and windows in Properties. |
| Object | Click to place a blank footprint. Drag any of its four selected corners to resize, or enter width, depth and height in Properties. The name and notes describe the requested asset. **Replace with model** resolves the selected request at its current position using the model’s real dimensions. |
| Object library | Choose a model to carry a transparent preview. Click to place copies. Hold the left button and drag to aim the front in 10° steps, then release to place. The same gesture works during **M** moves. Right-click or Esc ends placement and keeps the browser open. Select a placed item to enter a rotation angle or rotate by 90° or set its base elevation. Use the complete media desk for a furnished setup, or put separate electronics on the bare desk with an elevation of **0.747 m**. |
| People | Add a Studio character or generate a group member, assign a job and paint their team zone. |
| Portal | Add a named destination marker with a destination map and point. |
| Select | Click to select and drag any feature. Drag from bare floor to box several at once. A region or pool moves once it is selected, so a first drag inside a room draws a box. Drag a corner or wall endpoint to reshape. Double-click a selected polygon edge to insert a corner, or Shift-click a corner to remove it. Floor tiles are edited on the Floor tab. |

**Floor** and **Wall → Finishes** each have a list/grid switch. Click a category heading to fold or expand its choices. All groups start open. Hover over a grid icon for its name. Wall previews show the full wall height.

On **Floor**, press **R** or click the angle button to turn the brush clockwise by 90°. The icon previews the direction for Brush, Line and Fill. Choose **Rotate** from the brush menu to turn an existing tile with each click. Fill follows connected tiles of the same material regardless of direction and applies the brush angle throughout. Maps without rotation data open at 0°.

Enable **Floor → Trim to walls** to paint part of a tile. Start the brush or line on the side you want to paint. Walls between the start point and the stroke block paint at the wall centreline, including across door thresholds. Start a fresh stroke when turning a corner. Fill follows connected patches of the same material. Erase or rotate just one side by clicking inside it.

For an existing stepped edge, select the indoor flooring and drag a 3 × 3 brush along the inside of the wall. The outside keeps its current finish. If indoor tiles also project outside, repeat from outside with the outdoor material. Cuts are saved with the floor and stay in place if you move a wall. Repaint after moving walls. With trimming off (the default), whole-tile painting replaces any cuts.

Click a placed item while idle to open **Select**. Press **M** to ghost the original and preview a move. Click to commit or right-click to cancel the move. Right-click again to deselect and return to the previous tab. Right-drag still orbits in 3D. Numeric X/Z fields position points exactly. Esc or right-click cancels a drawing gesture. Delete removes the selected feature. Ctrl+Z and Ctrl+Shift+Z undo and redo up to 100 edits.

Scroll to zoom, middle-drag to pan, and use **Fit** to frame the map. Hold Alt to draw free of snapping. Numeric snap aligns the placement or drag anchor to world-grid coordinates. Use Off or hold Alt for free placement, including narrow shelves. Floor paint always uses metre cells.

## Ceilings, sky and weather

Choose **Ceilings** in top down or 3D edit. Pick plaster, acoustic tiles or timber. Height is measured from map zero and defaults to 2.65 m. A ceiling left at that height rests on the tallest wall holding it up where they are all lower, as over a food stall with 2.2 m screens. **Show coverage** colours each finish in the plan. **Trim at walls** clips the brush and rectangle on the side where the stroke starts. Room fill follows diagonal walls, crosses floor finishes and treats doors and windows as part of the wall. Repaint after moving walls. For a patio roof or a room with an open side, use a rectangle with trimming off.

Use **3D view → Walk** to see the ceiling. Other views hide it while keeping covered space evenly lit. Choose **Time of day** to scrub through the sky in 3D edit or preview. **Daylight** fixes the sky at noon and **Studio** gives everything neutral light. The map stores this preview mode. The slider is local to the editor session.

A **Tower** stands on the ceilings under it and is only seen where they are: in **Walk**, in first person in the game, and by the monkey. Everywhere else you get its outline while the tab is open or it is selected. It is a few flat walls with the windows painted on, so its size makes no difference to how fast anything runs. In **Time of day** lights come on in the evening and go off towards midnight. Nobody can climb it or go inside. To add a look, add a row to `LOOKS` in `tower.gd`.

**Roofs, bridges and upper floors** that stand over somewhere people walk, such as those for a [mall](../guides/mall.md), are put away in the plan and in 3D edit so you can get at what is underneath. They come back on the **Ceilings** and **Tower** tabs, when one is selected, and in **Walk**.

The weather menu beside the lighting controls previews **Clear**, **Light rain**, **Steady rain**, **Heavy rain**, **Storm** or **Heavy storm**. Heavy rain and both storms have moving cloud cover. In a storm, untick **Flashes** to disable lightning while keeping the rain and clouds. Use **Rendered models** to check the result. In Walk, look through a window at the rain. In Orbit, painted ceilings still keep the rooms dry. Uncovered pools and natural water show rain rings. The weather choice stays in the editor session and does not edit the map.

Older maps keep their existing preview mode and open without painted ceilings. Add coverage to the rooms you want to keep bright at night. Anything with a roof of its own, such as the tiki bar, the sitting shed and the glass roof of a mall, already keeps the rain off.

## Inspect, save and export

**3D view** opens an orthographic preview. Right-drag to orbit, use the wheel to zoom and WASD to pan. Toggle **Regions** to show or hide translucent non-colliding boundary walls. **Walk** enables mouse look and WASD movement with wall collisions. Look at a nearby doorway and press **Space** to open or close it. Walk-through changes last for that preview session. Esc returns to the plan.

Ctrl+S saves, Ctrl+Shift+S opens Save as, Ctrl+O opens a map and Ctrl+N creates one. The editor opens version 3 maps. Save each map to its own file.

**Export brief** creates a self-contained HTML plan, dimensions, material coverage, placement notes, counts of outstanding assets by object name, and the JSON map. Replaced objects and library placements appear in the plan as finished models.

**Brochure** shows the map as a holiday leaflet, for the whole hotel or one floor. **Designer notes** lists what to put right and what is missing. **Save brochure** writes the page beside the map without changing it. [More about brochures](../guides/guests.md#the-brochure).

### Selecting, moving and copying several things

* **Box** · In **Select**, drag from bare floor. Objects, people and portals are picked by their middle. Walls, regions and pools have to be completely inside. Hold **Shift** (or Ctrl) to start a box on top of something, to add a box to what is already selected, or to click single things in and out.
* **What can be selected** · Untick a kind in the Select panel and clicks, drags and boxes ignore it. Untick **Walls** to rearrange a room without pulling its walls about. The ticks last until the editor closes and are not saved in the map.
* **Move** · Drag any one of the selected things and the rest follow. **M** picks the group up instead, for a click to place. Snapping applies to the distance moved, so spacing is kept. A joined wall that is not selected stretches to follow.
* **Copy and paste** · **Ctrl+C**, then **Ctrl+V**, or the Copy and Paste buttons. A blue outline follows the pointer. Left-click places it once, right-click or Esc cancels. The copy is left selected. It turns red, and stays on the pointer, if it does not fit.
* Doors and fittings travel with their walls. Things on tables stay on them. A copied region or person takes the next free number. A copied wall that lands exactly on one already there is shared, so its own doors are left out. Floor tiles and ceilings are not copied. The copy can be pasted into another map opened in the same session.
* **Delete** removes the whole group. Each move, paste or delete is one Undo step.

### How the edit view redraws

`edit_view.gd` keeps the drawn parts of each feature with a key made from everything they depend on, and only replaces parts whose key changed. A wall's key includes the walls it touches. Tiles, terrain, pools, ceilings and shelters share one key for the ground. A new field that changes how a feature looks needs nothing extra. A feature that depends on *another* feature has to add it in `feature_keys`. `tests/selection.gd` compares the result with a full redraw. The picture is still while nothing changes, so water only moves in **3D view**.

### Editing views and placement

Choose **Regions**, **Regions, floors & walls** or **Everything** above the canvas. Choose **Outlines**, **Surfaces & outlines** or **Rendered models** independently. **3D edit** keeps the placement palettes and inspector available. Right-drag to orbit, middle-drag to pan and scroll to zoom. The editor starts with **Rendered models** selected. **Object labels** starts off. Use the switch immediately left of **3D view** to show the smaller annotations. Region names use a larger warm-coloured label, and wall runs have no map labels.

### Wall finishes and fittings

Choose a door, window or wall item, then click a wall to lock the preview to that face. Move left or right along the wall and up or down to change the base height. Doors keep their threshold height. Red means the fitting cannot go there. Click again to confirm, or right-click to cancel. Each confirmed placement is one undo step.

- **Finishes** paints the clicked face, both faces, or a named face. Face A is on the +Z side of a run drawn along +X. Brush metre blocks measured from the first endpoint, or choose **Paint whole wall** to replace the finish and clear its overrides. Tick **Trim to walls** to stop the paint at the centre of any wall that joins the face you are painting, so none of it shows in the next room. With **Paint whole wall** it covers just the stretch inside this room. Cuts stay where they were painted if you move the joining wall later.
- **Doors** and **Windows** cut a rectangular opening. The remaining wall, including the area above the opening and below a window, keeps its finish. In the wall properties you can reposition or remove each fitting, change a window sill, open a door or swap its hinge side.
- **Windows that open** are the timber casement, high ribbon window, sash window, garden casement, lounge window and both wide windows. **Open window** in the wall properties sets how it starts, and **Open inwards** turns it round. In the game it opens away from the room by itself unless you have pressed that. People open some of them on a fine day and shut them when it rains. The entrance panes, the panoramic window and the ones with curtains are fixed.
- **Windows with curtains** are at the end of the **Windows** list. **Tall window with curtains** comes in 1, 2, 3 and 4 m widths with full-length curtains. **Window with curtains** is an ordinary height at 1, 1.5 and 2 m. Pick **Opulent blue**, **Hotel oatmeal** or **Hotel rust** above the list, and whether they start **Open**. The curtains hang on the side of the wall you click. In Properties you can change the fabric, open or close them, or hang them on the other side. Tall windows keep their height while you place them. If you change **Base**, the curtains still reach the floor. In 3D view, look at them and press Space.
- **Wall items** includes an empty bookshelf and a framed seaside poster. In 3D edit, click where the centre of the item should sit on the visible wall face. Top-down placement uses its default mounting height. **Base** in the inspector measures from floor to the bottom of the fitting.
- In **Select**, click a fitting to highlight it and reveal its properties. Click its name or position field to highlight it from the inspector. Enter **Along** and **Base** in metres and press Return, or choose **Move position** and move the mouse horizontally and vertically. Left-click to confirm, right-click or Escape to cancel. The × beside the name removes that fitting.
- Hinged doors have a **Reverse swing** control independent of the hinge side. Sliding elevator doors keep their sideways travel. Map positions use millimetre precision, including when opening older version 3 maps.

- Select a wall to move the run or drag an endpoint. Branch endpoints follow the host. A fitting stays at its distance from the first endpoint. Placement and edits check fit, intersections and overlaps. Undo reverses a finished stroke or placement.
- Fence sections are reusable fixed-size pieces in **Object library**.


Choose **Wall / object edges** in Snap to attract the placement point to nearby footprint edges. On placement or drag release, objects use the surface under their centre when it belongs to a supporting object of sufficient footprint area. Models use their actual mesh, so bedding, a desktop and shelves can have different heights. Hold Alt to bypass snapping for small objects. Elevation remains editable in Properties.

Maps use format version 3. A new optional property must do nothing when it is missing. Keep published model IDs, and convert old maps if the format ever has to change.

### Browsing by need

Press **By type** in the object library to group everything by what guests want instead. Things to do come first, then what helps, then what sets the scene. An object can appear under several activities. Point at a heading to see what it still needs. [How the labels work](../guides/guests.md#what-part-an-object-plays).

### Browsing and placing bedroom assets

In **Object library**, select the parent row for its default design or expand the arrow to choose a variant. Search across names, variant names, categories and tags. For example, enter `glass cabinet #indoor -outdoor`. **Recent** recalls combinations used in the current session. The preview and **Placing** controls show what the next click will place. Cycle starting state with the button or **]**. The wardrobe has separate door and contents controls. Under **Properties**, change the state of a placed object independently. Find carpets under Floor, wallpaper under Finishes, and hooks and posters under Wall items.

Each new object has a stable model ID. Version 3 placements may also store a variant and state. Game code using the catalogue can call `Cat.set_state(placement, "Full")`, then refresh the rendered object. This updates the measured bounds, retaining variant, position and rotation. The exported brief includes the chosen appearance.

Bedroom kits are original metre-scale primitive recipes in the shared library. Regenerate the geometry descriptions and thumbnail PNGs with `python3 assets_3d/source/generators/bedroom.py` (requires Pillow). The editor batches recipe geometry by material and caches meshes on demand. The original `.glb` modules load through the same catalogue.

The category menu includes descendants. The adjacent button starts in small list view. Click to cycle through small, medium and large grids, then back to small grid. Right-click for the list. Grids show all matching variants directly. Only the list has collapsible groups. Wall-mounted items appear in All placements and the Wall Items shortcut. Choosing one arms wall placement.

### Boiler room

Search `#boiler-room` in Object library for the plant equipment, pipe modules, panels and signs. Wall-mounted pieces also appear in the Wall Items palette. Use Floors → Plant-room aggregate screed and Wall → Finishes → Service blockwork or Plant-room painted dado for the room itself.

Horizontal pipe runs, tees and valves share a centreline 0.08 m above the fitting base and 0.105 m out from the wall. Set their **Base** values equal and abut their ends using **Along**. For example, a 1 m straight at 2 m meets a 0.5 m straight at 2.75 m. Pipe risers are 1 m tall. The elbow and return elbow turn up on opposite ends.

### Hotel interiors

Search `#hotel` for the furniture, dining props and stairs. Expand either restaurant table to choose **Unset** or **Set**. Place chairs separately. The four-seat table has seat centres 0.36 m either side of its centre along the long edge.

**Hotel stairs with landing** occupies 1.8 × 6 m and rises 2.72 m. At zero rotation enter from +Z. The 1.2 m landing sits at the object's X/Z centre, 1.36 m above its base. Use that centre for a Portal with a matching destination on the other map. Walk mode previews the climb. The game controls map loading and arrival.

### Dining room and kitchen

Search `#buffet` for serving equipment, `#dining` for dining props and plants, or `#kitchen` for kitchen equipment. Expand **Bain-marie** for the stainless stand or carvery cabinet. Use **Starting state** or **]** to cycle through food displays before placement. The inspector changes the state of an existing unit. Both bain-maries support Empty, Breakfast, Dinner and Dirty. The wooden buffet table supports Empty, Breakfast, Drinks, Dinner and Cakes.

Square planter bases measure 0.5 × 0.5 m and rectangular bases measure 1 × 0.5 m. The outlines include overhanging leaves. Find the freezer under **Wall → Doors** and sage grip tiles under **Floor**.

### Reception

Search `#reception` for fixtures and luggage. The wall key rack comes in 18-key and 60-key sizes. Choose a size or lettering style before placement. The key rack, cork board and leaflet displays have selectable starting states. Change a mounted item's state by clicking it in Select mode and using its dropdown in the wall inspector. The freestanding leaflet display uses the object inspector. The trolley has an open centre for placing bags on its carpeted platform.

### Gardens and tennis courts

* **Wall → Build** includes short, medium and tall hedges and low, standard and court chain-link fences. Choose a finish above the list before drawing. Select a placed run to change its finish in Properties. Each finish covers both sides.
* Use **Wall → Doors → Chain-link gate** on a fence at least 2.1 m high. Leave 1.32 m clear between junctions. The gate inherits the fence finish. Use the door controls for hinge and swing, and Space in Walk mode.
* For a whole court, select **Floor → Brush → Tennis · Grass · Plain** or **Tennis · Clay · Plain**. Enable **Full court**, press **R** to turn the outline and click at the net centre. This replaces the full 11 × 24 m rectangle in one undoable stroke, ignoring wall trimming. Paint additional plain tiles beyond the markings to allow room to run and space for the posts. Individual straight, corner and T markings are also available.
* Search **#tennis** in Object library. Place the net at the centre coordinates shown after painting, using 0.5 m snap. It spans X by default. Rotate it 90° for a sideways court. The score display is decorative. The ball basket has full and empty states.

### Public washrooms

Choose **Wall → Build → Cubicle divider** for a 40 mm laminate panel with 140 mm floor clearance. Use **Wall → Doors → Cubicle door** for a 900 mm opening. For adjoining metre-wide stalls, use 0.5 m snap and click the centre of each bay. Hinge and swing controls work as for other doors. The panel accepts wall finishes and mounted fittings. Search **#washroom** in the object library for the fixtures and freestanding warning sign, or **#laundry** for the washing machine.

### Bar corners and picture frames

Select **Wall / object edges** snapping. Place a **Bar counter**, then click just beyond either end with **Bar counter · curved corner**. Place the next straight section about 1.4 m behind the corner. The pieces align and rotate on placement or drag release. You can also place both straight runs first, then fill the gap. Hold Alt to bypass snapping.

**Pool table** is 2.74 m long. Existing tables retain their original dimensions as **Pool table, small**.

Search for **Picture frame** under **Object library**. Choose a frame and print, then click a wall. Select the fitting to change its style, switch prints or choose **Import photo…**. JPEG, PNG and WebP files are fitted inside a 768 × 512 pixel mount without cropping. The map embeds a compressed JPEG for each distinct picture in use. Replacing the last copy with a built-in print removes it from the next save. The original files, paths and picture data are excluded from the design brief. Sharing a map shares its embedded pictures.

### Patio, gardens and mini-golf

- Choose **Wooden bar table → Rectangle for six** for three chairs down each long side. The **Picnic table with benches** has two finishes and three parasol states, **None**, **Up** and **Down**.
- Choose the floor tiles marked **Patio** to paint staggered brick, sandstone or turquoise-inlay paving. In **Wall → Build**, choose **Picket fence · low** and select ivory or cedar. The 80 cm fence follows the drawn line, including diagonal runs.
- **Resort tree** has 33 choices and **Flowering bush** has 23. People walk underneath any tree whose leaves start above head height. Bushy trees and conifers still take up all their space. **Wild flowers** adds five unpotted clusters. **Courtyard water fountain** has a 2 m diameter and static Running and Off states. **Wooden office shelves** in furniture/storage can be Cluttered or Empty. Place **Roses · 1 m square** directly on soil. Turn on 1 m grid snapping for repeated beds.
- Search **#golf** for the hire booth, sign, five hole layouts, putter and balls. Each lane is 6 m long and 1.9 m wide, with a 3.08 m overall width for the dogleg. Leave access around the edges. The striped flag identifies the far end. These models are scenic pieces. Gameplay, scoring and ball movement belong to the game.

### Outdoor bar and beach food

- **Wall → Build → Timber screen** comes at bar height (1.1 m, with a ledge for a drink), shoulder and tall, in four finishes. Screens take no doors, so leave a gap to walk through. For a wooden wall with doors, windows and signs, build an ordinary wall and paint it with a **Timber · … planks** finish.
- **Bar counter** and **Bar corner** have a **Rustic timber** version, with or without beer pumps. **Wooden bar table** has teak versions for two, four (with or without a parasol) and six.
- **Beach kitchen counter** cooks pizza, fries, veggie burgers, and corn with halloumi. Customers stand under the front of the awning and the cook stands behind.
- **Hammock between two trees** is one object, trees included. **Outdoor bin** fills up and is emptied by the cleaner like any other.
- **Wall → Wall items** has a **Spa sign** and **Toilets this way**. Choose left, right or straight on under its variant.

### An old harbour

Search **#harbour** in Object library. Everything can be moved and turned like anything else.

- **Harbour house** is a whole house, in twelve designs. Only the outside is there. It has a footing below ground, so it can stand on a slope. Stand them side by side with the edges just touching. **Fisherman's cottage** is the low one, and **Roof terrace** has a flat roof to put things on.
- For a house with a room in it, draw real walls and a ceiling at 3.2 m, 6 × 6 m or 8 × 6 m, and put **Upstairs floor with roof** on top at an elevation of 3.2.
- **Wall → Finishes → Harbour** has six colours of limewash, rubble, granite, pantiles, slates and tarred boards to match.
- **Balcony**, **Shop awning**, **Drainpipe**, **Creeper on a trellis** and **Street lamp · On a wall** hang on a wall that is at their back. They are made at the right height for the first floor, so leave the elevation at that of the ground and only raise it for the next floor up, 2.8 m at a time.
- **Line across a street** is 4.7 m up, from 3 to 8 m long, with washing, sheets, bunting, lanterns or nothing on it. **Pole for a line** holds up an end where there is no house. **Arch over an alley** leaves 2.5 m to walk through.
- **Terrace wall** holds up ground that is 3 m or 1.5 m higher than what is in front of it, and **Stone steps** go up to it. Set the ground with **Landscaping** first. The steps want a ramp under them, 6.8 m long for 3 m and 3.4 m for 1.5 m.
- **Quay wall** goes along the edge of level ground, on the row of tiles where it drops away to the water. The sea is at its front. **Quay corner** fills in where two runs meet. The water is painted 1.2 m below, and boats float with their elevation at the level of the water.
- Paint water right up to an edge that has **Ocean** scenery and the open sea takes the same level.
- **Market stall** and **Covered market**, **Fishing boat**, **Rowing boat**, **Quay crane**, **Harbour light**, **Bell tower**, **Chapel** and **Boat shed** are each one object. The stall can be packed up and the shed shut under their state.

[The Old Harbour](../../minigames/WaywardMonkeys/README.md#the-old-harbour) is an example of all of it.

### A country house and its garden

Search **#country house** for the building and its stone, **#topiary**, **#garden party** or **#croquet**.

- **Country house** comes in blocks. Stand **Wing** and **Wing with a bay** beside **The middle, with a portico**, edges touching. The roofs are flat and can be walked on. **Orangery** is open at the front and both ends.
- **Terrace with a balustrade** holds up ground 1.2 m higher than what is in front of it. Set its elevation to that of the lower ground. Its paving covers the edge of the ground behind. **Garden steps** want a ramp 4 m long.
- For a maze, draw **Hedge · tall** with the wall tool, with paths 3 m from middle to middle. **Hedge archway** stands in a gap 1.6 m wide, and the balls and urns go on corners.
- **Knot garden, a quarter** is 5 m square. Turn four of them so that the cut corners meet round something.
- **Garden bridge** is flat and 6 m long, for water a little narrower than that.
- **Garden statue · Nobody** is a plinth with nobody on it.
- **Fine lawn** comes in two shades. Lay them in turn, two tiles wide, for mown bands.

[Crumpington Hall](../../minigames/WaywardMonkeys/README.md#crumpington-hall) is an example of all of it.

### Landscaping

Use **Set height** to drag a level terrace across one-metre grid corners. **Raise** and **Lower** apply one step per stroke. **Ramp** starts at the first corner’s current elevation and reaches the chosen end height where you release. The width controls how many corners are painted across the stroke. **Reset** returns them to zero. Undo reverses the entire stroke. Ground and painted tiles share the same straight slopes. Ordinary wall runs still use the original zero-level plane.

Choose **Pool**, click around the perimeter and close on the first point or press Enter. Select a pool from the list to move it or drag corners as for regions. Set the absolute rim elevation and depth in metres. The initial rim matches the ground at the first point. Raise it for an above-ground pool. Depth is measured from the rim to the bottom. The water lies 10 cm below the rim. Switch **Water** off to see the empty tiled basin. Painting beneath a pool is preserved when it moves or is deleted.

The **Steps**, **Ladder**, **Board** and **High board** buttons under Landscaping pick something for getting in and out. Point at the edge of a pool and it turns to face the water and sits on the rim. Hold Alt to place it freely. They need water at least 1.4 m deep and clear deck behind, about 4 m for a board, which also wants 6 m of water in front.

Drag **Flow arrow** from inside the pool to set a single gentle current. Click without dragging to clear it. In Walk mode move with WASD. Deep water supports the walker automatically. Face a nearby edge and press Space while moving forward to climb across. For a raised rim the same control works from outside.

### Natural water and beaches

1. In **Floor → Beach**, paint golden sand, wet sand, rippled sand or shingle. You can repaint the bed later.
2. In **Landscaping → Dig and fill**, set the depth in metres and drag. Try 0.35 m for a paddling area. Start another stroke inside the water at 1.5 m for a swimming area. Each stroke only lowers the ground. The brush sets the flat centre and the banks extend up to one extra grid square per 0.5 m of depth.
3. **Use starting height** samples the ground or an existing painted surface at the first point. Untick it to specify the surface elevation. Keep adjoining strokes at the same level. Water stays within painted cells and does not flow into neighbouring low areas.
4. **Water only** paints a fixed level without digging. Use it over a ramp to make a beach. **Drain** removes water from the brushed squares and leaves the terrain intact. Undo reverses a whole stroke. When you reshape the bed the water stays level. Raised islands appear automatically.
5. Enable **Water depth overlay** while landscaping. Gold means normal walking below 10 cm, turquoise means wading from 10 through 75 cm, and blue means swimming above 75 cm. Rendered views follow the contours. Outlines use the centre of each metre square. The pointer readout gives local depth.

Water that runs off two edges of the map is a [river](../guides/river.md). It flows from one to the other and carries on beyond both.

For easy access keep a gentle slope down to the water. Give automatic swimmers a clear straight stretch in deep water and a walkable approach. The separate **Pool** tool retains its own rim, floor, flow and swimming rules.

### Dance area

Choose **Dance floor** disco squares, black and ivory or honey parquet under Floor. Place individual tiles or use Brush and tick **Dance floor · 6 × 6 m** to lay out a whole square. Search **#dance** in the object library for freestanding or wall speakers and the wall-mounted light bar. Select the bar to switch it on or off.

### Salon and treatment rooms

Search **#spa** for furniture, **#medical** for treatment equipment and **#dance** for the DJ table and record crate. The salon chair has hairdresser and pedicure variants. The hood dryer is separate so you can position it behind a chair. Leave about 1.7 m clear in front of a pedicure chair for the technician's stool, and a walkway behind a hairdresser's chair for the stylist. Both curtain materials have closed and drawn-back states. The examination bed has flat and raised backrest states. Look under **Wall → Finishes** for Disco and Spa designs, and under **Floor** for speckled clinical vinyl.

The **With chair** version of the hood dryer has its own seat, and only that version can be used. The backwash basin needs about 0.8 m behind the bowl for the stylist. The facial couch needs about 1 m behind the head, and the waxing couch about 1 m on the trolley side. Leave 0.9 m to the right of the make-up station for the artist, and 1.1 m along the open side of the examination bed for the clinician.

For floors, look under **Tiles** for the spa's river pebbles, ivory hexagons, teak duckboard and honed travertine. **Wall → Finishes → Spa** adds glazed bricks, scallop tiles, bamboo slats and sand ripple plaster to the marbles.

Search **#surgery** for the operating theatre. The patient's head is at the back of the operating table. Leave about 1 m on both long sides and 1.6 m behind the head for the surgeon and nurse. Stand the theatre light so its dish hangs over the middle of the table. The patient monitor has On, Racing, Flatline and Off states, and the drip bag can be Full, Half or Empty.

### Mud baths

**Mud bath** comes as Volcanic stone, Cedar tub and Terracotta tile. It needs about 2.8 m by 3 m including the rinse grate and shower on one side and the attendant's place at the head. Choose **Empty** for a tub that nobody can use yet.

### Butterfly garden

Search for `#butterfly` in the object library to see the whole set. The sitting sheds have built-in benches with two seating positions. Furnish the open pergolas with separate tables, chairs or benches. Placement ignores the roof so you can place furniture below it or set a drink on the tiki bar. Leave the rear right entrance clear for the bartender when facing the counter from the guest side. The decorative butterflies are static. The privacy bushes come in round and long forms with optional blossoms.

## Named places and overlays

Use **Region** to name a place, change its colour or add notes. In nested places the smallest enclosing region supplies the location in the sandbox. Older maps keep their polygon IDs, names, colours and outlines. Opening drops the old access, transit and preference fields. Saving writes this change to disk. No overlay is painted automatically.

In **Overlays**, choose what kind of area it is, then which one:

- **Everyday areas** are Staff, Pleasant, Fun, Crowd, Keep Clear, Private, Car park and Bike park. **Private** is where people will get changed.
- **Job areas** have one entry for each job, such as Bartender. This is the same area People makes for a team, and it can be painted before anybody has the job.
- **Pastime areas** have one for each [pastime](../guides/pastimes.md). Use **Another area** to have two, such as a butterfly garden and a rose garden that are both *Enjoy floral beauty*. Rename them to tell them apart. Areas can overlap.
- **Animal areas** are where [wild animals](../guides/animals.md) live. Choose the animal and how many. They stay inside it.
- **My own layers** have no effect of their own.

For a job or a pastime, every piece it has something to do with is ringed: green in the area, yellow outside it. Below the tools is what people could do there and what is missing. Nothing is added to the map until something is painted.

Low, Medium and High increase opacity. None erases the selected layer. Brush and Line support 1, 3, 5 and 9 metre widths. Trim at walls cuts diagonal tiles. Rectangle covers a dragged area. Use **Flood fill** to replace connected matching strength, **Fill enclosed room** to stop at walls even across doors, or **Fill region** to copy the smallest polygon at the click. This last operation is a snapshot. Moving or deleting the region later leaves the paint in place. Each operation is undoable.

Staff discourages guests. Pleasant favours relaxation and Fun favours entertainment. **Crowd** is a signed preference. Choose red (+) for a lively dance floor and blue (−) for a garden that loses appeal as it fills up. All paint is map-local, independent of physical floors and ceilings.

Run `godot --headless --script res://tests/regions.gd` in the editor project to check migration, clipping, history and round trips, and `tests/overlays.gd` for the kinds of area.

## Customer service

Select a placed **Bar counter**, **Bain-marie** or **Beach kitchen counter** and choose **Customer service** in Properties. Each section can use the game default, self-service, staffed service or optional staff. The choice travels with that section in the map. Existing maps use the game default. Shop shelves, chillers and display stands have the same choice. [What it means for them](../guides/shop.md#shelves-anywhere-else).

Leave walking space on both sides of a staffed section. The server uses the original preparation animation and customers wait on the opposite side. For a counter at zero rotation, the bartender stands on the negative Z side and the customer on positive Z. For a bain-marie these sides are reversed. Rotate the whole unit to change this. Keep the customer approach public when marking out a staff-only area.

### Road sections

In Floor → Roads, use Brush and pick a 3 m or 7 m asphalt or weathered section to match the World gate width. The pattern checkbox starts on for these sections. Move the preview, press R to rotate and click to paint. Choose an 8 m straight, quarter turn, through road with a 3 m side turning, or a 10 m pull-off with a 6 × 2 m parallel bay. Empty corners leave the existing ground alone. The resulting metre tiles can be repainted individually.

Place the golf buggy or **Ride-on lawn mower** from Vehicles → Resort on open, level ground with space at its sides to get out. You can drive them in the sandbox.

The original Wayward road patterns and shuttle model are generated by source/generators/roads.py and buggy.py. They reuse the library road and spring lawn textures.

## People and team zones

Choose the project at the top of the window. Unique people follow [their own file](../guides/characters.md), so changes in Studio reach every map. **Save as a character** gives somebody on the map a file in the project.

Open **People**, choose a Unique or Group entry and press **Add person**. Unique entries already on the roster are selected again. Each addition from a group generates a fresh individual. Edit the name and copy the map-local ID from the field above it. A filled circle indicates a placement.

Tick **Staff**, pick a job, then select a team for that job or use **New team zone**. Paint occasional, general and core coverage with the usual overlay brushes. Rename the zone in Overlays. The link uses a permanent ID, so a name change applies to everyone assigned to the zone. The separate Staff layer still controls general access.

Choose **Place on map** and drag while pressing to set facing. **Find** centres the current placement. Placing the same person again shows the original location. Yes moves them, No cancels, and Clone places an independent copy. All three return to your previous view. **Unplace** keeps the person on the roster. **Remove from roster** deletes both the person and their placement after confirmation.

The optional map `people` dictionary stores each person's Studio source, sampled appearance, personal clothes, current clothing IDs, job and team. A placed Person feature shares the roster ID. Team layers store `team_id` and `job`. Older scale figures still load. Rendered mode uses the shared Studio assets and the idle pose. A plain T-shirt and shorts are used for older characters without wardrobe rules. The sandbox places these people and gives them their work.

For the job **Run event**, choose the event from the list. A team zone is optional and becomes the place it is held. **Getting to work** gives any member of staff a vehicle, a taxi or a room. New staff are given the next free room, B1, B2 and so on. Type the same room for two people to have them share. Paint **Car park** and **Bike park** in Overlays, beside a road, for people who drive or ride in. See [Events and the people who run them](../guides/events.md).

Check with `godot --headless --path assets_3d/map_editor -s tests/map_people.gd` from the repository root.
