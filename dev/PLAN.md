# Automated development runs — preregistered criteria and decision rules

Written 2026-11-19 at 02:36 EST before any diagnostic or scoring run. The user approved automatic execution of stages 0–3 at about 02:30 EST on 2026-11-19. Keep intermediate work uncommitted, use the xxlarge HPC queue without a cap, and work under `dev/` in the repository root.

Source: `doc/literature/karst_limitations_review.html` (candidate R1–R10, diagnosis D1–D6).

**rules**
- The standard in this document is written before seeing the corresponding results, and will not be modified afterwards. If it is found that a certain standard itself is unreasonable, write it truthfully in the report, do not change the standard, treat it as "unpassed" and stop and report.
- "Unevaluable" (missing data, missing baseline, unable to calculate) is treated as "unpassed".
- The package itself (`R/`, `src/`, `tests/`, default value) is not changed; the model modification is placed in the form of a patch on `dev/patches/`, set on the baseline b319cfd, and built into a separate library.
- The conclusion is at most "recommended to adopt (with optional parameters, unchanged by default)" and not ported into the package.
- Clarification (written before scoring): In the automatic execution scheme, D4 was originally written as "calculated discreteness after fitting at the true rate". Because each non-major karyotype has two latent variables corresponding to two counts, the fitting value is almost saturated, and the residual dispersion will be underestimated. Therefore, the real expectation obtained by D4 is changed to the same window to repeat ABM (see below). The threshold value remains unchanged.

## General definition

- **Baseline**: karst b319cfd (the package code is the same as 2c60af1), without patching, it is recorded as `base`.
- **e Group**: e1 inheritance culture (288 dataset), e2 clone replacement, e3 neutral culture, e4 true missegregation rate 4×/16×. The fit takes the first and last two time points (`ends`). Enter only read from HPC backup directory `alfak2_results_backup_2026-11-17`.
- **Square**: Follow the definition of `validation/sparse_joint/beta_choice/analyse_series.R` (e1 is 24 grid: bottleneck × interval × time points × number of cells).
- **Distance**: L1 distance to the main karyotype is 0, 1, 2 (there are also 3, 4 in the distant study).
- **Mark**: `stt_score_predictions()`, the ground truth is the net growth rate (`sm_true_net_rate()`) at the true rate.
- **Coverage standard (L4 general, hereinafter referred to as "general coverage standard")**: nominal 95% interval. Category: observation and cell <5; observation and cell ≥5; unobserved distance 1; unobserved distance 2. Each non-pressure grid (category × situation × wavelength or family × design) covers ≥0.90, and each category of merger covers 0.93–0.97, the median width ≤ the current 1.25 times, at least the dataset of 90% itself covers ≥0.85. The pressure grid refers to the situation after 1080 days and e4.

## Stage 0: Diagnosis

**D6+D4 Process Noise Research** (Copy the ABM of the e group, add the passage record, `dev/abm/`)
- Neutral part: constant fitness 0.9, β = 0, starting 2e6 cells are divided equally to 10 different karyotypes; bottleneck 200 / 2000 / 20000; running 60 days and 360 days; each combination 40 repetitions. F = Var(p_T)/[p₀(1−p₀)] (cross-repetition) of each karyotype, n is the number of generations, and the single generation constant c_B = B·[1 − (1−F)^(1/n)]. C = the median of the three bottlenecks c_B, which is fixed for R1 to use.
  - **Rules G0**: c is not in [0.5, 4] → Stop and report.
- Passage record: For each dataset of e1–e4, use the same seed replay window to record the number of survivors of each generation between the first and last time points; check that the time point population obtained from the replay is consistent with the real frequency of the dataset (inconsistent → stop and report).
- landscape Part: e1 of 12 landscape × 3 A bottleneck × 2 Interval, each window 30 A repetition, from the same t₀ The population starts and takes the first 4 And the first 8 A time point. The process of each karyotype F_k = Var_rep(p)/[m(1−m)], m For the repeated average; n₁ Count the dispersion of cells D_k = 1 + (n₁−1)F_k.
  - **Rule G1**: When the bottleneck 200, n₁ = 1000, the median ≥1.5 → R1 of the rare karyotype (m < 1% and n₁·m ≥ 0.5) D_k enters stage 1; otherwise, skip R1.
  - **Rule G2**: The median >2 of the rare karyotype F_k / F_pred (calculated by c and generation records) → marked "jackpot excessive", allowing R5 to be used as a backup for R1.

**D3** The dataset of 200 cells in e1 is based on ×1 and ×4. Data item = −Σ log Poisson (y | Expected) (two time points), the rest = objective − data item. Report the share of the two parts of gain4 by grid. Only report, don't act.

