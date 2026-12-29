# N9 | Computational cost and integrity

[Decision](REP_OL1d_N9.md) · [Plan](../PLAN_OL1d_N9.md) · [Child processes](../log/N9_20261216/cpu.tsv) · [Analysis charges](../log/N9_20261216/post.tsv) · [Development notes](../log/N9_20261216/development.md)

**2.910053 of 20 CPU-hours used.** The measured total was 10,476.191470 CPU seconds, comprising 10,445.134309 in 144 guarded child processes across 39 attempts and 31.057161 in 40 analysis entries. The margin was 17.089947 CPU-hours. Necessary failures at 4,096 determined the stop. No 16,384 comparison, P1 launch or extra experiment used the margin.

| Stage | CPU seconds | CPU hours | Approved hours |
|---|---:|---:|---:|
| P0-N9-1 | 384.263394 | .106740 | 1 |
| P0-N9-2 | 256.696526 | .071305 | 3 |
| P0-N9-3 | 215.350660 | .059820 | 4 |
| P0-N9-4 | 304.205629 | .084502 | 5 |
| P0-N9-5 | 9,315.675261 | 2.587688 | 7 |

Each child charge is user plus system CPU measured by wait4. Training, pilot comparisons, compilation, static and split checks, failed launches, reruns, full scoring, reserved validation, and independent arithmetic checks are included. The high-resolution sparse CDF recheck alone consumed 4,968.765 CPU seconds inside the scored runs. Standalone method prices exclude that audit cost. All analysis scripts charge their own process at exit to stage 5. The last displayed subtotal in check.log precedes that process's own exit charge and subsequent reporting checks. The final ledger above includes them. Orchestration, file transfers within the directory, checksums and document preparation are outside numerical CPU accounting. Peak recorded RSS for one child was 1,648,377,856 bytes. Concurrent jobs have distinct charges.

## Incident accounting

- Three R launches stopped at the initial evidence column-name issue. Their failed run steps cost 2.523290 CPU seconds. The correction and successful retests preceded scoring. The separate population-index correction was checked before use. See [independent numerical review](../log/N9_20261216/num_review.md).
- A supplemental post-run check initially compared the number of aggregated compatibility rows to the number of underlying records. The [corrected check](../log/N9_20261216/verify_trace.py) confirmed 30 groups with five matches each. The original direct audit compared all 150 raw CHECK6 records to N8. The supplemental attempt and rerun are charged. No scoring, sample, threshold or validation result changed.
- The [post-run trace check](../log/N9_20261216/trace_verified.log) independently matched the reported particle and ancestor ESS of all 1,008 new individual tail evaluations. The [paired audit](../log/N9_20261216/checkpairs/run.log) verified the independent mass substitutions without a refit.
- The dense arm 6 price comparison remains in the original logs. The report also uses the N9 arm 1 baseline. This choice affects matched prices only. [Dense results](REP_OL1d_N9_dense.md)

## Integrity and scope

The [initial freeze](../log/N9_20261216/freeze.sha256) protects the plan and launcher. Independent evidence inputs were [sealed before scoring](../log/N9_20261216/power.sha256). The [primary comparison seal](../log/N9_20261216/primary.sha256) precedes all main sparse scoring. The [algorithm manifest](../log/N9_20261216/algorithms.sha256) contains 60 entries, and the [development manifest](../log/N9_20261216/holdout.sha256) contains 219. Both verified at 19:09:32 EST on 16 December 2026, before the only reserved invocation began at 19:09:53 EST. The reserved result was appended to the unchanged dense development report. No reserve informed sampling choices.

The [final audit](../log/N9_20261216/check.log) checked every recorded status, both comparison gates, actual population sizes and masses, code snapshots and sealed inputs. It matched 31 production entries and 5,842 prior-stage entries before and after the work. Ledger entries 453–457 and the run journal are append-only. No production file, release, empirical fit, formal comparison, Package E result or HPC task was changed. The local checkout was on dev at db9893c1fbe507201d1d0c5adc1b0d039f932b31. New files are local, outside the installed package. See the [final archive manifest](../log/N9_20261216/p0.sha256).
