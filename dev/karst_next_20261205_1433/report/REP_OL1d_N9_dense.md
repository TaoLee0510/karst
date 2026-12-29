# N9 dense synthetic evaluation

The [approved plan](../PLAN_OL1d_N9.md) and [prospective design](../design/D1d_N9_dense.md) govern this local P0 study. Dense development, verification and the prior N8 replay use only synthetic values. There is no empirical likelihood, production flow or independent outer history model here. These results concern known finite mixtures. They cannot certify support in an unknown target.

## Exact references and controls

The [denseTruth1 reference archive](../log/N9_20261216/denseTruth1/truth.tsv) contains 204 rows for 17 regional or full targets at 12 temperatures. K counts broad labels and saturates at 3. A pooled row has K=b=−1. Assignment codes use the least significant bit for the first coordinate. All tests use fixed .01 residual SD, including band 4 at its lower boundary, broad increment .35 and label probabilities .95/.05. The likelihood uses normalized correlated normal pairs and a single constant 2.7. The observation SD is .05. Outputs are exp(e_i)−1 in artificial units. See the [fixture definitions](../R/kn_n9_dense_model.R).

| Case | Terminal log Z | Diagnostic feature |
|---|---:|---|
| T35 | −3.578322 | Each of four assignments has probability .249992–.250008 |
| T36 | −6.754834 | Seven assignments with probability .001–.05 have combined mass .100152 |
| T37 | 3.153486 | Code 1 has probability .032269 and the first upper endpoint is .052577 |
| T38 | −5.699541 | K=0 mass falls to 1.35×10⁻⁷⁹, K=2 mass reaches .99999978 |

T38 changes rapidly. At powers .0001, .001, .01 and .1 its log Z is −.02322, −.22951, −2.14554 and −6.67290 respectively. Constant terms matter even when normalized assignment probabilities do not change. The [independent arithmetic check](../log/N9_20261216/numericCompare/run.log) agreed within 1.20×10⁻¹³ for log Z, 2.00×10⁻¹⁵ for assignment probability and 2.36×10⁻¹² for terminal fitness. The [independent support check](../log/N9_20261216/numericPartition/run.log) also tested projected priors, masks and separately substituted CDF mixtures.

## Conditional and independent estimators

Each [training run](../R/kn_n9_dense_pilot.R) retains the N8 pilot schedule and influence scores. Four separate trajectories of 64 particles per K supply founder risk, relative evidence variation and allocation probabilities. A3 chooses eight populations when a founder exceeds .25 share or founder ESS falls below ten. Otherwise it chooses two if largest share is at most .10 and evidence relative SD at most .05, and four in remaining cases. A0/A1/A2 instead force two/four/eight. Each subcell receives an integer multiple of its population count and at least two particles per population. Independent starts and ancestry are separate. The product of incremental normalizers is formed per population, averaged on the linear scale within subcell and summed across subcells. Each expectation uses the corresponding evidence shares.

For assignment splitting, the [restricted sampler](../R/kn_n9_dense_paths.R) follows the pilot mass, tail and low-ESS rule. Each selected code is disjoint from the remaining supported set. Its initial probability comes from the original Bernoulli law and enters once. The same holds for a residual set. The pilot allocation reserves a uniform component. A targeted proposal uses pilot-weighted and uniform neighbors, with the reverse proposal ratio and exact Bernoulli ratio. Holding innovations fixed cancels the normal SD factors with the Jacobian. Swaps exchange labels and physical values and reject infeasible outcomes. A restricted prior proposal connects the whole cell. A Gibbs sweep respects all excluded assignments by conditioning each pair on exterior labels. An independent physical bank proposal uses both proposal and target ratios.