**D2** Develop the sorting upper limit of GRF landscape (dev division) distance 3–4: use Monte Carlo to estimate the covariance function of the GRF family (according to L2 distance) at each wavelength, with the real logarithm fitness of the base fit domain karyotype as the condition, and the GP austrior mean value of the distance 3–4 to the Spearman karyotype.
  - **rules**: KARST in λ = 0.4 and 0.8 distance 3–4 Spearman are ≥ the upper limit 0.8 → R3 does not evaluate the sorting, only the deviation and RMSE; otherwise the sorting standard of R3 is distance 3–4 Spearman merge upgrade ≥0.05 and landscape bootstrap 95% interval does not include 0.

**D5** 10 datasets before the development set: the non-major karyotype latent variable sd ratio of tmbstan (NUTS, super parameter fixed at ψ ̂) and Laplace. Only report; indicate that Laplace is one of the reasons for insufficient coverage when the median ratio is <0.8.

**D1** In dev, RMF and integer grid point NK (K = 2) two types of landscape (hash-determined independent noise, 22 chromosome), each 6 landscape × develop benchmark 8 situation, and do base fitting.
  - **rules**: The n_major medan of each family, the median of the cell ratio in the domain, and the median of the number of different karyotypes are all within the 10–90% quantial range of the GRF development set; otherwise, the parameters are adjusted once, it still does not match → stop the report.

## Stage 1: Observation Model

