# KARST Comprehensive Accuracy Improvement General Scheme (r2): Landscape Estimation Accuracy (Value & Direction) and Forward Prediction Accuracy

- **Version and date**: **r2**, 2026-12-25
- **Pre-order file**: Replace the draft r1 ([PLAN_FORECAST_IMPROVEMENT_20261224.md](PLAN_FORECAST_IMPROVEMENT_20261224.md), kept on the disk without modification); respond item by item and review all blocking items (`C1–C5`), methodological defects (`M1–M5`) and governance problems (`G1–G3`) in the report [REVIEW_PLAN_FORECAST_IMPROVEMENT_20261224.md](REVIEW_PLAN_FORECAST_IMPROVEMENT_20261224.md) independently.
- **State**: **To be approved by Tao. No experimental code was written, no new seeds were generated, no homework was submitted, and no production package was modified. **
- **The scope of release**: Approve this document (subject to SHA-256) ** Only two ultra-light precursor diagnoses of phase 0, stage 1, stage 2A and stage 3 (`M5.0` 12 sets of local product feasibility verification and `M6.1` first-order forward truncation error diagnosis) **. Stage 2B, stage 3 model module main realization (`M1–M7`) and stage 4 must be released after the corresponding gate is approved by Tao separately.

---

## 0. Core issues, baseline facts and research governance red lines

### 0.1 Two-axis coordination principle and responsibilities boundary (repair review item M5)

The complete inference of KARST - the extrapolation chain contains two evaluation axes, which must be ** coordinated with the denominator, but strictly abide by the boundaries of responsibilities**:

1. **Axis I - Landscape self-estimation accuracy (Landscape Fidelity, only evaluate the fitting/inferred landscape estimate itself)**:
   - **Numerical accuracy**: Distance-centered relative fitness `RMSE` (`d0 / d1 / d2`), large-step recovery slope `R-large`, small-step noise ratio `R-small`, 95% interval coverage rate `Cov95`.
   - **Directional accuracy**: global and layered `Spearman` (including extraterritorial observed karyotype `fit$dropped`), 1-step adjacent edge sign accuracy, unobserved right-side error low rate at unilateral observation events, large-step recognition `AUC / Precision / Recall`.
   - **Boundary of responsibilities**: The ** Prediction End Contraction Actuator (Such As F2) For Forward Index Loss Design Is Not Declared As The Axis I Landscape Estimate ** (Because The Contraction Of Any $w_i < 1$ Will Inevitably Lower `R-large` Linearly); The Axis I Specializes In Measuring The Bottom Fitting And Post-Inferential Inference Upgrade (Track 0 And Stage 3 `M1–M7`), And The Node Denoising Performance Of The Prediction End Actitor Is Only Explained In The Mechanism In The Appendix.
2. **Axis II - Forward population distribution prediction accuracy (Forecast Fidelity, 11/26/70 days population evolution extrapolation)**:
   - **Main indicators**: Real group cell-by-cell logarithmism score `log_score` (`LS`, `eps = 0.01`, common support `S_size`);
   - **Non-degradation constraint index**: `fig2d` (moving distance Spearman $\rho$), `W1`, major frequency MAE, major total mass absolute error, `start_share`, `coverage`.

### 0.2 Verified simulation baseline and data status (repair review item C2)

| Project | Existing status and verified value | Source |
|---|---|---|
| **Own Development Set (stage 4 Framework)** | Share 2,828 Set dataset (including default only) KARST Successful fit, stage 1 There is another 142 The set is excluded due to the default fitting failure, and the first line of the report must be disclosed truthfully.): <br>• There is a driver of the main set `pool3` (`iso, chr, ctx` × `lit1, lit2, lit3`): **23 Individual base landscape, 1,502 Case **; <br>• The lowest speed is driven. `r1`: **30 Individual base landscape, 720 Case ** (Side row); <br>• No driver comparison (** It is strictly forbidden to mix the pool. **): Pure Gauss GRF `bg-G` (**9 Individual base landscape **) And mixed GRF `bg-MG` (**12 Individual base landscape **), Amount to **606 Case ** (`lit1–lit3` 246 Case, `r1` 360 Case). <br> has been stored records: `K0`, `N`, `T` (including `fc_targets`), `U2` are all complete; `Am` / `Ad` see Package E. | [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) §1, §2.6, §3.14 |
| **Coupled Development Set (stage C, `l2d_cpl_20261220`)** | Existing **15 old base landscapes (`169001..169015`), a total of 1,980 sets** (rate `lit2`, 5 file coupling `str, m0p50, m0p25, p0p00, p0p25` × with/no event); among them, **180 sets of `hinge twin` are clearly excluded from all main comparisons**, and the effective main set is **1,800 sets**. <br> has stored records: `K0`, `U2`, `U3`, `U4a`, `U4b` and prediction and `T` (including `fc_targets`) under the oracle arm have been stored; **`N`, `default` arm (`beta = 5e-5`) and 10 new base landscapes (900 sets) belong to `Amendment 4` to be run** (this program provides a self-supplenishment mechanism for the subsets required by the stage 1/2A without deadlock). | [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) §1, §3.18 |
| **Predict the gap and the current situation of Reach** | The default arm 12 group `K0 − N` is `−0.05 ~ −0.65 nat/cell`; oracle arm `K0 − N` is `−0.28` (`pool3`) and `−0.42 ~ −0.66` (`stage C`); `T − K0` is `1.25` (`pool3`) and `0.61 ~ 1.44` (`stage C`). `K0` The map only retains **43%–72%** starting cells (`N` and `T` are 100%). | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md), [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) |
| **Landscape value and direction bottleneck** | Small step relative zero prediction error ratio **1.225** (Short-term no drive to reach `1.56`); Recover with great strides **0.33** (Double-end observation `0.42`); Unobserved far end T4 Resume $\approx 0$ (97.66% Zero count in the domain); `U0` Increase or decrease coupling leads to a low rate of opposite error in the neighboring area of the event. `14.7%` vs `2.9%`; `y0 = 0` New rise major The initial state bias leads to serious underestimation of fitness. (`B7b` Ceiling `+0.322 / +0.137`); `fit$dropped` Being flattened into a single constant `observed_level`. | [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md), [PLAN_L2d.md](karst_next_20261205_1433/PLAN_L2d.md), [PLAN_Ver4.md](beyond_prior_20261205_0433/PLAN_Ver4.md) |
| **Storage structure constraints** | `kn_run2_task.R` defaults `state = NULL`, and `map` of `kn_e2_fit.R` only `k, mean, in_domain`, and `fit`, `relative_sd_model`, `relative_sd` and posterior sampling matrix are not stored. | [kn_run2_task.R](karst_next_20261205_1433/R/kn_run2_task.R), [kn_e2_fit.R](karst_next_20261205_1433/R/kn_e2_fit.R) |

