# KARST Comprehensive Accuracy Improvement General Plan (r3): Two-point landscape estimation accuracy and forward prediction accuracy

- **Version and date**: **r3**, 2026-12-25
- **State**: **To be approved by Tao. The experimental code has not been written, new seeds have not been generated, no homework has been submitted, and the production package has not been modified. **
- **Plan Text Rule (Plan Text Rule, see [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L555))**:
  - **Developers, operating agents and auditors only read this document `r3`**. Any historical draft (`r1`, `r2`) and its review documents ** shall not be used as handover or reference materials**.
  - This scheme is strictly limited to **`karst_next` development set simulation research**, and only refers to the production package source code (`../R/`, `../src/`) and the plan and code in the `dev/karst_next_20261205_1433/` directory. ** It does not contain any real data, does not contain any real data conclusion, and does not touch any files other than the allowed root directory **.
- **The scope of this approval and release**: Approve this document (subject to SHA-256) ** Release stage 0, stage 1, pre-diagnosis (`M5.0`, `M6.1`, `D_UA_INIT0.md` mathematical design) and phase 2A-1 (no parameter factor `F1a/F1b/F1c + F4`, same engine `DET` reference and R1 `z` verification form) **. Stage 2A-2 (`F2` contraction, `F3` posterior integral and conditionally triggered `ABM-20` and its 20 particle reference), stage 2B, stage 3 (model layer implementation and combination stack) and stage 4 must be released separately by Tao in the corresponding gate.

---

## 0. Design premise, simulation baseline and governance specifications

### 0.1 core design premise and dual-axis responsibilities boundary

1. **Two time points are the only main premise ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L282))**: The core application scenario of KARST is **the counting data with only two sparse time points**. All the main gate and evaluation of this plan are strictly judged on the simulation data of two time points; multi-time points (`anchored / state_space / pairwise`) and joint fitting only leave one line of "not within the scope of this round" in the `Track 0` note, which is not a benchmark; the external characteristics and multi-point interaction module (formerly known as M7) are completely removed this round, focusing on ** pure counting two-time point inference and prediction**.
2. **Axis I - Landscape Self-Estimation Accuracy (Landscape Fidelity)**:
   - **Numerical accuracy**: distance-centered relative fitness `RMSE` (`d0 / d1 / d2`), large step recovery slope `R-large`, small step relative zero prediction error ratio `R-small`, 95% interval coverage rate `Cov95`.
   - **directional accuracy**: Full node, sub-distance and `Spearman` rank correlation of `fit$dropped` extra-domain observed subsets, 1 step adjacent sign accuracy, unobserved low rate of unilateral observation events, large-step identification of `AUC / Precision / Recall`Z.
   - **Boundary of responsibilities**: The predictor-end contraction (F2) mathematically suppresses the linear recovery slope `R-large`, so it is not judged according to the axis I `R-large`, but ** it must evaluate its node centralization `RMSE_d0 / d1 / d2` in the text and meet the anti-degradation guard $\le 1.02$**.
3. **Axis II - Forward Population distribution Prediction Accuracy (Forecast Fidelity, 11/26/70 days)**:
   - **Main indicators**: Real group cell-by-cell logarithmism score `log_score` (`LS`, `eps = 0.01`, common support `S_size`);
   - **Diagnostic and non-degradation indicators**: SECOND-ORDER EXPECTED LOSS DIAGNOSIS $B_h$ (SE §2.3), `fig2d` (MOVING DISTANCE Spearman $\rho$), `W1`, major MAE, major TOTAL MASS ABSOLUTE ERROR, `start_share`, `coverage`.

### 0.2 Only allows verified simulation baselines in the directory

