# O-L1d-N2 | Multimode integration, history and scale uncertainty, conditional restarts

Approved by Tao on 15 December 2026. Written before any N2 implementation. Retain L1. Use only isolated development simulations in the [O-L1d](PLAN_OL1d.md) study. Respect [PLAN_Ver6](PLAN_Ver6.md) §§3, 5, 12–13, [D1d](design/D1d_OL1D.md), [rulings](design/D1d_OL1D_review_rules.md), [N1](PLAN_OL1d_N1.md) and [the N1 results](report/REP_OL1d_N1.md) except where explicitly extended here. No change to production KARST 1.1.4, R1, the four L1 residual families, W or B7b, prior settings, defaults, scoring, existing evidence, real or sealed data, calibration, formal comparison, new Adaptive A calls or forecasts. No truth in fitting, targeting, tuning or numerical assessment. Stop and report after N2. **If the projected full computation exceeds 1,000 CPU-hours, report to Tao before expansion and await his decision.**

## 1. Build independent references

Run six fixture families covering an analytic Gaussian, symmetric and asymmetric bimodal densities, overlapping peaks, weak or nearly singular curvature and joint histories with multiple scales. Use independent high-precision quadrature when feasible and importance or tempered sampling on selected complex inputs. Check independent replicates, effective coverage, normalization, weighting, moments, sign and intervals. Keep original S0 and S3 as comparators. Validate the records against pinned receipts before any new analysis. Distinguish mode, scale and history alternatives.

Use N1 indices 21, 268, 349 first, then 20 more after numerical and cost review. The 23 are the union of 14 anchors (21, 270, 268, 339, 301, 138, 294, 343, 350, 349, 372, 360, 362, 357), eight missed restarts (13, 20, 80, 240, 243, 311, 326, 349), 249 and 345. Do not count 349 twice. Assess all 372 physical inputs after clearance, including 331 previously unflagged, with 33 controls, 240 Oracle and 99 Adaptive B/C/D on 12 development datasets. Preserve missing histories and denominator uncertainty.

## 2. Multimode Laplace

At fixed history h and log scales z, compare M0 (N1 S3 single mode), M1 (distinct local Laplace masses) and M2 (overlap and non-Gaussian correction). For actual observed positive definite latent Hessian H at qualified mode k in dimension m use L_k = J_k + log det(H_k)/2 − m log(2π)/2. Compute −log sum exp(−L_k) and corresponding normalized weights. Prior mixture components are already marginalized in the original density. Preserve constants. Do not mix the expected-information covariance with H. Compare starts 4, 8, 16, 40, 80, deduplicate using geometry, curvature and path checks and test missing-mass risk. Never weight by optimizer arrival counts. Check the combined approximation using the actual joint target and a full mixture proposal or a separate validated integration method. Assess overlap and failures explicitly. Reoptimize scales under the new objective. Keep mode-specific landscapes and mass, relative contrasts, signs and intervals.

## 3. History and scale

Preserve the native history candidates (dt and 30, 100, 300, 1000, 3000 divided by birth rate if greater than dt, or the actual fixed history). Compare H0 profiled history, H1 equal prior mass on histories, H2 mass by log-time interval. Define the latter before fitting. Check comparable constants and any common improper factor. Keep scale bounds and the existing prior on each free log scale exactly once. Use the original free map for σ1, σ2, σ4. Compare Z0 optimization, Z1 outer Laplace with boundary checks and Z2 adaptive 3D integration validated independently. For integrated models, history mass is proportional to prior mass times the integral over z of exp(−L(h,z)). Expose unreliable, missing and discontinuous results. Keep sensitivity assumptions separate from the native estimator.

Use total variance to separate within-mode, between-mode, scale and history contributions in that order. Report original conditional SD, mean, 95% intervals, sign probabilities and pairwise contrasts. Evaluate relative fitness on the original reference and major weights before averaging. Assess whether conditional uncertainty omits important contributions, without claiming empirical calibration.

## 4. Conditional restarts

Benchmark R0 (N1 R), R-H (history), R-HZ (add scale), R-HZM (add mode and uncertainty checks). Freeze the limited candidate grid and tie rules before pilot access. Include history gaps below 1, 3 or 5, analogous history movement above 0.01/day, factor-two scale perturbations, weak curvature below 0.002, boundary or budget, distinct qualified solutions and material sign instability. Charge all probes. Begin with S0 and cheap checks, then additional starts, alternative histories and scales, then full search and integration when indicated. Preserve unresolved inputs and competitors. Do not rely on expensive reference information in a cheap trigger. Use leave-one-dataset-out validation with all shared controls and fits in their dataset fold. Assess the eight misses as regression cases. This is exploratory after N1.

## 5. Complete workflow

Compare N2-0 through N2-7 in order of (multimode, scale integration, history averaging) as 000, 100, 010, 001, 110, 101, 011, 111. Use identical inputs within a prior. Report sensitivity arms separately. Retain unavailable references, coverage and missing-risk bounds. Recompute the standardized residual e = g − Xb and its variance including all covariances and between-component variation. Calculate M from the resulting uncalibrated moments over every state on all 33 controls. Keep the original conditional result separate. Do not average maxima or issue flags. No null calibration.

## Quality and resources

Analytic tests ≤1e−7, log evidence change ≤0.01 under refinement, absolute mode-weight change ≤0.01, max observed and major difference ≤0.01/day against a validated reference, zero material sign reversals, Spearman ≥0.99 separately where defined, zero high-risk misses among verified cases and independent review of unresolved cases. Stabilize the distribution in a genuinely multimodal case. No requirement that competing modes have identical fitness. Keep N1 numerical checks where applicable. Prefer routine cost ≤2× matched S0, acceptable target ≤5×. Report physical costs separately from standalone ones. No prevalence or generalization claims from zero misses.

P0 fixtures planning estimate 5–20 CPU-hours, P1 three inputs 10–60, P2 other 20 inputs 50–300. These are preliminary. Re-estimate P3 full panel and P4 restart validation and independent replay from measured work including shared costs and uncertainty. Reconcile before expansion, preserve any earlier stop. Never substitute a cheaper design silently. Use guarded R and deterministic R/C++/TMB with fixed seeds, independent audit before any new reader or site release, both scans and add-only deployment. Follow existing execution and isolation stops. Record estimates, actuals, versions and checks. Retain traces on RED.

## Approved assignments and deliverables

| Work | Model | Effort |
|---|---|---|
| Mathematical design and freeze | gpt-6.3-astra | xhigh |
| Independent mathematical review | gpt-6.3-astra | xhigh |
| Integration and restart implementation | gpt-6.3-astra | high |
| Independent code and isolation audit | gpt-6.3-astra | xhigh |
| Numerical validation | gpt-6.2-astra | high |
| RED operations and resource reconciliation | gpt-6.2-sol | medium |
| Statistical analysis | gpt-6.3-astra | high |
| Independent reproduction and decision | gpt-6.3-astra | xhigh |

One high-effort delegate at a time. Record actual assignments and material changes. Escalate substantial anomalies to independent xhigh review. Deliver design/D1d_N2.md and report/REP_OL1d_N2.md with companion reports ending in _modes.md, _uncertainty.md and _restart.md. Label partial results at any user decision gate. Report whether the three approaches are reliable and affordable and whether formal comparison is supportable. Do not start it.
