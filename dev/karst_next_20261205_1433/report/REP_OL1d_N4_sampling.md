# O-L1d-N4 | Sparse artificial sampling

## S1–S4 and reproducibility

[Mathematical target](../design/D1d_N4.md) · [Sparse protocol](../log/N4_20261216/sparse_protocol.md) · [Physical density](../R/kn_n4_level.cpp) · [Transforms](../R/kn_n4_sparse.R) · [Sampler](../R/kn_n4_smc.R)

T10 is a synthetic short-history test with initial/later totals 100/101 and two major states. Each of the 7 pricing cases has only three observed states for fitness comparisons. There are 32 or 82 free latent entries after analytical depth elimination at 12 or 32 states, plus three free log scales. Keep the original fixed history of each case. No new H0/H1/H2 comparison was run. These single-history tests cannot certify history probabilities. The old controls and failure records remain in force.

The [legacy regression check](../log/N4_20261216/final/regression.tsv) matched 6,786 nonempty records in five replays after removing timing fields and cost-only rows. The 11 T10 identity fixtures include large dimensions only for algebra. Earlier reserved settings are now regression data. Every sparse density was tested at three powers (0, 0.5, 1) with nine joint positions per power including both box edges. [The 189 comparisons](../log/N4_20261216/levels/run.log) passed inverse, determinant, level and depth checks within 10⁻⁷. Independent recomputation used another 84 chart tests and direct full-level and Gaussian calculations. See [independent review](../log/N4_20261216/num_review.md).

The sparse reference uses a Gaussian from the depth Schur complement at the fitted anchor, together with independently truncated log-scale priors. Apply the correct change of variables to the exact physical target, including the B1 mixture, C1 native quadrature and other residual families. The target retains all prior normalizers and original bounds. The reference truncation normalization is separate. Center observed-state relative fitness using the original major-state counts on each draw.

On the [12-state screen](../log/N4_20261216/final/screen.tsv) the log discrepancy at 1,024 under powers 0, 0.5 and 1 was 1.204, 0.699 and 0.110 for control, and 1.706, 0.435 and 0.466 for B1. The screen statistic takes the maximum of four-stream spread and change from the preceding dose. Block SMC with 2, 5 and 10 post-reset moves yielded B1 endpoint discrepancies of 0.146, 0.060 and 0.065/day. None passed. Keep the predeclared five moves for the sparse comparison. Partial noncentering did not yield a consistently accurate solution.

For N4-2/3 use a whole-Gaussian reference move with scale refresh. For N4-4 use exact Gaussian block-conditional reference updates of the latent g block at fixed trend, trend coefficients at fixed g, and log abundances, then scales and a corrected jump. Consequently coefficient updates can also change physical residuals. Apply the full target correction throughout. For SMC adapt increments to conditional ESS 0.8N, resample when ordinary ESS falls below 0.5N before the terminal step and keep every evidence increment. N4-5 uses 32 fixed cubic temperature steps and one move per step with no resampling. The dense analogue uses its own frozen protocol. The archived [meters](../log/N4_20261216/final/meters.tsv) give all pre-reset extremes, construction-independent counts and timings. The [bridge check](../log/N4_20261216/summary.py) reconciles all 692 exploratory, main, stratified and fixed-triplet sparse paths, with 420 in the main new-arm panel. The main runs had no observed band of at least 1% disappear on a single reset. Missing modes can remain inside a well-represented band.

## Matched dose at 4,096

N4-0 is frozen N3 S3 with equal center weights and integrated scales. The [four-stream replay](../R/tests/kn_n4_reprice.R) matches all 84 individual summaries and all 21 pooled estimates through 4,096 including evidence, ESS, weights, fitness and signs. One auxiliary integration-error maximum was historically taken over all eight streams, even on the first four-stream pool. Nine pooled diagnostic entries decrease when limited to four streams. All stay within tolerance. N4-0 has no recorded regional draws in this export. Never interpret its missing regional fields as zero.

