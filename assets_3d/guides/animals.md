# Animals

Cats, corgis, sheepdogs, rabbits, tortoises, horses, cows, sheep, ducks, gulls, peacocks, parrots, budgies, snakes and macaques that go about their own business. Each has a temper of its own, and people react to it according to theirs. Nobody is ever hurt and nothing is ever caught.

## Three ways to have one

| | How | What happens |
|---|---|---|
| **A pet** | Place a **Cat basket**, a **Corgi bed** or a **Dog kennel** from Furniture → Beds, or a **Peacock perch** or **Peahen nest** from Landscaping → Structures. A **Duck house** from Landscaping → Lakeside goes in water | One comes with it, in the coat the variant is named after. Rename the bed and that is its name. It sleeps there, comes back to it, and is friendlier than a stray |
| **Living wild** | **Overlays → Animal areas**, choose which and how many, and paint | They live inside the area and never leave it. Paint a wood and you have a monkey walk |
| **Visiting** | Nothing. They come over any edge with their sort of scenery | A few call in during the day, stay an hour or three and go home the way they came |

Macaques come from a Forest edge, gulls from Beach or Ocean, stray cats from Grassland or Savanna, and now and then a peacock or a hen from Grassland. Corgis and sheepdogs always belong to somebody, and horses, cows and sheep stay in the field they were put in. **Wild visitors**, at the bottom of the **World** tab, sets how often each one comes and which edges it uses. How it gets in depends on the edge's barrier: monkeys climb a fence, cats slip through and gulls fly over. Visitors stay away in the rain and from maps marked `staff_only`.

**F2 → Sandbox → Animals** lists who is about, finds them, and calls one in.

## In a cage

A parrot cage, budgie cage, rabbit hutch, pen, tortoise table or snake tank from Equipment → Pets, or a [loose box or milking stall](farm.md), comes with what is in it, in the coat its variant is named after. They get on with things in there and have a word with whoever is looking.

- **Open one** with **E** beside it, or **F** if you are a monkey, and out they all come.
- **Parrots undo latches.** One that is loose goes round and lets everything else within 13 metres out, and the snake last. That is `undoes` in its file, from 0 to 1.
- **They find somewhere to be.** Birds go up to anything with `roosts`, and everything else goes for a run about. After nearly three hours they go home to be fed.
- Now and then, and it is not often, one of them lets itself out.

A kit says so with `keeps`, by variant if they differ. The model wants a **Shut** and an **Open** state.

| In `keeps` | |
|---|---|
| `species` `coats` `size` | What is in it, which colours, and how big beside an ordinary one |
| `spots` | One animal for each: x, y, z and which way it faces |
| `states` | What the two states are called, shut first |
| `latch` `out` | Where the latch is, and which way is out |
| `does` | Clips it goes through in there |
| `calm` | It leaves a monkey alone once it is out |

`roosts` in a kit is a list of places a bird would sit: x, y, z, and which way is off it, x and z. The code is [cages.gd](../runtime/animals/cages.gd).

## Sitting still

An animal keeps some distance from people. How much depends on how timid it is and on what they are doing.

- Walking about is normal. Running nearly doubles the distance. Coming up slowly shortens it.
- **Somebody who stays still** gets easier to be near every minute. Mostly the animals carry on as if they were not there, closer and closer. Now and then one comes over for a look, and then loses interest for several minutes. Get up and most of them go.
- **Trust** grows from being near somebody calm, being fed and being stroked. Shooing and rushing at them loses it. A pet's trust is its own. Wild animals share theirs with the rest of their kind.

It lasts until the game is closed.

Pressing **E** near one offers **Stroke** (cats, dogs and anything else with `stroke`), **Throw the ball** (corgis), a peanut or a biscuit, and **Shoo**.

## People

Whether somebody is charmed, bothered or frightened comes from their traits, how cute, majestic and scary the animal is, and what it has been up to. About one guest in nine cannot be doing with a particular kind at all.

- **Charmed** guests go for a look, take a photograph, throw a peanut, or throw a ball for a dog until one of them has had enough. They stroke a cat, kneel down and make a fuss of a dog, rub its belly if it goes over on its back, or pat a horse on the neck.
- **Bothered** ones wave it away.
- **Frightened** ones move off smartly.

