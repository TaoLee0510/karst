# Real data scheme: From the characteristics of real data, can the limitations of KARST be broken through?

User 2026-11-19 14:25 EST confirm ("Confirmation, A–B automatic execution, B then stop"). Stage A and B are automatically executed. After B is over, the user chooses the direction; C–E will be confirmed separately.

## User's rules

- **Double body to make up for it.** NUMBAT The input of four cancer types (GBM, HNSC, Ovarian, Melanoma), make up the count of the full double karyotype before handing it over to KARST. PANcanKFLs's `ALFAK_input_preparation.R` Delete it and count from the same cancer type. `karyotype_count/<sample>.RObj` of `karyo_in` Take.
- **Do not change any file of PANcanKFLs.** PANcanKFLs still receives alfak by default. When its processing logic is required, only read calls or rewrites in dev/.
- **The karyotype of GBM** is scDNA data processed with NUMBAT, and there is no problem with the source.
- **Data division of labor** According to the plan:
  - GBM and Salehi are target data, which are only used for final evaluation, not for reference;
  - Ovarian is used for development;
  - HNSC and Melanoma are used for verification.
- **Use the latest version of KARST**(cd342db, 1.1.2). Build it alone to HPC `karst_dev/lib/karst_cd342db`, without touching any operation of the "Karst error repair" session, including the karst clone of HPC and its operation.
- **Everything is placed in `dev/realdata/`**, do not commit in the process.
- **HPC**: Use xxlarge, no task upper limit, each array is monitored by add-hours, and one task is fitted.
- **Patient data** is only read in HPC and local in situ, and is not copied to the repository. Only summary numbers appear in the report (summary statistics such as the number of cells and the number of karyotypes of each dataset can appear, and there are no karyotype-level counts).

## Input

- **NUMBAT cancer type ("replenishment" input).** Take `processed/ALFA_K/<cancer_type>/ALFA-K_inputs/<sample>.Rds` of `x`, plus a line of diploid.
  - Each column corresponds to the column with exactly the same non-diploid count in `karyo_in`. If no one column is found or more than one column, the dataset is marked as "cannot be made up" and B is not entered.
  - Time is listed (days). More than two time points (Melanoma) take the first and last two.
  - There are three versions of EOC153 of Ovarian, as the same patient: in cross-patient testing, one of them is left, and the other two are not in the training set.
- **NUMBAT cancer type ("as is" input).** That is, the input of PANcanKFLs handed over to alfak, there is no diploid. The diploid sensitivity is only used for B1.
- **Salehi. ** Input of the thesis benchmark (`processed/salehi/alfak_inputs`, read only), use `salehi_input(ends = TRUE)` of `benchmark/paper` to take the first and last two generations, and the setting is the same as the thesis benchmark (beta 5e-5, `min_cn = 0`, n0 1e5, nb 1e7).
- **Development/confirmation division of Salehi**: After A3 is completed, write it into this file before B starts. It is only divided according to the scale of A3 (the number of trajectories and processing state of each cell line), without any fitting results.
- **The division of Salehi (11-19 14:39 is written, B has no results yet).** A3: 277 track, SA609 135 (unprocessed 93, processed 42), SA906 49, SA535 39 (24/15), SA532 28, SA1035 20 (10/10), SA039 6.
  - **Develop**: SA609 and SA039, a total of 141. There are processed and untreated, PDX, and p53 wild cell lines.
  - **confirmed**: SA906, SA532, SA535, SA1035, a total of 136. Including p53 knockout cell lines, untreated PDX, and two treated PDX.
  - B is a diagnosis. All cell lines run, and the report is divided into two groups.

## Sting settings

- **NUMBAT cancer type**, with `validation/sparse_joint/real_cohort.R`:
  - The splitting rate is unknown. Take 0.02–1/day three rates (center 0.141), use `fit_sparse_joint_rates`;
  - Beta 5e-5, `min_cn` = min(1, observed minimum), `max_cn` = observed maximum value + 1;
  - The default value of the rest of the package (balance prior, history is selected by marginal likelihood).
- **Salehi**: `fit_karst()` of the thesis benchmark, write alfak format (minobs 5/10/20).
- Construction: cd342db, without patching.

