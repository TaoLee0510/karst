# KARST 稀疏数据精度提升：深度审阅与具体改进建议

- **日期**：2026-12-29
- **审阅范围**：
  - 生产包核心源码：[sparse_joint_model.h](../src/sparse_joint_model.h)、[sparse_joint_series_model.h](../src/sparse_joint_series_model.h)、[sparse_joint_pairwise_model.h](../src/sparse_joint_pairwise_model.h)、[sparse_joint_state_space_model.h](../src/sparse_joint_state_space_model.h)、[sparse-joint.R](../R/sparse-joint.R)、[alfak-compat.R](../R/alfak-compat.R)、[forward-closed-form.R](../R/forward-closed-form.R)、[karst_method.tex](../doc/karst_method.tex)
  - 最新执行方案：[PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md](PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md)、[PLAN_UA_EXEC.md](karst_next_20261205_1433/PLAN_UA_EXEC.md)、[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md)
  - 实验结果与门控报告：`dev/karst_next_20261205_1433/report/` 下 UA（Stage 1 / 2A-1 / 2A-2 / 2B / M2 及门控备忘录）、L2d（GAP / Stage 6 / Coupling / Rate / vs alfak）、OL1d/OL1e 及 TRJ 报告
- **核心目标**：针对 **稀疏数据**（以**两时间点**为主对象，天然兼容**多时间点**），同步提升 KARST 的三项核心指标：
  1. **Landscape 数值精度**（RMSE、`R-large`、步长幅度、移动距离）；
  2. **Landscape 方向精度**（一步符号准确率、大步错号率、跨克隆排序）；
  3. **预测精度**（log score、选择信号、长时距表现，在真速率和用户默认速率 `5e-5` 下均稳健跑赢中性基线）。
- **证据与隔离声明**：本文仅基于开发模拟报告、包源码与数学分析，不涉及任何真实数据或封存确认集，未改动任何生产包或实验文件。

---

## 1. 总判断与现状评分卡

**核心结论：目前的实验工程非常严谨，但整体方案卡在了“只修外围、不动根因”的局部最优里。**

在最新一轮（GAP + Line UA + M2）投入超过 4,000 CPU 小时后，唯一通过开发集验证的产出是 **Route 2**（`F4: mean_model` + `F1b: R_d ∪ P0`）。它的本质只是修补了预测导出接口的两个工程缺陷：

- 对 **landscape 本身的数值精度与方向精度贡献为 0**；
- 即使在预测精度上，仍落后真景观约 **2/3 缺口**（自有景观 `−0.801`、耦合景观 `−0.779` nat/细胞，见 [REP_UA_stage2B_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage2B_Ver2.md)）；
- 在更贴近真实使用场景的 **默认错分离率 `5e-5`** 下，Route 2 **仍跑不赢中性预测**（自有 `−0.074` 未定，耦合 `−0.106 [−0.291, −0.051]` 落后于中性）。

### 1.1 当前状态与历史尝试复盘表

| 路线 / 模块 | 来源报告 | 数值精度 | 方向精度 | 预测精度（LS） | 根本原因 / 失败机理 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Route 2** (`mean_model` + `R_d ∪ P0`) | [REP_UA_stage2B_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage2B_Ver2.md) | 无变化（0） | 无变化（0） | 相对默认 KARST +0.381（自有）/ +0.446（耦合）；相对中性：真速率 +0.156 / −0.087，默认速率 −0.074 / −0.106 | 仅修复了生长水平与起点截断；未改模型，也未补齐途中丢失 `N_1(P0)` |
| **F2**（后处理 z-收缩） | [REP_UA_stage2A2_Ver3.md](karst_next_20261205_1433/report/REP_UA_stage2A2_Ver3.md) | **恶化**（RMSE 升 4%–9%） | 无改善 | 无差异（−0.001 ~ +0.005） | 模型残差 $\hat\sigma_r$ 已严重坍缩（过度收缩），再收缩只伤真信号 |
| **F3**（20 抽样后验平均） | [REP_UA_stage2A2_Ver3.md](karst_next_20261205_1433/report/REP_UA_stage2A2_Ver3.md) | 无变化 | 无变化 | `draws_model` 无差异；`draws_cal` 暴跌 **−1.39 nat/细胞** | 模型后验 SD 坍缩导致无作用；校准方差按 $\text{deficit}\cdot\lvert\delta\rvert$ 膨胀在指数增长下触发 Jensen 爆炸 $\frac{1}{2}h^2\sigma^2$ |
| **M2 / U3**（增/失独立趋势） | [REP_UA_M2_Ver2.md](karst_next_20261205_1433/report/REP_UA_M2_Ver2.md)、[NOTE_UA_GM2_Ver2.md](karst_next_20261205_1433/report/NOTE_UA_GM2_Ver2.md) | **恶化**（超阈误差 +1.3~+2.3 pp） | **严重恶化**（默认速率错号率 +6.5 pp 自有 / +12.0 pp 耦合） | 无差异（+0.0038 / +0.0139） | 在未修默认速率正向 `shell` 偏差前解耦，使无细胞对侧彻底裸露在虚假正偏置上 |
| **M3 / OL1e / OL1d**（Student-t / B1 混合残差） | [REP_OL1e.md](karst_next_20261205_1433/report/REP_OL1e.md)、[REP_OL1e_forecast.md](karst_next_20261205_1433/report/REP_OL1e_forecast.md) | 非对数凹形式严重恶化（+29%–42%） | 不稳定（多峰） | 恶化（P1 −0.0386，P4 −0.166） | 非对数凹（redescending）先验引发多峰与稀疏节点失控；**但对数凹敏感性 `H-κ 1` 零多峰且 `non_major/5-19` 增 +0.115** |
| **M4**（新升 major 初态） | [REP_UA_stage1_supplement_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md) §6.4 | 跳过 | 跳过 | 跳过 | 新升 major 仅占大步总量的 4.4%（自有）/ 2.4%（耦合），天花板极低 |
| **M5 / P3**（局部 2D 高斯-埃尔米特积分） | [NOTE_UA_G2B_Ver3.md](karst_next_20261205_1433/report/NOTE_UA_G2B_Ver3.md) | 搁置 | 搁置 | 未通过（12/12 集偏离超自身门槛） | 局部近似误差超过其试图修正的 Laplace 误差 |
| **L4**（父子空间相关） | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L873) | 历史关闭 | 历史关闭 | 未测 | 仅因 oracle `O-L4` 硬锁 $\rho = 1$ 导致病态而关闭；原文明确注明“不代表 L4 无潜力” |

