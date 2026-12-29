# N5 dense artificial study

**Twelve of 96 development comparisons qualified through 16,384.** All six arms passed on two T20 cases. None qualified on T19, T21 or T22. The strongest paired improvement came from integrating individual B1 conditionals. That improvement coexisted with large errors in evidence and allocation probabilities. Keep these calculations as numerical controls. They do not qualify a joint analysis.

The gpt-6.3-astra high implementation follows the [plan](../PLAN_OL1d_N5.md), [joint design](../design/D1d_N5.md) and [dense protocol](../design/D1d_N5_dense.md). The initial dense SHA-256 was `84e789a2ce48200635d1dccbb9ab77f0cba999ffbeca0d9f0c3d50b77513d783`. After deterministic reference checks and before stochastic work, an appended clarification aligned checkpoint J2-D with the joint design. The resulting SHA-256 was `9f1f6384ac6c527b22f663143c60ecff11510f43fe1e946eec7c0cf8662e10d6`. Ordinary N4 updates retain the independent bank mixture. Checkpoints use the reversible local bank transport with label XOR. No held scores entered development.

## Conditional integration

The [reference and conditional routines](../R/kn_n5_dense_model.R) form the CDF of A exp(g)+B with B fixed in each conditional. Increasing and decreasing branches use opposite Gaussian tails. A zero slope contributes an atom. Ordered weighted atoms use the first point attaining the specified cumulative probability. Means and variances include variation between conditional means. T19 uses the AR precision stencil. T20 applies count fractions 3/4 and 1/4 directly to both rates. T21 uses two conditional normal components per residual after incorporating its paired observation. T22 integrates the rate conditional on scale membership. The [score code](../R/kn_n5_dense_score.R) uses the same terminal weights as the empirical estimates, with evidence-weighted pooling of independent populations before CDF inversion.

The [initial attempt](../log/N5_20261216/denseTruth1/run.log) encountered a nonfinite product in a far-tail moment. Moving the exponential tilt inside the log integrand removed the overflow without truncating the density. In [the corrected checks](../log/N5_20261216/denseTruth2/run.log), full and branch-separated adaptive quadrature both agreed with analytic Gaussian conditional summaries within 2.4 × 10⁻¹². [Independent numerical verification](../log/N5_20261216/num_review.md) found maximum scaled error 3.79 × 10⁻¹² across all 16 development references.

| Nonquadratic B1 conditional | log integral | Mean | Pr(positive) | Lower | Upper |
|---|---:|---:|---:|---:|---:|
| Q2-A narrow local Gaussian | −3.595032 | .006424 | .741313 | −.012802 | .025924 |
| Q2-B full physical integral | −2.805370 | .098779 | .882553 | −.009292 | .275557 |
| Q2-C sum of branch integrals | −2.805370 | .098779 | .882553 | −.009292 | .275557 |

This conditional test excludes the fixture multiplier 2.7. Local curvature missed substantial broad-branch probability. The main quadratic cases use their Gaussian identities, so these timings cannot price repeated numerical integration of arbitrary likelihoods.

In the T20 bivariate check, integrating over the first coordinate adaptively and the second by a 192-node rule in the reverse conditioning order agreed within 2.43 × 10⁻¹². In the [T22 stratum diagnostic](../log/N5_20261216/denseQ1/run.log) all five settings and four streams recovered their probabilities and endpoints within 10⁻⁷ at 256 draws. Each stratum had ESS 64. The within-stratum law matches the discovered shift and the corrected weight is constant within each stratum. This is a special identity. The main comparison keeps unstratified N4 as required. Neither diagnostic received a separate full refinement test. A randomized Sobol arm was unnecessary for these deterministically integrated two-dimensional checks.

## Branch transitions

The [sampler](../R/kn_n5_dense_sampler.R) uses the augmented bridge γ_t(e)R(z|e). Exact endpoint proposals B and C are reversible under γ₁R. Their intermediate log acceptance ratio simplifies to (t−1) times the change of log(target/reference). B includes the conditional likelihood with mean yᵢ+ρ(eⱼ−yⱼ) and SD .05 sqrt(1−ρ²). C draws both coordinates from the four-component posterior, including its covariance. The same state-independent coordinate or pair choice cancels in both directions. D transports one eligible coordinate with the ratio of the two fitted SDs, its Jacobian, the changed label probability and both reference levels. The working bank uses scalar fits. All moves evaluate the correlated target. The separate [correlated diagnostic](../log/N5_20261216/denseModes1/run.log) found four replayed modes in each distinct adjacent pair, no extra challenge-only mode at 80 starts and conditional proposal discrepancies below 3.1 × 10⁻¹¹. Discovery cannot certify global coverage.

