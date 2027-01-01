# Projects

A project is a folder with a `game.json` in it, such as [minigames/Sunward](../../minigames/Sunward). It holds what belongs to that game and nothing else. The [sandbox](../../sandbox/README.md) runs any of them, and everything they do not have themselves comes from `assets_3d`.

```
minigames/Sunward/
  game.json        where to start, starting conditions, notes
  maps/            its maps
  people/          its own characters, one file each
  schedule.json    opening hours, staff numbers, events (optional)
```

## Running one

Open `sandbox/project.godot` and press F5. With one project it starts straight away. With several it asks the first time and remembers. **F2 → Project** lists the others. From a terminal use `godot --path sandbox -- --project=Sunward`, a full path in place of the name, or `--projects` for the list.

## Making one

In the map editor open the project menu at the top and choose **New project…**. Save a map in its `maps` folder and it is ready to play. By hand, make a folder in `minigames` with a `maps` folder and a `game.json`. `{}` is enough: every map in the folder is used and the first one is the start.

| game.json | |
|---|---|
| `title`, `notes` | What it is called. Notes show under F2 → Project. |
| `start` | The first map, by its file name or its id below. |
| `maps` | Optional. `{"hotel": {"name": "Ground floor", "file": "Hotel_Sunward.map", "spawn": [0, 5], "staff_only": false}}`. List them when you want names, starting points or an order. Once there is a list, maps that are not on it are left out. |
| `lift` | The named portal that joins the maps. |
| `player_group` | Who you are, from the character groups. |
| `day_out` | `true` if nobody is staying the night. They have brought nothing to change into but swimming things. |
| `states` | `{"purpala": "Pink hair"}`. How somebody starts, whatever their file or the map says. |
| `changes` | `[{"person": "purpala", "state": "Pink hair", "day": 2, "time": "9:00"}]`. Day 1 is the first. |

## The project first, then the library

Put a file in the same place in the project as it has in `assets_3d` and the project uses its own. The library's copy is not touched and other projects never see the change.

For a tree that behaves differently in one game, copy `assets_3d/library/landscaping/trees/resort_tree.kit` to `minigames/Sunward/library/landscaping/trees/resort_tree.kit` and edit the copy. It works for:

- `library/`, `animations/`, `clothing/`, `activities/`, `stickers/`
- `jobs/`, `behaviours/`, `events/`, `trips/`, `characters/groups/`
- `people/names.json`, `people/voices/talk.txt` and the other word lists
- `behaviour.json`, `services.json`, `shop.json`, `kitchen.json`, `appeal.json`
- scripts in `runtime/`, `runtime/…/`, `map_editor/` and `character_editor/`, for the running game only

Whole files are swapped, not merged. New files simply join the library's. A copied file no longer picks up improvements made to the library's, so copy only what has to be different.

A project can contain scripts, and they run when it does. Only open projects you trust.

## The editors

Both have a project menu, on the Studio home screen and at the top of the map editor. Opening a map that is in a project's folder chooses it for you.

With a project chosen, anything new from Studio is saved in the project: people, jobs, behaviours and animations. Something that already exists is saved where it is, so editing a library job still changes it for everybody. Groups are always shared. **Copy to project** in People gives the project its own copy of a library character.

## People

See [characters](characters.md).

## In code

`layers.gd` does the looking up. Write paths as if they were in `assets_3d` and read them with `Layers.text(path)`, `Layers.json(path)`, `Layers.files(folder)` or `Layers.at(path)`. `Layers.place(path)` is where to save. There is one copy in `character_editor` and one in `map_editor`. Change both.

```sh
godot --headless --path sandbox --fixed-fps 60 -- --check --characters
godot --headless --path assets_3d/character_editor -s tests/project.gd
godot --headless --path assets_3d/map_editor -s tests/project.gd
```

## Building another game

The sandbox is one way to play in this world. Another game is its own Godot project with its own controls, camera and menus, and the same hotel carrying on behind it. [Wayward Monkeys](../../minigames/WaywardMonkeys/README.md) is the one to copy from.

1. **Start-up.** Read `runtime/mount.gd` from disk and call `Mount.all(base, project)`. Every shared script is then at the same `res://` path as in the sandbox. `main.gd` in Wayward Monkeys shows the order.
2. **The world.** Extend `res://runtime/sandbox.gd`. Replace `arrive()` for who is playing and what is on the screen, `_physics_process()` for controls and camera, and `_unhandled_input()`. Call `settle()` to bring in the people on the map, `live(dt)` each step to keep everybody going, and `appear(dt)` once the camera has moved.
3. **Nobody has to be a person.** `player` can be null and so can `ui`. Shared code may compare somebody with `g.player`, but should check it is there before asking it anything. The same goes for `g.ui`.
4. **The map.** Use the hotel's own map rather than a copy, so that work on it carries over. `runtime/cut.gd` takes an area out of one as it loads, and adds or leaves out objects, and can build small rooms. The file is never changed.
5. **Borrowing people.** Set `driver` on somebody to something with `drive(pawn,seconds)` and nothing else moves them while that returns true. Finish what they were doing first, and `direct("Delivery")` so nobody gives them anything else to do. Afterwards clear `driver`, `direct("Explore")`, and they go back to their day. [keeper.gd](../../minigames/WaywardMonkeys/keeper.gd) does this with `take_over()` and `hand_back()`.
6. **Small players.** People treat a table as a solid box. `runtime/solid.gd` makes the real shape of whatever is near, on collision layers of its own, and leaves are soft. Use `Solid.MASK`. `solid.holds` knows what they can [hold on to](holds.md).
7. **A hotel that is already open.** `bookings.fill(40)`, after `settle()`, starts with that many guests staying, some of them days into their holiday, and keeps it about that full.

Movement, creatures and behaviour that another game could use belong in `assets_3d`. Only what is purely that game stays in its folder.