### 0.3 Strict isolation and red line (repair review item C5)

1. **Pure development simulation research, zero real data**:
   - This program and all its scripts ** only process `karst_next` development split simulation data **; ** completely does not contain any real data (remove Salehi items in r1, and strictly prohibit any paths pointing to Salehi, Kester, `doc/` or `benchmark_rc/Data`) **. If you need to do real data fixed landscape diagnosis in the future, you must set up a separate project under the `dev/p1_*` independent real data catalog.
2. ** Catalog collection `KN_STUDY` guard system**:
   - All new design notes, R code, C++ extension, test, HPC script and isolated research library are placed in `dev/karst_next_20261205_1433/` (using the exclusive prefix `kn_ua_*` / `ua_*` / `D_UA_*`), directly inheriting `R/kn_boot_guard.R`, `isolation/SEALED.tsv`, `R/kn_split_guard.R`, `scripts/kn_static_check.sh` and `R/kn_split_guard_check.R` under `KN_STUDY`.
   - For the `stage C` task list, in addition to the mandatory `split == "development"` column and pass `kn_split_guard_start()`, it is additionally verified that all `base_seed` strictly belong to the approved development seed set (the old 15 base `169001..169015`, and the approved new development seed after the completion of `Amendment 4`).
3. **Method blind state (zero evaluation leakage)**:
   - All candidate fitting and prediction methods must meet `needs_truth = FALSE`. It is strictly forbidden to read population objects, real average rate `f0`, and future target count. ** It is also strictly forbidden to read evaluation-side random support `U` or `E1|support|` Seed to crop the prediction map** (repair review item C3).
4. **Production package read-only and Add-Only**: Do not edit any existing production files or `karst_next` existing scripts; modify the existing logic to create a new copy with the original file SHA-256 header annotation; do not commit or push.

### 0.4 Role Separation and Execution Discipline (Repair Review Item G3)

- **Compiler ≠ Auditor (Author is never Auditor)**: The author of any design note, reader/plug-in code or scorer shall not act as an auditor or independent reviewer of this step.
- **CONFIRRITY AND HIERRD LEVEL RULES**: Run at most **1 high-intensity (Opus · high/xhigh) audit or kernel design/realization agent at the same time**; Sonnet agent can only be parallel when writing different new files; the main session is responsible for task distribution, hash verification, ledger and gate file writing, and does not directly write business code or self-review.
- **HPC and local disk discipline**: All fitting, dissemination and recalculation are run in RED through `sbatch` (register the budget first, 25% check the progress and `sacct` at the end, exceed the estimate `1.5×` shutdown immediately); Mac only keep the code, notes and `< 20 MB` summary table, and the remaining disk `< 300 MiB` shut down immediately.

---

## 1. Five-stage two-axis overall roadmap

```
[Stage 0: Ledger verification, landscape division without emptying (360 sets of pilot) & Track 0 existing options sorting] ──> (G-UA-0)
         │
         ▼
[Stage 1: Accurate disassembly of double-axis notch (zero re-remodel)]
  ├─ Axis II: Undertake PLAN_L2d_GAP (T-start / T-map / N-map / K-filled) + Pilot with the same denominator N-g0 / N-map-g0
  └─ Axis I: 5 class error source zero simulation attribution of the stored nodes prediction table (dropped / U0 / y0=0 major / R-small / high CIN)
         │
         ▼ (G-UA-1: Tao review the dual-axis gap share, confirm the stage 2A and stage 3 module weight)
[Stage 2A → 2B: Prediction End 4 Factor No Leakage Transformation (360 sets of pilot → full independent base landscape + full development set)]
  ├─ F1 users can see full starting point support: F1a (K-filled, average rate) vs F1b (R_d ∪ P_0, model prediction, 100% ⊆ U zero leakage)
  ├─ F2 Pure Model Accuracy SNR Shrinkage: Based on unexpanded sd_model_x0 F2-JS / F2-Tier (strictly prevent C1 collapse, only as axis II actor)
  ├─ F3 Post-posterive prediction average spread: PPP-model vs PPP-cal × (native ABM-20 vs One core construction batch DET-20)
  ├─ F4 split rate scale calibration: mean_g0 vs mean_model; synchronous in the default arm test balance_level ="free" double-axis protection
  └─ [Parallel ultra-light precursor diagnosis (< 10 CPU-h)]: M5.0 (12 set 2D partial product verification) + M6.1 (high CIN first-order cut-off error quantification)
         │
         ▼ (G-UA-2A promotion up to 2 frozen configuration → stage 2B full verification → G-UA-2B lock prediction layer)
[Stage 3: Landscape model layer upgrade (main attack axis I value & directional accuracy, synchronous access stage 2 freezing prediction layer measurement axis II)]
  ├─ Tier 1 (main line high grasp module)
  │ ├─ M1: P2 Extra-domain observed karyotype trend recovery (predict.karst_sparse_joint_fit dropped_mode)
  │ ├─ M2: L2d decoupling trend (U2/U3/U4) + chromosome beta (stage M1)
  │ ├─ M3: O-L1e logarithm concave hyperbobod residual prior (H-κ / H-a)
  │ └─ M4: INIT-0 New Rise major (y0=0) Deep Adaptive Initial Prior + Decoupling balance Historical Blood Supply
  ├─ Tier 2 (only released after pre-diagnosis and gate)
  │ ├─ M5: Sparse Low Count Node 2D Condition Gauss–Hermite Sked Average/Variance Correction (M5-cond)
  │ ├─ M6: Keep the original sparse Hessian graph unchanged local edge second-order analysis flux correction (only when M6.1 deviation > 5%)
  │ └─ M7: Dose coefficient prior mean offset external characteristics (M7a, zero outer layer super parameter) & multi-point/combination low-dimensional load characteristics (M7b)
  └─ Step 3-Stack: Cross-line module combination and Leave-One-Module-Out double-axis left one melting
         │
         ▼ (G-UA-3: Independent recomputation + final judgment, freeze the only candidate stack KARST-Next)
[Stage 4: Sealing confirmation set one-time evaluation protocol & backward compatible production package PR specifications] (can only be executed after separate approval)
```

---

## 2. Double-axis scoring definition and anti-degradation guardrail (pre-freezing)

### 2.1 Axis I: Landscape estimation accuracy index (strictly follow [kn_measures.R](karst_next_20261205_1433/R/kn_measures.R) D1 Ver2)

