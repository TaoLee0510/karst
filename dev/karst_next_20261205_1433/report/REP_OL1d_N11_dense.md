# N11 dense artificial study

This report covers the four small known-truth targets in the [approved plan](../PLAN_OL1d_N11.md). The dense implementation role used gpt-6.3-astra high, alongside the mathematical and independent numerical roles. The original [prospective definitions](../design/D1d_N11_dense.md) have SHA-256 `5e44442548c2a716d2e921cf642b2967dc1c22b2de5e42ef8c713f5e2d7917f2`. The coordinating study owns historical replay, the sparse problems and the earlier thermal diagnostic. This report uses no empirical inputs. There is no outer model in these four controls.

## Reference truth

The [denseTruth1 archive](../log/N11_20261216/denseTruth1/truth.tsv) uses all 16 assignments of four B1 labels at twelve powers, including the eight scored checkpoints. K is the number of broad labels, capped at three. The negative K row gives the full mixture and each other row gives a regional integral, its normalized mass and conditional assignment probabilities. The likelihood includes its normalization and the factor 2.7. Under each assignment, Gaussian conditioning on each adjacent pair gives the conditional distribution of the residuals and the two marginal endpoints of exp(e_i)−1 after mixing. The [independent numerical check](../log/N11_20261216/numericCompare/run.log) matched 240 rows and 20 terminal endpoint groups. Maximum absolute discrepancies were 1.50×10⁻¹³ for log evidence, 1.51×10⁻¹⁴ for probabilities and 2.47×10⁻¹² for fitness summaries or less.

| Case | log Z | Broad at site 1 | Mass of codes below .01 | Number below .01 |
|---|---:|---:|---:|---:|
| T43 | −5.167385 | .751651 | .013090 | 9 |
| T44 | −5.571233 | .025438 | .025438 | 8 |
| T45 | −2.592383 | .100350 | .018314 | 6 |
| T46 | −3.100950 | .109774 | .011416 | 8 |

T43 has observation correlation .92 within each pair. Its K=0 mass is 2.28×10⁻³⁶, while K=2 has mass .865699. T44's eight individually weak codes supply the whole broad-first mode with probability close to .025. Its [forced resampling control](../log/N11_20261216/denseTruth1/run.log) gives one such particle initial weight .92 and spreads .08 over 511 narrow-first particles. The actual residual-stratified draw produced 471 copies of that founder. At the first upper endpoint, particle ESS was 471.35, founder ESS was 1.00075 and top founder share was .999625. This establishes the diagnostic response under a deliberately concentrated input. The ordinary scored paths have no injected founder dominance. T45 has nearly equal K=0 and K=1 masses of .4744 and .4054. T46 fixes the narrow scale at .00015 and mixes competing K=1 and K=2 states under correlation .42.

## Algorithms

The [pilot](../R/kn_n11_dense_pilot.R) starts with N8 schedules and the N10 four-population risk bundle. It then trains four additional independent 128-particle paths per K to estimate local covariance, conditional precision, evidence variation and stages requiring extra moves. The development candidate comparisons have independent keys. Training supplies proposal parameters and thresholds only. For pilots the common K masses come from the training bundle. No reference mixture probability or reference score enters candidate ranking.

The [path implementation](../R/kn_n11_dense_moves.R) uses the N8-6 transition on whole parents, with the exact local fixed-scale binding used in N10. A strict subcell instead admits only its supported labels in the full-support reference proposal and conditional pair refresh. The physical bank proposal has a full forward and reverse correction. Existing A/B bank centers use the inherited .01 proposal design anchor. All density ratios and restoration steps use the actual fixed scale, including T46. The separate diagnostic search supplies no centers to these kernels. Its injected share is zero by construction. Shared parameters and free scales are absent. The full four-coordinate update tests the correlated local block only.

A1 rotates residuals and independent Gaussian innovations at the prior SD for each current label. It shrinks the angular bracket about the current point until the full powered likelihood exceeds the random slice level. A2 uses a symmetric random walk in standardized residual coordinates with covariance proportional to .9 times the weighted pilot covariance plus .1 times the identity. The Gaussian reference ratio and full powered likelihood ratio are retained. A3 combines both and proposes a supported assignment from equal parts restricted prior and pilot mass. Its marginal branch ratio includes the reverse proposal probability and it restores residuals from the exact conditional Gaussian. Blocks cycle among one site, a neighboring pair and all four sites. The movement counts track first-label direction changes and returns to the initial label after departure. They are path diagnostics, not independent return counts for a stationary Markov chain.

