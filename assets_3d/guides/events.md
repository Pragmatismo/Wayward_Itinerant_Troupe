# Events and the people who run them

A yoga class, a quiz, a tea dance, a juggling lesson, bagpipes for beginners. The schedule says when and where. A file in `assets_3d/events` says how. The room decides who stands where.

## Putting one on

In the game, press **F2 → Hotel schedule** and press **Put something on**. Choose the event, the room, who runs it and the time, then whether it is just today or every week. Any event can go in any room. The card says how many people there is space for. Click an event's name on the schedule to change it later.

Rooms are the named regions from the map editor. A zone painted for somebody whose job is **Run event** counts as a room too. If the schedule names no room, the event goes to its leader's zone, then to a room whose name matches the `rooms` words in its file, then to wherever has most space.

## What happens

1. The leader arrives, says hello to a colleague they know, and goes to the best spot in the room.
2. The best spot is the one with space for most people in front of it, facing them. An event that needs chairs or tables counts seats it can see. One that needs mats or floor counts places to lie or stand.
3. Guests who like the sound of it come over in the last quarter of an hour. They greet the leader, fetch a mat if there are mats, and settle near their friends.
4. The leader works through the file. They may walk round and help somebody, and always come back to the same spot.
5. At each go, everybody is checked twice. **Are they willing?** Mood, tiredness, taste and how they feel about the leader. **Are they able?** The event's `skill` traits, practice, tiredness and luck. Most people manage. Some make a remark, wobble, sit one out, or leave in a huff.
6. They clap, put things away, and the leader packs up and goes. About one visiting leader in five stops on for an hour or three and uses the hotel like a guest. A good mood, a sociable nature, a full class, friends about or a wet ride home make it likelier. Tired people and late finishes go straight home. `fancy` in `runtime/events/commute.gd` has the numbers.

Rain stops an outdoor event unless its file says `"stubborn": true`. Noise bothers people within reach, most of all couples having a quiet moment. A few like it.

## Two kinds of leader

`"from": "hotel"` events are run by staff on duty, in the `jobs` listed. Nobody asks them for drinks while they are at it. `"from": "outside"` events bring somebody in. The same person comes back next time, so they and the staff get to know each other.

To choose the person yourself, make them in the character studio, add them in the map editor's **People** tab, tick **Staff**, set the job to **Run event** and pick the event below it. They stay away until they are needed.

## Getting to work

Under **Getting to work** in the People tab, anybody on the staff can have a vehicle, come by taxi, or live in. Living in means a room such as `B1`. It is only a name for now. Give two people the same one and they share it. Staff with a vehicle or a taxi arrive before their shift and go home after it.

Paint **Car park** and **Bike park** in the map editor's Overlays. The game divides the paint into spaces. A car needs about 3 × 6 m with road beside it. A bike needs about 1 × 2 m beside a road or path. Everyone drives in through the taxi's gate, from a long way down the road if it [carries on past the gate](trips.md#setting-up). With no space free, they come by taxi. Motorbikes and scooters use the bike park first and a car space if it is full.

Vehicles are ordinary kits in `library/vehicles` with a `vehicle` block:

```json
"vehicle": {"kind": "bike", "speed": 3.6, "seat": [0, 0.955, -0.225], "pose": "ride_town",
  "suits": {"patience": 0.6}, "turns": [{"from": 0, "to": 71, "at": [0, 0.325, -0.49], "r": 0.325}]}
```

`kind` is `car`, `bike` or `motorbike`. `seat` is where the rider's hips go and `pose` is their clip. `suits` says which strangers would own one. `turns` lists the rows of the recipe that make each wheel, the hub they turn round and the radius. Pedals have `"gear": true`. `source/generators/vehicles.py` makes all of them.

## Writing an event

Copy one of the files in `assets_3d/events`, change it, and press **F5** in the sandbox. A mistake is printed with the name of the file.

| Field | Meaning |
|---|---|
| `name`, `icon`, `about` | What it is called, its sticker, and a line for the booking card |
| `activity` | The activity it counts as, from `activities/`. This decides who likes it and what it does for them |
| `rooms` | Words to look for in room names |
| `minutes`, `people` | Usual length, and the fewest and most people |
| `spots` | `{"mat": "yoga_mat"}`, `{"floor": [wide, deep]}` or `{"seats": ["bar_table"]}` |
| `leader` | `from`, `title`, `jobs`, and `talk`, a clip for speaking |
| `skill` | Traits that help, with weights |
| `draw` | How much passers-by stop to look |
| `noise` | `{"reach": 18, "what": "bagpipes"}` |
| `start`, `during`, `finish` | The running order. `during` repeats until it is nearly time to stop |
| `lines` | What people say, in lists |
| `teams`, `questions` | For quizzes. A question is `[what is asked, the answer]` |

A running order is a list of steps:

| Step | What happens |
|---|---|
| `{"say": "welcome"}` | The leader says a line from that list |
| `{"show": "juggle_three", "for": [8, 11]}` | The leader does it alone |
| `{"try": "squat", "hard": 0.45, "say": "squat"}` | Everybody has a go. `hard` is 0 to 1. `wrong` is what a failure looks like. `"lead": false` sends the leader round to help |
| `{"walk": 2}` | Goes round two people and back |
| `{"wait": true, "for": [5, 8]}` | A pause |
| `{"question": true}`, `{"answers": true}`, `{"scores": "so far"}` or `"final"` | A quiz round |
| `{"clap": true}` | Applause |
| `{"in order": [...]}`, `{"one of": [...]}`, `{"times": [4, 5], "do": ...}`, `{"chance": 0.7, "do": ...}` | Groups. In `one of`, `"often": 2` makes a step twice as likely |

A move can be a clip (`juggle_one`), a dance step (`dance:twist`) or an action the mat or chair already has (`squat`).

Lines may use `{B}` for the person spoken to, `{leader}`, `{name}`, `{place}`, `[1]` for a random sticker and `[plan]` for the event's own. `events/common.json` has lines any event can fall back on, such as `greet`, `help`, `wobble`, `refuse`, `storm off` and `bystander`. Put a list with the same name in your file to use your own first.

## Checking

```
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --events
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --commute
godot --headless --path assets_3d/map_editor -s tests/map_people.gd
```
