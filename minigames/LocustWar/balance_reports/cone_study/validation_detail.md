# Locust War balance study

Review only: no settings or campaign progression were applied. Placed apparatus is excluded; natural water remains.

Trials: 244; actual fast simulations: 244; cache hits: 0.
Turn cap: 1800. A timeout is an uncleared swarm, not a proof that the field is impossible.

## Sequential campaign reach

| Variant | Split | Upgrade path | Campaigns | Mean fields passed | Blocked campaigns |
| --- | --- | --- | ---: | ---: | ---: |
| candidate | heldout | balanced | 2 | 4.00 | 2 |
| candidate | heldout | specialist | 2 | 12.00 | 0 |
| candidate | heldout | unlock_rush | 2 | 2.50 | 2 |
| candidate | training | balanced | 1 | 4.00 | 1 |
| candidate | training | specialist | 1 | 12.00 | 0 |
| candidate | training | unlock_rush | 1 | 2.00 | 1 |

## Suspected dominant formations

- candidate / heldout: chicken led 91.9% of 37 solved fields (suspected dominance).
- candidate / training: chicken led 94.4% of 18 solved fields (suspected dominance).

Ties split credit. These are tested-strategy results, not proof of global optimality. Shared master seeds make levels and upgrade paths correlated.

Formation-trial win rates are the fraction of tested deployments that pass, not player win probabilities. The campaign policy tries every listed formation before choosing a winner.

## Initial-cohort field coverage

| Variant | Split | Path | Field | Reached / initial | Cleared / initial |
| --- | --- | --- | ---: | ---: | ---: |
| candidate | heldout | balanced | 1 | 2 / 2 | 2 / 2 |
| candidate | heldout | balanced | 2 | 2 / 2 | 2 / 2 |
| candidate | heldout | balanced | 3 | 2 / 2 | 2 / 2 |
| candidate | heldout | balanced | 4 | 2 / 2 | 2 / 2 |
| candidate | heldout | balanced | 5 | 2 / 2 | 0 / 2 |
| candidate | heldout | balanced | 6 | 0 / 2 | 0 / 2 |
| candidate | heldout | balanced | 7 | 0 / 2 | 0 / 2 |
| candidate | heldout | balanced | 8 | 0 / 2 | 0 / 2 |
| candidate | heldout | balanced | 9 | 0 / 2 | 0 / 2 |
| candidate | heldout | balanced | 10 | 0 / 2 | 0 / 2 |
| candidate | heldout | balanced | 11 | 0 / 2 | 0 / 2 |
| candidate | heldout | balanced | 12 | 0 / 2 | 0 / 2 |
| candidate | training | balanced | 1 | 1 / 1 | 1 / 1 |
| candidate | training | balanced | 2 | 1 / 1 | 1 / 1 |
| candidate | training | balanced | 3 | 1 / 1 | 1 / 1 |
| candidate | training | balanced | 4 | 1 / 1 | 1 / 1 |
| candidate | training | balanced | 5 | 1 / 1 | 0 / 1 |
| candidate | training | balanced | 6 | 0 / 1 | 0 / 1 |
| candidate | training | balanced | 7 | 0 / 1 | 0 / 1 |
| candidate | training | balanced | 8 | 0 / 1 | 0 / 1 |
| candidate | training | balanced | 9 | 0 / 1 | 0 / 1 |
| candidate | training | balanced | 10 | 0 / 1 | 0 / 1 |
| candidate | training | balanced | 11 | 0 / 1 | 0 / 1 |
| candidate | training | balanced | 12 | 0 / 1 | 0 / 1 |
| candidate | heldout | specialist | 1 | 2 / 2 | 2 / 2 |
| candidate | heldout | specialist | 2 | 2 / 2 | 2 / 2 |
| candidate | heldout | specialist | 3 | 2 / 2 | 2 / 2 |
| candidate | heldout | specialist | 4 | 2 / 2 | 2 / 2 |
| candidate | heldout | specialist | 5 | 2 / 2 | 2 / 2 |
| candidate | heldout | specialist | 6 | 2 / 2 | 2 / 2 |
| candidate | heldout | specialist | 7 | 2 / 2 | 2 / 2 |
| candidate | heldout | specialist | 8 | 2 / 2 | 2 / 2 |
| candidate | heldout | specialist | 9 | 2 / 2 | 2 / 2 |
| candidate | heldout | specialist | 10 | 2 / 2 | 2 / 2 |
| candidate | heldout | specialist | 11 | 2 / 2 | 2 / 2 |
| candidate | heldout | specialist | 12 | 2 / 2 | 2 / 2 |
| candidate | training | specialist | 1 | 1 / 1 | 1 / 1 |
| candidate | training | specialist | 2 | 1 / 1 | 1 / 1 |
| candidate | training | specialist | 3 | 1 / 1 | 1 / 1 |
| candidate | training | specialist | 4 | 1 / 1 | 1 / 1 |
| candidate | training | specialist | 5 | 1 / 1 | 1 / 1 |
| candidate | training | specialist | 6 | 1 / 1 | 1 / 1 |
| candidate | training | specialist | 7 | 1 / 1 | 1 / 1 |
| candidate | training | specialist | 8 | 1 / 1 | 1 / 1 |
| candidate | training | specialist | 9 | 1 / 1 | 1 / 1 |
| candidate | training | specialist | 10 | 1 / 1 | 1 / 1 |
| candidate | training | specialist | 11 | 1 / 1 | 1 / 1 |
| candidate | training | specialist | 12 | 1 / 1 | 1 / 1 |
| candidate | heldout | unlock_rush | 1 | 2 / 2 | 2 / 2 |
| candidate | heldout | unlock_rush | 2 | 2 / 2 | 2 / 2 |
| candidate | heldout | unlock_rush | 3 | 2 / 2 | 1 / 2 |
| candidate | heldout | unlock_rush | 4 | 1 / 2 | 0 / 2 |
| candidate | heldout | unlock_rush | 5 | 0 / 2 | 0 / 2 |
| candidate | heldout | unlock_rush | 6 | 0 / 2 | 0 / 2 |
| candidate | heldout | unlock_rush | 7 | 0 / 2 | 0 / 2 |
| candidate | heldout | unlock_rush | 8 | 0 / 2 | 0 / 2 |
| candidate | heldout | unlock_rush | 9 | 0 / 2 | 0 / 2 |
| candidate | heldout | unlock_rush | 10 | 0 / 2 | 0 / 2 |
| candidate | heldout | unlock_rush | 11 | 0 / 2 | 0 / 2 |
| candidate | heldout | unlock_rush | 12 | 0 / 2 | 0 / 2 |
| candidate | training | unlock_rush | 1 | 1 / 1 | 1 / 1 |
| candidate | training | unlock_rush | 2 | 1 / 1 | 1 / 1 |
| candidate | training | unlock_rush | 3 | 1 / 1 | 0 / 1 |
| candidate | training | unlock_rush | 4 | 0 / 1 | 0 / 1 |
| candidate | training | unlock_rush | 5 | 0 / 1 | 0 / 1 |
| candidate | training | unlock_rush | 6 | 0 / 1 | 0 / 1 |
| candidate | training | unlock_rush | 7 | 0 / 1 | 0 / 1 |
| candidate | training | unlock_rush | 8 | 0 / 1 | 0 / 1 |
| candidate | training | unlock_rush | 9 | 0 / 1 | 0 / 1 |
| candidate | training | unlock_rush | 10 | 0 / 1 | 0 / 1 |
| candidate | training | unlock_rush | 11 | 0 / 1 | 0 / 1 |
| candidate | training | unlock_rush | 12 | 0 / 1 | 0 / 1 |

