# O-L1d-N9 | P0 decision and handoff

16 December 2026 EST · [Confirmed plan](../PLAN_OL1d_N9.md) · [Methods](../design/D1d_N9.md) · [Reproducibility guide](../log/N9_20261216/README.md) · [CPU and integrity](REP_OL1d_N9_budget.md) · [Mathematical review](../log/N9_20261216/decision.md)

**Retain L1, R3-D and N8-6. Keep P1 on hold.** N8-6 remains the development reference. It has unresolved errors and does not qualify for P1. No N9 replacement met the joint criteria. The experiments evaluate numerical inference under the frozen prior on synthetic data. They cannot select a biological prior or assess prediction performance against alfak.

| Test family | Passing all criteria at 4,096 | Key evidence |
|---|---:|---|
| [Known targets, development](../log/N9_20261216/denseMain1/results.tsv) | 0/32 | All 32 pooled fitness endpoints met tolerance. Eight met the material regional log evidence truth tolerance. |
| [Known targets, one reserved run](../log/N9_20261216/denseHeld1/results.tsv) | 0/32 | All 32 met the endpoint truth tolerance, four met the regional and one the assignment log evidence truth tolerance. |
| [Joint 12/32-state B1](REP_OL1d_N9_sparse.md) | 0/16 | No row reached 50 for minimum component or tail ESS. |
| [Fixed tiny-scale locations](REP_OL1d_N9_modes.md) | 0/32 | All 128 arm–stream records crossed the 1% C-only threshold. |

Each denominator counts method by fixture, with four outer streams. Several interventions share states or regional estimates by design. These counts do not represent independent datasets. The full gate requires stability at two successive refinements. All configurations failed a necessary condition at 4,096. No 16,384 run was released. Independent temperature sampling is indexed C in N9. The C-only geometric diagnostic concerns the separate R3-D search.

## Five completed steps

1. **References and decomposition.** The T31–T34 regression reproduced all 10,176 non-clock fields across 192 result rows. The earlier particle 929 and fine-grid checks matched. Independent high-precision calculations reproduced the 204 T35–T38 development reference records, with absolute errors below 1.21 × 10⁻¹³ in log evidence and 2.36 × 10⁻¹² in fitness summaries. T37 illustrates why the probability of a specific assignment matters. One label pattern with only 3.23% posterior mass supplied 98.92% of an upper tail. [Independent arithmetic review](../log/N9_20261216/num_review.md)
2. **Independent populations.** The adaptive policy modestly raised the 12-state minimum component and tail ESS to 48.83 and 48.73. For 32 states its worst endpoint spread was .16906 per day. In one stream a single founder supplied 99.42% of the site 5 lower tail through 19 descendants. Varying the within-parent distributions alone produced a .14071 range, while varying parent mass alone produced .02534. Composition changes inside unsplit parents are included in the first quantity. [Tail ancestry](../log/N9_20261216/trace9/trace.tsv) · [Factor substitutions](../log/N9_20261216/final/attribution.tsv)
3. **Individual assignments.** The 32-state assignment with only site 5 broad improved from minimum ESS 17.79 on N8-6 to 51.70 with B and 88.09 with A+B. The assignment with only site 27 broad fell from 35.44 to 7.37 with A+B. Targeting can help selected assignments while the lowest ESS moves to a different assignment. All other allowed codes retain support through the disjoint remainder. [Per-code results](../log/N9_20261216/final/codes.tsv)
4. **Independent normalizers.** All 576 sparse parent estimates were arithmetically valid, but none passed the mixing screen at every temperature. In 32 states replacing only the parent masses on N8-6 reduced the endpoint spread from .01117 to .00949 per day. The regional log Z range still reached .28753, compared with .01 required. In 12 states the same replacement on A+B moved a pooled lower endpoint by .01621. [Temperature analysis](REP_OL1d_N9_evidence.md) · [Paired comparisons](../log/N9_20261216/final/replacement.tsv)
5. **Frozen evaluation and review.** All 150 compatibility records matched. In the known-target experiments the maximum pooled endpoint errors were .00258 in development and .00153 in validation. Even the smallest regional log Z ranges across streams were .01631 and .03042 respectively. Removing the supplemental assignment gate would leave every row blocked. The sparse evaluation has no exact truth. Of 128 fixed-scale evaluations, removing the C-only share changed at least one empirical fitness summary beyond tolerance in 26. [Dense comparisons](REP_OL1d_N9_dense.md) · [Final audit](../log/N9_20261216/check.log)

## Decision for further work

The evidence supports keeping the verified reference computations, paired mass substitutions, independent population diagnostics, conditional integration and founder tracing. There is no basis for making a new A/B/C combination the default. The target remains unchanged. Two practical questions precede any larger study.

- Can a tail-driven allocation preserve several independent founder contributions for each important tail while protecting unsplit low-mass groups? The 32-state site 5 example supplies a concrete regression target.
- Can an independent region estimator reproduce the material log masses of known targets across streams before substitution into a sparse posterior? The current temperature chains have inadequate mixing. Grid refinement by itself leaves evidence disagreement.

These questions are recommendations for a subsequent decision. No further work has been released.

**Budget and isolation.** Measured CPU was 2.910053 of 20 hours, including failed attempts and numerical audits. All 5,873 existing integrity checks matched before and after the run. The development directory contains the new code and records. Production KARST, P1, 72/325, Package E and formal comparisons were untouched.
