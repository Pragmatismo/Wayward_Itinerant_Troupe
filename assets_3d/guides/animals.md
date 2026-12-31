# Animals

Cats, gulls and macaques that go about their own business. Each has a temper of its own, and people react to it according to theirs. Nobody is ever hurt and nothing is ever caught.

## Three ways to have one

| | How | What happens |
|---|---|---|
| **A pet** | Place a **Cat basket** from Furniture → Beds | A cat comes with it, in the basket's coat. Rename the basket and that is the cat's name. It sleeps there, comes back to it, and is friendlier than a stray |
| **Living wild** | **Overlays → Animal areas**, choose which and how many, and paint | They live inside the area and never leave it. Paint a wood and you have a monkey walk |
| **Visiting** | Nothing. They come over any edge with their sort of scenery | A few call in during the day, stay an hour or three and go home the way they came |

Macaques come from a Forest edge, gulls from Beach or Ocean, and stray cats from Grassland or Savanna. **Wild visitors**, at the bottom of the **World** tab, sets how often each one comes and which edges it uses. How it gets in depends on the edge's barrier: monkeys climb a fence, cats slip through and gulls fly over. Visitors stay away in the rain and from maps marked `staff_only`.

**F2 → Sandbox → Animals** lists who is about, finds them, and calls one in.

## Sitting still

An animal keeps some distance from people. How much depends on how timid it is and on what they are doing.

- Walking about is normal. Running nearly doubles the distance. Coming up slowly shortens it.
- **Somebody who stays still** gets easier to be near every minute. Mostly the animals carry on as if they were not there, closer and closer. Now and then one comes over for a look, and then loses interest for several minutes. Get up and most of them go.
- **Trust** grows from being near somebody calm, being fed and being stroked. Shooing and rushing at them loses it. A pet's trust is its own. Wild animals share theirs with the rest of their kind.

It lasts until the game is closed.

Pressing **E** near one offers **Stroke** (cats only), **Throw a peanut** and **Shoo**.

## People

Whether somebody is charmed, bothered or frightened comes from their traits, how cute, majestic and scary the animal is, and what it has been up to. About one guest in nine cannot be doing with a particular kind at all.

- **Charmed** guests go for a look, take a photograph, stroke a cat or throw a peanut.
- **Bothered** ones wave it away.
- **Frightened** ones move off smartly.

It counts towards their mood and their [review](reviews.md), goes in the filofax, and gets told to other people. What they say is in [animals.txt](../people/voices/animals.txt), under *wildlife* in [talk.txt](../people/voices/talk.txt), and under *animal* in [reviews.txt](../people/voices/reviews.txt).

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

There is also `strut`, `stroll` and `shuffle` for walking on two legs in three states of confidence, `ta_da`, `pose`, `preen`, `bow`, `cheer`, `applaud`, `gasp`, `sulk`, `give_in` and `hat_down` for what goes on round a dance floor, and `perch`, `pine`, `adore`, `swoon` and `perch_wild` for sitting up on something with legs over the edge. `body.chatter` moves its jaw while it talks.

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

- **Another cat, dog or lion** starts from `cat()` in both files. Keep the joint names, move the joints, change the ears, muzzle and tail. `Four` poses any of them.
- **Another bird** starts from `gull()`, or `pelican()` for a big one. `Bird` handles walking, flight and the folded wings.
- **Something of its own**, such as a snake, needs its own skeleton and a class like `Monkey`.

The macaque has more for the [monkey game](../../minigames/WaywardMonkeys/README.md): `trot`; `rise`, `fall`, `tuck` and `land` for a jump of any length; `scramble` and `cling` for a wall, where forward is up; `rail` and `balance` for something thin; `hang`, `swing` and `pull_up`. In those last three the hands start at 0.725 m above the feet and 0.05 m in front, and the game turns the body about them. `swing` is not played but looked up: frame 0 is the back of a swing and 20 the front. `slide` is flat out along the floor. `fright`, `bolt` and `dazed` are for meeting a cat, `ride` is sat on somebody's shoulders and `dangle` is being held out by somebody else.

