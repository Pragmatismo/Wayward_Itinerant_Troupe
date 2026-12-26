# Vehicles

| Folder | What is in it |
|---|---|
| `cars` | Small hatchback, estate car, camper van |
| `bicycles` | Town bicycle, racing bicycle, mountain bike |
| `motorbikes` | Motorbike, motor scooter |
| `trips` | Minibus, pleasure launch |
| `resort` | Golf buggy |

+Z is forward and the wheels stand at y = 0. Everything but the buggy comes from `source/generators/vehicles.py`, along with the helmets and the riding clips, and has a `vehicle` block so staff can travel on it. [Events and the people who run them](../../guides/events.md) explains the block and how to add another. All of them can also be placed as scenery. The two in `trips` are for [day trips](../../guides/trips.md).
