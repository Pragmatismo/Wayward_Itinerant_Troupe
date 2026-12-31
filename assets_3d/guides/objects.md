# Creating and updating map objects

Run commands from the repository root. Most furniture, scenery, props and appliances are procedural kits. The editor recursively scans [library](../library) on startup. Start a fresh editor and Studio after generating files.

## Find the owner

Search filenames first. Kit JSON may contain large embedded images. Print the metadata instead of dumping the file. Replace the example ID with the closest existing model.

```sh
id=bathtub
find assets_3d/library -name "$id.kit"
grep -rlF "$id" assets_3d/source/generators assets_3d/animations assets_3d/behaviours assets_3d/behaviour.json
python3 - "$id" <<'PY'
import json, pathlib, sys
for p in pathlib.Path("assets_3d/library").rglob("*.kit"):
    d = json.loads(p.read_text())
    if d["id"] == sys.argv[1]:
        print(p, d["title"], d["placement"], d["category"], d["tags"])
        for v, states in d["variants"].items():
            print(v, {s: len(parts) for s, parts in states.items()})
        print("Moving parts", d.get("moving_parts", {}))
PY
```

**Existing object.** Edit its original recipe and regenerate. Preserve ID, category, pivot, facing, footprint, default ordering and exact variant/state strings unless the request calls for a change. Check existing animations, support heights, wall mounts and neighbouring objects. A generator can rewrite many siblings. Run it in a disposable copy when appropriate, compare outputs and bring back just the intended files. Never discard somebody else's local changes.

For example, [bathtub.kit](../library/architecture/plumbing/bathtub.kit) is made by the shared plumbing function in [bedroom.py](../source/generators/bedroom.py). It shares code with the sink and toilet. The original footprint is 0.74 m across X by 1.60 m along Z with taps towards −Z and a 0.47 m rim. Check the actual interior floor against the new pose. A thin false bottom near the top can obscure the occupant. Keep the original Default variant and Default state. Regenerate with `python3 assets_3d/source/generators/bedroom.py`. Do not create a second bathtub ID for a remodel.

**New object.** Choose a unique lowercase snake_case ID, including across other categories and wall fittings. Use an existing category path where possible, a short display title, useful search tags and a separate recipe under [source/generators](../source/generators). For similar styles use variants. For changes during play use states. First entries supply defaults. Every variant needs a thumbnail and every state needs geometry.

