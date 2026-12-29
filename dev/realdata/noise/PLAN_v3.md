# Pre-fitting preprocessing v3: The revised standard is re-tested on the new simulation data

User 2026-11-20 (after 13:03) confirmed: "Confirm, all according to your suggestions". This includes:
- e group and C2 each 12 new landscape;
- At the same time, check the two activation thresholds of 300 and 500, and take the smaller one that can pass;
- Do not use the sealed landscape (seed 98000).

This document is written in 2026-11-20 13:06 EST, before generating any new data. Don't change it after that; if you need to correct it, write it in the "Correction" section at the end of the text.

## The immutable part

- The method is exactly the same as `PLAN_v2.md` and `R/envelope.R`, and the code is not changed: envelope β ∈[5e-5, 1e-2], z, Moran ' s I, determine the threshold (abnormal karyotype type ≥ 3, excess ≥ 0.05, edge ≥ 10, p < 0.05Z, p ≥ ≥ 0.20 and abnormal ≥ 5 for sampling).
- Enter the first and last two time points of each dataset, ρ = 1/ days.
- The injected noise is the same as v2: independent and over-discrete φ = 5, 20; sampling by region σ = 0.5, 1.0.

## New simulation data

The generation code is not changed (`validation/sparse_joint/multi_timepoint`, `series_methods`, `dev/realdata/CE/c2_sim.R`), only the landscape, seed, the number of cells at each point in time and the output directory are changed.

**e Group:**
- 12 new landscape: `nz_L01` – `nz_L12`, seed base 101000 (checked but not used); wavelength category is the same as the original (0.4, 0.8, 1.2, 1.6 each 3).
- The design of the four sets is the same as the original:
  - e1: Select, transmission bottleneck 200 / 2000 / 20000, interval 6 / 60 days, 4 or 8 time points;
  - e2: Clone replacement, starting from the 240 or 480 day, with an interval of 120 days, bottleneck 20000 / 2000;
  - e3: neutral, the same design as e1;
  - e4: The true missegregation rate is 4 times (odd landscape) or 16 times (even) of the default value.
- 200, 300, 500, 1000 cells were selected from the same simulation group at each time point. It turns out that there are only 200 and 1000.
- A total of e1 576, e2 384, e3 576, e4 576 datasets.

**C2：**
- 12 new landscape: `nz_c2_L01` – `nz_c2_L12`, seed base 102000; wavelength 0.8, 1.2 each 6, the same as the original.
- 6 settings are the same as the original (β_sim 1.5e-4, 5e-4, 1.5e-3 × bottleneck 300, 3000).
- 300, 500, 1000 cells (originally 300 and 450) are extracted at two time points, with an interval of 15 / 30 / 45 / 60 days.
- A total of 864 datasets.

**Test run first:** First, run all the steps and time on the 1 landscape, and then submit all of them.

## Standard (only look at the dataset of T that both time points have reached the threshold; T = 300 and 500 are judged separately)

| Number | Standard |
|---|---|
| 1 | Neutral data without drifting (e3, bottleneck 20000, no injection): judged to be sampling dominant ≤ 10% |
| 2 | The order of drift (e3, no injection): the ratio judged to be sampling-dominated is in the bottleneck 200 > 2000 > 20000, and the difference between 200 and 20000 ≥ 0.30 |
| 3 | Selective simulation (e1, e2, e4, C2, no injection, combined): judged to be sampling-dominated ≤ 10% |
| 4 | Efficacy (e3, bottleneck 20000, plus independent over-discrete φ = 20): judged to be sampling-dominated ≥ 70% |

**How to choose the threshold:**
- When T = 300, all four are satisfied, and the activation threshold is set to 300;
- Otherwise, T = 500 is satisfied and set to 500;
- I'm not satisfied and I won't pass.

**Report only:**
- Regional sampling (σ = 0.5, 1.0) is judged as the ratio of selection and sampling under each bottleneck;
- The determination distribution of 200 cells;
- The result of φ = 5;
- The result of e1, C2 plus injection noise;
- C2 Separate results of each setting.

**The object of injecting noise:** e3 all four types; e1 and C2 plus φ = 20, σ = 1.0.

## The Day After

- **Pass:** On the Salehi and NUMBAT datasets that both time points have reached the threshold, report whether the distribution is consistent with the parallel spectrum; and then write the P5 scheme separately (externally estimated φ + negative binary).
- **Don't pass:** Write a report and stop.

## rules

- The code and results are in `dev/realdata/noise/v3/`, `results/realdata/noise/v3/`, no commit; no change of package.
- HPC: xxlarge, overtime monitoring for small QOS, 3 days; additional parameters are separated by colons.
- After writing `report_v3.md`, stop and wait for the user.

## Stop rules

- The generated or analyzed script failed, and the reason is unknown;
- The task of an array > 5% failed, and it is not a resource problem;
- The rules do not cover the situation.

## Correct
- **2026-11-20 13:07 EST (before generating any data): the seed base number is changed to 111000 (e group) and 112000 (C2).**
  - Reason: 101000 and 102000 written above are not unused, `validation/sparse_joint/cloud_level/setup.R` uses 101000–103000 (and 104000). My previous check command was reported an error due to the wildcard of zsh. In fact, it was not executed, but it was checked.
  - After re-checking, the seed bases used in the repository are 61000, 63000, 64000, 71000, 82000, 93000 – 99000, 100000, 101000 – 104000, 110000 – 129000 did not appear.
  - Derived seeds (landscape_seed × 1000 + ..., then × 10 + ...) are in the range of integers and do not overlap with other cardinal derivatives.
