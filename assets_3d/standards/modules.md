# Modular surfaces and boundaries • version 1

These rules cover the first two socket types only. Reserve new types for assets that actually need them. Every number below is in metres, in the exported Godot coordinate frame.

## Geometry

| Socket | Placement | Full bounds X, Y, Z | Pivot |
|---|---|---|---|
| square_1000 | surface | ±0.5, −0.1 to 0, ±0.5 | centre of top |
| edge_200 | edge | ±0.5, 0 to height, ±0.1 | centre of base |

One unit equals one metre. Blender X,Y,Z converts to Godot X,Z,−Y respectively as a vector (x, z, -y). Author Z up with the visible lining face pointing along Blender −Y. After export the face is Godot +Z. Work on a 1 m grid. Use 90° turns around up. Positive Godot yaw takes +Z towards +X. Keep joins within 0.1 mm. Bake transforms into vertices and export one unparented mesh with identity transform. No camera, light, physics body, external files or negative scale.

Place floors at (i + 0.5, level, j + 0.5). Fences and pool lining use the fixed edge socket. Editor wall runs store a centreline, thickness and height in metres. The editor joins adjacent footprints and generates geometry and collision for the remaining wall around each opening. The default thickness is 0.2 m.

Wall fittings use local +X along the wall, +Y up and +Z towards the room. A door or window has its origin at the bottom centre of its rough opening. A surface-mounted item has its origin at the bottom centre of its rear mounting plane. Add reusable scenes and catalogued sizes under `library/architecture/wall_kit`. Wall heights and finishes belong to map placement data.

## Pool recipe

The dry well spans X −4 to 4 and Z −3 to 3. Lower the floor to −1. Place lining bases at −1.1, outside the opening by 0.1, with blue faces pointing into it. The deck underside covers the last 0.1 up to the rim. Straight coping has a lip on local −Z. Corner lips meet at +X, −Z. Turn the lip towards the hole. See tools/layout.py for all four rotations.

## Wayward Stylised 01

Keep shapes recognisable at 30° elevation. Use warm plaster, coral caps, deep blue ceramic, distinct leaf greens and honey wood. The authoritative sRGB hex values are in reference/palette.json. Convert them to linear RGB for Blender Principled BSDF base colours. Use opaque non-metallic surfaces, roughness 0.8 for matte, 0.34 for glazed lagoon colours. Use real light in the scene, with no painted shadows. Use shallow 8–12 mm grout lines. Keep continuous floor edges square. Round exposed trim by about 1 cm with two segments. Avoid tiny noisy details or a bevel on every grass tile. Check repetition in both plan and gameplay views.

## File contract

Use a unique lowercase snake_case stem across categories. Pair stem.glb with stem.json. See [a working example](../library/architecture/pool_lining.json). Preserve published IDs. Increment version when changing an existing asset. Introduce a new ID for incompatible geometry. Keep the category equal to the immediate folder name. dimensions_m records full X,Y,Z lengths. materials lists every embedded material by palette key. triangles is the indexed triangle count after export, at most 2000 per module. Export indexed triangles with float32 positions and a single mesh node. No textures in v1.

Use one box for collisions, including the gaps in a fence and shallow grout. Offset by half the height down for floors, up for boundaries. This is a gameplay approximation. Each consuming game owns its physics and navigation.

## Staff interiors

The staff_quarters family adds reusable freestanding objects with a floor-centred pivot and native W/H/D metadata. Floor surfaces retain the metre sockets. Original GLBs may contain embedded JPEG material maps and up to 20,000 triangles for furnished assemblies. The editor reads the canonical sidecars recursively, including the display name, footprint, dimensions and planning swatch. Stable IDs travel with maps.
