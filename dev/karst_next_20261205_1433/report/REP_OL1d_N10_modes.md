# N10 | Tiny-scale search coverage

[Plan](../PLAN_OL1d_N10.md) · [Frozen geometry](../log/N10_20261216/final/geometry.tsv) · [Per-stream diagnostics](../log/N10_20261216/final/fixed.tsv) · [Challenge summary](../log/N10_20261216/final/challenges.tsv)

R3-D continues to use A/B centers for proposals, with C as an independent search. The arm intervention C3 adds local kernels and bank proposals. The search C never supplies a center to those kernels. The N8 bank and union records matched on all four fixed cases. Each row covers eight arms with four streams each at N=4,096. The two earlier doses also have full diagnostics. The analysis checked 384 stream records over all three doses, excluding independent AIS.

| States | Fixed location | log residual scale | Initial to union | C-only share | Equal-center share | Centers at ≥1% | Shift >.01 |
|---|---|---:|---:|---:|---:|---:|---:|
| 12 | 2 | −9.19616 | 19 to 26 | 13.28–15.09% | 13.44–15.28% | 13–14 | 1/32 |
| 12 | 3 | −8.64479 | 32 to 38 | 10.72–14.18% | 10.99–14.44% | 11–14 | 3/32 |
| 32 | 2 | −9.20824 | 29 to 43 | 19.86–23.56% | 19.56–23.17% | 16–25 | 10/32 |
| 32 | 3 | −9.08963 | 37 to 52 | 17.73–21.54% | 17.39–20.99% | 25–34 | 9/32 |

The weight assigned to centers unique to the independent search exceeded .01 on all 128 streams under both assignment conventions. This percentage is a geometric diagnostic conditional on sampled support and the coordinates of the search. It cannot quantify the exact posterior mass of an undiscovered mode. Sensitivity to downweighting these centers exceeded .01 in at least one mean, sign probability or endpoint in 23/128 streams. Endpoint shifts alone exceeded .01/day on 19/128. The largest changes were .00736/day in mean, .01391 in sign probability and .02120/day at an interval endpoint. No stream was discarded.

The maximum checked discrepancy in the restored depth identity at this dose was 8.89e−15 or smaller. The independent check therefore supports the depth implementation while the tiny-scale search coverage remains unresolved. Retain the independent challenge, keep the bank frozen, and withhold P1.
