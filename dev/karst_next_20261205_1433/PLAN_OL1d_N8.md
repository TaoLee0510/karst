# O-L1d-N8 | Regional evidence and tail-targeted sampling

Approved on 16 December 2026 EST. Write this English plan before implementation. Execute only P0-N8-1 to P0-N8-5 in this isolated development directory on artificial fixtures. Maximum 20 CPU-hours including failed attempts, pilot runs and checks. Report before a decision on P1. No production KARST changes, empirical fitting, site runs, P1, 72/325 expansion, formal comparison, Package E, publication or Git changes.

## Context and invariants

[N6](report/REP_OL1d_N6_sparse.md) found log evidence ranges .06442 and .23002 with equal allocation to 16 cells. [N7](report/REP_OL1d_N7.md) reduced some sources of noise but no row qualified. N7-4 endpoint ranges for observed states 1/2/3 were .00199/.00214/.02180 and .00260/.00256/.04481 per day. Keep all three in scope.

Retain L1, B7b, original observed-major count centering per draw, R3-D frozen A/B and independent C with bidirectional tracking, M2-A, verified Z2-A/B/C, depth elimination and restoration, non-centering and Jacobians, H0/H1/H2, Q2-B/C and CDF mixture inversion. Preserve N5 corrected mode jumps, N6 early transitions, N7 founder and island diagnostics, conditional label probabilities, D1/D2 local integration with stronger displaced-peak checks, symmetric vetoes, and the Student-t D2 divergent moment exclusion. B1 remains .95/.05 with .35 broad increment and scale bounds [.0001,.5]. Retain particle 929 as a regression.

## A. Regional normalizers

Use the disjoint K classes 0, 1, 2, 3+ crossed with log-scale bands for residual SD σ4 bounded by .0001, .0002, .001, .01, .5, including the final endpoint. K is the number of broad latent labels. At fixed scales use only the containing band. Compute Zc as the integral of the physical target over cell c. Sum on the linear scale for total Z and divide once to form class probabilities. Restore the initial reference mass once. Keep geometric centers separate.

A1. Compare regional schedules with CESS .90, .95, .98, .995 and 1, 3, 5 sweeps. Use separate pilots and freeze schedules before scoring. Allow independent resets and updates per region. A2. Compare forward increments to bidirectional bridge ratios between adjacent temperatures of the same region with independently generated samples. Record overlap and contributions to uncertainty. A3. Use separate fixed-schedule AIS and thermodynamic integration. Compare quadrature grids and distinguish sampling, discretization and missing support. Keep the full temperature factor and constants.

## B. Rare components

Compare equal and pilot-mass allocation with minimum representation plus error-based allocation. Use a positive floor for every supported region. Allocate the variable evidence budget in proportion to estimated posterior mass times unit relative error divided by square root of per-sample cost. Identify whether count, scale, individual label, assignment or geometric weight limits ESS. Test restricted sampling, swaps and fully corrected defensive proposals for low-ESS components. Pilots and scored streams remain separate. No changes to target or original prior.

## C. Relative fitness tails

Use within-region conditional CDFs respecting each restriction. Form F(x) = sum_c Pc Fc(x) and invert at .025 and .975. Separate changes from regional weights and regional CDFs with each held fixed in turn. Account for sensitivity to small density at a quantile and covariance of evidence and tail integrals. Compare evidence-only, tail-only and joint error objectives. Track lower and upper tail ESS, tail founder ESS, replicated quantile standard errors, conditional vs empirical estimates and region-level contributions. Keep recombinable CDF information at fixed scales too. Continue to monitor all observed states.

## Work packages and responsibilities

1. P0-N8-1, 2 CPU-hours. Reproduce key N7 and numerical controls, derive errors and create T31 known regional evidence, T32 imbalanced mass, T33 rare-tail dominance and T34 tiny correlated multimodal targets. Reserve independent settings before tuning. gpt-6.3-astra xhigh.
2. P0-N8-2, 5 CPU-hours. A1–A3, regional integration, overlap and diagnostics. gpt-6.3-astra xhigh.
3. P0-N8-3, 5 CPU-hours. B1–B3 and C1–C3, pilot, targeting, ESS, conditional and empirical CDF checks. gpt-6.3-astra high.
4. P0-N8-4, 6 CPU-hours. Eight arms at equal N and measured CPU including pilots and supplemental work. 0 N7-4, 1 N7-5, 2 equal crossed regions, 3 regional SMC and evidence check, 4 plus evidence allocation, 5 plus tail allocation, 6 joint allocation with low-ESS targeting, 7 independent AIS. T31–34 development, 12 and 32 B1, four fixed tiny-scale challenges, non-B1 compatibility, algorithm and score seal, then a single new reserved validation opening. gpt-6.3-astra high.
5. P0-N8-5, 2 CPU-hours. Independent numerical checks by gpt-6.2-astra high, mathematical and decision review by gpt-6.3-astra xhigh, audit CPU and artifact integrity, and report. No automatic continuation.

Use seeded R, C++, TMB, Rmpfr and Python. Record actual roles and material deviations. Quarantine anomalies in normalizers, duplicated weights, Jacobians, support or integration for xhigh review before relying on affected claims.

## Gates

Four independent streams per dose at 256, 1,024, 4,096, 16,384. Require two successive passing refinements with changes, stream spread, independent agreement and truth where available. Stop each unchanged method on a necessary failure at 4,096. Preserve failed and blocked outcomes. Keep the N7 checkpoints .10/.25/.50/.75/.90/.95/.99/1.

Deterministic scaled error ≤1e−7 using max(1,|reference|), absolute for probabilities. Inner and outer log evidence discrepancies ≤.005 each, total and material regional log Z ≤.01. Probability discrepancies ≤.01 including history, sign and cumulative weak mass. No missing known component ≥1%. Monitor smaller groups for tail influence. Terminal ESS ≥max(100,.05N), top weight ≤.01, component ESS ≥50 at mass ≥1%, each tail ESS ≥50. Defined relative fitness means and endpoints ≤.01/day or fixture units, conditional numerical integration ≤.001/day, rank correlation ≥.99 where defined and no material reversals. C-only diagnostic ≤1% without material shifts. Repeatability alone does not certify accuracy or continuous coverage.
