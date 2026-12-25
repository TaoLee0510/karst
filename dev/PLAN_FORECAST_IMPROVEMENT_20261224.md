# KARST 综合精度提升总方案：景观估计精度（数值 & 方向）与前向预测精度

- **编制日期**：2026-12-25（由 2026-12-24 预测提升草案整合扩展为双轴总方案）
- **状态**：**草案，待 Tao 审批。尚未启动任何步骤、未提交作业、未修改生产包。**
- **文件位置**：`dev/PLAN_FORECAST_IMPROVEMENT_20261224.md`
- **放行范围**：批准本方案**默认仅放行阶段 0、阶段 1、阶段 2A（预测端消融试跑）以及阶段 3 中零重算/轻算力的前导诊断（M5 抽样验证与 M6.1 截断误差检查）**；阶段 2B（全量预测验证）、阶段 3 主体实现（M1–M7 隔离构建与数组）及阶段 4（确认集评估与包合入）均须在对应门控由 Tao 审批后逐项放行。

---

## 0. 设计思想、基线事实与固定红线

### 0.1 为什么要把“景观精度”与“预测精度”放在同一方案内统筹

KARST 的完整推断-预测链条包含两类相互耦合、但瓶颈与误差形态不同的目标：

1. **轴 I — 景观自身估计精度（Landscape Fidelity，不依赖前向传播器）**：
   - **数值精度（Numerical Accuracy）**：分距离相对适应度 `RMSE`（d0 / d1 / d2）、大步效应恢复斜率 `R-large`、小步噪声比 `R-small`、无偏性与 95% 后验区间校准覆盖率。
   - **方向精度（Directional Accuracy）**：全局及分层 `Spearman` 秩相关（含域外已观测核型 `fit$dropped`）、单步邻边符号准确率、未观测对侧错低率、大步识别 `AUC / Precision / Recall`。
2. **轴 II — 前向群体分布预测精度（Forecast Fidelity，11 / 26 / 70 天外推）**：
   - 主指标：真实群体上的逐细胞对数评分 `log_score`（`LS`，`eps = 0.01`，对比默认 `K0`、中性 `N`、真值 `T` 与 alfak 最优构建 `A*`）；
   - 非退化约束指标：`fig2d`（移动距离 Spearman $\rho$）、`W1`、逐 major 频率 MAE、major 总质量误差、`start_share` 与 `coverage`。

**必须统一统筹的根本原因**：
- 只在预测层做激进收缩，可能拉高 `LS` 却摧毁 `R-large` 与 `fig2d`（退化成中性）；
- 只在拟合层放宽残差先验（如 `O-L1b`），虽可拉高 `R-large`，却使背景 `RMSE` 暴涨 `+29% ~ +42%`，在指数前向传播中直接炸穿 `LS`；
- 在同一套开发集分母上同时评测轴 I 与轴 II，既能避免“拆东墙补西墙”，又能一次拟合双轴计分，大幅节省算力与基础设施成本。

### 0.2 已证实的双轴基线事实（全部来自 `dev/` 既有报告与源码）

| 维度 | 基线事实与观测数值 | 依据 |
|---|---|---|
| **预测层 `K − N` 与 `T − K`** | `karst_next` 默认臂（`beta = 5e-5`）12 组 `K − N` 全负（`−0.05 ~ −0.65 nat/cell`），但 Fig. 2d 全胜 `N` 且全胜 alfak；oracle 臂 `K − N` 为 `−0.28`（own `pool3`）至 `−0.42 ~ −0.66`（coupled `stage C`）；`T − K` 为 `1.25`（own）与 `0.61 ~ 1.44`（coupled） | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md)、[PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) |
| **预测支撑截断（Reach）** | `as_alfak(minobs = 10)` 仅导出 `R_d`，导致 `karst_next` 耦合景观丢失 **28%–57%** 起始细胞（仅保留 43%–72%，而 `N` 与 `T` 为 100%） | [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md)、[kn_e2_forecast.R](karst_next_20261205_1433/R/kn_e2_forecast.R) |
| **绝对分裂率尺度差（Scale）** | `as_alfak(n0 = 5e4, nb = 2e6)` 将 KARST 均率锚定在 `log(40)/dt_train`，而 `ref_neutral` 使用真实起点加权均率 `f0` | [alfak-compat.R](../R/alfak-compat.R)、[kn_e2_forecast.R](karst_next_20261205_1433/R/kn_e2_forecast.R) |
| **景观数值误差结构** | 小步相对零预测误差比 **1.225**（无驱动 7–14 天达 `1.56`）；大步仅恢复 **0.33**（双端有数据 `0.42`）；`y0 = 0, y1 > 0` 新崛起 major 初态先验居中于 `log(y1 * N0 / N1)`（约 5–10 细胞 vs 真实中位 `0.04`），替换为真初态 `B7b` 可提升 major 恢复 **+0.322 / +0.137** | [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md)、[PLAN_Ver4.md](beyond_prior_20261205_0433/PLAN_Ver4.md)、[sparse-joint.R](../R/sparse-joint.R) |
| **景观方向与结构瓶颈** | 97.66% 域内状态零观测，未观测端 T4 恢复斜率 $\approx 0$；默认 `U0` 增减耦合（实测斜率 `−0.700`）使事件邻域对侧错低率 `14.7%` vs `2.9%`；`fit$dropped` 域外已观测核型全被压成单一常数 `observed_level`；高 `beta`/噪声下固定 `balance` 可把 1 步邻域排序压至 `0.17–0.48`（低于随机） | [PLAN_L2d.md](karst_next_20261205_1433/PLAN_L2d.md)、[PLAN_L2d_AMENDMENT_1_r2.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_1_r2.md)、[validation/sparse_joint/README.md](../validation/sparse_joint/README.md) |
| **Laplace 近似与前向截断** | 16.8% 已存模式存在近平坦方向（最小特征值 `1e-8–1e-6`），Laplace SD 相对 MCMC 低估约 25%，稀疏泊松后验下 MAP 偏离后验均值；前向方程对突变通量 $M$ 仅保留一阶微扰 | [multimode/PLAN.md](multimode_20261204_1520/PLAN.md)、[sparse_joint_model.h](../src/sparse_joint_model.h) |
| **Salehi 真实数据基线** | 在已覆盖 100% 起点的 `E_AC` 上，原生两点 `K − N = −1.420 nat/cell`；逐 major MAE `0.0368` vs `0.0534`（K 胜），但 major 总质量误差 `0.161` vs `0.140`（K 负）；全局缩放 `S(s)` 6/6 折选 `s = 0`；多时间点 `anchored` 较首末两点 **+0.507 nat/cell** | [PLAN_TWO_TIMEPOINT_RELIABILITY](PLAN_TWO_TIMEPOINT_RELIABILITY_CLAUDE_20261122.md)、[PLAN_P1_FIXED_LANDSCAPE_PROPAGATION](PLAN_P1_FIXED_LANDSCAPE_PROPAGATION_CLAUDE_20261123.md) |
| **现有存储工程约束** | `kn_run2_task.R` 默认 `state = NULL`，且 `kn_e2_fit.R` 仅保留 `map` 的 `k, mean, in_domain`，**未保存** `fit`、`sd` 与 `landscape_posterior_samples` | [kn_run2_task.R](karst_next_20261205_1433/R/kn_run2_task.R)、[kn_e2_fit.R](karst_next_20261205_1433/R/kn_e2_fit.R) |

