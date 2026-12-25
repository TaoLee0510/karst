# KARST 综合精度提升总方案（r2）：景观估计精度（数值 & 方向）与前向预测精度

- **版本与日期**：**r2**，2026-12-25
- **前序文件**：替代草案 r1（[PLAN_FORECAST_IMPROVEMENT_20261224.md](PLAN_FORECAST_IMPROVEMENT_20261224.md)，保留在磁盘不修改）；逐项响应并闭环独立审阅报告 [REVIEW_PLAN_FORECAST_IMPROVEMENT_20261224.md](REVIEW_PLAN_FORECAST_IMPROVEMENT_20261224.md) 中的全部阻断项（`C1–C5`）、方法学缺陷（`M1–M5`）与治理问题（`G1–G3`）。
- **状态**：**待 Tao 审批。未编写实验代码、未生成新种子、未提交任何作业、未修改生产包。**
- **放行范围**：批准本文件（以 SHA-256 为准）**仅放行阶段 0、阶段 1、阶段 2A 以及阶段 3 的两项极轻量前导诊断（`M5.0` 12 套局部求积可行性验证与 `M6.1` 一阶前向截断误差诊断）**。阶段 2B、阶段 3 各模型模块主体实现（`M1–M7`）及阶段 4 均须在对应门控由 Tao 单独审批后放行。

---

## 0. 核心问题、基线事实与研究治理红线

### 0.1 双轴统筹原则与职责边界（修复审阅项 M5）

KARST 的完整推断—外推链条包含两条评价轴，必须**同分母统筹、但严守职责边界**：

1. **轴 I — 景观自身估计精度（Landscape Fidelity，仅评估拟合/推断出的景观估计量本身）**：
   - **数值精度**：分距离中心化相对适应度 `RMSE`（`d0 / d1 / d2`）、大步恢复斜率 `R-large`、小步噪声比 `R-small`、95% 区间覆盖率 `Cov95`。
   - **方向精度**：全局及分层 `Spearman`（含域外已观测核型 `fit$dropped`）、1 步邻边符号准确率、单侧观测事件处未观测对侧错低率、大步识别 `AUC / Precision / Recall`。
   - **职责边界**：面向前向指数损失设计的**预测端收缩算子（如 F2）不作为轴 I 景观估计量申报**（因为任何 $w_i < 1$ 的收缩必然线性压低 `R-large`）；轴 I 专门衡量底层拟合与后验推断升级（Track 0 及阶段 3 `M1–M7`），预测端算子的节点去噪表现仅在附录作机制说明。
2. **轴 II — 前向群体分布预测精度（Forecast Fidelity，11 / 26 / 70 天群体演化外推）**：
   - **主指标**：真实群体逐细胞对数评分 `log_score`（`LS`，`eps = 0.01`，共通支撑 `S_size`）；
   - **非退化约束指标**：`fig2d`（移动距离 Spearman $\rho$）、`W1`、逐 major 频率 MAE、major 总质量绝对误差、`start_share`、`coverage`。

### 0.2 已核实的模拟基线与数据现状（修复审阅项 C2）

| 项目 | 现存状态与已核实数值 | 出处 |
|---|---|---|
| **Own 开发集（stage 4 框架）** | 共 2,828 套数据集（仅含默认 KARST 拟合成功者，stage 1 另有 142 套因默认拟合失败排除，报告首行须如实披露）：<br>• 有驱动主集 `pool3`（`iso, chr, ctx` × `lit1, lit2, lit3`）：**23 个基景观，1,502 套**；<br>• 最低速率有驱动 `r1`：**30 个基景观，720 套**（旁列）；<br>• 无驱动对照（**严禁混池**）：纯高斯 GRF `bg-G`（**9 个基景观**）与混合 GRF `bg-MG`（**12 个基景观**），合计 **606 套**（`lit1–lit3` 246 套，`r1` 360 套）。<br>已存记录：`K0`、`N`、`T`（含 `fc_targets`）、`U2` 全齐；`Am`/`Ad` 见 Package E。 | [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) §1, §2.6, §3.14 |
| **Coupled 开发集（stage C，`l2d_cpl_20261220`）** | 现存 **15 个旧基景观（`169001..169015`），共 1,980 套**（速率 `lit2`，5 档耦合 `str, m0p50, m0p25, p0p00, p0p25` × 有/无事件）；其中 **180 套 `hinge twin` 明确排除在一切主比较之外**，有效主集为 **1,800 套**。<br>已存记录：oracle 臂下 `K0`、`U2`、`U3`、`U4a`、`U4b` 拟合与预测及 `T`（含 `fc_targets`）已存；**`N`、`default` 臂（`beta = 5e-5`）及 10 个新基景观（900 套）属 `Amendment 4` 待跑项**（本方案对阶段 1/2A 所需子集提供自给补齐机制，不产生死锁）。 | [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) §1, §3.18 |
| **预测缺口与 Reach 现状** | 默认臂 12 组 `K0 − N` 为 `−0.05 ~ −0.65 nat/cell`；oracle 臂 `K0 − N` 为 `−0.28`（`pool3`）及 `−0.42 ~ −0.66`（`stage C`）；`T − K0` 为 `1.25`（`pool3`）与 `0.61 ~ 1.44`（`stage C`）。`K0` 地图仅保留 **43%–72%** 起始细胞（`N` 与 `T` 为 100%）。 | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md)、[PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) |
| **景观数值与方向瓶颈** | 小步相对零预测误差比 **1.225**（短期无驱动达 `1.56`）；大步恢复 **0.33**（双端观测 `0.42`）；未观测远端 T4 恢复 $\approx 0$（97.66% 域内态零计数）；`U0` 增减耦合致事件邻域对侧错低率 `14.7%` vs `2.9%`；`y0 = 0` 新崛起 major 初态偏置致适应度严重低估（`B7b` 天花板 `+0.322 / +0.137`）；`fit$dropped` 被压平为单一常数 `observed_level`。 | [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md)、[PLAN_L2d.md](karst_next_20261205_1433/PLAN_L2d.md)、[PLAN_Ver4.md](beyond_prior_20261205_0433/PLAN_Ver4.md) |
| **存储结构约束** | `kn_run2_task.R` 默认 `state = NULL`，且 `kn_e2_fit.R` 的 `map` 仅存 `k, mean, in_domain`，未存 `fit`、`relative_sd_model`、`relative_sd` 与后验抽样矩阵。 | [kn_run2_task.R](karst_next_20261205_1433/R/kn_run2_task.R)、[kn_e2_fit.R](karst_next_20261205_1433/R/kn_e2_fit.R) |