## Stage A: Data Portrait (Read-Only)

- **A1 Scale and structure.** Each input (after replenishment) report:
  - The number of cells and the proportion of diploids at each time point;
  - The number of karyotypes, the proportion of cells of single cell karyotypes;
  - The number of chromosomes that can change, the average multiple;
  - The proportion of cells covered by the KARST model domain (`diagnostics$domain_coverage` of cd342db, taken from the fitting of B1, supplemented in the report of B);
  - Metadata is only summarized: processing, sampling site, time interval.
- **A2 NUMBAT measurement process.** Take the `joint_post` of the round of convergence of each patient's NUMBAT (the same as the `getCNVmatrix` of PANcanKFLs), report:
  - The number of consensus fragments, the number of chromosomes with consensus fragments (the rest of the chromosomes are all written as 2, which cannot be seen); the number of chromosomes with multiple fragments (arm horizontal changes are combined).
  - p_cnv distribution of cells × fragments: ≥ 0.9 (judged as change), 0.5–0.9 (uncertain, recorded as unchanged), < 0.5 accounted for each.
  - **NUMBAT The leakage rate given by self-after test** = Σ_ { p<0.9 } p_cnv / Σ p_cnv (the proportion of the desired change event is recorded as "unchanged"); **misclassification rate** = Σ_ { p≥0.9 }(1 − p_cnv) / the number of changes.
  - **Reproduction check**: Recalculate the karyotype of each cell according to the rules of `getCNVmatrix` + `NumbatPostProcess` in dev/ and compare it with `karyo_in`. When it is exactly the same, then report the threshold to change to 0.5 the cell ratio of karyotype change after; when it is inconsistent, only the number of the fragment level is reported.
  - The number of diploid cells deleted at each time point (now make up).
- **A3 Salehi. ** The same scale indicator, plus:
  - The number of trajectories and processing status of each cell line;
  - Generation interval;
  - The proportion of suspected WGD cells (cells with an average number of copies ≥ 2.8).
- **Output**: `A/report.md`.

## Stage B: Diagnose KARST on real data (no ground truth)

**B1 Current situation**, all input:
- Stit status (including error category) and time consumption;
- Pearson dispersion of the second time point (definition of `real_cohort.R`, 1 = Poisson);
- **Zero count neighbor check**: The ratio of the number of non-major karyotypes observed at the second time point in the model domain to the expected number of Poisson (expected count) Σ (1 − e ^{−expected});
- Sequencing consistency between different division rates (NUMBAT cancer type).

**B1 Sensitivity**, at the central rate (Salehi uses its default setting). Each pair of fittings compares the observed karyotypes (t0 + t1 count > 0), and reports:
- Spearman of relative_fitness;
- |Δ|The ratio of /√(sd₁² + sd₂²) > 1 (Δ first subtract the average difference between the two on the karyotype of ≥10 cells, because the reference of the two fittings can be different);
- Only look at the same two numbers when majors.

Compare the fitting pair:
- Beta ×1/4, ×4 and ×1;
- `initial_state = "free"` and the default balance;
- Diploid "as is" (deleted) and "replenishment", only NUMBAT cancer type.

**B2 Salehi：**
- **(a) The log score of subsequent transmission.** According to the process of `validation/sparse_joint/salehi_horizon/forecast_score.R`, call it as it is, and only fit the cd342db of the replacement wheel:
  - Predict the relative "persistence" log score gain per cell, stratified by the number of days (≤15, 16–30, 31–60, >60);
  - The proportion of subsequent cells falling in the landscape (coverage).
- **(b) Predict the coverage of the interval.** Only use minobs 5, ≤60 days of follow-up transmission:
  - Independently draw the 20 group fitness from mean ± sd of landscape, predict with ODE of `alfakR::predict_evo`, and then make multiple samples according to the number of cells transmitted to obtain the 95% prediction interval of each karyotype frequency;
  - For the karyotype of the observed or predicted frequency ≥ 1/ cell number in the landscape, the proportion of the observed frequency in the interval is statistical.
  - This item ignores the correlation between fitness and is for reference only.