The [independent temperature estimator](../R/kn_n9_dense_power.R) samples direct categorical labels using relative Gaussian branch weights, then correlated residual pairs. Each new node uses fresh random draws. Each population estimates successive ratios by sample means of exponentiated log likelihood increments. The primary estimate is the arithmetic mean of these population products. The paired [bridge implementation](../R/kn_n9_evidence.R) uses disjoint halves of the populations at adjacent temperatures. Its supplementary forward estimate multiplies pooled means from the first half. These estimates share samples. Neither the known log Z nor its exact increment enters the estimated ratio. The exact sampler is a favorable fixture-specific control. It does not establish mixing in a practical high-dimensional tempered chain.

The [conditional routine](../R/kn_n9_dense_cond.R) enumerates 4 or 16 labels in log space, applies the feasible subset and computes each particle's conditional contribution before ESS. Analytic Gaussian integration of a pair conditional on assignment makes the within-assignment shape exact for the primary endpoint. To quantify conditional shape uncertainty separately, an auxiliary inversion integrates one coordinate given its paired residual and label. For each allocation j in class k, write its mass as P(k) P(j|k). The eight combinations of known and estimated P(k), P(j|k) and given-assignment CDFs are each inverted for both tails. FACTORS records signed deviations in order truth, mass, assignment, both, shape, mass with shape, assignment with shape and all. The interaction residual subtracts the three separate changes from the full auxiliary change. Missing support leaves the substitution undefined. No diagnostic substitution enters a score.

## Regression and A screen

[denseReplay1](../log/N9_20261216/denseReplay1/results.tsv) and [denseReplay2](../log/N9_20261216/denseReplay2/results.tsv) reran the N8 dense comparison on all T31–34 development and former reserved fixtures, including continuous-scale T34. Removing only the CPU column produced byte-identical tables to the [earlier development](../log/N8_20261216/denseMain1/results.tsv) and [earlier validation](../log/N8_20261216/denseHeld1/results.tsv). This checks 192 rows and 10,176 non-time entries. The N8 stops at 4,096 remain in force. The two replay children used 102.202 and 99.718 CPU seconds. The prior reserved observations serve only as regression checks.

[denseA1](../log/N9_20261216/denseA1/A.tsv) uses four independent streams per fixture at N=256. A3 chose two populations in three of thirteen parents and four in ten. No parent met its high-risk criterion on the 64-particle pilot. On the scored draws, many individual populations were smaller. A high-risk observation here denotes at least one population with founder ESS below 10 or largest share above .25 in a given region and stream. There are 52 such region-stream units for each setting. None of the corresponding 16 merged stream-level founder summaries crossed those limits. Pooling alone would hide the fragmentation.

| Setting | Mean absolute log Z error | Mean within-case log Z SD | High-risk units | Largest founder | Tail ESS ≥50, streams /16 | Draw and score CPU s | Pilot CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|
| A0 two | .04279 | .05412 | 22 | .591 | 8 | 1.201 | .873 |
| A1 four | .03867 | .04601 | 33 | 1 | 8 | 2.033 | .873 |
| A2 eight | .03974 | .02741 | 47 | 1 | 8 | 3.853 | .873 |
| A3 pilot | .04458 | .05346 | 27 | .909 | 8 | 1.842 | 1.491 |

The ceiling of 3.333 seconds at the A3 cost covers the two- and four-population screens. Eight populations had the smallest replicated SD on these fixtures but exceeded that ceiling and frequently left too few independent founders. The primary rule remains A3. The [POP records](../log/N9_20261216/denseA1/run.log) preserve population shares, relative evidence variation, individual founder ESS and maximum founder shares.

## Independent implementation checks

The [direct child checks](../log/N9_20261216/numericChildren/run.log) exercised the implemented layouts, priors, draws, proposal Jacobians and detailed balance. Absolute errors were at most 5.00×10⁻¹⁶ for the correlated transform and 1.26×10⁻¹³ for full-assignment log Z. Scaled proposal-ratio and balance discrepancies were below 2.34×10⁻¹⁵ and 1.89×10⁻¹⁵. The [substitution check](../log/N9_20261216/numericSubstitution/run.log) independently reproduced feasible conditional weights within 9.89×10⁻¹⁷ and the CDF substitutions and interactions within 2.16×10⁻¹².

