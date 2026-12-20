# Sunward • playable sandbox

Open this folder's project.godot in Godot and press F5. Keep the checkout together with assets_3d at the repository root. From the root you can also run

```sh
godot --path minigames/Sunward
```

Tested headlessly with Godot 4.8. This is a development project that reads the live maps, library, characters and animation files. It has no separate conversion step. The project does not write to your maps.

## Try customer service

Open **F2 → Customer service**. Press **+ Bartender**, then **Test order** under Bar counters. The test adds a thirsty guest near a free section and moves the camera there. Try **+ Waiter** and the second **Test order** for a hot meal. The panel shows the active requests and remaining waiting time. Click **Find** to see the customer.

| Mode | Behaviour |
|---|---|
| Self-service | Customers collect their own items. Vending machines always work this way. |
| Staffed | Bar default. Customers wait up to 35 simulation seconds for a worker to arrive. A missed order leaves the need active. NPCs try other sources for the next 45 seconds. |
| Optional staff | Bain-marie default. Customers serve themselves immediately if nobody is on duty, or after 10 simulation seconds if a worker cannot reach them. |

An animated handoff that has already started can finish after the deadline. Staff service gives a temporary +3 mood bonus. Missing a staffed order gives −3 instead. These effects last 90 simulation seconds. Each section handles one customer at a time. Multiple sections can accept orders together. Use the panel to override all counters of a type for this session, or select individual counters in the map editor for a permanent change. Changing the override cancels pending requests of that type.

* **As a customer**, press **E** near the counter or click it to order. Press **U** to drink your pint, sit at a bar stool and choose **Drink pint**, or use **I → Eat** with the meal in hand. You can cancel while waiting with **Esc**. NPC customers look for a nearby seat and consume the item before clearing their need.
* **As a worker**, take control of Brian, a bartender or a waiter. Press **E** and select **Serve** when a request arrives, or use the service panel. Your character walks over and performs the serving action. **Prepare directly** in the E menu uses the original animation for your own inventory.
* **To experiment**, change the counter rules in `behaviour.json`. Each rule specifies the worker group, customer side, item, prop, need and default mode. The actions come from the services list. A bain-marie must be in Breakfast or Dinner state. Staff favour short movements between serving points and can still take breaks for their own needs.

NPCs walking to a food or drink station leave it available until the final approach. Guests who arrive to find it busy can switch once to a nearby free station of the same type serving the same need. Otherwise they wait in arrival order, stepping back from the serving position. **F2 → Traffic diagnostics** shows queued guests. Run `godot --headless --fixed-fps 60 -- --check --buffet` for the single-table and alternate-table checks.

Run `godot --headless --fixed-fps 60 -- --check --service` for both roles, fallback, cancellation and travel. Use `--service-demo` in place of `--service` for the two sandbox demonstrations with normal spawns.

## Try a mixed crowd

1. Open **F2 → Spawn & inspect**. Select a Studio group, choose a role and press **+1**, **+5** or **+10**. Use **Place** to click a starting location. Auto uses the personal wardrobe for guests and a role outfit for staff. Characters without wardrobe data fall back to role clothing.
2. Choose a Unique entry to add one saved person. If they are already present, select them in the inspector and use **Assign selected role and outfit**. Reassignment keeps the body, temperament, needs and history. Returning to a guest role restores their personal outfit.
3. Press **Hunger**, **Thirst** or **Toilet** to trigger a need. Watch the activity, reason, mood, recent history and tentative plans. A guest finishes the current action first. To test breakfast or dinner with a crowd, advance the clock through 08:00–11:00 or 18:00–20:00.
4. After saving changes in Character Studio, click **Reload library** for future arrivals. Personal clothing uses the same slot, category and item weights as Studio. Swimming uses suitable personal pieces when available, otherwise a general swimsuit. Shower and massage interactions temporarily remove clothes.