- **Evaluation object**: fit/infer the output of the model on `truth$nodes` (`karyotype, fitness, sd`), centralized according to `km_reference_weights(nodes, min_count = 5)`, and non-positive true fitness (`f <= 0`) is eliminated and counted according to D1 rules.
- **Core indicators**:
  - **Numerical accuracy**: `RMSE_d0`, `RMSE_d1`, `RMSE_d2` (and the ratio of relative `K0`); `R-large` (overall, double-end observation, single-end unobserved `T4`, `y0 == 0` rising major sublayer); `R-small` and non-drive 1 step relative zero RMSE ratio; calibration coverage `Cov95_model` (`sd_model`) and `Cov95_cal` (`relative_sd`).
  - **directional accuracy**: `Spearman` (full node, `d0/d1/d2`, and `fit$dropped` extra-domain observed subset); 1 step edge sign accuracy `Sign_acc_1step`; unilateral event chromosome unobserved low right-side error rate `Opp_wrong_low`; large step recognition `AUC_large / Precision / Recall`.
- **Aggregation and threshold**: Take the median after the base-by-base landscape aggregation, 10,000 sub-base landscape bootstrap (review 200,000 times), follow the minimum sample threshold of D1 (the official criterion determines that $\ge 10$ base landscape is required, and $\ge 5$ base landscape is required to display and mark `< 10 bases`).

### 2.2 Axis II: Forward prediction accuracy index (strictly follow [kn_forecast_measures.R](karst_next_20261205_1433/R/kn_forecast_measures.R) E1 Ver3 and A4 §2)

- **Main indicators**: Real group cell-by-cell logarithm score `LS` (`eps = 0.01`, common support `S_size`, time horizon `11 / 26 / 70` days).
- **Sistaded constraint indicators**: `fig2d`, `wasserstein_pred` (`W1`), `overlap_pred`, major MAE, major total mass absolute error, `start_share`, `coverage`; and synchronous output ** the second definition of the full attempt unit to return according to `P`(`no_change`)**.
- **Statistics and word list**:
  - Method comparison (stage 2/3): $D = \mathrm{median}_{\text{base}}(\overline{\mathrm{LS}(X) - \mathrm{LS}(Y)})$, gain $\Gamma = \mathrm{median}_{\text{base}}(\overline{\mathrm{LS}(T) - \mathrm{LS}(Y)})$, margin $m = 0.10\hat{\Gamma}$; single comparison of 95% interval (requires $\ge 6$ base landscape), multiple candidates for external `A*` comparison synchronously report 99% (requires $\ge 8$ base landscape) and 95% double column; report 95% position `above / below / not shown to differ` for neutral `N`.
  - **Stage 1 Gap Share Decomposition Special Rules (Repair Review Item M5)**: In order to ensure that the sum of each share is exactly equal to 100%, the percentage of the gap share is uniformly adopted by the ratio of the arithmetic average of the **base landscape mean** (10,000 sub-whole base landscape re-sampling to 95% interval), and the median is juxtapositioned on the side for comparison.

### 2.3 Double-axis rigid anti-degradation guardrail (No-Harm & Non-Degeneracy Guardrails)

Necessary conditions for the final stack of the promotion stage 2B or entry stage 3 (if any violation is violated, it will be eliminated):
1. **Harmless drive-free control (discrete test, no mixed pool)**: On the respective sets of `bg-G` and `bg-MG`, axis I (if the model is changed) meets N-d (1 step edge relative zero RMSE ratio $\le 1.02$, false step rate increase $\le 0.01$, each distance RMSE ratio $\le 1.02$); the lower limit of the 95% interval of axis II `LS(X) − LS(K0)` is $\ge -0.02\text{ nat/cell}$.
2. **Sutting numerical health (N-c, for modified model/reasoning layer module)**: The failure rate is not higher than `K0`, the increase in the proportion of `convergence == 1` is $\le 0.05$, and the median time consumption is $\le 2\times K_0$.
3. **Shaft II non-degeneration (it is strictly forbidden to brush `LS` by smoothing the signal)**: On `pool3` and `stage C`, `fig2d` must be significantly better than `N` (95% range full $> 0$) and relative to `K0` decrease $\le 0.03$; major MAE deterioration does not exceed `5%`.
4. **Legality and default arm security**: Missing rate $\le 5\%$ on `K0` effective units; 100% through `fm_check_run()` (positive mass is strictly within the stored `U`); relative to `K0` on **default arm (`beta = 5e-5`) ** should not be `worse` or `behind`.

---

## 3. Detailed steps, mathematical specifications and audit design of each stage

### Stage 0: Ledger inventory, no-empty pilot division and Track 0 existing capability benchmark

| Step | Execution content | Acceptance standards / shutdown conditions | Roles and levels |
|---|---|---|---|
| **0.1 Guard and Disk Self-inspection** | Check `git rev-parse HEAD`, run `scripts/kn_static_check.sh` and `R/kn_split_guard_check.R`, check the remaining space of Mac; register this scheme SHA-256 to the ledger. | All static and guard checks passed; Mac remaining disk $> 300\text{ MiB}$. | Execution: Haiku · low<br > Review: Main (Opus · high) |
| **0.2 Saved records and notch front inventory** | Prepare and audit the read-only script `R/kn_ua_inventory.R` (through `kn_split_guard`): inventory the existing coverage rate of `K0, N, T, __nodes.tsv` on `pool3` (1,502), `r1` (720), `bg-G`, `bg-MG` (total 606) and `stage C` old 15 base master set (1,800, explicitly exclude 180 set `hinge twin`); register the number of `N` and `default` arm lines in `stage C`; count the `start_share` and $\bar{f}_{K,0} / f_0$ distribution of `K0`. | `pool3` and `stage C` oracle arms have been saved `K0`, `T` coincide with the original report count 100% (if it does not match, it will stop); accurately generate the make-up list required for the `stage C` pilot. | Written by: Sonnet · medium<br> Isolation Audit: Opus · high<br>RED Run: Sonnet · low |
| **0.3 Freeze the "no emptying" two-stage base landscape division (360 Set the pilot) ** | Use the determinism key `UA|split|<group>|<base_seed>` of SHA-256 Sort, make a one-time orthodonical division of the base landscape (** Repair review items M1**): <br>• `pool3` (23 Base): **2A Before taking the pilot 8 Base ** (Each base is balanced. 15 Case = **120 Case **) → **2B Independent reserve set retention 15 Base ** (Satisfied Package D $\ge 10$ and Package E 99% $\ge 8$); <br>• `stage C` (15 Old base): **2A Before taking the pilot 6 Base ** (5 Coupling gear × 2 Incident × 3 Design = **180 Case **, Satisfied 2A 95% `min_base = 6`) → **2B Independent reserve set retention 9 Old base ** (Satisfied Package E 99% $\ge 8$; A4 New 10 When the foundation is ready 19 Base); <br>• No driver guardrail (separate non-mixed pool)): `bg-G` (9 Base) and `bg-MG` (12 Base) in **2A Take each before 6 Base ** (Each base draws 5 Set, each 30 Case = **60 Case **, Each is satisfied. 95% `min_base = 6`); 2B In the full amount 9 Base / 12 Do strict guardrail inspection on the foundation (`bg-MG` Leave it in parallel 6 Base). | Amount to **360 Case ** Write in `design/tables/ua_pilot_360.tsv` Lock in parallel SHA-256; Every line of scriptures `kn_dev_rows()` Verified as `development` And zero `hinge twin`. | Compile: Sonnet · medium<br> Audit: Opus · high |
| **0.4 Track 0 Existing package option sorting** | Compile `design/D_UA_TRACK0.md`, systematically sort out four existing levers (`balance_level = "free"`, `initial_state = "free"`, multi-time point `anchored/state_space/pairwise`, `fit_sparse_joint_cohort`) that can improve accuracy without changing the package, and incorporate the first two into the 2A default arm actual measurement comparison. | The document has been reviewed and frozen. | Written by: Sonnet · medium<br > Review: Opus · high |

