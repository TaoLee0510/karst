# N8 dense artificial evidence and tail diagnostics

This local P0 experiment follows the [prospective protocol](../design/D1d_N8_dense.md) and [approved plan](../PLAN_OL1d_N8.md). All coordinates are artificial. The dense fixtures have neither a downstream empirical fit nor additional outer history parameters. Probability checks cover every discrete assignment, pooled individually weak assignments, count, scale, label, region and sign. The rank check is across coordinate means within each fixture. These tests cannot validate a production model.

## Reference targets

The [reference archive](../log/N8_20261216/denseTruth1/truth.tsv) contains conditional rows for the 23 supported regions and four pooled rows at each of nine temperatures. K saturates at 3. The fixed .01 scale belongs to band 4. Rows with K=b=−1 are pooled. Codes c0…c15 use the first site as the least significant bit. The five terminal columns per coordinate are mean, variance, positive probability, lower and upper quantiles of exp(e)−1. Each pair is integrated in physical coordinates. The T34 scale integral uses 64 Legendre nodes per band with a separate 128-node comparison. The largest T34 terminal discrepancy including conditional summaries was 5.04×10⁻¹³. See [denseTruth1](../log/N8_20261216/denseTruth1/run.log).

| Development | log Z | Distinguishing feature |
|---|---:|---|
| T31 | −2.130488 | All-narrow mass .34725, spread across several other allocations |
| T32 | −11.293617 | All-broad mass .92850 and all-narrow mass 1.02×10⁻¹⁸ |
| T33 | 3.012930 | K=1 mass .044896, contributing 98.7995% of the first upper tail |
| T34 | −.539952 | K=0 in the highest band has mass .60685. K=1 in the lowest band has mass .08720 |

The first T33 upper endpoint is .05768455. K=2 contributes a further 1.2004% of that tail with only .04045% total mass. See the [independent tail check](../log/N8_20261216/numericTails/run.log). Small components can materially affect interval endpoints.

## Regional screen

[densePilot1](../log/N8_20261216/densePilot1/a1.tsv) tested 23 regions × four CESS targets × three sweep counts. Each cell used 64 pilot particles for its grid and two independent 64-particle paths for evaluation. The table gives unweighted means across regions. Forward uses the average of two linear estimates. Bridge uses the lower-temperature ensemble from path A and the upper-temperature ensemble from B, reusing paths across edges. Overlap is the mean of regional minima. CPU seconds per region include pilot work. Each combination has one path pair per region, so differences between neighboring settings are noisy.

| CESS | Sweeps | Steps | Forward absolute log error | Bridge absolute log error | Overlap | CPU s |
|---:|---:|---:|---:|---:|---:|---:|
| .90 | 1 | 14.43 | .0833 | .0848 | .9478 | .041 |
| .95 | 1 | 18.83 | .0882 | .0933 | .9655 | .041 |
| .98 | 1 | 27.17 | .0678 | .0631 | .9781 | .057 |
| .995 | 1 | 49.61 | .0535 | .0585 | .9908 | .108 |
| .90 | 3 | 14.39 | .0862 | .0967 | .9481 | .079 |
| .95 | 3 | 18.39 | .0608 | .0633 | .9651 | .096 |
| .98 | 3 | 26.96 | .0638 | .0641 | .9796 | .141 |
| .995 | 3 | 49.78 | .0332 | .0370 | .9908 | .260 |
| .90 | 5 | 14.39 | .0556 | .0655 | .9496 | .122 |
| .95 | 5 | 18.61 | .0724 | .0799 | .9645 | .155 |
| .98 | 5 | 26.74 | .0542 | .0602 | .9807 | .219 |
| .995 | 5 | 50.39 | .0394 | .0395 | .9904 | .414 |

High overlap alone did not establish accurate cumulative evidence. The main schedule remains the predeclared .95 pilot target with one sweep. The grid is frozen before evaluation. Realized CESS can differ on independent paths. Forward, reverse and bridge values in the raw table use A, B and both respectively. The column L gives the two-path forward estimate. Variance proxies describe local contributions and omit path covariance. Replication is required.

