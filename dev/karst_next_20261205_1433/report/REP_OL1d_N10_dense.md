# N10 dense artificial diagnostics

This report covers the dense P0 subset of the [approved plan](../PLAN_OL1d_N10.md). The [prospective design](../design/D1d_N10_dense.md) was sealed before the first computation with SHA-256 `9d76bb6b356562d1f9d60e6993bdf73b112f6a8ef4367685a3d59fcde00e309e`. Dense implementation and scoring used the approved high effort role. The separate numerical and mathematical reviewers checked the references and kernels. Historical replays, site 5 versus 27, founder 3735 and particle 929 are in the coordinating study. No empirical observations enter the dense tests.

## Reference and concentration controls

The [denseTruth1 archive](../log/N10_20261216/denseTruth1/truth.tsv) enumerates all 4 or 16 assignments at 12 powers, giving 228 rows. Codes are little-endian. K is the number of broad labels, saturated at 3. The negative K and band identify pooled estimates. The normalized observation pairs retain the whole factor 2.7. The physical prior for each residual is narrow with probability .95 and otherwise has variance increased by .35². The narrow SD is fixed at .01 in T39–41 and .00015 in development T42. Conditional Gaussian pair integration supplies the full mixture for each exp(e_i)−1. [Independent verification](../log/N10_20261216/numericCompare/run.log) matched all 19 endpoint groups and all log normalizers. Maximum discrepancies were 1.07×10⁻¹⁴ for log Z, 1.06×10⁻¹⁵ for assignment probabilities and 2.50×10⁻¹² for fitness summaries.

| Fixture | log Z | Diagnostic feature |
|---|---:|---|
| T39 | −5.285737 | Eight codes broad at coordinate 1 share .033702 of total mass |
| T40 | −2.891653 | Nine assignments in [.001,.05] share .093762 |
| T41 | −3.767525 | Two separated assignments within K=1 have unconditional masses .232944 and .316340 |
| T42 | −1.555468 | Tiny scale with comparable modes, eight rare assignments sharing .044538 |

The [PLANTED control](../log/N10_20261216/denseTruth1/run.log) uses 256 equally weighted descendants per assignment. Grouping all broad-first contributions to the upper tail under one original founder reduces ESS from 2,042.40 to 1.000003 and yields maximum share .99999845. This is an injected ancestry grouping to verify the diagnostic. The scored paths retain the actual original IDs through every resampling. An independent founder in another population has a disjoint index even when the local row number matches.

## Tail allocation

For each coordinate and side, multiply a particle's normalized weight by its conditional probability beyond the inverted endpoint. Sum these contributions separately by original founder, independent population and K class. Divide each group weight by their total, then compute reciprocal sum of squared shares and the largest share. This preserves unequal regional evidence weights and within-region population normalizers. The new limits apply per complete stream and per tail. Regional diagnostics show which local trajectories supplied those contributions.

The [independent pilot](../R/kn_n10_dense_pilot.R) uses N8 schedules and four additional populations of 64 per K. For each tail let q be the region's fractional contribution and f the larger of sqrt(10/founder ESS) and four times the largest founder share within that region. A1 uses max q. A2 uses max(q f). A3 combines the squared q f terms and squared regional mass times relative evidence SD scaled by .05, then divides their root by the square root of the transition count. It mixes the normalized risk with the N8 joint score at .25 and .75 respectively before enforcing floors and rounding. The N8 training and sampling functions use a local fixed-scale binding. A/B proposals use the old .01 design anchor even when the physical scale differs. All target terms and Hastings corrections use the actual fixed variance. No estimated scale, scale-residual or shared-local coordinate exists here.

[denseA1](../log/N10_20261216/denseA1/A.tsv) compares 16 streams per setting at 512 total particles. Errors average the absolute log Z error and the maximum absolute endpoint error per stream. ESS and ancestry columns count streams meeting all relevant tail checks. CPU lists sampling and evaluation across those 16 streams. All alternatives used the same pilot bundle costing 2.583 seconds once for the four fixtures.

