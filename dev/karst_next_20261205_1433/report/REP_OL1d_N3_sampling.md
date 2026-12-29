# O-L1d-N3 | Dense developmental sampling and combination

**Hold.** Two of 60 combination rows reached the numerical gate at their sampled proposal locations. Both represent the same easy T13 case using only a single replacement anchor on the joined branch. Neither demonstrates search coverage through the singular transition. The prespecified Z3-B, S3 and R3-D combination cleared zero of 15 rows. The separate weight screen produced one local success among 25 rows. No row qualifies a panel, a restart policy or a sparse implementation.

## Reproduction

Implementation by gpt-6.3-astra high. All measurements are from single-process guarded local synthetic runs. The linked directories include source copies, SHA-256 manifests, exact invocations, output and both guard checks. [Restart evidence](REP_OL1d_N3_restart.md) is separate. All timing entries are retained in the [ledger](../log/N3_20261215/cpu.tsv).

| Run | Purpose | R CPU seconds | R elapsed seconds | Peak R RSS, bytes | Scan CPU seconds |
|---|---|---:|---:|---:|---:|
| [denseScreen1](../log/N3_20261215/denseScreen1/run.log) | Location and weighting development | 4.824226 | 5.019 | 488882176 | 4.903398 + 0.290024 |
| [denseCombo1](../log/N3_20261215/denseCombo1/run.log) | Stopped and invalid for scoring | 17.440739 | 17.619 | 377356288 | 4.884501 + 0.305438 |
| [denseCombo2](../log/N3_20261215/denseCombo2/run.log) | Complete development combination | 14.099481 | 14.338 | 532578304 | 4.928711 + 0.283378 |

The first combination exposed two issues. At a=1 in T13, exact floating-point comparison to zero missed roundoff in the Hessian, creating apparent positive-curvature candidates. Independent coverage rejected the singular location. At a=2 the 24 to 48 node change in the variance decomposition was 1.556 × 10⁻⁷, triggering the deterministic stop. Before the second run, the singularity detector was changed to absolute gradient and curvature ≤10⁻¹² at zero. It activates the specified replacement anchor −log(2)/2 and records the rejection. The decomposition uses 48 and 96 nodes with a squared coordinate above branch birth. All targets, estimation keys, error limits and stopping rules were retained. These changes preceded reserved validation. The screen had no singular anchor. Only denseCombo2 supplies the development combination results.

## Construction and independent checks

The [sampling source](../R/kn_n3_multicenter.R) uses the [artificial model interface](../R/kn_n3_restart.R). For each location it refits from A and B, qualifies by N2 and checks adjacent locations by transport in both directions. Weak positive eigenvalues below 0.002 invoke two-sided profiling at rises 0.5, 2 and 4.5. Each width is the median of the six radius to square-root-twice-rise ratios. The design uses log scale z relative to zero, drops locations outside [−1,1] and preserves first occurrence within 10⁻⁹. Z3-A proposes log factors in order 1, 0.5, 2, 0.25, 4. Z3-B starts at the anchor and interleaves conditional percentiles 5, 95, 25, 75, 50 over discovered modes. Z3-C appends the scalar principal-axis endpoints and base-two radical inverse locations, capped at 25. There is only one scale axis.

S0 selects the first qualified centre ordered by objective at one scale. S1 retains all at that scale. S2 retains one per location and S3 retains all. The primary proposal assigns 0.8 times normalized local Laplace weights plus 0.2 times equal weights over the selected components. At each centre it mixes 90% normal and 10% t7 at the fitted scale. Validation uses equal weights and 75% normal with 25% t5. S4 separately compares equal, local and adapted primary weights. Adaptation uses 2,048 separate IID draws, numerical z integration for pilot weights, full kernel responsibilities and 20% equal defensive mass. No optimizer hit counts, known root locations, reference probabilities or marginal formulas enter proposal construction or adaptation. Each FREEZE line precedes the challenge and estimation for that candidate.

