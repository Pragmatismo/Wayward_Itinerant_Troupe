# Locust War

A Python desktop minigame about defending a crop with an occasionally thirsty,
occasionally distracted team of natural predators. Build a formation, place
helpers, and let the simulation decide what happens. The supplied animal,
locust, leaf, stalk, and water artwork lives alongside the game; supplementary
field and helper artwork is rendered locally. No network service is needed.

## Run

From the repository root, with Python 3.10 or newer:

```sh
python -m pip install -r minigames/LocustWar/requirements.txt
python -m minigames.LocustWar
```

The script launcher is equivalent:

```sh
python minigames/LocustWar/main.py
```

Pillow is the only third-party runtime dependency. The interface also requires
Tkinter, which is included with the usual Windows and macOS Python installers.
On Debian/Ubuntu, install the system package `python3-tk` if importing `tkinter`
fails. Run the game in a graphical desktop session.

For a reproducible demo calculation without a display:

```sh
python -m minigames.LocustWar --headless --rows 6 --cols 6 --locusts 120 --seed 42 --export battle.json
```

The headless command uses a built-in formation, prints the final result, and
optionally writes the configuration, outcome, and replay frames to JSON.
`--rows` and `--cols` accept 3–10, `--locusts` accepts 1–2000, and `--seed`
controls the random decisions. These options configure the headless demo;
use **Field settings** to configure the desktop game. Exported JSON is a data
artifact, not a loadable desktop replay. Headless demos do not award manure or
write a progression profile.

Use `--profile PATH` with either desktop launcher to keep a separate save:

```sh
python -m minigames.LocustWar --profile work/locust-war-profile.json
```

## Play

1. Choose **Campaign** for progressively harder stages, or **Sandbox** to choose
   the crop dimensions and number of incoming locusts. The default field has
   six rows and six columns of plants. **Field settings** accepts 3–10 rows and
   columns and 1–2000 sandbox locusts; campaign swarm sizes follow the stage.
   Set **Intermediate frames / turn** to 0–20 (default 5). **Replay resolution
   (× Fit)** accepts 0.5–4.0 and defaults to **2.0**: the saved full-board images
   use twice the Fit view's width and height. Applying settings clears the
   current formation; resolution changes apply to the next rendered replay.
2. Choose a predator and place it in one of the three deployment columns just
   left of the crop. The front column releases on turn 1, the middle on turn 5,
   and the rear on turn 10. Slots align with gaps between plant rows; there
   are no corner slots. Click a slot to place the selected animal. Spread
   units across the field's lanes, or use **Quick formation** for a starting
   defense within your budget. Right-click a placed piece to remove it.
3. Select water, a catapult, or a bird caller and click in the clear soil apron
   to the left of the plants. A matching apron on the right lets locusts approach
   before reaching the crop. Each battle has a deployment-supplies
   allowance: campaign starts at 240 supplies, while sandbox allows 2500.
   Permanent unlocks and upgrades use a separate currency, manure.
4. Press **Release the flock**. The game calculates the battle in the background while the
   field dispatch keeps you company. The replay is then rendered completely in
   advance, with a progress indicator. Predators make their own decisions; there
   are no combat commands during the battle.
5. Watch the completed replay, pause or restart it, cycle through 0.5×, 1×, 2×,
   4×, and 8× speed, or scrub directly to a frame. Inspect the final turn count and
   surviving plants. **Save replay** exports JSON. Use **Upgrade grove** to
   spend manure on the next formation. The report opens after playback and can
   also be opened at any time with **Report**.
6. Use **+ / −** or **Ctrl+scroll** over the field to zoom, **Fit** to show the
   entire plot, scrollbars to pan, or middle-drag the field. The zoom controls
   sit beside **Field settings** at the bottom of the left sidebar. Zoom, pan
   and window resize crop and scale the saved full-board images; they never
   render the battle again or change its timestamp. Plant composites also use
   2× supersampling for sharper leaf edges. Increase replay resolution before
   the next battle if you want more detail when zoomed in.