People added through the original **People → +5 roaming** control still provide the unrestricted stress test. Role actors explore independently. Giving one a manual movement order pauses their plans until you resume them. Needs, reservations and plans live in memory for this run. Only the active floor simulates movement.

### How to tune it

Edit `behaviour.json` and restart Sunward. A slash-separated role inherits its parent's properties and replaces only the keys it declares. A named person can override these again and reference a saved body by name. Each gets their role, extra groups and a personal ID such as **@brian**. The two examples share **room_12**. Dialogue strings are placeholders for future conversations.

Name places and paint independent overlays in the [map editor](../../assets_3d/map_editor/README.md). In **Spawn & inspect**, select an overlay to inspect it on the ground, or inspect a person to see their location and local strengths. The smallest named region wins. Existing maps start with blank overlays.

The **Rule following** slider runs from 0 to 100. Set `rules` in a role or named person's profile for a fixed starting value. Otherwise it rolls between 40 and 100. Staff paint discourages autonomous guests from stopping or taking shortcuts, while leaving a route available. Staff keep their workplace anchors. Manual movement remains unrestricted.

Pleasant and Fun add modest bonuses to leisure choices. Crowd counts up to six other people within four metres, sampled twice per simulated second where needed. Positive paint attracts guests as a spot gets busy. Negative paint makes it less attractive. Neither sign matters when alone. Needs still take priority.

The simulation uses short plans, straight-line distance estimates and an actual route check when reserving the next activity. A busy or unreachable target can be retried later. After 35 simulation seconds a need takes priority at the next decision.

The schedule uses minutes after midnight. Each person rolls their own time in each window. Advancing the clock past a pending event triggers it once. Exercise actions in the game file cause thirst. Every third drink and one random daily event trigger a toilet break. Successful food collection leads to a seat and a bite, or a short eating pause if no seat is available. Quick drinks use the source action. Bar pints are consumed separately. A toilet visit reserves a fixture and requires arrival plus a short pause. Guests dry off for four simulation seconds before changing back for an incompatible activity.

### Leisure and weather

Try **F2 → Spawn & inspect** and add guests around midday. Change the weather while watching their plans. A weather change clears future choices and leaves current reservations alone. Clear weather from 07:00 to 18:00 favours outdoor leisure. Each rain level discourages exposed destinations. The planner uses ceiling coverage when available. On maps without any ceilings it estimates exposure from outdoor floor finishes, pool decks and garden furniture. Stair meshes stay available for manual movement but are excluded from flat walking routes.

Edit the lists of animation IDs in `behaviour.json` to tune the game. `fun` boosts leisure choices. `swim_preferred` starts a swimwear outing on arrival, while `swim_friendly` lets guests keep the same suit between activities. A swim can lead to a lounger or another pool. Needs still take priority when overdue. `undress` removes the customer's entire outfit on arrival and restores it on exit or interruption. The therapist stays dressed.

Run `godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --leisure` from the repository root to sample the planner at every rain level and check wardrobe transitions.

Run `godot --headless --fixed-fps 60 -- --check --roles` here to exercise the planner, wardrobe, inspector, navigation and interactions.

## Compare outfits

Open **Outfits** on the top bar or in **F2 → Sandbox**. Choose Mixed, Pool, Casual or Layers, adjust the percentages, then press **Randomise everyone**. Press it again to sample another crowd. The player, guests on both maps and people in the middle of activities keep their existing roles and behaviour. Unassigned arrivals use the last applied percentages. Role spawns use the role wardrobe. **Clear** turns this off and removes the outfits. Settings last for this session.

Swimwear sets the share of people in swimwear. Of those, the one-piece slider is checked first. The bikini slider splits the remainder between bikinis and briefs. Everyday clothing has separate chances for a T-shirt and bottoms, with the yoga slider splitting bottoms between yoga pants and shorts. Socks, attached pieces and jewellery roll independently for everyone. Set these to zero for a painted-only comparison.

