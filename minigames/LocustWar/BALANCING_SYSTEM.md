# Balancing system: roles, shared training and competitive choices

Status: **approved system implemented for playtesting**. Shared flock training,
personal species mastery, ordinary single-target limits, bounded multipliers,
the reviewed role preset and pressure curve now run in the live game. Each ally
can receive one extra coordinated group activation per turn. The research
controls remain in `balance_system.py`, separate from the desktop game.

See [live verification](balance_reports/live_system/README.md) for 48 retained
field checks through the live engine and actual profile purchases/reloads.
Old saves migrate with a backup and duplicate-training refund. Existing custom
balance presets are preserved. Field settings now includes **Start new game**
to reset progress, presets and field state after confirmation.

## What the earlier study did and did not establish

The cone study found a viable Chicken-specialist route, not a balanced roster.
It also tested a dedicated Chicken purchase queue without matching specialist
queues for every other species. Its 91.9% Chicken best-formation share is a
warning about the tested campaign/economy, not proof that Chicken has the
strongest base stats. In the controlled base-unit test, Starling performed
better than Chicken. Replacing Chicken dominance with Starling dominance
would not solve the problem.

Three mechanisms deserve separate treatment:

1. A species upgrade improves every deployed copy. Buying more copies of the
   trained species is immediately efficient; unlocking a different species
   creates a second training bill.
2. Attack count and attack area compound with movement, capacity and reach.
   Multiplying all stats can turn a cheap single-target hunter into a fast
   area attacker. Cone area grows with **radius squared**; doubling reach
   quadruples its geometric area before considering consumption or speed.
3. Integer rounding creates breakpoints. A small consumption increase can
   suddenly double the number eaten. Raw modifier percentages do not measure
   the resulting battlefield power accurately.

## Progression architecture

**Flock training is shared.** Buy Speed, Appetite and Awareness once for the
flock. Every eligible animal uses those tiers; newly unlocked animals inherit
them. Unlock prices and deployment prices still matter, but switching roles
does not require rebuilding the core upgrade tree.

The live defaults use the earlier review candidate's 1.2 / 1.45 / 1.75
branch multipliers, a 1.25 capstone ceiling, and the existing 35 / 75 / 150
training prices. These remain playtest starting values. The retained solutions
use actual first-clear income; broader mastery-heavy paths still need testing.

**Species mastery stays small and specialized.** Retain separate species
trees for abilities and modest utility improvements. They should improve a
role rather than erase its weaknesses. Avoid another universal all-stat
multiplier. A late capstone should preferably improve a species ability.
The prototype purchases no specials, to isolate core training and basic
attack roles; special-heavy builds need their own subsequent test pass.

**Allow experimentation without grinding.** Before a field, deployment is
fully reversible. A proposed mastery respec should refund or transfer the
species-specific investment. Shared training needs no respec when the roster
changes. The benchmark assumes no farming, defeat income or sandbox income;
passing must not depend on grinding out a mistaken purchase path.

### Existing saves

Keep a backup and migrate transactionally. For each core branch, take the
highest tier already bought across species as the shared tier. Preserve an
already purchased capstone. Reconstruct the old core/capstone expenditure
from the existing price schedule, subtract the cost of the shared tiers once,
and refund the duplicate expenditure as manure. Keep unlocks, specials and
personal drink/poop upgrades. For example, Chicken Speed II plus Duck Speed I
becomes shared Speed II, with the duplicate 35 manure refunded. This is a
migration implemented in profile schema 2; research tools never read or rewrite
a player's save. Failed migration writes preserve the original file and report
an error rather than losing the old progress.

## Preserve attack roles

| Predator | Job | Structural boundary |
| --- | --- | --- |
| Chicken | Cheap, mobile early defender | One target per ordinary peck; charged specials supply bursts |
| Guinea Fowl | Durable, sustained frontline defense | More capacity and fewer interruptions; slower pursuit |
| Duck | Clearing nearby groups | Broad forward sweep and several targets; pays for area coverage |
| Starling | Intercepting distant stragglers | One ordinary target; flight and vision do not also grant mass feeding |
| Meerkat | Coordinated group hunting | Shared scouting and useful group attacks; lower independent mobility |
| Bearded Dragon | Holding a dense feeding front | Largest local attacks; slow travel and limited chasing |