| Setting | Mean log Z error | Mean endpoint error | Tail ESS ≥50 | Ancestry passes | Minimum tail founder ESS | Largest founder share | Largest population share | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| A0 | .04114 | .01640 | 7 | 16 | 12.68 | .146 | .438 | 1.488 |
| A1 | .03047 | .00964 | 5 | 14 | 10.83 | .268 | .490 | 1.405 |
| A2 | .02047 | .00889 | 5 | 16 | 16.36 | .140 | .459 | 1.394 |
| A3 two populations | .02731 | .00969 | 6 | 16 | 12.15 | .193 | .531 | 1.397 |
| A3 four populations | .03777 | .01455 | 5 | 15 | 7.44 | .299 | .305 | 2.495 |

A2 had smaller average errors in this screen. The prespecified A3 with two populations passed ancestry in all sixteen streams. Four populations at fixed N reduced the maximum population share, cost more, and failed one T39 ancestry check. A passing ancestry check did not guarantee sufficient tail ESS. This distinction is why the final gate retains both.

## Protecting the complement

[denseB1](../log/N10_20261216/denseB1/B.tsv) held A3 and two populations fixed at 512 total particles with the same accounting as above. The common pilot cost 2.643 s. In this screen component ESS is the minimum across assignments with reference or estimated mass at least .01. The final comparison additionally gates the other material components.

| Setting | Mean log Z error | Mean endpoint error | Component ESS ≥50 | Tail ESS ≥50 | Ancestry passes | Minimum T40 component ESS | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|
| B0 unsplit | .03156 | .01481 | 4 | 4 | 15 | 1.99 | 1.477 |
| B1 N9 selection | .01993 | .00407 | 4 | 5 | 16 | 4.55 | 4.121 |
| B2 .70 | .05114 | .00934 | 0 | 2 | 15 | 2.08 | 3.832 |
| B3 .85 | .04433 | .01307 | 0 | 0 | 13 | 1.86 | 3.145 |
| B4 adaptive | .07725 | .01375 | 0 | 0 | 10 | 1.67 | 3.074 |
| B5 .75 / .25 | .03212 | .00799 | 4 | 8 | 15 | 4.41 | 4.563 |
| B5 .50 / .50 | .03453 | .01244 | 4 | 6 | 16 | 3.97 | 5.024 |

An assignment enters the screen at .01 mass, .01 of a tail or .001 mass with ESS below 50. B1 imports the N9 selection rule into fixed parent budgets, so the allocator differs from the historical global N9 allocator. B4 applies .70 + .20 times the maximum of three risks, the complement mass share, its largest share of a parent tail, and its ESS shortfall below 50 divided by 50, clipped to [0,1]. The sparse study uses a weighted combination of those risks. Dense B4 can therefore be more conservative about the remainder. Fully selected parents keep the highest pilot mass code as a remainder. Infeasible splits lose their lowest priority code first. B5 averages two estimates of each complete parent integral on the linear scale. The original path gets the first coefficient and the split path covers every code once with the second coefficient. Integer sizes can differ from these coefficients. If fewer than six particles per population are available in that parent, B5 falls back to the unsplit path with weight one.

The [GROUP records](../log/N10_20261216/denseB1/run.log) show how protection can backfire. For T40 K=1 under B4, code 8 received 282 of 306 particles, leaving 8, 6 and 10 particles for codes 4, 1 and 2. None of those three can have ESS 50 at this dose. B1 instead gave them 54, 40 and 94. The B4 pilot showed weak precision despite complete support. The protocol prespecified B4 conditional on valid support and arithmetic, so the comparison keeps it and tests for losses relative to arm 0.

## Independent thermal diagnostics

[denseThermal1](../log/N10_20261216/denseThermal1/thermal.tsv) used 15 parent regions, all material at the terminal power. Each has eight ladders, two disjoint batches of four, 96 burn-in and 192 retained iterations. The 13-node grid gains 12 nodes using independent draws to estimate the variance of the log likelihood at each temperature. This pilot uses relative conditional Gaussian branch masses only. All evidence estimates use sampled likelihoods. The observation constant remains in every power increment. The log prior mass enters once per K. The [estimator](../R/kn_n10_thermal.R) computes uncertainty with whole ladders as independent units.

