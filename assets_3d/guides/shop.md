# The hotel shop

Guests look round, take something to the till, queue and pay. A shop assistant sits behind the till, serves, fills the shelves from the boxes in the store room and shuts up shop when they have to go. Nobody counts money yet.

## Setting one up

1. Put a **Shop counter · With register** where customers can reach the slatted side. It comes with its own stool. Leave about 90 cm behind it.
2. Place shelves, rails, display stands and chillers. Put **metal racks with boxes** somewhere the assistant can get to.
3. Paint a **Shop assistant** zone over the shop and its store room, and give somebody the job in the People tab.
4. For a shop that shuts, put a roller shutter in its doorway. Any shutter that opens on to the zone or the room the till is in belongs to the shop.

Opening hours are under **The shop** in the schedule, and in [schedule.json](../../minigames/Sunward/schedule.json).

Without an assistant people still browse a shop, but they leave everything on the shelf.

## Shelves anywhere else

Shelves, chillers and display stands work without a shop round them. Put a beer chiller by the beach food and people help themselves. **Customer service** in the shelf's Properties decides how:

| Setting | In a shop | Anywhere else |
|---|---|---|
| Game default | Staffed | Self-service |
| Self-service | Take it, no need to pay | The same |
| Staffed | Pay at the till | Only while somebody on duty has a team zone painted over it, such as a bartender |
| Optional staff | Pay if the till is staffed | Self-service |

- **People take something** when they are thirsty or hungry, and now and then because it is there.
- **They have it straight away**, sitting at a table if there is one close by, drinking from the bottle they chose. Couples fetch one each. Some of what is bought in the shop gets opened on the way home. Things that cannot be eaten or drunk are put away.
- **The empty** goes in a bin if there is one no further than they can be bothered to walk. Tidy people go a long way, careless ones hardly anywhere. Otherwise it stays on the table or the ground for the cleaners.
- **Staff on duty** stick to soft drinks.
- **They fill up again** by themselves, one item every half an hour. They are never shut.

## Market stalls

A stall is a shop all by itself, shelf and till in one. Put down any number of **Market stalls** or **Clothes stalls** and give people the **Stallholder** job. Nothing has to be painted: each takes the nearest one nobody has. Paint a zone to keep somebody to a few of them.

- **Stallholders** stand behind their stall, set the goods straight, lean, count the takings and shout about it.
- **Customers** look along it, pick something up, pay whoever is minding it, and wander on to the next one. The more stalls are open, the more people come.
- **With nobody to mind it** a stall is packed up. It is set out again when somebody comes to work.

`stalls` in [shop.json](../shop.json) says which models are stalls, which job minds them and how far in front to stand. The cries are the `call` lines there. Motions are in `source/generators/stall_motion.py`, and goods in `harbour_goods.py`.

Cooked food comes from a counter with a server behind it instead. **Fish fryer** and **Beach kitchen counter** are both looked after by a bartender, or people help themselves.

## What happens

- **Customers** look along the shelves, crouch for the bottom one, read labels, hold shirts up, try on sunglasses and peer into the beer chiller. Some choose something, carry it to the till and wait their turn. They leave with a paper bag, or with the beach ball under both arms, and put it away a little later.
- **If nobody comes** to the till for a minute or so they put it back, and remember it.
- **Stock** goes down as things sell. Shelves show full, low and empty.
- **The assistant** goes to a random boxed rack every so often, takes something out and puts it on whichever shelf is emptiest. A customer at the till comes first.
- **Leaving** for a meal, the toilet, an event or the end of a shift, they ask everybody to go, ask anybody in the doorway to step outside, pull the shutters down and lock them. The last one goes down from the outside. They never shut anybody in. If somebody will not leave they try twice more, then leave it open for a while. A colleague still on duty means it stays open.
- **Coming back**, they send the shutters up and sit down again. You can always open one yourself with Space, which opens the shop.

## Changing it

- **What is on sale**, which racks hold spares, how much fits on a shelf and what gets said are in [shop.json](../shop.json). `opened` there lists what can be eaten or drunk, what it leaves behind and whose drinking clip it borrows. `refill` is how many minutes a shelf outside a shop takes to get one back. Goods can be any prop that has a way of being carried in `CARRY` in [pawn.gd](../runtime/pawn.gd). Folded clothes always do.
- **The job** is [shop_assistant.json](../jobs/shop_assistant.json) and its tasks are in [behaviours/shop](../behaviours/shop). Any job with a `checkout` request can mind a shop. `interval` is how often they fill the shelves, in seconds.
- **Models** come from `source/generators/gift_shop.py`, `sunward_stores.py` and `shop_drinks.py`. A new fixture needs `Low` and `Empty` states, a line in `shop.json` and a label in [objects.json](../activities/objects.json).
- **Motions** come from `source/generators/shop_motion.py`. Guests use `animations/default/object`, the assistant uses `animations/shop_service/object`. Every fixture has `browse`, something to do with what is on it, `take`, and `restock` for the assistant. The `pay_` clips and `serve` keep the same time on both sides of the counter, so change them together.
- **Code** is [shop.gd](../runtime/shop.gd). Empties are in [tidy.gd](../runtime/tidy.gd). Locked shutters are taken off the walking map by `lock` in [routes.gd](../runtime/routes.gd).

```sh
python3 assets_3d/source/generators/shop_drinks.py
python3 assets_3d/source/generators/shop_motion.py
godot --headless --path sandbox --fixed-fps 60 -- --check --shop
godot --headless --path sandbox --fixed-fps 60 -- --check --shelves
```
