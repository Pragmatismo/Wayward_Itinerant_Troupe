# Making Wayward assets

Start here even if the request is just “make me a …”. Paths in commands start at the repository root. Read the relevant guide and inspect one working neighbour before editing. Use the existing art style, scale and library organisation. Make reasonable choices and report them. The contributor need only describe the desired result.

| Request | Read first |
|---|---|
| New model, remodel, variant, state, prop or fitting | [Kit workflow and tested recipe](guides/objects.md) |
| Someone uses an object | [Object interaction contract](character_editor/interactions.md), especially [loop timing](character_editor/interactions.md#looped-activities) |
| Independent motion or hand-held prop | [Motion and prop formats](character_editor/README.md#writing-clips-by-hand-or-with-an-ai) |
| Projects, where files are looked for, a game's own version of something | [Projects](guides/projects.md) |
| Unique characters, their stories, states and dialogue | [Characters](guides/characters.md) |
| What guests want, who they are, their bios and travel companies, activity labels, stickers, brochures | [Guest design](guides/guests.md) |
| What guests do with an afternoon: beach time, a night at the bar, and their areas, outfits and chains | [Pastimes](guides/pastimes.md) |
| Somebody with a toolbox, or anything about televisions | [Maintenance and televisions](guides/maintenance.md) |
| Cinemas and the films they show, shops to fill a mall with | [Cinemas and malls](guides/mall.md) |
| Farms, and who works on one | [Farms](guides/farm.md) |
| Rivers, rubber rings, rope swings and everybody in the water | [Rivers](guides/river.md) |
| Pets, wild animals and what people make of them | [Animals](guides/animals.md) |
| What can be climbed, run along or swung from | [Holding on](guides/holds.md) |
| Guest decisions or job integration | [Studio](character_editor/README.md), [runtime](runtime/README.md) and [guest preferences](behaviour.json) |
| Wall openings, surfaces, Blender modules | [Module dimensions](standards/modules.md) and matching section of [rebuild instructions](CONTRIBUTING.md) |

1. Search by title and ID. For a remodel keep the original ID, placement, axes, variant and state names and existing map references. Find the generator that owns the asset. For a new family choose an unused ID and a small separate generator. Ordinary models use a generated JSON .kit with embedded thumbnails. They do not require Blender, GLB export or catalogue sync.
2. Deliver editable source and the generated output together. Never patch generated Godot copies. Review all changes after regeneration. Keep other contributors' work intact, leave maps and other projects alone, and exclude caches and temporary files. Record source and reuse permission for external art. Never assume downloaded art is redistributable.
3. For interactions deliver a matching default object .caj. Plan reachable approach, entry, activity and exit. For sustained activities animate the intro once, loop only the middle, finish the outro once and leave a route back to the approach pose. Check both bodies. Keep reusable motions separate from guest preferences.
4. Run the [relevant checks](guides/objects.md#checking-a-contribution). Explain where to find the item, what changed, which checks passed and what still needs visual inspection. Distinguish Studio preview, headless checks and actual NPC use.