| Setting | Mean abs forward error | Mean abs reverse error | Mean abs TI error | Mean abs forward–bridge gap | R-hat and ESS passes | Terminal gap ≤.01 | Terminal ladder spread ≤.01 | Returns | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Independent temperatures | .04575 | .09132 | .16173 | .02570 | 1 | 5 | 1 | 0 | 1.560 |
| Neighbor exchange | .03124 | .06880 | .17797 | .02042 | 2 | 7 | 1 | 3,579 | 1.475 |
| Refined exchange plus linked moves | .02223 | .02906 | .02947 | .01737 | 10 | 7 | 1 | 3,276 | 2.914 |

The CPU column covers the ladder computations, with pilot and process overhead charged in the ledger. Exchange accepted 178,996 of 207,360 and 385,925 of 414,720 attempts. The last setting adds a supported marginal label proposal, full restoration and a corrected defensive jump as well as changing the grid. Its gain cannot be attributed to grid refinement alone. The T41 K=1 region improved from worst R-hat 1.064 to 1.006 with 214 returns, but its refined terminal ladder spread was .1171. The refined regional forward error was .01594 despite forward versus bridge agreement to .00345.

The [recorded diagnostics](../log/N10_20261216/denseThermal1/run.log) test likelihood, the first residual and its mode indicator, all variable label indicators and nonconstant conditional tail probabilities at reference endpoint cutoffs. Those cutoffs enter diagnostics only. Fixed scale, a structurally unique label and invariant conditional tail values have no mixing dimension. A sampled constant for a potentially variable statistic stays unresolved with infinite R-hat and zero ESS. This occurred in 9, 6 and 5 regions respectively. All 45 evidence calculations were arithmetically valid. Zero passed the combined mixing, return where applicable and evidence checks at all nodes. None replaced the primary normalizers.

## Scoring definitions

The [path code](../R/kn_n10_dense_paths.R) estimates each restricted normalizer from its initial prior mass and successive weighted likelihood increments. It takes the arithmetic mean of independent normalizers in each subcell and adds disjoint subcells. For B5 each path coefficient multiplies its own original subintegrals. Terminal particles inherit exactly those evidence shares. A restricted assignment probability is normalized only on the particle's actual supported set using feasible log scores. Exact Gaussian integration given the assignment yields the marginal conditional CDF. The root tolerance is 1e−11 in fitness units and the stream also verifies residual tail probability within 1e−7. No exact mixture probabilities enter the scores as estimates. The [reference code](../R/kn_n10_dense_model.R) evaluates them separately for comparison.

For explicit subcells, the original restricted kernel has a supported prior proposal, a constrained pair Gibbs update based on relative Gaussian branch integrals, complete conditional residual restoration and one corrected physical A/B proposal. Unsplittable whole parents use N8 moves unless C is enabled. C adds a pilot-targeted proposal preserving latent innovations, a symmetric two-site exchange and an independent linked-label proposal. The latter has .75 pilot and .25 uniform support, uses the reverse proposal correction at the marginal branch law, then restores physical values. The latent move cancels the Jacobian with the conditional SD ratios. Infeasible transpositions are self-transitions. Global proposal densities remain positive and include all bank components. The diagnostic C search contributes no particles. Its injected share is zero by construction. This does not establish C-only discovery on a sparse target.

The [scorer](../R/kn_n10_dense_score.R) records all eight cumulative log normalizers, all assignment probabilities, capped and uncapped count masses, broad marginals, scale-band mass and cumulative reference-weak mass. The material set includes estimates as well as reference probabilities ≥.01. Regional and monitored assignment log evidence use log Z plus the corresponding log mass. The terminal summaries include means, positive probabilities, both central 95% endpoints and mean ranks. T39 has a true tie at sites 2 and 4. The unmodified Spearman threshold .99 penalizes breaking exact ties even with negligible mean errors. Material sign changes have a separate indicator. No outer model, site history or latent shared parameter is present here.

