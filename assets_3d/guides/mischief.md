# Being naughty

Guests sometimes do things they are not supposed to. Nobody has a list of bad things to do. The game works out what is off limits from whatever is on the map, and leaves people to it.

## What counts

| Off limits because | How much | Such as |
|---|---|---|
| It is shut | quite a bit | The pool at midnight, the buffet after hours. A chair in a closed bar hardly counts |
| It is there for the staff to use | more | Anything whose only activity is in the `work` need, unless guests get food or drink from it |
| Nobody is serving, so they do it themselves | more | Any counter that is set to staffed |
| It is in a part of the map painted **Staff** | light, medium or strong, like the paint | Wandering about round the back |

These add up. A new object, a new closing time or a bit more paint is all it takes to give people new ideas. A map with nothing shut, no staff areas and no staff equipment has nobody misbehaving on it.

## Who does it

**Nerve** comes from their traits: breaking rules, wanting adventure and wanting fun. A drink, a good mood, late nights and friends close by all help. Being told off takes some away, and getting away with it adds a little.

Now and then somebody with enough nerve gets restless for an hour or so. While that lasts, things that are off limits join the usual list of things to do, and bed can wait. They go up against everything else, so distance, tiredness and taste still matter. Staff nearby put people off, and somebody already doing it makes it look better.

It also comes about in other ways:

- **Closing time.** Somebody already in the pool may not get out.
- **Thirst.** With nobody behind the bar and nobody looking, they may pour their own.
- **Dares.** Friends talking late may put each other up to it, and go together.
- **Joining in.** Somebody who sees it may think it looks fun.

## Being seen

The game notices what people are doing, however they came to do it. That includes you. Anybody awake with a clear view may spot them. Walls block the view, and the dark helps outdoors. Then it is down to who saw:

- **Staff** come over and have a word, or let it go if they are easy-going or fond of them.
- **Sticklers** go and find a member of staff. If there are none about, the short-tempered ones do the telling off themselves.
- **Everybody** remembers it, and tells people. The story picks up a sticker each time it is passed on.

Somebody who is caught gets out, gets down or moves on. Some are mortified and some enjoy it. The third time in one night, they go to bed. It all goes in filofaxes and turns up in [reviews](reviews.md).

## Changing it

- **F2 → Sandbox → Conversations → Naughtiness** runs from nothing to double.
- `people/voices/mischief.txt` has what they were up to and what gets shouted at them.
- `people/voices/talk.txt` has the conversations: `# scandal`, `# own up`, `# saw you`, `# caught`, `# telling` and `# dare`.
- `# up/mischief`, `# up/caught` and `# down/caught` in `people/voices/reviews.txt` are for reviews.

The code is in `runtime/mischief.gd`. `wrong(person, thing)` says how far off limits something is and why.

## Checking

```
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --mischief
```
