# Sd calibration makes z unable to reach 1.96: plan

**Status:** User 2026-11-21 about 11:55 confirm, "follow your suggestion":
1. Don't change `relative_sd`, only add the interval of separate calibration on both sides;
2. The standards are shown in the following table;
3. The candidate can be measured to keep S_B, which is only used to distinguish landscape ups and downs;
4. Step 0–3 automatic execution, each level will continue, and if you do not pass, you will stop and report; do not change the package or commit during this period.

**Problem:** KARST 1.1.3 The `relative_sd` report contains 0.6 × |Estimated value|(Observed karyotype) or 1.1 × |Estimated value|(Unobserved karyotype) one item. Therefore |Estimated value| ÷ sd does not exceed 1.67 and 0.91, the 95% interval always contains 0, and the user cannot say that "this karyotype is different from the reference".

## Preview (read only, done: `preview_v7.R`, homework 22294825)

- **Data:** About 4000 datasets of the true missegregation rate ×1 in v7 are fitted with the existing ×1; with score reference, there is no new fit.
- **"Inside leakage":** The ground truth falls outside the boundary on the side of the 0 side of the interval. Because the interval always crosses 0, the inner leak is that the ground truth is on the other side of 0, and it is far away.

| | λ 0.2、0.4 | λ ≥ 0.8 |
|---|---|---|
| The ground truth is in the opposite direction to the estimated value (\|Ground truth\| ≥ 0.005) | 0.2–1% | 9–22% |
| Inner leakage | ≤ 0.5% | 1.4–4.6% (the worst fine grid 5.2%) |
| Outer leakage | 0.2–5% | 0.1–5.5% (the worst fine grid 10.6%) |

- **Neutral data (e3):** All intervals include 0.
- **Meaning:**
  - On the undulating landscape, the direction is almost never good, the error is almost only in size, and the interval crossing 0 is pure waste;
  - On the landscape with small ups and downs, the direction is much wrong, and a wide interval is needed.
  - Previous calibration studies (`validation/sparse_joint/unobserved_bias/`) found that no measurement could distinguish these situations. Therefore, the "unified narrowing of the inner side" is likely to work, and the scheme must be tested whether the situation can be distinguished by a certain considerable measurement.
- **Attention:** The preview uses the score reference, not KARST's own reference (major karyotype is weighted by the number of cells). Step 0 should be redoed with the reference of KARST.

## Principle

- **Don't change `relative_fitness`, `relative_sd`.** The prediction, the sampling of `alfak_compat()`, the scores and coverage of the two benchmarks all depend on them.
- **The new thing is the additional output:** Each karyotype has a 95% interval that is calibrated separately on both sides.
  - The outer side uses the current `relative_sd`, and the inner side (by the 0 side) is calibrated separately.
  - The names `relative_low`, `relative_high` are the same name as the existing `fit_sparse_joint_rates()`.
  - "The interval does not include 0" is to determine the direction.
- **During the development period:** Do not change the package, do not commit, library karst_6ae2a24 (1.1.3). Each task is fit once, xxlarge, and each array is equipped with extra-time monitoring.

## Step

### 0. Diagnosis (v7, development)

**Refitting:** About 4000 datasets of real ×1 in v7 are fit in ×1. Each node saves:
- The relative value of KARST, `relative_sd_model`, `shell`, whether observed, sd after calibration;
- Two ground truths by KARST reference and score reference;
- The candidate can be measured for each dataset (see below).

First, check that the estimated value is consistent with the existing fit.

**Statistics:** According to λ × design × distance, calculate the inner leakage, outer leakage, opposite direction ratio of the existing interval, and the inner leakage according to z.

**Level 0:**
- Each non-neutral λ × class (e1+e2, C2) grid, the inner leak is ≤ 1%: there is room for narrowing, only candidate A.
- Otherwise: screen the measurement to see if the dataset of "inner leakage ≤ 1%" can be distinguished from the rest.
  - In e and C2, AUC is ≥ 0.8, so it is the candidate B;
  - Stop and report if you don't even get there. The conclusion is that the interval contains 0, which reflects the uncertainty of the real direction of the data.