At each dose, use four independent streams and a separate equal-parent, fixed-grid AIS comparison with no resampling. Both include every internal population in N. Require agreement with analytic truth, between all six stream pairs, with the previous dose and with the pooled independent method. The path limit is .005, the material regional and assignment log evidence limits are .01, and the other probability and fitness limits are .01. The first dose has no previous dose. Its change is encoded as infinity. Two successive full passes are required. A necessary failure at 4096 stops advancement. The matched arm 0 comparison is required for assignment protection. No 16384 claim can be made if that control is no longer eligible.

In results.tsv, old counts streams satisfying coverage, terminal particle ESS ≥max(100,.05N), maximum weight ≤.01, minimum material component and tail ESS ≥50, and integration. Ancestry counts streams satisfying every tail's founder ESS ≥10, largest founder share ≤.25 and population share ≤.75. Eligible is their intersection. Basic uses all four old passes and all accuracy comparisons except assignment log evidence. Full success also requires all four eligible, assignment log evidence and no lost previously passing material assignment. Lost, weakLoss and improved are stream-by-assignment counts compared with arm 0 at the same dose and stream index. The first counts crossings from ≥50 to below 50, the second declines greater than 20% from below 50 and the last rises to at least 50 from below it. A weak decline is a warning. These are comparisons across independent random seeds. They do not isolate a causal effect of a single update.

## Local C screen and pre-score decisions

[denseC1](../log/N10_20261216/denseC1/C.tsv) compared the A3+B4 pilot with and without the linked C kernel. In sixteen streams each, adding C lowered mean maximum mass error from .05335 to .04312 and mean maximum endpoint error from .01473 to .01292. Mean absolute log Z error went from .05856 to .05934. Each passed the ancestry checks in 8/16 and the material assignment and tail ESS checks in 0/16. The original and linked computations used 3.239 and 3.172 s respectively alongside a shared 2.600 s pilot. Those differences do not establish an accuracy or speed gain.

[denseCheck1](../log/N10_20261216/denseCheck1/run.log) exercised all nine methods on T39 and T42 with engineering seeds at N=256. All 18 blocks passed finite path, integration and shape assertions. No stream passed all precision checks. The binding choice remains A3 with two populations, B4 and full C as prospectively specified. No threshold was changed. Before scoring, a single price-vector correction charged the extra independent pilot to arm 3 because C also uses its label masses. The original engineering source remains archived. The correction does not alter sampling, eligibility or random keys.


## Development seal

SHA-256 hashes recorded and verified before scoring.

