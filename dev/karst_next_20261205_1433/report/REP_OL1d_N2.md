# O-L1d-N2 | Feasibility decision before panel expansion

15 December 2026 EST · Partial results · **HOLD for Tao**

**The current full reference is projected to exceed 1,000 CPU-hours and has not demonstrated the required numerical precision even on known targets.** Do not release the full 372-input study or formal prior comparison. Retain L1 in development. The next recommendation is to validate a more economical integration approach on the existing controls before considering a tightly capped three-case site benchmark. Neither action has been released.

[Approved plan](../PLAN_OL1d_N2.md) · [Numerical specification](../design/D1d_N2.md) · [Frozen review](../log/N2_design_review.md) · [Cost arithmetic and assumptions](../log/N2_20261215/BUDGET.md) · [Independent numerical checks](../log/N2_numerical.md) · [Decision record](../log/N2_decision.md)

## Budget trigger

The original panel has 2,204 candidate histories. The least expensive successful refinement in the frozen general-purpose integration scheme uses 1,517 distinct planned nodes per history after center reuse, eight starting points per node before escalation, and 16,384 draws per node across four streams. That is about 26.75 million starts and 54.78 billion draws. We counted overlapping work once and excluded prior N1 CPU consumption.

| Scenario | Search | Draws | Two-component subtotal, CPU-hours |
|---|---:|---:|---:|
| N1 ordinary-path rate and fastest 12-state synthetic draw | 883.7 | 222.9 | 1,106.6 |
| N1 tracked-path rate and same draw price | 1,685.0 | 222.9 | 1,907.9 |
| N1 tracked-path rate and 72-state B1 synthetic draw | 1,685.0 | 921.3 | 2,606.3 |

The search prices come from a guarded local replay of signed N1 timing records originally measured on RED. Draw prices come from local synthetic runs with the isolated R1 package. These are planning scenarios for the specified algorithm. The actual N2 cluster cost is unknown. Reoptimization, carriers, endpoint verification, additional doses, covariance, policy probes and independent replay still need resources. The nominal 1,908 hours therefore cannot serve as a complete funding request. [Reproducible cost table](../log/N2_20261215/forecast.log).

## Status against the five approved steps

| Step | Local work completed | Remaining under the hold |
|---|---|---|
| 1. Independent controls | Six synthetic families, signed N1 workload reproduction and local sparse pricing | Pilot identities and new reference calculations at 21, 268 and 349, then 20 more |
| 2. Multimode approximation | Dense M0/M1 comparisons, direct M2 with independent proposal and repeated starts and draws | Validated sparse multimode reference, depth-marginal check at real pilot points and scale reoptimization under M2 |
| 3. Scales and history | Three-history example, uncertainty decomposition and numerical integration checks | Adequate integration and distributed uncertainty on the development panel |
| 4. Restarts | Ten rules, dispatch, missingness and grouped selection tested on artificial inputs | Paid probes, response fits, verified risk labels and actual 12-fold comparison |
| 5. Whole workflow | Synthetic screen and variance identities, frozen comparison grid | Eight ablations on 372 inputs, 33 control screens and final scientific decision |

No new empirical N2 fit, cluster submission, pilot replacement, formal comparison, threshold calibration, forecast or operation on real or sealed samples occurred. All implementation and test files are confined to the study. The prior N1 conclusions stand.

## What the tests establish

1. [Mode integration](REP_OL1d_N2_modes.md) is sensitive to overlap and non-Gaussian curvature. On a quartic with tiny positive curvature, M1 estimates log mass 9.97124 when the answer is 1.93470. M2 improves the estimate but has very low effective sample size. Six of ten synthetic comparisons meet both diagnostic log-mass and component-weight streak requirements. Zero meet the full accuracy and stability rule. The fixtures have artificial units and differing scales. These counts cannot be applied to KARST pilot outcomes.
2. [History and uncertainty](REP_OL1d_N2_uncertainty.md) show why marginalizing can change both a mean and its uncertainty. In a constructed example, variance moves from 0.3666 at the best integrated history to 1.3995 under equal prior mass over histories. This is a demonstration of variance accounting only. The proposed three-dimensional scale integration misses the target even with a known inner integral. An empirical amount of underestimation in KARST remains unknown.
3. [Restart policy](REP_OL1d_N2_restart.md) tests include the absence of an eligible policy and missing references. Their synthetic success gives no new estimate of missed cases. The eight original misses remain open. The original screening statistic and conditional uncertainty remain unchanged.

## Recommended next decision

First address precision in a separately approved synthetic revision. For the outer integration, test conditional scale factorization and low-dimensional reference quadrature against exact answers, including the boundary case. For inner integration, test proposals that do not rely on local curvature alone and distinguish Monte Carlo interval noise from mode-discovery uncertainty. Verify the current and proposed estimators against the same targets. Keep the current failed results visible. Any change to the precision rule or reference definition needs an explicit review before pilot use.

If the revised controls pass, consider an authorization capped at 60 allocated CPU-hours for a fixed-point test on 21, 268 and 349 only. This would measure cost and coverage on site without approving the remaining panel. A new full forecast is required before expansion. No solver, prior family, screening rule or uncertainty estimate is endorsed at this point.