**R1** (NB1, second time point, φ_i = (N₁−1)·F·(1−p ̂ _i), F = 1 − Π _k(1 − c/B_k), B_k is the number of survivals of each generation between the first and last time points, p̂ _i is the observation frequency of the second time point; when the transmission is not recorded, it is the same as base bit by bit, confirmed by unit test)
- Sfitting: The ends of e1–e3 are in ×1 and ×4; e4 is in ×1 and ×4; base corresponds to fit under the same construction.
- **All need to be satisfied to pass**:
  1. e3: |ρ|The karyotype ratio of /s_model > 4.5 does not increase in any grid in 24 grid, and the grid of the bottleneck 200 is at least halved after the grid is merged.
  2. e1: RMSE of R1/base is compared with ≥18 grid ≤1.03 in 24 grid at each distance, medon ≤1.02; e2 median ≤1.03.
  3. The test efficacy of e1 at the effect 0.05 (the false positive threshold of 5% on e3 by each method) does not exceed 0.02.
  4. In the grid of the medan φ ≥ 1, the proportion of the dataset of gain4 > 0 is at least halved, and there is no grid increase. (Pre-recorded forecast: φ < 0.2's grid remains unchanged.)
  5. After refitting the calibration constant with the development of GRF, the 95% of e1–e3 covers each distance ≥0.95.
- **Make a strategic decision**: Pass → It is recommended to adopt optional parameters. Do not pass and G2 mark → run R5 (the standard is the same). Unpassed and not marked → R1 line ends.

**R2**
- (i) Hyperparameter uncertainty: J · V (ψ ̂) · J ′, J is obtained from the finite difference of the inner number of ψ, and V is the inverse of Laplace objective to Hessian of ψ.
- (Iii) Missegregation rate mixture: β ∈ 5e-5 × { 1, 4, 16 }, logarithm is equivalent; the point estimate takes the lowest rate (consistent with `fit_sparse_joint_rates()`), and the variance takes the mixed variance.
- Data: Develop and reserve GRF, e1–e4 ends, ALFA-K mismatch simulation (w2/w4/w8 ends), D1 of RMF.
- **Retain the rules**: After each item is added separately and refit the calibration constant according to the development of GRF, it meets the general coverage standard, and the median width decreases than base (the same re-re-rescription constant) ≥5% or base is not satisfied but the item is satisfied.

**R4** (observation kernel for misclassification, known ε)
- Data: cloud_level misclassification simulation (ε takes the simulation value), clean development simulation (ε = 0.5%), ALFA-K w2 ABM (ε = 0.5%).
- **All need to be satisfied through**: The error ratio of the relative base (balance) on the misclassification simulation is at the distance 0–2 ≤0.85, and the accuracy of the single copy direction at the distance from 1 ≥0.55; the clean development simulation error ratio ≤1.02; ALFA-K w2 ABM landscape r median ≥0.73.

## Stage 2: Distant Forecast

**R3** (Shell aggregation likelihood) and **R9** (attenuation of regression mean + connection function, only used with R3)
- First, adjust the development of GRF, and leave GRF and RMF only once for evaluation.
- **All need to be satisfied through**: When λ = 0.4 and 0.8, the average error (deviation) of 3 and 4 decreases to ≥40% (the baseline at the distance of 4 is 0.123, 0.071); RMSE of any (λ, distance) grid away from 0–4 is not more than base than 0.02; each grid covers ≥0.90; RMF is also valid; the sorting standard is according to D2 rules.
- R9 also needs: 3–4 Spearman merged and upgraded ≥0.05 and the interval does not include 0, GRF and RMSE on the plus family.

## Stage 3

**R5** (Random rare karyotype cloud): If it is not run as a backup, it is recommended to use the five standards of R1 relative to R1 (R1 is not passed relative base), which is only recommended when the standard 1 or 4 is better and there is no failure. The young cloud part also needs: the log2 (selection/ground truth) medion of step 0 is in ±0.5, the ratio within 4 times ≥0.93, e1–e3 zero assume that the result remains unchanged.

**R6**
- β Prior (and R1 Share; R1 If you don't pass, and base Share): e1–e3 By means of ×1 As the center, logarithm sd = log 4 The prior passes of step 2 Standard (24 In the grid ≥18 Ge is in 1.03 Within, the median ≤1.02, e2/e3 Median ≤1.03); e4 Use the prior that contains the ground truth, the distance 1 of RMSE Than the medion <1.
- Dose priority: leave GRF each grid RMSE ratio change ≤ +0.01, Spearman change ≥ −0.02, and the κ interval of ≥90% dataset contains 0; distance 3–4 Spearman on the fraction landscape constructed with another source ≥0.10, bootstrap interval does not include 0, cover ≥0.90. The required published score sheet is not available → cannot be evaluated.

**R7** (history anchored by inheritance record): ALFA-K ABM primary inheritance dataset landscape r median ≥0.75 and cross-verification ≥0.66; patient_regrowth s0020/s0200 informs N_b the distance of 1–2 skill is higher than base ≥0.05, and the main karyotype loss ≤0.02 is observed; development situation error ratio ≤1.02.

**R8**
- According to the dataset parameters bootstrap (refitting of each dataset 50 times, 2 rounds of fixed points): meet the general coverage standard on each 48 dataset of GRF and RMF developed, and the 1.25 times of the median width ≤ base.
- Cross-family conformal (GRF, RMF, NK, leave one family): meet the general coverage standard on the reserved family.

**R10**
- WGD: On ABM with WGD, the error of doubling the karyotype and its neighbors ≤ base 0.85; ABM ≤1.01 without WGD; SA906 WGD trajectory of each cell horizon log score is not lower than base.
- Segment fitness: Salehi PDX The log score per cell of ≥2/3 in the discontinued branch is better than the constant landscape; the ABM error ratio of the switching landscape is ≤0.9. The required processing schedule is not available → cannot be evaluated.

## When to stop and ask the user

The construction failed and the reason was unknown; the task of an array exceeding 5% failed (NODE_FAIL was rearranged by Slurm itself, not counted); G0 triggered; a certain standard is unreasonable; the rule is not covered.

## Clarify 2 (write 2026-11-19 02:55 EST, before any R1 results come out)

Calculate the details and write them according to the reading that is closest to the original text:
- **Grid and ratio (standard 2)**: Same as step 2 (`beta_choice/analyse_series.R`). e1's grid = bottleneck × interval × number of cells × time points (24 grid); RMSE ratio of each dataset on d0, d1, d2 (R1/base); take the median of each grid; a grid" within 1.03Z" refers to the largest grid median the three distances ≤1.03; "median ≤1.02" refers to the median of the 24 grid at each distance distance ≤1.02. e2 and e3: The median ≤1.03 of the ratio of the dataset on each distance.
- **Standard 1**: Each grid combines all the scoring types of all the datasets in the grid and calculates |ρ|The ratio of /s_model > 4.5; R1 ≤ base is "not elevated" (no tolerance). After the 8 grid of the bottleneck 200 is merged, R1 ≤ 0.5 × base.
- **Standard 3**: The threshold of each method z* = the grid `sm_z_grid` makes e3 merge zero hypothetical karyotype (stratum all, kind null) the minimum z of the false positive ratio ≤0.05; the effect = e1 merger (stratum all, kind effect_0.05) exceeds the threshold at z* and the ratio of the correct direction. R1 ≥ base − 0.02.
- **Standard 4**: gain4 = objective(×1) − objective(×4) (e1 ground truth is ×1, gain4 > 0 is too high β). Φ = (N₁−1)·F of each dataset; φ of the grid = the median of the dataset φ in the grid.
- **Standard 5**: Each method uses the fitting on the development GRF (dev division, scoreboard dataset) according to the Gaussian likelihood of `calibration_fit.R` (floor, deficit), and the deficit of the unobserved karyotype is deficit = deficit × 1.1/0.6; R1 fits on the development GRF with the passage record of the development benchmark (replay). THE RE-SIDATED CONSTANT IS USED FOR ×1 FITING OF e1, e2 AND e3: EACH Dataset COVERAGE OF EACH DISTANCE IS AVERAGE, AND e1, e2 AND e3 ARE PASSED IN d0, d1 AND d2 ARE ALL ≥0.95, RESPECTIVELY.
- **The "middle width" of R2**: The median of the interval width of the scoring core type 95%, and each dataset is sand.

## Clarify 3 (write before any results scheduled for 2026-11-19 03:09 EST, R4, R2)

- **R4 misclassification simulation**: All datasets of `call1` / `call2` in the three groups of `diverse`, `diverse2` and `paper3` of cloud_level (a total of 108), R4 takes the real `call_error` of each dataset. "Error ratio ≤0.85" refers to the mean of the RMSE ratio of R4/base on each distance (d0, d1, d2) on the dataset ≤0.85; "single copy directional accuracy rate" takes the number of bits in the dataset of d1 with the scoring index `edge_sign_accuracy`.
- **R4 Clean Development Simulation**: Develop the dev division core dataset of GRF, ε = 0.005, each RMSE at a distance of R4/base is the median ≤1.02.
- **General coverage standard of R2 and R8** Use `dev/R/calibration.R` to calculate (each dataset is averaged in the category first, and then averaged to the dataset); "pressure grid" is to develop the stress situation of GRF and e4.

## Clarify 4 (write before any fitting scheduled for 2026-11-19 03:36 EST, R7)

- **The realization of R7**: balance prior of the first time point history is fixed as the population age in the record (the number of days from the establishment to the first point in time, the upper limit is 3000 days), and is no longer selected by the marginal likelihood in the candidate. Reason: Unbiased bottleneck does not change the average proportion of clouds (Simons 2014), so in the average sense, clouds have been accumulating since the establishment of the population. The age of each episode: development GRF, e1, e3, e4 and patient_regrowth are 1440 days, e2 is the starting point of the window (240 or 480 days), ALFA-K ABM is the number of days at the first time point (less than one interval).
- **The judgment of R7**: ALFA-K ABM one-time transmission (w2_ends) middle r median ≥0.75, cross-verification of the ground truth of r (`r_heldout_true`) median ≥0.66; s0020, s0200 scene of patient_regrowth, 1, 2 in the scene are higher than base ≥0.05Z, the skill of ≥5 in the cell karyotype in 0 decreases ≤0.02; GRF core situation of each distance RMSE is compared to the med digit ≤1.02.

## Clarify 5 (write before any calculation scheduled for 2026-11-19 03:37 EST, R8)

- **R8 (b) cross-family conformal**: The family is GRF (develop benchmark dev + heldout scoreboard), RMF, NK, all of which are fit with base. Fraction s = |Prediction − ground truth| / model_sd (score type, distance 0–2). Category: Observation <5, Observation ≥5, Unobserved d1, Unobserved d2. When leaving a family, take the 95% quantale of s by category on the other two families (the weight of each dataset is equal in each category), and the larger one of the two families is taken as q_c; the interval is predicted ± q_c · model_sd. The three families take turns to reserve, and each time they must meet the general coverage standard (grid = category × situation, GRF then × wavelength) on the reserved family, and the median width ≤ the 1.25 time when the family uses the existing constant (0.009, 0.6, 1.1). You have to be satisfied three times to pass.
- **R8 (a) by dataset parameters bootstrap**: The simulator is dev ABM, landscape takes the fitting results (the birth rate of the posterior mean in the domain, and the trend is the trend), starting from the fitting abundance of the first time point (take the 2e6 of the development benchmark for the population scale, according to the record, and sample according to the recorded n0, n1, dt; each dataset 50 is simulated and refitted to obtain the experience distribution of error / model_sdZ, and take the 95% quant by category as the q_c of the dataset; the second round uses the sd after the first round of calibration to generate ground truth dispersion (infixed point). Evaluated on the 48 core dataset (each landscape 4 case) of GRF and the 48 dataset of RMF.

## Time correction (2026-11-19 08:26 EST)

This document and clarification 2–5 The writing time originally marked is an estimate and inaccurate. It has been changed to the actual writing time according to the session record: this document 02:45 → 02:36, clarify 2 04:05 → 02:55, clarify 3 05:05 → 03:09, clarify 4 06:30 → 03:36, clarify 5 06:45 → 03:37. Only the time has been changed, and the standard content has not been changed. Checked according to the HPC operation record (`results/jobs.tsv`), the priority relationship of each clarification annotation is still valid:
- Clarify 2 is written before any R1 results come out: R1's e-group fits 02:51 submission, develops GRF's R1 fits 03:00 submits.
- Clarify 3 written before any results of R4 and R2 come out: R4 03:20 submitted; R2 (i) 03:05 submitted, there was no result at that time.
- Clarify 4 before any fit of R7: R7 03:37 submitted.
- Clarify 5 before any calculation written in R8: R8 (a) 03:45 submitted; R8 (b) scoring script 03:38 is written before running.