```text
1d3e35c7d5ccb421d3d19430d642a06bd7989254f1c95fb9d9d74d4dbc7d6a97  PLAN_OL1d_N10.md
9d76bb6b356562d1f9d60e6993bdf73b112f6a8ef4367685a3d59fcde00e309e  design/D1d_N10_dense.md
2ccdec8bf385b5d9411ba6a195d0227ffc4774750f348c231b12940ca8a63441  R/tests/kn_n10_dense_main.R
df44f32b3cbfd7fec99ddd0526d9413c9cdfaefcc7197b3803c450b4976aa884  R/tests/kn_n10_dense_reserved.R
9ee68698aeb9c866df5089ae4cc3122a5c4ca2afc148425a68b061e0ad06498a  R/tests/kn_n10_dense_A.R
8195d4519bce807a31d8ce36205e8b50cf642a355bd7cb5d36986da3b8b63f51  R/tests/kn_n10_dense_B.R
abddc0eb9b2bc240d756423daace8a90c72b280bd81bc91519ea22f4e00e9b71  R/tests/kn_n10_dense_C.R
9028cad8a7003dcdaa929d2733ccf4d5d93a57b3eec411a00ee27d5f3db72fe5  R/tests/kn_n10_dense_thermal.R
d79788457f6986e9ec8b8310da0c716f563986bf3aea1e23b1c5ed49fe1bdb52  R/tests/kn_n10_dense_ref.R
8195a97fa0ebb0d6a26812f4ea9d5f545e8280af931e1e45f4d490c76f0de2b1  R/tests/kn_n10_dense_check.R
41090acbfd23dae50c7e1ec72e368d60628a5b9df92c498b38b6cf91712b5d7c  R/tests/kn_n10_dense_init.R
87342dbb3dabc1ca8f1c5c0724fc68fbf4207d79227dcaefc32c3675b29e1f04  R/kn_n10_dense_model.R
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
d88e243aff8656a61a81416914f50c00933ba04dd7e58bf12cc5d0e7c626b038  R/kn_n9_evidence.R
858042dcf8fc36418dd2a4adfa0a1a23079fd696eb4bbed73ce8502b2c12886d  R/kn_n10_dense_pilot.R
4436e4b12ed262eb07ec01a99a30f5545f1c6557e92830eeddd79990b6b72ede  R/kn_n10_dense_paths.R
4589fff29e2f8d6991b0b15f29a14451f01cd02969332b1361964faea9c3e1c4  R/kn_n10_dense_score.R
df2d71036fab18c9c9b1f69b3a73280da6985c4c2942fd057eb958984639e563  R/kn_n10_dense_screen.R
074735f432a39cc12aa3721ffd924ed0237822647c3b1ba441013cc670d5597b  R/kn_n10_dense_thermal.R
0adfa4fa84c3cab8c852f2d72efb2d2ee1e3a0eb67083e6f67a57ea1fdb0b09c  R/kn_n10_thermal.R
c882c0b69d8065b3cec1d8d4282a855541e0f6bdfb5e6aa295b0de7eee923096  log/N10_20261216/denseTruth1/truth.tsv
4af575fd774634875e05839d545c12a7a9f65a70aba07051920e12cad71a3aaa  log/N10_20261216/denseA1/A.tsv
5e3c1463219dff73417cc239e7fda4187353fbd37635efee4a3e289c09c9a587  log/N10_20261216/denseB1/B.tsv
417368a15c67198fb998d9d8102e7eec21900165f0cac693424eb89dfd6a740f  log/N10_20261216/denseC1/C.tsv
cbe599b143d8964e2f782de1e8012ee9722c17c097f3fe390d123cb4683d6900  log/N10_20261216/denseThermal1/thermal.tsv
c95bcb62794659113c37512fe758b8ca672c7802a716cfcd48c5818a5e1a89bb  log/N10_20261216/denseCheck1/run.log
```

The [independent layout check](../log/N10_20261216/numericDense2/run.log) passed all 448 combinations of four inputs, four A settings, seven B choices, two population counts and two doses. The minimum observed slack over a binding floor was .000484858. The maximum conditional mask and coverage error was 4.18×10⁻¹⁵. This also independently recovered the planted T39 particle and founder statistics. The first independent attempt [numericDense](../log/N10_20261216/numericDense/run.log) stopped at a package build-version warning before arithmetic. Both attempts are charged separately. All 44 entries above were rechecked after this independent control and before the main invocation.

## Development outcomes

The [denseMain1 result table](../log/N10_20261216/denseMain1/results.tsv) has 96 rows. The [run log](../log/N10_20261216/denseMain1/run.log) contains the actual draws' summaries, including independent AIS under index 8. No arm met even the basic full comparison at any dose. All 32 configurations stopped at 4096 and none qualified for 16384. Across the 128 primary streams per dose, 0, 16 and 59 were individually eligible at 256, 1024 and 4096. Ancestry alone passed 66, 120 and 128. Old eligibility gave the same 0, 16 and 59 as the intersection. All 96 rows had finite monitored components, and the largest measured tail integration residual was 8.21×10⁻¹⁰.

### Equal N of 4096

Counts refer to four fixtures per arm and sixteen streams per arm. Log Z counts terminal then full path truth passes. Q counts pooled endpoint truth then maximum pairwise spread passes. The last three counts measure paired assignment precision changes, so a stream can contribute more than once.

