# Characters

A character is one file with everything about them: how they look, who they are, their story, your notes, who they know, what they say and the different states they can be in. A project's own are in its `people` folder. The ones every project shares are in `characters/collection`. If both have a `purpala.json` the project's is used.

Edit them in **Character Studio → People**. The bar above the pages says which state you are editing.

| Page | |
|---|---|
| Body, Skin, Hair, Tattoos, Wardrobe, Personality | How they look and behave |
| About | Age, home, job, love life, likes and dislikes |
| Story | What their filofax says about them, and notes that only you see |
| Relationships | Who they are to each other and how well they get on |
| Dialogue | Things only they say |

Two things go in the file by hand. `"called"` in `about` is what people call them if it is not their first name, as nobody calls a mayor Reg. Titles such as Lady, Miss and Colonel are understood without it. `"animals": {"corgi": 0.9}` is how well a kind of animal already knows them, from 0 to 1.

Anything left empty is made up by the game, the same way every time, so Jin stays the same Jin.

## States

A state is another version of the same person: Purpala after the wedding, with pink hair. **+ New state**, then change anything on any page. Only the differences are kept, so if you later fix her nose it is fixed in every state. The line under the menu is for you to say what happened and when.

Which one they are in is decided by the first of these that says anything:

1. A change while the game is running
2. `states` in the project's [game.json](projects.md)
3. **Starts as** for that person on the map
4. **Starts like this** in Studio
5. Their usual self

They change on the day given in `changes` in game.json, from **F2 → Spawn & inspect** while you try things out, or with `g.characters.change("purpala","Pink hair")` from code. They wait until they have finished what they are doing. They remember everything and stay on shift.

## Dialogue

It is written like [talk.txt](../people/voices/talk.txt), whose top explains every mark. **A** is always them.

```
# hello
A: Darling, you look exhausted.
+B: I am.
-B: This is my face.

# anything
A: I once owned a boat.
```

Their own lines are used most of the time when there is one that fits, and everybody else's fill the gaps. **# anything** can turn up in any quiet moment. A state can have its own dialogue, which replaces the usual.

## Relationships

Saying it once is enough. If Purpala's file says Jin is her sister, Jin knows. Add it to both files if they see things differently. They only count while both are staying or working there. The note beside each is for you and does nothing yet.

## On the map

People added from **This project** or **Library** follow their file, so a change in Studio shows on every map. Press **Read people again** in the map editor after saving in Studio. The map keeps where they stand, their job, team and room. **Starts as** picks their state there.

People placed before projects existed carry their own copy on the map, and still work. **Save as a character** gives one a file in the project with the clothes they have on. **Use their character file** swaps the old copy for the file with the same name.

## The file

Every part is optional apart from the looks.

```json
{
  "version": 1, "name": "Purpala Finch", "model": "mara", "skin": "ca855c", "hair": "543123",
  "wardrobe": {}, "personality": {"fun": 70},
  "about": {"age": 44, "says": "she", "home": "Whitby", "job": "", "status": "single", "loves": ["yoga"], "hates": []},
  "story": "She came for a weekend in 1994.", "notes": "Secretly the owner.",
  "lines": "# hello\nA: Darling.\n",
  "links": {"jin": {"says": "sister", "bond": 91, "notes": "Owes her money"}},
  "states": {"Pink hair": {"what": "After the wedding", "hair": "e05fa0"}},
  "state": ""
}
```

Add keys of your own if you like. Studio keeps anything it does not recognise. In code [characters.gd](../runtime/characters.gd) has everybody's file in `docs`.