B1 adds a move before resampling when the frozen risk flag is active. It activates at all powers ≥.25 or earlier if a training path has fewer than 32 effective founders or a largest particle share above .1. B2 samples from equal parts current weights and equal total mass for each positive-mass founder while retaining within-founder weight ratios. For sampled indices i, it keeps the correction w_i/(N q_i), adds the log of the sum of corrections to the evidence and divides the weights by that sum. Descendants retain their original founder IDs. The [independent auxiliary check](../log/N11_20261216/numericAux/run.log) found a dense discrepancy of 4.45×10⁻¹⁶ or less. RESET records hold the pre- and post-resampling mass, particle ESS, founder ESS and largest founder share for every tail using terminal label-conditional probabilities at frozen pilot endpoints. These are diagnostics for eventual tail exposure. Final scores integrate over the conditional assignment probabilities at each stream's own endpoints.

B3 and C3 use independent populations covering the whole supported set. Their initial label law mixes equal shares of the restricted prior and a pilot influence distribution. B3 targets each code's largest pilot tail share. C3 targets pilot mass scaled by the square root of 50 divided by estimated code ESS, with denominator at least one. Residuals initially follow the label-conditional prior. Correct by the full prior-to-proposal density ratio and include its arithmetic mean in evidence. The original and auxiliary unnormalized estimates combine linearly with the actual integer allocation fractions. Each path has two independently seeded populations. B4 uses .35, founder correction and a .20 auxiliary share. When two auxiliary types occur together, each has distinct founders and the original path stays positive. These dense tilts affect the label law at initialization and can be attenuated by early conditional refreshes.

The dense population identifier distinguishes each independently initialized pair member within its parent, split and auxiliary path. This inherited counting differs from grouping the first member across all parents and all second members together. Population concentration limits must be interpreted at the implementation's grouping level. The dense founder correction uses no tail-specific tilt in B2. The dense auxiliary reference tilts assignment probabilities. Their scope differs from the sparse tail-dependent selection and shifted innovation proposals.

C1 protects each selected code and the complement simultaneously. For code j its pilot efficiency is .8 times the ratio of conditional code ESS to the greater of one and the expected pilot code count, capped at .8. A group's predicted per-particle efficiency is the minimum of its total weighted efficiency and each protected member's efficiency times its within-group pilot probability. With two populations, reserve at least two particles per population and round ceil(50/efficiency) up to an even count. Retain lower-priority assignments in the complement until all requirements fit. Fall back to the whole region if no split fits. C1 allocates the surplus by pilot probability. C2 scales the probability by the pilot relative SD of the estimated code integral plus .01 and divides by a square-root cost proxy depending on transitions and the fraction of codes in the group. C4 chooses the larger predicted minimum protected ESS between feasible C1 and C2, otherwise C3 if a protected code is weak and the auxiliary fits, otherwise C0. GROUP records retain proposed, feasible and unresolved precision information. Meeting a predicted floor does not guarantee the measured ESS.

## Independent selection

The [screen implementation](../R/kn_n11_dense_screen.R) uses four streams per fixture and setting at 1024 total particles. For each fixture, one point is charged per stream failure type, covering particles, monitored code precision, tails and ancestry. Add one point for each protected stream-code pair losing ESS 50 from a passing baseline, and each decline greater than 20% from below 50. Include log(1 + range / limit) for terminal evidence, raw endpoints and common-mass endpoints and log(1 + CPU / baseline CPU). Sum over the four fixtures. Each family compares its own independently seeded baseline and ranks only the interventions. Baseline scores are descriptive because self-comparison incurs no paired losses. Cost here covers sampling and evaluation. Shared training is billed separately. The ESS rate divides the sum of terminal stream particle ESS by that setting's CPU.

The [A screen](../log/N11_20261216/denseA1/A.tsv) used 3.305 seconds of shared training. The shape and raw columns count fixtures meeting a .01 endpoint range. Lost and weak count protected stream-assignment comparisons. The first-site movements and returns describe transition volume along tempering paths. A1 ranked first among interventions even though A3 had more shape passes.

| Method | Score | Lost | Weak | Shape /4 | Raw /4 | Up | Down | Returns | ESS/s | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| A0 | 41.489 | 0 | 0 | 3 | 3 | 54119 | 55747 | 51823 | 4549 | 2.272 |
| A1 | 72.309 | 7 | 20 | 1 | 2 | 54073 | 55681 | 51829 | 2540 | 3.839 |
| A2 | 86.940 | 11 | 30 | 1 | 1 | 54486 | 56186 | 52317 | 3726 | 2.643 |
| A3 | 93.466 | 10 | 38 | 3 | 2 | 59733 | 61861 | 57759 | 2192 | 4.373 |

## Numerical review and pilot interruption

