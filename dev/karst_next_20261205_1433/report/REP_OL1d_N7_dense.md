# N7 dense artificial tests

Implementation by gpt-6.3-astra high. See the [approved plan](../PLAN_OL1d_N7.md), [joint mathematics](../design/D1d_N7.md) and [prospective dense protocol](../design/D1d_N7_dense.md). The protocol SHA-256 before computation was `4769ed09c5d92eedb88d6343aea4f8ad915720dead09902fd0154c6ec8015a5f`. Four separate artificial settings were kept closed during development. These tests concern numerical integration, ancestry and sampling. No empirical interpretation follows.

## Exact references and late concentration

The [reference implementation](../R/kn_n7_dense_model.R) applies the N6 normalized two-coordinate Gaussian integral to every adjacent pair at each power. T27 has strong residual correlations. T28 adds an artificial likelihood factor exp(19) for the complete all-broad assignment only. T29 covers 4, 8, 12 and 16 coordinates. T30 integrates log scale in four intervals over the original box. The [denseTruth1 log](../log/N7_20261216/denseTruth1/run.log) records the seven settings and eight checkpoints each. Label bits vary fastest in the first coordinate. Fitness in fixture units is exp(e)−1.

For T28 let b be the ordinary all-broad probability conditional on whatever is held fixed. The normalization multiplier is 1+b(exp(19t)−1). It applies to evidence and conditional distributions. When a pair is integrated within a count cell, the tilt applies only if every external label is broad and both new labels are broad. The complete-reference all-broad mass evolves as follows.

| Power | .10 | .25 | .50 | .75 | .90 | .95 | .99 | 1 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Probability | .00000163 | .00000803 | .000443 | .039011 | .404992 | .638055 | .791132 | .821042 |

The largest terminal assignment probability on T29 fell from .08484 to .007198, .000611 and .00005181. At the last three sizes the combined probability below .01 is exactly one. Agreement on that aggregate provides no information about its internal distribution.

## Population and ancestry checks

[The moves](../R/kn_n7_dense_moves.R) implement independent island schedules. Adaptive increments use the most restrictive count cell within each island and split at the eight checkpoints. Incremental evidence is recorded before resampling. The exact rotating move integrates a pair at both temperatures, retains the powered likelihood of the unchanged exterior and restores the new conditional before selection. No extra ordinary increment is applied. Restricted reference proposals permit reallocations across pairs. Single-site proposals leaving a count cell are rejected. The all-broad tilt enters the reference acceptance test, single-site correction, pair draws and rotating ratios. It cancels from a bank move that leaves labels unchanged. Joint scale changes hold standardized residuals fixed. These dense fixtures have no other shared coordinates.

Arm 0 uses unstratified N6-2 updates. Arm 1 stratifies by K=0,1,2,≥3 as in N6-3. Both now use an adaptive .8 CESS threshold in place of the fixed N6 dense steps. Arm 2 raises that threshold to .95 at .25 and .98 at .75 and applies three sweeps from .25. Arm 3 splits the total into four independent islands with residual-stratified resampling below half the local count. Arm 4 uses the exact arm 3 draws. Arm 5 has separate paths with rotating pair transport. Arm 6 retains the unstratified N6-5 fixed steps. Arm 7 is independent fixed AIS with midpoints and no resets. For globally pooled expectations, an island contributes in proportion to its estimated evidence. The common normalizer is the arithmetic mean on the linear scale. Founder identifiers are disjoint across islands.

The [denseAB1 screen](../log/N7_20261216/denseAB1/run.log) varied threshold, sweep count, resampling scheme, trigger and number of populations one at a time around arm 2 at 256 particles. The four T27 streams at .8 throughout had founder ESS 4.77–12.72. Under .8/.95/.98 this range was 12.75–18.80 with one island, 7.87–11.44 with four and 6.54–15.33 with sixteen. In the last configuration one island reached .3584 of pooled evidence despite an initial budget fraction .0625. These short independent screens establish no consistent benefit from further splitting. A population with no represented members of a group records zero count, weight and placeholder diagnostics for that group. Its conditional ESS is undefined.