---

### Stage 1: Double-axis notch accurate disassembly (zero heavy fitting model)

#### 3.2.1 Axis II Predict gap disassembly (undertake [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) + The same denominator `N-g0`)

1. **Full four members (about 3,300 sets: `pool3` 1,502 + `stage C` old 15 base 1,800 main set `K0` with predictors, oracle arm)**:
   Run `T-start`, `T-map`, `N-map`, `K-filled` (engine, 5 grain seed, `beta_forecast`, time horizon `11/26/70` and `K0/T/N` are exactly the same; if `Amendment 4` has not produced `N` on `stage C`, first make up for `ref_neutral` in the required effective line).
2. **360 sets of pilot incremental running scale separation members (decision-making item `Q1`)**:
   Run **`N-g0`** (full reference set `U` survival karyotype constant division rate $\bar{f}_{K,0}$) and **`N-map-g0`** (`K0` assignment constant $\bar{f}_{K,0}$ on the map) on the 360 pilot set, where $\bar{f}_{K,0} = \sum_{k \in M_{K0}} x_{0,k} f_{K0}(k)$ is the average output division rate weighted by `K0` normalization starting point weight $x_0$ on the map.
3. **Deterministic boundary rules of abnormal maps and zero-starting cells (repair review item M5)**:
   - When the status of `K0` is `"fit has no map"` (the nuclearless type reaches `minobs = 10`): `T-start, T-map, N-map, N-g0, N-map-g0, K-filled` is registered in the status `"K0 fit has no map"`;
   - When `K0` has a map but `start_share == 0` (`"no start cell on the map"`): `T-start, T-map, N-map, N-map-g0` register `"no start cell on K0 map"`; `K-filled` and `N-g0` take the equal mean of the `fq` row in `K0` map as $\bar{f}_{K,0}$ and mark `fallback_fq_mean = TRUE` separately (the main complete pairing decomposition only statistics the originally valid intersection unit of `K0`, and the second definition of E1 is returned to `P` for all missing units).
4. **Double-order equal decomposition (only use the base landscape arithmetic mean to calculate the share on the same list of effective units, and the medion is next to the column)**:
   - Ground truth gap (full volume & pilot): $T - K_0 = (T - T\text{-start}) + (T\text{-start} - T\text{-map}) + (T\text{-map} - K_0)$, and next to $N - N\text{-map}$ quantitative sequence interaction effect;
   - Neutral notch (360 set pilot with denominator): $N - K_0 = (N - N\text{-}g_0) + (N\text{-}g_0 - N\text{-map-}g_0) + (N\text{-map-}g_0 - K_0)$.

#### 3.2.2 axis I landscape error source zero simulation attribution (directly read the stored fit and `__nodes.tsv`, `< 5` CPU-h)

Prepare audited read-only scripts `R/kn_ua_axis1_profile.R`, At `pool3`, `stage C` Catch up `bg-G`/`bg-MG` Quantify the current at the last time `K0` In the axis I The composition of the five major errors: (1) `fit$dropped` The proportion of extraterritorial pressure leveling and RMSE Share; (2) `U0` Low rate of unilateral event opposite side error and symbol reversal rate; (3) `y0 == 0` New rise major Occupy the total energy of Dabu $\sum \Delta r^2$ Share and `R-large` Gap; (4) By the number of distant cells $c \in \{0, 1, 2\text{--}4, 5\text{--}19, \ge 20\}$ Layered `R-large` and `R-small`; (5) 1 The average residual value of the neighborhood follows $\beta \cdot \Delta t$ (`r1..lit3` × `11,26,70` The drift curve of day).

- **Closed-loop steps**: Design specification freeze → code writing (Sonnet · high) → independent code and isolation audit (Opus · high) → 80 set of small test verification bit-by-bit equality → RED array operation (Sonnet · low) → Independent recomputation script check to $10^{-12}$ (Sonnet · medium) → ** Gate `G-UA-1` downtime hand over to Tao for review**.

---

### Stage 2 (2A Pilot → 2B Full Volume): Prediction End Four-Factor No Leakage Transformation

#### 3.3.1 regression verification version redraft and dual-scale sampling package `ua_bundle` (repair review items C1, G2)

Write a new plug-in `R/kn_ua_fit.R` (`needs_truth = FALSE`):
1. Call `karst::fit_sparse_joint()` with exactly the same seed, input count, time and `beta`** as the stored `K0` **;
2. **Hard regression lock**: The `map$mean` exported by calling `as_alfak()` on the original `R_d` must be consistent with the stored `K0` in the same architecture node ** bit** (cross-node $\le 10^{-8}$), and if it is inconsistent, it will be reported and exited immediately (exit 1); the `default` arm of `stage C` and `balance_level = "free"`, `initial_state = "free"` arm synchronously save `__nodes.tsv` node prediction supply axis I score;
3. On the non-leakage user visible support $M_{\text{ext}} = R_d \cup P_0$ (even if a dataset reaches `minobs = 10` without karyotype leads to `R_d = \emptyset`, as long as `fit` is successful, $P_0$ can still be predicted!), use the outflow divisor $v_i = \max(2 P_{ii} - 1, 0.05)$ with safe positive lower boundary protection (recorded in `diagnostics$low_self_prob_count` when the lower boundary is triggered), and at the same time export two sets of $M = 50$ groups (25 positive and negative symmetry mirror image) joint post-sampling:
   - **`draws_model` (pure model post-sampling)**: The latent variable deviation is generated by `solver$draw(25)`, ** without adding `extra` calibration expansion term** (corresponding to `relative_sd_model`), from which the pure model posterior standard deviation `sd_model_x0` of the relative starting point weighted mean of each karyotype $\bar{f}_0^{(m)}$ is directly calculated;
   - **`draws_cal` (calibration expansion sampling)**: Standard `as_alfak()` symmetrical sampling with `extra` expansion term (corresponding to `relative_sd`);
   - At the same time, two absolute split rate baselines are retained: `mean_g0` (`n0 = 5e4, nb = 2e6`) and `mean_model` (`n0 = NULL, nb = NULL`).