[Independent transition reconstruction](../log/N11_20261216/numericDenseMoves/run.log) checked 4,608 proposals including 1,622 bracket and 1,141 random-walk rejections. Maximum physical discrepancy was 1.39×10⁻¹⁶. [Allocation reconstruction](../log/N11_20261216/numericLayout/run.log) checked 300 layouts with a maximum discrepancy of 2.23×10⁻¹⁶. It also recovered all 471 descendants in T44. [Scoring checks](../log/N11_20261216/numericScoring/run.log) reproduced common-mass endpoints within 2.21×10⁻¹² and exercised the two loss boundaries and improvements.

The first [B pilot](../log/N11_20261216/denseB1/run.log) stopped at the finite-score assertion after all candidate trajectories had been logged. At T46 the .30 auxiliary setting in stream 3 had represented conditional mass 8.82984×10⁻¹⁷⁴ for zero-based code 11. Combined B4 in stream 1 had 1.74265×10⁻³¹⁸ for code 7. Each was strictly positive. Both the numerator and denominator of ESS underflowed to zero when squared. These codes entered the common protected set from other streams. For example, at .25 pre-move threshold, stream 2 had code 11 mass .001304 with ESS 1. At .50, stream 4 had code 7 mass .001369 with ESS 1.69. The resulting nonfinite ESS values prevented the B ranking. The A screen also had two unprotected nonfinite diagnostic values. Some interim and regional diagnostics in the B, C and engineering runs had the same problem. All original receipts remain in the ledger.

After mathematical escalation the [N11-local correction](../R/kn_n11_dense_stable.R) divides a weight column by its maximum before computing ESS if that maximum is strictly positive and below 10⁻¹²⁰. The ratio is scale invariant. Zero represented mass remains zero ESS. No weight feeding the estimator, gate threshold, target or proposal density changes. This correction alone cannot restore the relative precision of subnormal weights. The retained finite A and C choices use their original pilot timing. The B pilot requires a complete finite replacement ranking with the same seeds. The remaining independent check and replay use the original membership rules.

The [192-bit represented-weight comparison](../log/N11_20261216/numericTinyESS/run.log) matched ESS within 3.13×10⁻¹³ across all 32 columns and reproduced the archived probabilities within 5.56×10⁻¹⁷. The [independent density calculation](../log/N11_20261216/numericTinyRaw/run.log) normalized the supported prior times Gaussian densities at high precision before rounding. It obtained masses of 8.829844599461×10⁻¹⁷⁴ and 1.742654200709×10⁻³¹⁸. Each affected column had 84 positive contributions before conversion to binary64, and one represented positive contribution. Both versions gave ESS 1 at reporting precision. Thus rescaling recovers the relevant ESS here without making the subnormal probability exact.

## Bilateral allocation screen

The [C screen](../log/N11_20261216/denseC1/C.tsv) used 3.283 seconds of common training. Tail failures count streams out of 16. Shape and raw count cases out of four. All candidates failed the stricter screen minimum ESS over every protected code in every stream, including weakly estimated codes. All met the ancestry checks. C1 had one previously adequate protected code drop below 50 and 18 weak losses, both below the other active choices. C2 passed the shape check on four fixtures yet had eight particle quality failures. C1 ranked first among interventions.

| Method | Score | Lost | Weak | Tail failures | Shape | Raw | ESS/s | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| C0 | 42.662 | 0 | 0 | 6 | 1 | 2 | 4701 | 2.204 |
| C1 | 58.040 | 1 | 18 | 2 | 2 | 2 | 2101 | 3.924 |
| C2 | 78.096 | 6 | 28 | 1 | 4 | 3 | 1857 | 3.923 |
| C3 | 91.034 | 8 | 36 | 7 | 1 | 1 | 2797 | 3.582 |
| C4 | 69.706 | 7 | 22 | 1 | 2 | 2 | 1714 | 4.441 |

For example, at T43 under C1 the K=2 parent received 644 of 1024 particles. Codes 9, 5, 6 and 10 received 158, 170, 126 and 126 each. The remaining 64 supported codes 3 and 12 together, with predicted limiting ESS 51.2. The K≥3 parent with 252 particles lacked a feasible supported split and remained whole, with predicted limiting ESS 2.42. Feasibility of one split does not resolve the other parent.

## Same-seed verification and selection seal

Across the [A](../log/N11_20261216/denseA2/run.log), [B](../log/N11_20261216/denseB2/run.log), [C](../log/N11_20261216/denseC2/run.log) and [engineering](../log/N11_20261216/denseCheck2/run.log) replays the numbers of compared training, transition, diagnostic and score records were 1,157, 3,306, 2,532 and 741. Comparing all corresponding fields except the specifically affected ESS entries showed no differences. This includes 3,720 path records and 288 candidate stream records. Four nonfinite assignment ESS entries became 1. One additional finite assignment ESS changed by about 10⁻¹⁵. In the resampling proxies 227 nonfinite ESS values and 342 finite values changed. In regional tail checks 24 nonfinite and 17 finite ESS values changed. The finite changes include cases where squaring near the lower range gave low precision before complete underflow. The replay logs had no remaining NaN values. A and C matched all non-timing screen columns, excluding their time-dependent scores and rates. Their choices did not change.