**Search tags.** Tags say what an object is, not which room it was first made for. A laundry hamper in the gym is still laundry. Say `indoor`, `outdoor` or both, and leave out words that fit nearly everything, such as `hotel`. Shared corrections live in [tag_rules.json](../source/tag_rules.json) and apply whenever a recipe runs. After changing them run `python3 assets_3d/source/generators/tidy_tags.py`. Tags are for finding things in the library. Do not use them to decide what guests do. For that, add the object to [objects.json](../activities/objects.json). See [activity labels](guests.md#what-part-an-object-plays).

## Minimal standalone recipe

Save beside [kit_recipe.py](../source/generators/kit_recipe.py) as example_stand.py in a scratch copy. Requires Python 3 and Pillow. Run `python3 assets_3d/source/generators/example_stand.py`. This writes one kit with two generated icons. Replace the example before submission.

```python
from kit_recipe import asset, part

def build(variant, state):
    wood = "a36c45" if variant == "Oak" else "563c36"
    for x in (-.20, .20):
        for z in (-.15, .15):
            part(x, 0, z, .04, .55, .04, wood)
    part(0, .55, 0, .48, .04, .38, wood)
    if state == "Loaded":
        part(0, .59, 0, .21, .025, .15, "437f82")

asset("example_stand", "Book stand", "furniture/tables",
      "indoor wood book", build, variants=("Oak", "Walnut"),
      states=("Empty", "Loaded"))
```

The helper clears the parts before each call to build. Keep it deterministic. The generated file belongs at library/&lt;category&gt;/&lt;id&gt;.kit. Submit both files. For a single design omit the variants and states arguments.

## Shape and finish

- Use metres in Godot coordinates. Centre a floor item's base at the origin, Y up, +Z towards the room. The helper takes `part(x, base_y, z, width, height, depth, "rrggbb", shape="box", yaw=0)`. Yaw is in degrees. The stored row uses **centre Y**. Do not add half the height twice.
- `walling` in the recipe helper makes a box with any wall finish on it, by its name in the wall catalogue, so that a model can match real walls. The pattern is in metres and runs on from one box to the next. `shape='gable'` brings it to a ridge along Z. See [harbour_houses.py](../source/generators/harbour_houses.py).
- Say if a part is `canvas`, a `line` or `loose`. It matters to [anything that climbs](holds.md).
- A part marked `bell`, in the same place, can be rung and swings from its top. For a turned shape put `word='bell'` in its options. See `bell` in [manor.py](../source/generators/manor.py).
- A part marked `clipped`, in the same place, is covered in small leaves in its own colour whatever its shape, to match a hedge from the wall tool. See [topiary.py](../source/generators/topiary.py).
- Use box for panels, padded for soft edges, round for cylinders, ball for ellipsoids, cone for tapers, leaf for foliage and pillow for cushions. A quilt part takes an options dictionary at index 12 for its fold, lining, band, stripes and overhang, as in [hotel_beds.py](../source/generators/hotel_beds.py). A cloth part takes `size`, `fold`, `crease` and `rumple` and shows the kit texture, as in [leisure.py](../source/generators/leisure.py), and `"lie":"hung"` for something on a hanger or a line. A broadcast part steps through a grid of pictures in the kit texture, as in [hotel_room.py](../source/generators/hotel_room.py). A spa_water part draws moving water and takes `jets`, `corner` and `glow`, as in [jacuzzi.py](../source/generators/jacuzzi.py). A mud part does the same for warm mud and takes `corner`, `stir` and `steam`, as in [mud_bath.py](../source/generators/mud_bath.py). A lash or bow part bends in use, as in [circus.py](../source/generators/circus.py) and [carnival.py](../source/generators/carnival.py). A loft part stacks ovals into smooth shapes (set `exact` so colours show as written), and a cloth part with `cut` and `lie` makes dropped clothes, both in [clothing.py](../source/generators/clothing.py). Use `place` and `turned` from the recipe helper to turn a group of parts as one piece. See [the mesh builder](../map_editor/kit_mesh.gd) for supported shapes, optional roughness, tilt, pitch and printed materials. Unknown names can render as boxes. Compare colours with a neighbour, leave room for highlights and avoid overlapping coplanar faces.
- Place contents on the internal shelf or bottom, measure contact surfaces and leave space for the user. Keep silhouettes readable from the isometric camera. Prefer simple parts and a few identifying details over dozens of tiny fittings. For walk-through structures see the walk_boxes instructions in [CONTRIBUTING](../CONTRIBUTING.md).
- Keep moving part indices consistent across states and variants. Define them in the recipe. [Named parts](../character_editor/interactions.md#named-parts) explains pivots. Recheck them whenever changing part order.
- For prints, see [reception.py](../source/generators/reception.py). For animated screens compare [Redline's atlas recipe](../source/generators/redline.cjs) with [its action](../animations/default/object/arcade_redline.caj). That specialised generator uses Node and sharp.
- For a wall fitting inspect the matching wall catalogue entry, dimensions and mounting height. Follow the [wall kit rebuild steps](../CONTRIBUTING.md#sync) if changing the canonical wall kit. For floor stamps see [tennis.py](../source/generators/tennis.py). Use the Blender workflow only for actual Blender modules.

## Making it usable

For an object the character approaches, follow [the interaction contract](../character_editor/interactions.md). Use animations/default/object/&lt;id&gt;.caj with the same asset ID. Studio discovers fixed interactions for object and wall placements outside props directories. Keep the asset ID and filename identical. Styles search in preference order and fall back to default by whole file. For a carried prop see [prop tracks](../character_editor/README.md#prop-json-contract). Inspect comparable assets such as [sink](../animations/default/object/sink.caj), [shower](../animations/default/object/shower_single.caj) or [sun lounger](../animations/default/object/sun_lounger.caj).

A valid motion alone does not guarantee guest selection or need satisfaction. When requested, trace a working neighbour through [behaviour chains](../behaviours), [area appeal](../appeal.json) and [guest preferences](../behaviour.json). Check wardrobe rules such as undress separately. Include only relevant data changes. Avoid adding special cases to the engine or assigning a need reward just to make an object selectable.

## Checking a contribution

Use Godot 4 (tested with 4.8). On a fresh checkout import the relevant project first with `godot --headless --path assets_3d/map_editor --import` and likewise for assets_3d/character_editor. Run the applicable checks, substituting the actual ID.

```sh
godot --headless --path assets_3d/map_editor --script res://tests/bedroom.gd
id=arcade_redline
godot --headless --path assets_3d/character_editor --script res://check_clip.gd -- "../animations/default/object/$id.caj"
godot --headless --path assets_3d/character_editor --script res://tests/library_actions.gd
```

The bedroom test builds catalogue meshes and uses an existing wastebasket for its round trip. The graph suite validates default interactions and samples poses. Neither proves that a new item fits a particular map or that motion looks natural. The GLB build check alone does not validate kits.

- Check the generated ID appears once. Check every variant and state, thumbnails and tags. In a scratch map, place and rotate the actual item, save and reopen. For a remodel also open an old placement without overwriting the original.
- In Studio use Select Action → Object and Graph / test. Check approach, contact, two full loop wraps and exit on both bodies. Inspect from the side as well as the front. Try interruption. In the sandbox check autonomous use when relevant.
- Report unrun checks and missing dependencies plainly. Include changed paths and any assumptions about scale, timing or guest behaviour.
