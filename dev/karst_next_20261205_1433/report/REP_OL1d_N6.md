# O-L1d-N6 | Earlier movement, unresolved component probabilities

16 December 2026 EST · Local artificial P0 only · [Approved plan](../PLAN_OL1d_N6.md) · [Reproduction index](../log/N6_20261216/README.md) · [Review](../log/N6_20261216/decision.md)

**Keep L1 and R3-D. Hold P1.** We achieved earlier bidirectional changes between broad and narrow B1 residuals. The estimates still fail the required precision for component probabilities, log evidence and relative fitness intervals. The result concerns sampling on artificial fixtures. It does not select a prior or establish relative prediction performance.

## What changed

B1 still assigns 95% prior probability to a narrow residual and 5% to a broader residual. We introduced the random label explicitly at the beginning of the calculation and allowed the residual and its label to change together as observations receive increasing weight. A move before the final temperature can affect later weights. A move after the last weighting can change a final draw without recovering evidence already lost.

In the joint sparse cases at 4,096 per stream, the proportion of comparable proposals that changed the physical pattern before the last weight rose from **.277% to 5.537%** for 12 states and **.309% to 6.232%** for 32 states with N6-2. Among all changes from these move families, 89.77% and 89.45% now occurred before the final weight. Both directions were observed. Proposal frequencies and schedules differ. See [matched denominators and next-step survival](REP_OL1d_N6_sparse.md).

![Eight checkpoints for the evidence and broad-count ranges](REP_OL1d_N6_milestones.svg)

The last part of the path remains unstable. Between t=.75 and t=1, the four-stream range in N6-2 log evidence increased from .0195 to .1660 at 12 states and from .0168 to .0707 at 32. A separate 12-state count-stratified stream at 1,024 had a final effective sample size of 267 and a founder effective sample size of just 1.12. Its all-narrow estimate was .9785 versus .5849–.6331 in the other three streams. A large number of well-weighted descendants can trace back to very few initial particles.

## Five-stage disposition

| Stage | Finding | Decision |
|---|---|---|
| P0-N6-1 | 12,629 numerical regression records matched. Exact development references checked independently at 160-bit precision. | Retain the reference calculations. |
| P0-N6-2 | All A/B variants screened. Earlier changes persist through the next weighting for many particles. | Retain the branch-aware reference and transition tests for development. |
| P0-N6-3 | Count and scale priors included once. Corrected transport log weights agreed within 6.68 × 10⁻¹¹ scaled error. Exact pair integration verified in the Gaussian controls. | Arithmetic passed. Individual probabilities remain unresolved. |
| P0-N6-4 | 0/49 known-truth development comparisons, 0/28 fresh validations, 0/12 new joint sparse B1 method-by-size comparisons. The two archived N5-4 comparisons also failed. | Every listed comparison failed a necessary check at 4,096. No unchanged 16,384 run. |
| P0-N6-5 | 2,039 earlier checks, including 31 production files, identical before and after. [0.94360 CPU-hours](REP_OL1d_N6_budget.md) measured, limit 20. | Complete the local study and report before any further decision. |

[Mathematical design](../design/D1d_N6.md) · [Screening](REP_OL1d_N6_screens.md) · [Independent numerical checks](../log/N6_20261216/num_review.md) · [Dense outcomes](REP_OL1d_N6_dense.md) · [Sparse outcomes](REP_OL1d_N6_sparse.md) · [Support and modes](REP_OL1d_N6_modes.md) · [Audit](../log/N6_20261216/check.log)

## How far from the required precision?

The smallest ranges among the six N6 arms at the equal-particle dose are shown below. Each cell selects the best observed value separately. They do not describe one winning method. These are ranges over four streams on artificial sparse B1 cases with no known joint truth.

| Diagnostic | Limit | 12 states | 32 states |
|---|---:|---:|---:|
| Log evidence | ≤.005 | .02310, arm 5 | .05190, arm 5 |
| Probability across K groups | ≤.01 | .01293, arm 5 | .01917, arm 2 |
| Relative fitness 95% endpoints, per day | ≤.01 | .02134, arm 4 | .01568, arm 3 |
| Best minimum monitored component ESS | ≥50 | 39.61, arm 3 | 43.45, arm 5 |

Arm 5 improved over the actual N5-4 comparator in both log evidence and endpoint ranges at both sizes. It still missed the limits, and only 1,024 particles fit within the respective arm 4 prices. No equal-budget success. The original non-B1 methods reproduced 150 numerical rows across two controls and 12-state A2, C1 and D2. All ten comparator-by-case log ranges exceeded .005. The demonstrated divergence of the first absolute and second moments for 12-state D2 remains an exclusion from finite moment claims. B1-specific operations are inapplicable to these controls.

## Why probability mass remains unresolved

* **A known counterexample.** T26 development has 65,536 possible assignments, all individually below 1%. Arm 5 achieved terminal log error .00469 and mass error .00590. Yet the labels missing from all four terminal populations together carried **77.66%** of the known probability. On the fresh 14-dimensional T26 the corresponding figure was **28.00%**. A group sum can be accurate even when many individual labels never appear. These omitted masses apply only to the enumerated controls.
* **Four fixed-scale checks.** At these locations the N5-4 total log evidence was within .026 of N6-3's all-narrow contribution. Adding the broad classes increased the N6-3 total over N5-4 by .49–1.52 log units. This is consistent with earlier undercoverage. The true gap remains unknown. The evidence decomposition is an exploratory diagnostic and played no role in the validation.
* **Separate geometric search.** R3-D's independent C challenge found extra centers receiving 10.91–23.13% of empirical soft responsibility in 80/80 streams at 4,096. Removing that contribution moved 95% endpoints by more than .01/day in 11 streams. This partition differs from label probabilities and does not measure the unseen mass of the joint posterior.

## Boundaries and next decision

The [development record](../log/N6_20261216/development.md) documents the corrected verifier conversion, the screening diagnostic, guard vetoes and implementation details. Dense arm 0 adapts the N5-4 path to permit exact reference calculations. The sparse comparator uses original archived N5-4 outputs. The sparse D step uses corrected proposals. Only the appropriate analytic controls claim exact marginalization. Full joint label-frequency tables at 12 states were verified by identical-population replay for arms 2 and 4. At 32 states all six methods are available. No unobserved sparse mass is assumed to be zero.

The gpt-6.3-astra xhigh reviewer handled derivations, anomalies and decision review, with prior involvement in the design. The gpt-6.3-astra high role implemented the dense methods, comparisons and single fresh opening. The lead implemented and reconciled the sparse methods and costs directly. The independent gpt-6.2-astra high role checked reference and correction arithmetic. The computation used deterministic seeded R, C++, TMB, MPFR and Python procedures. The [validation seal](../log/N6_20261216/holdout.sha256) predates the single opening. The held cases are now regression only.

If a further P0 is authorized, first test whether preserving independent founders within the last quarter of the weighting path reduces log evidence dispersion. Pair that with conditional integration of label probabilities and an independent estimate or bound on the unresolved remainder. Keep the current requirements on known tiny components, the independent bank and the relative fitness intervals. Do not infer unseen mass from observed frequencies alone. No new phase was launched. Formal KARST, L1, B7b, the R3-D construction, the original prior constants and centering, the verified numerical methods and existing Package E results are preserved. No empirical fitting, 72/325 expansion, P1 or formal comparison.
