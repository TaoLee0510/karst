# N11 scope, execution and CPU audit

The [plan](../PLAN_OL1d_N11.md) was recorded first on 16 December 2026 EST. SHA-256 b8ba498ebf525312a3c874c86d8956f94eb86b065d0087854d32307ac8eef8e0. The initial guard freeze was 8d46bc5f88c956685960cfbcf43c6cc0d1ca638e534e1c7d822db3f820972c6c. The local development base is /Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433, branch dev, Git HEAD db9893c1fbe507201d1d0c5adc1b0d039f932b31. The new artifacts are local and uncommitted. See [archive index](../log/N11_20261216/README.md).

## Resource use

| Stage | Scope | Limit in CPU hours | CPU seconds | CPU hours |
|---|---|---:|---:|---:|
| P0-N11-1 | Regression, reference, early checks | 1 | 838.631450 | .232953 |
| P0-N11-2 | Within-region exploration | 4 | 512.571471 | .142381 |
| P0-N11-3 | Tail founders | 3 | 455.084408 | .126412 |
| P0-N11-4 | Rare assignments | 4 | 813.573275 | .225993 |
| P0-N11-5 | Frozen tests, validation, readback and audits | 8 | 11,488.426560 | 3.191230 |
| **Total** | **42 guarded attempts** | **20** | **14,108.287164** | **3.918969** |

[Guarded process charges](../log/N11_20261216/cpu.tsv) sum to 14,070.727254 CPU seconds in 164 process records, including static checks, builds, training, all lanes, replays, validation and the 30.083355-second stopped dense B process. [Postprocessing charges](../log/N11_20261216/post.tsv) add 37.559910 seconds to stage 5. Rows marked with a dash are inline Python checks. The final audit logs totals before their own exit charge. The table includes that last charge. Shared analytical reconciliation is billed to stage 5. Administrative file inspection, document preparation and checksum bookkeeping are outside the experimental CPU meter. Remaining budget is 16.081031 CPU hours. No extra sampling was authorized by the unused budget.

## Controls and assignments

The lead session coordinated the local implementation, sparse experiments, postprocessing and interpretation. It stayed in the same runtime throughout. The stage-specific requested lead settings (gpt-6.3-astra xhigh for 1–4, high for 5) were planning assignments. The runtime did not provide a per-stage lead switch. The gpt-6.3-astra xhigh mathematical role handled the design, founder and auxiliary helpers, the T46 escalation and decision review. Its final review is informed by its implementation role. The gpt-6.3-astra high numerical implementation role handled the small analytical fixtures and their reserved run. The gpt-6.2-astra high role conducted the separate [numerical review](../log/N11_20261216/num_review.md). Deterministic R, compiled kernels, TMB, Rmpfr and Python produced the logged comparisons.

One guarded attempt failed. The development-only ESS correction, same-seed checks and subsequent selection are described in the [numerical evidence](REP_OL1d_N11_evidence.md). Some sparse invocations printed the installed TMB package's build-version message (built under R 4.4.3). No package was installed or replaced. An unexecuted final print line in the sealed assessment script referred to lo while the local helper was named low. The [console wrapper](../log/N11_20261216/assess_console.py) supplied the minimum function for this display before the check and export. The frozen source, calculations, tables and criteria were preserved. The [local ESS readback](../R/tests/kn_n11_local11.R) and [allocation join](../log/N11_20261216/realized.py) add descriptive checks on saved draws before validation. They did not change selection or qualification.

## Audit trail

* [Historical reconciliation](../log/N11_20261216/check.log) verified 150 control records, 96 development and 96 former reserved N10 rows on all 65 non-clock fields, 1,105 historical anomaly records and the two particle 929 checks. All 31 production and 9,832 prior archive checksum entries matched before and after. The previous reserved data were regression data only.
* The [pilot](../log/N11_20261216/pilot.sha256) and [scored implementation](../log/N11_20261216/primary.sha256) were sealed before the corresponding launches. The sparse path audit counted 1,464 distinct seed keys across 24 training, 288 screen, 144 baseline and 1,008 active paths. Reused training keys for monitoring and archived AIS are outside that count.
* The [development seal](../log/N11_20261216/reserved_seal.log) verified 67 algorithm entries and 280 holdout entries at 21:53:32 EST. SHA-256 of [holdout.sha256](../log/N11_20261216/holdout.sha256) was ac6544ba861e0cd814d412f84afb07c7de69615ff55d9d2b6751b84f627bb353. The single reserved launch began at 21:54:08 and ended at 21:56:29 EST. Its 139.758683 CPU seconds are included. The [pre-validation report](../log/N11_20261216/dense_dev.md) is preserved as the prefix of the final dense report.
* The final [manifest](../log/N11_20261216/p0.sha256) includes the frozen sources, raw outputs, development copy, complete reports, resource records and the N11 start and ledger snapshots. The append-only project log records its digest. Earlier reports, production files, empirical workflows, Package E and HPC were untouched. There was no launch of P1, formal comparison, 72/325 or 16,384-particle extension.
