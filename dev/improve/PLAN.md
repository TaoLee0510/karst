# KARST Improvement: 2 item (steady judgment), 3 item (credibility diagnosis) and v8 final test

**Write down:** 2026-11-20, before any fitting.

**User confirmation:** 2026-11-20 about 23:45, "Confirm, all according to your suggestions". The content of confirmation:
1. The 4 item (which can also be fit when the diversity is high) is not done separately.
   - Small changes have no actual benefits: 24 model domain errors of Salehi are all SA609, and the first time point is usually 49 cells, different, more than one step away from the main karyotype; it has nothing to do with the upper limit of 5000 states.
   - "It will report an error due to the model domain" is included in the 3 item as the "unable to estimate" level.
2. Judgment: δ = 0.02/ days; misclassification ≤ 10% and not higher than the benchmark; detection output ≥ 0.8 times; e3 judgment ratio is not higher than the benchmark; AUC ≥ 0.75; dataset of high trust level bad ≤ 15%, low trust level bad ≥ 50%, high trust level ≥ 20%.
3. Automatic execution: After the 2 and 3 items, v7 confirms half of the judgment; if it passes, it will automatically generate v8 and test, and then stop and report; if it does not pass, stop and report directly.

**Rules:**
- Don't change the KARST package, don't commit.
- Library karst_6ae2a24 (1.1.3).
- Each task is fitted once, qos xxlarge, and each array is monitored with extra time.
- The result is placed in HPC `results/improve/`. The fitting record is large, and the evaluation is done on HPC, and only the summary is retrieved locally.

## Data and fitting

**Data:** 12000 analog dataset of v7 (`results/realdata/noise/v7/sims/`).
- e set 9600, C2 2400;
- Develop/confirm the two halves according to `v7_landscapes$half`.

**SIT:** Each dataset is fitted once in β = 5e-5, 2e-4, 8e-4 (×1, ×4, ×16), a total of 36000 times.
- The setting is the same as `noise/v7/fit_task.R`:
  - e set: time 0 and interval, birth rate 1, copy number 1–8;
  - C2: dt = interval, copy number 1 to the upper limit of the simulation.
- Rating node: `stt_scoring_nodes(counts, 1, max_cn, 2000, 2000, seed)`. The node is only determined by the count, so the third gear β uses the same group of nodes.
- Ground truth: e set `sm_true_net_rate()` (e3 is constant fitness), C2 `c2_true_rate()`.
- **Each fitting save:**
  - Node table: distance, relative truth value, relative estimation, sd, whether it is available;
  - RMSE away from 0, 1, 2 and RMSE when the full forecast is 0;
  - Status. The model domain error is marked separately.
- The fit of ×1 saves the characteristics of the 3 item.

**Real data (report only):**
- Salehi 155 tracks (the first and the last generation) are fitted once in each of the three gears β, and set the same `salehi_fit.R` of v4 (reference setting, `min_cn = 0`).
- NUMBAT 42, only fit ×1.

## Item 2: The stable selection judgment of the missegregation rate

**Judge the object:** Distance from 0–2, nodes available in ×1 fitting.

**Two forms:**

| Form | Benchmark judgment (only look at ×1 fitting) | Steady judgment |
|---|---|---|
| P | \|Estimated value\| ≥ δ = 0.02/ days, the direction takes the symbol of the estimated value | The fitting of the three-speed β all meets P, and the direction is the same. |
| I | 95% interval does not include 0 | The fitting of the three-speed β all meets I, and the direction is the same. |

There is a fitting failure in any of the three gears, and the dataset has no robust judgment.

**Right or wrong:**
- The direction is the same as the ground truth, and |ground truth| ≥ 0.005/ days, the calculation is correct; otherwise the calculation is wrong.
- All judgments of e3 (neutral) are wrong.

**Indicators:** Add up the nodes according to the grid of "source (e, C2) × real multiple".
- The proportion of misclassification = the number of misclassifications ÷ the number of judgments;
- The inspection power of ×1 = in |ground truth| ≥ The ratio of judgment in the nodes of 0.02;
- The judgment ratio of e3 = the number of judgments ÷ the number of nodes.

