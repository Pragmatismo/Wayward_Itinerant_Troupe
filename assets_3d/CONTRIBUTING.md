# Add a module from a fork

Work on a branch. Run commands from the repository root. Start with an existing [module](standards/modules.md). The Blender scripts are the editable originals. Run them in a dedicated background process because they clear the Blender scene. Blender 4.3.2 with the bundled glTF exporter was used here.

1. Extend the source or create an independent generator. Existing parts use box centres in X/Y and a base in Z. Call save once per finished module. Alternatively include your own editable .blend under source/blender and export according to the contract.
2. To rebuild the starter family, run the following command. Skip this step for unrelated families.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets_3d/source/generators/courtyard.py
```

3. Use Python 3.10+ with the standard library. Running without --sync checks only. Sync copies every module and rewrites the catalogue. It does not delete retired files. If retiring a module, remove obsolete copies and .import sidecars explicitly and update references.

```sh
python3 assets_3d/tools/build.py --sync
godot --headless --path godot/asset_test --import
godot --headless --path godot/asset_test -- --check
```

Expect OK for the collection and join study. Open F5, Tab to the collection, zoom in and check shadows, cap joins, rotation and scale. To try a new combination edit joins() in tools/layout.py and sync again. A new surface or edge appears in the collection automatically.

4. Submit a pull request with source, GLB, sidecar, refreshed test files, preview or screenshot, versions and checks. Describe any outside sources and their reuse terms, including attribution. For original work confirm that you permit distribution, modification and reuse in Wayward and forks. No new project-wide licence is set here. Seek maintainer agreement on licensing before wider distribution.

### Rebuild staff interiors

The carpet, fabric and laminate designs are authored procedurally. From the repository root, bake them to a temporary directory using Python with NumPy and Pillow, then build the GLBs in Blender.

```sh
python3 assets_3d/source/generators/staff_surfaces.py /tmp/wayward-staff-textures
blender -b --python-exit-code 1 -P assets_3d/source/generators/staff_quarters.py -- /tmp/wayward-staff-textures
python3 assets_3d/tools/build.py --sync
```

The library contains the individual models plus a fully dressed media desk. All staff geometry, textile motifs and lettering arrangements were generated for this repository. The map editor reads the shared library directly. Sync refreshes the separate inspection project's copies.

### Rebuild wall fittings

Edit the fixture dimensions, colours and details in `source/generators/wall_kit.py`. The canonical Godot kit is in `library/architecture/wall_kit`. Its catalogue records rough opening dimensions and the default sill or mounting height. Its shader maps finish patterns in metres from the start of the run. Sync copies the kit into the editor project.

```sh
python3 assets_3d/source/generators/wall_kit.py
python3 assets_3d/tools/build.py --sync
godot --headless --path assets_3d/map_editor --import
godot --headless --path assets_3d/map_editor --script res://tests/walls.gd
```

The boiler-room collection is original procedural art for reuse in Wayward and forks. Regenerate its mesh recipes, sign artwork, seamless screed and thumbnails with `python3 assets_3d/source/generators/plant_room.py` (Pillow, NumPy and DejaVu Sans Bold). Wall finish and fitting definitions live in the canonical wall kit. Sync those with `python3 assets_3d/tools/build.py --sync`.

### Hotel lobby and restaurant

Run `python3 assets_3d/source/generators/hotel.py` with NumPy and Pillow for the furniture, stair flight, dining props and tiled materials. Run `python3 assets_3d/source/generators/hotel_doors.py` for the door scenes and icons, then run the wall kit sync and editor import above. These are original procedural designs for reuse, modification and distribution in Wayward and its forks.
