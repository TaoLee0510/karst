# Why the prediction is too concentrated: the plan and the predetermined judgment

User 2026-11-20 (after 08:38) replied "3", that is, 3 item of `../decomp/report.md` section 5: "Clate why the prediction is too concentrated". This document was written in 2026-11-20 08:52 EST, before any new forecast. It will not be changed after that; if it needs to be corrected, write it in the "Correction" section at the end of the article, indicating the time and reason.

## background

The conclusion of splitting E4:
- The β used for fitting maintains 5e-5, the missegregation rate used for prediction is adjusted to ×16–×128, and the log score of subsequent transmission is better in each cell line (confirmation group +0.45 per cell).
- That is to say, starting from landscape of 5e-5 and using 5e-5 to predict, the subsequent transmission is too concentrated: the probability of predicting the actual karyotype is too low.

**How to make the prediction (`forecast_score.R`, the same as the thesis benchmark):**
- ABM with alfakR: the initial 1e5 cells are distributed according to the original frequency of the parents' transmission sample;
- 1% is randomly retained when the number of cells is 1e7;
- In each split, each chromosome copy is misdivided with the probability p, so a split can change multiple chromosomes at the same time;
- The karyotype of the subcell is not thrown away in the landscape;
- 5 repeat the average.
- The score is only done on landscape (i.e. common support), and cells outside the landscape are not scored.

## Four candidate reasons

| Number | Reason | Machine-made |
|---|---|---|
| H1 | The sample of the parent generation is incomplete. | Only 49–400 cells were tested in the parent generation. The rare karyotype that exists in the group but has not been measured starts from 0Z in the prediction. |
| H2 | Inheritance bottleneck (drift) | The bottleneck of ABM is 1e5 cells with almost no drift; the real PDX transmission may be much smaller. |
| H3 | Multi-chromosomal changes | The new karyotype in the subsequent generation is far from the parent generation. According to the missegregation rate of 5e-5, it will not reach within 15–60 days. |
| H4 | The karyotype other than landscape | The subsequent cells fall outside the landscape, which is unpredictable and not scored; the subcells that come out of the landscape in ABM are thrown away. |

## Method of work

**Object:**
- 155 bar has a Salehi track of subsequent transmission (actually, 137 bar can be used), only to see the follow-up transmission of ≤ 60 days.
- The alfak results (minobs 10) of ×1 (5e-5) are the same as the split study.

**Script:** Newly written `disp_forecast.R`, copy the code of prediction and scoring `forecast_score.R`, only three more:
- The initial frequency can be changed (I1);
- Replace the bottleneck of ABM (I2);
- Save more of the predicted probability, type category and distance of the observed karyotype in each subsequent generation.

**Check:** Without modification (the base in the table below), F = ×1 and `ll_fc_s_e2` of ×16 must be the same as the results of the split study (the same seed). If it's different, stop.

**Each trajectory 9 predictions:**

| Variation | Predict the missegregation rate F | Content |
|---|---|---|
| base | ×1, ×16 | Same as the original |
| I1 smooth | ×1, ×4, ×16 | The frequency of parents plus the unmeasured part (see below) |
| I2 drift1e3 | ×1, ×16 | ABM Initial 1e3 cells, keep 10% at 1e4 (the bottleneck is about 1e3) |
| I2 drift1e4 | ×1, ×16 | ABM Initial 1e4 cells, keep 10% at 1e5 (the bottleneck is about 1e4) |

**The initial frequency of I1:** x0 = (1 − u) × parent frequency + u × g.
- **u: ** Good – Turing estimated in the unseen part of the parent sample, that is, the number of karyotypes that only appear once ÷ the number of pro-cells, the upper limit is 0.5.
- **g: ** is distributed on the karyotype that the parent sample does not have in landscape.
  - It is distributed according to their total count in the earlier generations of the same lineage.
  - When there is no such karyotype, it is equally divided into the one-step neighbor of the pro-generation sample karyotype in landscape.

## Diagnosis (only describe, not determine)

**What kind of cells does the D1 gain come from?** There are four types of cells in landscape:

| Type | Definition |
|---|---|
| A | The karyotype in the parent sample |
| B | It is not in the pro-generation sample, but it has appeared in earlier generations of the same lineage. |
| C | It has never appeared before, one step away from the karyotype of a parent sample (copy number L1 distance = 1) |
| D | It has never appeared before, and the karyotype of all parent samples is ≥ 2. |

Each type of report: cell ratio, log score per cell at F = ×1 and ×16, and contribution to total gain (proportion × difference).

**D2 Pro-sampling (H1):**
- Compare the two things and group them according to the days of subsequent transmission:
  - The proportion of cells (including cells outside of landscape) that are not present in the parent sample in the subsequent transmission;
  - The Good–Turing of the parent sample does not see the part u.
- If the two are similar in 15 days, it means that the new karyotype is mainly not detected by the parent generation; the growth part of the ratio over time is the new or amplified.

**D3 distance spectrum (H3, H4):**
- The distance between the subsequent transmitted cells and the nearest parent sample karyotype is divided into four gears: 0, 1, 2, ≥ 3, and the ratio is given, including cells outside the landscape.
- Compare with the probability predicted in each gear (F = ×1, ×16, in landscape).
- At the same time, report the proportion of cells outside the landscape.

**D4 Drift (H2):**
- Take the karyotype of predicted expected ≥ 5 cells in class A, and calculate Pearson dispersion φ = Σ(y − nq)²/(nq) ÷ (number of terms − 1).
- Report by number of days; only φ ≈ 1 when sampling noise.
- By φ − 1 ≈ n × algebra / N_e Roughly estimate the effective bottleneck of each transmission N_e. The error of the selection estimate will also raise φ, so this is only the lower limit.

## The judgment of intervention (predetermined)

**Gain:** The difference of `ll_fc_s_e2` relative to base F = ×1, take the average value on the subsequent transmission; 95% interval is clustered according to the trajectory bootstrap, 2000 times. The grouping is the same as before: development group SA609, SA039, confirmation group SA906, SA532, SA535, SA1035.

**An intervention "explains a considerable part" and must be satisfied at the same time:**
- When F = ×1, it is confirmed that the group gain ≥ 0.5 × 0.45 (only the left gain of F is changed in the split study), and the interval does not include 0;
- Development group gain ≥ 0.

I2 Two bottlenecks are determined separately.

**Report only:**
- Whether the gain is still rising after the intervention plus F = ×4 and ×16, that is, whether the optimal of F moves to ×1;
- Gain decomposition of base F = ×16 (D1).

## rules

- The code is in `dev/realdata/beta/disp/`, no commit; the package is not changed, use cd342db.
- HPC: xxlarge, one task and one prediction; overtime monitoring uses small QOS, 3 days; additional parameters are separated by colons.
- After running and writing `report.md`, stop and wait for the user to decide.

## Stop rules

- The check of base is inconsistent;
- Construction or script failure and the reason is unknown;
- The task of an array > 5% failed, and it is neither a resource problem nor an error in the package itself;
- The rules do not cover the situation.

## Correct
