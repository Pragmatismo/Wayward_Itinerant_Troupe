# Wayward Monkeys

You are a small monkey. There is a hotel. Get in, steal something, and get out with it.

So far you can run about, climb, swing, help yourself to things, get chased and take what you have home to the tree. There are no missions yet. [The plan](TODO.md).

Import `project.godot` in this folder and press F5. It starts in the playground, under the old olive tree by the beach.

| | Keyboard and mouse | Controller |
|---|---|---|
| Move | WASD or arrows | Left stick |
| Run | Shift | X or right trigger |
| Jump, longer for higher | Space | A |
| Over: up walls, onto things, onto a bar to stand on it | Right button, or E | Right shoulder |
| Under: swing through and away, or slide. Hang on, if you are not running | Left button, or Q | Left shoulder |
| Take what is in reach. Hold to put the last thing down | F, or middle button | B |
| Look | Mouse, wheel for nearer and further | Right stick |
| Menu, and the other levels | Esc | Start |

- **Running along things.** Land on anything thin, roughly in line with it, and you stick to it. Benches, barriers, chair backs and fences all count. Turn right away from it to step off, or jump.
- **Over or under.** Run at a table and you have a moment to choose. Neither one slows you down.
- **Under**, running: you grab the edge or bar, swing beneath it and let go by yourself at the far end of the swing, going the way you were going, only faster. Let go of the button sooner for a shorter, flatter one. Too low to swing under, and you go flat out along the floor instead. You are steered round table legs. Each press is one grab, and you can press early.
- **Under**, not running: you hang on. Push to swing, move along it hand over hand, wait. Press Over to climb up and stand on it, let go to drop, or start running with a direction to fling yourself off.
- **Over**: up the side and onto the top. Something thin you cross in one hop when you are running, and stand on when you are not.
- **Scrambling** is the same button held against a wall. Push towards the wall to go up, sideways to go along and away to come down. Wood and brick use up your breath and you start to slip. Trees and trellis do not. Tiles, paint and glass are no good. Jump to spring off.
- **Never stuck.** Wedged between branches or inside something, it is let out after a moment, to the nearest place with room, and never through a wall.
- One leads to another: jump at a wall with some speed and it takes you further up it. In the playground, run along a bench, swing from the shower and land on the next bench.
- **The cat.** Go near it and it hisses, and instinct takes over. The monkey runs by itself until it is well away, faster than it can usually go. You can still steer a bit and jump. Push towards a tree and it goes up it, and stays there safe until you jump down. If the cat comes after you, turn or jump just as it leaps. If it lands on you, you go head over heels and drop whatever you had. Asleep, it can be crept past. It might also creep up on you, but not while you are looking.
- **On its own ground the cat is worse.** Round its basket it hisses sooner and nearly always gives chase. Leave and it sits down.
- **The nets.** Set foot in the kitchen and the chef drops everything, whips out a net and comes after you. The waiters are the same about the dining room. Get out of the room and you never existed. The caretaker is different: he looks for you anywhere, comes when somebody shouts, and keeps looking for a while when he loses you. None of them comes near your own tree.
- **Getting away from a net.** They aim at where you are going, and then they cannot change their minds. Turn or jump once it is on its way. A dark ring shows where a big one will land. Under a table is safe from anything coming down. Two and a half metres up is out of reach. Right by their feet is no better than anywhere else: they mop round them. A `!` at the edge of the screen is somebody you cannot see, and it goes red as they swing.
- **Caught** is the end of that run. You are back at the tree with nothing.
- **Windows and doors.** Doors open for people and not for you, though people often leave them open for a while, unless there has been a monkey about. A window that is open can be jumped through. Take off about two metres away.
- **Helping yourself.** Anything small can be taken: off the floor, a table or a shop shelf, out of somebody's hand, or straight off their nose or their head, chef's hats included. Its name floats over it when it is in reach. Each kind of thing has its own place, so you can go home in somebody's glasses and hat with a handbag over your tail and a croissant in your mouth. Something big, such as a teddy under one arm, slows you down a little. Stand still and you play with what you have.
- **Getting it home.** The green sign points to the tree. Get there and it goes on the heap.
- **Long legs.** In a straight line people get up speed and catch you, the lively ones sooner. They cannot turn sharply once they have, and they run out of puff. So do not go straight: over, under, round and up. You land running, and they have to go the long way.
- **Who wants it back.** Nobody minds much about food. Glasses, lipstick, combs, phones and jewellery are another matter: the owner shouts, the caretaker hears, and whoever is near joins in. The better the thing, the further it carries and the more of them there are. Family always helps. Drop it, get up high or keep out of sight, and they give up. For a croissant they mostly just laugh.
- **Being seen.** The eye at the top opens as somebody becomes sure of you. Movement gives you away, and so does carrying something that is not yours. Keep behind people. Up high, or under something, and still, you are as good as invisible, and the eye has a leaf over it. The top of an arcade machine is ideal while you wait for somebody to open the door.
- **What they make of you.** Everybody is the same person every time: some coo, some take pictures, laugh, freeze or do not care. Some scream or stamp, which gives you a jolt but nothing like the cat. A few pick you up, carry you to the nearest open window and throw you out of it, quite gently. Out of doors they throw you away from the building. A table is not out of their reach, but the top of a cupboard is. Keep pressing jump to wriggle free. They keep anything that was somebody's.
- **People are furniture.** Over takes you up somebody and on to their shoulders, and jump springs you off, high and running. Under, at a run, takes you between their legs. A few enjoy it. Everybody else freezes for a second while it sinks in, and then up go their hands: they throw you off, or lift you down and carry you out. That second is long enough to have their glasses and go.

