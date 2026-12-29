# N7 | Measured CPU and verification

**2.275446 CPU-hours of 20 authorized.** The calculation covers 45 guarded launches with 179 child entries plus 46 scripted analysis records. The [CPU ledger](../log/N7_20261216/cpu.tsv) records 8,173.735103 CPU seconds. The [postprocessing ledger](../log/N7_20261216/post.tsv) adds 17.869984 seconds. Four failed process entries consumed 14.516605 seconds, already included. Their launches also include all associated successful guard and build steps.

| Work package | Tags | Child entries | CPU seconds including analysis | CPU hours | Limit in CPU hours |
|---|---:|---:|---:|---:|---:|
| P0-N7-1 | 15 | 46 | 303.030940 | .084175 | 2 |
| P0-N7-2 | 3 | 11 | 150.708311 | .041863 | 4 |
| P0-N7-3 | 5 | 18 | 195.247545 | .054235 | 6 |
| P0-N7-4 | 9 | 58 | 7,215.874127 | 2.004409 | 6 |
| P0-N7-5 | 13 | 46 | 326.744164 | .090762 | 2 |
| Total | 45 | 179 | 8,191.605087 | 2.275446 | 20 |

Child accounting sums user and system CPU, including scans, compilations, R runs, parallel lanes and the failed attempts. The 28 sparse lanes from four batches include the shared arm 3/4 draws only once. Peak reported child RSS was 1,189,167,104 bytes. This describes one process. Concurrent memory use was not summed. Cost ledgers exclude model response time, interactive shell inspection, ordinary file operations and hash administration. The budget margin is 17.72 CPU-hours. No further run is authorized by that margin.

**Standalone costs** in the [dense](../log/N7_20261216/final/dense.tsv) and [sparse](../log/N7_20261216/final/sparse.tsv) tables price what each arm would use on its own at the cumulative dose. Arm 4 sets a per-case ceiling through 4,096. These costs count the same sampling in each of arms 3 and 4. They cannot be added to reconstruct total execution cost. Fixed-scale prices exclude shared bank construction. The [sparse results](REP_OL1d_N7_sparse.md) and [dense results](REP_OL1d_N7_dense.md) give the highest measured affordable dose. No arm reached a certified precision level, so there is no reliable cost estimate for P1.

## Verification

* [Development reconciliation](../log/N7_20261216/development.log) verified 36,696 selected regression records, 150 non-B1 control records and all earlier manifests. Original failures and corrective checks are documented in [development](../log/N7_20261216/development.md).
* [Pre-validation seal](../log/N7_20261216/holdout.sha256) SHA-256 `e09eccc418989b27bdd6c550b425d4e96fd031c35eabc3b6f26acc328d747311` verified at 11:45:36 EST, before the sole validation launch at 11:45:54 EST. This seal includes the [algorithms](../log/N7_20261216/algorithms.sha256), development tables and logs. The validation cost including checks was 100.185316 CPU seconds.
* [Final reconciliation](../log/N7_20261216/check.log) verified 31 production entries and 2,729 entries from N2 through N6 against the pre-run results. The audit also checked per-tag source snapshots and exit records, eligibility tables, joint and fixed rows, component identities, the original score and validation digests and the opening order. The final CPU line above includes the audit's own exit accounting.
