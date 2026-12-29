# Pre-fitting pretreatment v7: Redo the test of v6 on a new and aligned simulation

**Write down:** 2026-11-20, before generating any v7 data.

**User confirmation:** 2026-11-20 about 21:45, "confirm, execute". Four confirmed items:
1. The number of cells is the combination of 5 species in the core situation of its own benchmark 8;
2. The three designs of selection, clone replacement and neutral are all run on ×1, ×4 and ×16, and each landscape runs three missegregation rates, and the same is true for C2;
3. C2 uses `dev/abm/abm_c2.cpp`;
4. The judgment number follows v6, step 3 is changed to e set, C2 confirms that half of each must pass; thesis simulation only report; step 0–3 is automatic, pass, continue to do 4, 5, if not pass, stop and report.

**User's requirements:**
- The new data is generated with the current code of 1.1.3.
- e set maintains the original structure and increases the wavelength 0.2.
- The number of cells at each time point is consistent with your own benchmark.
- C2 maintains the structure of Salehi, and the wavelength, number of cells and missegregation rate are aligned with the e set.
- New data is strictly isolated from previous simulations.

**Method:** Exactly the same as v6 (`PLAN_v6.md`): statistics A, B, calibration, 25% prediction quarter, only upward adjustment, cap 10 times, each judgment number. Only the different parts will be written below.

**Don't do it:** Don't change the KARST package and repository code, don't commit.

## Data

### Landscape (e set is shared with C2)

- 20: wavelength 0.2, 0.4, 0.8, 1.2, 1.6, each 4.
- Number `v7_L01` – `v7_L20`, in order of wavelength: 0.2 is L01–L04, 0.4 is L05–L08, and so on.
- Seed 131001–131020 (base number 131000).
- Generation: `set.seed(landscape_seed)`, and then `stt_generate_centroids(rep(2, 22), 10, wavelength)`, which is the same as the original practice of e set and C2. The seeds and wavelengths are the same, and the landscape on both sides is exactly the same.
- **Divided into half:** The 1 and 2 of each wavelength are half developed, and the 3 and 4 are half confirmed.

### Missegregation rate

×1, ×4, ×16, that is, 5e-5, 2e-4, 8e-4. Each landscape runs three types.

### Number of cells (first / second time point)

TAKEN FROM THE 8 CORE SITUATION OF `benchmark/sparse_two_timepoint/config.R`, A TOTAL OF 5 COMBINATIONS: 50 / 50, 200 / 200, 500 / 700, 100 / 3000, 3000 / 100.

### e set

**truth：**
- Each landscape × missegregation rate is one.
- `mt_config(…, "series")`, the missegregation rate is set to the corresponding multiple. Use `stt_generate_truth()` to grow according to the missegregation rate from the 0 day, which is the same as the original e4.

**Three designs (the window function remains unchanged):**

| Design | Window function | Set up | Number of windows |
|---|---|---|---|
| e1 Select | `mt_make_window()` | From the day of 1440, bottleneck 200 / 2000 / 20000, spacing 6 or 60 days | 6 |
| e2 Clone replacement | `sm_make_window()`, set e2 | From the 240 or 480 day, spacing 120 days, bottleneck 2000 / 20000 | 4 |
| e3 Neutral | `sm_make_window()`, set e3 | With e1, all karyotypes split at the same rate from the first point in time. | 6 |

- The window continues to simulate according to the truth's own missegregation rate.
- The window seed follows the original formula of each design, and adds the missegregation rate serial number. × 10⁶, Make the random numbers of the three missegregation rates different from each other.

**Sampling:**
- Each window takes 4 or 8 time points, and only the first one and the last one are used. Interval: e1 / e3 is 18, 42, 180, 420 days, e2 is 360, 840 days.
- The two time points were sampled with `stt_sample_counts()` according to the combination of the number of cells of 5 species, and the seeds were determined by the name of the dataset.
- Number of datasets: (6 + 4 + 6) windows × 2 × 5 × 3 Missegregation rate × 20 landscape = **9600**.

### C2

- Truth: Each landscape × missegregation rate × bottleneck (300, 3000), `c2_simulate()` is called as it is.
  - Starting from the number of bottleneck diploid cells, each 15 day generation, the upper limit between two generations 2e5, first evolve 720 days, copy number 1–8.
  - ABM is `dev/abm/abm_c2.cpp`.
