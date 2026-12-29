# O-L1d-N2R | P0-R4 dense error attribution

**No numerical release.** In the [combined guarded run](../log/N2R_20261215/sample_v1/run.log), all deterministic checks passed. Of 144 raw and 24 conditional evaluations, 53 raw and 9 conditional rows passed all gates. Each row is one case, proposal and sampling rule with two independent estimators. Q1 reuses the same simulated coordinates. These counts do not represent independent experiments or empirical coverage. [Proposal details and joint ten-case totals](REP_OL1d_N2R_sampling.md) include cost, checksums and replay instructions. Implementation used gpt-6.3-astra high.

## E1 and E2

Independent importance draws, nested Latin stratification and independently shifted Halton with bases 2 and 3 used four independent streams per estimator. For Latin sampling, each doubling fills the empty dyadic children in random order per axis. Prefixes of size 256, 1,024, 4,096 and 16,384 share their initial draws. The first prefix is diagnostic. Q0 is the pooled weighted empirical left inverse under IID. Q2 uses the same operation under stratification or randomized quasi-Monte Carlo. Q1 inverts the sum of conditional normal CDFs after exact integration over the second coordinate. All three use pooled numerators and normalizers within each estimator. The test includes a discrete left-inverse control.

The log contains a tab-separated case table followed by three summaries for all, original and added cases. STREAM indices 1–4 are primary and 5–8 validation. Each POOL records log evidence, common masses, means, variances, positive probabilities and lower and upper endpoints, followed by equal-prior and overlap sensitivities where applicable. Each GATE reports the number of eligible streams, streaks and five seven-field vectors for change, primary spread, validation spread, estimator discrepancy and discrepancy from independent reference. Each vector gives log evidence, mass, mean, positive probability, endpoints, material reversals and rank failure.

Require every stream ESS ≥ max(100,0.05n), largest normalized weight ≤ 0.01 and soft component ESS ≥ 50 for masses ≥ 0.01 by estimated or reference allocation. Require two consecutive refinements through the cap with absolute log discrepancy ≤ 0.005 for this inner test, every mass, mean, sign probability and endpoint discrepancy ≤ 0.01, zero opposite signs separated by more than 0.01 and Spearman ≥ 0.99 where defined. All four stream spreads, separate estimator comparisons and pooled reference checks enter the decision. Ranks compare the two state means only, excluding their contrast. Scalar ranks and a constant reference are undefined. Two unequal numerical means can still switch order between streams even when the true states tie. This retained rank check accounts for the rotated B/C randomized Q1 failures.

| Rule and interval | M2-0 | M2-A | M2-B | M2-C | Denominator per arm |
|---|---:|---:|---:|---:|---:|
| IID Q0 | 0 | 0 | 0 | 0 | 12 |
| Stratified Q2 | 6 | 7 | 5 | 5 | 12 |
| Randomized Q2 | 8 | 8 | 6 | 8 | 12 |
| IID Q1 | 0 | 0 | 0 | 0 | 2 |
| Stratified Q1 | 1 | 1 | 1 | 1 | 2 |
| Randomized Q1 | 1 | 2 | 1 | 1 | 2 |

For randomized M2-A the evidence, mass and positive-probability streaks passed all 12 raw cases. Mean passed 11 and endpoints passed eight. At the cap the worst Gaussian endpoint discrepancy across the five comparisons fell from 0.014064 with Q2 to 0.000551 with Q1. Rotated fell from 0.016283 to 0.000000605. Conditional integration removes noise in a direction with a verified Gaussian law. It cannot correct poor overlap on the retained axis. Both rotated M2-0 variants had zero eligible streams at the final dose.

* **Overlap11, E2 and E7.** For randomized A, endpoint movement from 1,024 to 4,096 was 0.018537, exceeding 0.01. The final step had worst endpoint discrepancy 0.001944 and pooled error versus truth 0.000366. Only one stable step remained. The stratified A result passed separately.
* **Weak Gaussian, E1, E2 and E7.** Curvature 10⁻⁷ correctly implies SD 3162.28 and endpoints ±6197.95. The absolute tolerance corresponds to roughly 0.00000316 SD. At the cap randomized A retained eight eligible streams with worst log discrepancy 0.00000853, mean discrepancy 0.1311 and endpoint discrepancy 3.4833. The larger pooled endpoint error against reference was 1.0661. Every empirical variant failed. This one-dimensional case has no second coordinate for Q1. Integrating the sole variable by independent quadrature is a useful reference. Substituting the known Gaussian CDF would bypass the sampling test. No such substitution or tolerance rescaling was made.

## E3 and missed support

T8 has independently checked mean 0.3, variance 3.8908, positive probability 0.515 and endpoints −1.946903 and 9.419547. Separate quadrature over a symmetric grid split every two units from −16 to 16 plus tails gives common soft allocation 0.97 and 0.03 to displayed precision. This agreement with the generating weights is fixture-specific.

Both blind banks and the deliberate narrow search on [−2,2] missed the second mode at **every** prefix 4, 8, 16, 40 and 80. A separate uniform bank on [−16,16] missed it at 4, recovered it by 8 and retained it at 16, 40 and 80. Relative to the wider union the single-peak M1 log gap was 0.0304592. Its mean was lower by 0.3, positive probability lower by 0.015 and upper endpoint lower by 7.45958. M1 therefore showed no material sign reversal from a zero mean, and scalar rank was undefined.

The E3 diagnostic sampled each bank with four fresh 16,384-point randomized primary streams and the unchanged full target. This is separate from the two-estimator, four-dose qualification of the full union. Selected 80-start stream 1 results follow.

| Bank | Total ESS | Remote ESS | Remote soft mass | Absolute log error | Maximum endpoint error |
|---|---:|---:|---:|---:|---:|
| A | 16365.91 | 1.00 | 0.00000519 | 0.030458 | 7.45970 |
| B | 16365.66 | 1.00 | 0.00012472 | 0.030339 | 7.45733 |
| Planted omission | 16365.74 | 1.00 | 2.37 × 10⁻¹⁰ | 0.030464 | 7.45903 |
| Wide | 15135.10 | 2030.24 | 0.03001204 | 0.0000134 | 0.00163 |

The planted stream's maximum normalized weight was 0.00006145. Two of the four planted 80-start streams also crossed to negative means with material movement. The remote component diagnosis required the wider common partition. A blind search alone could miss both the mode and that warning. In the union test randomized A passed T8 with final maximum endpoint discrepancy 0.001746 and endpoint error versus reference 0.000734. Discovery failure remains separate from conditional integration success.

E4 scale and E5 history checks belong to the separate integration study. No E6 deterministic failure occurred here. E7 retains every failed stochastic row, even if another arm passed the same target. No conclusion about sparse target support, empirical missed modes or risk-policy performance follows.
