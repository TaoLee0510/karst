# O-L1d-N2 | History, scale and screening uncertainty

Synthetic controls only. The [mathematical specification](../design/D1d_N2.md) and [independent review](../log/N2_design_review.md) were frozen before evaluating the numerical methods. No history weights, sign probabilities or interval estimates have been substituted in KARST.

## Three-history example with known integrals

The constructed histories are 1, 4 and 16. The free log scales have independent normal kernels truncated to the common box. One optimum is on its upper boundary. The conditional variable has SD 0.5 and mean log history plus the average of the three log scales. Known box probabilities, truncated moments and independent CDF integration supply the references. The following exact-control results use integrated scales. Values are in fixture units.

| History assumption | Weight at 1 | At 4 | At 16 | Mean | Within variance | Scale variance | History variance | Total variance |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| H0 best integrated history | 0 | 1 | 0 | −1.954643 | 0.250000 | 0.116614 | 0 | 0.366614 |
| H1 equal prior mass | 0.329763 | 0.649792 | 0.020444 | −2.593749 | 0.250000 | 0.117131 | 1.032319 | 1.399450 |
| H2 log-time cell widths | 0.199882 | 0.787726 | 0.012392 | −2.342029 | 0.250000 | 0.116927 | 0.723240 | 1.090167 |

H2 starts from masses ¼, ½ and ¼, whereas H1 gives each history ⅓. There is one Gaussian mode at each history and scale, so the between-mode contribution vanishes. The change in variance is real for this constructed distribution. Its magnitude cannot be extrapolated to L1. The separate four-component fixture checks nonzero within, mode, scale and history terms of 1.5, 4, 9 and 16 against the direct total 30.5.

## Does the integration rule work?

Z0 used a synthetic optimum as one start. Z1 used diagonal curvature with a bounded normal correction on this example. The known Gaussian reference and deterministic identities passed. This does not validate a general outer Hessian or a stochastic optimum.

Even with an **exact inner integral**, Z2 failed the outer refinement test. At order 13 the largest log-mass error was 0.023061 and the largest output error was 0.033077. For four shifts of 1,024 Halton points the corresponding averaged log-mass error was 0.004824, but the maximum log-mass spread across shifts was 0.027969 and the tensor-versus-Halton gap was 0.024279. The frozen outer log-mass allowance is 0.005. A small average discrepancy does not validate the required numerical precision. The Halton comparisons average replicate diagnostics. They do not supply a quantile of the combined distribution. That quantity requires combining the unnormalized probability masses and CDF numerators before inversion. See the [solver record](../log/N2_20261215/solver/v4/run.log).

## Residual statistic

The [synthetic moment checks](../R/tests/kn_n2_moments_test.R) use the full residual covariance including cross terms. Two equally weighted components have residual means (−2, 0.5) and (+2, 0.5), with conditional variances (1, 2.2). Each component separately has M = 2. The mixture has mean (0, 0.5) and variance (5, 2.2). Computing M after aggregation gives 0.5/√2.2 = **0.33710**, with the second state maximizing it. The method also checks major-weight centering at each draw before averaging and refuses missing or nonpositive variance.

This example illustrates the difference between averaging maxima and recomputing M. No claim about a change in a detection decision can be made. The 33 pilot controls, new thresholds, calibration and formal Adaptive A decisions remain outside this release. See [test output](../log/N2_20261215/moments.log).
