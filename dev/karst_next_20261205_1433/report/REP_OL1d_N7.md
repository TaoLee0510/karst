# O-L1d-N7 | Local artificial P0 decision

16 December 2026 EST · [Approved plan](../PLAN_OL1d_N7.md) · [Archive](../log/N7_20261216/README.md) · [Decision review](../log/N7_20261216/decision.md) · [CPU](REP_OL1d_N7_budget.md)

**Retain L1 and R3-D. Hold P1.** Protecting particle ancestry helped two prespecified comparisons. Replacing sampled labels by their conditional probabilities reduced repeated-run variation in both sparse examples. Important errors remain in the weights assigned to the continuous posterior, in small components and in the tails of relative fitness. N7 does not establish a preferred prior for empirical KARST.

## What changed

1. **Fewer lineages were lost on the two main island comparisons.** At 4,096 particles, one population with the stepped temperature schedule and extra sweeps gave minimum founder ESS of 76 and 721 at 12 and 32 states. Four islands with residual-stratified resampling gave 458 and 883. The log evidence ranges fell from .17130 to .05555 and from .07102 to .03383. Target ≤.005. Both the resampling method and the partition changed. Separate screens show that excessive subdivision can concentrate weight in one island.
2. **Conditional labels reduced the random assignment error on identical trajectories.** The largest four-class K ranges fell from .04213 to .03639 and from .03563 to .02220. K counts sites in the broad B1 component. Both remain above .01. The fitness CDF and log evidence are identical on the paired paths. A separate corrected transport run with pair integration reduced the first two sites' joint broad-probability range from .000462 to .0000448 at 12 and from .000324 to .0000283 at 32. Its all-narrow ranges were .03310 and .00303. A stable local event cannot validate the full distribution.
3. **Posterior tails remain sensitive.** Every joint arm retained the rank of the three observed-state means across streams. Every arm exceeded .01/day for the largest 95% interval endpoint spread. The best observed spreads were .02180/day and .01933/day. Under four frozen scale settings, removing the estimated share of additional C centers shifted the mean by at most .00924/day, yet 13/112 runs moved an endpoint by more than .01/day. This sensitivity check does not bound a true missing probability.

[![Repeated-run precision at 12 and 32 states](REP_OL1d_N7_precision.svg)](REP_OL1d_N7_precision.svg)

## Five completed steps

| Stage | Result | Interpretation |
|---|---|---|
| P0-N7-1 | 36,696 selected historical records matched. [Independent checks](../log/N7_20261216/num_review.md) covered 56 reference rows and 561,440 allocation probabilities. | The original within-cell ESS of 255.90 and founder ESS of 1.067 were reproduced. One ancestor supplied 96.79% of that cell's weight. |
| P0-N7-2 | [Ancestry tests](REP_OL1d_N7_ancestry.md) compared temperature rules, sweeps, resamplers, triggers and population splits. No sparse screen met the log criterion. | A fix for a single starting seed failed on fresh draws. With 16 islands one island supplied 65.68% of the evidence in one stream. |
| P0-N7-3 | [Conditional integration](REP_OL1d_N7_integrate.md) and [independent numerical checks](../log/N7_20261216/num_review.md) agreed for tested reference probabilities to 1.04 × 10⁻⁸ and restricted D3 log weights to 4.16 × 10⁻¹¹ scaled. | Useful local estimators. One later sparse D2 diagnostic is quarantined below. |
| P0-N7-4 | [Dense](REP_OL1d_N7_dense.md) 0/56 development and 0/32 new validation. [Sparse](REP_OL1d_N7_sparse.md) 0/16 joint and [fixed](REP_OL1d_N7_modes.md) 0/32. All 150 compatibility records matched. | Every unchanged method failed a necessary condition at 4,096. No 16,384-particle run. No model selection. |
| P0-N7-5 | [Audit](../log/N7_20261216/check.log) reconciled all inputs and outcomes. The [decision review](../log/N7_20261216/decision.md) covers residual risks. | 8,191.605087 CPU seconds including failed attempts and scripted analysis. All 2,760 protected checks agreed. |