The shared evidence diagnostic initially failed on matrix column names during separate specialist testing. The dense powered screens used the corrected version after [mathematical](../log/N9_20261216/mathEvidence2/run.log), [stepping-stone](../log/N9_20261216/numericStone2/run.log) and [uncertainty](../log/N9_20261216/numericUncertainty2/run.log) retests. These retests pertain to implementation arithmetic. A valid result in the arithmetic column does not imply agreement with reference evidence.

## B screen

[denseB1](../log/N9_20261216/denseB1/B.tsv) evaluates each B variant with four streams per fixture at 256. The reported errors average the absolute log Z error and the separate maxima across assignments and endpoints per stream. Each method incurs 1.383 seconds of training in addition to the listed CPU. The joint pilot screen cost of 3.308 seconds covers the two individual unsplit methods but falls .115 seconds short of the split-only method. All variants use the common restricted reference, pair refresh and corrected defensive bank. B1 reports sampled labels after splitting. B2 adds targeted transitions on unsplit K cells and reports sampled labels. B3 uses the unsplit conditional assignment law. The combination uses splitting, targeting and conditional labels.

| Variant | Log Z error | Assignment error | Endpoint error | Component ESS ≥50 /16 | Tail ESS ≥50 /16 | Unsupported decomposition /16 | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|
| B1 | .04483 | .01805 | .00386 | 4 | 8 | 4 | 2.040 |
| B2 | .04014 | .01865 | .00414 | 4 | 8 | 8 | 1.061 |
| B3 | .05702 | .01797 | .00616 | 4 | 8 | 4 | 1.011 |
| Combined | .03269 | .02366 | .00387 | 4 | 8 | 4 | 1.925 |

The [allocation log](../log/N9_20261216/denseB1/run.log) shows all four T35 and T37 codes isolated, fifteen T36 codes selected with the sixteenth alone in the remainder, and T38 codes 1 and 2 still sharing a parent. Singleton strata leave no label move to target. Consequently the marginal value of adding swaps to the split sampler is not identified by these comparisons. The independent B2 screen exercises actual targeting within K. For T37, code 1 supplies 98.9172% of the first upper tail, with another 1.0807% from code 3 despite its .03525% total mass. T38 had incomplete support for the auxiliary substitution in every 256-particle stream. B2 also lacked full T36 assignment coverage in this screen. The unavailable values remain unresolved. A missing observed code and a rounded-to-zero conditional contribution must both be distinguished from proof of zero target mass.

## Development seal

After all 18 denseCheck1 interface checks, the following SHA-256 entries were recorded and verified before the first scored run. They include the pilot outputs, design, plan, code and reserved entry. The launcher independently archives and verifies transitive dependencies.

