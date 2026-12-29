# O-L1c and the most-counted karyotype

14 December 2026 · Third exploratory L1 oracle test · Isolated karyotypes only

**Decision — FAIL under D1c, reading B.** Keeping the ordinary prior on the most-counted karyotype brought the median error ratio at observed states back to **1.000**. It also removed most of O-L1b’s gain in recovering large fitness differences. The gain was **0.0234** against the required 0.10. With the true starting population supplied to both fits, the gain was **0.0000** against 0.05. Both error checks passed. Both gain checks failed. This ends the specified test. The original G-B1 decision remains FAIL.

## What changed before fitting

The first L1 test widened the prior at the end of a large step farther from a reference state. O-L1b (b) used the generator’s marked end instead. In isolated-karyotype simulations, b recovered more of the large steps but increased error at observed states. Earlier analysis of the same simulations found that much of this error disappeared after removing the reference and subtracting the remaining mean error. That observation motivated O-L1c (c).

For a one-copy step with an observed end, a large true rate difference and unequal driver multipliers, b puts each end with multiplier different from one in a set W. The model gives those states a wider residual prior, allowing larger deviations from the fitted fitness pattern. **Before fitting**, c removes only the single most-counted state r selected by KARST from W. The existing tie rule selects the first maximum in the domain. Other tied states stay eligible. The remaining states retain residual standard deviation 1. An empty set removes both widening arguments. The fitness of r remains free under the ordinary shared prior. No value is fixed to truth.

The **scoring reference** is a weighted mean. The scorer centres predictions and true rates separately with the same weights, proportional to total counts across both time points among eligible observed states with at least five cells. If none qualify, it uses all eligible observed states. Missing predictions score zero on the relative scale. If any required reference prediction is missing, all relative predictions score zero.

This distinction matters. With complete predictions, increasing one state’s prediction by δ raises the weighted mean by its weight times δ. Every other relative prediction falls by that amount. A heavily counted state can therefore move many errors together. Adding the same constant to every prediction cancels on centring and leaves every edge difference unchanged. Changing the prior before optimization can change the differences themselves. We made no adjustment after fitting.

## Design and decision

The main analysis covers 540 simulated development data sets with two time points on 23 base landscapes. It crosses two backgrounds (G0p8, J3P4g) with isolated driver multipliers ×1.3 and ×2, using both ABM-Karst and ABM-alfak generators. All fits use KARST and the generating missegregation rate β. The **plain** control uses KARST’s default prior. In the **crossed** comparison, both fits receive B7b, an initial-abundance prior derived from the true first population. The comparison to B7b alone asks how much widening adds when the start is already well informed.

For each data set, a large edge joins two karyotypes one chromosome copy apart with at least one end observed. Its absolute true rate difference must reach the larger of 0.005 per day and three times the median absolute difference over eligible benchmark edges. The edge score also includes eligible extra driver partners. These partners do not set the threshold or enter the node errors.

**R-large** = Σ(Δprediction × Δtruth) / Σ(Δtruth²) on large edges. A slope of one corresponds to recovery of the overall step size. Individual edges can still be wrong. Gain is the difference in slopes against the matched control. **RMSE** is the root mean square error of relative fitness per day. Distance 0 covers observed states. Distances 1 and 2 cover benchmark neighbours one and two steps away. Error ratios divide by the matched control within each data set.

We averaged paired values within each base landscape and took the median across bases. Percentile 95% intervals use 10,000 resamples of whole bases with the frozen D1 seeds. A score requires at least five eligible edges or nodes as applicable. Pairing requires valid truth, two records with status `ok` and finite values. Undefined ratios stay missing. Each deciding cell requires ≥10 bases and ≥20 evaluable pairs. All four cells met these minima. Only the pooled lit1–3 analysis decides, using unrounded values. All four criteria must pass.

| Criterion | Required | c pairs / planned | Bases | b median | c median | c 95% interval | Result |
|---|---|---:|---:|---:|---:|---|---|
| 1. Plain R-large gain | ≥0.10 and lower limit >0 | 527 / 540 | 23 | 0.125881 | 0.023362 | 0.006686 to 0.039906 | Fail |
| 2. Crossed R-large gain | ≥0.05 | 527 / 540 | 23 | 0.049275 | 0.000000 | −0.010460 to 0.006080 | Fail |
| 3. Plain distance-0 RMSE ratio | ≤1.02 | 528 / 540 | 23 | 1.294625 | 0.999997 | 0.982607 to 1.016103 | Pass |
| 3 acting. Same ratio where widening remains | ≤1.02 | 360 / 362 | 21 | 1.472434 | 0.991565 | 0.978820 to 1.024958 | Pass |

![O-L1b and O-L1c paired estimates with 95% intervals](OL1c_fig/criteria.png)

