# O-L1d-N2R | Conditional integration and numerical precision

**Conditional scale integration is accurate on the checked targets. Sampling the resulting latent distribution remains unresolved.** These are different questions. The direct conditional checks use fixed latent vectors. They do not validate the normalization of a distribution over those vectors.

[Design](../design/D1d_N2R.md) · [Scalar code](../R/kn_n2r_scales.R) · [Sparse code](../R/kn_n2r_cost.R) · [Shared samples](../R/kn_n2r_sparse.R) · [Independent checks](../log/N2R_20261215/num_review.md)

## R1 conditional identity

The three free log scales use the original interval [log 0.0001, log 0.5]. At fixed latent vector and history, terms involving log scales 1 and 2 are Gaussian coefficient factors with counts and sums of squares as sufficient statistics. The third free factor, log scale 4, uses the residuals g − Xb with the exact selected family. Each free factor includes its normal log-scale prior. The fixed third prior at log 0.01 and any fixed-scale coefficients stay in the invariant factor. The integration measure is in log scales, with no additional scale Jacobian or box renormalization.

For a fixed latent draw and fixed reference scales, subtract each free group's log factor from the joint log density, then add that group's log integral. The product of conditional normalizers is valid only when the factorization holds. An optimum over log scales, a single-mode Laplace curve, and a conditional mode assignment still need separate calculations. H0, H1 and H2 keep their original meanings. The integrated target does not substitute for these missing analyses.

## T6 | A necessary negative control

The fixed-x mixed derivative in the log density is −4/9 across two scales. The rectangular test returned −0.444444444444. Independent scalar integration at fixed x would therefore be wrong here. Integrating x first gives a Gaussian sum with box constraints. To evaluate its CDF, combine the first two normal coordinates through their sum and conditional difference, split at the change in allowable difference, integrate over the third coordinate, combine the unnormalized history masses and CDF numerators, then invert.

This uses the available analytical structure of this particular fixture, including the sum-and-difference identity from the old N2 control. It tests changing integration order, with limited relevance to general coupled models. The original generic Z2 failure stays recorded. At orders 20, 32, 48 and 64 the maximum absolute errors in the three log masses were 1.73e−7, 1.29e−14, 7.55e−15 and 6.22e−15. The final two changes over the checked summaries were below 9e−14. Compare the [new output](../log/N2R_20261215/scales1/run.log), [independent box calculation](../log/N2R_20261215/num1/run.log) and [original independent convolution](../log/N2_20261215/independent/history.out).

| Assumption | Mean | Variance | Central 95% interval |
|---|---:|---:|---|
| H0 best integrated history | −1.954643 | 0.366614 | [−3.142854, −0.769602] |
| H1 equal prior mass | −2.593749 | 1.399450 | [−4.872164, −0.635556] |
| H2 log-time cell widths | −2.342029 | 1.090167 | [−4.699547, −0.703271] |

The H1 result includes within-mode variance 0.25, zero between-mode variance, scale variance about 0.11713 and history variance about 1.03232. The [original comparison rerun](../log/N2R_20261215/baseline/run.log) preserves the missing/single history checks and the failed order-13 estimate. None of these numbers are estimated effects in KARST data.

## T9 | Conditional reconstruction with a shared latent variable

Z2-A uses peak-scaled adaptive scalar integration. Z2-B uses a cubic table in log(1 + S / 10⁻⁸), where S denotes a coefficient sum of squares, with direct fallback outside [0, 0.25]. This is a numerical approximation on a tested range. Each of the n=2 and n=3 tables used 513 knots and 517 separate checks including an out-of-range value. Maximum absolute log errors were 2.018e−8 and 2.022e−8. The residual factor retained direct quadrature. At orders 48, 72 and 96 the batched residual errors on 101 control points were 4.78e−6, 1.40e−9 and 3.13e−13.

The independent three-dimensional calculation integrates x exactly by completing the square. At order 80 its fixed-x log mass differs from adaptive scalar integration by 8.04e−11. For shared x the reference log integral is 18.672597325486. The reverse integration at 32 nodes per panel, including conditional CDF inversion and restoration of scale means, agreed within 3.0e−11. Separate numerical integration confirmed the [shared moments](../log/N2R_20261215/num1/run.log) and [endpoints](../log/N2R_20261215/num3/run.log).

| Shared-x reference | Value |
|---|---:|
| Mean | −0.452460778 |
| Variance | 0.443736749 |
| Within-mode contribution | 0.426676503 |
| Between-mode contribution | 0 |
| Scale contribution | 0.017060246 |
| History contribution | 0 |
| Probability above zero | 0.241523392 |
| Central 95% interval | [−1.752796677, 0.881580421] |

