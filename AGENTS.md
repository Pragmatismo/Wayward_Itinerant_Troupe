# Wayward repository

Read this first. Then open only the guide for the job in hand. Paths and commands start at the repository root. Godot 4.8.

| Folder | What it is |
|---|---|
| `assets_3d/` | Everything games share: models, animations, clothing, characters, jobs, behaviour, dialogue and the running code. Also the two editors, `map_editor` and `character_editor` |
| `minigames/Sunward/` | A project: only what belongs to that game. Its maps, characters, timetable and `game.json` |
| `minigames/WaywardMonkeys/` | A game of its own: a monkey stealing an outfit from the Sunward hotel to wear to a party. [The plan](minigames/WaywardMonkeys/TODO.md) |
| `sandbox/` | Runs any project. `check.gd` has the headless tests |

- **Making or changing anything in `assets_3d`, however small the request:** follow [assets_3d/AGENTS.md](assets_3d/AGENTS.md). It says which guide covers what.
- **Something for one game only:** put it in that project's folder. Files there are used before the library's. [Projects](assets_3d/guides/projects.md).
- **Maps belong to the maintainer.** Do not edit or resave them. Test on a copy or a temporary map.
- **Rules come from data, not special cases.** Anything new should work on any map, with whatever objects, places and people are there.
- Kits hold large embedded pictures. Print their metadata, never the whole file.
- When something changes, correct the guide that describes it in the same commit. Say what is true now, not what changed.
