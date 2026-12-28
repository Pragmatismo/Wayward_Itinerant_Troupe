# What guests want and where they find it

**Status: partly built.** The labels, the survey, the brochure and the library switch exist. Guests do not use them yet. This describes how guests should choose what to do, how places and objects are sorted, and the brochure made from the same information. What the game does today is in the [runtime notes](../runtime/README.md). Numbers here are starting points to tune.

## The idea in short

1. A guest wants something, such as excitement.
2. They think of the kinds of things that give it: games, entertainment, thrills.
3. They compare the places here that offer those things.
4. They go, do something there, and remember how it went.

The need comes first and the object last. Nothing names a particular object, so new objects and new kinds of fun join in without rewriting anything.

## The six needs and the basics

| Need | Branch | Kinds of thing |
|---|---|---|
| **Excitement** | Games | fairground, arcade, gambling, bar games, sport |
| | Entertainment | music, dance, shows, comedy |
| | Thrills | rides, water sports, dares |
| **Relaxation** | Lazing | sunbathing, hot tubs, napping |
| | Quiet time | reading, fishing, sitting in the garden |
| | Scenery | sunsets, stargazing, strolls |
| **Wellness** | Fitness | gym, yoga, swimming |
| | Pampering | massage, hair, beauty |
| | Health | check-ups, rest, therapy |
| **Connection** | Friends | chatting, rounds of drinks, group games |
| | Family | shared meals, days out |
| | Romance | dates, slow dances, walks |
| | Celebration | toasts, birthdays, anniversaries |
| **Discovery** | Nature | wildlife, gardens, rock pools |
| | Culture | museums, local food, history |
| | Trips | dolphins, pirate island, hikes |
| | Learning | classes, workshops |
| **Indulgence** | Fine food | tasting menus, special meals |
| | Drinks | cocktails, wine, a good pub |
| | Shopping | souvenirs, clothes, gifts |
| | Luxury | suites, champagne, being waited on |
| **Basics** | Eat, drink, toilet, wash, sleep | these interrupt everything else |

- **Each need fills when it is met and slowly drains.** Personality sets how fast. That gives variety without extra rules.
- **Any depth works.** `Excitement > Games > Fairground > Hoopla` can be added later without touching the rest.
- **The basics are different.** They become urgent and interrupt a plan. The six needs shape the plan.

## One home, several benefits

Every activity has one home in the tree, so it is easy to find. It can also give smaller amounts of other needs.

| Activity | Home | Also gives |
|---|---|---|
| Tennis | Excitement | Wellness, Connection |
| Hot tub | Relaxation | Connection, Indulgence |
| Swimming | Wellness | Excitement, Relaxation |
| Group meal | Connection | Indulgence, Eat |

**Compromise comes from this.** Somebody who dislikes sport may still play tennis with a partner, because the time together outweighs the dislike, more so if they enjoy the exercise a little.

- How close they are decides how much the company is worth.
- A strong hatred is a veto. Nobody is talked into everything.
- A compromise is remembered: "went for Bob". Too many in one direction strain the friendship.

## Likes and dislikes

A like or dislike can sit at any level, and the most specific one wins. Someone can love sport and hate golf. The same record writes their biography: "I'll play anything except golf."

Experiences move these numbers slightly. A dreadful afternoon can put someone off for the rest of the stay.

## Judging a place

A single great machine should not beat a lovely, varied place. A place is scored out of ten in four parts:

| Part | Starting weight | What it asks |
|---|---|---|
| Best option | 45% | What is the most appealing thing here for this person? |
| Average option | 20% | Is the rest any good? |
| Variety | 15% | How many *different* things are there? Copies add very little. |
| Setting | 20% | Is it a pleasant place to be? |

| | Best | Average | Variety | Setting | **Score** |
|---|---|---|---|---|---|
| Cement room with two great machines | 9 | 9 | 2 | 1 | **6.4** |
| Well-made arcade with good machines | 8 | 6.5 | 8 | 9 | **7.9** |

**Setting** counts passive objects, seats and other helpers, painted Pleasant and Fun areas, cleanliness and shelter from the weather.

The person's need and liking then multiply that score. Company adds to it. Distance, queues, crowds, bad weather and a missing member of staff take away from it.

## What part an object plays

| Part | Meaning | Examples |
|---|---|---|
| **Active** | The thing you do | archery lane, treadmill, jukebox |
| **Passive** | Enjoyed by being near it | fountain, flowers, live music |
| **Ancillary** | Helps the activity along | seats, towels, a drinks machine |

The part belongs to the pairing, not the object. A lounger is active for sunbathing and ancillary for swimming.

Labels live in [objects.json](../activities/objects.json), one line per object: `"sun_lounger": {"sunbathing": "active 8", "swimming": "ancillary 3"}`. The number is how good it is out of ten. Floor finishes can be labelled too, which is how sand becomes a beach. `@pool` and `@sea` stand for pools and natural water.