- **Candidate comptable measurement (fixed in advance):**
  1. Among the observed karyotypes,|Estimated value| ÷ The median of the model sd;
  2. The residual scale of the trend item;
  3. The degree of dispersion of the estimated values between the observed karyotypes;
  4. v6's neighbor cloud statistics S_B. It is only used to distinguish landscape ups and downs, not to estimate β.

### 1. Candidate (selected on v7)

- **A unified inner side:** Inside sd = sqrt (model sd² + (d_in · estimated value)² + (f_in · birth rate · (1 + shell))²).
  - Observed and unobserved karyotypes each group d_in and f_in;
  - Take the narrowest value that meets the standards 1 and 2.
- **B is divided into two categories:** The form is the same as A, but the measurements selected by 0 are divided into two categories, each of which is a set of constants. The boundary point is set on v7.
- **Refer to:** Z ′ (t2c threshold) and the current symmetric interval.
- **Choice:** The candidates who meet the standards have high detection power. If you are not satisfied, stop and report and don't do v9.

### 2. Confirm (v9, brand-new data, only once judgment)

- **Generate:** The generator and structure are the same as v8.
  - 10 landscape: λ 0.2, 0.4, 0.8, 1.2, 1.6 each 2, seed 151001–151010;
  - The true missegregation rate ×1, ×2, ×4, and e1, e2, e3, C2 are all crossed, and 5 species cell number combination;
  - A total of 6000 datasets.
- **Quarantine inspection:** v7 and v8 are counted as past data.
- **SIT:** All datasets are ×1 and ×4, a total of 12000 times. ×4 is only used for the "report only" part.

## Standard (v9, real ×1, refer to KARST)

| Standard | Demand |
|---|---|
| 1 inner leakage | Each λ × class (e1+e2, C2) grid ≤ 2.5%; each λ × design × distance grid ≤ 5% |
| 2 Neutral | e3 The interval does not include the node of 0 ≤ 5% |
| 3 reliable judgment | The rate of misclassification of judgment (the interval does not include 0) is λ × class grid ≤ 5% in each judgment ≥ 500. Z ′ does not satisfy this on v8: C2 λ 1.2 is 23.6% |
| 4 coverage does not decrease | The bilateral coverage rate is not lower than the existing interval in each λ × design × distance grid − 0.01 |
| 5 Useful | ×1 time inspection output (e, C2 respectively) ≥ 0.8 × Z ′ benchmark |

The definition of misclassification and inspection power is the same as t2c. Standard 3, 5 In addition, refer to the report according to the score, which is convenient for comparison with t2c.

## Only report

- Real ×2, ×4: the new interval is used alone, and the interval merge of two fittings of ×1 and ×4 (i.e. the practice of `fit_sparse_joint_rates()`);
- According to λ, the cell number of cells;
- Landscape whole group bootstrap, 2000 times;
- Salehi parallel spectrum: judgment number, direction consistency rate, numerical correlation.

## The Day After

- Pass: Write the code scheme into the package first, and wait for the user to confirm. The content includes:
  - `predict()` and summary plus `relative_low`, `relative_high`;
  - `fit_sparse_joint_rates()` Use the new interval to take the envelope;
  - New constant `calibration`;
  - Test, document, method document;
  - Check that the output of `relative_fitness`, `relative_sd` and `alfak_compat()` remains unchanged bit by bit, so that there is no need to re-run benchmark;
  - Version 1.2.0.
- Unpassed: report, the package will not be changed.

## Resources

- v7 re-contract 4000 times, about 35 CPU hours.
- v9 generates 6000 datasets, fits 12000 times, about 110 CPU hours.

## Output

- Code: `dev/improve/sdcal/`.
- Progress: `README.md`.
- Report: `report.md`.
