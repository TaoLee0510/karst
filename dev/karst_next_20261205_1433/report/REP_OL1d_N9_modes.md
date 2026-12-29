# N9 | Fixed-scale challenges and coverage

[Decision](REP_OL1d_N9.md) · [Original scale triplets](REP_OL1d_N7_modes.md) · [Soft assignments](../log/N9_20261216/final/fixed.tsv) · [Geometry audit](../log/N9_20261216/final/geometry.tsv) · [Sensitivity](../log/N9_20261216/final/challenges.tsv)

**All 32 arm–location combinations failed.** At the 4,096 dose the weight assigned to centers exclusive to the R3-D challenger exceeded .01 in all 128 arm–stream evaluations. This includes four locations, eight arms per location, and four streams per arm. Three method pairs share the conditional states and vary the weights. These 128 evaluations cover 80 base particle sets on four fixtures. They cannot estimate the prevalence of problems in empirical data.

## What the check measures

The proposal bank retains searches A and B. Independent R3-D search C adds candidate centers only during diagnosis. Soft assignment of sampled states over the union gives an estimated share assigned to centers exclusive to C. This quantity depends on the parameterization and the sampled support. It does not identify the exact posterior mass missing from a sampler. The term C-only below refers to the R3-D search. The N9 C intervention, which changes regional weights, has a separate meaning.

The frozen A/B hashes and union records matched N8. The maximum discrepancy in checked depth reconstruction at 4,096 was below 5.4 × 10⁻¹⁵. The equal-center sensitivity gave 128 of 128 evaluations over .01 as well. The final column tests the weight and geometric ESS requirements before applying the C-only bound or any other criteria.

| States, location | log σ₄ | A/B to union | C-only range | Equal-center range | Centers at ≥1% | Weight and geometric ESS pass |
|---|---:|---:|---:|---:|---:|---:|
| 12, 2 | −9.19616 | 19 to 26 | 12.91–28.81% | 13.06–28.89% | 13–16 | 22/32 |
| 12, 3 | −8.64479 | 32 to 38 | 9.87–12.82% | 10.18–13.09% | 11–13 | 16/32 |
| 32, 2 | −9.20824 | 29 to 43 | 20.08–23.07% | 19.75–22.53% | 18–26 | 0/32 |
| 32, 3 | −9.08963 | 37 to 52 | 18.75–22.05% | 18.37–21.76% | 25–33 | 0/32 |

## Consequence for relative fitness

Remove the C-only fraction of each sampled weight and renormalize on the same states. Compare empirical relative fitness means, probability of a positive value, and endpoints at the three observed sites. Each value below takes the maximum absolute change over all 32 evaluations at a location. The final column counts a row once if any listed quantity exceeds .01.

| States, location | Mean per day | Sign probability | Endpoint per day | Affected |
|---|---:|---:|---:|---:|
| 12, 2 | .05122 | .05268 | .01532 | 6/32 |
| 12, 3 | .00327 | .00826 | .00876 | 0/32 |
| 32, 2 | .00205 | .01440 | .01330 | 11/32 |
| 32, 3 | .00340 | .00846 | .02274 | 9/32 |

Overall 26 of 128 evaluations crossed at least one output tolerance. Location 3 for 12 states shows why geometric coverage and output sensitivity must be reported separately. Its C-only fractions all exceeded .01 while none of these empirical summaries moved by over .01. This fixed-scale diagnostic does not integrate over the joint scale posterior and does not supply bias estimates for the main conditional CDF analysis.

[Implementation](../R/kn_n8_measure.R) · [Independent audit](../log/N9_20261216/geometry.py) · [Joint results](REP_OL1d_N9_sparse.md)
