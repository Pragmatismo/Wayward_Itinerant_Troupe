# Wayward 3D • Courtyard kit

[Open the Godot test project](../godot/asset_test/README.md) to walk around a dry pool, compare pieces or examine joins. Import the **project.godot** file and press **F5**. All 25 models are included. The test requires only standard Godot 4, with 4.7.2 tested.

![Courtyard built from the test layout](reference/courtyard.jpg)

Blender reference render of the same placement list. Colours and shadows will differ slightly in Godot.

## Where things live

| Folder | Purpose |
|---|---|
| library/terrain | Grass, meadow, sand, cement and stone slabs, terracotta, limestone, azure and marine paving, straight and corner coping |
| library/architecture | Capped stucco, pink and concrete walls, running-bond brick and blue pool lining |
| library/fences | Cedar and painted pickets with end posts |
| reference | Shared sRGB colours and a scale and finish reference |
| source/generators | Editable Blender Python source and optional preview renderer |
| standards | [Geometry, material and file contract](standards/modules.md) |
| tools | GLB validator, Godot catalogue builder and two editable test layouts |

Each module travels as a self-contained GLB with a JSON description. Copy just the pairs a game needs. No Godot-specific materials or scripts are required to see the art. Animations, characters, water, furnishings and game rules are outside this first kit.

For a first contribution, read [the checklist](CONTRIBUTING.md) and [agent instructions](AGENTS.md). The source of truth is here. The test project's assets folder is a generated snapshot committed for immediate use.

The [map editor](map_editor/README.md) now reads these modules and the staff-quarters collection. The expanded showroom contains 38 models. Staff quarters adds three patterned carpets, two interior wall finishes, an open door frame and seven furnishing and equipment models, including a dressed media desk.