| Arm | Eligible | Min component ESS | Min tail ESS | Min founder ESS | Log Z | Q | Lost | Weak loss | Improved |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 N8-6 | 12 | 35.52 | 80.53 | 79.04 | 3 / 1 | 4 / 2 | 0 | 0 | 0 |
| 1 A | 12 | 21.06 | 89.80 | 85.80 | 3 / 1 | 4 / 2 | 1 | 2 | 1 |
| 2 B | 4 | 5.77 | 21.59 | 21.16 | 0 / 0 | 4 / 2 | 49 | 6 | 0 |
| 3 C | 11 | 13.71 | 86.25 | 81.57 | 1 / 1 | 4 / 2 | 2 | 3 | 2 |
| 4 A+B | 3 | 5.35 | 19.41 | 17.56 | 0 / 0 | 4 / 2 | 44 | 6 | 0 |
| 5 A+C | 12 | 21.94 | 97.15 | 91.74 | 2 / 1 | 4 / 3 | 1 | 2 | 1 |
| 6 B+C | 3 | 4.49 | 15.95 | 15.55 | 3 / 2 | 4 / 2 | 48 | 6 | 0 |
| 7 A+B+C | 2 | 3.86 | 25.82 | 21.65 | 1 / 1 | 3 / 1 | 42 | 7 | 0 |

| Fixture | Eligible /32 | Top particle ≤.01 | Material component ESS ≥50 | Tail ESS ≥50 |
|---|---:|---:|---:|---:|
| T39 | 16 | 26 | 16 | 16 |
| T40 | 6 | 32 | 6 | 19 |
| T41 | 28 | 28 | 32 | 32 |
| T42 | 9 | 19 | 9 | 16 |

All 128 terminal ESS values exceeded the required 204.8. Across T39, the first upper tail's worst founder ESS went from 4.21 at 256 through 10.08 at 1024 to 15.55 at 4096. Its maximum founder shares were .433, .266 and .187. At 4096 the largest population share over all four cases and tails was .3885. This control did not reproduce a persistent founder-dominated tail at 4096. The injected T39 grouping remains the positive control. A passing ancestry threshold coexisted with insufficient component and even tail ESS.

In T40 arm 7 the K=1 budget was 2448. The protected remainder for code 8 took 2294. Explicit codes 4, 1 and 2 received only 44, 34 and 76. At stream 1 the ESS for code 1 declined from 168.14 to 26.31 and code 4 from 207.80 to 23.69. Across the four arms containing B, 183 stream-by-assignment comparisons fell below 50 after satisfying that threshold in arm 0 and none moved in the opposite direction. The corresponding counts for arms 1, 3 and 5 were four losses and four gains. Thus a large floor preserved support while starving selected codes. T42 also had five raw sampled omissions with up to .00018742 total reference probability. The conditional estimator kept the material assignment probabilities finite. This raw omission diagnostic is distinct from the monitored log evidence error.

### Accuracy versus repeatability

These counts out of 32 require agreement over all applicable coordinates and powers at 4096. The spread column uses the maximum discrepancy over six stream pairs. Refinement compares pooled 4096 with pooled 1024. AIS compares independent pooled estimates at 4096.

| Requirement | Truth | Spread | Refinement | AIS |
|---|---:|---:|---:|---:|
| Full log Z path | 7 | 0 | 1 | 3 |
| Material regional log Z | 0 | 0 | 0 | 0 |
| Monitored assignment log Z | 0 | 0 | 0 | 0 |
| Probabilities including weak mass | 23 | 0 | 1 | 4 |
| Fitness means | 32 | 32 | 32 | 32 |
| Positive probabilities | 32 | 20 | 31 | 31 |
| Endpoints | 31 | 16 | 30 | 26 |
| No material sign flip | 32 | 32 | 32 | 32 |
| Rank | 26 | 23 | 25 | 26 |

The smallest maximum path spread was .01622 against .005. Even the best regional and assignment truth errors were .01246 and .02307 against .01. T42 arm 7 was the single pooled endpoint truth failure at .01785. The worst between-stream endpoint discrepancy reached .05382. Arm 5 had the smallest mean maximum pooled endpoint error across these fixtures, .00135. It still missed one endpoint spread check and all regional evidence checks. None warrants promotion.

### Measured price