The upper limit for criterion 1 falls below 0.10 despite a positive lower limit. Only criterion 1 uses its interval to decide. The acting ratio passes on its median even though the interval extends above 1.02. The first exclusion reasons were five method errors and eight unavailable values for each gain, five and seven for the plain ratio, and two and zero for the acting ratio. No records were missing and no truth was invalid. The ratio check against one minus the median relative error reduction had zero discrepancy.

**Acting means that at least one state still receives the wider prior.** Criteria 1–3 retain non-acting pairs, respectively 167, 167 and 168. For b, 438 main data sets acted and 431 had an evaluable acting ratio on 21 bases. Removing r leaves 362 acting data sets for c because 76 had only r in W. Comparing the acting medians therefore mixes a change of fits with a change of membership. On c’s 360 evaluable acting pairs the descriptive gains were 0.037442 plain and −0.000068 crossed. The crossed distance-0 ratio on all 528 pairs was 1.001897 (0.998364 to 1.028236).

## Where the gain and error changed

The following comparisons are diagnostic. For each measure we used the same finite data sets for b, c and their matched control. Each method’s own counts agreed with the common counts for that measure. **All differences, including c minus b, and all ratios are formed within data set before averaging by base and taking medians.** Subtracting the displayed medians can give a different answer.

| Main edge set | Pairs / bases | Control R | b R | c R | b gain | c gain | Paired c − b | R > 1 counts, control / b / c |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Plain, all | 527 / 23 | 0.5967 | 0.7039 | 0.6200 | 0.1259 | 0.0234 | −0.1181 | 32 / 114 / 41 |
| Plain, both observed | 369 / 21 | 0.6138 | 1.0045 | 0.6332 | 0.3592 | 0.0309 | −0.3293 | 24 / 135 / 32 |
| Plain, one unobserved | 527 / 23 | 0.5806 | 0.6646 | 0.6109 | 0.1015 | 0.0225 | −0.0497 | 32 / 95 / 40 |
| Crossed, all | 527 / 23 | 0.6171 | 0.7050 | 0.6275 | 0.0493 | 0.0000 | −0.0494 | 50 / 100 / 60 |
| Crossed, both observed | 369 / 21 | 0.6591 | 0.9180 | 0.6609 | 0.3108 | 0.0264 | −0.2591 | 38 / 116 / 40 |
| Crossed, one unobserved | 527 / 23 | 0.6046 | 0.6465 | 0.6224 | 0.0042 | 0.0000 | −0.0375 | 53 / 85 / 60 |

The paired change in R over all edges was −0.118107 (95% interval −0.147893 to −0.024148) plain and −0.049422 (−0.112936 to −0.016695) crossed. The largest drop occurred where both ends were observed. Overshoot also declined. For all edges, the base summary of max(R − 1, 0), including zeros, fell from 0.04804 to 0.00234 plain and from 0.04030 to 0.00487 crossed. Counts above one use the finite data sets in each row.

### Was the error just a change of level?

Let e be the scored prediction minus the scored truth at each observed state. The signed contrast is e at r minus the mean e over the other states J. A positive value places r too high relative to the others. On 525 data sets from 23 bases, the plain signed contrast was **−0.01540 for control, +0.13201 for b and −0.01430 for c** per day. The paired change was −0.10685 (−0.14215 to −0.08197). The crossed values were −0.01248, +0.07767 and −0.01444. These summaries require r and at least five other eligible states.

| Main measure | Pairs / bases | Plain control / b / c, per day | Crossed control / b / c, per day | Plain b / control | Plain c / control | Crossed b / control | Crossed c / control |
|---|---:|---|---|---:|---:|---:|---:|
| RMSE, distance 0 | 528 / 23 | 0.13239 / 0.20161 / 0.13214 | 0.13194 / 0.19395 / 0.13500 | 1.29462 | 1.00000 | 1.10377 | 1.00190 |
| RMSE, distance 1 | 535 / 23 | 0.16570 / 0.27025 / 0.16549 | 0.20205 / 0.26818 / 0.20205 | 1.42478 | 1.00625 | 1.15770 | 1.00000 |
| RMSE, distance 2 | 535 / 23 | 0.19632 / 0.32009 / 0.20080 | 0.23619 / 0.31568 / 0.23651 | 1.33825 | 1.00842 | 1.20088 | 1.00000 |
| Absolute signed contrast | 525 / 23 | 0.11644 / 0.16527 / 0.11245 | 0.08842 / 0.17147 / 0.08796 | 2.03950 | 1.01386 | 2.77427 | 1.00000 |
| RMS of differences between r and J in e | 525 / 23 | 0.15407 / 0.22061 / 0.15429 | 0.14363 / 0.20889 / 0.14363 | 1.23235 | 1.00000 | 1.12745 | 1.00000 |
| RMS after centring e within J | 525 / 23 | 0.09605 / 0.09974 / 0.09402 | 0.10086 / 0.10612 / 0.10514 | 1.00488 | 1.00000 | 1.00000 | 1.00895 |
| RMS of all observed pair differences in e | 528 / 23 | 0.13816 / 0.15574 / 0.13453 | 0.14536 / 0.15521 / 0.15144 | 1.04806 | 1.00000 | 1.02517 | 1.00900 |

