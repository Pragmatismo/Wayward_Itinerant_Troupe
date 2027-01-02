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
| The maintenance man | The net. He carries you back to your tree and takes what you had. He looks for you anywhere, but only if you are indoors or carrying something stolen |
| The chef and the waiters | The same net, but only in their own rooms. Out of the room, they forget you |

None of it ends a stage. It costs time.

## The shape of it

There is a monkey party, the **Macaque Masquerade**, in the trees by the beach. Marigold must be seen with the best dressed monkey there. She loves Marmaduke, who turns up with nothing on. Montague comes from a better family and is magnificent.

- **A map is a world**, with its own party. The hotel is the first.
- **A world is a run of stages**, each harder. The party starts, you need a hat, you get one, you dance, and your rival has outdone you. Off you go again.
- **A stage** is a list of what to wear and what to bring, and where to run back to. Easy ones want one thing. Later ones want several, from further in. Food goes last, in your mouth.
- **One of each**: hat, glasses, neck, cape, bag, and food in the mouth. Every hat at once is for bonus stages, later.
- **You choose the order**, and whether to run back and leave something safe at the party or risk it all in one go. Running back costs time.
- **Bronze, silver, gold, diamond**, for time. Each has its own dance, from polite to everybody losing their minds.
- **The last stage of a world** is an outfit nobody could beat. You win, you dance with the one you came to impress, and it all plays back. Then the next world.
- **Free roam** is the whole hotel and no list.

In this order, because each depends on the one before:

1. **Getting away is fun.** Sprinting people, and the moves that beat them. Until this is right, nothing else can be judged
2. **One stage, start to finish**: party, list, clock, out, back, dance, medal. Done, and ready to be played
3. **The rest of the first world.** Six stages are there, as a first guess at the lists, the times and who is about
4. Making it beautiful, and more worlds

## Decide

- [x] What a net costs: whatever you are carrying, and the time it takes to go back for it. What is home stays home
- [x] The three of them: Marmaduke, Marigold and Montague. Short, formal and terribly well brought up
- [x] How they talk: squeaks, with subtitles
- [x] What the second world is: the Old Harbour, on market day
- [ ] More to tell Marmaduke apart from any other brown monkey (?)
- [x] Who we are stealing for: somebody to impress, with a rival to outdo, in front of everybody
- [x] Home is the old olive tree in the middle of the trees by the beach
- [ ] Whether home is inside the grounds, or whether we also come in over a fence. The Forest edge has the chain-link one (?)
- [ ] What makes people ignore you one time and mind the next. For now it is who they are, what you have taken, and how you are seen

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

- [x] Title, stages to choose from, and best times that are kept
- [ ] Settings
- [x] Stages as files. A new one needs no new code
- [x] The party before and after each stage, getting later and better dressed
- [x] The clock and medals
- [ ] Get the medal times right. They are guesses until each stage has been played a few times
- [x] The dances, wilder for a better medal
- [ ] Playing it all back at the end of a world
- [ ] Story scenes and dialogue, acted out in the real hotel (?)
- [x] Keep the hotel ready behind the party
- [x] Plainer way home, and ticks for what is on
- [ ] Bonus stages. Every hat at once, in a stack that sways
- [ ] Tell which things make a look, and what odd mixtures are called
- [x] Something to dance to at the party. To be replaced with proper music at the same speed
- [ ] Sound and music in the hotel (?)

## 7. The Old Harbour

A tall, cramped, noisy little port, the same years as the hotel. Six stages through one day: the boats landing at dawn, the market opening, the midday crush, siesta, the evening procession and the fireworks. The party is the Captain's Ball, on the deck of Papa's boat, and Montague comes as an admiral.

- [x] Houses, arches, steps, quays, boats, stalls, awnings, lines and roofs, for any map
- [x] Canvas that bounces, ropes to run along, and getting round ledges and eaves
- [x] A first layout to run about in
- [x] Curtains, speakers and lamps to go round the cinema on, poles along the galleries, ropes of flags, balloons, and a soft play
- [x] A proper counter in the jeweller's
- [x] A flat roof over the shops, with a garden nobody planted, skylights to drop in by, and a shed with a party in it
- [ ] Move things until the routes are right, by playing it
- [x] Odds and ends: shop signs, posters, geraniums, a statue, a cannon, nests
- [ ] Toys: a crane hook to ride, a handcart that rolls down the street, barrels to set going
- [x] A bell to ring in the bell tower. Everybody looks up to see what time it is
- [ ] Boats that rock
- [x] Stallholders with brooms, each minding their own stall. Fishermen with landing nets on the quay
- [x] Harbour cats with a patch each
- [ ] Bribing them with fish. A dog on a long rope
- [x] Gulls that steal the hat off your head, and a pelican
- [x] Naval clothes: captain's hat, gold braid, medals, spyglass. The last hat is on the ferry captain
- [x] People: stallholders, fishermen, sailors ashore, locals and tourists, and things for them to do
- [x] The Captain's Ball
- [x] The six stages. At the fireworks everybody looks up at each bang
- [ ] Get the medal times right, by playing it

