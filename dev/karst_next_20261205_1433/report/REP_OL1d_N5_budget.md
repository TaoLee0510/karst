# O-L1d-N5 | Recorded cost and controls

**2,667.297530 CPU seconds (0.740916 CPU-hours) of 20 CPU-hours.** All work used local artificial controls. [CPU ledger](../log/N5_20261216/cpu.tsv) · [Postprocessing](../log/N5_20261216/post.tsv) · [Audit](../log/N5_20261216/check.log) · [Per-arm price](../log/N5_20261216/final/sparse_budget.tsv)

| Stage | Budget, CPU-hours | Measured CPU seconds including failed attempts |
|---|---:|---:|
| P0-N5-1 | 2 | 124.197949 |
| P0-N5-2 | 5 | 65.912846 |
| P0-N5-3 | 6 | 279.610146 |
| P0-N5-4 | 5 | 2,037.685716 |
| P0-N5-5 | 2 | 159.890873 |

The serialized [launcher](../log/N5_20261216/run.py) charged 177 child processes in 49 attempts, using wait4 user plus system CPU. The 2,665.013266 seconds include 253.867418 for isolation scans, 14.140358 for split checks, 27.210099 for builds and 2,369.795391 for R processes. All 49 static and split checks passed. The R driver and BLAS were serial. The scalar C++ integration batches used up to six threads, charged to the process. Peak recorded process RSS was 1,404,436,480 bytes. Eighteen metered summary and audit invocations added 2.284264 seconds. The final audit reports the total before its own .147674 seconds. The numerical budget excludes routine file management, status inspection, report writing and model time.

Nine R invocations stopped with errors. They account for 230.089663 seconds for the failing R processes alone. Their setup and repeats are also charged. The stopped denseTruth1 and numericSlices checks are documented in the [dense report](REP_OL1d_N5_dense.md) and [verification report](../log/N5_20261216/num_review.md). The other seven were qcheck, qcheck2, qcheck3, dcheck, tail, bsmall and fixed. See [diagnosis and corrections](../log/N5_20261216/numerical_review.md). The initial successful screen was superseded by screen2 after the symmetric veto. All these changes preceded sealing. The sole validation cost 14.916028 seconds inclusive. No validation retries occurred.

## Equal-count and equal-price comparisons

Standalone CPU charges sum setup, four-stream sampling and the chosen estimator through N = 4,096 over seven sparse cases. A shared draw or setup is charged to each arm that needs it. Summing these prices does not reconstruct the actual bill. The case-specific cost of arm 4 through 4,096 defines the price ceiling for that case. We report the largest **tested** dose affordable under that ceiling without extrapolation beyond stopped cases. The last two columns apply at equal N.

| Arm | Standalone seconds | Conditional seconds | Cases reaching 4,096 at price /7 | Streams passing ESS and top /28 | Cases passing monitored component ESS /7 |
|---|---:|---:|---:|---:|---:|
| 0 | 20.801 | 0 | 7 | 26 | 4 |
| 1 | 397.099 | 376.298 | 4 | 26 | 4 |
| 2 | 38.080 | 0 | 7 | 26 | 4 |
| 3 | 416.232 | 378.152 | 4 | 26 | 4 |
| 4 | 443.482 | 376.858 | 7 | 24 | 5 |
| 5 | 472.906 | 377.593 | 0 | 2 | 0 |

All remaining price-matched rows reached 1,024. At 12 and 32 B1, arm 4 cost 69.248 and 159.540 seconds. Arm 5 cost 72.425 and 167.768 seconds at the same dose. The coarse dose grid explains the jump down to 1,024. Short timings and near ties depend on the machine and current conditions. At equal dose, about 85% of the arm 4 CPU price went to conditional integration. Full integration is appropriate as a reference on selected coordinates. Its cost did not purchase adequate joint precision on these cases.

## Responsibilities and boundaries

The gpt-6.3-astra xhigh mathematical reviewer handled the design, D2 tail analysis, proposal anomaly review and separate decision review. That reviewer had prior design involvement and did not implement or score the samplers. The gpt-6.3-astra high implementation assignment covered dense controls and their single validation. The coordinating session handled sparse Q/J integration, comparisons, budget enforcement and synthesis with deterministic R, TMB, C++ and Python tooling. The independent gpt-6.2-astra high numerical verifier checked reference arithmetic, transition ratios and native conditionals. The R sessions used R 4.4.2 and recorded the TMB build-version warning for R 4.4.3. There was no package installation or change to formal KARST.

The [validation seal](../log/N5_20261216/holdout.sha256) covered the algorithm list, decisions and comparison evidence. The [reconciliation](../log/N5_20261216/check.log) verified 31 production files and 1,149 previous evidence entries. The unqualified sparse estimator and missing joint history integration preclude a P1 cost estimate from these numbers.