---

## 2. 深度根因诊断：为什么此前所有尝试全部“撞墙”？

将各阶段报告的数据与源码方程对齐，可以定位到 **5 个结构性根因**。过去失败或停滞的几乎所有尝试，本质上都撞在了这 5 堵墙上。

### 2.1 根因一：默认速率下的“灾难性符号反转”——无约束 `shell` 项 + 固定 `balance_level` 将 $\beta$ 失配直接翻译为虚假正适应度

这是当前 **方向精度与数值精度的头号杀手**。

- **实证数据**（[REP_UA_stage1_supplement_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md) 表 6.3/6.6、[REP_UA_stage2A2_Ver3.md](karst_next_20261205_1433/report/REP_UA_stage2A2_Ver3.md) §7、[REP_UA_M2_Ver2.md](karst_next_20261205_1433/report/REP_UA_M2_Ver2.md) §2、[REP_TRJ_Ver2.md](karst_next_20261205_1433/report/REP_TRJ_Ver2.md) 表 4.11）：
  - 当真实 $\beta \in \{4.9\times 10^{-4},\ 2.2\times 10^{-3}\}$ 而拟合输入默认速率 `5e-5`（低估 10–44 倍）时：
    - 大步**错号率**从真速率下的 0.4%–3.1%（自有）/ 16.8%（耦合）飙升至 **27.8%–59.1%**（自有）和 **57.8%–62.0%**（耦合）；
    - 两时间点整体一步符号准确率在 `2.2e-3` 跌至 **0.25–0.38**（**比随机抛硬币 0.50 还差**），在 `4.9e-4` 仅 **0.48–0.58**；
    - `R-large` 跌为**负数**（自有 `−0.022`，耦合 `−0.029`）；
    - 一步邻居（包括完全没有观测到细胞的邻居）相对 major 的步长误差系统性 **偏高 +0.058 至 +0.271 / 天**。