Every shifted Halton first coordinate selects its measured probability interval and rescales within it to invert the corresponding normal or Student law. Importance weights divide the exact integrated target by the complete normalized mixture, including every tail. The exact marginal uses stable log differences of Gaussian CDFs and was compared to independent 128-node scale integration on a fixed x grid. Component allocation integrates the normalized observed-H Gaussian partition over z conditional on each x, with equal-prior sensitivity. T13 retains the joined region and two post-split labels. Near branch birth use a squared scale coordinate. The allocation is checked by independent resolution refinement, with denser conditional integration for underresolved draws. These scoring labels from independent roots give no information to A, B, challenge C or adaptation.

T14 reduces analytically to x, then integrates the conditional y CDFs. A separate full-vector experiment draws fresh x and conditionally independent normals on additional randomized Halton axes. It evaluates the complete joint target and proposal including every conditional normalizer and checks their cancellation in each log weight. It retains the realized y variation for means, positive probabilities and empirical intervals. The normal reference CDFs are integrated over x independently. All true y means tie. Spearman uses average ranks where defined. The rank among y alone is undefined and the full vector including x has a defined rank. Small departures from the tie can therefore also fail the full-vector rank test. Endpoint and other errors remain visible separately.

MOMENTS independently integrates x and z at common conditional labels and checks the four variance terms against the direct central moment. The largest resolution change was 1.48 × 10⁻¹³ or less in the development cases. History variance is zero. For intermediate T12 the within-mode, between-mode and scale terms are 0.9808, 2.3668 and 0.0003, totaling 3.3479. In difficult T13 the joined, left and right probabilities are 0.125, 0.4375 and 0.4375. The corresponding x variance has within-mode 1.073464, between-mode 21.259869 and negligible scale variance, totaling 22.333333. These decompositions concern x. No general high-dimensional covariance identity follows from T14.

## Screening and combination outcomes

The focused screen used R3-D at 40 starts per bank. For T11 intermediate it tested the available prefixes 1 and 3 under A, 1, 3 and 5 under B, and 1, 3, 7, 13 and 25 under C. All ten failed mandatory checks at 4,096. All four intermediate targets also used the three S4 variants with B and up to seven locations, counting both T14 observables separately. Of the 15 rows, only T12 intermediate equal weighting passed. At 16,384 its largest endpoint discrepancy was 0.001342 and pooled endpoint error against reference was 0.000748. Other combinations of ladders, settings and S4 variants remain unrun. No screen result replaced a prespecified combination.

In denseCombo2 the first bit turns on Z3-B with up to seven locations. The second turns on R3-D and all same-location modes. The original bank is R3-0. Both use 80 starts per bank. A row counts one case and one observable method. T14 contributes two rows per case, reduced and full. Four streams in each of two estimators have nested doses 256, 1,024, 4,096 and 16,384. The first dose is diagnostic. A mandatory failure at 4,096 precludes two successful steps through the cap, so 58 rows stopped there. All rows reached the common draw comparison at 4,096. Largest weight ≤0.01, stream ESS ≥max(100,0.05n) and soft component ESS ≥50 at mass ≥1% must hold in every stream. Changes, spreads, independent discrepancies and reference errors must satisfy the original 0.005 inner log gate and 0.01 per reported mass, sign, mean and endpoint, with no material sign reversal and defined Spearman ≥0.99. Known mode losses remain disqualifying at a searched location.

| Case and observable | 00 | 10 | 01 | 11 |
|---|---:|---:|---:|---:|
| T11 easy / intermediate / difficult | 8 / 4 / 0 | 8 / 8 / 0 | 8 / 4 / 0 | 8 / 8 / 0 |
| T12 easy / intermediate / difficult | 0 / 0 / 0 | 0 / 0 / 0 | 8 / 8 / 8 | 8 / 8 / 8 |
| T13 easy / intermediate / difficult | 8 / 0 / 0 | 8 / 5 / 0 | 8 / 8 / 0 | 8 / 8 / 5 |
| T14 reduced easy / intermediate / difficult | 8 / 4 / 0 | 8 / 8 / 0 | 8 / 4 / 0 | 8 / 8 / 0 |
| T14 full easy / intermediate / difficult | 8 / 4 / 0 | 8 / 8 / 0 | 8 / 4 / 0 | 8 / 8 / 0 |
| Numerical passes through cap out of 15 rows | 1 | 0 | 1 | 0 |

