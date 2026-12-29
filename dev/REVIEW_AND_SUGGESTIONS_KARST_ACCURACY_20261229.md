# KARST Sparse Data Accuracy Improvement: In-depth Review and Specific Improvement Suggestions

- **Date**: 2026-12-29
- **Scope of review**:
  - Production package core source code: [sparse_joint_model.h](../src/sparse_joint_model.h), [sparse_joint_series_model.h](../src/sparse_joint_series_model.h), [sparse_joint_pairwise_model.h](../src/sparse_joint_pairwise_model.h), [sparse_joint_state_space_model.h](../src/sparse_joint_state_space_model.h), [sparse-joint.R](../R/sparse-joint.R), [alfak-compat.R](../R/alfak-compat.R), [forward-closed-form.R](../R/forward-closed-form.R), [karst_method.tex](../doc/karst_method.tex)
  - The latest implementation plan: [PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md](PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md), [PLAN_UA_EXEC.md](karst_next_20261205_1433/PLAN_UA_EXEC.md), [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md)
  - Experimental results and gate report: `dev/karst_next_20261205_1433/report/` under UA (Stage 1 / 2A-1 / 2A-2 / 2B / M2 and gate memo), L2d (GAP / Stage 6 / Coupling / Rate / vs alfak), OL1d/OL1e and TRJ report
- **Core goals**: For **sparse data** (with **two time points** as the main object, naturally compatible with **multiple time points**), the three primary metrics of KARST are synchronously upgraded:
  1. **Landscape numerical accuracy** (RMSE, `R-large`, step length, moving distance);
  2. **Landscape Directional accuracy** (One-step sign accuracy, large-step error rate, cross-clone sorting);
  3. **forecast accuracy** (Log score, selection signal, long-horizon performance, stable and better than the neutral baseline under the true rate and the user's default rate `5e-5`).
- **Evidence and quarantine statement**: This article is only based on the development of simulation reports, package source code and mathematical analysis. It does not involve any real data or sealed confirmation sets, and does not change any production packages or experimental documents.

---

## 1. General judgment and status quo score card

**Core conclusion: The current experimental project is very rigorous, but the overall plan is stuck in the local optimization of "only repairing the periphery and not moving the root cause".**

After the latest round (GAP + Line UA + M2) input exceeds 4,000 CPU hours, the only output verified by the development set is **Route 2** (`F4: mean_model` + `F1b: R_d ∪ P0`). Its essence is only to fix two engineering defects of the predictive export interface:

- The contribution to the numerical accuracy and directional accuracy of **landscape itself is 0**;
- Even in terms of prediction accuracy, it is still behind the real landscape about **2/3 notch** (own landscape `−0.801`, coupled landscape `−0.779` nat/ cells, see [REP_UA_stage2B_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage2B_Ver2.md));
- Under the **default missegregation rate `5e-5`**, which is closer to the real use scenario, Route 2 **still can't beat the neutral prediction** (own `−0.074` is undecided, and the coupling `−0.106 [−0.291, −0.051]` lags behind neutral).

### 1.1 Current Status and Historical Attempt Review Table

| Route / Module | Source report | numerical accuracy | directional accuracy | Prediction accuracy (LS) | Root cause / failure mechanism |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Route 2** (`mean_model` + `R_d ∪ P0`) | [REP_UA_stage2B_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage2B_Ver2.md) | No change (0) | No change (0) | Relative default KARST +0.381 (own) / +0.446 (coupled); relatively neutral: true rate +0.156 / −0.087, default rate −0.074 / −0.106 | Only the growth level and starting point truncation were repaired; the model was not changed, and the lost `N_1(P0)` was not made up on the way. |
| **F2** (Aftertreatment z- shrinkage) | [REP_UA_stage2A2_Ver3.md](karst_next_20261205_1433/report/REP_UA_stage2A2_Ver3.md) | **Deteriorate** (RMSE liter 4%–9%) | No improvement | No difference (−0.001 ~ +0.005) | The model residue $\hat\sigma_r$ has seriously collapsed (excessive contraction), and further contraction will only damage the true signal. |
| **F3** (20 sampling post-sampling average) | [REP_UA_stage2A2_Ver3.md](karst_next_20261205_1433/report/REP_UA_stage2A2_Ver3.md) | No change | No change | `draws_model` No difference; `draws_cal` plummet **−1.39 nat/cell** | Model post-test SD collapse leads to no effect; calibration variance according to $\text{deficit}\cdot\lvert\delta\rvert$ expansion triggers Jensen explosion $\frac{1}{2}h^2\sigma^2$ under exponential growth |
| **M2 / U3** (increased/losed independence trend) | [REP_UA_M2_Ver2.md](karst_next_20261205_1433/report/REP_UA_M2_Ver2.md), [NOTE_UA_GM2_Ver2.md](karst_next_20261205_1433/report/NOTE_UA_GM2_Ver2.md) | **Deterioration** (over-threshord error +1.3~+2.3 pp) | **Serious deterioration** (default rate error rate +6.5 pp own / +12.0 pp coupling) | No difference (+0.0038 / +0.0139) | Decoupling before the unrepaired default rate forward `shell` deviation, so that the cellless opposite side is completely exposed to the false positive bias. |
| **M3 / OL1e / OL1d** (Student-t / B1 mixed residual) | [REP_OL1e.md](karst_next_20261205_1433/report/REP_OL1e.md), [REP_OL1e_forecast.md](karst_next_20261205_1433/report/REP_OL1e_forecast.md) | The non-logarithmic concave form has seriously deteriorated (+29% – 42%) | Unstable (multi-peak) | Deterioration (P1 −0.0386, P4 −0.166) | Non-logarithmic concave (redescending) prior cause multi-peak and sparse nodes to run out of control; ** but logarithmic concave sensitivity `H-κ 1` zero multiple peaks and `non_major/5-19` increase +0.115** |
| **M4** (New rise major initial state) | [REP_UA_stage1_supplement_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md) §6.4 | Skip | Skip | Skip | The new major only accounts for the total amount of 4.4% (own) / 2.4% (coupled), the ceiling is extremely low |
| **M5 / P3** (Local 2D Gauss-Hermite Integral) | [NOTE_UA_G2B_Ver3.md](karst_next_20261205_1433/report/NOTE_UA_G2B_Ver3.md) | Shelve | Shelve | Failed (12/12 set deviates from the threshold of surpassing itself) | The local approximate error exceeds the Laplace error it tries to correct. |
| **L4** (Related to father-son space) | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L873) | History closed | History closed | Untested | It was closed only because oracle `O-L4` hard lock $\rho = 1$ caused by illness; the original text clearly indicates that "it does not mean that L4 has no potential" |

