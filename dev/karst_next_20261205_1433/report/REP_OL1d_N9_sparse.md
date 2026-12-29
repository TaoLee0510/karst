# N9 | Joint posterior and rare assignment diagnostics

[Decision](REP_OL1d_N9.md) · [Sparse protocol](../log/N9_20261216/protocol.md) · [All recorded doses](../log/N9_20261216/final/sparse.tsv) · [Stream-level results](../log/N9_20261216/final/streams.tsv) · [Diagnostics](../log/N9_20261216/final/diagnostics.tsv)

**0 of 16 joint rows met the necessary criteria.** The lowest four-stream range in regional log evidence was .35917 for 12 states and .28753 for 32, against .01. No joint row met the minimum component or tail ESS of 50. The sparse problems have no exact posterior truth. These results measure reproducibility and sensitivity. Absolute errors remain unknown.

![Sparse precision against prespecified thresholds](REP_OL1d_N9_precision.svg)

## Reading the comparisons

Each stream contains 4,096 particles across all regions, labels and internal populations. Each case has four outer streams. The first four metrics give the maximum range across streams. K groups the number of broad residual labels into 0, 1, 2 and at least 3. Endpoint covers the .025 and .975 quantiles at sites 1, 2 and 5 in relative fitness units per day. ESS values take minima over streams and relevant components or tails. A material region has at least 1% probability or supplies at least 1% of a monitored tail. Region limits also apply to the material cells at each checkpoint. The fixed scale and analytical tests have separate denominators.

| States | Arm | Total log Z | Regional log Z | K mass | Endpoint | Component ESS | Tail ESS | CPU s | Matched N |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 12 | 0 | 0.05554 | 0.39689 | 0.03639 | 0.02180 | 35.68 | 8.61 | 162.1 | 1024 |
| 12 | 1 | 0.06767 | 0.54662 | 0.02038 | 0.01823 | 42.34 | 42.48 | 80.8 | 4096 |
| 12 | 2 | 0.05941 | 0.76454 | 0.01185 | 0.03604 | 48.83 | 48.73 | 86.3 | 1024 |
| 12 | 3 | 0.12552 | 0.60613 | 0.01993 | 0.04681 | 17.76 | 26.16 | 89.3 | 1024 |
| 12 | 4 | 0.07962 | 0.35917 | 0.02558 | 0.01804 | 41.25 | 40.48 | 120.8 | 1024 |
| 12 | 5 | 0.05994 | 1.05426 | 0.04591 | 0.06868 | 24.54 | 8.69 | 86.6 | 1024 |
| 12 | 6 | 0.07962 | 0.35917 | 0.02210 | 0.03997 | 19.70 | 32.80 | 126.5 | 1024 |
| 12 | 7 | 0.07962 | 0.35917 | 0.02540 | 0.03172 | 28.37 | 23.33 | 126.4 | 1024 |
| 32 | 0 | 0.03383 | 0.43090 | 0.02220 | 0.04481 | 13.19 | 15.91 | 349.5 | 1024 |
| 32 | 1 | 0.07117 | 0.44813 | 0.01430 | 0.01117 | 17.79 | 46.14 | 185.8 | 4096 |
| 32 | 2 | 0.04705 | 0.49200 | 0.02583 | 0.16906 | 23.26 | 11.93 | 197.8 | 1024 |
| 32 | 3 | 0.05721 | 0.38144 | 0.04407 | 0.01287 | 7.85 | 13.86 | 199.6 | 1024 |
| 32 | 4 | 0.05364 | 0.28753 | 0.02958 | 0.00949 | 17.43 | 43.48 | 285.6 | 1024 |
| 32 | 5 | 0.08012 | 0.49244 | 0.03537 | 0.01968 | 7.37 | 17.83 | 198.2 | 1024 |
| 32 | 6 | 0.05364 | 0.28753 | 0.03523 | 0.01447 | 6.97 | 12.31 | 282.0 | 1024 |
| 32 | 7 | 0.05364 | 0.28753 | 0.03466 | 0.02496 | 7.62 | 22.39 | 280.2 | 1024 |

