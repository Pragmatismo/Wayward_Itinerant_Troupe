# World presets

The editor and sandbox discover UTF-8 JSON files with the extension `.world` in the library. Each top-level key names a reusable **single edge**. Use a unique title. See [landscapes.world](landscapes.world) for examples.

- `landscape` selects Empty, Ocean, Beach, Forest, Mountains, Grassland or Savanna.
- `barrier` selects Invisible, Wooden or Chain-link. On a Beach, Invisible allows swimming. Wooden and Chain-link keep the shoreline closed. Other scenery always stops movement at the map edge.
- `density` is an integer from 0 to 100. It controls tree and boat counts or the height of the nearby foothills.
- `seed` is an integer from 0 to 999999. The side contributes to the seed so opposing edges vary.

The editor copies an edge into a map. Sharing a preset never changes existing maps. The box, base material, gates and destination links belong to each map. Distant decoration is generated in the shared renderer without placing NPCs or adding route obstacles beyond the perimeter.

These presets and procedural scenery are original Wayward contributions for reuse, modification and redistribution in Wayward and forks. They reuse the library's tree, ground, fence and water assets.

## Swimming beach

In World, choose a side and select **Swimming beach**. Selecting **Beach** in Scenery also opens that side. Keep a clear, level strip near zero elevation inside the edge for entry. Paint sand inland for extra beach space. Only the original map rectangle accepts furniture and floor painting. The automatic strip beyond it has wet sand, wading shallows and deep water after 8 m. Its two ends are closed at the corners. It needs no painted water or extra map data.

The existing weather selector drives six levels of swell. Foam and waves move shoreward. A return current builds offshore and starts closer to land in storms. A final safety limit sits 40 m out. The ocean horizon, boats and islands remain scenery. The surf mesh, shader and preset are original Wayward work for reuse in this project and its forks.
