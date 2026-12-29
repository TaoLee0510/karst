# N9 | Independent regional normalizers

[Decision](REP_OL1d_N9.md) · [Mathematical definitions](../design/D1d_N9.md) · [Sparse protocol](../log/N9_20261216/protocol.md) · [Exact controls](REP_OL1d_N9_dense.md)

**Use the independent temperature runs for diagnosis only.** All 576 sparse parent estimates were arithmetically valid. None passed the split-Rhat criterion at every temperature in both batches. Even adjacent distributions with high observed overlap may have samples from the same restricted part of the target. A small conditional error estimate cannot exclude bias from incomplete mixing.

## C1 and C3. Separate histories and evidence ratios

For each sparse parent region, temperature, dose and outer stream, start two independent batches from its reference. Each batch has four Markov chains. Run the original corrected transitions and an additional residual update at the node's temperature. Retain 8, 16 or 32 steps per chain after 20, 32 or 64 burn-in steps at the three doses. Short chains at high powers may still reflect their initial conditions, especially with several local peaks. These steps are distinct from the terminal SMC particle count.

For adjacent powers separated by d, form a forward log ratio by taking the logarithm of the lower batch A sample average of exp(d log L). The reverse ratio uses the negative log average of exp(−d log L) under upper batch B. The bidirectional bridge uses these two batches together. The trapezoidal integration (TI) uses batch A. Forward and bridge estimates share the lower samples. TI and forward estimates also share samples. No SMC terminal sample or trajectory enters these products. Add the original log prior mass once per parent. The sparse C arms replace the parent normalizers at the eight checkpoints, retaining the matched SMC conditional draws. Within a case each C arm shares the same evidence run at a given dose and stream.

- [Implementation](../R/kn_n9_evidence.R) and [chain evolution](../R/kn_n9_thermal.R)
- [Independent checks](../log/N9_20261216/num_review.md) including a discrete law, Gaussian tilt, shared-grid variance and separated chains
- [Raw energy samples](../log/N9_20261216/power9/) and [node-level audit](../log/N9_20261216/nodes9/nodes.tsv.gz)
- [Reconstruction](../R/tests/kn_n9_nodes9.R) of the forward, reverse, TI, bridge equation and node summaries from raw draws gave a largest residual of 1.252 × 10⁻¹³ or less. Across 10,080 nodes, 8,953 failed the two-batch mixing screen. A node fails when either batch has nonfinite split Rhat or split Rhat above 1.01.

## C2. Grid sensitivity on separate pilot streams

The pilot compared each original schedule, a fourth-power schedule retaining all checkpoints, and an augmented original schedule allocating intervals by estimated thermodynamic length. Two streams per grid and case, 16 regions and eight kept steps per chain gave 192 parent estimates. Each of the 192 failed at least one mixing check.

| States | Schedule | Largest absolute fine minus coarse TI | Largest absolute forward minus bridge |
|---|---|---:|---:|
| 12 | Original | .97927 | .42457 |
| 12 | Fourth power | .98369 | .26143 |
| 12 | Refined | .46100 | .24326 |
| 32 | Original | 1.04153 | .19239 |
| 32 | Fourth power | .80695 | .23440 |
| 32 | Refined | .38158 | .25389 |

The refined schedule reduced the largest observed TI difference in both pilot cases. Between-grid pilot streams used different random histories. The coarse estimate within each run used alternate nodes from the fine grid, sharing samples. These comparisons combine Monte Carlo and discretization error. The 32-state bridge discrepancy grew on the refined grid. [Pilot records](../log/N9_20261216/final/pilot_thermal.tsv)

## C4. Effect of remaining uncertainty

The following diagnostics include every region at the 4,096 dose. Ranges compare four independently initialized estimates at fixed settings. Parent ranges take the maximum across regions. Agreement columns take the maximum absolute log difference across all region–stream pairs, including small regions. The stricter material-region comparisons and the changes in per-day fitness appear in the [sparse report](REP_OL1d_N9_sparse.md).

| Case | Total range | Parent range | Forward vs bridge | Forward vs TI | Forward vs reverse | Minimum local ESS | Maximum split Rhat |
|---|---:|---:|---:|---:|---:|---:|---:|
| Joint 12 | .07962 | .36149 | .22312 | .24526 | .42023 | 3.28 | 3.82 |
| Joint 32 | .05364 | .28753 | .15747 | .12029 | .42496 | 3.17 | 4.87 |
| Fixed 2, 12 | .04066 | .28273 | .16083 | .05762 | .30930 | 3.48 | 2.95 |
| Fixed 2, 32 | .10908 | .31823 | .16797 | .08251 | .26939 | 3.17 | 4.87 |
| Fixed 3, 12 | .15973 | .41844 | .14302 | .09301 | .21538 | 3.13 | 5.63 |
| Fixed 3, 32 | .06158 | .09278 | .12414 | .03644 | .20716 | 3.15 | 5.24 |

For joint 12 and 32 the relative standard errors of the total integral were .01790 and .01202 from the four linear-scale replicates. The highest parent values were .08196 and .06480. The minimum observed edge overlaps were .906 and .933. The worst forward–TI gaps by power .10 were .11969 and .07403. The remaining path alone contributed discrepancies up to .21450 and .09396. The maxima need not occur in the same region. Refining the earliest intervals alone would leave substantial later disagreement.

[Per-region diagnostics](../log/N9_20261216/final/temperatures.tsv) · [Summary for all doses](../log/N9_20261216/final/temperature_summary.tsv) · [Paired C substitutions](../log/N9_20261216/final/replacement.tsv)

The analytical controls use independent draws from the exact powered conditional law and a different cost model. The sparse temperature sampler must instead reach its target from the reference. The discrepancy between these regimes keeps the sparse C comparison exploratory. None of the four-stream precision summaries corrects for a shared missing mode.