```text
c72126f30a409480f7ab3828dedb12ff985cc6795f67b1c3ce4738beb21f930f  PLAN_OL1d_N9.md
5b390c25550b8ffcccbd5ccb39ee1e6b2232aac6215e2bb8b9f6de5651b1e2a2  design/D1d_N9_dense.md
888ed39cdb43876970bf3b033adeedfebfb8398595940aeca1c86bf93f8272f2  R/tests/kn_n9_dense_main.R
f049c14c5d948844969cf94b746831454ce691dfa446ce10cf74d8195c83ef7d  R/tests/kn_n9_dense_reserved.R
4325bc98703570d94b12bfa740b2bb3915301826e02514588e49e47826d9c8aa  R/tests/kn_n9_dense_check.R
8bd14df107575367f10707b9afaccc14c70222fc2d4a20a485a31e48d63ac269  R/tests/kn_n9_dense_ref.R
a9694bc22ca3290c25c2263b0a1bf90430e96956c1ff14d29f787a5b482a7306  R/tests/kn_n9_dense_A.R
d5d9ceff48db1775d82a21f4ba6820e877cd3f65bc047b1f0e0d6fc4654c603d  R/tests/kn_n9_dense_B.R
14dfed3bbec9e3ca96b0a1bfb2ed639574ad4d4b80c8ba695148fd5f11d1e8c9  R/tests/kn_n9_dense_C.R
57baa581d295c0352eb87657d6c9703bff794c74958a119db0faec504a6124e2  R/tests/kn_n9_dense_init.R
3a22663d87dfb7581d4fe31fb5145b2afaed724167f358e94a290baacf9b342c  R/kn_n9_dense_model.R
3741c0daebba5425db8a6dbcb34c70311cc28e38658a3fdd9ab784b996a37d47  R/tests/kn_n8_dense_init.R
97174ac79467869b5e67015854f868fd81d52b1b523fb4fc533445a9aeb1c54d  R/kn_n8_dense_model.R
eefeef54bcc55664b420b364e473c0aeaa43dbbc5bd12b277d4d89e370c2153c  R/kn_n7_dense_moves.R
4ddab6298cc7e788f12739e1fdebabcb527b9e8174f264a1cb9ef16717c526d9  R/kn_n7_dense_cond.R
042cdef470335f6cac46ebfe55be8c373ef1a937089e25ecd4f3590998fa0a8c  R/kn_n7_dense_model.R
364f496344840cbb91e6f21c9d7ca559af7573a36ae557e95373e07c738f4e14  R/kn_n6_dense_model.R
0bf4291bb055baea7fc19133f9b26ac1e1fb35bad66519bbb8b85ba41a2c8d97  R/kn_n6_dense_moves.R
84a6a17c4c614de99cf8a5671c13f10094cdf900aa9aef2cb387f38545e74039  R/kn_n4_dense_model.R
1b969c8f2d4ace7fd4a4a3eecc83b36a3001b4f517babb7b2b0f8dcba6cbac1f  R/kn_n4_dense_sampler.R
4cd75f743f5bff04d41b796b93a57be7f50b5b5b397cf6b36d3eef6c059c1794  R/kn_n5_dense_model.R
68e2b0e3d3590ba54a09f87ccc896cc6fba9c0e78346b9433357c5a10d8cd5e8  R/kn_n8_evidence.R
bf8436e22360a3e700b9a509348076d32c270b11dcd48edeccfdc7684d20f920  R/kn_n8_dense_paths.R
be142cd59649dce7e29c2ee10bc49439925865cba525ed7334ca3e974305b09f  R/kn_n8_dense_tail.R
19b84c9af88625ac2c254d7a064b47480cc66a576ae43fb26a33441f44ea4d93  R/kn_n8_dense_score.R
e96cae1362b7c9e26888774461423ca1bac6c9629c1ed540b5da835511ccfccb  R/kn_n9_dense_pilot.R
3684a879737ca0453688b58a18b25a59d1600ec4ff9ea7a3d94a80a63f9c0180  R/kn_n9_dense_paths.R
e1aa955cea901b6355eb27934f05ba114670d33662e6b5343348af1c98d99286  R/kn_n9_dense_cond.R
043ee65400dfdf59cc8f05a70bfeb0447ac7c6850b2d3b71c630a24932cf6d56  R/kn_n9_dense_run.R
bddcecd5ad30334210f928dd8116d20bfe3bd81f05f76926ff524d348c84cdcc  R/kn_n9_dense_power.R
d88e243aff8656a61a81416914f50c00933ba04dd7e58bf12cc5d0e7c626b038  R/kn_n9_evidence.R
773daef38c1b8bcf1cbf3265b9cb89288d1c3fa27e52bb8a8de6833b96027d04  R/kn_n9_dense_score.R
d9da2c2e308c3bfd7bc49a10641698de55de04744d3188e3a5a9175777ebe499  log/N9_20261216/denseA1/A.tsv
672addf9bb98e8d0fa8f0de53f3bd1b6bdd1079eadc0df1958a5193f93946dcf  log/N9_20261216/denseB1/B.tsv
31508fee511fd723023533992fd9a6738b486e6d504a2deec4cc37d1cb573dbe  log/N9_20261216/denseC1/C.tsv
c238392fd6e5a782859d47641bfaa8931b9ff6f33b66b0acc330ae47f1c1c162  log/N9_20261216/denseTruth1/truth.tsv
```

