# People in love

Guests who came as a couple want each other's company, and now and then two people who have just met find they do too. It is on top of everything else in [Getting together](guests.md#getting-together): they still have their own plans, friends and lunch.

## What they do

Every so often one of them asks and the other comes along. They walk there hand in hand if they can and stay for up to an hour or two.

| Together | Where |
|---|---|
| Sitting close | Any two free seats side by side: sofas, benches, shelters. A **Picnic for two** is kept for couples, who sit down on it, touch glasses and feed each other strawberries |
| Looking at the view | The loveliest spot within a short walk |
| A walk | From one lovely spot to another |
| Slow dancing | Near a jukebox or DJ desk, or somewhere peaceful in the evening |
| Lying on towels | Open ground in the sun, near water if there is any. They help with sun lotion, rub each other's backs and share a snack or drink from the bag |
| Sunbathing | The two loungers nearest each other, or both on one |
| Side by side | Two of the same thing close together: massages, baths, gym machines |

### Going about as one

When they are together they share one place to be, with one on the left and one on the right.

- Whoever is ahead eases off and whoever is behind steps out.
- More than two metres apart, the one in front stops, turns round and waits.
- Where it is too narrow for two they go in single file, then come back together on the far side.

### Eating and drinking

If either is hungry or thirsty they go together. One queues while the other waits close by, out of the way and out of staff areas. Whoever goes always gets two and hands one over. If there are two free machines side by side they use one each. Water coolers and coffee machines are one after the other.

Then they find two seats at the same table, eat at their ease and leave when both have finished. A can from a machine, or anything when no table is free, they have standing up facing each other. Somebody who ate in the last two and a half hours is not dragged along to lunch.

### Back in a minute

A toilet break is the one time they separate. The other waits where they are, and then they carry on with whatever it was.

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
- **Moves** come from `source/generators/romance_motion.py`, which writes `activity_romance.caj`, `activity_cuddle.caj` and `activity_towels.caj`. Handing over, eating standing up and carrying plates come from `source/generators/sharing_motion.py`.
- **A seat with something on it for two** has `together` in its `.caj`, a list of actions from `activity_cuddle.caj` such as `["chink","feed"]`. They do those between cuddles. An action made for legs out along the ground has `laid`.
- **A couple put down next to one** in the map editor are at it when the map opens.
- **Code** is in [runtime/romance](../runtime/romance): `romance.gd` decides who and how far, `together.gd` runs their time together, `setting.gd` judges the place, `seats.gd` fits a cuddle to any seat, `hands.gd` keeps them together on the move, `supper.gd` feeds them and `touch.gd` makes hands and faces meet whatever their heights.

```
godot --headless --path sandbox --fixed-fps 60 -- --check --love
godot --headless --path sandbox --fixed-fps 60 -- --check --couple
```
