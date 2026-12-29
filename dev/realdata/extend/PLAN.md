# Extended forecast list: Comparison of alfak (kriging) and KARST (predict) "outside the list"

User 2026-11-20 (after 10:41) confirmed: "Confirm, do both plans at the same time, and follow your suggestion". Specific decision:
- Agree to re-run 155 alfak fitting on HPC, and only save more kriging models;
- The extended list is determined according to "all observed karyotypes of two input time points and their neighbors within two steps";
- KARST uses the round of 1.1.3 (6ae2a24) to fit, and wait for that round to finish.

This document is written in 2026-11-20 10:52 EST, before any new fitting and prediction. It will not be changed after that; if it needs to be corrected, write it in the "Correction" section at the end of the article, indicating the time and reason.

## Question

Subsequent transmission prediction (the practice of thesis benchmark: ABM of `alfakR::predict_evo()`) only accepts a fixed list of karyotypes (`k` of `landscape.Rds`). The subcells are thrown out of the list, and the scoring is only done on the list. In the subsequent transmission of Salehi, cells with 15–69% fell out of the list by group and number of days (SA535 to 100%).

The kriging of alfak and `predict()` of KARST can adapt to the out-of-list karyotypes. This study expands the list outward, so that the two methods can be compared where they were originally invisible.

## rules

- The code is in `dev/realdata/extend/`, do not commit; do not change the package.
- **alfak: ** alfakR in the container (the same path as the thesis benchmark `/opt/pancankfls-host-r-library/4.4/alfakR`).
- **KARST: ** The Salehi fitting of the 6ae2a24 round of the thesis benchmark (`karst_fit.Rds`), read with the library of 6ae2a24. The KARST part will not begin until the Salehi task of that round is finished.
- **HPC: ** xxlarge, one task, one fitting or one prediction, overtime monitoring for small QOS, 3 days; additional parameters are separated by colons.
- Don't touch the HPC clone and homework of the "Karst error repair" session, only read its results.
- After running and writing `report.md`, stop and wait for the user.

## Object

155 has a follow-up Salehi trajectory (`../beta/decomp/tasks/fit_ext.tsv`), the first and last two time points (ends), minobs 10, only ≤ 60 days of follow-up. Both methods have the trajectory of fitting before entering the comparison.

## Step

**X0 Rerun alfak, save the kriging model.**
- Set the same thesis benchmark: minobs 10, nboot 500, n0 1e5, nb 1e7, pm 5e-5, correct_efflux TRUE, only add `landscape_data_output = TRUE`.
- Each track is `set.seed()` before calling, and the seed is determined by the track name. The original operation does not have seeds, so it cannot be reproduced one by one.
- **Check:**
  - The list (`k`) must be the same as the original result, because it is determined by the rules; if it is different, it will stop.
  - `mean` reports the correlation with the original results and the maximum difference as a record of the Monte Carlo error.
  - After that, everything of alfak is the result of re-run.

**X1 Fixed Extension List E** (Only input data, use the same one in both ways):
- E = original list (`k` of the two methods should be the same according to the same rules, check)
  ∪ All observed karyotypes of two input time points
  ∪ These observers are neighbors within two steps of the karyotype.
- The neighborhood rule is the same as `as_alfak()`: a certain chromosome ±1 in each step, and the number of copies is not less than 1.
- **Scale inspection:** First, test the memory and time on the trajectory with the most karyotypes.
- **Retreat (written in advance):** When a single prediction exceeds 64 GB or 12 hours, the observed karyotype of only one cell is changed to only one step to expand, and the whole trajectory is unified in this way.

**X2 Give E a degree of adaptation. **
- `krig_stable_mean` (`predict()`) in **alfak: ** `landscape_data.Rds`, take the value on each karyotype of E.
- **KARST: ** `as_alfak(fit, minobs = 10, landscape_data_output = TRUE, …)` (set the same thesis benchmark), use the mean object (`predict.karst_alfak_landscape()`) to get the value on E.
- **Check:**
  - KARST: On the original list, it must be the same as the `mean` of `landscape.Rds` of the 6ae2a24 wheel (difer < 1e-8), otherwise it will stop.
  - alfak: `krig_stable_mean` is kriging to fit the average fitness of bootstrap, and `mean` of `landscape.Rds` is the average of 500 bootstrap kriging predicted. The two are different by definition. Only report the relevant and maximum deviations, and there is no stop condition.
- The extended prediction uses the value of the model object on the whole E, and the same is true in the original list to maintain the same model.

