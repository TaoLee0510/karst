# O-L1d-N4 | Cost, scope and reproducibility

[Invocation ledger](../log/N4_20261216/cpu.tsv) · [Postprocessing](../log/N4_20261216/post.tsv) · [Per-path meters](../log/N4_20261216/final/meters.tsv) · [Sparse matched budgets](../log/N4_20261216/final/budget_match.tsv) · [Dense matched budgets](../log/N4_20261216/final/dense.tsv)

## Physical accounting

All simulation and verification runs used the isolated local launcher. It limits each child by CPU, serializes invocations and sets the numerical thread counts to one. Each attempted tag contains a source manifest, exact invocation, start markers, scans and output, including unsuccessful attempts. N4 source snapshots are retained per tag. Per-stage authorizations sum to 72,000 seconds. The limits include retries.

| Stage | Authorized h | Metered CPU s including postprocessing |
|---|---:|---:|
| P0-N4-1 | 2 | 104.173821 |
| P0-N4-2 | 5 | 21.196896 |
| P0-N4-3 | 5 | 171.613561 |
| P0-N4-4 | 6 | 298.512761 |
| P0-N4-5 | 2 | 62.007674 |
| **Total** | **20** | **657.504713** |

The 28 attempts charged 656.577974 CPU seconds across static checks (143.364989), split checks (8.318571), builds (4.788890) and R (500.105524). Recorded summary and verification passes add 0.926739 seconds, including a final 0.090456-second consistency check after the independent ruling. The resulting 0.18264 CPU-hours use about 0.91% of the cap. The ledger covers numerical work. Launcher overhead, shell inspections, exploratory text extraction and unsuccessful parser checks, documentation, checksum handling outside the launcher and agent reasoning are outside the numerical meters. Even an extra hour of unmetered local overhead would leave substantial headroom. No remote compute was used.

Two R attempts terminated before completion. In denseCompare1 the cumulative probabilities were not monotone after resetting a rounded last entry. Normalizing the entire cumulative vector and verifying it fixed denseCompare2. In numericFlow the high-precision arithmetic library did not dispatch the auxiliary minimum operation as required. numericFlow2 used an explicit comparison and passed. The failed attempts and their snapshots remain charged. The same-draw replay emitted four inherited numeric-to-logical coercion warnings in the final stopping check. The three recorded doses are explicit and the last check is after the final result. All twelve comparisons reproduced their archive counterparts. No held setting was repeated.

## Sparse comparison at identical computational ceilings

Each case uses the measured cumulative time of arm 4 through 4,096 as its ceiling. Select the largest completed whole checkpoint under it, with no interpolation. Count four streams in each method. Use the actual first-four replay for N4-0. The original N3 run is not charged again. Counts in the table below are across the seven cases. The cumulative per-arm prices count a separate setup when comparing standalone arms. They must not be summed into the physical ledger.

| Arm | Setup s over 7 cases | Sampling through 4,096 s | With setup s | Highest affordable dose with setup | Sampling-only dose |
|---|---:|---:|---:|---|---|
| 0 | 71.870 | 14.576 | 86.446 | None in 7 | 1,024 in 7 |
| 1 | 10.008 | 2.763 | 12.771 | 4,096 in 7 | Same |
| 2 | 10.008 | 19.561 | 29.569 | 256 in 1 and 1,024 in 6 | Same |
| 3 | 10.008 | 9.480 | 19.488 | 1,024 in 7 | Same |
| 4 | 10.008 | 8.359 | 18.367 | 4,096 in 7 | Same |
| 5 | 10.008 | 36.733 | 46.741 | 256 in 6 and 1,024 in 1 | Same |

The N3 S3 replay constructs seven scale locations. Its independent C checks take 30.762 seconds, separately recorded and excluded from the per-arm setup view. The five new methods share the fitted anchor and A/B search in each actual run. Setup here includes that search even if a particular kernel did not invoke bank proposals. The 10.008 seconds comprise 1.357 for model construction and 8.651 for search and kernel preparation. Nearest-pair preparation, process startup and independent diagnostics are outside these subclocks. The physical ledger includes them. These are conditional comparisons of the implemented workflows and do not establish minimum costs of other implementations.

The 420 main sparse trajectories in arms 1–5 used 10,241,536 target ratios, 4,339 temperature increments, 485 resets and 5,113 vectorized move calls. Inner recorded CPU seconds were 49.337 for the target phase including reference initialization, 1.245 for temperatures, 1.457 for resampling and bridge diagnostics and 18.057 for proposals and acceptance outside target evaluation. Inner kernel time totaled 70.170 seconds with other overhead. Cumulative sampling additionally includes pooled and regional summaries. All stopwatches are granular, and components are nested inside the physical ledger.

The dense comparison uses its own 4,096 block-SMC ceiling for each case. Transfer fixture construction precedes the comparison clock. The archived matches for transfer T8 arm 5 and held T18 arm 3 use the original comparison before printing rounded times. Recomputing from the printed costs alone can give a tie. Keep the recorded matches. See the [dense report](REP_OL1d_N4_dense.md).

## Decision limits

Equal count does not imply equal CPU. A cheap failed estimate supplies no time-to-precision estimate. Neither the 800 CPU-hour future target nor the separate 1,000-hour decision threshold can be assessed from these runs. There was no 72/325 joint expansion or P1 work.