Single-target identity is an **attack-rule constraint**, not a multiplier
tuned to sit just below a rounding threshold. Appetite can improve the
capacity of single-target animals; it must not grant extra ordinary targets.
Chicken/Starling chain attacks and named area specials retain their explicit
rules. The live simulator now enforces this boundary; the historical prototype
retains an explicit uncapped control for comparisons.

Keep the already implemented forward cones. Tune radius, angle, quantity and
special recharge separately. Avoid increasing all four to compensate for one
weakness. Live group skills allow each ally to receive at most one extra group
activation per turn, preventing quadratic flock effects. The original prototype
did not buy special abilities; the new safeguard has separate combat tests.

## Field design should create demand for roles

Use a portfolio of sustained pressure, dense arrivals, sparse stragglers and
longer endurance fields, rather than scaling locust count alone. Mixed flocks
should cover each other's weaknesses. Show the player enough information
about incoming pressure to plan a roster. Scheduled wave types can be added
after the basic system works; the current prototype reuses the measured
12-field pressure table, so wave authoring is not another changing variable.

Do not add an arbitrary Chicken tax, same-species damage penalty or forced
species quota as the first fix. Competition for the same prey already creates
some redundancy. Distinct jobs and shared training should make another
predator worth buying on its own merits.

## Repeatable acceptance gates

Use equal deployment budgets and matched training for combat comparisons.
Separately test complete first-clear-funded campaigns with multiple purchase
priorities. Keep settings fixed before independent validation seeds are run.

Initial design targets for fields with at least three species available:

- No pure Chicken formation takes more than 40% of best-formation credit.
- No other pure-species formation replaces it above that same threshold.
- Mixed species take at least 40% of best-formation credit.
- On average, at least three different species sets both pass and finish
  within ten crop-preservation percentage points of the best tested result.
- Every tested normal purchase path can finish the tested chapter without
  invented income, future upgrades or farming.
- The final three fields should average roughly 55–85% crop preservation for
  the best tested affordable plans, rather than becoming automatic gold.
- Each predator has at least one workload where it justifies its cost; inspect
  kills/point, leaf damage and downtime, not just the surviving-stalk score.

These are provisional design gates, not statistical confidence thresholds.
Passing a small pilot is not a shipping decision. Increase the independent
validation sample, test every species specialization and charged-special
investment, then include apparatus as a separate experimental factor.

Retain precise winning deployments and their purchase histories. Count
different species sets, not merely different arrangements of the same flock.
Report unreached fields and blocked paths explicitly. An oracle that searches
eleven formations measures discoverable solutions, not player win probability.

## Historical prototype experiment

`python -m minigames.LocustWar.balance_system --output work/new-system-study`
compares three explicit rulesets on the same pressure table and stat preset:

1. Revised purchase priorities, but training benefits Chicken only (control).
2. Identical priorities and prices, with shared flock training.
3. Shared training plus the Chicken/Starling ordinary-target rule.

Two matched purchase priorities are used: training-first and exploration.
All variants try the same legal monocultures and mixed formations. Training
seed 31 is separate from validation seeds 701 and 709. No apparatus is placed;
the two natural water sources remain. A 600-turn cutoff bounds the research
run. Failure at this cutoff does not prove the normal 1,800-turn field is
impossible; a recorded passing deployment is a real clear within both limits.
Research trials also stop when fewer than 40% of stalks remain: stalks cannot
regrow, so the field is already irreversibly lost. Failed-trial activity and
damage metrics are explicitly marked as truncated at that point. Winning
battles use the full normal simulation. This keeps the first-clear economy
and passability results intact while avoiding a lengthy cleanup after defeat.

The report stores the ruleset, seeds, actual compositions, budgets, core
training, unlocks, spending ledger, downtime and exact selected campaign
traces. `--verify report.json` replays those selected traces and reconstructs
their economy. A numeric preset alone cannot reproduce the experimental
role-capping rule, so the prototype's rule version is recorded separately.

The user approved promoting this system after reviewing the study. The pilot
does not establish that every roster or later field is balanced: retain these
acceptance gates for the next playtest, especially mastery-heavy builds. Do not
tune the campaign to a Chicken-only power curve and then call the other species
balanced.
