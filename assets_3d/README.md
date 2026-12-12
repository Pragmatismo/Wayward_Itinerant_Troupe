# Wayward 3D • Courtyard kit

[Open the Godot test project](../godot/asset_test/README.md) to walk around a dry pool, compare pieces or examine joins. Import the **project.godot** file and press **F5**. The viewer includes 24 GLB models. Open the [map editor](map_editor/README.md) to build and furnish walls. Both projects run in standard Godot 4.

## Where things live

| Folder | Purpose |
|---|---|
| library/terrain | Grass, meadow, sand, cement and stone slabs, terracotta, limestone, azure and marine paving, straight and corner coping |
| library/architecture | Blue pool lining and wall_kit, containing the wall finish catalogue, shader and six Godot fitting scenes |
| library/fences | Cedar and painted pickets with end posts |
| reference | Shared sRGB palette used by the courtyard generator |
| source/generators | Editable Blender Python source and optional preview renderer |
| standards | [Geometry, material and file contract](standards/modules.md) |
| tools | GLB validator, Godot catalogue builder and two editable test layouts |

Each fixed-size module travels as a self-contained GLB with a JSON description. Copy just the pairs a game needs. No Godot-specific materials or scripts are required to see the art.

For a first contribution, read [the checklist](CONTRIBUTING.md) and [agent instructions](AGENTS.md). The source of truth is here. The test project's assets folder is a generated snapshot committed for immediate use.

Staff quarters includes three patterned carpets, a single bed, other furniture, and media equipment. Wall finishes use metre-scale shader patterns. Doors, windows and wall-mounted fixtures live in the reusable [wall kit](library/architecture/wall_kit).