#### 3.3.2 precise definition of four factors at the prediction end (all zero leakage, pre-freezing)

1. **F1 - User-visible full starting point support extension (repair review item C3)**
   - `F1a (K-filled)`: Support $R_d \cup P_0$, assign the constant $P_0 \setminus R_d$ to $\bar{f}_{K,0}$;
   - `F1b (K-start-pred)`: Support $M_{\text{ext}} = R_d \cup P_0$ (100% is only determined by training count and starting point count, ** never read `U`**, and `kn_e2_support` construct theorem 100% to satisfy $M_{\text{ext}} \subseteq U$), use model prediction values for all nodes (including saving `K0` without map dataset because there is no `minobs = 10`).
2. **F2 - Selective contraction based on pure model accuracy (repair review item C1, only for axis II prediction actor)**
   - $\bar{f}_0 = \sum_{j \in P_0} x_{0,j} \hat{f}_j$, $\delta_i = \hat{f}_i - \bar{f}_0$, **The denominator strictly adopts the pure model post-test standard deviation** $s_{i,\text{model}} = \texttt{sd\_model\_x0}_i$, signal-to-noise ratio:
     $$z_i = \frac{|\delta_i|}{\max(s_{i,\text{model}},\, 10^{-8})}$$
     *(Note: Because it does not contain `deficit * |\delta_i|`, the high-depth determination of major's $z_i$ can reach $8\text{--}30$, and the weight $w_i \to 0.97\text{--}0.998$ is almost zero loss; while 0/1 cell noise step $z_i \lesssim 1.2$ is accurately zeroed back to neutral $\bar{f}_0$. Step 2A.1 Output 360 set on the pilot $z_i$ in major / Observed minor / Unobserved neighborhood Quantale number verification list.)*
   - Contraction center $\tilde{f}_i = \bar{f}_0 + w_i \delta_i$; synchronous scaling sampling fluctuation $\tilde{f}_i^{(m)} = \tilde{f}_i + \sqrt{w_i}(f_i^{(m)} - \hat{f}_i)$ when combined with F3:
     - **`F2-JS`**: $w_i = \max(0,\, 1 - c / z_i^2)$, mainly $c = 2$ (with sensitive $c = 1, 4$);
     - **`F2-Tier`**: $c = 2$ is used for observed nodes in the domain; $c = 4$ is used for unobserved neighborhoods and extra-domain nodes in the domain, and the lower boundary $\tilde{\delta}_i \ge -\max(2 s_{i,\text{model}},\, 0.05)$ is applied to the negative offset of the unobserved nodes to prevent `shell` and `U0` to suppress potential new clones.
3. **F3 - Post-event prediction average propagation (PPP: compare model uncertainty vs calibration uncertainty, repair review items C1, C3)**
   - **`F3-DET` (one-time kernel batch condition expected propagator)**: Create a new `src/kn_ua_det.cpp` with original hash annotation (based on [fp_det.cpp](p1_fixed_propagation_20261123_143418/scripts/fp_det.cpp)), **each `(dataset, E, beta)` only call `build_kernel()`** and push the `nE × M` rate matrix in parallel/batch at one time; the parameter strictly locks `KE2$abm` (`pop_size = 2e5, max_pop = 2e7, dt = 0.1, cull = 0.01`), and check the zero copy survival and initial value integregation rules with `alfakR::predict_evo` (`f93b2d2`) one by one in the step 2A.1 unit test. Separately evaluate: `DET-1` (single point mean), `DET-20-model` (20 groups of `draws_model`), `DET-20-cal` (20 groups of `draws_cal`; another 60 sets of verified $M = 50$ and $M = 20$ `LS` difference $\le 0.005$).
   - **`F3-ABM` (NATIVE RANDOM ENGINE AUSTRIR POINTS) **: Continue to use `alfakR::predict_evo(ABM)`, $M = 20$ Group sampling × 1 Grain determinism seeds / Group (key `UA|ppp_abm|<dataset_id>|<m>`), Evaluate on the selected key arms to `K0/N/T` Maintain 100% It can be compared with the same engine.
4. **F4 - Absolute split rate scale calibration**: Compare `mean_g0` (`n0 = 5e4, nb = 2e6`) and `mean_model` (`n0 = NULL, nb = NULL`).

#### 3.3.3 2A dissipation design with streamlined compute resources and complete information (repair review item G1)

In order to avoid high-priced 20-seed ABM combination redundant expansion compute resources, ** "low-cost engine full-factor duel + native ABM key anchor confirmation" ** two-layer matrix (360 pilot set) is adopted:
1. **Oracle arm low-cost full matrix (all run on `DET` and 5-seed `ABM`, extremely low cost)**:
   - 5-seed ABM arms (4 pieces): `F1a`, `F1b`, `F1b+F2JS2`, `F1b+F2Tier` (and attached `F2JS1`, `F2JS4` on `DET-1`);
   - `F3-DET` arm (6 bar): `F1b+DET1`, `F1b+DET20-model`, `F1b+DET20-cal`, `F1b+F2JS2+DET20-model`, `F1b+F2Tier+DET20-model`, `F1b+F2JS2+DET20-model+F4model`.
2. **Oracle arm native `ABM-20` key anchor points (only 3, accurately locking the PPP and combination net income under the native engine)**:
   - `F1b+ABM20-model`, `F1b+ABM20-cal`, `F1b+[DET best F2]+ABM20-model`.
3. **Default arm (`beta = 5e-5`) and Track 0 double-axis comparison (360 sets)**:
   - 3 fitting end runs: `K0-def` (make up the missing parts of `stage C` pilot), `K0-def + balance_level="free"`, `K0-def + initial_state="free"` - ** First, directly compare the accuracy of the 1-step neighborhood direction of the three under `beta` mismatch and RMSE on the axis I**!
   - Prediction end running 4 strip: `K0-def`, Oracle won the best prediction end configuration (with `K0-def` and `balance_level="free"` fitting respectively), and `N-def` (make up for the missing part of `stage C` pilot).

- **Timed approval and real budget approval**: Before submitting the main array, run **40 sets of blind timing batch ** standard unit price; according to the actual measurement of `L2D_hpc_actual`, after the above-mentioned streamlineation, the full set of 2A (including `stage C` pilot make-up `N` and `default`) is expected to be **650–1,050 CPU-hours** (if the timing batch result exceeds the upper limit, it will be automatically re-reported to Tao for approval).

#### 3.3.4 gate `G-UA-2A` and stage 2B full independent verification

- **Promote to 2B standard**: THROUGH ALL DOUBLE-AXIS GUARDRAILS IN THE 2.3 SECTION; ON `pool3` (8 BASE) AND `stage C` (6 BASE), `LS` 95% INTERVALS OF `K0` ARE $> 0$ AND GAIN $\ge +0.10\text{ nat/cell}$ (OR $\ge 25\%$ `T − K0` NOTCH), AND `K_new − N` NOTCH NARROWS $\ge 50\%$. Lock **up to 2 frozen configurations** (1 native ABM configuration + 1 DET configuration, zero parameter fine-tuning).
- **Stage 2B (Executed After Tao Release)**:
  - **Main confirmative development reading (independent base landscape that does not participate in 2A screening at all)**: `pool3` Leave **15 Base Landscapes** + `stage C` Leave **9 Old Base Landscapes** (If A4 New 10 Base Is Ready, It Is **19 Base Landscapes**), Completely Eliminate 2A Multi-Arm Selection Deviation!
  - **Full development set reading (side column)**: `pool3` all 23 base + `stage C` all 15 (or 25) base + dise non-drive guardrail `bg-G` (9 base) and `bg-MG` (12 base), oracle and default arms, and compare `K0`, `N`, `T` and `A*` (alfak cross-fit optimal version) with the same definition.
  - **Budget approval**: Re-dispend `ua_bundle` about `60–90` CPU-h; if you run `DET-20`, the winner's arms are about `300–600` CPU-h; if you run `ABM-20`, the winner's arms (about 7,800 runs) are approved as **`2,200–3,200` CPU-h** according to the actual measurement (subject to the actual unit price of 2A).
- **Gate `G-UA-2B`**: The final configuration of the prediction layer is verified by Tao, and the model layer module of 3 in the release stage is selected.

---

### Stage 3: Landscape model layer system upgrade (main attack axis I value & directional accuracy, linkage stage 2 prediction layer measurement axis II)

#### 3.4.1 Tier 1: Main line model upgrade (each module first passes the single module verification and 360 set double-axis pilot, and then crosses the line and then enters the combination stack)

1. **M1 — P2 Observed karyotype trend recovery outside the region (`C1` / `T`)** (Repair review item G2)
   - In the isolation construction `build/ua_p2/`, add the parameters `dropped_mode = c("level", "trend_centered", "trend")` for `predict.karst_sparse_joint_fit()` ([../R/sparse-joint.R](../R/sparse-joint.R) line 1427) and `sparse_joint_relative_draws()` (the default `"level"` ensures bit-by-bit equitermancy).
   - `"trend_centered"` realizes the decentralized dose + curvature trend prediction confirmed by the independent GRF, and fully transmits the trend covariance matrix `trend$covariance` to `draws_model` and `draws_cal`.
   - **Double-axis judgment**: `fit$dropped` subset axis I `Spearman` significantly $> 0$ and smooth landscape RMSE decline; no drive `bg-G` / `bg-MG` is harmless; `LS` or `W1` of improved axis II `F1b` on low `start_share` dataset.

2. **M2 - L2d Decoupling chromosome trend (`U2/U3/U4`) and chromosomal missegregation rate (`stage M1`)**
   - Directly reuse `Amendment 4` constructed `lib_l2d_form3` (priority zero-cost `U2` and `A4` winning form) and `kn_l2d_rate.patch` (`W-len / W-lin`), do not repeat the construction wheel; output it to the new prediction layer frozen in stage 2, test and eliminate the real axis I + axis II yield of the opposite side error (`14.7% → 2.9%`) and length bias under no Reach truncation mask.

3. **M3 — O-L1e logarithm concave hyperbobal residual priori (`H-κ / H-a`)**
   - Strictly obey the `G-L1e-1 / G-L1e-2` gate of [PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md); once the hyperbola prior passes the axis I relative judgment on `build/d2e/` (up `R-large`, each distance RMSE ratio $\le 1.02$, single peak stability), immediately access the stage 2 prediction layer to test the double-axis synergistic gain of "preserving large step + suppressing small step noise".

4. **M4 - `INIT-0`: `t0 = 0` New Rise major Deep Adaptive Initial State and `balance` Blood Supply Decoupling (Repair Review Item M3)**
   - First, draft mathematical design notes `design/D_UA_INIT0.md` in parallel with the stage 2A (independent mathematical audit, zero HPC compute resources), and accurately process the two-layer mechanism of `K1a / K1a_wide / B7b` of `beyond_prior` (only works on the state of `y0 == 0 & yk > 0`, and it is strictly forbidden to change the state of `y0 > 0`):
     - **`M4a` (pure R layer depth adaptive initial state prior, zero TMB C++ modification)**: Repair `sparse_joint_initial_prior_matrix()` line 190 overwrite `y0 == 0` rise major as `log(yk * N0 / Nk)` bias, comparison: (i) restore depth scaling prior that is consistent with the unseen seen state $\log(N_0) + \mu_{\text{freq}}$ (with wide right tail `sd = 3.5` to be compatible with shallow depth omission); (ii) depth perception detection limit cap $\min\!\bigl(\log(y_k N_0/N_k),\; \log(\max(0.25,\, 0.002 N_0))\bigr)$;
     - **`M4b` (isolated TMB layer `build/ua_init0/`: new rise `y0 == 0` major decoupled `balance` historical cloud blood supply)**: In the [../src/sparse_joint_model.h](../src/sparse_joint_model.h) 115 line, test the new rise of `y0(p) == 0` major and cut off the effective accumulation history of its blood supply to the neighborhood from the long `history` to the interval scale (or descent) to avoid forcing it to have a balanced mutation cloud that does not exist in `t0`.
   - **Double-axis judgment**: No `y0 == 0` rising clone dataset bit-by-bit identity; `y0 == 0` rising major sublayer `R-large` upgrade $\ge +0.08$; `bg-G` and `bg-MG` respective RMSEZ increase $\le 1\%$ and axis II does not degrade; and add `M4 + M3 (O-L1e)` joint harm reduction effect.

#### 3.4.2 Tier 2: In-depth mechanism topic (first through extremely low-cost leading gate, strict control of complexity)

5. **M5 - sparse node 2D local condition Gauss–Hermite skew correction (`M5-cond`, repair review item C4)**
   - **Step M5.0 advanced feasibility verification (released with this scheme, only run on 12 sets of frozen pilots of O-L1d, `< 2` CPU-h, zero TMB modification)**:
     1. The modified call interface is `objective$env$f(full_par, order = 0L)`;
     2. At 12 Case pilot The actual measurement and verification of the thousand-dimensional global union PSIS of $\hat{k}$ Degradation rate, and at the same time realize and test **2D Local conditions Gauss–Hermite Find the product (`M5-cond`) **: Use the sparse precision matrix in the joint mode to maintain the conditional Gaussian mean mapping of the remaining latent variables, and only for each sparse low count node ($y_{0,i} + y_{1,i} \le 2$) or `flat_direction` Local binary latent variables of the dominant node $(\zeta_i, g_i)$ Do $5 \times 5$ (Sensitive test $7 \times 7$) Find the product of the node and find the post-test mean after the correction of the exact condition skew. $\hat{g}_{i,\text{PM}}$ And the post-test standard deviation $\hat{s}_{i,\text{PM}}$.
   - **Conditions for promotion**: Only when `M5.0` shows a single set of time-consuming $\le 0.5\times$, the original fitting is time-consuming, the value is stable, and the square error continues to be reduced and the interval coverage is improved on the sparse node. After being approved by the gate `G-UA-2B`, the dual-axis return will be evaluated on the 360 set pilot.

6. **M6 - High CIN × Long-horizon first-order forward truncation diagnosis and local second-order core of sparse map (repair review items M2, G2)**
   - **Step M6.1 Precursor diagnosis (released with this scheme, `< 5` CPU-h, zero TMB modification)**: Under the condition of `r1, lit1, lit2, lit3, lit4` × `dt = 11, 26, 70` days, compare the expected count relative error of the [../src/sparse_joint_model.h](../src/sparse_joint_model.h) (9th- 11 line) and the expected count of the precise multi-step recursion with the 2-step buffer shell and the 1-step neighborhood inferreduation adaptation deviation.
   - **Step M6.2 isolation realizes hard constraints (only when M6.1 confirms that `lit3/lit4` has $>5\%$ system adaptation deviation, it will be released by gate)**: **It is strictly forbidden to do multi-step state vector recursion in TMB** (to prevent the 44 neighborhood of the same major from thickening and boundary absorption leakage in Hessian); only allow to realize ** zero new Hessian non-zero partial analysis second-order correction** (only update the analysis two-step path weight on the diagonal self-reflow term $i \to k \to i$ and the existing sparse edge $(p, j) \in E_D$).

7. **M7 - Zero outer layer superseng external biological prior offset (M7a) and multi-point/combatch low-dimensional load characteristics (M7b) (repair review item M4)**
   - **M7a (for breaking through T4 unobserved terminal zero direction bottleneck)**: In order to eliminate the linear colinearity of the `dx` column with 22 and the instability of the outer layer variance of 1-df, the standardized chromosome external score $s_c$ ($\sum_c s_c = 0, \frac{1}{C}\sum_c s_c^2 = 1$) is modeled as a layered prior mean offset of ** dose coefficient (or L2d step coefficient) ** $\beta_{\text{chr}, c} \sim \mathcal{N}(\alpha s_c, \sigma_1^2)$, and the scalar slope $\alpha \sim \mathcal{N}(0, \sigma_\alpha^2)$ is put into the inner layer `random` is directly solved by Newton (** zero new outer layer `nlminb` super parameter, strict logarithm depression**). First, make a three-speed synthetic comparison (correlation $r \approx 0.7$, weak correlation $r \approx 0.3$, pure random/reverse $r = 0, -0.5$) on the 360 pilot set, which requires significantly increase the directional accuracy of T4 when correlation, and RMSE and `LS` deteriorate $\le 1\%$ when purely random/reverse.
   - **M7b**: It is clearly forbidden to release 231 pairs of two interactions at two time points; only test the gain of 1–2 low-dimensional global non-reggagation load characteristics (activation reserved `coef_group == 3`) on the `ctx` landscape at multiple time points ($\ge 3$ points) or batch queues.

#### 3.4.3 Step 3-Stack: Combination stack and double axis leave one melting (Leave-One-Module-Out)

The stage 2 freeze prediction layer and the stage 3 gate module are combined into `KARST-Next`, and the independent reserve base landscape set of **2B (`pool3` 15 base + `stage C` 9/19 base)** and the full development set (including separate `bg-G` / `bg-MG`, two arms) are executed module-by-module: the incremental modules without substance net in the axis I and the axis II are eliminated.

---

### Stage 4: Independent recomputation, final review and sealing confirmation plan drafting (only launched after `G-UA-3`)

1. Another agent writes an independent script from the original `.rds` recomputation stage 2B and Step 3-Stack all two-axis decision table, tolerance $\le 10^{-12}$.
2. The independent final agent verifies the zero offset of the full-link isolation log, hash chain, missing rate and pre-registration rules.
3. Submit two independent approval drafts to Tao: (a) The only frozen stack `KARST-Next` confirms the evaluation scheme on the unopened `karst_next` confirmation split; (b) 100% backward-compatible production package upgrade PR specifications (the default parameters remain consistent with the current version).

---

## 4. Clearly excluded routes (have been falsified, and repeated input is strictly prohibited)

- Counting from two time points to inversely estimate `beta`; two time points plus drift / NB1 over discrete parameters; global scalar contraction `S(s)` or prediction post-linear mixing `W`; reverse calculation of starting point lower bound (Package S); non-logarithmic concave heavy tail residual prior (Student-t / mixed / Horseshoe); radical drive screening (`K0c`); two-step fit domain (`E2`); two time points decentralization open 231 pairs of chromosome interaction; multi-step forward recursion of destruction of sparse Hesian in TMB; global joint importance sampling of thousand-dimensional hidden space; Shell-2/averan regression (R3/R9), local scale (L3), `ρ = 1` parent-child centralization (L4)), `nlminb` restart.