**X3 Prediction.** ABM and its settings are the same as the thesis benchmark (`bench_settings$forecast_salehi`: 5 repetition, initial 1e5 cells, 1e7 retains 1%). Each trajectory 10 predictions:

| Way | Detailed list | fitness | Predict the missegregation rate |
|---|---|---|---|
| alfak | Original list | Re-running `landscape.Rds`'s `mean` | ×1, ×16 |
| alfak | E | `krig_stable_mean` | ×1、×16 |
| KARST | Original list | 6ae2a24's `landscape.Rds`'s `mean` | ×1, ×16 |
| KARST | E | The mean of `landscape_data` | ×1, ×16 |
| Neutral control | E | All are the same. | ×1, ×16 |

- ×1 = 5e-5 is the thesis setting; ×16 is a better prediction missegregation rate in landscape in split research.
- Initial frequency: the frequency of generational generation (the second input time point) on the list. On E, all the cells of the parents are on the list.

**X4 score.**
- **Support:** E of each track.
- **Score:** Each cell log score, uniform lower limit eps = 1e-2 (same as `forecast_score.R`).
- **Subdivision contribution:** The cells in the original list, and the newly included cells in E.
- **Cover:** The proportion of subsequent transmission cells in the original list, E.
- **Sorting test (not dependent on ABM):**
  - Object: The karyotype that has not appeared at two input points in E.
  - Compare the two groups: the ones that appeared in the follow-up transmission of ≤ 60 days, and the ones that did not appear.
  - The fitness predicted by two methods is calculated AUC.
  - Stratified according to the 1 step and 2 step of the parents's sample. Each trajectory is counted as a AUC, and then the average between the trajectories.

**Grouping and interval:** Development group SA609, SA039, confirmation group SA906, SA532, SA535, SA1035. Cluster the interval according to the trajectory bootstrap, 2000 times.

## Pre-determined judgment (see the confirmation team, the development team only checks the direction)

- **C1 Which method is better:** On E, the pairing difference between KARST and alfak for each subsequent transmission log score, and the interval of the mean value does not include 0 before the conclusion is made. ×1 and ×16 are judged separately.
- **C2 Is extrapulsis useful:** The gain of the relative neutral control of each method on E > 0, and the interval does not include 0. ×1 and ×16 are judged separately.
- **C3 Sorting:**
  - AUC > 0.5 of each method, and the interval does not include 0.5, 1 step, 2 step is judged separately;
  - The pairing difference of the two methods AUC is only reported.

**Report only:**
- Each method E gain to the original list;
- Subdivision contribution;
- The results of each cell line;
- alfak Re-run is different from the original result.

## Stop rules

- The X0 list is different, or the KARST check of X2 is inconsistent;
- Construction or script failure and the reason is unknown;
- The task of an array > 5% failed, and it is neither a resource problem nor an error in the package itself;
- The scale inspection can't even let go of the retreat route;
- The rules do not cover the situation.

## Risk (explained in advance)

×1 predicts that the probability in the new region is very small, and the difference between the two methods there may be covered by the uniform lower limit. Only when ×16 is there enough probability to compare. The sorting test of C3 does not rely on ABM, which is the most direct test for pushing itself.

## Correct
- **2026-11-20 11:02 EST (clarification, before any prediction):**
  1. **Neutral contrast one for each method, a total of two**(`neutral_alfak`, `neutral_karst`).
     - The constant takes the average of the original list of the method and weighted according to the frequency of the parent.
     - Reason: ABM regards the degree of adaptation as the rate of splitting. The constant determines the number of splits, which also determines how much the mismatch produces the new karyotype. Therefore, each method should be compared with itself with "the same splitting rate, but there is no difference in adaptation".
     - Each trajectory is therefore 12 predictions. The "relative neutral control" in C2 refers to the neutral control relative to the method itself.
  2. **Prediction directly calls C++ ABM (`run_karyotype_abm`) of alfakR, and read the results in a sparse way.**
     - Reason: `predict_evo()` will build a column for each karyotype in the list, which is not feasible for hundreds of thousands of karyotypes.
     - The initial allocation, step length, recording interval and seed 1–5 are the same as `predict_evo()`.
     - Check mode (`check_alfak`) runs both at the same time on the original list, and the frequency must be exactly the same, otherwise it will stop.
  3. **X0 Check the results:**
     - The track list of 140 failed twice is exactly the same, and 15 failed both times.
     - The relevant median of mean is 0.996, and the lowest is 0.60 (SA039U_X51_l_3).
