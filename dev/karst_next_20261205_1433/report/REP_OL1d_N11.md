# O-L1d-N11 decision | 16 December 2026

**Keep L1, R3-D and N8-6. Hold P1.** All five authorized P0 stages are complete in isolated local development. The strongest gain was precise sampling of assignments that could be separated in every applicable band. The cost was a large loss of precision among other assignments. No candidate met the joint requirements for regional evidence, tail ancestry and conditional fitness precision. N8-6 remains a reference with known limitations. The experiments provide no basis for changing KARST or ranking priors on empirical data.

[Approved plan](../PLAN_OL1d_N11.md) · [Pilot and numerical evidence](REP_OL1d_N11_evidence.md) · [Sparse report](REP_OL1d_N11_sparse.md) · [Known-truth study](REP_OL1d_N11_dense.md) · [CPU audit](REP_OL1d_N11_budget.md) · [Archive](../log/N11_20261216/README.md)

## Decision at 4,096 particles per stream

Each comparison is a problem and arm with four independent streams. Eight arms include N8-6 and the seven active combinations. The first two studies have independent analytical truth. The other two measure repeatability and agreement with an independent numerical method. Column four holds region masses common across streams. The small controls also check known regional masses.

| Study | Pooled endpoint truth | Endpoint spread | Common-mass endpoints | Full qualification |
|---|---:|---:|---:|---:|
| T43–T46 development | 32/32 | 25/32 | 26/32 | **0/32** |
| T43–T46 single reserved opening | 31/32 | 27/32 | 24/32 | **0/32** |
| Joint B1, 12 and 32 states | Unknown | 0/16 | 0/16 | **0/16** |
| Four tiny-scale challenges | Unknown | 1/32 | 1/32 | **0/32** |

The 107/128 individually eligible development streams and 115/128 reserved streams produced good pooled endpoints in most known-truth cases. Yet material regional log normalizers matched truth in only 1/32 development and 0/32 reserved comparisons. Assignment log normalizers matched in 0/32 in each. In the sparse runs even the smallest four-stream log evidence range (.01053) exceeded .005. No comparison earned the 16,384-particle extension or two consecutive passing refinements. None passed at matched cost.

## Findings by stage

1. **P0-N11-1, regression and truth.** The historical failures at founders 3735, 1554 and 2792 and the site 5 and 27 trade-offs were reproduced. Twelve independent numerical checks passed. An ESS calculation for tiny positive assignment weights underflowed in one development pilot. Stable scaling, unchanged seeds, a full pilot recheck and an independent 192-bit density calculation resolved this arithmetic issue. The sampling limitations remain.
2. **P0-N11-2, conditional precision.** The sparse screen selected block Metropolis updates. Alone they increased the common-mass endpoint range from .01762 to .02074/day in joint 12 and from .01011 to .02658/day in joint 32. Both baselines missed the .01/day goal. Across all 48 sparse comparisons, variation inside regions exceeded the mass-only effect. Fixing regional masses still allows variation in the assignments within each region.
3. **P0-N11-3, founder diversity.** The 20% auxiliary path produced similar founder pass fractions to arms without it (517/576 versus 514/576). Its 80% main share conflicts with the .75 population limit. Keeping both checks separate also exposed genuine concentration. One founder's 43 descendants supplied 98.63% of the site 5 lower tail. In the fixed-scale challenges diagnostic search C exceeded the 1% share limit in 128/128 streams and shifted at least one monitored statistic by more than .01 in 31.
4. **P0-N11-4, rare assignments.** All 128 feasible splits met local particle ESS 50 on both sides. Only 70 retained 50 after grouping by founder. In the four C arms all 44 material comparisons with full explicit sampling reached ESS 50. Of 92 previously adequate material comparisons with neither explicit sampling nor targeting, 60 fell below 50. Another 287 of 356 already weak comparisons lost more than 20%. Holding the complement's aggregate precision does not protect each assignment inside it.
5. **P0-N11-5, frozen comparison.** The dense and sparse screens chose different implementations under their prospective rules. All primary arms, the independent AIS comparisons, eight checkpoints, saved-draw reconstruction and the single new reserved run were checked. [Mathematical decision review](../log/N11_20261216/decision.md) · [Independent numerical checks](../log/N11_20261216/num_review.md)

![Joint B1 precision results for all eight arms, showing conditional endpoints, evidence and tail information](REP_OL1d_N11_precision.svg)

**Recommendation.** Retain the corrected ESS helper, local split checks, common protected sets and mass-fixed endpoint diagnostics in development. Do not promote the three interventions. Any subsequent proposal should first demonstrate independent precision for individual assignments inside the complement, and for regional normalizers. The current 80/20 design needs a compatible population allocation while preserving the founder checks. A new stage requires a separate decision.

CPU used was **3.918969 of 20 hours**, including the failed pilot and verification. Production and previous archive hashes matched. No P1, formal comparison or production change was made.