The [full table](../log/N4_20261216/final/sparse.tsv) reports 126 rows, with 42 case-by-arm rows at each of 256, 1,024 and 4,096. Each estimator has four streams. Fresh SMC populations are independent between sizes. The original N3 direct streams accumulate draws. For pooled estimates, combine unnormalized weights across streams before CDF inversion. For cross-checks use N4-5 as the comparator for 0–4 and N4-4 for 5. The last comparison therefore repeats 4 versus 5 in the opposite direction. No sparse truth is known.

| Arm | Terminal ESS and top weight pass /28 | Log range failures /7 | Mean range failures /7 | Sign range failures /7 | 95% endpoint range failures /7 | Cross log failures /7 | Cross endpoint failures /7 |
|---|---:|---:|---:|---:|---:|---:|---:|
| 0 N3 S3 | 0 | 7 | 7 | 7 | 7 | 7 | 7 |
| 1 Non-centered IS | 1 | 7 | 6 | 7 | 7 | 7 | 7 |
| 2 Centered SMC | 28 | 7 | 7 | 7 | 7 | 7 | 7 |
| 3 Non-centered SMC | 27 | 7 | 5 | 6 | 7 | 6 | 6 |
| 4 Block SMC with M3 | 26 | 7 | 4 | 7 | 7 | 7 | 7 |
| 5 Independent AIS with M3 | 1 | 7 | 7 | 6 | 7 | 7 | 7 |

The terminal screen requires ESS ≥204.8 and maximum normalized weight ≤0.01. Founder concentration, component ESS, coverage, independent agreement and repeated precision are additional checks. The best log range was 0.03461 against 0.005. The best endpoint range was 0.01663/day against 0.01/day. **All 42 rows fail both necessary conditions independently.** These two failures alone block the candidate. Even perfect additional diagnostics could not qualify any row. Missing coverage remains unresolved. All cross-arm pooled ranks had Spearman 1 and zero material sign flips (opposite signs more than 0.01/day apart). Even with this ordering, interval and positive-probability errors can be substantial.

### Priority comparison

| Case | N4-4 min founder ESS | N4-4 log range | N4-4 endpoint range/day | 4 vs 5 log gap | Mean gap/day | Sign gap | Endpoint gap/day |
|---|---:|---:|---:|---:|---:|---:|---:|
| 12 control | 94.2 | 0.13333 | 0.03422 | 0.02310 | 0.01873 | 0.01431 | 0.04560 |
| 12 B1 | 232.5 | 0.12309 | 0.02816 | 0.00725 | 0.00570 | 0.00293 | 0.01444 |
| 32 control | 333.8 | 0.12173 | 0.08038 | 0.00832 | 0.00295 | 0.00969 | 0.01266 |
| 32 B1 | 12.5 | 0.51215 | 0.07235 | 0.00890 | 0.01344 | 0.00102 | 0.02082 |
| 12 A2 | 289.7 | 0.09083 | 0.04552 | 0.02212 | 0.00916 | 0.00540 | 0.02837 |
| 12 C1 | 12.0 | 0.26730 | 0.07489 | 0.12458 | 0.00733 | 0.01798 | 0.01463 |
| 12 D2 | 71.7 | 0.30859 | 0.05726 | 0.16561 | 0.00496 | 0.02720 | 0.01105 |

Founder ESS is the inverse sum of squared terminal mass by initial ancestor. It measures genealogical concentration only. In 32 B1 block SMC, all four streams meet the two terminal weight criteria, yet the weakest founder ESS is 12.49. For that setting the worst pre-terminal or terminal weight is 0.01269. Reweighting or resampling cannot count descendants as fresh independent experiments. Four-stream Monte Carlo standard errors in the table are descriptive standard deviations divided by two. Common blind spots can leave both that estimate and independent agreement overoptimistic.

No unchanged sparse candidate could obtain two consecutive passes with only 16,384 remaining. All 42 higher doses and the 72/325 joint combinations were withheld under the plan. See [small-scale diagnostics](REP_OL1d_N4_modes.md) and [cost accounting](REP_OL1d_N4_budget.md).