The sandbox loads the shared catalogue and looks for painted variants in Character Studio’s default local data folder at startup. Use **Reload outfits** in the role panel to pick up later changes. The first use of a new piece can take longer while its fitted mesh is built. Run `godot --headless --fixed-fps 60 -- --check --outfits` from this folder for the crowd, layering and camera checks.

## Try a sunset

Press **F2 → Time, lighting & weather** and choose **Sunset** or drag the time slider. The clock starts at 09:00 and takes two real hours per day at 1×. Change the day length or select pause, ½×, 1×, 2×, 4× or 8×. Disable **Link clock to simulation speed** to vary the pace independently. **P** pauses both. **Studio lighting** holds neutral light while the clock continues.

Use **Weather** to switch between clear skies, light rain, steady rain, heavy rain, **Storm** and **Heavy storm**. Heavy rain brings full cloud cover. Storms add single lightning flashes about 10–24 seconds apart, or 5–12 seconds apart in a heavy storm. Turn off **Lightning flashes in storms** to keep just the darker sky and rain. This setting starts clear and carries across maps. Freeze the clock to compare rain at the same time of day. Rain moves at its own pace like the water surface. Weather has no effect on guest decisions.

Try **3** to walk from a covered room onto a terrace. Press **1** for an open view of the same room. If a room goes dark at night, paint it in the map editor with **Ceilings → Fill enclosed room**. The sandbox keeps its clock across map changes. Scheduled needs follow the sandbox clock.

## Try the bar

1. Press **F2** and choose **Bar · try a handoff**. The current character becomes the bartender. The other character stands across the counter as a guest. This setup moves two people and supplies a bottle.
2. Press **I**, then **Give to** the guest. Close the bag and press **Tab** to become the guest. Press **U** to drink.
3. Walk over to the jukebox and press **E**. Compare Mara's choices with Leo's greaser style. Leave the interaction before trying the other person.
4. Open **F2 → People** to add someone or place a character with a click. Set them to wander, follow you or patrol. To make a patrol, walk to each destination and press **+ Stop here** on that person's row. Add at least two, then choose **Patrol**.
5. In **F2 → Places**, jump to the massage couch. Select a partner under People and interact with the couch. You can switch roles with Tab mid-animation.

## Controls

| Key | What it does |
| --- | --- |
| 1 | Isometric, camera-relative WASD |
| 2 | Third person, camera-relative WASD |
| 3 | First person, WASD with strafing |
| 4 | Point and click. Click ground to route the player or an interactive object to approach it. |
| 5 | Free camera. WASD pans, R and F change height. |
| Shift | Run during direct movement |
| Right drag, wheel | Look around, zoom |
| M | Lock or release the mouse in perspective modes |
| Q, C | Turn the view by 45 degrees |
| Click person | Select an NPC. Right-click ground to send them or an interactive item to start their approach. |
| Double-click person, T, Tab | Take control, switch to selection, cycle local cast |
| E | Nearby options, lift menu, or reopen current interaction |
| Space | Open or close the nearest door |
| I, U, G | Bag, use held prop, drop |
| Esc | Release mouse, close panel or cancel movement or interaction. A second cancellation during an exit snaps back. |
| F2 | People, places, props, camera, time controls, labels, paths and wall cutaway |
| Ctrl-click | Jump controlled character to nearby walkable ground |
| P | Pause or resume simulation |
| F5 in game | Reread current plan and animation clips. Also available in F2. |

**Travel.** Walk into the main lift and press E. Both plans use the mainlift point. Other people remain on their own floor. Only the active floor runs. Returning restores doors, object state and loose props. Reloading keeps session changes and stops active interactions. Restart to reset everything.

**Scope.** Roles are staging labels. Orders, service rules, money, clothing, save games and off-floor simulation are future game features. Very tight spaces can still cause brief overlap or obstruct a route. The paths toggle helps identify these. The renderer uses simple footprint collisions and hides intervening wall surfaces. Fittings and furniture can still obscure the player.