## 8. The Garden Party

Lady Crumpington is giving a garden party, and everybody who is anybody has come, along with the mayor. The hotel is about getting in and the harbour is about going up. Here it is nearly all open lawn, so it is about **hiding in plain sight**: under a tablecloth, over a hedge, or up on a plinth with one arm out.

### The place

- [x] The hall, orangery, stables, terrace, statues, fountain, temple, bridge and gates, for any map
- [x] Topiary to climb: ten animals, chess pieces and shapes, knot gardens, and arches for a hedge
- [x] Marquee, pavilions and parasols that bounce, long tables to hide under, bandstand, croquet, gilt chairs, limousines
- [x] The gardener's corner: greenhouse, wheelbarrow, hose
- [x] A first layout to run about in, with a maze and a hollow oak to live in
- [ ] Move things until the routes are right, by playing it
- [x] A bell in the clock tower over the stables, to ring
- [x] Flags on the cars, to steal
- [x] **Ring the bell and tea is early.** Whoever is serving comes out at a run with every tray they have
- [x] It works twice. After that the butler has a word
- [x] Rain that comes on properly, for the cloudburst. Everybody runs for a roof, with puddles, and an umbrella or two
- [ ] A croquet ball that rolls when it is hit, and trips people up

### Hiding

- [x] Stand still on an empty plinth and pass for a statue. Works best from a distance, and hardly at all in a pink hat
- [x] Under a cloth nobody can see you, but a corgi can smell you
- [ ] The cloth twitches if you move
- [x] In among the topiary, still, beside another monkey made of yew

### Who minds

| | What they do | What to do about it |
|---|---|---|
| **The corgis** | Four or five of them, very low and extremely cute, all belonging to her ladyship. They follow where you have been, not where you are, in a line, and bark when they find you. They cannot jump, or climb, or go up steps with any dignity | Get up on something. Cross water. Drop a sausage roll, and they forget all about it. They sulk if you go without leaving one |
| **The peacocks** | They do not chase. Come too close and up goes the tail, and then the scream, and every head on the lawn turns to look | Go round. Or set one off on purpose at the other end of the garden |
| **The head gardener** | Minds his beds and his hedges. Tread on a flower and he is after you with the hose, which knocks you off whatever you are on and washes off anything loose | Keep to the grass. Stand on the hose |
| **The butler** | Never runs. Never hurries. Is there when you turn round, with a silver tray, and takes back what you have as if you had offered it | He uses doors and paths, so he can be got lost in the maze. Never look at him and he gets nearer |
| Waiters, the chauffeur | Mind the marquee and the cars | |

- [x] Corgis that follow a scent, bark, sit under whatever you are up, and can be bought with a sausage roll
- [x] Peacocks that scream and give you away, a feather to steal, and hens who take no notice
- [x] The gardener with his hose, the butler with his tray, and footmen who mind the tables
- [x] Stand on the hose. He looks down the end of it
- [x] The corgis go where her ladyship goes. They know her already, and will still follow anybody they like better

### Who comes

- [x] **Her ladyship**, a tiara and a great deal of front. The corgis go where she goes
- [x] **The mayor**, in a chain so big that he has to lean back
- [x] The vicar, who does not wish to be any trouble. The colonel, asleep. The lady novelist, taking notes. The judge of the roses, who has been offered things. The bank manager and the bank manager's friend. Two old ladies who have come every year and were never invited
- [x] The string quartet, the caterers and the chauffeurs
- [ ] The young people behind the bandstand
- [x] What they do all day: tea, croquet, gossip, the flower show, getting lost in the maze, speeches and waltzing on the terrace. Each goes in as a pastime, so any map with the furniture has them

### To steal

- [x] Enormous hats and fascinators, pearls, a parasol, an ear trumpet, a monocle, a fox fur that looks back, a rosette, a croquet mallet, and the colonel's moustache
- [x] A cake that has to be carried without dropping it. Running is what drops it
- [x] **The tiara and the mayor's chain**, off the people who are wearing them

### The six stages

All six are in `worlds/garden/stages`.

1. **The marquee goes up.** Early, with only caterers, gardeners and the corgis' breakfast. A flower for the buttonhole and something for the head
2. **The guests arrive.** Cars up the drive and hats getting out of them. The first enormous hat
3. **Croquet and the roses.** The judging. A mallet, and a rosette that somebody else won. The gardener is at his worst
4. **Tea.** Everybody is sitting down, so everywhere is watched. Pearls, a parasol, and the cake
5. **The cloudburst.** Everybody runs for the marquee and stays there, and what you need is in there with them. The lawn is empty, and the corgis hate the wet
6. **The ball.** Lanterns, the terrace and dancing. The tiara and the chain, both, with the whole county after you

### The party