Anybody can also be sent to do it by a [pastime](pastimes.md#chains-for-pastimes), with the step **Creature**. They call the dog over, or go round to the side of something large, and do not start until it is ready.

| In the species file | |
|---|---|
| `fuss` | What people do to it, and what it does meanwhile: `{"fuss_the_dog":"stand","rub_a_belly":"flop"}`. Without it, it is stroked like a cat |
| `fond` | What they say while they do |

It counts towards their mood and their [review](reviews.md), goes in the filofax, and gets told to other people. What they say is in [animals.txt](../people/voices/animals.txt), under *wildlife* in [talk.txt](../people/voices/talk.txt), and under *animal* in [reviews.txt](../people/voices/reviews.txt).

## Company

What they do about one another, and about people they like, is in [company.gd](../runtime/animals/company.gd). Each is a habit, so any animal with the clips for it can be given it in its file.

| Habit | |
|---|---|
| `follow` | Trots along at the heels of whoever it thinks most of, and sits down when they stop |
| `romp` | Finds another of its own kind, bows, and one chases the other |
| `zoom` | Flat out in no direction for no reason |
| `chase` | Goes barking after anything in `chases`, by kind or family. Birds take off. Cats do not, and it regrets it |
| `beg` | Sits up beside somebody who is eating. They may give in |
| `bowl` | Eats or drinks from any kit with `feeds`, such as a dog bowl. Cats use them too |
| `toy` | Takes one of its `toys` off somewhere and chews it. It leaves it where it finishes |
| `roll` | Over on its back |
| `show` | Puts its tail up for whoever is in `fancies`, or failing that whoever is there. People stop and take photographs. Hens find something on the ground |

| `repeat` | Says something, or says again what it heard somebody say. `repeats` is how many metres off it can hear them |
| `coil` `lurk` | For something with no legs: winds itself up somewhere quiet, and stays there |

`fears` lists kinds it gets away from. Budgies have `flocks`, so when one goes they all go. `calls` is what a bird says: `hello`, `happy`, `cross`, `fed`, and `told` for when it sees a monkey with something that is not its own.

`fetches` is what it brings back when thrown, and `treat` is what people throw it to eat. A bird with `bluff` puts its tail up at somebody too close instead of moving, that often from 0 to 1. `sheds` is something it leaves about after a preen, how often, and the most there may be on one floor.

## Noises

`sounds` in a species file says which recordings go with which clip. `far` is how many metres off it can be heard, `loud` is 0 to 1, and `rest` is the fewest seconds between two. `says` in the clip has the frames. Anything heard from 14 m or more makes people look round. **F2 → Sandbox → Animals → Barking and screaming** turns them down or off.

The recordings are made by [animal_sounds.py](../source/generators/animal_sounds.py) and are in [animals/sounds](../animals/sounds). A project can have its own of the same name. Connect to `animals.cried(animal, far, about)` to do something about a noise. `about` is what it is barking at, if that is something it is after.

## Trouble

Monkeys carry off small loose props and throw them, eat any food they find, and pull rubbish out of bins. **Monkeys also take hats.** Somebody standing or sitting still out of doors has one up on their shoulders and off again with whatever is on their head, staff included. The monkey wears it, just out of reach. Its owner throws it a peanut from their pocket, it eats that and throws the hat back, unless it holds out for another. A few people lose their temper and chase it instead, and it drops the hat for them to fetch. After three peanuts they let it keep it until it is bored. The player is left alone, but a peanut from the player does just as well. Gulls clear up dropped food and take it out of people's hands. Whatever is thrown lands somewhere people can reach.

If a visitor has made a nuisance of itself, whoever is bothered by it calls for [maintenance](maintenance.md). He drops what he is doing, or comes up in the lift, and chases it until it leaves. He never catches it. It counts as a reactive job in the staff figures. This is the *Chase off an animal* task, so any job can be given it. Pets, and animals inside their own area, are left alone.

## Dancing

Now and then a monkey with nothing to do gets up on its hind legs and dances, and any others near enough to see it usually join in. **F2 → Sandbox → Animals → Dancing monkeys** is how often: never, once in a hundred, which is where it starts, or all of them all the time. It is remembered between games. They face whoever is watching.

The clips come from [animal_dances.py](../source/generators/animal_dances.py) and are all on one beat, twelve frames to each, so any number of different dances fit together. [dance.gd](../runtime/animals/dance.gd) picks them and starts each one wherever the music has got to: `Dance.step(body,id,beat,bpm)`.

| In the clip | Meaning |
|---|---|
| `beats` | How long it goes round for |
| `how` | How far gone they are: 1 polite, 2 enjoying it, 3 lost to reason |
| `with` `apart` | The clip for a partner, facing them, and how many metres between them |
| `goes` | It travels, by about this many metres, to its own left |
| `hangs` | It is done off a branch, with the hands 0.725 m above the feet |
| `shut` | Frames between which its eyes are blissfully closed. Works in any clip |

There is also `strut`, `stroll` and `shuffle` for walking on two legs in three states of confidence, `ta_da`, `pose`, `preen`, `bow`, `cheer`, `applaud`, `gasp`, `sulk`, `give_in`, `hat_down` and `catch_it` for what goes on round a dance floor, and `perch`, `pine`, `adore`, `swoon` and `perch_wild` for sitting up on something with legs over the edge. `body.chatter` moves its jaw while it talks.

A new dance is a function from the beat to a pose, and one call to `jig`. The sandbox and the monkey game both find it by its name starting with `dance_`.

A kit can say where a monkey would sit on it, hang off it or play it, with `"troupe":{"seat":[[x,y,z]],"hang":[...],"drum":[...]}`. [party.py](../source/generators/party.py) has the ones made for this, along with lanterns, torches, a sign board and something to wear: bow tie, monocle, opera cape and flower crown. [ball_ship.py](../source/generators/ball_ship.py) is the deck of a boat with all that built in.

## Changing one

Each kind is a file in [animals](../animals). A project can have its own version in its own `animals` folder.

| Setting | Meaning |
|---|---|
| `cute` `majestic` `scary` | 0 to 100. How people see it |
| `timid` | 0 to 100. How far it keeps from people |
| `friendly` | 0 to 100. How much it wants company. An animal can be both |
| `mischief` | 0 to 100. How often it looks for trouble |
| `vary` | How much individuals differ from those numbers |
| `habitat` `cross` | Scenery it comes from, and `slip`, `climb` or `fly` for the barrier |
| `group` `visits` `stay` `hours` | How many come, visits a day, how long for in hotel minutes, and when it is awake |
| `walk` `run` `fly` `climbs` `jumps` | Metres a second, and how high it can jump in metres. Leave out `fly` or `climbs` if it cannot |
| `nearest` `stroke` `indoors` | How close it comes to somebody it likes, whether it can be stroked, whether it goes inside |
| `eats` `steals` | Props or tags. `steals` is `food`, `small` or both |
| `snatches` | What it takes off people, `head` for hats and `face` for glasses, and how tempting each is, 0 to 1 |
| `nuisance` | How much people mind it before it has done anything |
| `habits` | What it does with its time, and how much of it |
| `calls` | What it says when it says `hello` or is `happy`, `cross` or `fed` |
| `body` `family` `sticker` | Which model it uses, `four legs`, `birds` or `monkeys`, and its sticker |
| `wide` `turns` `gaits` | For something [big](#big-ones): metres across, how sharply it can turn, and the speeds above which it trots and runs |

## Big ones

Horses, cows and sheep are in [farms](farm.md). They graze, doze on their feet, lie down and come and look at people over a gate, and they go in curves because of the length of them. `wide` keeps them out of gaps they would get stuck in, and out of each other: two of them never set off for the same place, and one that finds itself standing in another goes round and has its grass somewhere else.

**They have backs.** `back` in the file is a list of beams, each on a bone, and they are solid to anything that wants to stand there. They go wherever the bones go, so when a cow puts its neck down to the grass there is a way up it. The code is [backs.gd](../runtime/animals/backs.gd). The [monkey game](../../minigames/WaywardMonkeys/README.md#furrows-end) rides on them. Nobody steers.

| Setting | Meaning |
|---|---|
| `back` | For each beam: the bone, where it starts and ends with the animal standing still, how wide, and how deep |
| `toss` | It objects to being sat on the head of. `on` which beams, `after` between how many seconds, and `up` and `out` how hard it throws, in metres a second. `wide` is how many degrees to either side of straight ahead it may send you. `nose` is the end of its nose with the animal standing still: whoever it is slides down there as the head tips, and is flicked off that. In the clip, `lands` is the frame they get there and `release` the frame it lets go |
| `springy` | Its back bounces, like an awning. Sheep |

They need `graze`, `doze`, `lie` and `trot` besides what any animal has, and `toss` if it does that.

## On the water

An animal with `paddles` lives on whatever water its house is standing in. It finds out for itself how far that goes and what is in the way, so any pond, river or harbour will do. It swims about, goes upside down for its lunch, washes, sleeps with its head round backwards and has a great deal to say. Anybody in the water too near it, or running past, sends it off across the top of the lake with its wings going. The code is [paddler.gd](../runtime/animals/paddler.gd).

Ducklings keep in a line behind the brown one, in the order they came, going exactly where she went.

| Setting | Meaning |
|---|---|
| `deep` `near` `turns` | Least depth of water it wants, how near is too near, in metres, and how sharply it turns |
| `odds` | What it does with its time. `swim` and clips |
| `follows` `mother` `gap` | For a little one: which kinds it goes behind, in which coat for choice, and metres between one and the next |

It needs `walk` and `run` for swimming, `skitter` if it does that, and a clip for everything in `odds`. In the model, 0 is the surface.

## Hunting

An animal with `hunts` in its file goes after whatever kinds are listed in `what`. The cat hunts macaques. So far that means the player in [Wayward Monkeys](../../minigames/WaywardMonkeys/README.md), and never the wild ones in the sandbox.

1. Anything that comes within `hiss` metres is arched and hissed at. `chase` times in a hundred it then goes after it, and otherwise it has made its point. Asleep, it only notices something very close, or running.
2. Something further off may be crept up on. It freezes while it is being watched, and wiggles before it goes.
3. It dashes, and pounces from close by. It jumps at where the other one is heading and cannot change its mind in the air, so turning or jumping at that moment beats it.
4. If it misses it has another go, up to `tries`. Then it washes, as if that were the plan.
5. It cannot follow anything up a tree or into water. It sits underneath and complains.

| Setting | Meaning |
|---|---|
| `sees` `eager` | How far it notices one, and how likely it is to start creeping up, each second |
| `hiss` `safe` | How near is too near, and how far away counts as got away |
| `creep` `dash` `burst` | Metres a second creeping and dashing, and how many seconds it can keep that up |
| `spring` `pounce` `leap` `aim` | How near it creeps, how near it jumps from, the furthest it can jump, and how far out it can be, in metres |
| `chase` `tries` `sulk` | How often a hiss turns into a chase, how many goes, and seconds before it is interested again |
| `territory` | Metres from its basket that it counts as its own. Leave it out and it has none |

A game can make one fiercer without changing it anywhere else. Put what is different in `animals.temper` before `start()`, such as `{"cat":{"hunts":{"territory":9,"chase":95}}}`. Those numbers only count on its own ground. Once whatever it is after has left, it goes and sits down.

It needs the clips `hiss`, `lurk`, `creep`, `wiggle`, `dash`, `pounce`, `skid`, `sit` and `groom`. To give it something to hunt, add it to `animals.quarry`. What that has to be able to answer is at the top of [hunter.gd](../runtime/animals/hunter.gd).

## Winding round

An animal with `winds` goes after something warm to hug it. The snake does, and it frightens a monkey half as much again as a cat does (`fear`).

1. It only moves while nobody is looking at it. Turn round and it is a hose.
2. Near enough, it draws itself up. That is the moment to go.
3. It goes all at once, and if it gets there it winds itself round. Nothing is hurt. It is warm, and would like to stay. `squeeze` is how many presses of jump it takes to pop out of the top.
4. **It climbs**, unlike a cat: trees and furniture, slowly. At the top it has a look round, and then comes for you.

| Setting | Meaning |
|---|---|
| `sees` `eager` `near` `safe` | How far it notices one, how likely it is to go each second, how near is too near, and how far is away |
| `glide` `climbs` | Metres a second along the ground, and up something |
| `spring` `rear` `lunge` `reach` `aim` | How near it gets, seconds drawn up, how fast it goes, how far, and how far out it can be |
| `hugs` `tries` `sulk` | Seconds it stays wound round, how many goes, and seconds before it is interested again |
| `up` | How high off the floor is still in reach |

**One that got out** can live upstairs, on a gallery or a landing, behind whoever was sent to find it. It keeps two or three metres back, lies still when they turn round, and hugs a monkey like any other. A game puts it there with [stray.gd](../runtime/animals/stray.gd), giving it a floor ([upstairs.gd](../runtime/upstairs.gd)) and somebody to follow.

Its body follows wherever its head has been, in [serpent.gd](../runtime/animals/serpent.gd), so it has no walk. It needs `glide`, `rear`, `strike`, `taste` and `sit`. What it is after has to answer the questions at the top of [winder.gd](../runtime/animals/winder.gd).

## Following a scent

An animal with `tracks` in its file does not need to see anything. Whatever is in `animals.quarry` leaves a trail that lasts a minute, or a few seconds in heavy rain, and a corgi that crosses it puts its nose down and goes along it, round every corner. Several of them go in a line. The code is [tracker.gd](../runtime/animals/tracker.gd).

1. At the end of the trail, or if it sees what it is after, it stops and tells everybody.
2. Then it runs after it. It is quick but it cannot climb and can hardly jump. If it catches up it knocks it over and is very pleased.
3. Something up a tree is barked at from underneath, by all of them. Something hiding under a table is not seen, but it is smelt.
4. Anything in its `eats` lying on the ground puts all of that out of its mind.

| Setting | Meaning |
|---|---|
| `sees` `nose` `eager` | How far it notices something, how near it has to pass to a trail, and how likely it is to care |
| `trail` `dash` `burst` `grab` | Metres a second with its nose down and flat out, how many seconds of that, and how near is caught |
| `stays` `sulk` | Seconds under a tree, and before it is interested again |
| `supper` `full` | How far it notices food, and seconds of not caring about anything afterwards |

It needs `track`, `sniff`, `bark`, `dash`, `bay`, `jump_up`, `wag` and `eat`.

## Working together

An animal with `works` in its file does what sheepdogs do, with whatever is in `what` for sheep. It can follow a scent as well. The code is [herder.gd](../runtime/animals/herder.gd).

1. One sees something and lies down and stares at it, and the rest come.
2. They spread out in half a ring behind it and leave one way open. That way is `animals.way_out`, if a game says where, or else straight on, the way you were already going.
3. They come in a step at a time, low down. Go the way they have left and they walk behind you. Stand still, and one of them comes in quickly for a nip while the others hold, then another.
4. They go over anything with `leap` in its kit without slowing down.
5. Something up out of reach is waited for. If it is on the back of a horse or a cow, they move the horse or the cow.
6. Near enough to the way out, they have finished, and lie down, very pleased. Food on the ground does it too.

**Somebody can be in charge.** Anybody with a job in `orders.by`, within `far` metres, shouts and whistles at them.

| Setting | Meaning |
|---|---|
| `what` `sees` `eager` `tells` | What they herd, how far they notice it, how likely they are to care, and how far off the others hear about it |
| `ring` `close` `creep` | How far back they stand, how near that gets in the end, and how fast they come in |
| `patience` `every` | Seconds of you standing still before one comes in, and seconds between one and the next |
| `dash` `burst` `grab` | How fast, for how long, and how near is a nip |
| `hurries` | How often a horse or cow goes off at a trot when it is moved, 0 to 1 |
| `stays` `longest` `done` | Seconds they wait under something, the most they go on for altogether, and metres from the way out that count as there |
| `sulk` `supper` `full` | As for [following a scent](#following-a-scent) |
| `orders` | `by`, `far`, and what is shouted when it goes `right`, `wrong` or `up` something |

It needs `eye`, `stalk`, `nip` and `leap`. `vaults` is what lets it over fences.

## Telling tales

A bird with `tells` does not chase anything. If something in the quarry comes within `near` metres it screams and puts its tail up, and everybody knows. Going slowly gets you closer, and running gets you heard from further off. `every` is how many seconds before it will do it again.

## Swooping

A bird with `swoops` in its file is after what `what` is wearing or carrying. Gulls take hats, food and small things, and pelicans take whatever fits. Like the cat, they only mind the player in the monkey game.

1. It goes up and round, calling. There is a shadow on the ground where it means to hit.
2. It comes down along a line and can only turn so fast. Nearer than `commit` metres it cannot turn at all, so a step to one side at that moment beats it.
3. A hit knocks its victim over and `grips` times in a hundred it has something off it. A pelican may swallow it, and has to be made to give it back.
4. It takes that home, and leaves it there for anybody who can climb.
5. Anything with a roof, an awning or a stall over its head is left alone. Anything high up is noticed sooner.

| Setting | Meaning |
|---|---|
| `sees` `eager` `tempted` | How far it notices one, how likely it is to go each second, and how much more for something worth having |
| `climb` `round` `warn` | Metres it goes up, how wide it circles, and seconds of that |
| `stoop` `turns` `commit` `wide` | Metres a second coming down, how sharply it can turn, how near is too late to, and how wide a miss still hits |
| `shove` `grips` | How hard it knocks, and how often it gets something |
| `tries` `sulk` | How many goes, and seconds before it is interested again |

It needs `stoop` and `strike` besides what every bird has, and `gulp` if it `gulps`. The code is [swooper.gd](../runtime/animals/swooper.gd).

A bird's `home` can be up on something: a [gull nest](../source/generators/harbour_details.py) or a mooring post with a pelican on it. It lives on top, flies off and comes back.

## Adding one

Bodies are not made from kits. [animals.py](../source/generators/animals.py) shapes each from soft blobs on a skeleton and paints its coats. [animal_motion.py](../source/generators/animal_motion.py) moves it, with its paws kept on the ground.

- **Another dog** starts from [corgi.py](../source/generators/corgi.py), which is a body and its clips in one file. The tongue is a joint made too small to see until it is wanted.
- **Anything with hooves**, and another sheepdog, starts from [farm_animals.py](../source/generators/farm_animals.py), where `beast()` makes every clip they share from a few lengths and speeds. It finds for itself how far down the neck goes to reach the grass.
- **Another cat or lion** starts from `cat()` in both files. Keep the joint names, move the joints, change the ears, muzzle and tail. `Four` poses any of them.
- **Another bird** starts from `gull()`, or `pelican()` for a big one. `Bird` handles walking, flight and the folded wings.
- **Anything with a tail to open** starts from [peafowl.py](../source/generators/peafowl.py). Every feather is on its own joint, and `fan` is how far up and how far out they are.
- **Another fish** starts from [pike.py](../source/generators/pike.py). It has `lurks` in its file, and [lives at the bottom of a river](river.md#what-lives-in-it).
- **Another duck** starts from [duck.py](../source/generators/duck.py), which is the bodies, the clips and both files.
- **Another parrot** starts from [parrot.py](../source/generators/parrot.py), and **something small with fur or a shell** from [hutch_animals.py](../source/generators/hutch_animals.py).
- **Anything with no legs** starts from [snake.py](../source/generators/snake.py). `limbless` in its file hands the body to serpent.gd.
- **Something of its own** needs its own skeleton and a class like `Monkey`.

The macaque has more for the [monkey game](../../minigames/WaywardMonkeys/README.md): `trot`; `rise`, `fall`, `tuck` and `land` for a jump of any length; `scramble` and `cling` for a wall, where forward is up; `rail` and `balance` for something thin; `hang`, `swing` and `pull_up`. In those last three the hands start at 0.725 m above the feet and 0.05 m in front, and the game turns the body about them. `swing` is not played but looked up: frame 0 is the back of a swing and 20 the front. `slide` is flat out along the floor. `fright`, `bolt` and `dazed` are for meeting a cat, `ride` is sat on somebody's shoulders and `dangle` is being held out by somebody else.

**Any animal** needs at least `stand`, `walk`, `run`, `sit`, `sleep` and `leap`, and a clip for every habit in its file. `pace` is the speed a clip matches without sliding. Then write its file in `animals`. Visitors, areas, reactions and the F2 page all read that.

Any kit can bring a pet. Put `"home":{"species":"cat"}` in it and name its variants after the coats, as [pet_beds.py](../source/generators/pet_beds.py) and [pets.py](../source/generators/pets.py) do. `up` is how high off the floor it lies in it. `coat` is for when the variants are not named after any, and `with` is the rest of the family, each a kind and a coat: `[["duck","Brown"],["duckling",""]]`.

## What a monkey carries, and how

[carry.json](../animals/carry.json) says how each thing is carried, by any monkey: glasses on its nose, a hat or tiara on its head, pearls round its neck, a towel as a cape, a handbag hooked over its tail, a croissant in its mouth. **Anything small that is not listed goes in its mouth, or under an arm if it is bigger**, so a new prop needs nothing doing to it. There is one of each `slot`, so it can wear the glasses and still have its mouth free for the croissant.

| In `carry.json` | Meaning |
|---|---|
| `things` | The ones with their own place: `slot`, and for each kind of animal which bone, where and how it is turned. `steady` is how many seconds of running it will stand for before it comes down, for something balanced, such as a cake |
| `plays` | The clip for what it does with it, sat down: `eat`, `drink`, `read`, `hug`, `comb`, `lipstick`, `mirror`, `selfie`, `show`, `cool`. By tag, or on one thing |
| `minds` | By tag, how much its owner wants it back, 0 to 1. A croissant is hardly anything. A phone, a comb or a lipstick is war |
| `worn` | What somebody has on that comes off, and which prop it becomes. Hats are under `head` in [undressing.json](../clothing/undressing.json) |
| `biggest` `mouthful` `thin` | Too big to take at all, too big for its mouth, and thin enough for it whatever the length |

In [creature.gd](../runtime/animals/creature.gd), `carry(what,from)` puts something wherever it goes, travelling there from `from`, and answers with the slot. `loads` is what it has and `let_go(slot)` gives it back. `loosely(slot)` pushes glasses up out of the way until `settle()`, and `shades_on` puts them on properly at the frame called `on`. `Creature.way(what)` and `Creature.minded(id)` can be asked without a monkey. Capes are [cape.gd](../runtime/animals/cape.gd). Give `what` a `mesh` and that is what is carried, which is how a stolen hat is the one its owner had on, colours and all. `animals.lay(what,at)` puts anything back on the ground and tells the owner where it is.

The food and belongings made to be stolen are in `loot.py`: croissant, doughnut, baguette, grapes, handbag, purse, pearls, tiara, phone, headphones, room key and rubber duck.

## Everybody else and a monkey

`monkey_people.py` makes what people do when one is too close: on their head, between their legs, held at arm's length, carried out and thrown gently through a window, and `put_on_hat`, for getting one back. `monkey_lunge` and `monkey_reach_up` have `hits`, the frames their hands close, and `monkey_toss` has `release`. Most are only used by the [monkey game](../../minigames/WaywardMonkeys/README.md) so far.

## Where it all is

- **Code** is in [runtime/animals](../runtime/animals): `animals.gd` for everything they share and what people make of them, `animal.gd` for one animal, `company.gd` for what they do together, `noise.gd` for what they sound like, `hunter.gd` for going after things on foot, `tracker.gd` by smell and `swooper.gd` from the air, `herder.gd` for several working together, `paddler.gd` for living on water, `backs.gd` for standing on them, `winder.gd` and `serpent.gd` for snakes, `stray.gd` for one that somebody is looking for, `cages.gd` for what is kept in something, `hats.gd` for things taken off people, `creature.gd` for its body, `dance.gd` for dancing and `page.gd` for the F2 page.
- **What people do** (stroking, throwing and shooing) is in `animal_people.py`, and what they do with dogs and horses in `dog_people.py`.

```sh
python3 assets_3d/source/generators/animals.py
python3 assets_3d/source/generators/animal_motion.py
python3 assets_3d/source/generators/corgi.py
python3 assets_3d/source/generators/peafowl.py
python3 assets_3d/source/generators/parrot.py
python3 assets_3d/source/generators/snake.py
python3 assets_3d/source/generators/hutch_animals.py
python3 assets_3d/source/generators/farm_animals.py
python3 assets_3d/source/generators/duck.py
python3 assets_3d/source/generators/pike.py
python3 assets_3d/source/generators/animal_sounds.py
python3 assets_3d/source/generators/animal_people.py
python3 assets_3d/source/generators/dog_people.py
python3 assets_3d/source/generators/monkey_people.py
python3 assets_3d/source/generators/loot.py
python3 assets_3d/source/generators/party.py
python3 assets_3d/source/generators/pet_beds.py
python3 assets_3d/source/generators/pets.py
python3 assets_3d/source/generators/pet_shop.py
godot --headless --path sandbox --fixed-fps 60 -- --check --animals
godot --headless --path sandbox --fixed-fps 60 -- --check --pets
```

The first two need numpy, scipy and scikit-image.
