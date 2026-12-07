# Jim Damnd’s Battering Ram 2

**Arcade Mode** is an endless raid through six kinds of country. **Timed** gives you 30 seconds to reach the first barrier. **Destruction** lets you raid without a timer. A broken ram ends either run. Both start with the stock ram and let you fit equipment while driving.

**Queen’s Revenge** is the six-valley campaign. Each valley has five stages, a throne to smash and its own honour from the Queen. Gold, rank and workshop purchases carry between campaign runs.

### Play

Extract the complete folder. On **64-bit x86 Linux with CPython 3.12**, including Linux Mint 22, the included Pygame Community Edition runtime lets you start offline.

```sh
python3 play.py
```

On another desktop platform with Python 3.10 or newer, install Pygame CE into your Python environment and launch the same file.

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python play.py
```

On Windows, activate the environment with `.venv\Scripts\activate` and use `python play.py`. The resizable window opens at up to 2304 × 1440, scaled to fit your desktop. Sound switches off automatically on systems without an available audio device.

| Control | Action |
| --- | --- |
| V at the title | Open Queen’s Revenge |
| ←/→ and Enter on the summit | Choose a valley, inspect its route, then ride out. You can also click a castle |
| H on the summit | Open the keep’s ram workshop and medal cabinet |
| 1 / 2 / 3 / 4 on the bench | Choose head, shaft, bearers or riders |
| ↑ / ↓ and Enter while fitting | Preview the choices and buy or fit the selected piece |
| 1 / 2 / 3 in Riders | Choose the fore, middle or rear berth behind Jim |
| C on the bench | Open the medal cabinet. Hover or click an earned medal, or select it with the arrow keys |
| Enter at the title | Launch the selected title button (Timed is selected initially) |
| W or ↑ | Ask the bearers to push |
| S or ↓ | Brake, then reverse when the carriage stops |
| A/D or ←/→ | Steer the front axle |
| Q / E while driving | Hold the left / right wheel lock for a sharp skidding turn |
| Tap Space | Spend Hazzar for a surge. Hold S or ↓ for a reverse jolt. Hold Q or E to throw the ram into a pivot |
| B or Return | Throw straight ahead. Jim carries stones in campaign and test drives. In Arcade, use the item shown at bottom centre |
| Either Shift | Lift feet. Hold to turn the nose into the slide, then release |
| Either Ctrl | Plant feet. Pull the slide towards the nose at a small speed cost. Takes priority over Shift |
| − / + | Adjust chase distance |
| P or Esc | Pause or resume |
| F9 / M | Restart the run / toggle sound |
| F1 / F2 | Controls at the title or driving guide during a run / Handling settings |

A successful Hazzar shout flashes the Hazzar bar gold and gives half a second of protection against spikes and blades. Enemy attacks still deal damage. Score 300 points from destruction within 1.75 seconds and the crew shouts “FOR THE QUEEN!”, pushing straight ahead for a random half-second to a second and a half. This push is free and adds to your existing skid.

Campaign valleys and Arcade districts have banked sides. Skim one to carve while carrying speed along the valley. A square approach climbs higher and turns you back downhill. Hold forward to let the runners pump the descent, or lock a wheel with Q/E to choose a tighter pivot. The stage barriers still span both banks.

### Tuning the ram

Press **F2** to pause and open **Settings → Handling**. Use the category arrows to browse the settings. Click a number and type an exact value, or use the −/+ buttons. Return confirms a typed value. Esc or F2 resumes the same session. Values persist between launches and combine with your equipped parts. Factory defaults restores the published handling; Experiment gives forward drive 25% more force, adds 15% to the launch bonus and increases Ctrl correction and response by 30%.

From the title settings, **Test drive · Harebell Ford** starts a stock carriage without defenders or a timer. F9 repeats the course and Esc returns to tuning. Arcade runs driven with adjusted values earn a place on the **Custom handling** scoreboard for their mode.

### Playing Arcade

The top-right multiplier starts at **×1**. Each district where you smash enough before crossing its gate raises it by one. A miss sends it back to ×1 and the run continues. The target uses the base destruction score, starting at 450 and rising by 100 per district to a maximum of 3,450. Destruction and pickups both earn multiplied score. Crossing the gate settles the district once.

Brass hexagons install a better head, shaft, bearer team or rider as soon as the carriage reaches them. The first roadside fitting hires a stone thrower. Ransack a barn or district storehouse and break its strongbox to uncover a second fitting. The visible carriage, its mass, pulling power and mounted weapons change during the run. Repeated fittings progress through the equipment for that slot. A pickup for a fully equipped slot pays a spare-parts bonus. Each fitting preserves or improves the ram’s existing capabilities, and its new part name appears between the two meters.

Round badges last for a few seconds. **Wild Gallop** gives a kick and doubles pulling pace, **Giant’s Grip** multiplies impact strength, **Unbreakable** protects the hull and **Wallbreaker** destroys anything the carriage touches. **Blast Arrows** burst across a group of targets and **Arrow Storm** increases firing cadence. An archer rides along for either weapon bonus if the ram needs one. A green hammer repairs a quarter of the hull. Food and ale still refill Hazzar.

Look for diamond-shaped throwing-item badges on the cart road. A rock strikes one target, a bomb blasts nearby pieces, and a rocket travels furthest and hits hardest. Jim holds one shot. A stronger pickup leaves his old item on the road, and he rides past equal or weaker ones.

Follow the cart road for the quickest gate or take the side road into a yard or castle for a bigger score. Every fourth district contains a citadel through district 20. Beyond that, citadels appear more often, with additional fortified gun yards and glossy tar pits beside the road. Pitch catches the wheels and slows the ram to a crawl until you steer clear. Late fortification strength roughly doubles every ten districts, until the extra masonry multiplier reaches 16×. Masonry then grows more gradually, while gates retain a 3× cap on the extra strength. Its throne lies beyond the gatehouses and defenders. Gold piles, treasury chests, masonry and thrones count towards the local arcade table. A smashed throne adds at least 2,400 points. Fireworks burst along the screen edges, several wall bays in that castle collapse, and Hazzar refills. The Queen grants one random permanent fitting for the rest of the run. Once all four categories are fully equipped, each further throne adds striking power or hull capacity. You can carry on driving through the salute. In Timed, crossing a broken boundary adds time, up to a 44-second reserve. Crossing a cleared gate twice pays once.

**Timed** and **Destruction** have separate local high-score tables. The end screen gives your position across all completed runs, including positions outside the eight shown under **Settings → High scores**. Earlier entries take precedence on equal scores. A top-three finish earns a rosette and a short fanfare.

**Settings** also stores sound and volume, primary and alternate driving keys and HUD text size. Under **Campaign**, clearing Queen’s Revenge requires a second selection and resets its treasury, fittings, ranks and medals. Arcade scores, custom maps and preferences survive a campaign reset.

The soundtrack shuffles across menus and runs. In **Settings → Sound**, adjust **Music volume** and tick any combination of **Normal**, **Odd** and **Music with swear words**. Clearing all three silences the soundtrack while effects and crew sounds keep their own levels. All categories start enabled, with music at 40%. To add songs, put normal tracks in `assets/music/`, odd tracks in `assets/music/odd/` and explicit tracks in `assets/music/swears/`. The game scans these folders and their subfolders at startup.

For a repeatable course, launch `python3 play.py --arcade timed --seed 6` or `python3 play.py --arcade destruction --seed 6`. Starting a new run from the title or results screen draws a fresh seed.

### How the endless valley is built

Each district is 112 metres wide and 160 metres long. A seed determines its road junctions, side roads, country, settlements, defended sites, loot and defenders. The road crossing at a boundary is shared by both districts. The generator reserves space for the stronghold, roadside defences and farms before scattering smaller props. Each region fields its own melee and ranged specialists, a manned lookout, a mantlet and a marked trap. Lone traps start on the verge. Later districts add crossfire, guarded approaches to valuables and more trap emplacements. The cart road always has a line past the traps. Castle detours follow the actual entrances and throne rooms of the six authored keep assemblies. The main road skirts each keep. Later districts muster more defenders and tougher walls, and their archers reload faster.

The opening district is assembled before the first driving tick. A worker builds, paints and spatially indexes the next three districts, and decodes their scenery ahead of the camera. The driving thread collects finished districts without waiting on the builder. The previous district stays within driving reach as you cross a gate. Older districts retire as the run advances. The generator, streaming and renderer live in `ramraid/arcade_map.py`, `ramraid/arcade.py` and `ramraid/arcade_ground.py`.

### The ram workshop

Choose **Queen’s Revenge**, then click the fortress on the summit or press **H**. You can also launch directly with `python3 play.py --workbench`. Click a part of the diagram or its nameplate. Previewing a fitting shows its voxel model on the carriage and compares the whole ram’s weight, road speed, acceleration, impact, hull and armour. Confirm the price to buy it. Owned fittings and off-duty riders can be fitted again for free.

| Fitting | What changes |
| --- | --- |
| Head | Five choices run from the stock Bronze Ram to the Queen’s Maul. Head impact applies to nose strikes. The lighter Falcon’s Beak trades some striking power for speed compared with the Fist of Fury. |
| Shaft | Five beams set how much damage the ram can take. Laminated Ash is light, Thick Oak has more hull, and the royal workshops offer stronger timbers as Jim rises in rank. |
| Bearers | Four people push each carriage. Six crews have different pulling force, pace and arrow protection. Leather Runners are quick, Brigandine Porters absorb more arrow damage, and the Queen’s Vanguard pairs armour with a fast pace at a premium. |
| Riders | Jim always rides up front. Fill any of the three berths behind him, mix crew types or leave seats empty. Stone Throwers and Longbow Archers can be hired at Squire rank. Fire Archers arrive at Knight and a rear-mounted Trebuchet Crew at Banneret. |

Each part and passenger adds to the moving mass. At the same speed, a heavier ram carries more momentum into obstacles. The extra weight also takes longer to accelerate and lowers the speed the crew can sustain. Bench figures assume a level road. Terrain and roadside boons change performance during a run. Ordinary steering, acceleration and top speed work at any Hazzar level.

Riders pick the nearest defender in range, including one alongside the carriage. When there is no defender in reach, they fire at structures ahead. Fire arrows keep burning wood, straw and foliage. Trebuchet boulders can break several nearby pieces in one strike. In the campaign the crew can soften a throne and Jim lands the finishing blow. In Arcade a mounted rider can also claim the throne. A slow ram hit sends people tumbling, bouncing and fleeing. A fast hit can throw them right out of the chase view.

Each newly conquered valley earns Jim a promotion. Replaying valleys earns more gold. Buying a fitting spends the treasury balance and saves the purchase and equipped part together. Existing campaign purses, best scores and conquests carry forward. New campaigns start with empty medal hooks. Hover over an earned honour or select it to read the award. Arcade runs and map-editor test drives begin with the stock carriage.

### Riding the valleys

Pick **Queen’s Revenge** on the title screen, or launch directly with `python3 play.py --campaign`. Choose any of the six gatehouses. The Crown Tithe and Harebell Ford suit the starting ram. The Queen grants an audience on your first visit and again when you return to the summit after each new conquest. Each gatehouse shows your best destruction medal for each of its five stages. Bronze marks a stage where you met its destruction target. Silver, Gold and the orange Chrysanthemum crest reward more thorough raids. Existing stage ticks count as Bronze. Each new attempt starts at the bottom of the valley with full ram health.

| Stage | The Crown Tithe · Weak | Harebell Ford · Modest |
| --- | --- | --- |
| 1 | **Stookfield Common**. Cut fences through barley, pumpkins and orchard pig folds. | **Willow Pastures**. Pass flax beds, geese and timber farmyards. |
| 2 | **Cider Tithe**. Press yards supply the crew. The exchange holds the tithe money. | **Millrace Crossing**. Cross the millstream by plank bridge or take the shallows. |
| 3 | **Bailiff’s Hundred**. Break timber tolls among granaries and guarded stores. | **The Ferry Market**. Fishmongers, ropewalks and drying sheds line the quay. |
| 4 | **The Inner Levy**. Bow towers cover gates and limestone choke points. | **Sluice Ward**. Cross the second stream and find a line through the river works. |
| 5 | **Golden Sheaf Keep**. Break the south gate and follow the red runner to the throne. | **Heron Hall**. Break the eastern gate and swing left into the blue-carpeted throne room. |

| Upper valley | Stages leading to the castle | Castle assault |
| --- | --- | --- |
| **Briar March · Stout** | Hazel Commons → The Honey Ride → Sawyers’ Hundred → The Deer Pale | **Hartwood Lodge** has two timber courts. Take the stag gate between the watchtowers and aim for the antler throne. |
| **Iron Hollow · Strong** | Slate Pastures → The Tramway → Riveters’ Row → The Chain Ward | **Ironfast Foundry** has three slate-and-iron wards. The middle winch gate sits east of the outer entrance. |
| **Ember Vale · Fierce** | Sunflax Terraces → The Potters’ Road → Glazewright Market → The Furnace Ward | **Cinder Crown** has a projecting barbican and three brick courts. Follow the copper doors past the kilns. |
| **Blackthorn Pass · Mighty** | Frostflower Moor → The Passing Bells → Pilgrims’ Watch → The Violet March | **Winterthorn Citadel** has four concentric wards. The portcullises zigzag across the approach to the rose throne. |

A continuous fence or wall marks each of the first four stage exits. Pick a spot anywhere across the valley, break a section and drive through the hole. Gate leaves on the cart road and side approaches generally take less work than masonry. Riders can open a gap ahead of you. The next clock starts and the previous stage’s destruction grade is recorded when the carriage crosses the opening. Each breach carries forward up to three spare seconds. The fifth stage ends when the ram strikes and destroys the throne.

Campaign uses the same multiplier. A Bronze or better destruction medal raises it for the next stage. Each medal is settled at the first crossing of its broken barrier, or when the castle throne falls. Even a run with missed medals can conquer the castle. Passing a new barrier still qualifies for the lower tax, even if you missed the medal. The multiplier applies to score. The Queen taxes the actual coins you bring home.

Each castle has its own honour. The Golden Apple and Silver Horseshoe hang alongside the Bronze Antler, Iron Cog, Ember Star and Sable Rose. Each first conquest promotes Jim one rank. Taking all six castles earns the rank of Duke and unlocks **Enemies** on the title screen. That campaign currently displays a coming-soon notice.

Driving through a fence, house, gate or castle wall costs momentum. Hull damage comes from enemy arrows, crossbow bolts, fire arrows, an armed defender’s lunge, or contact with marked spikes and spinning blades. Watch for the charge direction on the ground. Intact walls can intercept shots, and smashing the support beneath a lookout dislodges its shooter. If health reaches zero or the bell rings, the carriage shatters and Jim, the four bearers and any hired riders run home. The treasury banks the gold left after tax, including on retreats and losses. The Queen takes 25% when you clear a new stage or conquer a new castle, 75% when you make no new progress, and 90% in a previously conquered valley. The treasury rounds the payout down to whole gold. Treasury, equipment, stage medals, high scores and honours are saved in `campaign.sqlite3` alongside existing local saves.

| Roadside boon | Effect | Duration |
| --- | --- | --- |
| Winged Boot | Raises available crew thrust and the drive speed ceiling by 35% | 7 seconds |
| Bull’s Horn | Each impact delivers 1.7× its usual breaking work | 8 seconds |
| Queen’s Aegis | Absorbs 68% of incoming ram damage | 8 seconds |

Drive over the coloured plinth to collect a boon. Collecting the same boon again refreshes its timer. Different boons can run together. Apples, ale and grain replenish Hazzar by 6, 12 and 8 points respectively. Workshop fittings carry over to each new campaign attempt.

**Hazzar.** A run starts with four full shouts. Tap Space to spend a quarter of the bar. Both crews push along the ram’s current heading, adding to its momentum even while it is sliding sideways. Hold S or ↓ for a backwards jolt. With Q or E held, the free side pushes and swings the carriage around the locked side. Locking both sides keeps your charge. A partly filled last quarter gives a proportionally smaller shove. Dispersing defenders adds three points. Only a shout spends Hazzar.

**Reading the HUD.** The outlined score and gold sit at upper left, with the clock in the centre. Health is green above half, orange down to a quarter, then red. Below 5% the rim and track pulse red. The turquoise Hazzar bar is marked in quarters. A newly entered campaign stage shows its name between the bars for three seconds, then fades. Arcade converts gold into points. Destruction hides the clock. The map editor has its own navigation map.

**Turning a loaded ram.** Hold Q to lock the left wheels and pull the tiller left. E locks the right side. The free side keeps rolling, so the carriage rotates before its direction of travel catches up. Release early and give the outer wheels room to regain grip. Hold both keys to brake on both sides. If the ram wedges against masonry, reverse into the courtyard for another run-up.

### Outskirts editor course

Open the original Outskirts layout with `python3 play.py --drive`, or test it from the map editor. Hold W straight from the starting line. The road bends away, but you have enough run-up to burst through the threshing barn. Watch the centre roof bay drop. Once through, steer right and hold E briefly to swing the tail out towards the cart track. Reverse and take a run-up if you wedge a wheel against something solid.

**Scoring.** Break objects, gather spoils and chain substantial hits within two seconds. Crates and apple trees release apples. Barrels and sacks supply beer and grain. Bring the bearers close to gather them. Food replenishes Hazzar and gives a brief push. Copper-coloured toll chests each scatter five coin piles worth four gold apiece. Archers shoot towards your predicted position. Dispersing defenders restores a little morale. Each second left at the finish earns twelve extra points. Finished runs save the highest score and the fastest time per layout. Workshop test drives keep separate from those records.

### Map workshop

Press **E** at the title. Choose **Assemblies** for whole barns, houses, granaries, orchards, wheat fields, kitchen gardens, sheepfolds, hayricks and checkpoints. The campaign adds 22 more stamps, including pig folds, threshing yards, the watermill and post mill, ferry markets, bow towers and both complete keeps. The four upper valleys add another 32 stamps, including a sawyers’ camp, winding pit, kiln pottery, bell shrine, regional halls, watch posts and complete castles. Each valley also has a placeable road picket and a staffed sentry gallery. The regional defence groups contain their individual troops, traps and structures. The ghost follows the cursor at the placement scale.

| Control | Action |
| --- | --- |
| WASD / arrows, Shift | Pan the view, hold Shift to pan faster |
| Click the small map | Jump along the course |
| Tab / Shift+Tab | Next / previous group |
| Mouse wheel or [ / ] | Cycle the pieces in a group |
| R / G | Rotate 90° / cycle the 0.5, 1, 2 and 4 m grids |
| Left click / right click | Place a stamp / lift the stamp under the pointer |
| Z | Undo the last placement, removal or layout change |
| Ctrl+N | Start an empty placement layout on the same terrain |
| Ctrl+S | Save the active custom layout |
| Ctrl+Shift+S / Ctrl+O | Save a named copy / open a named copy |
| F5 | Test the draft immediately |
| Pause → Map workshop | Return to the same draft |

**C** on the title screen plays your last saved custom course for a record. Named copies are ordinary JSON files you can share. On Linux the default save directory is `~/.local/share/jim-damnds-ram/`. Named courses are under `courses/`; the latest layout is `custom-course.json`. Set `RAMRAID_DATA` to choose another directory. To play a shared file, run `python3 play.py --map /path/to/course.json --drive`.

### Voxel kit and destruction

Open **VALLEY-DEFENCES.png** for the 30 regional guard, trap and fieldwork models. **HIGHLAND-ATLAS.png** shows the four upper castles, all 72 regional voxel models, their strength values and their gate fractures. **CAMPAIGN-ATLAS.png** covers the 79 additions from the lower valleys. **ASSET-REFERENCE.png** covers the original kit. Including the 22 workshop components, the game ships with 253 editable model families and their animation poses in `assets/vox/`. The native assets are single-model MagicaVoxel .vox files. One voxel is 10 cm. Local +Y points forward, +Z points up. The game uses pre-lit sprites at a fixed 47° elevation, 64 ram headings and four running poses. The physical heading changes continuously.

| File | What to edit |
| --- | --- |
| `assets/vox/*.vox` | Geometry and colours of an individual piece |
| `assets/catalog.json` | Pivot, footprint, strength in game kJ, points, material, drops and art poses |
| `assets/prefabs.json` | Assemblies of pieces, local offsets, heights, rotations, named supports and floors |
| Six campaign files in `maps/` | Stage names, boundary materials and gates, stage clocks, terrain, placement stamps and the house throne |
| `maps/outskirts.json` | Placed assemblies, roads, fields, river crossings, districts, start, finish and time limit |
| `assets/equipment.json` | Fitting prices, rank requirements, weights, head impact, shaft hull, crew performance and rider attacks |
| `ramraid/physics.py` | Mass, axle geometry, tyre grip, rolling resistance and crew push |
| `ramraid/game.py` | Impacts, fractures, pickups and scoring |
| `ramraid/defence.py` | Enemy attack timing, shot paths and cover |

Every structural bay is an independent object. Barn doors cost 4 game kJ to break, a timber wall 10, a split-rail fence 1.8 and a drystone span 24. A collision uses the velocity **into the contact face**, including the carriage’s angular velocity and the effective mass at that contact. A corner hit can turn the carriage. The work spent breaking an object comes out of the impact. A weaker hit can chip a piece and leave it standing with less strength. The driving model runs at 120 fixed steps per simulated second, and uses the mass of the equipped carriage.

The fractured chunks are cut from each original voxel model. Fresh cut faces take lighter colours from its palette. Chips fly off during partial damage, then the remaining fragments tumble, bounce and settle when the piece breaks. Roof bays follow their named supports. Smashing a central entrance removes its collision footprint immediately and drops its own roof bay, exposing the interior and the rear wall. Ground rubble preserves the path you drove. Dynamic rubble is cosmetic after detachment.

### Make your own pieces

1. Edit a model in a voxel editor and save it under the same name in `assets/vox/`.
2. Keep the pivot in the matching `poses` entry in `catalog.json`. Its `origin` is the location, in voxels, of the stored grid’s minimum corner relative to the gameplay pivot. Set `footprint` in metres.
3. Run the sprite baker for the assets you changed. It rebuilds the intact views, shadows, damaged views and source-derived fragments together. The art tools use NumPy, Pillow and a C++17 compiler named `c++` on Linux. The game itself uses the supplied atlases.

```sh
python -m pip install -r tools/requirements-art.txt
python tools/bake_sprites.py barn_wall barn_doors
```

For a new piece, copy a similar catalogue record, give it a unique ID and .vox path, set its footprint and strength, then bake its ID. The map editor picks up the catalogue on the next launch. Edit all pose files when changing an animated actor. The procedural originals live in `tools/make_models.py` and `tools/make_campaign_models.py`. The latter rebuilds the campaign .vox sources and their catalogue entries. `tools/make_valleys.py` authors the two farm valleys. `tools/make_highlands.py` authors the four upper valleys, court plans and regional assemblies. `tools/make_highland_models.py` creates their voxel sources and catalogue entries. Its `--bake` option also regenerates those sprites and fractures. For hand-edited .vox art use the sprite baker directly. `tools/highland_atlas.py` draws the printable upper valley reference from the game art. Run the sprite baker after changing voxel geometry. Run the ground baker when changing a road, crossing or paved yard.

Run `python tools/make_defences.py --bake` to regenerate the six defence kits, their pickets, galleries and castle garrisons. `python tools/defence_atlas.py` rebuilds the illustrated reference. The editable mapping between regions and asset IDs is in `ramraid/defence_sets.py`.

The ram fittings have their own source generator in `tools/make_workshop.py`. To keep your hand-edited `rig_*.vox` pieces and update both the bench close-up and chase views, run `python tools/make_workshop.py --bake-only`. Running it without that flag regenerates the workshop geometry from the procedural designs first.

A reusable assembly contains a `members` list. Each member has a piece ID and local metre coordinates. Angles are clockwise degrees, in quarter turns for scenery. Here is a two-piece assembly with a roof that falls when its supporting wall breaks.

```json
{
  "name": "Test bay",
  "members": [
    {"piece": "barn_wall", "x": 0, "y": -4, "id": "front"},
    {"piece": "barn_roof", "x": 0, "y": 0, "z": 3.25, "supports": ["front"]}
  ]
}
```

Add the assembly under a unique key in `assets/prefabs.json`. That key becomes a stamp in **Assemblies**. Separately stamped roof bays look for matching walls along their eaves. Castle turrets, gate parapets, mill sails and lookout hoods can also attach to a matching support. In the supplied keeps each door, wall bay, tower, cap, throne and interior furnishing is an individual piece. The existing barn shows a complete layout with interior stores, gables and a roof lantern.

In a campaign map, the first four stages each have a `barrier` record. Set `target` to the road crossing in metres. Set `wall`, `gate` and `alternate` to four-metre panel IDs, and put the desired gate X coordinates in `gates`. The builder aligns the bays with the crossing and extends them to both map edges. An optional `gate_wing` sets the panels immediately either side of the road gate. The stage clock, impact damage and editor map all use these same pieces.

For a different landscape, copy the course JSON, give its `terrain` field a unique name, edit road control points, dimensions, fields and finish, then run `python tools/bake_ground.py maps/your-course.json`. The same road curves drive the ground art and surface grip. Edited placements on the existing terrain work immediately. Wheel tracks, removable structures and chunk debris are created during play.

### Checks and engine boundary

```sh
python -m unittest discover -s tests -v
```

The checks drive all six valleys from spawn through the throne, including both farm routes on the stock ram with and without boons. They verify continuous coverage across all 24 boundaries, real breaches at both banks and the road, local damage from riders, independent gatehouse collapse and all six honours. They also exercise failure and retreat, gold across retries and independent saves, checkpoint order, mirrored wheel-lock dynamics, both castle and barn breaches, and the finite Outskirts test course. The Hazzar checks cover taps between frames, reverse and one-sided impulses, reserve pickups, health colours and stage-title fading. The workshop checks cover old saves, simultaneous purchases, switching and rehiring crew, rank gates, live handling changes, projectile damage and enemy knockback. A menu test buys through the keep and takes the fitted carriage onto the course. Gameplay state, course data and physical units live outside the Pygame renderer. The .vox files, placement layouts and strength tables can be reused when integrating the minigame into Wayward.

Arcade checks cover seeded road joins, full-width gates, storage coffers, fitting changes at speed, real weapon effects, the rolling district buffer and both end conditions. They also drive the new title and settings screens, test independent score tables and ties, and verify that clearing the campaign preserves arcade data.

Bundled font notices are in `assets/fonts/LICENSE.txt`. The Linux playback dependency is Pygame Community Edition 2.5.8, with its distribution files and notices under `runtime/`.

Defence checks exercise hostile damage, safe breaches, dodging charges, shot interception and the loss of a lookout. They verify monotonic fitting progression, the throne reward at full equipment, the extent of the castle collapse and the position of armed traps along the cart road.
