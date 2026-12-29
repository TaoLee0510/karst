# N8 | Fixed tiny-scale challenges

[Original scale triplets and N7 comparison](REP_OL1d_N7_modes.md) · [Geometry checks](../log/N8_20261216/geometry.py) · [Individual records](../log/N8_20261216/final/fixed.tsv) · [Geometry summary](../log/N8_20261216/final/geometry.tsv) · [Challenges](../log/N8_20261216/final/challenges.tsv)

**All 128 streams at N = 4,096 exceeded the C-only weight limit of .01.** Each location has eight arms with four streams each. All 32 arm-by-location cases failed. This is a test at four fixed scale triplets. It does not integrate over the joint posterior. Do not treat 128 runs on these same four problems as independent datasets or a population failure rate.

## How the challenge works

The sampler uses the A/B bank. The independent R3-D search C supplies additional centers solely for the check. At every arm and location the A/B hashes and union counts matched the earlier N7 records. The depth reconstruction check against the reference had a maximum discrepancy of 1.43 × 10⁻¹⁴ at the tested points. Soft assignment over the union gives each particle a fraction attributed to centers found only by C. The integrated fraction is called C-only. Equal weighting of the centers supplies a second sensitivity test. The intervals below are observed ranges across streams.

| States, location | Log σ₄ | A/B → union | C-only | Equal center | Centers ≥ 1% | Weight and geometric ESS pass |
|---|---|---|---|---|---|---|
| 12, 2 | −9.19616 | 19 → 26 | 12.30–16.08% | 12.50–16.22% | 13–15 | 18/32 |
| 12, 3 | −8.64479 | 32 → 38 | 5.13–13.36% | 5.34–13.63% | 6–13 | 17/32 |
| 32, 2 | −9.20824 | 29 → 43 | 20.33–24.46% | 20.19–24.12% | 19–25 | 0/32 |
| 32, 3 | −9.08963 | 37 → 52 | 18.59–21.97% | 18.37–21.60% | 25–33 | 0/32 |

The final column checks terminal ESS, top weight and material geometric component ESS only. Every run also fails the C-only limit. Equal-center weights give the same 128 failures. C-only depends on the partition and sampled support. It cannot measure exact missing mass or prove that reassigning samples to more centers would resolve the problem.

## Sensitivity of relative fitness

Remove the C-only share from each sampled weight, renormalize and recompute the empirical summaries on those same particles. Each value below is the largest absolute change across streams and three observed states. The final column counts a run once if any of the three quantities exceeded .01. This counterfactual is separate from the conditional CDF estimator used for the primary endpoint comparison.

| States, location | Mean / day | Probability positive | 95% endpoint / day | Any change > .01 |
|---|---|---|---|---|
| 12, 2 | .00318 | .01031 | .01532 | 3/32 |
| 12, 3 | .00924 | .00944 | .01463 | 3/32 |
| 32, 2 | .00539 | .01426 | .04069 | 11/32 |
| 32, 3 | .00284 | .01215 | .01672 | 5/32 |

There were 22 affected runs, including four of the 16 arm 6 runs. No mean changed by more than .01/day. Positive probability exceeded its tolerance six times and at least one endpoint did so 17 times. One run belongs to both groups. The largest change was .04069/day at a lower endpoint in 32-state location 2, arm 4, stream 3. Its C-only share was .24457. The weight and geometric ESS test had already failed there. This sensitivity should not be read as a precisely estimated correction.

## Arm 6 at the four locations

[All methods, costs and doses](../log/N8_20261216/final/sparse.tsv) · [Joint results](REP_OL1d_N8_sparse.md)

| States, location | Total log range | Regional log range | Endpoint range / day | Min component ESS | Min tail ESS |
|---|---|---|---|---|---|
| 12, 2 | .04214 | .29504 | .02347 | 40.16 | 17.65 |
| 12, 3 | .04696 | .18907 | .03161 | 41.10 | 12.46 |
| 32, 2 | .01053 | .07579 | .01580 | 4.92 | 12.22 |
| 32, 3 | .03696 | .15057 | .05001 | 14.33 | 22.59 |

Every arm 6 fixed-scale row would still fail the tail requirement without the C-only veto. Keep R3-D as the stress test while the separate issues of conditional sampling and geometric sensitivity are unresolved.
