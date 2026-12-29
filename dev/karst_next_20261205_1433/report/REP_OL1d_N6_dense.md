# N6 dense artificial study

**None of the 49 development comparisons passed the 4,096 refinement.** All 49 stopped on their own checks. No additional comparison was blocked solely by its independent comparator. All 49 cap rows remain unrun. An exact pair update removed evidence error in the two-coordinate fixed-scale control. Across independent streams its allocation probabilities and endpoints still varied too much. On larger cases, restoring plausible final coordinates did not undo earlier weight loss.

The implementation used gpt-6.3-astra high under the [approved plan](../PLAN_OL1d_N6.md), [mathematical design](../design/D1d_N6.md) and [prospective dense protocol](../design/D1d_N6_dense.md), SHA-256 `40992b1b8735bf96a785f774e3414a441f59a57f84d0e6ffd73eb63c68381c39`. The seven independent development settings are artificial. T24 uses four sizes of the previous correlated T21 family. T23, T25 and T26 add a small Gaussian mixture, coupled scale modes and a deliberately diffuse allocation distribution. The four reserved controls were excluded from all development work.

## Target and calibrated references

The [model](../R/kn_n6_dense_model.R) uses physical log residuals e, Bernoulli(.05) labels z and conditional SD sqrt(σ²+.35² z). Each adjacent pair shares a normalized Gaussian observation covariance S with diagonal .05². For A1 the bridge is the full joint prior times the complete likelihood to power t, including 2.7 to power t. In physical coordinates the normalizing factors for the two branch scales are essential. In standardized coordinates the substitution eᵢ=SDᵢ uᵢ cancels those factors. When shared log scale s is free, its factor is q(s)^(1−t) times the specified mixture density to power t. The scale likelihood is the ratio of that mixture to the original truncated prior. The endpoints preserve the original box.

[The primary reference run](../log/N6_20261216/denseTruth1/run.log) used separate powered quadratic completions at each checkpoint, full allocation enumeration and log-scale quadrature of orders 64 and 128. [Independent high-precision calculations](../log/N6_20261216/num_review.md) agreed within 2.49 × 10⁻¹² across 128 rows including the alternate bridges. For example T23's second broad probability was .029136 at t=.10, .062415 at .50 and .233197 at 1. Its true log evidences at those temperatures were −.089607, −.177906 and −.022083. Each reference was integrated at its own temperature.

C3 retained all assignments. An [independent partition check](../log/N6_20261216/densePartition1/run.log) recomputed the Gaussian integral via S+tV, multiplied the polynomials for adjacent-pair broad counts, and integrated each log-scale band adaptively. At t=0 and all eight checkpoints the maximum discrepancy in grouped mass or log evidence was 1.28 × 10⁻¹² or less. Empty d=2 cells with three or more broad labels have exactly zero mass.

## Algorithms and checks

[The transition code](../R/kn_n6_dense_moves.R) uses the original B1 probabilities. All arms use the same endpoint. The differences matter when interpreting their paths.

* Arm 0 is an adaptation of N5-4. It retains the scalar working Gaussian centers and widths at .01, full-target correction of endpoint single and correlated-pair proposals and a corrected bank switch. Its initial physical Gaussian is augmented with independent prior labels. The intermediate density for a residual is proportional to p(z) q₀(e)^(1−t) φ_SD(z)(e)^t. This gives tractable exact intermediate references and differs from the marginal-mixture power in N5. The dense comparison also uses fixed temperatures, a restricted-reference refresh kernel and a one-coordinate independent bank mixture. It does not duplicate the earlier adaptive N5 path or its ordered affine switch. The arm 0 cross-method comparison therefore uses the common terminal law only.
* Arm 1 refreshes from the A1 reference with MH correction. Arms 2–6 add temperature-matched updates. B1 draws each label and residual given the adjacent coordinate. B2 sweeps disjoint pairs using all four label integrals. B3 adds a normalized scalar working-bank mixture and, on T25, a scale move holding innovations fixed. Every affected physical residual is reconstructed. The frozen A/B working proposals had no extra scalar root from challenge C. This checks the working factors only. Global geometric coverage of a joint surface remains unknown.
* Arms 3 and 4 use disjoint count classes C1 and count-by-scale cells C2. Fixed-scale C2 has the same restrictions as C1 with independent streams. T25 has twelve nonempty cells. Every cell starts with its own prior mass once, uses its conditional prior, and resamples internally. An independent restricted-reference proposal permits transfers between pairs at fixed K. Block conditionals discard labels violating the cell. Allocations and scale bands are assigned by latent labels and log scale. A physical threshold of |e|>.05 separately describes residual movement.
* Arm 5 replaces each ordinary increment by the next/current marginal ratio after integrating one predetermined rotating pair and its labels. The unchanged factors retain their likelihood increment. It restores the pair under the exact next conditional before resampling. The [C/D screen](../log/N6_20261216/denseCD1/run.log) compared single, fixed-pair and rotating updates. The expanded joint and reverse/forward conditional density identity agreed within 2.85 × 10⁻¹⁴, including equal temperatures. A displaced standardized proposal with actual density correction recovered normalization, zero mean and unit second moment. No approximate transport entered the main test.
* [The population driver](../R/kn_n6_dense_sample.R) used 12 fixed SMC steps with extra small increments before .10. It reports realized CESS and applies within-cell systematic resampling below half the local size, except at the end. This fixed design makes the rotating choice independent of particle states. It does not enforce the separate adaptive .8 CESS target. Arm 6 uses independent fixed AIS with all 12 midpoints added and no resampling. A randomly selected bank coordinate can be shared within a population. Stream seeds, estimates and costs remain separate.

