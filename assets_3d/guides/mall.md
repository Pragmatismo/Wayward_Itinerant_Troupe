# Cinemas and malls

## Films

Put a **Cinema screen** on any map and it shows a film. It takes them from a `cinema` folder, one after another in the order of their names, and then starts again.

1. Make a `cinema` folder in the project, beside its `game.json`. For the mall that is `minigames/WaywardMonkeys/worlds/mall/cinema`.
2. Put `.ogv` files in it. `.ogg` with pictures in will do as well. Begin the names with a number to put them in order.

A project with films of its own shows only those. Without any, it shows what is in [assets_3d/cinema](../cinema), which has a short reel to go before the film. Copy that into the project's folder to keep it.

They have to be Ogg Theora, which is the only kind Godot plays by itself. Small is fine, as the screen is a good way off. This makes one 480 wide at 15 frames a second:

```sh
ffmpeg -i film.mp4 -vf "scale=480:-2,fps=15" -c:v libtheora -q:v 5 -c:a libvorbis -q:a 2 "1 film.ogv"
```

- **Any shape.** It is shown as large as it goes, with dark down the sides or above and below.
- **The sound** is loudest in front of the screen, fades with distance and is muffled through a wall. **Cinemas** under the World tab turns it down.
- **Every screen on a map** shows the same thing at once. It pauses when nobody is within about 50 metres.
- **A file that is not Theora** is left out, and the log says which.
- **It is dark in there.** A region with a screen and rows of **cinema seats** in it is kept dark while there is a film, apart from what comes off the screen.

The big screen is 9 metres by 4, and the small one 4 by 2.25. Any other model can be a screen: give its kit `film`, by variant, with the middle of the bottom edge, width and height in metres, `{"Big": [0, 1.1, 0.012, 9, 4.05]}`. The code is [cinema.gd](../runtime/cinema.gd). The reel is made by `source/generators/cinema_reel.py`.

## A mall

Everything is made by `source/generators/mall.py`, in `architecture/mall`, `equipment/mall`, `equipment/shops` and `equipment/cinema`.

- **A bay is 6 metres.** A **Shop front** stands on the line where the shop begins. An **Upstairs gallery** goes at the same place, at an elevation of nought, and is drawn at the height it belongs.
- **Glass roof** goes along the middle, 7 metres from the shops on both sides, one to a bay. It keeps the rain off. **Bridge across the mall** and **Gap for a bridge** go together.
- **The shops** are ordinary rooms: walls 3.9 m high on three sides, a ceiling at 3.9, and fronts along the fourth. Any shop from the hotel fits.
- **Lit signs** go on the front at an elevation of 3.06, a hand's breadth out.
- **Roofs, bridges and galleries** are put away when you look down on the map. In the map editor they come back on the **Ceilings** and **Tower** tabs.

- **Inside**, there are ceiling lights, walls of jumpers, shoes and records, posters and neon, all made by `mall_fittings.py`. Lights go at the ceiling's height less 0.12.
- **The pet shop** is ordinary cages in an ordinary shop. [What happens when one is opened](animals.md#in-a-cage).

## What people do there

| | |
|---|---|
| **Round the shops** | Rails, videos, glass counters, the fitting room, sunglasses, the photo booth, the phones, gum, a ride for twenty pence, a wish in the fountain, and where they left the car |
| **At the pictures** | Tickets, popcorn, and a film. Some of them cry, some go to sleep and one tells the others to be quiet |
| **Looking in the pet shop** | Just looking |
| **Something to eat** | A **Food counter** is a service like the beach kitchen. Somebody has to stand behind it, or people help themselves. `serves` in [services.json](../services.json) is what each variant does |

They come up wherever those things are, on any map. [Pastimes](pastimes.md).

**Staff** are the **Security guard**, **Usherette**, **Mascot**, **Mall manager**, **Perfume counter**, **Stylist**, **Pet shop keeper** and **Counter server** jobs, and none of them needs a zone. A shop with a till wants a **Shop assistant** with a zone painted over it, as at the hotel. What the new shelves sell is in [shop.json](../shop.json).

**Shoppers** are their own [group](guests.md#not-only-tourists), dressed for 1988. The clothes are in [mallwear.gd](../character_editor/mallwear.gd): shell suits, batwing jumpers, puffball skirts, shoulder pads and a chicken.

What people do is made by `mall_motion.py`, what they hold by `mall_props.py`, and the cages by `pet_shop.py`, all in `source/generators`. `--check --mall` tests the lot.