0 is N7-4 and 1 is the N8-6 reference. 2 uses A, adaptive replication within regions. 3 uses B, splitting, targeted moves and integration for selected labels. 4 uses C, independent parent evidence. 5, 6 and 7 use A+B, B+C and A+B+C respectively. Independent [AIS](../log/N9_20261216/final/ais.tsv) is indexed 8 and excluded from the eight-arm count. Each C substitution reuses the states of its corresponding arm without C. The three C arms share the parent integrals, which explains repeated total ranges. Their conditional shapes can differ.

The last two columns are cumulative standalone costs and the largest tested N affordable at arm 1's 4,096 price. Costs include relevant training, setup, scoring and any independent evidence. Fine-grid verification is charged in the actual CPU ledger only. N7-4 and AIS retain historical measurements. Cost differences depend on host timings and the coarse factor-of-four dose increments. At this ceiling only arm 1 reaches 4,096 in both dimensions. For arm 4 the 32-state endpoint spread at affordable N=1,024 is .00915, while its material regional spread is 1.10834 and worst component and tail ESS are 3.67 and 8.41. The precision decision does not change.

## A. Independent populations

Of 48 parents across six settings, the pilot assigned 4 to two populations, 34 to four and 10 to eight. Population-size floors triggered 120 downshifts counted by parent, arm and stream, all at 256. There were none at 1,024 or 4,096. The independent A screen at 1,024 gave minimum tail ESS of 8.31, 12.06, 7.03 and 4.68 in the 12-state problem for two, four, eight and adaptive counts, respectively. The 32-state values were 5.92, 3.56, 7.27 and 8.80. There is no uniform ordering.

At 4,096 adaptive replication improved the 12-state worst component ESS from 42.34 to 48.83 and tail ESS from 42.48 to 48.73. The endpoint spread nearly doubled. With 32 states, component ESS improved from 17.79 to 23.26, but the lower endpoint for site 5 ranged from −.964012 to −.794949. The empirical lower endpoints ranged from −.951543 to −.794546, confirming sensitivity outside the conditional CDF calculation.

In the first stream of this 32-state run, total weight ESS was 1,468 and the largest single particle weight was .0058. However, 19 descendants of founder 3735 in parent 15 had 7.23% of the total weight and 99.42% of the site 5 lower-tail contribution. The effective number of tail particles was 11.93 and the effective number of tail ancestors only 1.012. Parent 15 already used eight populations. Increasing the count alone did not protect a rare tail. The data identify a concentration event, without establishing that any one stream represents the true tail.

[Risk allocation](../log/N9_20261216/final/risk.tsv) · [A and B screens](../log/N9_20261216/final/pilot.tsv) · [Realized slots](../log/N9_20261216/final/sizes.tsv) · [Population estimates](../log/N9_20261216/final/children.tsv) · [1,008 individual tail checks](../log/N9_20261216/trace9/trace.tsv)

## B. Targeted combinations

The 12-state calculation integrates all 4,096 label combinations. In 32 states count probabilities use dynamic programming, supplemented by individual assignment probabilities and grouped remainders. A bit set at position j means that karyotype index j is assigned the broader residual prior. Cases use artificial indices. Of the 49 and 221 pilot-selected nonzero codes, the B-only arm split 10 and 15 distinct codes, respectively, at 4,096. This gave 40 and 60 explicit region–code pairs. The combined A+B arm afforded 33 and 48 pairs. Each remaining supported code retained its original prior share in the disjoint complement.

| States | Exact broad-label combination | N8-6 | B | A+B |
|---|---|---:|---:|---:|
| 32 | Site 5 alone, code 16 | 17.79 | 51.70 | 88.09 |
| 32 | Site 27 alone, code 67108864 | 35.44 | 17.51 | 7.37 |
| 12 | Site 7 alone, code 64 | 99.53 | 36.57 | 87.13 |

