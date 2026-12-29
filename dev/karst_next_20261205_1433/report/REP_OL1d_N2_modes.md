# O-L1d-N2 | Conditional modes and integration

Partial findings from the synthetic P0 controls. See the [design](../design/D1d_N2.md), [implementation log](../log/N2_solver.md), [fixed numerical output](../log/N2_20261215/solver/v4/run.log) and [independent validation](../log/N2_numerical.md). No actual N2 pilot result is reported here.

## Can local curvature recover the integrated mass?

Each normalized fixture was multiplied by 2.7. The quartic uses the same multiplier on its unnormalized kernel. The table uses natural logarithms. M1 sums qualified, deduplicated Laplace contributions. M2 uses the full defensive mixture to integrate the target. The independent stream changes both allocation and proposal tails. Shown M2 estimates are at the largest dose, including failures.

| Fixed case | Reference log mass | M1 | M2 primary | M2 check |
|---|---:|---:|---:|---:|
| Correlated Gaussian | 0.993252 | 0.993252 | 0.993181 | 0.993313 |
| Symmetric well-separated peaks | 0.993252 | 0.993252 | 0.993192 | 0.993825 |
| Asymmetric peaks | 0.993252 | 0.994713 | 0.993118 | 0.993741 |
| Equal mixture at ±0.9 | 0.993252 | 1.418617 | 0.993757 | 0.996213 |
| Equal mixture at ±1.1 | 0.993252 | 1.657431 | 0.991655 | 0.990836 |
| Locally flat quartic | 1.934701 | 9.971238 | 1.912532 | 1.968578 |
| Gaussian with precision 10⁻⁷ | 0.993252 | 0.993252 | 0.993084 | 0.993132 |

At separation parameter 0.9 the density has one mode. Weak local curvature overstates the volume even without a second mode to double count. At 1.1 two modes exist, with heavily overlapping local approximations. Both examples show why counting modes alone cannot determine the validity of a sum. M2 reduces the observed log-mass errors in these cases. Its full distribution estimates still miss the frozen precision rules.

The quartic and the last Gaussian have the same curvature at zero. Laplace is exact for the Gaussian and overstates the quartic log mass by 8.03654. Independent 128-bit and 256-bit quadrature and series checks give the [same reference log mass](../log/N2_20261215/independent/mpfr.out) of 1.93470067363. A proposal on that very broad local scale is inefficient on the quartic, with effective sample sizes only 3.29–12.42 per stream at the maximum dose. The implementation initially stopped Newton polishing too early on this case. Requiring a displacement check as well as the score resolved the false distinction between near-identical stationary points. The approximation problem remains.

## What convergence means

Seven fixed cases and three conditional Gaussian points from the sixth fixture family give ten comparisons. For each, two estimators used four independent streams apiece with nested prefixes of 256, 1,024, 4,096 and 16,384 draws. The component allocation is common to both estimators. The tests separately record the worst within-method replicate range, cross-method difference, change after refinement and effective coverage. A streak of two passing refinements is required.

* Six of ten meet the joint log-mass and component-weight streak requirements at the 0.01 diagnostic tolerance. The six are the correlated and weak Gaussians, the ±1.1 case and the three conditional Gaussian points. The component-weight test is trivial when only one mode is present. These checks alone do not satisfy the stricter nested error budget.
* None of the ten meet the full distribution gate. Both the mean and interval endpoint streaks fall short in every case. The lack of a qualifying result is preserved. No pilot prevalence is implied.

An additional [order-statistic diagnostic](../log/N2_20261215/interval_diagnostic.R) helps isolate a precision issue. For n independent standard normal draws, let k be the ceiling of 0.975n. The standard normal CDF at the k-th sorted draw has the Beta(k,n+1−k) distribution. If G is the CDF of the resulting empirical quantile, four independent runs have probability 4∫[G(x+0.01)−G(x)]³ dG(x) of a range at most 0.01. At n = 16,384 this is approximately **1.34%** for just the upper endpoint. [Numerical values](../log/N2_20261215/interval.log) were cross-checked by midpoint integration. This post hoc illustration uses independent unweighted standard-normal samples in fixture units. It cannot predict the pass rate of a weighted algorithm or a relative fitness endpoint in units per day.

## Limit of inference

The low-dimensional kernels use dense algebra and artificial starts. The local R1 timing block uses an actual sparse model with invented counts and one proposal center. Neither is a validated multimode estimator for the 372 pilot fits. The 30 N1 fixed-scale competitors are reasons to test this, not a count of reliably integrated N2 fits. Production code and N1 selections remain unchanged.
