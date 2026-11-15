# Apparatus-free cone-combat study

**Recommendation: review these values as a playable specialization prototype;
keep the live numerical defaults unchanged for now.** The candidate and its
12-field pressure table have verified affordable solutions for a Chicken
specialist path, including two fresh validation seeds. Broader strategic
balance is still unfinished: mixed purchasing and unlock-first purchasing
stall early, and Chicken formations remain dominant in the tested campaign.

The separately requested combat change is active: attacks and offensive
specials use a forward cone (90° full aperture by default, editable from
45–90°). This study fixes the aperture at 90° to isolate stat, upgrade and
attack-radius changes. It places no water apparatus, catapults or callers.
The two natural water sources remain.

![Measured campaign crop preservation and controlled species comparison](study_charts.png)

The campaign panel follows three master seeds (training 11; validation 809 and
829), with correlated fields and purchase paths. The species panel averages
nine comparison cases per species and variant: three swarm patterns × three
comparison seeds, with all species available and no permanent upgrades. That
controlled role probe is not a campaign-affordability test.

## What the final validation found

The candidate was frozen using training seed 11, then tested on master seeds
809 and 829. Each campaign starts with 100 manure; upgrades and unlocks are
paid for using actual first-clear income only. Each field searches the same
four legal formations: Chicken, Guinea Fowl, mixed and staggered. It advances
using the best passing formation. This is a solution search, not a model of
player first-attempt win probability.

| Upgrade purchase path | Training 11 | Validation 809 | Validation 829 |
| --- | --- | --- | --- |
| Chicken specialist | Passed 12/12 | Passed 12/12 | Passed 12/12 |
| Balanced purchases | Blocked at field 5 | Blocked at field 5 | Blocked at field 5 |
| Unlock rush | Blocked at field 3 | Blocked at field 4 | Blocked at field 3 |

On the specialist path, the best tested crop-saved score stays between
**63.9% and 88.9%** across all three traces. Field 12 saves **65.3%, 67.3% and
67.3%** respectively. This is a more useful challenge range than the earlier
gentler-curve prototype, which frequently saved the entire crop after the
capstone was purchased.

Chicken formations still receive **91.9% of best-formation credit across 37
solved validation field/profile cases**. Ties split credit; these cases share
seeds and are not independent statistical samples. This is a dominance signal,
not proof that Chicken is globally optimal. The evidence does not support
calling the whole campaign balanced or guaranteeing every seed and profile.

## Proposed numerical changes

The proposal is [candidate.json](candidate.json); the original shipped values
are preserved in [baseline.json](baseline.json). The complete 22-parameter
diff is [stat_changes.csv](stat_changes.csv). Prices, unlock costs, apparatus
values and randomizers are unchanged.

| Parameter | Default | Candidate |
| --- | --- | --- |
| Each core branch, tiers I / II / III | 1.25 / 1.5 / 2× | 1.2 / 1.45 / 1.75× |
| Eating Machine | 3× | 1.25× |
| Guinea speed / reach / vision | 3 / 3 / 2 | 3.5 / 4.5 / 3.5 |
| Guinea consumption / capacity / thirst resistance | 1 / 5 / 2 | 2 / 6 / 3 |
| Duck attack-radius multiplier | 1 | 1.2 |
| Meerkat reach / attack-radius multiplier | 4 / 1 | 4.5 / 1.15 |
| Dragon speed / reach / attack-radius multiplier | 2 / 4 / 1 | 2.5 / 5.5 / 1.4 |

The capstone is the most important numerical finding. In the defaults,
tier III × Eating Machine gives **6× base stats**. The candidate gives
**2.1875×**. For a base-consumption-1 Chicken, rounding therefore produces two
bugs per ordinary attack rather than six. The old capstone also multiplies
speed, reach, capacity, vision and thirst resistance simultaneously; simply
adding more locusts did not remove the resulting power jump.

The controlled 300-point base-unit probe shows why species reach and radius
also need attention:

| Species | Default mean crop saved | Candidate base stats |
| --- | ---: | ---: |
| Guinea Fowl | 2.5% | 34.6% |
| Chicken | 35.5% | 35.5% |
| Duck | 20.4% | 24.1% |
| Starling | 62.3% | 62.3% |
| Meerkat | 21.6% | 31.8% |
| Bearded Dragon | 9.9% | 45.4% |

Each species spends as much as its price allows under the same 300-point cap;
unused points differ. All species are available, upgrade/unlock costs are
excluded, and there are no permanent upgrades. The probe's intermediate
candidate used a 1.5× capstone; because the probe applies no upgrades, its
base-unit results also apply to the final 1.25× candidate. Guinea searching
plus fetching-water time falls from 79.5% to 56.8% of recorded animal-turns;
hunting rises from 13.4% to 34.2%. Flying mobility remains a strong Starling
advantage. The raw and summarized observations are in the role-probe CSVs.

## Proposed progression table

[proposed_curve.json](proposed_curve.json) is an explicit, review-only table for
fields 1–12. Its funds rise from 240 to 350 (+10 per field); locust totals rise
from 100 to 650; arrival rates are **3, 3, 3, 4, 4, 5, 8, 10, 12, 14, 16, 18**.
The field grows from 6×6 to 7×7 at field 9. Arrival pressure rises after the
specialist's capstone becomes affordable instead of relying only on a longer
wave. See [proposed_curve.csv](proposed_curve.csv) for every field.

A four-field factorial control separated curve and stat effects. Across nine
traces per variant, mean fields passed were: defaults **2.89**, curve only
**3.22**, stats only **3.11**, both **3.44**. This small exploratory comparison
supports testing both together; it does not establish a population win rate.
The original curve is in [baseline_curve.json](baseline_curve.json), and the
control observations are in the factorial CSV/JSON files.

## Exact proof and reproduction

The package contains **972 recorded trial rows** from three completed
experiments: 216 controlled role trials, 512 factorial rows (440 actual
simulations plus 72 cache reuses), and 244 final-validation battles. That is
**900 simulation executions**, excluding verification and discarded exploratory
probes. The abandoned larger campaign matrix contributes no results here.

[validation_report.json](validation_report.json) contains the 244 final runs
and **94 retained winning solutions**, including exact fields, seeds,
placements, upgrades, unlocks, purchase/reward ledgers and preceding clear
witnesses. Every retained solution was independently re-run against the current
engine with its preceding clears and spending reconstructed from 100 manure.
All 94 passed; shared caching required 94 unique battle replays. Source hashes
and individual checks are in [verification.json](verification.json).

From the repository root:

```sh
python -m minigames.LocustWar.workbench --verify-report minigames/LocustWar/balance_reports/cone_study/validation_report.json
python minigames/LocustWar/balance_reports/cone_study/reproduce.py --experiment validation --output work/reproduced-cone-validation
```

`reproduce.py` also supports `factorial` and `role-probe`. Outputs must use a new
directory. Verification writes no files. [manifest.json](manifest.json) records
dataset and source hashes. No saved profile or balance preset was changed.

## Before applying a global rebalance

Keep this proposal separate until balanced purchasing and unlock-first paths
have viable alternatives through later fields. The next focused tests should
improve those paths and formation diversity without restoring the capstone's
sixfold jump. Add more independent validation seeds after choosing those
changes; then introduce apparatus as a separate experimental factor. Preserved
crop stalks and remaining leaf health should both stay visible when judging
results. A failed finite formation search is not proof that a field is
impossible.