### 0.3 严格隔离与红线（修复审阅项 C5）

1. **纯开发模拟研究，零真实数据**：
   - 本方案及所属全部脚本**仅处理 `karst_next` 开发集（development split）模拟数据**；**彻底不包含任何真实数据（移除 r1 中的 Salehi 项，严禁出现任何指向 Salehi、Kester、`doc/` 或 `benchmark_rc/Data` 的路径）**。若未来需做真实数据固定景观诊断，须在 `dev/p1_*` 独立真实数据目录下另行立项。
2. **目录收归 `KN_STUDY` 守卫体系**：
   - 所有新增设计笔记、R 代码、C++ 扩展、测试、HPC 脚本与隔离研究库统一置于 `dev/karst_next_20261205_1433/` 内（使用专属前缀 `kn_ua_*` / `ua_*` / `D_UA_*`），直接继承 `KN_STUDY` 下的 `R/kn_boot_guard.R`、`isolation/SEALED.tsv`、`R/kn_split_guard.R`、`scripts/kn_static_check.sh` 与 `R/kn_split_guard_check.R`。
   - 针对 `stage C` 任务表，除强制带 `split == "development"` 列并通过 `kn_split_guard_start()` 外，额外核验所有 `base_seed` 严格属于已批准开发种子集（旧 15 基 `169001..169015`，以及 `Amendment 4` 完成后经批准的新开发种子）。
3. **方法盲态（零评测泄露）**：
   - 所有候选拟合与预测方法必须满足 `needs_truth = FALSE`，严禁读取种群对象、真实均率 `f0`、未来目标计数，**也严禁读取评测侧随机支撑 `U` 或 `E1|support|` 种子来裁剪预测地图**（修复审阅项 C3）。
4. **生产包只读与 Add-Only**：不编辑任何现有生产文件或 `karst_next` 既有脚本；修改已有逻辑一律新建带原文件 SHA-256 头部标注的副本；不 commit、不 push。

### 0.4 角色分离与执行纪律（修复审阅项 G3）

- **编写人 ≠ 审计人（Author is never Auditor）**：任何设计笔记、读取器/插件代码、评分器的作者不得担任该步骤的审计人或独立复算人。
- **并发与层级规则**：同一时刻至多运行 **1 个高强度（Opus · high/xhigh）审计或核心设计/实现代理**；Sonnet 代理仅可在写入不同新文件时并行；主会话负责任务派发、哈希核验、台账与门控文件编写，不直接编写业务代码或自审。
- **HPC 与本地磁盘纪律**：所有拟合、传播与重算均通过 `sbatch` 在 RED 运行（先登记预算，25% 进度及结束时核对 `sacct`，超预估 `1.5×` 立即停机）；Mac 仅保留代码、笔记与 `< 20 MB` 汇总表，剩余磁盘 `< 300 MiB` 立即停机。

---

## 1. 五阶段双轴总体路线图

```
[阶段 0: 台账核验、无掏空基景观划分 (360 套试点) & Track 0 既有选项整理] ──> (G-UA-0)
         │
         ▼
[阶段 1: 双轴缺口精确拆解（零重拟模型）]
  ├─ 轴 II: 承接 PLAN_L2d_GAP (T-start / T-map / N-map / K-filled) + 同分母试点 N-g0 / N-map-g0
  └─ 轴 I : 已存 nodes 预测表的 5 类误差源零模拟归因（dropped / U0 / y0=0 major / R-small / 高CIN）
         │
         ▼ (G-UA-1: Tao 审阅双轴缺口份额，确认阶段 2A 与阶段 3 模块权重)
[阶段 2A → 2B: 预测端 4 因子无泄露改造（360 套试点 → 全量独立留出基景观 + 全开发集）]
  ├─ F1 用户可见全起点支撑: F1a (K-filled, 赋均率) vs F1b (R_d ∪ P_0, 模型预测，100% ⊆ U 零泄露)
  ├─ F2 纯模型精度 SNR 收缩: 基于未膨胀 sd_model_x0 的 F2-JS / F2-Tier（严防 C1 坍缩，仅作轴 II 算子）
  ├─ F3 后验预测平均传播: PPP-model vs PPP-cal × (原生 ABM-20 vs 一次建核批量 DET-20)
  ├─ F4 分裂率尺度校准: mean_g0 vs mean_model；同步在 default 臂测试 balance_level="free" 双轴保护
  └─ [并行极轻量前导诊断 (< 10 CPU-h)]: M5.0 (12 套 2D 局部求积验证) + M6.1 (高 CIN 一阶截断误差量化)
         │
         ▼ (G-UA-2A 晋级至多 2 个冻结配置 → 阶段 2B 全量验证 → G-UA-2B 锁定预测层)
[阶段 3: 景观模型层升级（主攻轴 I 数值 & 方向精度，同步接入阶段 2 冻结预测层测轴 II）]
  ├─ Tier 1（主线高把握模块）
  │   ├─ M1: P2 域外已观测核型趋势恢复 (predict.karst_sparse_joint_fit dropped_mode)
  │   ├─ M2: L2d 解耦趋势 (U2/U3/U4) + 分染色体 beta (stage M1)
  │   ├─ M3: O-L1e 对数凹双曲残差先验 (H-κ / H-a)
  │   └─ M4: INIT-0 新崛起 major (y0=0) 深度自适应初态先验 + 解耦 balance 历史供血
  ├─ Tier 2（仅在前导诊断过门控后放行实现）
  │   ├─ M5: 稀疏低计数节点 2D 条件 Gauss–Hermite 偏斜均值/方差修正 (M5-cond)
  │   ├─ M6: 保持原稀疏 Hessian 图不变的局部边二阶解析通量修正 (仅当 M6.1 偏差 > 5%)
  │   └─ M7: 剂量系数先验均值偏移外部特征 (M7a, 零外层超参) & 多点/合批低维负荷特征 (M7b)
  └─ Step 3-Stack: 过线模块组合与 Leave-One-Module-Out 双轴留一消融
         │
         ▼ (G-UA-3: 独立复算 + 终审，冻结唯一候选栈 KARST-Next)
[阶段 4: 封存确认集一次性评估协议 & 向后兼容生产包 PR 规格]  (另行审批后方可执行)
```

---

## 2. 双轴评分口径与防退化护栏（事前冻结）

### 2.1 轴 I：景观估计精度指标（严格沿用 [kn_measures.R](karst_next_20261205_1433/R/kn_measures.R) D1 Ver2）