### 0.3 红线、隔离与治理纪律（全程强制生效）

- **生产包只读**：不改 `R/`、`src/`、`NAMESPACE`、`DESCRIPTION`；不 commit、不 push；所有新实现位于独立研究目录或隔离构建（`build/fi_*`）。
- **严格数据隔离**：
  - 所有模拟实验仅读 `karst_next` **开发集（development split）**；一切含 `split` 列的表必须通过 `R/kn_split_guard.R` 读取，并遵守 `kn_boot_guard.R` → 加载包/源码 → 二次 `kn_guard_install()` → `kn_split_guard_start()` 的启动次序；上线前必须经过独立代码与隔离审计。
  - **严禁触碰**封存确认集（sealed confirmation split）、Kester 及任何未解封真实数据。
  - 所有候选推断与预测插件必须声明 `needs_truth = FALSE`，严禁读取种群对象、`f0` 或未来目标计数。
- **Add-Only 与可复现**：不覆写任何已有文件或结果；同步 RED 前先 `DRY=1` 校验；所有决定性数字在汇报前须经另一套独立脚本复算一致（误差 $\le 10^{-12}$）。
- **算力与磁盘红线**：重型拟合与预测数组全部跑在 RED（`sbatch`，先计时批再扩量，提交前登记预算、结束后记 `sacct`）；Mac 仅存代码、设计笔记与 `< 20 MB` 汇总表，可用磁盘低于 `300 MiB` 立即停机。
- **与既有支线协同**：阶段 1 直接承接 [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md)；阶段 3 的 M2/M3 严格衔接 [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md)、`M1` 与 [PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md)，不重复建设。

---

## 1. 总体五阶段双轴架构图

```
[阶段 0: 存储盘点、双轴基准锁 & 现有包最佳实践规范 (Track 0)] ──> (G-UA-0)
         │
         ▼
[阶段 1: 双轴缺口精确拆解（零重拟）]
  ├─ 轴 II (预测): 承接 PLAN_L2d_GAP (T-start / T-map / N-map / K-filled) + 轻量 N-g0
  └─ 轴 I  (景观): 基于已存 nodes 预测表的 5 类误差源归因（dropped/U0/t0=0/R-small/高CIN）
         │
         ▼ (G-UA-1: Tao 审阅双轴缺口占比，确认阶段 2 与阶段 3 权重)
[阶段 2A → 2B: 预测端 4 因子改造（不改拟合模型，360 套试点 → 3,300+ 全量）]
  ├─ F1 全起点支撑 (K-filled vs M_ext)          ├─ F3 后验预测平均传播 (ABM-PPP vs DET-PPP)
  ├─ F2 SNR 选择性收缩 (F2-JS / F2-Tier)        ├─ F4 绝对分裂率尺度 (g0 vs birth_rate)
  └─ 同步双轴评估 + 默认臂 balance_level="free" 对照 + 可选 Salehi 41 起点机制复核
         │
         ▼ (G-UA-2A / G-UA-2B: 冻结胜出预测层；检验是否过中性线 & No-Harm)
[阶段 3: 景观模型层系统升级（主攻轴 I 数值/方向精度，同步接入阶段 2 预测层测轴 II）]
  ├─ Tier 1（成熟与主线）
  │   ├─ M1: P2 域外已观测核型趋势恢复 (C1 / T)               [域外方向 + 平滑 RMSE]
  │   ├─ M2: L2d 解耦趋势 (U2/U3/U4) + 分染色体 beta (M1)     [对侧方向反转 + 长度偏差]
  │   ├─ M3: O-L1e 对数凹双曲残差先验 (H-κ / H-a)             [大步数值 R-large]
  │   └─ M4: t0=0 新崛起 major 起始丰度先验 (INIT-0)          [崛起 major 数值恢复]
  ├─ Tier 2（深度机制专题，先过轻量前导诊断门控再决定是否扩量）
  │   ├─ M5: Laplace-IS / PSIS 后验均值与区间校准             [消 MAP 偏置 + 修 SD 低估]
  │   ├─ M6: 高 CIN × 长时距多步分裂前向核（超越一阶微扰 M）  [高 beta 长间隔数值偏差]
  │   └─ M7: 低维外部生物学先验特征 & 低维全局负荷特征        [突破 T4 方向为 0 + ctx 背景]
  └─ Step 3-Stack: 胜出模块组合的 Leave-One-Module-Out 双轴留一消融
         │
         ▼ (G-UA-3: 独立复算 + 最终审计，冻结唯一生产候选栈)
[阶段 4: 封存确认集评估方案 & 生产包升级 PR 规格]  (另行审批后执行)
```

---

## 2. 双轴统一评分口径、统计判定与防退化护栏（事前冻结）

### 2.1 轴 I：景观估计精度指标（完全沿用 D1 `R/kn_measures.R` 及既有扩展定义）

所有拟合在 `nodes` 节点表（以及域外 `fit$dropped` 节点集）上统一评测，按基景观（`base_seed`）聚合后取中位数，做 10,000 次整基景观 bootstrap（复核 200,000 次），确定性种子键 `UA|boot|<stage>|<axis>|...`：