## Implementation

[Path construction](../R/kn_n8_dense_paths.R) initializes each nonempty count-by-band cell from the restricted prior with its original mass once. For arms 2–7, two independent paths divide the assigned cell budget equally. Their linear normalizers are averaged before summing cells. Resets below half the local particle count use residual-stratified sampling except for AIS. Restricted prior MH jumps connect all admissible assignments. Conditional pair Gibbs moves respect the remaining broad counts. Corrected defensive bank jumps include the physical prior and proposal ratio. Scale proposals draw within the original band at fixed innovation. Arm 6 adds symmetric swaps of full site values and labels. All temperature factors include the common 2.7. Baselines 0 and 1 replay N7-4 and N7-5 dynamics with new keys and the same four islands.

[Conditional summaries](../R/kn_n8_dense_tail.R) normalize log assignment weights after applying the K mask. The two N7 controls condition after merging across K and arm 1 integrates its first pair. For each weighted assignment and scale, the observed pair likelihood gives the conditional Gaussian law used for the fitness CDF. The pooled CDF is inverted directly. Endpoint ESS here refers to conditional tail contributions. The empirical endpoint, empirical tail ESS and founder ESS are separate diagnostics. The RDS archives contain the weighted assignment rows and scales for recomputing these mixtures, collapsed over particles when the scale is fixed.

The risk pilot trains schedules with 96 particles per region. Four additional 64-particle replicates estimate costs and uncertainty for targeted allocation. Write R for replicate evidence divided by its regional mean and D for the within-region CDF at a pilot quantile minus its target probability. Evidence risk uses 8 sd(R), endpoint risk uses 8 sd(RD) divided by pilot mixture density, retaining normalizer and conditional CDF covariance. Arm 5 uses the largest endpoint risk, arm 6 uses a Euclidean norm across evidence and endpoints scaled by .005 and .01. Variable budgets multiply these quantities by pilot mass and divide by the square root of grid steps. One quarter of the equal share rounded down to path pairs, with at least one pair, is reserved per cell. Remaining pairs use largest remainders. Pilot work is charged in each applicable standalone cost. Timing on this host includes R overhead, whereas allocation uses a deterministic step-count proxy.

## Numerical review

The [independent archive check](../log/N8_20261216/numericArchive/run.log) compared all 243 rows and 27 sets of terminal observables. Maximum absolute discrepancies were 6.04×10⁻¹⁴ in log Z, 2.11×10⁻¹⁵ in probability and 2.50×10⁻¹² in fitness summaries. Before the first use of the new scoring routine, independent source review identified that multiplying rounded binary probabilities could erase all feasible labels at very small scale. The ordinary interval index also maps the exact upper endpoint to a fifth interval. The implementation masks log scores before feasible-max subtraction and closes the final interval. The [independent label check](../log/N8_20261216/numericLabels/run.log) found maximum probability discrepancy 6.94×10⁻¹⁷ and tail contribution or ESS discrepancy 1.60×10⁻¹⁴. The inherited restricted movement assertion operates on interior inverse-CDF draws only. Its domain excludes externally injected exact upper endpoints. Scoring accepts the exact endpoint.

## Pilot allocation and grid checks

[denseScreen1](../log/N8_20261216/denseScreen1/run.log) reproduced the discarded formula's two zero probability sums and incorrect band 5. Its replacements gave exact probabilities for the restricted all-narrow case, a symmetric split for the feasible one-broad pair, and band 4 at .5. Maximum absolute CDF residual divided by local density was 2.50×10⁻¹² in the [two-stream pilot](../log/N8_20261216/denseScreen1/screen.tsv). With 256 total particles, arm 8 in that screen denotes a supplemental pilot-mass allocation. Relative to equal allocation on the trained grids (arm 3), mass allocation reduced the maximum log Z discrepancy on T32, T33 and T34. It worsened T31 and doubled the T33 endpoint discrepancy from .00722 to .01793. The two-stream estimates have substantial noise and do not enter the gate.

