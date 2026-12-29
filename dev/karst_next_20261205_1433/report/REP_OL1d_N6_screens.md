# N6 | What changed between the screens and the joint estimates

The 12-state B1 [screens](../log/N6_20261216/final/screens.tsv) used four independently seeded populations of 256 per setting. Every screen missed the .005 log evidence range criterion. The [sparse protocol](../log/N6_20261216/sparse_protocol.md) specified A2, B3 and rotating D3 for the respective comparisons in advance. The smaller screens cannot rank candidates. See also the [dense tests](REP_OL1d_N6_dense.md) with exact intermediate targets.

| Method | Log evidence range | Minimum final ESS | Minimum founder ESS | Changes before the last weight / all changes |
|---|---:|---:|---:|---:|
| A1 prior-based reference | 19.5891 | 131.7 | 1.0 | 1,402 / 1,431 |
| A2 anchor marginal | .1526 | 241.5 | 82.3 | 853 / 944 |
| A3 multicenter marginal | .2045 | 228.6 | 68.9 | 867 / 961 |
| B1 single site | .3125 | 226.7 | 71.4 | 1,003 / 1,102 |
| B2 with related pairs | .1761 | 229.9 | 59.2 | 1,562 / 1,724 |
| B3 with bank switches | .2945 | 131.6 | 92.5 | 1,746 / 1,918 |
| C1 count strata | .2755 | 86.9 | 27.3 | 2,781 / 3,009 |
| C2 count × scale | .3079 | 60.0 | 30.7 | 2,624 / 2,824 |
| D1 corrected single transport | .1718 | 127.0 | 96.6 | 3,257 / 3,425 |
| D2 corrected pair transport | .5790 | 68.7 | 24.7 | 3,251 / 3,456 |
| D3 rotating single transport | .3752 | 129.8 | 41.1 | 3,344 / 3,564 |
| Independent AIS | .2113 | 35.7 | 35.7 | 3,130 / 3,332 |

Counts cover all ordinary physical changes, including possible changes from scale, prior and swap moves. The transport before each incremental weight is a separate event. Schedules and numbers of attempts vary. Use the restricted move families in the [joint comparison](REP_OL1d_N6_sparse.md) for rates per proposal. The same B and D names elsewhere also denote prior families. This table changes sampling only.

## Joint B1 at 4,096

The following estimates are pooled by evidence over four independent streams. K counts the residuals assigned to the broad component. This partition is exhaustive. The observed mass of an entire class does not identify its individual members. [The complete component table](../log/N6_20261216/final/sparse_mass.tsv) includes the corresponding stream minima, maxima and independent comparator.

| States | Method | K = 0 | K = 1 | K = 2 | K ≥ 3 |
|---|---|---:|---:|---:|---:|
| 12 | 2 | .5884 | .3171 | .0814 | .0130 |
| 12 | 3 | .6096 | .3011 | .0782 | .0111 |
| 12 | 4 | .5943 | .3235 | .0707 | .0115 |
| 12 | 5 | .6119 | .3041 | .0726 | .0114 |
| 12 | 6 | .5725 | .3488 | .0690 | .0097 |
| 32 | 2 | .2255 | .3387 | .2573 | .1786 |
| 32 | 3 | .2121 | .3366 | .2595 | .1918 |
| 32 | 4 | .2014 | .3153 | .3057 | .1776 |
| 32 | 5 | .2193 | .3360 | .2596 | .1851 |
| 32 | 6 | .2329 | .3251 | .2637 | .1782 |

In arm 2 the earliest ordinary change occurred at t=.05673 and .06928 for 12 and 32 states. Across streams the two cases registered 5,760 and 5,146 returns to a lineage's original physical pattern. A lineage can return many times. Changing a sampled label alone does not count. The first moves and their short-term survival provide direct evidence for earlier physical mixing. The final K distribution remains sensitive to the sampler. For example the 12-state probability K ≥ 3 falls on opposite sides of the 1% reporting threshold in arms 5 and 6.

## Interpretation of relative fitness

In arm 5, the maximum ranges in means over the three observed states were .00620/day and .00452/day, both inside .01/day. Positive-fitness probabilities varied by .01660 and .01018, both outside .01. The corresponding interval endpoints varied by .03022/day and .02357/day. A stable mean or ordering gives insufficient evidence of well-calibrated uncertainty. In arm 2 the observed mean ranges reached .05373/day and .01617/day. The extra transitions alone therefore do not justify a change to the existing prior or software.