---

## 5. Verified compute resources budget and downtime rules (repair review item G1)

### 5.1 compute resources budget (based on `L2D_hpc_actual` actual unit price accounting, 40 set timing batch calibration first at each stage)

| stage | Work content | Expected CPU-hours | Maximum budget | Release node |
|---|---|---:|---:|---|
| **Stage 0** | Ledger inventory, no emptying 360 set pilot freeze, Track 0 notes | `< 2` | `5` | This approval and release |
| **Stage 1** | `PLAN_L2d_GAP` 4 member + `stage C` required `N` complete + 360 set `N-g0/N-map-g0` + axis I attribution | `1,800 – 2,200` | `3,800` | This approval and release |
| **Stage 2A** | 360 set of arms redrafted export + simplified version prediction ablation (DET full matrix + 5-seed ABM + 3 ABM-20 anchor point + default/Track 0) | `650 – 1,050` | `1,500` | This approval and release (40 set timing batch first) |
| **Pre-diagnosis** | `M5.0` (12 set 2D product verification) + `M6.1` (first-order truncation error calculation) + `D_UA_INIT0.md` mathematical design | `< 10` | `20` | This approval and release |
| **Stage 2B** | The winning prediction layer leaves an independent base landscape + full development set arm evaluation | DET: `350 – 650`<br>ABM-20: `2,200 – 3,200` | DET: `1,000`<br>ABM-20: `4,500` | **Gate `G-UA-2A` After approval** |
| **Stage 3** | M1–M7 through the gate module 360 set pilot and Step 3-Stack combination leave one melting | `150 – 400` / Pilot module (Stack will be re-reported according to the actual measurement at that time) | Gate item-by-item approval | **Gate `G-UA-2B` After approval** |

