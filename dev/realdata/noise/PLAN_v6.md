# Pre-fitting pretreatment v6: Use the horizontal correction of the missegregation rate of neighboring clouds

**Write down:** 2026-11-20, before any v6 calculation.

**User confirmation:** 2026-11-20 about 20:30, "Confirm, all according to your suggestions".
- Two candidate statistics A and B are selected in the middle of the development;
- The external inspection only simulates the missegregation rate of 125 of the thesis, without adding NK, etc.;
- Salehi forecast standard (i): fit β_used, forecast 5e-5; (ii) report only;
- JUDGMENT NUMBER 0.80, 10%, 50%, 5%, 0.95, 1.02, 60%, 0 / −0.1;
- Step 1–3 automatically. If you pass, continue to do 4, 5. If you don't pass, stop and report.

**Reason:** The lower limit of v5 (`report_v5.md`) is almost not triggered. In the afters, it was seen that the level of the neighbor cloud rose monotonically with the true missegregation rate.
- In the steady state, the neighbor cloud ratio ≈ missegregation rate × number of paths ÷ the fitness disadvantage of each split of the neighbor.
- The disadvantage is unknown and can only be cabribrated on simulation.
- The rules follow v5: only up, cap 10 times.

**Don't do:**
- Don't change the KARST package, don't commit.
- Do not generate new simulations, and do not need to seal the landscape (seed 98000).

## Data

**v3 Simulation:**
- v4 The version that is not injected into the screening record, 1632 dataset.
- Divided into two halves of development and confirmation, using `v4_half()`: half of development and calibration, half of confirmation and inspection.

| Real multiples | The set where it is located |
|---|---|
| ×1 | e1、e2、e3 |
| ×3、×10、×30 | C2 |
| ×4、×16 | e4 |

**Thesis simulation:** `PAPER_DATA/raw/ABM_varyMisseg`, 125, only for inspection.
- Missegregation rate 5e-5, 1e-4, 2e-4, 4e-4, 8e-4 (×1, ×2, ×4, ×8, ×16), each 25; GRF wavelength 0.8.
- Two time points: the window of the thesis benchmark, take the beginning and end of the last 2, 4, 8 sampling time points (`abm_window_times()`) before the 120 day.
- Number of cells:
  - Each time point originally has 1000 cells;
  - Another version of 300 cells: 300 is extracted from 1000 at each time point, and the seed is determined by the name of the dataset.
- A total of 750 datasets.

**Real data:**
- Salehi: 155 has a subsequent transmission trajectory, take the first and the last transmission.
- NUMBAT: 41, only report summary.

## Statistics (two candidates)

**Notating:**
- a, b: the count of two time points;
- Route number G_k = Σ_i c_i · (1 + 1 [c_i ≥ 2]), the same as v5;
- "Adjacent" means that the distance of L1 is 1.