CPU is cumulative through 4096 over four fixtures, with the applicable pilot charged once per fixture for each hypothetical standalone arm. Physical executions reused pilots and the independent control. The same measured receipts therefore appear in multiple standalone prices. Summing those prices would double count work. Match each arm to the greatest tested dose within the same fixture's arm 0 price at 4096. In T39 to T42 order those budgets were 2.509, 2.028, 1.165 and 2.224 s. The independently measured AIS supplements were 2.131, 2.050, 1.275 and 2.056 s.

| Arm | CPU s | Matched doses T39 / T40 / T41 / T42 | Matched eligible /16 | Matched endpoint truth /4 |
|---|---:|---|---:|---:|
| 0 | 7.926 | 4096 / 4096 / 4096 / 4096 | 12 | 4 |
| 1 | 8.620 | 1024 / 1024 / 1024 / 1024 | 4 | 4 |
| 2 | 13.665 | 256 / 256 / 1024 / 256 | 0 | 2 |
| 3 | 9.231 | 1024 / 1024 / 1024 / 1024 | 4 | 3 |
| 4 | 13.740 | 256 / 256 / 1024 / 256 | 0 | 2 |
| 5 | 9.113 | 1024 / 1024 / 1024 / 1024 | 4 | 4 |
| 6 | 13.828 | 256 / 256 / 1024 / 256 | 0 | 3 |
| 7 | 13.963 | 256 / 256 / 1024 / 256 | 0 | 3 |

Including the AIS expense in both price ceilings and tested candidates raises every nonbaseline matched dose to 1024 or keeps it there. No matched configuration under either comparison passed all gates. Timings are local and include finite timing resolution and first-use overhead. Across the [actual ledger](../log/N10_20261216/cpu.tsv), denseTruth1 consumed 7.252 s, denseA1 17.782 s, denseB1 35.102 s, denseThermal1 plus denseC1 and denseCheck1 49.102 s, and denseMain1 87.777 s. Total local dense CPU was 197.015 s including static and split guards. Independent audit and coordinating runs are separate ledger entries.

For reproduction use the [frozen invocation](../log/N10_20261216/denseMain1/invocation.txt) under the shared launcher in the study directory. Filter results.tsv on n=4096 for these tables. STREAM rows in run.log have case, arm, N, stream, old and ancestry indicators, limiting component, particle ESS and maximum, component ESS and founder ESS, then tail ESS, founder ESS and top founder, population and regional shares. TAIL retains seven values per coordinate side in lower then upper order, particle ESS followed by ESS and maximum at founder, population and region levels. REGTAIL retains parent index, side index, contribution share, particle ESS, founder ESS and share, population ESS and share. GROUP lists whole or split counts, coefficients, floor and supported zero-based codes. TRADE reports stream, code, baseline and current ESS. MATCH contains the measured standalone CPU ceiling and dose.

## Single reserved opening

After the 20:29:50 EST release seal on 16 December 2026, all 60 algorithm and 283 holdout manifest entries verified. The [holdout manifest](../log/N10_20261216/holdout.sha256) SHA-256 was `fee5ec8abcecb958393d468e9d1a4962e322fc2d870364e43295c129bd3fd0f7`. The frozen [denseHeld1 invocation](../log/N10_20261216/denseHeld1/invocation.txt) ran once without retries. The [96 scored rows](../log/N10_20261216/denseHeld1/results.tsv) and [stream diagnostics](../log/N10_20261216/denseHeld1/run.log) retain all failures. No arm passed the basic or full comparison at any dose. All 32 configurations stopped at 4096. The single opening supplied no basis for changing the development decision.

At 256, 1024 and 4096, respectively, 0, 16 and 64 of 128 primary streams were eligible. All streams satisfying the prior quality criteria also met the ancestry conditions. Ancestry alone passed 79, 110 and 128 streams. T42 arms 0 and 5 at 256 flagged missing monitored support with infinite between-stream assignment log evidence error. No such flags occurred at the other doses. At 4096, eight raw samples omitted some assignments, with at most .000221 total reference probability omitted. Conditional support and raw assignment frequency are distinct. The largest measured integration residual over all scored rows was 7.93×10⁻¹⁰ or less.

