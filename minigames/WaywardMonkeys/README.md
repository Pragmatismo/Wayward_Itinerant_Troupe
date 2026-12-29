# Wayward Monkeys

You are a small monkey. There is a hotel. Get in, steal something, and get out with it.

So far you can run about. There is nothing to steal yet and nobody minds you. [The plan](TODO.md).

Import `project.godot` in this folder and press F5. It starts in the playground, under the old olive tree by the beach.

| | Keyboard and mouse | Controller |
|---|---|---|
| Move | WASD or arrows | Left stick |
| Run | Shift | X or right trigger |
| Jump, longer for higher | Space | A |
| Look | Mouse, wheel for nearer and further | Right stick |
| Menu, and the other level | Esc | Start |

## Where things are

- **levels/** has one file each: which map, which part of it, what to add, the time of day and where you start. The maps are [Sunward's](../Sunward/README.md) own. Save a change to the hotel in the map editor and it is here the next time this is run.
- **monkey.gd** is how it moves. The numbers at the top are the feel of it: speeds, jump height, gravity.
- **eye.gd** is the camera, **controls.gd** the buttons and **menu.gd** the menu.
- **main.gd** starts it and **play.gd** puts the monkey in the living world. [How that works](../../assets_3d/guides/projects.md#building-another-game).

A level's `cut` is explained at the top of [cut.gd](../../assets_3d/runtime/cut.gd). To rearrange the playground, change `add` in [playground.json](levels/playground.json): `at` is x and z in metres on the hotel map.

```sh
godot --headless --path minigames/WaywardMonkeys --fixed-fps 60 -- --check
godot --headless --path minigames/WaywardMonkeys --fixed-fps 60 -- --check --level=hotel
```
