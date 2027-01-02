# Pastimes

A pastime is a job for somebody on holiday: beach time, a night at the bar, enjoying the flowers. It says what to wear, where to be, what people do there and roughly how long for. Each is one file, `assets_3d/pastimes/<id>.json`, and what people do is made of [behaviour chains](../character_editor/README.md) in `assets_3d/behaviours/pastimes`. Edit both in Character Studio under **Pastimes** and **Behaviour**. A project's own files go in its `pastimes` and `behaviours` folders and are used first.

They include: beach time, pool time, hot tub, spa day, a night at the bar, dancing, arcade, workout, tennis, crazy golf, the fair, floral beauty, a quiet hour, a long meal, shopping, a turn round the harbour, a morning round the market, the lantern walk, a garden party, croquet, getting lost in the hedges, the flower show, a few words, a waltz, a picnic, a day on the farm, life drawing, yoga with sheep, a day on the river, gone fishing, round the shops and the pictures.

## Where

Nothing has to be painted. Without paint a pastime happens wherever enough of the right things are close together, and `place` in its file says what those are. Paint an area in the map editor under **Overlays → Pastime areas** to take charge of it:

- An area is Low, Medium or High. People keep to the stronger parts and leave the area only for needs, such as the toilet.
- Anything inside that has something to do with the pastime belongs to it. The editor highlights those pieces and says what is missing.
- One pastime can have several areas. A butterfly garden and a rose garden can both be *Enjoy floral beauty* and are chosen separately.
- Areas may overlap. A beach bar can serve the beach and a night at the bar.
- Once a pastime has an area on a floor, only its areas count there.

## How it goes

1. **Choosing.** People pick one when they have a gap, or write it in their planner the night before. It has to be open, reachable, the right time of day and long enough to be worth the walk. After that it is who they are (`suits`), what they love, how busy it is, the weather, how far, and what they did last. Friends may join them (`share`), and couples who are getting on nearly always do.
2. **Getting changed**, if it asks for clothes. See below.
3. **Being there.** `Arrive` tasks happen once, first. Then `Main` and `Easy` tasks and the things in the area take turns, with rests, chats, needs and wandering in between. Tired people take it easy. Doing the same thing twice running is unlikely.
4. **Are we still having fun?** They ask every ten to fifteen minutes. Mood, energy, company, how long they had in mind, crowds and the weather all count. There is no hard limit in either direction. Rain is asked about again and again: a shower is worth sitting out, and people shelter if there is a roof. A storm sends nearly everybody in.
5. **Going.** `Leave` tasks, change back, then a good while of pottering before the next one.

Work, bed, a trip, an event, an inked plan or being played by you ends it at once.

In the sandbox **F2 → Pastimes** lists what is going on where. Click somebody first to send them to one, whatever the hour.

`pastimes.under_way(id, share)` starts some of whoever is staying in the middle of one, for a place that has been going a while before anybody looked.

## Clothes and modesty

`wear` is a wardrobe group: swimming, relaxing, formal, sports, wet-weather or sleeping. Everybody finds something of their own. `uniform` asks for exact pieces instead, as a job does. `keep_on` leaves them in it afterwards. `brings` is a list of things to have in one hand the whole time, as the lantern walk does. It has to be something [pawn.gd](../runtime/pawn.gd) knows how to carry. An entry can end in a body, `lace_parasol|Blush|mara`, if it is only for one, and an empty one is nothing at all. Nobody with something in their hands is asked to dance, so leave a good many empty.

Where they change depends on their **Modesty**. The brazen do it under a towel where they stand. Others walk to somewhere private, and the more prudish they are the further they will go and the more private it must be. Paint the **Private** layer to say where that is. With none painted, toilets and showers will do. If nowhere is near enough they go up in the lift. Nobody is ever seen without something on.

## A towel of their own

On the beach people put down a towel and it keeps their place. They walk off, swim, build something and come back to the same one. It is picked up when they go, unless it starts to rain and they are not very tidy. Then a cleaner has to.

## The file

```json
{
  "id": "beach_time", "name": "Beach time", "description": "A towel, the sea and nowhere to be.",
  "icon": "bucket", "wear": "swimming", "minutes": [60, 300], "when": "morning midday afternoon",
  "fair": true, "most": 6, "share": 80, "suits": {"fun": 0.5, "modesty": -0.4},
  "place": ["sea_swimming"], "ground": "beach", "at_least": 3,
  "things": {"sunbathing": 45, "beach_food": 55},
  "tasks": {"beach_swim": {"enabled": true, "lane": "Main", "weight": 100}}
}
```

