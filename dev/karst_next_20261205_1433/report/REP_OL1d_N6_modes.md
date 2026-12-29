# N6 | Broad residuals, geometric modes and individual labels

**The missing-support challenge remains open.** Three probabilities answer different questions.

1. The B1 generative label marks whether a site has the added .35 broad scale. K groups label assignments by the number of broad sites. K=0 is the unique all-narrow allocation.
2. A physical transition changes at least one residual's broad responsibility across .5. Pure label changes do not count. The [joint results](REP_OL1d_N6_sparse.md) compare transitions among matched move families.
3. A geometric mode is an optimized center in the frozen search. Local Gaussian responsibilities partition each sampled point across the union of the original bank A/B and an independent C search. C-only is the sum of the weights assigned to additional centers. This quantity depends on both the sampled population and the partition. It provides a coverage diagnostic without identifying the true posterior probability outside the bank.

## Fixed-scale B1 challenge

The scale locations, construction hashes and union counts reproduce [N5](REP_OL1d_N5_modes.md). Each location has five distinct new algorithms, four streams each, with 4,096 particles or paths per stream. Arms 3 and 4 coincide at fixed scales and count once. All four tests condition on one full scale triplet each. Averaging their results would not integrate over the scale posterior. C remained excluded from proposals.

[Fixed weights and sensitivities](../log/N6_20261216/final/fixed.tsv) · [Matched timing](../log/N6_20261216/final/fixed_price.tsv) · [12 states](../log/N6_20261216/fixed12/run.log) · [32 states](../log/N6_20261216/fixed32/run.log)

| States, location | log σ₄ | Original → union | C-only | Equal-center C-only | Centers ≥1% | Weight and component checks /20 |
|---|---:|---:|---:|---:|---:|---:|
| 12, 2 | −9.19616 | 19 → 26 | 11.83–15.11% | 12.02–15.28% | 13–16 | 2 |
| 12, 3 | −8.64479 | 32 → 38 | 10.91–13.24% | 11.21–13.47% | 11–14 | 4 |
| 32, 2 | −9.20824 | 29 → 43 | 20.23–23.13% | 19.90–22.86% | 18–25 | 0 |
| 32, 3 | −9.08963 | 37 → 52 | 17.67–22.44% | 17.33–22.14% | 28–32 | 0 |

Only 6/80 streams passed both the terminal-weight and component-ESS checks. Every stream exceeded the 1% C-only limit even with equal center weights. The previous N5 range was 3.38–6.16% across 32 streams. A larger diagnostic can arise when a sampler visits support that was previously underrepresented. It does not show that the unchanged search procedure deteriorated.

Dropping the C-only responsibility and renormalizing on the very same draws changed observed-state means by up to .01004/day (1/80 over .01), positive probability by .02943 (4/80 over .01) and empirical interval endpoints by .03405/day (11/80 over .01). Shifts are conditional sensitivity diagnostics. The joint analysis uses conditional CDF endpoints. The fixed-scale, empirical shifts include sampling variability. The independent tape check on selected particles in all 240 streams over three doses agreed with the depth formula to 1.25 × 10⁻¹⁴.

For the four fixed locations combined, N6-2 made 98,423 of 111,897 single, pair and bank pattern changes before t=1 (87.96%). There were 1,376,256 such preterminal proposals, with 48,484 upward and 53,539 downward bit changes. In the [N5-4 subset](../log/N6_20261216/final/baseline_moves.tsv) only 25 of 10,320 changes were early. The older 51 / 21,120 statistic includes both N5-4 and N5 AIS. These comparisons differ from the two fully integrated scale cases. The schedules and number of attempts also differ.

## Did the earlier bridge mainly capture the all-narrow contribution?

The following is an exploratory check motivated by the 12-state discrepancy. It has no role in tuning or the prospective decision. It compares each N5 method's estimated total to the N6-3 count decomposition. For each quantity combine the four unnormalized estimates by averaging on the linear scale. The last two columns use one minus the ratio of all-narrow to total evidence and the conditional estimate using the product of per-site narrow probabilities on the recombined sample, respectively. These two estimates share particles.

[Recalculation](../log/N6_20261216/final/fixed_evidence.tsv) · [Individual strata](../log/N6_20261216/final/cells.tsv) · [N5 data](../log/N5_20261216/fixed2/run.log)