The first five rows give eligible streams out of eight at 4,096. At T13 easy the passing single-anchor rows had worst final endpoint discrepancies 0.002166 and 0.002683. Their search observed only the joined branch. The independent scoring partition includes the split branches. They cannot certify complete discovery.

* T11 intermediate had worst endpoint discrepancies 0.7171, 0.0782, 0.2480 and 0.0893 in bit order 00, 10, 01 and 11. The B locations for 11 were 0, ±0.544395 and ±0.224122. In the difficult setting none of the four variants had an eligible stream.
* For intermediate T12, expanded search restored eight eligible streams. The 11 pooled endpoint error was only 0.002654, while the maximum discrepancy was 0.017351, failing stability. Under 10 the original bank missed the 3% peak at z=0 and 0.9, even though it found it at other scales. Under 00 the peak was also missed at zero.
* In intermediate T13 the 11 endpoint discrepancy was 0.048986 despite pooled error 0.005043. Bidirectional transport flags changes across the split. The separate joined and split partitions preserve that distinction.
* For intermediate T14 under 11 the maximum endpoint discrepancy was 0.08113 for conditional CDFs and 0.23008 for full draws. Both failed. No higher-dimensional result is inferred from exact cancellation.

## Matched costs and evidence limits

For a separate CPU comparison each case and observable uses its measured 00 cost through 4,096 as the common ceiling. MATCHCPU records the largest completed checkpoint inside that budget or none. This comparison reuses measured checkpoints. It does not interpolate or credit an unfinished dose. For intermediate T12 the ceiling was 0.152 CPU seconds. The affordable checkpoints were 4,096, none, 4,096 and 256. Actual costs through 4,096 were 0.152, 0.286, 0.144 and 0.266 seconds. The more expensive arm cannot claim the same precision at the cheaper budget.

Each standalone timing includes searches, refitting, density evaluation, pilot where applicable, challenge, summaries and both estimators. T14 setup is shared physically but counted in each standalone comparison. Reference generation, verification and process overhead enter the process totals. Digest serialization after the final checkpoint is outside the checkpoint timing. Short timings are sensitive to compilation, scheduling and timer resolution. Retain the stopped run and all scans in the ledger. No full-study cost or speed claim follows from these dense measurements.

STREAMKEY and FREEZE specify replay seeds and component arrays. STREAM and POOL contain log evidence, masses and observed summaries. GATE reports all eligible counts and seven-field vectors in order log evidence, mass, mean, positive probability, endpoint, reversal and rank failure, for change, primary spread, validation spread, estimator discrepancy and reference discrepancy. WEIGHTHASH checks the full draw objects without trimming. After the freeze, the [reserved evaluation](../log/N3_20261215/reserved/run.log) passed 0/20 numerical comparisons. No P1 activity.


## Reserved artificial results

The [source freeze](../log/N3_20261215/holdout.sha256) preceded [verification of all pins](../log/N3_20261215/reserved_seal.log) and a single reserved evaluation. The four cases are distinct from the 12 development cases. T14 contributes reduced and full-joint estimators. Thus there are five outputs per strategy, not 20 independent datasets. The 40-start R3-D A/B union found all expected modes at 12/12 regular challenge locations versus 9/12 for R3-0. The original union reached 12/12 at 80. No 11 output qualified. The case-level [checkpoint table](../log/N3_20261215/final/reserved.tsv) uses locations as a configured cap. Actual distinct locations come from the FREEZE vectors.

| Arm 11 output | Distinct locations | Eligible streams at 4,096 | Worst endpoint discrepancy in fixture units |
|---|---:|---:|---:|
| T11 | 5 | 4/8 | 0.53018 |
| T12 | 7 | 8/8 | 0.02514 |
| T13 | 6 | 8/8 | 0.49539 |
| T14 conditional | 5 | 4/8 | 1.00057 |
| T14 full | 5 | 4/8 | 2.80527 |

All five exceed 0.01. Even T12, with pooled endpoint error near 0.0034, failed the maximum over all comparisons. All six T13 proposal locations were above z = −2/3. These locations did not span the transition. The separate restart experiment at −0.75, 0 and 0.75 tests another grid and cannot clear that coverage gap. There was no retuning after scoring.
