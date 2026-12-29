# O-L1d-N2R | Decision after the five local tests

15 December 2026 EST · **Retain L1. Hold P1 and the formal comparison.**

The four sampling configurations and three scale strategies have been tested on artificial controls in the isolated development environment. Conditional integration is accurate on the verified examples. A proposal centered at the fixed-scale solution often assigns almost all integrated mass to a few draws. Its observed-state relative fitness estimates remain sensitive to the random stream. More draws up to the approved cap did not resolve this problem. The tests do not compare the scientific merits of the four L1 prior families.

[Approved plan](../PLAN_OL1d_N2R.md) · [Mathematical design](../design/D1d_N2R.md) · [Sampling](REP_OL1d_N2R_sampling.md) · [Scale integration](REP_OL1d_N2R_scales.md) · [Error attribution](REP_OL1d_N2R_error.md) · [CPU and eligibility](REP_OL1d_N2R_budget.md) · [Reproduction](../log/N2R_20261215/README.md)

**Measured cost was 842.01 CPU seconds (0.2339 hours) for 21 local R executions including paired scans, failed attempts and replays.** At 16,384 draws per stream, 31/64 fixed-scale streams met both weight checks and 0/64 integrated streams did. All 64 integrated streams also failed the joint weight check at each smaller dose. The 60 CPU-hour P0 ceiling was respected. Full comparative cost remains unknown.

## Results by stage

| Stage | Tested locally | Decision |
|---|---|---|
| R1 | Replayed all ten conditional cases in T1–6. Added T7 rotation, T8 deliberately hidden mode, T9 separable scales and T10 artificial sparse R1. | Reference values independently verified where available. The original N2 replay matched to the last non-timing byte. No global sparse reference is available. |
| R2 | Compared the original proposal, two-sided energy profiles, multiple scales and independent adaptation. Tested independent sampling, Latin stratification and shifted Halton sequences. | Profiling resolved the quartic example. No fixed arm met all ten original tests. |
| R3 | Verified conditional factorization, tabulation, conditional reconstruction, joint-target normalization and depth removal. | T6 required a different integration order. T9 passed. All 11 sparse fixed-point identities passed. A depth cancellation defect in the experimental code was corrected and replayed. |
| R4 | Compared estimation noise, CDF estimation, discovery, scale and history errors. | The two remaining M2-A cases have different failure mechanisms. A separate missing-mode test invalidates high ESS as a guarantee of mode discovery. |
| R5 | Tested single-center reweighting at four sparse sizes, residual moments, conditional triggers and costs. | The sparse proposal fails weight criteria. Neither conditional restart reliability nor end-to-end affordability has been established. |

## How to interpret the dense results

The original N2 independent Monte Carlo calculation passed **0/10** complete conditional checks. In the new randomized comparison, using Q1 when an exact second-coordinate conditional distribution was available and Q2 otherwise, M2-0, M2-A, M2-B and M2-C respectively passed **8, 8, 7 and 8 out of 10**. Including T7 and T8 gives **9, 10, 7 and 9 out of 12**. These are descriptive combinations inspected after the tests. They do not justify choosing a different method separately for each example. Q1 integrates the second coordinate in the target and proposal as well as in the CDF. Its gains are not solely due to quantile inversion. See [all 48 randomized combination rows](../log/N2R_20261215/final/dense.tsv) and the [full 168-row study](../log/N2R_20261215/sample_v1/run.log).

The following three examples explain the proposed hold.

1. **Local curvature can give the wrong width.** The quartic and the very broad Gaussian share a curvature of 10⁻⁷. In a randomized quartic stream M2-0 produced ESS 5.67 from 16,384 draws. M2-A estimated width from both sides of the mode and obtained 15,494.56. The independent reference log integral is 1.934700674. All eight corrected streams had ESS above 15,331. The broad Gaussian still failed the absolute mean and interval checks. Its worst final endpoint discrepancy was 3.4833 in fixture units.
2. **A good final estimate can fail the refinement criterion.** For the overlap setting ±1.1, M2-A had endpoint movement 0.01854 at 4,096, then 0.00194 at 16,384. This is one successful refinement. Two are required. The two arms M2-0 and M2-A used the same proposal density on this example, with separate randomizations. Their different pass status does not show that profiling harmed accuracy.
3. **High ESS can conceal missing support.** Both ordinary search banks missed a 3% peak through 80 starts. In one deliberately restricted stream, ESS was 16,365.74, while the upper endpoint error was 7.459. The wider bank found the peak at eight starts. The successful T8 union used that wider search. It does not clear the original search strategy.