RMS denotes root mean square. The last row includes r and all unordered pairs, even non-neighbours. Its squared value equals 2 Σ(e − mean(e))² / (n − 1) for n eligible states. Adding a common offset to e cancels in every pair. The c ratio was 1.00000 (0.99760 to 1.01985) plain and 1.00900 (1.00000 to 1.02284) crossed. The extra error in b therefore included distortion of differences involving r. In c those differences returned close to control, with little change in the spread among the other states. It gives no evidence of a broad improvement over control. The frequency of severe distance-0 loss, a finite ratio ≥1.5, fell from 92/528 to 1/528 plain and from 74/528 to 3/528 crossed.

### Separating reused fits from changed fits

| Original widening list | Main / r1 data sets | Source for c and c+B7b | Logical rows |
|---|---:|---|---:|
| A. r absent, including empty lists | 229 / 263 | Reuse b and b+B7b | 984 |
| B. Only r | 76 / 60 | Reuse default and B7b | 272 |
| C. r plus other states | 235 / 37 | Fit again with r removed | 544 |

Group A cannot change and group B returns to control wherever the score exists. **Group C isolates the effect of removing r while keeping other states wide.** Its 233 evaluable main data sets show that the loss of gain persists even when we exclude B. The plain distance-0 ratio in C fell from 1.30991 to 1.00157 and the crossed ratio from 1.08775 to 1.00125. The plain absolute reference contrast ratio fell from 2.98067 to 1.00412. The plain all-pairs RMS ratio went from 1.04460 to 1.00214, and the crossed ratio from 1.03131 to 1.01057. Severe losses fell from 64 to 1 plain and 51 to 2 crossed, each out of 233.

| Main subset | R pairs / bases | Plain gain b → c | Paired c − b | Crossed gain b → c | Paired c − b |
|---|---:|---:|---:|---:|---:|
| A | 218 / 16 | 0.02623 → 0.02623 | 0 | 0 → 0 | 0 |
| B | 76 / 14 | 0.23048 → 0 | −0.23048 | 0.08965 → 0 | −0.08965 |
| C | 233 / 20 | 0.22048 → 0.00938 | −0.17781 | 0.10822 → 0.00054 | −0.10575 |
| All groups, ×1.3 | 261 / 23 | 0.00440 → 0.01274 | 0 | −0.00951 → −0.00001 | 0 |
| All groups, ×2 | 266 / 23 | 0.22796 → 0.00928 | −0.23621 | 0.12414 → 0.00220 | −0.10789 |
| C, ×1.3 | 66 / 11 | −0.02729 → 0.01487 | +0.05140 | −0.06825 → −0.00375 | +0.05851 |
| C, ×2 | 167 / 18 | 0.22760 → 0.00878 | −0.20991 | 0.16673 → 0.00131 | −0.18417 |

The loss of gain in C was concentrated at ×2. At ×1.3, b started below control and c recovered little beyond control. Membership depends on what was observed and on the true steps. Bases can contribute to several subsets. These are descriptive comparisons, with no subgroup decision or causal comparison between groups.

### Rate checks

Each main rate has few bases (5–9). The r1 control covers only G0p8 ×2 and J3P4g ×1.3. It stays separate. No lit4 data set enters this test. β is per chromosome copy per division.

| Rate (β) | Planned | Bases | R pairs | Plain c gain | Crossed c gain | Distance-0 pairs | Plain c ratio | Crossed c ratio |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| lit1 (0.00011) | 198 | 8 | 190 | 0.008744 | 0.013189 | 191 | 0.990532 | 0.997552 |
| lit2 (0.00049) | 162 | 7 | 162 | 0.025613 | −0.010460 | 162 | 1.026314 | 1.021665 |
| lit3 (0.0022) | 180 | 8 | 175 | 0.028521 | −0.010513 | 175 | 0.987222 | 1.010179 |
| r1 (0.00005) | 360 | 30 | 340 | 0.000407 | 0.000097 | 334 | 1.000000 | 1.000000 |

The pooled result does not guarantee protection at each rate. At lit2 the plain median ratio exceeded 1.02. At r1 the plain and crossed b gains were 0.02560 and 0.03121. With c, all-edge overshoot fell from 49 to 6 and 54 to 20 of 340, respectively. Severe losses fell from 30 to 3 and 26 to 1 of 334. The 37 r1 data sets in C came from six bases, all at ×2. The effects at r1 cannot be separated from their different backgrounds.