Each checkpoint logs partial evidence, pre-reset ESS and maximum weight, label and physical transitions in both directions, returns to the initial allocation, first changes and the next weight and surviving descendants of changed lineages. These transitions are net changes across a step, so within-step reversals can cancel. Descendants may share earlier events. For example, on T24 d=4, arm 2, stream 1 at 4,096, the .75 step recorded 3,438 narrow-to-broad and 3,559 broad-to-narrow flips, with changed allocations carrying .85547 weight. At .90 those 3,504 trajectories retained .86470 weight and 1,033 distinct founders. Final ESS was 3,022.1, founder ESS 481.84 and minimum relevant component ESS only 24.66 against 50.

## Small screens

The [A/B screen](../log/N6_20261216/denseAB3/run.log) used 256 particles and four streams per method. On T24 d=4 the A1 reference alone gave absolute log errors 1.478–3.882. With B1 single updates the range was .053–.151, with B2 pairs .202–.448 and with B3 .020–.177. These are short screens with independent seeds. They cannot rank qualified methods.

Only T25 has a shared dimension. A2 used the best local Gaussian fitted at zero innovations. A3 used both replayed scale modes and a 20% defensive prior contribution with all densities normalized on the original box. T25's terminal probabilities for the four bands were .215057, .090515, .043454 and .650974. With B3 the single-center A2 sample missed the last band in all four streams and absolute log errors exceeded 1.15. The A1 log errors ranged from .050 to .149 and A3 from .027 to .090. Main arms kept A1 as frozen. [denseAB1](../log/N6_20261216/denseAB1/run.log), [denseWarning](../log/N6_20261216/denseWarning/run.log) and [denseAB2](../log/N6_20261216/denseAB2/run.log) retain the diagnostic history. A numeric vector in an assertion about inactive scale bands triggered a logical coercion warning. An explicit equality test removed it. All output of denseAB2 excluding those warning lines was byte-identical to denseAB3.

## Equal particles and measured CPU

[The main comparison](../log/N6_20261216/denseMain1/run.log) records every dose and the [executed source hashes](../log/N6_20261216/denseMain1/code.sha256). [Scoring](../R/kn_n6_dense_score.R) combines independent streams by their estimated evidence and integrates the conditional normal fitness CDF given labels and scale. Component ESS uses sampled membership. The error gate compares all allocations, broad marginals, grouped and cumulative weak probabilities, and log evidence at every required checkpoint. Fitness means, signs, ranks and interval endpoints use the terminal distribution. All changes, six pairwise stream spreads and cross-method comparisons use the same quantities where the targets coincide. Four eligible streams, founder concentration and two consecutive successful refinements were required. Tied means can penalize ranks on repeated coordinates. The separate log and mass failures persist.

| Arm | Eligible streams at 4,096 out of 28 | Cumulative CPU seconds over seven cases |
|---|---:|---:|
| 0 adapted physical bridge | 3 | 10.245 |
| 1 A1 | 6 | 4.612 |
| 2 A1+B3 | 7 | 6.736 |
| 3 A1+B3+C1 | 8 | 7.689 |
| 4 A1+B3+C2 | 4 | 7.794 |
| 5 A1+B3+D3 | 8 | 7.295 |
| 6 independent AIS | 4 | 9.593 |

The total dose includes all cells in a stream. At 4,096 the 12 T25 cells received 341 or 342 draws each. At each arm 4 cumulative cost ceiling AIS reached 1,024 in every case. The times charge setup and scoring per standalone comparison, including diagnostics, and exclude separate deterministic reference generation. The guarded [main invocation](../log/N6_20261216/denseMain1/invocation.txt) used 47.486653 R CPU seconds, 47.923 elapsed seconds and 1,010,204,672 bytes peak RSS. The [ledger](../log/N6_20261216/cpu.tsv) records roughly 107.31 child CPU seconds for all eight dense development launches including scans and diagnostics.

