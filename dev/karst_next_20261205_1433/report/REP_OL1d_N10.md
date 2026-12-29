# O-L1d-N10 | Decision after P0

16 December 2026 EST · [Approved plan](../PLAN_OL1d_N10.md) · [Evidence index](../log/N10_20261216/README.md) · [Mathematical review](../log/N10_20261216/decision.md)

**Keep L1, R3-D and N8-6 as the development reference. Keep P1 on hold.** None of the eight designs qualified on any of the four analytical challenges in development or on their single new reserved validation. All six sparse settings also failed for every arm. The failures concern posterior computation on synthetic problems. They cannot establish which prior performs best on real data.

## Five completed stages

| Stage | Finding | Consequence |
|---|---|---|
| P0-N10-1 | All 150 compatibility checks, 192 historical dense rows, 1,105 fine-grid records, the particle 929 controls and 18 N8-6 anchors reproduced. Independent 160-bit calculations checked 228 development reference rows. | Preserve the established numerical work. |
| P0-N10-2 | A3 alone increased full-stream ancestry passes from 16/24 to 19/24 at 4,096. Joint endpoint ranges increased from .01823 to .03432/day in 12 states and .01117 to .02787 in 32 states. | Keep founder tracking. Additional ancestry checks did not guarantee precise endpoints. |
| P0-N10-3 | Across four arms with B4, all 72 previously adequate unsplit material comparisons stayed adequate. Of 307 weaker unsplit comparisons, 56 declined by more than 20%. Of 48 previously adequate comparisons split in at least one region, 40 fell below ESS 50. | A floor protects part of the remainder while leaving some explicitly sampled assignments with inadequate precision. |
| P0-N10-4 | Refined exchange reduced the largest forward–bridge disagreement on joint problems to .12289 and .10106 log units. The limit was .01. No material region–method–stream record passed the tilt mixing checks at the largest dose (0/455). | Keep the independent normalizers diagnostic. Primary inference retains its own regional weights. |
| P0-N10-5 | Development 0/32, new reserved validation 0/32, sparse joint 0/16, fixed scales 0/32. | Stop at 4,096. No 16,384 run, P1, production change or formal comparison. |

## What changed in relative fitness

In the new reserve, pooled interval endpoints met the truth tolerance in 30/32 case–arm comparisons. Only 13/32 met the independent-stream endpoint spread limit. All 128 streams passed the ancestry checks, while 64/128 passed the combined sampling checks. Every comparison failed the material regional evidence criterion even against known truth. The results make a distinction between accurate pooled estimates on a small model and reliable independent repetitions.

On the six sparse problems, the smallest maximum endpoint range among 48 comparisons was .01117/day against .01/day. The smallest total log evidence range was .00847 against .005. Both failures persist independently of the new ancestry rules. In the 12-state joint A+B+C run, one founder supplied 83.58% of site 5's lower tail. In matched substitutions, changing the regional normalizers shifted endpoints by at most .00896/day at the largest dose. The within-child conditional distributions remain a substantial source of variation. The independent search also found material additional centers at every fixed location. No exact sparse posterior is assumed.

![Sparse precision and ancestry at equal N](REP_OL1d_N10_precision.svg)

## Implications for further work

Retain conditional CDFs, exact assignment accounting, original founder identities, the reciprocal guard, the independent search and the numerical tests. Keep A3, B4 and C3 experimental. N8-6 itself also fails the full accuracy requirements. If further P0 work is authorized, prioritize precision inside a region or child first. Check a proposed split against the sample requirements of both the selected code and its remainder, then test whether independent paths reach the same tail. Additional production comparisons should await a separate decision.

## Supporting material

- [Analytical cases and single reserved validation](REP_OL1d_N10_dense.md) and [independent numerical checks](../log/N10_20261216/num_review.md)
- [Sparse comparisons and assignment losses](REP_OL1d_N10_sparse.md), [thermal mixing](REP_OL1d_N10_evidence.md) and [tiny-scale geometry](REP_OL1d_N10_modes.md)
- [Methods](../design/D1d_N10.md), [dense fixtures](../design/D1d_N10_dense.md) and [sparse scoring protocol](../log/N10_20261216/protocol.md)
- [Budget, failed checks, protocol details and integrity](REP_OL1d_N10_budget.md). Total recorded cost was **3.996541 CPU hours of 20**. Three audit attempts were corrected and repeated without changing scored draws. The adaptive B4 rule used a maximum in the small analytical fixtures and a weighted average in sparse settings. No cross-family effect was pooled.
