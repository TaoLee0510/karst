# Pre-fitting pretreatment v4: sensitive priority noise screening, and two treatments when there is noise

User 2026-11-20 confirms: "Confirm, all according to your suggestions". Four specific points have been confirmed:
- **The noise item of the scheme 2:** Add to the variance of the count (negative binomial), not to the missegregation rate.
- **The abnormality of the film (like selection):** Still follow the normal process.
- **Four numbers for judgment: ** 1.02, 0.02, 0.95, −0.1.
- **Simulation data:** Using the simulation of v3, it is divided into two halves: development and confirmation, and no longer generates new.

User's explanation of the purpose:
- This step evaluates whether the input data has strong noise interference. The test force is given priority, and false positives are acceptable.
- When it is judged that there is noise, help KARST find a suitable treatment, not the default missegregation rate of the hard card.

This document was written in 2026-11-20 16:05 EST, before any v4 calculation. Don't change it after that; if you need to correct it, write it in the "Correction" section at the end of the text.

## Step 1: Screening

**Input:** At the first and last two time points of each dataset, ρ takes 1 splits every day. NUMBAT Follows N1's 0.141, only report.

**Method:**
- ENCLUSE, z, Moran ' s I use `R/envelope.R`, the code is not changed.
- New `R/envelope_v4.R`, calculate the abnormality separately for each β on the grid (13 values, 5e-5 to 1e-2, that is, `env_betas`):
  - The expected frequency q (β) and variance terms are the same as `env_analyse()`;
  - The karyotype that has never been seen is also added 3/n0;
  - Rise, fall, z,|z| > 3, the definition of excess is the same as the envelope, but the q of this β is used, and the maximum and minimum across β are not taken.
- "There is an abnormality" under a certain β, which refers to the abnormal karyotype ≥ 3 and the excess ≥ 0.05 (the same envelope).

**Four categories (judged in order):**

| Classification | Condition | Whereabouts |
|---|---|---|
| Like choice | The envelope is judged to be selection (abnormal and Moran p < 0.05) | Normal process (T0) |
| Noise | The envelope is judged to be sampling or undetermined, that is, the upper limit of the envelope cannot be explained, and it cannot be tested. | T1, T2 |
| Need higher β | The envelope is judged to be no_anomaly, but there is an abnormality under β = 5e-5 | Only report T1 |
| Normal | The rest | T0 |

**β ̂ (for T1):**
- Noise class: β with the least number of abnormal karyotypes, take the smaller one at the same time.
- Higher β class is required: the smallest β without anomalies; when there are anomalies, the smallest number of abnormal karyotypes is also taken.

**φ ̂ (for T2):**
- φ ̂ = max(1, the mean value of the envelope z ² of the testable karyotype).
- z and "testable" take the output of `env_analyse()`, and the z in the envelope is 0.

## Step 2: Three types of fitting

| Name | Set up | Which datasets are used? |
|---|---|---|
| T0 | β = 5e-5 (current situation) | Noise class, need higher β class |
| T1 (SCHEME 1) | β = β̂ | Noise class; need higher β class only report |
| T2 (SCHEME 2) | β = 5e-5, the count of the second time point is negative binary, variance μ · φ ̂ | Noise class |

**Other settings:**
- There are two time points (first and last), and other parameters are the original fit of each episode:
  - e group: birth_rate 1, copy number 1–8;
  - C2: Copy the number 1 to the maximum value of the simulation;
  - Salehi: The setting of the thesis benchmark.
- Add the injected dataset and fit the injected count, which is exactly the same as the screening (saved during screening).

**Library:** `karst_v4`, based on 1.1.3 (6ae2a24), add two patches:
- `patches/R1_nb1_drift.patch`: It has been checked and can be used directly on 6ae2a24;
- `patches/V4_noise_phi.patch`: `fit_sparse_joint(noise_phi = φ)`, all states nb_phi = φ − 1; φ = 1 or Poisson when not given.

**Check (stop if there is inconsistency):**
- When `noise_phi` is not given, `karst_v4` is the same as `karst_6ae2a24`;
- `noise_phi = 1` is also the same bit by bit;
- Check at least 2 datasets on e group and C2.

## Step 3: Simulation Evaluation (Simulation of v3)

**Data:**
- e1–e4 and C2, each time point 300 and 1000 cells.
- Three types of injection: no injection, independent over-discrete of φ = 20, and regional sampling of σ = 1.0.
  - Seeds and v3 (`seed_of(dataset_id, variant)`);
  - e2 and e4 were not injected, but they will be made up this time.

**Divided in half (fixed before any fitting):**
- **e Group:**
  - Development: nz_L01, L02, L05, L07, L08, L10;
  - Confirmation: nz_L03, L04, L06, L09, L11, L12;
  - Each wavelength category 1 or 2 per half mile, ×4 (odd) and ×16 (even) of e4 are 3 each.
- **C2：**
  - Development: nz_c2_L01–L03, L07–L09;
  - Confirmation: nz_c2_L04–L06, L10–L12;
  - Each half-wavelength 0.8 and 1.2 each 3.
- **Half of the development is only used to run through and correct errors, without tuning any parameters.** The judgment only depends on half of the confirmation, and only one evaluation.

**Indicators:**
- The ground truth and scoring node are the same as the automatic running stage:
  - The nodes generated by e group with `sm_true_net_rate` and v3;
  - C2 uses `c2_true_rate`, `stt_scoring_nodes` (seeds are dataset seeds);
  - Use `stt_score_predictions` for scoring.
