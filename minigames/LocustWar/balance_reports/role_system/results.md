# Shared training and attack-role prototype

Research only: no live rules, profile, preset or campaign curve were changed.

Recorded 1006 formation trials across 18 campaign traces. Fields 1–8; turn limit 600.

All variants use identical revised purchase priorities, stat settings, deployment prices, seeds and field configurations. The species-training control applies core purchases to Chicken; shared training applies them to the whole flock, including future unlocks. The role-cap variant also limits Chicken and Starling to one target per ordinary attack, while named specials retain their explicit rules.

## Held-out comparison

| Rules | Mean fields passed | Chicken best | Mixed best | Leading monoculture | Competitive species sets | All tested paths complete |
| --- | ---: | ---: | ---: | --- | ---: | --- |
| species_training | 7.25 | 100.0% | 0.0% | chicken 100.0% | 1.18 | False |
| shared_training | 8.00 | 16.7% | 45.8% | starling 20.8% | 3.25 | True |
| shared_training_role_caps | 8.00 | 4.2% | 41.7% | guinea 33.3% | 3.08 | True |

Dominance and competitive-roster measures use reached held-out fields with at least three species unlocked. Ties share credit. Competitive means passing within ten crop-preservation points of the best result. Different species sets count separately; different arrangements of the same species set do not.

## Common-case cross-check

Progression changes which fields are reached. The following comparison holds the solved field/profile cases constant across all three rulesets. It complements campaign reach; it does not count newly reachable fields as failures.

| Rules | Common cases | Chicken best | Mixed best | Competitive species sets |
| --- | ---: | ---: | ---: | ---: |
| species_training | 21 | 100.0% | 0.0% | 1.24 |
| shared_training | 21 | 19.0% | 42.9% | 3.38 |
| shared_training_role_caps | 21 | 4.8% | 38.1% | 3.05 |

## Campaign reach

| Rules | Split | Seed | Purchase path | Fields passed |
| --- | --- | ---: | --- | ---: |
| species_training | training | 31 | training_first | 8 |
| species_training | training | 31 | exploration | 5 |
| species_training | heldout | 701 | training_first | 8 |
| species_training | heldout | 701 | exploration | 8 |
| species_training | heldout | 709 | training_first | 8 |
| species_training | heldout | 709 | exploration | 5 |
| shared_training | training | 31 | training_first | 8 |
| shared_training | training | 31 | exploration | 8 |
| shared_training | heldout | 701 | training_first | 8 |
| shared_training | heldout | 701 | exploration | 8 |
| shared_training | heldout | 709 | training_first | 8 |
| shared_training | heldout | 709 | exploration | 8 |
| shared_training_role_caps | training | 31 | training_first | 8 |
| shared_training_role_caps | training | 31 | exploration | 8 |
| shared_training_role_caps | heldout | 701 | training_first | 8 |
| shared_training_role_caps | heldout | 701 | exploration | 8 |
| shared_training_role_caps | heldout | 709 | training_first | 8 |
| shared_training_role_caps | heldout | 709 | exploration | 8 |

## Provisional release gates

- species_training: fails all_tested_paths_complete, chicken_best_share_at_most_40pct, mixed_best_share_at_least_40pct, no_other_monoculture_above_40pct, mean_three_competitive_rosters, paired_mixed_best_at_least_40pct, paired_no_monoculture_above_40pct
- shared_training: all pilot gates pass
- shared_training_role_caps: fails paired_mixed_best_at_least_40pct

## Interpretation limits

- This is an eight-field pilot, not proof of full campaign balance. Training and validation master seeds are separate, but fields and paths sharing a master seed are correlated.
- Formation search selects the best tested option. The percentages describe this pool, not player first-attempt win probabilities or global optimality.
- No specials are purchased in these matched purchase queues. Special-heavy species mastery must be tested separately.
- Placed apparatus is excluded; two natural water sources remain.
- Trials stop at irreversible crop loss or the configured turn limit. Failed-trial metrics are truncated; passing traces are full clears.
- Passing the small pilot is insufficient for release: extend the chapter, test each species specialization, and add more independent validation seeds.
