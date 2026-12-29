# O-L1d-N2R | Local CPU use and sparse feasibility

**Charged local computation was 842.01 CPU seconds (0.2339 hours) across 21 R invocations and their paired scans.** Peak process RSS was 1069.6 MiB. Zero P1 jobs and zero RED CPU-hours. P0 remained well within its 60 CPU-hour ceiling. A reliable total for the 372-input study is unavailable.

[CPU ledger](../log/N2R_20261215/cpu.tsv) · [Run map and accounting scope](../log/N2R_20261215/README.md) · [Price table](../log/N2R_20261215/final/prices.tsv) · [Full dose table](../log/N2R_20261215/final/nested.tsv)

| Stage | Computational charge, seconds | CPU-hours | Limit, CPU-hours |
|---|---:|---:|---:|
| P0-R1 | 16.559 | 0.00460 | 5 |
| P0-R2 | 52.844 | 0.01468 | 15 |
| P0-R3 | 28.957 | 0.00804 | 15 |
| P0-R4 | 32.147 | 0.00893 | 10 |
| P0-R5 | 711.500 | 0.19764 | 15 |

R2 includes the combined dense R2/R4 experiment. R4 includes independent validation, the depth replay and the additional signal test. R5 includes every sparse attempt, including the invalid first estimate, the stopped small4 run, its diagnostic and successful replays. Historical N1/N2 consumption is excluded. New baseline replay is charged. The R4 signal test uses symbolic history and scale records. Its CPU is an artificial probe cost only. The launcher measures child user and system CPU including scans, excluding orchestration and file-handling overhead. No process approached its stage allowance.

## Eligibility at 16,384 draws per stream

Each configuration has four streams from each of two independent single-center proposals. The same latent draws are used at fixed scales and after conditional integration. Weight eligibility requires ESS ≥819.2 and maximum normalized weight ≤1%. Other gates still apply if this screen succeeds. The integrated columns below use medians, worst single weights, and maximum ranges of 95% interval endpoints over the observed states across all eight streams. These ranges are diagnostic. They do not replace the separate within-estimator spread and cross-estimator tests. Each fixed and integrated pair shares work.

| States | Setting | Fixed eligible | Integrated eligible | Median ESS | Worst weight | Endpoint range, per day |
|---:|---|---:|---:|---:|---:|---:|
| 12 | B1 | 3/8 | 0/8 | 57.33 | 69.66% | 0.15728 |
| 12 | control | 5/8 | 0/8 | 37.60 | 78.60% | 0.12337 |
| 32 | B1 | 1/8 | 0/8 | 23.28 | 18.08% | 0.08254 |
| 32 | control | 7/8 | 0/8 | 20.43 | 98.05% | 0.26209 |
| 72 | B1 | 0/8 | 0/8 | 20.64 | 43.98% | 0.12776 |
| 72 | control | 7/8 | 0/8 | 25.89 | 84.69% | 0.11304 |
| 325 | B1 | 0/8 | 0/8 | 15.54 | 84.16% | 0.01483 |
| 325 | control | 8/8 | 0/8 | 24.59 | 43.38% | 0.00850 |

- At 256 draws, 0/64 fixed and 0/64 integrated streams passed the two weight tests.
- At 1,024 draws, 7/64 fixed and 0/64 integrated streams passed the two weight tests.
- At 4,096 draws, 18/64 fixed and 0/64 integrated streams passed the two weight tests.
- At 16,384 draws, 31/64 fixed and 0/64 integrated streams passed the two weight tests.

The split runs [small5](../log/N2R_20261215/small5/run.log) and [large5](../log/N2R_20261215/large5/run.log) used 1,024 different seeded blocks for a total of 1,048,576 draws. Each 256-point prefix is embedded in its first block. The first 1,024-point prefix in every stream reproduces the [corrected short run](../log/N2R_20261215/block2/run.log) in log integral, ESS and maximum weight to the logged tolerance. The integrated and fixed targets are different distributions. Their difference is not an error relative to truth. Failure here concerns reproducibility and weight concentration.

Spot checks of the fourth-scale log integral had maximum absolute discrepancy 3.71e-12. These checks use the first four and largest four residual corrections per block. Across the eight paired calculations there were 2 coefficient-table evaluations outside tabulated support, handled by direct integration. Spot gaps and fallback counts recur in the dose table. They are counted once here.

## What can be priced

| States | Setting | Seconds per eight streams | µs per draw | Hypothetical sampling hours for 2,204 identical histories |
|---:|---|---:|---:|---:|
| 12 | B1 | 9.207 | 70.24 | 5.64 |
| 12 | control | 5.970 | 45.55 | 3.65 |
| 32 | B1 | 20.844 | 159.03 | 12.76 |
| 32 | control | 9.794 | 74.72 | 6.00 |
| 72 | B1 | 47.289 | 360.79 | 28.95 |
| 72 | control | 17.240 | 131.53 | 10.55 |
| 325 | B1 | 276.651 | 2110.68 | 169.37 |
| 325 | control | 75.765 | 578.04 | 46.39 |

The last column multiplies the measured paired stream CPU seconds by 2,204 and divides by 3,600. It is a sensitivity calculation on local hardware. Every row assumes the same size, conditional family, one proposal center and the same failed precision at every history. Each paired time includes target and proposal evaluation, scale integration, selected direct checks and observed-state summaries. It excludes fitting the proposal, generating tables, guard scans, multimode search, scale reoptimization, eight ablations, other starts, full state and pairwise uncertainty, restarts and independent replication. End-to-end P0 charges already include the work actually performed. Do not add these timings again.

The old [N2 cost scenarios](../log/N2_20261215/BUDGET.md) concern repeated optimizations and different probability calculations at many scale nodes. A ratio to the table above would compare different work and reliability. There is no validated speedup, no evidence of meeting either the 800-hour target or 1,000-hour limit for a complete study, and no new S0 routine-cost ratio. The P1 and full-study holds remain in place.