These activity labels are separate from the search tags in a kit. Search tags help people find things in the library and never decide what guests do.

**In the object library**, the *By type* button changes the grouping from *By type* to *By need*. An object can appear in several places. Boilers, pipes and prep benches go under *Practical*. Point at an activity to see what it still needs. New objects wait under *Not sorted yet* until they are labelled.

## Work and play

The **action** is marked as work or play, not the object. One bar counter offers both "order a drink" and "serve a drink".

| Kind | Examples |
|---|---|
| Leisure | dancing, playing pool, ordering a cocktail |
| Personal | washing, dressing, sleeping, toilet |
| Work | mopping, serving, giving a massage, repairs |

**Nothing is locked to a role.** Work meets none of the six needs, so guests ignore it unless something gives them a reason. We want these to happen:

- A very tidy guest straightens the loungers.
- A drunk one gets behind the bar.
- A bored cleaner stops mopping and has a dance.

### Being naughty

This is a twist on any activity, not an activity of its own. It covers the spa after hours, a midnight swim, raiding the kitchen and dancing on the tables.

- **When:** the place is closed or unstaffed, or the action is out of place for that person. They need low rule obedience and nobody watching. Drink or a daring companion helps.
- **How it looks:** tiptoeing, a glance over the shoulder, a "shh" bubble, giggling.
- **What follows:** more enjoyment than usual and a chance of being caught. Then a telling-off, a hasty exit and a good diary entry.

The standard guest rolls 40 to 100 for rule obedience, so this range must go lower.

## Adding an activity

Each activity is one small file in [activities](../activities). Its folder is its place in the tree, so hoopla would be `activities/excitement/games/hoopla.json`.

```json
{
  "name": "Hoopla",
  "icon": "bigtop",
  "sell": "Every ring a winner! Nearly.",
  "also": {"connection": 0.3},
  "place": "Fairground",
  "feels": { "energy": "no effect", "mood": "positive" }
}
```

