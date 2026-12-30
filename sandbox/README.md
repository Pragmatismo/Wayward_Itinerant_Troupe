# The sandbox

Runs a [project](../assets_3d/guides/projects.md): a folder with its own maps and characters, such as [Sunward](../minigames/Sunward/README.md). Open this folder's project.godot in Godot and press F5. Keep it beside assets_3d. From the repository root you can also run

```sh
godot --path sandbox
godot --path sandbox -- --project=Sunward
```

It remembers the last project. **F2 → Project** lists the others. Tested headlessly with Godot 4.8. It reads the live maps, library, characters and animation files, so there is no conversion step, and it never writes to your maps. The checks below use Sunward unless you name another project.

## Try customer service

Open **F2 → Customer service** to see live orders, workers, customers walking or queuing, and other active needs. **Find** moves the camera and **Inspect** opens the person’s details. Set the service mode on individual counters in the map editor.

| Mode | Behaviour |
|---|---|
| Self-service | Customers collect their own items. Vending machines always work this way. |
| Staffed | Bar default. Customers wait up to 35 simulation seconds for a worker to arrive. A missed order leaves the need active. NPCs try other sources for the next 45 seconds. |
| Optional staff | Bain-marie and beach kitchen default. Customers serve themselves immediately if nobody is on duty, or after 10 simulation seconds if a worker cannot reach them. |

An animated handoff that has already started can finish after the deadline. Staff service gives a temporary +3 mood bonus. Missing a staffed order gives −3 instead. These effects last 90 simulation seconds. Each section handles one customer at a time. Multiple sections can accept orders together.

* **As a customer**, press **E** near the counter or click it to order. Press **U** to drink your pint, sit at a bar stool and choose **Drink pint**, or use **I → Eat** with the meal in hand. You can cancel while waiting with **Esc**. NPC customers look for a nearby seat and consume the item before clearing their need.
* **As a worker**, take control of an on-duty employee with a matching Reactive responsibility. Press **E → Serve** when an order arrives. **Prepare directly** uses the counter animation for your own inventory.
* **To experiment**, edit the job in Character Studio. A positive-weight, enabled Reactive task matches the request ID in [services.json](../assets_3d/services.json). The counter supplies the requested item, customer side and handoff action. The selected behaviour supplies the steps to get there. For example, a meal order uses a microwave before delivery. With no matching worker, optional counters such as the bain-marie offer self-service.

NPCs walking to a food or drink station leave it available until the final approach. Guests who arrive to find it busy can switch once to a nearby free station of the same type serving the same need. Otherwise they wait in arrival order, stepping back from the serving position. **F2 → Traffic diagnostics** shows queued guests. Run `godot --headless --path sandbox --fixed-fps 60 -- --check --buffet` for the single-table and alternate-table checks.

Run `godot --headless --path sandbox --fixed-fps 60 -- --check --employment` for duty changes, renamed jobs and disabled responsibilities. Use `--service` for handoffs, fallback and cancellation or `--bar-food` for a meal order.

## Meet the guests

Click anybody for a live info card. Drag it somewhere and it stays, so you can keep an eye on several people at once. **Filofax** opens their photo, bio, stay and friends. **•••** opens the sandbox controls. Press **F2 → Hotel register** for everyone staying, who sent them and which room they have. Esc closes the top window and leaves pinned cards alone.