7. The completion report plots a cumulative line for **each animal**, with a
   distinct color for every species and poop/drinking icons at the event's turn
   and cumulative eaten count. All instances of one species share a color.
   Transient caller flypasts share a Starling curve; lasting reserves each get
   their own curve. Unlocked species also appear in the legend when not deployed.
   The percentage saved counts plants whose stalk is still standing, rather
   than remaining leaf health. At **40% / 60% / 80%** you earn **bronze / silver /
   gold**. Below 40%, only **Retry** is offered. A cleared swarm with at least a
   bronze medal also offers **Next field**. Retry preserves the field, seed and
   formation so you can adjust it.

The left sidebar lists **Predators** and **Field Apparatus** as aligned icon,
name and placement-price columns. Predator icons are 86 pixels and apparatus
icons are 54 pixels. Upgraded apparatus shows its current device name and a
matching tier-specific icon; level numbers are omitted from the sidebar and
placed devices. Placed apparatus is twice its previous size.

The wooden **Flock Fund** board shows the remaining percentage and current/total
funds. Wooden **Quick formation**, **Clear field** and **Release the flock**
controls sit beneath it. Campaign, Sandbox, Field settings and zoom controls
occupy the bottom of the sidebar. The level title is centered in the green
header; the map has no header, footer labels or bottom control strip.

Guinea Fowl and Chickens start unlocked. Ducks, Starlings, Meerkats, and Bearded
Dragons can be purchased in **Upgrade grove**. Permanent unlocks apply to both
modes; sandbox's larger supply budget does not unlock species automatically.

## The simulation

The engine uses seeded random decisions and discrete turns. Simulation and
rendering are separate: the full outcome is calculated before replay, and
replaying it cannot alter the result. Locusts arrive steadily from the right
until the configured swarm has entered. A battle resolves when all have been
eaten, or the simulation reaches its turn limit. Victory requires clearing the
swarm with at least 40% of plant stalks still standing. A cleared swarm below
40% is a defeat, as is reaching the turn limit with locusts remaining.
The score favors surviving plants, then fewer elapsed turns.

- Walking poultry, Meerkats and Bearded Dragons route around the central 50%
  of every standing plant (a circular core of radius 0.25 plant spacings).
  Starlings and Robin/Lark/Bat reserves fly directly across cores; Flying Dash
  and catapult launches are airborne too. Airborne ground units land outside
  cores. Destroyed stalks no longer block movement.
- Predators scan ahead using vision, choose a target using intelligence, move,
  then attack if in range. Single-target hunters pursue individual locusts;
  area hunters prefer dense clusters. All Meerkats share their sightings.
- Full animals retreat toward the left at a random angle for up to three turns,
  then spend a turn pooping. The poop marker fades and has no effect on plants.
- Each turn rolls a uniform thirst increase between 1 and 4 (default 2.5 ± 60%).
  Thirsty predators select a water source and stop to drink. Two natural sources
  are always available. Water
  apparatus and drinking upgrades reduce travel or drinking time.
- Each plant has 24 independently occupied leaves arranged in three offset
  rings. Leaves progress from fresh to bitten to almost eaten to removed. A
  locust must spend a full turn feeding before it damages its leaf, then move
  off before feeding again. Another locust can use a different leaf on the same
  plant. Once the leaves are gone, the stalk can be eaten too.
- A predator's top edge shows thirst; the bottom shows fullness. The side edges
  show special-ability charge. White is empty; stronger blue, green, and purple
  show increasing values.
- Idle animals can use nearby catapults. Bird callers can summon a flypast or a
  Robin, Lark, or Bat reserve that remains for the rest of the battle.

The revised role preset uses these seven base-stat modifiers, in this order:

