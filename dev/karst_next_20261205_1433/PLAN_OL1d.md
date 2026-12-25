# O-L1d | Karyotype-specific residual priors

**Approved scope, 14 December 2026, 22:26 EST.** Tao asked to retain L1, test all four proposals, first write the plan to Markdown, then begin. This is the fourth exploratory L1 study. All four families enter both experiments regardless of scientific performance in either. The decision from O-L1b (G-B1) and the [O-L1c result](report/REP_OL1c.md) stand. No approval to release a prior, change the production package, use real or sealed data, run a forecast study, or advance L2 or C1–C3.

This supplements [PLAN_Ver6](PLAN_Ver6.md), specifically its L1 stop and two-form limit for this exploration. The prespecified comparison in [D1c](design/D1c_OL1C.md), its [clarifications](design/D1c_OL1C_review_rules.md), [D1b](design/D1b_OL1B.md) and [D1](design/D1_MEASURES.md) apply where unchanged. The detailed D1d specification and its independent review will fix operational choices before any prospective fit. Preserve superseded decisions and log every new one.

## 1. Question

Can the model recover large true fitness differences without sacrificing landscape accuracy? How much depends on knowing the exceptional karyotypes in advance? Prior experiments varied which states received a fixed residual SD of 1. On the same development simulations, removing the reference returned the observed-state error ratio to 1.000 but reduced the gain from 0.125881 to 0.023362. The gain conditional on a well-informed starting population fell from 0.049275 to 0. These observations motivated the present choices. Reuse of these data makes this an exploratory comparison.

## 2. Common model and fixed configurations

Use the isolated study build based on karst db9893c1fbe507201d1d0c5adc1b0d039f932b31. Modify only the distribution of the residual e_i = g_i − X_i b in log birth rate. Keep the fitted shared scale σ = σ4 with its existing hyperprior, trend, domain, transition, observation, start and prediction machinery. No hard reference constraint or post-fit recentering. B7b is the unchanged crossing. The ordinary prior is N(0, σ²). In the oracle study, only the designated set changes. Apply identical eligibility to the most-counted reference, including the existing tie rule.

| Family | Distribution on eligible states | Primary setting | Sensitivity settings |
|---|---|---|---|
| A, moderate widening | N(0, σ² + τ²) | A2, τ = 0.20 | A1, A3, A4 with τ = 0.10, 0.35, 0.50 respectively |
| B, two normal components | (1 − π) N(0, σ²) + π N(0, σ² + τ²) | B1, π = 0.05, τ = 0.35 | B2, π = 0.20, τ = 0.35 |
| C, regularized local shrinkage | N(0, σ² + s_i²), s_i² = c²τ²λ_i² / (c² + τ²λ_i²), independent λ_i ~ half-Cauchy(0,1) | C1, τ = 0.05, c = 0.35 | C2, τ = 0.10, c = 0.35 |
| D, Student t | t with location 0 and scale σ | D2, ν = 6 | D1, ν = 4 |

The settings are design choices. A adds variance. C caps the added scale, leaving the residual unrestricted. D uses the t scale parameter. Marginalize B by a stable log-sum-exp and C preferentially by one-dimensional quadrature. Compare C at increasing resolution and against an independent integral. Test normalized densities, gradients, curvature, fitted scales, the uncertainty calculation, secondary modes and extreme estimates. Check the four-degree t especially closely. Keep the Laplace computation consistent with each prior. Verify bitwise identity with every new option disabled before release.

## 3. Development population and comparisons

Two time points, both generators, all four iso conditions, both effects (×1.3 and ×2), all scheduled intervals. Reconstruct the guarded D1c keys and cross-check counts, paired inputs, rate, method, seed, library, truth, domain, membership of W and the source records before fitting. Use all 540 lit1–3 datasets on 23 bases (198, 162 and 180 respectively). Keep r1 separate throughout (360 datasets on 30 bases). No lit4 in the iso comparison.

**Oracle.** Use the original O-L1b set W including r where selected. Only the list is supplied to the changed prior, with no true fitness magnitude or direction. All ten configurations use the same W. Use the generating missegregation rate. Compare each configuration against default, then the same configuration + B7b against B7b. Retain b and c as historical references. The original W is empty in 286 of 900 datasets. Reuse deterministic control quantities only after identity and provenance checks, including retained errors. Never report a reused row as a newly run fit.

**Adaptive.** Always run A2, B1, C1 and D2. No W, truth labels, effect sizes or evaluation outcomes in targeting. B, C and D operate on all domain states. A screens an initial default fit using the absolute residual divided by its fitted uncertainty, including the covariance of g and the trend. Refit on the flagged states. Calibrate a maximum-statistic threshold from existing driver-free development simulations for a target probability of at most 5% of flagging any state per dataset. Cross-fit all calibrated quantities in five folds by base landscape. Keep all related samples and generators together. Freeze the screening, fallback, calibration and checking rules before results. Show achieved false positives. Never use oracle labels to select the adaptive states.

