# Day trips

Now and then a boat comes to the jetty or a minibus to the taxi stop. It takes a handful of guests away for the day, usually from 10am to 4pm, and brings them back with stories.

## Setting up

- **Boat.** In the map editor open **World**, choose a side whose scenery is Beach or Ocean, and switch **Jetty** on. The slider moves it along the shore. If that side has a fence, a gap is left for it.
- **Minibus.** It uses the taxi route and stop from **Portals**. Nothing else is needed.
- **The long road.** If a road gate has **Continue beyond edge** switched on, taxis, cars, bikes and the minibus come into view far down that road and disappear the same way. They keep left. With it off, they appear at the gate as before.

## Running them

**F2 → Hotel schedule → Day trips** shows what is on. Drag a bar to change the hours. **Somewhere else** draws a different trip and × calls it off. The buttons underneath add one, and **How often** is Never, Now and then, Often or Every day. *Now and then* means about every other day.

## What happens

1. About an hour and a half before, people decide. Adventurous ones are keenest, then it depends on the trip. Couples and friends mostly go together. Nobody goes twice in two days, or on the day they leave the hotel.
2. No more than 8 people go on one trip, and no more than about a fifth of the guests.
3. It goes in their planner. Anything else they had down for the day is crossed out.
4. They set off in time to walk there, wait, and get on one at a time. It waits a quarter of an hour for stragglers, then leaves without them.
5. Boats do not sail in a storm.
6. They come back tired, and pleased or not. Strangers who went together often come back friends.
7. For four days they tell people about it. The numbers get bigger every time.

If you are on another floor, all of this still happens at the right times.

Each guest's record keeps `trips`: where they went, how it was, their story and who was there. Reviews can use it later.

## Writing trips

Trips are in `assets_3d/trips/day_trips.json`. Copy one and change it.

| Field | Meaning |
|---|---|
| `name` | What it is called |
| `did` | Finishes the sentence *We ...* |
| `by` | `["boat"]`, `["bus"]` or both |
| `icon` | A sticker from `stickers/words.json` |
| `about` | A line for the schedule |
| `likes` | Traits that make somebody want to go, from -1 to 1 |
| `stories` | Things that happened. Each person brings back one |
| `bad` | The same, for people who had a rotten time |
| `stickers` | Things that might turn up in place of `[1]` |
| `hours` | Optional, in minutes after midnight. `[600, 960]` is 10am to 4pm |

`{n}` is a number that grows with each telling. `[1]` is one of `stickers` or something odd. Keep a story to one or two short sentences.

The conversations around them are `# day trip` and `# same trip` in `people/voices/talk.txt`. What they write in their planners is `# trip`, `# missed/boat` and `# missed/trip` in `people/voices/planner.txt`.

## The models

The minibus and the launch are in `library/vehicles/trips`, made by `source/generators/vehicles.py`. `seats` in the launch says where each passenger's hips go and which way they face. The jetty is drawn by `map_editor/jetty.gd`. The rest is in `runtime/events/trips.gd`.

## Checking

```
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --trips
godot --headless --path assets_3d/map_editor -s tests/world.gd
```
