# KARST Comprehensive Accuracy Improvement General Scheme: Landscape Estimation Accuracy (Value & Direction) and Forward Prediction Accuracy

- **Date of compilation**: 2026-12-25 (expanded from 2026-12-24 forecast to upgrade the draft to a dual-axis general plan)
- **State**: **Draft, to be approved by Tao. No steps have been started, no homework has been submitted, and the production package has not been modified. **
- **File location**: `dev/PLAN_FORECAST_IMPROVEMENT_20261224.md`
- **Palase scope**: Approve this plan**By default, only release stage 0, stage 1, stage 2A (prediction end ablation trial run) and stage 3 zero recalculation/light compute resources pre-diagnosis (M5 sampling verification and M6.1 truncated error inspection) **; stage 2B (full prediction verification), stage 3 main realization (M1 - M7 isolation construction and array) and stage 4 (confirmation set evaluation and package integration) must be released item by item after the corresponding gate is approved by Tao.

---

## 0. Design ideas, baseline facts and fixed red lines

### 0.1 Why do you want to put "landscape accuracy" and "prediction accuracy" in the same plan?

The complete inference of KARST - the prediction chain contains two types of mutually coupled targets, but with different bottlenecks and error forms:

1. **Axis I - Landscape self-estimation accuracy (Landscape Fidelity, does not depend on forward propagator)**:
   - **Numerical Accuracy**: Distance relative fitness `RMSE` (d0 / d1 / d2), large step effect recovery slope `R-large`, small step noise ratio `R-small`, unbiased and 95% posterior interval calibration coverage.
   - **Directional accuracy (Directional Accuracy)**: The global and stratified `Spearman` rank correlation (including the extraterritorial observed karyotype `fit$dropped`), the accuracy rate of single-step adjacent symbols, the low rate of unobserved right side errors, and the large-step recognition `AUC / Precision / Recall`.
2. **Axis II - Forward population distribution prediction accuracy (Forecast Fidelity, 11/26/70 days extration)**:
   - MAIN INDICATORS: CELL-BY-CELL LOGARITM SCORE `log_score` ON THE REAL GROUP (`LS`, `eps = 0.01`, COMPARISON DEFAULT `K0`, NEUTRAL `N`, Ground truth `T` AND alfak PROMAL CONSTRUCTION `A*`);
   - Non-degradation constraint indicators: `fig2d` (moving distance Spearman $\rho$), `W1`, major frequency MAE, major total mass error, `start_share` and `coverage`.

**The root cause that must be coordinated in a unified way**:
- Only do radical contraction in the prediction layer, which may increase `LS` but destroy `R-large` and `fig2d` (degenerate to neutral);
- Only in the fitting layer to relax the residual prior (such as `O-L1b`), although `R-large` can be raised, it makes the background `RMSE` skyrocket `+29% ~ +42%`, directly blowing through `LS` in the forward propagation of the index;
- The simultaneous evaluation of the axis I and the axis II on the same set of development set denominators can not only avoid "remolishing the east wall and making up the west wall", but also fit the double axis scoring at once, greatly saving compute resources and infrastructure costs.

### 0.2 confirmed two-axis baseline facts (all from `dev/` existing reports and source code)

| Dimension | Baseline facts and observation values | On the basis of |
|---|---|---|
| **Prediction layer `K − N` and `T − K`** | `karst_next` default arm (`beta = 5e-5`) 12 group `K − N` total loss (`−0.05 ~ −0.65 nat/cell`), but Fig. 2d all wins `N` and all wins alfak; oracle arm `K − N` is `−0.28` (own `pool3`) to `−0.42 ~ −0.66` (coupled `stage C`); `T − K` is `1.25` (own) and `0.61 ~ 1.44` (coupled) | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md), [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) |
| **Forecast support cut-off (Reach)** | `as_alfak(minobs = 10)` only export `R_d`, resulting in `karst_next` coupling landscape loss **28%–57%** starting cell (only keep 43% – 72%, while `N` and `T` are 100%) | [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md), [kn_e2_forecast.R](karst_next_20261205_1433/R/kn_e2_forecast.R) |
| **Absolute split rate scale difference (Scale)** | `as_alfak(n0 = 5e4, nb = 2e6)` anchors the KARST average to `log(40)/dt_train`, and `ref_neutral` uses the real starting point weighted average `f0` | [alfak-compat.R](../R/alfak-compat.R), [kn_e2_forecast.R](karst_next_20261205_1433/R/kn_e2_forecast.R) |
| **Landscape numerical error structure** | Small-step's relative zero prediction error ratio **1.225** (no drive 7– 14 Tianda `1.56`); Dabu only recovers **0.33** (data at both ends `0.42`); `y0 = 0, y1 > 0` New rise major initial state prior is in the middle of `log(y1 * N0 / N1)` (about 5– 10 cell vs real median `0.04`), replaced with true initial state `B7b` can improve major recovery **+0.322 / +0.137** | [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md), [PLAN_Ver4.md](beyond_prior_20261205_0433/PLAN_Ver4.md), [sparse-joint.R](../R/sparse-joint.R) |
| **Landscape direction and structural bottlenecks** | 97.66% In-domain state zero observation, unobserved end T4 restores slope $\approx 0$; default `U0` increase and decrease coupling (actual measurement slope `−0.700`) makes the event neighborhood low lateral error rate `14.7%` vs `2.9%`; `fit$dropped` The observed karyotype outside the domain is all pressed into a single constant `observed_level`; fixed under high `beta`/noise `balance` can use the 1-step neighborhood sorting to `0.17–0.48` (lower than randomness) | [PLAN_L2d.md](karst_next_20261205_1433/PLAN_L2d.md), [PLAN_L2d_AMENDMENT_1_r2.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_1_r2.md), [validation/sparse_joint/README.md](../validation/sparse_joint/README.md) |
| **Laplace approximation and forward truncation** | 16.8% The stored mode has a near-flat direction (minimum characteristic value `1e-8–1e-6`), Laplace SD relative MCMC underestimates about 25%, and MAP deviates from the post-test mean under the sparse Poisson posterior; the forward equation to the mutation flux $M$ only retains the first-order disturbance | [multimode/PLAN.md](multimode_20261204_1520/PLAN.md), [sparse_joint_model.h](../src/sparse_joint_model.h) |
| **Salehi Real Data Baseline** | On the `E_AC` of the starting point that has been covered 100%, the native two points `K − N = −1.420 nat/cell`; one by one major MAE `0.0368` vs `0.0534` (K wins), but major total mass error `0.161` vs `0.140` (K negative); global scaling `S(s)` 6/6 selection `s = 0`; multiple time points `anchored` than the first and last two points **+0.507 nat/cell** | [PLAN_TWO_TIMEPOINT_RELIABILITY](PLAN_TWO_TIMEPOINT_RELIABILITY_CLAUDE_20261122.md), [PLAN_P1_FIXED_LANDSCAPE_PROPAGATION](PLAN_P1_FIXED_LANDSCAPE_PROPAGATION_CLAUDE_20261123.md) |
| **Existing storage engineering constraints** | `kn_run2_task.R` Default `state = NULL`, and `kn_e2_fit.R` only keep `map`'s `k, mean, in_domain`, **not saved** `fit`, `sd` and `landscape_posterior_samples` | [kn_run2_task.R](karst_next_20261205_1433/R/kn_run2_task.R), [kn_e2_fit.R](karst_next_20261205_1433/R/kn_e2_fit.R) |