| Species | Speed | Range | Intelligence | Consumption | Vision | Capacity | Thirst resistance |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Guinea Fowl | 3.5 | 4.5 | 4 | 2 | 3.5 | 6 | 3 |
| Chicken | 5 | 6 | 5 | 1 | 4 | 4 | 2 |
| Duck | 5 | 5 | 6 | 3 | 5 | 5 | 2 |
| Starling | 8 | 3 | 6 | 1 | 7 | 4 | 3 |
| Meerkat | 4 | 4.5 | 8 | 5 | 5 | 7 | 5 |
| Bearded Dragon | 2.5 | 5.5 | 5 | 9 | 5 | 9 | 9 |

Duck, Meerkat and Bearded Dragon attack-radius factors are 1.2, 1.15 and 1.4.
Ordinary Chicken and Starling attacks always eat at most one target, including
with Appetite, Eating Machine, temporary buffs or random stat variation. Robin
and Lark ordinary attacks share this limit. Named specials retain their explicit
quantities and chains. Flock Call and Mob can give each ally at most one extra
group activation in a turn; additional callers keep their charge when no ally
can join. Attacks retain their forward cones.

## Dev mode and balancing

Open **Field settings → Dev mode · Balance lab** for the balancing workspace.
It uses the game's planted field, including the current row/column settings,
soil, water sources, and normal icon sizes. One of every predator (including
Robin, Lark and Bat reserves), a locust, and all three helpers stand on the
field. Select a piece or use the creature selector, then choose a stat or
special. Movement paths, upgrade markers, vision circles and attack footprints
use the same plant spacing as gameplay; changing a stat never rescales the
field. A measuring bar spans one plant spacing. Areas extending beyond the
board are clipped at its edges, with a note when a radius covers the whole crop.
**All overlays** compares multiple species on this same scale.

Use **+ / −**, **Ctrl+scroll**, and **Fit** to inspect the field; scrollbars and
middle-drag pan it. The value panel below the field lists the color and exact
value for each upgrade tier, with roll bounds and ability details. Drag the
divider above that panel to give the field more space. The lab starts with
**14-point text**; **A− / A+** changes labels, controls, values and field captions
independently of field zoom. Tier previews show the base stats, three branch
tiers, then Eating Machine; special previews combine each special tier with
the matching stat branches. Units without permanent upgrades show their base
values only.

The editor exposes creature base stats and behaviors, conversion constants,
upgrade multipliers, special-ability values and individual apparatus tiers.
These controls include attack quantity and area, thirst, retreat and drinking
timing, locust movement and feeding, and reinforcement behavior. Randomizer
controls specify a symmetric percentage around the nominal value for each
action roll: **20%** means **80–120%**, while **0%** makes that value fixed.
Random decisions remain reproducible with the same battle seed and settings.
The diagram shows the nominal value and its possible range rather than rolling
a new value every time it redraws.

Use **Apply to game** to make edits available to future battles. A running
calculation or saved replay keeps the settings snapshot it started with;
exported replay JSON includes that snapshot. Save or load a JSON preset with
**Save preset** or **Load preset** to compare balancing experiments,
or choose **Reset defaults**. The sidebar's **Trial battle** tab contains
**Run trial**, which calculates a seeded battle on a
6 × 6 field with one of each of the nine predators and all three helper types,
with a 600-turn limit. Base trials disable specials; tiers I–III enable the
matching core and special upgrades, and Eating Machine maxes both. Reserves use
their own editable base stats without permanent upgrades. Trials leave rewards
and campaign progress unchanged. Applied settings are saved
separately beside the progression profile as `profile.balance.json` (or the
chosen profile filename with its suffix replaced by `.balance.json`); choosing
`--profile` gives that profile its own balancing settings. Editing, previewing
and running trials do not award manure or advance the campaign. Normal battles
retain the existing reward and victory rules.

## Automated balancing workbench

The [shared-training and role-preservation system](BALANCING_SYSTEM.md) is now
implemented in the game following approval. Its historical
[prototype comparison](balance_reports/role_system/README.md) investigates the
progression structure behind Chicken dominance. The
[live verification](balance_reports/live_system/README.md) rechecks 48 affordable
field solutions using the actual profile, disk reloads and current engine.

