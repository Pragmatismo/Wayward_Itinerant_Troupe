# A system for ending Chicken lock-in

Historical report: its measurements and source hashes are retained unchanged.
The user subsequently approved the shared-training system for the live game.
See the [live verification](../live_system/README.md) for rechecks through the
current engine and real save/purchase flow. Statements below about unchanged
live rules describe the original research stage.

**Recommendation: make core training flock-wide, keep species mastery focused
on roles, and validate composition diversity before changing the live game.**
The main problem is the return on buying more copies of the trained species.
The fix should make switching animals useful, rather than make Chickens bad.

The complete system and proposed save migration are in
[BALANCING_SYSTEM.md](../../BALANCING_SYSTEM.md). This package is an isolated
research prototype. **No live game rule, preset, profile or campaign curve has
been changed.**

## What was actually tested

The completed benchmark contains **1,006 formation trials and 18 campaign
traces**, covering two matched purchase priorities, training seed 31 and
validation seeds 701/709, through field 8. All variants use the prior cone
study's numerical candidate and pressure table; they are not comparisons
against unmodified shipped stats. No special abilities are purchased. There
are no placed apparatus, and the two natural water sources remain.

Three rulesets use identical training priorities and prices:

1. **Species-training control:** the revised core purchases train Chicken;
   newly unlocked species need their own investment, as in the current model.
2. **Shared training:** the same purchases train all species and future
   unlocks. Unlock and deployment prices are still paid.
3. **Shared training + role caps:** additionally, Chicken and Starling eat at
   most one bug per ordinary attack. Their explicitly defined chain and area
   specials retain their rules.

The benchmark searches the same eleven possible monocultures and mixed plans
where unlocked and affordable. It uses actual first-clear income from an
initial 100 manure. Failed paths stop; no farming or future income is assumed.

## Results

| Rules | Held-out mean fields passed / 8 | Chicken-only best | Mixed best | Competitive species sets |
| --- | ---: | ---: | ---: | ---: |
| Species-training control | 7.25 | 100% | 0% | 1.18 |
| Shared training | 8 | 16.7% | 45.8% | 3.25 |
| Shared training + role caps | 8 | 4.2% | 41.7% | 3.08 |

Best-result shares use reached, solved validation field/profile cases with at
least three species unlocked. Ties split credit. Competitive compositions
pass within ten crop-preservation percentage points of the best tested plan;
different species sets count, rather than different arrangements of one flock.
The control has 21 solved eligible cases; shared variants have 24. Campaign
reach is reported separately so early failures cannot disappear from view.

Both shared variants complete all eight fields on both purchase priorities
and both validation seeds. No replacement monoculture takes more than 40% of
best-result credit: the leading pure species is Starling at 20.8% with shared
training, or Guinea Fowl at 33.3% with role caps. Mean crop saved across the
last three fields is 78.7% and 74.3%, respectively.

### Hold the comparison cases constant as well

On the **21 common solved cases** across all variants:

| Rules | Chicken-only best | Mixed best | Competitive species sets |
| --- | ---: | ---: | ---: |
| Species-training control | 100% | 0% | 1.24 |
| Shared training | 19.0% | 42.9% | 3.38 |
| Shared training + role caps | 4.8% | 38.1% | 3.05 |

This cross-check matters. Shared training alone passes the provisional pilot
gates in both analyses. The role-cap variant reduces Chicken frequency
further, but narrowly misses the provisional 40% mixed-best target on common
cases. That difference is small and based on two validation master seeds;
it is a reason to test and tune further, not evidence of statistical
superiority. Do not chase the lowest Chicken percentage as the objective.

## Recommended rollout order

1. Move the three core branches into a shared flock-training tree. New
   species inherit its tiers immediately. This is the strongest measured fix.
2. Keep breed-specific trees for distinctive abilities and limited utility
   mastery, with no second large universal multiplier. Test special-heavy
   spending separately before choosing prices or capstones.
3. Keep the ordinary-target cap as an explicit role-preserving candidate.
   Evaluate it with specials and later fields before enabling it; Chicken
   should remain a useful cheap starter and Starling a useful interceptor.
4. Calibrate field pressure against several competitive mixed flocks, not the
   maximum power of one Chicken investment path. Avoid arbitrary duplicate
   taxes and forced species quotas as the first response.
5. Increase independent validation seeds and extend through the full chapter.
   Then add apparatus as a separate factor. Back up and migrate existing
   profiles with refunds for duplicated core investment only when approved.

## Audit and reproduction

[results.md](results.md) contains the full gate and campaign tables;
[comparison.csv](comparison.csv) and [campaigns.csv](campaigns.csv) contain
compact data. [report.json.gz](report.json.gz) retains every trial and selected
campaign trace, including training, unlocks, actual compositions, costs,
spending and clear receipts. [rules.json](rules.json) describes the proposed
mechanics. A numerical preset alone cannot reproduce these rule changes.

All **18 traces / 140 field steps** were replayed against the recorded rules,
with their spending reconstructed from the initial 100 manure. Failed trials
stop at irreversible crop loss or 600 turns; their metrics are marked as
truncated. Winning traces are full clears. See [verification.json](verification.json)
for the checks and [manifest.json](manifest.json) for source/artifact hashes.

From the repository root:

```sh
python -m minigames.LocustWar.balance_system --output work/new-role-system-study
python -m minigames.LocustWar.balance_system --verify minigames/LocustWar/balance_reports/role_system/report.json.gz
```

The code refuses to overwrite a study directory and checks the recorded
source version when verifying. Pilot gates are design targets, not confidence
intervals. Fields and purchase priorities sharing a seed are correlated.
Best-of-pool formation search is not player win probability or proof of global
optimality. The pilot does not yet establish balance for all twelve fields,
special-heavy builds, all species specializations, apparatus or real players.