---

## 2. Deep root cause diagnosis: Why did all previous attempts "hit the wall"?

Align the data reported at each stage with the source code equation, which can be located to **5 structural root causes**. Almost all attempts that failed or stagnated in the past essentially hit this 5 wall.

### 2.1 Root Cause I: "catastrophic symbol reversal" under the default rate - unconstrained `shell` item + fixed `balance_level` directly translates $\beta$ mismatch as false positive adaptation

This is the number one killer of **directional accuracy and numerical accuracy** at present.

- **Empirical data** ([REP_UA_stage1_supplement_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md) Table 6.3/6.6, [REP_UA_stage2A2_Ver3.md](karst_next_20261205_1433/report/REP_UA_stage2A2_Ver3.md) §7, [REP_UA_M2_Ver2.md](karst_next_20261205_1433/report/REP_UA_M2_Ver2.md) §2, [REP_TRJ_Ver2.md](karst_next_20261205_1433/report/REP_TRJ_Ver2.md) Table 4.11):
  - When the real $\beta \in \{4.9\times 10^{-4},\ 2.2\times 10^{-3}\}$ is fit the default input rate `5e-5` (underestimate 10–44 times):
    - Large step ** error rate ** soars from 0.4%–3.1% (own)/16.8% (coupled) under the true rate to **27.8%–59.1%** (own) and **57.8%–62.0%** (coupled);
    - The accuracy rate of the overall one-step symbol at two time points fell to **0.25–0.38** in `2.2e-3` (**worse than random coin toss 0.50**), and only **0.48–0.58** in `4.9e-4`;
    - `R-large` fell to **negative** (own `−0.022`, coupled `−0.029`);
    - The step length error of one-step neighbor (including neighbors who have not observed cells at all) relative to major is **high +0.058 to +0.271 / day**.

