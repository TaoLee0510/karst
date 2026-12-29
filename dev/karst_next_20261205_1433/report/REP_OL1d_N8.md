# O-L1d-N8 | P0 decision and handoff

16 December 2026, EST · [Approved plan](../PLAN_OL1d_N8.md) · [Reproduction and data dictionary](../log/N8_20261216/README.md) · [Budget and checks](REP_OL1d_N8_budget.md)

**Keep L1 and R3-D. Hold P1.** Arm 6 improved the worst interval endpoint in both artificial joint problems. It did not resolve the regional evidence, rare-assignment or geometric coverage requirements. These experiments inform the reliability of numerical inference under the same prior. They do not select a prior or measure prediction accuracy against alfak.

## Five work packages

| Stage | Evidence | Disposition |
|---|---|---|
| P0-N8-1 | [Derivation](../design/D1d_N8.md), [regression](REP_OL1d_N8_regression.md) and [known references](REP_OL1d_N8_dense.md). 12,622 selected N7 records reproduced. Independent verification of 243 reference rows and 27 terminal vectors gave maximum discrepancies of 6.04 × 10⁻¹⁴ in log evidence and 2.50 × 10⁻¹² in fitness summaries. | Arithmetic passed on the tested inputs. The separate particle 929 refinement passed. Preserve the original N7 auxiliary quarantine. |
| P0-N8-2 | [Regional evidence](REP_OL1d_N8_evidence.md). Twelve conditional-ESS and sweep settings, then two dimensions, three grid levels and four independent streams. A refined AIS path assigned 82.33% to a cell with founder ESS 1.20. | Retain disjoint regional integration and multiple checks. High overlap alone cannot establish accuracy. |
| P0-N8-3 | [Allocation](../log/N8_20261216/final/allocation.tsv), [conditional CDF and tail analysis](REP_OL1d_N8_sparse.md). A T33 class with just 4.49% mass contributed 98.80% of the first upper tail. The third observed sparse site is still sensitive to variation within regions. | Retain conditional CDF inversion, the two counterfactuals, and rare-label, tail and founder diagnostics. |
| P0-N8-4 | [Development and single reserved opening](REP_OL1d_N8_dense.md), [joint](REP_OL1d_N8_sparse.md), [fixed](REP_OL1d_N8_modes.md) and [compatibility](../log/N8_20261216/final/compatibility.tsv). All 150 compatibility records match. | 0/32 development, 0/32 reserved, 0/16 joint, 0/32 fixed qualified. All stopped at 4,096. |
| P0-N8-5 | [Numerical review](../log/N8_20261216/num_review.md), [method review](../log/N8_20261216/math_review.md), [decision review](../log/N8_20261216/decision.md), [integrity audit](../log/N8_20261216/check.log) and [development record](../log/N8_20261216/development.md). | 2.613646 of 20 CPU-hours used. All 3,804 protected file checks matched. Remain at P0. |

## Known truth and agreement

The 32 rows per set represent four artificial cases and eight arms. At each N each method used four independent streams. Eligibility requires all four streams to meet the single-stream conditions. Truth counts use the pooled estimate. Full qualification additionally checks variation across runs, refinement and agreement with an independent method.

| At N = 4,096 | [Development](../log/N8_20261216/denseMain1/results.tsv) | [Reserved](../log/N8_20261216/denseHeld1/results.tsv) |
|---|---|---|
| All four streams eligible | 19/32 | 22/32 |
| Interval endpoints within tolerance | 32/32 | 32/32 |
| All checkpoint total log Z errors ≤ .005 | 10/32 | 12/32 |
| Material regional log Z errors ≤ .01 | 2/32 | 4/32 |
| Probability errors ≤ .01 | 21/32 | 23/32 |
| All gates | 0/32 | 0/32 |

On reserved T33 arm 1, the independent regional comparison differed by .01077, above .01 even though the pooled truth checks passed. The comparator has finite precision. Failure to obtain independent confirmation is not by itself evidence of bias. No threshold changed and no repeated opening was used.

## Why the candidate is still blocked

At 4,096 particles per stream, the joint allocation arm (6) gave the following changes from N7-4 (0). Ranges are across four separately seeded streams. Lower ranges and higher ESS are preferable. The endpoint is the largest fluctuation across both limits of the 95% interval and all observed sites.

| Diagnostic | 12 states, 0 → 6 | 32 states, 0 → 6 | Required |
|---|---|---|---|
| Total log evidence range | .05554 → .06767 | .03383 → .07117 | ≤ .005 on joint path |
| Material regional log evidence range | .39689 → .54662 | .43090 → .44813 | ≤ .01 |
| Broad-count mass range | .03639 → .02038 | .02220 → .01430 | ≤ .01 |
| Minimum component ESS | 35.68 → 42.34 | 13.19 → 17.79 | ≥ 50 |
| Minimum tail ESS | 8.61 → 42.48 | 15.91 → 46.14 | ≥ 50 |
| Maximum mean range / day | .00696 → .00455 | .01259 → .00688 | ≤ .01 |
| Maximum endpoint range / day | .02180 → .01823 | .04481 → .01117 | ≤ .01 |

![Comparison across eight arms](REP_OL1d_N8_precision.svg)

The component bottleneck persists even with good cell ESS. For 32 states, arm 6 always had at least 66 effective samples in each material hard region. In one stream a particular assignment with probability 1.39% had only 17.79 effective samples. A design that stops checking at the count and scale levels can miss this.

At the upper endpoint of the third observed site, holding regional mass fixed left ranges of .01762 and .01011/day. Holding the within-cell distributions fixed left .00067 and .00162/day. Concentrating only on more precise regional probabilities will likely leave much of the observed tail instability intact. The effects interact and cannot be added. These are sensitivity tests on the sampled support.

The separate R3-D challenges also remain unresolved. In 128 of 128 fixed-scale streams, centers found only by the independent search carried over 1% of assigned weight. Removing that share changed a probability or interval endpoint beyond tolerance in 22 streams. The mean stayed within .01/day in all of them. This distinction matters when reporting uncertainty. C-only is sensitive to the geometric partition and cannot quantify unvisited posterior probability.

## Decision boundary

Keep the current prior and the validated numerical checks. Retain arm 6 as a diagnostic comparator. A future P0 design could test whether independent within-region replicates and sampling targeted at specific rare assignments can preserve distinct ancestors in both tails. It would also need a reliable independent regional normalizer, including control of early-temperature integration error. Separate the effects of within-region moves and budget reallocation in such a test. No such run is authorized here.

The sparse problems have no exact truth. The small reference problems have known truth under their own artificial models. Neither set establishes performance on empirical data. Nothing in P1, 72/325 expansion, Package E, the production package or a formal comparison was changed or run.

## Provenance and exceptions

The local source checkout was on branch `dev` at `db9893c1fbe507201d1d0c5adc1b0d039f932b31`. Development sources and untracked outputs are identified in the [N8 manifest](../log/N8_20261216/p0.sha256). Early guard initialization and path handling required repair. Before scoring, the dense implementation corrected normalization on tiny feasible sets and included the final scale boundary. Two reporting fixes, Python input materialization and checkpoint probability ordering, used separate copies and preserved all draws. The [named audit](../log/N8_20261216/named_final.log) verified every corrected comparison. All sparse cases already failed before the checkpoint veto. A supplementary shared weak-category comparison is explicitly descriptive. See the [record of roles and limitations](../log/N8_20261216/development.md).
