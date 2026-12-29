# Wayward Monkeys: the plan

Third person 3D. Sneak in, scope out a route, grab something, and then the hard part: getting out with it. Part stealth, part chase, with a lot of monkey parkour.

The living hotel is the engine. Guests, staff and animals run exactly as they do in the sandbox. This game adds a monkey to play, enemies that give chase, missions, story and menus.

**Items marked (?) are suggestions or still open.** Everything else is agreed.

## How it plays

- **Getting in** is stealth. Guests react as their temperament has it: some freeze so as not to scare you, some point and laugh, some scream or shoo.
- **Grabbing something** sets it off. "HEY! That monkey stole my lipstick!" Everybody who saw or heard turns hostile, some more than others, and word spreads from them.
- **Getting out** is the chase. Over things, under things, up trees, away.
- **No time limit.** The longer you linger, the more they close in and corner you.

| Who catches you | What happens |
|---|---|
| A guest | They bump you or grab the item. You lose it, and can try for it again |
| The cat | You are tumbled and drop the loot. Instinct takes over and you bolt at double speed with a red tint, away from the cat, but can still steer a bit. Reach a tree and you are safe |
| The maintenance man | The net. He puts you back over the fence and keeps the loot |

## Decide

- [ ] The monkeys' characters, after running about as one for a while
- [ ] How monkeys talk to each other: stickers only, words, or something else (?)
- [ ] Who we are stealing for: a mate to impress, the troop, or both (?)
- [ ] Which edge we come in from, and where the nest is. The Forest edge has the chain-link fence (?)
- [ ] After the net: back to the fence to try again, or start the mission over (?)

## 1. Groundwork, in the shared code

- [ ] Let the hotel run without a human player. The shared code counts on there being one in about 200 places
- [ ] Give furniture its real shape for the monkey, so it can go under a table and along a shelf. Each piece is a single solid box at present
- [ ] Check it still runs smoothly with the camera low down among everybody

## 2. Playground

One monkey, some furniture, a few trees and a fence. **Do not go on until running about is fun with nothing to steal.**

- [ ] A Godot project here, opening straight into the playground
- [ ] Run, jump, and land on top of things
- [ ] Climb trees, fences and furniture
- [ ] Scurry under things
- [ ] Spring off walls and change direction in the air
- [ ] Use the tail: swinging and balancing
- [ ] Special dashes, starting with a rapid zigzag
- [ ] Forgiving controls: jump near something and grab it (?)
- [ ] Camera low behind the monkey. Whatever gets in the way fades
- [ ] Keyboard and mouse, and a controller
- [ ] New monkey animations, made in the library so every monkey has them

## 3. Loose in the hotel

- [ ] A copy of the Sunward map in this folder, cut down or changed where a level needs it
- [ ] A `game.json`, so the sandbox can open the same map for testing
- [ ] Start in the grounds as the monkey, with everybody going about their day
- [ ] Guests react to the player as they do to any other monkey

## 4. First level: the beach bar

Start to finish, however rough.

- [ ] Pick up, carry and drop. Carrying makes you easier to spot and changes how you move (?)
- [ ] Being noticed: who can see you, how sharp they are, hiding, keeping still (?)
- [ ] The alarm, spreading from person to person by sight and shouting
- [ ] Guests who bump and grab
- [ ] Maintenance man: his net, chasing, cornering, catching, and putting you over the fence
- [ ] Closing in: more people looking, and exits getting covered, the longer you stay
- [ ] Getting away with it

## 5. The cat

- [ ] Stalk, pounce, tumble, and lose interest
- [ ] Panic: double speed, red tint, a bit of steering, up a tree to safety
- [ ] A simpler version for the sandbox, where the cat sees off a monkey that gets inside. Very rare

## 6. A whole game

- [ ] Start screen, pause, settings and saving
- [ ] Missions as files: time of day, who is about, what to take, the way out and the scenes. A new one should need no new code
- [ ] Story scenes and dialogue, acted out in the real hotel
- [ ] The nest, where everything you have stolen piles up. Also where you choose a mission (?)
- [ ] Guests' reviews as the score at the end of a level (?)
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

- Anything another game could use goes in `assets_3d`: animations, cat and maintenance man behaviour, props. Only what is purely this game stays here.
- Take control of somebody only while they are needed, then hand them back to their day.
- Set a level up and let it unfold. No scripted guests outside story scenes.
