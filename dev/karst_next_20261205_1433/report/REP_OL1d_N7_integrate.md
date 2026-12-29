# N7 sparse local conditional integration

## Scope and estimands

[Derivations](../design/D1d_N7.md) and [implementation](../R/kn_n7_integrate.R) apply to artificial B1 at the terminal physical population after evidence recombination. The names D1 and D2 here refer to local integration. The previous Student-t family called D2 remains excluded from exponential-moment claims. This diagnostic leaves the sampled path, incremental evidence, ancestry and terminal weights unchanged.

For site 1 and its frozen correlation mate, compare sampled broad indicators and conditional probabilities given all physical residuals. D1 then integrates the first residual and its binary label with the exterior fixed. D2 integrates both residuals and both labels, evaluating all four assignments jointly. The 11 event means both sites are broad. The K=0 event is the all-narrow probability of the integrated block times the conditional all-narrow probability for the fixed exterior. All summaries use the same outer weights. A change of estimator on matched draws is distinct from an error against truth.

## Numerical checks

D1 uses the N5 separate-branch adaptive rule and compares its ordinary and refined settings for the label probability and conditional log mass. D2 evaluates the residual-free N4 physical log target directly. Each branch is first standardized by its own two prior scales. A six-step stencil gives a center and a positive definite local precision for a triangular change of variables. The resulting normal quadrature includes the exact density ratio and determinant at each node. All calculations retain the original likelihood. Local curvature controls node placement only.

The returned values include site indices, particle count, sampled and conditional probabilities, refinement gaps, maximum row normalization error, evaluation count, CPU time and the last bivariate order. The call count adds N5 conditional evaluations and full sparse H evaluations. These have different costs. A failed refinement remains unresolved. Agreement between quadrature orders is diagnostic and cannot prove absence of remote modes or resolve missing outer support.

## Development probes

The [first development test](../log/N7_20261216/integrate1/run.log) checked 52 exteriors per size. Four used the fitted physical vector with fitted residual scale or a replacement scale .0001, .1 or .5. Another 48 came from the initial reference law, solely to stress the numerical procedure. Both sizes selected site 2 as the frozen mate of site 1. Every D1 and D2 evaluation used the same physical exterior for its raw and conditional comparisons. Full weighted populations are retained for path comparisons with no additional subsampling.

The D2 orders were 8, 14, 22, 34, 52 and 80 per axis. Refinement continued for a branch when its absolute log-mass change exceeded \(2\times10^{-8}\). The 'failed' column counts branch changes above \(10^{-7}\) after the last attempted refinement. The D1 gap combines per-draw absolute probability and log-mass changes. Over the development probes the maximum D1 gap was below \(2.3\times10^{-13}\), the D2 gap below \(2.0\times10^{-8}\) and normalization error below \(2.3\times10^{-16}\). No branch exceeded the failure threshold. For the 48-draw reference batches the measured CPU times were .526 and 1.176 seconds at 12 and 32 states respectively. The launcher charged all setup, guards and compile work separately.

| States | Residual scale | D1 first broad | D2 first broad | D2 both broad | D2 K=0 |
|---|---|---|---|---|---|
| 12 | fitted | .004452084 | .005673051 | .000137104 | .970296063 |
| 12 | .0001 | .004162690 | .005789570 | .000139600 | .988334795 |
| 12 | .1 | .014671733 | .018944173 | .000513348 | .833823988 |
| 12 | .5 | .041352231 | .042668953 | .001830052 | .600852827 |
| 32 | fitted | .004512502 | .005869766 | .000156248 | .927712102 |
| 32 | .0001 | .004126337 | .006069180 | .000161180 | .987377755 |
| 32 | .1 | .014670782 | .018973440 | .000554147 | .625472660 |
| 32 | .5 | .041352197 | .042971844 | .001860266 | .258112989 |

The fixed-vector rows are checks of conditional integrals. They are unsuitable as posterior estimates. For example at .0001 both retained fitted major residuals look broad under the fixed-residual law. D1 still holds the second residual fixed, so its K=0 probability rounds to zero. D2 integrates both, giving a large conditional probability of K=0. Their target averages coincide only under the correct outer distributions.