## C screen and preflight

[denseC1](../log/N9_20261216/denseC1/C.tsv) compares 52 region-by-stream estimates per grid, using four independent populations of 32 samples per temperature within each of thirteen regions, replicated four times. The original grid has 12 steps. The second takes the union of the eight required checkpoints and a fourth-power grid. The third adds twelve nodes to the original schedule by pilot variance. Mean absolute discrepancies against the known regional log normalizer are tabulated. Early denotes the maximum lower-batch cumulative log Z error through t=.01, averaged over runs. The sets of early nodes differ between ladders. The TI grid column uses exact Gaussian expectations in a trapezoidal rule for diagnostic attribution. Noise is the difference of the sampled and exact-expectation trapezoids. Signed differences add before taking absolute values.

| Grid | Mean of products | Product of A means | Bridge | Reverse | TI | TI grid | TI noise | Early | Min overlap | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Original | .11645 | .17165 | .09285 | .26072 | .23673 | .18811 | .13733 | .03397 | .3321 | .598 |
| Fourth power | .07962 | .08494 | .06462 | .13179 | .11701 | .06046 | .08699 | .02210 | .6031 | .955 |
| Pilot | .07493 | .09738 | .07786 | .11076 | .10998 | .02440 | .11129 | .02454 | .8990 | 1.056 |

The pilot CPU includes .114 seconds for grid construction across the 13 cells, counted once per cell. T38 mean early errors were .07243, .04556 and .04536. Each half-batch has 64 independent samples per node and an independence-adjusted ESS of 64. Maximum finite-sample split R-hat summaries were 1.191, 1.217 and 1.257. Even independent small batches can show noticeable between-column fluctuation. Direct sampling has no burn-in or inherited Markov state and its diagnostics cannot establish mixing of a different sampler. [CNODE and DIAG records](../log/N9_20261216/denseC1/run.log) retain temperature, means, variances, ESS, integration weights, contributions, individual-lag diagnostics and uncertainty. Neither minimum overlap nor good mean error identifies an accurate estimate at every node. The fixed fourth-power ladder achieved a smaller bridge error than the pilot ladder, whereas the pilot had smaller deterministic TI bias. The primary C comparison uses the predeclared pilot ladder.

The [engineering check](../log/N9_20261216/denseCheck1/run.log) covered T36 and T38 at 256 with all eight methods and the separate AIS comparator, using disjoint evaluation keys. All 18 arithmetic and interface checks completed. Their eligibility flags were retained and these draws are excluded from the scored results.

## Frozen development comparison

**No eligible refinement to 16,384.** All 32 fixture-by-arm combinations failed at least one original requirement at 4,096. This conclusion is unchanged if the extra material-assignment log Z check is omitted. The [96 scored rows](../log/N9_20261216/denseMain1/results.tsv) cover four independent streams at 256, 1,024 and 4,096 for each arm. The [log](../log/N9_20261216/denseMain1/run.log) includes the independent AIS control under arm 8. It also retains population shares and seed information, assignment probabilities, temperature diagnostics, signed substitutions and stopping decisions. The [source checksums](../log/N9_20261216/denseMain1/code.sha256) verified after scoring. The [CPU ledger](../log/N9_20261216/cpu.tsv) charges 78.506141 seconds to this child plus 6.089927 seconds for both guards. All preflight work is separately charged there.

### What passed and what failed

The table counts combinations meeting each criterion out of 32 at 4,096. Evidence, region and assignment discrepancies use the maximum over the eight checkpoints. Regions and assignments require .01 mass in truth or either estimate. The probability column includes all assignments, counts, broad-label margins and cumulative weak probability. The endpoint column tests both tails of every coordinate. SMC methods compare with independent C arm 4, while C methods compare with independent SMC arm 1. Every arm also compares with separate AIS. Assignment log Z is a supplemental diagnostic. The column basic in the scored rows excludes this additional veto.

