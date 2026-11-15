# Live shared-training verification

The approved shared-training and role-preservation system is now active in the
desktop game. `verification.json` retains **48 passing fields across six
campaign traces**: fields 1–8, training-first and exploration purchase priorities,
training seed 31 and held-out seeds 701/709. No apparatus is placed.

These are the reviewed role-cap variant's exact deployments, rechecked using
`Simulation` and the real `Profile` purchase/reward/save/reload methods. The live
defaults match the reviewed numeric snapshot. Every purchase is affordable from
100 initial manure and actual first-clear rewards; the test invents no income,
future unlocks or upgrades. Each record contains its configuration, placements,
profile before the battle, purchases, expected outcome and reward.

Reproduce from the repository root:

```sh
python -m minigames.LocustWar.validate_live --output work/live-verification.json
```

The command opens only temporary profiles and preserves existing output files.
It records hashes of the relevant live sources and original archived report.

This is a regression check of retained solutions, not a new formation search or
a claim that every level is balanced. Fields 9–12 use the reviewed pressure table
but were not part of this shared-training pilot; later fields extrapolate it.
No species mastery is purchased in these witnesses. Group-skill activation limits
have dedicated tests, and mastery-heavy campaigns and apparatus need a later
balancing pass. The historical dominance findings remain in
[`role_system`](../role_system/README.md), with their original scope and limits.