The interval is given by landscape whole group bootstrap (2000 times), only report; judge the point of view estimate.

**Standard:**

| Standard | Demand |
|---|---|
| 2a | For each "source × real multiple" grid, the misclassification rate of stable judgment is ≤ 10%, and not higher than the benchmark of the same grid. |
| 2b | When the real ×1, the detection power of stable judgment ≥ 0.8 × the inspection power of the benchmark (e and C2 respectively) |
| 2c | The robust judgment ratio of e3 is ≤ benchmark, and the total of the three real multiples |

**Choose the form:**
- The above standards are used for P and I in the middle of the development.
- When both pass, take the highest ×1 inspection power (two categories combined); when it is the same, take P. None of them passed, and the 2 item failed.
- The selected form is only evaluated once in the confirmation half, and e and C2 must be passed.

**Report only:** The judgment grid is disassembled according to the design, cell number and wavelength; the consistency rate of the judgment direction between Salehi parallel lines (the benchmark is stable) and the judgment number of each cell line.

## Item 3: Credibility Diagnosis

**Target amount:** The default (×1) fitting R = the average distance from 0, 1 and 2 (RMSE ÷ RMSE when the full forecast is 0).
- R ≥ 1 is "untrusted";
- The fit report `karst_domain_coverage_error` is "unestimable";
- Other failure exclusions, counting reports.

**Characteristics (fixed death):**
1. log₂ S_B (the statistics of v7);
2. The proportion of cells of high-frequency karyotypes (H in the v7 statistics ÷ the number of cells at two time points);
3. log n₀；
4. log n₁；
5. The number of karyotypes at the first time point ÷ the number of cells;
6. The number of karyotypes at the second time point ÷ the number of cells;
7. The proportion of cells with a common karyotype at two time points;
8. The total variation distance between the frequencies of two time points;
9. Log interval;
10. Model domain coverage at the worst time point;
11. Log The number of main karyotypes;
12. The median of the node sd away from 0 (take the logarithm).

**Model:**
- Develop half of the two categories together,`glm(unreliable ~ features, binomial)`. The characteristics are standardized according to the development of half.
- Rating: P < 0.2 is highly reliable, 0.2–0.5 is medium, > 0.5 is low; plus "cannot be estimated".

**Standard (confirm half, e, C2 respectively):**

| Standard | Demand |
|---|---|
| 3a | AUC ≥ 0.75 |
| 3b | Unreliable in high trust level ≤ 15%, unreliable in low credibility level ≥ 50% |
| 3c | The high credibility level contains at least the dataset of 20% (the denominator does not include "cannot be estimated") |

**Report only:** Level distribution according to design, real multiple and wavelength; the level distribution of thesis simulation (750, only fit ×1), Salehi, NUMBAT; whether the upper level of Salehi is consistent with the subsequent inheritance gain of B stage.

## v8: Final inspection (only when the 2 or 3 is passed)

**Data:**
- New simulation, generator and structure are the same as v7.
- 10 landscape: λ 0.2, 0.4, 0.8, 1.2, 1.6 each 2, seed base number 141000, check whether it has been used first.
- Missegregation rate ×1, ×4, ×16, e1/e2/e3/C2 all cross, 5 species cell number combination. e sets 4800, C2 1200 datasets, all of which are used for inspection.
- Isolate and check with v7, and v7 is also included in the "past data".

**Inspection:**
- Three-speed β fit, a total of 18000 times.
- The approved project uses the selected form, the model and grading threshold on v7. It is not re-fitted and judged again according to the original standard.
- When both items are passed, the percentage of misclassification in each credibility level will be reported separately.

**Conclusion:** It is only recommended to put it in the bag for projects that have also been passed on v8.

## Output

- Code: `dev/improve/`.
- Progress: `dev/improve/README.md`.
- Report: `dev/improve/report.md`.

## Supplement (2026-11-20 23:49, before the submission and any results)

The two agreements were not written at first, but now they are made up:
1. 2 item: When the steady judgment number of a grid is 0, the misclassification ratio is recorded as 0. The cost of this kind of grid is reflected in the detection power.
2. 3 item: When the feature is missing (for example, there is no limited sd to the node away from 0), replace it with half of the median of the feature and then standardize it.