The [deterministic TI check](../log/N8_20261216/denseScreen1/ti.tsv) integrates exact conditional moments of log likelihood, including scale tilt and constants. Total log Z biases for the nested trapezoidal ladders follow. The 24-step grid used with independent AIS has considerable intrinsic TI bias on three cases even with exact expectations. Forward AIS uses products of ratios. The TI diagnostic cannot establish independent agreement at that resolution. Sampling variation adds to grid error, and neither controls unknown missing support.

| Steps | T31 | T32 | T33 | T34 |
|---:|---:|---:|---:|---:|
| 12 | −.08985 | −.39004 | −.00463 | −.06307 |
| 24 | −.02289 | −.09772 | −.00119 | −.01609 |
| 48 | −.00576 | −.02459 | −.00030 | −.00406 |
| 192 | −.00036 | −.00154 | −.000019 | −.00025 |

## Pre-development source seal

The following SHA-256 entries were captured after pilot checks and verified before development scoring.

```text
8965fd10eb604c6262a36dc543284bf4a694c43ba1885ef2a63e086a3d88de4c  PLAN_OL1d_N8.md
1617edd4ec041bb8dcbdad778096fa705980d4ced9af57504349c8d541b3adb1  design/D1d_N8.md
64a62376da4d095173b586875389b9db91a59f92da11d2c3ae59715a3273d368  design/D1d_N8_dense.md
ade7f8bb8335d6e57ccfa207af7f9d242ffad54c13ae0c2b65f23880d5dce4e3  R/tests/kn_n8_dense_main.R
9f5164d1f3f8c0a010cd7ec40d9247331f3d3f614e4a118fb2068ea7a2f184ef  R/tests/kn_n8_dense_reserved.R
0940c3cad18162ce7d7ef2cfe6de24276c6ab768aabe439f44334d27d76d4956  R/tests/kn_n8_dense_screen.R
5f58cd0b7d07c1f9afdea376773012e266edd4d6b7dc2b45c745b4fdf722ac3c  R/tests/kn_n8_dense_calibration.R
f8bb508151691ddf410e934e60db64ed51f297d672fdb7b60e2d5da7d01e28ab  R/tests/kn_n8_dense_pilot.R
e6a935c50b6830011611233a739e59755fb09583ed058ddec06a9adb9bf125c2  R/tests/kn_n8_dense_ref.R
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
```

## Development result

**0 of 32 fixture-by-arm combinations qualified.** Each failed a necessary condition at 4,096, so all 32 next doses were blocked. The [denseMain1 results](../log/N8_20261216/denseMain1/results.tsv) contain 96 scored rows. The [raw log](../log/N8_20261216/denseMain1/run.log) records pilot schedules, allocations, bridge edges, stream diagnostics, pooled estimates and gates. The run used 101.427 CPU seconds, plus 5.826 for the two guards. The launcher [source hashes](../log/N8_20261216/denseMain1/code.sha256) verified after completion. A total of 384 stream-specific RDS archives preserve the conditional CDF ingredients. The [second independent archive summary](../log/N8_20261216/numericArchive2/run.log) reports separate T31–34 ranges with the same worst discrepancies.

At 4,096, 19 of 32 combinations met all stream-level eligibility checks. Terminal ESS and maximum weight passed on 29, material component ESS on 21, and both conditional tails for every coordinate on 28. The minimum tail founder ESS reached 50 in 28. No represented-law omission above the material threshold was detected. Among the 128 individual streams, assignment probability limited component ESS in 101, region in 22, count in 3 and band in 2. For example, T32 arm 6 had global ESS 1,735–3,275 but its limiting code 13 (one-based assignment14) had ESS 16.51–35.63. Its true probability was .0117424. Seven of eight arms failed component ESS on T32. Improved global weight balance can leave a specific material allocation undersampled.