Guests arrive in parties, go up to their rooms, come back down and check out when their stay ends. Nothing is saved between games yet. Test with `--check --register`. [How it works](../assets_3d/guides/guests.md#who-the-guests-are).

## Listen in

People chat in stickers, in a groupchat that floats between them. Click one to bring it forward and right-click to wave it away. Selecting anybody in it brings it back. Press **F2 → Conversations** to switch to separate bubbles, change the timing and size, or set a conversation off. Stand next to somebody and press **E** to talk to them. What they agree on, promise and laugh about goes on the *Notes* page of their filofax. Every line is in [talk.txt](../assets_3d/people/voices/talk.txt). Everybody keeps a planner and a to-do list in their filofax and mostly sticks to it. Unlock it to write something in for them. Test with `--check --planner`. Friends walk over to things together, take turns and watch each other play, and people nearby may stop to look or ask for a go. Test with `--check --talk`. [How it works](../assets_3d/guides/guests.md#talking).

## Sleep

Guests and staff go up in the lift to bed from ten o'clock as they run out of energy, nap when they are tired and drop off where they are if they leave it too long. So do you. Choose **Go to bed** beside the lift and press **E** to get up. Test with `--check --sleep`. [How it works](../assets_3d/guides/guests.md#sleep).

## Run the hotel's day

Press **F2 → Hotel schedule**. Drag a green bar to change when somewhere opens, choose how many staff to have on duty and add events. Shifts, guests and the brochure follow. **Behind the scenes** shows everybody's shifts, mealtimes, arrivals and departures and the weather forecast. It also sets how many guests there is room for and how busy to be, and taxis then come by themselves. The starting timetable is [schedule.json](../minigames/Sunward/schedule.json). Test with `--check --schedule`. [How it works](../assets_3d/guides/guests.md#the-hotel-schedule).

## Put something on

Press **F2 → Hotel schedule → Put something on** to book yoga, a quiz, a tea dance, a juggling lesson or bagpipes in any named room at any time. Stand nearby and press **E** to join in. Teachers from outside arrive by taxi, or by car or bike once parking is painted on the map. Test with `--check --events` and `--check --commute`. [How it works](../assets_3d/guides/events.md).

## Send people out for the day

**F2 → Hotel schedule → Day trips** says what is going and how often. The minibus uses the taxi stop. The boat needs a jetty, which you switch on under **World** in the map editor. Test with `--check --trips`. [How it works](../assets_3d/guides/trips.md).

## Reviews

**F2 → Reviews** shows what guests wrote and what keeps coming up. Double-click the averages in the guest box for a graph of everybody's mood, energy and enjoyment. Test with `--check --reviews`. [How it works](../assets_3d/guides/reviews.md).

## What gets used

**F2 → What gets used** shows how often guests use everything, by the hour or by the day, above how many guests there were. **F2 → Usage on the map** colours the hotel in, with blue for anything nobody has touched. Test with `--check --usage`. [How it works](../assets_3d/guides/usage.md).

## People in love

Couples hold hands, sit close, dance, sunbathe and slip off somewhere pretty, and some guests who meet here fall for each other. **F2 → Sandbox → Conversations → Romance** sets how much, and **Time together** beside a couple's names sends them off at once. They walk side by side, wait for each other, and share lunch at one table. Test with `--check --love` and `--check --couple`. [How it works](../assets_3d/guides/romance.md).

## Open the kitchen

Paint a **Chef** zone over the kitchen and a **Waiter** zone over the dining room, and give somebody each job. The chef cooks with whatever is there, the waiter takes it out, serves, clears and wipes the tables. The bar uses the chef's food before the microwave. [How the kitchen works](../assets_3d/guides/kitchen.md). Test with `--check --kitchen`.

## Send for maintenance

Give somebody the **Maintenance** job. They come up in the lift with a toolbox, tinker with a boiler, a pump or the golf buggy, and go back down. In the basement they watch television between jobs. [How it works](../assets_3d/guides/maintenance.md). Test with `--check --maintenance`.

## Mind the wildlife

Place a **Cat basket** for a cat, or wait for whatever comes over the edge of the map. **F2 → Animals** calls one in. Stand still for a few minutes and see who turns up. Press **E** near one to stroke it, throw it a peanut or shoo it. [How they work](../assets_3d/guides/animals.md). Test with `--check --animals`.

## Open the shop

People fill their days with [pastimes](../assets_3d/guides/pastimes.md): beach time, a night at the bar, enjoying the flowers and a dozen more. They change for it, put a towel down, and stay as long as it is fun. **F2 → Pastimes** shows who is at what, and sends whoever you have clicked on to one. Test with `--check --pastimes`.

Paint a **Shop assistant** zone over the shop and its store room, and give somebody the job. They sit behind the till, serve, fill the shelves from the boxed racks, and pull the shutter down when they go for lunch. A chiller or shelf with no shop round it is help yourself. [How the shop works](../assets_3d/guides/shop.md). Test with `--check --shop` and `--check --shelves`.

## Being naughty

Some guests use things after closing time, help themselves at the bar or wander off behind the scenes, and may be caught. Set how much under **F2 → Sandbox → Conversations → Naughtiness**. Test with `--check --mischief`. [How it works](../assets_3d/guides/mischief.md).

## Read the brochure

Press **F2 → Holiday brochure**. Choose **Whole hotel** or a floor, then try **Designer notes** to see what the hotel is missing. The game pauses until you close it. [How it works](../assets_3d/guides/guests.md#the-brochure).

## Try a mixed crowd

1. Open **F2 → Spawn & inspect**. Pick a Studio group or unique person. Choose **Guest**, **Staff · assigned** for a team on this map, or **Staff · unassigned** for any Studio job without a team boundary. Add a batch or click **Place** and click on the map. Right-click or press Esc to stop.
2. Select an existing person and choose **Apply employment** to change their assignment. **Go off duty** restores their personal clothing and leisure choices while retaining staff access and their team. **Go on duty** restores the uniform and job. Busy people finish their current activity first. You can cancel a pending change.
3. Press **Hunger**, **Thirst** or **Toilet** to trigger a need. Watch the activity, reason, mood, recent history and tentative plans. A guest finishes the current action first. To test breakfast or dinner with a crowd, advance the clock through 08:00–11:00 or 18:00–20:00.
4. Use **Reload library** after Studio edits for future arrivals. Clothing comes from personal wardrobe permissions and the job uniform. Without an allowed swimming option the person keeps their current clothes. Shower and massage interactions temporarily remove clothes.

Use **F2 → Roster → Follow camera** to track an NPC and read their current activity without taking over. Esc stops watching. **Follow me** instead tells the NPC to walk after the player.

### How to tune it

Set the starting group with `player_group` in game.json. Map residents keep their saved identity. Use **People → Personality → Animation styles** to order personal animation folders. Active task and job styles take precedence, with default last. Edit responsibilities in **Jobs** and their chains in **Behaviour**.

Name places and paint independent overlays in the [map editor](../assets_3d/map_editor/README.md). In **Spawn & inspect**, select an overlay to inspect it on the ground, or inspect a person to see their location and local strengths. The smallest named region wins. Existing maps start with blank overlays.

**Rule following** runs from 0 to 100 and starts from the Studio temperament. Staff paint discourages guests from stopping or taking shortcuts. Staff retain access off duty. Manual movement remains unrestricted.

Pleasant and Fun add modest bonuses to leisure choices. Crowd counts up to six other people within four metres, sampled twice per simulated second where needed. Positive paint attracts guests as a spot gets busy. Negative paint makes it less attractive. Neither sign matters when alone. Needs still take priority.

The simulation uses short plans, straight-line distance estimates and an actual route check when reserving the next activity. A busy or unreachable target can be retried later. After 35 simulation seconds a need takes priority at the next decision.

The schedule uses minutes after midnight. Each person rolls their own time in each window. Advancing the clock past a pending event triggers it once. Exercise actions in the game file cause thirst. Every third drink and one random daily event trigger a toilet break. Successful food collection leads to a seat and a bite, or a short eating pause if no seat is available. Quick drinks use the source action. Bar pints are consumed separately. A toilet visit reserves a fixture and requires arrival plus a short pause. Guests dry off for four simulation seconds before changing back for an incompatible activity.

### Leisure and weather

Try **F2 → Spawn & inspect** and add guests around midday. Change the weather while watching their plans. A weather change clears future choices and leaves current reservations alone. Clear weather from 07:00 to 18:00 favours outdoor leisure. Each rain level discourages exposed destinations. The planner uses ceiling coverage when available. On maps without any ceilings it estimates exposure from outdoor floor finishes, pool decks and garden furniture. Stair meshes stay available for manual movement but are excluded from flat walking routes.

Edit the lists of animation IDs in [behaviour.json](../assets_3d/behaviour.json) to tune the game. `fun` boosts leisure choices. `swim_preferred` starts a swimwear outing on arrival, while `swim_friendly` lets guests keep the same suit between activities. A swim can lead to a lounger or another pool. Needs still take priority when overdue. `undress` removes the customer's entire outfit on arrival and restores it on exit or interruption. `sleepwear` changes the customer into permitted items tagged for sleeping in the same way. Anyone without nightwear keeps their current clothes. The therapist stays dressed.

Run `godot --headless --path sandbox --fixed-fps 60 -- --check --leisure` to sample the planner at every rain level and check wardrobe transitions.

Run `godot --headless --path sandbox --fixed-fps 60 -- --check --roles` to exercise the planner, wardrobe, inspector, navigation and interactions.

## Compare outfits

Open **Outfits** to hide or show attached clothing, the base layer, jewellery and tattoos independently. Choose Swimming, Sleeping, Casual, Smart or Rain for a temporary preview. **Automatic** restores normal clothing. Working staff keep their uniforms unless you tick **Include working staff**.

**Reroll outfits** resamples the selected situation. In Automatic mode it refreshes everyday clothing. Studio wardrobes supply item permissions and probabilities.

The sandbox loads the shared catalogue and looks for painted variants in Character Studio’s default local data folder at startup. Use **Reload library** in Spawn & inspect to pick up later changes. The first use of a new piece can take longer while its fitted mesh is built. Run `godot --headless --path sandbox --fixed-fps 60 -- --check --outfits` for the crowd, layering and camera checks.

## Try a sunset

Press **F2 → Time, lighting & weather** and choose **Sunset** or drag the time slider. The clock starts at 09:00 and takes one real hour per day at 1×. The buttons beside the guest box pause or speed up everything, as do **P**, **−** and **=**. Change the day length or select pause, ½×, 1×, 2×, 4× or 8×. Disable **Link clock to simulation speed** to vary the pace independently. **P** pauses both and resumes at the last speed. **Studio lighting** holds neutral light while the clock continues.

Use **Weather** to switch between clear skies, light rain, steady rain, heavy rain, **Storm** and **Heavy storm**. Heavy rain brings full cloud cover. Storms add single lightning flashes about 10–24 seconds apart, or 5–12 seconds apart in a heavy storm. Turn off **Lightning flashes in storms** to keep just the darker sky and rain. Weather follows the hotel forecast, starting clear. Picking it by hand holds until the forecast next changes. Freeze the clock to compare rain at the same time of day. Rain moves at its own pace like the water surface. Guests take weather into account. See [Leisure and weather](#leisure-and-weather).

Try **3** to walk from a covered room onto a terrace. Press **1** for an open view of the same room. If a room goes dark at night, paint it in the map editor with **Ceilings → Fill enclosed room**. The sandbox keeps its clock across map changes. Scheduled needs follow the sandbox clock.

## Try the bar

1. Open **F2 → Roster** and follow the bartender or visit the counter as a customer.
2. Ask for a pint and check the waiting customer and assigned server in **Customer service**.
3. Set a person's preferred animation style to Greaser in Studio and compare their jukebox interaction with the default.
4. Use **Roster** to set an NPC to wander, follow you or patrol. To make a patrol, walk to each destination and press **+ Stop here** on that person’s row. Add at least two, then choose **Patrol**.
5. In **F2 → Places**, jump to the massage couch. Select a partner under Roster and interact with the couch. You can switch roles with Tab mid-animation.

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
| Click person | Select an NPC and show their info card. Right-click ground to send them or an interactive item to start their approach. |
| Double-click person, T, Tab | Take control, switch to selection, cycle local cast |
| E | Nearby options, lift menu, or reopen current interaction |
| Space | Open or close the nearest door |
| I, U, G | Bag, use held prop, drop |
| Esc | Release mouse, close panel or cancel movement or interaction. A second cancellation during an exit snaps back. |
| F2 | Hotel register, hotel schedule, roster, Spawn & inspect, places, props, camera, time controls, labels, paths and wall cutaway |
| Ctrl-click | Jump controlled character to nearby walkable ground |
| P | Pause or resume simulation |
| F5 in game | Reread current plan and animation clips. Also available in F2. |

**Travel.** Walk into the main lift and press E. Other people remain on their own floor. Only the active floor runs. Returning restores doors, object state and loose props. Reloading keeps session changes and stops active interactions. Restart to reset everything.

**Scope.** There is no money, saving or simulation of other floors. Very tight spaces can still cause brief overlap or obstruct a route. The paths toggle helps identify these. The renderer uses simple footprint collisions and hides intervening wall surfaces. Fittings and furniture can still obscure the player.

## Check the current hotel

```sh
godot --headless --path sandbox --fixed-fps 60 -- --check
```

The checks use Sunward's two maps, real door positions, the current wardrobe and bar content, and the default and greaser animations. They cover path planning to interaction slots, selected physical walks, role switching, prop transfers, multi-person actions, lift travel, state persistence and reload. Layout changes may require updating test coordinates.

Game-specific choices live in the project's [game.json](../minigames/Sunward/game.json). See the [shared runtime](../assets_3d/runtime/README.md) for the implementation and limits.

## Crowd experiments

**F2 → Personal space** starts on. Turn it off to compare movement and processing cost. **Show walking paths** also draws blue clearance rings, orange rings during avoidance and gold circles at walk targets and pool exits. People can step over a guest resting on a towel while leaving that patch free for them. A blocked walker may squeeze past or briefly barge through. These delays use simulation time.

Run the focused check with `godot --headless --path sandbox --fixed-fps 60 -- --check --space`. Use `--sixty` in place of `--space` to exercise the toggle with 60 people.

Use **Spawn & inspect** for individual or batch arrivals. **Reset NPC behaviour** clears manual orders, patrols, pending spawns, reservations and activity plans. NPCs keep their needs and jobs and resume independent decisions. **Resume autonomy** does this for one NPC. The player retains control of their character.

Explorers choose nearby activities, distant destinations and available interaction graphs without region restrictions. Only other explorers are eligible partners. NPC massage loops default to 24 seconds. Manual repeatable actions have a loop button and can run indefinitely. Stop after a cycle or leave immediately. Actions that change pose state, transfer inventory, emit events or commit a model state are excluded from looping.

Run the additional seeded crowd test with
```sh
godot --headless --path sandbox --fixed-fps 60 -- --check --crowd
```

### Repeatable performance check

Run with the same Godot build, map and character collection when comparing changes.

```sh
godot --headless --path sandbox --fixed-fps 60 -- --check --benchmark --actors=60
godot --headless --path sandbox --fixed-fps 60 -- --check --benchmark --actors=60 --basement
godot --headless --path sandbox --fixed-fps 60 -- --check --playback
```

The benchmark seeds exploration, brings the active floor to the requested population (including the player), warms up for 90 steps and times 360 steps at 1×. Use `--actors=12` for a smaller crowd or `--frames=900` for a longer sample. Spawn time covers adding the extra people. The script timing measures one simulation step, including movement, interactions and camera work. The 95th percentile shows how the slower steps compare with the median. Total frame time also includes engine work between steps. Headless results exclude GPU rendering and cannot predict desktop FPS. Omit `--headless` to include the local display and renderer in frame timing.

The trace summarises final actor positions, headings, animation clocks, routes, orders and interaction keys. A changed trace is a reason to investigate if the input data and engine match. The playback check compares cached poses against the editable rig, switches camera modes, tests takeover while paused and checks that a stationary guest can move again.

## Furniture and equipment

Use **E** nearby or click an object in mode **4**. Shared furniture chooses the nearest free seat with a walking route. Each person can leave independently. Chairs tucked between other objects may be inaccessible. **F2 → Places** lists the interaction points.

- Try sitting, talking, dozing in a comfortable chair or having a snack at a picnic table. Bring the matching item for eating or drinking.
- On the treadmill, step on, walk or run, change speed, then stop the belt before stepping off. On the weight bench, lie down and choose a single press or a loop.
- Try the arcade controls, a spin on the fruit machine, the DJ decks, a trampoline or a yoga mat. These actions animate the equipment or character. They don't launch a separate game.
- Buy a can or snack at a vending machine. Buffet choices follow the placed spread. Some actions grant props, others are gestures. Only the [shop](#open-the-shop) keeps stock, and nothing costs money.

Test shared seating, activity paths and inventory awards on the current maps with

```sh
godot --headless --path sandbox --fixed-fps 60 -- --check --activities
```

## Leisure and pool activities

Press **E** on clear level ground to dance or lay out a towel. Sunbathing supplies a temporary beach towel and lasts until you pack it up. Solo and partner dances loop until stopped. Click a free person first for a handshake, high five or dance together. Otherwise the closest free partner within 10 m is invited. Explorers can choose these activities anywhere with space, including indoors. They invite only other free explorers.

Use **E** at a basin to wash your hands or rinse your face. The dishwashing sink has a scrubbing action. Taking a rolled towel at a trolley adds it to your bag. The trolley stays stocked.

Try **F2 → Places → Pool 1 · Poolside**, then **E → Go for a swim**. The automatic trip swims out, splashes, treads water and returns. In views 1–3, WASD takes over steering. Stop to tread water. Press **E** while swimming to splash or head for the edge. Swim straight towards the edge to climb out manually. Taking control of a swimmer also gives you manual steering.

Pool steps, ladders and diving boards join in by themselves. About half the swimmers use the steps if there are some, a third fancy the board, and anybody leaving the water prefers steps to hauling themselves over the edge. One person at a time. Stand nearby and press **E**, or click one, to use it. `runtime/pool_gear.gd` does the climbing and diving and `--check --pool` tests it.

Run the leisure tests with

```sh
godot --headless --path sandbox --fixed-fps 60 -- --check --leisure
```

## More resort activities

Use **F2 → Places** to jump to an interaction point, then **E** to try an action. Select another person first to choose a tennis partner or massage therapist.

- On the massage couch, lie face down and pick back massage, shoulder kneading, rhythmic tapping or long strokes. Explorers choose among the four and use the existing massage duration setting.
- At the tennis net, try a forehand rally or trade lobs. At a mini-golf tee, step up and putt. These are repeatable routines with temporary equipment and choreographed ball paths. They do not track scores or require a visit to the hire booth.
- Serve a pint from behind either bar counter. It goes into the initiator's bag. Try the washing machine controls in the laundry or lift a pair of weights off the dumbbell rack for curls or presses.
- Sit on a lounger to read, or recline to shade your eyes. Try side bends or a one-leg balance on the yoga mat, star or tuck jumps on the trampoline, and the high-score and last-life reactions at the arcade cabinet.

Run the interaction checks with

```sh
godot --headless --path sandbox --fixed-fps 60 -- --check --resort
```

### Hotel interactions

Use the nearby interaction menu or click an interactive fitting. Both pool tables require a free partner. The optics dispense a measure of spirits and either small fridge supplies a cold can. On the microwave choose **Put meal in and start microwave**, then **Take out the hot meal** to collect it. You can also stir soup, dry hands, or enter the shower, wash hair, rinse shoulders and step out. These default CAJs also participate in random exploration. The towel activity looks for a level patch across the full cloth width.

Run the hotel interaction checks with

```sh
godot --headless --path sandbox --fixed-fps 60 -- --check --hotel-actions
```

The checks use both maps and place temporary examples for missing fixtures in memory only.

### Drive a golf buggy or lawn mower

Place either in the map editor and load that map. Stand beside it with the controlled character and press F to drive. W accelerates, S slows and reverses, A/D steer and Space brakes. Press F again to park and step out. If the exit is blocked, move to an open area and retry. Parking lasts until the map reloads. The three passenger seats are decorative for now. NPCs do not drive or board. The mower is slower and turns tighter. Its driver climbs on and off, and their hands follow the wheel. It does not cut the grass yet. A new vehicle needs an entry in `KINDS` in `runtime/buggy.gd`. Run `--check --buggy` and `--check --mower`.

### Beach swimming

Use **F2 → Places** and choose a beach by compass direction. Walk out with WASD or choose Go for a swim near a clear entry. In mouse mode, clicking deep beach water starts a swim from a nearby entry. Click land while offshore to return, then choose the next destination. NPCs use the existing outdoor swimming preferences. Weather gradually changes the swell and the reach of the return current. Walking routes stay on the original map.

Run the four-sided swim and return test with `godot --headless --path sandbox --fixed-fps 60 -- --check --beach`.

## Guest monitor

Hover over Needs, Fun or Pace for a breakdown. Double-click a bar to open its history. Hover over the plot for counts, click legend entries to toggle lines and press Esc or × to collapse. The monitor samples about once per hotel minute and keeps up to a day on the current floor. Moving floors, rewinding or jumping forward more than ten minutes clears the graph.

Counts exclude on-duty staff and the current player. Needs counts each affected guest once and divides its coloured fill by the mix of outstanding needs. A dot marks a need outstanding for at least 60 simulation seconds. Hygiene is reserved for future needs. Fun tracks participation in leisure, including exercise. Pace covers queues, walking and idle time. Eating and personal care are separate, so these bars need not total the population.

Run `godot --headless --path sandbox -- --check --guest-monitor` to test counts and graph selection.

### Housekeeping

On a fine day people open windows, and shut them in the evening or when it rains. Look at one and press Space to do it yourself. Test with `--check --airing`.

Staff put their own plates, wrappers and cans in the nearest bin when they finish eating, unless they are rushed or fed up. Guests do it with cans, bottles and wrappers if a bin is near enough for them to bother. Give them a bin within reach. Test with `--check --tidy`.

In the map editor, open People and create a unique person or group member.
Tick Staff and choose Cleaner for a polo and trousers, or Cleaner · French maid
for the dress, apron, cap and duster. Create or select a team for that job,
paint the team zone over walkable areas and the furniture to service, then place
each employee once inside the zone. Save the map and reload it in the sandbox. The two
jobs inherit the same routine but use separate team layers. Multiple people with
the same job can share a zone.

The trolley comes with the worker. The **Maintain** steps in Character Studio's
**Clean around the trolley** graph control the round. Station sets the radius
(default 6 m). Workers park, bag litter and empty bins, return for the mop,
clean wet patches, retrieve the trolley and move on. Patrol is their idle task.
Waste vanishes into the trolley. It needs no depot or placed cleaning equipment.
The trolley is a visual prop using the worker's navigation path. Leave room for
it to turn. Extremely tight passages can clip the model.

Wastebaskets and pedal bins are optional. Their count can rise indefinitely,
with larger piles at 500% and 1000%. Bartenders collect unlimited used dishes in a timed sweep
in their own area. Place an accessible sink, wash-up sink or hood dishwasher.
An in-zone wash station is preferred, with a fallback outside the team zone.
Other jobs can use the same Maintain operations. The staff graph counts
completed actions. Loose mess and full bins below the bars are current totals
on this floor. Mess survives floor changes within a session and clears on
restart. It does not change guest preferences.

To run the integration check from the repository root, use
`godot --headless --path sandbox --fixed-fps 60 -- --check --housekeeping`.

### Appeal overlays

Open **F2 → Appeal overlays**. Hover over the floor for a breakdown. Staff
restrictions are a separate red mask. The heatmap is a diagnostic and does
not change the guest planner. Closing the panel stops sampling. Sliders last
for the current session. Object scores in `assets_3d/appeal.json` follow
beauty, fun, relaxation order. Mess tiers run from 0 (minor) to 2 (major).

Each one-metre cell combines painted Pleasant and Fun levels, beach appeal
and nearby objects. Each axis tapers towards ±60 before personality and
sunrise/sunset. Overall appeal averages those axes and adds weather, mess
and crowd influence once. Object and mess lines show raw contributions before
diminishing returns. The selected personality uses pleasantness, fun, inverse
energy for relaxation, tidiness and sociability. With no selection the player
is used. No staff penalty is applied. Walls block local sources along their
entire plan segment, including windows and doors. The through-scenery toggle
affects visibility only. Try changing the weather while paused or removing a
spill by letting a cleaner work. Run the headless check with `--check --appeal`.


### Taxi arrivals

In World, add a Small road or Double road gate. In Portal choose Draw taxi
route. Click the gold entry gate, add bends, click a road gate again (the same
one is fine), then click a segment to place the green stop. Right click to
cancel. Leave at least four metres behind the stopped car and walking space
on both sides. The car follows the line and has no traffic collision. In the
sandbox the gates used by the taxi stay open. The pedestrian boundary remains.

Place a staff member with the Bellhop job. Paint the team zone across an
Elevator doors threshold and paint Staff inside the preferred waiting area.
A higher team level attracts idle staff. The placed position is the fallback.
The stop may be outside the team zone. Save and use F2 → Spawn Taxi. The
trolley comes with the worker. One party of 1–4 guests arrives. They
go up in the lift, the worker returns, and the guests come back down by
themselves a little later. Nothing is saved between games.
Customer service shows recent tickets for both counter orders and deliveries.
Test with --check --taxi. The test supplies a temporary route and team.

Housekeeping and dish runs batch reachable items in a 1.45 m reach. Trays
have a fixed visual size. Sweeps wind down after 150 simulation seconds so a
continuously busy area cannot keep a worker indefinitely. Cleaners recheck
the parked trolley patch before leaving. Run --check --housekeeping.

### Reception and seated breaks

In People, assign the Receptionist job and a team. Paint the zone under
a Staff chair or Restaurant chair facing across a Lobby desk toward the
guests. All three strengths work. The strongest reachable free desk chair
wins, then the one nearest the receptionist’s starting point. Keep the chair accessible from one side and leave about three
metres open in front for the party and trolley. No phone or paper props
need placing. Give the bellhop a separate chair inside their team area.
They can also sit on the floor to play cards or read.

**Spawn Taxi** calls the bellhop as the taxi enters the gate. They can
leave a seated break early and wait for the boot to open at the stop.
One guest asks for keys while the bellhop waits with the party. The clerk
announces their room and the party follows the bellhop to the lift. **Customer service → Arrivals** shows the time the taxi
parked, party size and room number. The travel company decides the floor. This
register lasts only for the current sandbox run. A missing or inaccessible
desk leaves the original direct lift route available. The headless check
`--check --reception` temporarily adds both teams and a taxi route.

The editable seated actions live on Staff chair in Character Studio.
In **Edit → Transition / timing**, set the loop start and end frames on an
action returning to the same position. Match the poses at these markers.
**Loop** in Graph / Test repeats the middle until unticked. The intro and
outro play once. Two zeroes restore whole-action repetition. Keep inventory
changes and events on separate transitions. Staff use the world clock for
breaks, with longer sessions for magazines and solitaire. Requests and
going off duty end the loop early.

### Spa shifts

In People, give a staff member the **Massage therapist** job. Paint their
team zone over the centres of the massage tables and a spare staff chair.
Keep both long sides of each table accessible. The therapist brings the
towels, so no extra equipment is needed.

Guests can interrupt seated breaks. After treatment the therapist wipes
the table, changes the towels and smooths the cover before the next guest.
Use Character Studio → Jobs → Responsibilities to weight the seven
treatments or change the routine and idle tasks. Maps without a therapist
assignment retain the original two-person interaction.

The headless check `--check --spa` tests a temporary spa team on the hotel
map, including an interrupted magazine break and the return to the chair.
