# N7 | Ancestry, joint probabilities and relative fitness on sparse fixtures

[Eight-arm protocol](../log/N7_20261216/comparison.md) · [Arm definitions](../log/N7_20261216/sparse_protocol.md) · [Comparison tables](../log/N7_20261216/final/sparse.tsv) · [Precision chart](REP_OL1d_N7_precision.svg)

**No arm passed either joint fixture.** At 4,096 particles per stream every arm missed the .005 log evidence range, .01 grouped probability range, .01/day endpoint range and minimum component ESS of 50. These are comparisons of four independent streams on artificial B1 fixtures. Global sparse truth is unknown. One cannot deduce accuracy by taking the narrowest range or treating independent AIS as truth.

## Equal particle count

K counts sites assigned to the broad residual. The four classes are 0, 1, 2 and 3+. The table gives the largest range across runs for any of the four classes, the smallest founder ESS, the smallest component ESS for masses of at least .01, and the largest ranges of mean, positive probability and 95% interval endpoints over three observed states. Mean and endpoint units are per day. Prices are cumulative standalone CPU seconds through this dose. Arms 3 and 4 reuse exactly the same trajectories. Only the probability estimator differs. Other arms have separate streams.

| States | Arm | Founder ESS | Component ESS | Pooled log Z | Log range | K range | Mean | Positive | Endpoint | CPU s |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|12|0|1068|31.03|−30.67970|0.04986|0.01784|0.01275|0.01295|0.03291|96.93|
|12|1|477|22.63|−30.68084|0.06646|0.03424|0.00903|0.02490|0.03902|104.77|
|12|2|76|38.07|−30.63396|0.17130|0.07141|0.03711|0.04174|0.03263|164.11|
|12|3|458|29.59|−30.66493|0.05554|0.04213|0.00696|0.02758|0.02180|175.90|
|12|4|458|36.44|−30.66493|0.05554|0.03639|0.00696|0.02758|0.02180|177.92|
|12|5|120|29.67|−30.67794|0.11457|0.03635|0.01957|0.04592|0.03333|420.80|
|12|6|276|27.76|−30.68676|0.09771|0.01605|0.01922|0.05297|0.04818|123.74|
|12|7|431|1.15|−30.67303|0.03318|0.02274|0.01184|0.03608|0.02389|113.26|
|32|0|800|15.50|−35.28491|0.01652|0.02787|0.00629|0.00757|0.07513|222.66|
|32|1|298|15.28|−35.27983|0.12066|0.06164|0.01421|0.01843|0.01933|225.95|
|32|2|721|4.44|−35.29091|0.07102|0.01911|0.00807|0.01703|0.02691|369.60|
|32|3|883|7.08|−35.27555|0.03383|0.03563|0.01259|0.01014|0.04481|393.14|
|32|4|883|13.19|−35.27555|0.03383|0.02220|0.01259|0.01014|0.04481|394.45|
|32|5|1640|15.84|−35.30342|0.03761|0.01807|0.00403|0.01779|0.02831|985.25|
|32|6|79|4.46|−35.26835|0.12245|0.04379|0.02847|0.02812|0.04637|287.77|
|32|7|865|1.04|−35.29788|0.06434|0.03068|0.00950|0.03194|0.02344|257.08|

All four streams met ordinary ESS and top-weight limits except arm 7 (two passes per fixture) and 32-state arm 6 (three passes). The global ESS can conceal a small effective sample in individual components. All 16 rows retained the observed-state mean rank in pairwise comparisons, with no material sign reversal. These ranks only cover three observed states. The largest positive-probability spreads still exceeded .01 in 15 rows. All intervals used conditional CDF mixing before inversion. Across the seven unique paths the largest pooled endpoint differences from empirical estimates were .00662/day at 12 and .00548/day at 32. These differences include empirical sampling variation and cannot bound conditional integration error.

[Observed-state summaries](../log/N7_20261216/final/fitness.tsv) · [Paired empirical and conditional ranges](../log/N7_20261216/final/fitness_ranges.tsv) · [Count, site and scale probabilities](../log/N7_20261216/final/estimates.tsv)

## When did ancestral loss matter?

The minimum across streams at each checkpoint can belong to different streams. Founder counts are measured immediately after the reset decision and before ordinary invariant moves. Terminal total lineage weights do not change under those moves. Within-class membership can change. Arms 3/4 use four independent islands and residual-stratified resampling. Arm 2 uses randomized systematic resampling and a single population. This contrast includes both changes and independent random variation.

| States | Arm | Founder ESS at .25 | At .50 | At .75 | At 1 | Within K=0 at 1 | Highest final island share |
|---:|---:|---:|---:|---:|---:|---:|---:|
|12|2|1665|1279|383|76|33|1|
|12|3/4|1639|1492|1195|458|527|.269|
|32|2|2850|2610|2168|721|57|1|
|32|3/4|2811|2569|2035|883|345|.268|
|32|5|2917|2651|2275|1640|648|.262|

