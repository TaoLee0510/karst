# O-L1d-N5 | Precision of artificial fitness estimates

**The conditional CDF is accurate on the verified slices. No sparse combination qualified.** The 42 case-by-arm comparisons all exceeded the between-stream limits for log evidence and endpoints at 4,096 per stream. The best observed ranges were .03465 versus .005 for log evidence and .01516 versus .01/day for the endpoints. Both minima occurred on 32 control, arm 3. The reported endpoints are the .025 and .975 quantiles of major-count-centered relative fitness.

## Estimator and control design

At fixed other coordinates the conditional form is fᵢ = (1 − wᵢ)(2pᵢᵢ − 1) exp(gᵢ) − C₋ᵢ, where wᵢ is the original major weight. C₋ᵢ uses all other weighted contributions. We use the correct tail for the sign of the slope and an atom at zero slope. For each observed state we average conditional distribution functions with the same particle weights before inversion. Conditional variances use within and between terms when moments exist. We use the complete physical single-coordinate density with depth eliminated and B1 branches integrated separately. See the [derivation](../design/D1d_N5.md), [integrator](../R/kn_n5_cond.cpp) and [weighted combination](../R/kn_n5_cdf.R).

On a nonquadratic B1 control the local Gaussian upper endpoint was .025924 versus .275557 from both the full integral and separated branches. Keep Q2-A as a diagnostic. The full and split numerical evaluations were checked at the two original scale limits and interior values. The largest checked discrepancy over [21 comparisons](../log/N5_20261216/qcheck4/run.log) on 64 conditioning vectors each was 6.47 × 10⁻⁹. An [independent reference](../log/N5_20261216/num_review.md) gave 1.061 × 10⁻⁹ maximum scaled discrepancy on six native conditional slices. These results apply to those slices. Truncation, interpolation and outer support remain separate concerns.

The seven T10 comparisons use three observed fitness coordinates, even when the latent domain has 12 or 32 states. Four independent streams per population use N = 256, 1,024 and 4,096. A failed necessary gate at 4,096 blocks continuation to 16,384. Arms 0 and 1 use the original N4-4 transitions. Arms 2 and 3 add mandatory checkpoints with two single-site moves in B1. The even member of each pair uses empirical endpoints and the odd member integrates the conditional CDF on exactly the same draws. Arm 4 adds the related pair and bank moves to the checkpoint schedule. Arm 5 is independently seeded fixed-schedule AIS with the full move set. Both 4 and 5 use conditional endpoints. Non-B1 arms omit label moves. The extra sparse non-B1 schedules remain independent draws.

[Population hashes](../log/N5_20261216/final/population.tsv) cover the 84 sets of four streams. All 84 individual arm 0 streams reproduced the original N4-4 numerical summaries to 1e−7 on defined quantities. [The audit code](../log/N5_20261216/summary.py) checks matched seeds, weights, scale regions, ancestry summaries, evidence-weighted pooling, intermediate normalizing increments and pre-resampling records. It compares arms 0–4 to 5 and 5 to 4. No comparison across two estimators sharing draws is used as independent agreement.

## Endpoint changes at equal particle count

For each of six endpoints, take the sample SD across four streams, then the root mean square across endpoints. Reduction = 1 − conditional RMS SD / empirical RMS SD. The two ranges report the largest single endpoint range among streams, in units per day. Negative reductions indicate increased variability. These sparse settings have no exact joint reference. With only four replicates the reductions are descriptive and are especially sensitive to missed regions. They differ from the actual errors against known truth on [T19–T22](REP_OL1d_N5_dense.md).

| Synthetic case | 0 → 1 range | RMS reduction | 2 → 3 range | RMS reduction |
|---|---:|---:|---:|---:|
| 12 control | .03422 → .02454 | 21.0% | .09339 → .09290 | 1.3% |
| 12 B1 | .02816 → .03987 | −9.5% | .05090 → .05133 | −1.5% |
| 32 control | .08038 → .07594 | 1.4% | .02508 → .01516 | 28.5% |
| 32 B1 | .07235 → .06475 | 22.0% | .04438 → .02858 | 27.8% |
| 12 A2 | .04552 → .03755 | 26.6% | .06456 → .07583 | −8.4% |
| 12 C1 | .07489 → .06019 | 25.3% | .21193 → .19293 | 11.1% |
| 12 D2 | .05726 → .05708 | 0.02% | .05783 → .06608 | −4.7% |