- Sampling: t₀ and t₀ + 15, 30, 45, 60 days, 5 kinds of cell number combination, `stt_sample_counts()`, seeds are determined by the dataset name.
- Number of datasets: 2 × 4 × 5 × 3 × 20 = **2400**.

### Only reported data

Do not enter the judgment, recalculate in v7, and do not read the results of v6:
- The 125 missegregation rate simulation of the thesis (750 dataset, the method is the same as v6);
- Salehi 155 track;
- NUMBAT 42.

## Isolation from past data

1. **Seeds:**
   - The base number 131000 has not been used in the repository and dev code.
   - Used are: 63000, 64000, 71000, 82000 (including 82016–82500), 93000–99000, 101000–103000, 111000, 112000.
   - Sampling seeds are derived from the name of the dataset.
2. **Step 0's inspection:**
   - Read the previous truth file (read-only) to confirm that the seed and centroid matrix of the new landscape are different from it.
   - Scope: the result catalog of this session, the result catalog of another session karst clone, and the `true_landscape` of thesis simulation.
   - If there is any overlap, stop.
3. **Catalogue:**
   - All of them are placed in `results/realdata/noise/v7/`.
   - The v7 script only reads and writes this directory, as well as the original input of the thesis, Salehi, NUMBAT; if the path falls elsewhere, it will report an error.
4. **Non-reuse:** The previous truth, dataset, scoring node, screening record, statistic and fit are not used. T0 fitting also runs again.
5. **Version record:** Each truth file notes the karst version (library karst_6ae2a24, 1.1.3), the local repository commit (942182c; after 1.1.3, the simulation code only changes the comments and leaves the landscape list), and the md5 of the simulated source file used.
6. **Order:** Only half of the calibration needs to be developed, and the half of the confirmation is only evaluated once.

## Step

**Step 0:** Generate truth and datasets, and do isolation checks.

**Step 1:** Calculate S_A, S_B, use `R/cloud_level.R`, ρ = 1 (Salehi 1, NUMBAT 0.141).

**Step 2:** Develop half (6000 datasets, two categories combined).
- A, B choose AUC ≥ 0.80 and higher, take the same A.
- Calibration log₂ S = c + d · log₂(multiple) + ε, requiring the 95% interval of d > 0.

**Step 3:** e set confirmation half (4800), C2 confirmation half (1200) **each must pass**:

| Standard | Demand |
|---|---|
| Wrongly promoted | Real ×1 in β_used ≥ 2 times ≤ 10% |
| Useful | True ≥ ×4 in β_used ≥ 2 times ≥ 50% |
| But the head | β_used > 2 × Ground truth ≤ 5% |

**Report only:**
- e set, C2 separately standardized intercept and slope, and the difference between the two (bootstrap interval, grouped according to landscape);
- Cross-migration: use e set to develop half of the calibration, check C2 to confirm half, and vice versa;
- The proportion of upward adjustment according to the design, number of cells and wavelength;
- Thesis simulation, Salehi, NUMBAT of β_used.

**Step 4:** FIT (HPC), CONFIRM HALF OF THE Dataset OF β_used > 5e-5, T0 TO T6.
- Library karst_6ae2a24.
- The fitting setting of the e set is the same as v4: two time points, birth rate 1, copy number 1–8. C2 and C2 settings of v4.
- Scoring node `stt_scoring_nodes()`. Ground truth: set e uses `sm_true_net_rate()` (e3 is the constant fitness), C2 uses `c2_true_rate()`.
- The standard is the same as v6 (0.95 and the upper limit of the whole group < 1; ×1 is uplevel ≤ 1.02, less than 10 only reported), e set and C2 are calculated separately.

**Step 5:** Salehi, the same as v6: parallel spectrum ≥ 60%; predicted (i) gain ≥ 0, lower limit > −0.1.

## Output

- Code: `dev/realdata/noise/v7/`.
- Result: HPC `results/realdata/noise/v7/`, the local copy is in `dev/results/realdata/noise/v7/`.
- Report: `dev/realdata/noise/report_v7.md`.
