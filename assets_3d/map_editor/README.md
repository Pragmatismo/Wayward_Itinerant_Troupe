# Wayward Map Editor

Open this directory’s **project.godot** in standard Godot 4 and press **F5**, or run `godot --path assets_3d/map_editor` from the repository root. Tested on Godot 4.7.2. The Planning tab opens on a blank metre grid. A saved map or a design brief can live anywhere on your filesystem.

## Draw and edit

| Tool | Use |
|---|---|
| Region | Click corners and click the first corner again, double-click, or press Enter. Give the polygon a name and notes in Properties. Its area appears in square metres. |
| Floor | Drag a rectangle, outline a polygon with clicks, or select a region and use **Create matching floor**. The floor and region can then be edited separately. |
| Wall | Click two endpoints. Set height and thickness in Properties. Use separate runs either side of a doorway. |
| Person | Place a human-shaped scale figure. Its default dimensions are 1.75 m tall, 0.52 m wide and 0.32 m deep. |
| Object | Place a generic footprint, set its dimensions and enter the requested asset name and design notes. Reuse the same requested name to group placements in the brief. |
| Portal | Name a point and enter a destination map and point, e.g. basement.map and E3. Version 1 records links for planning. |
| Select | Drag a feature to move it. Drag a selected corner or wall endpoint to reshape. Double-click a selected polygon edge to insert a corner. Shift-click a corner to remove it. Use the corner selector and X/Z fields to set exact coordinates in metres. The feature list lets you select overlapping items. |

**Esc** or right-click cancels the current drawing. **Delete** removes the selection. Use **Ctrl+Z** and **Ctrl+Shift+Z** for undo and redo (up to 100 edits). Press Enter or leave a property field to apply it.

Use the wheel to zoom around the pointer and middle drag to pan. **Fit** frames the entire map. Snap offers free placement and four grid intervals. Nearby vertices and edges attract the pointer when snapping is active. Hold **Alt** to draw freely.

## Check scale in 3D

**3D view** opens an orthographic preview with blockout walls, human figures, floors, markers and object volumes. Right-drag to orbit, use the wheel to zoom, and use WASD to pan. Choose **Walk** for mouse look and WASD movement with wall and object collisions. The viewpoint starts at the plan centre or at a selected person or portal. **Esc** returns to the same plan. Regions are lightly coloured planning surfaces.

## Save and share

Use **Ctrl+S** to save, **Ctrl+Shift+S** for Save as, **Ctrl+O** to open and **Ctrl+N** for a new map. The editor prompts before discarding unsaved edits. Each UTF-8 JSON .map file contains a format version, map ID and ordered features with stable IDs. Coordinate pairs are X and Z in metres. There is one level per document.

**Export brief** writes a self-contained HTML file with a numbered vector plan, names, dimensions, destination links, object counts, notes and the complete map data. Open it in a browser, print it, or share it for asset planning. Game maps belong with the game using them. The editor itself uses procedural placeholders.
