# O-L1d-N3 | Combination and challenge experiments

Local P0 only. Read the [design](../design/D1d_N3.md), [dense sampling](REP_OL1d_N3_sampling.md), [restart controls](REP_OL1d_N3_restart.md), [budget](REP_OL1d_N3_budget.md) and [decision](REP_OL1d_N3.md) together. A passing conditional test cannot clear a whole KARST setting. The artificial states are counts in each fitted domain. The same observations and original major-count weights were used across strategies within a fixture.

## Regression panel

The unchanged [N2R replay](../log/N3_20261215/legacy/run.log) covers the conditional panel, omission experiment and the original density, scale and endpoint checks. [T9 and coupled T6](../log/N3_20261215/recovery/run.log) retain the original independent integrals. [T10 identities](../log/N3_20261215/identities/run.log) cover all 11 original settings. The 256 PROBE rows in the [base run](../log/N3_20261215/base/run.log) agree exactly with N2R block2 at 256 and 1,024. Keep the prior 16,384-draw failure as earlier evidence. It was not rerun on the large domains in N3.

In [fixed conditional controls](../log/N3_20261215/controls/run.log), no extra scale exists at a single fixed parameter value. Thus 10 reuses 00 and 11 reuses 01. Using paired signs and broad starts in low dimensions, the expanded search arm passed 10/12 numerical checks versus 8/12 for the original blind arm. This denominator includes three fixed T6 profiles, T7 and T8. It does not count each algebraic reuse again. Both A and B missed the 3% T8 mode through 80 starts in the original arm. The expanded A, B and challenge C found it at 8. At the last dose the original arm passed 0/8 T8 weight checks, the expanded arm 8/8. The worst endpoint diagnostic fell from 8.7883 to 0.00182. T7 missed the rank gate even with small endpoint errors. Tied true means make the order unstable. The broad Gaussian also failed. Different randomizations can change borderline classifications even with matching centers.

In [additional integrated scalar tests](../log/N3_20261215/scaleCtrl/run.log), each fixed-scale target is strictly quadratic in x. The 80 starts of each of A, B and C at each of seven locations were tested against the unique optimum. 01 reuses 00 and 11 reuses 10 for the estimator. T6 rejects fixed-x factorization with mixed derivative −4/9. The method integrates a pair sum and the last truncated Gaussian jointly, checks the marginal by order refinement and checks each history evidence against the earlier three-history benchmark. One location cleared 3/3 individual histories, seven cleared 2/3. History 3 missed the endpoint streak. H0–H2 remain in the deterministic T6 check. These tests do not establish sparse history probabilities. T9 cleared neither new proposal despite 8/8 eligible streams at the last dose. The earlier T9 method retained three successful refinements. Preserve that method.

The [mandatory variance tests](../log/N3_20261215/regression/run.log) use paired x and −x, weighting by the actual symmetrized proposal. Each pair counts as two target evaluations. With the original gates the 0.9 overlap passed and 1.1 failed its two-step endpoint requirement. The symmetric pairing removed mean error on the weak Gaussian while its worst endpoint discrepancy was still 5.761. As a separate special-case control, subtract the Gaussian defined by the observed Hessian and height at the mode and add its exact integrals back to each raw estimate. Verify the log density on 361 probes and the residual at every draw. On the true Gaussian the largest discrepancy in log integral, mean, sign and endpoints was 1.19 × 10⁻¹¹ or less. The cancellation depends on the known quadratic form. Keep all raw failures. No certificate follows for a non-Gaussian posterior.

## Sparse construction

[Search and locations](../R/kn_n3_multiscale.R) reuse the isolated R1 objective and N1 Newton solver. Starts are fixed on the tape, qualified with the unshifted determinant and latent score, then replayed on a separate tape. The identical-location merge uses infinity and both Hessian distances, objective, determinant, midpoint return and barrier checks. The [anchor comparison](../log/N3_20261215/banks/run.log) covers 4 settings × 5 search methods × 3 banks × 80 starts = 4,800. Three starts failed, one in R3-0 and two in R3-C. Proper-prior sampling includes the family-specific residual law and fed-state balance. Log depth uses the conditional Gamma. R3-D combines standardized whole-vector and block displacements, weak directions and prior draws. A, B and the separate challenge C use distinct random seeds, with some common deterministic directions. Prefixes in sparse search logs reuse the labels from the full bank and report cumulative counts. The accompanying time is for the completed bank, not an independent prefix timing.

Z3-A uses one-axis scale factors, B uses conditional percentiles at modes, C uses joint shifted low-discrepancy points and principal directions. Drop out-of-box vectors and deduplicate to ten decimals. At each location the objective is refitted. B puts 5% and 95% first, residual, curvature and dosage in turn, followed by 25%, 75% and median locations. The [52 short screens](../log/N3_20261215/screen/run.log) yielded 0/416 eligible weight streams at 256 draws. These were diagnostic screens only. They cannot exclude other settings of A or C. The priority seven-location B ladder was run to its prespecified stopping point. The first seven vectors from single- and multi-mode B grids agree within 2 × 10⁻¹⁰ on the main panel. Further percentiles at newly discovered modes are recorded as candidates outside this seven-location comparison.

