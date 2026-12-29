# Pre-fitting pretreatment v5: Only look at the high-frequency karyotype, and use the growth of its neighbors to set a lower limit for the missegregation rate.

**Write down:** 2026-11-20, before any v5 calculation.

**User confirmation:** 2026-11-20 about 19:55. Original words: "High-frequency threshold to take 10 cells, it's okay. Only do the lower limit correction: only adjust up, cap 10 times, do not give some estimates. Agree. Step 1, 2 automatically finish; step 2 pass, continue to do 3, 4, if you don't pass, stop and report. OK. Confirm"

**Prerequisite (user):**
- Sampling and drifting are both small disturbances.
- The upper limit of the missegregation rate 1e-2 also cannot explain the changes. It is regarded as a highly credible real change (choice) and is no longer regarded as noise.
- The sudden large change between two time points corresponds to the selection; the majority of stable high-frequency karyotypes indicate that the fitness is stable.
- Use the observation of the one-step neighbor of the high-frequency karyotype to correct the missegregation rate. Borrowing the threshold of alfak minobs has different functions.

**Don't do:**
- Don't change the KARST package, don't commit.
- Do not generate simulations and do not move the task of another session.
- Leave the landscape (seed 98000) that does not need to be sealed.

## Data

- **Simulation:** The simulation of v3 takes the version (`variant = none`) that is not injected in the v4 screening record, with a total of 1632 datasets.

  | Collect | True missegregation rate | Number of datasets |
  |---|---|---|
  | e1、e2、e3 | 5e-5（×1） | 288、192、288 |
  | e4 | 2e-4 (×4), 8e-4 (×16) | Each 144 |
  | C2 | 1.5e-4 (×3), 5e-4 (×10), 1.5e-3 (×30), each with bottlenecks 300, 3000 | Each 96 |

  - Each time point 300 or 1000 cells.
  - Only use the first and last time points.
- **The version injected with noise** (dm20, reg10): Only report, do not enter the standard.
- **Divided into half:** Follow the `v4_half()` of v4, develop half of the selected version, and confirm half of the judgment.
- **Real data:**
  - Salehi: 155 track, the first and last generation, ρ = 1 sub-split/day.
  - NUMBAT: 41, ρ = 0.141, only report summary.

## Definition

**High-frequency karyotype:** At least one time point ≥ 10 cells.

**Significant changes:**
- Follow the envelope test `env_analyse()`. The missegregation rate cannot be explained by taking any value in [5e-5, 1e-2], and |z| > 3.
- Take the symbol of z in the direction.

**Refer to the karyotype:** The high-frequency karyotype used to set the lower limit.
- The high-frequency karyotype that is not falling is counted.
- "Decline" is tested in two proportions, regardless of the mismatch: z = (p₁ − p₀) / √(p ̄ (1 − p̄)(1/n₀ + 1/n₁)), z < −1.96 is descent.
- There is no need for envelope descent test. After a long time, the upper missegregation rate is expected to leave almost all cells, and the test does not detect the power.

**Neighbor Cloud:**
- A karyotype with a reference karyotype L1 distance of 1, and it is < 10 cells at both points in time.
- Karyotypes with a distance of 1 from any non-referenced high-frequency karyotypes (those that fall) are not counted, so as to avoid their inflow and mixing.
- Two versions, choose in the middle of the development:
  - **a: ** Remove the neighbors who are judged to be significantly elevated (which may be selected and more suitable than the parent type);
  - **b: ** On the basis of a, remove the 2 neighbors with the largest total number of cells (the sum of the two time points).

**Number of inflow routes:**
- Referring to the karyotype P, the expected number of cells to produce a one-step neighbor in each division is about β · G_P.
- G_P = Σ_i c_i · (1 + 1 [c_i ≥ 2]): It is always feasible to add one; subtract one requires c_i ≥ 2.
- It is not deducted according to the upper limit of the number of copies, so G_P is large and the lower limit is conservative.
- Ḡ is the weighted average of G_P with reference to the karyotype, and the weight is x₀/n₀ + x₁/n₁.

**Lower limit:**
- r_t = Number of neighboring cloud cells ÷ Refer to the number of karyotype cells, at the time point t.
- Point value: β_pt = (r₁ − r₀) / (ρ · Ḡ · Δt).
- Derivation: When the neighbor is not more adapted than the reference karyotype on average, dr/dt ≤ ρβ Ḡ. ρ is the upper limit of the splitting rate, and the value is the same as the screening of v3 and v4 (simulation and Salehi are 1, NUMBAT are 0.141).
- Trust the lower bound L: p_t ~ Beta(neighbor cloud + 0.5, reference + 0.5), r_t = p_t/(1 − p_t), draw 4000 times, take the 5% quantiment of (r₁ − r₀)/(ρ Ḡ Δt). The seed is determined by the name of the dataset.
- There is no reference karyotype, or the neighboring cloud is 0 at both points in time: L = NA, not triggered.