- **(c) The consistency of the parallel spectrum. ** The same cell line, the same processing state, and the trajectory of input transmission does not overlap are compared. On the karyotype observed in both summary, calculate z = (Δ − average Δ)/√(sd₁² + sd₂²), report |z| > The ratio of 1.96.

**B3 NUMBAT Cancer type:**
- **(a) Cross-patient prediction (leave one).** Within the cancer type (GBM, Ovarian, HNSC; Melanoma Only one qualified patient, no one):
  - Use the supplementary input of other patients to fit the cohort (`fit_sparse_joint_cohort`, sharing = "partial", the rest default, center rate);
  - Share landscape (`predict(..., sample = NULL)`) to score the karyotype of the patient;
  - On the karyotype with the total number of patients ≥ 3, calculate the Spearman of the observed logarithm ratio r = log((y₁+0.5)/N₁) − log((y₀+0.5)/N₀);
  - Reference: relative_fitness and r of the same patient's self-fitting Spearman (in the sample, upper limit);
  - Cross-patient mean and self-help method 95% interval (re-draw for patients).
- **(b) The two halves are consistent.** There are datasets of ≥200 cells at both time points (NUMBAT and Salehi). According to the practice of `real_cohort.R`, the cells are randomly divided into two halves, which are fitted respectively, and reported:
  - Spearman；
  - The ratio of the difference in the reported 95% range ("within_reported");
  - 10+, 2–9 and 1 cells are divided into three groups.

## The reading of B (written in advance)

B only makes a diagnosis and does not judge whether to pass or not. If each of the following is satisfied, it will be marked as "working on real data":

| Number | Limit | Mark the conditions |
|---|---|---|
| L1 | Failed to fit | Failure rate of any data group > 5% |
| L2 | Observation model (NUMBAT) | Satisfy any item: diploid sensitivity Spearman median < 0.9;|Δ|/sd > 1's ratio medion > 0.2; the medon of the ratio of zero-counted neighbors is outside [0.5, 2]; A2's median leakage rate > 0.1 |
| L3 | The interval is not enough in real data. | Satisfy one of the items: two half-consistent 10+ group within_reported median < 0.90; Salehi parallel spectrum |z| > The ratio of 1.96 > 0.10; B2 (b) covers < 0.85 |
| L4 | β or history Sensitive | Between β ×1/4 and ×4, or between free and balance, Spearman medion < 0.9 |
| L5 | Far-distance prediction | Salehi In the stratification of >15 day, the gain of relative persistence is not greater than 0 (the interval includes 0 or negative); or the median of subsequent coverage < 0.7 |
| L6 | Excessive discrete (drifting or building groups) | The second time point Pearson median dispersion > 2 (Salehi or NUMBAT). This is the examination of "drift evidence": only by marking here can the drift item be reconsidered. |
| L7 | Cross-patient information | Leave the mean value of Spearman > 0 and the interval does not include 0: support D2; otherwise D2 has no basis |
| L8 | WGD | Any Salehi cell line suspected WGD cell ratio > 0.1 |
| L9 | The data is too little. | Report only: dataset of cells with time point < 30 |

B's report (`B/report.md`) lists each piece of evidence and mark, sorted by impact, **then stop**.

## Stop rules

- Stop and report when the construction fails and the reason is unknown, or the task of an array > 5% fails and is not the cost of the method itself (for example, the memory can be made up).
- When the dataset of double failure exceeds 2, the report will be stopped.
- The reading method will not be changed after this document is written; if it needs to be corrected, write it in the "Correction" section at the end of the article, indicating the time and reason.

# Stage C–E (User 2026-11-20 00:29 EST after confirmation: "Proceed according to your suggestions")

This section is written by 2026-11-20 00:35 EST, before any fitting and scoring of C–E. Don't change it after that; write "correct" at the end of the text if it needs to be corrected.

## Scope

- **Do:** D4 (interval), O (excessive discrete likelihood), D3 (WGD).
- **Don't do:**
  - D1: User 2026-11-20 decides that the karyotype of KARST default input is correct and does not model for a certain copy number software.
  - D2: L7 is not marked.