### 5.2 Hard Downtime Rules (Standing Stops)

1. Any `kn_boot_guard` or `kn_split_guard` triggers interception, or finds any non-`development` path / real data path;
2. Any regression identity test failed (store `T/N/K0` reproduction difference, redraft `K0` deviation from stored `map$mean`, new switch off non-position identity, phase 1 decomposition residual $> 10^{-12}$);
3. The failure rate of any array task is $> 5\%$, or the abnormal failure of a single reference line;
4. The timed batch revaluation budget is higher than the upper limit of this table, or 25% progress during operation / `sacct` exceeds **1.5 times** of the registered estimate at the end;
5. Mac available disk `< 300 MiB`;
6. Need to change any frozen definitions, constants, sample lists or judgment rules;
7. Arrive at the gate `G-UA-1`, `G-UA-2A`, `G-UA-2B`, `G-UA-3`.

---

## 6. New file list (unified collection `dev/karst_next_20261205_1433/`, Add-Only)

- `dev/PLAN_FORECAST_IMPROVEMENT_20261224_r2.md` (this document) and `dev/REVIEW_PLAN_FORECAST_IMPROVEMENT_20261224.md` (review report)
- `dev/karst_next_20261205_1433/design/`：`D_UA_TRACK0.md`、`D_UA_STAGE1_2A.md`、`D_UA_INIT0.md`、`D_UA_M5_COND.md`、`D_UA_M6_DIAG.md`、`D_UA_M7_PRIOR.md`、`tables/ua_pilot_360.tsv`
- `dev/karst_next_20261205_1433/R/`：`kn_ua_inventory.R`、`l2d_gap_*.R`、`kn_ua_axis1_profile.R`、`kn_ua_fit.R`、`kn_ua_shrink.R`、`kn_ua_propagate.R`、`kn_ua_m5_cond.R`、`kn_ua_m6_diag.R`、`kn_ua_score.R`、`kn_ua_recompute.R`
- `dev/karst_next_20261205_1433/src/` (or `patches/ua/`): `kn_ua_det.cpp` (one-time build-core batch condition expected propagator, with `fp_det.cpp` original hash annotation)
- `dev/karst_next_20261205_1433/R/tests/`：`test_l2d_gap.R`、`test_kn_ua_fit_shrink.R`、`test_kn_ua_det.R`、`test_kn_ua_score.R`
- `dev/karst_next_20261205_1433/hpc/`: `ua_*.sh`; Stage 3 Create `build/ua_p2/`, `build/ua_init0/`, `build/ua_substep/`, `build/ua_extprior/` by gate

