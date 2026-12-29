# KARST Next Round of Research Plan · Landscape and Prediction Accuracy of Sparse Time Series (v1.2 Final Draft)

**2026-12-29 | v1.2 final proposal for standalone execution | Baseline commit `6e8167c4964ac25f5490eabeb311630d154f9a3c`**

- **Research question**: When the user only has sparse karyotype counts (**two Time points are the main processing objects**, and the same method is required to be compatible with **4 points, 8 points and other multiple time points**) and usually does not know the true missegregation rate (default input `5e-5`), can KARST be synchronized and substantially improved:
  1. **Landscape numerical accuracy** (One step edge and each distance node RMSE, large step recovery amplitude, absolute error quantile);
  2. **Landscape Directional accuracy** (Balanced accuracy `BA`, real favorable edge recall rate, large-step sign error rate);
  3. **Prediction accuracy of future populations** (Log score, selection signal, long-horizon performance, steadily surpass the verified Route 2 under the default rate and the same support neutral baseline).
- **Single document completion rules**: This document integrates [Neon preliminary draft ](REVIEW_AND_SUGGESTIONS_KARST_ACCURACY_20261229.md), [Astra review and v1.0 scheme ](PLAN_KARST_SPARSE_ACCURACY_20261229.md) (and [independent review memo ](karst_next_20261205_1433/design/D_UA_ACCURACY_REVIEW_20261229.md)), [v1.1 revised draft ](PLAN_KARST_SPARSE_ACCURACY_20261229_v1.1.md) and **5 key technical patches** of the final independent review manuscript. **After the approval of this document, it will be the only execution specification**; developers, running agents and auditors only read this document and the source code/script named in the text, and there is no need to assemble the historical draft. Old documents are kept for review records and will not be overwritten or deleted.
- **Working status and isolation boundary**: At present, the following new experiments have not been run, and the production package, old plans or reports have not been modified. This article ** does not authorize** to open a one-time sealed confirmation set, access any real data, modify the default behavior of the production package, or automatically submit cluster jobs. The figures marked in the article are the existing development readings, and the remaining thresholds and scales are the pre-registration design values of this round.

