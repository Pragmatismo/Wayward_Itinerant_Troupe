# World presets

The editor and sandbox discover UTF-8 JSON files with the extension `.world` in the library. Each top-level key names a reusable **single edge**. Use a unique title. See [landscapes.world](landscapes.world) for examples.

- `landscape` selects Empty, Ocean, Forest, Mountains, Grassland or Savanna.
- `barrier` selects Invisible, Wooden or Chain-link. All stop movement.
- `density` is an integer from 0 to 100. It controls tree and boat counts or the height of the nearby foothills.
- `seed` is an integer from 0 to 999999. The side contributes to the seed so opposing edges vary.

The editor copies an edge into a map. Sharing a preset never changes existing maps. The box, base material, gates and destination links belong to each map. Distant decoration is generated in the shared renderer without placing NPCs or adding route obstacles beyond the perimeter.

These presets and procedural scenery are original Wayward contributions for reuse, modification and redistribution in Wayward and forks. They reuse the library's tree, ground, fence and water assets.