## Check the current hotel

```sh
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check
```

The integration checks use the two supplied layouts, real door positions, the current wardrobe and bar content, and the default and greaser animations. They cover path planning to interaction slots, selected physical walks, role switching, prop transfers, multi-person actions, lift travel, state persistence and reload. Layout changes may require updating test coordinates.

Game-specific choices live in [game.json](game.json). See the [shared runtime](../../assets_3d/runtime/README.md) for the implementation and limits.

## Crowd experiments

**F2 → Personal space** starts on. Turn it off to compare movement and processing cost. **Show walking paths** also draws blue clearance rings, orange rings during avoidance and gold circles at walk targets and pool exits. People can step over a guest resting on a towel while leaving that patch free for them. A blocked walker may squeeze past or briefly barge through. These delays use simulation time.

Run the focused check with `godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --space`. Use `--sixty` in place of `--space` to exercise the toggle with 60 people.

In F2 → People, **Explore all** switches the current floor's NPCs to free exploration. **+5 roaming** also enables it and scatters five more people across painted ground. Repeat to increase load. New placements on this setting explore automatically. Choose **Explore freely** for an individual. Use **Stay** or a right-click ground order to reclaim one NPC. **Stop exploring** ends autonomous activities on this floor. Use Tab to take over a participant and continue their current interaction manually.

Explorers choose nearby activities, distant destinations and available interaction graphs without region restrictions. Only other explorers are eligible partners. The massage duration button switches future NPC sessions between 24 seconds and 30 simulated minutes. Manual repeatable actions have a loop button and can run indefinitely. Stop after a cycle or leave immediately. Actions that change pose state, transfer inventory, emit events or commit a model state are excluded from looping.

Run the additional seeded crowd test from the repository root with
```sh
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --crowd
```

### Repeatable performance check

Run from the repository root with the same Godot build, map and character collection when comparing changes.

```sh
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --benchmark --actors=60
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --benchmark --actors=60 --basement
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --playback
```

The benchmark seeds exploration, brings the active floor to the requested population (including the player), warms up for 90 steps and times 360 steps at 1×. Use `--actors=12` for a smaller crowd or `--frames=900` for a longer sample. Spawn time covers adding the extra people. The script timing measures one simulation step, including movement, interactions and camera work. The 95th percentile shows how the slower steps compare with the median. Total frame time also includes engine work between steps. Headless results exclude GPU rendering and cannot predict desktop FPS. Omit `--headless` to include the local display and renderer in frame timing.

The trace summarises final actor positions, headings, animation clocks, routes, orders and interaction keys. A changed trace is a reason to investigate if the input data and engine match. The playback check compares cached poses against the editable rig, switches camera modes, tests takeover while paused and checks that a stationary guest can move again.

## Furniture and equipment

Use **E** nearby or click an object in mode **4**. Shared furniture chooses the nearest free seat with a walking route. Each person can leave independently. Chairs tucked between other objects may be inaccessible. **F2 → Places** lists the interaction points.

- Try sitting, talking, dozing in a comfortable chair or having a snack at a picnic table. Bring the matching item for eating or drinking.
- On the treadmill, step on, walk or run, change speed, then stop the belt before stepping off. On the weight bench, lie down and choose a single press or a loop.
- Try the arcade controls, a spin on the fruit machine, the DJ decks, a trampoline or a yoga mat. These actions animate the equipment or character. They don't launch a separate game.
- Buy a can or snack at a vending machine. Buffet choices follow the placed spread. Some actions grant props, others are gestures. There is no price or stock simulation.

Test shared seating, activity paths and inventory awards on the current maps with

```sh
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --activities
```

## Leisure and pool activities

Press **E** on clear level ground to dance or lay out a towel. Sunbathing supplies a temporary beach towel and lasts until you pack it up. Solo and partner dances loop until stopped. Click a free person first for a handshake, high five or dance together. Otherwise the closest free partner within 10 m is invited. Explorers can choose these activities anywhere with space, including indoors. They invite only other free explorers.