The [B screen](../log/N11_20261216/denseB2/B.tsv) on the corrected implementation used 3.305 seconds of common training. Pre counts extra pre-resampling moves. Resets count resampling events. Shape and raw count fixture passes as above. All nine choices met the individual ancestry limits in all streams at this dose. No setting met the minimum pilot ESS over the entire protected union. B13 selected the .50 resampling threshold with additional pre-resampling moves. The .30 auxiliary path was the next ranked intervention.

| Method | Score | Lost | Weak | Tail failures | Shape | Raw | Resets | Pre | ESS/s | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| B0 | 45.657 | 0 | 0 | 8 | 3 | 2 | 118 | 0 | 4699 | 2.268 |
| B11 .25 | 146.175 | 24 | 72 | 7 | 2 | 2 | 26 | 24 | 3355 | 2.146 |
| B12 .35 | 115.183 | 15 | 55 | 6 | 1 | 1 | 59 | 45 | 3925 | 2.106 |
| B13 .50 | 83.798 | 6 | 32 | 8 | 1 | 1 | 113 | 77 | 4637 | 2.203 |
| B2 | 94.392 | 8 | 42 | 8 | 2 | 2 | 139 | 0 | 4569 | 2.121 |
| B31 .10 | 89.784 | 7 | 38 | 6 | 3 | 3 | 208 | 0 | 2947 | 3.552 |
| B32 .20 | 94.061 | 8 | 42 | 7 | 2 | 2 | 217 | 0 | 2692 | 3.629 |
| B33 .30 | 86.099 | 10 | 32 | 7 | 2 | 2 | 234 | 0 | 2767 | 3.643 |
| B4 | 128.477 | 19 | 62 | 8 | 2 | 2 | 104 | 72 | 2113 | 3.574 |

The [frozen choices](../R/tests/kn_n11_dense_choice.R) are A1, B13 and C1 for every fixture and dose. The coordinating review requested a second common-mass shape contrast before scoring. The [comparison code](../R/kn_n11_dense_score.R) fixes region masses to the same truth for each stream and then to the same four-stream pooled primary estimate. Shape is the larger of the two maximum endpoint ranges and must be ≤.01. Neither diagnostic changes the estimated masses. The joint protected set includes all eight primary arms across all four streams at a dose, the independent training set and truth. The external AIS control stays separate. The common set is used for both loss tests. The existing material assignment log evidence gate remains at .01 and unionLogZ reports the broader terminal diagnostic. The seal below covers the inactive validation driver as well as the scoring algorithms and pilots.

