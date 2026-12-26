# Reviews and how everybody feels

Guests remember their stay and about half of them write something down. The guest watch panel shows how everybody feels right now.

## Reading them

**F2 → Reviews**, or click the star in the guest box.

- The left page has the rating from the last 40 reviews, what people keep praising or moaning about, and staff mentioned by name.
- The right side has the reviews themselves, newest first.
- **Ask somebody** hands a card to a guest who is still here.
- **Word gets round** lets the rating change bookings, from 30% fewer to 20% more. Three and a half stars changes nothing. It takes several reviews to have much effect. Switch it off to keep the hotel exactly as busy as the schedule says.

A guest's filofax, under **Now**, says what they would give the hotel so far.

## Guest watch

The guest box shows average mood, energy and enjoyment for everybody staying. Double-click them for the **Mood & energy** page.

- **Mood** is how they are in general. It moves slowly.
- **Energy** is how much they have left before they need to sleep.
- **Enjoyment** is how much they like what they have been doing for the last few minutes. 50 is take it or leave it.

The top graph is the averages over time, shaded from the lowest guest to the highest. Underneath there is a dot for every guest. Anybody well away from the rest is named. Hollow dots are upstairs, asleep or out. Click a dot for their card. Click Mood, Energy or Enjoyment to change what the dots show.

## How a review comes about

1. While guests are awake, the game keeps their average mood. The last few hours count for more.
2. It also keeps the things that stuck: activities they liked or hated, being served or kept waiting, sleep, new friends, day trips, events, mess, rain, noise, and not finding a toilet. The same thing again adds a little less each time.
3. Stars come from both, plus how easy they are to please, plus luck.
4. When they leave, whoever booked is likeliest to write. So is anybody very happy or very cross. It can be a comment card, the visitors' book, or a letter that arrives one to four days later.
5. The writing picks from what stuck. Happy people mostly mention good things and cross people mostly bad ones, but not always.

## Adding lines

Everything they can say is in `assets_3d/people/voices/reviews.txt`. Add lines under any heading. The top of the file explains the headings, who can say what, and the gaps such as `{who}` and `[1]`.

A new activity uses the lines under `up/any` and `down/any` until it has some of its own, such as `up/croquet`.

To have something new turn up in reviews, say what it is when it changes somebody's mood:

```gdscript
g.feelings.moment(p,"negative","trapped in the lift","",{"topic":"lift"})
```

Then add `# down/lift` to the text file, and a name for it in `TITLES` in `runtime/guests/reviews.gd`.

## Checking

```
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --reviews
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --guest-monitor
```
