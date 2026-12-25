# O-L1d-N7 | Particle ancestry and conditional component probabilities

Approved 16 December 2026 EST. Written before implementation. The scope is local artificial P0-N7-1 to P0-N7-5 only. Limit all tests including failures and retries to 20 CPU-hours. Report to Tao before any further decision. No production KARST edits, site access, empirical fitting, protected inputs, 72/325 expansion, P1, formal comparison, Package E or publication.

## Established results and invariants

Read [N6](report/REP_OL1d_N6.md), [review](log/N6_20261216/decision.md) and [derivations](design/D1d_N6.md). The first 12-state N6-3 stream at 1,024 finished with 255.90 ordinary ESS and 1.067 founder ESS for K=0. Ancestry loss started well before .75. The conditional K=0 range on the 12-state N6-2 example remained .03995. N7 addresses both problems.

Retain L1, B7b, major count centering per draw, R3-D frozen A/B discovery, separate C search and bidirectional tracking, M2-A, verified Z2-A/B/C, depth elimination and restoration, non-centered coordinates and Jacobians, H0/H1/H2, Q2-B/C and mixing CDFs before inversion. Preserve N5 jumps, N6 early moves, stratified evidence, full proposal correction, separate fixed AIS, high precision controls and guard vetoes. Retain B1 .95/.05, broad increment .35, original scale box [.0001,.5] and the established D2 divergent moment exclusion.

## Methods

A. Compare the N6 .80 CESS threshold with A1 .90 throughout, A2 .80/.95/.98 and A3 .90/.98/.99 across intervals cut at .25 and .75. A4 tests 1/3/5 invariant rejuvenation sweeps including shared, scale, single, related and bank kernels. Freeze rules before comparisons.

B. Track weighted founder ESS 1/sum_a W_a², largest founder share and surviving founders before and after resets, within components and bands and locally from .25/.50/.75. ESS below 10 or largest share above .25 is a diagnostic warning. Test randomized systematic, stratified and residual-stratified resampling and .30/.50/.70 ESS triggers. No offspring caps. Compare 1, 4, 8 and 16 independent populations sharing fixed total N within each stream. No exchanges. Average island normalizers on the linear scale and pool normalized expectations by evidence. Check for island dominance.

C. Compare sampled indicators on identical populations against exact conditional responsibilities at fixed physical residuals. Use polynomial recursion for the complete broad-count law and the four N6 classes. Evaluate all allocations for tractable 4, 8, 12 and 16 dimensional tests in batches. At 32 evaluate 529 allocations with K ≤ 2 plus prespecified higher-order patterns and a disjoint remainder. Use restricted conditioning inside strata or global conditional laws after full recombination. Separate sampled, analytically included and unknown support.

D. Integrate one residual and its label at fixed exterior using the prior-weighted integral of the powered H/q_s ratio. Repeat for related pairs and their four branch combinations. Preserve dependence. Do not multiply separately marginalized dependent site probabilities. Test marginal incremental weight M_next/M_current plus exact conditional restoration when available. Where integration is approximate retain the verified N6 forward/reverse correction. Check every constant and common measure. Use separate matched paths for D3.

## Five stages

1. P0-N7-1, 2 CPU-hours. Reproduce verified historical numerical controls through N6 and the ancestry collapse. Derive and independently verify normalization, Jacobian, conditional laws, corrections and island pooling. T27 known-truth ancestral loss, T28 late concentration, T29 enumerable weak allocations, T30 tiny scales with correlations and modes. Reserve one independent setting per family before tuning.
2. P0-N7-2, 4 CPU-hours. Screen A1–4 and B1–3. Measure ancestry, evidence and posterior accuracy together, including outlier impact. Preserve raw stages and pre-reset weights.
3. P0-N7-3, 6 CPU-hours. Compare direct counts, C1–3 and D1–2 on matched draws and D3 on separate paths. Measure probability error, omitted mass and variation against truth where available. Keep unvisited continuous support unresolved elsewhere.
4. P0-N7-4, 6 CPU-hours. Eight arms 0 N6-2, 1 N6-3, 2 N6-3+A, 3 N6-3+A+B, 4 same paths with C, 5 A+B+C+D on the stratified base, 6 N6-5, 7 independent AIS. Compare equal counts and measured CPU. Order T27–30 development, 12 B1, 32 B1, four frozen tiny-scale checks, A2/C1/D2 compatibility, algorithm and score seal, one opening of four fresh artificial validations.
5. P0-N7-5, 2 CPU-hours. Independent numerical and decision review, package and historical artifact checks, coverage, CPU and relative fitness. Report retained methods, unresolved errors and P1 eligibility. No automatic release.

## Decisions

Four independent streams per dose at 256, 1,024, 4,096 and 16,384. Require two successive passing refinements with change, spread, comparator agreement and truth where available. Stop unchanged methods at any failed necessary 4,096 condition. Record missing or blocked rows. Keep the N6 checkpoints .10/.25/.50/.75/.90/.95/.99/1. Deterministic error ≤1e-7 scaled by max(1,|reference|), absolute for probabilities. Log errors inner and outer ≤.005 each, total ≤.01. Intermediate, label, grouped, cumulative weak, history and sign probability errors ≤.01. No missed known component ≥.01. C-only mass ≤.01 without material movement. Defined relative fitness means and endpoints ≤.01/day or fixture units, conditional integration error ≤.001/day, rank correlation ≥.99 where defined and no material reversals. Terminal ESS ≥max(100,.05N), top weight ≤.01, component ESS ≥50 at mass ≥.01. A reduction of sampling noise alone cannot establish support completeness.

## Assignments

gpt-6.3-astra xhigh for derivations, integration design, anomaly and decision reviews. gpt-6.3-astra high for ancestry, implementation comparisons and costs. gpt-6.2-astra high for independent numerical verification. Deterministic R, C++, TMB, Rmpfr and Python. Stop affected methods for xhigh review on target, normalization, balance, Jacobian, duplicate or lost mass, or overflow problems. Record actual roles and any changes.