```text
b8ba498ebf525312a3c874c86d8956f94eb86b065d0087854d32307ac8eef8e0  PLAN_OL1d_N11.md
5e44442548c2a716d2e921cf642b2967dc1c22b2de5e42ef8c713f5e2d7917f2  design/D1d_N11_dense.md
31ff7efa06c708a1b40ca1a04b83c570320273ca0c967dfade097520a32e964e  R/tests/kn_n11_dense_A.R
0bd8a18dbff4aeb13fe4497f0f4349e25d73f2689f9dce5278349d380d3ef7dc  R/tests/kn_n11_dense_B.R
0845aeb2f857943443984c55d58077ff16c9307613a405ebbd45326e230c78b3  R/tests/kn_n11_dense_C.R
e81efe7d9e67ba755d0518bb8c0a5a3c4a0dd959e29f70c74904dac0b71fc698  R/tests/kn_n11_dense_check.R
31d3a994e343f15d8bac92bdfb39e8e6b7d8cb4fe0cbc1b0f695e67efa11fba6  R/tests/kn_n11_dense_ref.R
8ccdb5f8711fb77ea3c647e1d7811113f85ef01d3b4318bfed25fb14a752e3d9  R/tests/kn_n11_dense_main.R
f1b732e8d655b397bc21d0bc8993d9b205a541cf7ab2be1ca55b44b7762e636b  R/tests/kn_n11_dense_reserved.R
b0bdb532a4fae4315d85c8ed2b6281443cc84a4bb78b9000c999d34e30eb50bc  R/tests/kn_n11_dense_stable_A.R
d12d1ecf1401b223ac8419fca07cd03423cc4133a0f3b9107b05f837882ffd5a  R/tests/kn_n11_dense_stable_B.R
96c62ae7116b69b5383c1a146d7422c4d491ffe6cb2fd25a88b836a46fb84673  R/tests/kn_n11_dense_stable_C.R
9e18b49e5f0f4309a36e8a86a2e040cc2b3c8e0c6ca3d7bf07a887edd11dd6c3  R/tests/kn_n11_dense_stable_check.R
b74e673b3dc0fb73406e7b9457c29b526f7578eefc485bd5aaccc0255e88b859  R/tests/kn_n11_dense_init.R
37c0e356f0beef5c6cf50b0cfa4a692c1bd3da78b9d8e4542986886d2c45d5e3  R/kn_n11_dense_model.R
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
06f0ed655f4e50a4543e4014c4f6cc734e157d94bdddbdd63fe05673e70c2d97  R/kn_n11_dense_stable.R
610faf7ef4c6edbae886d9cdf4a9f038c1eddd573cf42af4278fe7ecfc3ee814  R/kn_n11_dense_pilot.R
a689d704f21100368c0133068fa82369445fef53e121d80e66b16a776848715b  R/kn_n11_dense_moves.R
c19e710b6de0b8404224de6b0a240a6796c85e89b7f190c25ef530db0db85782  R/kn_n11_dense_screen.R
d851a252f1865301ec508736d5e0fc14ea1e5a716c10e179156e9513e733b30f  R/kn_n11_dense_score.R
671dbfb8f75202c6b0477734ce924ff5dd4c55e2cea795ab03a4c801740d8ddb  R/tests/kn_n11_dense_choice.R
1a4c63025d682273268fec48f96470cdb8d3f9446831a5830fc3990041687990  log/N11_20261216/denseTruth1/truth.tsv
7cf7288f34719c3df297813a4e71f947bffd6e9f6cfd9273ca3ac04ff65c08e6  log/N11_20261216/denseA1/A.tsv
04374c930116fd63baea9cf2076a730854e3d9567bb8861c7074ba22c2ad20a4  log/N11_20261216/denseA2/A.tsv
810e9618cdaf42726527018107f2b0d37eaa07c2fb60eb3c721113b706149f10  log/N11_20261216/denseC1/C.tsv
3909a5be1761994575d59347d673428adf616ea76e156b761fc29340eb820896  log/N11_20261216/denseC2/C.tsv
d8587e83ec110b85648d45be6cd5d84b571674aef5844ac502149a68169cb5eb  log/N11_20261216/denseB2/B.tsv
8e1597eadcf5d2aebaa1c0b73cd313b1fd3debbbd8250cd9e15c8c46bc2a9029  log/N11_20261216/denseA1/run.log
6cebce581e045d7a07dfe169e3b2932a531c9e09a6ac95a45df275a224b45657  log/N11_20261216/denseA2/run.log
c7cfdf5de2ea2dd480bb18b4692ae58d38a1b76db47077b628a8aeeb3cd690e0  log/N11_20261216/denseB1/run.log
d33097e211a8807bef7cd8fdbef7698f44a81fcf13c394eba3a0aad530e40b78  log/N11_20261216/denseB2/run.log
0a1e6c0c464f8cb184754e0ad78d0bbe25710d6fbbfa020ad64b18f308ab46ee  log/N11_20261216/denseC1/run.log
fa64d5d20541ff01e953c88858f130631b16e8ed6d78f70b8fbad9b25f8141ff  log/N11_20261216/denseC2/run.log
1530e8f5d31dc2959f50f4cfa7aa7f7eac73feb4ef350cfa854e5b58f562b3b2  log/N11_20261216/denseCheck1/run.log
e5e7a17e902e9bb539f471f58d49d7dab4f613bd6f0b9e85adbd6b8708eb17cd  log/N11_20261216/denseCheck2/run.log
c65c4bf9af6357eb8f04cde79bb996ef56155336d54e4e08596479c66fa5caff  log/N11_20261216/numericTinyESS/run.log
ca5d8843a0f80a370525604af10b1d6249181b8463261598c2af04689ce764e7  log/N11_20261216/numericTinyRaw/run.log
```

## Development outcomes

The [frozen invocation](../log/N11_20261216/denseMain1/invocation.txt) produced [96 comparison rows](../log/N11_20261216/denseMain1/results.tsv) and [432 stream records](../log/N11_20261216/denseMain1/run.log) including the independent AIS paths. No configuration met the basic accuracy and quality gate. All 32 stopped at 4096. None was eligible for the 16384 refinement or two consecutive full passes. This conclusion holds before applying the additional shape and common-set loss tests.

At 256, 1024 and 4096, the counts of eligible primary streams out of 128 were 0, 2 and 107. Ancestry alone passed 98, 128 and 128. Fixed-mass endpoint ranges met .01 in 9, 24 and 26 of the 32 comparisons. At 256 the T46 baseline, AB and AC arms had missing monitored components. No such flags occurred at the two larger doses. The maximum measured deterministic endpoint probability residual was 8.80×10⁻¹⁰ or less. The log contained no remaining NaN entries.