- **D5 will not do it for the time being, it is up to the user to decide.** The fit of B was checked before writing the scheme:
  - 24 of SA609, there is no shared karyotype between the two generations, the nearest major median 11 – 13 step;
  - In the successfully fitting dataset, the nearest major median 3–5 step of extraterritorial cells (the 10%–90% cent of SA609 is 3–5).
  - Expanding only one layer of neighbors (distance from 2) basically cannot save these cells, so there is no local model domain modification method to try.
- **Version:** The patch is based on cd342db, placed in `dev/patches/`, and built into a separate library under HPC `karst_dev/lib/`. The bag itself is not changed.
- **The rest of the rules are the same as before:**
  - Don't commit;
  - HPC uses xxlarge, with no upper limit;
  - Small QOS, 3 days for extra time monitoring;
  - Patient data is only summarized;
  - When the submitted tasks are running, do not change the scripts they use.

## Data division of labor (follow A–B)

- **Used for development:** Salehi development team (SA609, SA039), Ovarian.
- **Only for final judgment:** Salehi confirmation group (SA906, SA532, SA535, SA1035), GBM.
- **Verification:** HNSC, Melanoma PatientB.
- **Simulation:** The dev division of developing GRF is for development; GRF, RMF, NK, e1–e3 are reserved for judgment only.

## C: Simulation matching with Salehi (C2)

- **Purpose:** Provide the ground truth in the case of Salehi, which is used for O, D3, D4.
- ** Simulator: ** dev ABM (`dev/abm/abm_dev.cpp`); WGD use `abm_wgd.cpp` in the case. GRF landscape, wavelength 0.8 and 1.2, 6 landscape each.
- **Design:**
  1. Starting from the diploid, a variety of populations have been obtained through a period of pre-emollation;
  2. After that, every 15 is passed on once every day, and it is diluted to the bottleneck B;
  3. Sample n₀, n₁ cells in two generations, with intervals of 15, 30, 45, 60 days;
  4. The real frequency of the subsequent transmission is kept for remote testing.
- **Can be adjusted:** ABM's missegregation rate, bottleneck B, pre-evolmentation duration, and WGD's gain g. Up to two rounds of grids for each situation.
- **Acceptance of three situations** (The medion of the simulated dataset should fall within the interval):

  | Circumstances | Match | The proportion of the final generation of single cell karyotype | Model domain coverage (worst time point, cd342db base fitting) | Second time point Pearson dispersion |
  |---|---|---|---|---|
  | H | SA609 | [0.34, 1.0] | [0.10, 0.40] | [0.86, 2.5] |
  | M | Confirmation group | [0.10, 0.50] | [0.55, 0.92] | [2.0, 6.0] |

  - **W (WGD, corresponding to SA906a):** The median of the cell ratio of the first time point 4 cell is [0.02, 0.5], and the dataset of ≥ 25% increases the proportion of 4 between the two time points ≥ 0.1.
  - **The adjustment order of W is set in advance.** (The lesson of R10): First g = 0.005, then g = 0; ω = 1e-4 unchanged.
- **Still unqualified after two rounds:** Stop and report. The criteria that depend on the situation are not automatically judged as failed.

## D and E: Candidate and Determination

### O: Overly discrete likelihood (patch `O_nb1_est.patch`, only used for two time points)

**Method:** Two steps.
1. Do base fitting first. Calculate the Pearson dispersion D₅ of the second time point on the model domain state with the expected count ≥ 5.
2. Take φ̂ = max(0, D₅ − 1); when there are less than 3 available states, φ̂ = 0.
3. Use NB1 (variance μ (1 + φ ̂)) to reimplie the count of the second time point, and multiply the post-test information by 1/ (1 + φ ̂), which is the same as R1.

φ ̂ = 0 is the same as base bit by bit. There are no adjustable parameters.

**Differences from R1:** φ is estimated by data, not by passage records. Therefore, on the data with a large bottleneck and close to Poisson, it will automatically return to the base.

**All need to be satisfied to pass:**
- **O-1 invariant difference (e group):**
  - e1 24 grid ≥ 18 RMSE ratio of d0–d2 (O/base) ≤ 1.03;
  - The medion of each distance ≤ 1.02;
  - e2, e3 The median of each distance ≤ 1.03;
  - Develop the reserved part of GRF and RMF, and the median of each distance is ≤ 1.02.
