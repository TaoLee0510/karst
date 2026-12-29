# N8 | Regression and the displaced-peak control

[Development plan](../PLAN_OL1d_N8.md) · [Prior investigation](../log/N7_20261216/anomaly.md) · [Comparison filter](../log/N8_20261216/regression.py) · [Replay counts](../log/N8_20261216/final/regression.tsv)

The selected 12,622 archived records matched their N7 replays line for line after stripping execution-cost fields. These include 112 dense reference records, 7,169 development records, 139 ancestry records, 4,097 historical validation records and 1,105 from the fine 929 replay. The old N7 validation cases are now regression fixtures. No N8 validation information enters the development calculations.

## A zero-weight exterior with difficult local shape

[Regenerated exterior](../log/N8_20261216/reg7anomaly12Fine/run.log) · [Automatic center search](../R/kn_n8_relocate.R) · [First results](../log/N8_20261216/recenter929/run.log) · [Wider panels](../R/kn_n8_widen.R) · [Ridge check](../log/N8_20261216/ridge929/run.log)

The exact first two sites of 12-state N7-5, dose 1,024, stream 2, particle 929 were reconstructed, including founder 900 and normalized double-precision weight zero. The archived scalar path and weighted event estimates remain unchanged. In the pair diagnostic the exterior is fixed and the physical level is combined with two prior-standardized Gaussian variables and one joint label factor. The computation tries several centers, then integrates the union of disjoint panels. The original safety veto and the interval integrator are separate operations.

| Pair | New log mass including prior labels | Last absolute order change |
|---|---:|---:|
| 00 | −664.342666125954 | 4.14 × 10⁻¹⁰ |
| 10 | −396.513758819059 | 5.68 × 10⁻¹⁴ |
| 01 | −254.905459203096 | below printed resolution |
| 11, first panel design | −48.071015001725 | 3.43 × 10⁻⁵ |
| 11, expanded panels | −48.071013508639 | 8.06 × 10⁻⁹ |

The initial broad–broad integration still failed the absolute refinement check. The best local center was near (2.703, 2.737) in prior standard deviations. The two conditional curvature widths were only .021 and .021. A separate refinement widened the fine panels around this best center using marginal Hessian widths and a minimum span. The last two orders 16 and 22 differed by 8.06 × 10⁻⁹. The final value differs from the independent N7 order-36 value by 7.00 × 10⁻⁸. Both are below 10⁻⁷. The other fitted centers kept their original local windows. Agreement of integrals does not imply all peaks have been found. The optimized 00 point and the earlier direct grid peak differ.

The broad-pair conditional probability saturates near one on this one exterior. Its stored-weight contribution is zero irrespective of the branch approximation. A stored zero does not prove that the corresponding target region has no mass. The original N7 1,024 diagnostic remains quarantined. The supplementary calculation qualifies only this one numerical test, with no substitution into any primary result.
