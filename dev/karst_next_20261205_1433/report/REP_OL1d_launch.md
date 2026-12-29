# O-L1d formal launch | 15 December 2026

See [numerical decision](REP_OL1d_numerical.md), [the registered design](../design/D1d_OL1D.md), [review rules](../design/D1d_OL1D_review_rules.md) and [the running log](../log/MAIN.md). Tao requested an isolated numerical review, a report and conditional launch. The five-step report preceded the first formal submission. The public KARST package was unchanged. Everything below concerns development simulations on RED. There is no family ranking, effect-size comparison or new forecast result at this stage.

## Input and control verification

| Stage | Job IDs | Verified result |
|---|---|---|
| D2 plan | 25443935 | 2,160 development IDs, 5,517 control records, 3,600 historical b/c keys |
| Preflight | 25443936 and 25443983 | 3 + 2,157 distinct indices, all scheduler and driver checks passed |
| Freeze | 25446146 | 2,160 input frames, 90 bases, 57 identity keys, 36,000 logical rows and 2,340 mode checks |
| Identity plan | 25446155 | 57 matched source and development-build controls, 114 scheduled runs |
| Identity replays | 25446156 and 25446167 | 8 + 106 completed, with a digest for each receipt |
| Paired comparison | 25446279 | 57/57 pairs bitwise equal and 114 historical checks passed |

The frozen keys consist of 44 iso and 13 null controls. Each paired the appropriate original build with the isolated candidate build while the new residual prior was off. This included 37 ordinary and 20 B7b starts. Comparisons cover numerical fit fingerprints with timing removed, latent mode, objectives, scales, prediction, uncertainty, domain, map (including legitimate absence), convergence and seeds. An archived record need not contain a full state. The full comparison is between the two replays, with each also verified against its archived fields. This does not imply equal predictions with a new prior enabled.

All listed input and identity jobs completed with exit 0:0. The paired monitors 25443937, 25443984, 25446157 and 25446168 were cancelled after the corresponding arrays reached terminal state. See [input accounting](../log/D2d_R1_formal_RED.md), [input receipts](../results_hpc/ol1d/ol1d_20261214/formal_r1/), [identity accounting](../log/D2d_R2_identity_RED.md) and [identity receipts](../results_hpc/ol1d/ol1d_20261214/identity_r2a/).

| Locked file | SHA-256 |
|---|---|
| Historical freeze | `0a17cc87b3606fec42ece900439d503f19f7c0f3b5e132d0c1854aca52ca7324` |
| Paired schedule | `99d885966ecfa5c7c6b774ceba263b2e83d5b5de677dad45cf70514665aeadcd` |
| Identity check table on RED | `c7defd3167f8e8de633a63809fc6b039b1a49e752ca40a549db1f1352d5d74f4` |
| Identity approval file | `6e7a06cce2fa771ec235783f8a3672d7467db5d4704fd2109c5c1899c06e5ae9` |

## First pilot

The registered panel uses 12 prespecified nonempty-W datasets, three at each rate. Its initial 372 assignments cover 240 Oracle fits (four primary and six sensitivity settings, each on both starts), 99 adaptive B/C/D fits and 33 matched screens. Oracle uses the known exceptional set. Adaptive targeting cannot use the truth, exceptional set or evaluation outcomes. Adaptive A refits depend on the subsequent null calibration. They are outside this first panel. The full 36,000 rows include aliases and conditional calls.

An unshipped pilot implementation failed [three synthetic integrity tests](../log/D2d_R2_pilot_audit.md). The [revision](../log/D2d_R2_pilot_rev1.md) made unexpected software errors fatal and recomputes predictions, seeded maps and full screens from each stored fit. These checks do not refit or change the historical control. All 19 altered-record probes and the structural-error tests were rejected locally.

Independent [revision review](../log/D2d_R2_pilot_audit_rev1.md) cleared the exact four-file release `84a5c06b` for the pilot through health collection. [Scheduler and checksum evidence](../log/D2d_R2_pilot_RED.md) documents each submission, requested resources, estimates and actual use. Job 25446289 froze the pilot schedule. The six retained tasks in 25446291 passed collection in 25446298 with six code-0 results, finite SD and no boundary, low-curvature or fallback flag. The remaining 366 tasks ran in 25446299. Final collector 25446672 reproduced and checked all retained outputs. All jobs and batch steps completed 0:0, with the two paired monitors 25446292 and 25446300 cancelled only after their arrays finished. Both arrays together used 13,186.015 actual CPU seconds (3.66 CPU-hours) and 16,397 allocated CPU seconds. The maximum task elapsed time was 288 s, with peak batch RSS 926,260 K.

| Pilot artifact | SHA-256 |
|---|---|
| Schedule | `ad0f1e739d55f53d073c5a3f04beb2829ed66c09c2c3b0374172ea5d9c48cfd2` |
| Six-task completion | `11737f8ec6264acb8ebaf199d983ee5327491633268af81f8db36236dc309b76` |
| Final health table | `6f499addea584c74ff928a1710ac6648b3312b7ad1f6ae4de4a5f7305e9e719b` |
| Final completion | `b9efc02f3249860480a9999bdb5d0c6809fb0709798f9da3c41b6a3f4821879e` |

