# KARST Next Round of Research Plan · Landscape and Forecasting Accuracy of Sparse Time Series (v1.1 Revised Proposal)

**2026-12-29 | v1.1 proposal extending v1.0 with relaxed model assumptions and two-track oversight | Baseline commit `6e8167c4964ac25f5490eabeb311630d154f9a3c`**

- **Research Objective**: Under the condition that **sparse karyotype counts** (with **two time points** as the main processing object, naturally compatible with **4 points, 8 points and other multiple time points**) and users usually do not know the true missegregation rate (default `5e-5`), the three core capabilities of KARST are synchronously improved:
  1. **Landscape numerical accuracy** (One-step edge and each distance node RMSE, large-step recovery amplitude `R-large`, absolute deviation);
  2. **Landscape Directional accuracy** (Accuracy rate of positive and negative balance `BA`, real favorable edge recall, large-step sign error rate);
  3. **forecast accuracy** (Log score, selection signal and long-horizon performance, steadily surpass Route 2 and the same support neutral baseline under the default rate and true rate).
- **Version positioning and relationship**:
  - Complete inheritance of [v1.0 proposal ](PLAN_KARST_SPARSE_ACCURACY_20261229.md) and [independent review of ](karst_next_20261205_1433/design/D_UA_ACCURACY_REVIEW_20261229.md) in ** statistical definition (H/B/G), balanced accuracy (BA), unified prediction complete set (U\*), neutral comparison with support (Nmatch), verification characterization (L1 index verification), identifiable average trend constraints (S1) and all rigorous revisions on the formal review specification **;
  - Targeted modification of v1.0 **6 will drag down the short board of exploration efficiency or lock the core mechanism ** (see § 1.1 change summary for details): open up the physical consistency of `balance_level` and `log_n1` forward mutation inflow, complete the precise two-sided truncation two-term likelihood of `dropped` karyotype, remove `P4` the logical inversion gate of collapse `U0` residue and allow the collaborative residual prior package, break P2 only freeze the interaction trap of accidentally killing the expansion map assignment on the frozen `U0`, repair the convergence threshold notch of V2, and clearly disassemble the whole process into ** "Lightweight exploration research and development track (Track 1)"** and ** "heavy formal confirmation track (Track 2)"**.
- **Work status and quarantine declaration**: This document is a proposal to be approved. The following experiments have not been run, and the production package, old plans or reports have not been modified. This text ** Not authorized ** Open the sealed confirmation set, access real data, modify the default behavior of the production package or automatically submit the cluster job. All pre-registration thresholds and sample sizes are first verified on the development simulation, which does not mean that the performance has been achieved.