- **评测对象**：拟合/推断模型在 `truth$nodes` 上的输出（`karyotype, fitness, sd`），按 `km_reference_weights(nodes, min_count = 5)` 中心化，非正真实适应度（`f <= 0`）按 D1 规则剔除并计数。
- **核心指标**：
  - **数值精度**：`RMSE_d0`, `RMSE_d1`, `RMSE_d2`（及相对 `K0` 的比率）；`R-large`（总体、双端观测、单端未观测 `T4`、`y0 == 0` 崛起 major 子层）；`R-small` 与无驱动 1 步边相对零 RMSE 比；校准覆盖率 `Cov95_model`（`sd_model`）与 `Cov95_cal`（`relative_sd`）。
  - **方向精度**：`Spearman`（全节点、`d0/d1/d2`、以及 `fit$dropped` 域外已观测子集）；1 步边符号准确率 `Sign_acc_1step`；单侧事件染色体未观测对侧错低率 `Opp_wrong_low`；大步识别 `AUC_large / Precision / Recall`。
- **聚合与门槛**：逐基景观聚合后取中位数，10,000 次整基景观 bootstrap（复核 200,000 次），遵循 D1 最小样本门槛（正式准则判定需 $\ge 10$ 个基景观，展示需 $\ge 5$ 个基景观并标注 `< 10 bases`）。

### 2.2 轴 II：前向预测精度指标（严格沿用 [kn_forecast_measures.R](karst_next_20261205_1433/R/kn_forecast_measures.R) E1 Ver3 与 A4 §2）

- **主指标**：真实群体逐细胞对数评分 `LS`（`eps = 0.01`，共通支撑 `S_size`，时距 `11 / 26 / 70` 天）。
- **并列约束指标**：`fig2d`、`wasserstein_pred`（`W1`）、`overlap_pred`、逐 major MAE、major 总质量绝对误差、`start_share`、`coverage`；并同步输出**全尝试单元按 `P`（`no_change`）回退的第二口径**。
- **统计量与词表**：
  - 方法对比（阶段 2/3）：$D = \mathrm{median}_{\text{base}}(\overline{\mathrm{LS}(X) - \mathrm{LS}(Y)})$，可获增益 $\Gamma = \mathrm{median}_{\text{base}}(\overline{\mathrm{LS}(T) - \mathrm{LS}(Y)})$，边际 $m = 0.10\hat{\Gamma}$；单比较 95% 区间（要求 $\ge 6$ 基景观），多候选对外部 `A*` 比较同步报 99%（要求 $\ge 8$ 基景观）与 95% 双列；对中性 `N` 报 95% 位置 `above / below / not shown to differ`。
  - **阶段 1 缺口份额分解专用规则（修复审阅项 M5）**：为保证各项份额精确相加等于 100%，缺口份额百分比统一采用**基景观均值的算术平均之比**（10,000 次整基景观重抽样给 95% 区间），中位数并列于旁供对照。

### 2.3 双轴硬性防退化护栏（No-Harm & Non-Degeneracy Guardrails）

晋级阶段 2B 或进入阶段 3 最终栈的必要条件（任一条违背即淘汰）：
1. **无驱动对照无害（分立检验，不混池）**：在 `bg-G` 与 `bg-MG` 各自集合上，轴 I（若改了模型）满足 N-d（1 步边相对零 RMSE 比 $\le 1.02$，误报大步率增幅 $\le 0.01$，各距离 RMSE 比 $\le 1.02$）；轴 II `LS(X) − LS(K0)` 的 95% 区间下限均 $\ge -0.02\text{ nat/cell}$。
2. **拟合数值健康（N-c，针对改模型/推理层模块）**：失败率不高于 `K0`，`convergence == 1` 比例增幅 $\le 0.05$，中位耗时 $\le 2\times K_0$。
3. **轴 II 非退化性（严禁靠抹平信号刷 `LS`）**：在 `pool3` 与 `stage C` 上，`fig2d` 须显著优于 `N`（95% 区间全 $> 0$）且相对 `K0` 降幅 $\le 0.03$；逐 major MAE 恶化不超过 `5%`。
4. **合法性与默认臂安全**：在 `K0` 有效单元上缺失率 $\le 5\%$；100% 通过 `fm_check_run()`（正质量严格位于已存 `U` 内）；在 **default arm（`beta = 5e-5`）** 上相对 `K0` 不得为 `worse` 或 `behind`。

---

## 3. 各阶段详细步骤、数学规格与审计设计

### 阶段 0：台账盘点、无掏空试点划分与 Track 0 既有能力基准

| 步骤 | 执行内容 | 验收标准 / 停机条件 | 角色与层级 |
|---|---|---|---|
| **0.1 守卫与磁盘自检** | 核验 `git rev-parse HEAD`、运行 `scripts/kn_static_check.sh` 与 `R/kn_split_guard_check.R`、检查 Mac 剩余空间；登记本方案 SHA-256 至台账。 | 静态与守卫检查全过；Mac 剩余磁盘 $> 300\text{ MiB}$。 | 执行：Haiku · low<br>复核：Main (Opus · high) |
| **0.2 已存记录与缺口前置盘点** | 编写并通过审计只读脚本 `R/kn_ua_inventory.R`（经 `kn_split_guard`）：盘点 `pool3`（1,502）、`r1`（720）、`bg-G`、`bg-MG`（共 606）及 `stage C` 旧 15 基主集（1,800，显式排除 180 套 `hinge twin`）上 `K0, N, T, __nodes.tsv` 的现存覆盖率；登记 `stage C` 中尚待补跑的 `N` 与 `default` 臂行数；统计 `K0` 的 `start_share` 与 $\bar{f}_{K,0} / f_0$ 分布。 | `pool3` 与 `stage C` oracle 臂已存 `K0`、`T` 与原报告计数 100% 吻合（不吻合即停机）；精确生成 `stage C` 试点所需补跑清单。 | 编写：Sonnet · medium<br>隔离审计：Opus · high<br>RED 运行：Sonnet · low |
| **0.3 冻结“无掏空”双阶段基景观划分（360 套试点）** | 按确定性键 `UA|split|<group>|<base_seed>` 的 SHA-256 排序，对基景观做一次性正交划分（**修复审阅项 M1**）：<br>• `pool3`（23 基）：**2A 试点取前 8 基**（每基均衡抽 15 套 = **120 套**）→ **2B 独立留出集保留 15 基**（满足 Package D $\ge 10$ 与 Package E 99% $\ge 8$）；<br>• `stage C`（15 旧基）：**2A 试点取前 6 基**（5 耦合档 × 2 事件 × 3 设计 = **180 套**，满足 2A 95% `min_base = 6`）→ **2B 独立留出集保留 9 旧基**（满足 Package E 99% $\ge 8$；A4 新 10 基就绪后达 19 基）；<br>• 无驱动护栏（分立不混池）：`bg-G`（9 基）与 `bg-MG`（12 基）在 **2A 各取前 6 基**（每基抽 5 套，各 30 套 = **60 套**，各自满足 95% `min_base = 6`）；2B 在全量 9 基 / 12 基上做严苛护栏检验（`bg-MG` 并列留出 6 基）。 | 合计 **360 套**写入 `design/tables/ua_pilot_360.tsv` 并锁 SHA-256；每行经 `kn_dev_rows()` 验证为 `development` 且零 `hinge twin`。 | 编写：Sonnet · medium<br>审计：Opus · high |
| **0.4 Track 0 既有包选项整理** | 编写 `design/D_UA_TRACK0.md`，系统梳理无需改包即可提升精度的四项既有杠杆（`balance_level = "free"`、`initial_state = "free"`、多时间点 `anchored/state_space/pairwise`、`fit_sparse_joint_cohort`），并将前两项纳入 2A default 臂实测对照。 | 文档经审查冻结。 | 编写：Sonnet · medium<br>审阅：Opus · high |

