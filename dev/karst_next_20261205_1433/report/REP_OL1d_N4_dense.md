# O-L1d-N4 | Dense artificial sampling

**No proposed arm qualified.** In development, all six methods reached 4,096 on all 15 new cases. Zero of the 90 case-by-arm comparisons met the required checks at that dose. No unchanged candidate could still obtain two successful refinements through 16,384. The 90 larger runs were therefore skipped. Independent numerical verification and the isolated R1 study are separate.

## Protocol and replay

Implementation by gpt-6.3-astra high. The [prospective protocol](../design/D1d_N4_dense.md) was frozen before implementation under SHA-256 19c93727c19649ce2f377ad166f9e798d35861d7ab58a408d2150d2700e50657. [Model](../R/kn_n4_dense_model.R) and [sampler](../R/kn_n4_dense_sampler.R) use only local artificial inputs. Exact invocation, source snapshots, checksums, scans and output are archived in each run directory. The [CPU ledger](../log/N4_20261216/cpu.tsv) retains the full charges, including a stopped run. R CPU below excludes the separately charged scans.

| Run | Purpose | R CPU s | Wall s | Peak RSS bytes |
|---|---|---:|---:|---:|
| [denseTruth1](../log/N4_20261216/denseTruth1/run.log) | Reference and chart checks | 0.853311 | 1.014 | 136708096 |
| [denseMoves1](../log/N4_20261216/denseMoves1/run.log) | 2, 5 and 10 moves and partial chart | 1.440167 | 1.607 | 160776192 |
| [denseCompare1](../log/N4_20261216/denseCompare1/run.log) | Stopped, excluded from scoring | 8.442330 | 8.658 | 578011136 |
| [denseCompare2](../log/N4_20261216/denseCompare2/run.log) | Development combinations | 17.511538 | 17.727 | 740737024 |
| [denseTransfer1](../log/N4_20261216/denseTransfer1/run.log) | Six transfer diagnostics | 4.526320 | 4.706 | 674594816 |

The first combination stopped on the systematic-resampling CDF monotonicity check. Forcing just the last cumulative probability to one could leave a preceding sum slightly above one after rounding. The correction divides the entire cumulative vector by its final value and checks monotonicity and the endpoint. The repeated run kept the seeds, targets and gates unchanged. No earlier output was spliced into the result.

## Implementation and diagnostics

T15 uses the triangular innovation recurrence for the autoregressive Gaussian. Its reference Gaussian is exact in the whitened coordinates. The determinant and inverse were checked against a dense covariance construction. T16 and T18 use the true normalized truncated log-scale measure. T17 retains the complete normalized B1 mixture and likelihood. The T16/T18 reference draws a uniform quantile for z and independent Gaussian innovations. At fixed z the physical residual scale in this reference is .01 raised to 1−α times exp(αz). The log ratio includes the full change of measure. The three α settings are 0, 0.5 and 1. T17 has fixed σ and the transformed anchor precision changes with the coordinate map. In the standardized innovation representation this gives the same physical reference for all charts. Different seeds and paths cannot establish a parameterization gain on that fixed-scale control.

R3-D uses fixed starts followed by signed radii and prior innovations, with A/B construction, a separate C bank and 4, 8, 16, 40 and 80 prefixes. Search exploits exact separability. At the four distinct T17 observations two local peaks per coordinate were recovered and replayed, with no C-only peak. Example roots for y=0.12 are 0.004623 and 0.117602. Coordinate modes recombine under a normalized product proposal. Their optimizer frequencies never enter the target mass. T15 is exactly quadratic. Scale-dependent Gaussian centres are the conditional quadratic solutions and undergo scalar replay.

N4-0 uses this separable N3-S3 analogue, including all normal and Student terms. For T16/T18 it chooses a shared anchor or one of five conditional-percentile locations, then samples the actual z independently under the normalized log-scale reference. N4-1 uses direct Gaussian importance sampling. N4-2 and N4-3 use centered and fully transformed whole-vector SMC. N4-4 uses reference-reversible blocks and corrected independence switches after resampling. N4-5 uses independent AIS paths with 12 fixed squared-fraction temperatures and alternating block and switch moves. Blocks update independent reference innovations with correlation sqrt(1−0.7²), optionally refreshing the scale. The switch law is a full-support product mixture for B1 and an equal mixture over four conditional scale intervals with fitted local centres for the scale fixtures. Its correction uses log h/q₀ at both endpoints. The estimator never receives a known regional probability for proposal selection.

Adaptive bridges use the largest available step targeting conditional ESS of 80%. Evidence uses old states. Systematic resampling occurs below 50% ESS at intermediate steps. Terminal weights remain unresampled. RUN records seed, evidence, terminal weights diagnostics, surviving founders, inverse concentration of terminal founder mass, resampling, acceptance, move counts and CPU by operation. PATH preserves each temperature, log increment, conditional ESS, pre-reset ESS, maximum weight and reset indicator. Hashes cover terminal states, log weights and genealogy. These ancestor diagnostics quantify concentration and cannot measure independent information exactly.