| 子轴 | 指标 | 含义与重点关注子层 |
|---|---|---|
| **数值精度** | `RMSE_d0`, `RMSE_d1`, `RMSE_d2` | 距主要克隆 0、1、2 步处中心化相对适应度 RMSE（报相对 `K0` 的比率，越小越好） |
| **数值精度** | `R-large`（all / both-obs / T4-unobs / `y0=0` major） | 大步边恢复斜率 $\sum \Delta p \Delta r / \sum \Delta r^2$（当前 `0.33`，越接近 1 越好） |
| **数值精度** | `R-small`（及无驱动对照 `RMSE_zero_ratio`） | 小步误差相对预测为 0 之比（当前 `1.225`，短期无驱动 `1.56`，目标压至 $\le 1.00$） |
| **数值校准** | `Cov95` 与 `z_var` | 真实相对适应度落入名义 95% 区间比例与标准化误差方差（检验 Laplace 低估 ~25% 是否改善） |
| **方向精度** | `Spearman_all` / `d0` / `d1` / `d2` / `dropped` | 全节点、分距离及域外已观测核型（`fit$dropped`）上的秩相关 |
| **方向精度** | `Sign_acc_1step` 与 `Opp_wrong_low_rate` | 1 步邻边方向符号准确率，及单侧观测事件处未观测对侧错低率（当前 `14.7%`） |
| **方向精度** | `AUC_large` / `Precision_large` / `Recall_large` | 识别真实大步驱动边的排序与检出能力 |

### 2.2 轴 II：前向预测精度指标（完全沿用 `E1_FORECAST_MEASURES.md` 与 `PLAN_L2d_AMENDMENT_4_r4.md`）

- **主指标**：真实群体逐细胞对数评分 `LS`（`eps = 0.01`，共通支撑 `S_size`，时距 `11 / 26 / 70` 天）。
- **并列约束指标**：`fig2d`（`pred0` vs `base` 的 Spearman $\rho$）、`wasserstein_pred`（`W1`）、`overlap_pred`、逐 major MAE、major 总质量误差、`start_share`、`coverage`、缺失回退 `P` 第二口径。
- **判定词表**：对参考基线 $Y \in \{K_0, A^*\}$，以可获增益 $\Gamma = \mathrm{median}_{\text{base}}(\overline{\mathrm{LS}(T) - \mathrm{LS}(Y)})$ 的 10% 为实用边际 $m = 0.10 \hat{\Gamma}$，沿用 `better / worse / no difference / ahead, size open / behind, size open / not decided / not read`；对中性基线 `N` 报 95% 区间位置 `above / below / not shown to differ`。

### 2.3 双轴硬性防退化护栏（No-Harm & Non-Degeneracy Guardrails）

任何方案要从试点晋级全量，或从阶段 3 进入最终候选栈，必须**同时通过两轴的全部护栏**：

1. **轴 I 无驱动/平坦对照无害（N-d）**：在 `bg-G`、`bg-MG` 上，1 步边相对零的误差比不超过 `K0` 的 `1.02` 倍，误报大步比例增幅 $\le 0.01$；`RMSE_d0/d1/d2` 比率均 $\le 1.02$（预测端收缩类方法预期应显著 $< 1.00$）。
2. **轴 I 拟合健康（N-c）**：收敛失败率不高于 `K0`，`convergence == 1` 比例增幅 $\le 0.05$，中位单次拟合耗时不超过 `K0` 的 `2` 倍（M5 重加权单列推理耗时预算）。
3. **轴 II 非退化性（禁止靠退化为中性刷 `LS`）**：在有驱动主集（`pool3`、`stage C`）上，`fig2d` 必须显著胜过中性 `N`（95% 区间全 $> 0$）且相对 `K0` 降幅 $\le 0.03$；逐 major MAE 不劣于 `K0` 超过 `5%`。
4. **轴 II 覆盖与默认臂安全**：相对 `K0` 有效单元的预测缺失率 $\le 5\%$，全部输出通过 `fm_check_run()`（$\sum q = 1$、支持严格落于 `U` 内）；在不知道真实 `beta` 的 **default arm（`beta = 5e-5`）** 上，不得相对 `K0` 出现 `worse` 或 `behind`。

---

## 3. 各阶段详细执行计划

### 阶段 0：存储盘点、双轴试点冻结与现有包最佳实践基线（Track 0）

**预计耗时**：Mac 分钟级 + RED `< 2` CPU-hours。

| 步骤 | 执行内容 | 验收与产出 |
|---|---|---|
| **0.1 环境与隔离预检** | 核验 `HEAD`、`scripts/kn_static_check.sh`、`R/kn_split_guard_check.R` 与 Mac 磁盘；新建独立工作目录 `dev/accuracy_improve_20261225/`（含 `design/`, `manifest/`, `R/`, `hpc/`, `tests/`），登记本方案 SHA-256。 | 静态检查全过；磁盘 $> 300\text{ MiB}$；零改动既有文件。 |
| **0.2 RED 记录与节点真值盘点** | 写只读盘点脚本（经 `kn_split_guard` + 独立审计），核实 `pool3`（1,502）、`stage C`（2,700）、`bg-G`/`bg-MG`（606）上已存 `K0`、`N`、`T` 记录与 `__nodes.tsv` 完整度；统计 `start_share` 与 $\bar{f}_{K,0}$ vs `f0` 分布，以及 `y0 == 0` 新崛起 major 与 `fit$dropped` 覆盖比例。 | 产出 `manifest/inventory_summary.tsv`；缺失 $> 5\%$ 即停机。 |
| **0.3 冻结 360 套双轴共享试点集** | 按确定性 SHA-256 键（`UA|pilot|<set>|<base_seed>`）整基景观抽样冻结 **360 套试点开发集**：`pool3` 120 套（12 基景观 × 10 套，均衡 `iso/chr/ctx` 与 `lit1/lit2/lit3`）+ `stage C` 180 套（10 基景观 × 5 耦合档 × 有/无事件）+ 无驱动 `bg-G`/`bg-MG` 60 套（10 基景观 × 6 套）；另标记其中高 CIN（`lit3`）与含 `y0 == 0` 崛起 major 的子层。 | 冻结 `manifest/pilot_360.tsv` 及其 SHA-256，全行经 split guard 确认 `development`。 |
| **0.4 现有包功能最佳实践基准整理（Track 0）** | 形成面向用户的既有能力配置速查表，并在 360 套试点 default arm 中直接纳入 `balance_level = "free"` 与 `initial_state = "free"` 作为零代码改动对照，同步汇总多时间点（`anchored`/`state_space`）与合批（`fit_sparse_joint_cohort`）的既有验证边界与触发条件。 | 产出 `design/TRACK0_EXISTING_KNOBS.md`；明确哪些场景用户今天就能直接受益。 |