---

### 阶段 1：双轴缺口精确拆解（零重拟合模型）

#### 3.2.1 轴 II 预测缺口拆解（承接 [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) + 同分母 `N-g0`）

1. **全量四成员（约 3,300 套：`pool3` 1,502 + `stage C` 旧 15 基 1,800 主集中 `K0` 有预测者，oracle 臂）**：
   运行 `T-start`、`T-map`、`N-map`、`K-filled`（引擎、5 粒种子、`beta_forecast`、时距 `11/26/70` 与 `K0/T/N` 完全一致；`stage C` 上若 `Amendment 4` 尚未产出 `N`，先在所需有效行补跑 `ref_neutral`）。
2. **360 套试点增跑尺度剥离成员（决策项 `Q1`）**：
   在 360 套试点集上额外运行 **`N-g0`**（全参考集 `U` 存活核型赋常数分裂率 $\bar{f}_{K,0}$）与 **`N-map-g0`**（`K0` 地图上赋常数 $\bar{f}_{K,0}$），其中 $\bar{f}_{K,0} = \sum_{k \in M_{K0}} x_{0,k} f_{K0}(k)$ 为 `K0` 地图上归一化起点权重 $x_0$ 加权的导出分裂率均值。
3. **异常地图与零起点细胞的确定性边界规则（修复审阅项 M5）**：
   - 当 `K0` 状态为 `"fit has no map"`（无核型达到 `minobs = 10`）时：`T-start, T-map, N-map, N-g0, N-map-g0, K-filled` 均登记状态 `"K0 fit has no map"`；
   - 当 `K0` 有地图但 `start_share == 0`（`"no start cell on the map"`）时：`T-start, T-map, N-map, N-map-g0` 登记 `"no start cell on K0 map"`；`K-filled` 与 `N-g0` 取 `K0` 地图中 `fq` 行的等权均值作为 $\bar{f}_{K,0}$ 并单独打标 `fallback_fq_mean = TRUE`（主完全配对分解仅统计 `K0` 原本有效的交集单元，E1 第二口径对一切缺失统一回退为 `P`）。
4. **双序恒等分解（仅在同一有效单元列表上用基景观算术均值算份额，中位数旁列）**：
   - 真值缺口（全量 & 试点）：$T - K_0 = (T - T\text{-start}) + (T\text{-start} - T\text{-map}) + (T\text{-map} - K_0)$，并旁列 $N - N\text{-map}$ 量化顺序交互效应；
   - 中性缺口（360 套试点同分母）：$N - K_0 = (N - N\text{-}g_0) + (N\text{-}g_0 - N\text{-map-}g_0) + (N\text{-map-}g_0 - K_0)$。

#### 3.2.2 轴 I 景观误差源零模拟归因（直接读取已存 fit 与 `__nodes.tsv`，`< 5` CPU-h）

编写经审计只读脚本 `R/kn_ua_axis1_profile.R`，在 `pool3`、`stage C` 及 `bg-G`/`bg-MG` 上一次性量化当前 `K0` 在轴 I 的五大误差构成：(1) `fit$dropped` 域外压平占比与 RMSE 份额；(2) `U0` 单侧事件对侧错低率与符号反转率；(3) `y0 == 0` 新崛起 major 占大步总能量 $\sum \Delta r^2$ 份额及 `R-large` 缺口；(4) 按远端细胞数 $c \in \{0, 1, 2\text{--}4, 5\text{--}19, \ge 20\}$ 分层的 `R-large` 与 `R-small`；(5) 1 步邻域残差均值随 $\beta \cdot \Delta t$（`r1..lit3` × `11,26,70` 天）的漂移曲线。

- **步骤闭环**：设计规格冻结 → 代码编写（Sonnet · high）→ 独立代码与隔离审计（Opus · high）→ 80 套小试校验按位恒等 → RED 数组运行（Sonnet · low）→ 独立复算脚本核对至 $10^{-12}$（Sonnet · medium）→ **门控 `G-UA-1` 停机交 Tao 审阅**。

---

### 阶段 2（2A 试点 → 2B 全量）：预测端四因子无泄露改造

#### 3.3.1 回归验证版重拟与双尺度抽样包 `ua_bundle`（修复审阅项 C1、G2）

编写新插件 `R/kn_ua_fit.R`（`needs_truth = FALSE`）：
1. 以与已存 `K0` **完全相同的种子、输入计数、时间与 `beta`** 调用 `karst::fit_sparse_joint()`；
2. **硬性回归锁**：在原 `R_d` 上调用 `as_alfak()` 导出的 `map$mean` 须与已存 `K0` 在同架构节点**按位一致**（跨节点 $\le 10^{-8}$），不一致立即报错退出（exit 1）；在 `stage C` 的 `default` 臂及 `balance_level = "free"`、`initial_state = "free"` 臂上同步保存 `__nodes.tsv` 节点预测供轴 I 评分；
3. 在无泄露用户可见支撑 $M_{\text{ext}} = R_d \cup P_0$ 上（即使某数据集无核型达 `minobs = 10` 导致 `R_d = \emptyset`，只要 `fit` 成功仍可对 $P_0$ 预测！），采用带安全正下界保护的外流除数 $v_i = \max(2 P_{ii} - 1, 0.05)$（触发下界时记入 `diagnostics$low_self_prob_count`），同时导出两套 $M = 50$ 组（25 对正负对称镜像）联合后验抽样：
   - **`draws_model`（纯模型后验抽样）**：由 `solver$draw(25)` 生成潜变量偏差，**不加 `extra` 校准膨胀项**（对应 `relative_sd_model`），由此直接计算各核型相对起点加权均值 $\bar{f}_0^{(m)}$ 的纯模型后验标准差 `sd_model_x0`；
   - **`draws_cal`（校准膨胀抽样）**：标准 `as_alfak()` 含 `extra` 膨胀项（对应 `relative_sd`）的对称抽样；
   - 同时保留两种绝对分裂率基线：`mean_g0`（`n0 = 5e4, nb = 2e6`）与 `mean_model`（`n0 = NULL, nb = NULL`）。

