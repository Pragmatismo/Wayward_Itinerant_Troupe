# Wayward Map Editor

Import **assets_3d/map_editor/project.godot** in standard Godot 4 and press **F5**. From the repository root you can also run `godot --path assets_3d/map_editor`. Tested on Godot 4.7.2. Keep the editor beside the **library** directory. It reads the shared catalogue and loads the original GLBs on demand.

## Drawing and painting

| Tab | How to use it |
|---|---|
| Region | Click corners, then press Enter or click the first corner. Name the region in Properties. New regions take a contrasting colour from a palette, accounting for the distance to existing regions. Click **Region colour** to choose your own. |
| Floor | Select a tile. Click or hold and drag to paint. Choose a 1, 3 or 5 metre square brush, drag a **Line**, or use **Fill** on a connected material. Empty ground can be filled inside a region, closed walls or a border of painted tiles. Fill stops at wall edges and at 65,536 cells per operation. Select **Eraser** to clear tiles with the same tools. Each stroke is one undo step. |
| Wall | **Blank wall** is the default. Click two endpoints to lay a run. Sections are about one metre long and span the exact drawn distance. Click or brush over the middle of existing sections to replace their finish, insert a passable doorway or erase them. Click near an endpoint to start an adjoining run. |
| Object | Click to place a blank footprint. Drag any of its four selected corners to resize, or enter width, depth and height in Properties. The name and notes describe the requested asset. **Replace with model** resolves the selected request at its current position using the model’s real dimensions. |
| Object library | Choose a finished asset, inspect its studio preview and click to place it. Select a placed item to rotate by 90° or set its base elevation. Use the complete media desk for a furnished setup, or put separate electronics on the bare desk with an elevation of **0.747 m**. |
| Person and Portal | Add a 1.75 m scale figure or a named destination marker. Portals store a destination map and point for planning. |
| Select | Click to select and drag any feature. Drag a corner or wall endpoint to reshape. Double-click a selected polygon edge to insert a corner, or Shift-click a corner to remove it. Floor tiles are edited on the Floor tab. |

The sidebar follows the selected tab. Select a placed item from the list to edit it, then click the tab or palette again to continue placing. Numeric X/Z fields position points exactly. Esc or right-click cancels a drawing gesture. Delete removes the selected feature. Ctrl+Z and Ctrl+Shift+Z undo and redo up to 100 edits.

Scroll to zoom, middle-drag to pan, and use **Fit** to frame the map. Hold Alt to draw free of snapping. Floor paint always uses metre cells.

## Inspect, save and export

**3D view** opens an orthographic preview. Right-drag to orbit, use the wheel to zoom and WASD to pan. Toggle **Regions** to show or hide translucent non-colliding boundary walls. **Walk** enables mouse look and WASD movement with wall collisions. Esc returns to the plan.

Ctrl+S saves, Ctrl+Shift+S opens Save as, Ctrl+O opens a map and Ctrl+N creates one. Version 2 map files store a sparse floor layer and stable library IDs. When a version 1 map opens, each former floor polygon paints the metre cells whose centres are inside it with generic concrete. The source file changes only on save. Use **Save as** to retain the earlier polygon version.

**Export brief** creates a self-contained HTML plan, dimensions, material coverage, placement notes, counts of outstanding assets by object name, and the JSON map. Replaced objects and library placements appear in the plan as finished models.

### Editing views and placement

Choose **Regions**, **Regions, floors & walls** or **Everything** above the canvas. Choose **Outlines**, **Surfaces & outlines** or **Rendered models** independently. **3D edit** keeps the placement palettes and inspector available. Right-drag to orbit, middle-drag to pan and scroll to zoom. The Object labels switch controls the smaller annotations. Region names use a larger warm-coloured label, and wall runs have no map labels.

Select a wall to move or reshape its whole run. Painting a finish or doorway changes one panel within the run. Erasing a panel separates the surviving lengths. On opening older maps, consecutive matching straight sections join into runs.

Choose **Wall / object edges** in Snap to attract the placement point to nearby footprint edges. On placement or drag release, objects use the surface under their centre when it belongs to a supporting object of sufficient footprint area. Models use their actual mesh, so bedding, a desktop and shelves can have different heights. Hold Alt to bypass snapping for small objects. Elevation remains editable in Properties.