The [jump screen](../log/N5_20261216/denseJ1/run.log) checked A, BB, C, D and BBCD at 1×, 2× and 4× on four streams of 256. Maximum log-ratio consistency discrepancy was below 10⁻¹². For combined moves the absolute log evidence errors ranged from 1.105 to 4.712 at 1×, 1.476 to 3.050 at 2× and .680 to 2.249 at 4×. Minimum founder ESS was 5.39, 1.91 and 1.68 respectively. The main comparison kept the prospective 1× schedule. A label-only refresh cannot move residuals.

At 4,096 on T21 with four residuals, arm 4 stream 1 recorded 366 narrow-to-broad and 257 broad-to-narrow D transitions. Terminal lineages with a label return numbered 1,083, 1,313, 2,623 and 1,887 by coordinate. Descendants can share an earlier return. The third broad probability moved from .54632 to .57077 during the terminal update while accumulated log evidence remained −9.08719. Founder ESS was only 42.23. The return counts do not imply independent coverage.

## Six-arm results

The [development log](../log/N5_20261216/denseMain1/run.log) contains PATH, JUMP, STREAM, PAIRED, GATE and MATCH records and a tab-separated terminal table. Four independent streams were rerun at each dose. Within a stream, B and C use a common randomly chosen coordinate or block per attempt. Empirical and conditional outputs share populations within 0/1 and 2/3. Outside B1 the SMC runs coincide by construction and SHARED rows identify reuse. Arm 5 is independent. Its fixed schedule includes the five mandatory checkpoints on T21. All comparisons require reference, spread, successive dose and independent agreement. The rank check uses exact reported means, so small perturbations of tied T21 coordinates can penalize rank. The evidence and ancestry failures persist independently.

At 4,096, arms 0 through 5 respectively had 33, 33, 33, 33, 33 and 36 eligible streams out of 64. Seventy-nine comparisons failed their own refinement gate. Five more on T20 with negative first slope were blocked by arm 5, whose endpoint change was .01120 and spread .01188. Only the positive and zero first-slope T20 settings advanced, and all 12 comparisons there passed at the cap. The other 84 cap rows remain unrun. On T19 arm 4, pooled endpoint errors ranged from .00444 to .00654 with full ESS. In 16 dimensions the endpoint spread was .01219 and the sign change .01884, already beyond tolerance.

At 4,096 the paired endpoint RMSE reduction, computed against truth over the four streams and both endpoints of every coordinate within a case, was as follows. Per-endpoint reductions and signed errors appear in PAIRED. Repeated non-B1 pairs are identical.

| Cases in protocol order | 0 to 1 | 2 to 3 |
|---|---|---|
| T19 | 51.6%, 50.9%, 43.2%, 48.9% | Same |
| T20 | 23.5%, −11.7%, 67.5% | Same |
| T21 | 57.7%, 56.3%, 57.3%, 57.9% | 84.2%, 76.8%, 56.7%, 54.8% |
| T22 | 53.5%, 8.5%, 25.2%, 12.5%, 8.1% | Same |

The 70% objective was reached by 117/592 individual endpoints for 0 to 1 and 119/592 for 2 to 3. All eight T21 four-residual endpoints reached it for 2 to 3. Arm 3 still had log evidence error 2.160 there.

| T21 d | Allocations | At least 1% | Pooled smaller mass | Arm 4 log error | Arm 4 max mass error | Arm 4 endpoint error | Arm 5 log error |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 4 | 16 | 11 | .009377 | 1.281 | .00482 | .000370 | 7.668 |
| 8 | 256 | 21 | .361567 | 3.484 | .06321 | .004128 | 16.279 |
| 12 | 4,096 | 8 | .843624 | 6.154 | .41003 | .031638 | 25.462 |
| 16 | 65,536 | 0 | 1 | 9.334 | .19134 | .019474 | 38.306 |