## Where things are

- **levels/** has one file each: which map, which part of it, what to add, the time of day and where you start. The maps are [Sunward's](../Sunward/README.md) own. Save a change to the hotel in the map editor and it is here the next time this is run.
- **monkey.gd** is how it moves. The numbers at the top are the feel of it: speeds, jump height, gravity.
- **tricks.gd** is what it does with its hands: over, under, hanging on and running along things. Its numbers are at the top too. What there is to hold on to comes from [holds.gd](../../assets_3d/guides/holds.md).
- **fright.gd** is what it does without being asked: jumping out of its skin, bolting and being knocked over. The cat is [hunter.gd](../../assets_3d/guides/animals.md#hunting) and its numbers are in [cat.json](../../assets_3d/animals/cat.json).
- **people.gd** is going up, off and under people. **loot.gd** is taking things and the heap at home. **loot.json** has what is left lying about on which furniture and what a shelf gives. What comes off people is shared with [the sandbox's monkeys](../../assets_3d/guides/animals.md#trouble). How each is carried is in [carry.json](../../assets_3d/guides/animals.md#what-a-monkey-carries-and-how).
- **folk.gd** is whether anybody has noticed and what sort of person they are. **folk.json** has how common each sort is, what in a personality leads to it, who helps whom, and what they say. **guest.gd** is one of them doing something about it.
- **posse.gd** is who minds about you, where, and what happens when you are caught. **keeper.gd** is one person with a net, and **net.gd** is the bag on it. **signs.gd** draws the eye, points at whoever is behind you, and the way home.
- **chasers.json** has everybody's numbers and what they shout. A key is a job or somebody's name, so anybody can be given a net. `guards` is a list of objects: they look after whichever rooms have those in. `seeks` has them look for you anywhere instead. It also has what makes the cat fiercer here.
- **eye.gd** is the camera, **controls.gd** the buttons and **menu.gd** the menu.
- **main.gd** starts it and **play.gd** puts the monkey in the living world. [How that works](../../assets_3d/guides/projects.md#building-another-game).

A level can `hire` people for jobs the map has nobody for. As soon as the map has its own chef or waiter, that one is used instead. `guests` as a number starts with that many already staying and scattered about, and the hotel stays about that full. Set to false it keeps everybody else away, and `visitors` is how many to bring in instead. `strew` set to false leaves nothing lying about. **Mind the nets** is a small level for the nets, and **Sticky fingers** for everything to do with guests and stealing.

A level's `cut` is explained at the top of [cut.gd](../../assets_3d/runtime/cut.gd). To rearrange the playground, change `add` in [playground.json](levels/playground.json): `at` is x and z in metres on the hotel map.

```sh
godot --headless --path minigames/WaywardMonkeys --fixed-fps 60 -- --check
godot --headless --path minigames/WaywardMonkeys --fixed-fps 60 -- --check --level=hotel
godot --headless --path minigames/WaywardMonkeys --fixed-fps 60 -- --check --level=nets
godot --headless --path minigames/WaywardMonkeys --fixed-fps 60 -- --check --level=thieves
```