## Reliability, cost and reproducibility

Each of the six variants has 900 records, including five method errors at lit3 and no missing records. Warnings stayed in the analysis. The table counts convergence codes among records with status `ok`. Code 1 warrants caution about optimization even when a prediction exists.

| Variant | Main code 0 / 1 (535) | r1 code 0 / 1 (360) |
|---|---:|---:|
| Default | 396 / 139 | 247 / 113 |
| b | 438 / 97 | 277 / 83 |
| c | 398 / 137 | 253 / 107 |
| B7b | 456 / 79 | 321 / 39 |
| b+B7b | 486 / 49 | 343 / 17 |
| c+B7b | 459 / 76 | 325 / 35 |

Only 544 of the 1,800 logical c rows required new fits, including the retained 24-fit pilot. Of these, 540 returned `ok` and four returned method errors, two per variant at lit3. The other 1,256 rows reused deterministic results with verified source keys and checksums. New fit records totalled 20,503.555 elapsed seconds, including 522.818 for the pilot. Slurm allocated 25,842 CPU seconds to these fits. The entire run including validation and scoring used 12.838 allocated and 10.374 measured CPU-hours, excluding monitors. Peak batch memory was 1.694 GiB.

All 2,472 array tasks and six single jobs completed with exit 0:0. No retries occurred. All ten monitors were cancelled after their arrays finished. The 128 separate identity checks covered 16 cases × two comparisons × four calls (control, b, direct c, plug-in c). All matched, retaining 15 optimization warnings. Collection returned 5,400 score rows. All 23 archived b cells matched. Independent recomputation from scores agreed on 287,933 entries across 13 tables, with exact agreement on all decision statistics. It checked error identities and pooled diagnostic intervals. It did not independently rescore the raw node predictions.

| RED step | Slurm jobs in execution order |
|---|---|
| Plan, preflight, freeze | 25440578, 25440579, 25440581, 25441505 |
| Identity and comparison | 25441543, 25441675 |
| Pilot and check | 25441708, 25441738 |
| Remaining lit1, lit2, lit3, r1 and check | 25441741, 25441765, 25441769, 25441819, 25442340 |
| Score and collect | 25442344, 25442347, 25443254 |

**Source record.** Paths below are relative to `/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/`. The RED run is under `/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_main/results/run2/ol1c_20261214/`.

- [D1c](../design/D1c_OL1C.md), [review rules](../design/D1c_OL1C_review_rules.md), [D1b](../design/D1b_OL1B.md), [D1 measures](../design/D1_MEASURES.md) and [simulation design](../design/DESIGN.md) specify the test. The earlier [G-B1 report](REP_2b_Ver2.md) and [S8 handoff](../HANDOFF_20261214_1205_S8_codex_Ver2.md) record the selection history.
- [D2c runbook](../log/D2c.md), [identity release](../log/D2c_identity_release.md), [RED record](../log/D2c_RED.md) and [accounting](../log/hpc_actual.md) document `hpc/d2c.sh`, `R/kn_d2c*.R` and the unchanged oracle library. The frozen mapping and aggregate scores are in `results_hpc/ol1c/ol1c_20261214/`. Archived controls are documented in `results_hpc/d4b_tables/gb1/`.
- [Guarded aggregation](../log/D4c.md) used `R/kn_d4c.R --released`. The [output directory](../results_local/ol1c_20261214/) contains `cells.tsv`, `verdict.tsv`, `l1b_check.tsv`, `gate_pairs.tsv`, `gate_base_means.tsv`, `missing_shares.tsv`, `health.tsv`, `status.tsv`, `convergence.tsv` and `cost.tsv`. The full 48 combinations of rate set, multiplier, group and crossing are in `diagnostics.tsv`, `diagnostic_counts.tsv` and `diagnostic_exclusions.tsv`, including own and common denominators. The unrounded `tables.rds` SHA-256 is `435641a43a29231cac673fe575cc7bb405cd6711cf21ff62a1243f36bc93f46b`.
- [Independent review](../log/D4c_numbers.md) used `log/D4c_numbers_work/review.R --released`. Its results are in `log/D4c_numbers_work/verified/`. The [figure code](../R/kn_ol1c_criteria_plot.R) uses the verified estimates. All subsequent table reads require the boot and development split guards.

**Scope.** The rule was frozen before these fits, after selecting iso and this revision on the same development simulations. The intervals describe variation across those bases and do not account for that selection. An oracle knows the true large steps, marked states and rate. This test addresses one widening rule at scale 1. It provides no confirmation, deployable prior or forecast evidence. No alternative threshold, subset or scale replaces the failed test. L1 does not advance on this evidence. L2 and G-B1 conditions C1–C3 remain outside this decision. Further action awaits Tao’s decision.