The [MCSE table](../log/N2R_20261215/final/mcse.tsv) gives four-stream precision diagnostics for the first coordinate of every combination and refinement. They describe variation in a stream average. Shared bias or an unseen peak can affect all four streams similarly.

## Why the sparse result matters

![Weight concentration at fixed and integrated scales](REP_OL1d_N2R_fig/T10_weights.png)

[Vector figure](REP_OL1d_N2R_fig/T10_weights.pdf) · [Dose-by-dose statistics](../log/N2R_20261215/final/nested.tsv)

Passing both weight criteria alone does not qualify a calculation. The only fixed-scale setting with eight eligible streams at the final dose was the 325-state control. At 4,096 it had zero eligible streams. At 16,384 the log-integral range in the four primary streams was 0.06498, above the 0.005 inner tolerance. No sparse setting cleared the complete numerical checks.

The fixed and integrated calculations used the same latent draws. For the 12-state B1 example at 16,384 draws, median ESS fell from about 2,055 at fixed scales to 57 after integrating the scales. A single integrated weight reached 69.7%. Across streams the maximum difference in an observed state's mean was about 0.109/day. That spread measures instability in estimates for the same integrated target. No biological effect was measured. The truth for the full sparse distribution is unknown.

A scale integral may evaluate the density accurately at every checked location while the proposal rarely visits important locations. Improving the scalar quadrature alone cannot resolve this. The single-center sparse test covers control and B1 at all four sizes. A2, C1 and D2 had small fixed-point identity checks only. The synthetic targeting covered all states and the examples had no active B7b overrides. No result establishes that the problem occurs at a particular frequency on the original development panel.

The [synthetic restart probe](../log/N2R_20261215/signals/run.log) held earlier history and scale checks clean. At eight starts only the wide bank exposed two modes and triggered the three R-HZM variants. With 256 draws per stream, the total ESS and maximum-weight signal never fired. Interval spread fired in every bank, even the wide one. Global ESS alone therefore missed an important mode, while an early interval-only rule did not discriminate. The [policy harness](../log/N2R_20261215/policy/run.log) passes logic tests. All eight historical misses and 12 dataset folds remain empirical obligations.

## Decision and next experiment

Keep the validated scalar factors and the stable handling of log depth for further local testing. The next experiment should build a shared proposal using several supported scale locations. Compare it against the present single-center proposal using identical artificial cases, independent search banks, full normalized proposal weights, matched CPU and the same original gates. Keep a separate check of the broad Gaussian and a wider independent search for the hidden peak. This suggestion is outside the completed runs.

Neither the full 800-hour engineering target nor the 1,000-hour full-study ceiling has been demonstrated. No site, P1, pilot data, real or sealed sample, calibration, forecast, new adaptive decision or formal comparison was released. No production file was changed. The original N1 and N2 conclusions remain in force.

## Review record

[Decision](../log/N2R_20261215/decision.md) · [Design freeze](../log/N2R_20261215/design_review.md) · [Depth correction](../log/N2R_20261215/depth_review.md) · [Numerical reconstruction](../log/N2R_20261215/num_review.md) · [Integration review](../log/N2R_20261215/integration_review.md) · [Code review](../log/N2R_20261215/code_review.md)

Design, factorization and independent review used gpt-6.3-astra xhigh. Dense implementation, diagnostic scoring, recovery and cost integration review used gpt-6.3-astra high. Independent numerical verification used gpt-6.2-astra high. The coordinating session also wrote the sparse and scale prototypes, metering, summary and report code. No HPC role was activated. All numerical runs used deterministic scripts and recorded seeds. R reported installed TMB/gmp build-version notices. Isolated R1 fingerprints matched.
