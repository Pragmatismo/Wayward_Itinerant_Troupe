# Wayward Monkeys

You are a small monkey. There is a hotel. Get in, steal something, and get out with it.

So far you can run about, climb and swing. There is nothing to steal yet but a pair of sunglasses, and nobody minds you except the cat. [The plan](TODO.md).

Import `project.godot` in this folder and press F5. It starts in the playground, under the old olive tree by the beach.

| | Keyboard and mouse | Controller |
|---|---|---|
| Move | WASD or arrows | Left stick |
| Run | Shift | X or right trigger |
| Jump, longer for higher | Space | A |
| Over: up walls, onto things, onto a bar to stand on it | Right button, or E | Right shoulder |
| Under: swing through and away, or slide. Hang on, if you are not running | Left button, or Q | Left shoulder |
| Look | Mouse, wheel for nearer and further | Right stick |
| Menu, and the other level | Esc | Start |

- **Running along things.** Land on anything thin, roughly in line with it, and you stick to it. Benches, barriers, chair backs and fences all count. Turn right away from it to step off, or jump.
- **Over or under.** Run at a table and you have a moment to choose. Neither one slows you down.
- **Under**, running: you grab the edge or bar, swing beneath it and let go by yourself at the far end of the swing, going the way you were going, only faster. Let go of the button sooner for a shorter, flatter one. Too low to swing under, and you go flat out along the floor instead. You are steered round table legs. Each press is one grab, and you can press early.
- **Under**, not running: you hang on. Push to swing, move along it hand over hand, wait. Press Over to climb up and stand on it, let go to drop, or start running with a direction to fling yourself off.
- **Over**: up the side and onto the top. Something thin you cross in one hop when you are running, and stand on when you are not.
- **Scrambling** is the same button held against a wall. Push towards the wall to go up, sideways to go along and away to come down. Wood and brick use up your breath and you start to slip. Trees and trellis do not. Tiles, paint and glass are no good. Jump to spring off.
- One leads to another: jump at a wall with some speed and it takes you further up it. In the playground, run along a bench, swing from the shower and land on the next bench.
- **The cat.** Go near it and it hisses, and instinct takes over. The monkey runs by itself until it is well away, faster than it can usually go. You can still steer a bit and jump. Push towards a tree and it goes up it, and stays there safe until you jump down. If the cat comes after you, turn or jump just as it leaps. If it lands on you, you go head over heels and drop whatever you had. Asleep, it can be crept past. It might also creep up on you, but not while you are looking.
- **Sunglasses.** Go near a pair and you have them. Stand still for a moment to put them on properly.

## Where things are

- **levels/** has one file each: which map, which part of it, what to add, the time of day and where you start. The maps are [Sunward's](../Sunward/README.md) own. Save a change to the hotel in the map editor and it is here the next time this is run.
- **monkey.gd** is how it moves. The numbers at the top are the feel of it: speeds, jump height, gravity.
- **tricks.gd** is what it does with its hands: over, under, hanging on and running along things. Its numbers are at the top too. What there is to hold on to comes from [holds.gd](../../assets_3d/guides/holds.md).
- **fright.gd** is what it does without being asked: jumping out of its skin, bolting and being knocked over. The cat is [hunter.gd](../../assets_3d/guides/animals.md#hunting) and its numbers are in [cat.json](../../assets_3d/animals/cat.json).
- **eye.gd** is the camera, **controls.gd** the buttons and **menu.gd** the menu.
- **main.gd** starts it and **play.gd** puts the monkey in the living world. [How that works](../../assets_3d/guides/projects.md#building-another-game).

A level's `cut` is explained at the top of [cut.gd](../../assets_3d/runtime/cut.gd). To rearrange the playground, change `add` in [playground.json](levels/playground.json): `at` is x and z in metres on the hotel map.

```sh
godot --headless --path minigames/WaywardMonkeys --fixed-fps 60 -- --check
godot --headless --path minigames/WaywardMonkeys --fixed-fps 60 -- --check --level=hotel
```