[1. Overview of core decision-making and final patch ](#decision) · [2. Experimental matrix and three-layer data ](#matrix) · [3. Unify the estimated target and score ](#metrics) · [4. Dual-track governance, code landing point and isolation contract ](#governance) · [5. Track 1: P0 Simplified review ](#p0) · [6. Track 1: P1 Direction and constant cloud throughtx repair ](#p1) · [7. Track 1: P2 Predict support, rescue and step length ](#p2) · [8. Track 1: P3 Extraterritorial karyotype extrapolation and high CIN Dynamics ](#p3) · [9. Track 1: P4 Spatial nucleus, logarithmic concave tail and single-scale coupling trend ](#p4) · [10. Track 2: P5 Combination melting, multi-time point and V Approval and verification ](#p5) · [11. Final acceptance criteria and two-level judgment ](#acceptance) · [12. Calculation control, split-track test and start-up list ](#run)

---

<a id="decision"></a>
## 1. Overview of core decision-making and final patch

**Baseline freeze**: Take the existing default model `U0` as the landscape baseline, take the frozen `U0 + Route 2` (`mean_model` + `R_d ∪ P0`) as the prediction baseline, and keep the historical `K0` for vertical alignment.

### 1.1 Final Evolution: What does v1.2 finally integrate?

1. **Completely retained hardcore evaluation ruler (from Astra v1.0)**:
   - **Three sets of estimated targets are tidalied (`H / B / G`)**: With the main goal of deducting the same-scale net growth `G` of self-retention and outflow, eliminate the misalignment of splitting rate and net growth under high CIN;
   - **Direction anti-cheating index**: Balanced accuracy $\text{BA} = (\text{Recall}_+ + \text{Recall}_-)/2$ + real favorable edge recall guardrail + M2 large-step sign error rate;
   - **Predict the complete set of fairness**: Unified support $U^*$, the same graph and other split rate comparison `Nmatch(M)`, deployable neutral `N0` and four cover funnel tables;
   - **Mathematical rigority**: Use the recognizable neighborhood average trend soft constraint `S1` (avoiding `shell` and `curvature` coline under the single major), and the spatial nucleus strictly adopts the positive **L1 exponential core** (abandon the non-positive Mat é rn-3/2 on L1).
2. **Completely retained efficiency improvement architecture (from v1.1)**:
   - **Track 1 (light exploration track: E layer 96 set + DET fast iteration)** Completely decoupled from **Track 2 (heavy official confirmation track: D layer + independent V batch execution ABM, `T01–T11` and the second code `1e-12` recomputation)**;
   - The old UA Stage 4 only issued 1 page archiving and memorandum, and did not write the draft for the transition plan;
   - P2 extended map assignment is synchronously evaluated after fitting with `U0` and improvement, and V2 bridge increases `TV20 <= 0.02` small absolute error exemption.
3. **5 new key technical patches in the final draft of v1.2 (block the last 5 source code and mathematical vulnerabilities)**:

| Patch | The residual hidden danger of blocking | v1.2 Final Plan |
| :--- | :--- | :--- |
| **Patch 1** <br>(`P1-C` Anti-interference and mass conservation) | `v1.1` Release the consistent $\ell_+$ when traversing 6 candidates `history` (including short interval `dt`), which will make the short `history` + large $\ell_+$ false increase under the true rate `r1` /O under the arm 20× forward inflow, suppress the real favorable edge; and `log_n1` contains `major -> major` edge is not conservative | When turning on $\ell_+ \ge 0$ ** the balance history is anchored in the long history asymptotic area ** $h_{\text{long}} = \max(\Delta t, 1000/b_0)$ (it is forbidden to borrow short history $\ell_+$ to pretend to be high $\beta$, while saving 6 times the time of re-re-replication time); and compare with ** only feeding edge consistency `P1-Ca`** and ** bounded efficiency conservation core `P1-Cb`**, strictly check the double major mass conservation |
| **Patch 2** <br>(Cut off `P3A-2` into the main TMB) | `dropped` `1.4%–5.2%` only accounts for the whole picture SSE; after truncation according to `0.01 N`, there are only 1–2 valid cells left in `N=65/220`, and the `(0,2)` mutation of unsampling intermediate neonatal under high CIN violates the assumption of no inflow, and the overall trend is stuffed into the main TMB meeting. | **Close `dropped` to cut off the two-term main TMB route** (adopt v1.0 cautious boundary); hand over `dropped` (accounting for `P0` starting cell `21%–38%`) 100% to zero selection bias, zero new mutation pollution ** prediction side full observation karyotype local extrapolation** (`D3_fixed` exponential nucleus and `P4-NNGP` condition GP extrapolation) |
| **Patch 3** <br> (Coupling landscape true rate root:`U4_fixed` Upgrade) | Even if **true rate** is given, the one-step neighbor of the coupled landscape without cells is still high. `+0.053~+0.080/day`, wrong sign `17.2%`(Because of `U0` Strong lock `-0.85` Anti-coupling); and the original double scale `U4a` There are multiple starting points and twin peaks. | At `P1-C` After clearing the default rate positive bias, the single-scale fixed continuation ratio trend of ** zero new hyperparameters `P4-U4f`(Fixed opposite side continuation weight $\pi_0 = 0.5$, each chromosome only has 1 scale parameters, strictly single peak) ** upgraded to P4 official core module, specializing in the main group B |
| **Patch 4** <br> ($\hat\sigma_r$ precise attribution and `spHess` protection) | The main reason for $\hat\sigma_r \approx 0.006$ is that the secondary trend of the 46 parameter eats the smoothness of freedom instead of the zero count node; and Pseudo-Huber plummets thousands of times in the second-order conductivity of the large residual, which will impact the `spHess` variance and calibration interval of `sparse_joint_posterior()`. | Maintain the trend of tight core protection + Pseudo-Huber Release the isolation drive large steps; in [sparse-joint.R](../R/sparse-joint.R#L286-L299) Compulsory verification in the copy `spHess` Conditional number, `relative_sd_model` And the width of the calibration interval (guardrail `N-a`), Provide IRLS Stable information weight alternative |
| **Patch 5** <br> (`F-c` lock denominator and §11.2 two-level judgment) | It is difficult to change Fig. 2d denominator; D arm is forced to use `5e-5` to propagate the upper limit of physical mutation diffusion, and 12 is easy to kill by mistake. | `F-c` is strictly locked in the same starting point of **`K0` original predictable common subset ** pairing assessment; §11.2 implements **Level 1 (three-axis comprehensive statistical significant effectiveness + zero guardrail damage, must pass)** and **Level 2 (preset amplitude benchmark, combined with `DO − DD` interpretation)** two-level judgment |

---

<a id="matrix"></a>
## 2. Experimental object, three-layer data and frozen baseline

### 2.1 Experimental Design Matrix

Follow [kt_designs()](karst_next_20261205_1433/R/kn_tables_lib.R#L186). The first time of the two samples is the 0th day, and the predicted time interval (11, 26, 70 days) is always relative to ** the last training sampling **, and the training interval is separated from the predicted time interval:

| Two sampling intervals | Every time 65 cells | Every time 220 cells | Every time 640 cells |
| :--- | :--- | :--- | :--- |
| **11 day** | `T2-i1-d1` (extremely sparse pressure grid) | `T2-i1-d2` | `T2-i1-d3` |
| **26 day** | `T2-i2-d1` | `T2-i2-d2` (TRJ reference grid) | `T2-i2-d3` |
| **70 day** | `T2-i3-d1` (sparse + long interval approximate pressure grid) | `T2-i3-d2` | `T2-i3-d3` (high information long interval) |

- **Rate setting**: The true missegregation rate covers `r1 = 5e-5`, `lit1 = 1.1e-4`, `lit2 = 4.9e-4`, `lit3 = 2.2e-3`. **By default, arm D**(`beta_arm = default`) always input `5e-5` to the method; **Known rate arm O**(`beta_arm = oracle`) inputs the externally specified real $\beta$. `r1` The two arms are combined, and the weight is not repeated.
- **Landscape grouping**:
  - **Main group A (own drive)**: Retain 3 class driver (whole chromosome `chr`, context-related `ctx`, isolated karyotype `iso`), simulator and bottom map identification, main comment `lit1–lit3`;
  - **Main group B (coupling)**: `lit2` under 5 level coupling (`str / −0.50 / −0.25 / 0 / +0.25`), the same bottom chart five-level forced peer;
  - **Driverless control C1 (`bg-G`), C2 (`bg-MG`)**: Guard independently in groups, and do not mix pools;
  - **Low-rate test**: `r1` is in the own and control group, and strictly check whether there is a wrong injury when there is no mismatch;
  - **Appearance pressure test**: TRJ's `patchy` (plaste) and `structured` (structured) two-point data (26d / 220 cells), according to TRJ's own protocol single column side table;
  - **Multi-time point compatibility layer**: `S4-d2` (0/26/52/78 days) and `S8-d2` (0..182 days per 26 days), each time 220 cells, smoke inspection is done in Track 1, and Track 2 (§10.2) is officially accepted.

### 2.2 affinity table (`family_id`) and three-layer data division

First, `family_id` is constructed from the bottom landscape seed, shared airport and derived relationship. All driver/coupling variants, simulators, $\beta$, duplicate groups and training subsamples of the same base map are bound to the same `family_id`. The used base maps of the old UA, TRJ, L2d and 2B are all marked as used. In the list, `cohort` represents the data layer (`explore / development / verify`), which is strictly distinguished from the rate arm `beta_arm`.

| Data layer | Scale and sampling rules | Use and boundary |
| :--- | :--- | :--- |
| **E Layer (explore the sandbox) ** | **96 Case **: A Organize 36 (4 Speed × 9 Grid rotation 3 Drive) + B Organize 30 (5 coupling × 6 Set, must include `i1-d1 / i2-d2 / i3-d1`) + C1/C2 Unusual 9 + TRJ Plaque / Structured 12; Samples of return to each failure reason are also attached (each category $\le 5$ Case). By `SHA256("UA-ACC-v1.2|E|" + dataset_id)` Extract in ascending order and maximize the difference `family_id` | Track 1 Rapid prototype screening, mechanism melting, gradient / Multiple peak physical examination. No final confirmation of release right |
| **D layer (expanded development)** | Reuse 338 set of old pilots (including obtainable failed samples) + the rest of the used development base landscape, completely covering nine-grid, five-level coupling and C1/C2 (marked coincides with E) | Select the unique locking combination, complete the four-grid and drop-one dissipation, multi-time point verification, ABM review and V batch sample measurement |
| **V layer (independent re-check)** | Priority is given to the development base map with complete unused certification; if it is not enough, it will be created in the new independent seed naming space according to the original generator specification (the scale is frozen by D actual measured effect according to §11.3) | Track 2 One-time independent re-check (only run a single lock combination and preset baseline). ** Never re-select; the original one-time sealed confirmation set does not move throughout the whole process** |

### 2.3 Freeze baseline and reference definition

| Code name | Precise definition | Answered questions |
| :--- | :--- | :--- |
| **U0** | [fit_sparse_joint()](../R/sparse-joint.R#L989) Now default (`birth_rate = 1`, `birth_rate_log_sd = 0.05`, `major_frequency = 0.01`, `major_count = 3`, `max_states = 5000`, `shell_power = 0.85`, `shell_sd = 0.5`, `initial_state = "balance"`, `balance_sd = 1`, `balance_level = "fixed"`, `history = NULL`) | Is the landscape estimate really improved? |
| **K0** | UA historical research default prediction path (explicitly specify [KE2](karst_next_20261205_1433/R/kn_e2_lib.R#L20) parameters `minobs = 10`, `n0 = 5e4`, `nb = 2e6`, `nboot_karst = 500`, `correct_efflux = TRUE`; save the package default regression sample that does not transmit overwrite parameters to prevent confusion) | Maintain historical comparability and alignment with the old guardrail |
| **R2** | Route 2 of `U0` (`mean_model` + `R_d ∪ P0`, replay [kua2_bundle()](karst_next_20261205_1433/R/kn_ua_fit.R#L61)) | Whether to exceed the verified research prediction baseline |
| **NC** | The distribution of the last training experience `P0` remains stationary at each predicted time range | Is dynamic propagation better than standing still? |
| **N0** | Fixed `b0 = 1` and other split rates, spread from all `P0` on `R_d ∪ P0` (empty `R_d` can also be calculated) | Neutral baseline and unified failure return that can be deployed by actual users |
| **Nmatch(M)** | Share exactly the same diagram `M`, normalized starting point `P0`, $\beta$, engine and paired seed, all nodes give the candidate a weighted average split rate on `P0` | After stripping the support set and the average growth level, **the difference in relative fitness** has real predictive value |
| **N / T** | [Historical ground truth reference ](karst_next_20261205_1433/R/kn_e2_forecast.R#L124) (`N` with real growth level and survivability; `T` is the real landscape, only O arm) | How many gaps are left from the neutrality of the oracle and the true landscape? |

---

<a id="metrics"></a>
## 3. Unify the estimation target and scoring criteria (freeze the definition first, and then evaluate the candidates)

### 3.1 Three sets of estimated targets (`H` / `B` / `G`)

Calculate and store three sets of definitions for all evaluation nodes (record $k$ as the karyotype, $b$ as the split rate, $P_{kk}$ as the single split retention probability, and $\delta$ as the simulator time step length):

| Logo | Definition of estimated side and real value side | Core uses |
| :--- | :--- | :--- |
| **H (History)** | The prediction uses the original `relative_fitness`, the ground truth uses [Run 2 `nodes$rate` ](karst_next_20261205_1433/R/kn_run2_truth_lib.R#L106), and the old center, threshold and screening are retained. | Accurately reproduce historical readings, old guardrails and M2 sign error table |
| **B (split rate)** | $\hat b = \exp(\text{log\_birth\_mean})$ in the domain, the logarithm division rate is derived with the same definition outside the domain, and the ground truth is the generator `nodes$fitness`; each minus the average value according to the frozen reference weight. | Test the learning accuracy of the split rate itself, diagnose and predict the input |
| **G (Net Growth · Main Target)** | Unified mapping $G(b, \beta) = \log\!\bigl(1 + \delta \cdot b \cdot v(\beta)\bigr) / \delta$; ABM-Karst Take $v = 2P_{kk}-1$, ABM-alfak Lean on [L2d](karst_next_20261205_1433/R/kn_l2d_m1_score_Ver3.R#L130) Subtract another $\overline{\beta}_c$; It is estimated that the continuous net growth of the side substitation model itself corresponds to $(b, \beta)$ (Approach $\delta \cdot \widehat{\text{net}}_k$), The real value side substitutes the real $(b_{\text{true}}, \beta_{\text{true}})$; Report the continuous limit separately $\widehat{\text{net}}_k$ | **This round of landscape value and direction main assessment target**, thoroughly align the self-retained and outflow scales |

- **Samples that must be checked for gold standards**: 22 maintenance 2 karyotype and one-dimensional change 3 neighbor,$\beta = 0.0022$, $b$ Pass through `1` Change `1.002`, $\delta = 0.1$. Press [transfer core](../src/karst_core.h#L101) Get $P_{kk} \approx 0.90768928,\ 0.90569677$, `H` True step long appointment `+0.001818/day`, `G` True step long appointment `−0.002184/day`(Display error $\le 10^{-6}$).
- Historical `R2` propagation export continues to retain the lower denominator `max(2P_{kk}-1, 0.05)`, but `B` and `G` scores must directly read the model native `log_birth` / `net`Z, and it is forbidden to use inverse transformation after hitting the bottom as an estimate.

### 3.2 Fixed node, adjacent edge and landscape indicators

- **Fixed evaluation node and main edge**: follow [Run 2 node generation](karst_next_20261205_1433/R/kn_run2_truth_lib.R#L43) (`d0` has been observed, `d1`/`d2` samples up to 2,000) and [km_edges()](karst_next_20261205_1433/R/kn_measures.R#L232) (at least one end has been observed, the ground truth of both ends is limited, and the copy increases the direction `hi − lo` unique edge). The method side prohibits reading the evaluation node set; the hierarchical labels (`observed / unobserved`, `in_domain / dropped`, `major`) are frozen according to the original `U0`.
- **Numerical indicators**: ONE STEP EDGE `RMSE_edge = sqrt(mean((p − t)^2))`, EACH DISTANCE NODE RMSE AND PEQUITY ADAPTATION ERROR RATIO (THE DENOMINATION IS 0 NA), DEVIATION, MAE, 90% ABSOLUTE ERROR QUANT, `d0` Spearman RELATED, LAST CELL NUMBER WEIGHED `d0` RMSE, RECOVERY SLODE `R-large = sum(p*t)/sum(t^2)` (AMPLITUDE DIAGNOSIS ONLY). According to the less counting of `0 / 1 / 2–4 / 5–19 / >=20` at both ends of the edge, the number of edges of each layer, the RMSE on each side and the total share of SSE.
- **Direction indicator**:
  - **Balanced accuracy** $\text{BA} = (\text{Recall}_+ + \text{Recall}_-) / 2$(Press $t > 0$ and $t < 0$ Grouping;$p = 0$ Or abandon the non-zero judgment $t$ Counting missed, single column outstanding rate and $\lvert t\rvert \ge 0.005/\text{day}$ Sensitivity);
  - **It is protected by the edge.**: Re-arrangement to the direction of "major $\to$ neighbor" to report positive and negative recalls separately to prevent the sacrifice of real advantages by relying on the overall pressure;
  - **Large step error rate**: The threshold is followed by [km_theta ()](karst_next_20261205_1433/R/kn_measures.R#L254) $\theta = \max(3\cdot\text{median}(\lvert t\rvert), 0.005/\text{day})$, parallel M2 definition ($p\cdot t < 0$) and penalty zero definition, disassemble the two tails of too low and too high.
- **Uncertainty and cross $\beta$ stability**: Check the native model separately. SD And package calibration SD At `d0/d1/d2` of 95% Interval coverage rate and medion width; use [fit_sparse_joint_rates()](../R/sparse-joint-rates.R#L67) Give external presets $\beta$ The direction consistency and coverage of each neighboring side on the grid - Error rate curve (sensitivity range and confidence interval are strictly separated).

### 3.3 Prediction score and four coverage funnel table

For the same dataset and time interval $h$, first normalize each non-extinct repetition and then take the value of the predicted distribution $q$. In the unified complete set $S_h = U^* \cup \text{supp}(T_h) \cup \text{supp}(Y_h)$, use [fm_log_score()](karst_next_20261205_1433/R/kn_forecast_measures.R#L151) to score (natural logarithm, nat/cell):

```text
q_s(i)     = 0.99 * q(i) + 0.01 / |S_h|
LS_h       = sum_i p(i) * log q_s(i)
Delta_LS_h = LS_h(candidate) - LS_h(reference)
```

Synchronous report 640 cell target sampling sensitivity table, W1, group change direction, movement distance ratio, Fig. 2d selection signal, each major prediction error, picture coverage quality $C_M$ and relative value error $K_h$. All prediction comparisons must be output in parallel **four tables**:
1. **Plan coverage table** (The complete funnel of all pre-registered input: invalid target / no cells in the domain / fitting abnormality / no export diagram / no starting point with diagram / complete extinction / valid output);
2. **Common Success Table** (All candidates participating in the comparison and the reference are natively successful fixed intersections, single column `K0` original predictable subset);
3. **New and lost tables** (Only the new method is successful vs `N0` / `NC`, only the old method is successful, and both sides fail, with the `B/G` of the rescue set and sign accuracy);
4. **Actual usage table** (All legal future goals are entered, and when they fail, they will return in the order of `N0 -> NC` and retain the original failure mark).

### 3.4 Paired Aggregation and Whole Family Block Resampling
- Strictly match according to `(family_id, population_id, dataset_id, beta_arm, horizon, engine, repetitions, support_version)`, and the random seeds do not include candidate names.
- **Each `family_id` has equal total weight.**: First, equalize the edge and the effective time horizon in each set. LS, and then summarize it into a single `family_id` value in the design layer, and take the **median of the pairing difference/matching comparison** across `family_id`Z (it is forbidden to replace the paired median with the difference between the two sets of marginal medians).
- The confidence interval is **10,000 times of the whole `family_id` block re-sampling** (drawing all arms, speed and time horizon, without disassembling the shared base map) to take the 2.5% and 97.5% qentiles; valid `family_id` is less than 6 only report the description value, and the interval conclusion is not marked.

---

<a id="governance"></a>
## 4. Dual-track governance, code landing point and isolation contract

### 4.1 Track 1 (light exploration track) and Track 2 (heavy confirmation track) responsibilities are divided

| Dimension | Track 1: Explore R&D track (P0–P4, main running E layer 96 set) | Track 2: Official confirmation track (P5, main running D layer + independent V layer) |
| :--- | :--- | :--- |
| **Subdivision and no real value leakage** | **The highest level of death guard**: `kn_boot_guard.R` → `kn_split_guard_start()` + positive development ID white list; method side `needs_truth = FALSE`, it is strictly forbidden to touch the sealed set, real data and V batch | Same left, plus `ua_acc_lock_v1.2.tsv` exclusive freeze lock and V batch lineage audit |
| **Prediction and evaluation engine** | The main use of the ultra-fast deterministic propagator **DET** (single-wheel 96 set of extremely low-cost fast trial and error); only do one ABM bridge verification for the shortlisted expansion rules | All official comparisons are uniformly used to match **ABM5** (if the D layer 40 set detection ABM5/20 drift exceeds the standard, it will be upgraded to ABM20) |
| **Engineering and single measurement particle size** | Reuse the existing `S/R` library and compile it to `S/build/ua_acc/<hash>/` with patch isolation; run the corresponding kernel single test according to the current unlocked module | Complete `T01–T11` + full set of production package `testthat` return + independent second procedure `kn_ua_acc_second.R` full `1e-12` recomputation |
| **Candidate screening mechanism** | Allow **physical coupling mechanism package test** (such as `P1-C`, `P4-C`), and then immediately do the same stage drop-one dissipation to see the net contribution | Only the D layer is allowed to select ** the only simplest combination** to lock into the V batch, and it is strictly forbidden to re-select the secondary candidate after V is blinded. |

### 4.2 code landing point and sub-process interface contract

Make `ROOT` the repository root, `S = ROOT/dev/karst_next_20261205_1433`. All new files and patches are under `S` (`ROOT/R`, `ROOT/src` and the old result directory are strictly read-only):

- **Specifications and list**: `S/design/D_UA_ACC_v1.2.md`, `S/design/tables/ua_acc_{arms,metrics,designs,thresholds}_v1.2.tsv`
- **Guard and Inventory**: `S/R/kn_ua_acc_{guard,inventory,manifest}.R`
- **Method side (prohibited ground truth)**: `S/R/kn_ua_acc_{fit,export,map,propagate,replay}.R`, `S/src/kn_ua_acc_det.cpp`, `S/patches/ua_acc_<arm>_v1.2.patch`
- **Scoring and independent compounding side (read-only method to seal output and develop ground truth)**: `S/R/kn_ua_acc_{targets,edges,score,gate,second}.R`, `S/R/kn_ua_acc_report_check.py`
- **Cluster operation encapsulation**: `S/hpc/ua_acc_{settings,submit,array_task,job,second_job}.sh` (output to `S/results_hpc/ua/ua_acc_<batch>_v1.2/`)

The method process interacts with the scoring process by sealing the hash file, and it is strictly forbidden to fax the value of the same process:

```text
# Method process (needs_truth = FALSE, only enter whitelist count, time, given beta/b0 and method seed)
ua_acc_fit(train, beta_given, b0, fit_spec, fit_seed)
    -> fit_id, model_state, history_profile, health, sphess_diag, source_hashes
ua_acc_export_native(model_state, query_keys, export_spec)
    -> key, log_birth, net_continuous, self, relative_fitness, rel_sd_model, rel_sd_cal, b_for_forecast, flags
ua_acc_make_map(model_state, counts, support_spec, value_spec)
    -> map_id, ordered_keys, b, x0, added_keys, coverage_log
ua_acc_propagate(map, beta_forecast, horizons, engine_spec, replicate_seeds)
    -> q_by_rep, q_mean, status_by_horizon, lost_mass, trunc_warn_mass, resource_log

# Scoring process (reading method output hash and development ground truth)
ua_acc_targets(dev_truth, frozen_support_index, scoring_spec)
    -> benchmark_nodes, benchmark_edges, H_B_G, U_star, target_by_horizon
ua_acc_compare(outputs, targets, pair_keys, family_index, frozen_rules)
    -> per_unit, per_family, intervals, coverage_4tables, guardrails, decisions
```

Each falling object must have the minimum traceability field: `run_id, spec_sha, code_sha, package_sha, dll_sha, input_sha, family_id, dataset_id, arm_id, beta_fit, beta_forecast, seed_key, engine, dt, n_rep, status, reason, exit_code, cpu_s, max_rss`. The baseline and candidates are installed in the independent R library and run in the independent clean R process, check `find.package("karst")` and load DLL hash, and strictly prevent crosstalk of the same name DLL.

---

<a id="p0"></a>
## 5. Track 1 · P0: Simplified baseline review and error decomposition

### P0.1 Old UA 1 page archive conclusion and isolation self-test
- **1 page closing memo**: write `S/report/NOTE_UA_ARCHIVE_CLOSURE.md`, officially record [GM2 adjudicate ](karst_next_20261205_1433/report/NOTE_UA_GM2_Ver2.md#L17) (close M2 default path, freeze the verified `U0 + Route 2` as the baseline of this round of prediction, register [the current situation of the old compounding coverage table ](karst_next_20261205_1433/report/tables_UA_s4_coverage.tsv), do not turn on the one-time sealing confirmation set for the time being). ** No more drafting package modification specifications and sealing agreement drafts for the old `U0 + Route 2`. **
- **Guard and replay verification**: Run [kn_static_check.sh](karst_next_20261205_1433/scripts/kn_static_check.sh), [kn_split_guard_check.R](karst_next_20261205_1433/R/kn_split_guard_check.R) (5 negative cases are all rejected), check 2B historical predictable/exclusions (`635/119`, `843/237`) and `T01–T03`, `T08` basic single test.

### P0.2 GM2 Stock 338 Set Sign error Quick Reading Table (< 5 CPU-h)
- Directly read the saved 338 Set default rate fitting `fits_default/{default, balance_free, initial_free}` (Refer to [kua22_fit_file()](karst_next_20261205_1433/R/kn_ua_2a2_lib.R#L156)), Statistics on the complete pairing and the intersection of three arms respectively M2 Large step wrong sign transfer matrix (`wrong -> right`, `right -> wrong`, `wrong -> zero`, `right -> zero`), Stand side by side `H` and `G` Calibre. The number of sets of missing original objects is recorded as missing, and it is not expanded and redrafted in this step.

### P0.3 E layer 96 set construction, `H/B/G` verification and star neighborhood error decomposition
- Freeze E layer 96 set list, affinity table `ua_acc_lineage.tsv` and failure regression sample set, and check $\delta$, $\beta$ and `H/B/G` by simulator.
- After running `U0` (D/O arms) in layer E, do orthogonal decomposition for each major $m$ around the one-step neighbor $j \in J_m$ (step length error $e_{mj} = \hat\Delta_{mj} - \Delta_{mj}$):
  $$a_m = \operatorname{mean}_{j \in J_m}(e_{mj}), \qquad L_{\text{shift}}(m) = a_m^2, \qquad L_{\text{within}}(m) = \operatorname{mean}_{j \in J_m}\!\bigl[(e_{mj} - a_m)^2\bigr]$$
  $$F_{\text{shift}} = \frac{\operatorname{weighted\_mean}(L_{\text{shift}})}{\operatorname{weighted\_mean}(L_{\text{shift}} + L_{\text{within}})}$$
  At the same time, check the number of design matrix conditions (single/multiply major column), the half-sum/half-difersion error of chromosome increase and subtraction on both sides, the cover funnel and the starting point weight of `dropped` in `P0`, and output `ua_acc_shift.tsv`.

---

<a id="p1"></a>
## 6. Track 1 · P1: Two time point direction and quality conservation cloud plus repair (Patch 1 landing)

### 6.1 core mechanism and two source code-level security locks

When the real $\beta \gg \beta_0 = 5\times 10^{-5}$, the existing `U0` stuffs the 10–44 double mutation cloud into the unconstrained `shell` and `curvature`, resulting in the 32%–62% large step error; while the existing `balance_level = "free"` only amplifies $t_0$ `log_start` $e^\ell$, but makes $t_0 \to t_1$ `log_n1` stop at $\beta_0$, resulting in steady-state harmful cloning forced to be neutral $d_j \approx d_p$ in order to match the constant frequency (`R-large` only `0.055`).

In order to thoroughly fix the physical contradiction and ** never mistakenly hurt the true rate / low rate (`r1` and O arm)**, `P1-C` consists of the following three parts:

1. **Recognizable symmetrical neighborhood trend soft constraint `S1`**:
   - At [sparse_joint_problem()](../R/sparse-joint.R#L560) In the copy, for each major $m$ Both sides of the enumeration are within the legal copy number boundary and the other end is not major The symmetry of $\pm 1$ Neighbor set, construct line vector $C_m = \operatorname{mean}_j X_j - X_m$ (Never choose neighbors according to whether you observe or not.).
   - Apply smooth non-positive soft punishment to the recognizable average step length $u_m = C_m \cdot \text{coef} = \gamma_{\text{dist}} + \overline{\gamma}_{\text{curv}}$ (immune single major common line bypass):
     $$s(u_m) = \varepsilon \log\!\bigl(1 + e^{u_m / \varepsilon}\bigr) \quad (\varepsilon = 0.002), \qquad \text{penalty}_{S1} = \frac{1}{2}\operatorname{mean}_m\!\left[\left(\frac{s(u_m)}{\tau_S}\right)^2\right]$$
     The contribution is 0 when there is no effective symmetrical pairing.

2. **Security lock 1A (release the colinear crosstalk of `history` profile and $\ell_+$)**:
   - If you continue to use [sparse_joint_history_candidates()](../R/sparse-joint.R#L466) Traversal short candidates `history = dt`, Even at the true rate `r1 = 5e-5` Next, short history will also push up. $\hat\ell_+ > 0$ And increase in vain `log_n1` Forward mutational inflow suppresses the favorable neighbors of real growth!
   - **Hard rules**: Where the candidate arm with consistent cloud flux $\ell_+ \ge 0$ is enabled, ** the balanced prior history is uniformly anchored in the long-history asymptotic area** $h_{\text{long}} = \max(\Delta t,\ 1000 / b_0)$ (in addition, `3000 / b_0` sensitivity check is done in the E layer). In this way, $\ell_+ = \operatorname{softplus}(u_\ell) \ge 0$ strictly measures only **excess mutation clouds that exceed the upper limit of long-term historical equilibrium**. At the true rate, $\ell_+ \sim \operatorname{HalfNormal}(0, \sigma_\ell^2)$ (including the precise transformation term $-\log\operatorname{sigmoid}(u_\ell)$) stabilizes the pressure in $\hat\ell_+ \approx 0$, and directly saves the time of 6 multiple historical profile redrafting!

3. **Safety lock 1B (forward plust edge scope and mass conservation comparison: `P1-Ca` vs `P1-Cb`)**:
   - Because `log_start` in [sparse_joint_model.h](../src/sparse_joint_model.h#L108-L137) only traverses the `major -> non-major` feeding edge, while `log_n1` traverses all the one-step edge in the domain, the two constants are realized side by side in layer E (select the best choice and keep one):
     - **`P1-Ca` (Feeding Bianyun Consistent Version)**: Add $+\ell_+$ completely symmetrically only to the `log_start` and `log_n1` inflow terms of `major -> non-major` edge ($p < n_{\text{major}},\ j \ge n_{\text{major}}$), and the `major <-> major` edge and `net(i) = (2P_{ii}(\beta_0)-1)e^{g_i}` remain unchanged. Under the steady state, $n_j(T) = n_j(0)e^{d_p T}$ is accurately satisfied for all fed non-major, and there is zero virtual increase flust between adjacent double major.
     - **`P1-Cb` (bounded and efficient conservation kernel version)**: make $\beta_{\text{eff}} = \min(\beta_{\max},\ \beta_0 e^{\ell_+})$ ($\beta_{\max} = 5\times 10^{-3}$, single parameter $u_\ell$ calculate the first-order log kernel derivative in TMB outer layer or inner layer with smooth microquotient, synchronously update non-diagonal $P_{ij}(\beta_{\text{eff}})$ and diagonal self-retention $2P_{ii}(\beta_{\text{eff}}) - 1$), generator column and strict mass conservation, `net(i)` directly give the continuous net growth rate $\hat d_i$ (when exported to the D arm `5e-5` propagator, press $\hat b_{\text{fc}} = \hat d_i / \max(2P_{ii}(\beta_0)-1, 0.05)$ alignment propagation kernel outflow).

### 6.2 E layer experimental design (including reference, ablation and `DD/DO/OD/OO` disassembly)

| arm_id | Configuration definition | The purpose of comparison |
| :--- | :--- | :--- |
| `M00` | `U0` (`balance_level = "fixed"`, `shell_sd = 0.50`) | The original baseline |
| `M10` | `balance_level = "free"`, `balance_level_sd = 1.0`, `shell_sd = 0.50` | Present package option (according to the default SD = `1.0`, and fix the history selected by `U0` to recalculat the stripping and reselection effect) |
| `M01` | `balance_level = "fixed"`, `shell_sd = 0.10` | Only tighten `shell` |
| `M11` | `balance_level = "free"`, `balance_level_sd = 1.0`, `shell_sd = 0.10` | Now package option $2\times 2$ interaction |
| `P1-S1` | `M00 + S1` ($\tau_S = 0.02$) | drop-one: Only the trend is not positive, and there is no pressure relief valve |
| `P1-S2t0` | `M00` + Long history unilateral $\ell_+$ only enter `log_start` ($\sigma_\ell = 1.0$) | drop-one: Only repair $t_0$ initial state, no repair `log_n1` |
| **`P1-Ca`** | **`S1` ($\tau_S \in \{0.015, 0.03\}$) + Feeding side consistent long history $\ell_+$ ($\sigma_\ell = 1.0$)** | **Core coupling candidate A** |
| **`P1-Cb`** | **`S1`($\tau_S = 0.02$)+ Bounded constant kernel history $\beta_{\text{eff}}$($\sigma_\ell = 1.0$)** | **Core coupling candidate B** |

- **Must have a physical examination**: ① Double adjacent major Toy picture quality account inspection + 12 Set of pressure input 3 Initial value ($\ell_+ \in \{0.01, 0.5, 2.5\}$) and 1D Numerical integral check Laplace Error (middle $\ell_+$ Deviation $\le 0.05$); ② ** fit $\beta$ × Spread $\beta$ Four-grid diagnosis (`DD / DO / OD / OO`) **, Quantitatively measure unknown transmission $\beta$ The physical upper limit caused by `DO − DD`; ③ 4 Time point `series` Template smoke verification.
- **G1 Filter Line**: In the E layer, the winning candidate (represented as `P1*`) must achieve `RMSE_edge` in two groups of D arm A and B compared with $\le 0.98$, $\Delta\text{BA} \ge +0.02$, and the large-step sign error rate is significantly reduced and the real favorable edge recall loss $\le 1\text{ pp}$. At the same time, on O arm, `r1`Z, C1, C2, RMSE, and the $\le 1.02$ is a large increase of $\le 1\text{ pp}$.

---

<a id="p2"></a>
## 7. Track 1 · P2: Predictive support expansion, cover rescue and step length check

### 7.1 Unified Prediction Score Complete Collection `U*`
The prediction side generates the deterministic candidate chart key and freezes the hash based only on the training count; the scoring side constructs $U^* = U_{\text{old}} \cup \text{all preregistered candidate graphs} \cup \text{reference graphs}$, and extracts the complete future population $T_h$ and 640 cell sampling $Y_h$ from the development snapshot, so that $S_h = U^* \cup \text{supp}(T_h) \cup \text{supp}(Y_h)$. First verify the difference between $U^* = U_{\text{old}}$ and historical LS $\le 10^{-12}$, and then recalculate all arms and `Nmatch(M)`, `N0`, `NC`, `R2`, `N`, `T` under the same $U^*$, and decompose the inter-group quality score and the in-group composition score according to "original `R2` diagram / new nodes / rest".

### 7.2 Double-fitting base evaluation expansion chart and assignment (anti-bad fitting mistake kill good expansion chart)
For the new neighbors, select the parent node according to the descending order of the last count of `P0` and the dictionary order of the karyotype key, and enumerate the legal $\pm 1$ neighbors (do not read the sampling range or real viability of the scoring end `1–8`), ** test on the two fitting bases of `P1*` won by freezing `U0` and P1 respectively**:

| Arm | Forecast support `M` | New node (and `dropped`) assignment | Core answer questions |
| :--- | :--- | :--- | :--- |
| `Q0` | Original `R2` (`R_d ∪ P0`) | No new nodes | Replay `R2` baseline |
| `Q1` | `Q0` + former 8 one-step neighbor of `P0` starting point (new $\le 512$) | `P0` weighted average division rate (flat assignment) | `Q1 − Q0`: Pure support coverage income |
| `Q2` | Exactly the same as `Q1` | Sutting model extra-inferred assignment (`U0` trend / `P1*` trend / P4 after upgrading to local GP extratiction) | `Q2 − Q1` (that is, the core component of `Nmatch`): extrapled relative value return |
| `Q3` | `Q0` + former 32 one-step neighbor of `P0` starting point (new $\le 2048$) | Preferenced external assignment value + flat comparison with the same graph | Expand the marginal benefits of one step coverage |
| `Q4` (optional) | `Q3` + two-step neighbors of the former 2 `P0` starting point (additional $\le 512$) | as above | Only when `Q3` 70 day still has $\ge 10\%$ real mass at the two-step incremental set test |

- **The principle of judgment**: It is strictly forbidden to eliminate the non-flat assignment value by `Q2 < Q1` under the `U0` default arm alone; as long as the non-flat assignment under `P1*` (or subsequent `P4*`) fitting is better than the flat comparison in the same graph, that is, keep the non-flat external advance into the combination.

### 7.3 Overwrite the rescue path (path R and path A independent accounting)
- **Path R (native prediction export, bypass `minobs` hard error)**: When the fitting is successful but `rowSums(counts) >= minobs` When it's empty, bypass [as_alfak()](../R/alfak-compat.R#L396) `stop()`, Directly exported from the native to `major ∪ N_1(major) ∪ P0` (Or superimposed `Q1/Q3` Rules) and `mean_model` Construct a forecast diagram; the output of the original qualified case remains unchanged bit by bit and does not change. `as_alfak()` Package default behavior.
- **Path A (single anchor point rescue at free time)**: Only when the fitting is due to a certain training point `D_fit` Triggered when the inner zero cell reports an error; in [sparse_joint_domain()](../R/sparse-joint.R#L64) In the patch, fill in the highest count karyotype of each zero cell time point (sorted by total count and key) and reconstruct the one-step neighborhood, still keeping `max_states = 5000` The upper limit, only make up once (exceed the note `anchor_cap` Embellish one's speech with literary quotations `N0` Back).
- The path R and the path A separately save the set relative to `N0`'s $\Delta\text{LS}$ and the actual use table yield, and never mix the changes that only improve the coverage rate into the accuracy of the common success set.

### 7.4 propagation step length and DET qualification verification (including optimized kernel construction and repair version V2)
- Upgrade [kn_ua_det.cpp](karst_next_20261205_1433/src/kn_ua_det.cpp#L39) kernel construction to $O(n \cdot p)$ adjacency search based on karyotype key hash (the small figure is fully consistent with the original dense kernel value, and the outflow rule is not changed).
- In the E layer, compare the unified fixed step length `dt ∈ {0.1, 0.05, 0.025}` days (strict alignment record date), distinguish between `f·dt > 0.1` warning and `f·dt >= 1` hard truncation quality; switch the unified step length only when the fine step length is stable and at least one main group $\Delta\text{LS} \ge +0.02$ and two groups are not lost.
- **DET bridging (only implemented for the original drawing and the final 1–2 expansion drawing/step length rules)**:
  - **V1 (one step of toy diagram)**: The error is within 3 MCSE, and the zero-variance term is exactly equal;
  - **V2 (40 set convergence · repair version)**: 40 set × 20 times ABM, at least 30 set meets `TV20 < TV5`, and meets **`max_h median(TV20 / TV5) <= 0.65` or `max_h median(TV20) <= 0.02`** (with small absolute error exemption);
  - **V3 (the same direction)**: ABM5 difference 95% interval does not include the main contrast of 0, and the DET symbol must be consistent.

---

<a id="p3"></a>
## 8. Track 1 · P3: Extraterritorial observed karyotype extrapolation (Patch 2 landing) and high CIN dynamics

### 8.1 P3A: Extra-domain observed karyotype (`dropped`) - close the main TMB, focus on zero partial local extrapolation

**Pre-registration decision-making explanation (why not stuff the `dropped` condition two terms into the main TMB)**:
1. [Stage 1 Table 6.1](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md#L201) It has been confirmed that `dropped` only accounts for `1.4%–5.2%` of the square error of the full evaluation node, and its core function is to carry **20.7%–38.2% of the predicted starting cell `P0`** (Table 6.2);
2. After truncation according to `major_frequency = 0.01, major_count = 3`, only $S_k = 2$ is left under `N = 65` qualified `dropped`, and only $S_k = 2$ is left under `N = 220` and the equivalent of 1 test $S_k = 3$ ($S_k \le 6$ under `N = 640`), the single-point count signal-to-noise ratio is extremely low;
3. Under `lit2 / lit3` high CIN, a large number of `(0, 2)` `dropped` cells originate from multi-step new mutations in the intermediate state of unsampled (0–1 cells) during $[0, T]$, which violates the $\lambda_t = a r_t$ no-inflow hypothesis, and the main TMB will systematically raise the long-end trend.

Therefore, `P3A` ** does not modify the main TMB likelihood**, and specifically evaluates the following on the basis of `P1*` fitting ** zero selection bias, zero neonatal mutation pollution prediction side partial extrapolation** (keep non-`dropped` nodes unchanged bit by bit):
- `D0`: Now package `observed_level` constant coverage (baseline);
- `D1`: Directly take the fitting trend $t_k$;
- `D2`: Linear contraction $c + 0.25 (t_k - c)$ ($c$ is `observed_level`);
- **`D3_fixed` (full observation karyotype index distance kernel smoothing)**: in the domain**all karyotypes of trained cells (including major and non-major, cancel `<= 2` hard truncation)**Take the nearest $m \le 5$ node from L1, and calculate the trend residual local weighted mean $\bar r_{\text{loc}}(k) = \sum w_j \hat r_j / (\sum w_j + w_0)$ ($w_0 = 5$) by weighting $w_j = \exp(-d_{kj} / \ell_0)\cdot\min(n_j, 20)$ ($\ell_0 \in \{2, 4\}$), so that $\hat g_k = t_k + \bar r_{\text{loc}}(k)$ (automatically return the trend $t_k$ with distance, `D0` when there is a lack of cell node);
- **`D4_GP`** (Linkage with §9 P4): Directly use the anchor condition of `P4-NNGP` GP mean extrapolation.

**G3A Retention conditions**: In the E/D layer A and B two groups of `dropped` nodes RMSE ratio is $\le 1.00$ and at least one group of $\le 0.95$. At the same time, `P0` weighted error and 70 day prediction LS have a net gain (or not decrease and better than the constant `D0`).

### 8.2 P3B: High CIN (`lit3`) first-order approximation and dynamic school test
On account of [kn_ua_p1_validity.R](karst_next_20261205_1433/R/kn_ua_p1_validity.R#L132) At 4 Class fixed small map (single peak, double peak, adjacent beneficial / Harmful, no choice; cover $\beta \in \{5\text{e-}5..2.2\text{e-}3\} \times b_0 \in \{0.5, 1, 2\} \times T \in \{11, 26, 70\}$) Above, with the matrix index $\exp(AT)n_0$ Recursion with discrete expectation is a precise reference, and the initial state equilibrium and interval propagation approximation are diagnosed respectively.:
- Only when the fixed small diagram confirms `lit3` Absolute deviation of long interval inversion step length $> 0.005/\text{day}$ At that time, test in the E layer:
  - `H1`: Eliminate the distortiond super-long equilibrium history according to the given $(\beta_{\text{given}}, b_0, h)$ pre-freeze check table;
  - `T1`: Deterministic internal sub-step propagation (each sub-step caches the previous step $\log n$ and then updates synchronously, deducting the common logarithm constant to prevent overflow, ** do not introduce random potential variables or additional drift parameters**). It is only retained when the $\le 16$ step satisfies the small graph TV $\le 0.01$, and the E layer `lit3` 26 – 70d makes the `G` edge RMSE lower $\ge 5\%$ and the total fitting time is $\le 2\times$.

---

<a id="p4"></a>
## 9. Track 1 · P4: Space borrowing, logarithmic concave tail and single-scale coupling trend (Patch 3 & 4 landing)

### 9.1 precise mechanism positioning (no collapse `U0` front-mounted accidental gate)
1. **Why $\hat\sigma_r$ Stop at `0.006–0.011`Question mark ** 46 plus quadratic trend parameters (`1 + 22 linear + 22 quadratic + 1 shell`) The fitting 10–40 observed karyotype has absorbed most of the smooth changes, and the residual degree of freedom is extremely low. `log(0.01)` Super prior-dominated; and according to [unobserved_bias/README.md](../validation/sparse_joint/unobserved_bias/README.md#L38-L42), simple magnification independent Gaussian $\sigma_r$ It will weaken the overall trend. Therefore, it is necessary to maintain the **tight core**, and rely on the **space core to borrow power + strictly logarithic concave long tail ** to release the non-additional drive.
2. **Why is the coupled landscape (main group B) still high cell-free neighbors at the true rate? `+0.05~+0.08/day`? ** [REP_L2d_coupling_Ver6.md](karst_next_20261205_1433/report/REP_L2d_coupling_Ver6.md#L83) Bear out `U0` The linear dose term locks the gain and loss in `-0.85` Strong anti-coupling. Must be in `P1*` After fixing the default rate positive bias, the single-scale fixed continuation ratio trend with **zero new hyperparameters is synchronously introduced** to solve the bottleneck of the B group.
3. **No inverted physical examination**: In the E layer output, the spatial self-correlation of the experimental logarithm growth rate difference of the karyotype with the distance of L1 (200 sub-substation control) is used as a description and diagnosis, ** directly judge the following three modules and their combination with the actual measurement index of the E-layer joint fitting**.

### 9.2 Three core modeling modules and `spHess` security specifications

1. **`P4-NNGP`(L1 index kernel GP with sparse anchors, strictly positive)**:
   - Anchor set $\mathcal{A}$: fit majors (up to 50, selected according to the descending order of the total training count and karyotype key certainty);
   - Anchor joint prior: adopt a strictly positive L1 index core (one-dimensional OU core trous product, ** disable L1 Matérn-3/2**):
     $$r_{\mathcal{A}} \sim \mathcal{N}\!\bigl(0,\ \sigma_r^2 K_{\mathcal{A}\mathcal{A}}(\ell)\bigr), \qquad K(x, x') = \exp\!\left(-\frac{\|x - x'\|_1}{\ell}\right)$$
   - Non-anchor condition prior: Each non-anchor point $j \notin \mathcal{A}$ is only subject to the nearest $m \le 3$ parent anchor point $\text{pa}(j)$ in $\mathcal{A}$ (single parent node degrades to $r_j \mid r_p \sim \mathcal{N}(\rho r_p, (1-\rho^2)\sigma_r^2),\ \rho = e^{-1/\ell}$), and the negative logarithm density accurately includes $\log\sigma_r + \frac{1}{2}\log v_j$ and the anchor block $\frac{1}{2}\log\lvert K_{\mathcal{A}\mathcal{A}}\rvert$ (first measure the fixed $\rho \in \{0.25, 0.45\}$Z, and then compare the learnable $\log\ell$ with mild prior; $\rho = 0$ must reproduce the independent baseline bit by bit);
   - **Unified `predict()` Local GP Extration**: Training and prediction share parent set rules, output $\hat g(x) = z(x)^\top\hat\gamma + k(x, \mathcal{A}) K_{\mathcal{A}\mathcal{A}}^{-1} \hat r_{\mathcal{A}}$ for any extraterritorial karyotype $x$ (including `dropped` and `N_1(P0)`), and completely disseminate condition innovation, anchor residual and trend covariance.

2. **`P4-PH`(strict logarithm concave Pseudo-Huber condition innovation tail + `spHess` protection)**:
   - For the standardized condition innovation $z_j = (r_j - w_j^\top r_{\text{pa}(j)}) / (\sigma_r \sqrt{v_j})$, strictly logarithmic concave Pseudo-Huber density is adopted:
     $$-\log p(z_j) = \kappa^2 \left(\sqrt{1 + \frac{z_j^2}{\kappa^2}} - 1\right) + \log Z(\kappa) + \log\sigma_r + \frac{1}{2}\log v_j, \qquad Z(\kappa) = 2\kappa e^{\kappa^2} K_1(\kappa^2)$$
     Fixed test $\kappa \in \{1.0, 1.5\}$, residual scale prior center test tight core `log(0.015)` (control original `log(0.01)`).
   - **Forced `spHess` post-variance protection (Patch 4)**: At [sparse_joint_posterior()](../R/sparse-joint.R#L286-L299) In the middle, the exact second-order derivative is in $\lvert z_j\rvert \gg \kappa$ Use the time $(1 + z_j^2/\kappa^2)^{-3/2}$ Attenuation, if you directly find the inverse, then superimpose the experience calibration item in the package. `(0.6 * relative_fitness)^2` It will cause the large step node interval to be excessively wide or `xval` Reconstruct the disease. ** When realizing, parallel verification is accurate second-order guidance. `spHess` and IRLS Stable curvature weight $w_{\text{IRLS}}(z) = (1 + z^2/\kappa^2)^{-1/2}$ The interval coverage and width of **, Make sure that the guardrail `N-a` (`d0/d1/d2` 95% The decline in coverage rate $\le 0.02$ And the width is reasonable) strictly pass.

3. **`P4-U4f` (single-scale fixed continuity ratio trend with zero new hyperparameters, Patch 3 specialized in coupling group B)**:
   - On the basis of `P1*`, the increased/loss dual base of each chromosome is built around the main reference copy number (or segmented positive and negative direction $dx_+ = \max(x - m_0, 0),\ dx_- = \max(m_0 - x, 0)$), ** shares the same chromosome dosage scale hyperparameter $\sigma_{\text{dos}}$, and the fixed opposite continuation correlation coefficient is $-0.5$ (that is, the fixed continuation share $\pi_0 = 0.5$, replacing the $-1.0$ completely opposite of `U0` hard lock) **.
   - **Core advantages**: Compared with `U0`, the reverse linear extraplulation of the cell-free opposite side is halved (directly alleviated the coupled landscape `+0.06/day` High and `17.2%` Wrong sign); compared with the two scales of free fitting `U4a`, ** Zero new super parameters, strict convex single peak, complete elimination [REP_L2d_coupling_Ver6.md](karst_next_20261205_1433/report/REP_L2d_coupling_Ver6.md#L22) The hidden danger of multi-starting bifurcation** (if there is a ready-made `U4a` Patch, only for side table comparison).

### 9.3 E Layer Experimental Matrix and Multi-peak Audit
- Comparison on the `P1*` base: `P1*`, `P1* + P4-NNGP`, `P1* + P4-PH`, `P1* + P4-U4f`, **Collaborative combination `P4-C` (`P1* + P4-NNGP + P4-PH + P4-U4f` and its subset)**, and **independent Gausss comparison with the same fitting margin $\sigma$**.
- Run 3 initial value (original starting point, 0.5×, 2× residual scale) + small chart center differential gradient check (relative error $\le 10^{-5}$) on the E layer 12 set pressure set; if there is an inexplicable non-positive or similar target (each node difference $\le 10^{-5}$), the module of $> 1\%$ is directly eliminated.

---

<a id="p5"></a>
## 10. Track 2 · P5: D layer combination melting, multi-time point compatibility and independent V approval formal re-inspection

**Start the threshold**: Track 1 outputs at least one candidate configuration in the E layer that meets all guardrails and shows clear positive returns in the three axes of A and BZ main groups (recorded as `FIT* + MAP*`).

### 10.1 D Layer Full Four-grid Matrix and Reverse Order Drop-One Dissipation
1. In the complete expansion of the development set **D layer** (unified use of matching **ABM5**) to run four grid combinations: `U0 × R2`, `FIT* × R2`, `U0 × MAP*`, `FIT* × MAP*`, accurately split and fit the upgrade income, expand the chart export the income and the collaborative interactive income.
2. **Item-by-item Drop-One Dissipation**: Make a separate "remove the item" comparison for each selected module in `FIT* + MAP*`. If after removing a certain item, the `G` side RMSE of the two groups of A and B is $< 1\%$, `BA` changes are all $< 0.5\text{ pp}$, $\Delta\text{LS}$ change is $< 0.01$ and the unique coverage rescue rate is not lost, then the one-time dismissalment and the whole experience is calculated according to the reverse order of joining, ** lock the only simplest combination** (write `NOTE_UA_ACC_FREEZE_v1.2.md`).
3. In the D layer pre-selected 40 set comparison with ABM5 and ABM20: if the main $\Delta\text{LS}$ changes and the absolute difference $\ge 0.02$, or the difference deviates from $> 0.01$, all official arms of the V layer will be uniformly upgraded to ABM20.

### 10.2 Multi-time point transplantation and four formal experiments (K = 2, 4, 8)
Only port the reserved module in the final lock combination, extract the public R parameter construction and C++ inline auxiliary function, and prohibit mechanically pasting drifting or silently ignoring the switch:

| Template and entrance | Transplantation rules | Forced return assertion |
| :--- | :--- | :--- |
| **K = 2 `pair`** ([sparse_joint_model.h](../src/sparse_joint_model.h)) | The main two-point template supports `dt` and equivalent `times` | When K=2 `anchored / pairwise / state_space` The result of the three entrances is exactly the same as `pair`; when the new switch is turned off, it is reproduced bit by bit `U0` |
| **K > 2 `anchored`** ([sparse_joint_series_model.h](../src/sparse_joint_series_model.h)) | Shared long history `P1-C` (single $\ell_+$ simultaneous entry into the initial state and each $\tau_k$ feeding inflow / constant nucleus) and `P4` a prior block | Each effective sampling point is counted once, the initial state prior is counted once, and the missing observation midpoint follows the original elimination strategy. |
| **`pairwise`** ([sparse_joint_pairwise_model.h](../src/sparse_joint_pairwise_model.h)) | If enabled, the whole sequence will share a single $\ell_+$ and a common landscape prior (unrealized branch must explicitly report an error rejection instead of silently ignoring) | Annotate the middle count and reuse of adjacent intervals, and the middle weight of a single column returns to the sensitivity side table. |
| **`state_space`** ([sparse_joint_state_space_model.h](../src/sparse_joint_state_space_model.h)) | Share the initial equilibrium and common landscape prior, and retain the original drift scale and `transition_offset` | If the `T1` sub-step only changes the conditional mean propagation, and never mix in the drift variance. |

- **Multi-time point four-dimensional evaluation** (Nested sampling of the same group, K=4 is 0/26/52/78d, K=8 is 0..182d, all of which are scored by 11/26/70d after their last sampling):
  1. **Comparison with K new and old (compatibility main judgment)**: K=4, K=8 on `locked new combination vs baseline at the same K`, Lord `anchored` The path needs to be in A/B `G` The ratio of the edge to each distance RMSE $\le 1.02$, `BA` Extent of decrease $\le 1\text{ pp}$, $\Delta\text{LS}$ 95% lower limit $\ge -0.02$, the number of failures does not increase;
  2. **Increase intermediate sampling at the same first and last points** (At the beginning and end 2×220 vs 4×220 vs 8×220, using fixed common endpoint evaluation edge set);
  3. **Etc. total cell sequencing budget** (2×220 vs 4×110 vs 8×55, a total of 440 cells, frozen seeds are not released for sampling);
  4. **Non-uniform interval and time translation invariance** (Delete 8 point No. 3, 6 point + overall translation timestamp).

### 10.3 Independently developed batch V One-time re-inspection and second program recomputation
- After freezing `ua_acc_lock_v1.2.tsv`, run the lock combination and preset baseline (`U0`, `R2`, `K0`, `Nmatch`, `N0`, `NC`, `N`, `T`) is run on the new/unused independent batch **V**.
- Independently write the second set of scoring and aggregation programs `kn_ua_acc_second.R` (no aggregation/judgment function is imported into the main scoring script, only share the read-only original output and frozen re-sampling index), requiring all sample keys, failure count, judgment 100%, LS, ratio and interval end spread $\le 10^{-12}$.

---

<a id="acceptance"></a>
## 11. Final acceptance standards and two-level judgment (Patch 5 landing)

### 11.1 mandatory safety guardrail (`G` and `H` dual-caliber double inspection, one vote veto)

| Code name | Definition of guardrail | Reject the red line |
| :--- | :--- | :--- |
| **N-a** | `d0/d1/d2` node RMSE ratio (candidate / U0) $\le 1.02$, `d0` Spearman reduction $\le 0.01$, 95% interval coverage reduction $\le 0.02$ | If any exceeds the limit, it will be rejected (strictly check the `P4-PH` interval width) |
| **N-b** | 11 short interval RMSE than $\le 1.02$, one-step symbol decrease $\le 1\text{ pp}$ (single column `11d × 65` pressure grid) | If any limit is exceeded, it will be rejected. |
| **N-c** | The number of fitting failures does not increase, the convergence code 1 increases $\le 5\text{ pp}$, and the time-consuming fit of the same resource mid-level $\le 2\times$ | The number of failure increases or cannot be explained. If it is not positive, it will stop. |
| **N-d** | No driver control **C1, C2 separate assessment**: one-step edge to zero RMSE than $\le 1.02$, judging the increase in the proportion of large step $\le 1\text{ pp}$ | If any background exceeds the limit, it will be rejected, and mixing pools is prohibited. |
| **F-b** | C1, C2 against the same engine K0 $\Delta\text{LS}$ 95% lower limit each $\ge -0.02$ nat/ cells (side column pair `N0` / `N`) | If any background is not approved, it will be rejected. |
| **F-c** | **Strictly locked on the same starting point of the original predictable common subset of `K0`**: True $\beta$ under Fig. 2d selection signal pair `N` difference 95% lower limit $> 0$, compared with K0Z spread reduction $\le 0.03$, each major error $\le 1.05\times$ K0 | Prevent the path R/A rescue difficult case causing denominator drift; full `P0` and rescue set are listed separately. |
| **F-d** | The original valid denominator is missing $\le 5\%$, `fm_check_run()` is all passed, and the default $\beta$ to $\Delta\text{LS}$ interval of K0 is $\ge 0$ | If the technology is beyond the boundary or backward, K0 will be rejected. |
| **ACC** | A and B's respective native prediction coverage does not decrease; real favorable edge recall loss $\le 1\text{ pp}$; M2 large step error increase $\le 1\text{ pp}$; 70 day and `11d × 65` grid pair R2 $\Delta\text{LS}$ difference $\ge -0.02$ | The income of a single group shall not be offset by another group of broken lines; the original failure is unreliable and the retreat cover. |

Low-rate `r1` assesses the full set of non-destructive bottom line separately in the in-house and control groups.

### 11.2 final research main endpoint (V batch independent re-examination, two-level transparent judgment)

All intervals are 10,000 sub-block re-sampling bilateral 95% intervals paired according to `family_id`. **Main group A (own) and main group B (coupled) must meet the standard independently**:

| Common main end point (D arm: default $\beta = 5\times 10^{-5}$) | **Level 1: Can release a significant effect line (the whole PASS must pass)** | **Level 2: Significantly break through the target line (amplitude benchmark)** |
| :--- | :--- | :--- |
| **1. Landscape value**: `G` one step edge RMSE ratio (cadidate / U0) | Point estimate $< 1$ and **95% upper limit $< 1$** | Point estimate $\le 0.95$ (down $\ge 5\%$) and upper limit $< 1$ |
| **2. Landscape direction**: `G` Balanced accuracy difference $\Delta\text{BA}$ (candidate − U0) | Point estimate $> 0$ and **95% lower limit $> 0$** | Point estimate $\ge +0.03$ ($+3\text{ pp}$) and lower limit $> 0$ |
| **3. Prediction (common success set)**: $\Delta\text{LS}$ (candidate − R2) | Point estimate $> 0$ and **95% lower limit $> 0$** | Point estimation $\ge +0.02$ nat/ cells and lower limit $> 0$ |
| **4. Forecast (the same supporting relative value)**: $\Delta\text{LS}$ (candidate − `Nmatch`) | Point estimate $> 0$ and **95% lower limit $> 0$** | Point estimation $\ge +0.02$ nat/ cells and lower limit $> 0$ |
| **5. Prediction (actual use includes return)**: $\Delta\text{LS}$ (candidate − R2 including return) | Point estimate $> 0$ and **95% lower limit $> 0$** | Point estimation $\ge +0.02$ nat/ cells and lower limit $> 0$ |
| **6. Prediction (the actual use is neutral for deployable)**: $\Delta\text{LS}$ (candidate − `N0`) | Point estimate $> 0$ and **95% lower limit $> 0$** | Point estimation $\ge +0.02$ nat/ cells and lower limit $> 0$ |

- **Judgment and interpretation of discipline**:
  1. **Overall success (Overall PASS)**: All §11.1 guardrails are passed, and the two main groups of A and B passed the above table 6 item **Level 1** at the same time (handover and test: the three-axis relative to all baselines and the same support neutrality are statistically significantly superior); on this basis, the target of **Level 2** is truthfully reported according to the actual measurement, and `DO − DD`Z is displayed in parallel to distinguish between "unknown transmission $\beta$ physical upper limit" and "landscape learning residual gap".
  2. **Practical accuracy honesty threshold**: `d0/d1` relative fitness error ratio and original one-step sign accuracy of `G` must be reported together; if the error ratio of any main group `d0/d1` is still $\ge 1$ or $\text{BA} \le 0.50$, the conclusion is strictly limited to "remarkable improvement relative to the old version", and it is forbidden to claim that it has reached absolute practical accuracy.
  3. **Double rate wins neutral declaration threshold**: O arm (true $\beta$) must fully report and hold all guardrails; only when D and O arms are neutral to A, B, `N` and `Nmatch`'s $\Delta\text{LS}$ Z95% lower limit are $> 0$ (and 70 day against `Nmatch` lower limit $\ge 0$), can it be declared that "stability is better than neutral at both known and unknown rates".
  4. **Local effective treatment**: If a single axis does not pass Level 1, no "three-axis synchronous upgrade" declaration is made; only a partial valid conclusion is made for the significant component of the pre-registration declaration group corrected by Holm (unilateral total $\alpha = 0.025$).

### 11.3 V Batch sample size determination rules
At D After locking the unique combination of the layer, use D Layer actual measurement `family_id` Pairing effect and residual covariance matrix (retain three-axis correlation), At 24 / 36 / 48 / 72 An independent `family_id` (Control group C1/C2 Unusual $\ge 12$ One) do it 2,000 Batch efficacy and zero effect false positive simulation, freeze **Level 1 The probability of joint passing $\ge 80\%$** The minimum feasible scale (each main group is not less than 20 An effective `family_id` And be efficient $\ge 80\%$, Each guardrail layer $\ge 6$). It is strictly forbidden to make up the sample after seeing V.

---

<a id="run"></a>
## 12. Calculation control, track division test list and implementation steps

### 12.1 Reculation Budget and Operation Recovery Rules
- **Measure the unit price first and then release the quantity.**: Each stage first runs the E layer 12 set timing batch (covering A/B/C1/C2 and high $\beta$ large map), and register the budget of the time-consuming stage according to the 75 percentiple; the expected or actual consumption exceeds the registration value **1.5 times** immediately suspend new submission, and troubleshoot abnormal large diagrams or convergence and degradation.
- **Atomic writing and exit code**: First, write the temporary file verification and then change the atomic name, and the task key binds the specification and input hash; only if the infrastructure is interrupted, it can be re-run once according to the original seed. If the algorithm does not converge/no map/all extinction is a scientific result, it is strictly forbidden to change the seed and erase it. Exit code: `0` completed, `1` implementation/consistent error, `3` missing input, `4` insufficient resources, `5` guard refused to read (`1` or `5` immediately stop batch). Mac only retains the code, document and `< 20 MB` summary table locally (disk `< 300 MiB` stops returning).

### 12.2 Track Unlock Test List (`T01–T11`)

| Unlock the node | Must pass the test suite | Core acceptance assertion |
| :--- | :--- | :--- |
| **Track 1 · P0 Before starting** | `T01` historical playback, `T02` H/B/G 22 dimension difference and bottom, `T03` BA/M2 boundary (lack class record NA prohibit 0.5), `T08` isolation and no truth value leakage | The old node/judgment is consistent; H/G abnormal number reappears; guard 5 negative cases are all rejected; after deleting the future directory, the method output hash remains unchanged |
| **Track 1 · P1–P4 Before module access** | `T04` single major rank, `S1`, long history $\ell_+$ double major mass conservation and `spHess` condition number, `T06` unified `U*` and reorder invariance, `T07` DET $O(np)$ check alignment with V1/V2/V3 | Automatic differential vs central difference relative error $\le 10^{-5}$; `U* = U_old` reproduction difference $\le 10^{-12}$; `spHess` is fixed and interval coverage compliance |
| **Track 2 · P5 Before officially locked** | `T09` K=2 three entrances are consistent with 4/8 point non-uniformity/pansion invariance, `T10` breakpoint atomic recovery, `T11` repeated family rejection and exchange candidate reverse number + production package full set original `testthat` (`test-sparse-joint*.R`, `test-alfak-compat.R`) | The original test of the production package is completely modified (`T05` is only reserved as a `dropped` domain selection truncation description regression sample); independent program `kn_ua_acc_second.R` full table double calculation difference $\le 10^{-12}$ |

### 12.3 Delivery list and final stop
- **Track 1 Stage Product**: Lightweight diagnostic notes `S/report/NOTE_UA_ACC_P{0..4}_v1.2.md` and E layer three-axis core summary table (`S/report/tables_UA_ACC_v1.2/`).
- **Track 2 Official Product**: `NOTE_UA_ACC_FREEZE_v1.2.md`, 6 formal delivery form (`ua_acc_{flow,landscape,forecast,ablation,series,verdict}.tsv`), final report `REP_UA_ACC_FINAL_v1.2.md`, second procedure recomputation receipt, and **one-time sealing confirmation agreement draft** and **backward compatible production package modification specification draft** for separate approval.
- **The final stop point**: Stop immediately after the delivery of the above report and draft; ** Never open the one-time sealed confirmation set without separate written approval, and never change the production package. **

### 12.4 Executive Start-up List (checked in order)
- [] **1. Closing and guarding (P0.1)**: Check and submit `6e8167c` and RED environment; complete 1 page `NOTE_UA_ARCHIVE_CLOSURE.md`; pass the isolation negative inspection and `T01–T03, T08`.
- [] **2. Stock reading table and E layer baseline (P0.2–P0.3)**: < 5 CPU-h read 338 set inventory `balance_free` / `initial_free` wrong sign transfer table; freeze E layer 96 set list, run out `H/B/G`, `F_shift` decomposition and overlay funnel of `U0`.
- [] **3. The first core knife: direction and constant cloud throughpus (P1)**: Realize the anchoring long history `P1-Ca` / `P1-Cb` (`S1 + consistent cloud flux`), pass `T04` After mass conservation and multi-starting point /1D points physical examination, after running 8 arm in the E layer,`DD/DO/OD/OO` Four-cell decomposition and 4-tp smoke, choose `P1*`.
- [] **4. Predict closed-loop and local extrapotion (P2 + P3A)**: Upgrade $O(np)$ DET core and unified `U*` scorer (`T06, T07`); run `Q0–Q3`, path R/A, step length comparison and `dropped` partial extrapolation `D0–D3_fixed` on `U0` and `P1*` dual bases; complete V1/V2/V3 bridge for the shortlisted expansion chart.
- [] **5. High CIN dynamics and collaborative space/long tail/coupling trend (P3B + P4)**: Complete the fixed small chart power test (access to `H1/T1` on demand); test `P4-NNGP` (L1 index core + `D4_GP` extrapol), `P4-PH` (including `spHess` interval inspection) and `P4-U4f` (single-scale fixed continuation ratio $\pi_0 = 0.5$) and its coordinated combination on `P1*`, and compare with 12 with $\sigma$ through multi-starting point physical examination.
- [] **6. Track 2 Officially confirmed (P5)**: Push the best candidate of Track 1 into the D layer (ABM5) to complete the four multi-time point experiments of four-grid matrix, reverse drop-one dissipation and `K=2/4/8`; complete `T09–T11` and complete the full package regression test, freeze `NOTE_UA_ACC_FREEZE_v1.2.md`; after approval, run the independent V batch and `kn_ua_acc_second.R` `1e-12` recomputation, and submit the final report and two drafts.