### Health results

A returned fit with status ok can still have convergence code 1. There were 372 successful task records, 372 finite uncertainty flags, 0 method errors, 0 source errors, 0 missing inputs, 0 screening fallbacks and no outer restarts. The native checks flagged 41 of those fits as unconverged (11.0%). There were 21 minimum eigenvalues below 0.002 and 5 scale-boundary flags. These are separate diagnostics, and their counts should not be added. Nonconvergence calls for review. The 5% infrastructure stop in PLAN_Ver6 §12 counts crashes, time-outs, exhaustion of memory retries and missing records. Its numerator here is zero.

| Initial pilot | Completed | Code 0 | Code 1 | Low curvature | Scale at boundary |
|---|---:|---:|---:|---:|---:|
| Oracle, including sensitivities | 240 | 220 | 20 | 9 | 0 |
| Adaptive B1, C1 and D2 | 99 | 85 | 14 | 9 | 5 |
| Matched default-prior controls | 33 | 26 | 7 | 3 | 0 |
| All | 372 | 331 | 41 | 21 | 5 |

The [audited summary](../log/OL1d_20261215/pilot/verified_health.log) contains counts by setting and rate, including all six sensitivity settings, elapsed times and driver peak memory. The [reader review](../log/D2d_health_local_audit.md) records the incomplete synthetic canary fixture and its correction before any actual summary access. No raw fit, state or simulation was transferred.

### Paired convergence check

Match within dataset ID, rate, rate arm and start. Every candidate maps to exactly one of the 33 controls. The 24 Oracle control combinations exclude the default-rate arm. All three initial Adaptive settings use the full 33. The numerator below counts code 1, not a missing record. "Candidate only" means code 1 for the candidate and code 0 for its matched control. Each setting uses its assigned seed. This comparison cannot identify a causal effect of a prior in isolation.

| Primary setting | Oracle code 1 | Oracle candidate only | Adaptive code 1 | Adaptive candidate only |
|---|---:|---:|---:|---:|
| A2 moderate widening | 0/24 | 0 | Pending threshold | Pending threshold |
| B1 two normal components | 3/24 | 1 | 7/33 | 6 |
| C1 regularized local shrinkage | 2/24 | 0 | 3/33 | 3 |
| D2 Student t | 3/24 | 2 | 4/33 | 3 |
| Matched control | 5/24 | — | 7/33 | — |

For example, Adaptive B1 and control each have seven code-1 records, with only one in common. Six resolved and six were newly flagged. Oracle C1 has two code-1 records, both also flagged on controls. In contrast, both code-1 Oracle C2 records have code-0 controls. C2 is a sensitivity setting. No mechanism is inferred for these particular flags from the synthetic C2 discrepancy.

| Fit-level outcome vs matched control | Oracle including sensitivities | Adaptive B/C/D | Combined |
|---|---:|---:|---:|
| Both code 0 | 180 | 66 | 246 |
| Candidate only code 1 | 10 | 12 | 22 |
| Control only code 1 | 40 | 19 | 59 |
| Both code 1 | 10 | 2 | 12 |
| Total pairs | 240 | 99 | 339 |

The 22 candidate-only flags span 13 distinct control combinations on seven of the 12 datasets. Seven physical controls had code 1. The 71 control flags in the paired table (59 + 12) reflect repeated use of those seven controls. These comparisons are dependent, and the panel was selected for coverage. No statistical test of superiority or population failure rate is appropriate.

Of the 41 physical code-1 fits, 38 had a projected gradient above 0.05, including all 21 low-curvature cases. The other three did not cross either numerical screen. Their specific native reasons cannot be identified from the approved summary. The five boundary flags occurred in code-0 fits. All 41 flagged calls had warnings and remain recorded. See the [paired aggregate](../log/OL1d_20261215/pilot/paired_health.log) and [independent reader and numerical review](../log/D2d_paired_health_audit.md).

### Interpretation and scope

The initial pilot tests whether the workflow runs and identifies numerical problems. It does not evaluate recovery of large effects, global landscape error, overshoot or prediction accuracy. The 12 IDs are repeated across settings. A2's 24 converged Oracle fits are encouraging for optimization, but give no standalone evidence that A2 is effective. In particular Adaptive A has not been fitted on this panel.

Keep all planned IDs, failed convergence diagnostics and comparison denominators. Before broad expansion, examine the three code-1 records unexplained by the two summary thresholds and review the 22 candidate-only flags by setting and matched input. Distinguish ordinary convergence diagnostics from objective-reproduction failures. Retain the original prior settings and no automatic retry or optimizer substitution. Subsequent stages in [the registered design](../design/D1d_OL1D.md) include driver-free calibration, threshold freeze, the remaining 33 Adaptive A pilot decisions and resource review before the larger run. No null calibration, Adaptive A refits, full comparison arrays, new mode searches on the simulation panel or efficacy scoring were submitted in this launch. All pilot and control jobs are terminal.
