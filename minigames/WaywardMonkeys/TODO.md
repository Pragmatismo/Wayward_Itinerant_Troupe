# Wayward Monkeys: Macaque Masquerade

Third person 3D. Sneak in, scope out a route, grab something, and then the hard part: getting out with it. Part stealth, part chase, with a lot of monkey parkour.

The living hotel is the engine. Guests, staff and animals run exactly as they do in the sandbox. This game adds a monkey to play, enemies that give chase, missions, story and menus.

**Items marked (?) are suggestions or still open.** Everything else is agreed.

## How it plays

- **Getting in** is stealth. Guests react as their temperament has it: some freeze so as not to scare you, some point and laugh, some scream or shoo.
- **Grabbing something** sets it off. "HEY! That monkey stole my lipstick!" Everybody who saw or heard turns hostile, some more than others, and word spreads from them.
- **Getting out** is the chase. Over things, under things, up trees, away.
- **A clock that counts up.** Nobody has to hurry. Fast times win better medals and a wilder dance at the end.
- **People are faster in a straight line.** Getting away is over, under, round and up, never just running.

| Who catches you | What happens |
|---|---|
| A guest | They take their thing back, or put you out of the nearest window. Food you may keep trying for. Jump, over and over, to wriggle free |
| The cat | You are tumbled and drop the loot. Instinct takes over and you bolt at double speed with a red tint, away from the cat, but can still steer a bit. Reach a tree and you are safe |
| The maintenance man | The net. He puts you back over the fence and keeps the loot. He looks for you anywhere |
| The chef and the waiters | The net, but only in their own rooms. Out of the room, they forget you |

## The shape of it

There is a monkey party, the **Macaque Masquerade**, in the trees by the beach. You turn up with nothing on and your rival is magnificent.

- **A map is a world**, with its own party. The hotel is the first.
- **A world is a run of stages**, each harder. The party starts, you need a hat, you get one, you dance, and your rival has outdone you. Off you go again.
- **A stage** is a list of what to wear and what to bring, and where to run back to. Easy ones want one thing. Later ones want several, from further in. Food goes last, in your mouth.
- **Outfits do not have to make sense.** As many hats as you can, all at once. Sets that belong together are worth more.
- **You choose the order**, and whether to run back and leave something safe at the party or risk it all in one go. Running back costs time.
- **Bronze, silver, gold, diamond**, for time. Each has its own dance, from polite to everybody losing their minds.
- **The last stage of a world** is an outfit nobody could beat. You win, you dance with the one you came to impress, and it all plays back. Then the next world.
- **Free roam** is the whole hotel and no list.

In this order, because each depends on the one before:

1. **Getting away is fun.** Sprinting people, and the moves that beat them. Until this is right, nothing else can be judged
2. **One stage, start to finish**, however rough: party, list, clock, out, back, dance, medal
3. **The rest of the first world**
4. Making it beautiful, and more worlds

## Decide

- [ ] What a net costs: only what you are wearing, or the whole stage. What is safe at the party stays safe (?)
- [ ] Names, looks and manners for the rival and the one you want to impress

- [ ] The monkeys' characters, after running about as one for a while
- [ ] How monkeys talk to each other: stickers only, words, or something else (?)
- [x] Who we are stealing for: somebody to impress, with a rival to outdo, in front of everybody
- [x] Home is the old olive tree in the middle of the trees by the beach
- [ ] Whether home is inside the grounds, or whether we also come in over a fence. The Forest edge has the chain-link one (?)
- [ ] What makes people ignore you one time and mind the next. For now it is who they are, what you have taken, and how you are seen
- [x] After the net the run is over, and you are back at the tree

## 1. Groundwork, in the shared code

- [x] Let the hotel run without a human player
- [x] Give furniture its real shape for the monkey, so it can go under a table and along a shelf
- [x] Use the hotel map as it is saved, whole or in part, so work on it carries over
- [ ] Check it still runs smoothly with the camera low down among everybody

## 2. Playground

One monkey, some furniture, a few trees and a fence. **Do not go on until running about is fun with nothing to steal.**

