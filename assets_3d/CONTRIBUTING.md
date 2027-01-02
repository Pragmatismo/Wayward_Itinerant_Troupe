# Rebuilding things

Find what you are changing, run its script and check the result. [Making and updating objects](guides/objects.md) explains how kits work. Run everything from the repository root.

- Scripts are in `assets_3d/source/generators`. Most need Python 3.10+ and Pillow. Some also need NumPy, or DejaVu Sans fonts for signs. They say so if something is missing.
- One script often makes many things. Compare what changed and keep only what you meant to change.
- Keep IDs, variant names and state names. Saved maps use them.
- Submit the script and what it made together, with which checks you ran.

## Sync

Kits load straight from the library. Two things are copied, and need this afterwards:

```sh
python3 assets_3d/tools/build.py --sync
godot --headless --path assets_3d/map_editor --import
```

- `library/architecture/wall_kit`, which has the walls, doors, windows, fittings and their finishes.
- Scripts both editors use: `layers.gd`, `bedding.gd`, `cloth.gd`, `cloth_heaps.gd`, `broadcast.gd`, `spa_water.gd`, `mud.gd`, `flex.gd` and `loft.gd`. Edit the ones in `character_editor`.

It also checks every `.glb`. Leave out `--sync` to check only.

## What makes what

