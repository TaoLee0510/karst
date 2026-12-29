# O-L1d pilot warning review | 15 December 2026

**Decision — hold the formal expansion.** Four different datasets show material sensitivity in four of the 22 new warning fits. Three involve adaptive primary settings. The clearest fixed-scale example changes the sign of relative fitness for major karyotypes and improves both objective values at the same scales. A change of reference alone cannot do that to pairwise contrasts. The warning review provides no ranking of prior families, evidence of a general software bug, or estimate of the frequency of such changes outside the selected pilot cases.

All 372 pilot records stay as fitted. No score, replacement fit, change in convergence rules, exclusion, null calibration, Adaptive A pilot or expanded comparison has been made in this review. The public package is unchanged. This supplements the [launch report](REP_OL1d_launch.md), [numerical report](REP_OL1d_numerical.md), [review design](../design/D1d_warning_review.md) and [approved plan](../PLAN_OL1d.md).

## What the original warnings meant

The 372 physical fits comprise 339 candidates and 33 controls. Of 41 code-one fits, 34 were candidates and seven were controls. A control can be paired more than once. Across the 339 matched comparisons there were 22 candidate-only, 12 both, 59 control-only and 246 neither. All 339 had matching ordered karyotypes, major designation and both count vectors within the original dataset, rate, arm and start matches. The 22 candidate-only warnings cover 13 control combinations on seven of 12 pilot datasets, comprising 10 Oracle and 12 Adaptive fits, or 15 primary and seven sensitivity calls. All three formerly unexplained cases are part of those 22.

| Native reason, with multiple reasons possible | All 41 | 22 candidate-only |
|---|---:|---:|
| Projected gradient above 0.05 | 38 | 19 |
| Smallest inner eigenvalue below 0.002 | 21 | 9 |
| Better inner joint mode found from the model's initial values | 14 | 6 |
| Objective value not reproduced at the fit's mode | 3 | 2 |

The three flagged despite acceptable gradient and eigenvalue all had **only** the better-inner-mode reason. In all three, PORT reported convergence (code 0) and the stored posterior objective equalled the optimizer's reported value. KARST independently checked whether a different starting point for the latent variables gave a lower joint negative log density. It did. The package's `objective_difference` compares that other start with the reported objective. A posterior-minus-reported gap is measured separately.

## Same data, prior and fitted scales

Relative fitness is the fitted rate per day minus the count-weighted mean rate of the major karyotypes, as in [D1](../design/D1_MEASURES.md). We rebuilt each stored vector to within 1e−10 and kept history, beta, observations, major set and prior specification fixed. Every case returned to its stored solution when started there. The largest observed change on those 22 self-starts was 8.08e−10/day. Other starts revealed competing solutions.

J denotes the inner joint objective at fixed scales. L denotes the Laplace objective used for the scales. Deltas are new minus stored. Lower is better. A lower J need not lower L. The three rows below describe **the model's initial latent start**, the direct check relevant to the warning. The last column treats both a sign change and a shift above 0.01/day as a reversal.

| Pilot index and setting | ΔJ | ΔL | Largest observed change/day | Major maximum/day | States above 0.01/day | Reversals |
|---|---:|---:|---:|---:|---:|---:|
| 21 · Oracle B2, lit2 plain | −2.6381 | −2.5916 | 0.105600 | 0.105600 | 39/125 | 5, including 2 majors |
| 270 · Adaptive C1, lit1 plain | −0.2082 | +7.1410 | 0.240308 | 0.022130 | 19/19 | 3 |
| 301 · Adaptive B1, lit3 default rate plain | −7.3477 | −3.1439 | 0.000764 | 0.000073 | 0/78 | 0 |

* **21** is a sensitivity setting. Nineteen of 40 starts went to the same alternative cluster. A karyotype with 15 cells counted across the two observations changed from −0.017011 to +0.088589/day, a shift of 3.13 original marginal SD. The largest change in an observed pairwise difference was 0.157802/day. Adding a constant would preserve all such differences. A separate scale search reproduced nearly the same direction and magnitude.
* **270** is a primary. The initial alternative has a worse L by 7.141, outside the comparison window. Seven other starts found alternatives within the window, with ΔL around +2.56. The largest observed change among these was 0.245516/day, from −0.128982 to +0.116534 for a state counted once. In that run 18/19 observed states moved by more than 0.01/day, a pairwise difference moved by 0.253817/day, and the largest major change was 0.011303/day. This is sensitivity to plausible competing solutions. The alternatives had higher L than the stored result.
* **301** is a primary. The warning is genuine despite very small changes in the observed states. The largest unobserved shift at the initial alternative was 0.068215/day. Neither scale search passed the endpoint checks.