All priority arms had zero eligible T21 streams at 4,096. Minimum arm 4 founder ESS was 11.08, 1.99, 1.34 and 3.21. At d=16 the pooled remainder necessarily has mass one, so individual broad probabilities and first-pair membership remain essential. For T22, even the .001 case had arm 4 between-stream mass and endpoint spreads of .01452 and .01526. At .05 the pooled endpoint error reached .16442. Improving conditional precision alone cannot restore missing scale support.

## Cost and scope

Standalone cumulative CPU seconds through 4,096 across 16 cases were 3.868, 14.705, 5.951, 16.740, 20.096 and 20.152 for arms 0–5. These include setup, sampling and the selected estimator. They recharge shared work and exclude independent verification. At arm 4's individual 4,096 cost ceilings, AIS reached 1,024 for each T19 and T20, 4,096 for each T21 and 256, 256, 256, 256 and 1,024 for T22. On the two qualifying T20 cases the same ceiling covered 16,384 empirical draws. Short local CPU timings depend on runtime conditions.

The [launcher ledger](../log/N5_20261216/cpu.tsv) charges all scans, failures and successful numerical runs. The six dense development invocations used about 90.3 child CPU seconds including the failed first integral attempt. The [main invocation](../log/N5_20261216/denseMain1/invocation.txt) used 53.437246 CPU seconds for R alone and peak RSS 1,024,016,384 bytes. [Source hashes](../log/N5_20261216/denseMain1/code.sha256) identify the executed versions. The dense fixtures have no outer history integration. These costs and results do not support extrapolation to sparse histories, empirical fitting or new data.

## One-time validation, 16 December 2026

**Six of 24 comparisons qualified at 16,384, all on T20.** Before opening the four cases I verified every entry in [holdout.sha256](../log/N5_20261216/holdout.sha256) and [algorithms.sha256](../log/N5_20261216/algorithms.sha256). The [sealed protocol](../log/N5_20261216/holdout.md) was executed [once](../log/N5_20261216/denseHeld1/invocation.txt) with [these sources](../log/N5_20261216/denseHeld1/code.sha256). Both scans and the [validation run](../log/N5_20261216/denseHeld1/run.log) exited zero. Scans took 4.918528 and .292531 CPU seconds. R took 9.704969 CPU seconds, 9.871 seconds elapsed and 553,287,680 bytes peak RSS. No retry or tuning followed.

At 4,096, arms 0 through 5 respectively had 8, 8, 8, 8, 8 and 12 eligible streams out of 16 each. Eighteen comparisons failed their own gate and stopped. No additional comparison was blocked solely by its independent arm. All six T20 comparisons had two successive successful refinements by 4,096 and a third at 16,384. Their maximum pooled endpoint discrepancy at the cap was .000453 or less. The six passes describe one setting with shared SMC populations and independent AIS.

| Held case at 4,096 | Arm 4 log error | Arm 5 log error | Arm 4 endpoint error | Arm 5 endpoint error |
|---|---:|---:|---:|---:|
| T19, d=24 | 0 | <10⁻¹⁴ | .004044 | .008970 |
| T20, mixed signs | 0 | <10⁻¹⁴ | .000571 | .001168 |
| T21, d=10 | .520951 | .599233 | .068834 | .056770 |
| T22, 3.5% rare mass | .021440 | .002655 | .075267 | .013260 |

T19 maintained full ESS. Arm 4's between-stream endpoint spread reached .02053, exceeding .01. T21 had log evidence −6.75614201, with 14 of 1,024 allocations individually above 1% and .146038 in the remainder. No T21 stream was eligible. The maximum mass discrepancies for arms 4 and 5 were .17940 and .21316. For T22 those arms estimated rare mass at 4.7292% and 3.2949%. Even with four eligible AIS streams, its pooled endpoint discrepancy exceeded .01. The 4,096 arm 4 CPU ceilings were 1.087, .111, 1.606 and .049 seconds in case order. The corresponding affordable AIS doses were 4,096, 1,024, 1,024 and 256.

At 4,096 the 70% paired endpoint RMSE reduction objective was reached for 19/76 endpoints in 0 to 1 and 25/76 in 2 to 3. Aggregate reductions by case were 41.84%, 42.96%, 68.26% and 5.09% for the first pair. Only T21 differed for the second pair, at 67.94%. The T20 reduction at the cap was 66.21%, with one of four endpoints reaching 70%. The objective measures precision separately from the absolute acceptance gates. The validation is exhausted. Its T20 outcome does not establish B1 coverage or support a larger joint analysis. Unobserved support retains unknown mass.