### 0.3 Red line, isolation and governance discipline (the whole process is mandatory and effective)

- **Production package read only**: Do not change `R/`, `src/`, `NAMESPACE`, `DESCRIPTION`; do not commit, do not push; all new implementations are located in the independent research directory or isolated construction (`build/fi_*`).
- **Strict data isolation**:
  - All simulation experiments only read `karst_next` **development split**; all tables containing `split` columns must be read through `R/kn_split_guard.R`, and follow the startup order of `kn_boot_guard.R` → loading package/source code → secondary `kn_guard_install()`Z → `kn_split_guard_start()`; independent code and isolated audit must be carried through before going online.
  - **It is strictly forbidden to touch** Sealed confirmation split, Kester and any unsealed real data.
  - All candidate inference and prediction plug-ins must declare `needs_truth = FALSE`, and it is strictly forbidden to read population objects, `f0` or future target counts.
- **Add-Only and reappearable**: Do not overwrite any existing documents or results; `DRY=1` verification before synchronizing RED; all decisive numbers must be recalculated by another set of independent scripts before reporting (error $\le 10^{-12}$).
- **Red line of compute resources and disk**: Heavy fitting and prediction arrays are all running in RED (`sbatch`, first time batch and then expand, register the budget before submission, and record `sacct` after completion); Mac only has code, design notes and `< 20 MB` summary table, and the available disk is lower than `300 MiB` to stop immediately.
- **Cooperation with existing branch lines**: Stage 1 directly undertakes [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md); M2/M3 in stage 3 strictly connects [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md), `M1` and [PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md), and does not repeat construction.

---

## 1. Overall five-stage two-axis architecture diagram

```
[Stage 0: Storage Inventory, Dual-axis Benchmark Lock & Existing Package Best Practice Specification (Track 0)] ──> (G-UA-0)
         │
         ▼
[Stage 1: Accurate disassembly of double-axis notch (zero re-reassembly)]
  ├─ Axis II (Prediction): Undertake PLAN_L2d_GAP (T-start / T-map / N-map / K-filled) + Lightweight N-g0
  └─ Axis I (landscape): 5 class error source attribution based on the stored nodes prediction table (dropped/U0/t0=0/R-small/ high CIN)
         │
         ▼ (G-UA-1: Tao review the ratio of double-axis notches, confirm the weight of stage 2 and stage 3)
[Stage 2A → 2B: Prediction end 4 factor transformation (no fitting model, 360 sets of pilot → 3,300+ full volume)]
  ├─ F1 Full Starting Support (K-filled vs M_ext) ├─ F3 Post-Prediction Average Propagation (ABM-PPP vs DET-PPP)
  ├─ F2 SNR Selective Contraction (F2-JS / F2-Tier) ├─ F4 Absolute Split Rate Scale (g0 vs birth_rate)
  └─ Synchronous dual-axis evaluation + default arm balance_level ="free" comparison + optional Salehi 41 starting point mechanism review
         │
         ▼ (G-UA-2A / G-UA-2B: Freeze the winning prediction layer; check whether it has passed the neutral line & No-Harm)
[Stage 3: Landscape model layer system upgrade (main attack axis I numerical value/directional accuracy, synchronous access stage 2 prediction layer measurement axis II)]
  ├─ Tier 1 (Mature and Main Line)
  │ ├─ M1: P2 Extraterritorial observed karyotype trend recovery (C1 / T) [Extrainal direction + smooth RMSE]
  │ ├─ M2: L2d decoupling trend (U2/U3/U4) + chromosome beta (M1) [reverse direction reversal + length deviation]
  │ ├─ M3: O-L1e logarithmic concave hyperbobical residue prior (H-κ / H-a) [large value R-large]
  │ └─ M4: t0=0 New Rise major Initial Abundance Prior (INIT-0) [Rise major numerical recovery]
  ├─ Tier 2 (In-depth mechanism special topic, go through the light precusor diagnosis gate before deciding whether to expand the volume)
  │ ├─ M5: Laplace-IS / PSIS post-test mean and interval calibration [dissipate MAP bias + repair SD undervaluation]
  │ ├─ M6: High CIN × Long-distance multi-step split forward nucleus (beyond first-order disturbance M) [high beta long interval numerical deviation]
  │ └─ M7: Low-dimensional external biological prior characteristics & low-dimensional global load characteristics [Breakthrough T4 direction is 0 + ctx background]
  └─ Step 3-Stack: Leave-One-Module-Out, which won the module combination, double axis left one melting
         │
         ▼ (G-UA-3: Independent recomputation + final audit, freeze the only production candidate stack)
[Stage 4: Sealing Confirmation Set Evaluation Plan & Production Package Upgrade PR Specification] (Executed after separate approval)
```

---

## 2. Dual-axis unified scoring definition, statistical judgment and anti-degradation guardrail (pre-freeze)

### 2.1 axis I: landscape estimation accuracy index (fully follow D1 `R/kn_measures.R` and existing extended definitions)

All fit in `nodes` Node table (and extra-domain `fit$dropped` Node set) unified evaluation, according to the base landscape (`base_seed`) Take the median after aggregation and do 10,000 Sub-base landscape bootstrap (Review 200,000 times), Determinism seed key `UA|boot|<stage>|<axis>|...`:

| Sub-axis | Target | Meaning and focus on the sub-layer |
|---|---|---|
| **Numerical accuracy** | `RMSE_d0`, `RMSE_d1`, `RMSE_d2` | Centralized relative fitness RMSE at the main clone 0, 1 and 2 steps (report the relative ratio of `K0`, the smaller the better) |
| **Numerical accuracy** | `R-large` (all / both-obs / T4-unobs / `y0=0` major) | The slope of the step is restored $\sum \Delta p \Delta r / \sum \Delta r^2$ (currently `0.33`, the closer to 1, the better) |
| **numerical accuracy** | `R-small` (and no driver control `RMSE_zero_ratio`) | The relative prediction of small step error is the ratio of 0 (current `1.225`, short-term no-drive `1.56`, target pressure to $\le 1.00$) |
| **Numerical calibration** | `Cov95` and `z_var` | The real relative fitness falls into the nominal 95% interval ratio and standardized error variance (check whether Laplace underestimates ~25% improves) |
| **directional accuracy** | `Spearman_all` / `d0` / `d1` / `d2` / `dropped` | Rank correlation on full node, sub-distance and extra-domain observed karyotype (`fit$dropped`) |
| **directional accuracy** | `Sign_acc_1step` and `Opp_wrong_low_rate` | 1 step adjacent side direction sign accuracy, and unobserved low right side error rate at unilateral observation events (current `14.7%`) |
| **directional accuracy** | `AUC_large` / `Precision_large` / `Recall_large` | Identify the sorting and detection ability of the real step-driven edge |

### 2.2 axis II: forward prediction accuracy index (fully using `E1_FORECAST_MEASURES.md` and `PLAN_L2d_AMENDMENT_4_r4.md`)

- **Main indicators**: Real group cell-by-cell logarithm score `LS` (`eps = 0.01`, common support `S_size`, time horizon `11 / 26 / 70` days).
- **Justale constraint indicators**: `fig2d` (Spearman $\rho$ of `pred0` vs `base`), `wasserstein_pred` (`W1`), `overlap_pred`, one by one major MAE, major total mass error, `start_share`, `coverage`, missing return `P` second definition.
- **Determination word table**: For the reference baseline $Y \in \{K_0, A^*\}$, take 10% of the gain $\Gamma = \mathrm{median}_{\text{base}}(\overline{\mathrm{LS}(T) - \mathrm{LS}(Y)})$ as the utility margin $m = 0.10 \hat{\Gamma}$, follow `better / worse / no difference / ahead, size open / behind, size open / not decided / not read`; report the 95% interval position `above / below / not shown to differ` for the neutral baseline `N`.

### 2.3 Double-axis rigid anti-degradation guardrail (No-Harm & Non-Degeneracy Guardrails)

Any plan to advance the full amount from the pilot, or from the stage 3 to the final candidate stack, must **pass all the guardrails of the two axes at the same time**:

1. **Axis I no drive/flat control harmless (N-d)**: On `bg-G`, `bg-MG`, the error ratio of 1 step relative zero does not exceed `1.02` times of `K0`, and the increase in the false step ratio $\le 0.01$; `RMSE_d0/d1/d2` ratio is equal $\le 1.02$ (the prediction end contraction method is expected to be significant $< 1.00$).
2. **Axis I fit health (N-c)**: The convergence failure rate is not higher than `K0`, the increase of `convergence == 1` is $\le 0.05$, and the meden single fitting time is not more than `2` times of `K0` (M5 heavy weighted single-column reasoning time-consuming budget).
3. **Axis II non-degeneration (it is forbidden to rely on degradation to neutral brush `LS`)**: On the driving master set (`pool3`, `stage C`), `fig2d` must significantly exceed the neutral `N` (95% interval full $> 0$) and reduce the relative `K0` $\le 0.03$; one by one major MAE is not inferior to `K0` than `5%`.
4. **Axis II coverage and default arm safety**: Relative to `K0` the predicted missing rate of the effective unit $\le 5\%$, all outputs pass through `fm_check_run()` ($\sum q = 1$, support strictly fall within `U`); on **default arm (`beta = 5e-5`) ** of unknown real `beta`, `worse` or `behind` should not appear relative to `K0`.

---

## 3. Detailed implementation plan for each stage

### Stage 0: Storage inventory, dual-axis pilot freeze and existing package best practice baseline (Track 0)

**Estimated time-consuming**: Mac minute level + RED `< 2` CPU-hours.

| Step | Execution content | Acceptance and output |
|---|---|---|
| **0.1 Environment and isolation pre-inspection** | Verify `HEAD`, `scripts/kn_static_check.sh`, `R/kn_split_guard_check.R` and Mac disks; create a new independent working directory `dev/accuracy_improve_20261225/` (including `design/`, `manifest/`, `R/`, `hpc/`, `tests/`), register this scheme SHA-256. | All static checks are passed; disk $> 300\text{ MiB}$; zero modification of existing files. |
| **0.2 RED record and node ground truth inventory** | Write a read-only inventory script (by `kn_split_guard` + independent audit), verify the completeness of `K0`, `N`, `T` records and `__nodes.tsv` stored on `pool3` (1,502), `stage C` (2,700), `bg-G`/`bg-MG` (606); statistics `start_share` and $\bar{f}_{K,0}$ vs `f0` distribution, and `y0 == 0` new rise major and `fit$dropped` coverage ratio. | Output `manifest/inventory_summary.tsv`; missing $> 5\%$ is down. |
| **0.3 Freeze 360 Set dual-axis sharing pilot set ** | According to certainty SHA-256 Metal bolt (`UA|pilot|<set>|<base_seed>`) Whole-base landscape sampling and freezing **360 Set of pilot development set **: `pool3` 120 Case (12 base landscape × 10 Set, balance `iso/chr/ctx` and `lit1/lit2/lit3`) + `stage C` 180 Case (10 base landscape × 5 Coupling gear × Have / No incident) + without drivers `bg-G`/`bg-MG` 60 Case (10 base landscape × 6 Case); Another mark is high. CIN (`lit3`) And contain `y0 == 0` Suddenly appear major The sub-layer of. | Freeze `manifest/pilot_360.tsv` And its SHA-256, The whole line of scriptures split guard confirmed `development`. |
| **0.4 Existing Package Function Best Practice Benchmark Sorting (Track 0)** | Form a user-oriented existing capability configuration quick check table, and directly include `balance_level = "free"` and `initial_state = "free"` in the 360 pilot default arm as a zero code change comparison, and synchronously summarize the existing verification boundaries and trigger conditions of multiple time points (`anchored` / `state_space`) and batch (`fit_sparse_joint_cohort`). | Output `design/TRACK0_EXISTING_KNOBS.md`; identify which scenarios users can directly benefit today. |