---

### 阶段 1：双轴缺口精确拆解（零重拟合）

**目的**：在动手改任何拟合或预测代码前，用零重拟合的方式同时把**轴 II 预测缺口**和**轴 I 景观误差构成**精确拆清。

#### 1.1 轴 II 预测缺口拆解（承接 [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) + 新增 `N-g0`）

运行与 `K0`、`N`、`T` 同引擎、同种子、同 `beta_forecast` 的新增成员：
- `T-start`（真值全图，仅 `K0` 所含起点细胞）、`T-map`（真值裁剪到 `K0` 地图）、`N-map`（`f0` 裁剪到 `K0` 地图）、`K-filled`（`K0` 地图补入缺失起点并赋 $\bar{f}_{K,0}$）；
- **新增轻量对照 `N-g0` / `N-map-g0`**（默认先在 360 套试点上跑，成本 ~120 CPU-h；见决策项 `D1`）：全图及 `K0` 地图上均用常数 $\bar{f}_{K,0}$ 代替真实 `f0`。

精确逐单元恒等式：
$$T - K_0 = \underbrace{(T - T\text{-start})}_{\text{起点细胞丢失}} + \underbrace{(T\text{-start} - T\text{-map})}_{\text{途中路径截断}} + \underbrace{(T\text{-map} - K_0)}_{\text{地图内适应度误差}}$$
$$N - K_0 = \underbrace{(N - N\text{-}g_0)}_{\text{绝对分裂率尺度差}} + \underbrace{(N\text{-}g_0 - N\text{-map-}g_0)}_{\text{中性下 Reach 代价}} + \underbrace{(N\text{-map-}g_0 - K_0)}_{\text{同图同均率下纯相对值误差}}$$

#### 1.2 轴 I 景观误差源零模拟归因（直接读已存 fit 与 `__nodes.tsv`，`< 5` CPU-hours）

从已存开发集拟合记录中直接拆出当前 `K0` 景观数值与方向失误的五大占比，为阶段 3 的 M1–M7 提供精确靶点：
1. **域外压平损失**：`fit$dropped` 节点（距 major $> 1$ 步已观测）占全部已观测节点的比例，以及其当前方向精度（常数 = 0）和 RMSE 贡献；
2. **`U0` 对侧压低损失**：单侧有观测事件的染色体上，未观测对侧的错低率、方向反转率及 RMSE 占比；
3. **崛起初态损失**：`y0 == 0, y1 > 0` 的 major 占全部大步能量 $\sum \Delta r^2$ 的份额及其 `R-large` 缺口；
4. **小步过拟合 vs 大步欠恢复**：按信息量分箱（远端观测细胞数 $c = 0, 1, 2\text{--}4, 5\text{--}19, \ge 20$）分别给出 `R-large`、`R-small` 与 `RMSE`；
5. **高 CIN 长时距偏置信号**：按 `rate_level`（`r1, lit1, lit2, lit3`）× `dt`（`11, 26, 70` 天）交叉检查 1 步邻域平均残差偏差是否随 $\beta \cdot \Delta t$ 系统漂移。

- **阶段 1 算力**：约 `1,500` CPU-h（`PLAN_L2d_GAP` 主体）+ `~120` CPU-h（360 套 `N-g0`）+ `< 5` CPU-h（轴 I 归因）。
- **门控 `G-UA-1`**：Tao 审阅双轴拆解报告，确认阶段 2 与阶段 3 各子项的投入优先级。

---

### 阶段 2（2A 试跑 → 2B 全量）：预测端四因子改造与双轴消融

**目的**：在不改动 `fit_sparse_joint()` 模型方程的前提下，攻克预测层的 Reach、小步噪声指数放大、点估计过自信与尺度失配四大问题，力争先让 `LS(K_new) > LS(N)` 翻正，同时检验 SNR 收缩和 `balance_level = "free"` 对轴 I 景观指标的直接改善。

#### 2A.1 轻量重拟与紧凑预测包（解决现有 `kn_run2` 未存 `fit` / `sd` / `samples` 的限制）

编写研究插件 `R/kn_fi_fit.R`：
1. 以与原 `K0` 完全相同的种子、计数与 `beta` 重跑 `karst::fit_sparse_joint()`（360 套仅 ~3 CPU-h）；
2. **强制回归校验**：原 `R_d` 上导出的 `map$mean` 须与 RED 已存 `K0` 同架构按位一致（跨架构 $\le 10^{-8}$），否则报错退出；
3. 导出轻量 `fi_bundle.rds`（`< 1 MB`/套），包含扩展支撑 `M_ext` 上的点估计（`mean_g0`, `mean_model`）、节点属性（`in_rd`, `in_domain`, `is_major`, `is_parent`, `count_total`）、经 `sparse_joint_relative_draws()` + `alfak_symmetric_columns()` 生成的 **$M = 50$ 组对称配对联合后验抽样**，以及直接由联合抽样计算的相对起点加权均值 $\bar{f}_0$ 的精确后验标准差 `sd_rel_x0`。

#### 2A.2 预测端四因子（全部事前冻结，禁止在 2A 网格调参）

1. **F1 — 全起点支撑扩展**：
   - `F1a (K-filled)`：$R_d \cup P_0$，新增起点赋 $\bar{f}_{K,0}$；
   - `F1b (M_ext)`：$M_{\text{ext}} = (R_d \cup P_0 \cup N_1(P_0)) \cap U$（仅由用户可见计数生成，严格落入 `U`），全部使用 `predict(fit, M_ext)` + `correct_efflux`。