Run each primary configuration on 900 generating-rate datasets plain and 900 with B7b. Also run 540 lit1–3 datasets with KARST's default rate and ordinary start. At r1 the rate arms coincide. Only the default-rate plain setting avoids both additional oracle inputs. Match controls within arm. Do not attribute a benefit from the generating rate or B7b to the adaptive prior.

| Work | Counts | Planned new fit calls |
|---|---|---:|
| Oracle A | 614 × 4 × 2 | 4,912 |
| Oracle B, C, D | 614 × 2 × 2 each | 7,368 |
| Adaptive | 4 × (900 + 900 + 540) | 9,360 |
| Total main workload | 18,000 oracle rows including 5,720 prospective reuses, plus 9,360 adaptive rows | 21,640 |

The oracle subtotal is 12,280 new fits. Actual calls depend on verified reuse. Count screening, controls, identity, null calibration, multi-start and other checks separately. The earlier estimate of 286 CPU-hours extrapolates from O-L1c. Re-estimate from pilots before full arrays.

## 4. Decision and diagnostics

The four primary settings are fixed before O-L1d results. Six sensitivities cannot rescue a failed primary. Judge the two experiments separately on pooled lit1–3 using the generating-rate comparisons. All four criteria must pass together, without rounding.

| Item | Required result |
|---|---|
| Plain R-large gain against default | Median ≥ 0.10 and lower 95% limit > 0 |
| Crossed gain over B7b | Median ≥ 0.05 |
| Distance-0 RMSE ratio against default | Median ≤ 1.02 |
| Same ratio on W nonempty | Median ≤ 1.02 |

For Adaptive the fourth cell uses W for evaluation only. Report actual relaxation separately. Keep all non-acting rows in the first three items. Use pairwise changes or ratios before averaging within each base and taking the median across bases. D1 eligibility, invalid truth, first exclusion reason, absent records, score minima, minimum 10 bases and 20 pairs, and 10,000 whole-base bootstrap samples apply. Report denominators, missingness, method errors, and common support. Preserve warnings. Provide simultaneous intervals across the four primary configurations alongside the original criteria. Calibrated parameters use five-fold grouping. No tuning against evaluation truth. No interpretation of development intervals as independent confirmation.

Report stratified effects by generator, interval, rate, effect, original frame class, reference membership and crossing where supported. Include signed and absolute reference contrasts, pairwise difference RMS, centred non-reference error, R-large above one and excess, RMSE ratio ≥ 1.5, RMSE at distances one and two, false widening, Spearman, interval coverage, convergence, method errors, timing and memory. Add normalized large-edge error sqrt(sum((predicted step − true step)²) / sum(true step²)) on the same eligible edges, diagnostic only. Check modes, null effects and robustness under the existing study rules. Record uncertainties and data availability.

Both pass → prioritize formal evaluation. Oracle only → investigate identification. Adaptive only → independently investigate the source of gain. Neither → insufficient evidence for the family. Report all four families before deciding together. If several pass, compare recovery, error, overshoot, numerical stability and cost. No automatic promotion. If all fail, recommend closing this exploration. Stop for Tao after the report.

## 5. Execution, review and stops

| Stage | Role | Model | Reasoning |
|---|---|---|---|
| 1 | D1d specification and preregistration | gpt-6.3-astra | xhigh |
| 2 | Independent mathematical and statistical review | gpt-6.3-astra | xhigh |
| 3 | Study-only TMB implementation and runners | gpt-6.3-astra | high |
| 4 | Independent code and isolation review | gpt-6.3-astra | xhigh |
| 5 | Numerical and identity validation | gpt-6.2-astra | high |
| 6 | RED pilot, production and accounting | gpt-6.2-sol | medium |
| 7 | Scoring, grouped calibration and diagnostics | gpt-6.3-astra | high |
| 8 | Independent numerical reproduction | gpt-6.3-astra | xhigh |
| 9 | Scientific report and decision | gpt-6.3-astra | xhigh |

Only one high-effort development or review delegate at once. Log actual models, effort, assignments, checks, versions and any changes. Independent gpt-6.3-astra xhigh review for material numerical anomalies. Use deterministic R/C++ computations, stable identity seeds, pinned input and code digests and new study output paths. Follow PLAN_Ver6 §§3, 5, 12–13 and briefs/COMMON.md. No new production reader may read inputs or sync before independent audit. Both static checks before arrays and after sync. No overwrites of RED files. Retain all source and scheduler evidence, including explicit counts of method errors and absent records.

Pilot twelve different nonempty W datasets, three per rate, covering generators, effects and reference membership where possible. Exercise all families. Freeze indices before fitting, retain matching valid pilot fits, and review numerical health, time and memory only. Reconcile records, hashes and scheduler states before expanding. Use the RED main study, xxlarge, one fit per task, no throttle, at most 12 hours initially, and one 3-day small add-hours monitor per array. Respect prior memory floors, OOM ladder and NODE_FAIL handling. Log estimates and actuals separately.

Pause and report any isolation or sealed-guard failure, off-option bitwise failure, unresolved numerical integral/gradient/Hessian defect, more than 5% failed fits in any array by the existing definition, or required change to registered models, scope or core decision rules. Recorded method errors remain outcomes. A scientific miss in one family does not cancel the other families.