#### 3.3.2 预测端四因子精确定义（全部零泄露、事前冻结）

1. **F1 — 用户可见全起点支撑扩展（修复审阅项 C3）**
   - `F1a (K-filled)`：支撑 $R_d \cup P_0$，对 $P_0 \setminus R_d$ 赋常数 $\bar{f}_{K,0}$；
   - `F1b (K-start-pred)`：支撑 $M_{\text{ext}} = R_d \cup P_0$（100% 仅由训练计数与起点计数决定，**绝不读取 `U`**，且由 `kn_e2_support` 构造定理 100% 满足 $M_{\text{ext}} \subseteq U$），对全部节点使用模型预测值（含拯救 `K0` 因无 `minobs = 10` 而无地图的数据集）。
2. **F2 — 基于纯模型精度的选择性收缩（修复审阅项 C1，仅作轴 II 预测算子）**
   - 令 $\bar{f}_0 = \sum_{j \in P_0} x_{0,j} \hat{f}_j$，$\delta_i = \hat{f}_i - \bar{f}_0$，**分母严格采用纯模型后验标准差** $s_{i,\text{model}} = \texttt{sd\_model\_x0}_i$，信噪比：
     $$z_i = \frac{|\delta_i|}{\max(s_{i,\text{model}},\, 10^{-8})}$$
     *(注：因不含 `deficit * |\delta_i|` 项，高深度确定 major 的 $z_i$ 可达 $8\text{--}30$，权重 $w_i \to 0.97\text{--}0.998$ 几乎零损；而 0/1 细胞噪声小步 $z_i \lesssim 1.2$ 被精准归零回中性 $\bar{f}_0$。步骤 2A.1 在跑传播前先输出 360 套试点上 $z_i$ 在 major / 已观测 minor / 未观测邻域的分位数核验单。)*
   - 收缩中心 $\tilde{f}_i = \bar{f}_0 + w_i \delta_i$；与 F3 联用时同步缩放抽样波动 $\tilde{f}_i^{(m)} = \tilde{f}_i + \sqrt{w_i}(f_i^{(m)} - \hat{f}_i)$：
     - **`F2-JS`**：$w_i = \max(0,\, 1 - c / z_i^2)$，主设 $c = 2$（附敏 $c = 1, 4$）；
     - **`F2-Tier`**：域内已观测节点用 $c = 2$；域内未观测邻域与域外节点用 $c = 4$，且对未观测节点的负向偏移施加下界 $\tilde{\delta}_i \ge -\max(2 s_{i,\text{model}},\, 0.05)$，防止 `shell` 与 `U0` 压死潜在新克隆。
3. **F3 — 后验预测平均传播（PPP：对比模型不确定度 vs 校准不确定度，修复审阅项 C1、C3）**
   - **`F3-DET`（一次建核批量条件期望传播器）**：新建带原哈希标注的 `src/kn_ua_det.cpp`（基于 [fp_det.cpp](p1_fixed_propagation_20261123_143418/scripts/fp_det.cpp)），**每个 `(dataset, E, beta)` 仅调用一次 `build_kernel()`** 并一次性并行/批量推进 `nE × M` 速率矩阵；参数严格锁定 `KE2$abm`（`pop_size = 2e5, max_pop = 2e7, dt = 0.1, cull = 0.01`），且在步骤 2A.1 单元测试中与 `alfakR::predict_evo`（`f93b2d2`）逐项核对零体拷贝存活与初值取整规则。分别评估：`DET-1`（单点均值）、`DET-20-model`（20 组 `draws_model`）、`DET-20-cal`（20 组 `draws_cal`；另抽 60 套核验 $M = 50$ 与 $M = 20$ 的 `LS` 差 $\le 0.005$）。
   - **`F3-ABM`（原生随机引擎后验积分）**：沿用 `alfakR::predict_evo(ABM)`，$M = 20$ 组抽样 × 1 粒确定性种子/组（键 `UA|ppp_abm|<dataset_id>|<m>`），在筛选出的关键臂上评估以与 `K0/N/T` 保持 100% 同引擎可比。
4. **F4 — 绝对分裂率尺度校准**：对比 `mean_g0`（`n0 = 5e4, nb = 2e6`）与 `mean_model`（`n0 = NULL, nb = NULL`）。

#### 3.3.3 算力精简且信息完整的 2A 消融设计（修复审阅项 G1）

为避免高价 20-seed ABM 组合冗余膨胀算力，采用**“低成本引擎全因子对决 + 原生 ABM 关键锚点确认”**两层矩阵（360 套试点）：
1. **Oracle 臂低成本全矩阵（全部在 `DET` 与 5-seed `ABM` 上运行，成本极低）**：
   - 5-seed ABM 臂（4 条）：`F1a`、`F1b`、`F1b+F2JS2`、`F1b+F2Tier`（并附 `F2JS1`、`F2JS4` 于 `DET-1` 上快测）；
   - `F3-DET` 臂（6 条）：`F1b+DET1`、`F1b+DET20-model`、`F1b+DET20-cal`、`F1b+F2JS2+DET20-model`、`F1b+F2Tier+DET20-model`、`F1b+F2JS2+DET20-model+F4model`。
2. **Oracle 臂原生 `ABM-20` 关键锚点（仅 3 条，精确锁定原生引擎下的 PPP 与组合净收益）**：
   - `F1b+ABM20-model`、`F1b+ABM20-cal`、`F1b+[DET 最优 F2]+ABM20-model`。