### Equal total N of 4096

Log Z counts pooled terminal then full-path truth passes. Raw and fixed count passing stream endpoint ranges. Lost, weak and gained track the full union by matched stream index and zero-based code. Each arm has four fixtures, 16 streams and multiple monitored codes per stream. CPU is the standalone cumulative price in seconds over all four fixtures through 4096. It charges training once per fixture as if the method ran independently.

| Arm | Eligible /16 | Min component ESS | Min tail ESS | Min founder ESS | Log Z /4 | Raw /4 | Fixed /4 | Lost | Weak | Gained | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 N8-6 | 12 | 23.50 | 91.62 | 84.64 | 4 / 1 | 2 | 3 | 0 | 0 | 0 | 10.911 |
| 1 A | 12 | 22.64 | 100.84 | 91.19 | 1 / 0 | 4 | 4 | 1 | 18 | 2 | 17.689 |
| 2 B | 13 | 30.30 | 99.98 | 91.57 | 1 / 1 | 3 | 3 | 3 | 21 | 7 | 13.345 |
| 3 C | 15 | 45.44 | 170.21 | 83.05 | 2 / 1 | 3 | 3 | 0 | 1 | 27 | 18.733 |
| 4 A+B | 11 | 19.91 | 95.98 | 85.02 | 3 / 3 | 3 | 3 | 3 | 17 | 6 | 18.470 |
| 5 A+C | 14 | 44.70 | 176.56 | 102.78 | 0 / 0 | 3 | 3 | 1 | 0 | 31 | 26.614 |
| 6 B+C | 15 | 43.99 | 166.86 | 103.52 | 3 / 2 | 3 | 3 | 0 | 2 | 30 | 18.370 |
| 7 A+B+C | 15 | 47.24 | 166.39 | 102.29 | 1 / 1 | 4 | 4 | 0 | 1 | 35 | 26.793 |

All 128 streams met terminal ESS ≥204.8, largest particle weight ≤.01, tail ESS ≥50, tail founder ESS ≥10, largest founder share ≤.25 and population share ≤.75. The remaining individual failures were all component precision failures. T43, T44, T45 and T46 had 32, 31, 32 and 12 eligible streams out of 32. T46 accounted for 20 of the 21 failures. Depending on the stream, a single monitored assignment or the aggregated weak mass had limiting precision. T44 arm 4 stream 4 had ESS 28.97 for the limiting component.

### Tail ancestry and shape

Across T44 the first upper tail's minimum founder ESS was 4.36 at 256, 21.03 at 1024 and 85.02 at 4096. Maximum founder shares declined from .419 to .152 to .04275, and maximum population shares from .795 to .546 to .441. The low-dose test detects poor ancestry. It does not establish persistent founder dominance at 4096. The recorded primary paths at 4096 contained 1,801 resampling events and 532 added pre-resampling moves. These events count across the entire primary comparison and are clustered by path.

All six fixed-mass failures at 4096 were T46. The exact and pooled mass versions classified the same cases. Only A and ABC passed this T46 test with worst ranges .00419 and .00381. Baseline T46 changed from a raw range .01174 to .02379 under exact common masses and .02144 under pooled common masses. Fixing K masses can expose differences that were partially canceled by variation in those masses. In T44, the baseline raw range .01165 fell to .00655 with truth and .00670 with pooled masses. For T43 the largest fixed range over any arm was .00133 or less, despite strong correlation. This small synthetic model already has exact conditional pair integration. These results cannot establish that elliptical updates resolve a general sparse correlation problem.

### Bilateral precision

At 4096 the common sets contained 9, 16, 15 and 12 assignments for T43 through T46. Across the four arms containing C, 40 parent splits contained 140 explicit codes and 40 complements. Only T43 arms 3, 5, 6 and 7 achieved at least 50 ESS for every union member in every stream. The reference material-component gate and the protection of initially weak assignments answer different questions.

The narrower mass-only comparison flagged three crossings below 50 and three weak declines, with 39 crossings up to 50. The common union flagged eight crossings below 50 and 60 weak declines, with 138 crossings up to 50. Loss-free fixture-arm comparisons fell from 28/32 to 16/32, including the four baseline self-comparisons. C-containing arms accounted for one loss of an adequate code, four weak declines and 123 gains. In T45 arm 7 the same comparison included an improvement from 49.80 to 58.80 for stream 1 code 5 and a decline from 46.36 to 34.68 for stream 3 code 13. In T46 arm 5 code 10 fell from 52.66 to 47.90 in stream 1 but increased from 25.68 to 60.49 in stream 3. Neither gains in other streams nor a pooled improvement rescues those failures. These comparisons use independent random keys. One baseline assignment may appear in several arm contrasts.