The logs use RESET for pre- and post-selection founder summaries, LOCALPRE and LOCALPOST for lineages starting immediately before the .25/.50/.75 resets, and LINEAGE at the eight reporting points. Each group gives founder ESS, largest share, surviving count and mass, first overall, then K groups and T30 bands. RAW records the selected T27 and T28 screen's first-stream pre-reset weights and selection indices. Other paths retain summary diagnostics and hashes of the resampling trace. PATH carries temperature, cumulative log evidence, minimum relative CESS, minimum within-cell ESS, maximum local weight, number of resets, pre/post founder triples, net label changes and acceptance counts. Large founder shares and low effective counts are warnings. They cannot bound unseen continuous mass.

## Conditional probabilities and restricted transport

The [independent numerical review](../log/N7_20261216/num_review.md) checked 56 reference rows and all 561,440 allocation probabilities at 160-bit precision. Maximum discrepancies were 1.78 × 10⁻¹⁴ in log evidence, 6.63 × 10⁻¹³ for reported probabilities, 2.61 × 10⁻¹⁴ relative across individual assignments and 2.01 × 10⁻¹² for transformed fitness summaries. These checks establish the reference values.

[Conditional estimation](../R/kn_n7_dense_cond.R) starts with the physical residuals and globally pooled weights after all restricted cells are recombined. For each particle, the first pair supplies its joint probabilities for 00, 10, 01 and 11. C keeps the coordinates fixed and uses branch responsibilities. D1 integrates coordinate 1 given its mate and D2 integrates the correlated pair jointly. The remaining sites contribute a product of linear count polynomials. The recursion gives every count from zero through d. A separate calculation expands two halves of the binary assignment matrix, keeping the first pair intact, and takes weighted cross-products in batches of at most 1,024 particles. T28 adds the all-broad excess and renormalizes within each particle before averaging. Cumulative weak mass, individual allocations and the count law are therefore distinct checks.

The [denseCD1 screen](../log/N7_20261216/denseCD1/run.log) used 256 particles per stream, four independent streams and four islands on all seven fixtures. Direct indicators, C, D1 and D2 shared draws. D3 had independent paths. Summing all expanded labels by K agreed with the recursion to 1.38 × 10⁻¹⁴. A second computation using a Gaussian convolution on the restricted T28 and T30 pair confirmed the marginal increments, including equal-temperature ratios, to 5.33 × 10⁻¹⁵.

Conditional integration did not uniformly improve accuracy. In T28 screen stream 1, the all-broad estimates from direct labels, C, D1 and D2 were .81525, .79407, .76302 and .80085 against .82104. In the first T29 d=16 stream, the unsampled assignments carried .99828 of known terminal probability. The maximum absolute probability errors were .13642 for direct labels and .14512 for C. Many assignments can be included analytically without establishing continuous support. Fixed dimension 32 is outside this dense panel.

The separate [denseEstimator1 smoke test](../log/N7_20261216/denseEstimator1/run.log) exercised the [scorer](../R/kn_n7_dense_score.R) for direct labels, C and D2 on matched T28, T29 d=16 and T30 populations. Its D2 estimates reuse the same paths strictly for testing the projection. The independent D3 transport is assessed separately. The four development reference and screen invocations all exited zero. [The ledger](../log/N7_20261216/cpu.tsv) records their guard and numerical charges.

## Development comparison

The [primary seal](../log/N7_20261216/primary.sha256) was checked before [denseMain1](../log/N7_20261216/denseMain1/invocation.txt). The [raw log](../log/N7_20261216/denseMain1/run.log) and [executed hashes](../log/N7_20261216/denseMain1/code.sha256) preserve the frozen settings. The standalone comparison reran four independent streams at each dose and charged both arms 3 and 4 the full sampling price for their common paths.

**T27 illustrates loss of effective founders.** At 4,096, arm 6 stream 1 had 2,876.24 effective founders at .10, 104.08 at .25, 78.84 at .50, 76.71 at .75 and 78.22 at the endpoint. Ordinary terminal ESS was 2,398.51. There were 398 surviving original identifiers and the minimum relevant component ESS was 37.46. Reweighting can increase effective counts without creating new founders. In the same fixture's first stream, count-stratified arm 1 finished with 129.43 effective founders. The denser schedule in arm 2 finished with 175.12. Both fell below the supplementary 204.8 founder threshold, and component ESS was 7.28 and 11.93 respectively. The paired arms 3 and 4 had identical ancestry, with 177.90 effective founders, and minimum component ESS of 5.37 and 7.09 respectively.