- **The precise mechanism in the source code** ([sparse_joint_model.h](../src/sparse_joint_model.h#L71-L137), [sparse-joint.R](../R/sparse-joint.R#L167-L172)):
  1. In the fit domain $\mathcal{D} = \mathcal{M} \cup N_1(\mathcal{M})$, all major karyotypes are `dist = 0`, and all non-major karyotypes are `dist = 1`. Therefore, the `shell` item $\gamma_{\text{dist}} \cdot \text{dist}^{0.85}$ (prior `shell_sd = 0.5`, which is about 50 wider than other trend items prior and **unrestricted symbols**) is essentially a **unconstrained all non-major free intercept offset** in the fit domain.
  2. When the real $\beta$ is 10–44 times higher than `5e-5`, the observed mutation cloud is 10–44 times higher than the fixed equilibrium prior (`balance_level = 0`). Since `balance_level` is locked, the only way out of the model to explain the huge mutation cloud is to push $\gamma_{\text{dist}}$ to **strong positive value** - thus declaring to the whole picture that "all steps of neighbors are more adapted than major on average"! This directly raises hundreds of harmful neighbors with zero counts to positive values.
  3. **This also directly explains the failure of `M2 (U3)`.**: Under the default `U0` trend, the dosage term on the cell side inadvertently pulled down the cellless opposite side, partially covering part of the positive `shell` deviation; after `U3` decoupling increase/loss, the cellless opposite side was directly exposed under the positive `shell` deviation, resulting in a surge in the error rate of **+6.5 pp (own: 32.0% → 38.6%)** and **+12.0 pp (coupling: 62.0% → 74.0%)**, and the new error is almost "high" 100%.
  4. **Why can't the existing options `balance_level = "free"` and `initial_state = "auto"` be eradicated?**
     - In [sparse_joint_model.h](../src/sparse_joint_model.h#L117-L136), `balance_level` ** only translates the balance prior `balance_residual` of $t_0$, and does not enter the forward flus of $t_0 \to t_1$ `log_n1`**; and the two-way free `balance_level` is completely colinear with the two-way free $\gamma_{\text{dist}}$, which will eat the real non-ploid average cost when $\beta$ is given to the right, making the development set RMSE deteriorate by about 20%.
     - At [sparse-joint.R](../R/sparse-joint.R#L1038-L1045) in, `initial_state = "auto"` In a short interval `history = data$dt` Check the size of the cloud, resulting in even $\beta$ It is completely accurate, and there is also about in a short interval. 95% Accidentaly trigger switching.

### 2.2 Root Cause II: Directly discard the observed karyotype of 43%–72% (`dropped`) before fitting, and press into the same constant when predicted.

- **Emptrical data**([REP_UA_stage1_supplement_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md) § 6.1 – 6.2):
  - `sparse_joint_domain()` Only $\mathcal{M} \cup N_1(\mathcal{M})$ is retained, and all extraterritorial observed karyotypes (`dropped`) and their cells are completely discarded before fitting.
  - Under `lit2 (4.9e-4)` and `lit3 (2.2e-3)`, `dropped` accounts for **43.0% (own `4.9e-4`)/ 59.8% (coupled `4.9e-4`)/ 72.0% (own `2.2e-3`)** of all observed karyotypes.
  - These discarded nucleated types contributed **57.7% (own) and 78.2% (coupled)** of the total square error of the observed karyotype, and carried **84.9% (own) / 83.8% (coupled)** off-map starting cells (20.7% – 38.2% of all starting cells).
  - Their truth 70 The degree of adaptation is wide. ($\text{SD} \times 70$) Gundam **5.7 (Own) to 12.0 (coupling) ** (That is, the relative growth factor difference $e^{12}$ Rank), Only [sparse-joint.R](../R/sparse-joint.R#L1453-L1456) At `predict()` Put all in the middle `dropped` The karyotype is uniformly assigned to ** The same sala sal constant `observed_level`**, It erases all their individual differences.!
  - In addition, because the domain only retains major And its one-step neighbor, high CIN (`lit3`) The number of cells in the domain at a certain point in time is 0 The situation directly leads to **14%–33% The fitting collapse ** (`A timepoint has no cell inside the model domain`, See [sparse-joint.R](../R/sparse-joint.R#L144-L152)); And [alfak-compat.R](../R/alfak-compat.R#L396-L401) Followed `minobs = 10` The hard threshold also causes additional **16% (own) / 22% (coupling) / 47% (Strong coupling) ** The dataset can't even output the prediction map.

### 2.3 Root Cause Three: Residual Scale $\hat\sigma_r$ Collapse to `0.006–0.011` + Residual zero space correlation

Even under the ideal conditions of **give accurate real $\beta$ (oracle arm)**, the landscape reconstruction and prediction of KARST are still weak: $K_h / K_{h,\text{neutral}} = 0.90\text{–}0.93$ ([REP_UA_stage1_supplement_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md) § 5.2) of the coupled landscape, the unobserved step recovery rate `R-large` is only **5% (coupled)/20% (own)**, and the predicted group movement distance in [REP_TRJ_Ver2.md](karst_next_20261205_1433/report/REP_TRJ_Ver2.md) is only the real **0.31–0.85 times**. There are two core reasons:

1. **Residual scale $\hat\sigma_r$ serious collapse (flatten most sparse signals)**:
   - [sparse-joint.R](../R/sparse-joint.R#L595) Bring 4 The scale exceeds the prior mean all set in `log_scale_prior_mean = rep(log(0.01), 4L)` (Every step 1% Effect), And the real landscape's 1-step GRF The standard deviation is **0.027–0.188**, The step length of the driving event is even more **0.26–0.69** ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L169)).
   - At the same time, the state of more than 90% in the fit domain is the unobserved neighbors of `y0 = 0, y1 = 0`, and they and hypera priors of biased `0.01` suppress $\hat\sigma_r$ in **`0.006–0.011`** ([REP_L2d_rate_Ver2.md](karst_next_20261205_1433/report/REP_L2d_rate_Ver2.md) Table C1) in the Laplace marginal likelihood.
   - **Quantity-level verification**: The prior accuracy corresponding to $\sigma_r = 0.006$ is as high as $1/\sigma_r^2 \approx 27{,}778$. A clone that grows from 5 cells to 15 cells in 11 days, and its Poisson count Fisher information is only about
     $$I \approx \frac{y_0 y_1}{y_0 + y_1} T^2 = \frac{5 \times 15}{20} \times 11^2 \approx 454$$
     Its individual deviation will be directly reduced by about 98%** by prior** ($27778 / (27778 + 454)$)! For zero-counted neighbors, it is likely to provide 1–3 nat gain at most, while deviation trend `−0.05` needs to pay the prior cost of $\frac{1}{2}(0.05/0.006)^2 \approx 35$ nat, which cannot be pulled at all.
   - **One cause and many results**: This collapse also explains why the model post-test standard deviation `relative_sd_model` is narrow 1.7–2.9 times, why `F2` shrinkage will hurt RMSE, why `F3 (draws_model)` is ineffective, and why `F3 (draws_cal)` with forced expansion variance causes Jensen explosion.

2. **The residual is completely independent and lacks local spatial correlation**:
   - [sparse_joint_model.h](../src/sparse_joint_model.h#L80) in $g_i \sim \mathcal{N}(\text{trend}_i, \sigma_r^2)$ It is assumed that the residuals of all states are independent of each other. —— There is no local smoothing mechanism in the model that "adjacent karyotype fitness is more similar".
   - Therefore, once you leave the global smooth single peak landscape and enter the `patchy`, `structured`, `coupled` or multi-clone peak landscape, the [REP_TRJ_Ver2.md](karst_next_20261205_1433/report/REP_TRJ_Ver2.md) table 4.4 shows that the one-step correlation of KARST immediately falls from 0.75 to **0.14–0.50**.

### 2.4 Fourth cause — the forecast fix addresses missing starting cells but leaves losses during propagation (16%–32% gap) and step-size distortion

- **Lost on the way (`T-start − T-map`) is ignored**([REP_L2d_gap_Ver2.md](karst_next_20261205_1433/report/REP_L2d_gap_Ver2.md) § 2.1, [REP_UA_stage1_supplement_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md) §4, § 5.2):
  - "Lost on the way" accounts for **16.0% (+0.207 nat/cell)** of the own landscape gap, and accounts for **26.4% (+0.332 nat/cell)** of the coupled landscape gap (the 70 day can reach 32%).
  - To the 70 Heaven, on the coupled landscape ** Gundam 93% The real cell has come out of the default map. `R_d`**.
  - Route 2 (`F1b`) has expanded the map to `R_d ∪ P0`, but ** did not join the one/two-step neighbor `N_1(P0)` / `N_2(P0)`** of `P0`. As a result, as long as the starting cell on `P0 \ R_d` occurs, the offspring will fall out of the map and be directly cleared; while the neutral reference `N` runs on the complete support set `U` (including `N_1(P0)` and `N_2(P0)`). This asymmetry alone causes Route 2 to lose about 0.3 nat/ cells in the coupling landscape, which is one of the key and direct reasons for its failure to run neutrality.
- **Engine time step distortion**: Under `mean_model`, the starting cell division rate of 61% – 94% is higher than 1/ days, which triggers the `fitness * dt > 0.1` truncation distortion warning ([REP_UA_stage2A1_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage2A1_Ver2.md) §2) of `abm_delta_t = 0.1`, which has not been repaired yet.

### 2.5 Fifth cause — bottlenecks in the research plan and experimental workflow

Looking at the promotion process of [PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md](PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md) and Line UA, there are two methodological efficiency bottlenecks:

1. **Goal and leverage mismatch**: Most of the compute resources and manpower are spent on the prediction post-processing (`F1` - `F4`) without changing the model and the partial modification of the ceiling is extremely low/restrained by residual defects (`M2`, `M4`, `M5`), and the four major modeling/supporting short boards that really determine the accuracy of the three items (root cause 1–4) are almost not neutral in the main scheme.
2. **Premature heavy audit + isolated single-factor hard guardrail trap**: Each time only one isolated local change is tried, thousands of sets of datasets, heavy ABM and multiple rounds of independent recomputation are used; while when other 3 structural defects have not been lifted, single changes (such as `U3` or relaxed residual scale) are very easy to have negative interaction with residual defects, and touching the `1.02` guardrail is rejected by one vote. There is a lack of "low-cost multi-factor rapid diagnosis sandbox" during the research and development exploration period.

---

## 3. Specific technical improvement suggestions (in order of ROI and dependency)

The following 5 suggestions are all designed for **two time point main scene**. At the same time, **naturally compatible with multiple time points** (`series` / `pairwise` / `state_space`), and strictly maintain the **sparse Hesian** and **single peak logarithm concave** required by TMB Laplace approximation.

---

### Suggested 1 (highest priority · modeling core): non-positive `shell` + unilateral excessive cloud absorption $\ell_+ \ge 0$ + long-history conservative forward flux correction

**Target**: Assuming not repeating the mistake of `beta_choice` (exaluating $\beta$ in a short interval, causing RMSE to skyrocket by 2–3), the catastrophic symbol reversal of 30%–62% under the default rate `5e-5` is eradicated, while maintaining the accuracy at the true rate without loss.

#### Mathematical design
1. **Impose non-positive constraints on the `shell` coefficient $\gamma_{\text{dist}} \le 0$**:
   - Change the original unconstrained parameter $\gamma_{\text{dist}} \sim \mathcal{N}(0, 0.5^2)$ to non-positive parameterization (for example, $\gamma_{\text{dist}} = -\exp(\eta_{\text{dist}})$, or smooth truncated soft negative term $\gamma_{\text{dist}} = -\text{softplus}(\eta_{\text{dist}})$ with appropriate priors, so that it can smoothly approach 0 without the gradient does not disappear).
   - **Methosm**: The average fitness of the random one-step non-eploid neighbor away from the dominant clone is at most equal to that of the dominant clone, and it should never be inferred as "average more adaptable" because of the large mutation cloud.

2. **Introduce the excessive mutation cloud absorption term of unilateral regularization $\ell_+ \ge 0$**:
   - In the equilibrium prior residual, change it to:
     $$\text{balance\_residual}_i = \zeta_i - \log n_{i,\text{start}} - \ell_+, \qquad \ell_+ = \text{softplus}(u_\ell) \ge 0$$
     And apply a unilateral prior of zero contraction to $\ell_+$ (such as $\ell_+ \sim \text{HalfNormal}(0, \sigma_\ell^2)$ or exponential a prior $\text{Exp}(\lambda)$).
   - **Why don't you re-enact the problem of `balance_level = "free"`'s accuracy decrease at the true rate 20%?**
     - The original `balance_level = "free"` allows $\ell \in (-\infty, +\infty)$ to be completely colinear with the unconstrained $\gamma_{\text{dist}}$, and the negative $\ell$ when $\beta$ is correct eats the real non-ploid average cost.
     - Now $\gamma_{\text{dist}} \le 0$ and $\ell_+ \ge 0$ are in **the opposite semi-axis**, and **the colinearity is structurally broken**:
       - **When $\beta$ is correct**: Observe that the mutation cloud does not exceed the upper limit of the neutral equilibrium, and the harmful neighbor is explained by $\gamma_{\text{dist}} \le 0$, and the unilateral prior is pressed back to zero by $\hat\ell_+ \approx 0$, ** the true rate accuracy is lossless**;
       - **When the real $\beta \gg \beta_0$**: Even if $\gamma_{\text{dist}} \to 0$, the observed mutation cloud still far exceeds the neutral balance prediction under the largest historical $h_{\max}$. At this time, $\hat\ell_+ > 0$ automatically takes over the excess cloud, **$\gamma_{\text{dist}}$ never reverses**, and the one-step error rate directly drops significantly.

3. **Conservative forward flux correction based on long history $\hat\ell_+$**:
   - Basic `initial_state = "auto"` ([sparse-joint.R](../R/sparse-joint.R#L1041-L1044)) The root cause of the false trigger is the use of extremely short intervals. `history = data$dt` Measure the clouds.
   - Read $\hat\ell_+$ under long history ($h_{\max} = 3000 / b_0$) balance: If $\hat\ell_+$ still significantly exceeds the threshold (for example, $\hat\ell_+ > 1.5$, which means that even if the 3000 generation neutral equilibrium is experienced, the current mutation cloud is still more than more than 4.5), it means that the real $\beta$ must be much higher than the hypothetical value $\beta_0$. At this time, conservative effective missegregation rate scaling can be introduced in the $t_0 \to t_1$ forward tax:
     $$\beta_{\text{eff}} = \beta_0 \cdot \exp(\alpha \cdot \max(0,\ \hat\ell_+ - \ell_0)), \qquad \alpha \in (0,\ 0.5]$$
     Take the conservative coefficient (it's better to be low than high) to alleviate the problem that $t_0 \to t_1$ new mutations are misjudged as strong positive choices at the same time, and avoid overestimation of $\beta$.

#### Source code modification points are compatible with multiple time points.
- At [sparse_joint_model.h](../src/sparse_joint_model.h#L71-L137) Modify in `coef_group(k) == 4` The symbol constraint of and `balance_residual`, And the same 3–5 Synchronous writing of line logic [sparse_joint_series_model.h](../src/sparse_joint_series_model.h), [sparse_joint_pairwise_model.h](../src/sparse_joint_pairwise_model.h) and [sparse_joint_state_space_model.h](../src/sparse_joint_state_space_model.h) (Make up for the current `balance_level` Only support 2 The historical gap of the time point).
- At [sparse-joint.R](../R/sparse-joint.R#L1038-L1055) Medium and long history detection and replacement `check$history <- data$dt`.

---

### Suggestion 2 (extremely high priority · hit three axes at the same time): please use "unbiased conditional multiple / two-term likelihood" to return the extraterritorial observed karyotype of 43%–72% (`dropped`)

**Objective**: The `dropped` karyotype of **58%–78% observed square error** and **85% out-of-map starting cell** is included in the likelihood, which not only directly estimates its individual fitness, but also expands the training sample volume of the global trend and space nucleus by 2–3 times, and eliminates high CIN fitting collapse.

#### Mathematical design: Why strictly eliminate the observation selection bias (Ascertainment Bias)?
- [karst_method.tex](../doc/karst_method.tex#L257-L260) The reason for excluding `dropped` in the past was that if it was put in **unconditional Poisson count likelihood** instead of including hundreds of thousands of zero-counted brother karyotypes at the same distance, it would lead to overestimation of the absolute adaptation level.
- **Solution**: For each extraterricular observed karyotype $k \in \mathcal{O} \setminus \mathcal{D}$, record its total number of cells across time points $S_k = \sum_{t=0}^{K-1} y_{tk} \ge 1$, and use **the conditional multiple distribution given $S_k$ (the conditional binary distribution at two time points) is likely**:
  $$(y_{0k}, \dots, y_{K-1,k}) \mid S_k \sim \operatorname{Multinomial}(S_k,\ \pi_k), \qquad \pi_{tk} = \frac{\exp\!\bigl((d_k - d_r)\tau_t + \theta_t\bigr)}{\sum_{s=0}^{K-1} \exp\!\bigl((d_k - d_r)\tau_s + \theta_s\bigr)}$$
  Among them, $\tau_0 = 0,\ \theta_0 = 0$ and $d_k = (2 P_{kk} - 1) e^{g_k}$ are the net growth rate, $d_r$ is the net growth rate of the reference state, and $\theta_t$ is the logarithm sequencing depth ratio in the main model. At two points of time ($K = 2, \tau_1 = T$), it directly degrades to:
  $$y_{1k} \mid S_k \sim \operatorname{Binomial}\!\Bigl(S_k,\ \operatorname{sigmoid}\bigl((d_k - d_r) T + \theta_1\bigr)\Bigr)$$

#### Four key advantages and boundary protection
1. **Strict zero selection deviation**: The event "the karyotype $k$ is observed", that is, $\{S_k \ge 1\}$, only depends on the sufficient statistic $S_k$; after conditioning according to $S_k$, the truncation factor $P(S_k \ge 1)$ is accurately eliminated, and there is no need to enumerate any unobserved karyotype at a distance of $\ge 2$.
2. **Zero new $\zeta_k$, sparse zero loss**: Each `dropped` karyotype only needs to add 1 scalar latent variable $g_k$ (the initial abundance $\zeta_k$ is not introduced, and there is no flat ridge direction without observation of the initial state). The likelihood term is only coupled with $(g_k, g_r, \theta)$, and Hessian remains highly sparse, and the calculation overhead is extremely low.
3. **Prevent "single-cell neonatal mutation" from being misjudged as a positive choice**: If an extracellular karyotype presents `y0 = 0, y1 = 1` and is just one step away from an observed clone that expands in $t_0 \to t_1$, it may be a new mutation during $t_0 \to t_1$ rather than its own high fitness. Provide two simple protections (compare and choose the best in the sandbox):
   - **Protection A (the most stable)**: Only for the `dropped` karyotype that satisfies $y_{0k} \ge 1$ or $S_k \ge 2$, multiple likelihood of enabling conditions; for pure terminal single cells (`y0 = 0, y1 = 1`), the local space GP of the recommended 3 is extraphesive prediction;
   - **Protection B (more accurate)**: In the molecules of $\pi_{tk}$, add the 1-step inflow correction term for the state of the observed one-step parent $j$ (only use the observed step edge and keep it sparse).
4. **Solve the fitting crash of `lit3` 14%–33%**: In the domain construction stage of [sparse-joint.R](../R/sparse-joint.R), if the number of cells in the domain of the default major step at a certain point is 0, the most abundant karyotoid type at each time point will be automatically added to the anchor set (and allow `major_count` to be automatically downgraded to 2), and then combined with the multiple likelihood of extra-domain conditions, the `no cell inside the model domain` collapse will be basically eliminated.
5. **Natural unification 2 time point and multi-time point**: The same Multinomial formula seamlessly supports $K = 2$ and $K > 2$, and is directly written to `sparse_joint_model.h` and `sparse_joint_series_model.h` / `state_space`.

---

### Suggestion 3 (high priority · reshaping Landscape prior geometry): sparse anchor point GP/NNGP + repair $\sigma_r$ collapse and strict logarithm concave long tail innovation + adaptive trend `U4`

This is the core modeling engine that simultaneously raises **numerical accuracy (RMSE, `R-large`)**, **directional accuracy (one-step symbol, cross-clone sorting)** and **long-distance prediction (70 days $K_h$, moving distance)**.

#### 3.1 Resurrection `L4`: Establish a sparse anchor space verification prior (Anchored NNGP / Mat é rn-L1)
Upgrade the current independent residual prior $r_i = g_i - z_i^\top \gamma \stackrel{\text{iid}}{\sim} \mathcal{N}(0, \sigma_r^2)$ to **Sparse Anchor Point Gaussian Process (Anchored NNGP)**:

- Select the ** anchor set $\mathcal{A}$** as the major karyotype (generally only 1–30; if it exceeds 50, take 50 before the total count, plus a small number of high-frequency multi-time anchor points).
- **The anchor block adopts precise GP priori** (Only add **1 hyperparameter** $\log \ell$):
  $$r_{\mathcal{A}} \sim \mathcal{N}\!\bigl(0,\ \sigma_r^2 K_{\mathcal{A}\mathcal{A}}(\ell)\bigr), \qquad K(x, x') = \exp\!\left(-\frac{\|x - x'\|_1}{\ell}\right) \text{ or Matérn-3/2}$$
- **Each non-anchor point status $j \notin \mathcal{A}$** (Including all domain one-step neighbors and the `dropped` karyotype introduced by 2), only subject to the closest $m$ parent anchor point $\text{pa}(j)$ in $\mathcal{A}$ (usually $m = 1\text{–}3$, the one-step neighbor in the domain directly takes the major parent node connected to it):
  $$r_j \mid r_{\text{pa}(j)} \sim \mathcal{N}\!\bigl(w_j^\top r_{\text{pa}(j)},\ \sigma_r^2 v_j\bigr)$$
  Among them, $w_j = K_{\text{pa}(j),\text{pa}(j)}^{-1} k_{\text{pa}(j), j}$, $v_j = 1 - k_{j,\text{pa}(j)} w_j > 0$. When there is only a single major parent node $p$, it is directly simplified into an extremely refreshing one-step autoregressive form:
  $$r_j \mid r_p \sim \mathcal{N}\!\bigl(\rho\, r_p,\ (1 - \rho^2)\sigma_r^2\bigr), \qquad \rho = e^{-1/\ell}$$
- **Four major engineering and statistical advantages**:
  1. **Strictly nest the current model**: When $\ell \to 0$ ($\rho \to 0$), it degenerates into the current independent residual KARST;
  2. **Strict logarithm concave, zero multi-peak risk**: Conditional Gaussian structure maintains the strict convexity of joint priori;
  3. **Do not destroy the sparseness**: The non-anchor point is only coupled with the major parent node that was originally connected in the dynamic edge, and the Cholesky decomposition of the anchor block $\le 50 \times 50$ is almost costless;
  4. **Thoroughly upgrade the extraterritorial extraterritorial**: For any extraterrative karyotype $x$ (including unfitting `dropped` and `N_1(P0)`), `predict()` no longer uses the rigid constant `observed_level` or pure global quadratic trend, but uses the condition GP predicts:
     $$\hat g(x) = z(x)^\top \hat\gamma + k(x, \mathcal{A}) K_{\mathcal{A}\mathcal{A}}^{-1} \hat r_{\mathcal{A}}$$
     Automatically inherit the real local adaptation of the most recent cloned area, and directly repair the local correlation collapse on the `patchy / structured / coupled` landscape.

#### 3.2 Repair $\sigma_r$ Excessive collapse + strictly logarithm concave Pseudo-Huber / Log-Cosh Innovation prior
1. **Remove the structural strangulation of $\hat\sigma_r$ crushed to death in `0.006`**:
   - Bring [sparse-joint.R](../R/sparse-joint.R#L595) Hit the target `log_scale_prior_mean` From unified `rep(log(0.01), 4L)` Separation adjustment: raise the residual scale to the super prior center to a one-step effect level that is more in line with the real karyotype. `log(0.05)` (And supplemented by gentle lower boundary or PC prior Sensitivity test), At the same time, in the diagnostic experiment, it is necessary to check whether it is necessary to make the zero count state and the observation state $\sigma_r$ Marginal drag decoupling (avoid thousands of `y0=0, y1=0` The node will $\hat\sigma_r$ Drag to zero).
   - Direct expectation: release the 90%+ sparse clone signal that has been excessively contracted, restore `distance moved` (currently only 0.31–0.85×), upgrade `R-large` and improve the calibration width of `relative_sd_model`.
2. **Replace pure Gaussian innovation with strictly log-concave Pseudo-Huber / Log-Cosh tail** (conditional innovation $e_j = (r_j - w_j^\top r_{\text{pa}(j)}) / \sqrt{v_j}$ acting on Anchored NNGP):
   $$\log p(e_j) = -\delta^2 \left(\sqrt{1 + \frac{e_j^2}{\delta^2 \sigma_r^2}} - 1\right) + \text{const} \quad \text{(or } -\delta^2 \log \cosh\!\left(\frac{e_j}{\delta \sigma_r}\right)\text{)}$$
   - **Learn the key lesson of `OL1e`**: [REP_OL1e.md](karst_next_20261205_1433/report/REP_OL1e.md) §3 prove that the reason for the failure of Student-t and B1 mixed prior is that **non-rgorithmic concance (redescending) causes multi-peak and sparse nodes to run out of control**; and the logarithmic concave Huber-type prior in the same report as a sensitivity test `H-κ 1` ** achieves zero second peak, obtains +0.115 gain at `non_major/5-19`, and `k=0` overall RMSE is 1.0188 (over 1.02 guardrail)**.
   - **Mechanism.** At $|e_j| \ll \delta \sigma_r$ the loss behaves like a Gaussian and stabilizes noisy nodes with 0–1 cells. At $|e_j| \gg \delta \sigma_r$ the penalty changes from quadratic to linear, giving exponential tails while remaining **strictly log-concave**. The proposed rationale is to preserve unique inner Newton convergence in TMB without suppressing large driver effects supported by 5–19+ cells through a 35 nat quadratic penalty.

#### 3.3 trend item upgrade to convex parameterized `U4` adaptive continuous trend (precondition: only after the proposal 1 is completed)
- [REP_L2d_coupling_Ver6.md](karst_next_20261205_1433/report/REP_L2d_coupling_Ver6.md) has been shown that **`U4a` is significantly better than `U3`** - zero loss on strong coupling (`Cu = 1.000`), significant error reduction in weak/positive coupling (`Ci = 0.927–0.968`), and zero loss in own landscape (`1.004`). The reason why `M2` failed was that it chose a more extreme full decoupling `U3`, and forced it to play before the default rate was positive `shell` deviation.
- **Improve parameterization**: Re-parameterize the two independent scales $(\sigma_{\text{sym}}, \sigma_{\text{asym}})$ of the original `U4` into ** total chromosome variance $\sigma_{\text{chr}}^2$ + the shared ratio of gentle regularization $\pi \in (0, 1)$** (such as $\text{logit}(\pi) \sim \mathcal{N}(\mu_\pi, \tau_\pi^2)$) to eliminate the initialization sensitivity; and strictly arrange to evaluate whether to merge after the recommendation 1 verification is passed.

---

### Suggest 4 (immediate effect · prediction end completely closed loop): make up for "lost on the way" + break out of `minobs = 10` bondage + repair engine step length

On the basis of retaining Route 2 (`mean_model` + all `P0`), settle the remaining project arrears of the forecast end at one time:

1. **Extended prediction support set from `R_d ∪ P0` to `R_d ∪ P0 ∪ N_1(P0)` (and `N_2(P0)` of high-frequency `P0`)**:
   - Based only on the input observation count (zero ground truth leakage), all the first $M$Z starting karyotypes sorted by $t_{\text{last}}$ abundance are supplemented with all their one-step neighbors (and the two-step neighbors of the first few high-frequency karyotypes).
   - Directly recover the "lost on the way" (own +0.207, coupled +0.332 nat/ cells), eliminate the asymmetric disadvantage that the isolated starting point cells are separated by mistake and are removed, and align with the support set of the neutral baseline `N`.
   - **Key cooperation**: It must be used in conjunction with recommendation 1 ($\gamma_{\text{dist}} \le 0$) and recommendation 3 (Anchored NNGP partial extrapolation) to avoid giving the extraposived `N_1(P0)` a false high fitness and counter-eating 70 day prediction.
2. **Remove `as_alfak()` / Predict the hard dependence on `minobs = 10`**:
   - Alter [alfak-compat.R](../R/alfak-compat.R#L396-L401) (Or add KARST Native prediction export path): Be equal `rowSums(counts) >= minobs` When it is empty, it is no longer directly `stop()` Report an error, but automatically return to KARST Stat your own majors (`major_count = 3` Or the highest abundance karyotype) + `P0 ∪ N_1(P0)` Generate a prediction map, and directly **16% (own) / 22% (coupling) / 47% (Strong coupling)'s "no map failure" zeroing **.
3. **Fix the time step distortion of the prediction engine**:
   - Under `mean_model`, the split rate often reaches 1–2/day, and the fixed `abm_delta_t = 0.1` triggers the `fitness * dt > 0.1` truncation warning of 61%–94%. The predicted step length should be changed to adaptive `dt = min(0.1, 0.05 / max(f))` (or use precise index/continuous time Poisson step).
4. **Formally and permanently give up `F2` and `F3`**:
   - 2A-2 has clearly proved that `F2` (injury RMSE and no predicted return) and `F3` (model variance collapse has no effect, calibration variance trigger Jensen explosion) are not feasible under the current structure, and no longer consume any compute resources on its 20 seed ABM.

---

### Suggestion 5 (high CIN `lit3` `2.2e-3` special supplement: first-order dynamic correction under long interval high missegregation rate

In the [REP_UA_stage1_supplement_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md) table 6.6, even if the true rate of ** is given `2.2e-3`**, 26 – 70 day time without cell neighbors are still systematically low **−0.067 to −0.146 / day**. The reason is that with a missegregation probability of about 9.2% of single splitting, the first-order Dyson expansion and the first-order equilibrium prior of $h = 3000/b_0$ after 20–60 generations seriously exceed the first-order effective domain.

There are two lightweight solutions that **completely maintain sparseness** (no need to destroy the second-order dense expansion of sparseness):
1. **Adaptive truncation first-order balance history $h$**: When the dimensionless mutation outflow $p \beta b_0 h$ exceeds the first-order effective threshold (such as $> 0.5$), the balanced prior `history` is automatically truncated in the effective domain (or `balance_sd` is enlarged according to $p\beta b_0 h$) to prevent the extreme distortion of the first-order long-term historical balance from killing the cellless neighbor.
2. **(Advanced · Optional) Internal sparse sub-step slice + domain foreign exchange slot**: Be equal $p \beta b_0 \Delta t > 0.3$ When, in $t_0 \to t_1$ Inter-insertion $S = 2\text{–}4$ An internal sub-step slice without observation (directly reused [sparse_joint_state_space_model.h](../src/sparse_joint_state_space_model.h) The sparse block three-diagonal structure, each step $p\beta b\Delta t$ Reduce $S$ Double), And add 1 The aggregate scala state indicates the out-of-domain return / Converge. It is still completely sparse in TMB, but it can approach the real matrix index $\exp(AT)$ with high accuracy.

---

## 4. Immediate gate decision-making and rapid prototype verification route

### 4.1 To the present [NOTE_UA_GM2_Ver2.md](karst_next_20261205_1433/report/NOTE_UA_GM2_Ver2.md) Suggestions for three pending issues

| Door-controlled decision-making items | Suggested selection | The core reason |
| :--- | :--- | :--- |
| **Decision-making 1**: Does M2 (`U3` trend) enter the default prediction fit? | **No (close)** | The error rate under the default rate has risen sharply +6.5 / +12.0 pp, there is no difference in the forecast, and strictly follow the rules to close. |
| **Decision-making 2**: Do you want to enter Stage 4 immediately and prepare to seal the confirmation set test? | **No / Suspend the opening of the sealed set** | Route 2 still lags behind the real landscape 0.80 nat/ cells, the default rate is not neutral, and the map accuracy is zero improvement. **Do not waste the one-time sealed confirmation set on semi-finished products**; Route 2 should be frozen as a "verified prediction base" and the core model upgrade of the proposed 1–4 should be completed first. |
| **Decision-making 3**: Flower < 5 CPU-h Check `balance_level = "free"` the error rate at the default rate? | **Yes (execution)** | The cost is extremely low, and it can immediately provide the most direct existing data cross-verification for the root cause of this article 1. |

### 4.2 Transform the R&D rhythm: establish a "micro multi-scene rapid diagnosis sandbox"

The past round of consumption 4,000+ CPU-h progressed slowly. The core lesson is that **the exploration stage process is too heavy and the feedback cycle is too long**. Nowadays, the research has passed the V1/V2/V3 test of the ultra-fast deterministic propagator DET ([kn_ua_det.cpp](karst_next_20261205_1433/src/kn_ua_det.cpp), 338 set prediction only needs ~1 CPU-h), which should be completely switched to the dual-track system of ** "lightweight multi-factor fast sandbox iteration, and then heavy independent verification and seal confirmation"**:

- **Sandbox scale (60–100 sets of development datasets, single-round fitting + DET prediction < 10–20 CPU-h)**:
  - Cover 4 missegregation rate interval: `r1 (5e-5)`, `lit1 (1.1e-4)`, `lit2 (4.9e-4)`, `lit3 (2.2e-3)`;
  - Override 2 rate settings: **true rate (oracle)** + **default rate `5e-5` (real user scenario)**;
  - Covering 5 landscape: `own` (3 drive type), `coupled` (strong/medium/weak coupling), `patchy / structured` (from TRJ), `controls A/B` (no drive guardrail);
  - Overwrite 2 time structure: **2 time points (11d / 26d / 70d) mainly** + **4 time points (TRJ subset) verify multi-time point compatibility**.
- **Three-axis diagnostic panel with unified output per round**:
  - **numerical accuracy**: `RMSE (d0 / d1 / d2 / dropped)`, `R-large` (observed/unobserved separately), `distance moved ratio`, over-threshold step ratio;
  - **directional accuracy**: Large step error rate, one-step overall sign accuracy, cross-clone Spearman correlation;
  - **Prediction accuracy (DET, 11d / 26d / 70d)**: Relatively default KARST / Route 2 / neutral / real landscape log score difference, `K_h / K_{h,\text{neutral}}`, failure/no map rate;
  - **Health fence**: convergence rate, multiple of running time, `controls A/B` one-step error and false positive rate, multi-peak/restart rate.

### 4.3 Four-stage progressive melting experimental route (Step A → Step D)

> **Principle**: Layer-by-layer superimposed combination verification in the order of dependence, instead of isolatedly assessing vulnerable single factors under residual defects.

| stage | Experimental content (combination change) | Core verification target and release threshold |
| :--- | :--- | :--- |
| **Step A** (Verification suggestion 1) | `gamma_dist <= 0` + unilateral regularization $\ell_+ \ge 0$ (+ long-history cloud detection and conservative forward flus correction $\alpha$ grid) | 1. The default rate `5e-5` greatly decreases (the target is pressed back from 32%–62% to close to the true rate level), `R-large` from negative to positive; <br> 2. At the true rate, `RMSE` and `controls A/B` degenerate $\le 1\%$; <br> 3. 2-tp is consistent with 4-tp. |
| **Step B** (Superimposed suggestion 2 + suggestion 4) | Step A + extra-domain `dropped` condition multiple/two-term likelihood (comparison protection A vs B) + domain adaptive anchoring + prediction support extension to `R_d ∪ P0 ∪ N_1(P0)` + go to `minobs = 10` error reporting + adaptive engine step length | 1. The observed total square error of the karyotype has decreased significantly (directly cut off the 58%–78% error currently concentrated in `dropped`); <br> 2. `lit3` The failure rate of fitting crash and no map was greatly reduced to close to 0; <br> 3. It is predicted that `LS` will significantly outperform the neutral baseline in both **in-house and coupled main landscapes at the true rate and the default rate**. |
| **Step C** (Superimposed suggestion 3 + suggestion 5) | Step B + Anchored NNGP Spatial Residual (Mat é rn-L1) + Correction $\sigma_r$ Super Prior collapse + Strictly Logarithm Concave Pseudo-Huber Innovation + (Optional) `U4` Convex Trend + `lit3` Balance Historical Truncation | 1. The unobserved end `R-large`, `distance moved ratio`, `patchy/structured/coupled` one-step correlation increased significantly; <br> 2. 70 day prediction `LS` and $K_h / K_{h,\text{neutral}}$ are substantially close to the real landscape; <br> 3. `relative_sd_model` calibration is improved and there is no peak/divergence, and the `controls A/B` guardrail is stable. |
| **Step D** (Multi-time point inspection + formal heavy verification) | Verify the compatibility and gain in the complete TRJ 4 time-point data (compare `series` and `state_space`); after locking the final model specification, run the complete ABM + independent recomputation on the development base landscape; after all meet the standards, formulate a ** one-time sealing confirmation set scheme** | Only when **the numerical accuracy, directional accuracy and prediction accuracy are significantly and consistently improved at the true rate and the default rate**, will the large-scale ABM compute resources be used and the sealed confirmation set will be opened. |

---

## 5. Suggestion Priority and Impact Overview Matrix

| Suggestions | numerical accuracy | directional accuracy | forecast accuracy | 2-tp / Multi-time point compatibility | The main code changes the position | Engineering complexity | Main risks and mitigation measures |
| :--- | :---: | :---: | :---: | :---: | :--- | :---: | :--- |
| **Suggestion 1**: $\gamma_{\text{dist}} \le 0$ + unilateral $\ell_+ \ge 0$ + conservative forward flex | ★★★ | ★★★★★ | ★★★★ | Unified compatibility (4 TMB template synchronization) | [sparse_joint_model.h](../src/sparse_joint_model.h), [sparse_joint_series_model.h](../src/sparse_joint_series_model.h), [sparse-joint.R](../R/sparse-joint.R) | Low | **Risk**: $\alpha$ is too large and may be similar to `beta_choice` overvaluation $\beta$. <br> **Relieve**: $\hat\ell_+ > 1.5$ is triggered only under the long history $h_{\max}$, and $\alpha \in (0, 0.5]$ is conservatively limited. |
| **Suggestion 2**: `dropped` Conditional multiple/two-term likelihood + adaptive anchoring | ★★★★★ | ★★★★ | ★★★★★ | Unified compatibility (same Multinomial formula) | [sparse_joint_model.h](../src/sparse_joint_model.h), [sparse_joint_series_model.h](../src/sparse_joint_series_model.h), [sparse-joint.R](../R/sparse-joint.R) | Low-medium | **Risk**: `y0=0, y1=1` New mutations are misjudged as high fitness. <br>** Mitigation **: By default, only enable conditional likelihood for $y_{0k}\ge 1$ or $S_k \ge 2$, or add 1-step inflow correction. |
| **Suggestion 3**: Anchored NNGP + Revise $\sigma_r$ + Pseudo-Huber + Protruding `U4` | ★★★★★ | ★★★★ | ★★★★ | Unified compatibility (shared prior layer) | 4 TMB The prior block of the template, [sparse-joint.R](../R/sparse-joint.R) (`predict` Part GP Extrapulse) | in | **Risk**: Relaxation $\sigma_r$ may increase false positives on `controls`. <br> **Relieve**: Use strictly logarithmic concave Pseudo-Huber tail + anchor space to borrow force, and strictly focus on `controls A/B` in the sandbox. |
| **Suggestion 4**: Forecast to expand to `N_1(P0)` + go to `minobs=10` + step length repair | — | — | ★★★★★ | Unified compatibility | [alfak-compat.R](../R/alfak-compat.R), Prediction script and DET/ABM Engine | Low | **Risk**: If the extrusion value is high, expand the support and counter-injury long-distance prediction. <br> **Remission**: Strictly bind the recommendation 1 ($\gamma_{\text{dist}} \le 0$) and the recommendation 3 (GP extra extion). |
| **Suggestion 5**: `lit3` Balance history truncation + (optional) sparse substep | ★★★(high CIN) | ★★★(high CIN) | ★★★(high CIN) | Reuse `state_space` block three-diagonal structure | [sparse-joint.R](../R/sparse-joint.R), [sparse_joint_state_space_model.h](../src/sparse_joint_state_space_model.h) | Low (truncated)/medium (sub-step) | **Risk**: Sub-step increases the dimension of latent variables. <br> **Relief**: First, the zero-cost $p\beta b_0 h$ balance history truncation, and enable the $S=2\text{–}4$ sub-step on demand. |

---

## 6. One sentence summary

The previous attempt was not satisfactory, not because the sparse data of the two time points had reached the upper limit of information theory, but because the four core short boards of KARST - **$\beta$ mismatched through the unconstrained `shell` reversal symbol, 43%–72% of the observed karyotype was fitted and discarded and pressed into constants, $\hat\sigma_r \approx 0.006$ excessive collapse and lack of local spatial correlation, predicted support lack of `N_1(P0)` resulting in 16%–32% loss on the way** - has not been really used.

It is recommended to immediately suspend the consumption of premature sequestration sets, and press **Step A (recommendation 1) → Step B (recommendation 2 + 4) → Step C (recommendation 3 + 5) → Step D (multi-time point + heavy verification) ** serially in **60–100 sets of DET micro-diagnosis sandbox**, so that KARST's **numerical accuracy, directional accuracy and prediction accuracy** on sparse two-time-point data and multi-time-point data can be reached a new step synchronously.
