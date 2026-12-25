# KARST 综合精度提升总方案（r3）：两时间点景观估计精度与前向预测精度

- **版本与日期**：**r3**，2026-12-25
- **状态**：**待 Tao 审批。尚未编写实验代码、未生成新种子、未提交任何作业、未修改生产包。**
- **方案文本与移交规则（Plan Text Rule，先例见 [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L555)）**：
  - **开发者、运行代理与审计人只读本文件 `r3`**。任何历史草案（`r1`、`r2`）及其审阅文档**均不作为交接或参考材料**。
  - 本方案严格限定于 **`karst_next` 开发集模拟研究**，仅引用生产包源码（`../R/`、`../src/`）与 `dev/karst_next_20261205_1433/` 目录内的计划及代码，**不含任何真实数据、不含任何真实数据结论、不触碰允许根目录之外的任何文件**。
- **本次审批放行范围**：批准本文件（以 SHA-256 为准）**放行阶段 0、阶段 1、前导诊断（`M5.0`、`M6.1`、`D_UA_INIT0.md` 数学设计）以及阶段 2A-1（无调参因子 `F1a/F1b/F1c + F4`、同引擎 `DET` 参照与 R1 `z` 核验单）**。阶段 2A-2（`F2` 收缩、`F3` 后验积分与条件触发的 `ABM-20` 及其 20 粒参照）、阶段 2B、阶段 3（模型层实现与组合栈）及阶段 4 均须在对应门控由 Tao 单独放行。

---

## 0. 设计前提、模拟基线与治理规范

### 0.1 核心设计前提与双轴职责边界

1. **两时间点为唯一主前提（[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L282)）**：KARST 的核心应用场景是**只有两个稀疏时间点**的计数数据。本方案全部主门控与评测均严格在两时间点模拟数据上判定；多时间点（`anchored / state_space / pairwise`）与合批拟合在 `Track 0` 笔记中仅留一行标注“不在本轮范围”，不做基准；外部特征与多点交互模块（旧称 M7）本轮彻底移除，聚焦**纯计数两时间点推断与预测**。
2. **轴 I — 景观自身估计精度（Landscape Fidelity）**：
   - **数值精度**：分距离中心化相对适应度 `RMSE`（`d0 / d1 / d2`）、大步恢复斜率 `R-large`、小步相对零预测误差比 `R-small`、95% 区间覆盖率 `Cov95`。
   - **方向精度**：全节点、分距离及 `fit$dropped` 域外已观测子集的 `Spearman` 秩相关、1 步邻边符号准确率、单侧观测事件处未观测对侧错低率、大步识别 `AUC / Precision / Recall`。
   - **职责边界**：预测端收缩算子（F2）在数学上必然压低线性恢复斜率 `R-large`，因此不按轴 I `R-large` 评判，但**必须在正文评测其节点中心化 `RMSE_d0 / d1 / d2` 并满足防退化护栏 $\le 1.02$**。
3. **轴 II — 前向群体分布预测精度（Forecast Fidelity，11 / 26 / 70 天）**：
   - **主指标**：真实群体逐细胞对数评分 `log_score`（`LS`，`eps = 0.01`，共通支撑 `S_size`）；
   - **诊断与非退化指标**：二阶预期损失诊断量 $B_h$（见 §2.3）、`fig2d`（移动距离 Spearman $\rho$）、`W1`、逐 major MAE、major 总质量绝对误差、`start_share`、`coverage`。

### 0.2 仅限允许目录内已核实的模拟基线