[1. Summary of decision-making and v1.1 Key points of revision ](#decision) · [2. Experimental matrix and stratification ](#matrix) · [3. Unify the estimated target and score ](#metrics) · [4. Dual-track management and engineering isolation ](#governance) · [5. Track 1: P0 Simply baseline review ](#p0) · [6. Track 1: P1 Direction and consistency repair ](#p1) · [7. Track 1: P2 Predict support and stride length ](#p2) · [8. Track 1: P3 Extraterritorial karyotype and high CIN Dynamics ](#p3) · [9. Track 1: P4 Collaborative space and logarithm concave tail prior ](#p4) · [10. Track 2: P5 Combination dissipation, multi-time point and formal re-examination ](#p5) · [11. Final acceptance criteria and stop conditions ](#acceptance) · [12. Resource budget, test list and start-up steps ](#run)

---

<a id="decision"></a>
## 1. Decision-making summary and v1.1 revision points

**Baseline freeze**: Take the existing `U0` as the landscape baseline, take the frozen `U0 + Route 2` (`mean_model` + `R_d ∪ P0`) as the prediction baseline, and keep the historical `K0` for vertical backtracking.

### 1.1 relative to v1.0's 6 core revision (why this change)

| Number | v1.0 original design hidden danger | v1.1 precise revision | The root cause of the solution |
| :--- | :--- | :--- | :--- |
| **R1** | The default rate `5e-5` (D arm) is required to pass all main endpoints, but `balance_level` is allowed to only move $t_0$ `log_start` and prohibit the `log_n1` mutation inflow of $t_0 \to t_1$, and the first round of split `S1` and `S2` | New core coupling candidates **`P1-C` (`S1 + S2_consistent`) **: One-sided zero anchoring cloud level $\ell_+ \ge 0$ ** Physically, it works at the same time. `log_start` and `log_n1` Non-diagonal mutation inflow term ** (Don't change `net(i) = (2P_{ii}-1)e^{g_i}` The input of $\beta_0$), And with `S1` Do it after the joint test in pairs. drop-one Dissipation; at the same time `M10/M11` Default `balance_level_sd` Call back to the package default `1.0` | Repair [sparse_joint_model.h](../src/sparse_joint_model.h#L117-L137) in “$t=0^-$ Mutation throughut 44×, $t=0^+$ Sudden descent back 1×” The physical contradiction of —— Previously, the contradiction forced all the steady-state harmful neighbors to be pulled to neutral. / Just right (`R-large = 0.055`) |
| **R2** | P3A directly closes the condition likelihood route after using the defective naive condition likelihood counterexample; and `D3` is limited to non-major in the domain away from $\le 2$ | ① `D3` Expanded to full observation karyotype (including major) Exponential distance core local smoothing; ② In the toy simulation and E Direct inspection of the layer ** Symmetric $S_k \ge 2$ The precise bilateral truncation binom / Multiple likes ** (Accurate deduction `major` Upper boundary cut-off incident $A_k$, 4 The line code is accurately returned to one.), Direct access after verifying zero deviation E Tier TMB Prototype | Thoroughly eliminate the truncation deviation of `(3,0)` vs `(2,1)` and the asymmetry of `S=1`, and the `dropped` karyotype that contributed to the observed error of 58%–78% is unbiased. Please return to the training. |
| **R3** | P4.1 uses the `U0` parent residual regression that has seriously collapsed ($\hat\sigma_r \approx 0.006$) to set up $\ge 2\%$ quasi-entry control; `P4-σ` only moves to `log(0.02)` (the gradient difference is only 0.31 nat); forced to disassemble the space and tail | ① P4.1 Replace ** Don't rely on collapse `U0` Self-correlation diagnosis of clone space of original observation of residuals **, And don't prefix the blocking joint fitting.; ② Unite [unobserved_bias/README.md](../validation/sparse_joint/unobserved_bias/README.md#L38-L42) Lesson, in E Layer direct test ** Cooperative residual package `P4-C` (Tight core + L1 Index core Anchored NNGP + Strictly logarithm concave Pseudo-Huber Break fresh ground) **, Do the same again $\sigma$ Compare with drop-one Melt | Avoid being destroyed by `U0` by mistake, and at the same time, avoid weakening the overall trend of 5–19 cell strong evidence without destroying 0 cell stability. |
| **R4** | P2 only decides on the expansion chart assignment strategy on the frozen `U0` (`Q1` flat vs `Q2` trend), and §10.1 stipulates that "single items must not enter the combination"; V2 threshold `TV20/TV5 <= 0.65` small absolute error exemption | ① P2 The graph expansion and assignment of (`Q1–Q3`) ** Freezing at the same time `U0` and `P1-C` Evaluate separately after fitting **, It is forbidden only because `U0` Default arm positive `shell` Pollution eliminates the non-flat external assignment.; ② Allow to enter by "physical coupling package" E/D Screening, do it after the fact drop-one Melt; ③ V2 The threshold has been changed to **`TV20/TV5 <= 0.65` or `TV20 <= 0.02`** | Remove the negative interaction trap of "mistakenly killing the expansion strategy on the bad model" to prevent the high-precision DET from being accidentally killed by extremely small drift background noise. |
| **R5** | P0.1 It is required to complete the old UA Stage 4 recalculation and write a draft seal confirmation agreement and a draft of the production package modification for `U0 + Route 2` | The old UA only issued a **1-page filing memo** in P0.1 (record M2 closure, `U0 + Route 2` freeze as the baseline, suspend the sealing confirmation set, no longer draft the old package specifications and old sealing agreement that will not be executed), and immediately transfer the compute resources to GM2's <5 CPU-h 338 set reading table and E-layer research and development | Cut off invalid instruments and duplicate audits of upcoming alternatives |
| **R6** | The exploration stage and the formal review stage are mixed with the same set of heavy clinical audit flow (25+ new document, 11 set test, each figure 800 times ABM V2, full-stage double code `1e-12` recomputation) | Clearly split into **Track 1 (light exploration track: P0–P4 rapid iteration in layer E)** and **Track 2 (heavy official confirmation track: P5 full audit in D + V layer, double code `1e-12` recomputation, multi-time point and ABM re-inspection)** | Assuming strictly abiding to data isolation and no leakage, the iteration speed of early model discovery is increased by 5–10 times. |

### 1.2 already has key evidence and hard constraints on this round.

| There is already evidence. | Direct constraints on this round |
| :--- | :--- |
| [TRJ Two-point review table ](karst_next_20261205_1433/design/tables/ua_accuracy_trj_t2_20261229.tsv) (26d / 220 cell / real $\beta = 2.2\times 10^{-3}$): Default `5e-5` sign accuracy drops to `24.95%–38.24%`, real $\beta$ rises to `66.74%–85.15%` but 5/6 class one-step error ratio is still $> 1$ | **Default $\beta$ (D arm) and real $\beta$ (O arm) must be double-track assessment**; the three indicators of direction, value and forecast must be accepted separately and not replace each other. |
| [Stage 2B](karst_next_20261205_1433/report/REP_UA_stage2B_Ver2.md#L12): By default $\beta$, Route 2 increases `+0.430` / `+0.466` relative to K0, but relative historical neutral N is still `−0.074` (undecided) / `−0.106` (lagging); covering only 635/754 and 843/1,080 sets | The forecast must exceed Route 2 and the same support neutral `Nmatch` at the same time, and report the coverage rescue and relative fitness income split table. |
| [M2](karst_next_20261205_1433/report/REP_UA_M2_Ver2.md#L16): Default $\beta$ under U3 makes the error rate increase again `+6.5` / `+12.0 pp` | U3 do not enter the default fit; keep M2 the original definition as an anti-return guardrail |
| [2A-2 §7](karst_next_20261205_1433/report/REP_UA_stage2A2_Ver3.md#L175): Single release `balance_level` only moves `R-large` of the default $\beta$ to `0.055 / 0.054` | It proves that only the translation of $t_0$ the initial state without repair `log_n1` the forward flux is far from enough, which directly supports the `S2_consistent` transformation of R1 |
| [Stage 1](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md#L201) & [§6.5](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md#L289): `dropped` accounts for the observed square error `57.7% / 78.2%` (accounting for the full evaluation node `2.4% / 5.2%`); small step with zero counting end accounts for small step total square error `97.7% / 93.3%` | The two main error sources of **extra-domain observed karyotype (P3A)** and **no cell neighbors in the domain (P1 + P4)** must be overcome at the same time. |
| [unobserved_bias/README.md](../validation/sparse_joint/unobserved_bias/README.md#L38-L42): Forcibly fixing the independent Gaussian residual scale at `0.12` will weaken the global trend and smash the observation shell-1 recovery rate from `0.74` to `0.38` | It is strictly forbidden to solve the contraction by simply amplification of independent Gauss $\sigma_r$; the collaborative structure of "tight core + space borrowing force + strict logarithm concave long tail" must be adopted. |

### 1.3 Two-track research sequence and state definition

| Railway | stage | Answer the core questions | Action when not passing |
| :---: | :--- | :--- | :--- |
| **Track 1** <br> Explore R&D | **P0** Simplified review and definition alignment | 338 set stock wrong sign law, H/B/G difference, `F_shift` proportion geometry? | If the data or definition is abnormal, the evaluation script should be repaired first, and the fit should not be blindly modified. |
| **Track 1** <br> Explore R&D | **P1** Repair of direction and throughgus consistency | Can `P1-C` (`S1 + S2_consistent`) greatly reduce the wrong sign in the D arm and RMSE, and at the same time, the O arm is intact? | Return the optimal valid sub-item or U0; record `DD/DO/OD/OO` attribution |
| **Track 1** <br> Explore R&D | **P2** Predict support, retreat and step length | Expand to `N_1(P0)` How much does each contribute under `U0` and `P1-C`? How is the quality of the path R/A rescue? | Keep the net increase coverage/precision item; return R2 if there is no accuracy gain |
| **Track 1** <br> Explore R&D | **P3A / P3B** Extra-domain truncation likelihood and high CIN dynamics | Can you accurately cut off the two-term likelihood? Please reply `dropped` without bias? High $\beta$ long interval deviation comes from the initial state or forward propagation? | Only the branches with zero deviation and actual measurement error reduction are kept, and the rest are closed. |
| **Track 1** <br> Explore R&D | **P4** Collaborative space and logarithm concave tail prior | Can the `L1-NNGP + Pseudo-Huber` synergistic package synchronously raise the unobserved end, the amplitude of the 70 day prediction? | Only the simplest prior that is compared with $\sigma$ and drop-one is retained. |
| **Track 2** <br> Officially confirmed | **P5** D layer locking, multi-time point compatibility and V batch independent recheck | The locked single combination is on the D layer, 4/8 point sequence and completely independent V batch. After ABM and the second code recomputation, does the three axes fully cross the line? | It is strictly forbidden to re-select after reading V; honest grading according to the actual passing items (partially valid/insufficient evidence/failure) |

Five adjudication words are uniformly used at each stage: `PASS` (enter the next stage), `FAIL` (return to the most recently passed version), `INCONCLUSIVE` (insufficient pairing or too wide interval, not considered pass), `BLOCKED` (isolation/realization/data blocking, pre-repair dependency), `SKIPPED` (optional branches that do not meet the trigger conditions).

---

<a id="matrix"></a>
## 2. Experimental object, three-layer data and frozen baseline

### 2.1 Two-time point main matrix and multi-time point compatibility layer

Follow [kt_designs()](karst_next_20261205_1433/R/kn_tables_lib.R#L186). The two time points take the first sampling as the 0th day, and the predicted time interval (11, 26, 70 days) is always calculated relative to the last training sampling, and the training interval and the predicted time interval are strictly distinguished from the fields:

| Training sampling interval | Every time 65 cells | Every time 220 cells | Every time 640 cells |
| :--- | :--- | :--- | :--- |
| **11 day** | `T2-i1-d1` (extremely sparse pressure grid) | `T2-i1-d2` | `T2-i1-d3` |
| **26 day** | `T2-i2-d1` | `T2-i2-d2` (TRJ reference grid) | `T2-i2-d3` |
| **70 day** | `T2-i3-d1` (sparse + long interval superposition) | `T2-i3-d2` | `T2-i3-d3` (high information long interval) |

- **Missegregation rate arm**: The real speed covers `r1 = 5e-5`, `lit1 = 1.1e-4`, `lit2 = 4.9e-4`, `lit3 = 2.2e-3`. **NORMAL USE ARM D** ALL INPUT `5e-5` TO THE METHOD; **KNOWN RATE ARM O** INPUT THE EXTERNALLY SPECIFIED REAL $\beta$. The two arms at `r1` coincide, and the weighting is not repeated. `lit4 = 1e-2` only keeps the historical failure record and is not selected by the owner.
- **Landscape grouping**:
  - **Main group A (own drive)**: Retain 3 driver, simulator and base landscape logo, mainly comment `lit1–lit3`;
  - **Main group B (coupling)**: `lit2` under 5 level coupling (`str / −0.50 / −0.25 / 0 / +0.25`), the same bottom chart five-level peer bundle;
  - **Driverless control C1 (`bg-G`), C2 (`bg-MG`)**: Guard separately, do not mix the pool;
  - **Low-rate test**: `r1` is listed in the own and control groups;
  - **Appearance pressure test**: `patchy` (plac) and `structured` (structured) two subsets of TRJ (26d / 220 cells) are listed in the side table according to TRJ's own protocol;
  - **Multi-time point compatibility layer**: `S4-d2` (0/26/52/78 days) and `S8-d2` (0..182 days per 26 days), each time 220 cells do not mix into the two main rankings, officially accept at P5 (and do light smoke verification at the end of P1/P3/P4 of Track 1).

### 2.2 RELATE TABLE AND THREE-LAYER DATA DIVISION

First, the `family_id` affinity table is constructed from the bottom landscape seed, shared with the airport and derived relationship. All drive/coupled variants, simulators, $\beta$, repeat groups and training subsamples of the same base map are forcibly attributed to the same `family_id`. The used base maps of the old UA, TRJ, L2d and 2B are all registered as used.

| Data layer | Scale and composition | Purpose and permission boundaries |
| :--- | :--- | :--- |
| **E Layer (explore the sandbox) ** | **96 Case **: A Organize 36 (4 Speed × 9 Grid rotation 3 Drive) + B Organize 30 (5 coupling × 6 Set, must include `i1-d1 / i2-d2 / i3-d1`) + C1/C2 Unusual 9 + TRJ Plaque / Structured 12; Attached are the regression samples of each type of failure (each category up to 5 Case) | Track 1 Rapid prototype iteration, direction screening, collaborative mechanism verification and numerical physical examination; use `SHA256("UA-ACC-v1.1|E|" + dataset_id)` Determinism sampling maximizes independence family. ** No final significance release right ** |
| **D layer (expanded development)** | Reuse 338 set of old pilots (including obtainable failed samples) + the rest of the used development base landscape, covering the complete nine-grid, five-level coupling and C1/C2 | Screening the unique lock combination, doing four-grid and drop-one melting, multi-time point verification, ABM review and V batch efficacy estimation |
| **V layer (independent re-check)** | Priority is given to the development base map with unused certification; if it is insufficient, it will be generated in the new independent seed space according to the original generator specifications (the sample volume is determined by D. The actual measurement effect amount is determined by §11.3, and it is not written rigidly before the front) | Track 2 One-time frozen re-inspection (only evaluates a single lock combination and preset baseline). ** Never participate in the transfer or re-election; the original sealed confirmation set remains open throughout the whole process** |

### 2.3 Freeze baseline and explicit parameter contract

| Baseline | Definition of freezing | Answered questions |
| :--- | :--- | :--- |
| **U0** | [fit_sparse_joint()](../R/sparse-joint.R#L989) Current default (`birth_rate = 1`, `birth_rate_log_sd = 0.05`, `major_frequency = 0.01`, `major_count = 3`, `max_states = 5000`, `shell_power = 0.85`, `shell_sd = 0.5`, `initial_state = "balance"`, `balance_sd = 1`, `balance_level = "fixed"`, `history = NULL`) | Is the landscape estimate really accurate? |
| **K0** | UA historical default prediction path (explicit transmission research parameters `minobs = 10`, `n0 = 5e4`, `nb = 2e6`, `nboot_karst = 500`, `correct_efflux = TRUE`) | Maintain historical comparability (and [as_alfak()](../R/alfak-compat.R#L367) Package default `minobs = 20` Strictly distinguish) |
| **R2** | `U0`'s `F1b-m`(`mean_model` + `R_d ∪ P0`, replay [kua2_bundle()](karst_next_20261205_1433/R/kn_ua_fit.R#L61)) | Whether it exceeds the verified prediction baseline |
| **NC** | The distribution of the last training experience is still. | Is dynamic propagation better than static baseline? |
| **N0** | Fixed `b0 = 1` and other division rates, spread from all `P0` in `R_d ∪ P0` (empty `R_d` can also be counted) | Neutral reference and unified return that can be deployed by actual users |
| **Nmatch(M)** | The map `M`, starting point `P0`, $\beta$, engine and paired seed exactly the same as the evaluated candidate, and all nodes assign the weighted average split rate of the candidate on `P0` | After stripping the support set and the average, does **relative fitness difference** really bring forecast value? |
| **N / T** | Follow [historical ground truth reference ](karst_next_20261205_1433/R/kn_e2_forecast.R#L124) (`N` including real growth level and survivability; `T` is the true landscape, only O arm) | Remaining gaps with the neutral and true landscape of the oracle |

---

<a id="metrics"></a>
## 3. Unified estimation target and scoring criteria (freeze definition)

### 3.1 Three sets of estimated targets (`H` / `B` / `G`)

Using the precise alignment of v1.0, three sets of values are saved in parallel for each evaluation node ($k$ as the karyotype, $b$ as the split rate, $P_{kk}$ as the self-reserved probability, and $\delta$ as the generator step length):

| Calibre | Definition of estimated side and real value side | Core uses |
| :--- | :--- | :--- |
| **H (History)** | Original `relative_fitness` vs Run 2 `nodes$rate`, keep the old center and old screening | Repret historical readings, old guardrails and M2 definition |
| **B (split rate)** | $\hat b = \exp(\text{log\_birth\_mean})$ in the domain, exported with the same definition outside the domain, and the comparison generator `nodes$fitness` (subtract the respective averages by freezing weight) | Learning error and prediction input of diagnosing the division rate itself |
| **G (net growth · main target of this round)** | Unified mapping $G(b, \beta) = \log(1 + \delta \cdot b \cdot v(\beta)) / \delta$; ABM-Karst takes $v = 2 P_{kk} - 1$, ABM-alfak subtracts $\overline{\beta}_c$ according to L2d; estimate the side generation is given $\beta$, and the ground truth of the side generation is real $\beta$ (with continuous limit $b \cdot v$) | **Landscape value and direction main assessment definition**, eliminate high CIN outflow definition misalignment |

- **Gold standard self-examination**: 22 2 karyotype and monochromosomal 3 neighbor,$\beta = 0.0022$, $b = 1 \to 1.002$, $\delta = 0.1$, ABM-Karst History `H` Step long appointment `+0.001818/day`, `G` Step long appointment `−0.002184/day`(The difference is allowed `1e-6`).
- Strictly distinguish between the native $\hat b$ of the model and the historical derivative (the lower denominator `max(2P_{kk}-1, 0.05)` is only used for historical `R2` replay, and must not pollute the `B/G` score).

### 3.2 landscape value and direction index

- **Fixed evaluation set**: Use the node [Run 2 Take a sample ](karst_next_20261205_1433/R/kn_run2_truth_lib.R#L43) (`d0` Observed, `d1`/`d2` Sample as much as you can separately 2,000); Main and side use [km_edges()](karst_next_20261205_1433/R/kn_measures.R#L232) (At least one end is observed and copied to increase the direction. `hi − lo`, Go to heavy). The candidate expansion does not change the evaluation node and the main edge, and it is forbidden to pass the evaluation node to the estimator. Fixed stratification according to the original `U0` label (`observed / unobserved`, `in_domain / dropped`, `major / non-major`).
- **Numerical main index**: one-step edge `RMSE_edge = sqrt(mean((p − t)^2))`, each distance node RMSE and peer fitness error ratio, median deviation, MAE, 90% absolute error quantidex, recovery slope over the origin `R-large` (for amplitude diagnosis only), `d0` Spearman related to the last cell weighting `d0` RMSE. `0 / 1 / 2–4 / 5–19 / >=20` is stratified according to the smaller end count, each layer has the same number of edges, each side RMSE and the total SSE share.
- **Direction main indicator**:
  - **Balanced accuracy** $\text{BA} = (\text{Recall}_+ + \text{Recall}_-) / 2$ (grouped by $t > 0$ and $t < 0$; $p = 0$ or abandon the non-zero ground truth, single-column outstanding rate); in addition, according to "major to neighbor", re-row positive and negative recall, to prevent the sacrifice of favorable side;
  - **Large step error rate**: follow [km_theta()](karst_next_20261205_1433/R/kn_measures.R#L254) ($\theta = \max(3\cdot\text{median}(\lvert t\rvert), 0.005/\text{day})$), while showing the M2 definition ($p\cdot t < 0$) and the penalty zero definition, as well as the low/too high two tail ratio;
  - In addition, full negative, full zero, etc. fitness and `U0` comparison are attached.
- **Uncertainty and rate sensitivity**: Separate report model native SD And calibration SD of 95% Coverage rate and width (not Zhang Guan Li Dai H/G Section of a normal route); Provide users with preset external $\beta$ Grid ([fit_sparse_joint_rates()](../R/sparse-joint-rates.R#L67)) Summary of direction stability.

### 3.3 Prediction score and four coverage tables

For the same dataset and time horizon $h$, first take the frequency mean $q$ after repeated normalization of each non-extinction ABM, and then calculate the smooth logarithm score according to the unified support $S_h = U^* \cup \text{supp}(T_h) \cup \text{supp}(Y_h)$:

```text
q_s(i) = 0.99 * q(i) + 0.01 / |S_h|
LS_h   = sum_i p(i) * log q_s(i)
Delta_LS_h = LS_h(candidate) - LS_h(reference)
```

At the same time, report W1, group change direction, movement distance ratio, Fig. 2d select signal (according to the actual starting point and the full `P0` two columns), $C_M$ and $K_h$. Any forecast results must be accompanied by **four coverage tables** (all pre-registration plans cover funnel tables, joint success intersection tables, new and lost tables for new laws/old methods only, and actual use tables for failures to be returned according to `N0 -> NC`). It is forbidden to create refined holidays by discarding difficult cases.

### 3.4 Pairing and Statistical Summary

- The main comparison is strictly paired according to `(family_id, population_id, dataset_id, beta_arm, horizon, engine, repetitions, support_version)`, and the seed key does not include the candidate name.
- When summarizing ** each `family_id` equals power** (first find the family value in the fixed design layer and then summarize, so that the family with many variants or many sides does not get additional votes).
- Report the cross-family median of the pairing difference/ratio and **10,000 whole family block resampling 95% interval** (less than 6 family only report description, no significant conclusion).

---

<a id="governance"></a>
## 4. Dual-track governance and engineering isolation (core efficiency improvement mechanism)

In order to completely break the dilemma of "turning in place with the burden of the third phase of clinical audit during the exploration period", this plan implements **strict Track 1 / Track 2 double-track separation**:

| Dimension | Track 1: Explore R&D track (P0–P4, main running E layer 96 set) | Track 2: Official confirmation track (P5, main running D layer + independent V layer) |
| :--- | :--- | :--- |
| **Data isolation (the two tracks are equally strict)** | Forced through `kn_boot_guard.R` → `kn_split_guard_start()` → positive development ID white list; method process `needs_truth = FALSE`, never touch real data, sealed set and V batch | Same as left, additional freezing `ua_acc_lock_v1.1.tsv`, exclusive lock and V batch lineage isolation audit |
| **Prediction engine** | Priority is given to the ultra-fast **DET** ([kn_ua_det.cpp](karst_next_20261205_1433/src/kn_ua_det.cpp)) that has passed the V1/V2/V3 inspection, and the single-wheel 96 set of fast output; only check small batches at P2/P4 key turning points ABM | The official master compares the unified use of matching **ABM5** (if the D layer 40 set detects ABM5/20 significant drift, it will be upgraded ABM20) |
| **Code and test burden** | Minimize the reuse of the existing `S/R` auxiliary library + independent patch isolation compilation to `S/build/ua_acc/<hash>/`; only run the kernel single test directly related to the current module (such as gradient/positive quality/definition/isolation) | COMPLETE `T01–T11` + ALL PRODUCTION PACKAGE EXISTING `testthat` RETURN + INDEPENDENT SECOND CODE `kn_ua_acc_second.R` FULL `1e-12` RECOLL |
| **Report and delivery** | Lightweight experimental notes + core three-axis summary TSV (value, direction, DET prediction, C1/C2 guardrail, failure and time-consuming), complete a round of iteration in half a day to a day | Complete delivery of 6 official summary table, `REP_UA_ACC_FINAL_v1.1.md`, complete hash inventory and follow-up draft |
| **Combination rules** | **It is allowed to join the E layer by physical coupling package** (Such as `P1-C`, `P4-C`), and then immediately make the net contribution of drop-one disassembly components. | Only lock a single final combination into V, V is strictly prohibited to reselect after solving blindness. |

**The directory and security boundaries remain unchanged.**: All experimental codes, patches and results are limited to `S/results_hpc/ua/ua_acc_*` of `S = ROOT/dev/karst_next_20261205_1433` and RED; baselines and candidates are installed in an independent R library and loaded in a clean process (check `find.package("karst")` and DLL hash); never directly modify `ROOT/R`, `ROOT/src`, global R library or old result directory.

---

<a id="p0"></a>
## 5. Track 1 · P0: Simplified baseline review and error attribution (target: 1–2 completed in days)

### P0.1 Archive old UA and isolation inspection (redundancy removal)
- **Old UA conclusion**: No longer write the "seclosure confirmation agreement draft" and "production package modification specification draft" for `U0 + Route 2` that has been clearly not included in the sealing confirmation set; only write [GM2 decision-making ](karst_next_20261205_1433/report/NOTE_UA_GM2_Ver2.md#L17) (close M2, freeze `U0 + R2` as the baseline, suspend the seal set) and [recalculate the registration form ](karst_next_20261205_1433/report/tables_UA_s4_coverage.tsv) status as a 1-page archive memo `NOTE_UA_ARCHIVE_CLOSURE.md`.
- **Environment and isolation self-test**: Confirm `KN_STUDY`, R/TMB/ compiler, package submission and old pilot path on RED; run [kn_static_check.sh](karst_next_20261205_1433/scripts/kn_static_check.sh) and [kn_split_guard_check.R](karst_next_20261205_1433/R/kn_split_guard_check.R) (including 5 negative examples: fake seal ID, unknown ID, repeat ID, wrong split, post-load overlay guard).

### P0.2 GM2 Stock 338 Set Sign error Quick Reading Table (< 5 CPU-h)
- Directly read the saved 338 set default rate fitting (`default` / `balance_free` / `initial_free`), strictly according to the complete pairing and three-arm intersection:
  - M2 unilateral large step wrong sign transfer matrix (`wrong -> right`, `right -> wrong`, `wrong -> zero`, `right -> zero`), distinguish between the real beneficial and harmful sides;
  - Output two definitions, `H` and `G`, at the same time, to verify how many errors and how many biases `balance_level = "free"` has corrected on the old data. The number of sets of missing original objects is directly recorded and missing, and P0.2 does not expand and re-re-represent without authorization.

### P0.3 E layer 96 set construction, `H/B/G` check and star error decomposition
- Construct E layer 96 set list and failure sample table, check 22 dimension `H/B/G` gold standard and $\delta$, $v(\beta)$ accurate mapping of each simulator.
- Run `U0` (D/O arms) on the E layer to do error decomposition of the star neighborhood of each major $m$ (record $e_{mj} = \hat\Delta_{mj} - \Delta_{mj}$):
  $$a_m = \operatorname{mean}_j(e_{mj}), \qquad L_{\text{shift}}(m) = a_m^2, \qquad L_{\text{within}}(m) = \operatorname{mean}_j\!\bigl[(e_{mj} - a_m)^2\bigr]$$
  $$F_{\text{shift}} = \frac{\overline{L_{\text{shift}}}}{\overline{L_{\text{shift}} + L_{\text{within}}}}$$
- Synchronously output `dropped` error share, cover funnel and single/multi-many major ratio, directly quantitatively support P1–P4 priority.

---

<a id="p1"></a>
## 6. Track 1 · P1: Two time point directions and forward throughux consistency repair (core first knife)

### 6.1 Why must the physical contradiction between `balance_level` and `log_n1` be repaired?

In [sparse_joint_model.h](../src/sparse_joint_model.h#L117-L137), the current `balance_level = "free"` is only multiplied by $e^\ell$ in the $t_0$ initial equilibrium residual, while the forward flux `log_n1` of $t_0 \to t_1$ is still fixed to use $\beta_0 = 5\times 10^{-5}$. Under the true steady-state mutation-selective equilibrium ($d_j < d_p$), the reason why the frequency remains constant at $[t_0, t_1]$ is that the continuous mutation inflow $M_{jp}^{\text{true}}$ offsets the selective attenuation $(d_p - d_j)$. If only $t_0$ is magnified 44 times and $t_0 \to t_1$ inflow is still 1 times, the model must force steady-state harmful neighbors to neutral $d_j \approx d_p$ in order to match the constant frequency, and push the `0 -> 1` Poisson fluctuation to positive value!

Therefore, the core design of P1 is ** to use a single zero anchor to unify the unilateral cloud flux parameter $\ell_+ \ge 0$ to unify the sudden inflow of $t_0$ and $t_0 \to t_1$, while maintaining the net growth rate `net(i)` anchoring input $\beta_0$ (no physical $\beta$, no distortion $2P_{ii}-1$) **:

- **Elemental equilibrium**([sparse_joint_model.h](../src/sparse_joint_model.h#L117-L120)):
  $$\text{balance\_residual}_i = \zeta_i - \log n_{i,\text{start}} - \ell_+$$
- **Forward mutation inflow**([sparse_joint_model.h](../src/sparse_joint_model.h#L133-L137)):
  $$\text{term}_{i \to j} = \log 2 + \log P_{ij}(\beta_0) + \ell_+ + g_i + \zeta_i + \log \phi_1(d_j, d_i; \Delta t)$$
  Among them, $\ell_+ = \operatorname{softplus}(u_\ell) \ge 0$, apply the semi-regular prior $\ell_+ \sim \operatorname{HalfNormal}(0, \sigma_\ell^2)$ of strengthening to zero contraction on the $\ell_+$ scale (including the exact transformation term $-\log\operatorname{sigmoid}(u_\ell)$).
- **Verify the steady-state self-coherence**: Substitute $n_j(0) = \frac{e^{\ell_+} M_{jp}(\beta_0)}{d_p - d_j} n_p(0)$, and the forward equation accurately gives $n_j(T) = n_j(0) e^{d_p T}$ - no matter how many times the real $\beta$ is higher than $\beta_0$, the real negative step length of the steady-state harmful clone $(d_j - d_p) < 0$ can be maintained without contradiction!
- **With the identifiable average trend soft constraint `S1`**: At [sparse_joint_problem()](../R/sparse-joint.R#L560) For each in the copy major $m$ Construct legal symmetry $\pm 1$ Neighborhood average row vector $C_m = \operatorname{mean}_j X_j - X_m$ (Excluding the other end is also major Pairing, without looking at the observation status), Its linear combination $u_m = C_m \cdot \text{coef} = \gamma_{\text{dist}} + \overline{\gamma}_{\text{curv}}$ Accurately corresponds to the identifiable average non-ploid step length (immune sheet major Common line bypass). Apply smooth convex punishment to its positive part:
  $$s(u_m) = \varepsilon \log\!\bigl(1 + e^{u_m / \varepsilon}\bigr) \quad (\varepsilon = 0.002), \qquad \text{penalty}_{S1} = \frac{1}{2} \operatorname{mean}_m\!\left[\left(\frac{s(u_m)}{\tau_S}\right)^2\right]$$
  Because `S1` suppresses the average step length and $\ell_+ \ge 0$ only absorbs excessive mutation clouds, the two are in opposite directions: ** real $\beta = \beta_0$ $\hat\ell_+ \approx 0$ and the O arm is intact; real $\beta \gg \beta_0$ $\hat\ell_+ > 0$ takes over the primary cloud and the new mutation during the period at the same time, `S1` stabilizes the overall direction without turning over! **

### 6.2 E layer experimental matrix (including reference, coupling package and drop-one ablation)

| arm_id | Configuration instructions | The purpose of the core test |
| :--- | :--- | :--- |
| `M00` | `U0` (`balance_level = "fixed"`, `shell_sd = 0.50`) | Baseline |
| `M10` | `balance_level = "free"`, `balance_level_sd = 1.0`, `shell_sd = 0.50` | Existing package options for reference (by package default `1.0` to avoid no regular injury O arm) |
| `M01` | `balance_level = "fixed"`, `shell_sd = 0.10` | Only tighten `shell` reference |
| `M11` | `balance_level = "free"`, `balance_level_sd = 1.0`, `shell_sd = 0.10` | Interactive reference of existing options |
| `P1-S1` | `M00 + S1` ($\tau_S = 0.03$) | drop-one Melting: only trend constraint, no pressure relief valve |
| `P1-S2t0` | `M00 + S2_t0` (only $t_0$ unilateral $\ell_+ \ge 0, \sigma_\ell = 1.5$) | drop-one Melting: Only repair $t_0$ balance, do not repair `log_n1` |
| `P1-S2c` | `M00 + S2_consistent` ($t_0$ + `log_n1` consistent $\ell_+ \ge 0, \sigma_\ell = 1.5$) | drop-one dissipation: consistent forward fux, no `S1` |
| **`P1-C`** | **`S1` ($\tau_S \in \{0.015, 0.03\}$) + `S2_consistent` ($\sigma_\ell \in \{1.0, 2.0\}$) ** | **Core physical coupling package (expected to win the main candidate)** |

- **Must be diagnosed**:
  1. On the 12 set of E pressure set, do 3 groups of initial values ($\ell_+ \in \{0.01, 0.5, 2.5\}$) multi-point test + 1D accurate integral comparison with Laplace approximation for `P1-C` to ensure that there is no contact edge multiple peaks or significant bias;
  2. Do the $2 \times 2$ diagnosis of **fitting $\beta$ × propagation $\beta$**(`DD / DO / OD / OO`) in the E layer, and strictly distinguish between "fitting error" and "propagation error" (fix the export of split rate map and random seeds when switching propagation $\beta$);
  3. Synchronously do the `series` template smoke test on a small batch of 4 time point (TRJ 4-tp) to confirm that `P1-C` is seamlessly compatible with multiple time points.

### 6.3 G1 Release Standard (E Layer Screening → Enter D / P2 Joint Evaluation)
- D arm A and B both groups need `G` side RMSE than $\le 0.98$ and $\Delta\text{BA} \ge +0.02$ (the target substantially significantly reduces the default rate error rate and makes `R-large` significantly positive), at the same time, the real favorable edge recall loss $\le 1\text{ pp}$, M2 does not worsen;
- O arm and `r1`, C1, C2 meet the bottom line guardrail (RMSE compared with $\le 1.02$, C1/C2 false step increase $\le 1\text{ pp}$);
- Compare `P1-C` with `P1-S2t0`, `P1-S1` and `M10`, and quantitatively record the net gain of forward forward throughss consistency.

---

<a id="p2"></a>
## 7. Track 1 · P2: Predict support expansion, overlay rescue and engine step length

### 7.1 Unified Score Complete Collection `U*` and Fair Comparison
Complete use of v1.0 § 7.1: The prediction side only uses the training count to generate the candidate graph key and hash freeze. The scoring side takes $U^* = U_{\text{old}} \cup \text{all preregistered candidate graphs} \cup \text{reference graphs}$ and reconstructs the future ground truth of each node $T_h$ to ensure that all candidates and references are in the same $|S_h|$ compare with smoothing; run `Nmatch(M)`, `N0`, `NC`, `R2`, `N`, `T` at the same time. Verify the old range `U* = U_old` reproduction error $\le 10^{-12}$.

### 7.2 Break the trap of "freezing `U0` mistakenly killing `Q2`": double fitting base synchronous evaluation expansion map
Compare the following prediction support and assignment rules on the E layer (84 set UA input), and ** must be run once on the `P1-C` fitting passed by freezing `U0` and P1 respectively**:

| Arm | Forecast support `M` | New node assignment | Answered questions |
| :--- | :--- | :--- | :--- |
| `Q0` | Original `R2` (`R_d ∪ P0`) | Not have | Replay `R2` |
| `Q1` | `Q0` + former 8 one-step neighbor of `P0` starting point (new $\le 512$) | `P0` weighted average $b$ (flat assignment) | `Q1 − Q0`: Pure coverage income |
| `Q2` | Same as `Q1` | Suit model native extrapolation (P1 is followed by `P1-C` trend; after P4 is upgraded to local GP extradiction) | `Q2 − Q1`: Non-flat extrapluded income in the same graph |
| `Q3` | `Q0` + former 32 one-step neighbor of `P0` starting point (new $\le 2048$) | `Q1/Q2` superior assignment + flat comparison with the same graph | Expand the marginal benefits of one step coverage |
| `Q4` (optional) | `Q3` + two-step neighbors of the former 2 `P0` starting point (additional $\le 512$) | as above | Only on the `Q3` day of 70, there is still $\ge 10\%$ when the real quality falls on the two-step increment set. |

- **Rules to prevent accidental killing**: If `Q2 < Q1` under the D arm of frozen `U0` (new neighbors are added due to `U0` positive `shell` deviation elevation), but `Q2 > Q1` under `P1-C` (or subsequent P4) fitting, **retain the non-flat assignment `Q2/Q3` to enter the final combination**, and do not be eliminated in advance based on bad fitting `U0`!

### 7.3 cover and rescue (path R and path A, strictly separate accounting)
- **Path R (native export bypass `minobs` crash)**: Only when the model is successfully fit but `minobs` When there is no qualified karyotype, bypass [as_alfak()](../R/alfak-compat.R#L396) Hard report errors, from fitting `major ∪ N_1(major) ∪ P0` Export the minimum prediction chart (the same `mean_model` Formula); When there is a qualified drawing, it is changed one by one, and it is kept. `as_alfak()` The original interface is backward compatible.
- **Path A (single anchor point rescue of zero cells in the domain)**: Only when a certain training point is in `D_fit` The number of internal cells is 0 When it causes a fitting error, in [sparse_joint_domain()](../R/sparse-joint.R#L64) In the patch, fill in the highest count karyotype of each empty time point (the flat ticket is determined by the total count and key) and reconstruct the one-step neighborhood, still keeping `max_states = 5000` The upper limit, only make up once.
- **acceptance**: Single column "New Rescue Set vs `N0`" and "All Actual Use Table"; only cover the non-mixed charging accuracy; if the new rescue case is significantly weak to `N0`, `N0` will be changed to the failure class.

### 7.4 step length and DET bridge (fix V2 threshold + avoid excessive exploration period ABM consumption)
- **Step diagnosis**: Fixed comparison of `dt ∈ {0.1, 0.05, 0.025}` days in the E layer (uniformly reached the same record day), and count the `f·dt > 0.1` warning and `f·dt >= 1` cut-off weights respectively; switch the unified step length only when the thinner unified step length is stable and brings $\Delta\text{LS} \ge 0.02$ (do not do the arm-by-arm dynamic `max(f)` step length). Optimize [kn_ua_det.cpp](karst_next_20261205_1433/src/kn_ua_det.cpp#L39) build kernel (avoid $O(n^2)$ double loop by adjacent hash), and align the original dense core item by item in the small figure.
- **DET Qualification Review (V1/V2/V3 Revised Version)**:
  - The exploration period (Track 1) only needs to run the bridge connection of the original drawing and the final **1–2 graph expansion/step length rules** (no need to change each exploration parameter to run 800 times ABM);
  - **V1**: The one-step transfer error of the toy diagram falls within 3 MCSE (zero-variance terms are exactly equal);
  - **V2 (repaired version)**: 40 set × 20 times ABM, at least 30 set meets `TV20 < TV5`, and meets **`max_h median(TV20 / TV5) <= 0.65` or `max_h median(TV20) <= 0.02`** (prevent DET from being accidentally killed by the ratio value due to small absolute background noise under extremely high precision);
  - **V3**: D layer master comparison, when the ABM5 differential interval does not include 0, the direction of DET must be the same.

---

<a id="p3"></a>
## 8. Track 1 · P3: Extra-observed karyotype (P3A) and high CIN dynamics (P3B)

### 8.1 P3A: Extraterritorial observed karyotype (`dropped`) - repair extraption first, and then return to the training with accurate truncation of the two terms.

#### P3A-1: Pure prediction extrapolation repair (repair v1.0 `D3` radius hard injury)
Under the premise that the fit remains unchanged, compare the 4 species prediction assignment of the `dropped` karyotype:
- `D0`: Now package `observed_level` constant coverage;
- `D1`: Directly take the fitting trend $t_k$;
- `D2`: Shrink `c + 0.25 * (t_k - c)` to `observed_level`;
- `D3_fixed`: **Fully observed karyotype (including major and all states in the cell domain) index L1 distance from the nucleus is local smoothing**: Take the observed karyotype in the $m \le 5$ domain closest to $k$ (no `<= 2` hard truncation, solve the problem of degeneration back to `D0` at high CIN distance major $\ge 4$ step), weight $w_j = \exp(-d_{kj} / \ell_0) \cdot \min(n_j, 20)$ ($\ell_0 \in \{2, 4\}$), predict $c + \lambda (L - c)$ ($\lambda = \sum w / (\sum w + 5)$).

#### P3A-2: Accurate bilateral truncated binomial/multiple likelihood (4 row mathematics eliminates all selection bias)
For the `sparse_joint_major()` truncation problem and `S=1` asymmetry problem pointed out by v1.0, construct **strict and unbiased precise condition likelihood**:

1. **Symmetrical screening**: Only enable condition for the `dropped` nuotype with a total count of $S_k = \sum_{t=0}^{K-1} y_{tk} \ge 2$ (completely eliminate any asymmetry of `S = 1`).
2. **Accurate bilateral truncation normalization (two time point closure)**: The frequency threshold of major that actually takes effect when the fit domain is determined is $\phi_{\text{eff}}$ ($\phi_{\min} = 0.01$ when the `max_states` limit is not triggered), and the lower limit of the count is $n_{\min} = 3$. For $k \in \mathcal{O} \setminus \mathcal{D}$ and $S_k \ge 2$:
   - When $S_k < n_{\min}$, there is no truncation mentioned as major, and the legal interval is $[L_k, U_k] = [0, S_k]$;
   - When $S_k \ge n_{\min}$, the exact event that the karyotype does not become major is $y_{0k} < c_0$ and $y_{1k} < c_1$ (of which $c_t = \lceil \phi_{\text{eff}} N_t \rceil$), so the legal interval is:
     $$L_k = \max(0,\ S_k - c_0 + 1), \qquad U_k = \min(S_k,\ c_1 - 1)$$
   - If $L_k \ge U_k$ (for example, $N_0 = N_1 = 220, S_k = 4$ only allows `(2,2)`), the conditional distribution degrades to a single-point probability 1, skip it directly (contribute 0 likelihood, 0 deviation);
   - When $L_k < U_k$, the exact conditions of $\eta_k = (d_k - d_r) T + \theta_1$ and $p_k = \operatorname{sigmoid}(\eta_k)$ are likely to be:
     $$\log P(y_{1k} \mid S_k, A_k) = \log\binom{S_k}{y_{1k}} + y_{1k}\eta_k - \log\!\left(\sum_{j=L_k}^{U_k} \binom{S_k}{j} e^{j \eta_k}\right)$$
   - **Multi-time promotion ($K > 2$)**: For $S_k \ge 2$ and $S_k < \min_t \lceil \phi_{\text{eff}} N_t \rceil$ (or only $S_k = 2$), use untruncated Multinomial directly; if it is overboundary, it is normalized by enumeration of the legal vector $y_{tk} < c_t$ (the high-dimensional superboundary point can be directly returned to extraction without complex integration).
3. **Prevent non-major one-step inflow interference**: Since `dropped` is at least 2 steps away from all major, it is not affected by major one-step inflow; then exclude (or sensitivity control) a high count ($n_j \ge 5$) observation non-major is a very small number of `dropped` types that happen to 1 step.
4. **First, simulate the zero bias, and pass the E layer TMB**: On the 10,000 secondary independent simulation, compare the "naive condition two terms", "no truncated $S \ge 2$" and "precise double-sided truncation two terms" to verify that the mean deviation of the precise truncated version under the complete `sparse_joint_major()` rule falls within 3 MCSEZ and the direction misclassification increment $\le 1\text{ pp}$. Immediately after passing, connect this ~15 line C++ to the E layer `P1-C` to fit, measure `dropped` RMSE, global trend improvement and predict gain!

### 8.2 P3B: High CIN (`lit3`) First-order Approximation and Dynamic Diagnosis
Completely retain the clear design of v1.0 §8.2:
- First, $\beta \in \{5\text{e-}5, 1.1\text{e-}4, 4.9\text{e-}4, 2.2\text{e-}3\} \times b_0 \in \{0.5, 1, 2\} \times T \in \{11, 26, 70\}$ is covered in the 4 fixed small diagram (single peak, double peak, adjacent beneficial/harmful, no selection). With the matrix index $\exp(AT) n_0$ and discrete expectation recursion as a reference, the approximate error of **initial equilibrium history** and **interval forward propagation** is quantified respectively.
- Only confirm a certain kind of condition error in a fixed small diagram. $> 0.005/\text{day}$ At that time, it was compared in the E layer:
  - `H1`: Eliminate the long history that has been judged to be distorted according to $(\beta_{\text{given}}, b_0, h)$ in the original candidate history collection;
  - `T1`: Deterministic internal sub-step propagation (no random latent state and drift terms are added, only cache $\log n$ repeats the first-order step in each step and retains the global logarithm offset), only meets the small figure TV $\le 0.01$ in the $\le 16$ step, and in the E layer `lit3` 26–70dZ does reduce the edge RMSE $\ge 5\%$ and time-consuming $\le 2\times$ is retained.

---

<a id="p4"></a>
## 9. Track 1 · P4: Collaborative space core and strict logarithm concave long tail residue prior

### 9.1 Repair P4.1 Information Diagnosis (remover the logical inversion of the collapse `U0` residue)
Cancel the pre-blocking gate in v1.0 that "the unobserved RMSE must first be reduced to $\ge 2\%$ with `U0` collapse parent residual regression before opening the space model" is changed to two non-inverted diagnoses:
1. **No model counting space correlation physical examination**: Between the E layer observation karyotype pairs, directly calculate the correlation between the experience logarithm growth rate difference $\log\!\frac{y_{1i}+0.5}{y_{0i}+0.5} - \log\!\frac{y_{1j}+0.5}{y_{0j}+0.5}$ and L1 from $d_{ij} \in \{1, 2, 3, \ge 4\}$ (compared with 200 sub-replacement), and quickly confirm the spatial signal intensity that can be observed in each landscape family (own, coupled, plaque, structured);
2. **Directly enter E layer joint fitting and evaluation**: Subject to the **joint fitting retention/unobserved end measurement performance** of the E layer (based on `P1-C`), no longer use one-way regression to replace two-way space borrowing.

### 9.2 Collaborative residual prior package (based on [unobserved_bias](../validation/sparse_joint/unobserved_bias/README.md) Lesson design)

[unobserved_bias/README.md](../validation/sparse_joint/unobserved_bias/README.md#L38-L42) has been proved that ** Enlarging the independent Gaussian residual scale to `0.12` will weaken the global trend and hurt the observed neighbors**. The correct direction is not to amplify the Gaussian variance, but to keep the **tight core** to keep the global trend and 0 cell robustness, and at the same time superimpose **space borrowing** and **strict logarithm concave long tail**:

1. **`P4-NNGP`(L1 index kernel GP with sparse anchors, strictly positive)**:
   - Anchor set $\mathcal{A}$: take the fitting majors (up to 50, sorted by total number of training and key determinism);
   - Anchor joint prior: adopt a strictly positive L1 index core
     $$r_{\mathcal{A}} \sim \mathcal{N}\!\bigl(0,\ \sigma_r^2 K_{\mathcal{A}\mathcal{A}}(\ell)\bigr), \qquad K(x, x') = \exp\!\left(-\frac{\|x - x'\|_1}{\ell}\right)$$
     (**Net use Matérn-3/2 at L1 distance**);
   - Non-anchor condition prior (including the `dropped` karyotype of a one-step neighbor in the domain and P3A-2): each non-anchor point $j$ is only subject to the nearest $m \le 3$ anchor point $\text{pa}(j)$ (the single parent neighbor in the domain degrades to $r_j \mid r_p \sim \mathcal{N}(\rho r_p,\ (1-\rho^2)\sigma_r^2),\ \rho = e^{-1/\ell}$), and the negative logarithm density strictly includes $\log\sigma_r + \frac{1}{2}\log v_j$ and the anchor block $\frac{1}{2}\log\lvert K_{\mathcal{A}\mathcal{A}}\rvert$; when $\ell \to 0$ ($\rho = 0$) is accurately degraded to the original independent model;
   - **Synchronous upgrade `predict()` local GP external push**: For any extraterritorial karyotype $x$ (including unfitting `dropped` and P2 extended `N_1(P0)`), use the unified anchor condition GP mean value:
     $$\hat g(x) = z(x)^\top \hat\gamma + k(x, \mathcal{A}) K_{\mathcal{A}\mathcal{A}}^{-1} \hat r_{\mathcal{A}}$$
     Replace the stiffness constant `observed_level` and pure global quadratic extrapolation.
2. **`P4-PH` (strict logarithm concave Pseudo-Huber condition innovation tail)**:
   - Standardize the conditions and innovate $z_j = (r_j - w_j^\top r_{\text{pa}(j)}) / (\sigma_r \sqrt{v_j})$, and replace the pure Gaussian quadratic tail with strictly logarithic concave Pseudo-Huber density:
     $$-\log p(z_j) = \kappa^2 \left(\sqrt{1 + \frac{z_j^2}{\kappa^2}} - 1\right) + \log Z(\kappa) + \log\sigma_r + \frac{1}{2}\log v_j$$
     (Among them, $Z(\kappa) = 2\kappa e^{\kappa^2} K_1(\kappa^2)$ is a precise normalized constant, and the constant $\kappa \in \{1.0, 1.5\}$ is fixed for testing; at the same time, check the tight core sensitivity of `log_scale_prior_mean[4]` set to `log(0.015)` and `log(0.03)` to avoid core collapse to `0.006` and not excessively weaken the trend).
   - **Mechanism**: Keep the Gaussian core tight in the small noise area of $\lvert z_j\rvert \ll \kappa$ (stabilize the 0–1 cell and C1/C2 guardrail); turn the strong evidence of the $\lvert z_j\rvert \gg \kappa$ drive zone (5–19+ cell) into a linear exponential tail, stop the 35 nat secondary wall from flattening, and the whole space is strictly logarithmic concave to avoid the multi-peak disaster of Student-t / B1.
3. **`P4-U4` (optional · only turn on after P1-C clears the positive `shell` bias)**:
   - On `P1-C`, first measure the fixed sharing ratio `U4a` ([REP_L2d_coupling_Ver6.md](karst_next_20261205_1433/report/REP_L2d_coupling_Ver6.md#L39)); only when the strong coupling does not degenerate, the weak coupling significantly decreases and the multiple initial values are stable, will the regularized sharing ratio $\pi \in (0,1)$ be further tested.

### 9.3 E Layer collaborative test and compulsory physical examination
- **Experimental arm**: with `P1-C`(+ passed `P3A-2` / `P3B`) for the base, run synchronously:`Base`, `Base + P4-NNGP(fixed ρ=0.35 / learn log ℓ)`, `Base + P4-PH(κ=1.0, 1.5)`, ** collaborative package `P4-C = Base + P4-NNGP + P4-PH`**, and** The same margin $\sigma$ Matching independent Gaussian comparison** (it is confirmed that the return does come from space borrowing and long tail rather than simply relaxing the variance).
- **Numerical and multi-peak audit**: Do the initial value of the 3 group (original starting point, 0.5×, 2× residual scale) + small chart center differential gradient check (relative error $\le 10^{-5}$) on the E layer 12 set pressure input; if there is a $> 1\%$ large step direction divergence or inexplicable non-positive under the similar target (each node difference $\le 10^{-5}$), immediately converge and parameterize or reduce back to a simpler version.
- **G4 release standard**: Relative to `Base` in the E layer, it is necessary to show a clear gain in A/B (especially at the unobserved end, 5– 19 cell step, `patchy/structured` and 70 day DET prediction). The 0–1 cell layer and C1/C2 false step do not exceed the guardrail, and are better than the same $\sigma$ independent control.

---

<a id="p5"></a>
## 10. Track 2 · P5: D layer combination dissipation, multi-time point compatibility and V approval official review

**Trigger conditions**: Only when Track 1 (P1–P4) runs out at least one candidate package to improve the value, direction or prediction at the same time (priority three-axis synchronous improvement) in the E layer, the heavy engineering and full audit of Track 2 will be started.

### 10.1 D layer full combination, four-grid interaction and Drop-One melting
1. Evaluate the winning candidate combination of Track 1 on the expanded development set **D layer** (recorded as `NEW_FIT` + `NEW_MAP`), build a complete four-grid matrix: `U0 × R2`, `NEW_FIT × R2`, `U0 × NEW_MAP`, `NEW_FIT × NEW_MAP`, accurately separate the fitting contribution, predict the derived contribution and positive interaction return (especially to check whether `NEW_FIT` unlocks the non-flat assignment gain of `NEW_MAP`).
2. **Module by module Drop-One melting**: For each module in `NEW_FIT + NEW_MAP` (`P1-C`, `P2` graph expansion, `P3A`, `P3B`, `P4-NNGP`, `P4-PH`, `P4-U4`) do an independent melting of "only remove this item". If after deleting a module, the two groups of A/B RMSE change $< 1\%$, BA change $< 0.5\text{ pp}$, LS change $< 0.01$ and do not lose the unique coverage income, then clean up in reverse order to keep **the simplest and most effective combination**.
3. The official main comparison of the D layer is all cut back **matching ABM5** (and first check ABM5 vs ABM20 in the D pre-selected 40 set: if the main $\Delta\text{LS}$ changes and the absolute difference is $\ge 0.02$, or the mean difference is $> 0.01$, then the V layer uses ABM20 uniformly).

### 10.2 Multi-time point port and compatibility formal acceptance (K = 2, 4, 8)
Only transfer the selected modules in the lock combination to the multi-point template, and it is strictly forbidden to silently ignore the switch:

| Entrance and template | Scope of transplantation | Forced assertion |
| :--- | :--- | :--- |
| **K = 2** ([sparse_joint_model.h](../src/sparse_joint_model.h)) | `pair` main template, receive `dt` or equivalent `times` | Under the same setting, the `anchored / pairwise / state_space` three entrances are exactly the same as `pair` at K=2; the production baseline is reproduced bit by bit when the new switch is turned off. |
| **K > 2 `anchored`** ([sparse_joint_series_model.h](../src/sparse_joint_series_model.h)) | Share `P1-C` (one-sided $\ell_+$ simultaneous initial equilibrium and forward inflow of each $\tau_k$), `P3A-2` (symmetrical truncation Multinomial), `P4` share the prior layer; extract the common structure to avoid copying drift | Each effective time point is only counted once, the initial state prior is only counted once, and the missing observation intermediate point follows the original strategy. |
| **`pairwise`** ([sparse_joint_pairwise_model.h](../src/sparse_joint_pairwise_model.h)) | If `P1-C` / `P4` is transplanted, the whole sequence shares the unique $\ell_+$ and landscape prior; do not repeat the superposition of the same `dropped` conditional likelihood in the outer layer. | The explicit annotation of the intermediate count adjacent interval is repeated, and the sensitivity arm of the single column intermediate weight is returned to 1 |
| **`state_space`** ([sparse_joint_state_space_model.h](../src/sparse_joint_state_space_model.h)) | Share the initial balance (including $\ell_+$) and the common landscape prior; retain the original drift scale and `transition_offset` | If the port `T1` sub-step only changes the conditional mean propagation, and does not mix into the drift scale. |

- **Four experimental designs at multiple time points** (Reuse the same group nested sampling, K=4 in 0/26/52/78 days, K=8 in 0..182 days):
  1. **Upgrade inspection with K** (Main compatibility acceptance): K=4, K=8 on `new combination vs baseline at the same K`, in the Lord `anchored` Path requirements `G` The ratio of the edge to each distance RMSE $\le 1.02$, BA decrease $\le 1\text{ pp}$, $\Delta\text{LS}$ 95% lower limit $\ge -0.02$, the number of failures does not increase;
  2. **The same beginning and end and single point depth** (2 point 220 vs 4/8 point each point 220): the total income of quantification plus intermediate sampling;
  3. **Fixed total cell budget** (2 points each 220 vs 4 points each 110 vs 8 points each 55, all 440 cells, according to frozen seeds without putting back sampling): Answer whether multi-point sampling is better under the same sequencing budget;
  4. **Non-regular interval and time translation** (Delete the 3 and 6 points in the 8 points + the overall translation timestamp): Check that the real time interval is correct.

### 10.3 Lock and Independent Development Batch V Retest
- Only when the point estimation and guardrail of the D layer lock combination reach the §11 preset target, the frozen lock file `ua_acc_lock_v1.1.tsv` will be generated (record submission, patch, environment, lineage, V list, seed, graph rule and script hash) and the **V layer one-time independent review** will be started.
- **Independent second code recomputation**: Independently written `kn_ua_acc_second.R` independently recalculates all indicators and judgments from the original node, edge and repeated $q$. The sample key, count and judgment must be exactly the same. LS / ratio / interval difference $\le 10^{-12}$.

---

<a id="acceptance"></a>
## 11. Final acceptance criteria and stop conditions

### 11.1 guardrail bottom line (Track 1 keep an eye on, Track 2 forced veto)

Continue to use [2025-12-25 plan §4.6](PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md#L216) And in `G` and `H` Dual-caliber synchronous inspection (it is strictly forbidden to hide the degradation of old indicators by changing the ground truth definition):

| Code name | Judgment rules | Stop conditions |
| :--- | :--- | :--- |
| **N-a** | `d0/d1/d2` node RMSE relative to U0 $\le 1.02$, `d0` Spearman decrease $\le 0.01$, original 95% interval coverage decrease $\le 0.02$ | If any limit is exceeded, it will be rejected. |
| **N-b** | 11 day training interval RMSE compared with $\le 1.02$, traditional one-step symbol reduction $\le 1\text{ pp}$ (single column 11d × 65 cell forced review grid) | If any limit is exceeded, it will be rejected. |
| **N-c** | The number of fitting failures did not increase, the proportion of convergence code 1 increased $\le 5\text{ pp}$, and the time-consuming mid-level fitting under matching resources $\le 2\times$ | If the numerical value collapses or cannot be explained, it will stop if it is not positive. |
| **N-d** | Non-drive comparison C1, C2 **separate judgment**: one-step relative zero RMSE compared with $\le 1.02$, judged to increase the proportion of $\le 1\text{ pp}$ | If any background exceeds the limit, it will be rejected. |
| **F-b** | C1, C2 with the same engine K0 $\Delta\text{LS}$ 95% lower limit each $\ge -0.02$ nat/ cells (for `N` / `N0`) | If any background is not approved, it will be rejected. |
| **F-c** | True $\beta$, original Fig. UNDER THE 2d STARTING POINT DEFINITION, THE LOWER LIMIT OF THE `N` DIFFERENCE INTERVAL $> 0$, COMPARED WITH K0 DIFFERENTIATION $\le 0.03$, EACH major ERROR $\le 1.05\times$ K0 | Separately list the full `P0` sensitivity table |
| **F-d** | The valid unit is missing $\le 5\%$, `fm_check_run()` all passed, the default $\beta$ to K0 $\Delta\text{LS}$ interval upper limit $\ge 0$ | Cross the boundary or confirm that it is behind K0 and stop |
| **ACC** | A/B The native prediction coverage rate does not decrease; real favorable side recall loss $\le 1\text{ pp}$; M2 large step sign error increase $\le 1\text{ pp}$; 70 day and 11d × 65 grid pair R2 $\Delta\text{LS}$ spread $\ge -0.02$ | The benefit of a single group shall not offset the excess of another group. |

`r1` low-speed is equipped with the design's own and control group, which requires the same non-destructive bottom line.

### 11.2 final research main endpoint (V batch independent re-examination, A and B two main groups cross the line respectively)

The following is the main endpoint of the default rate D arm (all intervals are full family paired bilateral 95% intervals, which must be estimated and meet the standard at the same time as the interval):

| Main end point (D arm, default $\beta = 5\times 10^{-5}$) | The minimum useful point profit | 95% interval requirements |
| :--- | :--- | :--- |
| **Numerical value**: `G` One-step RMSE (candidate / U0) | $\le 0.95$ (down $\ge 5\%$) | Upper limit $< 1$ |
| **Directions**: `G` Balanced Accuracy BA (Candidate − U0) | $\ge +0.03$ (increment $\ge 3\text{ pp}$) | Lower limit $> 0$ |
| **Prediction (common success set)**: $\Delta\text{LS}$ (candidate − R2) | $\ge +0.02$ nat/ Cells | Lower limit $> 0$ |
| **Forecast (the same supporting relative value)**: $\Delta\text{LS}$ (candidate − `Nmatch`) | $\ge +0.02$ nat/ Cells | Lower limit $> 0$ |
| **Prediction (actual use includes return)**: $\Delta\text{LS}$ (candidate − R2 including return) | $\ge +0.02$ nat/ Cells | Lower limit $> 0$ |
| **Prediction (actual use of neutral)**: $\Delta\text{LS}$ (candidate − `N0`) | $\ge +0.02$ nat/ Cells | Lower limit $> 0$ |

- **Dual rate and practical threshold anti-counterfeiting**:
  1. At the same time, the layered readings of **O arm (true $\beta$)** and `lit3` are announced; O arm requires at least all guardrails to pass. If it is to claim that "both rates significantly exceed neutrality", then the lower limit of $\Delta\text{LS}$ of historical `N` and `Nmatch` and O arms on A/B must be $> 0$ and the spread $\ge +0.02$, and the lower limit of neutrality for the same graph on the 70th day $\ge 0$;
  2. The `d0/d1` relative fitness error ratio of the synchronous report `G` and the accuracy of the original one-step symbol; if the error ratio of any main group `d0/d1` is still $\ge 1$ or $\text{BA} \le 0.5$, the conclusion is limited to "relative improvement of the old version", and it shall not be claimed that it has reached practical accuracy;
  3. Only when it is declared that a single axis or a sub-scene is significantly effective, Holm correction (single-sided total $\alpha = 0.025$) is performed in the pre-registration declaration family.

### 11.3 V Batch sample size and readability rules
- Do not blindly promise large-scale new data production before exploration; after the D layer is locked in a single combination, the family pairing residual vector (retained correlation) based on D actual measurement simulates the 2,000 batch (zero effect verification) in the independent family of 24 / 36 / 48 / 72Z, and select the minimum feasible scale of the joint pass rate $\ge 80\%$ (if the actual measurement effect is significantly greater than the minimum useful benefit, priority can be given to 24–36 independent family to complete efficiently).
- Minimum readability: each main group is valid family $\ge 20$ and accounts for the pre-registration $\ge 80\%$; each official guardrail layer $\ge 6$ independent family. It is strictly forbidden to make up the sample after seeing the V results.

---

<a id="run"></a>
## 12. Resource management, minimum test list and start-up steps

### 12.1 compute resources control and breakpoint recovery
- **Control fee according to the track**: Track 1 (E layer 96 set + DET) according to each stage, first run 12 set timing sample measurement No. 75 percentile unit price and then release the full E; single-stage estimated or actual consumption exceeds the registration estimate 1.5 times immediately suspend review. Track 2 (D layer ABM + V batch) must approve the budget after `NOTE_UA_ACC_FREEZE_v1.1.md` approval.
- **Atomic drop and exit code**: The output first writes the temporary file verification and then the atomic name is renamed, and the task key binds the specification and the input hash; the exit code follows `0` (complete), `1` (realization error), `3` (lack of input), `4` (insufficient resources), `5` (guard refuses to read); `1` or `5`Z appears, pause immediately. Mac remaining space $< 300\text{ MiB}$ stops returning, and the large object remains in RED.

### 12.2 track split test list (no pre-stacking, unlocked by stage)

| Stage unlock | Test items | Must pass the assertion |
| :--- | :--- | :--- |
| **Track 1 · P0 Unlock** | `T01` history replay, `T02` H/B/G 22 dimension difference example, `T03` BA boundary alignment with M2, `T08` data and guard isolation | Accurate reproduction of old results, H/G abnormal number reproduction, missing BA record NA, guard 5 negative case rejection |
| **Track 1 · P1–P4 Unlock by module** | `T04` single major rank /S1/ consistent $\ell_+$ gradient and 1D integral, `T05` precise truncated binal zero bias check, `T06` unified `U*` and resequence invariance, `T07` DET/ABM quality account and V1/V2/V3 | Gradient error $\le 10^{-5}$, truncated binomial zero bias $< 3\text{ MCSE}$, `U*` reproduction $\le 10^{-12}$, no boundary |
| **Track 2 · P5 Unlock before locking** | `T09` sequence (K=2 three entries consistent, 4/8 point, missing midpoint, time translation), `T10` breakpoint recovery, `T11` statistical resampling and reverse verification + full set of production package original `testthat` | The original test expected zero changes and all passed; independent second code `kn_ua_acc_second.R` full recomputation difference $\le 10^{-12}$ |

### 12.3 Delivery and Final Stop
- **Track 1 Stage Product**: Lightweight experimental record `NOTE_UA_ACC_P{0..4}_v1.1.md` + core three-axis summary table (put `S/report/tables_UA_ACC_v1.1/`).
- **Track 2 Official Product**: 6 official delivery form (`ua_acc_{flow,landscape,forecast,ablation,series,verdict}.tsv`), `REP_UA_ACC_FINAL_v1.1.md`, and the complete hash list checked independently.
- **The final stop point**: After the completion of V batch and independent recomputation, submit the freezing combination conclusion, the one-time sealing confirmation agreement draft and the backward-compatible package modification specification draft for separate approval; if only partially meet the standard, the valid sub-items and limitations will be delivered truthfully; ** The sequalation confirmation set will not be automatically opened or the production package will be directly modified. **

### 12.4 Executive Start-up List
- [] **Step 0**: Check the path of baseline commit `6e8167c` and RED; write 1 page old UA archive memo `NOTE_UA_ARCHIVE_CLOSURE.md`; run isolated self-test and `T01/T02/T03/T08`.
- [] **Step 1 (P0) **: < 5 CPU-h Read the 338 set of stock `balance_free` / `initial_free` sign error table; build the E-layer 96 set list and failure sample table, and run the `H/B/G` and `F_shift` decomposition of `U0`.
- [] **Step 2 (P1 · First Core Knife)**: Realize `P1-C` (`S1 + S2_consistent`, $\ell_+ \ge 0$ enter `log_start` and `log_n1` at the same time), complete 8 arm control, multi-point physical examination and `DD/DO/OD/OO` diagnosis in the E layer, and do the 4-tp smoke test.
- [] **Step 3 (P2 · Prediction closed loop)**: Build a unified `U*` scorer and high-efficiency DET core, run `Q0–Q3`, path R/A and step length test on **`U0` and `P1-C` double-fitting base**, and run V1/V2/V3 bridge the shortlisted expansion chart.
- [] **Step 4 (P3A/P3B · Extraterritorial and High CIN)**: Verify `D3_fixed` extraption and **precise bilateral truncated binomial likelihood ($S_k \ge 2$)** Zero deviation after access to E layer TMB; complete high CINZ fixed small diagram dynamics diagnosis, and access `H1/T1` on demand.
- [] **Step 5 (P4 · Collaborative Prior)**: Test `P4-C` in the E layer (L1 index core Anchored NNGP + strict logarithmic concave Pseudo-Huber innovation + local GP extrapolation) and the same $\sigma$ contrast, 12 set multi-starting physical examination; on-demand test `U4a`.
- [] **Step 6 (Track 2 · P5 officially confirmed)**: Push the winning combination of Track 1 into the D layer to do the four-grid matrix, drop-one dissipation, K=4/8 compatibility and other budget tests, complete the `T09–T11` and package regression test, freeze `NOTE_UA_ACC_FREEZE_v1.1.md`, and execute the independent V approval and the second code `1e-12` recomputation after approval.