| Case at 4,096 | Arm 2 terminal log error | Arm 4 terminal log error | Arm 5 terminal log error | Arm 6 terminal log error | Arm 5 endpoint error |
|---|---:|---:|---:|---:|---:|
| T23 | .00504 | .00143 | <4 × 10⁻¹⁵ | .00323 | .00208 |
| T24 d=4 | .01974 | .01114 | .01260 | .00625 | .00127 |
| T24 d=8 | .03989 | .02378 | .02861 | .05232 | .00106 |
| T24 d=12 | .02664 | .14488 | .19690 | .10403 | .00099 |
| T24 d=16 | .27642 | .14862 | .12523 | .36552 | .00102 |
| T25 | .01420 | .02184 | .01553 | .00313 | .00070 |
| T26 | .03572 | .11714 | .00469 | .05011 | .00037 |

T23 arm 5 integrates the whole fixed-scale pair. Its maximum log error across all checkpoints was below 4 × 10⁻¹⁵. Stream spreads in probabilities and endpoints reached .02393 and .01232. The evidence identity supplies no analogous guarantee for restored labels.

T24 terminal mass in allocations smaller than .01 was .009377, .361567, .843624 and 1 by dimension. Arm 5's minimum founder ESS fell from 756.1 to 184.6, 21.1 and 13.1. For T25 arm 4 the maximum terminal mass error was .00390, but each stream's largest weight exceeded .01 and the log gate failed.

T26 has 65,536 weak allocations. The largest probability was .0000245740. K≥3 carried .996992. Arm 5 had pooled terminal log error .00469 and mass error .00590, while the respective worst checkpoint errors were .02217 and .01443. Only 14,470 allocations appeared in its four terminal populations. Unobserved allocations accounted for .77657 true mass pooled and .93841–.93890 across individual streams. Its maximum individual weak probability error was .000432 and maximum relative error was 32.17 times the true mass. Arm 4 assigned equal budgets to count classes, leaving .93584 pooled mass unobserved. Tracking the whole weak group alone gives one by construction. The POOLED stream ranges are descriptive and provide no calibrated uncertainty interval for unknown support. Outside enumerated fixtures, unseen support retains unknown mass. These synthetic results do not support an extrapolated cost, a larger joint run or P1.

## One-time validation, 16 December 2026

**Zero of 28 held comparisons qualified.** All 28 failed their own 4,096 gate. Zero additional cells were blocked solely by an independent comparator. All 28 cap rows remain unrun. Eligible streams per arm from 0 through 6 were 0, 2, 0, 12, 9, 8 and 1 out of 16 each. Arm 3 had four eligible streams on three settings, but its log evidence spreads on T23, T24 and T25 were .03240, .03295 and .08391 against .005.

Before the opening, both [algorithm](../log/N6_20261216/algorithms.sha256) and [validation](../log/N6_20261216/holdout.sha256) lists passed verification. The latter had the expected SHA-256 `a837da3bafcdd59807b74eb4f93228cb9f95c008677422742890d2a02ddeea9d`. The [frozen decision](../log/N6_20261216/holdout.md) applies to the [sole invocation](../log/N6_20261216/denseHeld1/invocation.txt), [source hashes](../log/N6_20261216/denseHeld1/code.sha256) and [run log](../log/N6_20261216/denseHeld1/run.log). The static and split checks took 5.207656 and .325950 CPU seconds. R took 23.306089 CPU seconds, 23.954 seconds elapsed and 658,964,480 bytes peak RSS. All three exited zero. There was no retry or tuning.

| Held case at 4,096 | Arm 2 terminal log error | Arm 4 terminal log error | Arm 5 terminal log error | Arm 6 terminal log error | Arm 5 endpoint error |
|---|---:|---:|---:|---:|---:|
| T23, two correlated measurements | .001774 | .004213 | <4 × 10⁻¹⁵ | .000428 | .001128 |
| T24, six residuals | .004279 | .009071 | .001376 | .008312 | .006656 |
| T25, shared scale | .002693 | .003672 | .005545 | .019908 | .000984 |
| T26, fourteen residuals | .036572 | .120565 | .007570 | .046646 | .000629 |

T23 arm 5 again integrated the full pair. Its probability change from the prior dose was .01746, between-stream spread .01953 and independent discrepancy .01498. T24 had eight of 64 allocations individually reaching .01 and .06053 mass in the rest. Arm 5's minimum component ESS ranged from 41.05 to 47.32 across streams, below 50 despite overall ESS above 2,887. T25's tiny mixture fraction of .35 yielded posterior probability .06968 in the first scale band. Arm 4's terminal log error met .005 but its worst checkpoint error reached .00879.

All 16,384 T26 allocations were below .01. Arm 5 represented 8,753 distinct terminal allocations. Omitted true probability was .28003 pooled and .67654–.67919 by stream. The maximum absolute weak allocation error was .000574 and the maximum relative error was 25.55 times the true probability. The largest log evidence discrepancy along this path was .05097. These stream ranges describe the sampled populations only. Unknown support in another target has no such enumerated bound.

The cumulative arm 4 ceilings through 4,096 were .602, .917, .897 and 1.449 CPU seconds in case order. Each covered only 1,024 AIS paths per stream. The validation is exhausted. Future reuse is regression only. The results provide no basis for expanding the joint study or releasing P1.