| Field | Meaning |
|---|---|
| `icon` | a sticker from [stickers](../stickers), drawn by [stickers.py](../source/generators/stickers.py) |
| `sell` | its line in the brochure |
| `also` | other needs it helps, from 0 to 1 |
| `place` | what to call somewhere that is mainly this, if nobody named it |
| `feels` | how it leaves people, in [two words](#energy-and-mood). Its need answers if this is missing |
| `open` | `"always"` for somewhere that never shuts |
| `staff` | the job that must have a painted zone there |
| `enough` | for things enjoyed by looking, how many make it worth a visit |
| `ready`, `waiting` | `false` and the reason, when the objects exist but guests cannot use them yet |
| `when` | the times of day it suits: `morning` `midday` `afternoon` `evening` `night`. Leave it out for any time |
| `story` | kept for story events and never advertised |

Then label the objects. Nothing else needs changing. New needs and branches go in [needs.json](../activities/needs.json) with their words. Check with `godot --headless --path assets_3d/map_editor -s tests/brochure.gd`.

## Energy and mood

Activities say how they feel in words. There are no scores to balance.

| | | | | | |
|---|---|---|---|---|---|
| `energy` | very tiring | tiring | no effect | restful | very restful |
| `mood` | strong negative | negative | no effect | positive | strong positive |

**Energy** goes up and down as they do things.

- **Hard things cost most**, and most of all in the first ten minutes. Ten minutes of tennis takes about a tenth of a tank and a swim a bit less. Walking costs a little and standing about hardly anything. So does talking, on top of whatever else they are doing.
- **About two thirds of a hard go is only being out of puff.** A sit down gives that back quickly. While they are out of puff, somewhere to sit goes to the front of their plans, so people swim, rest, then swim again.
- **Sitting always helps a little**, even with nothing to recover from, and any seat will do. Loungers and hot tubs are best. After ten at night only bed or nodding off does any good.
- **A full day out** ends somewhere near 20% to 30%, with a lot of difference between people.

**Mood** is slower. Every quarter of an hour the game averages what somebody did and nudges the bar over the next quarter. Ten short goes and one long one come to the same thing. Five busy minutes are enough to colour the whole quarter.

- **Taste shifts the word.** One step up for something they love or secretly want to try, two down for something they hate. Everyone else leans up to half a step with their traits.
- **It wears off.** After an hour or three of the same thing the good feeling fades, more slowly for patient people and slower still for lying about. It comes back with a break.
- **Mood settles.** It drifts back to what is normal for that person, a little lower with a quick temper.
- **Nothing on?** Then it comes down to the Pleasant and Fun paint where they are standing, and the rain.
- **Moments** land all at once: a win, a long wait, nowhere to sit. They use the same mood words and one cause counts once in two hours. Code can add one with `g.feelings.moment(person, "negative", "missed the boat")`.

**Tired people take the easy option.** Down to about 60% energy nobody minds. Below that, restful things gain ground and tiring ones and long walks lose it, faster and faster. At 15% a slow lift beats a long walk. New services can use the same sum: `g.feelings.effort(person, step, metres)`, where step runs from -2 (very tiring) to 2 (very restful) and metres is how far they still have to walk. A golf buggy to the beach would be `effort(p, 1, 0)` against `effort(p, 0, 60)`.

Everyone leans towards what they love. Each spell is remembered with its word and reason, ready for the diary. Unlock a filofax to drag either bar.

## Sleep

Bedrooms are not built yet, so going to bed means taking the lift and staying out of sight.

| Energy | What happens |
|---|---|
| under 30% | They fancy a lie down some time in the next hour and a half, unless a lounger sorts them out first |
| under 15% | They go now |
| 5% | They drop off where they are, in the chair or on the floor, until about 35% |

**Bedtime** starts at 10pm. The lower their energy, the sooner. The clock never sends anybody to bed, so somebody with plenty left stays up.

At **half past two** everyone still up rolls once for **naughtiness**. Breaking rules, wanting fun and adventure, a good mood, a few drinks and good company all help. A rule follower has about a 1% chance and a proper rebel up to 75%. Most give in and go to bed. The rest stay up until they are nearly out of energy, and write about it. What else people get up to is in [Being naughty](mischief.md).

 Couples mostly go up together. Guests come down between about half six and half nine, and an hour's nap is worth about a quarter of a tank.

**Staff** sleep the same way and are up 40 minutes before their next shift. Anyone who nods off at work stays there.

**You** get tired too. Stand by the lift and choose **Go to bed**, or drop off where you stand. **E** wakes you, unless you are too far gone.

Nodding off and waking on the floor are both remembered. The rules are in [rest.gd](../runtime/rest.gd).

## The hotel schedule

**F2 → Hotel schedule.** Everything about time reads from this one page: what guests can use, the brochure and who is working. Sunward's lives in [schedule.json](../../minigames/Sunward/schedule.json). Changes made in the game last until it closes.

**Hours.** Places appear by themselves from what is on the map. Drag the ends of a bar, or its middle. `24h` means it never shuts. Places open 7am to 11pm unless the file says otherwise. Guests finish up and leave at closing time. Seats, toilets and machines are always available.

**Staff.** Shifts come from the hours, with half an hour either side to set up and close. Choose **All staff** or how many to have on duty. Long days are split into halves or thirds, and spare people take days off in turn. If somebody is off sick, the others cover, and a short team works longer days. Nothing else has to be told.

**One person.** The *Work* page of a staff filofax shows their week. Unlocked, it can give them their own hours, a sick day or two days away. The padlock on the cover locks every filofax.

**What's on.** An event has an activity, days and times. It draws people in, feels half a step better and keeps its place open late.

**How many guests.** Under **Behind the scenes**, set how many guests there is room for and drag the bar to say how busy this time of year is. Parties book ahead and arrive by taxi, mostly in the afternoon, until the hotel is about that full. Leavers are replaced the same day or the next, so the number wanders. The quieter the hotel, the more it wanders. At 100% it is one out, one in, and the limit is never broken. At 0% nobody new comes. Nobody is thrown out if you turn it down.

If the bellhop is busy, off sick or asleep, guests carry their own bags to the lift. `demand` in [bookings.gd](../runtime/guests/bookings.gd) is there for good and bad reviews to push up and down later.

**Behind the scenes** also adds everybody's shifts, mealtimes, arrivals and departures, and the weather to come. Weather follows the forecast. Picking weather by hand holds until the forecast next changes, and the **Forecast** button turns it off.

Off-duty staff do as they please, and can still use staff areas. Test with `--check --schedule`.

Some guests go out for the day. See [Day trips](trips.md). An event run by a person, such as a class or a quiz, has a file of its own. See [Events and the people who run them](events.md).

What they thought of it all turns up in their [reviews](reviews.md).

## Getting together

Deciding, promises and splitting up are part of [Talking](#talking). Once people agree on something they have an **outing**, and it goes like this.

1. **Setting off.** Everybody gets up, then walks over in a loose bunch. Whoever is ahead dawdles and whoever is behind hurries. They talk on the way.
2. **Waiting.** The first ones there wait 10 to 40 minutes for the rest, longer if they are patient. Somebody who needs the toilet or lunch goes, and catches up.
3. **Taking turns.** One go each, fewest goes first, while the others stand round and watch, talk, clap and wince. Tennis, pool and air hockey take two at a time and swap round. Golf goes from hole to hole. If the machine is taken they try another nearby.
4. **Winning.** Mostly luck. Liking the game and being awake help a little. Who has beaten whom is remembered, comes up in conversation and goes in the filofax. Hot-tempered people take losing badly.
5. **Finishing.** It ends when everybody has had their goes, or people drift off when they have had enough. Often somebody suggests the next thing.

Chairs, picnics and sunbathing work the same way, but they sit where they can see each other and have a chat. Massages, yoga and the gym are one each, side by side if there is room. The bar is a queue as usual.

**Meeting later.** If something is on in the next four hours they may arrange to meet there. Couples who split up meet afterwards where they said. Each makes their own way, and being stood up hurts.

**Passers-by.** Anybody at a loose end may come over to see what is going on, and somebody walking past may stop. A small crowd draws a bigger one, and so does somebody they know. They watch for a while and go on to wherever they were going. Now and then one asks to join in, or has a go once it is free. People sitting nearby glance up. Outgoing players love an audience and shy ones hate it. **F2 → Conversations → Stopping to watch other people** sets how often.

How much of a spectacle each activity is (`SHOW`) and what a go is made of (`GOES`) are at the top of [outings.gd](../runtime/talk/outings.gd). Add a line to `GOES` and people will take turns on a new machine.

What was agreed, for reference:

- A **get-together** is a few people, a need, a place and a rough time. Each person keeps their own copy, so it can be inked for one and pencilled for another. Six people at most.
- Groups move loosely. Some keep close, some wander off for a drink and catch up.
- **Choosing** happens in stickers. Outgoing people suggest something and the others answer from 0 to 5. A 0 is a veto, and nobody has more than two. A tie is settled with a promise: next time we do yours. Promises go in the filofax.
- They talk for longer where they are enjoying themselves, and are likelier to start a conversation there.
- Couples and friends often split up for a while so each can do what the other would not, then meet again. Very close and less independent ones do it less.
- When there is no room for everyone, some watch and wait their turn. Watching can cheer people up or drive them away. A full dance floor is more fun than an empty one.
- **Strangers** who share a table or a hot tub may chat. After a greeting it is best of 3, 5 or 9 depending on the place. Each scores it for themselves, so one can leave keen and the other relieved.
- They wait 10 to 40 minutes for each other, longer if very patient and very fond.
- Staff can make friends with guests, and it slows their work.

- **Classes and quiz nights** need a group of groups with a leader: yoga, a tour, a tea dance. A conversation can already have a `lead`, who opens every exchange, and up to six people in it.

**Couples** also want time on their own together. [People in love](romance.md).

## The planner

Everybody has a diary and a to-do list. **Filofax → Planner** shows one day to a page.

- **Who plans.** Tidy, patient rule followers have four or five things down by breakfast, and tomorrow by bedtime. Adventurous, untidy people write one thing or nothing. Most are in between. Meals go in when they will be hungry, and people who came together eat together.
- **What goes in.** Things they love, things on their list and hotel events, at a time of day that suits and when the place is open. Companions are written into each other's diaries, so both pages match. Meeting up later and invitations go in too.
- **Ink or pencil.** Ink means they mean it. They leave conversations for it and nobody suggests something else just before. Pencil is an idea, and about a quarter get dropped.
- **When the time comes** they go, or it is crossed out with the real reason: rained off, too tired, shut, a queue, asleep, still talking, at lunch, or roped into something else. Rained off and full things may get a plan B. Nobody checks the forecast, so rain is a surprise.
- **Ticks** are for doing it, planned or not. Somebody who wanders past the arcade and has a go can tick it off.

**The to-do list** steers what they do with free time and what they suggest to friends.

| On the list | Ticked off when |
|---|---|
| Things they love, a secret wish, an event, another go | they do it |
| A promise, on both lists | it is kept |
| A rematch, after losing | they win |
| Somebody to talk to again | they have a good chat |
| Asking about a sticker | it comes up in any conversation they are in |
| Postcards, ringing home and so on | they get round to it, or don't |

They also talk about it: *"I've got [golf] at 3pm. It's in the book."* A friend who fancies it writes it in as well.

**Writing in it.** Unlocked, **Write something in** lets you choose a sticker, a time and who with, and the × crosses something out. They treat it as their own idea in ink. Your own character only gets a reminder. An info card shows what is next when nothing is pressing. **F2 → Conversations → Planning ahead in the filofax** sets how much everybody plans.

**Staff** keep plans clear of their shifts.

The words are in `people/voices/planner.txt`, one per line, and it explains itself at the top. A new activity can have its own list, `# plan/hoopla`, and uses `# plan/any` until then. Code is in [planner.gd](../runtime/guests/planner.gd). Test with `--check --planner`.

## Talking

People talk to whoever they came with, to friends they have made and to strangers sharing a table, a pool or a queue. Words are short and the important ones are stickers. Underneath it is a dice game, but it should never look like one.

### What the player sees

A shared **groupchat** floats between the people talking, with a stalk to each head. Conversations are faint until you pick one. Click it, or click, follow or play as anybody in it. Right-click waves it away so you can click what is behind. Choosing one of the people brings it back. From far away it shrinks to the latest sticker.

**F2 → Conversations** has everything to fiddle with: groupchat or separate bubbles, how solid, how big, how many messages, how long each lasts, how chatty and how saucy people are, and the dice. **Start one near here** and **Decide something** set one off, and *Just now* reads recent ones back. These settings are remembered between games. Stand next to somebody and press **E** to talk to them yourself.

### How it goes

- **Who.** Sociable people start more often, and more so if it has been a while or they are enjoying where they are. Somebody at a loose end goes to find a friend, or a spare seat beside somebody. A friend who sees them coming waits.
- **Where.** Side by side or face to face is comfortable. Back to back or far apart is not, so it seldom starts there. If it does, and they want to carry on after hello, one of them changes seats, comes round to stand in front, or both move to a better pair of seats. If there is nowhere better, they keep it short. Heads turn towards whoever is talking.
- **How long.** Passing a friend gets a line and an answer. Most chats are a few exchanges. Friends sitting somewhere comfortable can go on for hours, with silences.
- **Strangers** have to get past hello. Then it is best of 3 standing up, 5 at a table and 9 by the pool or in a hot tub. Each keeps their own score, so one can write *"Heidi is a laugh"* while Heidi keeps clear.
- **Each exchange** rolls a d20. The answer depends on what the listener thinks of the sticker, what they think of the person and their mood, and comes out as a face from 0 to 5. Every sticker mentioned counts for a little, and some days two people just click for no reason. The dice still matter most, so nobody is simply matched on paper. Kind people hide a low score, which is how one-sided friendships start.
- **Opinions** never change. Real activities use their loves, hates and traits. Everything else is a gut feeling, tipped by traits.
- **A 20** has them both in stitches, and the stickers become an **in-joke**. It goes in both filofaxes and comes back in later chats, cheering them up and bringing them closer. After five or six outings it starts to wear thin.
- **Talkers and mutterers.** Sociable people say more, ramble and tell the long version. Quiet ones say *Mm*.
- **Deciding.** People who came together sometimes settle what to do next. One suggests something open nearby and the others answer with a face. A 0 is a veto. Somebody lukewarm can be bought with a promise, which is remembered and called in later. If nothing suits, they do different things and agree where to meet.
- **Leaving.** The toilet, hunger, a shift or bed ends it politely.

The filofax has a **Notes** page for plans, promises, impressions and jokes. *People* adds everybody they have met, what they agree about and what they fell out over.

### Writing conversations

Open `people/voices/talk.txt`. The top of the file explains everything. A `#` starts a kind of conversation and each block under it is one exchange. Add as many as you like, then press **Read the script file again**.

```
# versus
when: friends bar
judge: 1 over 2
A: Desert island. [1] or [2]?
+B: [1]. You can eat a [1].
-B: [2]. For company.
-note: {B} would take a [2] to a desert island
```

`[1]` and `[2]` are random stickers that stay the same through the exchange. `+` lines are for when they agree and `-` for when they don't. Leave gaps. *"Killed by a [1]"* works with anything and lets whoever is watching decide what it means. Naming the sticker yourself makes it a joke with one ending. When a sentence needs a certain sort of thing, pick from a group: *"Ever been in a [1:travel]?"*

Keep lines short enough to read in two seconds. People here take themselves seriously. The stickers do the rest.

### Adding a sticker

Draw it in [sticker_more.py](../source/generators/sticker_more.py), run `python3 source/generators/stickers.py`, and give it a line in [words.json](../stickers/words.json): what it is called, what kind of thing it is, any other groups it belongs to under `also`, and which traits tend to like it. Make it easy to tell from the rest: one hat, not twelve. `"spicy": true` puts it under the sauciness slider and keeps it away from parents. It turns up in conversation straight away.

Test with `--check --talk`. Code is in [runtime/talk](../runtime/talk): `talk.gd` decides who and remembers, `chat.gd` runs one conversation, `phrasebook.gd` reads the script, `outings.gd` runs [outings](#getting-together), `places.gd` judges where they sit, `words.gd` knows how people feel about things and `bubbles.gd` draws it.

## Pastimes and time

*An idea for later. For now the planner uses single activities and their `when`.*

A **pastime** is what goes in the planner: "laze by the pool", "night at the bar". It is one small file, much like a job. It holds:

- the needs it meets, and by how much
- the activity labels it looks for
- suitable times of day, weather and company
- whether it needs staff
- its icon, its biography lines and its diary comments

Days are split into morning, lunch, after lunch, dinner, evening and night, for guests and staff alike.

## The survey

Reading a map once gives everything else its information. The survey lists each place, its activities, its setting and its basics. It looks for places in this order:

1. Named regions and what stands inside them.
2. Clusters of matching objects. Indoors a room stays together. Outdoors each kind gathers separately.
3. Flowers and other scenery, once there is enough of it.

Areas painted for a pastime, like staff zones, will come before these when pastimes are built. If nothing fits, guests will roam towards anything that meets the need.

It counts only what guests can really use: reachable through a door, outside staff areas, and inside a painted zone for the right job if staff are needed. A counter set to self-service needs nobody. Maps marked `"staff_only": true` in `game.json` stay out of the hotel's survey.

One survey feeds three things, so they can never disagree:

- **guests**, who may only wish for what exists
- **the brochure**
- **the library**, which shows what is missing

## The brochure

A holiday leaflet made automatically from the survey, for designing, downloading and exploring maps.

- **Map editor:** the *Brochure* button.
- **Sandbox:** F2, then *Holiday brochure*. The hotel pauses while you read.

Both can show the whole hotel or one floor. Type a name or slogan, turn the picture, then press *Save brochure*. That writes `brochure.png` and `brochure.json` beside the maps. The json holds your words, the camera angle and a summary of the ratings for other programs. Maps are never changed.

```
+---------------+-------------------------+---------------+
|  EXCITEMENT   |        SUNWARD          |  RELAXATION   |
|  Games!       |  "Something for         |  Lazing!      |
|  [icons]      |     everybody"          |  [icons]      |
+---------------+                         +---------------+
|  WELLNESS     |   picture of the map    |  CONNECTION   |
|  Pampering!   |   from a pulled-back    |  Friends!     |
|  [icons]      |   camera                |  [icons]      |
+---------------+                         +---------------+
|  DISCOVERY    |                         |  INDULGENCE   |
|  Nature!      |                         |  Drinks!      |
|  [icons]      |                         |  [icons]      |
+---------------+-------------------------+---------------+
| 8 toilets · 1 bar · 6 food counters · 32 dining seats    |
+----------------------------------------------------------+
```

- **Each box** has the need as its title and a rating out of five. It lists its best branches as headlines, with icons for the best activities. Branches with nothing are left out.
- **The rating** uses the four questions above for the whole hotel, with variety counting for more. Crowds and bad weather are never mentioned. No brochure would.
- **An empty box** still says something in character, such as "Bring a good book!"
- **The bottom line** counts guest facilities for the basics. Staff facilities are not counted.
- **The icons** are one shared set, used in speech bubbles, the planner and here.
- **The words** are chosen from phrases by rating. The map's maker can write their own name, slogan and picture angle.
- **Designer view** adds what guests never see: what is missing, unreachable or never staffed.

**One brochure covers a destination, not a single map.** Sunward is several maps joined by a lift, and its bedrooms will be on others. The `maps` list in its `game.json` already groups them.

**It is worked out afresh each time it is opened.** The saved copy only changes when you save it again.

**Guests read it too.** It is what they know when they book, so it shapes their first wishes. They learn the rest by exploring, by talking and from leaflets. A place that falls short of its brochure disappoints them. Rain and queues are a genuine surprise. Other destinations' brochures go in the leaflet racks and can prompt a day trip.

**Using it in a game.** Everything is in [map_editor/brochure](../map_editor/brochure).

| File | Job |
|---|---|
| `activity_library.gd` | reads the tree, activities and labels |
| `survey.gd` | reads a map and returns places, offers, ratings, basics and problems |
| `destination.gd` | gathers a hotel's floors from `game.json` |
| `sheet.gd` | draws the page, with no buttons, so it can be a texture in the world |
| `picture.gd` | photographs a map |
| `art.gd` | stickers and lettering, also for planners and speech |
| `brochure.gd` | the window, and `page()` for a finished image |

## Who the guests are

Everybody in the hotel has one record in the **register**: guests, staff, people placed on the map and saved characters alike. The record outlives the body. A guest who takes the lift goes up to their room and comes back down later with the same clothes, needs and history. Nothing is written to disk yet, so each new game makes new people. Saved characters keep their looks, name and traits, and get a new age, past and bio each time.

It is about 1997, on an island that does not exist. Day 1 is Friday 4 July.

### Parties

Guests are invented a party at a time: one person, a couple, friends, a couple with friends, or a family. All adults. The number asked for limits the size, so a taxi of three brings three. Couples mostly choose somebody they get on with. About one in six did not.

Families share a surname and take their skin, nose, jaw, cheeks, eyes, height, freckles and natural hair from the same two parents, whether or not the parents came. They share a nature too, apart from about one in five.

Long weekends (3 nights) mostly start on a Friday, working weeks (4 nights) on a Monday, and about a third stay for 7. At the end they finish what they are doing, walk to the lift and go home.

### Traits

Two to four traits are loud, close to 0 or 100. About half of people have a **twist**, a trait that pulls against the loudest one. The rest sit near the middle. Jobs, pasts and families tip the odds. The bio mentions every loud trait.

Two numbers describe any pair. **Click** is how well they naturally get on: similar tidiness, energy and spending, different sociability and adventure, a calm one with a quick one, and shared loves. **Bond** is what they have been through together.

### The files in people/

| File | What it holds |
| --- | --- |
| `names.json` | First names by age, and surnames, in packs |
| `towns.json` | Made-up places to come from |
| `jobs.json` | What they do for a living, pay from 1 to 5, ages, and the traits it tips |
| `pasts.json` | The thing that happened to them |
| `reasons.json` | Why they came, and which parties might |
| `travel.json` | Travel companies: colours, sticker, wealth, parties and which floors they get |
| `voices/dating.txt` | Every line of the bios |
| `voices/planner.txt` | What people write in their [planners](#the-planner) and to-do lists |
| `voices/talk.txt` | Every [conversation](#writing-conversations), and what they scribble about it |

The travel company tells the player about money and mood without saying so. Affluenza Airlines passengers get the top floors. Quick, Cheap & Mostly Safe Air does not.

### Writing bio lines

Open `people/voices/dating.txt` in any text editor. A `#` starts a list and each line under it is one thing somebody might say. Just add lines.

```
# trait/tidiness/high
I *iron tea towels*. It relaxes me.
old | You could *eat off my floor*. I'd rather you didn't.
```

- `*Stars*` light up. Hovering shows the number behind the words.
- Words before a bar say who can use the line: `old` `young` `grown` `single` `married` `divorced` `widowed` `woman` `man` `guest` `staff`. Use commas for more than one.
- Slots: `{first}` `{name}` `{age}` `{home}` `{job}` `{other}` `{rel}` `{ex}`. `{other}` is the person they came with.
- A new job, past or reason needs a list with a matching name. `--check --register` says if one is missing.

The voice is a dating video crossed with a game show introduction. Written for adults who have lived a bit: cheeky, slightly too honest, never crude or cruel, and not jokes about taxes. Plenty of plain lines too. Not everyone is a character. The least used line that fits is picked first, so a full hotel does not repeat itself.

Other voices can be new files in the same folder with the same list names.

### What the player sees

**Info card.** Click a person. The card is live. Drag it anywhere and it stays, or press the pin. Clicking somebody else replaces only a loose card, so you can keep several. A coloured pin floats over that person's head.

**Filofax.** Open it from a card. *Me* has the photo and bio, with a button for all ten traits. *Now* says where they are staying, with whom, what they are doing and how it feels. *Work* is for staff. *People* is everyone they know, and opens their filofaxes too. *Planner* is their day and their [to-do list](#the-planner). *Notes* has their impressions, promises and jokes.

**Hotel register.** F2, then Hotel register. Arrivals with their travel company, room, nights and status, and a page for staff.

Code is in [runtime/guests](../runtime/guests): `maker.gd` invents people, `voice.gd` writes, `register.gd` remembers, `portrait.gd` takes the photos and `desk.gd` looks after the windows.

## Everything we have, sorted

*Italics* are ideas to add. Medical pieces stay reserved for the story event.

### Excitement

| Branch | Active | Passive and ancillary | To add |
|---|---|---|---|
| Fairground | `archery_lane` `axe_lane` | `carnival_sign` `hay_bales` `crowd_barrier` | *hoopla, strength tester* |
| Arcade | `arcade_jim` `arcade_redline` `air_hockey` `coin_pusher` | | *pinball, dance machine* |
| Gambling | `fruit_machine` `citrus_club` `lucky_tide` `ruby_rush` | | *cards, roulette, bingo* |
| Bar games | `pool_table` `pool_table_large` | `bar_stool` | *darts, table football* |
| Sport | `tennis_net` `golf_hole` `golf_kiosk` | `tennis_score` `court_bench` `golf_sign` | *volleyball, a scored match* |
| Music and dance | `activity_dance` `dj_console` `jukebox` | `dance_speaker` `dance_lights` dance floors | *karaoke, live band* |
| Shows | | `circus_pedestal` `circus_hoop` | *ringmaster act, magician, audience seats* |
| Thrills | | | *water slide, diving board, jet ski, rides* |

### Relaxation

| Branch | Active | Passive and ancillary | To add |
|---|---|---|---|
| Lazing | `sun_lounger` `activity_sunbathe` `jacuzzi_grand` `jacuzzi_inflatable` | beach surfaces, `towel_trolley` | *hammock, beach ball, sandcastles* |
| Quiet time | `armchair_club` `armchair_reader` `sofa_modular` `sofa_scallop` `sofa_slatted` | `magazine` `book` `island_newspaper` `reading_lamp` `lobby_coffee` | *fishing, painting* |
| Scenery | `garden_bench` `garden_chair` `outdoor_chair` `sitting_shed` `court_bench` | `courtyard_fountain` flowers, trees, `pergola` `garden_arch` | *sunset spot, stargazing* |

### Wellness

| Branch | Active | Passive and ancillary | To add |
|---|---|---|---|
| Fitness | swimming, `treadmill` `weight_bench` `dumbbell_rack` `mini_trampoline` `yoga_mat` | `hifi_system` `gym_poster` `water_cooler` `towel_trolley` | *group class, `yoga_ball` moves* |
| Pampering | `massage_couch` `salon_chair` `backwash_basin` `hood_dryer` `beauty_couch` `makeup_station` `waxing_couch` `mud_bath` | `marble_pillar` `salon_mirror` `salon_display` | *sauna, steam room* |
| Health (story) | `exam_bed` `operating_table` | `patient_monitor` `saline_drip` `surgical_light` `anaesthetic_machine` `xray_viewer` | *therapy, sick bay rest* |

### Connection

| Branch | Active | Passive and ancillary | To add |
|---|---|---|---|
| Friends | `activity_social` `bar_table` `bar_chair` `picnic_table` | any seats that face each other | *group photo, rounds of cards* |
| Family | `restaurant_chair` | `restaurant_table_4` | *shared games, family outing* |
| Romance | | `restaurant_table_2` `garden_roses` | *hand-in-hand walk, slow dance, proposal* |
| Celebration | | `champagne_bottle` | *toast, cake, party* |

### Discovery

| Branch | Active | Passive and ancillary | To add |
|---|---|---|---|
| Nature | wading at the shore | `butterfly_border` `wildflowers` | *butterfly watching, snorkelling, rock pools* |
| Culture | | `picture_frame` | *museum, local music, market* |
| Trips | | `floor_leaflets` `wall_leaflets` `cork_board` | *dolphins, pirate island, diving, hikes* |
| Learning | | | *cookery, painting and dance classes* |

### Indulgence

| Branch | Active | Passive and ancillary | To add |
|---|---|---|---|
| Fine food | `buffet_table` `bain_marie` | `cutlery_station` `fruit_bowl` | *tasting menu, ice cream, barbecue* |
| Drinks | `bar_counter` `bar_stool` | `back_bar` `bar_optics` `tiki_bar` | *cocktails, wine tasting* |
| Shopping | | `shop_shelves` `gift_display` `holiday_shirts` `shop_counter` | *browsing, trying on, buying* |
| Luxury | | `marble_pillar` | *room service, champagne, suites* |

### The basics

| Basic | Objects |
|---|---|
| Eat | `beach_kitchen` `buffet_table` `bain_marie` `bar_counter` `vending_snacks` `microwave` with `restaurant_chair` `bar_table` `picnic_table` |
| Drink | `bar_counter` `vending_drinks` `water_cooler` `coffee_machine` `small_fridge` |
| Toilet | `toilet` `public_wc` `wall_urinal` with `sink` `hand_dryer` |
| Wash and dress | `shower_single` `shower_double` `shower_head` `bathtub` `sink` `wardrobe` |
| Sleep and the room | `hotel_bed` `bedside` `hotel_tv` `reading_lamp` |

Until bedrooms are built, guests take the lift and use an unseen room for these.

### Work

| Kind | Objects |
|---|---|
| Kitchen and bar | `four_hob_range` `washup_sink` `bar_optics` and the staff side of `bar_counter` `beach_kitchen` |
| Housekeeping | `washing_machine` `ironing_board` `laundry_bag` `clothes_pile` `hotel_bed` making |
| Care | the giving side of `massage_couch` `salon_chair` `beauty_couch` `waxing_couch` |
| Maintenance and desk | `tool_case` `staff_chair` |
| Clinic | `hygiene_station` |

## Still to decide

- What a day trip costs in money.
- How guests notice that a place is too crowded and leave.

## Order of work

1. ~~Activity labels and parts on every object.~~ Done.
2. ~~The survey, the library switch and the brochure.~~ Done.
3. ~~The guest register, biographies, info cards and filofax.~~ Done.
4. ~~Energy and mood, the hotel schedule and shifts.~~ Done.
5. ~~Naps, bed, falling asleep and how full the hotel is.~~ Done.
6. ~~Conversations in stickers, friends finding each other and deciding what to do.~~ Done.
7. ~~Get-togethers: arranging a time, going together, taking turns and watching.~~ Done.
8. ~~The planner and to-do list in the filofax.~~ Done.
9. Guests choosing from the tree, with work or play marked on each action.
10. Ratings and being naughty.