**A (user's original meaning):**
- High-frequency karyotype: at least one time point ≥ 10 cells.
- Neighbor cloud: adjacent to a high-frequency karyotype, the karyotype of cells that are < 10 at both time points, and the removal of the envelope is judged to be significantly increased (`env_analyse()`,|z| > 3 and z > 0).
- Calculation:
  - The number of cells in the neighboring cloud C and the number of cells in the high-frequency karyotype H are the sum of the two time points;
  - Ḡ _A: G of high-frequency karyotype, weighted average according to a + b;
  - **S_A = (C + 0.5) / H / Ḡ_A**。
- When there is no high-frequency karyotype, S_A cannot be counted and is not adjusted.

**B (no threshold):**
- At the same time:
  - Ordered cell pairs with the same karyotype I_t = Σ_k y_k (y_k − 1);
  - Ordered cells with adjacent karyotypes are N_t = Σ_k y_k · Σ_ { j and k adjacent} y_j.
- Ḡ _B: G of all karyotypes, weighted average by a + b.
- **S_B = (N₀ + N₁ + 0.5) / (I₀ + I₁ + 0.5) / Ḡ_B**。

## Step 1: Calculate the statistics (HPC, not fitting)

- Each v3 catalog has one task, and the thesis simulation is divided into 5 tasks, one for Salehi and one for NUMBAT.
- Output: `results/realdata/noise/v6/stats/<tag>.rds`.

## Step 2: Develop half, select the statistics and calibrate (local)

**Distinction threshold:**
- Use S to distinguish the real dataset of ×1 and ≥ ×4, AUC ≥ 0.80.
- A Uncountable datasets are processed according to the minimum value.
- When A and B both pass, take the higher AUC (keep three decimal places for comparison), and take A when they are the same. Stop if you don't pass.

**Calibration:**
- Model: log₂ S = c + d · log₂(real multiple) + ε, ordinary least squares, all datasets that can be calculated by S in the development half. Σ is the residual standard deviation.
- Requires d > 0, and the 95% interval does not include 0. Stop if you are not satisfied.
- Push back, take the conservative 25% prediction quant: x = (log₂ S − c − 0.674σ) / d.
- **β_used = 5e-5 × 2^min(max(x, 0), log₂ 10)**. S_A Uncountable time β_used = 5e-5.
- Only report: the slope of e set and C2 separate fitting.

## Step 3: Inspection (local, not fitting)

Confirm that half (v3) and the thesis simulation must be passed respectively:

| Standard | Demand |
|---|---|
| Wrongly promoted | In the real dataset of ×1, β_used ≥ 2 times the default value ≤ 10% |
| Useful | In the dataset of real ≥ ×4, β_used ≥ 2 times the default value ≥ 50% |
| But the head | In all datasets, β_used > 2 × true missegregation rate ≤ 5% |

- The dataset of the real ×2 in the thesis simulation is only "too much".
- If you don't pass, stop writing the report.
- Only report: the proportion of up-adjustment by set, number of cells and interval; β_used distribution of Salehi and NUMBAT.

## Step 4: fit (HPC)

**Scope:** Confirm half and the dataset of β_used > 5e-5 in the thesis simulation. The non-up-up is the same as T0, which does not fit.

**SIT:**
- T0: β = 5e-5; T6: β = β_used. Library karst_v4, do not give `noise_phi`.
- The setting of v3 is the same as that of `fit_task.R` of v4; v4's existing T0 fitting is directly used.
- Thesis simulation:
  - The fitting settings are the same as the thesis benchmark: `fit_sparse_joint(x, dt, beta)`, and the rest are default;
  - Ground truth: the GRF fitness of the thesis (`grf_fitness()`) multiplied by the mismatched retention factor (`sm_self_factor()`);
  - The scoring node is the same as v4: `stt_scoring_nodes()`.

**Error ratio:** The average distance from 0, 1, 2 to RMSE_T6 / RMSE_T0.

**Standard (two sets are calculated separately):**
- True missegregation rate > ×1 and adjusted: error ratio median ≤ 0.95, 95% upper limit of whole group bootstrap (2000 times) < 1. v3 is grouped according to landscape, and the thesis simulation is grouped according to simulation.
- Real ×1 and adjusted up: the median error ratio ≤ 1.02. Only report when less than 10.

## Step 5: Salehi (HPC)

**Parallel lineage:**
- Trajectory pair: the same cell line, the two ends are the same, and the samples do not overlap, which is the same as v4.
- Among at least one trajectory pair of β_used ≥ 2 times, two ≥ 60% with a difference within 2 times.
- The eligible trajectory pair is less than 10 only report the right time.

**Follow-up generation prediction:**
- Scope: β_used > The trajectory of 5e-5, T0, T6 fit, the setting is the same as the `salehi_fit.R` of v4.
- Subsequent transmission ≤ 60 days, `ll_fc_s_e2`, the common support set of the three practices.
- Standard, use (i) T6 to fit and predict the missegregation rate 5e-5, compare T0: confirm the group (SA906, SA532, SA535, SA1035) per cell gain ≥ 0, and the lower limit of 95% of the group bootstrap according to the trajectory > −0.1.
- It is only reported when the trajectory of the confirmed group that has been adjusted is less than 10.
- (Ii) T6 fit, predict missegregation rate β_used: report only. The development team only reports.

NUMBAT only reports the summary of β_used.

## Output

- Code: `dev/realdata/noise/R/cloud_level.R`, `dev/realdata/noise/v6/`.
- Result: HPC `results/realdata/noise/v6/`, the local copy is in `dev/results/realdata/noise/v6/`.
- Report: `dev/realdata/noise/report_v6.md`.
