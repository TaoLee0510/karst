# Noise evaluation before fitting: appearance diversification speed and addable noise rate

User 2026-11-20 (after 10:41) confirmed that the two plans were done at the same time. Specific decision: The physiological upper limit β_hi has no ready-made literature, which is determined by N0 to check the literature, show it to the user first, and continue N1–N3 after confirmation.

This document was written in 2026-11-20 10:52 EST, before any analysis. It will not be changed after that; if it needs to be corrected, write it in the "Correction" section at the end of the article, indicating the time and reason.

## User's idea (original meaning)

Add a pre-processing before KARST processing data: judge the degree of discreteness from the given data, integrate the degree of change between the time point interval and the karyotype, and measure the drift and selection.

- There is a physiological limit to the missegregation rate: the number of chromosomes is fixed, and cells cannot have a high missegregation rate.
- Evaluate the dispersion of data with a missegregation rate close to the physiological upper limit.
- If the dispersion difference of karyotypes between finite points in time still cannot be explained under such a high missegregation rate, the data is likely to be affected by a lot of noise. There are two aspects of noise: drifting and sampling.
- At this time, a parameter can be added, and the missegregation rate can be added, which together affect the trajectory of the karyotype.

## The choice of practice

You don't have to estimate it. The β study has shown that the likelihood of the two time points is almost flat on β, and β cannot be determined.

Instead, the "optorative diversification speed" r ̂ (each chromosome copies each split) directly from the data, compared with the physiological upper limit β_hi:
- r ̂ ≤ β_hi: It can be explained by the mismatch within the physiological range;
- r ̂ > β_hi: Marked as "noise-dominated".

The addable noise rate ν ̂ = r ̂ − β, where β is the missegregation rate for the model, and the default is 5e-5.

## N0 constant number (stop after this step is completed and confirm with the user)

- **β_hi: ** Check the missegregation rate measured by human cells in the literature, including:
  - Near-diploid stabilized cell line, CIN cancer cell line, organ-like;
  - Tumors inferred from the diversity of single-cell karyotypes and PDX;
  - The upper limit of proliferation can be maintained.
- The unit is unified as "each chromosome copies each time split", and the original meaning, conversion and source of each number are written.
- **The upper limit inside the model (for reference):** ln2 ÷ Number of chromosome copies. Beyond it, a karyotype can no longer sustain itself by faithful division. When 60 copies, it is about 1.2e-2; when ×256, the position of alfak format conversion failure is similar to this.
- **Result:** Write into `n0_beta_hi.md`, stop, and wait for the user to confirm β_hi.

## N1 evaluation amount (only input data, no fitting required)

The interval for each adjacent time point (t0, t1):

- **Sampling:** t0 sample Good–Turing unseen part u = number of karyotypes that only appear once ÷ t0 number of cells, upper limit 0.5.
- **Diversification:**
  - In the cells of n_new = t1, the proportion of karyotypes is not in the t0 sample;
  - Report separately according to the distance from the nearest karyotype of the t0 sample 1, 2, ≥ 3.
- **Number of splits:** D = interval × splitting rate.
  - Simulate the real value (e group, C2 is 1);
  - Salehi uses the setting of KARST in the thesis benchmark (1/ days), and reports the sensitivity of 0.141/ world;
  - NUMBAT use 0.141/ days.
- **Epitable velocity:** Under the neutral mismatch model, the probability that the karyotype of a lineage remains unchanged in D division is about exp(−C ̄ r D), and C̄ is the average total number of copies of t0 cells. After deducting the sampling part:

  r̂ = −ln[(1 − n_new) / (1 − u)] / (C̄ · D)

  n_new ≤ u r ̂ = 0.