---

## 7. Decision-making items to be approved by Tao (direct approval will start the scope of this release according to the default item)

| Number | Decision-making issues | Recommended default items | Alternative options |
|---|---|---|---|
| **Q1** | What is the operating range of `N-g0 / N-map-g0` (split rate scale stripping) in the stage 1? | **Only run with the same denominator on the 360 set sharing pilot** (Only increase ~120 CPU-h; if Scale share $> 10\%$ will be discussed and expanded) | Full 3,300 set runs (+~1,000 CPU-h); or not run |
| **Q2** | `stage C` How to obtain the `N` and `default` arm records required for 1 and 2A in the previous stage? | **If `Amendment 4` has been run out, it will be directly checked and reused. The line that has not been run out is self-generated by this scheme in the old 15 base (stage 1 supplement `N`, 2A pilot 180 set supplement `default`)**, eliminate the scheduling deadlock | Wait for the `Amendment 4` stage 2 to start the `stage C` part after all running. |
| **Q3** | What is the orthodox division scheme of the base landscape of the stage 2A/2B? | **Adopt 0.3 section without hollowing division** (2A: `pool3` 8 base + `stage C` 6 base + discrete `bg-G` 6 base / `bg-MG` 6 base = 360 set; 2B leave 15 base and 9/19 base as unbiased independent verification) | No independent base landscape is left. 2A draws a small amount of designs for each base in the whole base landscape. 2B is read as a whole set but the annotation includes 2A samples. |
| **Q4** | Does the stage 2A synchronously test the first kernel batch deterministic propagator `F3-DET` and `PPP-model vs PPP-cal` comparison? | **Yes** (can complete the F1/F2 parameter duel at a low cost, and verify whether the calibration expansion `deficit = 1.1` creates a false winner in the index propagation) | Only use the native ABM engine to run `draws_cal` |
| **Q5** | Are two extremely low-cost leading jobs (`M5.0` 12 set 2D partial product verification + `M6.1` first-order truncated error calculation, total `< 10` CPU-h) and `D_UA_INIT0.md` mathematical design notes are released together this time? | **Yes** (Zero TMB modified, extremely low compute resources, figure out the real feasibility of Tier 2 before `G-UA-2B`) | Postponed to the stage 2B and start after the end |
| **Q6** | Does M7a (dose prior-meran offset external characteristics of zero outer super-serginence) remain in the stage 3 candidate pool? | **Keep, in the stage 3, do the three-speed synthetic correlation and reverse harmless verification first.** | This round is only for pure counting inference, and M7a is removed. |
