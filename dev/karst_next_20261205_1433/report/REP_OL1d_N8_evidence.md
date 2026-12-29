# N8 | What limits regional evidence precision?

[Derivations](../design/D1d_N8.md) · [Sampling protocol](../log/N8_20261216/sparse_protocol.md) · [Dense controls](REP_OL1d_N8_dense.md) · [Mathematical audit](../log/N8_20261216/math_review.md) · [Independent arithmetic](../log/N8_20261216/num_review.md)

## Why the cells matter

A cell is one count class for the number of broad labels (0, 1, 2, 3+) within one residual-scale interval. In each scale interval the four classes occupy consecutive rows. For instance, cell 9 means zero broad labels and .001 ≤ σ4 < .01. A geometric peak can contain several label assignments. Peak weights, assignment weights and regional probabilities answer different questions.

Restore the initial reference probability once per cell. Average independent estimates of the cell integral on the linear scale, sum the integrals, then normalize. A small error in the total can hide opposing errors in two components. A component contributing less than 1% of the total can supply much more than 1% of a tail. Check the individual contributions before accepting an interval.

## Schedule screen

[All 12 settings](../log/N8_20261216/final/schedules.tsv) · [Driver](../R/tests/kn_n8_schedule.R)

For each of four conditional ESS targets and three sweep counts, a separate pilot set the temperature grid. Four fresh 12-state paths used 16 particles in each of 16 cells. The narrowest observed ranges were .05487 in total log evidence and .68179 for the worst cell, both at .995 and five sweeps. This is a small screening experiment. The [frozen rule](../R/kn_n8_pilot.R) instead used local initial ancestry to choose .90 and one sweep or .95 and three, then kept the temperature grid fixed. The common-grid control used the longest pilot grid.

## What grid refinement did

[Cell records](../log/N8_20261216/final/grid_cells.tsv) · [Individual streams](../log/N8_20261216/final/grid_trajectory.tsv) · [Aggregates](../log/N8_20261216/final/grids.tsv) · [Implementation](../R/kn_n8_draw.R)

Each grid used four new repetitions. Each repetition had two independent 512-particle regional paths (A and B) and a separate 1,024-particle regional AIS path. There are 384 cell records. The first four numeric columns below are ranges across repetitions of total log evidence. The last two are maximum absolute deviations from the combined forward estimate on cells with at least 1% estimated mass. These pilot summaries use a mass threshold. The primary comparison also considers tail contributions.

| States | Refinement | Forward | Bridge | TI | AIS | Cell bridge gap | Cell TI gap |
|---|---|---|---|---|---|---|---|
| 12 | 0 | .1490 | .2252 | .2691 | .1309 | .1478 | 2.4458 |
| 12 | 1 | .1418 | .1432 | .0903 | .1181 | .1809 | .5012 |
| 12 | 2 | .3864 | .3558 | .1423 | 1.4340 | .1226 | .8531 |
| 32 | 0 | .1556 | .0965 | .2534 | .1314 | .2053 | .7058 |
| 32 | 1 | .4819 | .2730 | .0926 | .1061 | .6727 | 2.1526 |
| 32 | 2 | .0742 | .0591 | .0601 | .0414 | .0629 | .2825 |

Three checks distinguish potential sources of disagreement.

1. On the coarsest 12-state grid, changing only the TI quadrature on the same path changed one material log integral by 3.8503. In the finest 12-state trial the maximum same-path discrepancy was still .4192. The separate [calibration](../log/N8_20261216/math_review.md) shows why the first temperatures require care.
2. On the finest 12-state grid in stream 2, cell 13, path A, TI and AIS gave about −32.030, −32.017 and −32.016. Path B gave −30.707 with a founder ESS near 1.73 of 32. The pooled estimate moved to −31.164. TI shares A, and the bridge uses A and B. Agreement among these checks can reflect shared draws.
3. On the same grid in stream 4, cell 9, independent AIS gave −29.493 with founder ESS 1.20 of 64 and estimated 82.33% of all mass there. The combined forward result was −31.883 (31.22%), with bridge −31.877 and local overlap .982. The independent discrepancy survives a very favorable local overlap score. The entire stream stays in the analysis. There is no exact sparse reference to arbitrate between these estimates.

## Targeting and numerical precision

[Training cells](../log/N8_20261216/final/pilot.tsv) · [Integer allocations](../log/N8_20261216/final/allocation.tsv) · [Screening outcomes](../log/N8_20261216/final/learning.tsv) · [Scoring](../log/N8_20261216/scoring.md)

Each of the six artificial problems has an independent pilot. Four training repeats supply variability estimates. For the tail rule the pilot considers the variability of the product of the regional integral and the deviation of its conditional tail probability from .025. It scales this by a local estimate of the density to account for endpoint sensitivity. All three observed sites and both tails contribute. Cell-specific transition costs enter as a proxy. A noisy pilot may still misallocate effort.

| Policy at N = 4,096 | 12-state min–max | 32-state min–max |
|---|---|---|
| Equal | 256–256 | 256–256 |
| Pilot mass | 64–976 | 66–654 |
| Evidence | 64–952 | 64–928 |
| Tail | 64–1,548 | 66–704 |
| Joint | 66–1,070 | 72–686 |

Mass-only allocation is a pilot comparator. The main comparison uses eight predefined arms. The 16,384 allocation rows describe a possible design only. Two independent populations split each regional allocation. At N = 256 the 12-state screen had a smallest component ESS near 1 in all six tested policies. The separate integration refinement changed the tested summaries by at most 1.28 × 10⁻¹⁰ across the screening checks. This tests numerical integration on those draws. Fluctuation of the fitted probability distribution across runs is a separate source of error.