The completed [apparatus-free cone study](balance_reports/cone_study/README.md)
includes measured results, charts, a review-only stat preset and 12-field
progression proposal, plus 94 independently verified affordable solutions.
It identifies remaining Chicken dominance and blocked alternative purchase
paths. The approved role preset and twelve-field pressure table now form the
live defaults; the older reports remain historical records with source hashes.

In the Balance Lab, choose **Automated study**. It copies the current draft,
runs batches in a background worker and shows a report. Choose the campaign
length, number of seeds in each split and whether to compare numerical
proposals. **Cancel** stops the study cooperatively. Each run gets a separate
reports directory. No profile, reward, saved preset, stat default or campaign
curve is changed by a study. Review its reports before explicitly loading and
applying a candidate preset.

For larger reproducible experiments, use the display-free command:

```sh
python -m minigames.LocustWar.workbench --propose --levels 1-12 --seeds 11,23,37 --heldout-seeds 101,103,107 --output work/my-cone-study
```

New studies use shared training, capped ordinary attacks and the group-skill
limit. Their schema-3 reports identify the combat/economy ruleset. Historical
species-training workbench reports must be verified at their recorded source
revision. The separate `balance_system` experiment keeps an explicit uncapped
control for its historical comparisons. Recheck the promoted campaign witnesses:

```sh
python -m minigames.LocustWar.validate_live --output work/live-verification.json
```

Omitting `--balance` uses shipped defaults. Add `--balance PATH` to study a
saved preset, or `--candidate name=PATH` for additional candidate settings.
Existing report files are never overwritten. `--paths` selects `balanced`,
`specialist` and/or `unlock_rush`; `--formations` selects mixed,
species-focused and staggered formations. See `--help` for the full controls.

This first pass places **no field apparatus**. The two natural water sources
remain. Fast simulations use `Simulation(..., record_replay=False)` and retain
metrics without replay frames, visual effects or per-turn graph histories.
They use the same random decisions and combat rules as replay simulations.

Reports include campaign reach and blocked fields, crop stalk and leaf health,
locust pressure, kills per deployment point, attack effectiveness, and turns
spent searching, fetching water, drinking, retreating and pooping. Sequential
purchase paths start with 100 manure and earn only actual first-clear rewards;
they stop at an unsolved field. They never assume farming or free unlocks.
Training and held-out seeds are disjoint. Settings are frozen between those
splits; formation search on held-out fields is identified as solution
discovery, rather than a test of a frozen formation.

`report.md`, `report.json`, `runs.csv`, independent settings snapshots and
`verified_solutions.json` are written together. Retained solutions include the
exact seed, field configuration, deployment, upgrade state, costs and prior
economy ledger. They establish passability for those conditions; a failed
search does not establish impossibility, and untested seeds are not guaranteed.
The workbench's proposed curve and numerical candidates remain review-only.

To re-run every retained solution, including its preceding clears and purchase
history, use `python -m minigames.LocustWar.workbench --verify-report PATH/report.json`.
This verification command writes no files.

## Action and replay

Predator attacks use a **forward cone**, with an editable **full aperture of
45–90 degrees** (`creature.<kind>.attack_angle`, default 90). Ordinary bites,
area attacks, chains, dashes and offensive stun/interrupt abilities use this
rule. Chains check each next target against the current facing; moving sweeps
use the union of forward cones along their actual path. Vision, ally calls and
coordination retain their own ranges. The Balance Lab and replay effects draw
the same cone geometry as the simulation.

Every simulation turn is retained. Large battles compress individual snapshots
in memory rather than skipping turns; JSON export streams the full replay.
Playback draws five intermediate positions plus the turn endpoint by default.
The field setting changes only playback smoothness, never simulation decisions
or scores. Ground interpolation follows actual collision-free waypoints. Chain
attacks and dashes traverse their stops rapidly and leave trails which fade
from the origin.