## Difficulty spike signals

- candidate / balanced / training, field 2: crop saved fell 19.4 percentage points; pass rate fell 0.0 points (1 paired seeds).
- candidate / balanced / training, field 5: crop saved fell 8.3 percentage points; pass rate fell 100.0 points (1 paired seeds).
- candidate / balanced / heldout, field 2: crop saved fell 19.4 percentage points; pass rate fell 0.0 points (2 paired seeds).
- candidate / balanced / heldout, field 5: crop saved fell 18.1 percentage points; pass rate fell 100.0 points (2 paired seeds).
- candidate / unlock_rush / training, field 3: crop saved fell 2.8 percentage points; pass rate fell 100.0 points (1 paired seeds).
- candidate / unlock_rush / heldout, field 3: crop saved fell 8.3 percentage points; pass rate fell 50.0 points (2 paired seeds).
- candidate / unlock_rush / heldout, field 4: crop saved fell 5.6 percentage points; pass rate fell 100.0 points (1 paired seeds).

## Predator effectiveness

| Variant | Species | Eaten | Deployment points | Kills / point | Downtime |
| --- | --- | ---: | ---: | ---: | ---: |
| candidate | Chicken | 34769 | 26685 | 1.303 | 57.6% |
| candidate | Duck | 3863 | 4760 | 0.812 | 65.6% |
| candidate | Guinea Fowl | 23890 | 29750 | 0.803 | 69.6% |
| candidate | Starling | 1814 | 1690 | 1.073 | 43.7% |

Downtime includes searching, fetching water, drinking, retreating and pooping. Per-battle status counts, attacks, crop damage and pressure samples are in report.json; pooled kills/point is descriptive, not a causal species ranking.

## Verified solutions

Retained 94 exact affordable witnesses. Each contains configuration, seed, deployment, upgrades, unlocks, prior spending/reward ledger and its expected result. At most two distinct formations are retained per solved field/profile.

Held-out numerical settings stay fixed, but formations are searched on held-out fields too. This tests discovery on new fields, not a frozen player policy.

## Limits and next decisions

- Review held-out campaign reach, crop damage and formation diversity before choosing a proposal.
- No apparatus was placed. The two natural water sources and personal drinking/poop upgrades remain active.
- Campaign paths stop at the first unsolved field. Later-level averages therefore describe surviving paths, not every initial player.
- Formation-trial win rates are not player win probabilities. Campaign progression uses an oracle that tries every listed formation before selecting a clear.
- Levels and upgrade paths sharing a master seed are correlated. Trial counts are not independent statistical sample sizes, and pooled dominance can reflect unlock availability.
- Verified solutions prove passability for their recorded seed and affordable profile only. Untested seeds and profiles are not guaranteed.
- Candidate stats and progression curves are separate review artifacts. This study never applies them to gameplay.