2. **F2 — 按信噪比选择性收缩（同时同步评估轴 I `RMSE` / `R-small` / `R-large` / `Spearman`）**：
   - 令 $\bar{f}_0 = \sum_{j \in P_0} x_{0,j} \hat{f}_j$，$\delta_i = \hat{f}_i - \bar{f}_0$，$s_i = \text{sd}_{\text{post}}(f_i - \bar{f}_0)$，$z_i = |\delta_i| / \max(s_i, 10^{-8})$；
   - 收缩中心 $\tilde{f}_i = \bar{f}_0 + w_i \delta_i$，联用 F3 时同步缩放抽样偏差 $\tilde{f}_i^{(m)} = \tilde{f}_i + \sqrt{w_i}(f_i^{(m)} - \hat{f}_i)$（遵循经验贝叶斯后验方差 $w_i \sigma_i^2$）；
   - **`F2-JS`**：$w_i = \max(0, 1 - c / z_i^2)$，主设 $c = 2$（敏感性 $c = 4$）；
   - **`F2-Tier`**：域内已观测节点用 `F2-JS`（$c = 2$）；域内未观测邻域与域外节点用强收缩 $w_i = \max(0, 1 - 6 / z_i^2)$，且负向偏差加下界保护，防止 `shell` 与 `U0` 压死未观测克隆。
3. **F3 — 后验预测平均传播（PPP）**：
   - 对前 $M/2$ 对对称镜像联合后验景观分别前向传播，在概率尺度等权平均 $\bar{q}_h = \frac{1}{M_{\text{live}}} \sum_{m \in \text{live}} q_h^{(m)}$（口径同 `fm_replicate_mean`）：
   - **`F3-ABM`**：原生 `alfakR::predict_evo(ABM)`，$M = 20$ 组抽样 × 1 粒种子/组（附 $M = 10$ 灵敏度）；
   - **`F3-DET`**：复用并校验 [fp_det.cpp](p1_fixed_propagation_20261123_143418/scripts/fp_det.cpp) 稀疏一步条件期望推进器，分别跑 `F3-DET-1`（单点均值，剥离“去随机零概率”贡献）与 `F3-DET-20`（20 组抽样积分，另抽 60 套核验 $M = 50$ 收敛至 `LS` 差 $\le 0.005$）。
4. **F4 — 绝对分裂率尺度校准**：对比 `mean_g0`（`n0 = 5e4, nb = 2e6`）与 `mean_model`（`n0 = NULL, nb = NULL`）。

#### 2A.3 阶段 2A 消融臂、默认臂对照与可选 Salehi 复核

- **Oracle 臂 12 条阶梯消融**（360 套）：`F1a`, `F1b`, `F1b+F2JS2`, `F1b+F2JS4`, `F1b+F2Tier`, `F1b+F3ABM20`, `F1b+F3DET1`, `F1b+F3DET20`, `F1b+F2JS2+F3ABM20`, `F1b+F2Tier+F3DET20`, `F1b+F2JS2+F3DET20`, `Best+F4model`。
- **Default 臂（`beta = 5e-5`）双轴专题对照**（360 套）：除对 Top 3 预测端候选跑 default arm 外，额外跑一条 **`balance_level = "free"`（+ 最佳预测端）** 对照，直接验证它在 `beta` 错配下对**轴 I 1 步邻域方向精度**与**轴 II 默认臂 `LS`** 的双重保护效果！
- **可选 Salehi 机制复核（决策项 `D4`）**：在 RED 既有的 41 个原生两点冻结起点（117 任务，统一扩展支撑 `E_AC`，绝不碰封存 Kester）上用 `fp_det.cpp` 对比 `K0`、`F2JS2`、`F3DET20`、`F2JS2+F3DET20` 与 `N`（耗时 `< 5` CPU-h）。
- **2A 算力估算**：先跑 40 套计时批定单价，360 套总计约 **450–700 CPU-hours**。

#### 2A.4 门控 `G-UA-2A` 与阶段 2B 全量验证

- **晋级 2B 条件**：通过第 2.3 节全部双轴护栏；在 `pool3` 与 `stage C` 上相对 `K0` 均提升 $\ge +0.10\text{ nat/cell}$（或收复 $\ge 25\%$ 的 `T − K0` 缺口且 95% 区间 $> 0$）；`K_new − N` 缺口至少收窄 $\ge 50\%$；default arm 不退化。选出至多 **2 个冻结配置**（1 个 ABM 引擎 + 1 个 DET 引擎，或择一）。
- **阶段 2B（门控放行后）**：在全部 3,300+ 主集 + 606 无驱动对照集（oracle & default 双臂）上跑冻结配置，**分开报告“排除 2A 试点后的独立开发集”与“全开发集”**，并与 `K0`、`N`、`T`、`A*` 全口径比较。算力预计：重拟 `fi_bundle` ~50 CPU-h + 预测 `300–600` CPU-h（DET）或 `1,500–2,500` CPU-h（ABM）。
- **门控 `G-UA-2B`**：锁定最终预测层，判定是否已跨过中性线，并据此释放阶段 3 的模型层子项。

---

### 阶段 3：景观模型层系统升级（主攻轴 I 数值 & 方向精度，同步验证轴 II 联动收益）

> **统一评估原则**：阶段 3 的每个模块均同时在**轴 I（景观数值 & 方向）**与**轴 II（旧默认预测层 + 阶段 2 胜出预测层双口径）**上评测，先过单模块数学/数值自检与 360 套试点门控，再决定是否扩量及合入组合栈。

#### 3.1 Tier 1：高把握度成熟与主线模型升级

