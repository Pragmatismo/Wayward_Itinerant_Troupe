# Wayward 3D • Asset library

**Adding or updating an object?** Start with [the shared asset instructions](AGENTS.md), [kit recipes](guides/objects.md) and [looped interactions](character_editor/interactions.md#looped-activities). Ordinary kits load directly from the library. The Blender export and sync steps apply to separate workflows.

Open [Character Studio](character_editor/README.md) to pose Mara and Leo or edit their shared walk.

[Open the Godot test project](../godot/asset_test/README.md) to compare pieces and examine joins. Import the **project.godot** file and press **F5**. The viewer includes 21 GLB models. Open the [map editor](map_editor/README.md) to build and furnish walls. Both projects run in standard Godot 4.

## Where things live

| Folder | Purpose |
|---|---|
| library/terrain | Grass, meadow, sand, cement and stone slabs, terracotta, limestone, azure and marine paving |
| library/architecture | Plumbing fixtures and the reusable wall finish and fitting kit |
| library/architecture/fences | Cedar and painted pickets with end posts |
| reference | Shared sRGB palette used by the courtyard generator |
| source/generators | Editable Blender Python source |
| standards | [Geometry, material and file contract](standards/modules.md) |
| tools | GLB validator, Godot catalogue builder and two editable test layouts |

Each fixed-size module travels as a self-contained GLB with a JSON description. Copy just the pairs a game needs. No Godot-specific materials or scripts are required to see the art.

For a first contribution, read [the checklist](CONTRIBUTING.md) and [agent instructions](AGENTS.md). The source of truth is here. The test project's assets folder is a generated snapshot committed for immediate use.

Staff quarters includes three patterned carpets, a single bed, other furniture, and media equipment. Wall finishes use metre-scale shader patterns. Doors, windows and wall-mounted fixtures live in the reusable [wall kit](library/architecture/wall_kit).