Of 32 comparisons, ten met the pooled total log Z truth limit at every checkpoint, two met the material region limit, and 21 met the probability limit. Both full truth passes came from T33, arms 1 and 3. All 32 met the pooled fitness means, signs, quantiles, ranks and reversal checks. Only one met either total or regional log Z stream spread, the same T33 arm 1 in both cases. Seven met the total log Z refinement check and nine met total independent agreement. **No arm met regional independent agreement**, with the nearest discrepancy .0128494 on T31 arm 3. For T33 arm 1, the local block spans the entire fixed-scale likelihood and its analytic normalizer and probabilities agree with truth to rounding. Independent AIS differed by .0204758 in material regional log Z. The comparison remains unresolved under the prespecified rule.

The table counts passes on four fixtures for each individual criterion. Worst absolute errors use all four fixtures, all checkpoints for evidence and terminal endpoints for Q. CPU sums cumulative standalone seconds through 4,096, including fitting, training where required, paired paths, reporting and scoring. These sums share setup work, so the launcher ledger is authoritative for actual expenditure.

| Arm | All streams eligible | Total Z truth | Regional Z truth | Component ESS | Tail ESS | Worst log Z | Worst regional log Z | Worst Q | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 N7-4 | 1 | 2 | 0 | 1 | 3 | .01362 | .18360 | .00193 | 16.830 |
| 1 N7-5 | 4 | 1 | 1 | 4 | 4 | .03769 | .16339 | .00120 | 17.043 |
| 2 Fixed equal | 2 | 1 | 0 | 2 | 3 | .04537 | .10822 | .00166 | 8.546 |
| 3 Trained equal | 2 | 1 | 1 | 3 | 3 | .02594 | .04909 | .00322 | 12.137 |
| 4 Evidence | 3 | 2 | 0 | 3 | 4 | .02283 | .07869 | .00292 | 13.187 |
| 5 Tail | 3 | 1 | 0 | 3 | 4 | .01737 | .07419 | .00332 | 13.422 |
| 6 Joint and swaps | 3 | 1 | 0 | 3 | 4 | .04215 | .08467 | .00234 | 14.675 |
| 7 AIS | 1 | 1 | 0 | 2 | 3 | .06528 | .06609 | .00650 | 14.146 |

Under the standalone arm 6 budgets of 2.850, 3.437, 1.275 and 7.113 seconds, arms 0 and 1 reached 1,024 on T31–33 and 4,096 on T34. Arms 2–6 reached 4,096 throughout. Arm 7 reached 1,024 on T33 and 4,096 elsewhere. Charging the required independent comparator as well gives matched budgets of 5.612, 6.169, 3.001 and 14.039 seconds, respectively. Under those budgets the arm 6 and arm 7 pair reaches 4,096 on T33, with the other attained doses unchanged. No timing interpolation or out-of-budget score substitutes for a missing dose.

### A2 and A3 agreement

For each arm, the terminal region estimates from 13 truth-material regions across the four fixtures and four streams yield 52 comparisons. Below are mean absolute log Z errors on these 52 individual regional estimates. Forward uses both paths. F(A) uses only path A. Reverse uses B. TI uses A on the full grid of that arm. Minimum overlap is taken across those comparisons and all adjacent edges.

| Arm | Forward | F(A) | Reverse | Bridge | TI | Min overlap |
|---|---:|---:|---:|---:|---:|---:|
| 2 | .04501 | .06179 | .10431 | .05165 | .13651 | .7394 |
| 3 | .02990 | .04548 | .05656 | .03471 | .05659 | .9641 |
| 4 | .03725 | .06488 | .04725 | .03319 | .07643 | .9552 |
| 5 | .02569 | .03883 | .05605 | .03076 | .05944 | .9633 |
| 6 | .03631 | .05182 | .06567 | .04089 | .06071 | .9507 |
| 7 | .04331 | .05622 | .06504 | .04474 | .06790 | .8921 |

The balanced bridge reduced mean absolute error relative to single-path forward in these comparisons. Against the two-path estimate the advantage occurred only on arm 4. Adjacent contribution estimates in EDGE records and PAIR summaries share trajectories, so neither summed variance proxies nor observed overlap certify the full integral.