- [x] A Godot project here, opening straight into the playground
- [x] Walk, run, jump, and land on top of things
- [ ] Get the feel of those right, with the numbers at the top of `monkey.gd` and `tricks.gd`
- [x] Scramble up trees, fences, walls and furniture, and over the top. Roofs are floors
- [x] Run along rails, fences and the backs of things
- [x] Under or over anything in the way, one button each, without losing speed. The choice will matter more once the cat is waiting underneath or the net is coming down on top
- [x] Hang on and wait when not running, for getting into position
- [x] Slide flat out through gaps too low to stand in
- [ ] Slide with nothing in the way, to dodge a net (?)
- [x] Things to swing on, for any map: outdoor shower, fingerpost, clothes stall, washing line, workout bars
- [ ] More of them (?): hanging baskets on brackets, shop signs, strings of lights between posts, ceiling fans, chandeliers, a trapeze
- [x] Spring off walls
- [ ] Change direction in the air
- [ ] Use the tail for swinging (?)
- [ ] Special dashes, starting with a rapid zigzag
- [x] Camera low behind the monkey, keeping out of walls
- [ ] Fade whatever still gets in the way
- [x] Keyboard and mouse, and a controller. Not yet tried on a real one
- [x] Animations for all of it, in the library so every monkey has them

## 3. Loose in the hotel

- [x] Start in the grounds as the monkey, with everybody going about their day and forty guests already staying. **The hotel** on the menu
- [x] Doors open for people, and not for monkeys. Follow somebody through, or find a window. People shut doors behind them more when there is a monkey about
- [x] Windows that open, and that people open and shut
- [ ] Levels made only for this game, if some places want it
- [ ] Speech bubbles when people talk nearby
- [x] Guests react to the player, each in their own way

## 4. First level: the beach bar

Start to finish, however rough.

- [x] Pick up, wear, carry and drop. Stolen things make you easier to spot, and big ones slow you down
- [x] Being noticed: who can see you, hiding up high or under things, keeping still
- [x] Take things from people, shelves and tables, and get them home to a heap under the tree
- [x] Up people, off their shoulders, and between their legs
- [ ] The alarm, spreading from person to person by sight and shouting. So far one shout and whoever hears it
- [x] Guests who chase you for their things, and some who throw you out
- [x] People near by who join in, more of them for better things
- [x] People sprint in a straight line, and cannot turn
- [x] Climbed on, they freeze, and then throw you off or carry you out
- [ ] Tune how many do what, in `folk.json`, once it has been played
- [x] The net, for anybody who is given one: chasing, scooping, slamming, diving, missing and catching
- [x] Maintenance man: looks for you, comes when called, searches when he loses you
- [x] Chef and waiters: the kitchen and dining room are theirs
- [ ] Stealing something sets everybody off, cat included. So far the owner and the caretaker. `stolen()` in `folk.gd` is where to start
- [ ] Wriggling out of a net, once (?)
- [ ] Closing in: more people looking, and exits getting covered, the longer you stay
- [ ] Getting away with it

## 5. The cat

- [x] Hiss, stalk, dash, pounce, tumble, and lose interest
- [x] Panic: red tint, a bit of steering, up a tree to safety. It bolts at 1.4 times its run
- [x] Drop the loot when caught
- [x] A territory round its basket, where it is fiercer
- [ ] Get the odds right with the numbers in `cat.json`, and for this game in `chasers.json`
- [ ] Cats and monkeys who are friends (?)
- [ ] A simpler version for the sandbox, where the cat sees off a monkey that gets inside. Very rare. Maybe the net too, much watered down

## 6. A whole game

- [ ] Start screen, pause, settings and saving
- [ ] Stages as files: time of day, who is about, what to take, the way out and the scenes. A new one should need no new code
- [ ] Story scenes and dialogue, acted out in the real hotel
- [ ] A picture and a few words before each stage: what you need, and where it might be
- [ ] The clock, medals, best times, and a table of them
- [ ] The dances, one for each medal, with the other monkeys in what they came in
- [ ] Several hats at once, in a stack that sways
- [ ] Tell which things make a look, and what odd mixtures are called
- [ ] Sound and music (?). There is none anywhere yet

## Levels

Roughly in order of difficulty.

1. **Beach bar.** Food for somebody you would like to impress. Easy
2. **Butterfly garden.** A picnic, and hampers
3. **The bar.** An early one could be at night with everybody in bed (?)
4. **Kitchen and dining room**
5. **The shop**
6. **The spa.** A comb, or something as good

The same place at another time of day is another level. Later ones are in the middle of a busy day.

## Rules for building it

- Anything another game could use goes in `assets_3d`: animations, the cat, windows, props. People chasing you with nets is only this game's. Only what is purely this game stays here.
- Take control of somebody only while they are needed, then hand them back to their day.
- Set a level up and let it unfold. No scripted guests outside story scenes.