| Comparison | Total log Z ≤.005 | Region log Z ≤.01 | Assignment log Z ≤.01 | Probability ≤.01 | Endpoints ≤.01 |
|---|---:|---:|---:|---:|---:|
| Pooled versus truth | 15 | 8 | 0 | 25 | 32 |
| Maximum stream spread | 3 | 0 | 0 | 9 | 31 |
| Change from 1,024 | 8 | 2 | 0 | 11 | 32 |
| Independent C or SMC | 9 | 3 | 0 | 16 | 32 |
| Independent AIS | 8 | 1 | 0 | 19 | 32 |

The closest regional spread was .0163098 on T37 arm 4, exceeding .01. Eight combinations passed all original pooled truth criteria, T35 arms 1, 3 and 6 plus T37 arms 2, 3, 4, 6 and 7. Even the smallest material assignment discrepancy, .0100477 on T35 arm 6, exceeded .01. On T37 arm 7, pooled log Z was within .000703 and all K integrals within .003782. The assignment error was .01527, regional spread .02450, regional refinement .03448 and regional discrepancies with independent SMC and AIS .02164 and .01012. On T38 arm 1, terminal log Z error was .000743 but the maximum intermediate error reached .03675. A successful terminal estimate can hide an early error.

At 4,096, 114/128 scored streams met eligibility and 28/32 combinations met it on all four streams. Every combination passed total ESS, maximum weight and both conditional tail ESS checks. Component ESS passed on 28. Component founder ESS reached 50 on 26, and tail founder ESS reached 50 on all 32. Among 128 streams, the limiting contribution was an assignment in 65, K region in 44, count in 15 and pooled weak group in four. The saturated count and unsaturated count categories can coincide and ties use the first reported category. No material assignment omission was detected in the conditional laws. A missing raw sampled label remains visible through the sampledOmission field. The table uses minima over streams for ESS and maxima across cases for errors.

| Arm | Eligible /4 | Total truth /4 | K truth /4 | Worst log Z | Worst K log Z | Worst assignment log Z | Worst endpoint | T36 min component ESS | Cumulative CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 N7-4 | 3 | 3 | 0 | .02830 | .03147 | .19716 | .001151 | 18.2 | 14.741 |
| 1 N8-6 | 3 | 2 | 1 | .03675 | .04637 | .14947 | .001460 | 32.8 | 7.476 |
| 2 A | 3 | 1 | 1 | .01925 | .04999 | .15355 | .000778 | 39.1 | 10.512 |
| 3 B | 4 | 2 | 2 | .02719 | .04671 | .07136 | .001007 | 79.4 | 9.955 |
| 4 C | 3 | 2 | 1 | .02484 | .03275 | .15630 | .001152 | 44.4 | 5.812 |
| 5 A+B | 4 | 1 | 0 | .01378 | .05008 | .10337 | .002578 | 87.3 | 14.467 |
| 6 B+C | 4 | 2 | 2 | .02126 | .02382 | .08753 | .000589 | 139.9 | 8.681 |
| 7 A+B+C | 4 | 2 | 1 | .01024 | .02327 | .06679 | .000806 | 139.1 | 9.273 |

B raised T36 component ESS above 50 on all four B arms. Only arm 5 had high founder risk in any of its scored regional populations at 4,096, affecting ten of 108 subcell-by-stream units. Its maximum within-population founder share was .247, so the trigger was founder ESS below ten. Population fragmentation can coexist with satisfactory merged ESS. Independent C sampling has no resampled founders. Its independent ancestry does not resolve the evidence error.

### Attribution and method disagreement

At 4,096 every pooled decomposition was defined. Three T38 comparisons at 256 and one at 1,024 lacked full assignment support for the auxiliary substitution. At 4,096 the maximum absolute endpoint effect of varying only K masses was .002325 on T37 arm 1. The maximum assignment-only effect was .001168 on T36 arm 0. The maximum shape-only effect was .001797 on T38 arm 4 using the partner-conditioned diagnostic. The largest full auxiliary error was .002578 on T37 arm 5 and the largest interaction residual was .00004163 on T37 arm 1. For T35 and T37, rho is zero so conditioning on the partner does not change an assignment's shape. The maximum primary inversion discrepancy estimated from the CDF residual divided by density was 2.48×10⁻¹². The largest replicated endpoint MCSE was .003095 on T37 arm 2. The largest replicated terminal log Z MCSE was .02526 on T38 arm 0. Both estimates use only four streams.