## Scope of material changes across all 22

For each case we applied 40 fixed-scale starts from the existing multi-start engine. A qualified fixed-scale mode has finite L, maximum absolute latent gradient below 1e−6 and positive minimum eigenvalue. The 880 starts yielded 847 qualified endpoints and 33 failed checks. Eleven cases had multiple clusters. All 22 had at least one qualified endpoint in the comparison window, including the stored start. There were 654 such endpoints and 53 of them differed from the stored mode by at least 0.001 in a latent coordinate. The number of starts reaching a mode does not estimate its posterior probability.

Two additional searches per fit reestimated the original free scales, from the stored and initial points. These retain the same prior family, hyperparameters, eligible states and history, while the fitted scale values can move. A fresh native check and independent replay tested the endpoint. Of 44 endpoints, 14 qualified in 12 cases. Eleven of these 14 reached the step tolerance and three stopped at the evaluation budget. Only 13 endpoints in 11 cases qualified **and** had ΔL < 3. Of the other 11 cases, ten had no qualified endpoint and one (index 304) had only a worse endpoint outside the window. Their scale sensitivity remains unresolved. The 30 rejected endpoints are excluded from claims about supported alternatives, with all recorded in the evidence.

The comparison window is ΔL < 3, including improvements. We summarized the largest absolute movement across counted states in each eligible probe. The 0.01/day flag and one original SD are descriptive checks. They have no role in eligibility or the scientific pass criteria. These changes are sensitivities to solving the same problem, not differences from truth.

| Index | Perturbation with largest eligible observed shift | ΔL | Observed maximum/day | Major maximum/day in that run | Observed pairwise maximum/day | Observed reversals | Evidence |
|---|---|---:|---:|---:|---:|---:|---|
| 21 · Oracle B2 | Fixed scales, different latent start | −2.592 | 0.105600 | 0.105600 | 0.157802 | 5 | Lower J and L, reproduced from 19 starts |
| 268 · Adaptive D2 | Scale search from stored point | +2.735 | 0.371709 | 0.068315 | 0.401642 | 0 | Both starts agree closely, higher L. Stored Hessian nearly singular |
| 270 · Adaptive C1 | Fixed scales, different latent start | +2.563 | 0.245516 | 0.011303 | 0.253817 | 1 | Several competing solutions, higher L |
| 339 · Adaptive B1 | Scale search from initial point | −0.021 | 0.268054 | 0.033550 | 0.301604 | 2 | Lower L by a small amount, search hit evaluation budget |

The extremes for 268 and 339 occur at small counts. In 268 a two-count state went from −0.06646 to −0.43817/day. Of 33 observed states, 31 moved above 0.01/day and 11 by more than one SD. The stored inner minimum was 2.48e−7. Two guarded scale endpoints gave shifts of 0.37171 and 0.37159/day, one reaching the step tolerance. In 339 a one-count state went from +0.05935 to −0.20870/day. Of 17 observed states, 15 moved above 0.01/day and two by more than one SD. The alternative passed native gradient, curvature and replay checks. The budget limit precludes claiming a fully optimized replacement. Both cases had very small fixed-scale changes in the comparable modes.

Across the four cases, all had some observed movement above one original marginal SD and a major shift above 0.01/day. Three had an observed reversal and one had a major reversal. The fixed-scale and scale-search sets overlap at index 21. Of the other 18 cases, eight had small changes under both checks and ten lack a comparable scale endpoint. Neither the four flagged cases nor the eight small cases justify a population rate. In particular, the three affected primary cases all use the generating rate. This panel cannot establish the safety or failure of ordinary-start default-rate fitting overall.

The two new objective-reproduction warnings were indices 138 and 294. The posterior-minus-reported gaps were +0.012597 and +0.013480. Their largest eligible observed changes were about 0.000319 and 0.000726/day, both from scale reestimation. Index 294's stored latent gradient was 1.20e−6. The warning category alone would have missed the larger sensitivities elsewhere. There is no basis here to attribute all warnings to the earlier synthetic C2 example.

