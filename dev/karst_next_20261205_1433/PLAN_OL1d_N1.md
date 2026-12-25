# O-L1d-N1 | Numerical stabilization

**Approved by Tao on 15 December 2026.** This plan precedes implementation. Carry out the five steps in an isolated development environment, then report and stop for a decision on formal comparison. Follow [PLAN_OL1d](PLAN_OL1d.md), [D1d](design/D1d_OL1D.md), its [review rules](design/D1d_OL1D_review_rules.md), [PLAN_Ver6](PLAN_Ver6.md) §§3, 5, 12–13 and briefs/COMMON.md where unchanged. Inputs are the signed development pilot and the prior [warning review](report/REP_OL1d_warning_review.md). Existing R1 build, public KARST, prior families A–D, default prior, eligibility, calibration and objectives remain frozen. N1 permits only isolated solver experiments. No replacement of pilot fits, formal comparison, null calibration, new Adaptive A decisions, efficacy scoring, forecasts, truth-guided selection or real or sealed data.

## 1. Reproduce and characterize

Reproduce pilot indices 21 and 270 (competing modes), 268 (nearly singular curvature), 339 (budget), 301 (objective improvement with little observed change), 138 and 294 (objective reproduction) plus matched controls. First condition on the selected history and scales. Trace latent and scale paths, joint and Laplace objectives, gradients, curvature and relative fitness. Separate missed optima, unstable Laplace evaluations near flat directions and persistent competing solutions. Preserve the seven indexed records and the other cases. Use same-prior comparisons only to infer solver sensitivity.

## 2. Develop and compare four strategies

| Strategy | Inner mode | Scale search |
|---|---|---|
| S0 | Existing R1 solver | Existing R1 solver |
| S1 | Multiple latent starts | Original scale procedure |
| S2 | Ordinary inner search | Multiple scale starts with increased budgets |
| S3 | Multiple latent starts and mode tracking | Multiple scale starts with increased budgets |

Evaluate nested 4, 8, 16 and 40 latent starts, including original, initial, random and flat-direction perturbations. Use identity-based seeds. Test scale starts at the fitted and original points and lower and higher scales within the original bounds. Test current, double and quadruple budgets. Assess branch changes, stability across prefixes and further independent starts where necessary. S3 is an intensive numerical reference, without a presumption of global optimality. Test lower-cost strategies against it. Pin the implementation, screen definitions, budgets, comparisons and escalation rules before reading new diagnostic outcomes.

## 3. Use the same selection rules

At fixed scales compare qualified inner solutions by J, the joint negative log density. At different scales compare verified Laplace objectives L, lower preferred. Never rank scales by J. Assess positive curvature and the sensitivity of log determinants. Retain competing solutions and flag discontinuity, flat directions, finite-budget termination and meaningful fitness differences. Diagnose the limitations of single-mode Laplace without changing the statistical model. Never use truth to break ties or choose a solver. No post-fit shift, outcome exclusion or selective rescue.

## 4. Validate on the pilot

First review diagnostics, verification, cost and memory on the seven cases with matched controls. Only after that review expand numerical validation to the original 372 physical inputs, with 33 controls, 240 Oracle and 99 Adaptive B/C/D. Include all 331 originally unflagged calls. Apply common rules and count physical work and any deterministic reuse separately. Record comparisons by original warning, setting, rate and start. Use the original data, domain, kernels and observation and initial population priors. No adaptive targeting changes.

## 5. Recheck the complete workflow

Allow the original history procedure to operate across all its candidate histories. Inspect changes in history selection, fitted scales and boundaries. Reconstruct and verify uncertainty, covariance and the residual and maximum statistic underlying the Adaptive A screen. Keep calibration and new A fits on hold. Report limitations separately for failed, unavailable and ambiguous fits, and distinguish changes caused by solver, history and scale.

## Quality, costs and stops

Retain native checks. Target maximum latent gradient <1e−6, projected scale gradient ≤0.05, minimum inner eigenvalue ≥0.002 and absolute objective replay gap ≤0.001. Compare observed, major and unobserved states separately. For numerical stability emphasize observed and major maximum changes ≤0.01/day, no material sign reversal (opposite signs and absolute change >0.01/day), and Spearman ≥0.99 as a diagnostic where defined. Report pairwise contrasts and uncertainty. Compare same-data, same-prior runs. These diagnostic thresholds trigger independent review and never remove observations or redefine scientific success. Distinguish budget from endpoint qualification. Retain unresolved cases.

Previous 372 fits cost 3.66 CPU-hours and W2 cost 0.74. Estimate this work from a staged pilot. Prefer ≤2× cost, assess 2–5× against stability and prioritize common adaptive restart evaluation above 5×. Check missed risk on unflagged fits. A cost warning triggers review of the expansion strategy. Use deterministic R/C++ and pinned SHA-256 manifests. Both static checks, independent audit before any new reader or RED shipment, add-only site sync, estimates and actuals, one CPU per task, xxlarge initially ≤12 h, no throttle, one 3-day small hours monitor per array, and established escalation and retry rules apply. Pause expansion for a material anomaly, failed isolation or identity, unresolved numerical defect or >5% execution failures under the existing definition. Review expected numerical findings independently without conditioning on efficacy.

## Roles and decision

| Work | Model | Effort |
|---|---|---|
| Mathematical analysis and specification | gpt-6.3-astra | xhigh |
| Independent mathematical review | gpt-6.3-astra | xhigh |
| Implementation | gpt-6.3-astra | high |
| Code and isolation audit | gpt-6.3-astra | xhigh |
| Numerical and synthetic validation | gpt-6.2-astra | high |
| RED execution and resource accounting | gpt-6.2-sol | medium |
| Pilot analysis | gpt-6.3-astra | high |
| Independent reproduction and decision | gpt-6.3-astra | xhigh |

One high-effort delegate at a time. Record actual assignments, reasoning efforts, versions and material changes. Escalate numerical anomalies for independent xhigh review. Report whether a stable, affordable common solver is available, an adaptive restart is worth developing, competing modes warrant multimode Laplace investigation or uncertainty and identifiability require separate study. Preserve all prior evidence. **Stop after the N1 report for Tao. No automatic formal comparison or software change.**
