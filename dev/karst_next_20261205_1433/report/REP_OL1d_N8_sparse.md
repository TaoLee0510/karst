# N8 | Joint posterior, regional evidence and tail precision

[Design](../PLAN_OL1d_N8.md) · [Estimator definitions](../log/N8_20261216/scoring.md) · [All dose results](../log/N8_20261216/final/sparse.tsv) · [At 4,096](../log/N8_20261216/final/diagnostics.tsv) · [CPU and checks](REP_OL1d_N8_budget.md)

**No joint arm qualified.** In both artificial B1 problems, arm 6 had the smallest worst interval-endpoint spread and the largest worst component ESS among the eight arms at 4,096. Its log evidence was less stable than the N7-4 control in both cases. We have no exact sparse reference for bias or support.

![Evidence, ESS and tail precision](REP_OL1d_N8_precision.svg)

## Equal particle counts and measured price

Each row pools four independently seeded streams. N is 4,096 per stream, covering all regions and all populations combined in that stream. The first four performance columns are maximum ranges across the four individual streams. The K column uses the four count classes. The endpoint column covers both tails of all three observed coordinates, in relative fitness units per day. Component and tail ESS are minima over individual streams and monitored quantities. A small range can still hide a shared error.

| States | Arm | Total log Z | Regional log Z | K mass | Endpoint | Comp. ESS | Tail ESS | CPU s | Matched N |
|---|---|---|---|---|---|---|---|---|---|
| 12 | 0 | .05554 | .39689 | .03639 | .02180 | 35.68 | 8.61 | 162.1 | 4096 |
| 12 | 1 | .11457 | .51597 | .03635 | .03333 | 29.05 | 14.40 | 415.5 | 1024 |
| 12 | 2 | .12315 | .41656 | .01566 | .02412 | 6.11 | 21.11 | 80.6 | 4096 |
| 12 | 3 | .08771 | .67736 | .01769 | .04816 | 35.07 | 10.26 | 88.9 | 4096 |
| 12 | 4 | .59593 | 1.36566 | .11339 | .04313 | 37.24 | 20.83 | 80.7 | 4096 |
| 12 | 5 | .10853 | 1.40155 | .05147 | .04821 | 16.79 | 40.83 | 80.9 | 4096 |
| 12 | **6** | **.06767** | **.54662** | **.02038** | **.01823** | **42.34** | **42.48** | **84.7** | **4096** |
| 12 | 7 | .03318 | .83213 | .02274 | .02389 | 1.15 | 6.34 | 98.8 | 4096 |
| 32 | 0 | .03383 | .43090 | .02220 | .04481 | 13.19 | 15.91 | 349.5 | 4096 |
| 32 | 1 | .03761 | .63208 | .01807 | .02831 | 15.84 | 37.04 | 983.0 | 1024 |
| 32 | 2 | .03368 | .22028 | .02352 | .02273 | 4.70 | 11.72 | 169.2 | 4096 |
| 32 | 3 | .07186 | .58289 | .02560 | .06506 | 9.44 | 28.00 | 191.0 | 4096 |
| 32 | 4 | .06457 | .55607 | .01296 | .03722 | 13.40 | 16.02 | 184.5 | 4096 |
| 32 | 5 | .03311 | .25290 | .02387 | .01574 | 16.67 | 46.77 | 180.3 | 4096 |
| 32 | **6** | **.07117** | **.44813** | **.01430** | **.01117** | **17.79** | **46.14** | **191.3** | **4096** |
| 32 | 7 | .06434 | .46476 | .03068 | .02344 | 1.04 | 2.60 | 217.8 | 4096 |

Arms 0 and 1 replay N7-4 and N7-5. Arm 2 uses equal allocation and a common grid. Arm 3 uses separate regional schedules. Arms 4 and 5 target evidence and tails respectively. Arm 6 combines these objectives with a low-ESS term and targeted swaps. Arm 7 is independent AIS. The N7-4 path is archived under its shared N7 trajectory index 3. See [state hashes](../log/N8_20261216/final/anchors.tsv). Auxiliary N7-5 work retains its original standalone cost and its original 12-state quarantine. It does not alter these primary estimates.

Price is cumulative through the listed 4,096 dose, including per-case initialization and relevant training. Matched N is the largest tested dose at or below the cost of arm 0. Arm 1 afforded 1,024 at 115.45 and 265.10 CPU seconds. Its regional log ranges were 1.44141 and .89184 at that dose. The other seven methods could afford 4,096 in both cases. The early stop precludes extrapolating what they might achieve by spending the rest. The comparison uses a common ceiling, with unequal realized spending.

## Joint evidence and the rare assignments

[Regional integration](../log/N8_20261216/final/regional.tsv) · [Trajectories](../log/N8_20261216/final/trajectory.tsv) · [Stream-level ESS](../log/N8_20261216/final/streams.tsv) · [Hard cells](../log/N8_20261216/final/cells.tsv)