Fresh four-stream runs are used at every dose, including interacting populations. Eligibility checks each stream's terminal ESS and inverse founder concentration against max(100,0.05N), maximum terminal weight against 0.01 and ESS of weight times responsibility against 50 for components estimated or known at mass ≥1%. Pre-reset values are separate diagnostics. Pooled summaries combine the four unnormalized estimates before CDF inversion. GATE records change, spread, independent discrepancy and reference discrepancy for log evidence, mass, mean, positive probability, endpoints, material reversals and rank. The integrated scalar log gate is 0.005. All original output thresholds apply. Average ranks are used for ties. The last two arms check each other, and the first four use the independently initialized AIS comparison. First-dose results never qualify a method.

## Matched samples and cost

Eligible stream counts out of 60 per arm and dose are below. A stream can meet weight diagnostics while failing evidence, distributions or mode coverage. Cost is the sum of standalone cumulative CPU seconds to the matched 4,096 checkpoint over the 15 cases. This includes each arm's share priced as standalone setup, all three doses and summary work. Actual setup was reused physically. Reference checks are outside the individual checkpoints. Whole process time and scans govern the actual ledger charge.

| Arm | 256 | 1,024 | 4,096 | CPU s |
|---|---:|---:|---:|---:|
| 0, structured importance | 16 | 16 | 24 | 3.388 |
| 1, non-centered importance | 16 | 28 | 32 | 2.584 |
| 2, centered SMC | 16 | 16 | 17 | 3.138 |
| 3, non-centered SMC | 16 | 29 | 32 | 2.598 |
| 4, block SMC | 16 | 32 | 34 | 2.658 |
| 5, AIS | 16 | 30 | 38 | 6.302 |

MATCH uses each case's N4-4 cumulative cost through 4,096 as the common budget. For T17 with 12 residuals this was 0.425 CPU seconds. Affordable checkpoints in arm order were 1,024, 4,096, 4,096, 4,096, 4,096 and 256. N4-0 reached 4,096 in 0.427 seconds, too close to the cutoff for a robust price ranking. No extrapolation or estimate of full-study affordability is justified.

## Mechanisms

**T15.** With 128 dimensions, arm 4 had exact evidence and ESS 4,096 in every stream. Even then the largest pooled endpoint discrepancy from truth was 0.06536, within-estimator spread was 0.20185, and the largest mean error was 0.02020. The empirical CDF at the allowed dose remained too noisy.

**T16.** At 32 residuals the centered SMC median terminal ESS was 3,479 while the smallest effective founder count was 3.29. Absolute log discrepancy was 0.87843. Full non-centering made the reference coincide with the normalized target. Arm 4 returned the correct constant and 4,096 effective founders, but the endpoint error was 0.46555. At 256 on the four-dimensional funnel the centered 2/5/10 move experiment had maximum one reset per stream and absolute pooled log errors 0.6805, 0.5260 and 0.5015. The partial chart gave 0.1613 with only 8.10 effective founders in its worst stream. Fully transformed SMC needed no reset and therefore performed no post-reset moves. Those comparisons measure independent random variation.

**T17.** All 16, 256 and 4,096 allocations were enumerated. Individual labels with mass ≥1% numbered 10, 20 and 8. The pooled complementary masses were 0.04182445, 0.37928381 and 0.84999741. In the 12-residual case the four repeated broad probabilities are 0.10251722, 0.23319697, 0.48488431 and 0.77206933. ALLOCATION_ORDER gives the marginal, pair, named allocation and other-mass order. The aggregate other mass was scored explicitly. REGIONAL gives mass, effective size, the first-residual conditional distribution and the change after dropping each label or group. Soft prior-component responsibilities conditional on the sampled residuals preserve the full B1 target.

| 12-residual estimate at 4,096 | Log evidence | Other mass | Largest endpoint error |
|---|---:|---:|---:|
| Exact | −20.465698 | 0.849997 | — |
| N4-0 | −20.461689 | 0.840549 | 0.003678 |
| N4-4 | −27.786181 | 0.999999 | 0.241111 |
| N4-5 | −27.844135 | 0.924910 | 0.010988 |

The N4-0 pooled point estimate looked accurate, but its log spread 0.006799 and mass spread 0.027311 exceeded the limits. Individual component ESS, rank and independent checks also failed. In N4-4 the first two streams had no resets and no switches. The third and fourth accepted only 1 and 2 of 4,096 independence proposals respectively. The fourth retained 3,755 distinct founders but inverse founder concentration was only 14.59. In the 256-particle four-residual screen, all three block move budgets had zero resets. A well-behaved conditional ESS among particles already in one basin does not reveal how much mass they missed. The AIS terminal switch can improve observables after the last evidence increment without repairing the lost path weight.

**T18.** The first scale-region mass estimates below are percentages. Exact probabilities enter scoring and target evaluation only.

