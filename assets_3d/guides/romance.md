# People in love

Guests who came as a couple want each other's company, and now and then two people who have just met find they do too. It is on top of everything else in [Getting together](guests.md#getting-together): they still have their own plans, friends and lunch.

## What they do

Every so often one of them asks and the other comes along. They walk there hand in hand if they can and stay for up to an hour or two.

| Together | Where |
|---|---|
| Sitting close | Any two free seats side by side: sofas, benches, shelters |
| Looking at the view | The loveliest spot within a short walk |
| A walk | From one lovely spot to another |
| Slow dancing | Near a jukebox or DJ desk, or somewhere peaceful in the evening |
| Lying on towels | Open ground in the sun, near water if there is any. They help with sun lotion, rub each other's backs and share a snack or drink from the bag |
| Sunbathing | The two loungers nearest each other, or both on one |
| Side by side | Two of the same thing close together: massages, baths, gym machines |

Two massages at once need two couches close together and two therapists on duty. Paint in the second one and couples start using it.

Couples who happen to be walking the same way take hands. When one of them wins something, the other comes over for a quick kiss and says they are proud. Losing gets a squeeze.

## How far it goes

Nothing is tied to a named room. Each place is judged on what is there: how relaxing it is, flowers, water, noise, litter, weather and time of day.

| Step | Needs |
|---|---|
| Holding hands, an arm round each other | Nothing |
| A quick kiss, a squeeze | Not too many people looking |
| Cuddling | Somewhere fairly peaceful |
| A proper kiss | Somewhere peaceful, like the butterfly garden |

**Company.** Somebody close by counts for more than somebody across the room, and less if their back is turned. Nobody sees through walls. How many people a couple can put up with comes from their sociability, fun, adventure and rule following, leaning towards the shyer of the two. Shy couples stop and sit up when somebody comes near. Bold ones carry on. Carrying on takes a little less nerve than starting.

## Falling in love

- A good conversation between two single guests can leave a spark. Most pairs never have one, and there is no telling who will.
- Gender makes no difference. They must be adults, unrelated, free, and not too far apart in age.
- Once both feel it they look for each other and spend time together.
- After at least two of those, one of them may say so. The answer can be no, and nobody asks twice.
- If it is yes they are a couple from then on. It goes in both filofaxes and may turn up in their reviews. So does saying goodbye.

Staff and your own character are left out for now.

## What the player sees

**F2 → Sandbox → Conversations** has a **Romance** slider, from off to double, and a list of everybody in love here. **Find** goes to them. **Time together** sends them off at once, which is handy for testing a new corner of the map.

## Changing it

- **Words** are in [love.txt](../people/voices/love.txt), in the same format as `talk.txt`. Everybody in there means it.
- **Moves** come from `source/generators/romance_motion.py`, which writes `activity_romance.caj`, `activity_cuddle.caj` and `activity_towels.caj`.
- **Code** is in [runtime/romance](../runtime/romance): `romance.gd` decides who and how far, `together.gd` runs their time together, `setting.gd` judges the place, `seats.gd` fits a cuddle to any seat, `hands.gd` walks them hand in hand and `touch.gd` makes hands and faces meet whatever their heights.

```
godot --headless --path minigames/Sunward --fixed-fps 60 -- --check --love
```