Use **E** at a basin to wash your hands or rinse your face. The dishwashing sink has a scrubbing action. Taking a rolled towel at a trolley adds it to your bag. The trolley stays stocked.

Try **F2 → Places → Pool 1 · Poolside**, then **E → Go for a swim**. The automatic trip swims out, splashes, treads water and returns. In views 1–3, WASD takes over steering. Stop to tread water. Press **E** while swimming to splash or head for the edge. Swim straight towards the edge to climb out manually. Taking control of a swimmer also gives you manual steering.

Run the leisure tests from the repository root with

```sh
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --leisure
```

## More resort activities

Use **F2 → Places** to jump to an interaction point, then **E** to try an action. Select another person first to choose a tennis partner or massage therapist.

- On the massage couch, lie face down and pick back massage, shoulder kneading, rhythmic tapping or long strokes. Explorers choose among the four and use the existing massage duration setting.
- At the tennis net, try a forehand rally or trade lobs. At a mini-golf tee, step up and putt. These are repeatable routines with temporary equipment and choreographed ball paths. They do not track scores or require a visit to the hire booth.
- Serve a pint from behind either bar counter. It goes into the initiator's bag. Try the washing machine controls in the laundry or lift a pair of weights off the dumbbell rack for curls or presses.
- Sit on a lounger to read, or recline to shade your eyes. Try side bends or a one-leg balance on the yoga mat, star or tuck jumps on the trampoline, and the high-score and last-life reactions at the arcade cabinet.

Run the interaction checks from the repository root with

```sh
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --resort
```

These editable CAJ tracks and moving parts are original Wayward work for reuse, modification and distribution in this project and its forks.

### Hotel interactions

Use the nearby interaction menu or click an interactive fitting. Both pool tables require a free partner. The optics dispense a measure of spirits and either small fridge supplies a cold can. On the microwave choose **Put meal in and start microwave**, then **Take out the hot meal** to collect it. You can also stir soup, dry hands, or enter the shower, wash hair, rinse shoulders and step out. These default CAJs also participate in random exploration. The towel activity looks for a level patch across the full cloth width.

Run the hotel interaction checks from the repository root with

```sh
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --hotel-actions
```

The checks use both maps and place temporary examples for missing fixtures in memory only.

### Drive a golf buggy

Place a golf buggy in the map editor and load that map. Stand beside it with the controlled character and press F to drive. W accelerates, S slows and reverses, A/D steer and Space brakes. Press F again to park and step out. If the exit is blocked, move to an open area and retry. Parking lasts until the map reloads. The three passenger seats are decorative for now. NPCs do not drive or board.

### Beach swimming

Use Jump to and choose a beach by compass direction. Walk out with WASD or choose Go for a swim near a clear entry. In mouse mode, clicking deep beach water starts a swim from a nearby entry. Click land while offshore to return, then choose the next destination. NPCs use the existing outdoor swimming preferences. Weather gradually changes the swell and the reach of the return current. Walking routes stay on the original map.

Run the four-sided swim and return test with `godot --headless --fixed-fps 60 -- --check --beach`.

## Guest monitor

Hover over Needs, Fun or Pace for a breakdown. Double-click a bar to open its history. Hover over the plot for counts, click legend entries to toggle lines and press Esc or × to collapse. The monitor samples about once per hotel minute and keeps up to a day on the current floor. Moving floors, rewinding or jumping forward more than ten minutes clears the graph.

Counts exclude staff and the current player. Needs counts each affected guest once and divides its coloured fill by the mix of outstanding needs. A dot marks a need outstanding for at least 60 simulation seconds. Hygiene is reserved for future needs. Fun tracks participation in leisure, including exercise. Pace covers queues, walking and idle time. Eating and personal care are separate, so these bars need not total the population.

Run `godot --headless -- --check --guest-monitor` to test counts and graph selection.