- In 32 states, arm 6 and AIS agreed within .00189 on pooled total log Z, yet differed by .12377 on a material regional log Z. Arm 6 had a worst bridge discrepancy of .10464 in 12 states and .08736 in 32. The total can conceal regional errors.
- The extreme 12-state arm 4 result is retained. In stream 4, cell 13 accounted for 59.98% of estimated mass. A and B gave −30.073 and −31.949, with founder ESS of 1.42 and 140.63. That stream still had terminal ESS about 995, while its overall founder ESS was only 5.23. Site 5's estimated mean was −.57547/day, compared with −.46127 to −.47275/day in the other streams. Local overlap .968 did not protect this result.
- In 12-state arm 5, stream 1, cell 10, the pooled estimate was −32.654 and bridge −32.636. TI on the full grid was −53.234 and on the coarser grid −80.974. This large grid sensitivity disqualifies TI as an accuracy reference here. See [the separate refinement study](REP_OL1d_N8_evidence.md).
- For arm 6, terminal ESS stayed above 2,500 and 2,100 respectively and hard-cell ESS above 91 and 66. The minimum in 12 states was the site 1 broad probability, estimated at 1.30% in stream 3, with ESS 42.34. In 32 states it was assignment index 6, only site 5 broad, at 1.39% in stream 4 with ESS 17.79. Assigning more draws to count-by-scale cells leaves the relative representation of different labelings inside a cell uncontrolled.
- The [common weak-label supplement](../log/N8_20261216/final/common_weak.tsv) uses a single mask per case. For arm 6 at 4,096 its pooled masses were .09747 and .26542, with stream ranges .00345 and .01063. The 32-state mask aggregates a remainder category. The original arm-specific weak masks may differ between methods or refinements, so those individual differences alone cannot identify the source of disagreement.

The mathematical review traced the cell 13 discrepancy to diverging paths after temperature .25. In arm 4, stream 4, population A's founder ESS fell from about 339 at .25 to 54 at .50, 4.40 at .75 and 1.42 at 1. One founder accounted for 83.98% within A. The 298 effective endpoint particles there inherited much less independent information. For arm 5 stream 1 cell 10, the full grid starts at .04280 after zero and the coarser grid at .10. The first trapezoid is a plausible source of TI sensitivity. The log lacks individual node means, so the exact contribution is unresolved. Both discrepancies remain in the scores. See [arm 4](../log/N8_20261216/joint12/lane4.log) and [arm 5](../log/N8_20261216/joint12/lane5.log).

## What moved the relative fitness endpoints?

[Per-site fitness](../log/N8_20261216/final/fitness.tsv) · [Substitutions and standard errors](../log/N8_20261216/final/attribution.tsv) · [Contributions](../log/N8_20261216/final/tails.tsv)

| States | Arm | Site 1 | Site 2 | Site 5 | Minimum tail founder ESS | Max mean range | Max positive-probability range |
|---|---|---|---|---|---|---|---|
| 12 | 0 | .00199 | .00214 | .02180 | 2.26 | .00696 | .02758 |
| 12 | 6 | .00172 | .00121 | .01823 | 27.10 | .00455 | .01746 |
| 32 | 0 | .00260 | .00256 | .04481 | 1.69 | .01259 | .01014 |
| 32 | 6 | .00303 | .00328 | .01117 | 22.46 | .00688 | .01957 |

Sites 1, 2 and 5 are observed states one, two and three in the fitted arrays. Site 5 limits both arm 6 cases. Its worst endpoint spread decreased by about 16% and 75% relative to the control. The first two coordinates became slightly less stable in 32 states. In both cases the means met the within-dose .01/day spread limit for arm 6. All 16 joint rows preserved the within-dose ordering of means and had no detected material sign reversal among streams. Positive probabilities and tail endpoints still failed. This comparison keeps the original per-draw relative-fitness centering throughout.

| Arm 6, site 5 | Observed range | Empirical range | Fixed masses | Fixed within-cell CDFs | Replicate SE |
|---|---|---|---|---|---|
| 12 lower | .01178 | .01221 | .01301 | .00048 | .00265 |
| 12 upper | .01823 | .02485 | .01762 | .00067 | .00383 |
| 32 lower | .00677 | .01434 | .00775 | .00055 | .00170 |
| 32 upper | .01117 | .00834 | .01011 | .00162 | .00231 |

Fixed masses preserve the stream's within-cell distributions. Fixed CDFs preserve its masses. Re-invert the complete mixture each time. The two columns need not add up. For both sides of site 5 in all ten regional arm-by-dimension rows, the fixed-mass range exceeded the fixed-CDF range. On these runs the larger residual fluctuation comes from within-cell distributions. A small fixed-CDF range does not validate the masses. Conditional integration does not uniformly beat empirical quantiles. Replicate SE is the sample SD over four individual estimates divided by two, a descriptive precision measure with three degrees of freedom.

The pooled 12-state arm 6 upper tail at site 5 drew about 21.0%, 18.5%, 18.4% and 17.9% from cells 10, 9, 13 and 14. In 32 states its largest contributor was cell 15 at 15.2%, with a pooled within-cell tail ESS of 30.5. A single high-mass cell cannot represent that whole tail. For arms 0, 1 and 7 the diagnostic groups unrestricted conditional estimates by original hard labels. Only the restricted arms 2–6 support a within-cell interpretation.

## Scope of the failure

The required log differences are .005 on the joint path and .01 on material regions, with probabilities within .01 and both component and tail ESS at least 50. All 16 rows fail before the checkpoint comparisons. [The reporting correction](../log/N8_20261216/development.md) aligned the K, band, hard cell and site fields for the AIS comparison. The [independent field audit](../log/N8_20261216/final/named.tsv) retains the excluded, misaligned calculation for traceability. Checkpoint regional screening covers within-dose hard cells at ≥1%. Terminal tests also consider cross-method and refinement differences and tail-material cells. These are necessary-failure screens. A passing result on any one test cannot establish global coverage.
