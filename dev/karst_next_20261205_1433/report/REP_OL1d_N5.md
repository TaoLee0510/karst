# O-L1d-N5 | Decision after P0-N5-1 through P0-N5-5

16 December 2026 EST · Local synthetic study · [Approved plan](../PLAN_OL1d_N5.md) · [Evidence index](../log/N5_20261216/README.md) · [Decision review](../log/N5_20261216/decision.md)

**Keep L1 and R3-D. Hold P1 and the formal comparison.** Conditional integration improves some fitness quantiles. B1 moves now cross physical residual patterns, especially at the last temperature. Joint estimates still fail on evidence, component coverage and reproducibility. These tests do not choose a winning prior.

| Stage | Result | Evidence |
|---|---|---|
| P0-N5-1 | Reproduced 9,507 earlier records after excluding timing fields and selecting the specified numerical records. The 16 new development references agreed with independent computations to 3.79 × 10⁻¹² or better on the scaled metric. | [Regression](../log/N5_20261216/final/regression.tsv) · [Verification](../log/N5_20261216/num_review.md) |
| P0-N5-2 | All 21 conditional refinement comparisons passed. Direct and split branch integration agree on the tested cases. The local Gaussian missed a broad tail. The best aggregate sparse endpoint SD reduction was 28.5%. | [Conditional results](REP_OL1d_N5_sampling.md) |
| P0-N5-3 | At four fixed B1 scale triplets 21,120 residual-pattern changes occurred, only 51 before the last weight. All 32 runs exceeded the 1% independent challenge limit. | [B1 transitions](REP_OL1d_N5_modes.md) |
| P0-N5-4 | 12/96 dense development and 6/24 single-use validation comparisons qualified at 16,384. All successes were T20. Sparse qualification was 0/42. | [Dense comparison](REP_OL1d_N5_dense.md) · [Sparse comparison](../log/N5_20261216/final/sparse.tsv) |
| P0-N5-5 | Passed arithmetic and reporting checks in the stated domains. Joint qualification failed. Measured use was 0.740916 of 20 CPU-hours, including stopped attempts. | [Audit](../log/N5_20261216/check.log) · [Cost and roles](REP_OL1d_N5_budget.md) |

## What changed relative to N4

The [N4 decision](REP_OL1d_N4.md) identified two problems. We separated them by scoring conditional and empirical estimates on exactly the same draws and testing B1 moves at fixed temperatures independent of resampling. All arms kept the original physical target. The [new mathematical design](../design/D1d_N5.md) keeps major centering, B7b, exact depth treatment, the original σ₄ box [.0001,.5], .95/.05 B1 probabilities and .35 broad scale. The existing R3-D search and separate bank C remain useful for finding missed support.

**High-dimensional endpoints.** In held T19 with 24 coordinates the full SMC method had maximum absolute pooled endpoint error .00404, but the across-stream endpoint range reached .02053 against .01. All four streams met the weight checks. In held T21 with ten B1 residuals, the paired single-site comparison (2 → 3) reduced endpoint RMSE by 67.94%, with 17/20 endpoints reaching at least 70%. Yet no stream qualified on weights and components across the six arms. Full SMC log evidence error was .521 and maximum probability error .179. Conditional integration reduces part of the error while leaving incorrect outer weights intact.

**Weak components.** The 16-residual development example has 65,536 possible B1 allocations. The largest exact probability is .00554822. Every allocation is below 1%, so tracking only individually large modes would omit all mass. Monitor grouped mass and marginal probabilities as well. At four selected sparse scale triplets, estimated mass assigned to extra centers from challenge C rose from .0131%–.1895% in N4 to 3.38%–6.16% in N5. Only 1/32 passed the terminal weight and component tests. Removing the extra responsibility shifted observed-state endpoints by at most .00948/day on those samples. No bound on missing mass in the continuous joint distribution follows.

**Scope of the passes.** All six arms passed on two development cases and one held case with two Gaussian growth coordinates and major centering. Equivalent methods reuse draws, so the six passes on a case are dependent. No T19, T21 or T22 combination qualified. The [development seal](../log/N5_20261216/holdout.sha256) was checked [before opening](../log/N5_20261216/reserved_seal.log) the four validation settings. Each of the 18 other held comparisons failed its own checks at 4,096. They remain unrun at 16,384. Future use of these four settings is regression only.

**Sparse transfer.** All 42 combinations of seven cases and six arms failed both log evidence and interval endpoint spread at 4,096. The smallest ranges were .03465 and .01516/day, above .005 and .01/day. The protocol requires two successive acceptable refinements. None could qualify by 16,384, so those higher doses and the 72/325 expansion were withheld. The failure concerns the current numerical method on artificial tests. It does not establish a difference in prediction quality between priors or software packages.

**D2 caveat.** For the artificial 12-state D2 target, the posterior exists while centered fitness has infinite absolute first and second moments. See [proof and assumptions](../log/N5_20261216/d2_review.md). This invalidates finite mean, SD and mean-rank interpretations for this design, including earlier finite-sample summaries. Sign and quantile estimates are meaningful but fail precision. No other family is redefined.

## Disposition

Preserve split conditional integration for low-dimensional references, verified numerical safeguards, R3-D and the independent challenge. Keep all failed attempts and existing L1 definitions. The [arithmetic review](../log/N5_20261216/numerical_review.md) documents the extreme-count cancellation and the symmetric bank veto. No lower-bound adjustment, post hoc threshold change or alteration to the formal package was made.

If a later study is authorized, prioritize getting probability into the broad and narrow regions **before** the final weight, using the known T21 allocation masses and T22 rare-region probabilities to test the intermediate distributions. Require stable evidence and adequate component ESS before paying for full conditional endpoints. Decide separately how to handle D2 estimands. No new study, P1, site job, empirical analysis, Package E change or formal comparison has been started.