| 项目 | 已核实数值与现状 | 允许目录内出处 |
|---|---|---|
| **Own 开发集（stage 4 框架）** | 共 2,828 套（仅含默认 KARST 拟合成功者，stage 1 另有 142 套默认拟合失败被排除，报告首行须披露）：<br>• 有驱动主集 `pool3`（`iso, chr, ctx` × `lit1, lit2, lit3`）：**23 个基景观（按速率 `8 + 7 + 8`），1,502 套**；<br>• 最低速率有驱动 `r1`：30 个基景观，720 套（旁列）；<br>• 无驱动对照（**严禁混池**）：`bg-G`（**9 个基景观**）与 `bg-MG`（**12 个基景观**），合计 606 套（`lit1–lit3` 246 套，`r1` 360 套）。<br>已存记录：`K0`、`N`、`T`（含 `fc_targets`）、`U2` 全齐；`Am`/`Ad` 见 Package E。 | [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md#L15-L18), [L176](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md#L176), [L259-L262](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md#L259-L262) |
| **Coupled 开发集（stage C，`l2d_cpl_20261220`）** | 现存 **15 个旧基景观（`169001..169015`），其中 5 个含 ABM-alfak 模拟器数据、10 个仅含 ABM-Karst**，共 1,980 套（速率 `lit2`，5 档耦合 × 有/无事件）；显式剔除 **180 套 `hinge twin`** 后主集为 **1,800 套**。<br>已存记录：oracle 臂下 `K0`、`U2`、`U3`、`U4a`、`U4b` 拟合与预测及 `T`（含 `fc_targets`）已存；`N`、`default` 臂（`beta = 5e-5`）及 10 个新基景观（900 套）属 `Amendment 4` 待跑项（本方案对阶段 1 / 2A 所需子集自给补齐，无排期死锁）。 | [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md#L16-L17), [L296](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md#L296), [L436](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md#L436) |
| **预测缺口与 Reach 现状** | 默认臂 12 组 `K0 − N` 为 `−0.05 ~ −0.65 nat/cell`（Fig. 2d 全胜 `N` 且全胜 alfak）；oracle 臂 `K0 − N` 为 `−0.28`（`pool3`）与 `−0.42 ~ −0.66`（`stage C`）；`T − K0` 为 `1.25`（`pool3`）与 `0.61 ~ 1.44`（`stage C`）。`K0` 地图保留 **43%–72%** 起始细胞（`N`、`T` 为 100%）。 | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md)、[PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md#L18-L26) |
| **景观误差与信息结构** | 小步相对零预测误差比 **1.225**（按间隔 1.09 / 1.56 / 1.12 / 0.69 / 0.53）；大步恢复 **0.33**（双端观测 `0.42`）；未观测端 T4 恢复 $\approx 0$（97.66% 域内态零计数）；事件邻域对侧错低率 **0.147 vs 0.029**（612 / 22,594 单侧单元，11 基景观）；`y0 = 0` 新崛起 major 真实 `t0` 期望 33% 为 0、中位 `0.04`、99% `< 3.1`，而默认居中约 5–10 细胞（`B7b` 提升 `+0.322 / +0.137`，`K1a_wide` 提升 `+0.179` 但稳态损 `2.3–3.7%`）。 | [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md#L23-L24)、[PLAN_L2d_AMENDMENT_1_r2.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_1_r2.md#L157)、[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L190-L234) |
| **包源码默认参数与校准性质** | `kn_e2_fit.R` 调用 `fit_sparse_joint()` 时未传 `birth_rate`，沿用默认值 **`birth_rate = 1`**；`as_alfak()` 传入固定 `n0 = 5e4, nb = 2e6` 后，增长率 `log(40)/Δt` 随训练间隔 `11 / 26 / 70` 天相差 **6.4 倍**；模型自身 `relative_sd_model` 偏窄（95% 区间约覆盖 3/4 已观测、1/2 未观测），校准公式增加 `deficit = 0.6 / 1.1` 与 `floor = 0.009`；`predict.karst_sparse_joint_fit()` 将所有 `fit$dropped` 置为常数 `observed_level`；`kn_run2_task.R` 默认 `state = NULL` 且 `map` 不含 `sd` 与抽样矩阵。 | [../R/sparse-joint.R](../R/sparse-joint.R#L337-L362), [L992](../R/sparse-joint.R#L992), [L1453-L1457](../R/sparse-joint.R#L1453-L1457)；[../R/alfak-compat.R](../R/alfak-compat.R#L439)；[kn_e2_fit.R](karst_next_20261205_1433/R/kn_e2_fit.R#L43-L68)；[kn_run2_task.R](karst_next_20261205_1433/R/kn_run2_task.R#L135) |

### 0.3 隔离守卫、角色分工与执行红线

- **目录与守卫**：所有新增设计笔记、代码、测试、HPC 脚本与隔离库全部置于 `dev/karst_next_20261205_1433/` 内（前缀 `kn_ua_*`、`ua_*`、`D_UA_*`），严格沿用 `R/kn_boot_guard.R` → 包/源码 → 二次 `kn_guard_install()` → `R/kn_split_guard.R`（`kn_split_guard_start()` 末位安装）顺序；步骤 0.1 现场核实 `isolation/SEALED.tsv` 实际路径并记录；所有任务表须含 `split == "development"` 列，对 `stage C` 额外核验所有 `base_seed` 属于已批准开发种子集。
- **方法盲态**：所有候选拟合与预测插件声明 `needs_truth = FALSE`，严禁读取种群对象、真实 `f0`、未来目标计数或评测随机支撑 `U`（`E1|support|`）。
- **零外部代码依赖**：确定性期望传播器 `kn_ua_det.cpp` **严格按数学从头编写**，不打开、不复制允许目录之外的任何代码文件。
- **角色与模型分层（遵循 2026-12-20 指令，[PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md#L69)）**：
  - **不使用 Fable**；主会话、核心设计笔记、数学推导与全部独立审计运行于 **Opus 5.6 · high**；
  - 工程实现与测试运行于 **Sonnet 5.6 · high/medium**；独立数字复算运行于 **Sonnet 5.6 · medium**；
  - 本地静态检查、核验单与 HPC 调度/监控运行于 **Haiku 5.5 · low** 或 **Sonnet 5.6 · low**；
  - **编写人 ≠ 审计人**；同一时刻至多 1 个高强度代理；改代码的步骤串行执行；生产包只读，不 commit、不 push。

---

## 1. 总体路线图与双子阶段门控

```
[阶段 0: 守卫确认、台账盘点、按速率/模拟器分层 360 套无掏空试点冻结 & Track 0]
         │
         ▼
[阶段 1: 双轴缺口拆解（零重拟）]
  ├─ 轴 II: PLAN_L2d_GAP (T-start / T-map / N-map / K-filled) + 试点同分母 N-g0 / N-map-g0
  └─ 轴 I : 已存 nodes 5 类误差归因 + P0 \ R_d 中 fit$dropped 起点质量占比（决定 F1c 进 2A-1 否）
         │
         ▼ (G-UA-1: Tao 审阅双轴缺口报告)
[阶段 2A-1: 无调参因子 + 匹配 DET 参照 + R1 z 核验单]  ──[并行前导 <10 CPU-h: M5.0, M6.1, D_UA_INIT0]
  ├─ F4 (mean_model 一致性默认 vs mean_g0 对照) × F1 (F1a / F1b / F1c)
  ├─ 补齐 360 套 DET 参照 (K0-DET1 / N-DET / T-DET) + 从头编写并核验 kn_ua_det.cpp
  └─ R1 z 核验单 (s_model / s_floor / s_scaled / s_cal，按层检查 95% 停机/改名规则)
         │
         ▼ (G-UA-2A1: Tao 审阅无参改造后 K − N、B_h 与 z 核验单，放行 2A-2)
[阶段 2A-2: F2 选择性收缩 + F3 后验积分 + 条件触发 ABM-20 与 20 粒参照 + Default/Track0]
  ├─ 仅对通过 R1 核验的分母跑 DET-1 / DET-20-model / DET-20-cal + 节点 RMSE <= 1.02 护栏
  ├─ 仅当 DET-20 相对 DET-1 显著增益时，触发 300 套 (或 360 套) ABM-20 及其 20 粒参照 (K0/N/T-ABM20)
  └─ Default 臂双轴对照 (K0-def / balance_level="free" / initial_state="free")；按 F1→F2→F3 择优锁定 <=2 配置
         │
         ▼ (G-UA-2A2 → 阶段 2B 在留出 15+9/19 独立基景观与全开发集验证 → G-UA-2B 锁定预测层)
[阶段 3: 两时间点纯计数景观模型升级（接入阶段 2 冻结预测层，双轴评测；已删除 M6.2 与 M7）]
  ├─ M1: P2 域外趋势恢复 (若 F1c 留在阶段 3，或全量集成至 predict.karst_sparse_joint_fit)
  ├─ M2: L2d 解耦趋势 (U2/U3/U4) + 分染色体 beta (stage M1)
  ├─ M3: O-L1e 对数凹双曲残差先验 (H-κ / H-a)
  ├─ M4: INIT-0 新崛起 major (M4a 沿用现有 sd + 无深度依赖上限 / M4b 截断外供 / M4c 防反噬被供血)
  ├─ M5: M5-cond 稀疏节点 2D 条件 Gauss–Hermite 偏斜均值/方差修正（仅在 M5.0 过线后）
  └─ Step 3-Stack: 过线模块组合与 Leave-One-Module-Out 双轴留一消融
         │
         ▼ (G-UA-3: 独立复算 + 终审，冻结唯一候选栈 KARST-Next)
[阶段 4: 封存确认集评估方案 & 向后兼容生产包升级 PR 规格]（另行审批）
```

---

## 2. 双轴评分口径、分层诊断与防退化护栏（事前冻结）

### 2.1 轴 I：景观估计精度（沿用 [kn_measures.R](karst_next_20261205_1433/R/kn_measures.R) D1 Ver2）
- 评测对象：拟合模型在 `truth$nodes` 上输出（`karyotype, fitness, sd`），按 `km_reference_weights(nodes, min_count = 5)` 中心化，`f <= 0` 剔除并计数。
- 核心指标：`RMSE_d0 / d1 / d2`（及相对 `K0` 比率）、`R-large`（总 / 双端观测 / `T4` 未观测 / `y0 == 0` 崛起 major）、`R-small`、1 步无驱动边相对零误差比、`Cov95_model / Cov95_cal`、`Spearman`（全节点 / 分距离 / `fit$dropped`）、1 步符号准确率、`Opp_wrong_low`、`AUC_large / Precision / Recall`。
- 聚合：基景观均值后取中位数，10,000 次整基景观 bootstrap（复核 200,000 次）；正式准则需 $\ge 10$ 基景观，展示需 $\ge 5$ 基景观。

### 2.2 轴 II：前向预测精度（沿用 [kn_forecast_measures.R](karst_next_20261205_1433/R/kn_forecast_measures.R) E1 Ver3 与 A4 §2）
- 主指标：`LS`（`eps = 0.01`，共通支撑 `S_size`，时距 `11 / 26 / 70` 天）；并列 `B_h`、`fig2d`、`W1`、`overlap_pred`、逐 major MAE、major 总质量误差、`start_share`、`coverage` 及缺失按 `P` 回退第二口径。
- **同引擎同重复数铁律（R3）**：一切差值、可获增益 $\Gamma = \mathrm{median}_{\text{base}}(\overline{\mathrm{LS}(T) - \mathrm{LS}(Y)})$、`K_new − N` 及“高于 N”判定，必须使用**与待测方法完全相同引擎、完全相同重复次数**的参照（5-seed ABM 对 5-seed `K0/N/T`；`DET` 对 `K0-DET1 / N-DET / T-DET`；20-seed `ABM-20` 对 `K0-ABM20pt / N-ABM20 / T-ABM20`）。
- **阶段 1 缺口份额专用聚合**：份额百分比采用**基景观算术均值之比**保证各项精确相加等于 100%，中位数旁列。

### 2.3 两时间点分层旁列与二阶损失诊断 $B_h$（T2）
- **双分层旁列**：轴 I 与轴 II 全部主读数，均额外按**(a) 设计训练间隔 $\Delta t$**（以 `0.2` 步实测的唯一设计值为准，预期为 `11 / 26 / 70` 天）与 **(b) 外推倍率 $h / \Delta t$**（严格划为 `< 1`、`[1, 3]`、`> 3` 三档，覆盖 $h = \Delta t$ 边界）各列一张旁列表（仅描述，不出判定词，不增门控）。
- **二阶损失诊断量 $B_h$**：在评分脚本内读取真实未来频率 $w$ 与真实适应度 $f$，在预测地图 $M$ 所覆盖的真实存活核型集 $S_M = M \cap \{i : w_i > 0\}$ 上定义重归一化权重 $\tilde{w}_i = w_i / \sum_{j \in S_M} w_j$，计算：
  $$B_h = \frac{1}{2} h^2 \mathrm{Var}_{\tilde{w}}(\hat{f} - f), \qquad C_M = \sum_{i \in S_M} w_i$$
  将 $B_h$ 与覆盖质量 $C_M$ 并列于 `LS` 之旁：若 `LS` 提高而 $B_h$ 不变，即可直接判定收益来自支撑覆盖或消除零概率格，而非景观数值更准。

### 2.4 双轴硬性防退化护栏（No-Harm & Non-Degeneracy）
1. **无驱动对照无害（`bg-G` 与 `bg-MG` 分立不混池）**：模型改造须满足 N-d（1 步边相对零误差比 $\le 1.02$，误报大步率增幅 $\le 0.01$，各距离 `RMSE` 比 $\le 1.02$）；预测层改动在 `bg-G`、`bg-MG` 上 `LS(X) − LS(K0_matched)` 的 95% 区间下限均 $\ge -0.02\text{ nat/cell}$。
2. **F2 节点 RMSE 正文护栏（R1）**：任何 F2 收缩后的预测值 $\tilde{f}$（定义至 `truth$nodes` 全部节点，按 `km_reference_weights` 中心化），其 `RMSE_d0 / d1 / d2` 相对 `K0` 的比值均须 $\le 1.02$。
3. **拟合数值健康（N-c）**：失败率不高于 `K0`，`convergence == 1` 增幅 $\le 0.05$，中位耗时 $\le 2\times K_0$。
4. **轴 II 非退化性**：在 `pool3` 与 `stage C` 上，`fig2d` 须显著高于同口径中性 `N`（95% 区间 $> 0$）且相对同口径 `K0` 降幅 $\le 0.03$；逐 major MAE 恶化 $\le 5\%$。
5. **合法性与默认臂安全**：有效单元缺失率 $\le 5\%$；100% 通过 `fm_check_run()`（正质量严格位于 `U` 内）；default arm（`beta = 5e-5`）上相对同口径 `K0` 不得为 `worse` 或 `behind`。

---

## 3. 逐阶段详细执行计划与模型分工表

### 3.1 阶段 0：守卫确认、台账盘点、分层试点冻结与 Track 0

| 步骤 | 执行内容 | 验收标准 / 停机条件 | 模型 · 强度 |
|---|---|---|---|
| **0.1 守卫与环境确认** | 核验 `HEAD`、运行 `scripts/kn_static_check.sh` 与 `R/kn_split_guard_check.R`、确认 `isolation/SEALED.tsv` 实际路径（Mac 与 RED）、检查 Mac 磁盘空间、将 `r3` SHA-256 写入台账。 | 静态与守卫全过；`SEALED.tsv` 路径落账；Mac 剩余磁盘 $> 300\text{ MiB}$。 | 执行：Haiku 5.5 · low<br>复核：Main (Opus 5.6 · high) |
| **0.2 已存记录盘点** | 编写并审计 `R/kn_ua_inventory.R`（经 `kn_split_guard`）：盘点 `pool3`（1,502）、`r1`（720）、`bg-G`、`bg-MG`（606）与 `stage C` 旧 15 基主集（1,800，零 `hinge twin`）的 `K0, N, T, __nodes.tsv` 覆盖度、实有设计训练间隔列表、`start_share` 与 $\bar{f}_{K,0}/f_0$ 分布，输出 `stage C` 缺失 `N` / `default` 补跑清单。 | `pool3` 与 `stage C` 已存 `K0, T` 计数与原报告 100% 一致，否则停机。 | 编写：Sonnet 5.6 · medium<br>审计：Opus 5.6 · high<br>运行：Haiku 5.5 · low |
| **0.3 分层基景观正交划分（R4）** | 按键 `UA|split|<group>|<stratum>|<base_seed>` 的 SHA-256 在**层内排序抽取** 360 套试点，确保零掏空且各层非空：<br>• `pool3`（23 基 = `lit1` 8, `lit2` 7, `lit3` 8）：试点 **8 基** = `3 + 2 + 3`（每基按训练间隔均衡抽 15 套 = 120 套），留出 **15 基** = `5 + 5 + 5`；`iso/chr/ctx` 尽量摊开；<br>• `stage C`（15 旧基 = 5 带 ABM-alfak + 10 仅 Karst）：试点 **6 基** = `2 (带 ABM-alfak) + 4 (仅 Karst)`，留出 **9 基** = `3 + 6`；写明 180 套中 2 个双模拟器基景观的模拟器与训练间隔配额，保证双模拟器均非空；<br>• `bg-G`（9 基）与 `bg-MG`（12 基）分立：试点各取 **6 基**（按速率与训练间隔均衡各抽 30 套 = 60 套），2B 护栏跑全量 9 基 / 12 基（`bg-MG` 旁列留出 6 基）。 | 产出 `design/tables/ua_pilot_360.tsv` 及**试点与留出集两张 `基景观 × 速率 × 组 × 模拟器 × 训练间隔` 交叉表**；全集非空格在两表中均非空；全行通过 `kn_dev_rows()`。 | 编写：Sonnet 5.6 · medium<br>审计：Opus 5.6 · high |
| **0.4 Track 0 既有能力笔记** | 编写 `design/D_UA_TRACK0.md`：总结两时间点下零改包选项（`balance_level = "free"`、`initial_state = "free"`、`fit_sparse_joint_rates()`）；多时间点（`anchored / state_space / pairwise`）与合批拟合仅列一行标“不在本轮范围”；预留 M6.1 适用范围表空位。 | 笔记经审阅冻结。 | 编写：Sonnet 5.6 · medium<br>审计：Opus 5.6 · high |

---

### 3.2 阶段 1：双轴缺口精确拆解与 `dropped` 起点质量占比（零重拟合）

承接 [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md)，在 `pool3`（1,502）与 `stage C` 旧 15 基主集（1,800）的有效单元上运行 `T-start, T-map, N-map, K-filled`（`stage C` 缺失的 `N` 按复用优先、缺失自补原则补齐），并在 360 套试点上同分母增跑 `N-g0` 与 `N-map-g0`（决策项 `Q1`）。异常边界规则：若 `K0` 无地图，各对照记 `"K0 fit has no map"`；若 `K0` 有地图但 `start_share == 0`，`K-filled / N-g0` 取 `fq` 均率并标记 `fallback_fq_mean = TRUE`（主交集仅统计 `K0` 原有效单元，E1 第二口径统一回退 `P`）。份额以**基景观算术均值之比**保证相加 100%，中位数旁列。

轴 I 零模拟归因脚本 `R/kn_ua_axis1_profile.R` 在已存 fit 与 `__nodes.tsv` 上输出六项：(1) `fit$dropped` 节点占比与 RMSE；(2) **每套数据中 $P_0 \setminus R_d$ 的起点质量落入 `fit$dropped` 的占比（按组汇总中位数与分位数，决定 `F1c` 进 2A-1 否，R2）**；(3) `U0` 单侧事件对侧错低率与符号反转率；(4) `y0 == 0` 崛起 major 能量占比与 `R-large` 缺口；(5) 按远端细胞数分箱的 `R-large / R-small`；(6) 1 步残差偏差随 $\beta \cdot \Delta t$ 变化曲线。

| 步骤 | 执行内容 | 验收标准 / 停机条件 | 模型 · 强度 |
|---|---|---|---|
| **1.1 规格冻结** | 编写 `design/D_UA_STAGE1.md`（恒等式、异常边界、均值份额与中位数、T2 分层与 $B_h$、R2 占比定义）。 | 独立审阅通过并锁 SHA-256。 | 设计：Opus 5.6 · high<br>审计：Opus 5.6 · high（另一代理） |
| **1.2 编码与测试** | 编写 `R/l2d_gap_*.R`、`R/kn_ua_axis1_profile.R` 及 `R/tests/test_l2d_gap.R`（满地图恒等测试、残差 $\le 10^{-12}$ 测试）。 | 单测全过；独立代码与隔离审计通过。 | 实现：Sonnet 5.6 · high<br>审计：Opus 5.6 · high |
| **1.3 80 套试点校验** | 在 RED 跑 80 套校验复现已存 `T, N, K0` 按位一致并核算单价。 | 复现失败或缺失 $> 5\%$ 即停机。 | 运行：Haiku 5.5 · low |
| **1.4 全量数组运行** | 运行阶段 1 全量 `L2d-GAP` 成员 + 360 套 `N-g0/N-map-g0` + 轴 I 归因。 | 失败率 $\le 5\%$；`sacct` 登记，超估 `1.5×` 停机。 | 运行：Sonnet 5.6 · low |
| **1.5 独立复算与报告** | 独立脚本重算全部份额、中位数、$B_h$、T2 分层与 `dropped` 起点质量占比；撰写阶段 1 报告。 | 双套脚本一致至 $10^{-12}$。 | 复算：Sonnet 5.6 · medium<br>报告：Opus 5.6 · high |
| **1.6 门控 `G-UA-1`** | 汇总轴 I/轴 II 缺口占比及 `P0 \ R_d` 中 `dropped` 起点质量中位占比（是否 $\ge 10\%$）。 | **停机交 Tao 审阅**。 | Main (Opus 5.6 · high) → Tao |

---

### 3.3 并行前导诊断（`< 10` CPU-h，与阶段 1 并行，零 TMB 修改）

| 步骤 | 执行内容 | 验收标准 / 停机条件 | 模型 · 强度 |
|---|---|---|---|
| **P-M5.0（2D 局部偏斜可行性）** | 在 O-L1d 冻结 12 套 pilot 上用 `objective$env$f(full_par, order = 0L)` 实测：(a) 千维全局 PSIS 的 $\hat{k}$ 退化率；(b) **2D 局部条件 Gauss–Hermite 求积（`M5-cond`）**——保持联合模式处稀疏精度矩阵的条件高斯块映射，仅对 $y_{0,i} + y_{1,i} \le 2$ 或 `flat_direction` 节点在局部 $(\zeta_i, g_i)$ 上做 $5 \times 5$（敏测 $7 \times 7$）求积。 | 单套耗时 $\le 0.5\times$ 原拟合且数值稳定、显著改善稀疏节点平方误差与覆盖率，方有资格在 `G-UA-2B` 申请入阶段 3。 | 设计：Opus 5.6 · high<br>实现：Sonnet 5.6 · high<br>运行：Haiku 5.5 · low |
| **P-M6.1（一阶模型适用范围判据，R5）** | **永久删除 M6.2 与 `build/ua_substep/`**。在 `r1, lit1, lit2, lit3, lit4` × `dt = 11, 26, 70` 天网格上，对比 [../src/sparse_joint_model.h](../src/sparse_joint_model.h#L9-L11) 一阶前向与含 2 步缓冲壳的精确多子步递推，输出：(a) 第二时间点细胞落于拟合域外的期望占比；(b) 一阶适应度偏差 $> 5\%$ 的 `(rate, interval)` 适用范围表。 | 产出适用范围表直接归入 `D_UA_TRACK0.md` 与用户文档，**不触发新动力学核开发**。 | 规格：Opus 5.6 · high<br>实现：Sonnet 5.6 · high<br>复算：Sonnet 5.6 · medium |
| **P-M4（`D_UA_INIT0.md` 数学笔记，R6）** | 撰写 `design/D_UA_INIT0.md` 并独立数学审计，严格包含三组候选（仅作用于 `y0 == 0 & y1 > 0` 崛起克隆，绝不改动 `y0 > 0` 状态）：<br>• **`M4a(i)`**：纯 R 层恢复与未见核型一致的先验 `log(depth[1]) + initial_frequency[[1]]`，**沿用现有 `sd = initial_frequency[[2]] = 3`**（不新增 3.5）；<br>• **`M4a(ii)`**：纯 R 层施加**与深度无关**的泊松零观测上限 $\min(\log(y_1 N_0/N_1),\, \log 3)$（基于 $P(y_0=0\mid\lambda)=e^{-\lambda}$ 的 95% 上界与 `PLAN_Ver6.md:230-231` 的 99% 分位 `< 3.1`）；<br>• **`M4b`（切断外供）**与 **`M4c`（允许 `y0 > 0` 相邻 major 向 `y0 = 0` major 供血）**：给出 `M4c` 零新增 `(zeta, g)` Hessian 非零元的严格证明，**并重点解决原 `balance` 长 `history` 公式对有利驱动 $d_j > d_p$ 呈 $+(d_j - d_p)h$ 指数反噬的数学问题**（构造短涌现窗口或对 $(d_j - d_p)_+$ 截断的安全供给公式）。 | 独立数学评审 `PASS`，留待 `G-UA-2B` 决定是否进入隔离构建。 | 数学：Opus 5.6 · high<br>审计：Opus 5.6 · high（另一代理） |

---

### 3.4 阶段 2A（2A-1 → 门控 `G-UA-2A1` → 2A-2）：预测端改造与匹配参照验证

#### 关键技术规格（冻结于 `design/D_UA_STAGE2A.md`）

1. **回归重拟包 `R/kn_ua_fit.R`**：同种子同输入重跑 `karst::fit_sparse_joint()`，强检原 `R_d` 上 `map$mean` 与已存 `K0` 同架构按位一致（跨架构 $\le 10^{-8}$）；外流除数加保护 $v_i = \max(2 P_{ii} - 1,\, 0.05)$（触发计入日志）。在用户可见支撑 $M_{\text{ext}} = R_d \cup P_0$（**100% 必然落入 `U`，绝不读 `U`**）上同时导出：
   - 点估计：`mean_model`（`n0 = NULL, nb = NULL`，**一致性默认，T3**）与 `mean_g0`（`n0 = 5e4, nb = 2e6`，对照）；
   - 双套 $M = 50$ 组（25 对对称镜像）联合后验抽样：`draws_model`（不加 `extra` 校准膨胀项）与 `draws_cal`（标准 `as_alfak()` 含 `extra` 项）；
   - `sd_model_x0`（由 `draws_model` 相对同列起点加权均值 $\bar{f}_0^{(m)}$ 算出的纯模型后验标准差）。
2. **因子 F1（含 `F1c`，R2）**：
   - `F1a (K-filled)`：$R_d \cup P_0$，对 $P_0 \setminus R_d$ 赋常数 $\bar{f}_{K,0}$；
   - `F1b (K-start-pred)`：$R_d \cup P_0$，全部用现版 `predict.karst_sparse_joint_fit()` 赋值；
   - **`F1c (dropped 用 trend_centered)`**：当阶段 1 测得 $P_0 \setminus R_d$ 中 `dropped` 起点质量中位占比 $\ge 10\%$ 时默认进入 2A-1（否则留阶段 3）。纯预测端 R 函数（零重拟、零 TMB，开关关闭与 `F1b` 按位一致）：对 `fit$dropped` 仅取剂量+曲率线性预测 $\eta_{\text{dc}}(k) = \sum_c \hat\beta_{1,c}(k_c - \bar{x}_c) + \sum_c \hat\beta_{2,c}(k_c - \bar{x}_c)^2$ 并中心化至 `observed_level`：
     $$\hat{g}_i^{\text{C1}} = \texttt{observed\_level} + \Bigl(\eta_{\text{dc}}(k_i) - \bar{\eta}_{\text{dc},\text{dropped}}\Bigr)$$
     （`|fit$dropped| <= 1` 时退回 `observed_level`）。
3. **因子 F4（T3）**：因 `kn_e2_fit.R` 使用默认 `birth_rate = 1`，而 `mean_g0` 随训练间隔 `11 / 26 / 70` 天人为跳变 6.4 倍，故固定 **`mean_model` 为一致性默认，`mean_g0` 作对照**，按训练间隔分层汇报，不按试点 `LS` 择优。
4. **从头实现的批量确定性期望传播器 `src/kn_ua_det.cpp`（R8-3）**：不参考允许目录外任何文件，按离散步条件期望 $b_i(n) = \mathbb{E}[\min(\mathrm{Poisson}(n a_i), n)]$（分数细胞线性插值；另附闭合灵敏度 $x_i\min(a_i, 1)$）、逐拷贝独立错配核（枚举至 $m_{\max}$ 误差并报告余项上界，永不重归一化越界质量）、单数据集**建核一次跨 `M` 组抽样复用**、`KE2$abm` 参数（`2e5 / 2e7 / dt=0.1 / cull=0.01`）实现；单元测试强制与 `alfakR::predict_evo`（`f93b2d2`）核对一步期望、零体拷贝规则及初始取整。
5. **因子 F2（R1 三分母与停机规则）**：
   - 统一在 `relative_fitness` 尺度（或除以 `v_i` 后统一到地图尺度）计算 $\delta_i$ 与四种分母核验单：
     1. **`s_model`**：纯模型后验 `sd_model_x0`；
     2. **`s_floor`**：$\sqrt{s_{\text{model}}^2 + \bigl(\texttt{floor} \cdot \texttt{birth\_rate} \cdot (1 + \texttt{shell}) / v_i\bigr)^2}$，取包内现值 `floor = 0.009`（[../R/sparse-joint.R](../R/sparse-joint.R#L362)）；
     3. **`s_scaled`**：基于包覆盖率说明（`../R/sparse-joint.R:341-342`）的正态近似缩放（已观测 `1.7 × s_model`、未观测 `2.9 × s_model`，无效应上界）；
     4. **`s_cal`**：含 `deficit = 0.6 / 1.1` 的校准 `sd`（仅进核验单实证上界行为，不盲跑传播）。
   - **R1 `z` 核验单停机/改名规则（事前冻结）**：
     - 总体停机检查按**起点质量 $x_0$ 加权**；分层检查（major、已观测 minor、域内未观测邻域、域外节点）中，**已观测层同时报起点质量加权与等权节点占比，未观测层报等权节点占比**（避免未观测层 `0/0`）；
     - 某分母下若总体起点质量 $\ge 95\%$ 落入 $w \ge 0.9$ → 记为“无作用”，该分母 F2 不跑传播；
     - 某层 $\ge 95\%$ 节点落入 $w = 0$ → 记为等价“该层置中性”，以该名义单列无 `z` 臂。
     - 若所有有效分母均“无作用”或退化为按层开关 → 触发停机向 Tao 汇报（届时再裁定是否考虑 T4 替代方案，参见注记：[../R/sparse-joint-own.R](../R/sparse-joint-own.R#L265-L303) 仅覆盖约 ~9 个已观测域内节点且无内置 SE）。
   - 权重：`F2-JS`（$w_i = \max(0, 1 - c/z_i^2)$，$c = 2$，敏测 $c = 1, 4$）与 `F2-Tier`（已观测 $c = 2$；未观测 $c = 4$ 且负偏移下界 $\tilde{\delta}_i \ge -\max(2 s_i, 0.05)$）；F2 收缩后的全部 `truth$nodes` 必须通过正文 **`RMSE_d0 / d1 / d2 <= 1.02`** 护栏。
6. **因子 F3 与同口径参照（R3）**：
   - `2A-1` 补齐 360 套 **`K0-DET1`、`N-DET`、`T-DET`**；
   - `2A-2` 先在便宜的 `DET` 上测 `DET-20-model`、`DET-20-cal` 与 `F2 + DET-20`（另抽 60 套核验 $M = 50$ 与 $M = 20$ 差 $\le 0.005$）；
   - **条件触发 `ABM-20` 及其 20 粒参照**：仅当 `DET-20` 相对 `DET-1` 在至少一个主集（`pool3` 或 `stage C`）为 `better` 且另一集无 `worse/behind` 时，才在 `pool3 + stage C` 的 **300 套**（或 360 套，见 `Q3`）上复用已存 5 粒 + 补 15 粒运行 **`K0-ABM20pt`、`N-ABM20`、`T-ABM20`**（约 650–770 CPU-h）及对应 `ABM-20` 候选臂。
7. **2A 胜出配置选择规则（事前冻结，R3 + T3 统一）**：
   - `F4 (mean_model)` 固定为一致性默认；按顺序 **`F1 → F2 → F3`** 逐因子阶梯检验；
   - 每增加一个因子，新配置须满足全部 §2.4 护栏（含 F2 节点 `RMSE <= 1.02`），且在同引擎同重复数参照下，相对未加该因子的配置在 `pool3`（8 基）与 `stage C`（6 基）上**均无 `worse / behind`**、且**至少一集为 `better` 并另一集至少为 `ahead`（95% 区间 $> 0$）**；同分取因子更少者；
   - 最多锁定 **2 个冻结配置**（1 个 DET 配置 + 1 个原生 ABM 配置，或择一）晋级 2B。

#### 阶段 2A 逐步执行与模型分工表

| 步骤 | 执行内容 | 验收标准 / 停机条件 | 模型 · 强度 |
|---|---|---|---|
| **2A.1 规格冻结** | 编写 `design/D_UA_STAGE2A.md`（F1a/F1b/F1c、F2 四分母与 R1 停机阈值、`kn_ua_det.cpp` 数学规格、F3 条件触发、胜出规则、T2 分层与 $B_h$）。 | 独立审阅通过并锁 SHA-256。 | 设计：Opus 5.6 · high<br>审计：Opus 5.6 · high（另一代理） |
| **2A.2 编码与单测** | 串行编写 `R/kn_ua_fit.R`、`R/kn_ua_f1c.R`、`R/kn_ua_shrink.R`、`src/kn_ua_det.cpp`、`R/kn_ua_propagate.R` 及 `R/tests/test_kn_ua_*.R`（含 `F1c` 关闭按位恒等、`kn_ua_det` 一步期望与 `predict_evo` 对齐、外流除数下界测试）。 | 全部单测通过；独立代码与隔离审计 `PASS`。 | 实现：Sonnet 5.6 · high<br>审计：Opus 5.6 · high |
| **2A.3 40 套计时批** | 在 RED 跑 40 套盲态计时批，实测 `mean_model` 下 5-seed ABM、`DET-1 / DET-20` 及 `ua_bundle` 导出单价。 | 重估 2A-1 与 2A-2 预算；超上限即停机报 Tao。 | 运行：Haiku 5.5 · low |
| **2A.4 阶段 2A-1 主跑** | 360 套试点跑 `ua_bundle` 重拟（强制回归校验）+ `F1a / F1b / F1c × (mean_model, mean_g0)` 的 5-seed ABM 与 DET-1 + `K0-DET1 / N-DET / T-DET` + `stage C` 试点 `N` 补齐 + **R1 `z` 核验单**。 | 回归按位一致；失败率 $\le 5\%$；生成 R1 核验单、$B_h$ 与 T2 分层表。 | 运行：Sonnet 5.6 · low<br>核验单：Haiku 5.5 · low<br>复算：Sonnet 5.6 · medium |
| **2A.5 门控 `G-UA-2A1`** | 主会话汇报 2A-1 无参因子结果（`F1c + F4` 后 `K − N` 剩余缺口、$B_h$ 变化）与 R1 核验单是否触发停机/改名规则。 | **停机交 Tao 放行 2A-2**（若 R1 触发全无效，由 Tao 裁定是否跳过 F2 或讨论 T4）。 | Main (Opus 5.6 · high) → Tao |
| **2A.6 阶段 2A-2（DET 收缩/积分 + Default/Track 0）** | 仅对 R1 有效分母跑 `F2`（含节点 `RMSE <= 1.02` 检查）与 `F3-DET20`（`model / cal`）；同步跑 360 套 default arm（`K0-def`, `balance_level="free"`, `initial_state="free"` 的轴 I + 轴 II 对比）。 | 独立复算一致至 $10^{-12}$；核查是否触发 `ABM-20` 条件。 | 运行：Sonnet 5.6 · low<br>复算：Sonnet 5.6 · medium |
| **2A.7 条件触发 `ABM-20` 与 20 粒参照** | **仅当 `DET-20` 相对 `DET-1` 过触发门槛时运行**：在 300 套（或 360 套）补跑 `K0-ABM20pt / N-ABM20 / T-ABM20` 与胜出 `ABM-20` 臂。 | 同引擎同重复数对比完整；`sacct` 登记。 | 运行：Sonnet 5.6 · low<br>复算：Sonnet 5.6 · medium |
| **2A.8 阶段 2A 报告与门控 `G-UA-2A2`** | 按冻结的 `F1 → F2 → F3` 选择规则锁定至多 2 个配置，撰写报告（含 T2 分层与 $B_h$）。 | **停机交 Tao 放行阶段 2B**。 | 报告：Opus 5.6 · high<br>复核：Sonnet 5.6 · medium |

---

### 3.5 阶段 2B（全量独立留出基景观验证，过 `G-UA-2A2` 后放行）

- **主确证开发读数（完全未参与 2A 筛查的留出基景观）**：`pool3` 留出 **15 基**（`5+5+5`）+ `stage C` 留出 **9 旧基**（`3+6`；若 `Amendment 4` 阶段 3 完成则为 **19 基**）；全开发集与分立无驱动 `bg-G`（9 基）/ `bg-MG`（12 基）并列于旁，oracle 与 default 双臂，同口径对比 `K0`、`N`、`T` 与 `A*`（alfak）。
- 步骤同 2A 规范：任务表审计（Opus 5.6 · high）→ 批量运行（Sonnet 5.6 · low）→ 独立脚本复算至 $10^{-12}$（Sonnet 5.6 · medium）→ 报告与门控 **`G-UA-2B`**（Opus 5.6 · high → Tao）。

---

### 3.6 阶段 3：两时间点纯计数景观模型升级（过 `G-UA-2B` 后逐模块放行）

本阶段**已永久移除 M6.2 与 M7（M7a/M7b）**，保留 5 个严格聚焦两时间点纯计数的模块，全部接入阶段 2 冻结预测层做双轴（轴 I + 轴 II）360 套试点评估，过线者合入 `Step 3-Stack` 留一消融：

| 模块 | 靶向问题与提升轴 | 实现与门控要点 | 模型 · 强度 |
|---|---|---|---|
| **M1（域外趋势恢复）** | `fit$dropped` 常数压平 → 域外方向与平滑 RMSE（若 `F1c` 已在 2A-1 胜出，此处完成包内 `predict.karst_sparse_joint_fit(dropped_mode = ...)` 与协方差抽样整合） | 隔离构建 `build/ua_p2/`，默认 `"level"` 按位恒等；按本目录模拟自评，不引外部结论。 | 实现：Sonnet 5.6 · high<br>审计：Opus 5.6 · high |
| **M2（L2d 解耦趋势 + 分染色体 `beta`）** | 对侧错低（`0.147 vs 0.029`）与染色体长度偏差 → 邻域方向与无偏性 | 直接复用 `lib_l2d_form3`（`U2` / `A4` 胜出形式）与 `kn_l2d_rate.patch`，接入阶段 2 冻结预测层测真实双轴增益。 | 集成：Sonnet 5.6 · high<br>审计：Opus 5.6 · high |
| **M3（O-L1e 对数凹双曲残差先验）** | 高斯 `σ4` 压扁大步至 `0.33` → 大步数值恢复 `R-large` | 严格服从 [PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md) 门控；过线后接入阶段 2 预测层测互补增益。 | 集成：Sonnet 5.6 · high<br>审计：Opus 5.6 · high |
| **M4（`INIT-0` 新崛起 major）** | `y0 = 0` 新崛起 major 适应度低估（`B7b` 天花板 `+0.322/+0.137`） | 依据已审 `D_UA_INIT0.md` 实施 `M4a(i)`（沿用 `sd = 3`）、`M4a(ii)`（`log 3` 上限）、`M4b`（切断外供）与防反噬 `M4c`（被供血）；要求 `bg-G`/`bg-MG` RMSE 增幅 $\le 1\%$，并测 `M4 + M3` 联合减害。 | 实现：Opus 5.6 · xhigh / Sonnet 5.6 · high<br>审计：Opus 5.6 · high |
| **M5（`M5-cond` 2D 局部偏斜修正）** | 稀疏低计数节点 MAP 偏置与 Laplace 区间窄 | **仅在 `P-M5.0` 过线后启动**；在 360 套试点评估稀疏节点 RMSE、覆盖率与重采样后 `LS`。 | 实现：Sonnet 5.6 · high<br>审计：Opus 5.6 · high |
| **Step 3-Stack** | 过线模块全组合留一消融（Leave-One-Module-Out） | 在留出 15 + 9/19 基景观与全开发集双轴评判，剔除零净增量模块；独立复算至 $10^{-12}$ → 门控 **`G-UA-3`**。 | 复算：Sonnet 5.6 · medium<br>报告/终审：Opus 5.6 · high |

---

### 3.7 阶段 4：独立终审与确认收口（仅在 `G-UA-3` 审批后启动）

1. 独立终审代理核查全链路隔离日志、代码哈希、缺失率与预注册规则零偏移；
2. 向 Tao 提交两份独立审批草案：(a) 唯一冻结栈 `KARST-Next` 在未拆封 `karst_next` confirmation split 上的一次性确证评估协议；(b) 100% 向后兼容的生产包升级 PR 规格。

---

## 4. 明确排除或已关闭的路线（Not Pursued / Closed）

- **已关闭路线**：从两时间点计数反估 `beta` 或噪声项（[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L293)）；反向推算起点下界（Package S，同文件 L294）；非对数凹重尾残差先验（Student-t / 混合 / Horseshoe，O-L1d 出现多峰竞争）；局部邻域残差尺度（L3）；固定 `ρ = 1` 的父子中心化（L4 — **已关闭，但不构成该家族无潜力的证据**，[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md#L873)）；激进染色体筛查（`K0c`）；两步拟合域（`E2`）。
- **数学证明不可行而移除**：**M6.2**（保稀疏图条件下二分图奇偶性决定无任何二步路径落于既有边，且高 `beta` 下无小参数逐阶展开）；千维潜空间全局联合重要性抽样。
- **不在本轮范围（Not Pursued in This Round）**：全局标量收缩 `S(s)` 与预测后线性混合 `W`；外部生物学特征协变量（M7a）；多时间点与合批队列交互优化（M7b）；一切真实数据分析。

---

## 5. 本方案固定常数与台账登记表（R8-6）

| 常数 / 阈值 | 数值 | 性质与来源 |
|---|---|---|
| 校准误差地板 `floor`（用于 `s_floor`） | `0.009` | 包内现值（`../R/sparse-joint.R:362`） |
| 覆盖率缩放因子（用于 `s_scaled`） | 已观测 `1.7`；未观测 `2.9` | 数学推导（由 `../R/sparse-joint.R:341-342` 覆盖率 3/4 与 1/2 正态近似得出） |
| 外流除数安全下界 `divisor_floor` | `0.05` | 工程判定（防高 `beta` 高倍体 $2P_{ii}-1 \le 0$ 除零，触发即记日志） |
| `F2-JS` 收缩常数 `c` | 主设 `2`（敏测 `1, 4`）；`F2-Tier` 未观测 `4` | 判定值（对应 AIC / 经验贝叶斯阈值量级） |
| `F2-Tier` 未观测负偏移下界 | `max(2·s_i, 0.05)` | 判定值（防未观测克隆被过度压死） |
| R1 `z` 核验单停机 / 改名阈值 | 起点质量 `95%` 落于 `w >= 0.9`（无作用）；单层 `95%` 节点 `w = 0`（置中性） | 判定值（冻结于 `r3`，见 Q5） |
| R2 `F1c` 进入 2A-1 门槛 | `P0 \ R_d` 中 `dropped` 起点质量中位占比 `10%` | 判定值（冻结于 `r3`，见 Q5） |
| 联合后验抽样数 `M` | 导出 `50`（25 对）；主传播 `20`（10 对）；60 套核验 `50 vs 20` 容差 `0.005` | 判定值 |
| `M4a(i)` 先验标准差与 `M4a(ii)` 上限 | `sd = 3`（包内 `initial_frequency[[2]]`）；上限 `log 3` | 包内现值（`../R/sparse-joint.R:1001`）与泊松零观测 95% 数学上界 |
| F2 节点 `RMSE` 护栏 | `<= 1.02`（相对 `K0`） | 沿用研究既有 N-d 容差（`PLAN_Ver6.md` §8.4） |
| 实用边际与缺失门槛 | 边际 `0.10 · Γ̂`；缺失率 `<= 5%` | 沿用 `PLAN_L2d_AMENDMENT_4_r4.md` §2.1 & §2.6 |

---

## 6. 核实后的算力预算与硬停机规则

### 6.1 分层算力预算（基于 `L2D_hpc_actual` 实测单价；每阶段先跑 40 套计时批重估）

| 阶段 | 工作内容 | 预计 CPU-hours | 上限预算 | 放行节点 |
|---|---|---:|---:|---|
| **阶段 0** | 守卫核验、台账盘点、分层 360 套试点与双交叉表 | `< 2` | `5` | 本次审批放行 |
| **阶段 1** | `PLAN_L2d_GAP` 4 成员 + `stage C` 所需 `N` 补齐 + 360 套 `N-g0/N-map-g0` + 轴 I 归因 | `1,800 – 2,200` | `3,800` | 本次审批放行 |
| **前导诊断** | `P-M5.0`（12 套 2D 求积）+ `P-M6.1`（适用范围表）+ `D_UA_INIT0.md` | `< 10` | `20` | 本次审批放行 |
| **阶段 2A-1** | 40 套计时批 + 360 套重拟 + `F1a/F1b/F1c × F4`（5-seed ABM & DET-1）+ `K0/N/T-DET` + R1 `z` 核验 | `250 – 450` | `700` | 本次审批放行 |
| **阶段 2A-2（不含 ABM-20）** | 360 套 `F2 + DET-20`（各有效分母）+ default 臂与 Track 0 对照 | `120 – 250` | `400` | 门控 `G-UA-2A1` 放行 |
| **阶段 2A-2（条件触发 ABM-20）** | **仅当 `DET-20` 显著胜 `DET-1` 时触发**：300 套（或 360 套）`K0/N/T-ABM20`（+15 粒，实测 `650–770`）+ 胜出 `ABM-20` 臂（`~250–400`） | `900 – 1,170` | `1,600` | `DET-20` 过线 + Tao 确认 |
| **阶段 2B** | 冻结配置在留出 15+9/19 独立基景观与全开发集双臂评估 | DET: `350 – 650`<br>ABM-20: `2,200 – 3,200` | DET: `1,000`<br>ABM-20: `4,500` | 门控 `G-UA-2A2` 放行 |
| **阶段 3** | M1–M5 过门控模块 360 套试点及 Step 3-Stack | `150 – 350` / 试点模块 | 门控逐项核定 | 门控 `G-UA-2B` 放行 |

### 6.2 硬停机规则（Standing Stops）

1. 任何 `kn_boot_guard` 或 `kn_split_guard` 拒绝读取，或出现任何非 `development` 路径 / 真实数据路径；
2. 任何回归或单元测试失败（已存 `T/N/K0` 复现差异、重拟 `K0` 偏离 `map$mean`、`F1c` 关闭未按位恒等、阶段 1 分解残差 $> 10^{-12}$）；
3. 任一数组任务失败率 $> 5\%$，或单条参考线异常失败；
4. R1 `z` 核验单触发全部分母“无作用”或全退化为按层开关；
5. 计时批重估预算超上表上限，或运行中 25% 进度 / 结束时 `sacct` 超登记估算 **1.5 倍**；
6. Mac 可用磁盘 `< 300 MiB`；
7. 需修改任何已冻结定义、常数、划分表或判定规则；
8. 到达门控 `G-UA-1`、`G-UA-2A1`、`G-UA-2A2`、`G-UA-2B`、`G-UA-3`。

---

## 7. 待 Tao 审批与裁定项（直接批准则按默认项启动）

| 编号 | 裁定问题 | 推荐默认项 | 备选项 |
|---|---|---|---|
| **Q1** | 阶段 1 中 `N-g0 / N-map-g0`（分裂率尺度剥离）的运行范围？ | **仅在 360 套共享试点上同分母运行**（+~120 CPU-h） | 全量 3,300 套均跑；或不跑 |
| **Q2** | `stage C` 上阶段 1 / 2A 所需的 `N` 与 `default` 臂记录来源？ | **优先复用 `Amendment 4` 已产出记录，未产出行由本方案在旧 15 基自给补齐** | 等待 `Amendment 4` 阶段 2 全完成后再跑 `stage C` |
| **Q3** | `ABM-20` 及其 20 粒参照（`K0-ABM20pt / N-ABM20 / T-ABM20`，实测约 650–770 CPU-h）的触发策略？ | **条件触发且限 300 套（`pool3 + stage C`）**：仅当 2A-2 中便宜的 `DET-20` 相对 `DET-1` 过门槛时才跑 | 无条件在全部 360 套上跑；或不跑 `ABM-20`（仅用 `DET`） |
| **Q4** | 是否同意本轮彻底移除 M7（M7a + M7b）与 M6.2，并将确定性传播器按数学从头实现（不复制外部目录文件）？ | **全部同意**（严格聚焦两时间点纯计数且零跨目录隔离风险） | 保留某一项另行单列 |
| **Q5** | R1（`95% / 0.9`）与 R2（`10%`）冻结阈值，以及 T4（两阶段经验贝叶斯）是否暂缓至看完 R1 核验单再定？ | **照表冻结阈值；T4 暂不动，待 R1 核验单出结果后再由 Tao 裁定** | 调整具体阈值或直接放弃 T4 |
