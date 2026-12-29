# The shared library

Everything a [project](guides/projects.md) can draw on. To add or change something start with [the instructions](AGENTS.md).

| Folder | What is in it |
|---|---|
| [library](library) | Models, as `.kit` recipes with their own thumbnails, plus the original `.glb` modules |
| [animations](animations) | Motions, one folder per style. `default` fills the gaps |
| [characters](characters) | Bodies, skin, groups to generate people from, and unique people every project shares |
| [clothing](clothing) | Painted clothes, attached clothes, jewellery and outfits |
| [people](people) | Names, home towns, jobs, and everything people say |
| [activities](activities), [stickers](stickers) | What guests can want, which objects give it, and the pictures for it |
| [jobs](jobs), [behaviours](behaviours), [events](events), [trips](trips) | What staff and guests do |
| [runtime](runtime/README.md) | The running game |
| [map_editor](map_editor/README.md), [character_editor](character_editor/README.md) | The editors |
| [guides](guides) | How each part works |
| [source/generators](source/generators) | The scripts that make the models and motions. [Rebuilding](CONTRIBUTING.md) |
| [standards](standards/modules.md) | Dimensions for `.glb` modules and wall fittings |

The loose `.json` files are settings: `appeal` how attractive things are, `behaviour` what guests do for fun, `services` who serves what, `kitchen` the menu, `shop` what is on sale.