- [x] In the orangery, after dark. Montague arrives as Lord Montague of somewhere that changes, and turns out to be the under-gardener
- [ ] Medal times, by playing it

## 9. The Mall

The Halcyon Centre, on a Saturday in about 1988. Everything is under one roof, so getting in is easy and it is all about **getting out again**. There is a whole floor that hardly anybody else can reach, and a great many hands on the one below.

### The place

- [x] A first layout to run about in: entrance, shop fronts, glass roof, bridges, food court and the cinema
- [x] Level 2, which never opened, for going round above everybody
- [x] Trees in tubs, the old fig, fountain, rides, photo booth, phones, carts
- [x] Shops with something in them: clothes, videos, beauty, arcade, records, and the start of the rest
- [x] A cinema that shows real films, one after another
- [ ] Move things until the routes are right, by playing it
- [ ] Escalators that go. Up one is a fast way out, and down the other is a treadmill
- [x] The rides go when somebody sits on them
- [ ] And when you do, and play a tune that everybody can hear
- [ ] Inside the photo booth nobody can see you. It takes four pictures anyway (?)
- [x] The pet shop opens, and everything in it gets out. Parrots undo the other cages, and the snake is worse than the cat
- [x] Shoppers, staff and security, with things to do in all the shops
- [x] People throw coins in the fountain
- [ ] And you can have them back out
- [x] It is dark in the cinema
- [x] And everybody is looking the other way
- [x] A microphone somebody has left switched on
- [x] A monkey keeping still among the shop dummies is a shop dummy

### Who minds (?)

- [x] Security: Barry, who has a torch and a bad knee, and Wayne, who does not
- [x] Len from animal control, upstairs, who is there for a snake. And the snake, who is there for Len
- [ ] And somebody watching you on a little screen
- [ ] Desiree on the perfume counter, who sprays first. She is there, and sprays everybody else
- [ ] The video shop, who will have that back by six
- [ ] Maureen the usherette, who finds you with a torch. She is there, and finds everybody else
- [ ] Kevin in the chicken, who cannot see his feet. He is there

### To steal (?)

- [x] Videos, wigs, shoulder pads, a portable telephone, a briefcase, the last reel, the mascot's head, a cap off Security and the tiara under glass
- [ ] Roller skates, a walkman, one shoe

### Then

- [x] Six stages, and a party on the roof
- [ ] Medal times, by playing them. They are guesses

## 10. The Farm

Furrow’s End, on a warm afternoon. Big animals, friendly people and three professionals.

- [x] A place to run about in: yard, barn, stables, milking parlour, paddock, cow field, sheep, kitchen garden, meadow and hay barn
- [x] Horses and cows to climb on and go wherever they are going
- [x] A horse that will not be sat on the head of
- [x] Sheep that bounce, and ducks
- [x] Sheepdogs that work together, go over fences, leave one way open and move the cow you are on
- [x] The farmer, the milkmaid, the stable hand, the gardener with his hose, and a picnic with bicycles
- [x] A lady with a riding crop and standards
- [x] A picnic for two by the lake, and people who came to play with the dogs
- [x] Six stages, from milking to harvest home, and a barn dance outside the hay barn. Montague has gone into land
- [x] Supper tables and lanterns in the yard
- [x] Horseshoes over the stable doors, where only a horse can reach, and being thrown by one with everything still on
- [x] Three ways to knock Davina over and have her crop
- [x] A good many more people, with a shop, strawberries, easels and yoga to keep them busy, and hats
- [ ] Move things until the routes are right, by playing it, and then see whether the medal times are

### Suggestions (?)

- [ ] Hens, all over the yard, in everybody's way. And a cockerel who minds
- [ ] The tractor goes, slowly, and you can be on it
- [ ] Gates a monkey can open, so that everything gets in with everything else
- [ ] A scarecrow to stand in for. And then to dress
- [ ] Pigs, and mud, which comes off on people

## 11. The River

Lower Dabbling, on the hottest day of the year.

- [x] A wide river from one side of the map to the other, that goes somewhere, with an island and a ford
- [x] Trees over it, boughs to run along, vines, and a creeper from one side to the other
- [x] Rubber rings, air beds and rafts that drift, give and tip, with people on them
- [x] Swimmers to tread on
- [x] People from before, on their day off, a lifeguard with a chair, and a man after a fish
- [x] Gulls, and a pike. What it drops floats away
- [x] Sun loungers, tents, drinks that come round, dragonflies, and what it all sounds like
- [ ] Move things until the routes are right, by playing it
- [ ] Six stages, and a party

### Suggestions (?)

- [ ] A swan, who considers it his
- [ ] A punt with somebody in it, going slowly from one end to the other
- [ ] A party on a raft. Papa has taken the river

**After this:** the village fête, with everything that was too common for her ladyship. Then a night train, long and thin, with a roof to run along.

## Levels

Places to send somebody, for lists that have not been written yet. Roughly in order of difficulty.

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