- **O-2 false positive and efficacy (e3, e1, algorithm and clarification 2):**
  - After the merger of bottleneck 200,|ρ|The ratio of /s > 4.5 is not higher than base;
  - 5% efficacy under false positive threshold ≥ base − 0.02.
- **O-3 C2 ground truth:** Case H and M, RMSE of d0 – d1 is the median ≤ 1.00.
- **O-4 real data, parallel spectrum (Salehi confirmation group):**
  - The upgrade of Spearman is ≥ 0.03, and the self-service method is used for the lineage, and the interval does not include 0;
  - Use the model sd's |z| > The proportion of 1.96 decreased ≥ 0.05.
- **O-5 real data, follow-up transmission (Salehi confirmation group, ≤ 60 days):** The pairing difference of each cell gain relative to base is ≥ −0.05.
- **O-6 GBM two halves:** The consistent proportion of the group of cells using the model sd and 10+ is not lower than that of base 0.02.

### D3: WGD (patch `D3_wgd.patch`, that is, R10_wgd is changed to cd342db, the content remains unchanged)

By all need to be satisfied, the definition of W1–W3 is the same as `dev/phase3/r10_spec.md`, ω ∈ { 1e-4, 1e-3 } must be satisfied:
- **W1: ** C2 On the case W, the score type of the average number of copies ≥ 3, and the median of the RMSE ratio is ≤ 0.85.
- **W2:** Development GRF (dev division) without WGD, the RMSE ratio median of d0–d2 ≤ 1.01; the H and M situations of C2 ≤ 1.01.
- **W3: ** SA906a eligible ends trajectory, the paired average of the logarithm score per cell (`ll_fc_e2`) ≥ base. Use cd342db for base.

### D4: Interval (only calculated after fitting, do not change the likelihood)

**Question:** In the current form, deficit 0.6 > 1/1.96, 95% interval must contain 0 in construction, so there is no information.

**Develop** (Only develop the dev division of GRF and Salehi development group):
1. First, describe the error structure: the accuracy of the symbol follows |Reckon| / How does the model sd change, and the distribution of the ratio between the ground truth and the estimate.
2. Choose one of the following three forms:
   - F1: existing form, re-imposed constant;
   - F2: Retain the multiplication form of symbols, that is |rel| That item is only widened in the direction away from 0, and the upper and lower sides are calibrated separately;
   - F3: conformal by category, that is, q_c × √(model sd² + floor²(1 + shell)²), the category is the same as clarification 5.
3. **Selection rules:** In meeting the "development GRF each type of combined coverage ≥ 0.95, and Salehi development group parallel spectrum |z| > In the form of the ratio of 1.96 ≤ 0.07, take the one with the highest proportion of 0 in the karyotype of the Salehi development group "≥ 10 cells.

**Decide** (Comment only once):
- **D4-1 simulation coverage:** Leave GRF and RMF, each category of observation class combined coverage ≥ 0.93, unobserved d1, d2 ≥ 0.90. e1–e3 is also established. NK only reports, and it is required not to be lower than the existing constant 0.02 or more.
- **D4-2 Parallel Spectrum:** Salehi Confirmation Group |z| > The ratio of 1.96 is ≤ 0.10.
- **D4-3 two halves:** The group of GBM and Ovarian 10+ cells, the proportion of falling into the interval is ≥ 0.90.
- **D4-4 has information:**
  - Salehi In the confirmation group and GBM, the ratio of ≥ 10 cells in the karyotype interval does not contain 0, and the median is ≥ 0.20;
  - In the simulation, the interval does not include the karyotype of 0, and the correct proportion of the symbol is ≥ 0.95.
- **Report only:** Frequency prediction interval (the sampling error of the starting point is also passed down). It is the prediction of alfakR, not the output of KARST.

**Combination:** If O is passed, the selected form of D4 re-re-represents the constant in the same step on the fitting of O, and then judge again with the same standard.

### Stop rules

- The construction failed and the reason is unknown;
- The task of an array > 5% failed, and it is not a resource problem;
- C2 failed the two rounds of acceptance;
- The rules do not cover the situation.

