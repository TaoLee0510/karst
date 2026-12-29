# N11 sparse posterior results

[Decision](REP_OL1d_N11.md) · [Pilot selection](REP_OL1d_N11_evidence.md) · [Precision figure](REP_OL1d_N11_precision.svg) · [Scored estimates](../log/N11_20261216/final/sparse.tsv) · [Diagnostic counts](../log/N11_20261216/final/details.tsv)

## Design and denominators

Two joint B1 cases and four fixed-scale challenges each used the same eight arms, three doses (256, 1,024 and 4,096 particles per outer stream) and four outer streams. N includes all subsidiary populations. There are 144 arm–case–dose records and 576 streams. The following summaries use the largest dose unless specified. There are six settings per arm, giving 24 streams and 144 tails per arm across sites 1, 2 and 5. Sites 5 and 27 in the assignment tables refer to exact single-broad codes. A denotes A2, B denotes B3 at 20%, C denotes C4. Arm 0 replays N8-6. The 18 baseline bank and dose checks matched. The archived independent AIS comparator contributes another 18 records outside the primary arms.

Every primary record at 4,096 failed necessary evidence conditions. The 48 total log evidence ranges were .01053–.25243 against .005. Material regional log evidence ranges were .07579–2.09467 against .01. Material assignment log evidence ranges also failed in all 48. At the first checkpoint (power .10), only two total ranges passed and no regional range passed. At the seven subsequent checkpoints no total or regional range passed. Nine pooled terminal log estimates were within .005 of AIS, seven were within .005 of the preceding dose and none of the six AIS runs met the stream spread requirement. AIS is an independent comparison without known sparse truth. [Checkpoint results](../log/N11_20261216/final/trajectory.tsv) · [AIS](../log/N11_20261216/final/ais.tsv)

Of 192 primary streams, 187 met terminal ESS and maximum weight conditions, 50 met the component ESS requirement and 49 met the particle ESS requirement in every tail. Eight met the joint weight, component, tail and coverage screen. All eight came from the 12-state joint case. The rank order of the three monitored mean fitness values was consistent within every setting and arm, with no material sign reversals. The mean range passed in 26/48 and the sign-probability range in 2/48. Stable ranking is compatible with poor interval accuracy.

## 1. What remains when regional masses are fixed?

For each stream keep the conditional CDF within each count and scale region and use the same evidence-pooled region masses across streams. Invert the resulting mixture for its endpoints. Compare these four endpoints using the maximum minus minimum across streams, taking the worse of the two tails over all three sites. This holds regional probabilities constant while retaining uncertainty in finer assignments within a region. The pooled masses themselves carry Monte Carlo error.

| Setting | N8-6 | A alone | Best arm | Smallest fixed range | Arms passing .01/day |
|---|---:|---:|---|---:|---:|
| Joint 12 | .01762 | .02074 | N8-6 | .01762 | 0/8 |
| Joint 32 | .01011 | .02658 | N8-6 | .01011 | 0/8 |
| Fixed 2, 12 | .02309 | .04100 | A+C | .01743 | 0/8 |
| Fixed 2, 32 | .01581 | .02757 | B | .00812 | 1/8 |
| Fixed 3, 12 | .03159 | .07966 | A+B+C | .01566 | 0/8 |
| Fixed 3, 32 | .05086 | .01739 | A+C | .01244 | 0/8 |

A alone improved this measure in one of six settings. The one passing fixed-mass case also passed the ordinary endpoint limit (.00907/day), but its minimum tail ESS was 13.84, founder ESS 7.68 and log evidence spread .05391. The 32-state joint baseline narrowly missed with an unrounded .01010545/day. In both joint baselines, site 5 determined the largest ordinary endpoint spread. For its lower tail the largest baseline conditional probability ranges at the pilot thresholds were .08411 in region 5 (12 states) and .08970 in region 11 (32 states), among regions with at least 1% mass.

In all 48 comparisons the largest range attributable to conditional shape exceeded the largest range obtained by varying regional masses alone. The attribution calculations vary one ingredient at a time, with a separate interaction term. Extremes can occur at different sites or tails, so the ranges do not add. The maximum numerical CDF refinement discrepancy at 4,096 was 9.84e−11 or less. The remaining differences occur across draws. Two stream records had undefined individual tail CDF entries on zero-weight particles only. Their contributions were zero and every reconstructed tail integrated to .025. [Conditional CDFs](../log/N11_20261216/final/conditional.tsv) · [Reweighting](../log/N11_20261216/final/reweight.tsv) · [Attribution](../log/N11_20261216/final/attribution.tsv)

