# O-L1d-N3 | P0 accounting and stopping

## Local cost

[Metered commands](../log/N3_20261215/cpu.tsv) include all successful and invalid runs, guard scans, independent checks and the final cross-bank replay. The wrapper checks stage headroom before each child and executes serially. All 26 static scans and 26 split checks passed. Four of 26 R invocations stopped on numerical assertions and were repeated under new tags. Those four R invocations cost 44.848961 CPU seconds, already included.

| Stage | R invocations | R CPU seconds | R and scans CPU seconds | Stage cap in CPU hours |
|---|---:|---:|---:|---:|
| P0-N3-1 | 4 | 114.357497 | 135.944836 | 1 |
| P0-N3-2 | 2 | 22.322455 | 32.884530 | 4 |
| P0-N3-3 | 4 | 196.042230 | 217.162711 | 3 |
| P0-N3-4 | 10 | 325.750623 | 378.631777 | 9 |
| P0-N3-5 | 6 | 116.539841 | 147.925090 | 3 |
| Total | 26 | 775.012646 | 912.548944 | 20 |

The [table generator](../log/N3_20261215/summary.log) and [verification](../log/N3_20261215/check.log) add 0.077 and 0.070089 CPU seconds to stage 5. The resulting recorded computation is 912.696033 seconds, approximately **0.254 CPU-hours**, 1.27% of the limit. Peak child RSS is 1,197,064,192 bytes. File handling, editor activity, model inference and lightweight launcher overhead are outside these process times. Do not add the individual experiment pricing lines to the ledger a second time. The [independent ruling](../log/N3_20261215/decision.md) covers the first 25 attempts. The additional 103.094686 seconds for the final merge audit are included above.

## Equal draws and CPU

The [sparse table](../log/N3_20261215/final/sparse.tsv) includes 126 checkpoints, three doses for each of 42 setting and allocation combinations. Timing includes search, factorization, target and full mixture evaluation, frozen pilot when used, validation and summaries, including unsuccessful starts. The arm-level timing fields named standalone are **attributed costs from a shared run**. The seven-location challenge is constructed on the expanded bank. Every arm is charged that same C fee, while construction of the full bank is charged to the combined arms. Measured total work and those attributed costs serve different purposes.

| States and setting | 00 seconds | 11 seconds | 11 / 00 including common fee |
|---|---:|---:|---:|
| 12 control | 4.765 | 10.398 | 2.18 |
| 12 B1 | 5.604 | 14.249 | 2.54 |
| 32 control | 8.552 | 20.148 | 2.36 |
| 32 B1 | 11.510 | 33.890 | 2.94 |
| 12 A2 | 5.253 | 12.430 | 2.37 |
| 12 C1 | 12.164 | 23.796 | 1.96 |
| 12 D2 | 5.937 | 15.080 | 2.54 |

With a [per-setting ceiling](../log/N3_20261215/final/budget_match.tsv) equal to the 00 cost at 4,096 draws per stream, 10 and 01 completed the 1,024 checkpoint in all seven settings. No combined arm reached its first full 256-draw checkpoint under those ceilings. Zero is the number of complete checkpoints, not a measured time or an eligible result. Charging the [common fee separately](../log/N3_20261215/final/shared_cost.tsv) leaves that ordering intact. The 11/00 ratios then range from 2.78 to 5.58. The fixed-draw decision also fails, independent of any accounting choice. Earlier failed full attempts are in the physical ledger only. They are not allocated across final successful reruns.

The [development](../log/N3_20261215/final/denseCombo2.tsv) and [reserved](../log/N3_20261215/final/reserved.tsv) dense rows give their own complete-prefix matches for the corresponding 00 output. The locations column is a cap. See [actual locations](../log/N3_20261215/final/locations.tsv) for available counts. Artificial prices cannot predict actual fitting, history and validation costs in a pilot.

## Unrun cells

- All 42 sparse configurations stopped for qualification after the 4,096 checkpoint. The remaining 16,384 checkpoint cannot yield two consecutive successful refinements. All six configurations in each of 72-control, 72-B1, 325-control and 325-B1 therefore remain unqualified and unrun for N3 combination. Their previous one-center data and the N3 baseline replay remain available.
- A2, C1 and D2 were diagnostic 12-state representatives only. The 52 short location screens were restricted feasibility checks. Unscreened grids, larger allocations and all other prior settings remain unresolved. No changed design was scored on the reserved cases.
- The local runs give no valid full-budget projection. Preserve the future 800 CPU-hour target and the 1,000 CPU-hour decision threshold. No P1, formal comparison, site work, new calibration or forecasts were authorized here.