---

### Stage 1: Accurate disassembly of double-axis notch (zero refitting)

**Aim**: Before modifying any fitting or prediction code, use zero-refitting to accurately disassemble the **axis II prediction notch** and **axis I landscape error composition** at the same time.

#### 1.1 Axis II Predict gap disassembly (undertake [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) + Add `N-g0`)

New members running with `K0`, `N`, `T` with the same engine, the same seed, the same `beta_forecast`:
- `T-start` (ground truth full map, only the starting cell contained in `K0`), `T-map` (ground truth cropped to `K0` map), `N-map` (`f0` cropped to `K0` map), `K-filled` (`K0` map fills in the missing starting point and assigns $\bar{f}_{K,0}$);
- **New lightweight control `N-g0` / `N-map-g0`** (The default is to run on the 360 set pilot first, and the cost is ~120 CPU-h; see the decision item `D1`): the constant $\bar{f}_{K,0}$ replaces the real `f0` on the whole map and `K0` map.

Precise unit-by-unit identity formula:
$$T - K_0 = \underbrace{(T - T\text{-start})}_{\text{starting cells lost}} + \underbrace{(T\text{-start} - T\text{-map})}_{\text{paths truncated during propagation}} + \underbrace{(T\text{-map} - K_0)}_{\text{within-map fitness error}}$$
$$N - K_0 = \underbrace{(N - N\text{-}g_0)}_{\text{difference in absolute division-rate scale}} + \underbrace{(N\text{-}g_0 - N\text{-map-}g_0)}_{\text{Reach cost under neutrality}} + \underbrace{(N\text{-map-}g_0 - K_0)}_{\text{relative-value error at the same graph and mean rate}}$$

#### 1.2 axis I landscape error source zero simulation attribution (direct reading saved fit and `__nodes.tsv`, `< 5` CPU-hours)

Directly remove the five ratios of the current `K0` landscape value and direction error from the stored development set fitting records, and provide accurate targets for the M1–M7 of the stage 3:
1. **Extraterritorial flattening loss**: `fit$dropped` node (observed from major $> 1$ step) accounts for the proportion of all observed nodes, and its current directional accuracy (constant = 0) and RMSE contribution;
2. **`U0` Opposite side pressure low loss**: On the chromosome with unilateral observed events, the error rate, direction reversal rate and RMSE ratio of the opposite side have not been observed;
3. **The initial state of the rise and loss**: major of `y0 == 0, y1 > 0` accounts for the share of all Dabu energy $\sum \Delta r^2$ and its `R-large` gap;
4. **Small step over-fitting vs large step back recovery**: `R-large`, `R-small` and `RMSE` are given according to the volume of information (the number of distant observation cells $c = 0, 1, 2\text{--}4, 5\text{--}19, \ge 20$);
5. **High CIN long-distance bias signal**: Cross-check whether the average residual deviation of 1 step neighborhood drifts with the $\beta \cdot \Delta t$ system according to `rate_level` (`r1, lit1, lit2, lit3`) × `dt` (`11, 26, 70` day).

- **Stage 1 compute resources**: About `1,500` CPU-h (`PLAN_L2d_GAP` main body) + `~120` CPU-h (360 set `N-g0`) + `< 5` CPU-h (axis I attribution).
- **Gate `G-UA-1`**: Tao Review the double-axis disassembly report and confirm the input priority of the sub-items of the stage 2 and the stage 3.

---

### Stage 2 (2A Test Run → 2B Full Volume): Prediction End Four-Factor Transformation and Biaxial Ablation

**Aim**: Assuming not changing the `fit_sparse_joint()` model equation, overcome the four major problems of Reach, small step noise index amplification, point estimation confidence and scale mismatch of the prediction layer, and strive to make `LS(K_new) > LS(N)` correct first, and at the same time test the direct improvement of SNR contraction and `balance_level = "free"`Z on the axis I landscape index.

#### 2A.1 Lightweight and compact prediction package (solve the limitations of existing `kn_run2` unstored `fit` / `sd` / `samples`)

Write the research plug-in `R/kn_fi_fit.R`:
1. With exactly the same seed as the original `K0`, count and `beta` rerun `karst::fit_sparse_joint()` (360 set only ~3 CPU-h);
2. **Forced return verification**: `map$mean` exported on the original `R_d` must be bit-by-bit with the same architecture as RED stored `K0` (cross-architecture $\le 10^{-8}$), otherwise the error will be reported and exit;
3. DERIVE THE LIGHT `fi_bundle.rds` (`< 1 MB`/SET), INCLUDING THE POINT ESTIMATE (`mean_g0`, `mean_model`) ON THE EXTENDED SUPPORT `M_ext`, NODE ATTRIBUTES (`in_rd`, `in_domain`, `is_major`, `is_parent`, `count_total`), **$M = 50$ GROUP SYMMETRIC PAIRING JOINT AUTOR QUAUTICAL SAMPLING** GENERATED BY `sparse_joint_relative_draws()` + `alfak_symmetric_columns()`, AND THE PRECISE QUATE QUATE QUALVIATION `sd_rel_x0` OF THE RELATIVE STARTING POINT WEIGHTED AVERAGE $\bar{f}_0$ DIRECTLY CALCULATED BY JOINT SAMPLING.

#### 2A.2 prediction end four factors (all pre-freeze, prohibited in 2A grid)