The maximum primary endpoint disagreements were .003695 against the other method and .003744 against AIS. T38 arm 7 differed from independent SMC by .04179 in the log normalizer but only 7.28×10⁻⁹ or less in fitness endpoints. This contrast is expected when one assignment dominates nearly all of the posterior. Conversely T37 arm 2 reached .01398 endpoint spread despite accurate pooled endpoints. Rare-tail sensitivity remains necessary to check.

For C arms 4, 6 and 7 the raw terminal CPOP records contain 52, 108 and 108 subcell-by-stream comparisons at 4,096. All direct evidence calculations were arithmetically valid. The mean absolute log differences of the bridge from the mean of population products were .00633, .01102 and .01123. Their maxima were .04344, .07993 and .08528 despite minimum overlaps of .925, .927 and .911. Mean absolute TI differences were .04164, .04907 and .05030. Bridge and TI use the same direct node samples and are supplementary consistency checks. The independently seeded SMC and AIS comparisons remain separate.

### Matched CPU

The comparison below uses arm 1 as the N8-6 baseline at 4,096. This was recomputed from cumulative standalone CPU in the sealed rows for alignment with the N9 audit. The prospective dense protocol and the raw MATCH records use arm 6, now B+C, as an auxiliary price index. No scored data, stopping rule or original MATCH record was changed. Each cell is the highest completed dose within budget. Zero means even 256 exceeded the price. Exact host timings include setup, applicable pilots and diagnostic scoring. Shared work is charged independently to each method, so sums across methods are not ledger expenditures.

| Case | Arm 1 ceiling, s | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| T35 | 1.544 | 1024 | 4096 | 1024 | 1024 | 4096 | 1024 | 1024 | 1024 |
| T36 | 2.592 | 1024 | 4096 | 1024 | 256 | 4096 | 0 | 1024 | 256 |
| T37 | 1.278 | 1024 | 4096 | 1024 | 1024 | 4096 | 1024 | 1024 | 1024 |
| T38 | 2.062 | 256 | 4096 | 1024 | 1024 | 4096 | 1024 | 4096 | 4096 |

Charging both required independent comparators to each candidate gives arm 1 budgets of 4.896, 7.229, 4.177 and 4.988 seconds for T35–38. Under these budgets arms 1 and 4 reach 4,096 throughout. All other methods reach 1,024, except T36 arm 5 at 256. The auxiliary arm 6 ceilings were 1.679, 4.092, 1.443 and 1.467 seconds. There is no evidence here for releasing a method on the strength of speed or accurate conditional endpoints alone.

## Single reserved validation

**No reserved method qualified.** The [single opening](../log/N9_20261216/denseHeld1/invocation.txt) on 16 December 2026 followed verification of the [holdout manifest](../log/N9_20261216/holdout.sha256) against SHA-256 `b492e1ad4c22e64aa09e96c85a5b8e56663ae6c3744817b1e91f28e416990aec`, all 219 manifest entries, 60 algorithm entries and the 36 dense entries above. The [source hashes](../log/N9_20261216/denseHeld1/code.sha256) verified after the run. There were no retries or tuning. The [96 rows](../log/N9_20261216/denseHeld1/results.tsv) and [raw log](../log/N9_20261216/denseHeld1/run.log) cover all four reserved fixtures, eight scored methods, three particle counts and four streams. Every comparison failed an original requirement at 4,096. The additional assignment veto did not change any stop. No method advanced to 16,384.