Global and K=0 diversity improved for both 3/4 examples compared with arm 2. None of the main streams at 4,096 raised the terminal ancestry warning globally or in count and scale groups of at least 1%. Nevertheless arm 4 already had log ranges of .0075 and .0155 by t=.25. Its count ranges reached .0354 and .0209 by t=.75. In the 32-state case the final K range was smaller for arm 2 than arm 4. A larger number of independent founders can help some streams but cannot guarantee well-estimated evidence or rare components.

For 12 and 32 states, arm 3 recorded 16,493 and 21,286 changes of physical broad-responsibility patterns in single, pair and bank moves before t=1. Upward and downward bit changes numbered 8,693 / 8,911 and 10,877 / 11,067. Of the changes, 6,207 and 8,487 occurred strictly between .75 and 1. A single move may change multiple bits. These are events on dependent trajectories, excluding incremental transport and label-only changes. The original safety veto remained active, with excluded proposals probed outside scoring.

[Founder trajectories](../log/N7_20261216/final/founder_trajectory.tsv) · [Checkpoint minima](../log/N7_20261216/final/founder_summary.tsv) · [Path diagnostics](../log/N7_20261216/final/trajectory.tsv) · [Move counts](../log/N7_20261216/final/moves.tsv) · [Guard](../log/N7_20261216/final/bank_guard.tsv)

## How much did conditioning remove?

Using exactly the same particles, arm 4 reduced the estimated sum of variances across the four K classes to .629 and .550 times the arm 3 values. For individual sites the corresponding ratios were .817 and .854. These are descriptive estimates from four streams. The maximum site ranges were .01262 → .01071 and .01982 → .01918. The maximum count-by-band ranges were .03285 → .02867 and .01857 → .01748. Residual assignment, scale and history still vary across populations. Conditioning labels changes neither log Z nor the pooled fitness CDF.

Arm 5 uses separate paths with corrected single-site D3. The D1 and D2 columns below are postprocessing of those same arm 5 draws for prespecified local quantities. D2 integrates the dependent pair together. It is distinct from the historical prior also called D2.

| States | Event | Direct range | Conditional labels | D1 | D2 |
|---:|---|---:|---:|---:|---:|
|12|First site broad|.005481|.003078|.002752|.001757|
|12|First two both broad|.000462|.000210|—|.0000448|
|12|K=0|.042103|.036351|.035510|.033099|
|32|First site broad|.004821|.003227|.001622|.001464|
|32|First two both broad|.000324|.000212|—|.0000283|
|32|K=0|.009133|.005041|.004494|.003033|

D2 gave a stable 32-state K=0 range but the primary distribution over K classes still had range .01807. In the 12-state case, even the D2 all-narrow estimate varied by .03310. Three branch refinement failures on one zero-weight particle in the separate 12-state 1,024 comparison remain flagged. The corresponding four-stream D2 ranges are quarantined. Every 4,096 stream met the local refinement threshold, including a maximum 32-state log change of 7.27 × 10⁻⁸ or less. The local check does not certify all possible exterior states.

[Matched variances](../log/N7_20261216/final/matched_variance.tsv) · [Integral diagnostics](../log/N7_20261216/final/integral.tsv) · [Paired results](../log/N7_20261216/final/integral_range.tsv) · [Anomaly replay](../log/N7_20261216/anomaly.md)

## Uncertainty in allocation coverage and cost

The pooled arm 3 paths had positive sampled weight for 533/4,096 assignments at 12 states. Conditioning assigned .000226 of mass to absent labels and .09696 to individually weak assignments below .01. At 32 states, 535/563 groups had positive sampled weight. The conditional probability of the unsampled groups was .000706. The disjoint remainder, after 529 low-count labels, 32 selected triples and the all-broad assignment, carried .17988. It includes many assignments and cannot be treated as one resolved mode. These are conditional-on-particle calculations. Continuous regions never represented by those draws remain unresolved.

For arm 4 the discrepancies between pooled log evidence and AIS were .00810 and .02232 at the two sizes. Its own changes since 1,024 were .00759 and .00239. The arm 4 cost limits of 177.916 and 394.451 seconds bought 4,096 in all other arms except 5. Arm 5 reached 1,024 for 122.582 and 275.536 seconds. At that matched budget the arm 5 log ranges were .08348 and .02341, with K ranges .05147 and .01967. Local integration alone cost 176.462 and 451.560 seconds at 4,096. No unchanged arm qualified for 16,384.

[Allocation summary](../log/N7_20261216/final/allocation.tsv) · [Scale-specific challenge](REP_OL1d_N7_modes.md) · [Costs](REP_OL1d_N7_budget.md)