- **Noise mark:** r ̂ > β_hi is noise-led, ν ̂ = r ̂ − β.
- **The lower limit of drift:** Use the temporal method (Waples 1989's F_c):
  - Take the karyotype at both time points. After deducting the variance of two samples from F_c, the effective bottleneck of each inheritance N ̂ _e = algebra ÷ F_c is obtained;
  - There is no difference between drift and choice at two time points, so this is only the lower limit.

## N2 is verified on the simulation (existing e1–e4, C2, no new simulation)

Only when you are satisfied can you pass:
- **Accurate:** r ̂ The dataset within the true missegregation rate 2 times ≥ 70%. e group each grid, C2 each setting is reported separately, and it is determined to merge all.
- **Monotonous:** THE Median OF r ̂ INCREASES WITH THE REAL MISALISE RATE (e1 ×1 < e4 ×4 < e4 ×16; C2 ×3 < ×10 < ×30).
- **Don't mark by mistake:** The ground truth of the simulation is lower than β_hi, and the noise-dominated dataset ≤ 10%.
- **Drifting:** On the neutral set e3, N ̂ _e falls within the real bottleneck 3 times ≥ 70%.

Separate report: The difference between the number of parent cells 200 and 1000.

## N3 Test on Salehi (no new fitting or new prediction required)

- Each trajectory uses r ̂ calculated by its own two input time points as the predicted missegregation rate, and the nearest logarithm is taken on the existing prediction grid (fitting ×1, predicting ×1/4–×256) in the split study.
- **By must meet at the same time:**
  - Confirm that the gain of the group relative to ×1 ≥ 0.23 (only half of the gain 0.45 is left when predicting the missegregation rate), and the interval does not include 0 (clustering bootstrap by trajectory, 2000 times);
  - Development group gain ≥ 0;
  - r ̂ of parallel spectrum (defined as B) ≥ 70% with a difference of no more than 2 times.
- There is no need to follow up the transfer of reference in this step. Only through can r ̂ measure the real thing.
- NUMBAT, GBM only report r ̂, u and N ̂ _e.

## N4 (Only after N2 and N3 are approved, write a separate plan for the user to confirm)

Put ν into the model, there are two ways to put it:
- **Contrast:** ν and β are completely added and used together everywhere. This is equivalent to increasing β, and the results have indicated that it will not work.
- **Candidate:** ν is only added to the side of the diffusion to the neighbor (including the forecast), and does not enter the outflow term that will in turn change the adaptation estimate. Based on the split study: the diffusion of the height prediction is beneficial, but the height-fitting β is not.

## rules

- The code is in `dev/realdata/noise/`, do not commit; do not change the package. N1–N3 only reads existing data and results.
- N0 then stop and wait for users; N3 then stop to write a report and wait for users.

## Pre-explained restrictions

- **β and ν are the same thing in the transfer term.** Separate them, completely relying on the assumption that "β does not exceed the physiological upper limit". Therefore, the meaning of ν ̂ is "apfront diversification beyond the upper limit", which is not a direct measurement of drift.
- ** The selection will make r̂ deviate from the true missegregation rate: ** Negative selection makes the new karyotype disappear, making r̂ low; positive selection makes the new clone amplification, making r̂ high. N2 Check this on the selective simulation.
- **D depends on the splitting rate:** The splitting rate of Salehi is unknown, and r ̂ is inversely proportional to it, so 1/ days and 0.141/ days are reported.
- **Sampling correction has a great impact:** Salehi The unseen partial medion of the parent sample 0.37, and the sampling correction has a great impact on r ̂.

## Correct
- **2026-11-20 11:40 EST: ** User confirmation β_hi = 1×10 −² ("Confirm β_hi = 1×10 −², start N1 – N3 "). See `n0_beta_hi.md` according to it.
- **2026-11-20 11:40 EST (refine definition, before calculating any r ̂):**
  1. **Input:** N2 uses β to study the input of the same two time points (e group takes the first and last two time points, C2 takes its two time points), and N3 uses the first and last two transmissions of the Salehi track. Report the results of each segment at adjacent time points in addition.
  2. **Saturation:** When n_new = 1, r ̂ = ∞ is counted as noise-dominated, and it is also counted as not within 2 times.
  3. **Drift F_c:**
     - **Category: ** The karyotypes of ≥ 5 cells in t0 are each of the same category, and the remaining karyotypes in t0 are combined into one category; t1 only the cells that have appeared in t0 are counted.
     - **Formula:** F_c = Σ (x − y)² / ((x + y) /2 − xy) ÷ (Number of categories − 1) (Nei–Tajima).
     - **Effective bottleneck:** The cells are haploid sampling, so N ̂ _e (each generation) = P ÷ (F_c − 1/S0 − 1/S1); when the denominator ≤ 0, N ̂ _e = ∞.
     - **P, S0, S1: ** P is the number of generations between two time points; S0 and S1 are the number of cells participating in the calculation.
  4. **The number of generations and the real bottleneck:**
     - e group: Use the transmission replay (`phase0/process_noise/replay`) of phase 0 to take the number of transmissions in the interval, and the real bottleneck takes the harmonization average of the number of surviving cells after each transmission.
     - C2: Once every 15 day, the bottleneck is the set value B.
     - Salehi: Take the difference between the two time-point labels for the number of generations.
  5. **The parallel genealogy is consistent:** Both are r ̂ = 0 as consistent, and only one is 0 as inconsistent.
  6. **N3 Grid:** The grid of N3 contains ×256. When fitting ×1, all trajectories have the prediction of ×256.