Stop and report when you encounter the above situation. After all the judgments, write `CE/report.md`, stop and wait for the user to decide whether to enter the package.

## Clarify C1: The specific definition of the three forms of D4

Written in 2026-11-20 00:43 EST. Before any D4 calculation of any reserved data (remining GRF, RMF, NK, e1–e3, Salehi confirmation group, GBM). Previously, the error structure was only seen in the dev division of the development of GRF: measured by the model sd,|Reckon| / Model sd symbol correctness rate 0.93–0.97 when 2–4, 0.98–0.99 when 4–8; in |z| > On the karyotype of 2, the median ratio of the ground truth to the estimate is 1.05–1.27.

**Sign**
- z = Estimate / Model sd.
- u = √(model sd² + (0.009 · splitting rate · (1 + shell))²).
- **Category c:** Observed, total count < 5; Observed, ≥ 5; Unobserved, distance 1; Unobserved, distance 2. The inspection of real data only uses the observed karyotype.
- **|z| b: ** [0, 1], (1, 2], (2, 4], (4, 8 ], > 8. Files with less than 200 karyotypes in the development data are included in the next file.
- All quantials are weighted in the category (F2 is in the category × file), and the weight of each dataset is the same.

**Three forms**
- **F1: ** Existing form. Use `dev_calib_fit` (`dev/R/calibration.R`) to re-retype (floor, deficit) on the development of the karyotype, and multiply the unobserved deficit by 1.1/0.6. The interval is ± 1.96 sd.
- **F2: ** By category × |z| It is divided into gears and calibrates to both sides of 0 and deviation 0 respectively.
  - Half width on the side of 0 = q_t · u, q_t = max(0, − error · sign (estimated)) / 97.5% part of u;
  - The half-width of the side deviating from 0 = q_a · u, q_a = max(0, error · sign (estimated)) / 97.5% digit of u.
- **F3: ** Symmetry by category conformal, half width = q_c · u, q_c = |Error| The 95% decile of / u.

**z of parallel spectrum:** When F2 is asymmetrical, each estimate takes the half-width of the side of the other estimate, and then divides it by 1.96 as sd, and substitutes the z formula of L3.

**Choice:** Choose according to the rules of PLAN. The threshold "development GRF each type of combined coverage ≥ 0.95" is the coverage calculated on the development data. It is allowed to increase the qualibits of F2 and F3 from 0.975 and 0.95 to the maximum 0.98 and 0.96 to reach this threshold and take the minimum value that can be achieved.

**O has been suspended** (See `CE/o_stop.md`), so the "combination" item is not applicable for the time being.

## User decision 1 (written in 2026-11-20 01:15 EST, after D4 selection result, before any reserve evaluation)

User confirmation ("Proceed according to your suggestions"), the content is as follows:
- **D4 Relax the selection threshold:** Develop GRF and change each type of coverage from ≥ 0.95 to ≥ 0.945. The quinquine search takes the minimum value that can be reached according to the same threshold. The parallel spectrum ≤ 0.07 remains unchanged, and the criteria for determining the data D4-1 to D4-4 remain unchanged, and only one evaluation is made.
  - According to the new threshold, F1 (d2 0.939) and F3 (spectrum 0.081) are still not qualified, so only F2 is evaluated.
  - This is a change after seeing the development results. It is up to the user to decide, and the report is true.
- **O' is not fixed first: ** First, use the simulated missegregation rate β_sim to reimulate H (5e-4) and M (1.5e-4) of C2, and see whether base is "worse than the predicted 0" on H because of β setting error, and then decide whether to do O′.

## User-determined 2 (written in 2026-11-20 01:25 EST)

User: "The karyotype fitness landscape is definitely not like RMF. So you don't have to do RMF. "
- After that, all evaluations will no longer use RMF. All standards that are written "leave GRF and RMF" only look at GRF. NK will not be affected.
- The existing judgments have only been reviewed by GRF: R3, R9 in stage 2, R8(a), R8(b) in stage 3, and F2 in D4, each of which has unsatisfied standards on GRF (or GRF and group e), so the judgment remains unchanged after removing RMF.