- **源码中的精确机理**（[sparse_joint_model.h](../src/sparse_joint_model.h#L71-L137)、[sparse-joint.R](../R/sparse-joint.R#L167-L172)）：
  1. 在拟合域 $\mathcal{D} = \mathcal{M} \cup N_1(\mathcal{M})$ 中，所有 major 核型的 `dist = 0`，所有非 major 核型的 `dist = 1`。因此 `shell` 项 $\gamma_{\text{dist}} \cdot \text{dist}^{0.85}$（先验 `shell_sd = 0.5`，比其他趋势项先验宽约 50 倍且**不限制符号**）在拟合域内本质上就是一个**无约束的全体非 major 自由截距偏移**。
  2. 当真实 $\beta$ 比 `5e-5` 高 10–44 倍时，观测到的突变云比固定平衡先验（`balance_level = 0`）预期大 10–44 倍。由于 `balance_level` 被锁死，模型解释庞大突变云的唯一出口，就是把 $\gamma_{\text{dist}}$ 推向**强正值**——从而向全图宣告“所有一步邻居平均比 major 更适应”！这直接把成百上千个零计数的有害邻居全部抬成正值。
  3. **这也直接解释了 `M2 (U3)` 的惨败**：在默认 `U0` 趋势下，有细胞一侧的剂量项无意中把无细胞对侧向下拉了一把，局部掩盖了一部分正向 `shell` 偏差；`U3` 解耦增/失后，无细胞对侧直接裸露在正向 `shell` 偏差下，导致错号率反而暴涨 **+6.5 pp（自有：32.0% → 38.6%）** 与 **+12.0 pp（耦合：62.0% → 74.0%）**，且新增错误几乎 100% 是“偏高”。
  4. **为什么现有选项 `balance_level = "free"` 和 `initial_state = "auto"` 不能根治？**
     - 在 [sparse_joint_model.h](../src/sparse_joint_model.h#L117-L136) 中，`balance_level` **仅平移了 $t_0$ 的平衡先验 `balance_residual`，并未进入 $t_0 \to t_1$ 的前向通量 `log_n1`**；且双向自由的 `balance_level` 与双向自由的 $\gamma_{\text{dist}}$ 完全共线，在 $\beta$ 给对时会吃掉真实的非整倍体平均代价，使开发集 RMSE 恶化约 20%。
     - 在 [sparse-joint.R](../R/sparse-joint.R#L1038-L1045) 中，`initial_state = "auto"` 在短间隔 `history = data$dt` 下检验云大小，导致即使 $\beta$ 完全准确，短间隔下也约有 95% 误触发切换。

### 2.2 根因二：拟合前直接丢弃 43%–72% 的已观测核型（`dropped`），预测时压成同一个常数

- **实证数据**（[REP_UA_stage1_supplement_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md) §6.1–6.2）：
  - `sparse_joint_domain()` 仅保留 $\mathcal{M} \cup N_1(\mathcal{M})$，所有域外已观测核型（`dropped`）及其细胞在拟合前被彻底丢弃。
  - 在 `lit2 (4.9e-4)` 与 `lit3 (2.2e-3)` 下，`dropped` 占全部已观测核型的 **43.0%（自有 `4.9e-4`）/ 59.8%（耦合 `4.9e-4`）/ 72.0%（自有 `2.2e-3`）**。
  - 这些被丢弃的核型贡献了**已观测核型总平方误差的 57.7%（自有）和 78.2%（耦合）**，并承载了 **84.9%（自有）/ 83.8%（耦合）** 的地图外起点细胞（占全部起点细胞的 20.7%–38.2%）。
  - 它们的真实 70 天适应度展宽（$\text{SD} \times 70$）高达 **5.7（自有）至 12.0（耦合）**（即相对增长因子相差 $e^{12}$ 量级），但 [sparse-joint.R](../R/sparse-joint.R#L1453-L1456) 在 `predict()` 中把所有 `dropped` 核型统一赋为**同一个标量常数 `observed_level`**，抹平了它们全部的个体差异！
  - 此外，由于域内仅保留 major 及其一步邻居，高 CIN（`lit3`）下常出现某时间点在域内细胞数为 0 的情况，直接导致 **14%–33% 的拟合崩溃**（`A timepoint has no cell inside the model domain`，见 [sparse-joint.R](../R/sparse-joint.R#L144-L152)）；而 [alfak-compat.R](../R/alfak-compat.R#L396-L401) 沿用的 `minobs = 10` 硬阈值又额外造成 **16%（自有）/ 22%（耦合）/ 47%（强耦合）** 的数据集连预测地图都无法输出。

### 2.3 根因三：残差尺度 $\hat\sigma_r$ 坍缩至 `0.006–0.011` + 残差零空间相关性

即便在**给定精确真实 $\beta$（oracle 臂）**的理想条件下，KARST 的景观重建与预测仍然偏弱：耦合景观的 $K_h / K_{h,\text{neutral}} = 0.90\text{–}0.93$（[REP_UA_stage1_supplement_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md) §5.2），未观测大步恢复率 `R-large` 仅 **5%（耦合）/ 20%（自有）**，[REP_TRJ_Ver2.md](karst_next_20261205_1433/report/REP_TRJ_Ver2.md) 中预测群体移动距离只有真实的 **0.31–0.85 倍**。核心原因有二：

1. **残差尺度 $\hat\sigma_r$ 严重坍缩（压扁绝大多数稀疏信号）**：
   - [sparse-joint.R](../R/sparse-joint.R#L595) 将 4 个尺度超先验均值全部设在 `log_scale_prior_mean = rep(log(0.01), 4L)`（每步 1% 效应），而真实景观的 1-step GRF 标准差为 **0.027–0.188**，驱动事件步长更是 **0.26–0.69**（[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L169)）。
   - 同时，拟合域中超过 90% 的状态是 `y0 = 0, y1 = 0` 的未观测邻居，它们与偏向 `0.01` 的超先验在 Laplace 边际似然中共同把 $\hat\sigma_r$ 压死在 **`0.006–0.011`**（[REP_L2d_rate_Ver2.md](karst_next_20261205_1433/report/REP_L2d_rate_Ver2.md) 表 C1）。
   - **量级核验**：$\sigma_r = 0.006$ 对应的先验精度高达 $1/\sigma_r^2 \approx 27{,}778$。一个在 11 天内从 5 个细胞增长到 15 个细胞的克隆，其 Poisson 计数 Fisher 信息仅约
     $$I \approx \frac{y_0 y_1}{y_0 + y_1} T^2 = \frac{5 \times 15}{20} \times 11^2 \approx 454$$
     其个体偏差会被先验**直接收缩掉约 98%**（$27778 / (27778 + 454)$）！对于零计数邻居，似然最多提供 1–3 nat 增益，而偏离趋势 `−0.05` 需要付出 $\frac{1}{2}(0.05/0.006)^2 \approx 35$ nat 的先验代价，根本不可能被拉动。
   - **一因多果**：这一坍缩同时解释了为何模型后验标准差 `relative_sd_model` 偏窄 1.7–2.9 倍、为何 `F2` 再收缩会伤 RMSE、为何 `F3 (draws_model)` 毫无效果、以及为何强行膨胀方差的 `F3 (draws_cal)` 引发 Jensen 爆炸。

2. **残差完全独立，缺乏局部空间相关性**：
   - [sparse_joint_model.h](../src/sparse_joint_model.h#L80) 中 $g_i \sim \mathcal{N}(\text{trend}_i, \sigma_r^2)$ 假设所有状态的残差相互独立——模型中根本没有“相邻核型适应度更相似”的局部平滑机制。
   - 因此一旦离开全局平滑单峰景观，进入 `patchy`、`structured`、`coupled` 或多克隆峰景观，[REP_TRJ_Ver2.md](karst_next_20261205_1433/report/REP_TRJ_Ver2.md) 表 4.4 显示 KARST 的一步相关性立刻从 0.75 跌至 **0.14–0.50**。

### 2.4 根因四：预测端只修了“起点丢失”，完全放过了“途中丢失”（16%–32% 缺口）+ 引擎步长失真

- **途中丢失（`T-start − T-map`）被忽略**（[REP_L2d_gap_Ver2.md](karst_next_20261205_1433/report/REP_L2d_gap_Ver2.md) §2.1、[REP_UA_stage1_supplement_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md) §4、§5.2）：
  - “途中丢失”占自有景观缺口的 **16.0%（+0.207 nat/细胞）**，占耦合景观缺口的 **26.4%（+0.332 nat/细胞）**（第 70 天可达 32%）。
  - 到第 70 天，耦合景观上**高达 93% 的真实细胞已走出默认地图 `R_d`**。
  - Route 2（`F1b`）虽然把地图扩到了 `R_d ∪ P0`，却**没有加入 `P0` 的一步/二步邻居 `N_1(P0)` / `N_2(P0)`**。结果位于 `P0 \ R_d` 上的起点细胞只要发生一次错分离，子代就掉出地图并被直接清除；而中性参照 `N` 运行在完整支撑集 `U`（包含 `N_1(P0)` 和 `N_2(P0)`）上。仅此不对称就令 Route 2 在耦合景观上白白损失约 0.3 nat/细胞，成为其跑不赢中性的关键直接原因之一。
- **引擎时间步长失真**：在 `mean_model` 下，61%–94% 的起点细胞分裂率高于 1/天，触发了 `abm_delta_t = 0.1` 的 `fitness * dt > 0.1` 截断失真警告（[REP_UA_stage2A1_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage2A1_Ver2.md) §2），目前仍未修复。

### 2.5 根因五：研究方案与实验工作流的瓶颈

审视 [PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md](PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md) 与 Line UA 的推进过程，存在两个方法论层面的效率瓶颈：

1. **目标与杠杆错配**：绝大部分算力与人力花在不改模型的预测后处理（`F1`–`F4`）与天花板极低/受残余缺陷牵制的局部修改（`M2`、`M4`、`M5`）上，而真正决定三项精度的四大建模/支撑短板（根因 1–4）几乎未在主体方案中立项。
2. **过早重型审计 + 孤立单因子硬护栏陷阱**：每次只试一个孤立局部改动，便动用数千套数据集、重型 ABM 与多轮独立复算；而在其他 3 个结构性缺陷尚未解除时，单个改动（例如 `U3` 或放宽残差尺度）极易与残余缺陷产生负交互、触碰 `1.02` 护栏被一票否决。研发探索期缺少“低成本多因子快速诊断沙盒”。

---

## 3. 具体技术改进建议（按 ROI 与依赖顺序排列）

以下 5 项建议全部针对 **两时间点主场景** 设计，同时**天然兼容多时间点**（`series` / `pairwise` / `state_space`），并严格保持 TMB Laplace 近似所需的 **稀疏 Hessian** 与 **单峰对数凹性**。

---

### 建议 1（最高优先级·建模核心）：非正 `shell` + 单侧过量云吸收 $\ell_+ \ge 0$ + 长历史保守前向通量修正

**目标**：在不重蹈 `beta_choice`（短间隔把 $\beta$ 估高导致 RMSE 暴涨 2–3 倍）覆辙的前提下，根治默认速率 `5e-5` 下 30%–62% 的灾难性符号反转，同时保持真速率下精度无损。

#### 数学设计
1. **对 `shell` 系数施加非正约束 $\gamma_{\text{dist}} \le 0$**：
   - 将原无约束参数 $\gamma_{\text{dist}} \sim \mathcal{N}(0, 0.5^2)$ 改为非正参数化（例如 $\gamma_{\text{dist}} = -\exp(\eta_{\text{dist}})$，或光滑截断软负项 $\gamma_{\text{dist}} = -\text{softplus}(\eta_{\text{dist}})$ 配合适当先验，使其可平滑逼近 0 而梯度不消失）。
   - **机理**：远离优势克隆的随机一步非整倍体邻居，其平均适应度最多与优势克隆持平，绝不应因突变云偏大而被推断为“平均更适应”。

2. **引入单侧正则化的过量突变云吸收项 $\ell_+ \ge 0$**：
   - 在平衡先验残差中改为：
     $$\text{balance\_residual}_i = \zeta_i - \log n_{i,\text{start}} - \ell_+, \qquad \ell_+ = \text{softplus}(u_\ell) \ge 0$$
     并对 $\ell_+$ 施加强向零收缩的单侧先验（如 $\ell_+ \sim \text{HalfNormal}(0, \sigma_\ell^2)$ 或指数先验 $\text{Exp}(\lambda)$）。
   - **为什么不会重演 `balance_level = "free"` 在真速率下精度下降 20% 的问题？**
     - 原 `balance_level = "free"` 允许 $\ell \in (-\infty, +\infty)$，与无约束 $\gamma_{\text{dist}}$ 完全共线，在 $\beta$ 正确时负的 $\ell$ 吃掉了真实的非整倍体平均代价。
     - 现在 $\gamma_{\text{dist}} \le 0$ 与 $\ell_+ \ge 0$ 位于**相反半轴**，**共线性被结构性打破**：
       - **当 $\beta$ 正确时**：观测突变云不超过中性平衡上限，由 $\gamma_{\text{dist}} \le 0$ 解释有害邻居，单侧先验将 $\hat\ell_+ \approx 0$ 压回零，**真速率精度无损**；
       - **当真实 $\beta \gg \beta_0$ 时**：即使 $\gamma_{\text{dist}} \to 0$，观测突变云仍远超最大历史 $h_{\max}$ 下的中性平衡预测，此时 $\hat\ell_+ > 0$ 自动接管过量云，**$\gamma_{\text{dist}}$ 永不翻正**，一步错号率直接大幅下降。

3. **基于长历史 $\hat\ell_+$ 的保守前向通量修正**：
   - 原 `initial_state = "auto"`（[sparse-joint.R](../R/sparse-joint.R#L1041-L1044)）误触发的根源是用极短间隔 `history = data$dt` 测云。
   - 改在长历史（$h_{\max} = 3000 / b_0$）平衡下读取 $\hat\ell_+$：若 $\hat\ell_+$ 仍显著超过阈值（例如 $\hat\ell_+ > 1.5$，意味着即使经历 3000 代中性平衡，当前突变云仍大 4.5 倍以上），说明真实 $\beta$ 必然远高于假设值 $\beta_0$。此时可在 $t_0 \to t_1$ 前向通量中引入保守的有效错分离率缩放：
     $$\beta_{\text{eff}} = \beta_0 \cdot \exp(\alpha \cdot \max(0,\ \hat\ell_+ - \ell_0)), \qquad \alpha \in (0,\ 0.5]$$
     取保守系数（宁低勿高）以同时缓解 $t_0 \to t_1$ 新生突变被误判为强正选择的问题，避免过估 $\beta$。

#### 源码改动点与多时间点兼容
- 在 [sparse_joint_model.h](../src/sparse_joint_model.h#L71-L137) 中修改 `coef_group(k) == 4` 的符号约束与 `balance_residual`，并将同样的 3–5 行逻辑同步写入 [sparse_joint_series_model.h](../src/sparse_joint_series_model.h)、[sparse_joint_pairwise_model.h](../src/sparse_joint_pairwise_model.h) 和 [sparse_joint_state_space_model.h](../src/sparse_joint_state_space_model.h)（顺手补齐目前 `balance_level` 仅支持 2 时间点的历史缺口）。
- 在 [sparse-joint.R](../R/sparse-joint.R#L1038-L1055) 中用长历史检测替换 `check$history <- data$dt`。

---

### 建议 2（极高优先级·同时打中三轴）：用“无偏条件多项 / 二项似然”请回 43%–72% 的域外已观测核型（`dropped`）

**目标**：把贡献了 **58%–78% 已观测平方误差** 和 **85% 地图外起点细胞** 的 `dropped` 核型无偏纳入似然，既直接估计其个体适应度，又把全局趋势与空间核的训练样本量扩大 2–3 倍，并消除高 CIN 拟合崩溃。

#### 数学设计：为何严格消除观测选择偏差（Ascertainment Bias）？
- [karst_method.tex](../doc/karst_method.tex#L257-L260) 过去排除 `dropped` 的理由是：若将其放入**无条件 Poisson 计数似然**而不纳入同距离上成百上千个零计数兄弟核型，会导致绝对适应度水平高估。
- **解法**：对每个域外已观测核型 $k \in \mathcal{O} \setminus \mathcal{D}$，记其跨时间点总细胞数 $S_k = \sum_{t=0}^{K-1} y_{tk} \ge 1$，使用**给定 $S_k$ 的条件多项分布（两时间点时即条件二项分布）似然**：
  $$(y_{0k}, \dots, y_{K-1,k}) \mid S_k \sim \operatorname{Multinomial}(S_k,\ \pi_k), \qquad \pi_{tk} = \frac{\exp\!\bigl((d_k - d_r)\tau_t + \theta_t\bigr)}{\sum_{s=0}^{K-1} \exp\!\bigl((d_k - d_r)\tau_s + \theta_s\bigr)}$$
  其中 $\tau_0 = 0,\ \theta_0 = 0$，$d_k = (2 P_{kk} - 1) e^{g_k}$ 为净增长率，$d_r$ 为参考状态净增长率，$\theta_t$ 复用主模型中的对数测序深度比。在两时间点（$K = 2, \tau_1 = T$）时直接退化为：
  $$y_{1k} \mid S_k \sim \operatorname{Binomial}\!\Bigl(S_k,\ \operatorname{sigmoid}\bigl((d_k - d_r) T + \theta_1\bigr)\Bigr)$$

#### 四大关键优势与边界防护
1. **严格零选择偏差**：事件“核型 $k$ 被观测到”即 $\{S_k \ge 1\}$，仅依赖于充分统计量 $S_k$；按 $S_k$ 条件化后，截断因子 $P(S_k \ge 1)$ 精确消去，无需枚举距离 $\ge 2$ 的任何未观测核型。
2. **零新增 $\zeta_k$，稀疏性零损失**：每个 `dropped` 核型只需新增 1 个标量潜变量 $g_k$（不引入初始丰度 $\zeta_k$，也不存在无观测初态的平坦岭方向），似然项只耦合 $(g_k, g_r, \theta)$，Hessian 保持高度稀疏，计算开销极低。
3. **防止“单细胞新生突变”误判为正选择**：若某域外核型呈现 `y0 = 0, y1 = 1`，且恰好距离某个在 $t_0 \to t_1$ 扩张的已观测克隆只有一步，它可能是 $t_0 \to t_1$ 期间新产生的突变而非自身高适应度。提供两种简洁防护（在沙盒中对比选优）：
   - **防护 A（最稳健）**：仅对满足 $y_{0k} \ge 1$ 或 $S_k \ge 2$ 的 `dropped` 核型启用条件多项似然；对纯末期单细胞（`y0 = 0, y1 = 1`）不进条件似然，改由建议 3 的局部空间 GP 外推预测；
   - **防护 B（更精确）**：在 $\pi_{tk}$ 的分子中为存在已观测一步亲代 $j$ 的状态加入 1-step 流入修正项（仅用已观测一步边，保持稀疏）。
4. **顺手解决 `lit3` 14%–33% 的拟合崩溃**：在 [sparse-joint.R](../R/sparse-joint.R) 的域构建阶段，若某时间点在默认 major 一步域内细胞数为 0，则自动将各时间点丰度最高的核型补入锚点集（并允许 `major_count` 自动降级到 2），再配合域外条件多项似然，基本消除 `no cell inside the model domain` 崩溃。
5. **天然统一 2 时间点与多时间点**：同一个 Multinomial 公式无缝支持 $K = 2$ 与 $K > 2$，直接写入 `sparse_joint_model.h` 和 `sparse_joint_series_model.h` / `state_space`。

---

### 建议 3（高优先级·重塑 Landscape 先验几何）：稀疏锚点 GP/NNGP + 修复 $\sigma_r$ 坍缩与严格对数凹长尾创新 + 自适应趋势 `U4`

这是同时拉升 **数值精度（RMSE、`R-large`）**、**方向精度（一步符号、跨克隆排序）** 和 **长时距预测（70 天 $K_h$、移动距离）** 的核心建模引擎。

#### 3.1 复活 `L4`：建立稀疏锚点空间核先验（Anchored NNGP / Matérn-L1）
将当前独立的残差先验 $r_i = g_i - z_i^\top \gamma \stackrel{\text{iid}}{\sim} \mathcal{N}(0, \sigma_r^2)$ 升级为**稀疏锚点高斯过程（Anchored NNGP）**：

- 选取**锚点集 $\mathcal{A}$** 为 major 核型（一般仅 1–30 个；若超过 50 个则取总计数前 50 个，外加少量高频多时间点锚点）。
- **锚点块采用精确 GP 先验**（仅增加 **1 个超参数** $\log \ell$）：
  $$r_{\mathcal{A}} \sim \mathcal{N}\!\bigl(0,\ \sigma_r^2 K_{\mathcal{A}\mathcal{A}}(\ell)\bigr), \qquad K(x, x') = \exp\!\left(-\frac{\|x - x'\|_1}{\ell}\right) \text{ 或 Matérn-3/2}$$
- **每个非锚点状态 $j \notin \mathcal{A}$**（包括所有域内一步邻居与建议 2 引入的 `dropped` 核型），仅条件于其在 $\mathcal{A}$ 中距离最近的 $m$ 个父锚点 $\text{pa}(j)$（通常 $m = 1\text{–}3$，域内一步邻居直接取与其相连的 major 父节点）：
  $$r_j \mid r_{\text{pa}(j)} \sim \mathcal{N}\!\bigl(w_j^\top r_{\text{pa}(j)},\ \sigma_r^2 v_j\bigr)$$
  其中 $w_j = K_{\text{pa}(j),\text{pa}(j)}^{-1} k_{\text{pa}(j), j}$，$v_j = 1 - k_{j,\text{pa}(j)} w_j > 0$。当只有单一 major 父节点 $p$ 时，直接简化为极其清爽的一步自回归形式：
  $$r_j \mid r_p \sim \mathcal{N}\!\bigl(\rho\, r_p,\ (1 - \rho^2)\sigma_r^2\bigr), \qquad \rho = e^{-1/\ell}$$
- **四大工程与统计优势**：
  1. **严格嵌套当前模型**：当 $\ell \to 0$（$\rho \to 0$）时退化为当前独立残差 KARST；
  2. **严格对数凹、零多峰风险**：条件高斯结构保持联合先验的严格凸性；
  3. **不破坏稀疏性**：非锚点只与原本在动力学边中就相连的 major 父节点耦合，锚点块 $\le 50 \times 50$ 的 Cholesky 分解几乎无开销；
  4. **彻底升级域外外推**：对任意域外核型 $x$（包括未入拟合的 `dropped` 和 `N_1(P0)`），`predict()` 不再使用僵硬常数 `observed_level` 或纯全局二次趋势，而是使用条件 GP 预测：
     $$\hat g(x) = z(x)^\top \hat\gamma + k(x, \mathcal{A}) K_{\mathcal{A}\mathcal{A}}^{-1} \hat r_{\mathcal{A}}$$
     自动继承最近克隆区域的真实局部适应度，直接修复 `patchy / structured / coupled` 景观上的局部相关性崩塌。

#### 3.2 修复 $\sigma_r$ 过度坍缩 + 严格对数凹的 Pseudo-Huber / Log-Cosh 创新先验
1. **解除 $\hat\sigma_r$ 被压死在 `0.006` 的结构性扼杀**：
   - 将 [sparse-joint.R](../R/sparse-joint.R#L595) 中的 `log_scale_prior_mean` 从统一的 `rep(log(0.01), 4L)` 分离调校：把残差尺度超先验中心提升至更符合真实核型一步效应量级的 `log(0.05)`（并辅以温和下界或 PC prior 敏感性检查），同时在诊断实验中检验是否需要让零计数状态与观测状态对 $\sigma_r$ 边际似然的拖曳解耦（避免上千个 `y0=0, y1=0` 节点把 $\hat\sigma_r$ 拖向零）。
   - 直接预期：释放被过度收缩掉的 90%+ 稀疏克隆信号，恢复 `distance moved`（目前仅 0.31–0.85×）、提升 `R-large` 并改善 `relative_sd_model` 的校准宽度。
2. **用严格对数凹的 Pseudo-Huber / Log-Cosh 尾替代纯高斯创新**（作用于 Anchored NNGP 的条件创新 $e_j = (r_j - w_j^\top r_{\text{pa}(j)}) / \sqrt{v_j}$）：
   $$\log p(e_j) = -\delta^2 \left(\sqrt{1 + \frac{e_j^2}{\delta^2 \sigma_r^2}} - 1\right) + \text{const} \quad \text{（或 } -\delta^2 \log \cosh\!\left(\frac{e_j}{\delta \sigma_r}\right)\text{）}$$
   - **吸取 `OL1e` 的关键教训**：[REP_OL1e.md](karst_next_20261205_1433/report/REP_OL1e.md) §3 证明，Student-t 和 B1 混合先验失败的原因在于**非对数凹（redescending）引发多峰和稀疏节点失控**；而同一报告中作为敏感性测试的对数凹 Huber 型先验 `H-κ 1` **实现了零第二峰、在 `non_major/5-19` 获得 +0.115 增益，且 `k=0` 整体 RMSE 为 1.0188（稳过 1.02 护栏）**。
   - **机理**：在 $|e_j| \ll \delta \sigma_r$ 时行为同高斯（稳住 0–1 细胞噪声节点），在 $|e_j| \gg \delta \sigma_r$ 时惩罚从二次增长转为线性增长（指数尾，仍**严格对数凹**），既保证 TMB 内层 Newton 唯一收敛，又不再用 35 nat 的二次墙把有 5–19+ 细胞强证据的驱动大步压扁。

#### 3.3 趋势项升级为凸参数化的 `U4` 自适应连续趋势（前置条件：仅在建议 1 完成后）
- [REP_L2d_coupling_Ver6.md](karst_next_20261205_1433/report/REP_L2d_coupling_Ver6.md) 已经表明：**`U4a` 显著优于 `U3`**——在强耦合上零损失（`Cu = 1.000`），在弱/正耦合上显著降误（`Ci = 0.927–0.968`），自有景观亦零损失（`1.004`）。`M2` 之所以惨败，是因为选了更极端的全解耦 `U3`，且在未修默认速率正向 `shell` 偏差前就强行上场。
- **改进参数化**：把原 `U4` 中易双峰的两独立尺度 $(\sigma_{\text{sym}}, \sigma_{\text{asym}})$ 重参数化为**总染色体方差 $\sigma_{\text{chr}}^2$ + 温和正则化的共享比例 $\pi \in (0, 1)$**（如 $\text{logit}(\pi) \sim \mathcal{N}(\mu_\pi, \tau_\pi^2)$），消除初始化敏感；并且严格安排在建议 1 验证通过之后再评估是否合入。

---

### 建议 4（立即见效·预测端彻底闭环）：补齐“途中丢失” + 脱离 `minobs = 10` 束缚 + 修复引擎步长

在保留 Route 2（`mean_model` + 全部 `P0`）的基础上，一次性结清预测端的剩余工程欠账：

1. **扩展预测支撑集从 `R_d ∪ P0` 到 `R_d ∪ P0 ∪ N_1(P0)`（及高频 `P0` 的 `N_2(P0)`）**：
   - 仅基于输入观测计数（零真值泄漏），对按 $t_{\text{last}}$ 丰度排序的前 $M$ 个起点核型补全其全部一步邻居（以及前几个高频核型的二步邻居）。
   - 直接回收“途中丢失”（自有 +0.207、耦合 +0.332 nat/细胞），消除孤立起点细胞一错分离即被清除的不对称劣势，与中性基线 `N` 的支撑集拉齐。
   - **关键配合**：必须与建议 1（$\gamma_{\text{dist}} \le 0$）和建议 3（Anchored NNGP 局部外推）联动使用，避免把外推出来的 `N_1(P0)` 赋成虚假高适应度而反噬 70 天预测。
2. **解除 `as_alfak()` / 预测导出对 `minobs = 10` 的硬依赖**：
   - 修改 [alfak-compat.R](../R/alfak-compat.R#L396-L401)（或新增 KARST 原生预测导出路径）：当 `rowSums(counts) >= minobs` 为空时，不再直接 `stop()` 报错，而是自动回退到 KARST 拟合自己的 majors（`major_count = 3` 或最高丰度核型）+ `P0 ∪ N_1(P0)` 生成预测地图，直接将 **16%（自有）/ 22%（耦合）/ 47%（强耦合）的“无地图失败”清零**。
3. **修复预测引擎的时间步长失真**：
   - 在 `mean_model` 下分裂率常达 1–2 / 天，固定 `abm_delta_t = 0.1` 触发 61%–94% 的 `fitness * dt > 0.1` 截断警告。应将预测步长改为自适应 `dt = min(0.1, 0.05 / max(f))`（或采用精确指数/连续时间 Poisson 步进）。
4. **正式永久放弃 `F2` 和 `F3`**：
   - 2A-2 已清晰证明 `F2`（伤 RMSE 且无预测收益）与 `F3`（模型方差坍缩无作用、校准方差触发 Jensen 爆炸）在当前架构下均无可行性，不再在其 20 种子 ABM 上消耗任何算力。

---

### 建议 5（高 CIN `lit3` `2.2e-3` 专项补充）：长间隔高错分离率下的一阶动力学修正

在 [REP_UA_stage1_supplement_Ver2.md](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md) 表 6.6 中，即便给对**真实速率 `2.2e-3`**，26–70 天时无细胞邻居仍系统性偏低 **−0.067 至 −0.146 / 天**。原因是单次分裂约 9.2% 的错分离概率下，20–60 代后一阶 Dyson 展开和 $h = 3000/b_0$ 的一阶平衡先验均严重超出一阶有效域。

有两个**完全保持稀疏性**的轻量解法（无需破坏稀疏性的二阶稠密展开）：
1. **自适应截断一阶平衡历史 $h$**：当无量纲突变流出量 $p \beta b_0 h$ 超过一阶有效阈值（例如 $> 0.5$）时，自动将平衡先验的 `history` 截断在有效域内（或按 $p\beta b_0 h$ 放大 `balance_sd`），防止极端失真的一阶长历史平衡把无细胞邻居压死。
2. **（进阶·可选）内部稀疏子步切片 + 域外汇槽**：当 $p \beta b_0 \Delta t > 0.3$ 时，在 $t_0 \to t_1$ 间插入 $S = 2\text{–}4$ 个无观测内部子步切片（直接复用 [sparse_joint_state_space_model.h](../src/sparse_joint_state_space_model.h) 的稀疏块三对角结构，每步 $p\beta b\Delta t$ 缩小 $S$ 倍），并加 1 个聚合标量状态表示域外回流/汇。在 TMB 中依然完全稀疏，却能高精度逼近真实矩阵指数 $\exp(AT)$。

---

## 4. 立即门控决策与快速原型验证路线

### 4.1 对当下 [NOTE_UA_GM2_Ver2.md](karst_next_20261205_1433/report/NOTE_UA_GM2_Ver2.md) 三项待决问题的建议

| 门控决策项 | 建议选择 | 核心理由 |
| :--- | :--- | :--- |
| **决策 1**：M2（`U3` 趋势）是否进入默认预测拟合？ | **No（关闭）** | 默认速率下错号率大涨 +6.5 / +12.0 pp，预测无差异，严格服从规则关闭。 |
| **决策 2**：是否立刻进入 Stage 4 并准备封存确认集测试？ | **No / 暂缓打开封存集** | Route 2 仍落后真景观 0.80 nat/细胞、默认速率跑不赢中性、地图精度零提升。**切勿把一次性封存确认集浪费在半成品上**；应将 Route 2 冻结为“已验证的预测基座”，先完成建议 1–4 的核心模型升级。 |
| **决策 3**：花 < 5 CPU-h 检查 `balance_level = "free"` 在默认速率下的错号率？ | **Yes（执行）** | 成本极低，且能立刻为本文根因 1 提供最直接的已有数据交叉验证。 |

### 4.2 改造研发节奏：建立“微型多场景快速诊断沙盒”

过去一轮消耗 4,000+ CPU-h 却进展缓慢，核心教训是**探索阶段流程过重、反馈周期过长**。如今研究已经拥有通过 V1/V2/V3 检验的极速确定性传播器 DET（[kn_ua_det.cpp](karst_next_20261205_1433/src/kn_ua_det.cpp)，338 套预测仅需 ~1 CPU-h），应彻底切换为 **“先轻量多因子快速沙盒迭代，再重型独立验证与封存确认”** 的双轨制：

- **沙盒规模（60–100 套开发数据集，单轮拟合 + DET 预测 < 10–20 CPU-h）**：
  - 覆盖 4 个错分离率区间：`r1 (5e-5)`、`lit1 (1.1e-4)`、`lit2 (4.9e-4)`、`lit3 (2.2e-3)`；
  - 覆盖 2 种速率设定：**真速率（oracle）** + **默认速率 `5e-5`（真实用户场景）**；
  - 覆盖 5 类景观：`own`（3 种驱动类型）、`coupled`（强/中/弱耦合）、`patchy / structured`（来自 TRJ）、`controls A/B`（无驱动护栏）；
  - 覆盖 2 种时间结构：**2 时间点（11d / 26d / 70d）为主** + **4 时间点（TRJ 子集）验证多时间点兼容性**。
- **每轮统一输出的三轴诊断面板**：
  - **数值精度**：`RMSE (d0 / d1 / d2 / dropped)`、`R-large`（观测 / 未观测分开）、`distance moved ratio`、超阈步占比；
  - **方向精度**：大步错号率、一步整体符号准确率、跨克隆 Spearman 相关；
  - **预测精度（DET，11d / 26d / 70d）**：相对默认 KARST / Route 2 / 中性 / 真景观的 log score 差值、`K_h / K_{h,\text{neutral}}`、失败/无地图率；
  - **健康护栏**：收敛率、运行时间倍数、`controls A/B` 一步误差与假阳性率、多峰/重启率。

### 4.3 四阶段递进消融实验路线（Step A → Step D）

> **原则**：按依赖顺序逐层叠加组合验证，而不是在残余缺陷下孤立考核脆弱单因子。

| 阶段 | 实验内容（组合改动） | 核心验证目标与放行门槛 |
| :--- | :--- | :--- |
| **Step A**（验证建议 1） | `gamma_dist <= 0` + 单侧正则化 $\ell_+ \ge 0$（+ 长历史云检测与保守前向通量修正 $\alpha$ 网格） | 1. 默认速率 `5e-5` 下大步错号率断崖式下降（目标从 32%–62% 压回接近真速率水平），`R-large` 由负转正；<br>2. 真速率下 `RMSE` 与 `controls A/B` 退化 $\le 1\%$；<br>3. 2-tp 与 4-tp 行为一致。 |
| **Step B**（叠加建议 2 + 建议 4） | Step A + 域外 `dropped` 条件多项/二项似然（对比防护 A vs B）+ 域自适应锚定 + 预测支撑扩至 `R_d ∪ P0 ∪ N_1(P0)` + 去 `minobs = 10` 报错 + 自适应引擎步长 | 1. 已观测核型总平方误差显著下降（直接砍掉当前集中在 `dropped` 的 58%–78% 误差）；<br>2. `lit3` 拟合崩溃与无地图失败率大幅压低至接近 0；<br>3. 预测 `LS` 在真速率和默认速率下，于 **自有与耦合两套主景观上均显著跑赢中性基线**。 |
| **Step C**（叠加建议 3 + 建议 5） | Step B + Anchored NNGP 空间残差（Matérn-L1）+ 修正 $\sigma_r$ 超先验坍缩 + 严格对数凹 Pseudo-Huber 创新 + （可选）`U4` 凸趋势 + `lit3` 平衡历史截断 | 1. 未观测端 `R-large`、`distance moved ratio`、`patchy/structured/coupled` 一步相关性显著拉升；<br>2. 70 天预测 `LS` 与 $K_h / K_{h,\text{neutral}}$ 实质逼近真景观；<br>3. `relative_sd_model` 校准改善且无多峰/发散，`controls A/B` 护栏稳固。 |
| **Step D**（多时间点检验 + 正式重型验证） | 在完整 TRJ 4 时间点数据验证兼容性与增益（对比 `series` 与 `state_space`）；锁定最终模型规格后，在留出开发基景观上跑完整 ABM + 独立复算；全部达标后再制定**一次性封存确认集方案** | 仅当**数值精度、方向精度、预测精度在真速率与默认速率下均实现大幅、一致的提升**后，才动用大规模 ABM 算力并打开封存确认集。 |

---

## 5. 建议优先级与影响总览矩阵

| 建议项 | 数值精度 | 方向精度 | 预测精度 | 2-tp / 多时间点兼容 | 主要代码改动位置 | 工程复杂度 | 主要风险与缓解措施 |
| :--- | :---: | :---: | :---: | :---: | :--- | :---: | :--- |
| **建议 1**：$\gamma_{\text{dist}} \le 0$ + 单侧 $\ell_+ \ge 0$ + 保守前向通量 | ★★★ | ★★★★★ | ★★★★ | 统一兼容（4 个 TMB 模板同步） | [sparse_joint_model.h](../src/sparse_joint_model.h)、[sparse_joint_series_model.h](../src/sparse_joint_series_model.h)、[sparse-joint.R](../R/sparse-joint.R) | 低 | **风险**：$\alpha$ 过大可能类似 `beta_choice` 过估 $\beta$。<br>**缓解**：仅在长历史 $h_{\max}$ 下 $\hat\ell_+ > 1.5$ 触发，且保守限定 $\alpha \in (0, 0.5]$。 |
| **建议 2**：`dropped` 条件多项/二项似然 + 自适应锚定 | ★★★★★ | ★★★★ | ★★★★★ | 统一兼容（同一 Multinomial 公式） | [sparse_joint_model.h](../src/sparse_joint_model.h)、[sparse_joint_series_model.h](../src/sparse_joint_series_model.h)、[sparse-joint.R](../R/sparse-joint.R) | 低–中 | **风险**：`y0=0, y1=1` 新生突变被误判高适应度。<br>**缓解**：默认仅对 $y_{0k}\ge 1$ 或 $S_k \ge 2$ 启用条件似然，或加 1-step 流入修正。 |
| **建议 3**：Anchored NNGP + 修正 $\sigma_r$ + Pseudo-Huber + 凸 `U4` | ★★★★★ | ★★★★ | ★★★★ | 统一兼容（共享先验层） | 4 个 TMB 模板的先验块、[sparse-joint.R](../R/sparse-joint.R)（`predict` 局部 GP 外推） | 中 | **风险**：放宽 $\sigma_r$ 可能在 `controls` 上增加假阳性。<br>**缓解**：采用严格对数凹 Pseudo-Huber 尾 + 锚点空间借力，并在沙盒中严格盯住 `controls A/B`。 |
| **建议 4**：预测扩至 `N_1(P0)` + 去 `minobs=10` + 步长修复 | — | — | ★★★★★ | 统一兼容 | [alfak-compat.R](../R/alfak-compat.R)、预测脚本与 DET/ABM 引擎 | 低 | **风险**：若外推值偏高，扩支撑反伤长时距预测。<br>**缓解**：严格绑定建议 1（$\gamma_{\text{dist}} \le 0$）与建议 3（GP 外推）。 |
| **建议 5**：`lit3` 平衡历史截断 +（可选）稀疏子步 | ★★★（高 CIN） | ★★★（高 CIN） | ★★★（高 CIN） | 复用 `state_space` 块三对角结构 | [sparse-joint.R](../R/sparse-joint.R)、[sparse_joint_state_space_model.h](../src/sparse_joint_state_space_model.h) | 低（截断）/ 中（子步） | **风险**：子步增加潜变量维度。<br>**缓解**：先落地零成本的 $p\beta b_0 h$ 平衡历史截断，按需启用 $S=2\text{–}4$ 子步。 |

---

## 6. 一句话总结

此前的尝试不尽如人意，并不是因为两时间点稀疏数据已经触及信息论上限，而是因为 KARST 最核心的四块短板——**$\beta$ 失配经由无约束 `shell` 反转符号、43%–72% 已观测核型被拟合丢弃并压成常数、$\hat\sigma_r \approx 0.006$ 过度坍缩且缺乏局部空间相关性、预测支撑缺少 `N_1(P0)` 导致 16%–32% 途中丢失**——一直没有被真正动刀。

建议立即暂停过早的封存集消耗，在 **60–100 套 DET 微型诊断沙盒** 中按 **Step A（建议 1）→ Step B（建议 2 + 4）→ Step C（建议 3 + 5）→ Step D（多时间点 + 重型验证）** 串行打通，使 KARST 在稀疏两时间点与多时间点数据上的**数值精度、方向精度和预测精度**同步跨上新台阶。