| 模块 | 靶向痛点与核心提升轴 | 实现方案与既有支线衔接 | 模块晋级门槛（360 套试点） |
|---|---|---|---|
| **M1（P2 域外趋势恢复）** | `fit$dropped` 被压平为单一常数 `observed_level` → **主提轴 I 域外方向精度 + 平滑景观 RMSE**，同步改善 `M_ext` 外推 | 在隔离构建 `build/fi_p2/` 中为 `predict.sparse_joint()` 与 `sparse_joint_relative_draws()` 新增可选参数 `dropped_mode = c("level", "trend_centered", "trend")`（默认 `"level"` 保持按位恒等）；`trend_centered` 实现已通过 GRF 确认的 `C1`，并完整保留趋势系数到后验抽样的协方差传递。 | 开关关闭按位一致；`fit$dropped` 节点 Spearman 显著 $> 0$ 且 RMSE 下降；不伤无驱动对照；在低 `start_share` / 平滑景观上提升轴 II `LS` 或 `W1`。 |
| **M2（L2d 解耦趋势 + 分染色体 `beta`）** | `U0` 增减负耦合（对侧错低率 14.7%）+ 均一 `beta` 忽略染色体长度 → **主提轴 I 邻域方向精度与无偏性** | 直接复用 [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md)（`lib_l2d_form3` 的 `U2` / 胜出 `U*`）与 `stage M1`（`kn_l2d_rate.patch` 的 `W-len` / `W-lin`），接入阶段 2 新预测层消除旧 Reach 截断对 U-form 预测收益的掩盖。 | 遵循 L2d 既有门控；对侧错低率明显下降、无事件成本为 `none`；接入新预测层后轴 II 持平或优于 `U0`。 |
| **M3（O-L1e 对数凹双曲残差先验）** | 共享高斯 `σ4` 拉扁大步至 `0.33` → **主提轴 I 大步数值恢复 `R-large`** | 严格遵循 [PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md) 的 `G-L1e-1` / `G-L1e-2` 门控（双曲先验 `H-κ` / `H-a`，严格对数凹、不破坏 Laplace）；过线后叠加阶段 2 预测层检验“拉起大步 + 控住小步噪声”的互补收益。 | 满足 O-L1e 相对准则（`R-large` 区间 $> 0$、`RMSE` 比 $\le 1.02$、通过 N-c/N-d 与多起点稳定性检查）；叠加新预测层不损害轴 II `LS`。 |
| **M4（`INIT-0`: `t0=0` 新崛起 major 初态先验）** | `y0=0, y1>0` 的 major 初态先验居中在 5–10 细胞（真实 0.04），压低适应度达 `0.14–0.32` → **主提轴 I 崛起 major 数值精度** | 起草数学笔记 `design/D_INIT0.md` 并经独立评审；仅针对 `y0 == 0 & yk > 0` 的 major（绝不改 `y0 > 0` 或 non-major，避免 `K1a_wide` 稳态损失）设计两套隔离 TMB 候选：`INIT-C1`（检测限居中 $\mu_0 = \log(0.5)$，敏测 $\log(0.25)$，`sd = 3.0`）与 `INIT-C2`（封顶居中 $\min(\log(y_k N_0/N_k), \log(1))$，`sd = 3.0`）；同步测试与 M3 联用是否如 `B7b` 般削减大残差先验的 RMSE 副作用。 | 无 `y0 == 0` major 数据集按位恒等；`y0 == 0` 崛起 major 的 `R-large` 显著提升（$\ge +0.08$）；无驱动稳态对照 `RMSE` 增幅 $\le 1\%$ 且轴 II 不退化。 |

#### 3.2 Tier 2：深度机制专题（全部采用“极低算力前导诊断 → 门控 → 再决定是否实现”的两步法）

##### M5：Laplace-IS / PSIS 后验均值与区间校准修正（不改模型，纯推理层升级）
- **解决的问题**：(a) 稀疏计数（0/1/2 细胞）下对数泊松后验偏斜，MAP 系统性偏离 RMSE 最优估计量（后验均值 PM）；(b) Laplace SD 低估真实后验宽度约 25%，既影响校准也影响 F2 的 $z_i$ 和 F3 的后验抽样展宽；(c) 16.8% 模式存在近平坦方向。
- **技术实现（零 TMB 修改）**：
  1. 以当前拟合的高斯 Laplace 近似（及更稳健的自由度 $\nu = 5$ 多元 Student-$t$ 提议分布）在重建后的 TMB 目标上抽取 $K = 500$（敏感性 $1,000$）组联合潜变量样本；
  2. 逐组评估精确对数联合后验密度 $-\text{obj\$fn}(\psi^{(k)})$ 与提议密度之差，经 **Pareto-Smoothed Importance Sampling (PSIS)** 计算归一化权重 $w_k$ 与诊断量 $\hat{k}$；
  3. 仅当 $\hat{k} \le 0.7$（权重健康）时，输出重要性加权后验均值 $\hat{g}_{\text{PM}}$、加权后验标准差 $\hat{s}_{\text{PM}}$，并按权重重采样生成 $M = 50$ 组更真实的后验抽样输入阶段 2 的 F2/F3；若 $\hat{k} > 0.7$，自动回退至原 Laplace 结果并向用户标记 `skewed_or_flat_posterior` 诊断。
- **前导诊断（批准即可跑，预计 `< 15` CPU-h）**：在 360 套试点上统计 $\hat{k}$ 合格率、单样本耗时、相对 MAP 的 **轴 I RMSE 改善、95% 区间覆盖率改善**（尤其 0/1/2 细胞邻域与平坦特征值样本）及**轴 II `LS` 变化**。

