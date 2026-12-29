# N10 | CPU budget, isolation and audit trail

[Plan](../PLAN_OL1d_N10.md) · [Guarded processes](../log/N10_20261216/cpu.tsv) · [Additional analysis charges](../log/N10_20261216/post.tsv) · [Post-validation reconciliation](../log/N10_20261216/check.log)

The five P0 stages consumed **14,387.548458 CPU seconds (3.996541 CPU hours)** against the authorized 72,000 seconds. This includes recorded tests, compilation, pilots, failed attempts, numerical reviews and validation. The 16.003459 remaining hours were unused. These are process CPU charges. Elapsed time, document preparation and file archival operations are separate.

| Stage | CPU s | CPU h | Ceiling h | Planned lead setting |
|---|---:|---:|---:|---|
| P0-N10-1 | 842.460117 | .234017 | 1 | gpt-6.3-astra xhigh |
| P0-N10-2 | 314.908245 | .087474 | 3 | gpt-6.3-astra high |
| P0-N10-3 | 314.174909 | .087271 | 3 | gpt-6.3-astra xhigh |
| P0-N10-4 | 1,797.147295 | .499208 | 5 | gpt-6.3-astra xhigh |
| P0-N10-5 | 11,118.857892 | 3.088572 | 8 | gpt-6.3-astra high |

The named settings specify responsibilities in the approved plan. The ongoing main session integrated the sparse design, comparisons and release decisions. The existing analytical fixture and sampling reviewer worked at gpt-6.3-astra high, the mathematical and temperature reviewer at gpt-6.3-astra xhigh, and the independent numerical reviewer at gpt-6.2-astra high. These assignments spanned stages. The lead session was not switched at every stage. R, C++, TMB, Rmpfr and Python performed the deterministic calculations.

## Accounting and exceptions

38 guarded invocations generated 149 process entries. Peak reported process RSS was 1,863,057,408 bytes. The charging rule adds column 5 of cpu.tsv and column 3 of post.tsv, assigning the latter to P0-N10-5. The last check logs a subtotal before its own exit charge. The table includes that charge. Self-charged Python inspections and parser checks also include preliminary attempts, including a corrected reading of the population count and an initial lookup of a nonexistent zero-indexed summary file.

Three unsuccessful guarded steps consumed 14.798501 CPU seconds in their failing processes. Their prerequisite costs and successful retries are also in the ledger.

* numericDense stopped on an R patch-version notice at GMP startup. numericDense2 handled that notice and restored warnings-as-errors. The layout results passed.
* thermalAudit10 omitted the guard initialization. thermalAudit102 loaded the historical initializer and reconciled the 216 untouched thermal results.
* review10 multiplied zero weights by undefined entries that the conditional CDF intentionally leaves empty. review102 explicitly checked that every nonfinite entry was missing and had zero weight, then summed only positive-weight contributions. There were six tail slots each on two particles, one in joint 12 arm 0 stream 2 and one in arm 2 stream 1 at 4,096. All 3,456 tail reconstructions matched. The primary routine already handled zero weights. The original checker and the original assessment script are preserved. The successful independent reconstruction uses review102 and assess2.py.

The N5 reciprocal guard also recorded 738,158 blocked proposals and 498,964 nonfinite diagnostic probes outside the allowed envelope in primary sparse logs. The probes carry no score. These decisions keep the current state and remain in the measured cost. High rejection can impede movement despite correct arithmetic.

## Isolation and release

Base checkout dev at db9893c1fbe507201d1d0c5adc1b0d039f932b31. The working tree had unrelated pre-existing modifications. Only local artificial development was authorized. The 31 production checks and 8,033 N2 through N9 archive checks matched both times. Prior ledger and main-log contents were preserved as prefixes. No production edit, empirical analysis, formal comparison, remote job, release or P1.

The [plan digest](../log/N10_20261216/plan.sha256) precedes implementation. The [primary freeze](../log/N10_20261216/primary.sha256) covers 290 items. The final [algorithm list](../log/N10_20261216/algorithms.sha256) and [development manifest](../log/N10_20261216/holdout.sha256) verified 60 and 283 entries at 20:29:50 EST on 16 December 2026. The latter has SHA-256 fee5ec8abcecb958393d468e9d1a4962e322fc2d870364e43295c129bd3fd0f7. The sole new validation started afterward. The N9 reserve was a separate regression. The dense report's pre-validation text is archived in [dense_dev.md](../log/N10_20261216/dense_dev.md). Both sealed lists were rechecked after validation.