## 2. Which tail checks failed?

Founder pass requires founder ESS ≥10 and largest founder share ≤.25. Path pass requires the largest contribution by population rank, aggregated across regions and children, to be ≤.75. Both counts are per tail. The final column requires both checks for all six tails of a stream. Particle ESS is checked separately.

| Arm | Founder /144 | Path /144 | Both /144 | Both plus particle ESS ≥50 /144 | Streams /24 |
|---|---:|---:|---:|---:|---:|
| 0 N8-6 | 132 | 141 | 132 | 117 | 16 |
| 1 A | 129 | 138 | 129 | 109 | 14 |
| 2 B | 132 | 20 | 19 | 15 | 0 |
| 3 C | 129 | 133 | 129 | 105 | 13 |
| 4 A+B | 131 | 31 | 28 | 25 | 0 |
| 5 A+C | 124 | 141 | 124 | 98 | 11 |
| 6 B+C | 122 | 41 | 32 | 15 | 0 |
| 7 A+B+C | 132 | 16 | 15 | 7 | 0 |

With B, 517/576 tails passed the two founder checks, against 514/576 without B. This descriptive difference of three checks offers little evidence of a general gain. For B arms 423 tails passed founder checks and failed only the population part of the ancestry rule. The 80/20 allocation makes this likely. Using the largest contribution from one child and rank as a fraction of the whole tail would give 563/576 passes for that diagnostic. The prespecified rule pools children by rank before measuring that share. Keeping the original rule gives zero of 96 complete ancestry passes for B streams. Across all arms, 38 tails met particle ESS 50 while failing a founder check. The result therefore also includes genuine concentration beyond the allocation issue.

For B alone, 12-state joint stream 2, site 5 lower tail, founder 986 in region 9 had 43 descendants carrying 2.944% of stream weight and 98.627% of the tail. Particle ESS 36.080 fell to 1.028 by founder. Ordinary endpoint range was .12612/day and fixed-mass range .12819/day. In the 32-state joint case A+B+C increased minimum founder ESS from 22.46 to 24.77, but the largest path share was .8633. [Particle reconstruction](../log/N11_20261216/final/anatomy.tsv) · [Resampling proxies](../log/N11_20261216/final/resets.tsv) · [Population accounting](../log/N11_20261216/final/origins.tsv)

## 3. Local budgets and global assignment precision

The four C arms cover 768 parent-region and stream combinations across all problems. C4 split 128, used a targeted whole path in 352 and left 288 whole. Within the 128 splits, all 288 selected children and 128 complements met their assigned slot floors and realized particle ESS ≥50. The lowest values were 54.72 and 66.43. After combining descendants, 227/288 and 114/128 respectively still reached 50. In 70/128 splits all children did so at once. This last comparison is a diagnostic at the design target of 50. The separate tail founder threshold remains 10. Local ESS measures normalized weights inside a child. A specific assignment's effective size also depends on the other regions and its conditional probabilities across particles.

[Child weights](../log/N11_20261216/local11/child_ess.tsv) · [Allocation and realized ESS](../log/N11_20261216/final/realized.tsv) · [Allocation check](../log/N11_20261216/realized.log)

Across arms in a given setting and dose use the same protected assignments. The material subset includes any code with estimated probability ≥.01 in a stream or pooled estimate of any arm. For each arm compare the minimum conditional ESS over four streams against the corresponding baseline minimum. A loss falls from ≥50 to <50, a weak loss drops by >20% from a baseline <50, and a gain rises from <50 to ≥50. The rows aggregate repeated arm–setting–code comparisons across the four C arms. Each can appear more than once across arms. The categories are disjoint.

| Coverage of a material code | Comparisons | Baseline ≥50 | Lost | Baseline <50 | Weak losses | Gains |
|---|---:|---:|---:|---:|---:|---:|
| Explicit in all applicable bands | 44 | 16 | 0 | 28 | 0 | 28 |
| Explicit in some bands | 16 | 12 | 3 | 4 | 0 | 4 |
| Targeted only | 8 | 0 | 0 | 8 | 3 | 0 |
| Neither selected nor targeted | 448 | 92 | 60 | 356 | 287 | 0 |
| Structural singleton | 24 | 24 | 0 | 0 | 0 | 0 |