| Arm | Locations | Per-location centers | Allocation |
|---|---:|---|---|
| 00 | 1 | Original qualified carrier | Single |
| 10 | 7 | One transported carrier | Equal |
| 01 | 1 | Carrier plus R3-D A/B | Equal |
| 11 | 7 | Transport, replay and R3-D A/B | Equal |
| local | 7 | Same as 11 | 80% local Laplace allocation and 20% equal |
| adapt | 7 | Same as 11 | 80% pilot responsibilities and 20% equal |

The two other S4 rules and the equal arm estimate the same integrated target. The pilot uses 2,048 separate draws with frozen proposal responsibilities. Its weights describe sampling locations only. [Kernels and validation](../R/kn_n3_validation.R) retain M2-A, integrate out log depth with a Schur marginal for q and include all Gaussian and t terms in each draw density. The two sets of four streams use 10% t7 and 25% t5 tails. Distinct arm identities give different randomizations. When there is only one mode per location, 00 and 01 represent equivalent densities, as do 10 and 11. Their observed differences in that case measure Monte Carlo variability. Do not rank algorithms on one such difference.

Center fitness on every draw and verify the result against the native definition on the first draw of each block. Keep original major weights. Only observed-state summaries are reported, including the two majors. Use the validated Z2-B tables and direct fallback, residual quadrature and Z2-A spot checks. C1 uses a separate checked residual-density spline at the outer nodes and direct evaluation outside its range. These checks cannot bound unsampled regions. No mode-specific sparse posterior or all-state M or D moment is certified. The same artificial history of 11 applies throughout T10.

## Independent challenge at fixed scale

The [challenge](../log/N3_20261215/challenge2/run.log) held C outside the proposal-building search, reconstructed the common union and drew a new independent check using all centers. It restored depth from its exact Gamma law and evaluated both local-mass and equal-prior soft partitions on the **full** latent vector. It measured the additional C-only membership and compared normalized full and covered distributions at the same z. Rows below give the range across eight independent streams at 4,096 draws and the largest absolute within-stream movement over observed states. These ranges are diagnostics with inadequate precision. They are neither confidence intervals nor integrated posterior masses.

| B1 states | Residual log scale | A/B plus transport → with C | C-only soft mass range | Weight and component checks | Mean movement/day | Endpoint movement/day |
|---:|---:|---:|---:|---:|---:|---:|
| 12 | −9.19616 | 19 → 26 | 0.0805–0.1109 | 1/8 | 0.00265 | 0.01393 |
| 12 | −8.64479 | 32 → 38 | 0.0911–0.1159 | 0/8 | 0.00442 | 0.04055 |
| 32 | −9.20824 | 29 → 43 | 0.1739–0.2363 | 0/8 | 0.00440 | 0.01713 |
| 32 | −9.08963 | 37 → 52 | 0.1891–0.3433 | 0/8 | 0.02461 | 0.02815 |

The only eligible individual stream, 12 states at location 2, stream 8, assigned 0.11087 to C-only modes and gave a 0.01393/day endpoint change. It cannot substitute for the other streams. The largest mean movement arose at 32 states, location 3, stream 1, with ESS 28.94, maximum weight 0.180 and minimum required component ESS near one. That stream cannot support a point claim about bias. No other tested B1 location gained modes from C. Some reverse transports recover additional modes, so matching across z remains incomplete. A 1% cap on missed posterior mass is unverified. Without a defensible coverage bound, unknown posterior probabilities retain [0,1] bounds, and finite bounds on mean and endpoint errors are unavailable.

## Failure accounting

E1 covers integration noise and low effective sample size, E2 endpoint instability, E3 incomplete discovery, E4 scale displacement and E5 history mixing. E6 retains the failed merger quadrature, native Poisson underflow and finite-precision partition subtraction. E7 applies to unidentified coverage and high-dimensional integrals. A single row can have more than one failure. Summary evidence is in [sparse checkpoints](../log/N3_20261215/final/sparse.tsv), [challenge streams](../log/N3_20261215/final/challenge.tsv) and [cost comparisons](../log/N3_20261215/final/budget_match.tsv).

## Subsequent label replay

The original within-bank checks include midpoint descent and recorded segment barriers. Cross-bank matching used parameter, Hessian, objective and determinant checks. The additional [R5 audit](../R/tests/kn_n3_merge_check.R) replays the main-panel cross-bank decisions separately from the frozen estimator. All 513 nonidentical candidate pairs inspected for merging returned to the representative. [All 49 challenge counts](../log/N3_20261215/check.log) reproduced. The counts describe operational labels at the same history and scale. They do not establish exhaustive coverage.