Changing the prior against a matched control yielded median maximum observed differences of 0.03681/day in the 22 new-warning pairs and 0.04677/day in the 246 pairs without warnings. These descriptive distributions mix intended prior effects, differences between datasets and numerical sensitivity. They cannot isolate a causal warning effect. The decision relies on the within-fit probes above.

## Complete case table

Group is an anonymous within-panel dataset index. Gen means generating rate and both indicates coincident r1 arms. The reason codes are G for high gradient, F for low curvature, J for better inner joint mode and R for objective reproduction. N is the number of counted states. Q / modes gives qualified starts out of 40 and the number of distinct qualified clusters before applying the L window. Fixed and scale columns give per-day maxima for observed and major states across their respective qualified endpoints with ΔL < 3. Scale n is the number of such scale endpoints out of two. A dash means unavailable.

| Case | Pilot | Group | Setting | Rate and start | Reason | N | Q / modes | Fixed obs | Fixed major | Scale n | Scale obs | Scale major |
|---:|---:|---:|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | 21 | 1 | Oracle B2 | lit2 gen plain | J | 125 | 40 / 2 | 0.105600 | 0.105600 | 1 | 0.104891 | 0.104891 |
| 2 | 83 | 2 | Oracle C2 | lit3 gen plain | FG | 33 | 40 / 2 | 0.000027 | 0.000027 | 0 | — | — |
| 3 | 138 | 1 | Oracle A4 | lit2 gen B7b | GR | 125 | 36 / 1 | 2.70e-9 | 4.96e-10 | 1 | 0.000319 | 0.000252 |
| 4 | 140 | 1 | Oracle B2 | lit2 gen B7b | G | 125 | 40 / 1 | 2.92e-11 | 2.92e-11 | 1 | 0.000085 | 0.000048 |
| 5 | 144 | 1 | Oracle D2 | lit2 gen B7b | G | 125 | 40 / 1 | 9.30e-11 | 9.30e-11 | 1 | 0.000056 | 0.000030 |
| 6 | 165 | 3 | Oracle A1 | lit1 gen B7b | G | 42 | 40 / 1 | 7.84e-12 | 3.39e-12 | 1 | 0.000117 | 0.000117 |
| 7 | 169 | 3 | Oracle B1 | lit1 gen B7b | G | 42 | 40 / 1 | 9.24e-12 | 6.87e-12 | 2 | 0.002501 | 0.001025 |
| 8 | 173 | 3 | Oracle D1 | lit1 gen B7b | G | 42 | 40 / 1 | 1.37e-11 | 5.58e-12 | 1 | 0.000026 | 0.000019 |
| 9 | 174 | 3 | Oracle D2 | lit1 gen B7b | G | 42 | 40 / 1 | 2.99e-12 | 1.31e-12 | 1 | 0.000026 | 0.000023 |
| 10 | 222 | 4 | Oracle C2 | r1 both B7b | FG | 20 | 34 / 2 | 6.11e-6 | 6.11e-6 | 0 | — | — |
| 11 | 248 | 1 | Adaptive B1 | lit2 gen plain | FG | 125 | 26 / 3 | 6.33e-7 | 6.33e-7 | 0 | — | — |
| 12 | 267 | 2 | Adaptive C1 | lit3 gen plain | FGJ | 33 | 37 / 2 | 0.000063 | 3.08e-6 | 0 | — | — |
| 13 | 268 | 2 | Adaptive D2 | lit3 gen plain | FG | 33 | 40 / 3 | 0.000944 | 0.000014 | 2 | 0.371709 | 0.068315 |
| 14 | 270 | 5 | Adaptive C1 | lit1 gen plain | J | 19 | 40 / 7 | 0.245516 | 0.011303 | 0 | — | — |
| 15 | 278 | 6 | Adaptive B1 | lit2 gen plain | FGJ | 17 | 38 / 2 | 0.000029 | 0.000011 | 0 | — | — |
| 16 | 294 | 3 | Adaptive D2 | lit1 default plain | GR | 42 | 40 / 1 | 1.33e-9 | 1.24e-9 | 1 | 0.000726 | 0.000326 |
| 17 | 301 | 7 | Adaptive B1 | lit3 default plain | J | 78 | 39 / 15 | 0.000764 | 0.000073 | 0 | — | — |
| 18 | 304 | 6 | Adaptive B1 | lit2 default plain | FG | 17 | 40 / 17 | 1.03e-8 | 6.54e-9 | 0 | — | — |
| 19 | 320 | 3 | Adaptive D2 | lit1 gen B7b | FG | 42 | 39 / 1 | 0.000070 | 0.000070 | 0 | — | — |
| 20 | 328 | 2 | Adaptive C1 | lit3 gen B7b | G | 33 | 40 / 1 | 1.90e-9 | 8.26e-11 | 0 | — | — |
| 21 | 330 | 5 | Adaptive B1 | lit1 gen B7b | FGJ | 19 | 39 / 2 | 0.000091 | 3.75e-6 | 0 | — | — |
| 22 | 339 | 6 | Adaptive B1 | lit2 gen B7b | G | 17 | 39 / 1 | 8.77e-10 | 9.80e-11 | 1 | 0.268054 | 0.033550 |

