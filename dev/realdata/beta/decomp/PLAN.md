# Split E4: β for fitting and missegregation rate for prediction

User 2026-11-20 (after 05:09, before 07:26) replies "Try 2", that is, the 2 item in the 8 section of `../report.md`. This document is written in 2026-11-20 07:26 EST, before any new fitting and prediction. It will not be changed after that; if it needs to be corrected, write it in the "Correction" section at the end of the article, indicating the time and reason.

## Question

E4 passed according to the scheme on Salehi: select β with the follow-up transmission of other trajectories of the same cell line, and the log score is higher than 5e-5 (develop +0.18, confirm +0.44 per cell). But two things change with β at the same time:
- ** β for fitting (noted as L): ** Change the fitness value of landscape;
- **Missegregation rate for prediction (denoted as F):** Change the degree of dispersion of the predicted distribution.

This study separates the two and answers: does the gain come from the fitting β itself, or only from the prediction that it is more dispersed? At the same time, expand the grid to ×256 to see if the choice still hits the upper boundary.

## rules

- The code is in `dev/realdata/beta/decomp/`, do not commit. Don't change the package, use cd342db.
- HPC: xxlarge, one task, one fitting or one prediction, extra time monitoring for small QOS, 3 days.
- After running and writing `report.md`, stop and wait for the user to decide.

## Method of work

**Grid:** Multiple k ∈ { 1/4, 1/2, 1, 2, 4, 8, 16, 32, 64, 128, 256 }, a total of 11 file, ×1 = 5e-5.

**New fit:**
- Object: 155 has a Salehi track with subsequent inheritance.
- Content: ×128 and ×256 two files, the setting is the same as `beta_salehi.R`, and write the alfak format result of minobs 10.
- The guidelines of E1–E3 are recorded as usual and only reported.

**Prediction:** `validation/sparse_joint/salehi_horizon/forecast_score.R` runs as it is, and each trajectory 31 species (L, F) combination:
- **Diagonal line:** L = F = k, 11 species, that is, the original E4 design;
- **Only modify and fit:** L = k, F = ×1, another 10 species;
- **Only change the forecast:** L = ×1, F = k, another 10 species.

All combinations are recalculated, and the joint support is the conjugation of landscape fitting 11 file. Score the same as E4: each cell log score `ll_fc_s_e2` on the common support, ≤ 60 day's follow-up transmission.

## It is estimated that three leave one.

All remain in the same cell line: the choice of each trajectory is determined by the average score of other trajectories of the same cell line.

| Reckon | Which line to choose? | What to choose? |
|---|---|---|
| J | The diagonal L = F | k (= E4 on the extended grid) |
| L | F is fixed as ×1 | Slitted β |
| F | L is fixed as ×1 | Predicted missegregation rate |

- **Gain:** On all subsequent generations in the group, the average value of the difference between the selected combination and the `ll_fc_s_e2` of (×1, ×1) is the same as the original S1.
- **Interval:** 95% interval is clustered bootstrap according to the trajectory, 2000 times, and the choice is fixed.
- **Grouping:** Development group SA609, SA039, confirmation group SA906, SA532, SA535, SA1035, and `../PLAN.md`.

## Pre-determined judgment (see the confirmation team, the development team only checks the direction)

- **A The β fitting itself contributes:** The gain of L > 0 and the interval does not include 0, and the gain of the development group L is ≥ 0.
- **B The main prediction is more scattered:** A is not true, and the gain of F ≥ 75% of the gain of J.
- **C Both have:** A is established, and the gain of F > 0 and the interval does not include 0.
- **Ding is not sure:** None of the above is valid.

## Only report

- The curve of each cell line on three lines, that is, the gain of each k relative (×1, ×1), gives the mean and median;
- Interaction item: Gain of J selection − Gain of L under the same k − Gain of F under the same k;
- Whether the selection of J is still in the upper bound ×256 on the extended grid;
- E1–E3 criterion value of ×128 and ×256.

## Stop rules

- Construction or script failure and the reason is unknown;
- The task of an array > 5% failed, and it is not a resource problem, nor is it a model domain error of the package itself;
- The rules do not cover the situation.

## Correct
- **2026-11-20 07:53 EST (before submitting any forecast): A large number of alfak results of ×256 are missing, and the main analysis is changed to ×1/4–×128.**
  - **Situation: ** The fitting of ×256 itself 143 is successful, and 12 is a model domain error, which is the same as other files. However, when the fitting is converted to alfak format (`as_alfak`, `correct_efflux = TRUE`), 64 track reports " The level of the efflux correction (alfak 's constant k) could not be solved for", 6 reports " no frequent karyotypes detected for minobs = 10".
  - **Influence:** Among the 137 tracks with ×1 results, only 73 has ×256 landscape. By cell line: SA532 1/21, SA609 28/49, SA906 13/36, the rest are complete. ×128 is 137/137.
  - **Nature:** This is the limitation of the package under the extremely high β (the mismatch outflow is too large, and the constant of alfak cannot be solved), not a script error.
  - **Deal with:**
    - The main analysis (three estimates, gain, interval, A-D judgment) uses 10 file ×1/4–×128, each trajectory 28 species combination, 137 trajectory all participate.
    - ×256 only reports: predict the missegregation rate ×256 (fitting fixed ×1) for all trajectories; fitting ×256 only for 73 bars with results.
    - The prediction task list remains unchanged, and it is still a 31 combination, and the missing combination output of ×256 is "no fit".