| True | N4-4 | N4-5 |
|---:|---:|---:|
| 0.1 | 0.0257 | 0.1085 |
| 1 | 1.4214 | 0.8921 |
| 5 | 2.1773 | 5.0004 |
| 10 | 6.8889 | 9.8418 |
| 25 | 14.7439 | 24.5983 |

At 1% the pooled rare-region ESS was 16.97 for N4-4 and 85.26 for N4-5. Both had zero eligible individual streams. At 25% the N4-5 conditional first-coordinate mean was 2.984 and dropping the region moved the pooled mean by −0.7364 and the upper endpoint by −2.2718. The absolute pooled log discrepancy still exceeded 0.005. A good point estimate of one region does not clear the joint checks.

**Transfer.** The six additional probes were the original quartic and broad Gaussian, T8, and the difficult T11, T12 and T13 scalar targets. Zero of 36 case-by-arm pairs cleared the 4,096 gate. These targeted transfers supplement the separately retained T1–T14 regression results. T8 is diagnostic. The bank had both centres. Arm 4 took no reset, retained ESS 4,096, lost the remote 3% and missed the upper endpoint by about 7.47. AIS recovered more terminal remote mass but still missed log evidence by 0.030459. This separates successful optimization from successful weight transport.

## Supplemental implementation checks

[denseChecks1](../log/N4_20261216/denseChecks1/run.log) recomputed physical target and reference log ratios at displaced points in each chart and compared the full independence Metropolis ratio to the reduced expression. The largest scaled level gap was 8.78 × 10⁻¹⁴ or less, and the largest absolute log acceptance-ratio gap was below 5.69 × 10⁻¹⁴. Scalar B1 switch densities integrated to one within 10⁻⁸. This is an implementation check sharing the frozen proposal evaluator. It used 1.947558 R CPU seconds, 2.133 seconds elapsed and 183,255,040 bytes peak RSS plus separately charged scans.

LABELREF gives exact T17 allocation-conditional first-residual means, variances, positive probabilities, equal-tail endpoints and movements when excluded. Every named allocation and the aggregated remainder uses the same index as REGIONAL in the estimator output. In the 12-residual case the aggregated remainder has mean 0.018243 and interval [−0.014140,0.157987]. Excluding this group shifts the upper endpoint by −0.128116. The corresponding T18 conditional normal interval in the small region is [1.040036,4.959964]. At 25% its exact removal shifts the mean by −0.75 and the upper endpoint by −2.321746. Conditional summaries diagnose the mechanism separately from the joint qualification checks. New reserved cases have not entered this development analysis.

## Sealed validation, 16 December 2026

**Zero of 24 new held case-by-arm comparisons qualified.** Before opening the four validation cases I verified all entries in [holdout.sha256](../log/N4_20261216/holdout.sha256) and [algorithms.sha256](../log/N4_20261216/algorithms.sha256). I used the [frozen protocol](../log/N4_20261216/holdout.md) and [sole recorded invocation](../log/N4_20261216/denseHeld1/invocation.txt). Both scans and the [validation run](../log/N4_20261216/denseHeld1/run.log) exited zero with the [sealed sources](../log/N4_20261216/denseHeld1/code.sha256). The scans charged 4.842302 and 0.292218 CPU seconds. R used 5.282092 CPU seconds, 5.485 seconds elapsed and 546,226,176 bytes peak RSS. There was no retry or retuning.

At 4,096 the eligible stream counts out of 16 per arm were 7, 8, 4, 8, 8 and 9 in arm order. Each row had a failed mandatory gate and all 24 larger checkpoints remain unrun. The table shows absolute pooled errors against the reserved reference, taking maxima across the scored endpoints for each case. These are only part of the acceptance criteria.

| Case | N4-4 log evidence | N4-5 log evidence | N4-4 endpoint | N4-5 endpoint |
|---|---:|---:|---:|---:|
| T15, 48 coordinates | 0 | <10⁻¹⁴ | 0.04983 | 0.05461 |
| T16, 20 residuals | 0 | <10⁻¹⁴ | 0.40677 | 0.24230 |
| T17, 6 residuals | 1.80386 | 2.11693 | 0.05714 | 0.01710 |
| T18, 7.5% rare mass | 0.02810 | 0.01068 | 0.91485 | 0.35101 |

In T15 and T16 both priority arms retained ESS 4,096 in every stream, yet failed the required endpoint precision. For T17 enumeration gave log evidence −10.28284888. Of 64 allocations, 20 individually reached 1% and the others jointly carried 0.129589 probability. Both priority arms had zero eligible streams. N4-0's pooled log error was just 0.000885, but only three streams were eligible and the rank check failed. For T18 arm 4 estimated the rare mass at 4.0246%, arm 5 at 7.6216%. Only one of the four AIS streams was eligible, and even its pooled log discrepancy exceeded 0.005. The 4,096 block-SMC CPU budgets for T15 through T18 were 0.230, 0.106, 0.408 and 0.061 seconds. Within these ceilings the corresponding AIS checkpoints were 1,024, 256, 1,024 and 1,024. These short synthetic timings establish no empirical cost or qualification. This one-time validation is exhausted.