After calculation, a worker renders **every complete full-board image**,
including the staging columns, both field aprons, intermediate positions and
the final fade, into an indexed temporary movie. The default raster is **2× the
Fit view's width and height**, regardless of the current zoom or scroll
position. **Replay resolution (× Fit)** in Field settings lets you test a
0.5–4.0 scale for the next replay.

The decoder crops and resizes these full-board pictures for the current view,
with decoded viewport packets kept in a bounded memory buffer. Tk displays one
composited picture; plant composition, effects, feeding badges, and snapshot
decompression run outside the playback path. Extra preparation time replaces
work during the action.

Seeking jumps directly to the indexed picture and prioritizes the most recent
scrub request. The monotonic playback clock preserves position across pauses
and speed changes; 0.5×, 1×, 2×, 4× and 8× use the same rendered movie. Display
updates run at up to 60 Hz, selecting the picture for the current playback time
at accelerated speeds. The default 1× rate is about 33 pictures per second.

Zooming, panning and resizing reuse the same rendered movie and playback
clock. Only the viewport's crop/scale and decoded packets change; no battle
images are rendered again. Stale decoded packets are discarded when the view
changes. **Back to formation** cancels preparation. Temporary movies and decode
buffers are removed when retrying, starting another field, or closing the game.

Eaten locusts immediately leave the live population. Their visual ghosts turn
red as they are eaten, then black and fade over subsequent turns. These ghosts
are never valid prey and never change the score. Translucent skill footprints
match the circle, semicircle or swept corridor used by the simulation; labels
identify the skill. Dash/corridor overlays reveal outward from the origin.
Water jets grow from the turret to the animal, hold their complete span for at
least one frame (including with zero intermediates), then disappear from the
turret end. Final effects finish fading before the report opens.

## Progression

Every eaten locust earns **1 manure**. A victory adds **2 manure per surviving
plant**. The profile starts with 100 manure. Rewatching or scrubbing a replay
never grants another reward: completed battle IDs are recorded in the save.
Rewards are saved when the calculation finishes; watching to the end of the
replay is optional.
Sandbox earns manure but does not advance the campaign. A victory at the current
campaign stage unlocks the next stage; later stages grow their swarm faster than
their deployment allowance. To keep calculations within the engine's supported
limits, campaign fields stop growing at 10×10, deployment supplies cap at 1400,
and swarms cap at 10,000 locusts. Arrival pressure continues rising after the
swarm-count cap, up to 60 locusts per turn. Stage numbers continue after the
final challenge limits are reached at stage 137; later stages repeat that
difficulty.

**Upgrade grove → Flock training** has three shared stat channels. Buy a tier
once and every current and future unlock inherits it; changing species does
not require paying for the same core training again. The opening twelve fields
use the reviewed pressure table: 240–350 deployment points, 100–650 locusts,
and arrivals rising from 3 to 18 per turn. The first eight fields have retained
passing witnesses on two purchase priorities and three seeds, including two
held-out seeds. Later stages extrapolate the curve and are not verified clears.

| Channel | Affected stats | Tier multipliers | Tier costs |
| --- | --- | --- | --- |
| Speed | Speed and range | ×1.2, ×1.45, ×1.75 | 35, 75, 150 manure |
| Appetite | Consumption and capacity (ordinary single-target limits still apply) | ×1.2, ×1.45, ×1.75 | 35, 75, 150 manure |
| Awareness | Intelligence and vision | ×1.2, ×1.45, ×1.75 | 35, 75, 150 manure |

These multipliers replace the preceding tier rather than compounding with it.
After all three channels reach tier 3, **Eating Machine** costs 450 manure and
applies a shared ×1.25 boost to all stats. **Species mastery** stays personal:
poop and drink-speed upgrades each have two tiers costing
40 and 90 manure. Every named special has three tiers costing 65, 125, and 220
manure; a special's first tier unlocks it.