1. **F1 — Full Starting Point Support Extension**:
   - `F1a (K-filled)`: $R_d \cup P_0$, new starting point assignment $\bar{f}_{K,0}$;
   - `F1b (M_ext)`: $M_{\text{ext}} = (R_d \cup P_0 \cup N_1(P_0)) \cap U$ (only generated by the user's visible count, strictly fall into `U`), all use `predict(fit, M_ext)` + `correct_efflux`.
2. **F2 - Selective contraction according to the signal-to-noise ratio (simultaneously evaluate the axis I `RMSE` / `R-small` / `R-large` / `Spearman`)**:
   - Ream $\bar{f}_0 = \sum_{j \in P_0} x_{0,j} \hat{f}_j$, $\delta_i = \hat{f}_i - \bar{f}_0$, $s_i = \text{sd}_{\text{post}}(f_i - \bar{f}_0)$, $z_i = |\delta_i| / \max(s_i, 10^{-8})$;
   - Shrinkage center $\tilde{f}_i = \bar{f}_0 + w_i \delta_i$, synchronous scaling sampling deviation $\tilde{f}_i^{(m)} = \tilde{f}_i + \sqrt{w_i}(f_i^{(m)} - \hat{f}_i)$ when combined with F3 (following the empirical Bayesian posterior variance $w_i \sigma_i^2$);
   - **`F2-JS`**: $w_i = \max(0, 1 - c / z_i^2)$, mainly $c = 2$ (sensitivity $c = 4$);
   - **`F2-Tier`**: `F2-JS` ($c = 2$) is used for observed nodes in the domain; $w_i = \max(0, 1 - 6 / z_i^2)$ is used for unobserved neighborhoods and out-domain nodes in the domain, and the negative deviation is protected by the lower boundary to prevent `shell`Z and `U0` from suppressing unobserved clones.
3. **F3 - Post-post Prediction Average Spread (PPP)**:
   - The forward propagation of the front $M/2$ and the symmetrical mirror image combined with the post-post-expend landscape are respectively, and the probability scale is equal average $\bar{q}_h = \frac{1}{M_{\text{live}}} \sum_{m \in \text{live}} q_h^{(m)}$ (the definition is the same as `fm_replicate_mean`):
   - **`F3-ABM`**: Native `alfakR::predict_evo(ABM)`, $M = 20$ group sampling × 1 seed/group (with $M = 10$ sensitivity);
   - **`F3-DET`**: Reuse and check [fp_det.cpp](p1_fixed_propagation_20261123_143418/scripts/fp_det.cpp) sparse one-step condition expected thruster, respectively run `F3-DET-1` (single point mean, stripping "go to random zero probability" contribution) and `F3-DET-20` (20 group sampling integral, another draw 60 set verification $M = 50$ converge to `LS` difference $\le 0.005$).
4. **F4 - Absolute split rate scale calibration**: Compare `mean_g0` (`n0 = 5e4, nb = 2e6`) and `mean_model` (`n0 = NULL, nb = NULL`).

#### 2A.3 stage 2A melting arm, default arm comparison and optional Salehi review

- **Oracle arm 12 ladder melting** (360 set): `F1a`, `F1b`, `F1b+F2JS2`, `F1b+F2JS4`, `F1b+F2Tier`, `F1b+F3ABM20`, `F1b+F3DET1`, `F1b+F3DET20`, `F1b+F2JS2+F3ABM20`, `F1b+F2Tier+F3DET20`, `F1b+F2JS2+F3DET20`, `Best+F4model`.
- **Default arm (`beta = 5e-5`) double-axis special comparison** (360 Case): Except for the right Top 3 Prediction end candidate run default arm In addition, run an extra one **`balance_level = "free"` (+ The best prediction end) ** Compare, directly verify that it is in `beta` Mismatched ** Axis I 1 The accuracy of the direction of the neighborhood ** and ** Axis II Default arm `LS`** The double protection effect of!
- **Optional Salehi mechanism review (decision item `D4`)**: Use `fp_det.cpp` to compare `K0`, `F2JS2`, `F3DET20`, `F2JS2+F3DET20` and `N` (time-consuming `< 5` CPU-h) on the existing 41 native two-point freezing starting points of RED (117 tasks, unified extension support `E_AC`, never touch the sealed Kester).
- **2A compute resources estimation**: First run 40 set timing approved unit price, 360 set totals about **450–700 CPU-hours**.

#### 2A.4 Gate `G-UA-2A` and Stage 2B Full Verification

- **Conditions for promotion 2B**: All double-axis guardrails through the 2.3 section; raise $\ge +0.10\text{ nat/cell}$ relative to `K0` on `pool3` and `stage C` (or recover the `T − K0` notch of $\ge 25\%$ and 95% interval $> 0$); `K_new − N` notch narrows at least $\ge 50\%$; default arm does not deteriorate. Select up to **2 frozen configurations** (1 ABM engine + 1 DET engine, or choose one).
- **Stage 2B (after gate release)**: Run the frozen configuration on all 3,300+ main sets + 606 driverless control sets (oracle & default arms), ** separately report the "independent development set after excluding 2A pilot" and "full development set"**, and compare with `K0`, `N`, `T`, `A*` full definition. Predicted compute resources: redraft `fi_bundle` ~50 CPU-h + forecast `300–600` CPU-h (DET) or `1,500–2,500` CPU-h (ABM).
- **Gate `G-UA-2B`**: Lock the final prediction layer, determine whether it has crossed the neutral line, and release the model layer sub-item of the stage 3 accordingly.

---

### Stage 3: Landscape model layer system upgrade (main axis I value & directional accuracy, synchronous verification axis II linkage income)

> **Unified evaluation principle**: Each module of the phase 3 is evaluated at the same time on **axis I (landscape value & direction)** and **axis II (old default prediction layer + stage 2 winning prediction layer double definition)**. First, go through the single-module mathematical/numerical self-test and 360 set pilot gate, and then decide whether to expand and merge into the combination stack.

#### 3.1 Tier 1: High degree of maturity and main model upgrade

| Module | Targeting pain points and core lifting axis | Realize the connection between the plan and the existing branch line | Module promotion threshold (360 pilot set) |
|---|---|---|---|
| **M1 (P2 Extraterritorial Trend Recovery)** | `fit$dropped` is flattened into a single constant `observed_level` → **Main axis I extraterritorial directional accuracy + smooth landscape RMSE**, synchronous improvement `M_ext` extrapolation | In the isolated construction `build/fi_p2/`, add optional parameters `dropped_mode = c("level", "trend_centered", "trend")` for `predict.sparse_joint()` and `sparse_joint_relative_draws()` (the default `"level"` maintains bit-by-bit identity); `trend_centered` implements `C1` that has been confirmed by GRF, and completely retains the trend coefficient to the covariance transfer of the post-sampling. | The switch is consistent with the switch off; `fit$dropped` node Spearman significantly $> 0$ and RMSE decreases; no damage without drive control; raise the axis II `LS` or `W1` on low `start_share` / smooth landscape. |
| **M2 (L2d decoupling trend + chromosome `beta`)** | `U0` Increase or decrease negative coupling (low rate of opposite side error 14.7%) + uniform `beta` Ignore chromosome length → ** Main axis I Neighboring directional accuracy and unbiased ** | Directly reuse [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) (`U2` of `lib_l2d_form3` / win `U*`) and `stage M1` (`kn_l2d_rate.patch` of `W-len` / `W-lin`), access stage 2 new prediction layer eliminates the old Reach truncation of the cover-up of U-form predicted returns. | Follow the existing gate of L2d; the low rate of opposite errors has decreased significantly, and the cost of no event is `none`; the back axis of the new prediction layer II is equal to or better than `U0`. |
| **M3 (O-L1e logarithm concave hyperbobo residual prior)** | Share Gauss `σ4` flatten to `0.33` → **Main axis I step numerical recovery `R-large`** | Strictly follow the `G-L1e-1` / `G-L1e-2` gate of [PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md) (hyphobola priori `H-κ` / `H-a`, strictly logarithm concave, do not destroy Laplace); after crossing the line, the superposition stage 2 prediction layer tests the complementary benefits of "pulling up large steps + controlling small step noise". | Meet the O-L1e relative criteria (`R-large` interval $> 0$, `RMSE` ratio $\le 1.02$, through N-c/N-d and multi-starting stability check); superimposed new prediction layer does not damage the axis II `LS`. |
| **M4 (`INIT-0`: `t0=0` New Rise major Initial Preliminary)** | `y0=0, y1>0`'s major initial prior is in the 5–10 cells (real 0.04), and the compression fitness reaches `0.14–0.32` → **Main axis I rise major numerical accuracy** | Draft mathematical notes `design/D_INIT0.md` and independently review; design two sets of isolated TMB candidates for major only for `y0 == 0 & yk > 0` (never change `y0 > 0` or non-major to avoid `K1a_wide` steady-state loss) candidates: `INIT-C1` (detection limit $\mu_0 = \log(0.5)$, sensitive $\log(0.25)$, `sd = 3.0`) and `INIT-C2` (capped in the middle $\min(\log(y_k N_0/N_k), \log(1))$, `sd = 3.0`); synchronous test and M3 to reduce the side effect of RMSE of large residual prior like `B7b`. | No `y0 == 0` major dataset is bit-by-bit identity; `y0 == 0` rises major's `R-large` is significantly improved ($\ge +0.08$); no drive steady-state control `RMSE` increases $\le 1\%$ and the axis II does not degenerate. |

#### 3.2 Tier 2: In-depth mechanism topic (all adopt the two-step method of "extremely low compute resources advance diagnosis → gate → then decide whether to achieve")

##### M5: Laplace-IS / PSIS post-test mean and interval calibration correction (no model change, pure reasoning layer upgrade)
- **Problems to be solved**: (a) sparse count (0/1/2 cells) logarithm Poisson post-exical bias, MAP systematically deviates from RMSE optimal estimate (post-test mean PM); (b) Laplace SD underestimates the real af-test width of about 25%, which affects both the calibration and the post-sampling width of F2's $z_i$ and F3; (c) 16.8% mode has a near-flat direction.
- **Technical implementation (zero TMB modification)**:
  1. Take the $K = 500$ (sensitive $1,000$) group joint latent variable sample on the reconstructed TMB target with the Gausssian Laplace approximation (and the more stable degree of freedom $\nu = 5$ multivariate Student- $t$ proposed distribution);
  2. For each group evaluate the difference between the exact joint log posterior density $-\text{obj\$fn}(\psi^{(k)})$ and the proposal log density. Use **Pareto-Smoothed Importance Sampling (PSIS)** to compute normalized weights $w_k$ and the diagnostic $\hat{k}$.
  3. Only when $\hat{k} \le 0.7$ (weighted health), the output importance weights the post-test mean value $\hat{g}_{\text{PM}}$, the weighted post-test standard deviation $\hat{s}_{\text{PM}}$, and the F2/F3 of the $M = 50$ group is generated according to the weighted sampling to generate a more real post-after-sampling input stage 2; if $\hat{k} > 0.7$, it automatically returns to the original Laplace result and marks `skewed_or_flat_posterior` diagnosis to the user.
- **Pre-diagnosis (can be run after approval, expected `< 15` CPU-h)**: On the 360 pilot set, statistics of $\hat{k}$ qualification rate, single sample time consumption, **axis I RMSE improvement relative to MAP, 95% interval coverage improvement** (especially 0/1/2 cell neighborhood and flat eigenvalue samples) and **axis II `LS` change**.

##### M6: High CIN × Long-distance dynamic forward truncation error evaluation and multi-step split nucleus (beyond first-order disturbance $M$)
- **Problems to be solved**: [src/sparse_joint_model.h](file:///Users/taolee/Documents/GitHub/karst/src/sparse_joint_model.h#L9-L11) The analysis equation of the mutation plon $M$ Only keep the first-order jump; at high `beta` (`lit3 = 2.2e-3`, `lit4 = 1e-2`) × Long-horizon (`26 / 70` Tian), the two-step tasde inflow and return flow cannot be ignored, resulting in 1 Step neighborhood fitting deviation.
- **Step M6.1 Pre-diagnosis (can be run after approval, Mac/RED `< 5` CPU-h, zero TMB change)**:
  - On the `lit1–lit4` × `dt = 11, 26, 70` sky grid, compare with real landscape parameters: the expected count relative error of the current first-order formula vs accurate multi-sub-step split recursion ($K_{\text{sub}} \in \{2, 4, 8, 16\}$ step, each step applies accurate one-step analysis nucleus) on the sparse domain, and the resulting 1 step neighborhood adaptation reverse bias.
- **Step M6.2 Isolation Implementation (only release when M6.1 confirms that there is a significant deviation in the long distance of high CIN)**:
  - Introduce the adaptive sub-step number $K_{\text{sub}} = \max(1, \lceil \beta \cdot \bar{C} \cdot \Delta t / \tau_0 \rceil)$ in the isolation TMB template `build/fi_substep/` (when keeping low `beta` $K_{\text{sub}} = 1$ is consistent with the original package by bit; when `beta` is high, it is disassembled into 2–4 sub-steps and keep $O(|E|)$ sparse and AD friendly), and verify the biaxial yield in the `lit3` / `lit4` subset.

##### M7: Low-dimensional external biological prior characteristics (M7a) and multi-time point/combatch low-dimensional global interaction (M7b)
- **M7a - Experience Bayesian external prior covariable framework (the only mathematical way that can break through the unobserved T4 directional accuracy = 0)**:
  - In `design`, it is allowed to input optional low-dimensional external characteristic matrix $Z_{\text{ext}}$ (such as 1–3 column chromosome gene dose/oncogene-cancer gene score or pan-cancer prior frequency), with an independent estimable scale $\sigma_{\text{ext}}$ (weak prior similar to `log_scale`Z).
  - **Strict adaptive harmless experiment (synthesis pilot)**: In the 360 pilot set, three external characteristics were artificially constructed - (i) strong correlation (real chromosome trend + noise, $r \approx 0.7$), (ii) weak correlation ($r \approx 0.3$), (iii) ** pure random/reverse error characteristics** ($r = 0$ and $r = -0.5$). Access threshold: When there is a strong/weak correlation, the accuracy of the direction of the T4 unobserved end and the overall Spearman is significantly pulled away from 0; when it is purely random/reverse, $\hat{\sigma}_{\text{ext}}$ automatically shrinks to zero, and RMSE and `LS` worsen $\le 1\%$!
- **M7b - Low-dimensional global non-multiple characteristics (cautious activation reserved `coef_group == 3`)**:
  - **Do not enable** all 231 pairwise chromosome interactions on two-time-point data. Only for multiple time points ($\ge 3$) or a pooled cohort, test 1–2 low-dimensional global features (total aneuploid deviation $\sum_c |x_c - c_0|$ or ploidy interactions) and measure effects on direction and numerical accuracy in `ctx` (context-dependent) landscapes.

#### 3.3 Step 3-Stack: Excellent module combination and retention and melting (Leave-One-Module-Out)

Assemble the candidate stack `KARST-Next` (such as `P2 + L2d(U*) + O-L1e(H*) + INIT-0 + [M5/M6] + F1b+F2+F3`) in all modules of phase 2 winning the prediction layer and stage 3 through their respective gate, and do ** module-by-module melting** on the full development set (3,300+ main set + 606 no driver, oracle & default arms):
- After removing any module, if there is no substantial decline in **axis I and axis II**, it will be removed from the final stack to keep the model concise;
- Output a complete two-axis comparison table: `K0` vs `KARST-Next` vs `A*` (alfak) vs `N` vs `T`.

---

### Stage 4: Independent recomputation, full-link audit and confirmation of receipt (only activated after `G-UA-3` approval)

1. **Biaxial independent recomputation**: The independent script recalculates all the numbers of the stage 2B and the stage 3-Stack from the original `.rds`, and the tolerance $\le 10^{-12}$.
2. **Final audit and isolation audit**: Review the consistency of all `split` guard logs, code hash, missing rate, and pre-registration rules.
3. **Draft two deliverables and submit them to Tao for separate approval**:
   - **One-time evaluation plan for sealing confirmation set**: Lock the unique `KARST-Next` stack and make a formal confirmation on the `karst_next` confirmation split (and the Kester real queue after independent approval) that has not been opened.
   - **Production package upgrade PR specifications**: Design 100% backward compatible interface (the default call keeps the old behavior consistent on a bit, and the new capability is provided with explicit parameters, including `predict(..., dropped_mode = ...)`, `as_alfak(..., support = ...)`, `fit_sparse_joint(..., init_unseen = ..., residual_prior = ..., external_prior = ...)` and the new forward prediction interface that supports SNR contraction and posterior prediction average propagation).

---

## 4. Clearly excluded routes (falsified/closed, repeated input is strictly prohibited)

| Closed route | Historical basis | Rule out the cause |
|---|---|---|
| Counting and inverting from two time points `beta` | `beta_choice/`, `dev/realdata/beta/`, `noise/PLAN_v7.md` | Irrecognizable from drift/noise, correct `beta` data with the highest deterioration 3× RMSE |
| Two time points plus drift / NB1 over-discrete parameters | `dev/PLAN.md` (R1), `O_nb1_est`, `state_space` on neutral | It is completely mixed with choice, and neutral drift is read as choice. |
| Global sqarar contraction `S(s)` or post-predicted linear mixing `W` | `PLAN_TWO_TIMEPOINT_RELIABILITY` | Salehi 6/6 Selection `s = 0`; `W − N ≈ +0.001` not crossed the line |
| Reverse calculation of the starting point lower bound (Package S) | `karst_next` G-A | Any non-ordinary growth limit is violated by 99.6%–100% data. |
| Non-logarithmic concave heavy tail prior (Student-t / mixed / Horseshoe) | `PLAN_OL1d.md`, `REP_OL1d_N1_tables` | Destroy the single peak and Laplace (B family has a 25 competing number) |
| Radical driving screening (`K0c`) and two-step fit domain (`E2`) | `beyond_prior/PLAN_Ver4.md` | `K0c` short-term false report 26.7%; `E2` 69% hit the upper limit `5000` and burst memory |
| Full 231 interacts with two chromosomes (under two time points) | Information theory degree of freedom constraint (~9.3 normal state vs 231 parameter) | Must be seriously overfitted; only M7b low-dimensional features are allowed to be used for multi-time points/combatch |
| Shell-2 / mean regression (R3/R9), local scale (L3), `ρ=1` parent-child centralization (L4), `nlminb` restart | `dev/PLAN.md`, `karst_next` G-B, `nlminb_fix` | All have been confirmed to be invalid or have not passed the gate. |

---

## 5. Stratification of compute resources budget and hard downtime rules

### 5.1 compute resources estimation (all executed in RED through `sbatch`, each step is timed and corrected by unit price)

| stage | Main contents | Expected CPU-hours | Release conditions |
|---|---|---:|---|
| **Stage 0** | Inventory and pilot list freeze | `< 2` | This plan will be released after approval. |
| **Stage 1** | `PLAN_L2d_GAP` main body + 360 set `N-g0` + axis I zero analog attribution | `~1,620` | This plan will be released after approval. |
| **Stage 2A** | 360 set redraft + 12 arm prediction end ablation + default arm + optional Salehi review | `450 – 700` | The approval of this plan will be released (40 set timing batch first) |
| **Tier 2 Pre-diagnosis** | M5 (360 set PSIS verification) + M6.1 (first-order truncation error diagnosis) | `< 20` | This plan will be released after approval. |
| **Stage 2B** | Full verification of the winning prediction end (3,300+ main set + 606 no driver, two arms) | `350 – 650` (DET) / `1,550 – 2,550` (ABM) | Pass the gate `G-UA-2A` + Tao release |
| **Stage 3 Pilot** | M1 (P2), M2 (L2d), M3 (O-L1e), M4 (INIT-0), M5–M7 (each 360 set) | `150 – 400` / Module | Pass gate `G-UA-2B` + Tao module-by-module release |
| **Stage 3-Stack** | Full combination and one-in-one melting | Re-evaluate the stacked module and engine at that time. | Each single module passes through the gate + Tao release |

### 5.2 Hard shutdown rules (Standing Stops, if any one is touched, it will be reported to stop)

1. Any quarantine guard or `kn_split_guard` refuses to read, or touches the sealed confirmation set / Kester;
2. Return verification failure (stage 1 restores existing `T` / `N` / `K0` fails, or stage 2A re-redrafts `K0` deviates from the stored value overtolerance, or does not equal by bit when any new option is closed);
3. The effective failure rate of any array $> 5\%$, or a single abnormal failure on the reference line (`T`, `N`, `N-g0`);
4. The actual measurement `sacct` (25% progress extrapolation or end) exceeds **1.5 times** of the registered budget;
5. Mac local available disk is lower than **300 MiB**;
6. Any situation that needs to modify the freezing constant, evidence or denominator of this scheme;
7. Arrive at any planned gate (`G-UA-0`, `G-UA-1`, `G-UA-2A`, `G-UA-2B`, `G-UA-3`).

---

## 6. Expected new file list (Add-Only, zero modification of existing files)

- `dev/PLAN_FORECAST_IMPROVEMENT_20261224.md` (this unified plan)
- `dev/accuracy_improve_20261225/design/`：`TRACK0_EXISTING_KNOBS.md`、`D_FI_METHODS.md`、`D_INIT0.md`、`D_M5_PSIS.md`、`D_M6_SUBSTEP.md`、`D_M7_EXTPRIOR.md`
- `dev/karst_next_20261205_1433/R/l2d_gap_*.R` and supporting `hpc/l2d_gap_*.sh` (stage 1, undertake `PLAN_L2d_GAP`)
- `dev/accuracy_improve_20261225/R/`：`kn_fi_fit.R`、`kn_fi_shrink.R`、`kn_fi_propagate.R`、`kn_fi_psis.R`、`kn_fi_substep_diag.R`、`kn_ua_score.R`、`kn_ua_recompute.R`
- `dev/accuracy_improve_20261225/tests/`：`test_kn_fi.R`、`test_kn_ua_score.R`
- `dev/accuracy_improve_20261225/build/`: `fi_p2/`, `fi_init0/`, `fi_substep/`, `fi_extprior/` (isolation research construction, created on demand according to gate)
- `dev/accuracy_improve_20261225/hpc/`: SLURM job script, timed batch and read-only synchronization script

---

## 7. Decision items to be approved by Tao (direct approval will all be started according to the recommended default items)

| Number | Decision-making issues | Recommended default items | Alternative options |
|---|---|---|---|
| **D1** | What is the operating scope of `N-g0` / `N-map-g0` in the stage 1 (`PLAN_L2d_GAP`)? | **Only run on the 360 set sharing pilot** (Only increase ~120 CPU-h; if Scale accounts for the proportion of $> 10\%$, expand the total amount) | Full 3,300 set runs (+~1,000 CPU-h); or not run |
| **D2** | Stage 2A Shared Pilot Scale? | **360 set** (`pool3` 120 + `stage C` 180 + no driver 60, about 450–700 CPU-h) | Speed version 180 set (reducing the compute resources by half, but the base landscape range is wide) |
| **D3** | Does the stage 2A test the deterministic expectation propagator `F3-DET` (adapable to `fp_det.cpp`) at the same time? | **Yes** (Extremely low compute resources, which can strip off the contribution of "de-random zero probability" and "post-intem integral" at the same time) | Only test the `F3-ABM` of the native ABM engine |
| **D4** | Do you use `F2 + F3-DET` to review the mechanism on Salehi native two-point frozen landscape (41 starting point / 117 task, pure historical diagnosis, do not touch Kester)? | **Yes** (`< 5` CPU-h, verify the consistency of the real data mechanism in advance) | Don't do it for the time being, leave all the simulation development set. |
| **D5** | The order of confirmation plan with `L2d` (`b1`)? | **Finish the running stage first 1 + 2A** (Avoid consuming confirmation compute resources on the old prediction layer that may be replaced) | Execute in parallel with `b1` or later |
| **D6** | Will the low-cost **Tier 2 precursor diagnosis** (M5 PSIS 360 set inspection + M6.1 first-order truncation error inspection, total `< 20` CPU-h) will be carried out simultaneously in this release? | **Yes** (Zero heavy fitting/zero TMB modification, as soon as possible to figure out whether MAP bias and high CIN truncation are worth officially setting up the project) | Postpone until `G-UA-2B` and then do it later |
| **D7** | **M4 (`t0 = 0` New Rise major Initial Prior)** When to draft `D_INIT0.md` mathematical design? | **Drafting math notes in parallel with the stage 2A** (Zero HPC compute resources, after `G-UA-2B`, you can seamlessly enter the isolation construction) | Wait for `G-UA-2B` to start the design. |
| **D8** | **M7a (External Biological Prior Characteristic Framework)** Is it included in the stage 3 candidate? | **Do the synthetic adaptive harmless verification first.** (Only consider the package interface after confirming that "the wrong feature automatically returns to zero, and the correct feature pulls up the T4 direction") | This round focuses on the pure counting model, and M7a is left as the next independent version. |