An independent [first composite Legendre calculation](../log/N7_20261216/numericLocal/run.log) failed its own refinement test at the 12-state fitted point with a gap of \(3.82\times10^{-5}\). The [second calculation](../log/N7_20261216/numericLocal2/run.log) resolved the narrow central region with smaller subintervals and orders 14 and 22. Maximum changes at fitted scale, .0001 and .1 were respectively \(2.30\times10^{-9}\), \(2.34\times10^{-9}\) and \(1.25\times10^{-8}\). Across those three settings the six D1 and D2 probabilities here agreed with the finer independent calculation to within \(1.1\times10^{-8}\) absolute. Relative differences can be larger for rare joint events.

The [independent direct comparison](../log/N7_20261216/numericPosterior/run.log) recorded maxima of \(2.524\times10^{-9}\), \(2.564\times10^{-9}\) and \(1.035\times10^{-8}\), respectively. The largest difference was on the broad-pair assignment at scale .1. Changes in that integrator's own mesh were of comparable size. These comparisons establish agreement in probability units. Relative precision of individual branch masses requires a separate check.

## Matched 256-particle development comparison

Each interval below is the minimum and maximum across four streams in the [local screen](../log/N7_20261216/local/run.log), with all 256 weighted draws per stream. Each row compares the four estimators on exactly the same population. Arms 3 and 5 themselves use separate paths. Arm 5 includes corrected restricted transport. RB integrates labels at fixed residuals. No sparse truth was used to choose a rule or to classify a smaller range as greater accuracy.

| States | Arm | Probability | Sampled | RB | D1 | D2 |
|---|---|---|---|---|---|---|
| 12 | 3 | First broad | .00099–.00731 | .00346–.00711 | .00782–.01230 | .00867–.01192 |
| 12 | 5 | First broad | .00356–.02210 | .00396–.02763 | .00722–.01084 | .00788–.01006 |
| 32 | 3 | First broad | .00470–.02696 | .00782–.01008 | .00968–.01305 | .00925–.01114 |
| 32 | 5 | First broad | .00481–.02980 | .00474–.02517 | .00833–.01494 | .00873–.01254 |
| 12 | 3 | K=0 | .58230–.66618 | .57364–.65979 | .56771–.65768 | .56289–.65864 |
| 12 | 5 | K=0 | .57959–.62551 | .59738–.63862 | .60104–.64861 | .59818–.64646 |
| 32 | 3 | K=0 | .20518–.25440 | .19789–.23765 | .19678–.23630 | .19589–.23550 |
| 32 | 5 | K=0 | .18043–.27983 | .18127–.26421 | .18021–.26913 | .17985–.26463 |

None of the 4,096 exteriors had a failed D2 branch. Across the 16 streams the maximum D1 gap was below \(3.9\times10^{-13}\), D2 below \(2\times10^{-8}\) and row normalization error below \(4.5\times10^{-16}\). Measured CPU for the local estimators was 2.630–2.791 seconds per 12-state stream and 6.445–6.756 seconds per 32-state stream.

D2 narrowed the first site's spread in all four comparisons. The first two sites were both broad with positive conditional probability even on paths with no sampled 11 event. In the 12-state arm 5 screen the D2 probability for that event ranged from .000256 to .000322. For K=0 all four D2 ranges remained wider than .01. The estimated distribution of the remaining sites and shared variables still matters. This result alone establishes no coverage, refinement or P1 claim.

## Rotation and order sensitivity

A separate [orientation check](../log/N7_20261216/integrateOrient1/run.log) reversed the two site indices and raised every quadrature order by 20 in an isolated test copy. After permuting the 10 and 01 probabilities back, the largest change over all four branch probabilities and 52 exteriors per size was \(6.50\times10^{-10}\) at 12 states and \(5.73\times10^{-10}\) at 32. Both maxima were at the upper scale bound .5. The 48 reference draws alone had maxima below \(3.84\times10^{-11}\) and \(2.31\times10^{-10}\). This test compares the numerical maps. It shares the same physical evaluator, so the direct independent comparison above remains important.

The [initial probe script](../R/tests/kn_n7_integrate_test.R) and [orientation script](../R/tests/kn_n7_integrate_orient.R) used 29.573713 CPU seconds together including the guarded launches, as recorded in the [common ledger](../log/N7_20261216/cpu.tsv). The local screen and independent checks have their own rows. No result from these probes changed the estimator or any acceptance gate.