### Accuracy and independent agreement

Counts are out of 32 at N=4096. The spread uses the maximum of all six stream pairs. Refinement compares the pooled estimate with pooled 1024. AIS uses the separate fixed-schedule equal-parent nonresampling control. Agreement is required at every applicable coordinate and power.

| Requirement | Truth | Spread | Refinement | AIS |
|---|---:|---:|---:|---:|
| Full log Z path | 9 | 0 | 0 | 2 |
| Material regional log Z | 1 | 0 | 0 | 0 |
| Monitored assignment log Z | 0 | 0 | 0 | 0 |
| Probabilities including weak mass | 21 | 0 | 4 | 7 |
| Fitness means | 32 | 31 | 32 | 32 |
| Positive probabilities | 32 | 25 | 32 | 31 |
| Endpoints | 32 | 25 | 31 | 32 |
| No material sign reversal | 32 | 32 | 32 | 32 |
| Rank | 32 | 29 | 30 | 32 |

Worst pooled endpoint error was .00424 and worst between-stream range .02916 against .01. The best maximum log Z path spread was .01592 against .005. The best assignment truth discrepancy was .04069 against .01. Even the only passing regional truth row, T44 arm 7 at .00783, did not pass assignment or independent agreement checks. Raw sampled labels omitted some reference probability in 47 streams, at most .00003143 per stream. Conditional estimates retained the monitored support at 4096. They did not guarantee accurate log evidence.

### Matched price and accounting

The per-fixture baseline budgets were 4.093, 2.314, 2.110 and 2.394 CPU s in T43 to T46 order. With interpolation excluded, A, AB, AC and ABC could reach 256 in each case. B could reach 1024 throughout. C and BC could reach 1024, 256, 1024 and 256. At those matched standalone doses none of the seven interventions had an individually eligible stream, compared with 12/16 for baseline. The independent control cost 8.491 s overall. Adding its cost on both sides allows 1024 for the seven alternatives except T43 AC and ABC, which still reach 256. No matched comparison qualified under either accounting.

The [ledger](../log/N11_20261216/cpu.tsv) charges the full failed B pilot and all four verification replays. Actual dense CPU in seconds was 7.203 in R1, 48.268 in R2, 73.041 in R3, 95.480 in R4 and 138.137 in development R5. Total dense development cost was 362.129 CPU s including guards. The individual clocks price standalone execution and therefore repeat some common setup costs. The ledger records those costs once per physical invocation. Independent verification and historical replays are separate ledger entries.

For readback, filter results.tsv by n and arm. STREAM records contain prior eligibility, ancestry, limiting component, particle ESS and maximum, component and founder ESS, and minimum tail ESS, minimum founder ESS and maximum shares. TAIL reports coordinate sides in lower and upper order. Each side has particle ESS followed by ESS and maximum share by founder, population and K. REGTAIL carries the parent and side indices, share, particle ESS, founder ESS and maximum, population ESS and maximum. SHAPE contains all lower then all upper endpoints at each common mass choice. UNION gives the reference and pilot augmented common set. TRADE is the narrower historical comparison, BILATERAL the full joint test. Both use one-based stream and zero-based code indices followed by baseline and intervention ESS. GROUP records give the prior subcell membership, total path size, split status, two-population floor in units per population and predicted limiting ESS for each supported set.

## Single reserved validation

The development [seal](../log/N11_20261216/holdout.sha256) had SHA-256 `ac6544ba861e0cd814d412f84afb07c7de69615ff55d9d2b6751b84f627bb353`. All 67 algorithm and 280 holdout entries verified before the [single guarded invocation](../log/N11_20261216/denseHeld1/invocation.txt). The choices stayed A1, B13 and C1. The [reserved results](../log/N11_20261216/denseHeld1/results.tsv) contain 96 rows. Every one of the 32 fixture-arm configurations stopped at 4096. No configuration met even the basic evidence and accuracy checks. None qualified for further refinement. The reserved evidence supports keeping these estimators unresolved.

Of 128 primary streams per dose, 0, 1 and 115 qualified individually at 256, 1024 and 4096. Ancestry passed 100, 128 and 128 times. The combined common-mass shape check passed in 10, 14 and 24 of 32 comparisons. T46 arms 1, 2, 4 and 5 had missing monitored components at 256. No such flag occurred at the two higher doses. The [stream log](../log/N11_20261216/denseHeld1/run.log) contained no NaN values. The maximum measured endpoint integration residual over all rows was below 8.09×10⁻¹⁰.

### Equal total N of 4096