### Reserved results at N = 4096

Log Z and Q use the same paired columns as in development. No weak or previously passing assignment improved to ESS 50 from below. CPU includes applicable training and all three refinements across the four fixtures, with the shared AIS check priced separately.

| Arm | Eligible /16 | Min component ESS | Min tail ESS | Min founder ESS | Log Z terminal / path | Q truth / spread | Lost | Weak loss | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 N8-6 | 16 | 61.91 | 136.40 | 121.00 | 2 / 0 | 4 / 2 | 0 | 0 | 7.314 |
| 1 A | 14 | 37.00 | 108.03 | 106.08 | 2 / 2 | 3 / 2 | 3 | 0 | 7.880 |
| 2 B | 2 | 3.05 | 15.49 | 15.01 | 3 / 0 | 4 / 1 | 56 | 0 | 12.820 |
| 3 C | 12 | 23.84 | 112.22 | 106.22 | 2 / 2 | 4 / 2 | 5 | 0 | 8.352 |
| 4 A+B | 3 | 2.74 | 13.24 | 12.86 | 0 / 0 | 4 / 2 | 56 | 1 | 12.490 |
| 5 A+C | 12 | 29.31 | 99.11 | 94.56 | 3 / 3 | 4 / 2 | 4 | 1 | 8.278 |
| 6 B+C | 1 | 2.92 | 11.28 | 10.89 | 0 / 0 | 4 / 1 | 60 | 2 | 12.704 |
| 7 A+B+C | 4 | 3.19 | 11.12 | 10.79 | 0 / 0 | 3 / 1 | 54 | 4 | 12.682 |

T39 to T42 had 16, 16, 26 and 6 eligible streams out of 32 each. Terminal ESS passed in 128/128, maximum particle weight in 89/128, material component ESS in 64/128 and tail ESS in 81/128. Worst tail founder and population shares were .24014 and .45326 or lower. T39 first upper tail founder ESS minima were 3.23, 9.32 and 12.86 with corresponding maximum shares .480, .268 and .193. The ancestry problem was visible at lower doses. At 4096 the binding losses involved component and tail precision and evidence agreement. Across B-containing arms, 226 paired stream-assignment comparisons dropped below ESS 50 from a passing baseline, versus 12 across A, C and A+C together. These counts can include the same baseline assignment in multiple arms.

| Requirement | Truth /32 | Spread /32 | Refinement /32 | AIS /32 |
|---|---:|---:|---:|---:|
| Full log Z path | 7 | 0 | 0 | 5 |
| Material regional log Z | 0 | 0 | 0 | 0 |
| Monitored assignment log Z | 0 | 0 | 0 | 0 |
| Probabilities including weak mass | 24 | 0 | 3 | 5 |
| Fitness means | 32 | 32 | 32 | 32 |
| Positive probabilities | 32 | 19 | 28 | 32 |
| Endpoints | 30 | 13 | 25 | 19 |
| No material sign flip | 32 | 32 | 32 | 32 |
| Rank | 31 | 21 | 28 | 31 |

T39 arms 1 and 7 had pooled endpoint errors .01211 and .01137 against .01. The maximum endpoint spread was .06404. The largest path error against truth was .02133 and the maximum path spread .14241 against .005. Even arm 0, with all 16 streams individually eligible, failed the regional and assignment log evidence tests. No independent evidence estimate replaced those values.

For T39 through T42 the matched arm 0 ceilings were 2.424, 1.891, 1.078 and 1.921 CPU s. All arms without B other than the baseline matched at 1024 in each case. Arms containing B matched at 256, 256, 1024 and 256. The independent AIS supplement totaled 7.145 s. No matched dose qualified. The physical [CPU ledger](../log/N10_20261216/cpu.tsv) records 6.062059 s static, .303291 s split and 74.437898 s sampling and scoring for denseHeld1, totaling 80.803248 CPU s. The [development report](../log/N10_20261216/dense_dev.md) remains intact as the prefix of this report.