**T28 separates late allocation recovery from evidence precision.** At 4,096 the four arm 0 streams met the terminal eligibility checks, yet the pooled all-broad probability reached only .04935 against .82104. Count stratification recovered much of this probability. Even the close terminal estimate from arm 5 had log error exceeding .005.

| T28 arm | All-broad estimate | Absolute terminal log evidence error |
|---|---:|---:|
| 0 | .049348 | 1.67480 |
| 1 | .814848 | .03645 |
| 3 | .823125 | .01213 |
| 4 | .823016 | .01213 |
| 5 | .821352 | .02490 |
| 7 | .620891 | .73213 |

The four K=3 assignments had no terminal samples on the paired paths. Together they carried 1.44345 × 10⁻⁶ of true probability. Arm 4 included them conditionally with estimated probability 1.43593 × 10⁻⁶. This numerical recovery leaves the evidence on the shared paths unchanged.

### Decisions and coverage at 4,096

**None of 56 comparisons qualified.** All 56 failed their own 4,096 gate. Zero additional cells were blocked solely by the counterpart. All 56 unchanged 16,384 doses remain unrun. All 56 exceeded both spread thresholds for log evidence and probabilities, even without the supplementary founder requirement or the rank check. The maxima span the eight required checkpoints. Fitness columns use the terminal distribution. Counts overlap within and across rows.

| Source of failure | Any | Log evidence | Probability | Mean | Positive sign | 95% endpoints | Reversal | Rank |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Change from 1,024 | 55 | 55 | 54 | 5 | 20 | 3 | 0 | 34 |
| Pairwise stream spread | 56 | 56 | 56 | 17 | 37 | 8 | 0 | 40 |
| Independent comparator | 56 | 55 | 56 | 24 | 32 | 9 | 0 | 39 |
| Pooled versus truth | 55 | 54 | 48 | 4 | 6 | 2 | 0 | 40 |

Only T30 arm 7 satisfied every pooled truth check. Its log evidence and probability spreads were .06028 and .03716 against .005 and .01. Repeated means can penalize rank in T27 and T29. Independently seeded AIS acts as comparator for arms 0–6 and arm 6 serves as comparator for AIS. A cross-method discrepancy alone cannot identify which method is closer to truth.

Thirty-eight comparisons had fewer than four eligible streams. Of 224 arm-stream records, 135 failed at least one terminal eligibility requirement. Component ESS below 50 affected 127, ordinary ESS below 204.8 affected 15, a top weight above .01 affected 33 and founder ESS below 204.8 affected 61. Four records also crossed the severe ancestry warning boundary of ESS below 10 or share above .25. These are arm-stream records with paired reuse for arms 3 and 4. One comparison flagged absence of a known allocation of mass at least .01. T28 arm 6 stream 2 at .75 missed the all-broad event of probability .039011 despite founder ESS 3,895.5.

**T29 tests individual coverage.** The paired arms 3 and 4 had identical evidence. Conditional averaging reduced the maximum checkpoint probability error in four of seven cases, increased it in two and left it unchanged in one. On T29 d=16 the maximum changed from .02679 to .02737. At the terminal temperature, the pooled direct sample contained 4,055 of 65,536 assignments, omitting .90142 true probability. Across individual streams omitted mass ranged from .97388 to .97469. The conditional calculation gave positive mass to all remaining 61,481 assignments, yet its worst individual relative error reached 313.34 times the true mass. Neither complete arithmetic enumeration nor a normalized weak group of mass one certifies the outer weights.

**T30 tests two scale modes.** All four arm 5 streams met terminal eligibility. The maximum log discrepancy was .00402 and the terminal endpoint error was .000315. However, the final upper scale band had estimated probability .68964 versus .67759, a .01205 discrepancy. Conditional labels cannot independently correct scale weights.

### Cost and reproducibility

| Arm | Eligible streams out of 28 | Standalone cumulative CPU seconds |
|---|---:|---:|
| 0 | 14 | 8.750 |
| 1 | 13 | 10.796 |
| 2 | 11 | 33.379 |
| 3 | 13 | 50.319 |
| 4 | 12 | 63.699 |
| 5 | 16 | 68.023 |
| 6 | 10 | 7.603 |
| 7 | 0 | 9.185 |

