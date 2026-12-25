# O-L1d-N9 | Independent populations, rare assignments and verification of regional evidence

Confirmed 16 December 2026 EST. Write this plan before implementation. Execute only P0-N9-1 through P0-N9-5 in this local isolated development directory on artificial fixtures. No production KARST changes, empirical fitting, site runs, P1, 72/325, formal comparisons, Package E, Git changes or publication. Stop and report before any P1 decision. Cap all numerical work, pilots, failures and checks at 20 CPU-hours. Do not use the remaining margin for extra experiments.

## Invariants and prior evidence

Keep L1, B7b, original observed-major count centering per draw, R3-D frozen A/B and separate C search with bidirectional tracking, M2-A, Z2-A/B/C, depth elimination and restoration, non-centering and Jacobians, H0/H1/H2, Q2-B/C, N5 corrected jumps, N6 early transitions, N7 conditional label probabilities and ancestry, N8-6 stratification, joint allocation and conditional CDF inversion. Preserve symmetric vetoes, the Student-t D2 divergent moment exclusion, tiny-scale fixes, closed upper scale boundary and particle 929 regression. B1 narrow and broad weights .95/.05, broad increment .35 and scale support [.0001,.5]. Preserve all three observed states and both tails. The [N8 decision](report/REP_OL1d_N8.md) remains frozen. The previous reserve becomes regression data only.

## P0-N9-1 | Reference and error decomposition

1 CPU-hour. gpt-6.3-astra xhigh. Reproduce T31–34 and critical numerical checks. Define T35 comparable peaks, T36 rare assignments with .1–5% mass, T37 a rare tail-dominant assignment and T38 rapid variation near zero temperature. Use analytical or high-precision deterministic reference integrals. Define separate development and new reserved fixtures prospectively. Distinguish uncertainty from regional mass, assignment probability conditional on region, and conditional fitness distribution given assignment. Hold two factors fixed and vary the third, invert the complete mixture and retain interactions.

## P0-N9-2 | Independent sampling within regions

3 CPU-hours. gpt-6.3-astra high. Compare N8-6 two populations (A0), four (A1), eight (A2) and pilot risk allocation among two, four and eight (A3). High risk if largest founder exceeds 25% or founder ESS below 10. Low risk if largest founder at most 10% and relative evidence SD at most 5%, unless high risk. Otherwise use four. Record tail ESS. Respect population-size floors and log infeasible designs. Separate pilot, seeds, initialization, resampling and founders. No transfer across populations or trimming of outliers. Average normalizers on the linear scale. Compare equal total particles per stream and measured CPU ceilings. Report founder and population shares, tail ancestry and replicated variability.

## P0-N9-3 | Individual low-probability assignments

4 CPU-hours. gpt-6.3-astra xhigh. B1 splits a parent into important exact labels and the disjoint supported remainder. Select using independent pilot mass at least 1%, at least 1% of a pooled 2.5% tail, or mass at least .1% with pilot ESS below 50. Prioritize tail risk if resources limit explicit strata. Preserve original prior masses exactly once and cover every excluded label in the remainder. B2 targeted one-label, swap and joint label/residual transitions retain uniform defensive proposals, reversibility and all proposal corrections. B3 conditional integration enumerates all 4,096 assignments for 12 states. Use count dynamic programming and explicit important assignments plus remainder diagnostics for 32. Compare individual and combined approaches. Never credit repeated labels or post-hoc pooled population counts as independent particles.

## P0-N9-4 | Independent regional normalizers

5 CPU-hours. gpt-6.3-astra xhigh. C1 uses independent tempered sampling and stepping-stone ratios with fresh initialization and random streams. Test mixing, between-chain agreement and correlation-adjusted ESS. C2 compares the original grid, a fourth-power ladder and pilot variance/error-based refinement. Record node means, variance, ESS, integral contributions and early-layer errors. C3 uses independent temperature samples for bidirectional bridge checks. Retain SMC and AIS controls. Declare all shared draws. C4 distinguishes simulation, grid, method disagreement and the propagated effects on fitness quantiles. Include reference mass once. Preserve comparator failures even on exact controls.

## P0-N9-5 | Frozen comparison, independent validation and decision

7 CPU-hours including auditing. gpt-6.3-astra high. Freeze A/B/C choices based on separate pilots before scoring. Arms 0 N7-4, 1 N8-6, 2 A, 3 B, 4 C, 5 A+B, 6 B+C, 7 A+B+C. Arms 2–7 extend N8-6. Preserve uncertainty in recombined regional integrals and paired comparisons. Run T31–34 regression, T35–38, 12/32 B1 joint, four fixed tiny-scale locations and 150 compatibility records. Open a new reserve once after a development seal. gpt-6.2-astra high performs independent numerical verification. gpt-6.3-astra xhigh reviews the mathematics and final decision. Use deterministic R, compiled helpers, TMB, Rmpfr and Python. Record actual assignments and any material differences. Escalate anomalies in support, normalizers, duplicate weights, Jacobians or quadrature for xhigh review before relying on affected conclusions.

## Gates

Four independent outer streams at N = 256, 1,024, 4,096, 16,384 including all internal populations per stream. Preserve the eight N8 checkpoints and truth where available. Stop an unchanged configuration on any necessary failure at 4,096. Two successive passing refinements are required. Compare changes, stream spreads, agreement and known truth. Keep unresolved rows separate from successful ones.

Deterministic error ≤1e−7 scaled by max(1, absolute reference), absolute for probabilities. Inner and outer log evidence ≤.005 each, total and material regional log Z ≤.01. Probability discrepancies ≤.01 including history, sign and cumulative weak assignments. No missing known component at ≥1%. Record smaller tail-sensitive groups. Terminal ESS ≥max(100,.05N), top weight ≤.01, component ESS ≥50 at mass ≥1%, each tail ESS ≥50. Relative fitness mean and endpoints ≤.01/day or fixture units. Conditional integration ≤.001/day. Rank correlation ≥.99 where defined with no material reversals. C-only ≤1% without material shifts. Monitor founder concentration, assignment coverage, between-population variance and MCSE of normalizers. P1 stays on hold regardless of result.