3. **Default 臂（`beta = 5e-5`）与 Track 0 双轴对照（360 套）**：
   - 拟合端跑 3 条：`K0-def`（补齐 `stage C` 试点缺失部分）、`K0-def + balance_level="free"`、`K0-def + initial_state="free"` —— **首先在轴 I 上直接对比三者在 `beta` 错配下的 1 步邻域方向精度与 RMSE**！
   - 预测端跑 4 条：`K0-def`、Oracle 胜出的最佳预测端配置（分别配 `K0-def` 与配 `balance_level="free"` 拟合）、以及 `N-def`（补齐 `stage C` 试点缺失部分）。

- **计时批与真实预算核定**：提交主数组前先跑 **40 套盲态计时批**标定单价；按 `L2D_hpc_actual` 实测外推，上述精简后 2A 全套（含 `stage C` 试点补跑 `N` 与 `default`）预计为 **650–1,050 CPU-hours**（计时批结果若超上限则自动重报 Tao 审批）。

#### 3.3.4 门控 `G-UA-2A` 与阶段 2B 全量独立验证

- **晋级 2B 标准**：通过第 2.3 节全部双轴护栏；在 `pool3`（8 基）与 `stage C`（6 基）上相对 `K0` 的 `LS` 95% 区间均 $> 0$ 且增益 $\ge +0.10\text{ nat/cell}$（或收复 $\ge 25\%$ `T − K0` 缺口），且 `K_new − N` 缺口收窄 $\ge 50\%$。锁定 **至多 2 个冻结配置**（1 个原生 ABM 配置 + 1 个 DET 配置，零参数微调）。
- **阶段 2B（Tao 放行后执行）**：
  - **主确证性开发读数（完全未参与 2A 筛查的独立留出基景观）**：`pool3` 留出 **15 个基景观** + `stage C` 留出 **9 个旧基景观**（若 A4 新 10 基已就绪则为 **19 个基景观**），彻底消除 2A 多臂择优偏差！
  - **全开发集读数（旁列）**：`pool3` 全部 23 基 + `stage C` 全部 15（或 25）基 + 分立无驱动护栏 `bg-G`（9 基）与 `bg-MG`（12 基），oracle 与 default 双臂，并同口径对比 `K0`、`N`、`T` 与 `A*`（alfak 交叉拟合最优版）。
  - **预算核定**：重拟导出 `ua_bundle` 约 `60–90` CPU-h；若跑 `DET-20` 胜出者双臂约 `300–600` CPU-h；若跑 `ABM-20` 胜出者双臂（约 7,800 次运行）按实测核定为 **`2,200–3,200` CPU-h**（以 2A 实测单价为准）。
- **门控 `G-UA-2B`**：由 Tao 审定预测层最终配置，并选择放行阶段 3 的模型层模块。

---

### 阶段 3：景观模型层系统升级（主攻轴 I 数值 & 方向精度，联动阶段 2 预测层测轴 II）

#### 3.4.1 Tier 1：主线模型升级（每个模块先过单模块校验与 360 套双轴试点，过线再入组合栈）

1. **M1 — P2 域外已观测核型趋势恢复（`C1` / `T`）**（修复审阅项 G2）
   - 在隔离构建 `build/ua_p2/` 中，为 `predict.karst_sparse_joint_fit()`（[../R/sparse-joint.R](../R/sparse-joint.R) 第 1427 行）及 `sparse_joint_relative_draws()` 增加参数 `dropped_mode = c("level", "trend_centered", "trend")`（默认 `"level"` 保证按位恒等）。
   - `"trend_centered"` 实现已通过独立 GRF 确认的去中心化剂量+曲率趋势预测，并将趋势协方差矩阵 `trend$covariance` 完整传入 `draws_model` 与 `draws_cal`。
   - **双轴判据**：`fit$dropped` 子集上轴 I `Spearman` 显著 $> 0$ 且平滑景观 RMSE 下降；无驱动 `bg-G`/`bg-MG` 无害；在低 `start_share` 数据集上改善轴 II `F1b` 的 `LS` 或 `W1`。

2. **M2 — L2d 解耦染色体趋势（`U2/U3/U4`）与分染色体错配率（`stage M1`）**
   - 直接复用 `Amendment 4` 已构建的 `lib_l2d_form3`（优先零成本的 `U2` 及 `A4` 胜出形式）与 `kn_l2d_rate.patch`（`W-len / W-lin`），不重复建轮子；将其输出接入阶段 2 冻结的新预测层，检验消除对侧错低（`14.7% → 2.9%`）与长度偏置在无 Reach 截断遮蔽下的真实轴 I + 轴 II 收益。

3. **M3 — O-L1e 对数凹双曲残差先验（`H-κ / H-a`）**
   - 严格服从 [PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md) 的 `G-L1e-1 / G-L1e-2` 门控；一旦双曲先验在 `build/d2e/` 上通过轴 I 相对判据（拉高 `R-large`、各距离 RMSE 比 $\le 1.02$、单峰稳定），立即接入阶段 2 预测层测试“保大步 + 抑小步噪声”的双轴协同增益。

4. **M4 — `INIT-0`：`t0 = 0` 新崛起 major 深度自适应初态与 `balance` 供血解耦（修复审阅项 M3）**
   - 先与阶段 2A 并行起草数学设计笔记 `design/D_UA_INIT0.md`（独立数学审计，零 HPC 算力），对照 `beyond_prior` 的 `K1a / K1a_wide / B7b` 精确处理两层机制（仅作用于 `y0 == 0 & yk > 0` 的状态，严禁改动 `y0 > 0` 状态）：
     - **`M4a`（纯 R 层深度自适应初态先验，零 TMB C++ 修改）**：修复 `sparse_joint_initial_prior_matrix()` 第 190 行将 `y0 == 0` 崛起 major 覆写为 `log(yk * N0 / Nk)` 的偏置，对比：(i) 恢复与未见态一致的深度缩放先验 $\log(N_0) + \mu_{\text{freq}}$（配宽右尾 `sd = 3.5` 以兼容浅深度漏检）；(ii) 深度感知检测限封顶 $\min\!\bigl(\log(y_k N_0/N_k),\; \log(\max(0.25,\, 0.002 N_0))\bigr)$；
     - **`M4b`（隔离 TMB 层 `build/ua_init0/`：新崛起 `y0 == 0` major 解耦 `balance` 历史云供血）**：在 [../src/sparse_joint_model.h](../src/sparse_joint_model.h) 第 115 行中，检验对 `y0(p) == 0` 的新崛起 major 将其向邻域供血的有效累积历史从长 `history` 截断至区间尺度（或降权），避免强迫其在 `t0` 拥有本不存在的平衡突变云。
   - **双轴判据**：无 `y0 == 0` 崛起克隆的数据集按位恒等；`y0 == 0` 崛起 major 子层 `R-large` 提升 $\ge +0.08$；`bg-G` 与 `bg-MG` 各自 RMSE 增幅 $\le 1\%$ 且轴 II 不退化；并加测 `M4 + M3 (O-L1e)` 联合减害效应。

