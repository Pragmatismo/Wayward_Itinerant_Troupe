# Wayward Monkeys

You are a small monkey. There is a hotel. Get in, steal something, and get out with it.

So far you can run about, climb and swing. There is nothing to steal yet and nobody minds you. [The plan](TODO.md).

Import `project.godot` in this folder and press F5. It starts in the playground, under the old olive tree by the beach.

| | Keyboard and mouse | Controller |
|---|---|---|
| Move | WASD or arrows | Left stick |
| Run | Shift | X or right trigger |
| Jump, longer for higher | Space | A |
| Scramble up things, and pull yourself over the top | Hold right button, or E | Right shoulder |
| Grab an edge or a bar and swing. Let go to fly | Hold left button, or Q | Left shoulder |
| Look | Mouse, wheel for nearer and further | Right stick |
| Menu, and the other level | Esc | Start |

- **Running along things.** Land on anything thin, roughly in line with it, and you stick to it. Benches, barriers, chair backs and fences all count. Turn right away from it to step off, or jump.
- **Scrambling.** Push towards the wall to go up, sideways to go along and away to come down. Wood and brick use up your breath and you start to slip. Trees and trellis do not. Tiles, paint and glass are no good. Jump to spring off.
- **Swinging.** Push the way you are swinging to go higher. Let go on the way up. Jumping off goes higher still.
- One leads to another: jump at a wall with some speed and it takes you further up it.

## Where things are

- **levels/** has one file each: which map, which part of it, what to add, the time of day and where you start. The maps are [Sunward's](../Sunward/README.md) own. Save a change to the hotel in the map editor and it is here the next time this is run.
- **monkey.gd** is how it moves. The numbers at the top are the feel of it: speeds, jump height, gravity.
- **tricks.gd** is what it does with its hands: scrambling, swinging and running along things. Its numbers are at the top too. What there is to hold on to comes from [holds.gd](../../assets_3d/guides/holds.md).
- **eye.gd** is the camera, **controls.gd** the buttons and **menu.gd** the menu.
- **main.gd** starts it and **play.gd** puts the monkey in the living world. [How that works](../../assets_3d/guides/projects.md#building-another-game).

A level's `cut` is explained at the top of [cut.gd](../../assets_3d/runtime/cut.gd). To rearrange the playground, change `add` in [playground.json](levels/playground.json): `at` is x and z in metres on the hotel map.

```sh
godot --headless --path minigames/WaywardMonkeys --fixed-fps 60 -- --check
godot --headless --path minigames/WaywardMonkeys --fixed-fps 60 -- --check --level=hotel
```