Counts and price definitions follow the development tables. Log Z lists terminal then full-path truth passes. Raw and fixed count endpoint range passes. The last three counts compare every code in the common protected union against the stream with the corresponding index in arm 0.

| Arm | Eligible /16 | Min component ESS | Min tail ESS | Min founder ESS | Log Z /4 | Raw /4 | Fixed /4 | Lost | Weak | Gained | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 N8-6 | 13 | 37.54 | 96.97 | 92.63 | 2 / 1 | 2 | 2 | 0 | 0 | 0 | 11.283 |
| 1 A | 15 | 46.35 | 104.38 | 96.14 | 2 / 1 | 4 | 4 | 0 | 17 | 4 | 17.937 |
| 2 B | 12 | 30.90 | 112.93 | 108.48 | 1 / 0 | 2 | 2 | 5 | 23 | 4 | 13.341 |
| 3 C | 16 | 59.42 | 198.57 | 152.77 | 2 / 2 | 4 | 3 | 0 | 5 | 32 | 18.760 |
| 4 A+B | 13 | 28.41 | 101.69 | 95.87 | 2 / 0 | 3 | 3 | 3 | 18 | 3 | 18.338 |
| 5 A+C | 15 | 49.69 | 192.67 | 146.49 | 2 / 0 | 4 | 3 | 1 | 6 | 34 | 26.799 |
| 6 B+C | 16 | 53.24 | 219.75 | 145.82 | 3 / 2 | 4 | 4 | 0 | 7 | 31 | 18.617 |
| 7 A+B+C | 15 | 49.55 | 202.08 | 149.02 | 1 / 0 | 4 | 3 | 0 | 5 | 30 | 27.398 |

All 128 streams met terminal particle, largest-weight, tail and ancestry criteria. The 13 individual failures involved material components. T43, T44, T45 and T46 had 30, 31, 32 and 22 eligible streams out of 32. In T44 the first upper-tail minimum founder ESS rose from 5.07 to 21.47 to 92.63 across doses. Its maximum founder shares fell from .3743 to .1235 and .0471. All primary paths together at 4096 recorded 1,605 resampling events and 493 extra pre-resampling moves.

At 4096 the protected sets had 9, 16, 15 and 13 assignments. There were 36 actual C splits containing 136 explicit codes plus the 36 remainders. Baseline material-mass comparison yielded eight losses below ESS 50, one weak decline and 23 gains. The common union yielded nine losses, 81 weak declines and 138 gains. It reduced loss-free comparisons from 28 to 14 of 32, including baseline self-comparisons. Arms containing C contributed one loss, 23 weak declines and 127 gains. C and BC each met all individual eligibility checks, yet both had weak declines that vetoed some comparisons.

### Reserved accuracy, shape and cost

| Requirement at 4096 | Truth /32 | Spread /32 | Refinement /32 | AIS /32 |
|---|---:|---:|---:|---:|
| Full log Z path | 6 | 0 | 1 | 3 |
| Material regional log Z | 0 | 0 | 0 | 0 |
| Monitored assignment log Z | 0 | 0 | 0 | 0 |
| Probabilities including weak mass | 17 | 0 | 2 | 8 |
| Fitness means | 32 | 32 | 32 | 32 |
| Positive probabilities | 32 | 28 | 31 | 32 |
| Endpoints | 31 | 27 | 32 | 22 |
| No material sign reversal | 32 | 32 | 32 | 32 |
| Rank | 32 | 29 | 32 | 32 |

The single pooled endpoint error above .01 was T46 baseline at .01139. Raw endpoint ranges reached .02251. Holding region masses fixed exposed three further failures on T46. Its C, AC and ABC ranges changed from .00705, .00881 and .00826 to worst common-mass ranges .01087, .01198 and .01293. T44 baseline, B and AB also failed both raw and fixed checks. The worst fixed range overall was .02567 in T46 baseline. Under either choice of common masses, A and BC met the fixed endpoint criterion on all four fixtures. Neither provided reproducible evidence. The largest observed full-path log Z spread was .14831 against .005.

The measured baseline ceilings for T43 to T46 were 4.106, 2.551, 2.170 and 2.456 CPU s. Matched doses were 256/1024/256/256 for A and AB, 1024 throughout for B, 1024/256/1024/256 for C, 1024/1024/1024/256 for BC and 256 throughout for AC and ABC. AIS cost 9.030 s across the fixtures. No matched comparison passed. The [physical ledger](../log/N11_20261216/cpu.tsv) charges 6.864773 s static, .341490 s split and 132.552420 s sampling and scoring, totaling 139.758683 CPU s for this validation. The [frozen development copy](../log/N11_20261216/dense_dev.md) remains the exact prefix of this report.