The favorable conclusion for fully split assignments holds for all 44 material comparisons, with a minimum ESS of 71.10. Partial splits and untargeted codes account for the 63 previously adequate material losses. In the broader protected set, each arm had 5,243 setting–code entries. The C arms together had 63 losses and 6,290 weak losses, with no entirely missing monitored assignment. The broader set contains weak and pilot-only codes, so its denominator differs substantially from the material subset. Codes are selected based on observed risk. The categories have different baseline precision and cannot be treated as randomized comparisons.

| Joint assignment | N8-6 | A | B | C | A+B | A+C | B+C | A+B+C |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 12 states, only 5 broad | 98.90 | 91.06 | 79.85 | 213.27 | 96.21 | 215.35 | 185.73 | 221.33 |
| 32 states, only 5 broad | 17.79 | 34.52 | 36.41 | 20.50 | 40.34 | 19.07 | 20.91 | 13.72 |
| 32 states, only 27 broad | 35.44 | 32.33 | 39.99 | 31.81 | 37.48 | 25.61 | 28.33 | 27.76 |

In the 12-state joint C-only arm, the code for site 5 was explicitly split in some bands. In the same arm, the untargeted single-broad site 11 code (1024) went from ESS 100.86 to 36.25 while estimated mass went from .02846 to .02874. A stable point estimate can mask a large reduction in precision. In 32 states the C arms tilted site 5 without explicitly splitting it, and left site 27 untargeted. Neither passed anywhere. [Site comparisons](../log/N11_20261216/final/probes.tsv) · [Allocation groups](../log/N11_20261216/final/by_assignment.tsv) · [Individual results](../log/N11_20261216/final/codes.tsv)

All 4,096 12-state assignments enter the underlying calculation. For 32 states the monitored list, count dynamic program, sampled discoveries, tail flags and residual totals allow checks only on represented assignments and grouped complements. Sampled assignment tail shares are discovery proxies. They cannot certify discovery of every important code. Protected entries are compared using conditional probabilities. Stream-index comparisons in the files are a sensitivity analysis because the active arms use independent draws.

## Tiny-scale geometry

The original R3-D proposal bank uses searches A and B. Independent search C remains diagnostic. All 128 stream records exceeded the 1% diagnostic C-only share under both weighting conventions, and 31/128 changed a monitored mean, sign probability or endpoint by more than .01. Soft center membership is conditional on the sampled support and the frozen geometry. It cannot locate exact posterior basin boundaries or measure undiscovered probability. The maximum depth reconstruction error was below 4.5e−15.

| States and location | Log residual scale | Initial → union | C-only share | Largest endpoint change /day | Affected streams |
|---|---:|---:|---:|---:|---:|
| 12, 2 | −9.19616 | 19 → 26 | 12.93–18.34% | .02463 | 4/32 |
| 12, 3 | −8.64479 | 32 → 38 | 10.32–15.02% | .01902 | 8/32 |
| 32, 2 | −9.20824 | 29 → 43 | 19.28–23.86% | .01786 | 8/32 |
| 32, 3 | −9.08963 | 37 → 52 | 17.98–22.75% | .04345 | 11/32 |

[Recomputed geometry](../log/N11_20261216/final/geometry.tsv) · [Changes](../log/N11_20261216/final/challenges.tsv) · [Original comparison](REP_OL1d_N10_modes.md)

Every active arm showed movement in both index directions and returns to the initial nearest center. The total return counts per arm ranged from 43,505 to 45,303 across checkpoints, problems and streams. These observations include dependent descendants and have no effective sample interpretation. The [center records](../log/N11_20261216/final/centers.tsv) describe movement under the full kernels. The zero fields for the optional N10 additional move counters in paths.tsv are placeholders. The original transitions and the N11 block updates have separate diagnostics.

## Equal-cost comparison

On the measured standalone cumulative price through 4,096 including setup and training, the 42 active comparisons cost 1.127–1.403 times the corresponding baseline. At the baseline cap all 42 could complete 1,024, with no eligible streams and no passing arm. This comparison uses completed doses, without interpolation. N8-6 delivered the highest median minimum tail ESS per cumulative CPU second across the six settings (.2061). The corresponding A, B, C, A+B, A+C, B+C and A+B+C values were .1942, .1007, .1288, .1248, .1625, .0944 and .1629. The cumulative price includes smaller doses and is distinct from the charged CPU ledger for the entire experiment. [Matched doses](../log/N11_20261216/final/matched.tsv) · [CPU report](REP_OL1d_N11_budget.md)
