# N6 | Measured local CPU use

**3,396.958316 CPU seconds, or 0.94360 CPU-hours out of the 20 authorized.** Every stage stayed within its own ceiling. The single recorded nonzero verifier and the successful correction are both charged. No P1 or full-size projections were run.

| Stage | Launcher tags | Child processes | Measured CPU s | CPU h | Ceiling h |
|---|---:|---:|---:|---:|---:|
| P0-N6-1 | 12 | 37 | 217.169 | .06032 | 2 |
| P0-N6-2 | 5 | 16 | 44.547 | .01237 | 5 |
| P0-N6-3 | 4 | 14 | 58.325 | .01620 | 6 |
| P0-N6-4 | 9 | 34 | 2,886.547 | .80182 | 5 |
| P0-N6-5 | 8 | 27 | 190.370 | .05288 | 2 |
| Total | 38 | 128 | 3,396.958 | .94360 | 20 |

[Execution ledger](../log/N6_20261216/cpu.tsv) · [Analysis ledger](../log/N6_20261216/post.tsv) · [Reconciliation](../log/N6_20261216/check.log)

The serialized launcher measured user and system CPU with wait4 for checks, builds and R work including compiled routines. All numerical child jobs account for 3,376.191351 seconds. The post-processing scripts add 20.766965 seconds to R5, including development checks and closing audit. The audit log prints the subtotal before adding its own charge. Peak child RSS was 1,358,692,352 bytes. BLAS and OpenMP environment limits were set to one. The existing threaded CDF code can use multiple workers. Reported CPU includes those threads. This account measures the study computation. It omits time spent reading, writing reports, waiting, routine shell and file operations, and model inference.

One independent verifier stopped during a list-to-number conversion after its finite-state calculation. The retained corrected rerun converts individual MPFR scalars. See [review](../log/N6_20261216/num_review.md). The earlier warning localization, regression runs, archived validation replay, twelve-state label verification replay and single new validation all count.

## Equal CPU and equal total particle comparisons

Each cell in the next two columns includes setup once and all four streams for 256, 1,024 and 4,096, with the controlled conditional CDF calculation. The last two columns use a common within-case ceiling equal to the cumulative cost of arm 4. Report the largest actually observed dose inside that ceiling. This leaves unused budget where the next dose is unaffordable. There is no interpolation or claim of exactly equal expenditure.

| Joint method | 12 CPU s through 4,096 | 32 CPU s through 4,096 | Within ceiling, 12 | Within ceiling, 32 |
|---|---:|---:|---:|---:|
| N5-4 archived | 69.248 | 159.540 | 4,096 | 4,096 |
| 1 | 57.467 | 128.277 | 4,096 | 4,096 |
| 2 | 77.262 | 176.279 | 4,096 | 4,096 |
| 3 | 80.086 | 174.926 | 4,096 | 4,096 |
| 4 | 82.359 | 177.899 | 4,096 | 4,096 |
| 5 | 98.509 | 224.547 | 1,024 | 1,024 |
| 6 | 86.656 | 200.327 | 1,024 | 1,024 |

At the common ceilings the log evidence ranges of arm 5 were .90547 and .04532, with endpoint ranges .16415/day and .03832/day. For arm 6 these values were .22818 and .08598, and .02157/day and .07563/day. The 1,024 rows do not establish convergence. Arms 1–4 also fail at their respective matched doses. The lower equal-particle log spreads in arm 5 did not establish cost-adjusted success.

The CDF component alone consumed 174.18–184.81 CPU seconds per method across both cases and all doses. The standalone prices in [sparse.tsv](../log/N6_20261216/final/sparse.tsv) would repeat shared setup if summed across arms. The accounting ledger charges each actual process once. Historical [baseline](../log/N6_20261216/final/baseline.tsv) prices are descriptive and subject to timing differences between runs. Dense settings have separate within-case ceilings and matched doses in [dense.tsv](../log/N6_20261216/final/dense.tsv). Conditional fixed-scale timings appear in [fixed_price.tsv](../log/N6_20261216/final/fixed_price.tsv). These lighter diagnostics omit the joint CDF work. No extrapolation to P1.