The reserved terminal reference log Z values for T35–38 were −3.575433, −6.564190, 2.982575 and −5.617827. The largest internal reference difference was 8.89×10⁻¹⁶ or less. The independent high-precision comparison above covers development settings. The following table counts individual passes out of 32 at 4,096, retaining all eight checkpoints and the separate AIS control.

| Comparison | Total log Z ≤.005 | Region log Z ≤.01 | Assignment log Z ≤.01 | Probability ≤.01 | Endpoints ≤.01 |
|---|---:|---:|---:|---:|---:|
| Pooled versus truth | 10 | 4 | 1 | 25 | 32 |
| Maximum stream spread | 5 | 0 | 0 | 8 | 31 |
| Change from 1,024 | 8 | 0 | 0 | 12 | 32 |
| Independent C or SMC | 11 | 3 | 0 | 17 | 32 |
| Independent AIS | 7 | 2 | 0 | 13 | 32 |

T37 arms 6 and 7 alone passed the full original pooled truth comparison. Arm 6 also passed assignment truth with error .005834, but its regional spread was .04773, refinement change .03427 and independent SMC discrepancy .02065. The closest regional spread anywhere was .03042 on T35 arm 6. The only endpoint spread above .01 was .01185 on T36 arm 2.

Eligibility held for 114/128 streams and all four streams on 28/32 combinations. Total ESS, maximum weight and both conditional tail ESS checks passed throughout. Material component ESS passed on 28, component founder ESS reached 50 on 26 and tail founder ESS reached 50 on all 32. Assignment contributions limited ESS in 63 streams, regions in 44 and counts in 21. All four component failures occurred on T36 in arms 0, 1, 2 and 4. The minimum component ESS for T36 arms 3, 5, 6 and 7 was 71.4, 70.7, 112.3 and 111.3 respectively. No material omission was detected. The founder pilot chose two populations in two regions and four in eleven. Arm 5 alone recorded high founder risk at 4,096, affecting six of 108 subcell-by-stream units.

Five T38 decompositions were unavailable at 256. All pooled substitutions were defined at 4,096. Maximum absolute effects of region mass, within-region assignment and conditional shape alone were .001063, .001875 and .002120, respectively. Maximum interaction was .00002189. The largest primary endpoint error was .001526, replicated endpoint MCSE .002737 and scaled inversion residual 2.37×10⁻¹². On T38 arm 7 the primary endpoint error was 3.29×10⁻⁹ but the auxiliary shape error was .002120. Full conditional pair integration materially changed precision. Across the 52, 108 and 108 direct comparisons for arms 4, 6 and 7, the mean absolute log differences between bridge and primary estimates were .00547, .01083 and .01066. Maximum differences reached .04841, .07123 and .06803 despite minimum overlaps above .92.

### Reserved matched prices

The [ledger](../log/N9_20261216/cpu.tsv) records 80.550305 CPU seconds for the child and 6.437057 for both guards, totaling 86.987362. As in development, the following calculation uses cumulative arm 1 pricing. Zero means 256 exceeded that ceiling.

| Case | Arm 1 ceiling, s | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| T35 | 1.637 | 1024 | 4096 | 1024 | 1024 | 4096 | 1024 | 1024 | 1024 |
| T36 | 2.711 | 1024 | 4096 | 1024 | 256 | 4096 | 0 | 1024 | 256 |
| T37 | 1.255 | 1024 | 4096 | 1024 | 1024 | 1024 | 1024 | 1024 | 1024 |
| T38 | 1.986 | 256 | 4096 | 1024 | 4096 | 4096 | 1024 | 4096 | 4096 |

Including both independent checks gives ceilings of 5.203, 7.569, 4.215 and 4.888 seconds. Arms 1 and 4 use the identical three cost terms in a different order and both reach 4,096 under that convention. Arm 3 also reaches 4,096 on T38. The remaining entries reach 1,024 except T36 arm 5 at 256. The auxiliary arm 6 MATCH ceilings were 1.779, 4.276, 1.488 and 1.410 seconds. The reserved experiment confirms the benefit of assignment splitting for component representation while leaving regional repeatability unresolved.