#### 3.4.2 Tier 2：深度机制专题（先过极低成本前导门控，严控复杂度）

5. **M5 — 稀疏节点 2D 局部条件 Gauss–Hermite 偏斜修正（`M5-cond`，修复审阅项 C4）**
   - **Step M5.0 前导可行性验证（随本方案放行，仅在 O-L1d 的 12 套冻结 pilot 上运行，`< 2` CPU-h，零 TMB 修改）**：
     1. 修正调用接口为 `objective$env$f(full_par, order = 0L)`；
     2. 在 12 套 pilot 上实测验证千维全局联合 PSIS 的 $\hat{k}$ 退化率，同时实现并测试 **2D 局部条件 Gauss–Hermite 求积（`M5-cond`）**：利用联合模式处的稀疏精度矩阵保持其余潜变量的条件高斯均值映射，仅对每个稀疏低计数节点（$y_{0,i} + y_{1,i} \le 2$）或 `flat_direction` 主导节点的局部二元潜变量 $(\zeta_i, g_i)$ 做 $5 \times 5$（敏测 $7 \times 7$）节点求积，求取精确条件偏斜修正后的后验均值 $\hat{g}_{i,\text{PM}}$ 与后验标准差 $\hat{s}_{i,\text{PM}}$。
   - **晋级条件**：仅当 `M5.0` 显示单套耗时 $\le 0.5\times$ 原拟合耗时、数值稳定且在稀疏节点上持续降低平方误差并改善区间覆盖时，经门控 `G-UA-2B` 批准后才在 360 套试点上评测双轴收益。

6. **M6 — 高 CIN × 长时距一阶前向截断诊断与保稀疏图局部二阶核（修复审阅项 M2、G2）**
   - **Step M6.1 前导诊断（随本方案放行，`< 5` CPU-h，零 TMB 修改）**：在 `r1, lit1, lit2, lit3, lit4` × `dt = 11, 26, 70` 天条件下，对比 [../src/sparse_joint_model.h](../src/sparse_joint_model.h)（第 9–11 行）一阶公式与含 2 步缓冲壳的精确多子步递推的预期计数相对误差及 1 步邻域反推适应度偏差。
   - **Step M6.2 隔离实现硬约束（仅当 M6.1 证实 `lit3/lit4` 存在 $>5\%$ 系统适应度偏差时由门控放行）**：**严禁在 TMB 内做多步状态向量递推**（防止同一 major 的 44 个邻域在 Hessian 中稠密化及边界吸收漏失）；仅允许实现**零新增 Hessian 非零元的局部解析二阶修正**（仅更新对角自回流项 $i \to k \to i$ 与既有稀疏边 $(p, j) \in E_D$ 上的解析二步路径权重）。

7. **M7 — 零外层超参外部生物学先验偏移（M7a）与多点/合批低维负荷特征（M7b）（修复审阅项 M4）**
   - **M7a（面向突破 T4 未观测端零方向瓶颈）**：为消除与 22 列 `dx` 的线性共线及 1-df 外层方差不稳定性，将标准化染色体外部得分 $s_c$（$\sum_c s_c = 0, \frac{1}{C}\sum_c s_c^2 = 1$）建模为**剂量系数（或 L2d 步长系数）的分层先验均值偏移** $\beta_{\text{chr}, c} \sim \mathcal{N}(\alpha s_c, \sigma_1^2)$，标量斜率 $\alpha \sim \mathcal{N}(0, \sigma_\alpha^2)$ 放入内层 `random` 由 Newton 直接求解（**零新增外层 `nlminb` 超参数、严格对数凹**）。先在 360 套试点上做三档合成对照（相关 $r \approx 0.7$、弱相关 $r \approx 0.3$、纯随机/反向 $r = 0, -0.5$），要求相关时显著拉升 T4 方向精度，纯随机/反向时 RMSE 与 `LS` 恶化 $\le 1\%$。
   - **M7b**：明确禁止在两时间点下放开 231 对两两交互；仅在多时间点（$\ge 3$ 点）或合批队列上测试 1–2 个低维全局非整倍性负荷特征（激活预留 `coef_group == 3`）对 `ctx` 景观的增益。

#### 3.4.3 Step 3-Stack：组合栈与双轴留一消融（Leave-One-Module-Out）

将阶段 2 冻结预测层与阶段 3 过门控模块组合成 `KARST-Next`，在 **2B 的独立留出基景观集（`pool3` 15 基 + `stage C` 9/19 基）** 及全开发集（含分立 `bg-G` / `bg-MG`，双臂）上执行逐模块留一消融：在轴 I 和轴 II 均无实质净增量的模块一律剔除。

---

### 阶段 4：独立复算、终审与封存确认方案起草（仅在 `G-UA-3` 后启动）

1. 另一代理编写独立脚本从原始 `.rds` 重算阶段 2B 与 Step 3-Stack 全部双轴决定表，容差 $\le 10^{-12}$。
2. 独立终审代理核查全链路隔离日志、哈希链、缺失率与预注册规则零偏移。
3. 向 Tao 提交两份独立审批草案：(a) 唯一冻结栈 `KARST-Next` 在未拆封 `karst_next` confirmation split 上的确证评估方案；(b) 100% 向后兼容的生产包升级 PR 规格（默认参数保持与现版按位一致）。

---

## 4. 明确排除的路线（已证伪，严禁重复投入）

- 从两时间点计数反估 `beta`；两时间点加漂移 / NB1 过离散参数；全局标量收缩 `S(s)` 或预测后线性混合 `W`；反向推算起点下界（Package S）；非对数凹重尾残差先验（Student-t / 混合 / Horseshoe）；激进驱动筛查（`K0c`）；两步拟合域（`E2`）；两时间点下放开 231 对染色体交互；TMB 内破坏稀疏 Hessian 的多步稠密前向递推；千维潜空间全局联合重要性抽样；Shell-2/均值回归（R3/R9）、局部尺度（L3）、`ρ = 1` 父子中心化（L4）、`nlminb` 重启。

---

## 5. 核实后的算力预算与停机规则（修复审阅项 G1）

### 5.1 算力预算（基于 `L2D_hpc_actual` 实测单价核算，每阶段先跑 40 套计时批校准）