| Field | Meaning |
|---|---|
| `parent` | Take everything from another pastime and change some of it, as jobs do |
| `minutes` | A short visit and a long one. Only an idea of how long |
| `when` | Parts of the day it can start in: morning midday afternoon evening night. Empty is any |
| `fair` | Not worth starting in the rain |
| `most`, `share` | Biggest group, and how likely friends are to come along |
| `suits` | Traits it appeals to, from -1 to 1 |
| `outdoors` | When nothing is painted, only things with nothing over them make a place for it |
| `place`, `at_least`, `ground` | Activities or models that make a place for it when nothing is painted, how many, and what they must stand on |
| `things` | Activities or models they use there without a chain, and how much |
| `tasks` | Chains, with a weight and a `lane`: Arrive, Main, Easy or Leave. A chain can be in several, such as `"Main Easy"`. In Arrive and Leave the weight is the chance out of 100 |

An id must not be the name of an [activity](guests.md).

## Chains for pastimes

Give a chain the need `pastime`. `counts` is the activity it stands for, and `company` means the people they came with probably join in. Besides the ordinary steps there are:

| Step | Argument | |
|---|---|---|
| Act | `take_a_photo\|sketch look` | One of these clips from `animations/default/prop`, facing what they walked to (`look`), the water (`sea`) or their company (`mate`) |
| Stroll | `shore 3` | Three legs of a walk: `shore`, `flowers`, `zone`, `spot` (their towel), `music`, `floor` (somewhere to dance), `people`. `@harbour` goes up to something labelled with that activity, to look at it. Boats are looked at from the quay |
| Creature | `fetch collie corgi` | Something with an animal: `stroke`, `fetch`, `feed`, `photo` or `look`, and which kinds. Leave the kinds out for any. Only offered where there is one |
| Spot | `lie_down,bask*1-2` | Something on their own towel, which goes down first if need be |
| Activity | `activity_calm sit,breathe` | A scene that needs no furniture |
| Share | `activity_bar_fun joke\|sing` | A scene for two, with somebody they came with |
| Place | `sandcastle` | Put something new down to work on. It does not last for ever |
| Swim | `sea`, `pool`, `dive`, or `about` and what for, such as `about ring\|about` | The last is for [rivers and lakes](river.md) |

Use, Activity, Spot and Share take a list of actions. `|` is a choice, `*2-3` repeats it, and whatever is needed to get from one to the next is filled in, so `sit,knit*2,stand` and `knit*2` both work. `@armchairs` in the models of a Use or Find step is anything labelled with that activity.

A chain is only picked when it can be done where they are. The first step must work, and so must any later step that uses an object and goes to Finish on `no`. That way nobody flexes for a machine nobody has. Objects the chain puts down for itself (`$`) do not count.

## A garden party

Put down a **Long table with a cloth**, a marquee or a few round tables and people hold a garden party there: tea, champagne, being introduced, comparing hats and repeating things. Croquet needs hoops, the flower show a **Table for the flower show**, a few words a **Stand for a speech**, and the hedges any four pieces of topiary.

- **The tea table feeds people.** Whatever is on it, they eat or drink it standing there. `eaten_there` in [services.json](../services.json) lists furniture like that.
- **A waltz** needs a string quartet: up to four **Seats in a string quartet**, one of each instrument, and people with the **Musician** job. Each part of the tune is its own file in `music`, and only the ones somebody is playing are heard. [strings.gd](../runtime/strings.gd) keeps them together, and `source/generators/quartet_music.py` wrote the tune.
- **Staff** are the **Butler**, **Footman**, **Head gardener**, **Chauffeur** and **Musician** jobs. None of them needs a zone.
- **Guests dressed for it** come from the **Gentry** [group](guests.md#not-only-tourists).

Models are made by `party_props.py`, `party_hats.py` and `garden_party.py`, and everything people do by `party_motion.py`, all in `source/generators`. `--check --party` tests the lot.

## A day at the shops

A picnic is in [Farms](farm.md#visitors). Round the shops, at the pictures and looking in the pet shop are in [Cinemas and malls](mall.md#what-people-do-there).

## Adding to it

- **A new thing to do:** make the motion or scene, make a chain, add it to the pastime.
- **A new pastime:** copy the nearest file, give it an icon from `stickers`, add `plan/<id>` lines to `people/voices/planner.txt` and `memory good/<id>` lines to `people/voices/pastimes.txt`.
- **The ones that come with the library** are written by `source/generators/pastimes.py`. Motions are in `pastime_motion.py`, scenes and things to do on comfortable seats in `pastime_scenes.py`, hand props in `pastime_props.py`, and the dartboard, strength machine and carts in `pastime_fixtures.py`. Scenes without furniture are listed as `PASTIMES` in `character_editor/interactions.gd`.
- **Check it:** `--check --pastimes` tests every file, chain, clip and scene name, then plays a beach, a pool and a garden.