These sums cover all seven cases through 4,096, including setup and the selected scoring method. The arm 4 CPU ceilings in protocol order were 8.462, 4.132, 3.535, 6.642, 10.799, 25.613 and 4.516 seconds. Arm 5 reached 1,024 within each ceiling except T30, where it reached 4,096. All other arms reached 4,096 within each ceiling. For T29 d=16 at 4,096, arms 3 and 4 shared 8.000 sampling seconds. Scoring used .137 seconds for direct labels and 8.965 seconds for conditional enumeration. The [ledger](../log/N7_20261216/cpu.tsv) charges the actual shared work once. The denseMain1 static and split scans took 5.377832 and .311143 CPU seconds. R used 196.877676 CPU seconds, 197.389 elapsed seconds and 1,174,159,360 bytes peak RSS. All three exited zero. These figures do not predict the cost of qualified inference.

The following read-only filters select the raw records in the study directory. In each GATE record, the seven values following change, spread, cross and truth are the discrepancies in the table's column order after Any. Log and probability thresholds are .005 and .01. The following three thresholds are .01 and the last two flags must be zero. STREAM reports eligibility, ordinary ESS, top weight, minimum component ESS, founder ESS, largest founder share and surviving founders. MATCH reports the common CPU ceiling and largest affordable measured dose. The complete tab-separated table follows the last MATCH.

```sh
log=log/N7_20261216/denseMain1/run.log
rg '^GATE [^ ]+ [0-7] 4096 ' "$log"
rg '^STREAM [^ ]+ [0-7] 4096 ' "$log" | cut -d' ' -f1-12
rg '^LEVEL T28_1 6 4096 2 0[.]75 |^POOL T29_4 [34] 4096 1 ' "$log"
rg '^MATCH |^AGGREGATE |^COMPLETE ' "$log"
```

## One-time reserved validation, 16 December 2026

**Zero of 32 comparisons qualified.** All 32 failed their own 4,096 gate. None stopped solely because its comparator was unavailable. All 32 unchanged cap doses remain unrun. Every comparison exceeded both the .005 between-stream log evidence tolerance and the .01 probability tolerance. All 32 also exceeded .005 for the maximum pooled log discrepancy across checkpoints. The smallest such discrepancy was .005061 on T28 arm 1. Only T28 arms 1 through 5 had four eligible streams. The [single opening](../log/N7_20261216/denseHeld1/invocation.txt) followed the [sealed decision](../log/N7_20261216/holdout.md). The verified [manifest](../log/N7_20261216/holdout.sha256) had SHA-256 `e09eccc418989b27bdd6c550b425d4e96fd031c35eabc3b6f26acc328d747311`. The [run log](../log/N7_20261216/denseHeld1/run.log) and [source hashes](../log/N7_20261216/denseHeld1/code.sha256) record the result.

* **T27.** No stream met all eligibility checks. At 4,096 the minimum relevant component ESS across streams was 4.38 for arm 4 and 14.16 for arm 5, both below 50.
* **T28.** The all-broad assignment had terminal probability .852370. Arm 0 estimated .034495 and missed this event in stream 3 at .75. Arms 4 and 5 estimated .851988 and .853943. Their terminal log evidence errors were .005411 and .005229, with between-stream log spreads .06920 and .06333.
* **T29.** All 16,384 allocations individually carried less than .01 probability. The shared arm 3 and 4 draws represented 3,545 terminal allocations and omitted .70743 of true mass. Arm 4 included the remaining 12,839 analytically. The maximum terminal probability error decreased from .02043 to .01800 and remained above .01.
* **T30.** Arm 5 estimated terminal endpoints within .000118, but its terminal log error was .01488 and the maximum probability discrepancy across checkpoints reached .01077. Only two streams were eligible.

Eligible streams out of 16 for arms 0–7 were 6, 7, 6, 5, 5, 8, 3 and 0. The corresponding standalone cumulative CPU seconds through 4,096 were 4.794, 5.899, 16.410, 25.617, 29.333, 31.761, 4.484 and 5.183. At the four arm 4 cost ceilings of 5.657, 4.073, 14.979 and 4.624 seconds, arm 5 reached 1,024 in every case. All other arms reached 4,096. Standalone comparisons recharge shared paths.

The [launcher ledger](../log/N7_20261216/cpu.tsv) recorded 5.290244 and .318586 CPU seconds for the two scans and 94.576486 CPU seconds for R. R took 95.990 elapsed seconds with peak RSS 863,207,424 bytes. All processes exited zero. No retry or retuning followed. These four settings now serve only as regression cases. The results leave continuous support unresolved and do not justify larger runs or P1.