**Any animal** needs at least `stand`, `walk`, `run`, `sit`, `sleep` and `leap`, and a clip for every habit in its file. `pace` is the speed a clip matches without sliding. Then write its file in `animals`. Visitors, areas, reactions and the F2 page all read that.

Any kit can bring a pet. Put `"home":{"species":"cat"}` in it and name its variants after the coats, as [pet_beds.py](../source/generators/pet_beds.py) does.

## What a monkey carries, and how

[carry.json](../animals/carry.json) says how each thing is carried, by any monkey: glasses on its nose, a hat or tiara on its head, pearls round its neck, a towel as a cape, a handbag hooked over its tail, a croissant in its mouth. **Anything small that is not listed goes in its mouth, or under an arm if it is bigger**, so a new prop needs nothing doing to it. There is one of each `slot`, so it can wear the glasses and still have its mouth free for the croissant.

| In `carry.json` | Meaning |
|---|---|
| `things` | The ones with their own place: `slot`, and for each kind of animal which bone, where and how it is turned |
| `plays` | The clip for what it does with it, sat down: `eat`, `drink`, `read`, `hug`, `comb`, `lipstick`, `mirror`, `selfie`, `show`, `cool`. By tag, or on one thing |
| `minds` | By tag, how much its owner wants it back, 0 to 1. A croissant is hardly anything. A phone, a comb or a lipstick is war |
| `worn` | What somebody has on that comes off, and which prop it becomes. Hats are under `head` in [undressing.json](../clothing/undressing.json) |
| `biggest` `mouthful` `thin` | Too big to take at all, too big for its mouth, and thin enough for it whatever the length |

In [creature.gd](../runtime/animals/creature.gd), `carry(what,from)` puts something wherever it goes, travelling there from `from`, and answers with the slot. `loads` is what it has and `let_go(slot)` gives it back. `loosely(slot)` pushes glasses up out of the way until `settle()`, and `shades_on` puts them on properly at the frame called `on`. `Creature.way(what)` and `Creature.minded(id)` can be asked without a monkey. Capes are [cape.gd](../runtime/animals/cape.gd). Give `what` a `mesh` and that is what is carried, which is how a stolen hat is the one its owner had on, colours and all. `animals.lay(what,at)` puts anything back on the ground and tells the owner where it is.

The food and belongings made to be stolen are in `loot.py`: croissant, doughnut, baguette, grapes, handbag, purse, pearls, tiara, phone, headphones, room key and rubber duck.

## Everybody else and a monkey

`monkey_people.py` makes what people do when one is too close: on their head, between their legs, held at arm's length, carried out and thrown gently through a window, and `put_on_hat`, for getting one back. `monkey_lunge` and `monkey_reach_up` have `hits`, the frames their hands close, and `monkey_toss` has `release`. Most are only used by the [monkey game](../../minigames/WaywardMonkeys/README.md) so far.

## Where it all is

- **Code** is in [runtime/animals](../runtime/animals): `animals.gd` for everything they share and what people make of them, `animal.gd` for one animal, `hunter.gd` for going after things on foot and `swooper.gd` from the air, `hats.gd` for things taken off people, `creature.gd` for its body, `dance.gd` for dancing and `page.gd` for the F2 page.
- **What people do** (stroking, throwing and shooing) is in `animal_people.py`.

```sh
python3 assets_3d/source/generators/animals.py
python3 assets_3d/source/generators/animal_motion.py
python3 assets_3d/source/generators/animal_people.py
python3 assets_3d/source/generators/monkey_people.py
python3 assets_3d/source/generators/loot.py
python3 assets_3d/source/generators/party.py
python3 assets_3d/source/generators/pet_beds.py
godot --headless --path sandbox --fixed-fps 60 -- --check --animals
```

The first two need numpy, scipy and scikit-image.
