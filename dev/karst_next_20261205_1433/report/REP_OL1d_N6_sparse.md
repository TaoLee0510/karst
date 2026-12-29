# N6 | Sparse artificial transfer

**N6 changes residual patterns earlier, in both directions. Neither size meets the accuracy and reproducibility requirements.** At 4,096 particles per stream the best new log evidence ranges are .02310 for 12 states and .05190 for 32. The required range is .005. The best new 95% interval endpoint ranges are .02134/day and .01568/day against .01/day.

[Milestone figure](REP_OL1d_N6_milestones.svg) · [Protocol](../log/N6_20261216/sparse_protocol.md) · [Implementation notes](../log/N6_20261216/development.md) · [New results](../log/N6_20261216/final/sparse.tsv) · [N5-4 baseline](../log/N6_20261216/final/baseline.tsv)

## Earlier physical movement

The matched subset comprises single-site, related-pair and bank moves. We count a change in the pattern of physical residuals whose broad responsibility exceeds .5. A flipped random label alone cannot qualify. Scale moves, count-preserving swaps, D transport and prior refresh have separate counters. The N5 comparator has two single moves per checkpoint. N6 changes the reference, temperature schedule and number of proposals. Comparisons are descriptive. The new designs cannot isolate one cause of improvement. A preterminal move is applied at t<1 and can influence the next weight.

| States | Method | Changes before t=1 / total changes | Before t=1 | Changes per preterminal proposal | Up / down bits before t=1 |
|---|---|---:|---:|---:|---:|
| 12 | N5-4 | 726 / 2,709 | 26.80% | 0.277% | 494 / 246 |
| 12 | N6-2 | 21,320 / 23,750 | 89.77% | 5.537% | 10,116 / 11,485 |
| 12 | N6-4 | 5,683 / 6,198 | 91.69% | 1.360% | 3,163 / 3,206 |
| 12 | N6-5 | 37,735 / 40,250 | 93.75% | 6.979% | 18,250 / 20,165 |
| 32 | N5-4 | 811 / 3,068 | 26.43% | 0.309% | 546 / 268 |
| 32 | N6-2 | 23,486 / 26,255 | 89.45% | 6.232% | 11,351 / 12,442 |
| 32 | N6-4 | 6,560 / 7,248 | 90.51% | 1.668% | 3,402 / 3,497 |
| 32 | N6-5 | 41,598 / 44,420 | 93.65% | 7.694% | 20,323 / 22,043 |

The N6-2 per-attempt rate is about 20 times the N5-4 rate at either size. In a separate all-ordinary-moves diagnostic, the fraction of changed particle slots retaining at least one descendant immediately after the next weighting and possible resampling was 95.28% and 95.46% for N6-2. Summed next-weight mass divided by summed source mass was 5.698/5.696 and 7.804/7.883. These sums span multiple checkpoints and streams. A particle can contribute repeatedly. Survival tracks descendants even when the pattern changes again. This establishes movement with short-term retention. Neither a stationary mixing time nor completeness of the posterior follows.

See [N5 moves](../log/N6_20261216/final/baseline_moves.tsv), [N6 moves](../log/N6_20261216/final/transitions.tsv) and [subsequent weights](../log/N6_20261216/final/weights.tsv). The N6-5 single-coordinate transports made 17,513 and 20,748 additional changes before resampling across all increments. Their forward and reverse corrections are separate from the ordinary transitions.

## Joint precision

The four streams use independent seeds and a common dose per arm. Each figure below is the maximum minus minimum across those streams at N = 4,096. Fitness endpoints are 2.5% and 97.5% quantiles for the three observed states after recombination and conditional CDF inversion. K is the number of broad residuals in four groups. Component ESS is the minimum for monitored cells, including K-by-scale, and both label states with estimated mass ≥1%. Here the labels are sampled, whereas the N5 component screen used marginal responsibilities and scale bands. The two ESS definitions should not be equated. A terminal weight pass requires ESS ≥204.8 and top normalized weight ≤.01.

| States | N6 arm | Weight passes /4 | Min component ESS | Log evidence | K probability | Scale probability | Fitness endpoint /day |
|---|---|---:|---:|---:|---:|---:|---:|
| 12 | 1 shared reference | 4 | 33.60 | .08039 | .03463 | .02216 | .03473 |
| 12 | 2 early moves | 4 | 27.35 | .16597 | .06368 | .07112 | .09380 |
| 12 | 3 count strata | 4 | 39.61 | .04285 | .01775 | .02965 | .04934 |
| 12 | 4 count × scale | 4 | 9.49 | .06442 | .04055 | .02701 | .02134 |
| 12 | 5 corrected transport | 4 | 36.64 | .02310 | .01293 | .03000 | .03022 |
| 12 | 6 independent AIS | 1 | 1.86 | .16257 | .09019 | .08597 | .07801 |
| 32 | 1 shared reference | 4 | 29.96 | .06800 | .04699 | .02082 | .03916 |
| 32 | 2 early moves | 4 | 38.88 | .07073 | .01917 | .01920 | .08064 |
| 32 | 3 count strata | 4 | 36.96 | .06007 | .02781 | .03165 | .01568 |
| 32 | 4 count × scale | 4 | 16.66 | .23002 | .14816 | .12607 | .04723 |
| 32 | 5 corrected transport | 4 | 43.45 | .05190 | .04205 | .01906 | .02357 |
| 32 | 6 independent AIS | 2 | 1.48 | .05964 | .07044 | .05939 | .14449 |

For the actual N5-4 baseline, log and endpoint spreads were .05641 and .03172 at 12 states and .20355 and .09563 at 32 states. Arm 5 improved both pairs, but its cross-sampler endpoint gaps were .04161 and .02443/day. No new arm met the minimum component ESS of 50 in all four streams. All defined within-arm mean rankings at this dose were identical. Agreement in ordering did not imply precise fitness estimates.

In N6-2, log evidence spread at t=.75 was .0195 and .0168, rising to .1660 and .0707 at t=1. Earlier transitions are occurring yet the last quarter of the bridge remains unstable. The [eight checkpoints](../log/N6_20261216/final/milestones.tsv) include incremental and cumulative discrepancies, both before and after endpoint moves. Only arms sharing the intermediate target are compared along this path.

## A concrete ancestry failure

In [the original 12-state log](../log/N6_20261216/small/run.log), follow key `main:12_B1:3:1024:1:2:3:3`. Its terminal ESS was 267.21 with top weight .00387. The full founder ESS was only 1.115. In K=0 the founder ESS fell from 41.17 at t=.394 to 3.90 at .613, then 1.067 at the endpoint. The stream estimated K=0 mass .9785. The other streams estimated .5849–.6331. Its K=0 log evidence was −27.819 versus −31.249 to −31.096 for the others. The resulting pooled evidence changed by 1.629 log units on increasing N to 4,096. The outlier is retained. These synthetic data lack independently known joint truth, so the evidence does not determine which stream supplied the correct mass.

## Interpretation of stratification

C1 and C2 reserve particles across all strata using the same total N. At N=4,096, C1 uses 1,024 particles per count class and C2 uses 256 per count-by-scale cell. The cell normalizers include prior mass exactly once. The [cell ledger](../log/N6_20261216/final/cells.tsv) records the actual contribution and ancestry. Guaranteed initial presence cannot restore independent ancestry or determine relative weights when one cell's normalizer is poorly estimated.

All 12 new joint arm-by-size cases and the two archived N5-4 comparisons failed at 4,096. The unchanged higher doses were withheld. The 12 and 32 labels indicate domain sizes. The performance of L1 on observations, prior rankings and forecast performance remain undecided.