| Script | Makes |
|---|---|
| `bedroom.py` `guest_room.py` `hotel_beds.py` `hotel_room.py` | Bedroom and bathroom furniture, beds, lamps, television, ironing |
| `hotel.py` `lobby.py` `reception.py` | Lobby and restaurant furniture, stairs, plants, machines, front desk, luggage |
| `dining.py` `kitchen.py` `refreshments.py` `cooking.py` `kitchen_motion.py` | Food, serving and kitchen equipment, dishes, and every motion for them. Run `cooking.py` after `refreshments.py`, which starts the plates again |
| `bar.py` `bar_service.py` `bar_work.py` `outdoor_bar.py` | Bars indoors and out, and bar work. `bar_work.py` also rewrites the bartender's job and chains |
| `gift_shop.py` `sunward_stores.py` `shop_drinks.py` `shop_motion.py` | The shop and everything done in it |
| `leisure.py` `gym_prints.py` `jacuzzi.py` `pool_gear.py` | Gym, laundry, towels, hot tubs, pool steps and boards |
| `spa.py` `beauty.py` `salon.py` `mud_bath.py` `spa_floors.py` | Spa, treatments, hair and housekeeping |
| `medical.py` | Operating theatre and clinic |
| `arcade.py` `arcade_floor.py` `redline.cjs` `nightlife.py` `dance.py` | Arcade machines, disco and dance floors. `redline.cjs` needs Node and sharp |
| `carnival.py` `circus.py` `tools.py` | Archery, axe throwing, the ringmaster's things, hand tools and the toolbox |
| `maintenance_motion.py` | [Carrying the toolbox, tinkering, and the portable television](guides/maintenance.md). Run it after `pastime_scenes.py` |
| `animal_kit.py` `animals.py` `parrot.py` `snake.py` `hutch_animals.py` `farm_animals.py` `duck.py` `animal_motion.py` `animal_dances.py` `animal_people.py` `dog_people.py` `monkey_people.py` `loot.py` `pet_beds.py` | [Animals](guides/animals.md): the shaping tools, bodies and coats, how they move, what people do about them, things worth stealing, and the cat basket. Run `animals.py` before `animal_motion.py` |
| `billiards.py` `lessons.py` `service_area.py` | Billiard balls, things for lessons and events, service counters |
| `garden.py` `resort_garden.py` `resort_fixtures.py` `butterfly_garden.py` `patio.py` `hammock.py` | Trees, flowers, garden furniture and shelters |
| `tennis.py` `mini_golf.py` | Courts and golf holes. [Court sizes](https://www.itftennis.com/media/7221/2025-rules-of-tennis-english.pdf) follow the ITF rules |
| `beach.py` `roads.py` `grounds_surfaces.py` | Beach, roads and paths |
| `mall.py` `mall_fittings.py` `mall_climbs.py` `mall_loot.py` `mall_adverts.py` `roof_garden.py` `mall_props.py` `mall_motion.py` `pet_shop.py` | [Cinemas and malls](guides/mall.md), shops and what is in them, and the pet shop. Run `mall_motion.py` after `pastime_scenes.py` |
| `farm.py` `farm_goods.py` `farm_ground.py` `farm_motion.py` `lakeside.py` `lakeside_motion.py` `riding.py` `harvest.py` `farm_visitors.py` `topple.py` | [Farms](guides/farm.md): buildings, fences, hay, a tractor, an outside tap, the kitchen garden and a picnic, the lake and a picnic for two, the riding crop, the harvest and a barn dance, pick your own, a farm shop and somebody painting a cow, people going flat on their faces and being soaked, what is carried about there, and the ground. Run `farm_goods.py` first, and `farm_motion.py`, `farm_visitors.py` and `topple.py` last |
| `river.py` `river_bank.py` `river_bank_motion.py` `river_ground.py` `river_sounds.py` `swim_motion.py` `lifeguard.py` `pike.py` | [Rivers](guides/river.md): what floats, what hangs over the water, what goes beside it and under it, how people lie on it, what it sounds like, a pike, and somebody to blow a whistle at them. Run `swim_motion.py` after `pastime_motion.py` |
| `vehicles.py` `buggy.py` `ride_on_mower.py` | Things on wheels |
| `clothing.py` `garment_art.py` | Dropped clothes, shoes and the laundry bag |
| `wall_kit.py` `hotel_doors.py` `washroom.py` `signs.py` `picture_frame.py` `plant_room.py` | Doors, windows, fittings, cubicles, signs, pictures and pipes. Sync afterwards |
| `pastimes.py` `pastime_props.py` `pastime_motion.py` `pastime_scenes.py` `pastime_fixtures.py` | [Pastimes](guides/pastimes.md): the files and chains, hand props and sandcastles, motions, scenes, and the dartboard, strength machine and carts. Run them in this order, `pastimes.py` last. `pastime_scenes.py` also adds reading, knitting and the like to seats, so run it after changing one |
| `outdoor_motion.py` `romance_motion.py` `sharing_motion.py` | Motions outdoors, for couples, and for carrying and handing over |
| `skin.py` | The skin maps. It leaves the bodies alone |
| `stickers.py` | Stickers. The drawings are also in `sticker_talk.py` and `sticker_more.py` |
| `housekeeping.py` | Trolley, mops and cleaning motions |
| `party.py` | Lanterns, torches, a sign board, drums, a bough to swing from, and evening wear for monkeys |
| `party_music.py` | The tune the monkeys dance to, and their voices. Needs numpy, scipy and ffmpeg |
| `catch_net.py` | The monkey net, and everything somebody does with it |
| `tidy_tags.py` | Corrects search tags in finished kits. `--check` only reports |
| `courtyard.py` `staff_surfaces.py` `staff_quarters.py` `people.py` | The original `.glb` floors, fences and staff rooms, and the two bodies. These need [Blender](#blender). `people_lod.mjs` adds the bodies' three levels of detail |

`kit_recipe.py` and `service_actions.py` are shared parts that the others import. A `.caj` motion with no script is its own source. Edit it in Character Studio or by hand.

## Things that have to match

- **Moving parts** are numbered. Keep their order when changing a recipe.
- **Shots** in archery and axe throwing land where `stuck_arrow` and `stuck_axe` in `carnival.py` put them. The lane's `.caj` repeats those places.
- **Trays, bowls, trolleys and masks** in the theatre and beauty rooms are repeated as prop positions in the matching `.caj`. Move both.
- **Head props** such as a clay mask start from the top of the head.
- **Hot tub seats** share one set of motions, each turned a quarter. Give props `stage` positions relative to the seat.
- **Bar counters** are 2 m long with a worktop 765 mm deep, which the editor's corner placement relies on.
- **Path exits** are centred on metre edges.
- **Tennis markings** flagged `stamp_only` are hidden from the palette. A kit's `stamp` lays out a whole court from [tile, quarter turns] pairs.
- **Surgery** stays bloodless and covered.

## Recipes for particular jobs

**A structure people walk under.** Give it `walk_boxes`, shared by its variants. Each row is local X and Z centre, width, depth and height in metres. Keep entrances clear, roofs above 1.85 m and anything solid below that. Give it `shelter` too if it keeps the rain off: rows of local X and Z centre, width, depth and the height of the eaves. Rain stops there, people run there, and after dark it is lit underneath. A roof or an upper floor that nobody down below can walk on gets `overhead: true`. It is only drawn for somebody under it, like a ceiling, and the map editor puts it away except on the **Ceilings** and **Tower** tabs. If somebody could walk about up there, say where with `decks`, for all of it or by variant: rows of local X and Z centre, width, depth and the height of the floor. Any that meet are one place.

**A cage.** Give it `keeps`, and whatever it says comes with it. [In a cage](guides/animals.md#in-a-cage).

**A fence.** Give it `leap`, how high it is in metres, and sheepdogs go over it.

**Something that rocks with somebody on it.** Give the action `rocks`: the first frame, the last, how many there and back, and how many degrees.

**A curtain.** `wall_kit/curtains.gd` builds them. A fabric is one line in `STYLES`. A size goes in `ITEMS`, `CURTAINS` and the Windows group in `catalog.gd`, with its picture at the end of `wall_kit.py`. A name starting with "Tall" gets curtains to the floor.

**A window that opens.** Give `hotel_window()` or `light()` in `wall_kit.py` an opening light and add its title to `OPENING` in `catalog.gd`. Each light says how far it turns or slides and what it covers when it is shut. `wall_kit/windows.gd` moves them, so nothing else is needed.

**Something swung with two hands.** Write where the thing goes and let the hands follow: key it on the `stage` with both grips at 1. `swing()` in `catch_net.py` takes the right hand, the way the pole points and the way the hoop faces.

**A wall finish.** Patterns are in `wall_kit/finish.gdshader`, measured in metres from the start of the wall. Opening sizes and mounting heights are in the kit's catalogue. An optional fifth field gives different sizes by variant.

**Dropped clothes.** Add a drawing to `WEAR` or `SWIM` in `garment_art.py` for a variant, or to `PILES` for a heap. `clothing/undressing.json` matches what somebody is wearing to the thing they drop. A kit's `pick_up` names the clips for lifting it. [handling.gd](runtime/handling.gd) has the fields that let one motion serve every design.

**Worn clothes that stand out from the body.** They are shaped in `character_editor/outerwear_mesh.gd` and listed in `clothing/attached.json`. Nobody wears a new one until a job, a group's wardrobe or a person allows it.

**A way in and out of a pool.** Give its interaction `standing` and `in_water` nodes and list it in `WAYS` in `runtime/pool_gear.gd`.

**A counter that cooks to order.** Give it `dishes` in `services.json`.

**A motion written as places.** `pose_kit.py` takes where the hips, feet and hands go and works out the knees and elbows. `outdoor_motion.py` shows how.

**A motion for two.** A beat can have `meet`, which brings two hands or faces together whatever people's heights, and `kiss`, for when and how firmly. List it under `TOGETHER` in `character_editor/interactions.gd` so nobody picks it at random.

**Something carried.** `sharing_motion.py` makes `carry_*` and `hold_*`, which keep a plate or a pint level. Add the item to `CARRY` in `runtime/pawn.gd`.

## Blender

Only for `.glb` modules. Blender 4.3.2 was used. Run scripts in a background process of their own, because they clear the scene.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets_3d/source/generators/courtyard.py
python3 assets_3d/source/generators/staff_surfaces.py /tmp/wayward-staff-textures
blender -b --python-exit-code 1 -P assets_3d/source/generators/staff_quarters.py -- /tmp/wayward-staff-textures
python3 assets_3d/tools/build.py --sync
```

[Dimensions and file contract](standards/modules.md).

## Whose work this is

The models, motions, textures, illustrations, shaders and code were made for Wayward and may be used, modified and passed on in Wayward and its forks. The exceptions are the [fonts](fonts/README.md), which have their own licences. No external models, motion capture or sky pictures are included. If you add something from elsewhere, say where it came from and on what terms.
