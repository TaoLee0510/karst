# N7 | Fixed-scale challenge and geometric coverage

[Search protocol](../log/N7_20261216/sparse_protocol.md) · [Summary](../log/N7_20261216/final/challenges.tsv) · [All streams](../log/N7_20261216/final/fixed.tsv) · [Scores and prices](../log/N7_20261216/final/sparse.tsv) · [Independent parsing checks](../log/N7_20261216/challenges_check.py)

**All 112 distinct 4,096-particle runs exceeded the 1% C-only threshold.** The challenge conditions on four complete scale triplets. This diagnoses sensitivity to the geometry of the fixed-scale approximation. The four locations do not form a quadrature over the joint posterior.

The original A/B searches and separate R3-D challenger C reproduced the [N6 bank identities](REP_OL1d_N6_modes.md). Only A/B centers were available during construction. At each location seven independently sampled arms ran four streams. Arm 4 reuses arm 3 draws, so each location supplies 28 distinct streams. C-only is the estimated weight assigned to new centers when the union of A/B and C is used for soft local Gaussian assignment. It uses the same particles and the original local evidence weights. Equal-center assigns the centers equal prior weights. Both measures depend on the partition and the sampled support. Neither measures the exact amount of posterior mass missing from A/B.

| States, location | log σ₄ | A/B → union | C-only | Equal-center | Centers ≥1% | Streams passing weights and component ESS |
|---|---:|---:|---:|---:|---:|---:|
| 12, 2 | −9.19616 | 19 → 26 | 13.08–15.57% | 13.21–15.73% | 13–15 | 8/28 |
| 12, 3 | −8.64479 | 32 → 38 | 5.13–13.28% | 5.34–13.52% | 6–13 | 13/28 |
| 32, 2 | −9.20824 | 29 → 43 | 19.79–25.08% | 19.39–24.81% | 20–25 | 0/28 |
| 32, 3 | −9.08963 | 37 → 52 | 18.03–20.84% | 17.68–20.56% | 26–33 | 0/28 |

Removing the C-only fraction of each particle's weight and renormalizing gives a conditional sensitivity estimate. Differences below are the maximum absolute changes over three observed states per stream. The parentheses give runs exceeding .01 for that measurement. The same run can exceed more than one threshold.

| States, location | Mean / day | Probability of positive relative fitness | 95% interval endpoint / day |
|---|---:|---:|---:|
| 12, 2 | .003560 (0) | .010306 (1) | .021019 (1) |
| 12, 3 | .009243 (0) | .008645 (0) | .008354 (0) |
| 32, 2 | .007814 (0) | .012974 (1) | .015515 (7) |
| 32, 3 | .004128 (0) | .010778 (1) | .017074 (5) |
| Overall | .009243 (0/112) | .012974 (3/112) | .021019 (13/112) |

Means were relatively insensitive in this particular test. Probability and tail estimates can still move materially. These endpoint calculations use empirical quantiles on each stream. The joint sparse comparisons use mixed conditional CDFs before inversion. The fixed-scale logs lack pooled empirical quantiles, so pooled endpoint changes and cross-comparisons are marked missing. No fixed row could qualify even without these comparisons. Every 4,096 row failed both log range and endpoint spread. Three of 32 met the K range on its own. All 336 stream-level depth checks across three doses agreed with the original tape at selected points within 1.65 × 10⁻¹⁴.

The cumulative arm 4 ceilings at the four locations were 87.442, 86.067, 161.074 and 149.312 CPU seconds. Arm 5 reached 1,024 at each ceiling. All others reached 4,096. Prices include the selected probability estimates and empirical diagnostics, excluding common fixed-bank construction. All work is included in the separate CPU ledger.

## Proposal safety

[Movement and veto counts](../log/N7_20261216/final/moves.tsv) · [Symmetric bank guard](../R/kn_n5_moves.R) · [Restricted update](../R/kn_n6_smc.R)

Across all unique 4,096 paths, the bank guard vetoed 8,152 of 3,014,656 joint proposals (0.27%) and 625,294 of 6,029,312 fixed proposals (10.37%). The direct diagnostic on excluded proposals returned nonfinite values 689 and 431,996 times, respectively. The guard checks both ends, restores the old state for excluded proposals and forces rejection. These diagnostic probes have no accepted contribution. Bank acceptance counts were 16,327 and 20,948, respectively. Frequent vetoes and low acceptance at tiny scales limit how effectively this kernel can explore. Coverage remains unresolved even with the original arithmetic safeguards intact.