**Missegregation rate of triggering and using:**
- Trigger: L > 5e-5.
- The missegregation rate used β_used = min(5e-4, max(5e-5, L)): only upward adjustment, capped at 10 times.

## Step 1: Inspection prerequisites (report only, HPC is counted)

1. **Neutral e3:** The proportion of high-frequency karyotypes judged to be significant changes is separated by bottlenecks (200, 2000, 20000) and the number of cells.
   - ≤ 5% calculates that "noise is a small disturbance" is established.
   - At the same time, report at least one ratio for each dataset.
2. **Selective simulation (e1, e2, e4, C2): ** The ratio of the direction consistent with the true fitness in the high-frequency karyotype that is judged to be a significant change.
   - Consistent: rising and real net growth rate higher than the sample average (weighted by the total number of cells at two time points); or falling and lower than the sample average.
   - Ground truth: e use `sm_true_net_rate()`, C2 use `c2_true_rate()`.
   - Expectation ≥ 90%.
3. **Salehi Parallel Spectrum:**
   - Trajectory pair: the same cell line, the two ends are the same, and the samples do not overlap, which is the same as v4.
   - Both trajectories are judged to be the same high-frequency karyotype with significant changes, and the proportion of the same direction. ≥ 75% is supported, close to 50% is not supported.
   - At the same time, it is reported that one is judged to be significant, and the other is also high-frequency but not significant.
4. **Report only:** In the simulation, the true splitting rate of the reference karyotype is higher than the ratio of ρ = 1. When it is higher than ρ, the lower limit will be high.

## Step 2: Lower limit of missegregation rate (counted on HPC, local evaluation)

**Standard (no injection simulation):**

| Standard | Demand |
|---|---|
| Effective | L Datasets that exceed the true missegregation rate ≤ 5% (all), and in each set ≤ 10% |
| Useful | In the dataset of true missegregation rate ≥ 4 times the default value (e4 two gears, C2 5e-4 and 1.5e-3), triggered ≥ 20% |

- Each set: e1, e2, e3, e4×4, e4×16, and 6 settings of C2, a total of 11.
- **Half of the development:** a and b are both evaluated. When both pass, take the high "useful" ratio; take b when the same. None of them passed, step 2 failed, stop and report.
- **Confirm half:** The selected version must pass the same standard before entering the steps 3, 4.
- **Report only:**
  - The version that injects noise;
  - Trigger rate according to interval, bottleneck and cell number;
  - The number of triggers of Salehi, NUMBAT and the distribution of L (NUMBAT only summarizes).

## Step 3: Fit (HPC, confirm the triggered and non-injected dataset in half)

**SIT:**
- T0：β = 5e-5。
- T3：β = β_used。
- Library karst_v4, not given to `noise_phi`, which is the same as 1.1.3. The setting is the same as the `fit_task.R` of v4.
- v4 The existing T0 fit is used directly, and the missing one is made up.

**Error ratio:** The average distance from 0, 1, 2 to RMSE_T3 / RMSE_T0.

**Standard:**
- (i) Triggered dataset with a higher true missegregation rate than the default value: the median error ratio ≤ 0.95, and the upper limit of 95% of bootstrap (2000 times) according to landscape whole group < 1.
- (Ii) Dataset triggered and the true missegregation rate equal to the default value: the median error ratio ≤ 1.02. If it is less than 10, it will only be reported and replaced by the effective standard of step 2.
- The dataset triggered in the middle of the development is also fit, and only report.

## Step 4: Salehi (HPC, triggered trajectory)

**Sitting and prediction:**
- T0 and T3 fit, and the setting is the same as the `salehi_fit.R` of v4.
- Subsequent transmission forecast (≤ 60 days). The missegregation rate for prediction is both fixed as 5e-5, and only the β for comparison, avoiding the known prediction discrete effect (`beta/decomp`).
- T3J: T3 fit, according to β_used forecast, only report.

**Standard:**
- Confirmation group (SA906, SA532, SA535, SA1035): log score gain per cell ≥ 0, and the lower limit of 95% of bootstrap according to the trajectory > −0.1.
- When the trajectory triggered by the confirmation group is less than the 10 bar, it is only reported and not judged.
- The development team only reports.

## Output

- Code: `dev/realdata/noise/R/anchor.R`, `dev/realdata/noise/v5/`.
- Result: HPC `results/realdata/noise/v5/`, the local copy is in `dev/results/realdata/noise/v5/`.
- Report: `dev/realdata/noise/report_v5.md`.
