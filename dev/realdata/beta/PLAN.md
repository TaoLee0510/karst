# Determine β on real data: scheme and pre-written standards

User 2026-11-20 01:28 EST after confirmation: "Confirm, automatically execute according to the plan, stop after β2". This document was written in 2026-11-20 01:34 EST, before any β fitting. It will not be changed after that; if it needs to be corrected, write it in the "Correction" section at the end of the article, indicating the time and reason.

β is the missegregation rate of each split and each chromosome copy. The default value of the package is 5e-5.

## rules

- **Code and library:** Everything is placed in `dev/realdata/beta/`, no commit. Don't change the package, use cd342db (`lib/karst_cd342db`).
- **HPC: ** xxlarge, no upper limit, one task one dataset; extra time monitoring for small QOS, 3 days.
- **Simulation:** Only use GRF, not RMF (user-determined 2).
- **Patient data:** Only the summary figures are in the report.
- **Stop:** After running β2, stop and show the result to the user. It is up to the user to decide whether to enter the package or not.

## β0 test bed

**β Grid:** 5e-5 × m, m ∈ { 1/4, 1/2, 1, 2, 4, 8, 16, 32Z, 64 }, a total of 9Z values, the difference between the two adjacent gears is 2 times.

| Collect | ground truth | Content |
|---|---|---|
| e1 | ×1 | Generational culture, bottleneck 200 / 2000 / 20000, every 6 or 60 days, 200 or 1000 cells, 4 or 8 time points (24 grid × 12 landscape) |
| e2 | ×1 | Clone replacement |
| e3 | ×1 | Neutral culture (the true fitness of all karyotypes is the same) |
| e4 | Odd landscape ×4, even ×16 | The design of e1 |
| C2 Grid | ×3, ×10, ×30 | C2 6 settings of the 1 round: β_sim ∈ { 1.5e-4, 5e-4, 1.5e-3 } × bottleneck { 300, 3000 }, each 48 dataset. It is also fitted once on β_sim, for reference only. |

- **SIT METHOD:**
  - e group: take the first and last two time points, the same as `dev/R/eset.R`.
  - C2: Same as `CE/c2_fit.R`.
- **Score:** The ground truth is the net growth rate of each set under the true missegregation rate, and the score is the same as the original evaluation.
- **Real data:**
  - Salehi 277 trajectory (the first and last two transmissions, the setting of the thesis benchmark), each β writes the results of alfak format (minobs 5, 10, 20);
  - NUMBAT 43 replenish the input of the diploid, with the central split rate 0.141.

## β1 Candidate Estimate

Each fitting records three things:
- **Marginal likelihood:** `diagnostics$objective`.
- **Data items:** Poisson negative logarithm likelihood of two time points on the post-versor number and model domain state, that is, −Σ log Pois (y | Expectation).
- **Leave a prediction:**
  - The state of non-major in the model domain is randomly divided into 5 according to the seeds of the dataset;
  - Set its counting weight to 0 for each fold, and use `sparse_joint_rebuild` (the super parameter is fixed at the fit) to find the post-test number;
  - Take the expected count of this folding state at two time points, and calculate the Poisson negative logarithm of their actual count;
  - 5 fold and add. major always keep.

| Reckon | Which one to take β |
|---|---|
| E1 | Marginal likelihood is the smallest. |
| E2 | The data item is the smallest |
| E3 | Leave the predicted negative logarithm likely to be the smallest. |
| E4 (only for Salehi) | The highest log score per cell predicted by subsequent transmission (see below) |

**Two versions:**
- **Single:** Choose one β for each dataset.
- **Merge:** Add the criteria of the same set of data, and select a β. How to group each episode:

  | Collect | The merged group |
  |---|---|
  | e Group | The same episode, the same design grid, the same ground truth |
  | C2 | The same setting |
  | Salehi | The same cell line |
  | NUMBAT | The same type of cancer |

**E4：**
- The alfak result of each β is used to predict the subsequent transmission as it is with `validation/sparse_joint/salehi_horizon/forecast_score.R`. The predicted missegregation rate is the same β.
- Use the log score `ll_fc_s_e2` of each cell on the common support. The joint support of all β landscapes of the same trajectory is calculated on the subsequent transmission of ≤ 60 days.
- E4 has only a combined version, and it is left one: the β of each trajectory is selected by other trajectories of the same cell line, and the subsequent transmission of this trajectory is not involved.

## β2 Judge

**Division:**
- **Development:** e group and C2's landscape L01–L06, Salehi development group (SA609, SA039).
- **Judge:** e group and L07–L12 of C2, Salehi confirmation group (SA906, SA532, SA535, SA1035).
- GBM and other NUMBAT only report.

**Process:**
- Each estimated × version first checks all the standards on the development set, and only if it meets the requirements will enter the judgment set, and then check again on the judgment set.
- Only if you are satisfied twice can you pass.
- E4 There is no simulation, only the standard of Salehi.

**Standards (all satisfied):**
- **N Zero hypothesis** (e1–e3, ground truth ×1; RMSE ratio = RMSE under the selected β ÷ RMSE under the ground truth β):
  - e1: Take the number of digits in the dataset for each grid. ≥ 18 in the 24 grid is ≤ 1.03 in d0, d1 and d2, and the medion of each distance is ≤ 1.02;
  - e2, e3: The median of each distance ≤ 1.03.
  - The development set and the judgment set each have only 6 landscape per grid, and the algorithm is the same as above.
- **A1 selected accurately (e4, C2):**
  - Single version: ≥ 70%'s selection is within the 2 times of the ground truth;
  - Consolidated version: The group of ≥ 80% is within 2 times the ground truth.
  - "Within 2 times" is |log₂(Select / Ground truth)| ≤ 1. The ground truth of C2 is the actual β_sim (about ×3, ×10, ×30).
- **A2 is more accurate (e4, C2): ** Each ground truth, the bit of the RMSE ratio of d0, d1, d2 (selected β ÷ fixed 5e-5) in the dataset, when the ground truth ≥ 4 times < 1, ×3 ≤ 1.02 of C2.
- **S1 Salehi Follow-up transmission:** In the follow-up transmission of ≤ 60 days, the mean value of `ll_fc_s_e2` between the selected β and 5e-5 is ≥ 0.
- **S2 Salehi parallel spectrum (only for a single version):** The difference between the selected β pairs of the same cell line, the same processing state, and non-overlapping track pairs of input transmission (the same B), ≥ 70% does not exceed 2 times.

**Report only:**
- Each estimated β selected in each cell line of Salehi and NUMBAT cancer type;
- C2 RMSE on the real β_sim;
- The curve of each criterion changing with β.

## Stop rules

- Construction or script failure and the reason is unknown;
- The task of an array > 5% failed, and it is not a resource problem, nor is it a model domain error of the package itself;
- The rules do not cover the situation.

After all the judgments are completed, write `report.md` and stop.

## Correct
- **2026-11-20 01:34 EST (clarification, before any fitting):** The alfak results of E4 and S1 of minobs 10 are the same as the W3 of D3. The settings of nb, n0, etc. for prediction are the same as those of B.