| Project | The value and current situation have been verified. | Allow the source in the directory |
|---|---|---|
| **Own Development Set (stage 4 framework)** | A total of 2,828 sets (including only the default KARST fitting success, stage 1 142 sets of default fitting failures are excluded, and the first line of the report must be disclosed): <br>• Driver set `pool3` (`iso, chr, ctx` × `lit1, lit2, lit3`): **23 base landscapes (by rate `8 + 7 + 8`), 1,502 sets**; <br>• The lowest rate has driver `r1`: 30 base landscapes, 720 sets (side column); <br>• No driver control (**mixing pool** is strictly prohibited): `bg-G` (**9 base landscapes**) and `bg-MG` (**12 base landscapes**), a total of 606 sets (`lit1–lit3` 246 sets, `r1` 360 sets). <br> Saved records: `K0`, `N`, `T` (including `fc_targets`), `U2` complete; `Am` / `Ad` see Package E. | [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md#L15-L18), [L176](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md#L176), [L259-L262](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md#L259-L262) |
| **Coupled Development Set (stage C, `l2d_cpl_20261220`)** | Existing **15 old base landscapes (`169001..169015`), of which 5 contain ABM-alfak simulator data, 10 only contain ABM-Karst**, a total of 1,980 sets (rate `lit2`, 5 file coupling × with/no event); explicitly eliminate **180 sets of `hinge twin`** after the main set is **1,800 sets**. <br> has been stored records: `K0`, `U2`, `U3`, `U4a`, `U4b` and `T` (including `fc_targets`) under the oracle arm have been saved; `N`, `default` arm (`beta = 5e-5`) and 10 new base landscape (900 set) are `Amendment 4` to be run items to be run (this plan is self-sufficient for the subsets required for the stage 1 / 2A, no scheduled deadlock). | [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md#L16-L17), [L296](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md#L296), [L436](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md#L436) |
| **Predict the gap and the current situation of Reach** | The default arm 12 group `K0 − N` is `−0.05 ~ −0.65 nat/cell` (Fig. 2d all wins `N` and all wins alfak); oracle arm `K0 − N` is `−0.28` (`pool3`) and `−0.42 ~ −0.66` (`stage C`); `T − K0` is `1.25` (`pool3`) and `0.61 ~ 1.44` (`stage C`). `K0` The map retains **43%–72%** starting cells (`N`, `T` are 100%). | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md), [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md#L18-L26) |
| **Landscape error and information structure** | Small step relative zero prediction error ratio **1.225** (by interval 1.09 / 1.56 / 1.12 / 0.69 / 0.53); large step recovery **0.33** (double-ended observation `0.42`); unobserved end T4 recovery $\approx 0$ (97.66% domain state zero count); event neighborhood opposite side error rate **0.147 vs 0.029** (612 / 22,594 unilateral unit, 11 base landscape); `y0 = 0` new rise real major `t0` expected 33% is 0, median `0.04`, 99% `< 3.1`, and the default is about 5–10 cells in the middle (`B7b` increase `+0.322 / +0.137`, `K1a_wide` increase `+0.179` but steady state loss `2.3–3.7%`). | [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md#L23-L24), [PLAN_L2d_AMENDMENT_1_r2.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_1_r2.md#L157), [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L190-L234) |
| **The default parameters and calibration properties of the package source code** | `kn_e2_fit.R` `birth_rate` is not transmitted when calling `fit_sparse_joint()`, and the default value **`birth_rate = 1`** is followed; `as_alfak()` after passing fixed `n0 = 5e4, nb = 2e6`, the growth rate `log(40)/Δt` is **6.4 times with the training interval `11 / 26 / 70` days difference**; the model itself `relative_sd_model` is narrow (95% interval about covers 3/4 observed, 1/2 unobserved), the calibration formula increases `deficit = 0.6 / 1.1` and `floor = 0.009`; `predict.karst_sparse_joint_fit()` sets all `fit$dropped` to constants `observed_level`; `kn_run2_task.R` defaults `state = NULL` and `map` does not include `sd` and sampling matrix. | [../R/sparse-joint.R](../R/sparse-joint.R#L337-L362), [L992](../R/sparse-joint.R#L992), [L1453-L1457](../R/sparse-joint.R#L1453-L1457); [../R/alfak-compat.R](../R/alfak-compat.R#L439); [kn_e2_fit.R](karst_next_20261205_1433/R/kn_e2_fit.R#L43-L68); [kn_run2_task.R](karst_next_20261205_1433/R/kn_run2_task.R#L135) |

### 0.3 quarantine guard, role division and execution red line

- **Catalog and guard**: All new design notes, codes, tests, HPC scripts and isolation libraries are placed in `dev/karst_next_20261205_1433/` (prefix `kn_ua_*`, `ua_*`, `D_UA_*`), strictly follow the sequence of `R/kn_boot_guard.R` → package/source code → secondary `kn_guard_install()` → `R/kn_split_guard.R` (`kn_split_guard_start()` final installation); step 0.1 on-site verification of the actual path of `isolation/SEALED.tsv`Z and record; all task lists must contain `split == "development"` columns, and all `stage C` are additionally checked for `base_seed` to be approved development seed sets.
- ** Method blind state **: All candidate fitting and prediction plug-in statements `needs_truth = FALSE`, It is strictly forbidden to read the population object, real `f0`, Future target counting or evaluation random support `U` (`E1|support|`).
- **Zero external code dependence**: Deterministic expectation propagator `kn_ua_det.cpp` **Write strictly from the beginning according to mathematics**, do not open or copy any code files outside the allowed directory.
- **Role and model layering (follow the 2026-12-20 instruction, [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md#L69))**:
  - **Don't use Fable**; Main session, core design notes, mathematical derivation and all independent audits run on **Opus 5.6 · high**;
  - Engineering implementation and testing run on **Sonnet 5.6 · high/medium**; independent digital recomputation runs on **Sonnet 5.6 · medium**;
  - Local static inspection, verification list and HPC scheduling/monitoring run on **Haiku 5.5 · low** or **Sonnet 5.6 · low**;
  - **Writer ≠ Auditor**; At the same time, up to 1 high-strength agents; serial execution of the steps to modify the code; the production package is read-only, no commit, no push.

---

## 1. Overall roadmap and twin-stage gate

```
[Stage 0: Guard confirmation, ledger inventory, 360 sets of no-empty-out pilot freeze by rate/simulator stratification & Track 0]
         │
         ▼
[Stage 1: Double-axis notch disassembly (zero redrafting)]
  ├─ Axis II: PLAN_L2d_GAP (T-start / T-map / N-map / K-filled) + Pilot with the same denominator N-g0 / N-map-g0
  └─ Axis I: stored nodes 5 class error attribution + P0 \ R_d in fit$ dropped starting point mass ratio (decide F1c into 2A-1 No)
         │
         ▼ (G-UA-1: Tao Review the two-axis gap report)
[Stage 2A-1: No parameter adjustment factor + matching DET reference + R1 z verification list] ──[Parallel precusor <10 CPU-h: M5.0, M6.1, D_UA_INIT0]
  ├─ F4 (mean_model consistency default vs mean_g0 contrast) × F1 (F1a / F1b / F1c)
  ├─ Complement 360 set DET reference (K0-DET1 / N-DET / T-DET) + write and verify kn_ua_det.cpp from the beginning
  └─ R1 z verification form (s_model / s_floor / s_scaled / s_cal, check 95% downtime/rename rules by layer)
         │
         ▼(G-UA-2A1: Tao Review K − N, B_h and z verification form after non-partion transformation, release 2A-2)
[Stage 2A-2: F2 selective contraction + F3 post-inspective integral + conditional trigger ABM-20 and 20 grain reference + Default/Track0]
  ├─ Only to pass R1 The denominator of verification runs DET-1 / DET-20-model / DET-20-cal + Node RMSE <= 1.02 guardrail
  ├─ Only when DET-20 has a significant gain relative to DET-1, trigger 300 set (or 360 set) ABM-20 and its 20 particle reference (K0/N/T-ABM20)
  └─ Default arm double-axis comparison (K0-def / balance_level ="free" / initial_state ="free"); lock <=2 configuration according to F1→F2→F3
         │
         ▼ (G-UA-2A2 → Stage 2B in leaving 15+9/19 independent base landscape and full development set verification → G-UA-2B lock prediction layer)
[Stage 3: Two-point pure counting landscape model upgrade (access stage 2 frozen prediction layer, double-axis evaluation; deleted M6.2 and M7)]
  ├─ M1: P2 extraterritorial trend recovery (if F1c remains in stage 3, or fully integrated into predict.karst_sparse_joint_fit)
  ├─ M2: L2d decoupling trend (U2/U3/U4) + chromosome beta (stage M1)
  ├─ M3: O-L1e logarithm concave hyperbobal residual priori (H-κ / H-a)
  ├─ M4: INIT-0 New Rise major (M4a follow the existing sd + no deep dependence upper limit / M4b cut off external supply / M4c anti-backlash blood supply)
  ├─ M5: M5-cond sparse node 2D condition Gauss–Hermite skew mean/variance correction (only after M5.0 crossing the line)
  └─ Step 3-Stack: Cross-line module combination and Leave-One-Module-Out double-axis left one melting
         │
         ▼ (G-UA-3: Independent recomputation + final judgment, freeze the only candidate stack KARST-Next)
[Stage 4: Sealing confirmation set evaluation plan & backward compatible production package upgrade PR specifications] (separar approval)
```

---

## 2. Dual-axis scoring definition, layered diagnosis and anti-degradation guardrail (pre-freezing)

### 2.1 Axis I: Landscape estimation accuracy (follow [kn_measures.R](karst_next_20261205_1433/R/kn_measures.R) D1 Ver2)
- Evaluation object: the fitting model is output on `truth$nodes` (`karyotype, fitness, sd`), centralized by `km_reference_weights(nodes, min_count = 5)`, and `f <= 0` is eliminated and counted.
- Core indicators: `RMSE_d0 / d1 / d2` (and relative `K0` ratio), `R-large` (total / double-end observation / `T4` unobserved / `y0 == 0` rise major), `R-small`, 1-step non-drive edge relative zero error ratio, `Cov95_model / Cov95_cal`, `Spearman` (full node / sub-distance / `fit$dropped`), 1-step sign accuracy, `Opp_wrong_low`, `AUC_large / Precision / Recall`.
- Aggregation: Take the meden after the average value of the base landscape, 10,000 times the whole base landscape bootstrap (review 200,000 times); the official standard requires $\ge 10$ base landscape, and the display needs $\ge 5$ base landscape.

### 2.2 Axis II: Forward prediction accuracy (follow [kn_forecast_measures.R](karst_next_20261205_1433/R/kn_forecast_measures.R) E1 Ver3 and A4 §2)
- Main indicators: `LS` (`eps = 0.01`, common support `S_size`, time horizon `11 / 26 / 70` days); parallel `B_h`, `fig2d`, `W1`, `overlap_pred`, major MAE, major total mass error, `start_share`, `coverage` and missing according to `P` back to the second definition.
- **The same engine and the same repetition number iron rule (R3)**: All differences, obtainable gain $\Gamma = \mathrm{median}_{\text{base}}(\overline{\mathrm{LS}(T) - \mathrm{LS}(Y)})$, `K_new − N` and "higher than N" judgments must use the reference of ** exactly the same engine as the method to be tested and exactly the same number of repetitions** (5-seed ABM to 5-seed `K0/N/T`; `DET` to `K0-DET1 / N-DET / T-DET`; 20-seed `ABM-20` to `K0-ABM20pt / N-ABM20 / T-ABM20`).
- **Stage 1 Gap Share Special Aggregation**: The percentage of shares adopts the ratio of the ** base landscape arithmetic mean ** to ensure that the exact sum of each item is equal to 100%, and the meden is listed next to it.

### 2.3 Two time point stratified side column and second-order loss diagnosis $B_h$ (T2)
- **Double layered side column**: All main readings of axis I and axis II are additionally according to **(a) design training interval $\Delta t$** (subject to the unique design value of `0.2` step measurement, expected to be `11 / 26 / 70` days) and **(b) extrapolation multiplier $h / \Delta t$** (strictly classified as `< 1`, `[1, 3]`, `> 3` three gears, covering $h = \Delta t$ boundary) each according to a side list (only description, no judgment words, no gate).
- **Second-order loss diagnosis amount $B_h$**: Read the real future frequency $w$ and the true fitness $f$ in the scoring script, and define the normalization weight $\tilde{w}_i = w_i / \sum_{j \in S_M} w_j$ on the real survival karyotype set $S_M = M \cap \{i : w_i > 0\}$ covered by the prediction map $M$, and calculate:
  $$B_h = \frac{1}{2} h^2 \mathrm{Var}_{\tilde{w}}(\hat{f} - f), \qquad C_M = \sum_{i \in S_M} w_i$$
  $B_h$ and coverage quality $C_M$ are listed next to `LS`: if `LS` is improved and $B_h$ remains unchanged, it can be directly judged that the return comes from supporting coverage or eliminating zero probability grid, which is more accurate than the landscape value.

### 2.4 Double-axis rigid anti-degradation guardrail (No-Harm & Non-Degeneracy)
1. **Drive-free control harmless (`bg-G` and `bg-MG` separate non-mixing pool)**: The model transformation must meet N-d (1 step edge relative zero error ratio $\le 1.02$, misreporting large step rate increase $\le 0.01$, each distance `RMSE` ratio $\le 1.02$); the prediction layer change on `bg-G`, `LS(X) − LS(K0_matched)`Z on `bg-MG`, the lower limit of the 95% interval is $\ge -0.02\text{ nat/cell}$.
2. **F2 Node RMSE Body Guardrail (R1)**: The predicted value of any F2 after contraction $\tilde{f}$ (defined to all nodes of `truth$nodes`, centralized according to `km_reference_weights`), the ratio of `RMSE_d0 / d1 / d2` to `K0` must be $\le 1.02$.
3. **Sut the numerical health (N-c)**: The failure rate is not higher than `K0`, `convergence == 1` increase $\le 0.05$, and the median time-consuming $\le 2\times K_0$.
4. **Axis II Non-degeneration**: On `pool3` and `stage C`, `fig2d` must be significantly higher than the same-caliber neutral `N` (95% interval $> 0$) and relative to the same-caliber `K0` decrease $\le 0.03$; major MAE deteriorates $\le 5\%$.
5. **Legality and default arm security**: Effective unit missing rate $\le 5\%$; 100% through `fm_check_run()` (positive mass is strictly located in `U`); `K0` relative to the same definition on the default arm (`beta = 5e-5`) shall not be `worse` or `behind`.

---

## 3. Detailed implementation plan and model division table stage by stage

### 3.1 STAGE 0: GUARD CONFIRMATION, LEDGER INVENTORY, LAYERED PILOT FREEZE AND Track 0

| Step | Execution content | Acceptance standards / shutdown conditions | Model · Intensity |
|---|---|---|---|
| **0.1 Guard and environmental confirmation** | Check `HEAD`, run `scripts/kn_static_check.sh` and `R/kn_split_guard_check.R`, confirm the actual path of `isolation/SEALED.tsv` (Mac and RED), check the disk space of Mac, and write `r3` SHA-256 to the ledger. | Static and guard are all over; `SEALED.tsv` path settlement; Mac remaining disk $> 300\text{ MiB}$. | Execution: Haiku 5.5 · low<br > Review: Main (Opus 5.6 · high) |
| **0.2 Saved record inventory** | Prepare and audit `R/kn_ua_inventory.R` (through `kn_split_guard`): inventory `K0, N, T, __nodes.tsv` coverage, real design training interval list, `start_share` and $\bar{f}_{K,0}/f_0$ distribution of `pool3` (1,502), `r1` (720), `bg-G`, `bg-MG` (606) and `stage C` old 15 base main set (1,800, zero `hinge twin`), output `stage C` missing `N` / `default` make-run list. | `pool3` and `stage C` stored `K0, T` count is consistent with the original report 100%, otherwise it will stop. | Compile: Sonnet 5.6 · medium<br> Audit: Opus 5.6 · high<br> Run: Haiku 5.5 · low |
| **0.3 Stratified Landscape orthoxal Division (R4)** | Button `UA|split|<group>|<stratum>|<base_seed>` SHA-256 is sorted and extracted in the ** layer ** 360 set pilot to ensure zero emptying and each layer is not empty: <br> • `pool3`(23 base = `lit1` 8, `lit2` 7, `lit3` 8): Pilot **8 bases** = `3 + 2 + 3`(Each base is evenly extracted according to the training interval 15 set = 120 set), leaving **15 base** = `5 + 5 + 5`; `iso/chr/ctx` Spread out as much as possible; <br> • `stage C`(15 old base = 5 with ABM-alfak + 10 only Karst): pilot **6 base** = `2 (with ABM-alfak) + 4 (Karst only)`, leave **9 bases** = `3 + 6`; Write the simulator and training interval quota of the 2 dual simulator-based landscape in the 180 set to ensure that the dual simulator is not empty; <br> • `bg-G`(9 base) and `bg-MG`(12 base) separate: take **6 bases** for pilots (draw 30 set = 60 set according to the rate and training interval balance), 2B guardrail runs full 9 base / 12 base (`bg-MG` Leave the 6 base in the side column). | Output `design/tables/ua_pilot_360.tsv` And ** Pilot And Two Sets `base landscape × rate × group × simulator × training interval` Cross table**; the whole set is not empty in both tables; the whole line is passed `kn_dev_rows()`. | Compiled by: Sonnet 5.6 · medium<br > Audit: Opus 5.6 · high |
| **0.4 Track 0 Existing Capable Notes** | COMPILE `design/D_UA_TRACK0.md`: SUMMARIZE THE ZERO CHANGE PACKAGE OPTIONS AT TWO TIME POINTS (`balance_level = "free"`, `initial_state = "free"`, `fit_sparse_joint_rates()`); MULTI-TIME POINTS (`anchored / state_space / pairwise`) AND BATCH FITING ONLY LIST ONE LINE WITH "NOT IN THE SCOPE OF THIS ROUND"; RESEMIN THE M6.1 SCOPE OF APPLICATION TABLE. | The notes have been reviewed and frozen. | Compiled by: Sonnet 5.6 · medium<br > Audit: Opus 5.6 · high |

---

### 3.2 stage 1: Double-axis notch precise disassembly and `dropped` starting point mass ratio (zero refitting)

Undertake [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md), run `T-start, T-map, N-map, K-filled` on the effective units of `pool3` (1,502) and `stage C` old 15 base master set (1,800) (`stage C` missing `N` is replenished according to the principle of reuse priority and missing self-replenishment), and add `N-g0` and `N-map-g0` with the dunominator on the 360 pilot set (decision item `Q1`). Abnormal boundary rules: if `K0` there is no map, each check `"K0 fit has no map"`; if `K0` there is a map but `start_share == 0`, `K-filled / N-g0` takes the `fq` average rate and marks `fallback_fq_mean = TRUE` (the main intersection only counts `K0` the original valid unit, E1 the second definition is unified back `P`). The share is guaranteed to be added 100% by the ratio of the **-based landscape arithmetic mean**, and the median is listed next to it.

Axis I Zero simulation attribution script `R/kn_ua_axis1_profile.R` It has been saved fit and `__nodes.tsv` Output six items: (1) `fit$dropped` The proportion of nodes and RMSE; (2) ** In each set of data $P_0 \setminus R_d$ The starting point quality falls into `fit$dropped` The proportion of (summarize the median and decimal by group, and decide `F1c` Advance 2A-1 Deny, R2) **; (3) `U0` Low rate of unilateral event opposite side error and symbol reversal rate; (4) `y0 == 0` Suddenly appear major The proportion of energy and `R-large` Gap; (5) According to the diastal cells, the number of boxes `R-large / R-small`; (6) 1 Step residual deviation follows $\beta \cdot \Delta t$ Change curve.

| Step | Execution content | Acceptance standards / shutdown conditions | Model · Intensity |
|---|---|---|---|
| **1.1 Specification Freeze** | Compile `design/D_UA_STAGE1.md` (equality, abnormal boundary, mean share and median, T2 stratification and $B_h$, R2 proportion definition). | Independent review passed and locked SHA-256. | Design: Opus 5.6 · high<br > Audit: Opus 5.6 · high (another agent) |
| **1.2 Coding and Testing** | Compile `R/l2d_gap_*.R`, `R/kn_ua_axis1_profile.R` and `R/tests/test_l2d_gap.R` (full map identity test, residual $\le 10^{-12}$ test). | All single tests passed; independent code and isolated audit passed. | Realization: Sonnet 5.6 · high<br > Audit: Opus 5.6 · high |
| **1.3 80 set pilot verification** | In RED, run 80 set verification and check now save `T, N, K0` by bit and calculate the unit price. | Failure to reproduce or missing $> 5\%$ is downtime. | Operation: Haiku 5.5 · low |
| **1.4 Full volume group operation** | Operation stage 1 full `L2d-GAP` member + 360 set `N-g0/N-map-g0` + axis I attribution. | Failure rate $\le 5\%$; `sacct` registration, overestimated `1.5×` downtime. | Operation: Sonnet 5.6 · low |
| **1.5 Independent recomputation and report** | The independent script recalculates the total share, median, $B_h$, T2 layer and `dropped` starting quality ratio; writing stage 1 report. | The two sets of scripts are consistent with $10^{-12}$. | Recomputation: Sonnet 5.6 · medium<br > Report: Opus 5.6 · high |
| **1.6 Gate `G-UA-1`** | Summary axis I/ axis II notch ratio and `dropped` starting point mass median ratio in `P0 \ R_d` (whether $\ge 10\%$). | **Downtime and hand over to Tao for review**. | Main (Opus 5.6 · high) → Tao |

---

### 3.3 parallel leading diagnosis (`< 10` CPU-h, parallel with stage 1, zero TMB modification)

| Step | Execution content | Acceptance standards / shutdown conditions | Model · Intensity |
|---|---|---|---|
| **P-M5.0 (2D local skewed feasibility)** | At O-L1d Freeze 12 Case pilot Use it `objective$env$f(full_par, order = 0L)` Measure with instruments: (a) Thousand-dimensional global PSIS of $\hat{k}$ Degradation rate; (b) **2D Local conditions Gauss–Hermite Find the product (`M5-cond`) **—— Maintain the conditional Gaussian block mapping of the sparse precision matrix in the joint mode, only for $y_{0,i} + y_{1,i} \le 2$ or `flat_direction` The node is in the local $(\zeta_i, g_i)$ Do it $5 \times 5$ (Sensitive test $7 \times 7$) Find the product. | A single set of time-consuming $\le 0.5\times$ is originally fitted and the numerically stable, and the square error and coverage rate of sparse nodes are significantly improved, so that it is qualified to enter the 3 application stage in `G-UA-2B`. | Design: Opus 5.6 · high<br > Realization: Sonnet 5.6 · high<br > Operation: Haiku 5.5 · low |
| **P-M6.1 (first-order model scope judgment, R5)** | **Permanently delete M6.2 and `build/ua_substep/`**. On the `r1, lit1, lit2, lit3, lit4` × `dt = 11, 26, 70` sky grid, compare [.../src/sparse_joint_model.h](../src/sparse_joint_model.h#L9-L11) first-order forward and accurate multi-step recursive with 2-step buffer shell, output: (a) the expected proportion of the second-time point cells falling outside the fit domain; (b) `(rate, interval)` application range table of the first-order adaptation deviation $> 5\%$. | The output scope table is directly classified into `D_UA_TRACK0.md` and user documents, ** without triggering the development of new dynamic kernels**. | Specification: Opus 5.6 · high<br> Implementation: Sonnet 5.6 · high<br> Recalculation: Sonnet 5.6 · medium |
| **P-M4 (`D_UA_INIT0.md` Math Notes, R6)** | Write `design/D_UA_INIT0.md` And independent mathematical audit, strictly including three groups of candidates (only acting on `y0 == 0 & y1 > 0` Rise clone, never change `y0 > 0` State): <br>• **`M4a(i)`**: Pure R The prior of layer recovery is consistent with the unseen karyotype `log(depth[1]) + initial_frequency[[1]]`, ** Use the existing `sd = initial_frequency[[2]] = 3`** (Don't add 3.5); <br>• **`M4a(ii)`**: Pure R Layer application ** It has nothing to do with depth. ** The upper limit of Poison's zero observation $\min(\log(y_1 N_0/N_1),\, \log 3)$ (On account of $P(y_0=0\mid\lambda)=e^{-\lambda}$ of 95% Upper boundary and `PLAN_Ver6.md:230-231` of 99% Rank `< 3.1`); <br>• **`M4b` (Cut off the external supply) ** and **`M4c` (Allow `y0 > 0` Neighbour major Face `y0 = 0` major Give blood) **: Give `M4c` Zero new additions `(zeta, g)` Hessian Strict proof of non-zero yuan, ** And focus on solving the original `balance` Long `history` The formula is favorable to drive $d_j > d_p$ Present $+(d_j - d_p)h$ Mathematical problems of exponential backphagy ** (Construct a short emergent window or pair $(d_j - d_p)_+$ Truncated safety supply formula). | Independent mathematical review `PASS`, waiting for `G-UA-2B` to decide whether to enter the isolation construction. | Mathematics: Opus 5.6 · high<br > Audit: Opus 5.6 · high (another agent) |

---

### 3.4 Stage 2A (2A-1 → Gate `G-UA-2A1` → 2A-2): Prediction End Transformation and Matching Reference Verification

#### Key technical specifications (frozen in `design/D_UA_STAGE2A.md`)

1. **Return to re-package `R/kn_ua_fit.R`**: Re-run `karst::fit_sparse_joint()` with the same seed and input, and check the original `map$mean` on the original `R_d` and the stored `K0` are consistent with the same architecture (cross-architecture $\le 10^{-8}$); outflow divisor plus protection $v_i = \max(2 P_{ii} - 1,\, 0.05)$ (trigger included in the log). Export at the same time on the user's visible support $M_{\text{ext}} = R_d \cup P_0$ (**100% must fall into `U`, never read `U`**):
   - Point estimation: `mean_model` (`n0 = NULL, nb = NULL`, **consistent default, T3**) and `mean_g0` (`n0 = 5e4, nb = 2e6`, contrast);
   - Double set of $M = 50$ group (25 pair symmetrical mirror image) joint post-sampling: `draws_model` (excluding `extra` calibration expansion term) and `draws_cal` (standard `as_alfak()` including `extra` item);
   - `sd_model_x0` (the standard deviation of the pure model aftertest calculated by the weighted mean of `draws_model` relative to the starting point of the same column $\bar{f}_0^{(m)}$).
2. **Factor F1 (including `F1c`, R2)**:
   - `F1a (K-filled)`: $R_d \cup P_0$, assign the constant $\bar{f}_{K,0}$ to $P_0 \setminus R_d$;
   - `F1b (K-start-pred)`: $R_d \cup P_0$, all assigned with the current version of `predict.karst_sparse_joint_fit()`;
   - **`F1c (dropped uses trend_centered)`**: At this stage, 1 was measured $P_0 \setminus R_d$ in `dropped` The median ratio of starting point quality $\ge 10\%$ Enter 2A-1 by default (otherwise stay in the stage 3). Pure prediction end R function (zero re-remimation, zero TMB, switch off and `F1b` Position-by-place): Yes `fit$dropped` Only take the dose + curvature linear prediction $\eta_{\text{dc}}(k) = \sum_c \hat\beta_{1,c}(k_c - \bar{x}_c) + \sum_c \hat\beta_{2,c}(k_c - \bar{x}_c)^2$ And centralize to `observed_level`:
     $$\hat{g}_i^{\text{C1}} = \texttt{observed\_level} + \Bigl(\eta_{\text{dc}}(k_i) - \bar{\eta}_{\text{dc},\text{dropped}}\Bigr)$$
     (`|fit$dropped| <= 1` Return at the time `observed_level`).
3. **Factor F4 (T3)**: Because `kn_e2_fit.R` uses the default `birth_rate = 1`, and `mean_g0` jumps 6.4 times with the training interval `11 / 26 / 70`, so the fixed **`mean_model` is the consistency default, `mean_g0` is the comparison**, and the training interval is reported in layers, and the pilot `LS` is not selected.
4. **Batch deterministic expectation propagator realized from the beginning `src/kn_ua_det.cpp` (R8-3)**: Do not refer to any files outside the allowed directory, according to the expectations of the walking conditions. $b_i(n) = \mathbb{E}[\min(\mathrm{Poisson}(n a_i), n)]$ (Linear interpolation of fractional cells; also with closed sensitivity $x_i\min(a_i, 1)$), Copy independent mismatch kernels one by one (enumerate to $m_{\max}$ Error and report the upper bound of the remaining items, and never return to the cross-boundary quality.), Single dataset ** Build a kernel across once `M` Group sampling and reuse **, `KE2$abm` Parameter (`2e5 / 2e7 / dt=0.1 / cull=0.01`) Realization; unit test compulsory and `alfakR::predict_evo` (`f93b2d2`) Check the one-step expectation, zero-body copy rules and initial whole.
5. **Factor F2 (R1 three-point mother and downtime rule)**:
   - Calculate $\delta_i$ and four denominators in the `relative_fitness` scale (or unified into the map scale after division by `v_i`):
     1. **`s_model`**: Pure model post-test `sd_model_x0`;
     2. **`s_floor`**: $\sqrt{s_{\text{model}}^2 + \bigl(\texttt{floor} \cdot \texttt{birth\_rate} \cdot (1 + \texttt{shell}) / v_i\bigr)^2}$, Take the present value in the package `floor = 0.009` ([../R/sparse-joint.R](../R/sparse-joint.R#L362));
     3. **`s_scaled`**: Normal approximate scaling based on packet coverage description (`../R/sparse-joint.R:341-342`) (observed `1.7 × s_model`, unobserved `2.9 × s_model`, ineffective upper bound);
     4. **`s_cal`**: Calibration `sd` containing `deficit = 0.6 / 1.1` (only enter the verification form to prove the upper boundary behavior, do not spread blindly).
   - **R1 `z` Checklist downtime/rename change rules (pre-freeze)**:
     - The overall downtime inspection is weighted according to **starting point quality $x_0$**; in the hierarchical inspection (major, observed minor, in-domain unobserved neighborhood, extra-domain nodes), ** the observed layer reports the starting point quality weighting and the proportion of equal weighted nodes at the same time, and the unobserved layer reports the proportion of equal weight nodes ** (avoidance the unobserved layer `0/0`);
     - If the overall starting point mass $\ge 95\%$ falls into $w \ge 0.9$ under a certain denominator, it is recorded as "no effect", and the denominator F2 will not spread;
     - A layer of $\ge 95\%$ node falls into $w = 0$ → is recorded as equivalent "the layer is neutral", and there is no `z` arm in this name.
     - If all the valid denominators are "ineffective" or degenerate into layer switches → Trigger the shutdown direction Tao Report (it will be decided at that time whether to consider T4 Alternatives, please refer to the notes.: [../R/sparse-joint-own.R](../R/sparse-joint-own.R#L265-L303) It only covers about ~9 A node in the observed domain and no built-in SE).
   - Weight: `F2-JS` ($w_i = \max(0, 1 - c/z_i^2)$, $c = 2$, sensitive $c = 1, 4$) and `F2-Tier` (observed $c = 2$; unobserved $c = 4$ and negative offset downbound $\tilde{\delta}_i \ge -\max(2 s_i, 0.05)$); F2 all `truth$nodes` after contraction must pass through the body **`RMSE_d0 / d1 / d2 <= 1.02`** guardrail.
6. **Factor F3 and reference of the same definition (R3)**:
   - `2A-1` complete 360 set **`K0-DET1`, `N-DET`, `T-DET`**;
   - `2A-2` first test `DET-20-model`, `DET-20-cal` and `F2 + DET-20` on the cheap `DET` (in addition, 60 set verification $M = 50$ and $M = 20$ difference $\le 0.005$ are selected);
   - **Conditional trigger `ABM-20` and its 20 grain reference**: Only when `DET-20` relative `DET-1` is `better` in at least one main set (`pool3` or `stage C`) and the other set does not have `worse/behind`, on `pool3 + stage C`'s **300 sets** (or 360 set, see `Q3`), reuse the stored 5 grains + supplement 15 grain to run **`K0-ABM20pt`, `N-ABM20`, `T-ABM20`** (about 650 – 770 CPU-h) and the corresponding `ABM-20` candidate arm.
7. **2A winning configuration selection rules (pre-freeze, R3 + T3 unified)**:
   - `F4 (mean_model)` is fixed as the consistency default; **`F1 → F2 → F3`** factor-by-factor ladder test in order;
   - Every time a factor is added, the new configuration must meet all §2.4 Guardrail (including F2 Node `RMSE <= 1.02`), And under the reference of the same engine and the same number of repetitions, the configuration that does not add this factor is `pool3` (8 Base) and `stage C` (6 Base) on ** None of them `worse / behind`**, Oh ** At least one episode is `better` And the other episode is at least `ahead` (95% Section of a normal route $> 0$) **; Those who have fewer factors;
   - Lock up to **2 frozen configurations** (1 DET configuration + 1 native ABM configuration, or choose one) to promote 2B.

#### Stage 2A Step-by-step implementation and model division table

| Step | Execution content | Acceptance standards / shutdown conditions | Model · Intensity |
|---|---|---|---|
| **2A.1 Specification Freeze** | Write `design/D_UA_STAGE2A.md` (F1a/F1b/F1c, F2 quarter mother and R1 shutdown threshold, `kn_ua_det.cpp` mathematical specification, F3 condition trigger, winning rule, T2 layer and $B_h$). | Independent review passed and locked SHA-256. | Design: Opus 5.6 · high<br > Audit: Opus 5.6 · high (another agent) |
| **2A.2 coding and single test** | Serial writing `R/kn_ua_fit.R`, `R/kn_ua_f1c.R`, `R/kn_ua_shrink.R`, `src/kn_ua_det.cpp`, `R/kn_ua_propagate.R` and `R/tests/test_kn_ua_*.R` (including `F1c` closed bit-by-bit identity, `kn_ua_det` one-step expectation alignment with `predict_evo`, outflow divisor lower bound test). | All single tests passed; independent code and isolated audit `PASS`. | Realization: Sonnet 5.6 · high<br > Audit: Opus 5.6 · high |
| **2A.3 40 set timing batch** | In RED, run 40 set blind timing batch, and actually measure `mean_model` 5-seed ABM, `DET-1 / DET-20` and `ua_bundle` export unit price. | Re-evaluate the budget of 2A-1 and 2A-2; if the upper limit is exceeded, it will be reported to stop Tao. | Operation: Haiku 5.5 · low |
| **2A.4 Stage 2A-1 Main Run** | 360 set pilot run `ua_bundle` redraft (forced regression verification) + `F1a / F1b / F1c × (mean_model, mean_g0)`'s 5-seed ABM and DET-1 + `K0-DET1 / N-DET / T-DET` + `stage C` pilot `N` supplement + **R1 `z` verification form**. | The regression is consistent by bit; the failure rate is $\le 5\%$; generate R1 verification list, $B_h$ and T2 hierarchical table. | Operation: Sonnet 5.6 · low<br > Checklist: Haiku 5.5 · low<br > Recomputation: Sonnet 5.6 · medium |
| **2A.5 Door Control `G-UA-2A1`** | The main session reports 2A-1 parameter-free factor results (`K − N` remaining gap after `F1c + F4`, $B_h$ change) and R1 verification sheet whether the shutdown/renaming rule is triggered. | **Downtime delivery Tao release 2A-2** (If the R1 trigger is invalid, Tao decides whether to skip F2 or discuss T4). | Main (Opus 5.6 · high) → Tao |
| **2A.6 Stage 2A-2 (DET Contraction/Intal + Default/Track 0)** | Only for the effective denominator of R1, run `F2` (including node `RMSE <= 1.02` inspection) and `F3-DET20` (`model / cal`); synchronously run 360 set default arm (`K0-def`, `balance_level="free"`, `initial_state="free"` axis I + axis II comparison). | Independent recomputation is consistent with $10^{-12}$; check whether the `ABM-20` condition is triggered. | Operation: Sonnet 5.6 · low<br > Compound calculation: Sonnet 5.6 · medium |
| **2A.7 condition trigger `ABM-20` and 20 particle reference** | **Only runs when `DET-20` is relative to `DET-1` over the trigger threshold.**: In the 300 set (or 360 set), make up for the `K0-ABM20pt / N-ABM20 / T-ABM20` and win the `ABM-20` arm. | The comparison with the same engine and the number of repetitions is complete; `sacct` registration. | Operation: Sonnet 5.6 · low<br > Compound calculation: Sonnet 5.6 · medium |
| **2A.8 Stage 2A Report and Gate `G-UA-2A2`** | Lock up to 2 configurations according to the frozen `F1 → F2 → F3` selection rules and write reports (including T2 layering and $B_h$). | **Downtime handover Tao release stage 2B**. | Report: Opus 5.6 · high<br> Review: Sonnet 5.6 · medium |

---

### 3.5 stage 2B (full independent reserve base landscape verification, release after `G-UA-2A2`)

- **Main confirmation development reading (completely not participating in 2A screening leaving base landscape)**: `pool3` leave **15 base** (`5+5+5`) + `stage C` leave **9 old base** (`3+6`; if `Amendment 4` stage 3 is completed, it is **19 base**); full development set and separation without drive `bg-G` (9 base) / `bg-MG` (12 base) side by side, oracle and default arms, the same definition compared with `K0`, `N`, `T` and `A*` (alfak).
- The step is the same as the 2A specification: task list audit (Opus 5.6 · high) → batch operation (Sonnet 5.6 · low) → independent script recomputation to $10^{-12}$ (Sonnet 5.6 · medium) → report and gate **`G-UA-2B`** (Opus 5.6 · high → Tao).

---

### 3.6 Stage 3: Two-time point pure counting landscape model upgrade (module-by-module release after `G-UA-2B`)

At this stage ** M6.2 and M7 (M7a/M7b) ** have been permanently removed, and 5 modules that strictly focus on two time points pure counting are retained. All access stages 2 freeze prediction layer do double axis (axis I + axis II) 360 set pilot evaluation, and the crosser is integrated into `Step 3-Stack`Z to leave a melting:

| Module | Targeting problems and lifting axis | Realization and key points of gate | Model · Intensity |
|---|---|---|---|
| **M1 (exterritorial trend recovery)** | `fit$dropped` constant flattening → out-of-domain direction and smoothing RMSE (if `F1c` has won in 2A-1, the integration of `predict.karst_sparse_joint_fit(dropped_mode = ...)` and covariance sampling in the package is completed here) | Isolated construction `build/ua_p2/`, default `"level"` bit-by-bit constant; simulate self-evaluation according to this catalog, do not lead to external conclusions. | Realization: Sonnet 5.6 · high<br > Audit: Opus 5.6 · high |
| **M2 (L2d decoupling trend + chromosome `beta`)** | Low lateral error (`0.147 vs 0.029`) and chromosome length deviation → neighborhood direction and unbiased | Directly reuse `lib_l2d_form3` (`U2` / `A4` winning form) and `kn_l2d_rate.patch`, access stage 2 freeze prediction layer measurement real double-axis gain. | Integration: Sonnet 5.6 · high<br > Audit: Opus 5.6 · high |
| **M3 (O-L1e logarithm concave hyperbobo residual prior)** | Gaussian `σ4` flattening step to `0.33` → step numerical recovery `R-large` | Strictly obey [PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md) gate; after crossing the line, the access stage 2 predicts the complementary gain of the layer measurement. | Integration: Sonnet 5.6 · high<br> Audit: Opus 5.6 · high |
| **M4 (`INIT-0` new rise major)** | `y0 = 0` New rise major Fitness is underestimated (`B7b` ceiling `+0.322/+0.137`) | According to the audited `D_UA_INIT0.md`, implement `M4a(i)` (follow `sd = 3`), `M4a(ii)` (`log 3` upper limit), `M4b` (cut off external supply) and anti-backphage `M4c` (blood supply); require `bg-G` / `bg-MG` RMSE increase $\le 1\%$, and measure `M4 + M3` joint harm reduction. | Realization: Opus 5.6 · xhigh / Sonnet 5.6 · high<br> Audit: Opus 5.6 · high |
| **M5 (`M5-cond` 2D local skewed correction)** | Sparse low counting node MAP bias and Laplace interval are narrow | **Only start after `P-M5.0` crosses the line**; In the 360 pilot set, evaluate the sparse node RMSE, the coverage rate and `LS` after resampling. | Realization: Sonnet 5.6 · high<br > Audit: Opus 5.6 · high |
| **Step 3-Stack** | Cross-line module full combination leave one dissipation (Leave-One-Module-Out) | In leaving 15 + 9/19 base landscape and full development set double-axis judgment, eliminate the zero net incremental module; independent recomputation to $10^{-12}$ → gate **`G-UA-3`**. | Recomputation: Sonnet 5.6 · medium<br > Report/Final Review: Opus 5.6 · high |

---

### 3.7 Stage 4: Independent final review and confirmation (only started after `G-UA-3` approval)

1. Independent final agent verifies the full-link isolation log, code hash, missing rate and zero offset of pre-registration rules;
2. Submit two independent approval drafts to Tao: (a) The only frozen stack `KARST-Next` is a one-time confirmation assessment protocol on the unopened `karst_next` confirmation split; (b) 100% backward-compatible production package upgrade PR specifications.

---

## 4. Clearly excluded or closed routes (Not Pursued / Closed)

- **Closed route**: Count and reverse estimate from two time points `beta` Or noise items ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L293)); Reverse calculation of the starting point lower bound (Package S, The same document L294); Non-rogarithm concave heavy tail residual prior (Student-t / Mix / Horseshoe, O-L1d There is multi-peak competition); Local neighborhood residual scale (L3); Fixed `ρ = 1` The centralization of father and son (L4 — ** It has been closed, but it does not constitute evidence that the family has no potential. **, [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L873)); Radical chromosome screening (`K0c`); Two-step fit domain (`E2`).
- **The mathematical proof is not feasible and removed.**: **M6.2** (under the condition of sparse diagram, the singularity of the binary diagram determines that there is no two-step path falling on the existing edge, and there is no small parameter under the high `beta`; the global joint importance sampling of the thousand-dimensional hidden space.
- **Not in the scope of this round (Not Pursued in This Round)**: Global scalar contraction `S(s)` and post-prediction linear mixing `W`; external biological feature covariable (M7a); multi-time point and batch queue interaction optimization (M7b); all real data analysis.

---

## 5. Fixed constant and ledger registration form of this scheme (R8-6)

| Constant / Threshres | Numerical value | Nature and source |
|---|---|---|
| Calibration error floor `floor` (for `s_floor`) | `0.009` | Present value in the package (`../R/sparse-joint.R:362`) |
| Coverage scaling factor (for `s_scaled`) | Observed `1.7`; Unobserved `2.9` | Mathematical derivation (derived from `../R/sparse-joint.R:341-342` coverage 3/4 and 1/2 normal approximation) |
| Outflow divisor safety lower bound `divisor_floor` | `0.05` | Engineering judgment (anti-high `beta` high multiplier $2P_{ii}-1 \le 0$ zero, trigger and record log) |
| `F2-JS` contraction constant `c` | Main `2` (sensitive measurement `1, 4`); `F2-Tier` unobserved `4` | Judgment value (corresponding to AIC / experience Bayesian threshold level) |
| `F2-Tier` Unobserved negative offset lower bound | `max(2·s_i, 0.05)` | Judgment value (prevent unobserved clones from being excessively crushed) |
| R1 `z` Checklist Downtime / Rename Threshald | The starting point mass `95%` falls on `w >= 0.9` (no effect); single-layer `95%` node `w = 0` (neutral) | Judgment value (frozen at `r3`, see Q5) |
| R2 `F1c` Enter 2A-1 threshold | `P0 \ R_d` in `dropped` The median ratio of starting point quality `10%` | Judgment value (frozen at `r3`, see Q5) |
| Combined post-test sample number `M` | Export `50` (25 pair); main transmission `20` (10 pair); 60 set verification `50 vs 20` tolerance `0.005` | Judgment value |
| `M4a(i)` prior standard deviation and `M4a(ii)` upper limit | `sd = 3` (in the package `initial_frequency[[2]]`); upper limit `log 3` | The present value in the package (`../R/sparse-joint.R:1001`) and Poisson zero observation 95% mathematical upper bound |
| F2 Node `RMSE` Guardrail | `<= 1.02` (relative to `K0`) | The existing N-d tolerance (`PLAN_Ver6.md` §8.4) is used for research. |
| Practical margins and missing thresholds | Margin `0.10 · Γ̂`; Missing rate `<= 5%` | Follow `PLAN_L2d_AMENDMENT_4_r4.md` §2.1 & §2.6 |

---

## 6. Verified compute resources budget and hard downtime rules

### 6.1 layered compute resources budget (based on `L2D_hpc_actual` actual unit price; 40 set timing batch revaluation at each stage first)

| stage | Work content | Expected CPU-hours | Maximum budget | Release node |
|---|---|---:|---:|---|
| **Stage 0** | Guard verification, ledger inventory, stratified 360 set of pilot and double cross table | `< 2` | `5` | This approval and release |
| **Stage 1** | `PLAN_L2d_GAP` 4 member + `stage C` required `N` complete + 360 set `N-g0/N-map-g0` + axis I attribution | `1,800 – 2,200` | `3,800` | This approval and release |
| **Pre-diagnosis** | `P-M5.0` (12 set 2D product) + `P-M6.1` (scope of application table) + `D_UA_INIT0.md` | `< 10` | `20` | This approval and release |
| **Stage 2A-1** | 40 Set timing batch + 360 Set re-redrafting + `F1a/F1b/F1c × F4` (5-seed ABM & DET-1) + `K0/N/T-DET` + R1 `z` verification | `250 – 450` | `700` | This approval and release |
| **Stage 2A-2 (excluding ABM-20)** | 360 set `F2 + DET-20` (each effective denominator) + default arm and Track 0 comparison | `120 – 250` | `400` | Gate `G-UA-2A1` release |
| **Stage 2A-2 (conditional trigger ABM-20)** | **Triggered only when `DET-20` significantly beats `DET-1`**: 300 set (or 360 set) `K0/N/T-ABM20` (+15 grain, actual measurement `650–770`) + win `ABM-20` arm (`~250–400`) | `900 – 1,170` | `1,600` | `DET-20` cross line + Tao confirm |
| **Stage 2B** | Freeze configuration in leaving 15+9/19 independent base landscape and full development set two-arm evaluation | DET: `350 – 650`<br>ABM-20: `2,200 – 3,200` | DET: `1,000`<br>ABM-20: `4,500` | Gate `G-UA-2A2` release |
| **Stage 3** | M1–M5 door control module 360 set pilot and Step 3-Stack | `150 – 350` / Pilot Module | Gate item-by-item approval | Gate `G-UA-2B` release |

### 6.2 Hard Downtime Rules (Standing Stops)

1. Any `kn_boot_guard` or `kn_split_guard` refuses to read, or any non-`development` path/real data path appears;
2. Any regression or unit test failure (store `T/N/K0` reproduction difference, redraft `K0` deviation from `map$mean`, `F1c` closed without bit constant, phase 1 decomposition residual $> 10^{-12}$);
3. The failure rate of any array task is $> 5\%$, or the abnormal failure of a single reference line;
4. R1 `z` The verification sheet triggers the "no effect" of all females or all degraded into layer switches;
5. The timed batch revaluation budget exceeds the upper limit of the above table, or 25% progress during operation / `sacct` exceeds the registration estimate **1.5 times** at the end;
6. Mac available disk `< 300 MiB`;
7. Any frozen definitions, constants, division tables or judgment rules need to be modified;
8. Arrive at the gate `G-UA-1`, `G-UA-2A1`, `G-UA-2A2`, `G-UA-2B`, `G-UA-3`.

---

## 7. Waiting for Tao approval and adjudication (direct approval will be started according to the default item)

| Number | Adjudicate the problem | Recommended default items | Alternative options |
|---|---|---|---|
| **Q1** | What is the operating scope of `N-g0 / N-map-g0` (split rate scale stripping) in stage 1? | **Only run on 360 sets of shared pilots with the same denominator**(+~120 CPU-h) | Full amount 3,300 set equal run; or not run |
| **Q2** | `stage C` The source of `N` and `default` arm required for 1 / 2A in the previous stage? | **Priority is given to the reuse of `Amendment 4` output records, and the non-output lines will be self-supplied on the basis of the old 15 of this plan.** | Wait for the `Amendment 4` stage 2 to be completed before running `stage C` |
| **Q3** | The triggering strategy of `ABM-20` and its 20 particle reference (`K0-ABM20pt / N-ABM20 / T-ABM20`, actual measurement about 650–770 CPU-h)? | **Conditional trigger and limit 300 set (`pool3 + stage C`)**: Only run when the cheap `DET-20` in 2A-2 crosses the threshold relative to `DET-1`. | Unconditionally run on all 360 sets; or not run `ABM-20` (only use `DET`) |
| **Q4** | Do you agree to completely remove M7 (M7a + M7b) and M6.2 in this round, and implement the determimister from the beginning mathematically (do not copy external directory files)? | **All agree** (Strictly focus on pure counting at two time points and zero cross-directory isolation risk) | Keep a certain item in a separate column |
| **Q5** | R1 (`95% / 0.9`) and R2 (`10%`) freeze threshold, and T4 (two-stage experience Bayesian) will be suspended until after reading the R1 verification form? | **Freeze the threshold according to the table; T4 does not move for the time being, and will be decided by Tao after the results of the R1 verification form.** | Adjust the specific threshold or give up directly T4 |
