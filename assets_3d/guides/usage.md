# What gets used

Everything a person could use on the floor is listed from the start, so the things nobody has touched show up too.

## The graphs

**F2 → What gets used.**

- **Kinds of thing** adds up all the sun loungers. **Each one** lists every lounger by itself, with the room it is in.
- **Guests only** can be switched to **Guests and staff**.
- Find something by name or room, show one sort of need, or put the least used first. *Never* in red means never since the game started.
- Click a name to see it. Tick up to four to compare them. With nothing chosen, the graph shows everything listed.
- **One day** is by the hour. **Every day** is a column for each day. The arrows go back and forward.
- The lower graph has the average number of guests staying, and how many of them were on this floor and awake. Hover over either for the numbers.
- For something no guest has used, the line at the bottom says whether people can walk to it, whether it needs a member of staff, or whether nobody has fancied it yet.

## On the map

**F2 → Usage on the map**, or **Show on the map** on the graph page. Blue is never. Pale yellow to dark red is a little to a lot, and the bands adjust to the busiest thing. Hover for who used it last. Click something for its graph. While the map is up, clicking a thing does not use it.

## What counts

- One use is one person in place: sat down, on the machine, in the water, at the toilet or served at the counter. Setting off and giving up does not count.
- Going back later counts again. **Different guests** counts each person once.
- Whoever you are controlling is left out, so trying something yourself does not hide that no guest has found it.
- Loose props count when somebody uses them where they lie. Paddling, doors and decorations are not counted.
- Only the floor you are on is being played, so only that floor is counted.
- Nothing is saved between games yet.

## For new objects

Nothing to do. Anything with an animation is listed. `session.gd` reports sessions, `facilities.gd` toilets, `swimming.gd` swims and `orders.gd` people being served. Anything that gets used another way should call `usage.count(person, item)`. The groups come from `activities/objects.json`.
