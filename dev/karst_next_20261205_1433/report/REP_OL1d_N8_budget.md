# N8 | CPU and integrity audit

**2.613646 CPU-hours used against 20 approved.** The total of 9,409.124141 seconds comprises 9,384.433393 seconds of measured child CPU and 24.690748 seconds in the scripted analysis ledger. The margin is about 17.39 hours. Stopping is determined by numerical quality. The unused margin does not release additional work.

| Work package | Guarded launches | Child records | CPU seconds with analysis | CPU hours | Limit in hours |
|---|---|---|---|---|---|
| P0-N8-1 | 8 | 28 | 496.058491 | .137794 | 2 |
| P0-N8-2 | 6 | 22 | 284.929610 | .079147 | 5 |
| P0-N8-3 | 4 | 17 | 478.164084 | .132823 | 5 |
| P0-N8-4 | 9 | 62 | 8,049.773510 | 2.236048 | 6 |
| P0-N8-5 | 7 | 22 | 100.198446 | .027833 | 2 |
| Total | 34 | 151 | 9,409.124141 | 2.613646 | 20 |

[Guarded CPU ledger](../log/N8_20261216/cpu.tsv) · [41 analysis charges](../log/N8_20261216/post.tsv) · [Development deviations and roles](../log/N8_20261216/development.md)

The measurement sums user and system CPU, including guarded checks, compilation, all pilot and scored trajectories, controls and the failed 0.205474-second analytic run. The early batch path assertion launched no child. The largest per-process peak RSS was 1,462,796,288 bytes. This is not a concurrent memory total. Ordinary shell inspection, file and hash administration and assistant time are outside the numerical accounting. Standalone method prices can repeat a pilot or include historical auxiliary pricing for a fair comparison. They must not be added to the CPU ledger.

## Seals and checks

- The [initial plan](../log/N8_20261216/plan.sha256) has SHA-256 `8965fd10eb604c6262a36dc543284bf4a694c43ba1885ef2a63e086a3d88de4c`. [Primary freeze](../log/N8_20261216/primary.sha256) records the sparse scoring source and training inputs. The [development notes](../log/N8_20261216/development.md) identify the generator repair and checkpoint-field alignment on separate copies. No scored trajectories changed. The aligned scorer was sealed before the sole new validation run.
- The [62-file algorithm digest](../log/N8_20261216/algorithms.sha256) and [95-entry development seal](../log/N8_20261216/holdout.sha256) were [verified](../log/N8_20261216/reserved_seal.log) at 12:45:36 EST, before the first validation guard at 12:46:02 EST. The development seal has SHA-256 `29e923aff66ca8830631f87c67834e4a808f252bd3cf0b46e9bde6fa02d5941e`. The one reserved invocation consumed 101.117020 CPU seconds including guards.
- [Post-run reconciliation](../log/N8_20261216/check.log) checked the per-launch source hashes, dense eligibility, prices, sparse normalizations, the 4,096 stop and the before/after checks of 31 production and 3,773 prior archive entries. The CPU subtotal printed just before this check omits its own 2.427414-second charge, which is included in the table.
- [Named checkpoint audit](../log/N8_20261216/named_final.log) independently recovered 1,152 rows from 4,608 stream checkpoints. [Geometric audit](../log/N8_20261216/geometry_final.log) checked the frozen A/B bank identifiers, union counts and weight diagnostics for all 384 fixed runs across the three particle counts.
- The [closure manifest](../log/N8_20261216/p0.sha256) covers N8-specific sources, plans, records and reports. The shared ledger and main log are append-only, with N8 extracts archived separately. The mutable lock and the manifest itself are excluded.