### Tail attribution

Maximum absolute CDF inversion residual divided by density was 2.50×10⁻¹². The empirical endpoint maximum over streams met .01 in 22 combinations and empirical tail ESS reached 50 in six. The largest replicated conditional endpoint standard error was .00572 on T32 arm 2. This standard error uses the stream SD divided by two, with only four replicates. The conditional mixture retains substantial information in thin tails. For T33 arm 6, replacing estimated within-cell distributions by truth gave .0022 endpoint error from weights alone. Holding weights at truth gave .0020 from shapes alone. Joint error was .0003, illustrating cancellation. On T31 arm 7 the corresponding errors were .0001, .0066 and .0065. These diagnostic substitutions never enter the scored estimate.

Use n=4096 in results.tsv for the table. The truth_, spread_, change_ and cross_ columns record distinct comparisons. The regional suffix reports a maximum over regions reaching .01 in truth or estimates. Terminal alone can hide intermediate error. On T32 arm 6, terminal total log Z error was .0019 while the largest checkpoint error was .0422. The primary endpoint success therefore does not certify normalizers. The dense development evidence supports retaining the conditional CDF calculation and flags regional normalizers, targeted assignment representation and independent-check precision for further investigation. No algorithm was retuned.

## Single reserved validation

**0 of 32 reserved comparisons qualified.** The only opening was [denseHeld1](../log/N8_20261216/denseHeld1/invocation.txt), launched 16 December 2026 at 12:46:02 EST after checking the [holdout manifest](../log/N8_20261216/holdout.sha256) against SHA-256 `29e923aff66ca8830631f87c67834e4a808f252bd3cf0b46e9bde6fa02d5941e`, all files in that manifest, the [algorithm manifest](../log/N8_20261216/algorithms.sha256) and the 23 entries above. The [run source checksums](../log/N8_20261216/denseHeld1/code.sha256) verified after completion. The [96 scored rows](../log/N8_20261216/denseHeld1/results.tsv), [stream and regional diagnostics](../log/N8_20261216/denseHeld1/run.log) and 384 conditional CDF archives cover all eight arms, four fixtures and four independent streams per dose through 4,096. Every combination failed a necessary condition at 4,096 and stopped before 16,384. There were no retries or parameter changes.

The reference log normalizers for reserved T31–34 were −.427209, −11.205049, 2.948274 and .705263. The maximum internal reference discrepancy was 3.77×10⁻¹² including regional scale quadrature refinement. The reserved arithmetic check used the frozen reference routines. The independent high-precision archive comparison above covered development fixtures only.

### Truth, repeatability and independent agreement

At 4,096 the maximum over checkpoints met .005 total log Z truth error on 12/32 combinations, .01 material regional log Z error on 4/32 and .01 probability error on 23/32. The complete pooled truth comparison passed on T33 arms 1, 3 and 4 only. T31 arm 3 narrowly met the regional limit at .00997661 and exceeded the total limit at .00738543. All 32 met the pooled fitness mean, sign, endpoint and rank checks. The largest conditional endpoint error was .00941176 against a .01 limit. The largest inversion residual divided by density was 2.49×10⁻¹² or less against .001.

Only T33 arm 1 met both total and regional pairwise stream spread limits. Ten combinations met the total refinement limit and one met the regional refinement limit. Nine met total independent agreement and only T33 arm 4 met regional independent agreement. In particular, T33 arm 1's direct integration gave at most 2.63×10⁻¹³ regional log Z error but differed from independent AIS by .0107682. T33 arm 4 agreed with AIS to .00815758 in regional log Z, while its regional stream spread was .115312 and its refinement change .0542367. These failures preclude the required two consecutive passing refinements.

