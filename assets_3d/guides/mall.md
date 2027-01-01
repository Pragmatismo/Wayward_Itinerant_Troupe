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
- **The jeweller's** is a **Jeweller's counter**, straight, with a till and a corner to turn. They join end to end. **Clocks and watches** goes on the wall behind it, and **Tiara under glass** wherever everybody can see it.
- **The pet shop** is ordinary cages in an ordinary shop. [What happens when one is opened](animals.md#in-a-cage).

- **To tell people about something**, there is an **Advert on a board** with an arrow on it, left, right or here, posters, banners, and two things for outside the shop: a **Stand of shoulders** and a **Stand of squeaky monkeys**. They are made by `mall_adverts.py`, which has the pictures, and posters and banners share them. Another product is another picture there.

## Things to go up

For anybody small enough. Made by `mall_climbs.py`, and all of it works on any map.

| | |
|---|---|
| **Cinema screen** | The curtains at the sides go all the way up, and there is a rail along the top |
| **Cinema speaker for a wall** | Its top is 1 metre above where it is put, and is a good place to land |
| **Lamp on a pole from the wall** | To swing round. 1.9 m past one speaker and 3.35 short of the next, with the pole 1.1 m above the tops of them |
| **Pole with a pennant** | Out from the edge of the gallery, at an elevation of 4.05 and 3.2 m apart. Eight in a row can be done without coming down |
| **Rope of flags** | From one gallery to the other, along the tops of the rails, at 5.25 |
| **Balloons on a mobile** | Hangs from the glass roof, with room in the baskets for one |
| **Bar hung from the ceiling** | At the ceiling's height. In chrome, in brass, and as a perch |
| **Ladder on wheels** | Up against shelves. The long one goes up through a skylight |
| **Pergola for over tables** | 4.1 by 3.5 m, with bars all the way across |
| **Soft play** | A tower, monkey bars, a net, a slide, a ball pit and a trampoline. The last two are bouncy |

**On the roof.** A **Flat roof over a shop** stands where its front does, is drawn over a ceiling at 3.9 m and has a parapet. One **With a skylight** is a way in as long as the ceiling tile under it is left out: half a metre to the right of the middle as you face the shop from outside, and 8.5 m back. Everything else for up there goes at an elevation of 3.96: **Roof machinery**, **Growing on a roof**, a **Roof sign** and a **Maintenance shed with a party in it**. **Ivy over a wall** stands at the foot of one and comes over the top. These are made by `roof_garden.py`.

**Information desk** has a microphone that works, for a monkey. Any model with `tannoy` in its kit is heard all over, instead of ringing.

Going down a wall of the cinema, the first speaker is 2.7 m from the screen and its top 1.3 m below the top of the curtains. The room has to be 6.6 m high. [What else can be held on to](holds.md).

## What people do there

| | |
|---|---|
| **Round the shops** | Rails, videos, glass counters, the fitting room, sunglasses, the photo booth, the phones, gum, a ride for twenty pence, a wish in the fountain, and where they left the car |
| **At the pictures** | Tickets, popcorn, and a film. Some of them cry, some go to sleep and one tells the others to be quiet |
| **Looking in the pet shop** | Just looking |
| **Something to eat** | A **Food counter** is a service like the beach kitchen. Somebody has to stand behind it, or people help themselves. `serves` in [services.json](../services.json) is what each variant does |

They come up wherever those things are, on any map. [Pastimes](pastimes.md).

**Staff** are the **Security guard**, **Usherette**, **Mascot**, **Mall manager**, **Perfume counter**, **Stylist**, **Pet shop keeper**, **Counter server** and **Animal control** jobs, and none of them needs a zone. A shop with a till wants a **Shop assistant** with a zone painted over it, as at the hotel. What the new shelves sell is in [shop.json](../shop.json).

**Shoppers** are their own [group](guests.md#not-only-tourists), dressed for 1988. The clothes are in [mallwear.gd](../character_editor/mallwear.gd): shell suits, batwing jumpers, puffball skirts, shoulder pads and a chicken.

What people do is made by `mall_motion.py`, what they hold by `mall_props.py`, and the cages by `pet_shop.py`, all in `source/generators`. `--check --mall` tests the lot.