The [paired table](../log/N5_20261216/final/paired.tsv) shows 4/42 and 1/42 individual endpoints reached a 70% reduction in SD for the two pairs. None of the 14 aggregate comparisons reached 70%. Pointwise improvement cannot correct an inaccurate outer distribution.

## Joint results for arm 4

Entries under spread are worst between-stream ranges. Cross gaps compare the pooled arm 4 and 5 estimates. Weight passes require ESS ≥204.8 and maximum normalized weight ≤.01 in each stream. Component ESS is the minimum over the four streams and monitored components with estimated mass ≥.01. These include scale regions and, for B1, marginal broad/narrow components. They do not cover every joint allocation.

| Case | Weight passes /4 | Component ESS | Log spread | Mean spread | Sign spread | Endpoint spread | Cross log gap | Cross endpoint gap |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 12 control | 4 | 208.13 | .04314 | .01528 | .02522 | .06247 | .09214 | .13515 |
| 12 B1 | 3 | 9.51 | .05641 | .02365 | .03566 | .03172 | .06112 | .00963 |
| 32 control | 4 | 238.41 | .06866 | .00781 | .02077 | .02232 | .01883 | .00475 |
| 32 B1 | 2 | 1.95 | .20355 | .02053 | .05959 | .09563 | .03761 | .01550 |
| 12 A2 | 3 | 86.69 | .13310 | .01328 | .02412 | .02730 | .00695 | .04991 |
| 12 C1 | 4 | 186.76 | 2.21692 | .08973 | .26832 | .15450 | .37235 | .34997 |
| 12 D2 | 4 | 86.80 | .11963 | undefined | .07416 | .07597 | .00055 | .01403 |

All defined within-arm-4 mean rankings have ρ = 1 across streams. Rank stability coexists with substantial numerical discrepancies. In 12 C1, where all four terminal weights passed, the smallest founder ESS was 1.24. For 12 and 32 B1 the largest arm 4 between-stream spreads in marginal broad probabilities were .03225 and .03865. The corresponding pooled gaps against AIS were .01673 and .01417. See [all diagnostics](../log/N5_20261216/final/sparse.tsv) and [fixed-location challenges](REP_OL1d_N5_modes.md). Missing support is unresolved. No history average or outer evidence could qualify after these failures.

## Low-dimensional supplement

In [T20](../log/N5_20261216/final/sobol.tsv), condition on the second log rate and integrate out the first. Evaluate the remaining standard-normal integral by independent uniforms or one-dimensional Gray-code Sobol points with independent 30-bit digital shifts. Four streams use each dose. At N = 4,096 the worst absolute endpoint errors for random versus shifted points were .000396 versus .00000874, .00278 versus .000324 and .00206 versus .0000788 on the three development cases. The largest across the three at 16,384 was .00276 versus .0000711. Measured estimator times across all four doses were .420 and .437 CPU seconds. These small timings exclude setup and are sensitive to timer resolution. The low-dimensional integral is a useful control with a known Gaussian outer distribution. It does not establish that the same improvement transfers to high-dimensional B1.

## D2

In the [12-state D2 design](../log/N5_20261216/d2_review.md), the first major can directly feed every state with positive later counts. The likelihood has a strictly positive limiting value as that major's log growth increases. Its t₆ tail is polynomial while the centered growth contribution increases exponentially in magnitude. The posterior normalizes, but absolute first and second moments of all centered fitness coordinates diverge. A finite Monte Carlo mean would be misleading. The analysis suppresses means, variances and mean ranks for this case, including the N4 replay. Quantiles and sign probabilities exist and still fail the precision gates. [Nine conditional checks](../log/N5_20261216/tail2/run.log) gave omitted-probability bounds up to 5.49 × 10⁻⁹ on those slices. This conclusion about moments belongs to this construction and need not hold for every data set or prior.