Of 32 combinations, 22 met all stream eligibility conditions. Both global ESS and the top-weight limit passed on 30, material component ESS on 23 and conditional tail ESS on 29. Tail founder ESS reached 50 on 28. No known material component was omitted by the represented law. Of 128 streams, 91 were limited by an assignment, 24 by a region, nine by pooled weak assignments, three by count and one by band. Seven arms failed component ESS on T32, whose K≥3 class has probability .999248. The empirical endpoint maximum across streams met .01 on 16 combinations, and empirical tail ESS reached 50 on six. The maximum replicated conditional endpoint standard error was .00773. On T31 arm 3 the weight-only and shape-only endpoint errors were .000087 and .009343. On T33 arm 4 they were .000543 and .000492, with a joint error of just .000046. Apparent joint accuracy can reflect cancellation.

| Arm | All streams eligible | Total Z truth | Regional Z truth | Component ESS | Tail ESS | Worst log Z | Worst regional log Z | Worst Q | CPU s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 N7-4 | 2 | 2 | 0 | 2 | 4 | .01808 | .16238 | .00198 | 16.171 |
| 1 N7-5 | 3 | 2 | 1 | 3 | 3 | .00960 | .10623 | .00602 | 15.800 |
| 2 Fixed equal | 3 | 0 | 0 | 4 | 4 | .01655 | .08410 | .00438 | 8.041 |
| 3 Trained equal | 2 | 1 | 2 | 2 | 3 | .01327 | .04380 | .00941 | 11.326 |
| 4 Evidence | 3 | 3 | 1 | 3 | 4 | .01476 | .07398 | .00509 | 12.376 |
| 5 Tail | 3 | 1 | 0 | 3 | 4 | .02837 | .07814 | .00372 | 12.441 |
| 6 Joint and swaps | 3 | 1 | 0 | 3 | 4 | .01078 | .10852 | .00483 | 13.540 |
| 7 AIS | 3 | 2 | 0 | 3 | 3 | .09606 | .09615 | .00486 | 13.621 |

### Regional checks and cost

The 12 terminal regions of true mass ≥.01 gave 48 region-by-stream estimates per regional arm. Mean absolute log Z errors show a small bridge advantage over two-path forward on arm 3 only. Overlap is the minimum across the associated edges. Even on grids with minimum overlap above .95 the mean regional errors exceeded .01. These terminal averages are descriptive. The gate uses maximum discrepancies across checkpoints.

| Arm | Forward | F(A) | Reverse | Bridge | TI | Min overlap |
|---|---:|---:|---:|---:|---:|---:|
| 2 | .03567 | .03864 | .09381 | .03633 | .09973 | .7442 |
| 3 | .02356 | .03480 | .03868 | .02297 | .04041 | .9559 |
| 4 | .02526 | .03875 | .05642 | .03047 | .05524 | .9575 |
| 5 | .02898 | .04009 | .05714 | .02976 | .04881 | .9531 |
| 6 | .02111 | .03209 | .04596 | .02274 | .04429 | .9540 |
| 7 | .02985 | .04658 | .05558 | .03359 | .05490 | .8999 |

The [ledger](../log/N8_20261216/cpu.tsv) charges 95.066841 CPU seconds for the reserved child and 6.050179 for both guards, 101.117020 total. The arm table sums cumulative standalone times including pilots. The following budgets show the highest completed dose affordable under arm 6 within the same reserved fixture. Arms 2–6 reached 4,096 throughout.

| Fixture | Arm 6 budget, s | Arm 0 | Arm 1 | Arm 7 | Budget with independent check, s |
|---|---:|---:|---:|---:|---:|
| T31 | 2.667 | 1,024 | 1,024 | 1,024 | 5.475 |
| T32 | 3.345 | 1,024 | 1,024 | 4,096 | 6.010 |
| T33 | 1.204 | 256 | 1,024 | 1,024 | 2.810 |
| T34 | 6.324 | 4,096 | 4,096 | 1,024 | 12.866 |

When both the candidate and required independent comparator are charged against the last column, arm 7 reaches 4,096 in every fixture and T33 arm 0 reaches 1,024. Other attained doses are unchanged. Conditional endpoint accuracy persisted under the new settings, while independent agreement and regional repeatability remained insufficient. The reserved comparison provides no release under the frozen criteria.