Z2-C uses independent shifts of a nested base-two sequence, separately under a normal proposal and a Student t proposal with 7 degrees of freedom. The two estimators each have four streams. The [reconstruction](../log/N2R_20261215/recovery/run.log) matched all 32 stream summaries, then recomputed the two pooled CDFs from the joint weights. At 16,384 draws the smallest ESS was 11,249.13 and the largest normalized weight was 0.000121. Maximum pooled error against reference was 1.99e−7 for log mass and 0.0001291 for an endpoint. The scalar test met three successive refinements. This is one history and one component.

An [additional scale recovery check](../log/N2R_20261215/marginals/run.log) evaluated both integration orders at the 2.5th, 50th and 97.5th percentiles of each marginal log scale. At the final order all comparisons of the means, variances and probability levels agreed within 3.2e−12. Maximum change over the two orders was 1.52e−9. These distributions describe the artificial T9 target only.

| Log scale | Mean | Median | Central 95% interval |
|---|---:|---:|---|
| 1 | −4.026813 | −4.092039 | [−4.869127, −2.813931] |
| 2 | −4.362437 | −4.412639 | [−5.085853, −3.352714] |
| 4 | −3.738841 | −3.775563 | [−4.349294, −2.918639] |

The [separate four-component test](../log/N2R_20261215/moments/run.log) gives within, mode, scale and history contributions of 1.5, 4, 9 and 16, with total 30.5. Aggregation of residual moments including cross-covariance gives M=0.3370999 at state 2. Each component individually gives M=2. This illustrates why one must recompute the statistic after integration. Unique draws of scales do not suffice to recover conditional mode terms by grouping identical sampled scales.

## T10 | Checks on the isolated sparse implementation

The [11 identities](../log/N2R_20261215/sparse2/run.log) cover control and B1 at 12, 32, 72 and 325 states plus A2, C1 and D2 at 12. All targeted examples apply the setting to all states. They have one history of 11 days, two artificial time points, β=0.00049, unit weights and no active B7b overrides. Neither selectively targeted subgroups nor active overrides are thereby verified. The checks include single axes, all pairs, full rectangle, level, scale gradient, log-depth collapse at two depths, direct TMB integration at two latent points, sparse permutation and a linear solve. Dense determinant comparisons cover 12 states. Both the R reconstruction and the TMB checks use reported dynamics.

All 11 passed. Largest pair/axis discrepancy was below 1.2e−10, the largest scaled gradient discrepancy was below 1.1e−9, direct log integral differences below 2e−10, and sparse solve residuals below 6.0e−10. The fixed-point tape check against the stored objective used the original 0.001 replay criterion. The four larger tables cover 3, 8, 18 and 22 coefficients with 2,049 knots each. Each checked 2,053 points with maximum absolute log error below 3.8e−10.

### Depth cancellation and repair

At log total intensity L and positive later count total Y, the log conditional density of log depth is YL − exp(L) − log Γ(Y). Naive subtraction at the original depth can erase the finite answer when exp(L) is huge. The first [block](../log/N2R_20261215/block1/run.log) is invalid. The [repaired block](../log/N2R_20261215/block2/run.log) evaluates the same conditional ratio at depth shifted by log(Y) − L. This keeps the total intensity at Y. The proposal uses the Schur marginal precision for depth, with Student degrees of freedom unchanged.

For B1 at 325 states, seed 149448200 draw 793, L=121.09275918. Direct double subtraction produced +8.61e38. Direct subtraction at 128 bits produced zero. At 256 and 384 bits the joint log target after removing depth was −6669631.7015393206. The stable double computation agreed within 1.87e−9. The [independent reconstruction](../log/N2R_20261215/num2/run.log) also agrees using the later-count softmax. This establishes an error in the experimental depth elimination. No production-package defect follows.

In the [extended attempt](../log/N2R_20261215/small4/run.log) an additional absolute-only assertion stopped execution. The [diagnostic](../log/N2R_20261215/tailcheck/run.log) found a log target near −7.08e10 with absolute shift gap 1.53e−5, about 2.15e−16 relative. The independently evaluated later-count gap was 9.1e−13. Extended replay retained the absolute likelihood check at 1e−7 and used 1e−12 scaled tolerance for the shifted full target, stricter than the frozen 1e−7 scaled identity criterion. Absolute shift gaps remain in the logs. No failed weights were removed. The integration, ESS and interval thresholds are unchanged.

See the [budget and sampling review](REP_OL1d_N2R_budget.md) for the shared proposal's actual limitations. No sparse global evidence or profile has been certified.
