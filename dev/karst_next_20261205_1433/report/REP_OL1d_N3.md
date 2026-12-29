# O-L1d-N3 | Local P0 decision, December 16, 2026 EST

**Keep L1 under study. Hold P1 and formal comparison.** The wider search recovered the known low-mass peaks on the artificial controls. The multiscale, multicenter estimator did not deliver stable relative fitness estimates on sparse R1 fixtures. This is a numerical finding. It does not select a prior family, disprove L1 or measure forecast performance.

Only the five stages in the [approved plan](../PLAN_OL1d_N3.md) were run. We used artificial targets and the previously isolated R1 build. The 31 production fingerprints and all 36 N2 and 327 N2R entries were verified before and after. No production source was modified. There were no new pilot, empirical or sealed data, RED submissions, prediction work, formal comparisons or release actions.

## Decisions from the five stages

| Stage | Evidence | Decision |
|---|---|---|
| P0-N3-1 | Replayed T1–T10 and added three development cases for each of T11–14. All 12 development references passed the [independent checks](../log/N3_20261215/num_review.md), maximum scaled discrepancy 3.79 × 10⁻¹² or less. | Retain the numerical controls and original failures. |
| P0-N3-2 | [Sampling](REP_OL1d_N3_sampling.md) tested single, multiple and joint scale locations, multiple modes and three weight allocations. One of 25 focused dense screen outputs cleared its local gate. None of 416 short sparse streams passed both weight requirements. | No allocation qualified. The short screens alone are inconclusive. |
| P0-N3-3 | [Restart search](REP_OL1d_N3_restart.md) found all known modes at 34/34 regular development locations with R3-D at 40 starts per bank, versus 29/34 for the original at 80. Two singular locations remain separate. R3-D reached 12/12 reserved locations at 40, versus 9/12 for the original at 40 and 12/12 at 80. | Retain the wider starts as a diagnostic. The A/B union cannot certify coverage in the sparse tail. |
| P0-N3-4 | [Combinations](REP_OL1d_N3_combination.md) met numerical conditions in 2/60 dense development outputs, both on one easy T13 setting at a single replacement anchor. The priority 11 combination passed 0/15. All four strategies together passed 0/20 reserved outputs. No sparse combination cleared the required checks. | Keep the failure records. Do not expand the combined methods to 72 or 325 states. |
| P0-N3-5 | The analytic Gaussian control and stable log-count correction worked in their verified domains. Paired sampling alone left overlap and wide-Gaussian failures. [Recorded cost](REP_OL1d_N3_budget.md) was about 0.254 of 20 CPU-hours. | No full-budget estimate or general accuracy certificate. Stop for a new decision. |

## Why improved discovery did not solve estimation

A start can locate a maximum while the draws around all located maxima still give too little coverage to estimate probability mass. In B1, two low residual-scale locations gained 7 and 6 centers at 12 states and 14 and 15 at 32 states from a separate challenge. Just 1/32 streams passed the conditional weight and component checks. The [challenge table](../log/N3_20261215/final/challenge.tsv) provides conditional sensitivity signals only. There is no reliable bound on integrated missing mass.

On the 12- and 32-state control/B1 panel there were 4 settings × 6 arms × 8 streams = 192. The three 12-state representatives A2, C1 and D2 added 144. At 4,096 draws per stream, only 13/336 met the effective sample size floor of 204.8. **Zero of 336** met the maximum normalized weight of 0.01. The best maximum weight was 0.01486. At the failed 4,096 refinement, only one further dose would have remained. Two consecutive successes were therefore impossible within the approved ladder.

For each setting and arm, pool four streams within each estimator and compare the two estimates over the same observed states. At 4,096 draws, 32/42 maximum mean gaps and 40/42 maximum 95% interval endpoint gaps exceeded 0.01/day. Within-estimator spread exceeded 0.01/day for both quantities in 42/42. All 42 pooled rank correlations were 1, with zero material sign reversals between those two pools. These artificial panels have just three observed states. Rank agreement does not bound the numerical error. Differences between estimators measure instability, with no known sparse truth for determining bias.

| Arm 11, seven sparse locations | Eligible streams | Maximum mean gap/day | Maximum endpoint gap/day |
|---|---:|---:|---:|
| 12 control | 0/8 | 0.03173 | 0.02200 |
| 12 B1 | 0/8 | 0.05585 | 0.03585 |
| 32 control | 0/8 | 0.03005 | 0.01506 |
| 32 B1 | 0/8 | 0.02210 | 0.09174 |
| 12 A2 | 0/8 | 0.03091 | 0.01186 |
| 12 C1 | 0/8 | 0.01501 | 0.07175 |
| 12 D2 | 0/8 | 0.01029 | 0.03774 |

These are the cross-estimator columns of [sparse.tsv](../log/N3_20261215/final/sparse.tsv). The 11 arm used equal allocation over centers found at seven conditional-scale locations. The local-mass and separate adapted allocations also failed. No change to gates was made. A higher budget alone was not a reason to run a disqualified method.

## Verification and limits

- The [design](../design/D1d_N3.md) and [freeze review](../log/N3_20261215/design_review.md) preceded measurements. The original N3 developer assignments were retained. gpt-6.3-astra xhigh provided mathematical design and independent review, gpt-6.3-astra high handled implementation and integration, and gpt-6.2-astra high provided independent verification. R, TMB and high-precision arithmetic produced the numerical results.
- The failed dense merger check used an inadequate integration rule near mode birth and a fragile exact-zero comparison. The corrected branch explicitly records the singular point and refines both panels. An independent low-order T13 check also missed tolerance. Refining it to 64/96 nodes brought the discrepancy below 2 × 10⁻¹². The original failures remain in the logs.
- A translated log intensity of −2308.54 caused native Poisson underflow at an extreme control draw. Use the full normalized log-count identity in the local evaluator for very small intensities. Independent 128/224-bit replay gave a finite collapsed fixed-scale log target of −1578661051.135990. The calculation retained the draw. The separate soft-allocation correction sums covered responsibilities directly to prevent a negative floating-point complement.
- The [independent ruling](../log/N3_20261215/decision.md) supports partial diagnostic reporting only. A further [cross-bank replay](../log/N3_20261215/mergeCheck/run.log) repeated all 49 location-level challenge counts. All 513 inspected cross-bank merge pairs returned to the representative from the midpoint. The largest positive segment barrier was 3.05 × 10⁻¹² or less. This supports those duplicate decisions and cannot exclude unseen modes.
- There is no empirical prevalence, all-state uncertainty, calibrated interval coverage, prior ranking or future full-study cost conclusion. The original single-center comparator and the validated identities, conditional integration, profiling and log-space corrections remain available. Any future exploratory design should address sparse joint sampling and conditional mode coverage at low residual scales before reconsidering P1. No next phase has been started.

See the [replay guide](../log/N3_20261215/README.md), [measured CPU ledger](../log/N3_20261215/cpu.tsv), [checks](../log/N3_20261215/check.log) and [final manifest](../log/N3_20261215/p0.sha256).