The comparison denominators count method–fixture combinations. Arms 3 and 4 share trajectories. The fixed-scale challenges have 112 distinct streams at 4,096 across 28 independent method–location combinations. All exceeded 1% assigned to additional C centers (5.13–25.08%). Only 21 passed the ordinary and geometric component weight checks. The 32-state cases passed none of those 56 checks. The dense and sparse cases use different targets. They are separate tests.

## Two known-truth tests explain the decision

**Late concentration, T28.** In the single reserved example the true probability of every site being broad was .852370. Arm 0 estimated .034495. Arms 4 and 5 recovered .851988 and .853943. Even with this recovery, between-stream log evidence ranges of .06920 and .06333 exceeded .005. All 32 validation rows failed the evidence and probability spread tests, including when the supplementary founder cutoff was removed.

**Many weak assignments, T29.** In 16-dimensional development the paired samples represented 4,055 of 65,536 assignments, missing .90142 of the true mass in their sampled labels. The conditional calculation assigned positive probability to all 61,481 remaining assignments. Maximum terminal probability error rose from .01630 to .01718. In the 14-dimensional validation, conditional estimates included 12,839 additional assignments and reduced the maximum terminal error from .02043 to .01800. The threshold is .01. Enumeration handles label randomness given the represented residuals. It cannot establish how much of the continuous posterior has been visited.

[Paired truth results](../log/N7_20261216/final/dense_paired.tsv) · [All comparisons](../log/N7_20261216/final/dense.tsv) · [Probability details](../log/N7_20261216/final/dense_mass.tsv) · [Controls](../log/N7_20261216/final/compatibility.tsv)

## Numerical and scope qualifications

* The [anomaly review](../log/N7_20261216/anomaly.md) isolated three local branch failures at 12 states, arm 5, 1,024, stream 2 to particle 929. The stored double-precision weight was zero. Recomputing the four weighted event probabilities changed none of them. The refined 11 log integral still missed the tighter absolute criterion. The original warning stays and the affected repeated D2 summaries remain missing. This local postprocessing has no input to D3, evidence, fitness or the primary count rules. Zero stored weight gives no guarantee of zero target probability.
* [Development incidents](../log/N7_20261216/development.md) include four failed process entries and corrected pre-validation tests. [Reading notes](../log/N7_20261216/reading.md) document the derived table corrections and missing pooled fixed endpoints. The symmetric veto prevented risky bank proposals from entering estimation. It rejected 10.37% at the fixed scales. The historical D2 prior's divergent moment exclusion remains in force.
* Roles followed the numerical plan. The lead implemented the sparse comparisons and reconciled results directly. The gpt-6.3-astra high role implemented the dense comparisons and opened the four reserved settings once. The gpt-6.2-astra high role performed independent numerical verification. The gpt-6.3-astra xhigh reviewer also contributed to the derivation and local integration code. The final mathematical review therefore has prior involvement.
* Retain B7b, observed-major centering on every draw, M2-A, Z2-A/B/C, depth removal and restoration, non-centered coordinates with Jacobians, H0/H1/H2, Q2-B/C and CDF mixture inversion. Keep frozen R3-D A/B discovery with separate C challenge, the original B1 mixture and scale box, early corrected moves, stratified evidence, independent AIS and safety guards. Conditional labels and pair diagnostics remain useful research tools.

## Recommendation

Keep P1 on hold. If a separate P0 study is authorized, prioritize independent evaluation of evidence **within each count and scale region**. Compare contributions from shared history, scale and continuous residuals before allocating more particles. Check the rare component ESS and tail variation against exact small controls, then compare with an independently constructed reference for the two sparse examples. Keep the C search independent. No additional computation, formal comparison, package change or forecasting is authorized here.

The entire exercise used local artificial data. Formal KARST, 72/325 expansion, P1 and Package E remain untouched.