Version-one saves are migrated automatically. The highest purchased tier in
each core branch becomes the flock tier; a purchased capstone is preserved.
Duplicate core/capstone spending is refunded at its original prices. Unlocks,
campaign progress, rewards, specials, recovery and helper upgrades are retained.
The exact old save is backed up beside the profile as
`profile.json.pre-shared-training-<timestamp>` before migration is saved.
Loading a migrated save again does not refund twice. Saved custom balance
presets remain in use; use the Balance Lab to inspect or restore the new defaults.

**Field settings → Start new game** is available during planning or replay.
After confirmation it clears campaign progress, manure, unlocks, all training,
species mastery, helper upgrades, balance tweaks, placements and replay state.
It returns to campaign field 1 with 100 manure, Guinea Fowl and Chicken, no
upgrades, five intermediate frames per turn and 2× Fit replay resolution.
Both the reset profile and default preset must save successfully before the
session resets; a failed second write restores the previous profile.

- **Guinea Fowl:** Running Peck, Flock Call, Screech.
- **Chicken:** Scratch Storm, Peck Combo, Wing Flurry.
- **Duck:** Bill Sweep, Flying Dash.
- **Starling:** Dive Frenzy, Murmuration.
- **Meerkat:** Sentry Stance, Mob.
- **Bearded Dragon:** Dash, Tongue Snap, Sun Bake.

Water upgrades progress through dish, hanging bowl, fountain, water turret, and
mobile robo turret. Catapults progress from a quarter-field spring board to a
full-field cannon, gaining group targeting and accuracy. Bird callers have ten
levels, alternating low and medium chances for larger flypasts before unlocking
multidirectional blitzes. Caller levels also improve lasting-reserve chances.
Apparatus upgrades cost 50 multiplied by the current level.

The profile is written atomically in the platform's user-data directory:

- Linux: `$XDG_DATA_HOME/locust-war/profile.json`, normally
  `~/.local/share/locust-war/profile.json`.
- macOS: `~/Library/Application Support/locust-war/profile.json`.
- Windows: `%LOCALAPPDATA%/locust-war/profile.json`.

A malformed profile is copied to a neighboring `.corrupt-<timestamp>` file
before defaults are used. Tests supply temporary paths and never use your real
profile.

## Test

From the repository root:

```sh
python -m unittest discover -s minigames/LocustWar/tests -v
```

The simulation, progression, economy, and balancing model are independent of
Tkinter and can be tested without opening a window. The native desktop smoke test additionally
checks cached playback, rapid seeking, speed changes, full-board zoom/pan/resize,
sidebar layout, reports, image retention and retry controls when a graphical
`DISPLAY` is available. The balance-lab desktop test checks editing, persistence,
scrolled diagram selection and trial isolation. Desktop tests are skipped
without a display.

## Source map

- `catalog.py`: species, exact base modifiers, apparatus, and ability labels.
- `balance.py`: validated tuning registry, upgrade formulas, seeded value variation,
  previews and JSON presets.
- `dev_mode.py` and `dev_visuals.py`: balancing editor and board diagrams.
- `simulation.py`: seeded turns, action footprints, per-animal telemetry and snapshots.
- `navigation.py`: ground paths around standing plant cores.
- `replay.py`: intermediate positions, thread-safe compressed turn storage and streaming export.
- `render_cache.py`: full-board rasterization, viewport crop/scale decoding,
  indexed temporary movies, decoded read-ahead and playback clock.
- `report.py`: cumulative charts, event markers and completion medals.
- `progression.py`: campaign scaling, upgrade purchases, and atomic JSON saves.
- `art.py`: supplied-icon loading, plant layers, helpers, and field rendering.
- `ui.py`: desktop interface, setup, background calculation, and replay.
- `main.py` and `__main__.py`: desktop and headless launchers.
- `tests/`: headless regression tests.

Original PNGs are retained in this folder. Supplementary icons, ground texture
and translucent action overlays are generated by the renderer.