| 阶段 | 工作内容 | 预计 CPU-hours | 上限预算 | 放行节点 |
|---|---|---:|---:|---|
| **阶段 0** | 台账盘点、无掏空 360 套试点冻结、Track 0 笔记 | `< 2` | `5` | 本次审批放行 |
| **阶段 1** | `PLAN_L2d_GAP` 4 成员 + `stage C` 所需 `N` 补齐 + 360 套 `N-g0/N-map-g0` + 轴 I 归因 | `1,800 – 2,200` | `3,800` | 本次审批放行 |
| **阶段 2A** | 360 套双臂重拟导出 + 精简版预测消融（DET 全矩阵 + 5-seed ABM + 3 条 ABM-20 锚点 + default/Track 0） | `650 – 1,050` | `1,500` | 本次审批放行（40 套计时批先行） |
| **前导诊断** | `M5.0`（12 套 2D 求积验证）+ `M6.1`（一阶截断误差计算）+ `D_UA_INIT0.md` 数学设计 | `< 10` | `20` | 本次审批放行 |
| **阶段 2B** | 胜出预测层在留出独立基景观 + 全开发集双臂评估 | DET: `350 – 650`<br>ABM-20: `2,200 – 3,200` | DET: `1,000`<br>ABM-20: `4,500` | **门控 `G-UA-2A` 审批后** |
| **阶段 3** | M1–M7 过门控模块 360 套试点及 Step 3-Stack 组合留一消融 | `150 – 400` / 试点模块（Stack 届时按实测重报） | 门控逐项核定 | **门控 `G-UA-2B` 审批后** |

### 5.2 硬停机规则（Standing Stops）

1. 任何 `kn_boot_guard` 或 `kn_split_guard` 触发拦截，或发现任何非 `development` 路径 / 真实数据路径；
2. 任何回归恒等检验失败（已存 `T/N/K0` 复现差异、重拟 `K0` 偏离已存 `map$mean`、新开关关闭未按位恒等、阶段 1 分解残差 $> 10^{-12}$）；
3. 任一数组任务失败率 $> 5\%$，或单条参考线异常失败；
4. 计时批重估预算高于本表上限，或运行中 25% 进度 / 结束时 `sacct` 超过登记估算的 **1.5 倍**；
5. Mac 可用磁盘 `< 300 MiB`；
6. 需要更改任何已冻结定义、常数、抽样列表或判定词规则；
7. 到达门控 `G-UA-1`、`G-UA-2A`、`G-UA-2B`、`G-UA-3`。

---

## 6. 新建文件清单（统一收归 `dev/karst_next_20261205_1433/`，Add-Only）

- `dev/PLAN_FORECAST_IMPROVEMENT_20261224_r2.md`（本文件）与 `dev/REVIEW_PLAN_FORECAST_IMPROVEMENT_20261224.md`（审阅报告）
- `dev/karst_next_20261205_1433/design/`：`D_UA_TRACK0.md`、`D_UA_STAGE1_2A.md`、`D_UA_INIT0.md`、`D_UA_M5_COND.md`、`D_UA_M6_DIAG.md`、`D_UA_M7_PRIOR.md`、`tables/ua_pilot_360.tsv`
- `dev/karst_next_20261205_1433/R/`：`kn_ua_inventory.R`、`l2d_gap_*.R`、`kn_ua_axis1_profile.R`、`kn_ua_fit.R`、`kn_ua_shrink.R`、`kn_ua_propagate.R`、`kn_ua_m5_cond.R`、`kn_ua_m6_diag.R`、`kn_ua_score.R`、`kn_ua_recompute.R`
- `dev/karst_next_20261205_1433/src/`（或 `patches/ua/`）：`kn_ua_det.cpp`（一次建核批量条件期望传播器，带 `fp_det.cpp` 原哈希标注）
- `dev/karst_next_20261205_1433/R/tests/`：`test_l2d_gap.R`、`test_kn_ua_fit_shrink.R`、`test_kn_ua_det.R`、`test_kn_ua_score.R`
- `dev/karst_next_20261205_1433/hpc/`：`ua_*.sh`；阶段 3 按门控创建 `build/ua_p2/`、`build/ua_init0/`、`build/ua_substep/`、`build/ua_extprior/`

---

## 7. 待 Tao 审批的决策项（直接批准则按默认项启动本次放行范围）

| 编号 | 决策问题 | 推荐默认项 | 备选项 |
|---|---|---|---|
| **Q1** | 阶段 1 中 `N-g0 / N-map-g0`（分裂率尺度剥离）的运行范围？ | **仅在 360 套共享试点上同分母运行**（仅增 ~120 CPU-h；若 Scale 份额 $> 10\%$ 再议扩量） | 全量 3,300 套均跑（+~1,000 CPU-h）；或不跑 |
| **Q2** | `stage C` 上阶段 1 与 2A 所需的 `N` 与 `default` 臂记录如何获取？ | **若 `Amendment 4` 已跑出则直接校验复用，未跑出的行由本方案在旧 15 基（阶段 1 补 `N`，2A 试点 180 套补 `default`）自给生成**，消除排期死锁 | 等待 `Amendment 4` 阶段 2 全部跑完后再启动 `stage C` 部分 |
| **Q3** | 阶段 2A/2B 的基景观正交划分方案？ | **采用 0.3 节无掏空划分**（2A：`pool3` 8 基 + `stage C` 6 基 + 分立 `bg-G` 6 基 / `bg-MG` 6 基 = 360 套；2B 留出 15 基与 9/19 基作无偏独立验证） | 不留出独立基景观，2A 在全基景观内每基抽少量设计，2B 全集读取但标注含 2A 样本 |
| **Q4** | 阶段 2A 是否同步测试一次建核批量确定性传播器 `F3-DET` 及 `PPP-model vs PPP-cal` 对照？ | **是**（可低成本完成 F1/F2 参数对决，并验证校准膨胀 `deficit = 1.1` 是否在指数传播中制造假赢家） | 仅使用原生 ABM 引擎跑 `draws_cal` |
| **Q5** | 本次是否一并放行两项极低成本前导工作（`M5.0` 12 套 2D 局部求积验证 + `M6.1` 一阶截断误差计算，合计 `< 10` CPU-h）及 `D_UA_INIT0.md` 数学设计笔记？ | **是**（零 TMB 修改、极低算力，在 `G-UA-2B` 前摸清 Tier 2 真实可行性） | 延后至阶段 2B 结束后再启动 |
| **Q6** | M7a（零外层超参的剂量先验均值偏移外部特征）是否保留在阶段 3 候选池？ | **保留，在阶段 3 先做三档合成相关性与反向无害验证** | 本轮仅限纯计数推断，移除 M7a |