| States, location | N5-4 log Z | N5 AIS log Z | N6-3 log Z₀ | N6-3 log Z | P(K>0) | Conditional P(K>0) |
|---|---:|---:|---:|---:|---:|---:|
| 12, 2 | −39.6541 | −39.6824 | −39.6284 | −39.1633 | .37194 | .37102 |
| 12, 3 | −38.6135 | −38.6147 | −38.6150 | −38.1130 | .39473 | .39446 |
| 32, 2 | −45.2994 | −45.3271 | −45.3250 | −43.8123 | .77969 | .77981 |
| 32, 3 | −45.0945 | −45.0862 | −45.0990 | −43.5820 | .78064 | .78103 |

At all four locations the N5-4 total agrees with the N6-3 all-narrow contribution within .026 log units. N6-3 total exceeds N5-4 total by .49–1.52 log units. The analogous pattern also holds for N5's independent sampler. Both N5 methods begin from a common narrow Gaussian reference. This is consistent with both failing to recover broad-component mass in time for weighting. No true missing percentage can be derived from this comparison. The conditional recomputation also depends on the same sampled support. Even a perfect match between these columns cannot rule out an unvisited region.

An additional mathematical review of the 12-state discrepancy found the same physical target and fixed-scale prior constants, fixed scale during transitions, equivalent depth restoration and identical soft assignment rule. The latter is applied after evidence accumulation and cannot explain differences in the normalizer.

## Individual allocations under the joint scale law

[Observed support](../log/N6_20261216/final/allocation.tsv) · [Pooled large labels](../log/N6_20261216/final/large_allocations.tsv) · [Conditional count check](../log/N6_20261216/final/conditional_K.tsv)

Labels below 1% here are classified using pooled estimates. Very small probabilities and even a completely unvisited label are possible. “Excluded” is the largest pooled empirical mass absent from any one stream. Neither it nor the count of labels observed is a bound on the true missing mass. Component ESS uses the squared sum of weights divided by the sum of squared weights inside a label, before any cross-stream pooling. A low ESS indicates that a few particles dominate that label.

| States | Arm | Positive labels pooled | Labels ≥1% | Pooled share below 1% | Worst ESS for a large label | Excluded |
|---|---:|---:|---:|---:|---:|---:|
| 12 | 2 | 200 | 11 | .10637 | 49.66 | .01168 |
| 12 | 4 | 533 | 11 | .09513 | 31.24 | .00135 |
| 32 | 1 | 2,833 | 28 | .47784 | 29.30 | .17212 |
| 32 | 2 | 2,954 | 27 | .48147 | 29.26 | .15800 |
| 32 | 3 | 3,759 | 25 | .51401 | 15.94 | .16487 |
| 32 | 4 | 3,754 | 20 | .56698 | 1.31 | .15094 |
| 32 | 5 | 3,127 | 28 | .47814 | 29.21 | .15644 |
| 32 | 6 | 3,232 | 25 | .48934 | 1.00 | .14738 |

The two 12-state rows come from an [instrumented replay](../log/N6_20261216/alloc12/run.log) with matching hashes of the original full states, labels, scales and weights. The original 12-state run did not retain the individual-label frequency table for the remaining methods. No qualification depends on that gap. All six failed on log evidence, component ESS and endpoints. The 32-state logs include all six new methods. No label reaching 1% in the pool was entirely absent in any of the four streams in the shown rows. The worst label ESS remained below 50 in every row. True support is unknown among 4,096 and 4,294,967,296 possible labels.

For pooled K=0, arm 2 gave .58842 and .22546 by sampled indicators at the two sizes, versus .59171 and .22398 using the conditional probabilities. The latter still had stream ranges .03995 and .00868. In arm 4 these conditional ranges were .03421 and .03859. Reducing random label noise can help, but the underlying population also matters.

## Symmetric guard at tiny scales

At N=4,096, arm 2 produced 444 vetoes among 262,144 bank proposals in the two joint cases, compared with 39,113 among 524,288 proposals at the four fixed scales. The largest affected share of **current** particle weight in a single bank attempt rose from .00507 to .12465. Among these vetoes, 20 and 27,353 excluded proposals, respectively, gave a nonfinite diagnostic probe. The guard restores the original state, retaining its weight. None of these probe values enter the target or evidence. The increase is evidence of wasted bank proposals and may impair mixing. The per-attempt share is not missing posterior mass. Inspect GUARD5 and MOVE6 for the corresponding keys in the raw logs. The preliminary screens have a separate reporting caveat in the [incident record](../log/N6_20261216/development.md).