- **Error ratio:**
  - Each dataset and each distance d0, d1, d2 is RMSE_T / RMSE_T0, and the three are equal.
  - This is equal to the ratio of "the ratio of RMSE relative to all predicted 0", because the denominator of the same dataset is the same.
- **False selection (e3):** d0 – d2 in the node,|Predict the relative fitness| > 1.96 × predict the ratio of sd, one value for each dataset.

## Step 4: Salehi (and NUMBAT screening)

**Data:**
- 155 has a follow-up Salehi trajectory (`beta/decomp/tasks/fit_ext.tsv`), two time points (ends).
- NUMBAT 41 datasets are only for screening and reporting.

**Stating and predicting:**
- The noise trajectory is `karst_v4` to fit T0, T1, T2, write it in alfak format (minobs 10) according to the thesis benchmark, and then use `forecast_score.R` (no change) to score:
  - Predicted missegregation rate 5e-5 (×1), nb 1e7;
  - Joint support for the communion of the three;
  - Only look at the follow-up transmission of ≤ 60 days, and take `ll_fc_s_e2`.
- Group: Development Group SA609, SA039, Confirmation Group SA906, SA532, SA535, SA1035.
- Cluster bootstrap by trajectory, 2000 times.

## Pre-determined judgment (confirm half; each processing is judged separately)

| Standard | Object | Demand |
|---|---|---|
| Security 1 | e1, e2, e4, C2 that are not injected and marked as noise | The median of error ratio T/T0 ≤ 1.02 |
| Security 2 | e3 that is not injected and marked as noise | The average value of the false selection ratio, T is higher than T0, not more than 0.02 |
| Useful | There are injections (φ = 20 or σ = 1.0), marked as noise, all five sets | The medan error ratio is ≤ 0.95, and the upper limit of the 95% interval of bootstrap (2000 times) according to landscape cluster < 1 |
| Real data | Salehi The confirmation group is marked as the trajectory of noise, and each follow-up transmission | Log score gain (T − T0) average value ≥ 0, and the lower limit of 95% interval > −0.1 |

**Choice:**
- Only if all four articles are passed can it be passed.
- When both pass, take the smaller median of "useful"; when only one passes, use it.
- When all of them are passed, the screening is only used as a data quality report, and KARST remains the default.
- The development team (Salehi) only checks the direction.

**Report only:**
- The proportion of each type: by set, injection, number of cells, bottleneck;
- φ ̂ Compared with the injected φ;
- T1 that requires a higher β class: the real β in C2 is higher than the default setting;
- Develop half of the results;
- Classification of NUMBAT;
- Whether the parallel genealogy is consistent.

## Scale and order

1. Screening: local or HPC, a few minutes.
2. Patch, build, check.
3. First, test the timing on the half-developed 1 landscape.
4. Develop half of the whole, and fix the mistake.
5. Confirm that half of it is finished at once.
6. Salehi runs at the same time as half of the confirmation.

Estimated: about 2700 datasets marked as noise × 3 types of fit, plus a higher β class, about 8–9 thousand fits; one fit for each task.

## rules

- The code is in `dev/realdata/noise/v4/` and `dev/realdata/noise/R/envelope_v4.R`, and the result is in `results/realdata/noise/v4/`, no commit, no package change.
- HPC: xxlarge, application ≤ 12 hours; overtime monitoring for small, 3 days; additional parameters are separated by colons.
- Landscape (seed 98000) that does not need to be sealed.
- After writing `report_v4.md`, stop and wait for the user.

## Stop rules

- The patch check is inconsistent;
- The script failed and the reason is unknown;
- The task of an array > 5% failed, and it is not a resource problem;
- The rules do not cover the situation.

## Correct
- **2026-11-20 16:24 EST: Add a stable φ ̂ as an additional candidate T2r (user confirms "add a stable φ ̂ as an additional candidate").**
  - **Time:** Before any T2 / T2r fitting. At that time, there was only a consistent check one by one.
  - **Reason:** After screening, it was found that the original definition of φ ̂ (the mean value of z ² outside the envelope) was dominated by a few karyotypes that deviated greatly:
    - When injecting φ = 20, the median is about 100, and the maximum is about 68;
    - The median 26–56 when not injected;
    - Salehi noise class median 47, maximum 3735.
    - Such φ ̂ will make the second time point almost ineffective.
  - **Settings of T2r:** β = 5e-5, `noise_phi` = φ ̂ _r; the rest is the same as T2.
  - **Definition of φ ̂ _r:**
    - Under β ̂ (noise class: β with the least number of abnormal karyotypes), calculate the complete symbol z for each testable karyotype:
      - z = (y1 − n1 q̃) / sqrt(n1 q̃ (1 − q̃) + n1² v)；
      - Q̃ = q(β ̂), the karyotype that did not appear at the first point in time plus 3/n0; the variance term is the same as `env_by_beta()`;
      - 0 is not built into the envelope.
    - "Testable": y1 ≥ 5, or the first time point has appeared and n1 q ≥ 5.
    - φ ̂ _r = max(1, median(z ²) / 0.4549), where 0.4549 is the median of the square distribution of the degree of freedom 1.
    - When there are less than 5 testable karyotypes, φ̂ _r = 1 (at this time T2r is the same as T0).
  - **Judge:** T2r uses the same four standards. Among the three candidates (T1, T2, T2r), all four passed have the smallest "useful" medion.
  - **Risk:** The number of candidates changed from two to three, and the chances of passing by chance increased slightly. It is indicated in the report.
  - **Scale:** The simulation increases the fit of about 2739, and Salehi increases 67 times.