## Decision and next work

Hold before the 3,177 driver-free screens, threshold freeze and 33 Adaptive A pilot decisions. No job or monitor from this review is active. The hold reflects numerical sensitivity in the scientific quantity of interest. All scheduled checks completed and the execution-failure stop did not fire. There is no basis to declare any of A–D effective or ineffective from these results.

For a subsequent isolated investigation, first reproduce the competing basins of indices 21 and 270 at the original scales. Separately trace scale paths in 268 and 339, including the curvature dependence and the search limit. Use 301 as a control for objective improvements with little observed change and retain both objective-reproduction examples. Evaluate any proposed common solver rule symmetrically on candidate and matched control inputs, including cases without warnings, before considering a new run. Such a change would require a separate decision. Do not select a solution using truth, delete warnings, or selectively substitute the alternative solutions.

## Reproduction and evidence

The pilot used isolated study R1 based on KARST 1.1.4. The public source checks cover 31 files. All work used development simulations. No forecast, real data or sealed sample was used. The 40 starts share the study identity seed within a dataset and arm. Separate fresh factorizations keep the diagnostic from reusing numerical factors from a previous endpoint. This targeted review does not replace the full D1d mode panel.

* [Diagnostic mathematics](../R/kn_d2d_warn_math.R), [guarded driver](../R/kn_d2d_warn.R), [local summary](../R/kn_d2d_warn_summary.R) and [case digest](../R/kn_d2d_warn_cases.R)
* [Audit and release](../log/D2d_warn_audit_W2.md), [RED accounting and signatures](../log/D2d_warn_RED.md), [independent findings](../log/D2d_warn_findings.md)
* [Guarded summary](../log/OL1d_20261215/warn/verified_warnings.log) and [case digest with selected endpoint details](../log/OL1d_20261215/warn/verified_cases.log). The independent local summary replay was byte-identical. It verifies the signed diagnostic output, without a second full run of the RED solver.
* [Four-file RED release](../log/OL1d_20261215/warn/W2.sha256), [local pins](../log/OL1d_20261215/warn/W2.local), [case reader pin](../log/OL1d_20261215/warn/W2cases.sha256) and [transfer hashes](../log/OL1d_20261215/warn_red/returned.sha256)

RED jobs 25447123, 25447125, 25447132 and 25447159 finished 0:0. Both small monitors were stopped after their arrays were terminal. Wall times for extraction, first case, remaining array and collection were 23, 209, 381 and 13 seconds. Measured CPU time excluding monitors was 2,672.467 seconds. Peak batch RSS was 2,197,912 K. Seven signed summaries were mirrored. Raw fit records remained on RED. No retries or overwrites.

To reproduce the two reports in new local processes from the study root after checking the pins, use the guarded commands below. No raw records are needed locally.

```sh
set -e
d=log/OL1d_20261215/warn
shasum -a 256 -c "$d/W2.local"
shasum -a 256 -c "$d/W2.sha256"
shasum -a 256 -c "$d/W2cases.sha256"
release=048bb61ddebbd752a4938d92dd2d149eb658083f3fd63aaf75766a71804f456a
plan=1e3d8bd0ef273d88182f9a2f255721aa6caca56c5521a0990e6703412524dd10
smoke=32268e0aaa2c63b7b2bfe37db94923a9da5e0fab838ba3f19fe3aa6b47b10c46
complete=2475dcaa2c7ba1298a0597c496645f6ffa9fbb9cbdd8e1d7f4b7b8c2a50f7264
Rscript --vanilla R/kn_d2d_warn.R read "$release" "$plan" 22 "$smoke" "$complete"
Rscript --vanilla R/kn_d2d_warn_cases.R read "$release" "$plan" 22 "$smoke" "$complete"
```