##### M6：高 CIN × 长时距动力学前向截断误差评估与多步分裂核（超越一阶微扰 $M$）
- **解决的问题**：[src/sparse_joint_model.h](file:///Users/taolee/Documents/GitHub/karst/src/sparse_joint_model.h#L9-L11) 的解析方程对突变通量 $M$ 仅保留一阶跳变；在高 `beta`（`lit3 = 2.2e-3`, `lit4 = 1e-2`）× 长时距（`26 / 70` 天）下，二步级联流入与回流不可忽略，导致 1 步邻域拟合偏差。
- **Step M6.1 前导诊断（批准即可跑，Mac/RED `< 5` CPU-h，零 TMB 改动）**：
  - 在 `lit1–lit4` × `dt = 11, 26, 70` 天网格上，用真实景观参数对比：当前一阶公式 vs 稀疏域上精确多子步分裂递推（$K_{\text{sub}} \in \{2, 4, 8, 16\}$ 步，每步应用精确一步解析核）的预期计数相对误差，以及由此引发的 1 步邻域适应度反推偏差。
- **Step M6.2 隔离实现（仅当 M6.1 证实高 CIN 长时距存在显著偏差时放行）**：
  - 在隔离 TMB 模板 `build/fi_substep/` 中引入自适应子步数 $K_{\text{sub}} = \max(1, \lceil \beta \cdot \bar{C} \cdot \Delta t / \tau_0 \rceil)$（保持低 `beta` 时 $K_{\text{sub}} = 1$ 与原包按位一致；高 `beta` 时拆成 2–4 子步，保持 $O(|E|)$ 稀疏与 AD 友好），并在 `lit3`/`lit4` 子集验证双轴收益。

##### M7：低维外部生物学先验特征（M7a）与多时间点/合批低维全局交互（M7b）
- **M7a — 经验贝叶斯外部先验协变量框架（唯一能突破未观测端 T4 方向精度 = 0 的数学途径）**：
  - 在 `design` 中允许传入可选低维外部特征矩阵 $Z_{\text{ext}}$（如 1–3 列染色体基因剂量/癌基因-抑癌基因得分或泛癌先验频率），配独立可估计尺度 $\sigma_{\text{ext}}$（与 `log_scale` 同类弱先验）。
  - **严格自适应无害实验（合成先导）**：在 360 套试点上人为构造三档外部特征——(i) 强相关（真实染色体趋势 + 噪声，$r \approx 0.7$）、(ii) 弱相关（$r \approx 0.3$）、(iii) **纯随机/反向错误特征**（$r = 0$ 与 $r = -0.5$）。准入门槛：强/弱相关时显著把 T4 未观测端方向精度与整体 Spearman 拉离 0；纯随机/反向时 $\hat{\sigma}_{\text{ext}}$ 自动收缩归零，RMSE 与 `LS` 恶化 $\le 1\%$！
- **M7b — 低维全局非整倍性特征（谨慎激活预留 `coef_group == 3`）**：
  - **明确禁止**在两时间点放开全部 231 对染色体两两交互；仅在多时间点（$\ge 3$ 点）或合批队列中，探索加入 1–2 个低维全局特征（总非整倍性偏离 $\sum_c |x_c - c_0|$ 或倍性交互），检验对 `ctx`（背景依赖）景观方向与数值精度的收益。

#### 3.3 Step 3-Stack：优胜模块组合与留一消融（Leave-One-Module-Out）

将阶段 2 胜出预测层与阶段 3 通过各自门控的全部模块组装为候选栈 `KARST-Next`（如 `P2 + L2d(U*) + O-L1e(H*) + INIT-0 + [M5/M6] + F1b+F2+F3`），在全开发集（3,300+ 主集 + 606 无驱动，oracle & default 双臂）上做**逐模块留一消融**：
- 任意模块拿掉后若在**轴 I 和轴 II 均无实质下降**，则从最终栈中剔除以保持模型简洁；
- 输出完整双轴对比总表：`K0` vs `KARST-Next` vs `A*`（alfak）vs `N` vs `T`。

---

### 阶段 4：独立复算、全链路审计与确认收口（仅在 `G-UA-3` 审批后启动）

1. **双轴独立复算**：独立脚本从原始 `.rds` 重算阶段 2B 与阶段 3-Stack 的全部决定数字，容差 $\le 10^{-12}$。
2. **终审与隔离审计**：审查全部 `split` 守卫日志、代码哈希、缺失率、预注册规则一致性。
3. **起草两份交付件交 Tao 单独审批**：
   - **封存确认集一次性评估方案**：锁定唯一 `KARST-Next` 栈，在未曾打开过的 `karst_next` confirmation split（及独立审批后的 Kester 真实队列）上做正式确证。
   - **生产包升级 PR 规格**：设计 100% 向后兼容的接口（默认调用保持旧行为按位一致，新能力以显式参数提供，包括 `predict(..., dropped_mode = ...)`、`as_alfak(..., support = ...)`、`fit_sparse_joint(..., init_unseen = ..., residual_prior = ..., external_prior = ...)` 及支持 SNR 收缩与后验预测平均传播的新前向预测接口）。

---

## 4. 明确排除的路线（已证伪/已关闭，严禁重复投入）

| 已关闭路线 | 历史依据 | 排除原因 |
|---|---|---|
| 从两时间点计数反估 `beta` | `beta_choice/`, `dev/realdata/beta/`, `noise/PLAN_v7.md` | 与漂移/噪声不可辨识，正确 `beta` 数据上最高恶化 3× RMSE |
| 两时间点加漂移 / NB1 过离散参数 | `dev/PLAN.md` (R1), `O_nb1_est`, `state_space` on neutral | 与选择完全混杂，把中性漂移读成选择 |
| 全局标量收缩 `S(s)` 或预测后线性混合 `W` | `PLAN_TWO_TIMEPOINT_RELIABILITY` | Salehi 6/6 折选 `s = 0`；`W − N ≈ +0.001` 未过线 |
| 反向推算起点下界（Package S） | `karst_next` G-A | 任何非平凡生长上限均被 99.6%–100% 数据违背 |
| 非对数凹重尾先验（Student-t / 混合 / Horseshoe） | `PLAN_OL1d.md`, `REP_OL1d_N1_tables` | 破坏单峰性与 Laplace（B 族出现 25 个竞争众数） |
| 激进驱动筛查（`K0c`）与两步拟合域（`E2`） | `beyond_prior/PLAN_Ver4.md` | `K0c` 短期误报 26.7%；`E2` 69% 撞上限 `5000` 并爆内存 |
| 全量 231 对两两染色体交互（两时间点下） | 信息论自由度约束（~9.3 有效态 vs 231 参数） | 必严重过拟合；仅允许 M7b 低维特征用于多时间点/合批 |
| Shell-2 / 均值回归（R3/R9）、局部尺度（L3）、`ρ=1` 父子中心化（L4）、`nlminb` 重启 | `dev/PLAN.md`, `karst_next` G-B, `nlminb_fix` | 均已证实无效或未过门控 |

---

## 5. 算力预算分层总表与硬停机规则

### 5.1 算力估算（全部在 RED 通过 `sbatch` 执行，每步先跑计时批校正单价）

| 阶段 | 主要内容 | 预计 CPU-hours | 放行条件 |
|---|---|---:|---|
| **阶段 0** | 盘点与试点列表冻结 | `< 2` | 审批本方案即放行 |
| **阶段 1** | `PLAN_L2d_GAP` 主体 + 360 套 `N-g0` + 轴 I 零模拟归因 | `~1,620` | 审批本方案即放行 |
| **阶段 2A** | 360 套重拟 + 12 臂预测端消融 + default arm + 可选 Salehi 复核 | `450 – 700` | 审批本方案即放行（40 套计时批先行） |
| **Tier 2 前导诊断** | M5（360 套 PSIS 验证）+ M6.1（一阶截断误差诊断） | `< 20` | 审批本方案即放行 |
| **阶段 2B** | 胜出预测端全量验证（3,300+ 主集 + 606 无驱动，双臂） | `350 – 650` (DET) / `1,550 – 2,550` (ABM) | 过门控 `G-UA-2A` + Tao 放行 |
| **阶段 3 试点** | M1(P2), M2(L2d), M3(O-L1e), M4(INIT-0), 过线 M5–M7（各 360 套） | `150 – 400` / 模块 | 过门控 `G-UA-2B` + Tao 逐模块放行 |
| **阶段 3-Stack** | 全量组合与留一消融 | 视入栈模块与引擎，届时重估 | 各单模块过门控 + Tao 放行 |

### 5.2 硬停机规则（Standing Stops，触及任一条即停机汇报）

1. 任何隔离守卫或 `kn_split_guard` 拒绝读取，或触碰封存确认集 / Kester；
2. 回归校验失败（阶段 1 复现已存 `T`/`N`/`K0` 失败，或阶段 2A 重拟 `K0` 偏离已存值超容差，或任意新选项关闭时未按位恒等）；
3. 任意数组有效失败率 $> 5\%$，或参考线（`T`, `N`, `N-g0`）出现单条异常失败；
4. 实测 `sacct`（25% 进度外推或结束）超过登记预算的 **1.5 倍**；
5. Mac 本地可用磁盘低于 **300 MiB**；
6. 任何需要修改本方案冻结常数、判据或分母的情形；
7. 到达任一计划门控（`G-UA-0`, `G-UA-1`, `G-UA-2A`, `G-UA-2B`, `G-UA-3`）。

---

## 6. 预计新建文件清单（Add-Only，零改动既有文件）

- `dev/PLAN_FORECAST_IMPROVEMENT_20261224.md`（本统一方案）
- `dev/accuracy_improve_20261225/design/`：`TRACK0_EXISTING_KNOBS.md`、`D_FI_METHODS.md`、`D_INIT0.md`、`D_M5_PSIS.md`、`D_M6_SUBSTEP.md`、`D_M7_EXTPRIOR.md`
- `dev/karst_next_20261205_1433/R/l2d_gap_*.R` 及配套 `hpc/l2d_gap_*.sh`（阶段 1，承接 `PLAN_L2d_GAP`）
- `dev/accuracy_improve_20261225/R/`：`kn_fi_fit.R`、`kn_fi_shrink.R`、`kn_fi_propagate.R`、`kn_fi_psis.R`、`kn_fi_substep_diag.R`、`kn_ua_score.R`、`kn_ua_recompute.R`
- `dev/accuracy_improve_20261225/tests/`：`test_kn_fi.R`、`test_kn_ua_score.R`
- `dev/accuracy_improve_20261225/build/`：`fi_p2/`、`fi_init0/`、`fi_substep/`、`fi_extprior/`（隔离研究构建，按门控按需创建）
- `dev/accuracy_improve_20261225/hpc/`：SLURM 作业脚本、计时批与只读同步脚本

---

## 7. 待 Tao 审批的决策项（直接批准则全部按推荐默认项启动）

| 编号 | 决策问题 | 推荐默认项 | 备选项 |
|---|---|---|---|
| **D1** | 阶段 1（`PLAN_L2d_GAP`）中 `N-g0` / `N-map-g0` 的运行范围？ | **仅在 360 套共享试点上跑**（仅增 ~120 CPU-h；若 Scale 占比 $> 10\%$ 再扩全量） | 全量 3,300 套均跑（+~1,000 CPU-h）；或不跑 |
| **D2** | 阶段 2A 共享试点规模？ | **360 套**（`pool3` 120 + `stage C` 180 + 无驱动 60，约 450–700 CPU-h） | 极速版 180 套（减半算力，但基景观区间偏宽） |
| **D3** | 阶段 2A 是否同时测试确定性期望传播器 `F3-DET`（适配 `fp_det.cpp`）？ | **是**（极低算力，可同时剥离“去随机零概率”与“后验积分”贡献） | 仅测原生 ABM 引擎的 `F3-ABM` |
| **D4** | 是否在 Salehi 原生两点冻结景观（41 起点 / 117 任务，纯历史诊断，不碰 Kester）上用 `F2 + F3-DET` 做一次机制复核？ | **是**（`< 5` CPU-h，提前验证真实数据机制一致性） | 暂不做，全留模拟开发集 |
| **D5** | 与 `L2d` 确认计划（`b1`）的先后顺序？ | **先跑完阶段 1 + 2A**（避免在可能被替换的旧预测层上消耗确认算力） | 与 `b1` 并行或在其后执行 |
| **D6** | 是否在本次放行中同步执行低成本的 **Tier 2 前导诊断**（M5 PSIS 360 套检验 + M6.1 一阶截断误差检查，合计 `< 20` CPU-h）？ | **是**（零重拟合/零 TMB 修改，尽早摸清 MAP 偏置与高 CIN 截断是否值得正式立项） | 延后至 `G-UA-2B` 之后再做 |
| **D7** | **M4（`t0 = 0` 新崛起 major 初态先验）**何时起草 `D_INIT0.md` 数学设计？ | **与阶段 2A 并行起草数学笔记**（零 HPC 算力，过 `G-UA-2B` 后即可无缝进入隔离构建） | 等 `G-UA-2B` 后再启动设计 |
| **D8** | **M7a（外部生物学先验特征框架）**是否纳入阶段 3 候选？ | **先做合成自适应无害验证**（仅当证实“错误特征自动归零、正确特征拉升 T4 方向”后才考虑合入包接口） | 本轮聚焦纯计数模型，M7a 留作下一独立版本 |