These entries are minimum integrated assignment ESS over all four streams for a common code, including streams below the 1% threshold. The first code had pooled probabilities of .01129, .01253 and .01183, respectively. B split that code in all four scale bands, A+B in two. The second code was not split in either arm. The third was split in four and three bands. Its B-only mass range was .02655. Gains on a selected assignment can coincide with losses elsewhere, including another explicitly targeted assignment. These examples illustrate heterogeneity and cannot establish a causal effect of the split alone. The B screens used separate seeds. Untracked 32-state codes can still be hidden by a pooled remainder.

[Individual labels](../log/N9_20261216/final/codes.tsv) · [Targeting summary](../log/N9_20261216/final/targeting.tsv) · [Proposals and label changes](../log/N9_20261216/final/paths.tsv) · [Integrated and empirical counts](../log/N9_20261216/final/labels.tsv)

## C. Paired changes in parent evidence

At fixed draws, replacing only the parent masses moved pooled interval endpoints by at most .00092 and .00018 per day on N8-6, .00307 and .00105 on B, and .01621 and .00303 on A+B, for 12 and 32 states respectively. The larger change on 12-state A+B was the site 5 lower endpoint moving from −.759345 to −.743135. For 32-state N8-6 the total pooled log Z differed by only .00306 while at least one material region differed by .08875. All six paired regional discrepancies exceeded .01. Neither direction can be interpreted as a reduction in bias.

The [pair audit](../log/N9_20261216/checkpairs/run.log) checked 18 original anchors, 54 paired comparisons and 1,728 stream checkpoints. Labels, ancestor IDs, parent and child indices, and allowed site labels were identical within pairs. The largest weight difference after conditioning on stream and parent was 2.23 × 10⁻¹⁶ or less. The independent regional evidence inputs and all recorded checkpoints agreed. The original N8-6 and replayed conditional summaries differed by at most 2.85 × 10⁻¹⁴. The maximum fine-grid change across all new arms at 4,096 was 9.67 × 10⁻¹¹ or less for mean, sign probability and both endpoints. This test covers integration resolution only.

[Power posterior diagnostics](REP_OL1d_N9_evidence.md) · [Paired comparisons](../log/N9_20261216/final/replacement.tsv) · [Eight checkpoints](../log/N9_20261216/final/trajectory.tsv) · [Linear-scale uncertainty](../log/N9_20261216/final/precision.tsv)

## Which factor varies most?

The table uses the lower endpoint at site 5. Vary one factor at a time around the pooled result, then invert the complete mixture. Each entry is the range over four streams. The interaction column includes nonlinearity. The ranges are dependent and do not add to the full range.

| States and arm | Full | Parent mass only | Child probabilities only | Within-child shape only | Interaction |
|---|---:|---:|---:|---:|---:|
| 12, N8-6 | .01178 | .00048 | 0 | .01301 | .00100 |
| 12, B | .04681 | .00157 | .00239 | .04205 | .00304 |
| 12, A+B | .06868 | .02461 | .00347 | .04647 | .00915 |
| 32, N8-6 | .00677 | .00055 | 0 | .00775 | .00160 |
| 32, A | .16906 | .02534 | 0 | .14071 | .00436 |
| 32, B | .01287 | .00106 | .00009 | .01288 | .00104 |
| 32, A+B | .01690 | .00273 | .00024 | .01394 | .00209 |

Without explicit children the second factor is fixed by design. Even after splitting, variation in the remainder includes changing assignment composition. These results support investigating how to preserve independent histories within tail-relevant groups. They do not establish that all uncertainty is continuous or that assignment uncertainty is negligible. [All sites and both tails](../log/N9_20261216/final/attribution.tsv) · [Fitness summaries](../log/N9_20261216/final/fitness.tsv) · [Fixed tiny scales](REP_OL1d_N9_modes.md)
