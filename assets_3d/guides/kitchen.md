# The kitchen and the dining room

A chef cooks with whatever is in their zone and leaves the plates on the prep benches. A waiter takes them out to the buffet and the bain-marie, serves, clears and wipes the tables and picks up rubbish. Guests help themselves, and the bar sends out a cooked dinner instead of a microwaved one when there is one.

## Setting it up

1. Paint a **Chef** zone over the kitchen and give somebody the job in the People tab. It needs a **prep bench** with some clear space on it, and something to cook on.
2. Paint a **Waiter** zone over the dining room, with its buffet tables and bain-maries in it. The waiter finds the kitchen without being shown.
3. That is all. Racks, sinks, a dishwasher and more benches get used if they are there.

There is no fixed kitchen. A chef with a bench and a microwave warms something from the freezer. Add a cooker and the menu grows. A bench that is covered in crates and bowls has no room for plates, so leave a gap or two.

## What happens

- **Cooking.** The chef washes their hands, fetches a crate from a rack, chops, mixes, fries, simmers, roasts and plates up, one plate at a time. The pot stays on the hob until it is wanted. They choose something different each time, whatever suits the hour: breakfast in the morning, a roast later on. They go round the benches and cookers rather than always using the same one.
- **Enough is enough.** They stop when the benches are filling up, or there is more hot food about than the guests could eat, and wipe down or look over the plates instead.
- **Carrying.** The waiter takes two plates at a time to whichever buffet has the fewest. They go to the nearest bench with something on it, in their own zone first. A chef whose zone has a buffet in it does this too.
- **The buffet** shows every plate, and each one is what somebody made. The bain-marie holds six helpings out of sight. When cooked food runs out both go back to the ordinary spread, so nobody goes hungry without a chef.
- **The bain-marie** is served by the waiter when they are on duty and self-service when they are not.
- **The bar.** Somebody who orders a hot meal gets a plate from a bench if there is one, and the microwave if not.
- **Tables** need a wipe after somebody has eaten there. The waiter collects the plates and glasses on a tray, takes them to be washed and comes back with a cloth.
- **Guests** go a little out of their way for cooked food. A hot plate cheers them up, and the cook can get a mention in the review. Food goes cold after three hours, when it is only as good as anything else, and gets thrown away after six.

## Changing it

- **Dishes** are in [kitchen.json](../kitchen.json): the plate, the time of day, the steps, how many it makes and what goes in the pan. `can` says which fixtures do each step and with which action, best first. `surfaces` says where plates go on each fixture. `enough`, `spare`, `hot_minutes` and `keep_minutes` are the numbers behind the rest.
- **A new dish** needs a `plated_meal` variant and a line under `dishes`. **A new fixture** needs the action drawn for it in `animations/kitchen_service/object` and a line under `can`.
- **The jobs** are [chef.json](../jobs/chef.json) and [waiter.json](../jobs/waiter.json). Their tasks are in [behaviours/kitchen_work](../behaviours/kitchen_work) and [behaviours/dining_work](../behaviours/dining_work). `cook`, `carry_out` and `clear_old` can be given to any job.
- **Models** come from `source/generators/cooking.py` (dishes, pans, boards, crates) and `kitchen.py` (the cooker's oven door and the dishwasher's hood). Run `cooking.py` after `refreshments.py`, which starts the plates again from scratch.
- **Motions** come from `source/generators/kitchen_motion.py`. Plates in `collect`, `collect_two`, `take_plate`, `plate_up`, `put_out` and `top_up` are drawn at one spot and moved to the real one as the action starts.
- **Uniforms** are the chef's jacket, hat and bistro apron in [attached.json](../clothing/attached.json).
- **Code** is [kitchen.gd](../runtime/kitchen.gd).

```sh
python3 assets_3d/source/generators/cooking.py
python3 assets_3d/source/generators/kitchen_motion.py
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --kitchen
```
