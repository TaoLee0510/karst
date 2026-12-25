# KARST 两时间点精度提升方案 / Plan to improve KARST's accuracy on two-time-point data

- **作者 / Author**：Claude（主会话 / main session），2026-12-25，应 Tao 的要求 / at Tao's request
- **状态 / Status**：提议，未批准。没有派发任何步骤，没有提交任何作业，没有写实验代码，没有改动生产包。/ Proposed, not approved. No step is dispatched, no job submitted, no experiment code written, the production package untouched.
- **来源 / Basis**：Neon 的 r3 方案和三轮审阅。批准后取代 r3。/ Neon's r3 and three review rounds. If approved it replaces r3.
- **方案文本规则 / Plan text rule**：开发者、运行代理和审计人只读本文件。r1、r2、r3 和各轮审阅不作交接材料（先例：[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 555 行）。/ Developers, run agents and auditors read this file only. r1, r2, r3 and the reviews are not briefing material (precedent: [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) line 555).
- **证据 / Evidence**：只用本研究的模拟、包源码（`../R/`、`../src/`）、`dev/karst_next_20261205_1433/` 内的计划与代码、数学。不含任何真实数据结论。/ Only this study's simulations, the package source (`../R/`, `../src/`), plans and code inside `dev/karst_next_20261205_1433/`, and mathematics. No real-data finding.
- **本次批准放行的范围 / What approval releases**：阶段 0、阶段 1、前导诊断 P1–P3，以及阶段 2A-1 的规格、编码、单测和计时批（步骤 2A.1–2A.4）。从 2A-1 主跑起，每一段都要在它前面的门控由 Tao 单独放行。/ Stage 0, stage 1, the pre-diagnostics P1–P3, and the spec, code, unit tests and timing batch of stage 2A-1 (steps 2A.1–2A.4). From the main run of 2A-1 onward, each part needs Tao's own release at the gate before it.

---

## 1. 目标 / Goal

中文：在只有两个稀疏时间点的计数数据上，提高 KARST 的三种精度。两个时间点是数据本身的性质，也是本研究的设计前提（[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 282 行）：任何候选都不得拿两时间点的精度去换别处的收益。

English: To raise three kinds of accuracy of KARST on count data with only two sparse time points. Two time points are the nature of the data and the design premise of this study ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) line 282): no candidate may trade two-time-point accuracy for a gain elsewhere.

| 精度 / Accuracy | 问的是什么 / The question | 怎么量 / How it is measured |
|---|---|---|
| **方向精度 / Direction** | 哪个核型更适应：符号和排序对不对 / which karyotype is fitter: are signs and ranks right | Spearman 秩相关；一步邻边的符号准确率；单侧事件处未观测对侧的错低率；大步识别的 AUC / Spearman; sign accuracy of one-step pairs; wrongly-low rate on the unobserved opposite side of a one-sided event; AUC of large-step detection |
| **数值精度 / Numerical** | 适应度差的大小对不对 / are the sizes of fitness differences right | 距离 0、1、2 处的中心化 RMSE；大步恢复 `R-large`；小步误差 `R-small`；95% 区间覆盖率 / centred RMSE at distances 0, 1, 2; large-step recovery `R-large`; small-step error `R-small`; coverage of 95% intervals |
| **预测精度 / Forecast** | 11、26、70 天后的核型分布对不对 / is the karyotype distribution right after 11, 26 and 70 days | 逐细胞对数评分 `LS`；Fig. 2d；`W1`；逐 major 频率误差 / per-cell log score `LS`; Fig. 2d; `W1`; per-major frequency error |

中文：前两种合称“轴 I”（景观本身），第三种是“轴 II”（由景观向前外推）。量具沿用研究已有的评分代码：轴 I 用 [kn_measures.R](karst_next_20261205_1433/R/kn_measures.R)，轴 II 用 [kn_forecast_measures.R](karst_next_20261205_1433/R/kn_forecast_measures.R)。

English: The first two together are "axis I" (the landscape itself); the third is "axis II" (extrapolation forward from the landscape). The measures are those of the study's existing scorers: [kn_measures.R](karst_next_20261205_1433/R/kn_measures.R) for axis I and [kn_forecast_measures.R](karst_next_20261205_1433/R/kn_forecast_measures.R) for axis II.

---

## 2. 已知事实 / What is known

中文：下表全部来自开发集模拟或包源码，出处都在允许的目录内。

English: Everything below comes from development simulations or the package source, with sources inside the allowed roots.

| # | 事实 / Fact | 数值 / Size | 出处 / Source |
|---|---|---|---|
| K1 | 预测缺口：真景观减默认 KARST / forecast gap, true landscape minus default KARST | 自有景观 1.25；耦合景观 0.61–1.44 nat/细胞 / own 1.25; coupled 0.61–1.44 nat per cell | [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) 20 行 |
| K2 | 默认 KARST 减中性预测 / default KARST minus the neutral forecast | −0.28；−0.42 至 −0.66。默认 KARST 的预测不如“所有核型一样适应” / −0.28; −0.42 to −0.66. Default KARST forecasts worse than "all karyotypes equally fit" | 同上 21 行 |
| K3 | 默认地图保留的起点细胞 / starting cells the default's map holds | 43%–72%（15 个旧耦合基景观，无事件）；真景观和中性为 100% / 43%–72% (15 old coupled bases, no event); true landscape and neutral 100% | 同上 22 行 |
| K4 | 大步恢复 / large steps recovered | 0.33；两端都有数据时 0.42 / 0.33; 0.42 where both karyotypes have data | 同上 23 行 |
| K5 | 小步误差相对“无差异” / small-step error against "no difference" | 1.225：在小步上，预测“没有差别”比 KARST 准 / 1.225: on small steps, predicting "no difference" beats KARST | 同上 24 行 |
| K6 | 单侧事件的未观测对侧被错判为低 / the unobserved opposite side of a one-sided event wrongly called low | 0.147 对 0.029；22,594 个单侧单元中的 612 个，11 个基景观 / 0.147 against 0.029; 612 of 22,594 one-sided units, 11 bases | [PLAN_L2d_AMENDMENT_1_r2.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_1_r2.md) 157 行 |
| K7 | 首时点未见的 major 的真实期望计数 / true expected count at the first time point of majors unseen there | 33% 为 0，中位数 0.04，99% 低于 3.1；默认把它居中在约 5–10 个细胞 / 0 for 33%, median 0.04, below 3.1 for 99%; the default centres it at about 5–10 cells | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 230–233 行 |
| K8 | 给出真实初态时的上限 / ceiling with the true initial state | major 之间适应度差的恢复 +0.322（选择在首时点改变）、+0.137（选择自创始起）/ recovery of the fitness difference among majors +0.322 (selection changes at the first time point), +0.137 (from the founder) | 同上 190–192 行 |
| K9 | 一个已试过的初态形式 `K1a_wide` / a tried initial-state form, `K1a_wide` | 增益 0.179，但平稳数据上误差升 2.3%–3.7%，超过 2% 的限 / gains 0.179 but raises the error by 2.3%–3.7% on stationary data, over the 2% limit | 同上 199–201 行 |
| K10 | 模型自身的区间偏窄 / the model's own intervals are too narrow | 95% 区间覆盖约 3/4 的已观测核型和 1/2 的未观测核型；校准加 `floor = 0.009` 和 `deficit = 0.6 / 1.1` / 95% intervals cover about 3/4 of observed and 1/2 of unobserved karyotypes; calibration adds `floor = 0.009` and `deficit = 0.6 / 1.1` | [../R/sparse-joint.R](../R/sparse-joint.R) 337–346、362 行 |
| K11 | 拟合假定的分裂率水平 / division-rate level the fit assumes | `birth_rate = 1`（默认值，调用时没有传）/ `birth_rate = 1` (the default; the call passes none) | [kn_e2_fit.R](karst_next_20261205_1433/R/kn_e2_fit.R) 43 行；[../R/sparse-joint.R](../R/sparse-joint.R) 992 行 |
| K12 | 预测地图的分裂率水平 / division-rate level of the forecast map | `log(nb / n0) / Δt`，`n0 = 5e4`、`nb = 2e6`：训练间隔 11、26、70 天时为 0.335、0.142、0.053 / 天，相差 6.4 倍 / `log(nb / n0) / Δt` with `n0 = 5e4`, `nb = 2e6`: 0.335, 0.142, 0.053 per day at training intervals of 11, 26, 70 days, a 6.4-fold range | [../R/alfak-compat.R](../R/alfak-compat.R) 439 行；[kn_e2_lib.R](karst_next_20261205_1433/R/kn_e2_lib.R) 24 行 |
| K13 | 域外已观测核型的预测 / prediction for observed karyotypes outside the fit domain | 全部取同一个值 `observed_level` / all take one value, `observed_level` | [../R/sparse-joint.R](../R/sparse-joint.R) 1453–1456 行 |
| K14 | 观测设计 / observation designs | 九个两时间点设计：间隔 11、26、70 天 × 深度 65、220、640 个细胞；另有 4 点和 8 点序列各一个 / nine two-time-point designs: intervals 11, 26, 70 days × depths 65, 220, 640 cells; plus one 4-point and one 8-point series | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 699–700 行 |
| K15 | 开发数据 / development data | 自有 `pool3`：23 个基景观（按速率 8、7、8），1,502 套；耦合 `stage C`：15 个旧基景观（其中 5 个带 ABM-alfak 模拟器），主集 1,800 套，另有 180 套 hinge twin 不进主比较；无驱动对照 `bg-G` 9 个、`bg-MG` 12 个基景观 / own `pool3`: 23 bases (8, 7, 8 by rate), 1,502 sets; coupled `stage C`: 15 old bases (5 with the ABM-alfak simulator), 1,800 main sets, plus 180 hinge twins outside every main comparison; driver-free controls `bg-G` 9 and `bg-MG` 12 bases | [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) 16、79、261、296、436、547 行 |
| K16 | 已存的记录 / stored records | 自有：`K0`、`N`、`T` 都有；耦合：oracle 臂的 `K0` 和 `T` 有，`N` 和默认速率臂没有。地图只存了均值，没有存不确定度 / own: `K0`, `N`, `T` all there; coupled: `K0` and `T` of the oracle arm there, `N` and the default-rate arm missing. Maps store means only, no uncertainty | 同上 15–16 行；[kn_e2_fit.R](karst_next_20261205_1433/R/kn_e2_fit.R) 65–67 行 |
| K17 | 单价（每次预测 = 5 次运行）/ prices (one forecast = 5 runs) | `T` 0.27、`N` 0.30、`K0` 0.03 CPU-小时 / CPU-hours | [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) 118–123 行 |

中文：名称：`K0` 是默认 KARST，`N` 是中性预测，`T` 是用真景观做的预测。`R_d` 是默认地图（训练细胞数 ≥ 10 的核型及其两步以内的邻居），`P0` 是截断时刻有细胞的全部核型，`U` 是评分用的参照集。oracle 臂给方法真实的错分离率，默认臂给 `5e-5`。

English: Names: `K0` is default KARST, `N` the neutral forecast, `T` the forecast from the true landscape. `R_d` is the default map (karyotypes with 10 or more training cells and those up to two copy steps from them), `P0` all karyotypes with cells at the cutoff, `U` the reference set of the scorer. The oracle arm gives the methods the true missegregation rate; the default arm gives `5e-5`.

---

## 3. 问题与对策 / Problems and remedies

中文：把已知事实整理成九个问题。每个问题对应方案里的一个因子或模块；后面的步骤都指回这张表。

English: The known facts sort into nine problems. Each has one factor or module in the plan; the steps below refer back to this table.

| 代号 / Id | 问题 / Problem | 伤到哪种精度 / Accuracy it hurts | 对策 / Remedy | 在哪一步 / Where |
|---|---|---|---|---|
| **A** | 起点细胞被丢掉：不在地图上的起点细胞不参加预测（K3）/ starting cells are dropped: cells off the map take no part in the forecast (K3) | 预测 / forecast | `F1`：把地图扩到全部起点核型 / extend the map to every starting karyotype | 阶段 1、2A-1 |
| **B** | 分裂率水平随训练间隔变 6.4 倍，与拟合的假定不一致（K11、K12）/ the division-rate level changes 6.4-fold with the training interval and disagrees with what the fit assumed (K11, K12) | 预测 / forecast | `F4`：预测用拟合自己的水平 / forecast at the fit's own level | 阶段 2A-1 |
| **C** | 小步多是噪声（K5）/ small steps are mostly noise (K5) | 数值、预测 / numerical, forecast | `F2`：按信噪比收缩；`M3` / shrink by signal-to-noise; `M3` | 阶段 2A-2、3 |
| **D** | 大步被压到约三分之一（K4）/ large steps are shrunk to about a third (K4) | 数值 / numerical | `M3`（残差先验）、`M4`（初态）/ `M3` (residual prior), `M4` (initial state) | 阶段 3 |
| **E** | 方向错：对侧错低（K6）；域外核型被压平（K13）/ wrong direction: opposite side wrongly low (K6); karyotypes outside the domain flattened (K13) | 方向 / direction | `M2`（解耦趋势）；`F1c`、`M1`（域外趋势）/ `M2` (decoupled trend); `F1c`, `M1` (trend outside the domain) | 阶段 3；2A-1 |
| **F** | 崛起 major 的初态被放得太高（K7–K9）/ the initial state of risen majors is set too high (K7–K9) | 数值、方向 / numerical, direction | `M4`（`INIT-0`）| P2、阶段 3 |
| **G** | 不确定度偏窄，也没有传到预测里（K10）/ uncertainty is too narrow and is not carried into the forecast (K10) | 预测、覆盖率 / forecast, coverage | `F3`（后验平均预测）；`M5` / `F3` (posterior-averaged forecast); `M5` | 阶段 2A-2；P3、3 |
| **H** | 量具问题：参照的引擎和重复数不同；零概率格左右评分；确定性传播器未经验证 / measurement: references on another engine or replicate count; zero-probability cells drive the score; the deterministic propagator is unvalidated | 所有读数 / every reading | 同口径参照；诊断量 `K_h`；DET 三项检验 / matched references; the diagnostic `K_h`; three checks of DET | 阶段 2A-1 |
| **I** | 前向模型对错分离通量只取一阶，高速率、长间隔下的适用范围不清楚 / the forward model is first order in missegregation flux; its range of validity at high rates and long intervals is unknown | 数值 / numerical | `M6.1`：一张适用范围表，不做新核 / `M6.1`: a table of validity, no new kernel | P1 |

中文：顺序的道理：先量（阶段 1），再修不需要调参的预测端（2A-1），再试需要判断的预测端因子（2A-2），在没用过的基景观上验证（2B），最后才改模型（阶段 3）。预测端的修改不用重拟、便宜、用户马上能用；模型端的修改贵，并且要靠修好的预测端才能看清它对预测的真实作用。

English: Why this order: measure first (stage 1); then fix the forecast side where no tuning is needed (2A-1); then try the forecast-side factors that need judgement (2A-2); verify on bases not used so far (2B); change the model last (stage 3). Forecast-side changes need no refit, are cheap, and a user can have them at once; model changes are dear, and their real effect on forecasts shows only through a repaired forecast side.

---

## 路线图 / Roadmap

```
阶段 0   守卫 · 盘点 · 划分 · 既有选项笔记
Stage 0  guards · inventory · split · note on existing options
   │
阶段 1   缺口拆解（不重拟）           ║  P1 P2 P3 前导诊断 / pre-diagnostics
Stage 1  splitting the gap (no refit)  ║  2A.1–2A.4 规格 · 编码 · 计时批 / spec · code · timing batch
   │
  G1 ───── Tao
   │
阶段 2A-1   F4 水平 · F1 支撑 · DET 检验 · 同口径参照 · z 核验单
Stage 2A-1  F4 level · F1 support · DET checks · matched references · z check sheet
   │
 G2A1 ──── Tao
   │
阶段 2A-2   F2 收缩 · F3 后验平均 · 默认臂 · （条件触发）20 次 ABM
Stage 2A-2  F2 shrinkage · F3 posterior average · default arm · (conditional) 20-run ABM
   │
 G2A2 ──── Tao
   │
阶段 2B   留出基景观上验证
Stage 2B  verification on held-out bases
   │
  G2B ──── Tao
   │
阶段 3   模型模块 M4 · M2 · M3 · M1 · M5，逐个放行 → 组合与留一
Stage 3  model modules M4 · M2 · M3 · M1 · M5, released one by one → stack and leave-one-out
   │
  G3 ───── Tao
   │
阶段 4   独立复算 · 终审 · 两份草案
Stage 4  independent recomputation · final audit · two drafts
   │
  G4 ───── Tao
```

中文：右边一栏与阶段 1 同时进行的，只是 HPC 上的运行和只读的工作。写代码的步骤仍然排成一队，一个做完再做下一个。

English: What runs beside stage 1 in the right-hand column is HPC runs and read-only work only. Steps that write code still form one queue, each finished before the next starts.

---

## 4. 规则 / Rules

### 4.1 隔离与角色 / Isolation and roles

中文

- **不读真实数据。** 开发只读本研究的模拟、包源码、研究内的计划与代码、文献。真实数据的结论，无论出自哪份报告、计划、交接或记忆文件，都不能作为依据（[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 288 行）。
- **目录。** 新文件都放在 `dev/karst_next_20261205_1433/` 内，前缀 `kn_ua_*`、`ua_*`、`D_UA_*`。只新增，不改已有文件；要改已有逻辑就复制一份并在头部记原文件的 SHA-256。不 commit，不 push。
- **守卫。** 每个带 `split` 列的表只经 `R/kn_split_guard.R` 读取。读取种群、数据集、拟合或预测的脚本，先由另一代理审计，才能同步或读任何东西。
- **方法盲态。** 所有拟合和预测插件声明 `needs_truth = FALSE`：不读种群对象、真实适应度、未来目标计数，也不读评分用的参照集 `U` 及其种子。只有评分脚本和参照臂（`T`、`N` 一类）读真值。
- **两个不做。** 不从计数估计错分离率或噪声项，`beta` 默认 `5e-5`（[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 293 行）；Package S 已关闭，记录的分裂数不进拟合（294 行）。
- **角色。** 作者不做审计人。同一时刻至多一个高强度代理。改代码的步骤一个接一个做；只读的调研可以并行。任何代理都不打开记忆笔记；每个代理开工时检查自己上下文里的记忆索引有没有真实数据结论，并记“有”或“无”。
- **HPC。** 拟合、传播、重算都用 `sbatch` 在 RED 上跑：先登记估算，25% 进度和结束时核对 `sacct`，超过估算 1.5 倍就停。Mac 上只留代码、笔记和小于 20 MB 的汇总表。
- **模型分档。** 按 2026-12-20 的指令本研究不用 Fable（[PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) 69 行）：设计、数学、审计用 Opus 5.6 · high；难且牵涉多文件的实现用 Opus 5.6 · xhigh；要求清楚的实现和测试用 Sonnet 5.6 · high 或 medium；跑作业、核对哈希、整理表格用 Haiku 5.5 · low；主会话 Opus 5.6 · high，负责拆任务、写交接、核对、和 Tao 沟通。委派时按表里标的模型和强度传参。本方案不使用任何 iOS 或 Mac 模拟器，也不启动任何 App。

English

- **No real data.** Development reads this study's simulations, the package source, plans and code inside the study, and the literature. A finding from real data, whatever report, plan, handoff or memory file it comes from, is not admissible ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) line 288).
- **Folders.** New files go inside `dev/karst_next_20261205_1433/` with the prefixes `kn_ua_*`, `ua_*`, `D_UA_*`. Add only; no existing file is edited. To change existing logic, copy the file and record the original's SHA-256 in the header. No commit, no push.
- **Guards.** Every table with a `split` column is read only through `R/kn_split_guard.R`. A script that reads a population, data set, fit or forecast is audited by another agent before it is synced or reads anything.
- **Blind methods.** Every fit and forecast plug-in declares `needs_truth = FALSE`: no population object, no true fitness, no future target counts, and not the scorer's reference set `U` or its seed. Only the scorer and the reference arms (`T`, `N` and the like) read the truth.
- **Two things not done.** No estimate of the missegregation rate or of a noise term from the counts; `beta` is `5e-5` by default ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) line 293). Package S is closed; recorded divisions do not enter a fit (line 294).
- **Roles.** The author is never the auditor. At most one high-effort agent at a time. Steps that change code run one after another; read-only research may run in parallel. No agent opens memory notes; each agent checks at its start whether the memory index in its context holds a real-data finding and records "yes" or "no".
- **HPC.** Fits, propagation and recomputation run by `sbatch` on RED: estimate registered first, `sacct` checked at 25% and at the end, stop above 1.5 times the estimate. The Mac keeps code, notes and summary tables under 20 MB only.
- **Model tiers.** By the order of 2026-12-20 this study uses no Fable ([PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) line 69): design, mathematics and audit on Opus 5.6 · high; hard implementation across many files on Opus 5.6 · xhigh; well-specified implementation and tests on Sonnet 5.6 · high or medium; running jobs, checking hashes and collecting tables on Haiku 5.5 · low; the main session on Opus 5.6 · high, which splits tasks, writes handoffs, checks and talks to Tao. Delegation passes the model and effort given in the tables. This plan uses no iOS or Mac simulator and starts no app.

### 4.2 主读数只用两时间点设计 / Main readings use two-time-point designs only

中文：所有主读数和门控只在九个两时间点设计（`T2-i<a>-d<b>`）的数据集上判定。4 点和 8 点序列的数据集如果在某个集合里，只列在旁边，不进任何判定。试点抽样也只从这九个设计里抽。

English: Every main reading and gate is judged on data sets of the nine two-time-point designs (`T2-i<a>-d<b>`) only. Data sets of the 4-point and 8-point series, where a set holds them, are shown beside and enter no verdict. The pilot is drawn from the nine designs only.

### 4.3 判定词 / Verdict words

中文：沿用研究已有的词（[PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) 20–24、89 行）。差值先在基景观内取平均，再取基景观的中位数；区间来自 10,000 次整基景观重抽样，95%。**可获增益** `Γ` 是真景观的得分减对照的得分。`better`、`worse`、`no difference` 只在真景观的预测本身被证明胜过对照时才给；否则没有可获增益可量，只用后三个词。

| 词 / Word | 条件 / Condition |
|---|---|
| `better` | 整个区间在 0 之上，且差值大于 `Γ` 的 10% / the whole interval above 0 and the difference above 10% of `Γ` |
| `worse` | `better` 的镜像 / the mirror image |
| `no difference` | 整个区间落在 `Γ` 的 ±10% 之内 / the whole interval within ±10% of `Γ` |
| `ahead`、`behind` | 区间整个在 0 的一侧，但大小未定 / the interval wholly on one side of 0, size open |
| `not decided` | 其余 / anything else |
| `not read` | 基景观少于 6 个 / fewer than 6 base landscapes |

English: The study's existing words are used ([PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) lines 20–24, 89). A difference is averaged within base landscapes, then the median over bases is taken; the interval comes from 10,000 resamples of whole bases, 95%. The **possible gain** `Γ` is the score of the true landscape minus the comparator's. `better`, `worse` and `no difference` are given only where the forecast from the true landscape is itself shown to beat the comparator; otherwise there is no possible gain to measure by, and only the last three words are used.

### 4.4 同口径参照 / Matched references

中文：任何差值、`Γ`、“高于或低于中性”的判断，两边必须用同一个引擎、同样的重复次数。5 次 ABM 的臂对 5 次的 `K0`、`N`、`T`；确定性传播（DET）的臂对 DET 的 `K0`、`N`、`T`；20 次的臂对 20 次的对照。**理由：** 评分是 `log((1 − eps)·q + eps / S)`（[kn_forecast_measures.R](karst_next_20261205_1433/R/kn_forecast_measures.R) 154–160 行），平均的次数越多，零概率格越少，分数自己就会升。

English: For any difference, for `Γ`, and for "above or below neutral", both sides use the same engine and the same number of replicates. A 5-run ABM arm is compared with the 5-run `K0`, `N`, `T`; a deterministic (DET) arm with DET `K0`, `N`, `T`; a 20-run arm with 20-run comparators. **Reason:** the score is `log((1 − eps)·q + eps / S)` ([kn_forecast_measures.R](karst_next_20261205_1433/R/kn_forecast_measures.R) lines 154–160); the more runs are averaged, the fewer zero-probability cells there are, and the score rises by itself.

### 4.5 旁列表和诊断量 `K_h` / Side tables and the diagnostic `K_h`

中文

- **旁列表。** 轴 I 和轴 II 的每个主读数另列两张表：按九个设计（间隔 × 深度）；按“预测时距 / 训练间隔”分三档（< 1、1–3、> 3）。只描述，不给判定词，不加门控。**理由：** 两个时间点下，适应度差的估计是对数比的变化除以训练间隔，间隔越短误差越大；预测把这个误差乘上时距再取指数。这个比值决定景观能否胜过中性。
- **`K_h`。** 对一条预测臂，设它的地图为 `M`，地图上的值为 `f̂`，真值为 `f`，时距 `h` 处的真实频率为 `w`。取 `S = M ∩ {w > 0}`，`w̃ = w / Σ_S w`，`e = f̂ − f`：

  `K_h = log Σ_S w̃·exp(h·e) − h·Σ_S w̃·e`，`C_M = Σ_S w`

  如果真值和预测都只靠选择、从同一个起点、在同一个集合上演化，`K_h` 就是两者的 KL 散度，精确成立；`h·e` 很小时它约等于 `½·h²·Var(e)`。`C_M` 是地图覆盖的真实质量。
- **怎么用。** `LS` 变了而 `K_h` 没变，说明变化不是来自相对适应度更准，而是来自覆盖、零概率格或分裂率水平。`K_h` 对整体水平的平移几乎不变，也看不到错分离通量，所以它对 `F4` 是盲的。
- **可比性。** 比较两条地图不同的臂时，在两者公共的集合上各报一个 `K_h`，新增节点上另报一个。对后验平均的臂，`f̂` 取等效速率 `(1/h)·log mean_m exp(h·f^(m))`。
- `K_h` 只是诊断量，由评分脚本读真值算出，不出判定词。

English

- **Side tables.** Every main reading of axis I and axis II gets two more tables: by the nine designs (interval × depth); and by "forecast horizon over training interval" in three bins (< 1, 1–3, > 3). Descriptive only: no verdict word, no gate. **Reason:** with two time points the estimate of a fitness difference is the change of a log ratio divided by the training interval, so its error grows as the interval shrinks; a forecast multiplies that error by the horizon and exponentiates it. This ratio decides whether a landscape can beat neutral.
- **`K_h`.** For a forecast arm let `M` be its map, `f̂` the values on it, `f` the truth and `w` the true frequencies at horizon `h`. With `S = M ∩ {w > 0}`, `w̃ = w / Σ_S w` and `e = f̂ − f`:

  `K_h = log Σ_S w̃·exp(h·e) − h·Σ_S w̃·e`, `C_M = Σ_S w`

  If truth and forecast both evolve by selection alone, from the same start and on the same set, `K_h` is exactly their KL divergence; for small `h·e` it is about `½·h²·Var(e)`. `C_M` is the true mass the map covers.
- **Use.** If `LS` moves and `K_h` does not, the change does not come from more accurate relative fitness but from coverage, zero-probability cells or the division-rate level. `K_h` barely moves under a shift of the overall level and does not see missegregation flux, so it is blind to `F4`.
- **Comparability.** For two arms with different maps, report `K_h` of each on their common set and another on the added nodes. For a posterior-averaged arm, `f̂` is the effective rate `(1/h)·log mean_m exp(h·f^(m))`.
- `K_h` is a diagnostic computed by the scorer from the truth; it carries no verdict word.

### 4.6 护栏 / Guardrails

中文：任何一条不满足，候选就出局。前四条沿用研究已有的无害准则（[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 941–944 行）。

English: A candidate that fails any one is out. The first four are the study's existing no-harm criteria ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) lines 941–944).

| 代号 / Id | 护栏 / Guardrail | 管谁 / Applies to |
|---|---|---|
| N-a | 距离 0、1、2 处 RMSE 相对默认的比值 ≤ 1.02；距离 0 的 Spearman 不低 0.01 以上；覆盖率不低 0.02 以上 / RMSE ratio to the default ≤ 1.02 at distances 0, 1, 2; Spearman at distance 0 not lower by more than 0.01; coverage not lower by more than 0.02 | 改模型的模块 / model modules |
| N-b | 最短间隔（11 天）上：RMSE 比 ≤ 1.02；一步符号准确率不低 0.01 以上 / at the shortest interval (11 days): RMSE ratio ≤ 1.02; one-step sign accuracy not lower by more than 0.01 | 改模型的模块 / model modules |
| N-c | 拟合健康：失败不增加；收敛码 1 的占比至多高 0.05；中位耗时至多 2 倍 / fit health: no more failures; share of convergence code 1 at most 0.05 higher; median time at most double | 改模型的模块 / model modules |
| N-d | 无驱动对照上不造出大步：一步边相对零的 RMSE ≤ 默认的 1.02 倍；判为大步的占比至多高 0.01。`bg-G` 和 `bg-MG` 分开判，不混池 / no invented large steps on driver-free controls: one-step edge RMSE relative to zero ≤ 1.02 times the default's; share called large at most 0.01 higher. `bg-G` and `bg-MG` judged apart, never pooled | 改模型的模块 / model modules |
| F-a | `F2` 收缩后的节点 RMSE（距离 0、1、2）相对 `K0` 的比值 ≤ 1.02 / node RMSE after `F2` shrinkage (distances 0, 1, 2) relative to `K0` ≤ 1.02 | `F2` |
| F-b | 无驱动对照上，`LS` 相对同口径 `K0` 的差，其 95% 区间下限 ≥ −0.02 nat/细胞；`bg-G`、`bg-MG` 分开 / on driver-free controls the 95% lower bound of the `LS` difference to the matched `K0` is ≥ −0.02 nat per cell; `bg-G`, `bg-MG` apart | 预测端因子 / forecast factors |
| F-c | Fig. 2d 高于同口径 `N`（区间 > 0），相对同口径 `K0` 的降幅 ≤ 0.03；逐 major 误差变差不超过 5% / Fig. 2d above the matched `N` (interval > 0) and at most 0.03 below the matched `K0`; per-major error at most 5% worse | 预测端因子 / forecast factors |
| F-d | 有效单元的缺失率 ≤ 5%；全部通过 `fm_check_run()`；默认臂上相对同口径 `K0` 不是 `worse` 也不是 `behind` / at most 5% of valid units missing; all pass `fm_check_run()`; on the default arm neither `worse` nor `behind` the matched `K0` | 预测端因子 / forecast factors |

### 4.7 选择阶梯 / The selection ladder

中文：预测端的配置按固定顺序一级一级地选，规则在看到任何结果之前冻结。**理由：** 臂很多、试点基景观只有 14 个，没有固定规则就会挑到偶然的赢家。

| 级 / Rung | 选什么 / What is chosen | 规则 / Rule |
|---|---|---|
| L（水平 / level）| `K0`（`R_d`，`mean_g0`）还是 `K0m`（`R_d`，`mean_model`）| 以一致性为由取 `K0m`，不看分数。**反转条件：** `K0m` 在 `pool3` 试点和 `stage C` 试点上都比 `K0` `worse`，则停下由 Tao 定基准 / take `K0m` on grounds of consistency, not of score. **Reversal:** if `K0m` is `worse` than `K0` on both the `pool3` pilot and the `stage C` pilot, stop and let Tao set the base |
| S（支撑 / support）| 无 < `F1a` < `F1b` < `F1c`（按复杂度）/ none < `F1a` < `F1b` < `F1c` (by complexity) | 从“无”开始，只有上升条件成立才上一级 / start at "none"; move up one level only if the step-up condition holds |
| Z（收缩 / shrinkage）| 加不加 `F2` 的主设定 / with or without the primary setting of `F2` | 核验单判它有作用，且上升条件和护栏 F-a 成立 / the check sheet finds it has an effect, and the step-up condition and guardrail F-a hold |
| P（后验 / posterior）| 加不加 `F3` 的主设定 / with or without the primary setting of `F3` | 上升条件成立；在 ABM 上还要对同一配置的“点估计 × 20 次”成立 / the step-up condition holds; on the ABM also against the same configuration as "point estimate × 20 runs" |

**上升条件 / Step-up condition：** 在同口径参照下，新配置相对当前配置在 `pool3` 试点（8 个基景观）和 `stage C` 试点（6 个基景观）上：一个为 `better`，另一个至少为 `ahead`，并且护栏全部成立。不成立就留在较简单的配置。/ Under matched references the new configuration, against the current one, is `better` on one of the `pool3` pilot (8 bases) and the `stage C` pilot (6 bases) and at least `ahead` on the other, with every guardrail holding. Otherwise the simpler configuration stays.

English: The forecast-side configuration is chosen rung by rung in a fixed order, and the rule is frozen before any result is seen. **Reason:** there are many arms and only 14 pilot bases; without a fixed rule a chance winner gets picked.

中文：敏感性设定（别的分母、别的 `c`、校准抽样）只在 DET 上跑、只列在旁边，不能晋级。晋级 2B 的是一个 ABM 配置；DET 是筛选和诊断的工具，它的读数在 2B 列在旁边。

English: Sensitivity settings (other denominators, other `c`, calibrated draws) run on DET only, are shown beside and cannot be promoted. One ABM configuration is promoted to 2B; DET is a tool for screening and diagnosis, and its readings stand beside in 2B.

### 4.8 每段有代码的工作都走的流程 / The cycle of every part that has code

中文

| 环节 / Link | 解决什么问题 / Problem it solves | 模型 · 强度 / Model · effort |
|---|---|---|
| ① 规格笔记 / spec note | 定义不清，代码各写各的 / unclear definitions, code that diverges | Opus 5.6 · high |
| ② 另一代理审规格，按哈希冻结 / spec audited by another agent, frozen by hash | 设计错误在写代码之前被发现 / design errors caught before code | Opus 5.6 · high |
| ③ 编码和单元测试 / code and unit tests | 实现 / implementation | Sonnet 5.6 · high |
| ④ 另一代理审代码和隔离，按哈希冻结 / code and isolation audited by another agent, frozen by hash | 读错集合、读到真值、改了已有文件 / reading the wrong split, reading truth, editing an existing file | Opus 5.6 · high |
| ⑤ 试跑或计时批 / pilot or timing batch | 管线不通、单价估错 / broken plumbing, wrong price | Haiku 5.5 · low |
| ⑥ 主跑（`sbatch`，先估后核）/ main run (`sbatch`, estimate before, check after) | — | Haiku 5.5 · low |
| ⑦ 打分，只打一次 / score, once | 看着结果反复改口径 / changing definitions while watching results | Sonnet 5.6 · low |
| ⑧ 另一套代码独立复算；两边一致之前不报任何数 / recomputation by other code; no number is told before both agree | 算术和取数错误 / errors of arithmetic and of reading | Sonnet 5.6 · medium |
| ⑨ 报告；逐个数字核对 / report; every number checked | 报告里的数字和表对不上 / numbers in the report that do not match the tables | Opus 5.6 · high；核对 Sonnet 5.6 · medium |
| ⑩ 门控：停下等 Tao / gate: stop for Tao | 下一步由人决定 / the next step is a person's decision | 人（Tao）/ person (Tao) |

English: The table above holds for every part below; a stage's own table names only what is specific to it.

---
## 5. 阶段 0：守卫、盘点、划分 / Stage 0: guards, inventory, split

中文：**这一阶段解决什么：** 后面所有读数都建立在“数据是什么、有哪些已存记录、哪些基景观留着不碰”之上。这三件事现在只写在计划里，没有对着记录核过。

English: **What this stage solves:** every later reading rests on what the data are, which records are stored, and which bases are kept untouched. So far these three things stand in plans only and have not been checked against the records.

| 步骤 / Step | 内容 / Content | 模型 · 强度 / Model · effort |
|---|---|---|
| 0.1 | 守卫和环境自检；本方案的哈希入台账 / guard and environment checks; this plan's hash into the ledger | Haiku 5.5 · low；主会话复核 / checked by the main session |
| 0.2 | 已存记录盘点（只读脚本）/ inventory of stored records (read-only script) | 编写 Sonnet 5.6 · medium；审计 Opus 5.6 · high；运行 Haiku 5.5 · low |
| 0.3 | 试点与留出的分层划分 / stratified split into pilot and held-out | 编写 Sonnet 5.6 · medium；审计 Opus 5.6 · high |
| 0.4 | 既有选项笔记 `D_UA_TRACK0.md` / note on existing options | 编写 Sonnet 5.6 · medium；审计 Opus 5.6 · high |

### 步骤 0.1　守卫和环境 / Guards and environment

中文

- **问题。** 一个步骤读错了集合或读到封存路径，整个研究的结论就不能用。
- **做法。** 记录 `git rev-parse HEAD`；运行 `scripts/kn_static_check.sh` 和 `R/kn_split_guard_check.R`；找到封存登记表的实际位置并记下（我在这台 Mac 的研究目录三层内没有找到）；查 Mac 剩余磁盘；把本方案的 SHA-256 写进台账；每个代理做开工检查。
- **预期。** 全部通过；封存登记表在 RED 上。
- **验收与停机。** 任何一项不过就停。Mac 剩余磁盘低于 300 MiB 就停。

English

- **Problem.** One step that reads the wrong split or a sealed path makes the study's conclusions unusable.
- **Method.** Record `git rev-parse HEAD`; run `scripts/kn_static_check.sh` and `R/kn_split_guard_check.R`; find where the sealed register really is and record it (I did not find it within three levels of the study folder on this Mac); check free disk on the Mac; write this plan's SHA-256 into the ledger; every agent does its start check.
- **Expected.** All pass; the sealed register is on RED.
- **Done when / stop.** Any failure stops the work. Free disk on the Mac below 300 MiB stops the work.

### 步骤 0.2　已存记录盘点 / Inventory of stored records

中文

- **问题。** 第 2 节的数量来自计划，不是来自记录。有四件事不清楚：`pool3` 的 1,502 套里有没有 4 点和 8 点序列；`stage C` 缺哪些 `N` 和默认臂的行；已存预测有没有按单次运行保存（补种子时要用）；拟合对象有没有保存（我按“没有”来计划）。
- **做法。** 写只读脚本 `R/kn_ua_inventory.R`，先审计再运行。按 组 × 基景观 × 速率 × 模拟器 × 设计 列出：数据集数；`K0`、`N`、`T` 预测和节点表是否存在；是否有单次运行的结果；`K0` 的 `start_share`；`K0` 地图的起点加权平均水平与真实均率 `f0` 之比。
- **预期。**
  - 数量与第 2 节一致（1,502；1,800；606）。
  - `stage C` 缺 `N` 和默认臂。
  - 水平比值在 11 天的设计上约为 70 天设计上的 6.4 倍。这是 `log(nb / n0) / Δt` 的构造决定的；如果比值不随间隔变，说明我对 K12 的理解有误，要停下来查。
  - 比值本身离 1 多远，我不预设。它直接回答问题 B 有多严重。
- **验收与停机。** `pool3` 和 `stage C` 已存的 `K0`、`T` 数量与原报告完全一致，否则停。输出一张缺失行清单。

English

- **Problem.** The counts in section 2 come from plans, not from records. Four things are unclear: whether the 1,502 sets of `pool3` include the 4-point and 8-point series; which `N` and default-arm rows `stage C` lacks; whether stored forecasts keep single runs (needed to add seeds); whether fit objects are stored (I plan as if they are not).
- **Method.** Write a read-only script `R/kn_ua_inventory.R`, audited before it runs. By group × base × rate × simulator × design it lists: number of data sets; whether `K0`, `N`, `T` forecasts and node tables exist; whether single-run results exist; `K0`'s `start_share`; the ratio of the start-weighted mean level of the `K0` map to the true mean rate `f0`.
- **Expected.**
  - Counts agree with section 2 (1,502; 1,800; 606).
  - `stage C` lacks `N` and the default arm.
  - The level ratio at the 11-day designs is about 6.4 times that at the 70-day designs. This follows from the construction `log(nb / n0) / Δt`; if the ratio does not change with the interval, my reading of K12 is wrong and the work stops to find out why.
  - How far the ratio itself is from 1 I do not presume. It answers directly how serious problem B is.
- **Done when / stop.** Stored `K0` and `T` counts of `pool3` and `stage C` equal the original reports exactly, else stop. Output: a list of missing rows.

### 步骤 0.3　试点与留出的分层划分 / Stratified split into pilot and held-out

中文

- **问题。** 两个。第一，在同一批基景观上从很多臂里挑赢家，再用同一批来确认，增益会虚高。第二，不分层的划分可能让某个速率或某个模拟器在一半里几乎缺席（K15：速率 8、7、8；15 个里只有 5 个带 ABM-alfak）。
- **做法。** 用键 `UA|split|<组>|<层>|<base_seed>` 的 SHA-256 在层内排序后抽取。

  | 集合 / Set | 试点 / Pilot | 留出 / Held out | 试点套数 / Pilot sets |
  |---|---|---|---:|
  | `pool3`（23 基）| 8 = `lit1` 3 + `lit2` 2 + `lit3` 3 | 15 = 5 + 5 + 5 | 8 × 15 = 120 |
  | `stage C`（15 基）| 6 = 带 ABM-alfak 的 2 + 其余 4 / 2 with ABM-alfak + 4 others | 9 = 3 + 6 | 6 × 30 = 180 |
  | `bg-G`（9 基）| 6 | 3（2B 用全部 9 个 / 2B uses all 9）| 6 × 5 = 30 |
  | `bg-MG`（12 基）| 6 | 6（2B 用全部 12 个 / 2B uses all 12）| 6 × 5 = 30 |
  | 合计 / Total | | | **360** |

  基景观内只从九个两时间点设计里抽，三个间隔各占三分之一，三个深度轮换。`stage C` 每个基景观的 30 套 = 5 个耦合档 × 2 个事件条件 × 3 个设计（每个间隔一个）。带两个模拟器的两个试点基景观，两个模拟器各占一半。`iso`、`chr`、`ctx` 在 `pool3` 里尽量摊开。
- **预期。** 每一层在试点和留出两边都非空。
- **验收与停机。** 产出 `design/tables/ua_pilot_360.tsv`（锁哈希）和两张交叉表（试点、留出各一张：基景观 × 速率 × 组 × 模拟器 × 设计）；全集里非空的格在两张表里都非空；每一行都经 `kn_dev_rows()` 确认是开发集，没有 hinge twin。

English

- **Problem.** Two. First, picking a winner among many arms on some bases and then confirming it on the same bases inflates the gain. Second, an unstratified split can leave a rate or a simulator almost absent from one half (K15: 8, 7, 8 by rate; only 5 of 15 bases carry ABM-alfak).
- **Method.** Sort within strata by the SHA-256 of the key `UA|split|<group>|<stratum>|<base_seed>` and draw as in the table above. Within a base, draw from the nine two-time-point designs only, a third from each interval, rotating the three depths. The 30 sets of a `stage C` base are 5 coupling levels × 2 event conditions × 3 designs (one per interval). The two pilot bases that have both simulators take half from each. `iso`, `chr`, `ctx` are spread as evenly as possible in `pool3`.
- **Expected.** Every stratum is non-empty in both the pilot and the held-out half.
- **Done when / stop.** `design/tables/ua_pilot_360.tsv` (hash locked) and two cross-tables (one for the pilot, one for the held-out half: base × rate × group × simulator × design); every cell non-empty in the full set is non-empty in both; every row is confirmed development by `kn_dev_rows()` and none is a hinge twin.

### 步骤 0.4　既有选项笔记 / Note on existing options

中文

- **问题。** 包里已经有不改代码就能用的选项。新写代码之前，应该先知道它们能做到哪一步。
- **做法。** 写 `design/D_UA_TRACK0.md`：两时间点下可用的 `balance_level = "free"`、`initial_state = "free"`、`fit_sparse_joint_rates()`（在一组假定的速率下各拟合一次，看结论稳不稳）。多时间点和合批拟合只写一行“不在本轮范围”。给 P1 的适用范围表留一个位置。
- **预期。** 一份两三页的笔记。前两个选项进入 2A-2 的默认臂对照。
- **验收。** 审阅后冻结。

English

- **Problem.** The package already has options that need no code change. Before new code is written, it should be known how far they go.
- **Method.** Write `design/D_UA_TRACK0.md`: under two time points, `balance_level = "free"`, `initial_state = "free"` and `fit_sparse_joint_rates()` (one fit at each of a set of assumed rates, to see whether a conclusion is stable). Multi-time-point and cohort fits get one line, "outside this round". A place is kept for the validity table of P1.
- **Expected.** A note of two or three pages. The first two options enter the default-arm comparison of 2A-2.
- **Done when.** Frozen after review.

---

## 6. 阶段 1：缺口拆解 / Stage 1: splitting the gap

中文：**这一阶段解决什么：** “默认 KARST 的预测不如中性”（K2）里混着三个原因：丢了起点细胞（问题 A）、地图上的值不对（C、D、E）、分裂率水平不对（B）。各占多少没有量过。不量就动手，可能把力气花在小头上。这一阶段不重拟任何模型，只做新的预测和读已存的表。

English: **What this stage solves:** "default KARST forecasts worse than neutral" (K2) mixes three causes: starting cells lost (problem A), wrong values on the map (C, D, E), and a wrong division-rate level (B). How the gap divides has not been measured. Acting without measuring may spend the effort on the small part. This stage refits no model; it makes new forecasts and reads stored tables.

| 步骤 / Step | 内容 / Content | 模型 · 强度 / Model · effort |
|---|---|---|
| 1.1 | 规格 `D_UA_STAGE1.md`，另一代理审 / spec, audited by another agent | Opus 5.6 · high（两个代理 / two agents）|
| 1.2 | 编码和单测：四个新预测成员、两个试点成员、轴 I 归因、`K_h` 和旁列表 / code and tests: four new forecast members, two pilot members, the axis-I profile, `K_h` and the side tables | Sonnet 5.6 · high |
| 1.3 | 代码与隔离审计，按哈希冻结 / audit of code and isolation, frozen by hash | Opus 5.6 · high |
| 1.4 | 80 套试跑：已存的 `T`、`N`、`K0` 能否原样算出；实测单价 / pilot of 80 sets: do the stored `T`, `N`, `K0` come out again; measured price | Haiku 5.5 · low |
| 1.5 | 主跑：约 3,300 套 × 4 个成员；`stage C` 缺的 `N`；360 套上的两个试点成员。不打分 / main run: about 3,300 sets × 4 members; the missing `N` of `stage C`; two pilot members on 360 sets. Nothing is scored | Haiku 5.5 · low |
| 1.6 | 打分一次；另一套代码独立复算 / score once; recomputation by other code | Sonnet 5.6 · low；复算 Sonnet 5.6 · medium |
| 1.7 | 报告和逐数核对 / report and number check | Opus 5.6 · high；核对 Sonnet 5.6 · medium |
| **G1** | **停：Tao 审阅缺口报告，放行 2A-1 主跑 / stop: Tao reads the gap report and releases the main run of 2A-1** | 人（Tao）|

### 步骤 1.1–1.5　预测缺口的精确拆解 / The exact split of the forecast gap

中文

- **问题。** A、B 和“值不对”各占预测缺口的多少。
- **做法。** 引擎、种子、时距（11、26、70 天）、错分离率都与已存的 `T`、`N`、`K0` 相同，只换地图或起点。

  | 成员 / Member | 地图 / Map | 起点 / Start | 状态 / State |
  |---|---|---|---|
  | `T` | 真值，全部参照核型 / true values, all reference karyotypes | 全部细胞 / all cells | 已存 / stored |
  | `T-start` | 同 `T` / as `T` | 只有 `K0` 地图上的细胞 / only cells on the `K0` map | 新 / new |
  | `T-map` | 真值，只在 `K0` 的核型上 / true values on `K0`'s karyotypes only | 同 `T-start` | 新 / new |
  | `K0` | 默认 KARST | 同 `T-start` | 已存 / stored |
  | `N` | 等适应度，全部参照核型 / equal fitness, all reference karyotypes | 全部细胞 / all cells | 已存；`stage C` 要补 / stored; to be made for `stage C` |
  | `N-map` | 等适应度，只在 `K0` 的核型上 / equal fitness on `K0`'s karyotypes only | 同 `T-start` | 新 / new |
  | `K-filled` | `K0`，再加上不在地图上的起点核型，取地图上起点细胞的平均拟合值 / `K0` plus every starting karyotype off the map, at the mean fitted value of the starting cells on the map | 全部细胞 / all cells | 新 / new |
  | `N-g0`（试点 / pilot）| 等适应度，但水平取 `K0` 地图的平均水平 / equal fitness at the mean level of the `K0` map | 全部细胞 / all cells | 新 / new |
  | `N-map-g0`（试点 / pilot）| 同 `N-g0`，只在 `K0` 的核型上 / as `N-g0`, on `K0`'s karyotypes only | 同 `T-start` | 新 / new |

  逐单元精确成立的两个恒等式：

  `T − K0 = (T − T-start) + (T-start − T-map) + (T-map − K0)` = 丢了起点细胞 + 途中丢的细胞 + 值不对

  `N − K0 = (N − N-g0) + (N-g0 − N-map-g0) + (N-map-g0 − K0)` = 水平 + 支撑 + 值（只在试点上）

  旁边另读三项：`K0 − N-map`（同样的核型和起点上，KARST 的值是否胜过等适应度）；`K-filled − K0`（修补起点有没有用；它只用计数和拟合，用户可以拥有）；`N − N-map`（值全相等时支撑的代价，用来看拆解顺序的影响）。
- **边界规则。** `K0` 没有地图（没有核型达到 10 个细胞）：各成员记状态 `K0 fit has no map`。`K0` 有地图但没有起点细胞在上面：`T-start`、`T-map`、`N-map`、`N-map-g0` 记 `no start cell on K0 map`；`K-filled` 和 `N-g0` 取地图上高频核型的等权平均并打标。主拆解只用七个成员都存在的单元。
- **份额怎么算。** 各部分先在基景观内取平均，再对基景观取平均，除以平均缺口，这样加起来正好是 100%；区间来自 10,000 次整基景观重抽样。中位数列在旁边。
- **每个集合给一个词。** “主要是丢细胞”：前两项之和的份额区间整个在 50% 之上；“主要是值”：整个在 50% 之下；否则“两者都有，未分开”。
- **预期。** 两个原因都不小：地图只留住 43%–72% 的起点细胞（K3），大步只恢复三分之一（K4）。哪个占多数我不知道，这正是要量的。水平那一项在 70 天的设计上应该最大，因为那里的水平被压得最低（K12）。
- **验收与停机。** 用一张包含全部核型的地图时，`T-start` 和 `T-map` 必须与 `T` 按位相同，`N-map` 与 `N` 相同，`K-filled` 与 `K0` 相同；三项之和与缺口的差不超过 1e-12。已存的 `T`、`N`、`K0` 算不出原值，或某个新成员失败超过 5%，就停。

English

- **Problem.** What share of the forecast gap comes from A, from B and from "wrong values".
- **Method.** Engine, seeds, horizons (11, 26, 70 days) and missegregation rate are those of the stored `T`, `N`, `K0`; only the map or the start differs. The members are in the table above. Two identities hold exactly, unit by unit:

  `T − K0 = (T − T-start) + (T-start − T-map) + (T-map − K0)` = starting cells lost + cells lost on the way + wrong values

  `N − K0 = (N − N-g0) + (N-g0 − N-map-g0) + (N-map-g0 − K0)` = level + support + values (pilot only)

  Three readings beside: `K0 − N-map` (on the same karyotypes and start, do KARST's values beat equal fitness); `K-filled − K0` (does repairing the start help; it uses counts and the fit only, so a user could have it); `N − N-map` (the cost of support when all values are equal, which shows how much the order of the split matters).
- **Edge rules.** `K0` has no map (no karyotype reaches 10 cells): every member takes the status `K0 fit has no map`. `K0` has a map but no starting cell on it: `T-start`, `T-map`, `N-map`, `N-map-g0` take `no start cell on K0 map`; `K-filled` and `N-g0` use the equal-weight mean of the frequent karyotypes on the map and are flagged. The main split uses only units where all seven members exist.
- **Shares.** Each part is averaged within base, then over bases, and divided by the mean gap, so that the shares add up to exactly 100%; the interval comes from 10,000 resamples of whole bases. Medians stand beside.
- **One word per set.** "Mainly lost cells": the interval of the share of the first two parts lies wholly above 50%; "mainly values": wholly below 50%; else "both, not separated".
- **Expected.** Neither cause is small: the map holds only 43%–72% of the starting cells (K3), and large steps are recovered to a third (K4). Which is larger I do not know; that is what is measured. The level part should be largest at the 70-day designs, where the level is pushed lowest (K12).
- **Done when / stop.** With a map that holds every karyotype, `T-start` and `T-map` equal `T` bit for bit, `N-map` equals `N`, and `K-filled` equals `K0`; the three parts add up to the gap within 1e-12. Stop if a stored `T`, `N` or `K0` does not come out again, or if more than 5% of one new member fail.

### 步骤 1.2（续）　轴 I 的误差归因 / Step 1.2 (continued): the axis-I error profile

中文

- **问题。** 第 3 节的 C–F 各占景观误差的多少，决定阶段 3 先做哪个模块。另外，`F1c` 值不值得做，取决于一个还没有的数。
- **做法。** 写只读脚本 `R/kn_ua_axis1_profile.R`，从已存的节点表和记录里读出六项，不做任何模拟：
  1. 域外已观测核型（`dropped`）的节点占比，以及它们在 RMSE 里的份额（问题 E）。
  2. 每套数据里，`P0` 中不在 `R_d` 上的起点质量，有多少落在 `dropped` 上。**这个数决定 `F1c` 是否进 2A-1。**
  3. 单侧事件的对侧错低率和符号反转率（问题 E，K6）。
  4. 首时点未见的崛起 major 占大步总量的份额，以及它们的 `R-large` 缺口（问题 F）。
  5. 按远端细胞数（0、1、2–4、5–19、≥ 20）分层的 `R-large` 和 `R-small`（问题 C、D）。
  6. 一步邻域残差随“速率 × 间隔”的变化（问题 I）。
- **预期。** 第 5 项里，0 个和 1 个细胞的层应该贡献大部分小步噪声，因为绝大多数域内状态没有细胞。第 2 项没有先验数字。
- **验收。** 独立复算一致到 1e-12。

English

- **Problem.** What share of the landscape error each of C–F in section 3 holds; this decides which module of stage 3 goes first. Also, whether `F1c` is worth doing depends on a number that does not exist yet.
- **Method.** A read-only script `R/kn_ua_axis1_profile.R` reads six items from the stored node tables and records, with no simulation:
  1. The share of nodes that are observed karyotypes outside the domain (`dropped`), and their share of the RMSE (problem E).
  2. Per data set, the share of the start mass on `P0` outside `R_d` that lies on `dropped`. **This number decides whether `F1c` enters 2A-1.**
  3. The wrongly-low rate and the sign-reversal rate on the opposite side of one-sided events (problem E, K6).
  4. The share of all large-step size carried by risen majors unseen at the first time point, and their `R-large` deficit (problem F).
  5. `R-large` and `R-small` by the number of cells at the far end (0, 1, 2–4, 5–19, ≥ 20) (problems C, D).
  6. The one-step neighbourhood residual against "rate × interval" (problem I).
- **Expected.** In item 5 the strata with 0 and 1 cells should carry most of the small-step noise, since the great majority of in-domain states have no cell. Item 2 has no prior number.
- **Done when.** Independent recomputation agrees to 1e-12.

### 门控 G1　每种结果意味着什么 / Gate G1: what each outcome means

| 结果 / Outcome | 下一步的建议 / What I would propose next |
|---|---|
| 主要是丢细胞，且 `K-filled` 比 `K0` 为 `better` / mainly lost cells, and `K-filled` is `better` than `K0` | `F1` 是主杠杆；2A-1 照计划做 / `F1` is the main lever; 2A-1 as planned |
| 主要是丢细胞，但 `K-filled` 不更好 / mainly lost cells, but `K-filled` no better | 细胞丢在途中，不是丢在起点：补起点没用，要更宽的地图。停，另立设计问题 / cells are lost on the way, not at the start: repairing the start does not help and a wider map is needed. Stop; a new design question |
| 主要是值 / mainly values | 预测端的 `F1` 作用有限；2A-1 缩为 `F4` 加参照，重心移到 `F2` 和阶段 3 / the forecast-side `F1` does little; 2A-1 shrinks to `F4` plus references, and the weight moves to `F2` and stage 3 |
| 两者都有 / both | 照计划：先修起点（不用重拟），再修值 / as planned: the start first (no refit needed), then the values |
| 水平一项占 `N − K0` 的 10% 以上 / the level part is above 10% of `N − K0` | `F4` 重要；2A-1 的水平读数放进报告首行 / `F4` matters; the level readings of 2A-1 go into the first lines of the report |
| 第 2 项的中位占比 ≥ 10% / median share of item 2 ≥ 10% | `F1c` 进 2A-1；否则留到阶段 3 的 `M1` / `F1c` enters 2A-1; otherwise it waits for `M1` in stage 3 |

---

## 7. 前导诊断 P1–P3 / Pre-diagnostics P1–P3

中文：**这三项解决什么：** 阶段 3 有三个模块在动手之前就能用极小的代价判断值不值得做。它们与阶段 1 并行，合计不到 10 CPU-小时，不改 TMB 代码。

English: **What these solve:** for three modules of stage 3 it can be told at very small cost, before any work, whether they are worth doing. They run beside stage 1, need under 10 CPU-hours in all, and change no TMB code.

| 步骤 / Step | 内容 / Content | 模型 · 强度 / Model · effort |
|---|---|---|
| P1 | 一阶前向模型的适用范围表（`M6.1`）/ validity table of the first-order forward model (`M6.1`) | 规格 Opus 5.6 · high；实现 Sonnet 5.6 · high；复算 Sonnet 5.6 · medium |
| P2 | 崛起 major 初态的数学笔记 `D_UA_INIT0.md` / mathematical note on the initial state of risen majors | 数学 Opus 5.6 · high；审计 Opus 5.6 · high（另一代理 / another agent）|
| P3 | 稀疏节点局部求积的可行性（`M5.0`）/ feasibility of local quadrature at sparse nodes (`M5.0`) | 设计 Opus 5.6 · high；实现 Sonnet 5.6 · high；运行 Haiku 5.5 · low |

### P1　一阶前向模型的适用范围 / Validity of the first-order forward model

中文

- **问题（I）。** 前向模型对错分离通量只取一阶（[../src/sparse_joint_model.h](../src/sparse_joint_model.h) 9–11 行）。`beta` 是每条染色体拷贝、每次分裂的错分离率（[../R/sparse-joint.R](../R/sparse-joint.R) 824 行）；二倍体约 44 条拷贝，所以 `lit3`（0.0022）下每次分裂约 9.2% 的子细胞与亲代不同，`lit4`（0.01）下约 36%。几十次分裂后，一条谱系上不止一次错分离，一阶公式会漏掉质量。
- **做法。** 在 `r1`、`lit1`–`lit4` × 间隔 11、26、70 天的网格上，把一阶公式与含两步缓冲壳的精确多步递推比较。输出两张表：(a) 第二时间点的细胞落在拟合域之外的期望占比；(b) 把一阶公式反过来估一步适应度时的偏差。
- **预期。** `r1` 到 `lit2` 偏差很小；`lit3` 配 70 天开始可见；`lit4` 很大。
- **用途。** 表进 `D_UA_TRACK0.md` 和使用说明，告诉用户哪些（速率、间隔）组合下结果不可靠。**它不触发新的动力学核。** 理由：一步边连接总拷贝数差 1 的核型，两步路径只能回到自己或到距离 2 的核型，所以在不新增 Hessian 非零元的前提下，二阶修正只剩回流项，主项加不进去；而高速率下逐阶展开本身也不收敛。

English

- **Problem (I).** The forward model is first order in missegregation flux ([../src/sparse_joint_model.h](../src/sparse_joint_model.h) lines 9–11). `beta` is the missegregation rate per chromosome copy and division ([../R/sparse-joint.R](../R/sparse-joint.R) line 824); a diploid has about 44 copies, so at `lit3` (0.0022) about 9.2% of daughters differ from the parent per division, and at `lit4` (0.01) about 36%. After tens of divisions a lineage has more than one missegregation, and the first-order formula loses mass.
- **Method.** On the grid `r1`, `lit1`–`lit4` × intervals 11, 26, 70 days, compare the first-order formula with an exact multi-step recursion that carries a two-step buffer shell. Two tables: (a) the expected share of cells at the second time point that lie outside the fit domain; (b) the bias of one-step fitness when the first-order formula is inverted.
- **Expected.** Very small bias from `r1` to `lit2`; visible at `lit3` with 70 days; large at `lit4`.
- **Use.** The tables go into `D_UA_TRACK0.md` and the user documentation, telling users at which (rate, interval) combinations the result is unreliable. **They do not trigger a new kernel.** Reason: a one-step edge joins karyotypes that differ by 1 in total copy number, and a two-step path can only return or reach distance 2; so without new Hessian non-zeros a second-order correction is left with return flow only and the leading terms cannot be added, while at high rates an order-by-order expansion does not converge anyway.

### P2　崛起 major 的初态：数学笔记 / Initial state of risen majors: the mathematical note

中文

- **问题（F）。** 首时点没有细胞、后来成为 major 的核型，默认把它首时点的状态居中在“后来的计数按深度折算”，约 5–10 个细胞；真实期望计数的中位数是 0.04（K7）。起点放高了，模型只需要较小的适应度就能解释后来的计数，于是低估它。给出真实初态时恢复可以提高 +0.322 和 +0.137（K8）。已试过的 `K1a_wide` 有增益但伤到平稳数据（K9）。
- **做法。** 写 `design/D_UA_INIT0.md` 并由另一代理做数学审计。四个候选都只作用于 `y0 = 0` 且 `y1 > 0` 的状态，其余状态按位不变。
  - `M4a(i)`：把它当作首时点未见的核型，用现有的先验 `log(depth) + log(1e-5)`、sd 3（[../R/sparse-joint.R](../R/sparse-joint.R) 183–196、1001 行）。只改 R 端。
  - `M4a(ii)`：保留现有居中，但加一个与深度无关的上限 `log 3`。依据：`P(y0 = 0 | λ) = exp(−λ)`，95% 上界约为 3；K7 的 99% 分位是 3.1。只改 R 端。
  - `M4b`：切断崛起 major 在长 history 上向邻居“供血”。
  - `M4c`：让首时点有细胞的相邻 major 向它供血。现在平衡先验跳过所有终点是 major 的边（[../src/sparse_joint_model.h](../src/sparse_joint_model.h) 114 行），所以它的初态只受 R 端先验约束。
- **`M4c` 必须先解决的数学问题。** 原平衡公式对“比亲代更适应”的突变体随 history 指数增长。崛起 major 正是比亲代更适应的，直接套用会预测它首时点已有大量细胞，与 `y0 = 0` 矛盾，结果把它的适应度往下压。可行的形式是假定首时点之前突变体不比亲代更适应，这时供血对 history 是线性的。笔记要给出这个形式，并证明它不新增 Hessian 非零元。
- **预期。** `M4a` 的两个形式是良定的，便宜；`M4c` 是否良定要看证明。四个候选共同的风险是 K9 那种对平稳数据的伤害，所以阶段 3 里护栏 N-a 和 N-d 是它们的主要关口。
- **验收。** 数学审计 `PASS`。是否进入隔离构建由门控 G2B 定。

English

- **Problem (F).** For a karyotype with no cell at the first time point that later becomes a major, the default centres its first-time-point state on "the later count scaled by depth", about 5–10 cells; the true expected count has a median of 0.04 (K7). With the start set too high, a smaller fitness suffices to explain the later count, so the fitness is underestimated. With the true initial state the recovery rises by +0.322 and +0.137 (K8). The tried form `K1a_wide` gains but harms stationary data (K9).
- **Method.** Write `design/D_UA_INIT0.md`, with a mathematical audit by another agent. All four candidates act only on states with `y0 = 0` and `y1 > 0`; every other state stays bitwise unchanged.
  - `M4a(i)`: treat it as a karyotype unseen at the first time point, with the existing prior `log(depth) + log(1e-5)`, sd 3 ([../R/sparse-joint.R](../R/sparse-joint.R) lines 183–196, 1001). R side only.
  - `M4a(ii)`: keep the existing centre but cap it at `log 3`, independent of depth. Basis: `P(y0 = 0 | λ) = exp(−λ)` gives a 95% upper bound near 3; the 99% quantile of K7 is 3.1. R side only.
  - `M4b`: cut what a risen major "feeds" to its neighbours over the long history.
  - `M4c`: let neighbouring majors that have cells at the first time point feed it. At present the balance prior skips every edge whose target is a major ([../src/sparse_joint_model.h](../src/sparse_joint_model.h) line 114), so its initial state is constrained by the R-side prior only.
- **The mathematical problem `M4c` must solve first.** The original balance formula grows exponentially with the history for a mutant fitter than its parent. A risen major is exactly that; applied directly, the formula predicts many cells at the first time point, contradicts `y0 = 0`, and pushes its fitness down. A workable form assumes the mutant was no fitter than its parent before the first time point, which makes the feed linear in the history. The note must give this form and prove that it adds no Hessian non-zero.
- **Expected.** Both forms of `M4a` are well posed and cheap; whether `M4c` is depends on the proof. The risk common to all four is harm to stationary data as in K9, so guardrails N-a and N-d are their main hurdle in stage 3.
- **Done when.** The mathematical audit says `PASS`. Whether an isolated build follows is decided at gate G2B.

### P3　稀疏节点局部求积的可行性 / Feasibility of local quadrature at sparse nodes

中文

- **问题（G）。** 模型用 Laplace 近似。计数是 0、1、2 的节点，后验是偏斜的，众数不等于均值，区间也不对称。
- **做法。** 在 O-L1d 线已冻结的 12 套试点拟合上（[PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md) 298 行），用 `objective$env$f(full_par, order = 0L)` 取联合对数密度。对 `y0 + y1 ≤ 2` 的节点，其余潜变量固定在以众数处精度矩阵给出的条件高斯上，只对该节点的两个潜变量做 5 × 5 的 Gauss–Hermite 求积（7 × 7 作对照），得到修正后的后验均值和标准差。全局重要性抽样不做：潜变量有上千维，权重必然退化。
- **预期。** 我预期增益很小。包自己的说明把区间偏窄归因于“尺度被固定”和“模型被当作真的”（[../R/sparse-joint.R](../R/sparse-joint.R) 337–341 行），不是 Laplace 这一步；局部求积只修这一步。覆盖率可能改善一部分，平方误差多半不动。
- **验收（事前写定的数）。** 三条都满足才有资格在 G2B 申请进阶段 3：单套耗时 ≤ 原拟合的 0.5 倍；稀疏节点的平方误差在 12 套里至少 10 套下降（单侧符号检验 p ≈ 0.019）；稀疏节点的覆盖率在至少 10 套里更接近 95%。否则 `M5` 关闭。

English

- **Problem (G).** The model uses the Laplace approximation. At nodes with counts of 0, 1 or 2 the posterior is skewed, the mode is not the mean, and the interval is not symmetric.
- **Method.** On the 12 frozen pilot fits of line O-L1d ([PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md) line 298), take the joint log density from `objective$env$f(full_par, order = 0L)`. For nodes with `y0 + y1 ≤ 2`, hold the other latent variables on the conditional Gaussian given by the precision matrix at the mode, and integrate the node's own two latent variables by 5 × 5 Gauss–Hermite quadrature (7 × 7 as a check), giving a corrected posterior mean and standard deviation. Global importance sampling is not done: with thousands of latent dimensions the weights must degenerate.
- **Expected.** I expect a small gain. The package's own note puts the narrow intervals down to "scales held fixed" and "the model taken as true" ([../R/sparse-joint.R](../R/sparse-joint.R) lines 337–341), not to the Laplace step; local quadrature repairs only that step. Coverage may improve in part; squared error will most likely not move.
- **Done when (numbers fixed in advance).** All three must hold for `M5` to be eligible at G2B: time per set ≤ 0.5 times the original fit; squared error at sparse nodes falls in at least 10 of the 12 sets (one-sided sign test, p ≈ 0.019); coverage at sparse nodes is closer to 95% in at least 10 sets. Otherwise `M5` closes.

---
## 8. 阶段 2A-1：不需要调参的预测端修正 / Stage 2A-1: forecast-side fixes that need no tuning

中文：**这一阶段解决什么：** 问题 A（丢起点细胞）、B（水平）和 H（量具）。这三项都没有可调的参数：要么是把明显缺的东西补上，要么是让前后一致，要么是让比较公平。先做它们，再看 `K0 − N` 还剩多少，才知道后面两个需要判断的因子（`F2`、`F3`）有没有必要。

English: **What this stage solves:** problems A (lost starting cells), B (level) and H (measurement). None of the three has a tunable parameter: each either supplies something plainly missing, or makes two ends consistent, or makes a comparison fair. Doing them first and then looking at what is left of `K0 − N` shows whether the two factors that need judgement (`F2`, `F3`) are needed at all.

| 步骤 / Step | 内容 / Content | 模型 · 强度 / Model · effort |
|---|---|---|
| 2A.1 | 规格 `D_UA_STAGE2A.md`（重拟导出包、`F1`、`F4`、DET 的数学规格、同口径参照、`z` 核验单、`K_h`、阶梯），另一代理审 / spec (refit bundle, `F1`, `F4`, mathematics of DET, matched references, the `z` check sheet, `K_h`, the ladder), audited by another agent | Opus 5.6 · high（两个代理 / two agents）|
| 2A.2 | 编码和单测，一个文件接一个文件：`kn_ua_fit.R`、`kn_ua_f1c.R`、`kn_ua_det.cpp`、`kn_ua_propagate.R`、评分附加脚本 / code and unit tests, one file after another | Sonnet 5.6 · high |
| 2A.3 | 代码与隔离审计，按哈希冻结 / audit of code and isolation, frozen by hash | Opus 5.6 · high |
| 2A.4 | 40 套计时批（不看分数）；DET 检验 V1、V2 / timing batch of 40 sets (no score is looked at); DET checks V1, V2 | 运行 Haiku 5.5 · low；检验表 Sonnet 5.6 · medium |
| — | **以下各步在 G1 放行之后 / the steps below follow the release at G1** | |
| 2A.5 | 360 套主跑：重拟导出、各臂、DET 参照 / main run on 360 sets: refit bundle, arms, DET references | Haiku 5.5 · low |
| 2A.6 | 打分一次；独立复算；DET 检验 V3 / score once; independent recomputation; DET check V3 | Sonnet 5.6 · low；复算 Sonnet 5.6 · medium |
| 2A.7 | `z` 核验单（不做任何传播）/ the `z` check sheet (no propagation) | Haiku 5.5 · low；复算 Sonnet 5.6 · medium |
| 2A.8 | 报告和逐数核对 / report and number check | Opus 5.6 · high；核对 Sonnet 5.6 · medium |
| **G2A1** | **停：Tao 看无参修正之后的 `K − N`、水平读数、DET 检验和 `z` 核验单，放行 2A-2 / stop: Tao reads `K − N` after the parameter-free fixes, the level readings, the DET checks and the `z` check sheet, and releases 2A-2** | 人（Tao）|

### 步骤 2A.2、2A.5　重拟并导出 / Refit and export

中文

- **问题。** 已存的地图只有均值（K16）。要得到起点核型上的预测、模型自己的水平和不确定度，必须重拟。重拟有偏离已存结果的风险。
- **做法。** `R/kn_ua_fit.R` 用与已存 `K0` 完全相同的种子、计数、时间和 `beta` 调用 `fit_sparse_joint()`。在地图 `R_d ∪ P0` 上导出：
  - 两种水平的均值：`mean_g0`（`n0 = 5e4`、`nb = 2e6`，即已存 `K0` 的做法）和 `mean_model`（`n0 = NULL`、`nb = NULL`，取拟合自己的水平）；
  - 50 组联合后验抽样（25 对正负镜像），两套：`draws_model` 不加校准的膨胀项，`draws_cal` 加；
  - 每个节点的标记：是否在拟合域内、是否 `dropped`、是否有细胞、到最近 major 的距离、外流除数。
  
  `R_d ∪ P0` 只由训练计数和起点计数决定，不读 `U`。外流除数取 `max(2·P_ii − 1, 0.05)`，触到下界时记入日志。
- **预期。** 在原来的 `R_d` 上，`mean_g0` 与已存的 `K0` 在同一种节点上按位相同，跨节点种类相差不超过 1e-8。
- **验收与停机。** 不相同就停，不往下跑。

English

- **Problem.** The stored maps hold means only (K16). Predictions at the starting karyotypes, the model's own level and its uncertainty all require a refit. A refit can drift from the stored result.
- **Method.** `R/kn_ua_fit.R` calls `fit_sparse_joint()` with exactly the seed, counts, times and `beta` of the stored `K0`. On the map `R_d ∪ P0` it exports:
  - means at two levels: `mean_g0` (`n0 = 5e4`, `nb = 2e6`, as the stored `K0` does) and `mean_model` (`n0 = NULL`, `nb = NULL`, the fit's own level);
  - 50 joint posterior draws (25 mirrored pairs), in two sets: `draws_model` without the calibration's inflation term, `draws_cal` with it;
  - flags per node: in the fit domain or not, `dropped` or not, with cells or not, distance to the nearest major, efflux divisor.

  `R_d ∪ P0` is fixed by the training counts and the starting counts alone and does not read `U`. The efflux divisor is `max(2·P_ii − 1, 0.05)`; hitting the floor is logged.
- **Expected.** On the original `R_d`, `mean_g0` equals the stored `K0` bit for bit on the same kind of node, and within 1e-8 across kinds of node.
- **Done when / stop.** Any difference stops the work.

### 因子 F4　分裂率水平 / Factor F4: the division-rate level

中文

- **问题（B）。** 两个时间点的计数只能确定相对增长，分裂率的绝对水平确定不了；它只通过“每天发生多少次错分离”起作用。拟合假定 `birth_rate = 1`（K11）。预测却用另一个水平 `log(nb / n0) / Δt`（K12）：同一个群体，只因为训练间隔是 11 天还是 70 天，预测引擎里的分裂率就差 6.4 倍，错分离的供给也跟着差 6.4 倍。这是前后不一致，也是纯粹由采样间隔带来的人为差别。
- **做法。** 阶梯的 L 级取 `mean_model`（与拟合一致），`mean_g0` 作对照。读四样东西：
  1. 两种水平各自与真实均率 `f0` 的比值，按九个设计列出。这是最直接的读数。
  2. 中性预测在三种水平下的差：`N`（真实水平）、`N-g0`、`N-gm`（`mean_model` 的水平），用 DET。值全相等时，差别只来自水平。
  3. `K0m`（原地图配 `mean_model`）对 `K0`，5 次 ABM 和 DET 各一次。
  4. 以上按九个设计分层。
- **预期。** `mean_g0` 的比值随间隔下降 6.4 倍，这是构造决定的。`mean_model` 的比值不随间隔变。哪一个更接近 1，取决于模拟的真实分裂率，我不预设；第 1 项直接给出答案。在两个时间点、没有分裂记录的条件下，水平从计数里得不到，能做到的只有一致；如果两种水平都离 `f0` 很远，那就是一个需要用户提供分裂率才能解决的限制，要写进使用说明。
- **不按分数选。** `F4` 的取舍以一致性为由。只有反转条件成立时才停下来问 Tao（4.7 节）。
- **与已关闭路线的关系。** 早先的研究把“分裂率水平”作为景观精度的一个可能损失点检查过并关闭了（[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 154–158、188–189 行）。那里说的是拟合端对景观的影响；这里是预测端对外推的影响，不是重开那条路线。

English

- **Problem (B).** Counts at two time points fix relative growth only; the absolute level of the division rate cannot be found from them, and it acts only through "how many missegregations happen per day". The fit assumes `birth_rate = 1` (K11). The forecast uses another level, `log(nb / n0) / Δt` (K12): for the same population the division rate in the forecast engine differs 6.4-fold, and with it the supply of missegregations, merely because the training interval was 11 or 70 days. This is an inconsistency, and a difference made by the sampling interval alone.
- **Method.** Rung L of the ladder takes `mean_model` (consistent with the fit) with `mean_g0` as the contrast. Four readings:
  1. The ratio of each level to the true mean rate `f0`, by the nine designs. This is the most direct reading.
  2. The neutral forecast at three levels: `N` (true level), `N-g0`, `N-gm` (the level of `mean_model`), on DET. With all values equal, any difference comes from the level alone.
  3. `K0m` (original map at `mean_model`) against `K0`, once on 5-run ABM and once on DET.
  4. All of these by the nine designs.
- **Expected.** The ratio of `mean_g0` falls 6.4-fold with the interval, by construction. The ratio of `mean_model` does not change with the interval. Which is closer to 1 depends on the true division rate of the simulations and I do not presume it; reading 1 answers it. With two time points and no record of divisions the level cannot be had from the counts, and consistency is all that can be achieved; if both levels are far from `f0`, that is a limit only a user-supplied division rate can lift, and it goes into the user documentation.
- **Not chosen by score.** `F4` is decided on grounds of consistency. Only the reversal condition (section 4.7) stops the work for Tao.
- **Relation to a closed route.** An earlier study examined "the level of the division rate" as a possible place where landscape accuracy is lost, and closed it ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) lines 154–158, 188–189). That concerned the effect of the fit on the landscape; this concerns the effect of the forecast side on the extrapolation and does not reopen that route.

### 因子 F1　起点支撑 / Factor F1: the starting support

中文

- **问题（A，部分 E）。** 不在地图上的起点细胞不参加预测。`K0` 的地图只留住 43%–72% 的起点细胞（K3），而中性预测和真景观预测用的是全部细胞。
- **做法。** 三个选项的地图都是 `R_d ∪ P0`，起点是全部细胞；不同的只是 `P0` 中不在 `R_d` 上的核型取什么值。

  | 选项 / Option | 不在 `R_d` 上的起点核型取什么值 / Value at starting karyotypes off `R_d` |
  |---|---|
  | `F1a` | 一个常数：地图上起点细胞的平均拟合值（即阶段 1 的 `K-filled`）/ one constant: the mean fitted value of the starting cells on the map (the `K-filled` of stage 1) |
  | `F1b` | 现有的 `predict()`：在拟合域内的用模型预测；域外的（`dropped`）全部取 `observed_level` / the existing `predict()`: model prediction inside the fit domain; `observed_level` for every one outside it (`dropped`) |
  | `F1c` | 同 `F1b`，但 `dropped` 的核型在 `observed_level` 上加一个逐染色体剂量和曲率趋势给出的偏移 / as `F1b`, but `dropped` karyotypes take `observed_level` plus an offset from the per-chromosome dosage and curvature trend |

  `F1c` 的定义：`η(k) = Σ_c β1_c·(k_c − x̄_c) + Σ_c β2_c·(k_c − x̄_c)²`，系数和中心取自拟合的趋势（设计矩阵见 [../R/sparse-joint.R](../R/sparse-joint.R) 170 行）；偏移是 `η(k_i)` 减去它在截断时刻的 `dropped` 核型上按起点细胞数加权的平均。这样这些细胞的加权平均值与 `F1b` 相同，`F1c` 与 `F1b` 的差只在“它们之间谁高谁低”。截断时刻的 `dropped` 核型不超过一个时，`F1c` 等于 `F1b`。各组抽样里，偏移作为固定量加在 `F1b` 的抽样上，不另加方差。只改预测端的 R 代码，写成新文件，开关关闭时与 `F1b` 按位相同。
- **`F1c` 进不进。** 阶段 1 第 2 项的中位占比 ≥ 10% 才进（门控 G1）。
- **预期。**
  - 三个选项都把 `start_share` 提到 100%，这是构造决定的。
  - `F1a` 配 `mean_g0` 就是阶段 1 的 `K-filled`，它的结果在 G1 已经知道，这里直接复用，不重跑。
  - `F1b` 与 `F1a` 的差别只出在“在拟合域内但不在 `R_d` 上”的起点核型。如果第 2 项显示不在 `R_d` 上的起点质量大多是 `dropped`，两者会几乎一样。
  - `F1c` 能否胜过 `F1b` 我没有把握：剂量系数是在 major 和一步邻居上估的，被先验压得很小，用到两步以外的核型上信息有限。它便宜，所以值得试一次。
- **验收。** 按阶梯的 S 级判定（4.7 节），护栏 F-b、F-c、F-d 成立。

English

- **Problem (A, part of E).** Starting cells off the map take no part in the forecast. The `K0` map holds only 43%–72% of the starting cells (K3), while the neutral forecast and the forecast from the true landscape use all of them.
- **Method.** All three options have the map `R_d ∪ P0` and start with all cells; they differ only in the value given to karyotypes of `P0` that are off `R_d`, as in the table above. `F1c` is defined by `η(k) = Σ_c β1_c·(k_c − x̄_c) + Σ_c β2_c·(k_c − x̄_c)²`, with coefficients and centre from the fitted trend (design matrix at [../R/sparse-joint.R](../R/sparse-joint.R) line 170); the offset is `η(k_i)` minus its mean over the `dropped` karyotypes at the cutoff, weighted by their starting cells. The weighted mean value of those cells is then the same as under `F1b`, and `F1c` differs from `F1b` only in which of them is higher or lower. With at most one `dropped` karyotype at the cutoff, `F1c` equals `F1b`. Across draws the offset is added as a fixed amount to the draws of `F1b`, with no extra variance. Predict-side R code only, in a new file; with the switch off it equals `F1b` bit for bit.
- **Whether `F1c` enters.** Only if the median share of item 2 of stage 1 is ≥ 10% (gate G1).
- **Expected.**
  - All three options raise `start_share` to 100%, by construction.
  - `F1a` at `mean_g0` is the `K-filled` of stage 1; its result is known at G1 and is reused here, not run again.
  - `F1b` differs from `F1a` only at starting karyotypes that are inside the fit domain but off `R_d`. If item 2 shows that most start mass off `R_d` is `dropped`, the two will be nearly the same.
  - Whether `F1c` beats `F1b` I am not confident: the dosage coefficients are estimated on majors and one-step neighbours and are shrunk hard by the prior, so they carry limited information for karyotypes two or more steps away. It is cheap, which is why it is worth one try.
- **Done when.** Judged by rung S of the ladder (section 4.7), with guardrails F-b, F-c, F-d holding.

### 确定性传播器 DET 和它的三项检验 / The deterministic propagator DET and its three checks

中文

- **问题（H）。** ABM 的预测有随机噪声，也贵。后面要试的变体很多（`F2` 的敏感性、`F3` 的 20 组抽样），在 ABM 上跑不起。需要一个直接算期望的传播器。但它是 ABM 的近似：一步期望对得上，不等于 70 天、带淘汰和群体上限的轨迹对得上。**没有通过检验之前，DET 不能用来做任何决定。**
- **做法。** `src/kn_ua_det.cpp` 的每条规则都从 ABM 自己的定义推出：研究内的模拟器源码副本（`sideline_alfak_lit4/speed/src/`，哈希已登记；这台 Mac 上没有，在 RED 上）和引擎参数（[kn_e2_lib.R](karst_next_20261205_1433/R/kn_e2_lib.R) 29 行：群体 2e5、上限 2e7、步长 0.1、淘汰存活 0.01）。规格里每条规则注明源文件和行。地图之外的子细胞照 ABM 的规则处理，并报告其质量，不做任何悄悄的重归一化。错分离核对每个（数据集、地图、`beta`）只建一次，各组抽样复用。规格作者和实现者只读本方案和研究目录内的源码；任何人都不打开研究目录之外的传播器代码。
- **三项检验。**

  | 检验 / Check | 做法 / Method | 通过条件 / Passes if |
  |---|---|---|
  | V1 一步 / one step | 在几个 3–5 个核型的玩具例子上，DET 的一步期望对 ABM 在大量种子上的平均 / on toy cases of 3–5 karyotypes, DET's one-step expectation against the ABM mean over many seeds | 差在 3 个蒙特卡洛标准误之内 / within 3 Monte Carlo standard errors |
  | V2 收敛 / convergence | 40 套计时批上，`K0` 的地图：ABM 平均 5 次和 20 次，各与 DET 比 `LS` 和 `W1` / on the 40 timing sets with the `K0` map: ABM means of 5 and of 20 runs, each against DET in `LS` and `W1` | 至少 30 套里，20 次平均比 5 次平均更接近 DET / in at least 30 sets the 20-run mean is closer to DET than the 5-run mean |
  | V3 一致 / agreement | 2A-1 的每一个阶梯比较，在两个试点集合上：DET 给出的差值方向对 5 次 ABM 给出的方向 / for every ladder comparison of 2A-1 on both pilot sets: the sign of the difference under DET against that under 5-run ABM | 凡是 ABM 的区间不含 0 的地方，方向都相同 / the same sign wherever the ABM interval excludes 0 |

- **预期。** V1、V2 通过。DET 在可达的核型上没有零概率格，所以同一张地图上它的 `LS` 一般高于 5 次 ABM；这正是 4.4 节要求同口径参照的原因。V3 对 `F1` 这种大的效应应该通过。
- **不通过怎么办。** V1 或 V2 不过：DET 有错，修到过为止。V3 不过：DET 只作旁列读数，不作触发条件；`F2` 只在 5 次 ABM 上跑主设定，`F3` 的检验及其费用交 Tao 决定。停。

English

- **Problem (H).** ABM forecasts carry random noise and are dear. The variants to be tried later are many (sensitivity settings of `F2`, 20 draws for `F3`) and cannot be afforded on the ABM. A propagator that computes the expectation directly is needed. But it is an approximation of the ABM: agreement of the one-step expectation says nothing about a 70-day trajectory with culling and a population cap. **Until it passes its checks, DET decides nothing.**
- **Method.** Every rule of `src/kn_ua_det.cpp` is derived from the ABM's own definition: the copy of the simulator source inside the study (`sideline_alfak_lit4/speed/src/`, hash recorded; not on this Mac, on RED) and the engine settings ([kn_e2_lib.R](karst_next_20261205_1433/R/kn_e2_lib.R) line 29: population 2e5, cap 2e7, step 0.1, culling survival 0.01). The spec names source file and line for each rule. Daughters outside the map are treated as the ABM treats them and their mass is reported, with no silent renormalisation. The missegregation kernel is built once per (data set, map, `beta`) and reused across draws. The spec's author and the implementer read only this plan and sources inside the study folder; nobody opens propagator code outside it.
- **The three checks** are in the table above.
- **Expected.** V1 and V2 pass. DET has no zero-probability cells among reachable karyotypes, so on one map its `LS` is generally above that of 5-run ABM; this is the very reason section 4.4 asks for matched references. V3 should pass for effects as large as `F1`.
- **If a check fails.** V1 or V2: DET is wrong and is repaired until they pass. V3: DET is a side reading and never a trigger; `F2` runs its primary setting on 5-run ABM only, and the test of `F3` with its cost goes to Tao. Stop.

### 2A-1 的臂 / The arms of 2A-1

| 臂 / Arm | 地图 / Map | 水平 / Level | 5 次 ABM / 5-run ABM | DET |
|---|---|---|---|---|
| `K0` | `R_d` | `mean_g0` | 已存 / stored | 新 / new |
| `K0m` | `R_d` | `mean_model` | 新 / new | 新 / new |
| `F1a·g0` | `R_d ∪ P0` | `mean_g0` | 阶段 1 的 `K-filled` / the `K-filled` of stage 1 | 新 / new |
| `F1a·m`、`F1b·g0`、`F1b·m` | `R_d ∪ P0` | 各自 / each | 新 / new | 新 / new |
| `F1c·g0`、`F1c·m`（若进 / if entered）| `R_d ∪ P0` | 各自 / each | 新 / new | 新 / new |
| `N`、`T` | `U` | 真值 / truth | 已存（`stage C` 的 `N` 来自阶段 1）/ stored (`N` of `stage C` from stage 1) | 新 / new |
| `N-g0`、`N-gm` | `U` | 两种水平 / the two levels | `N-g0` 来自阶段 1 / `N-g0` from stage 1 | 新 / new |

中文：`R_d` 配 `mean_model` 的 `K0m` 是必须的：没有它，“加 `F1`”只能与已存的 `K0` 比，`F1` 和 `F4` 就混在一起了。

English: `K0m`, the original map at `mean_model`, is required: without it "adding `F1`" can only be compared with the stored `K0`, and `F1` is then mixed with `F4`.

### 步骤 2A.7　`z` 核验单 / The `z` check sheet

中文

- **问题。** `F2` 按信噪比 `z` 收缩。`z` 的分母用哪个标准差，决定了 `F2` 是过度收缩、不收缩，还是真的在区分噪声和信号。这件事可以在跑任何传播之前、只看 `z` 的分布就判断出来。
- **做法。** 在地图的尺度上，`δ_i` 是节点的值减去起点加权平均，`z_i = |δ_i| / s_i`，`w_i = max(0, 1 − c / z_i²)`，`c = 2`。三种分母：

  | 分母 / Denominator | 定义 / Definition | 用途 / Role |
  |---|---|---|
  | `s_floor` | `sqrt(s_model² + (floor·birth_rate·(1 + shell) / v)²)`，`floor = 0.009`（[../R/sparse-joint.R](../R/sparse-joint.R) 362 行），`v` 是外流除数 / `v` the efflux divisor | **主设定 / primary** |
  | `s_model` | 纯模型后验标准差 / the pure model posterior sd | 敏感性 / sensitivity |
  | `s_cal` | 校准后的标准差 / the calibrated sd | 只进核验单 / check sheet only |

  节点分四层：major；域内有细胞的非 major；域内没有细胞的邻居；域外。每种分母、每一层报告 `w = 0`、`0 < w < 0.9`、`w ≥ 0.9` 三档的占比：有细胞的层同时按起点质量加权和按节点等权；没有细胞的层只能按节点等权（它们的起点质量是零）。
- **事前写定的规则。**
  - **无作用：** 起点质量的 ≥ 95% 落在 `w ≥ 0.9`，**并且**每个没有细胞的层按节点等权也有 ≥ 95% 落在 `w ≥ 0.9`。这个分母下的 `F2` 不跑传播。
  - **该层置中性：** 某一层 ≥ 95% 的节点 `w = 0`。这时 `F2` 在这一层等于“全部取起点平均值”，改用这个名字单列一条不含 `z` 的臂。两条规则同时成立时以这一条为准。
  - 主设定 `s_floor` 被判“无作用”，阶梯的 Z 级跳过。
- **预期。**
  - `s_cal`：`z` 大致有上界 `1 / deficit`（有细胞的约 1.67，没有细胞的约 0.91），所以权重至多约 0.28 或直接为 0。它会把一切压向中性，不能用。
  - `s_model`：模型的区间偏窄（K10），按正态近似相当于标准差小了约 1.7 倍和 2.9 倍，`z` 被放大，`F2` 在有细胞的节点上几乎不起作用。
  - `s_floor`：介于两者之间。它不与效应成正比，所以没有上界；它含“每次分裂的误差地板”，所以不过窄。我预期它在细胞很少的非 major 节点上给出分级的权重，这正是 K5 所说的噪声所在。
- **验收。** 核验单和独立复算一致。

English

- **Problem.** `F2` shrinks by a signal-to-noise ratio `z`. Which standard deviation is in the denominator of `z` decides whether `F2` over-shrinks, does not shrink, or really tells noise from signal. This can be judged before any propagation, from the distribution of `z` alone.
- **Method.** On the scale of the map, `δ_i` is the node's value minus the start-weighted mean, `z_i = |δ_i| / s_i`, `w_i = max(0, 1 − c / z_i²)`, `c = 2`. The three denominators are in the table above. Nodes fall into four strata: majors; non-majors in the domain with cells; neighbours in the domain without cells; outside the domain. For each denominator and stratum the sheet gives the shares with `w = 0`, `0 < w < 0.9` and `w ≥ 0.9`: weighted by start mass and by equal node weight for strata with cells; by equal node weight only for strata without cells (their start mass is zero).
- **Rules fixed in advance.**
  - **No effect:** ≥ 95% of start mass has `w ≥ 0.9`, **and** in every stratum without cells ≥ 95% of nodes by equal weight have `w ≥ 0.9`. `F2` under that denominator is not propagated.
  - **Stratum set to neutral:** in a stratum ≥ 95% of nodes have `w = 0`. `F2` then equals "everything at the start mean" in that stratum and is run under that name as an arm without `z`. Where both rules hold, this one takes precedence.
  - If the primary `s_floor` is "no effect", rung Z of the ladder is skipped.
- **Expected.**
  - `s_cal`: `z` is roughly bounded by `1 / deficit` (about 1.67 with cells, about 0.91 without), so weights are at most about 0.28 or simply 0. It pushes everything to neutral and cannot be used.
  - `s_model`: the model's intervals are too narrow (K10); under a normal approximation its sd is too small by about 1.7 and 2.9 times, `z` is inflated, and `F2` does almost nothing at nodes with cells.
  - `s_floor`: between the two. It is not proportional to the effect, so it has no bound; it carries the "error per division" floor, so it is not too narrow. I expect graded weights at non-major nodes with few cells, which is where the noise of K5 sits.
- **Done when.** The sheet and its independent recomputation agree.

### 门控 G2A1 / Gate G2A1

| 看到什么 / What is seen | 下一步的建议 / What I would propose next |
|---|---|
| 无参修正之后配置已不低于同口径 `N`，`K_h` 的剩余量小 / after the parameter-free fixes the configuration is no longer below the matched `N` and what is left of `K_h` is small | 2A-2 缩小：`F2`、`F3` 只在 DET 上各跑主设定一次，作记录 / 2A-2 shrinks: `F2` and `F3` each run their primary setting once on DET, for the record |
| 仍低于 `N`，`K_h` 大 / still below `N`, `K_h` large | 值的误差是主因；2A-2 照计划，阶段 3 的重要性上升 / errors of values are the main cause; 2A-2 as planned, and stage 3 gains weight |
| 反转条件成立（`K0m` 两边都 `worse`）/ the reversal condition holds (`K0m` `worse` on both) | 停。Tao 决定阶梯的基准用哪个水平 / stop. Tao decides which level is the base of the ladder |
| V3 不过 / V3 fails | 停。DET 降为旁列；`F3` 的检验方式和费用由 Tao 定 / stop. DET becomes a side reading; Tao decides how `F3` is tested and at what cost |
| `z` 核验单判 `s_floor` “无作用” / the check sheet finds `s_floor` "no effect" | 跳过 `F2` / `F2` is skipped |

---

## 9. 阶段 2A-2：需要判断的预测端因子 / Stage 2A-2: the forecast-side factors that need judgement

中文：**这一阶段解决什么：** 问题 C（小步是噪声）和 G（不确定度没有传到预测里），外加一个现实问题：用户通常不知道真实的错分离率。

English: **What this stage solves:** problems C (small steps are noise) and G (uncertainty is not carried into the forecast), and one practical question: a user usually does not know the true missegregation rate.

| 步骤 / Step | 内容 / Content | 模型 · 强度 / Model · effort |
|---|---|---|
| 2A.9 | `kn_ua_shrink.R` 和按抽样传播的代码、单测、审计 / `kn_ua_shrink.R` and the per-draw propagation code, tests, audit | 实现 Sonnet 5.6 · high；审计 Opus 5.6 · high |
| 2A.10 | `F2` 在 DET 上：主设定和敏感性；护栏 F-a；`K_h` / `F2` on DET: primary and sensitivity settings; guardrail F-a; `K_h` | 运行 Haiku 5.5 · low；复算 Sonnet 5.6 · medium |
| 2A.11 | `F2` 主设定在 5 次 ABM 上（只在 2A.10 过了之后）/ the primary `F2` on 5-run ABM (only if 2A.10 passed) | 运行 Haiku 5.5 · low |
| 2A.12 | `F3` 在 DET 上：20 组抽样，主设定和对照；50 组对 20 组的核对 / `F3` on DET: 20 draws, primary and contrast; the check of 50 against 20 draws | 运行 Haiku 5.5 · low；复算 Sonnet 5.6 · medium |
| 2A.13 | 默认臂和既有选项的对照 / the default arm and the existing options | 运行 Haiku 5.5 · low；复算 Sonnet 5.6 · medium |
| 2A.14 | 条件触发：20 次 ABM 的三条参照和两条臂（Tao 确认费用后）/ conditional: three references and two arms at 20 ABM runs (after Tao confirms the cost) | 运行 Haiku 5.5 · low；复算 Sonnet 5.6 · medium |
| 2A.15 | 按阶梯定出一个配置；报告和逐数核对 / one configuration fixed by the ladder; report and number check | Opus 5.6 · high；核对 Sonnet 5.6 · medium |
| **G2A2** | **停：Tao 放行 2B / stop: Tao releases 2B** | 人（Tao）|

### 因子 F2　按信噪比收缩 / Factor F2: shrinkage by signal-to-noise

中文

- **问题（C）。** 在小步上，预测“没有差别”比 KARST 准 22%（K5）：小的适应度差多半是噪声。预测把这些噪声乘上时距再取指数。
- **做法。** 收缩后的值 `f̃_i = f̄_0 + w_i·δ_i`，`f̄_0` 是起点加权平均，`w_i` 来自核验单的主设定（`s_floor`，`c = 2`）。与 `F3` 合用时，抽样的波动同步缩小：`f̃_i^(m) = f̃_i + sqrt(w_i)·(f_i^(m) − f̂_i)`。先在 DET 上跑（2A.10），过了再在 5 次 ABM 上跑一次（2A.11），阶梯的 Z 级以 ABM 的结果为准。敏感性设定只在 DET 上跑：分母换成 `s_model`；`c = 1` 和 `c = 4`；没有细胞的节点用 `c = 4` 并限制向下偏移不超过 `max(2·s_i, 0.05)` 的分层版本。它们不能晋级。
- **预期。**
  - 数值上：如果 `z` 真的挑出了小步，距离 1 处的节点 RMSE 应该下降，因为 K5 说那里有 22% 的余地。
  - 风险：大步本来只恢复三分之一（K4），再收缩会更低。`F2` 因此不按 `R-large` 评，但必须过护栏 F-a（节点 RMSE 比 ≤ 1.02）。
  - 预测上：方向不确定。要特别留意一种假收益：把没有细胞的邻居从“被惩罚”拉回“平均”，会让质量摊得更开、零概率格变少，`LS` 上升而景观并没有更准。这种情况下 `K_h` 不会改善，RMSE 会上升，护栏 F-a 就是拦它的。
- **验收。** 阶梯 Z 级的上升条件和护栏 F-a 都成立才加入配置。

English

- **Problem (C).** On small steps, predicting "no difference" is 22% more accurate than KARST (K5): small fitness differences are mostly noise. A forecast multiplies that noise by the horizon and exponentiates it.
- **Method.** The shrunk value is `f̃_i = f̄_0 + w_i·δ_i`, with `f̄_0` the start-weighted mean and `w_i` from the primary setting of the check sheet (`s_floor`, `c = 2`). Used with `F3`, the spread of the draws shrinks with it: `f̃_i^(m) = f̃_i + sqrt(w_i)·(f_i^(m) − f̂_i)`. It runs on DET first (2A.10) and, if it passes, once on 5-run ABM (2A.11); rung Z of the ladder is judged on the ABM result. Sensitivity settings run on DET only: `s_model` as the denominator; `c = 1` and `c = 4`; and a tiered version with `c = 4` at nodes without cells and the downward offset limited to `max(2·s_i, 0.05)`. They cannot be promoted.
- **Expected.**
  - Numerically: if `z` really picks out the small steps, node RMSE at distance 1 should fall, since K5 says there is 22% of room there.
  - Risk: large steps are recovered to a third only (K4) and shrinkage lowers them further. `F2` is therefore not judged on `R-large`, but it must pass guardrail F-a (node RMSE ratio ≤ 1.02).
  - For forecasts: the direction is uncertain. One false gain needs watching: pulling neighbours without cells from "penalised" back to "average" spreads mass wider and removes zero-probability cells, so `LS` rises while the landscape is no more accurate. In that case `K_h` does not improve and RMSE rises; guardrail F-a is there to stop it.
- **Done when.** It joins the configuration only if the step-up condition of rung Z and guardrail F-a both hold.

### 因子 F3　后验平均预测 / Factor F3: the posterior-averaged forecast

中文

- **问题（G）。** 现在的预测只用景观的一个点估计。景观是不确定的；指数增长下，“平均景观的预测”不等于“各个可能景观的预测的平均”。
- **做法。** 取 20 组联合后验抽样（10 对镜像），每组传播一次，把 20 个频率向量平均。主设定用 `draws_model`（模型自己的后验）；对照用 `draws_cal`（加了校准膨胀）。先在 DET 上比“20 组抽样”与“点估计”。另抽 60 套核对 50 组与 20 组的 `LS` 差不超过 0.005。
- **预期。**
  - 效应的大小由 `h²σ²/2` 这一项决定：对数正态下 `E[exp(h·f)] = exp(h·μ + h²σ²/2)`。所以 11 天时很小，70 天时才看得见。
  - 主设定下 `σ` 偏小（K10），效应可能很小。
  - 对照设定下 `σ` 约为 `deficit × |δ|`。当 `|δ|·h > 2 / deficit²`（`deficit = 1.1` 时为 1.65）时，这一项会超过均值项：一个被判为“较差”的核型反而得到净加成。70 天、相对适应度 −0.03 / 天的节点就在这个范围内（`|δ|·h = 2.1`）。所以如果对照设定只在 70 天“赢”，并且它的等效速率的 `K_h` 变差，那是假赢家，不是不确定度传播的功劳。这正是设对照的目的。
  - 20 组抽样估计对数正态的均值在 `h·σ` 大时不稳，所以要核对 50 组对 20 组。
- **在 ABM 上的确认（2A.14，条件触发）。** 触发条件：DET 上主设定相对点估计在一个试点集合上为 `better`、在另一个上不是 `worse` 也不是 `behind`；V3 已通过；Tao 确认费用。在 `pool3` 和 `stage C` 的 300 套试点上跑：
  - 三条参照各补 15 粒种子到 20 粒：`K0`、`N`、`T`；
  - 当前配置的“点估计 × 20 粒种子”；
  - 当前配置加 `F3` 的“20 组抽样 × 每组 1 粒种子”。
  
  阶梯 P 级比较的是后两条。**理由：** `F3` 平均了 20 次运行，而点估计的臂只平均 5 次；不把点估计也跑到 20 次，后验平均的效果和“多平均几次”的效果就分不开。
- **验收。** P 级的上升条件在 ABM 的这对比较上成立，才加入配置。

English

- **Problem (G).** Today's forecast uses one point estimate of the landscape. The landscape is uncertain, and under exponential growth "the forecast of the mean landscape" is not "the mean of the forecasts of the possible landscapes".
- **Method.** Take 20 joint posterior draws (10 mirrored pairs), propagate each once and average the 20 frequency vectors. The primary setting uses `draws_model` (the model's own posterior); the contrast uses `draws_cal` (with the calibration's inflation). "20 draws" is first compared with "point estimate" on DET. On 60 sets, 50 draws are checked against 20: the `LS` difference must not exceed 0.005.
- **Expected.**
  - The size of the effect is set by the term `h²σ²/2`: for a log-normal, `E[exp(h·f)] = exp(h·μ + h²σ²/2)`. So it is very small at 11 days and visible only at 70.
  - Under the primary setting `σ` is too small (K10), and the effect may be very small.
  - Under the contrast `σ` is about `deficit × |δ|`. When `|δ|·h > 2 / deficit²` (1.65 for `deficit = 1.1`) this term exceeds the mean term: a karyotype judged "worse" gets a net bonus. A node at −0.03 per day of relative fitness at 70 days is inside that range (`|δ|·h = 2.1`). So if the contrast "wins" at 70 days only, and the `K_h` of its effective rate gets worse, it is a false winner and not a merit of propagating uncertainty. Showing this is what the contrast is for.
  - Twenty draws estimate a log-normal mean poorly when `h·σ` is large; hence the check of 50 against 20.
- **Confirmation on the ABM (2A.14, conditional).** Trigger: on DET the primary setting is `better` than the point estimate on one pilot set and neither `worse` nor `behind` on the other; V3 has passed; Tao confirms the cost. On the 300 pilot sets of `pool3` and `stage C`:
  - 15 seeds are added to each of three references to make 20: `K0`, `N`, `T`;
  - the current configuration as "point estimate × 20 seeds";
  - the current configuration with `F3` as "20 draws × 1 seed each".

  Rung P compares the last two. **Reason:** `F3` averages 20 runs while the point-estimate arm averages 5; unless the point estimate is also run 20 times, the effect of posterior averaging cannot be told from the effect of "averaging more runs".
- **Done when.** It joins the configuration only if the step-up condition of rung P holds for this pair on the ABM.

### 步骤 2A.13　默认臂和既有选项 / The default arm and the existing options

中文

- **问题。** oracle 臂给方法真实的错分离率。真实使用中速率通常不知道，方法拿到的是默认值 `5e-5`。一个只在知道速率时才有用的配置，对两时间点的用户帮助有限。
- **做法。** 在 360 套上、默认臂里：拟合三次（默认设置；`balance_level = "free"`；`initial_state = "free"`），读轴 I；预测四条（默认拟合的原配置；默认拟合配选出的预测端配置；`balance_level = "free"` 的拟合配选出的预测端配置；默认臂的中性预测），5 次 ABM，读轴 II。`stage C` 试点缺的默认臂拟合和中性预测在这里补。
- **预期。** 没有先验数字。按机理，`balance_level = "free"` 应该在速率给错时最有用，因为平衡先验的水平取决于 `beta`；`initial_state = "free"` 给出问题 F 的一个零代码读数，供 P2 和 `M4` 参考。
- **验收。** 护栏 F-d：选出的配置在默认臂上相对同口径 `K0` 不是 `worse` 也不是 `behind`。报告首行同时写 oracle 臂和默认臂的读数；两者的词不同时明说。

English

- **Problem.** The oracle arm gives the methods the true missegregation rate. In real use the rate is usually unknown and a method gets the default `5e-5`. A configuration that helps only when the rate is known does little for a user of two-time-point data.
- **Method.** On the 360 sets in the default arm: three fits (default settings; `balance_level = "free"`; `initial_state = "free"`), read on axis I; four forecasts (the original configuration on the default fit; the chosen forecast-side configuration on the default fit; the same on the `balance_level = "free"` fit; the neutral forecast of the default arm), 5-run ABM, read on axis II. The default-arm fits and neutral forecasts missing for the `stage C` pilot are made here.
- **Expected.** There is no prior number. By mechanism, `balance_level = "free"` should help most when the rate given is wrong, since the level of the balance prior depends on `beta`; `initial_state = "free"` gives a reading on problem F at no code cost, for P2 and `M4`.
- **Done when.** Guardrail F-d: on the default arm the chosen configuration is neither `worse` nor `behind` the matched `K0`. The first lines of the report give the readings of both arms, and say so plainly if their words differ.

---

## 10. 阶段 2B：在没用过的基景观上验证 / Stage 2B: verification on bases not used so far

中文：**这一阶段解决什么：** 2A 在 14 个试点基景观上从很多臂里选出了一个配置。选出来的东西在选它的数据上总是显得更好。2B 把冻结的配置原样拿到留出的基景观上，看增益还剩多少。

English: **What this stage solves:** 2A picked one configuration among many arms on 14 pilot bases. Whatever is picked always looks better on the data that picked it. 2B takes the frozen configuration unchanged to the held-out bases and sees how much of the gain is left.

| 步骤 / Step | 内容 / Content | 模型 · 强度 / Model · effort |
|---|---|---|
| 2B.1 | 任务表（留出基景观、两时间点设计、两个臂），审计 / task tables (held-out bases, two-time-point designs, both arms), audit | 编写 Sonnet 5.6 · medium；审计 Opus 5.6 · high |
| 2B.2 | 运行冻结的配置；补缺的参照 / run the frozen configuration; make missing references | Haiku 5.5 · low |
| 2B.3 | 打分一次；独立复算 / score once; independent recomputation | Sonnet 5.6 · low；复算 Sonnet 5.6 · medium |
| 2B.4 | 报告和逐数核对 / report and number check | Opus 5.6 · high；核对 Sonnet 5.6 · medium |
| **G2B** | **停：Tao 定预测端的最终配置，并决定阶段 3 放行哪些模块 / stop: Tao fixes the final forecast-side configuration and decides which modules of stage 3 are released** | 人（Tao）|

中文

- **数据。** 主读数：`pool3` 留出的 15 个基景观（约 980 套）和 `stage C` 留出的 9 个基景观（1,080 套），九个两时间点设计，oracle 和默认两个臂。护栏：`bg-G` 的全部 9 个和 `bg-MG` 的全部 12 个基景观，分开判。试点基景观和最低速率的 `r1` 列在旁边。
- **不调任何东西。** 配置、常数、规则都是 G2A2 冻结的那一套。需要改任何一项就停。
- **判定。** 冻结配置相对同口径 `K0`，在 `pool3` 留出集和 `stage C` 留出集上都为 `better`，护栏全部成立，记为“开发集上得到验证”。报告首行另写它相对同口径 `N` 的位置（高于、低于、未显示有差别），因为起因就是“默认 KARST 不如中性”（K2）。与 alfak 的比较，在已有 alfak 预测的集合上列在旁边。
- **如果配置里有 `F3`。** 同口径要求 20 次的对照。留出的约 2,060 套全部补到 20 次要约 3,700 CPU-小时（每套 1.8）；默认做法是每个留出基景观抽 15 套，共 360 套，约 650 CPU-小时。由 Tao 在 G2A2 选。
- **预期。** 留出集上的增益小于试点上的，这是挑选造成的，正常。有一项可以事先对照：`F1a` 配 `mean_g0` 就是阶段 1 的 `K-filled`，阶段 1 已经在全部基景观上跑过。那不算挑选，因为它是事前指定的单独一条臂；阶梯的每次选择只用试点基景观。
- **停机。** 配置在留出集上不是 `better`：停，如实报告。不换配置重来。

English

- **Data.** Main readings: the 15 held-out bases of `pool3` (about 980 sets) and the 9 held-out bases of `stage C` (1,080 sets), the nine two-time-point designs, oracle and default arms. Guardrails: all 9 bases of `bg-G` and all 12 of `bg-MG`, judged apart. The pilot bases and the lowest rate `r1` stand beside.
- **Nothing is tuned.** Configuration, constants and rules are those frozen at G2A2. A need to change any of them stops the work.
- **Verdict.** If the frozen configuration is `better` than the matched `K0` on both the held-out `pool3` and the held-out `stage C`, with every guardrail holding, it is recorded as "verified on development data". The first lines also give its position against the matched `N` (above, below, not shown to differ), since the whole matter began with "default KARST is worse than neutral" (K2). The comparison with alfak stands beside, on sets that have alfak forecasts.
- **If the configuration contains `F3`.** Matched references mean 20-run comparators. Bringing all of the roughly 2,060 held-out sets to 20 runs costs about 3,700 CPU-hours (1.8 per set); the default is 15 sets per held-out base, 360 sets, about 650 CPU-hours. Tao chooses at G2A2.
- **Expected.** The gain on the held-out bases is smaller than on the pilot; that is the effect of selection and is normal. One item can be compared beforehand: `F1a` at `mean_g0` is the `K-filled` of stage 1, which stage 1 has run on every base. That is not selection, because it is a single arm named in advance; every choice of the ladder uses pilot bases only.
- **Stop.** If the configuration is not `better` on the held-out bases: stop and report it as it is. No second try with another configuration.

---
## 11. 阶段 3：模型端的模块 / Stage 3: the model modules

中文：**这一阶段解决什么：** 预测端修好之后还剩下的，是景观本身的误差：大步被压扁（D）、方向错（E）、崛起 major 的初态（F）、稀疏节点的偏斜（G）。这些只有改模型才能动。每个模块单独立项、单独过关，过了的才合在一起。

English: **What this stage solves:** what is left once the forecast side is repaired is the error of the landscape itself: large steps shrunk (D), wrong direction (E), the initial state of risen majors (F), skewness at sparse nodes (G). Only a change of the model can move these. Each module is its own project with its own gate, and only those that pass are combined.

中文：**这一阶段的读数是什么性质。** 到这里，开发集的基景观都已经用过。阶段 3 的读数全部是开发读数，不是确认。确认只有一次，在封存的确认集上，属于阶段 4 之后另行批准的工作。

English: **What kind of reading this stage gives.** By now every base of the development data has been used. All readings of stage 3 are development readings, not confirmation. Confirmation happens once, on the sealed confirmation split, as work approved separately after stage 4.

| 步骤 / Step | 内容 / Content | 模型 · 强度 / Model · effort |
|---|---|---|
| 3.0 | 模块顺序：按阶段 1 的轴 I 归因排，Tao 在 G2B 定。默认顺序 `M4`、`M2`、`M3`、`M1`、`M5` / order of modules: by the axis-I profile of stage 1, fixed by Tao at G2B. Default order `M4`, `M2`, `M3`, `M1`, `M5` | 主会话 Opus 5.6 · high；人（Tao）|
| 3.x.1 | 设计笔记；另一代理做数学审计 / design note; mathematical audit by another agent | Opus 5.6 · high（两个代理 / two agents）|
| 3.x.2 | 隔离构建 `build/ua_<模块>/` 和单测；开关关闭时与现版按位相同 / isolated build and unit tests; with the switch off, bitwise equal to the current version | 见下表 / see the table below |
| 3.x.3 | 代码与隔离审计，按哈希冻结 / audit of code and isolation, frozen by hash | Opus 5.6 · high |
| 3.x.4 | 360 套试点：重拟，读轴 I；经冻结的预测端读轴 II；两个臂 / the 360 pilot sets: refit, axis I; axis II through the frozen forecast side; both arms | 运行 Haiku 5.5 · low；复算 Sonnet 5.6 · medium |
| 3.x.5 | 模块门控笔记；**停：Tao 决定它进不进组合 / gate note of the module; stop: Tao decides whether it joins the stack** | Opus 5.6 · high；人（Tao）|
| 3.S | 组合过关的模块，逐个去掉一个再比 / stack the modules that passed and compare with each one left out | 运行 Haiku 5.5 · low；复算 Sonnet 5.6 · medium；报告 Opus 5.6 · high |
| **G3** | **停：Tao 定唯一的候选组合 / stop: Tao fixes the one candidate stack** | 人（Tao）|

### 各模块 / The modules

| 模块 / Module | 解决的问题 / Problem | 改什么 / What changes | 过关条件（护栏 N-a 至 N-d 之外）/ Pass criterion (beyond guardrails N-a to N-d) | 实现的档位 / Tier of the implementation |
|---|---|---|---|---|
| `M4` 崛起 major 的初态 / initial state of risen majors | F（K7–K9）| P2 笔记里通过数学审计的候选。`M4a` 只改 R 端；`M4b`、`M4c` 要改 TMB 模型 / the candidates of the P2 note that passed the mathematical audit. `M4a` changes the R side only; `M4b`, `M4c` change the TMB model | 崛起 major 之间适应度差的恢复：配对增益的中位数 ≥ 0.10 且区间在 0 之上；没有崛起 major 的数据集按位不变；平稳数据上误差的上升 ≤ 2% / recovery of the fitness difference among risen majors: paired gain with a median ≥ 0.10 and its interval above 0; data sets without a risen major bitwise unchanged; error on stationary data up by at most 2% | `M4a` Sonnet 5.6 · high；`M4b`、`M4c` Opus 5.6 · xhigh |
| `M2` 解耦的染色体趋势 / decoupled chromosome trend | E（K6）| 不新建：接入 L2d 线已有的解耦形式的拟合 / nothing new is built: the fits of the decoupled forms the L2d line already has are connected | 对侧错低率下降，区间不含 0；轴 II 相对“冻结预测端 + 默认拟合”不是 `worse` 也不是 `behind` / the wrongly-low rate falls with an interval that excludes 0; on axis II neither `worse` nor `behind` "frozen forecast side + default fit" | Sonnet 5.6 · high |
| `M3` 残差先验 / residual prior | D（K4）| 不在这里开发：O-L1e 线有自己的计划和门控（[PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md)）。那条线过了它的门控，才把它的形式接进来 / not developed here: line O-L1e has its own plan and gates ([PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md)). Its form is connected only after that line passes its gates | `R-large` 的配对增益中位数 ≥ 0.10 且区间在 0 之上（研究已有的 G-1）/ paired gain of `R-large` with a median ≥ 0.10 and its interval above 0 (the study's existing G-1) | Sonnet 5.6 · high |
| `M1` 域外趋势进包 / trend outside the domain, in the package | E（K13）| 给 `predict()` 加 `dropped_mode`，默认 `"level"` 与现版按位相同；趋势的协方差进抽样。只在 `F1c` 进了配置，或阶段 1 显示域外核型占 RMSE 的份额不小时才做 / add `dropped_mode` to `predict()`, with the default `"level"` bitwise equal to the current version; the trend's covariance enters the draws. Done only if `F1c` joined the configuration, or stage 1 shows a material share of RMSE on karyotypes outside the domain | 域外已观测核型上的 Spearman 增益区间在 0 之上，RMSE 不变差 / on observed karyotypes outside the domain, the interval of the Spearman gain above 0 and RMSE not worse | Sonnet 5.6 · high |
| `M5` 稀疏节点的局部求积 / local quadrature at sparse nodes | G | 只在 P3 的三条都满足时才做 / only if all three conditions of P3 held | 稀疏节点的 RMSE 下降且覆盖率更接近 95% / RMSE at sparse nodes falls and coverage is closer to 95% | Sonnet 5.6 · high |

### 每个模块的预期 / What to expect of each module

中文

- **`M4`。** 上限是有记录的：给出真实初态时 +0.322 和 +0.137（K8）。任何不读真值的形式都拿不到全部。已试过的 `K1a_wide` 拿到 0.179，但伤了平稳数据（K9）。所以预期是：增益可以过 0.10 的线，难点在“平稳数据上误差上升 ≤ 2%”这一条。候选只作用于 `y0 = 0` 且 `y1 > 0` 的状态，就是为了把伤害限制在这些状态上。2A.13 里 `initial_state = "free"` 的读数会提前给一个参照。
- **`M2`。** 默认趋势把“多一条拷贝的效应”和“少一条拷贝的效应”绑在一起，所以单侧事件的另一侧被错判为低的比例是 0.147 对 0.029（K6）。解耦应该把这个比例拉下来。但早先的记录是：这些形式配旧的预测端，在自有景观上的预测分数低于中性（[PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) 56 行）。配上修好的预测端之后，才能看出那是丢起点细胞造成的，还是这些形式本身的问题。
- **`M3`。** 标准很高：早先的 Student-t 形式增益 0.091，没有过 0.10（[PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 197–198 行）。本方案不替那条线做判断，只在它过关后接上预测端。
- **`M1`。** 预期作用小：域外核型离 major 至少两步，趋势系数在那里信息有限。
- **`M5`。** 预期多半在 P3 就关闭。

English

- **`M4`.** The ceiling is on record: +0.322 and +0.137 with the true initial state (K8). No form that does not read the truth can have all of it. The tried `K1a_wide` got 0.179 but harmed stationary data (K9). So the expectation is: the gain can pass the 0.10 line, and the hard part is "error on stationary data up by at most 2%". The candidates act only on states with `y0 = 0` and `y1 > 0` precisely to confine any harm to those states. The reading of `initial_state = "free"` in 2A.13 gives an early reference.
- **`M2`.** The default trend ties "the effect of one more copy" to "the effect of one fewer", which is why the other side of a one-sided event is wrongly called low at 0.147 against 0.029 (K6). Decoupling should bring that rate down. But the earlier record is that these forms, with the old forecast side, forecast below neutral on the own landscapes ([PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) line 56). Only with the repaired forecast side can it be told whether that came from lost starting cells or from the forms themselves.
- **`M3`.** The bar is high: the earlier Student-t form gained 0.091 and did not pass 0.10 ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) lines 197–198). This plan does not judge for that line; it only connects the forecast side once the line has passed.
- **`M1`.** A small effect is expected: karyotypes outside the domain are at least two steps from a major, where the trend coefficients carry limited information.
- **`M5`.** It will most likely close at P3.

### 步骤 3.S　组合与留一 / Stacking and leave-one-out

中文

- **问题。** 单独有用的模块合在一起未必都还有用：两个模块可能修的是同一处，也可能互相抵消。
- **做法。** 把过关的模块全部打开，再逐个关掉一个，比较全开与缺一。在轴 I 和轴 II 上都没有净增益的模块去掉。
- **数据。** Amendment 4 计划新做的十个耦合基景观（900 套）如果到时已经做好，留给这一步：它们没有在 2A 和 2B 里用过。同时在 2B 的留出基景观上读一遍，并注明这些基景观已经用来验证过一次预测端。
- **预期。** `M3` 和 `M4` 都作用在大步上，可能部分重叠；`M2` 作用在方向上，应该与它们互补。
- **验收。** 独立复算一致到 1e-12。然后是 G3。

English

- **Problem.** Modules that help alone need not all help together: two may repair the same thing, or cancel each other.
- **Method.** Switch on every module that passed, then switch one off at a time, and compare "all on" with "one off". A module with no net gain on either axis is removed.
- **Data.** If the ten new coupled bases that Amendment 4 plans (900 sets) exist by then, they are kept for this step: they were not used in 2A or 2B. The held-out bases of 2B are read as well, with the note that they have already served once to verify the forecast side.
- **Expected.** `M3` and `M4` both act on large steps and may overlap in part; `M2` acts on direction and should complement them.
- **Done when.** Independent recomputation agrees to 1e-12. Then G3.

---

## 12. 阶段 4：复算、终审、两份草案 / Stage 4: recomputation, final audit, two drafts

中文：**这一阶段解决什么：** 一条很长的链条（记录 → 分数 → 判定词 → 结论）里，任何一环出错都会让结论站不住。另外，开发集上的读数再好也不是确认。

English: **What this stage solves:** in a long chain (records → scores → words → conclusion) an error in any link undoes the conclusion. And a reading on development data, however good, is not confirmation.

| 步骤 / Step | 内容 / Content | 模型 · 强度 / Model · effort |
|---|---|---|
| 4.1 | 另一代理用另一套代码，从原始记录重算 2B 和 3.S 的全部判定表，容差 1e-12 / another agent, with other code, recomputes every verdict table of 2B and 3.S from the raw records, tolerance 1e-12 | Sonnet 5.6 · medium |
| 4.2 | 终审：隔离日志、哈希链、缺失率、事前写定的规则有没有被改动 / final audit: isolation logs, the chain of hashes, missing rates, whether any rule fixed in advance was changed | Opus 5.6 · high |
| 4.3 | 两份给 Tao 的草案：(a) 冻结的组合在封存确认集上的一次性评估方案；(b) 向后兼容的包修改规格（默认行为与现版按位相同）/ two drafts for Tao: (a) a one-time evaluation protocol of the frozen stack on the sealed confirmation split; (b) a backward-compatible spec of the package change (default behaviour bitwise equal to today's) | Opus 5.6 · high |
| **G4** | **停：两份草案都要 Tao 另行批准才执行 / stop: both drafts need Tao's separate approval before anything is done** | 人（Tao）|

中文：**预期。** 4.1 应与原结果完全一致；不一致就是发现了错误，查清之前不报任何结论。本方案到 G4 为止：不打开确认集，不改生产包。

English: **Expected.** 4.1 should agree exactly with the original results; a disagreement is a found error, and no conclusion is told before it is explained. This plan ends at G4: it opens no confirmation split and changes no production package.

---

## 13. 算力预算 / Compute budget

中文：单价取自研究内的实测（K17）：每次预测（5 次运行）`T` 0.27、`N` 0.30、`K0` 0.03 CPU-小时；地图大小介于两者之间的新成员按 0.10 估。下表是我的估算，不是实测；每个阶段先跑计时批，用实测替换。

English: Prices are the study's own measurements (K17): per forecast (5 runs) `T` 0.27, `N` 0.30, `K0` 0.03 CPU-hours; new members with maps of a size in between are put at 0.10. The table is my estimate, not a measurement; each stage starts with a timing batch whose result replaces it.

| 阶段 / Stage | 算了什么 / What is counted | 预计 / Expected | 上限 / Ceiling | 何时放行 / Released |
|---|---|---:|---:|---|
| 0 | 只读脚本 / read-only scripts | < 2 | 5 | 本次批准 / this approval |
| 1 | 四个新成员约 1,500；`stage C` 的 `N` 1,800 × 0.30 = 540；试点上两个成员 360 × 0.34 ≈ 120 / four new members about 1,500; `N` of `stage C` 540; two pilot members about 120 | 约 2,200 / about 2,200 | 4,300 | 本次批准 / this approval |
| P1–P3 | 三项前导诊断 / three pre-diagnostics | < 10 | 20 | 本次批准 / this approval |
| 2A.1–2A.4 | 计时批 40 套；V1、V2 / timing batch of 40 sets; V1, V2 | < 20 | 40 | 本次批准 / this approval |
| 2A-1 主跑 / main run | 重拟 360 套；六条新 ABM 臂 × 360 × 0.03–0.10；DET | 150–400 | 700 | G1 |
| 2A-2（不含 20 次 ABM / without 20-run ABM）| `F2` 的一条 ABM 臂；默认臂的拟合和预测；DET | 150–300 | 450 | G2A1 |
| 2A-2（20 次 ABM，条件触发 / 20-run ABM, conditional）| 300 套 × 1.8（三条参照各补 15 粒）= 540；两条臂约 210 / 300 sets × 1.8 (15 seeds added to three references) = 540; two arms about 210 | 750–1,000 | 1,500 | 触发后由 Tao 确认 / Tao confirms after the trigger |
| 2B | 冻结配置在约 2,060 套留出集和 606 套对照上，两个臂；缺的默认臂参照 / the frozen configuration on about 2,060 held-out sets and 606 control sets, both arms; missing default-arm references | 900–1,200 | 1,800 | G2A2 |
| 2B 加项（配置含 `F3` 时 / add-on if the configuration has `F3`）| 360 套抽样约 650 加两条臂；或留出集全部约 3,700 加两条臂 / the 360-set subsample about 650 plus two arms; or all held-out sets about 3,700 plus two arms | 900 或 / or 4,500 | 1,400 或 / or 5,500 | G2A2（Q9）|
| 3 | 每个模块：360 套重拟加两个臂的预测 / per module: refit of 360 sets and forecasts on both arms | 每个 150–350 / each | 逐个核定 / set per gate | G2B，逐个 / one by one |
| 4 | 复算和终审 / recomputation and audit | < 20 | 50 | G3 |

中文：本次批准放行的部分合计约 2,230 CPU-小时，上限约 4,365。阶段 1 的上限沿用研究内的算法：四个新成员都按 `T` 的单价 0.27 计（[PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) 121–123 行）。

English: What this approval releases adds up to about 2,230 CPU-hours, with a ceiling of about 4,365. The ceiling of stage 1 follows the study's own rule: each of the four new members at the price of `T`, 0.27 ([PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) lines 121–123).

---

## 14. 停下来等 Tao 的地方 / Where work stops for Tao

中文

1. 现在：批准本方案，并对第 15 节的 Q1–Q10 作裁定。
2. 门控：G1、G2A1、G2A2、G2B、阶段 3 每个模块的门控、G3、G4。
3. 任何守卫拒绝读取；出现任何非开发集的路径或真实数据路径。
4. 回归失败：已存的 `T`、`N`、`K0` 算不出原值；重拟偏离已存的地图；开关关闭时不是按位相同；拆解的各部分加不回缺口。
5. 一个成员或一个数组的失败超过 5%。
6. DET 的 V1 或 V2 修不到通过；V3 不通过。
7. 阶梯 L 级的反转条件成立。
8. 20 次 ABM 的触发条件成立：跑之前由 Tao 确认费用。
9. 计时批给出的估算超过第 13 节的上限；或一个数组在 25% 进度或结束时超过它自己估算的 1.5 倍。
10. Mac 剩余磁盘低于 300 MiB。
11. 需要改动任何已冻结的定义、常数、划分表或规则。
12. 2B 里冻结的配置在留出集上不是 `better`。

English

1. Now: approval of this plan and rulings on Q1–Q10 of section 15.
2. Gates: G1, G2A1, G2A2, G2B, the gate of each module of stage 3, G3, G4.
3. Any refusal by a guard; any path that is not development data, or a real-data path.
4. A failed regression: a stored `T`, `N` or `K0` does not come out again; a refit drifts from the stored map; a switch that is off is not bitwise equal; the parts of the split do not add up to the gap.
5. More than 5% failures of one member or one array.
6. V1 or V2 of DET cannot be made to pass; V3 fails.
7. The reversal condition of rung L holds.
8. The trigger of the 20-run ABM is met: Tao confirms the cost before it runs.
9. A timing batch gives an estimate above the ceiling of section 13; or an array is above 1.5 times its own estimate at 25% or at its end.
10. Free disk on the Mac below 300 MiB.
11. A need to change any frozen definition, constant, split table or rule.
12. In 2B the frozen configuration is not `better` on the held-out bases.

---

## 15. 需要 Tao 裁定 / For Tao to rule

| 编号 / No. | 问题 / Question | 我的建议 / Recommended | 备选 / Alternative |
|---|---|---|---|
| Q1 | 本方案继续不用 Fable 吗（2026-12-20 的指令）？/ does this plan go on without Fable (order of 2026-12-20)? | 继续：设计和审计用 Opus 5.6 · high / yes: design and audit on Opus 5.6 · high | 解除：规格、数学笔记和 4.2 终审改用 Fable 5.2 · high / lift it: specs, mathematical notes and the final audit 4.2 on Fable 5.2 · high |
| Q2 | 主读数只用九个两时间点设计，序列设计只列在旁边？/ main readings on the nine two-time-point designs only, series designs beside? | 是 / yes | 全部设计一起读 / all designs together |
| Q3 | 阶段 1 的两个水平成员跑多大范围？/ how widely do the two level members of stage 1 run? | 只在 360 套试点上（约 120 CPU-小时）/ on the 360 pilot sets only (about 120 CPU-hours) | 全部约 3,300 套（再加约 1,000）；或不跑 / all of about 3,300 sets (about 1,000 more); or not at all |
| Q4 | `stage C` 缺的 `N` 和默认臂从哪里来？/ where do the missing `N` and default arm of `stage C` come from? | Amendment 4 已有的就复用，没有的由本方案补 / reuse what Amendment 4 has made, make the rest here | 等 Amendment 4 全部跑完 / wait for Amendment 4 to finish |
| Q5 | `F4`：以一致性为由取拟合自己的水平，只在反转条件成立时停？/ `F4`: take the fit's own level on grounds of consistency, stopping only on the reversal condition? | 是 / yes | 按试点上的分数在两种水平里选 / choose between the two levels by score on the pilot |
| Q6 | 冻结这些设定：核验单的 95% 和 0.9；`F1c` 的 10%；`F2` 主设定 `s_floor` 配 `c = 2`；`F3` 主设定用 `draws_model`？/ freeze these settings: 95% and 0.9 of the check sheet; 10% for `F1c`; `s_floor` with `c = 2` as the primary of `F2`; `draws_model` as the primary of `F3`? | 照此冻结。这些数是我的判断，没有数据支持 / freeze as given. These numbers are my judgement, with no data behind them | 你指定别的值，在任何结果出来之前定 / other values of yours, fixed before any result |
| Q7 | DET 的定位？/ what is DET's role? | 筛选和诊断的工具；晋级的配置必须是 ABM 的 / a tool for screening and diagnosis; the promoted configuration must be an ABM one | 也可以晋级一个 DET 配置，这意味着将来给包加一个新的预测引擎 / a DET configuration may be promoted too, which means a new forecast engine for the package later |
| Q8 | 20 次 ABM 的做法？/ how is the 20-run ABM done? | 条件触发，限 300 套 / conditional, on 300 sets | 无条件跑；或不跑，`F3` 只在 DET 上读 / unconditional; or not at all, `F3` read on DET only |
| Q9 | 2B 里配置含 `F3` 时，20 次的对照跑多大？/ if the configuration of 2B has `F3`, how wide are the 20-run comparators? | 每个留出基景观抽 15 套，共 360 套 / 15 sets per held-out base, 360 in all | 留出集全部约 2,060 套 / all of about 2,060 held-out sets |
| Q10 | Amendment 4 的十个新耦合基景观做什么用？/ what are the ten new coupled bases of Amendment 4 used for? | 留给阶段 3 的组合读数 / kept for the stack reading of stage 3 | 并入 2B，留出集变成 15 + 19 个 / added to 2B, making the held-out set 15 + 19 bases |

---

## 16. 本方案不做的 / Not in this plan

| 路线 / Route | 为什么不做 / Why not | 出处 / Source |
|---|---|---|
| 任何真实数据的分析 / any analysis of real data | 研究的隔离规则 / the study's isolation rule | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 288 行 |
| 多时间点和合批拟合的改进 / improvements for multi-time-point and cohort fits | 主场景是两个时间点 / the main case is two time points | 同上 282 行 |
| 从计数估计错分离率或噪声项 / estimating the missegregation rate or a noise term from the counts | 已定不做 / ruled out | 同上 293 行 |
| 用记录的分裂数或起点下界（Package S）/ recorded divisions or a lower bound on the start (package S) | 已关闭 / closed | 同上 294 行 |
| 染色体筛查（`K0c`）/ chromosome screening (`K0c`) | 没有通过短间隔的无损准则 / failed the short-interval no-loss criterion | 同上 195–197 行 |
| 局部尺度（L3）/ local scale (L3) | 已关闭 / closed | 同上 872 行 |
| 父子中心化（L4）/ parent–child centring (L4) | 已关闭；记录明说这不构成它没有潜力的证据 / closed; the record says explicitly that this is no evidence that it has no potential | 同上 873 行 |
| 在保持稀疏的前提下给前向模型加二阶项 / second-order terms in the forward model under kept sparsity | 两步路径不落在既有的边上，只剩回流项；高速率下逐阶展开不收敛。见 P1 / no two-step path lands on an existing edge, so only return flow is left; at high rates the expansion does not converge. See P1 | 数学 / mathematics |
| 上千维潜变量的全局重要性抽样 / global importance sampling over thousands of latent dimensions | 权重必然退化。见 P3 / the weights must degenerate. See P3 | 数学 / mathematics |
| 外部生物学特征作先验 / external biological features as a prior | 用真值造的合成特征“有帮助”是构造保证的；真实特征不在本研究范围 / that a synthetic feature built from the truth "helps" is true by construction; real features are outside this study | — |
| 全局标量收缩；预测之后的线性混合 / global scalar shrinkage; linear mixing after the forecast | 本方案不做。我在研究目录内没有找到它们的模拟证据，所以不称“已证伪” / not pursued here. I found no simulation evidence on them inside the study folder, so they are not called "falsified" | — |
| 用自有计数估计做两阶段经验贝叶斯 / two-stage empirical Bayes on own-count estimates | 那些估计只对域内有细胞的核型存在，也不带标准误，替代不了 `F2` 在没有细胞的节点上的作用 / those estimates exist only for in-domain karyotypes with cells and carry no standard error, so they cannot replace `F2` where nodes have no cell | [../R/sparse-joint-own.R](../R/sparse-joint-own.R) 265–303 行 |

---

## 17. 常数表 / Table of constants

中文：每一行在 0.1 步写进台账。标“判定值”的是人为选的数，没有数据支持；改动它们属于第 14 节第 11 条。

English: Every row enters the ledger in step 0.1. Rows marked "judgement" are chosen numbers with no data behind them; changing one falls under item 11 of section 14.

| 常数 / Constant | 值 / Value | 性质 / Kind | 出处 / Source |
|---|---|---|---|
| `floor`（用于 `s_floor`）| 0.009 | 包内现值 / package value | [../R/sparse-joint.R](../R/sparse-joint.R) 362 行 |
| 初态先验的 sd / sd of the initial-state prior | 3 | 包内现值 / package value | 同上 1001 行 |
| `M4a(ii)` 的上限 / cap of `M4a(ii)` | `log 3` | 数学：零计数的 95% 上界 / mathematics: 95% bound for a zero count | P2 |
| 外流除数的下界 / floor of the efflux divisor | 0.05 | 判定值 / judgement | 2A.2 |
| `F2` 的 `c` | 2（敏感性 1、4）/ 2 (sensitivity 1, 4) | 判定值 / judgement | 2A.7 |
| 核验单的阈值 / thresholds of the check sheet | 95%；0.9 | 判定值 / judgement | 2A.7，Q6 |
| `F1c` 的进入线 / entry line of `F1c` | 10% | 判定值 / judgement | G1，Q6 |
| 抽样组数 / number of draws | 导出 50，传播 20；核对容差 0.005 / 50 exported, 20 propagated; check tolerance 0.005 | 判定值 / judgement | `F3` |
| V2 的通过线 / pass line of V2 | 40 套中 30 套 / 30 of 40 sets | 判定值 / judgement | DET |
| P3 的通过线 / pass line of P3 | 12 套中 10 套；耗时 ≤ 0.5 倍 / 10 of 12 sets; time ≤ 0.5 times | 判定值 / judgement | P3 |
| “主要是”的线 / the line for "mainly" | 50% | 判定值 / judgement | 阶段 1 |
| 判定词的边际 / margin of the words | `Γ` 的 10% / 10% of `Γ` | 研究现值 / study value | 4.3 节 |
| 基景观的最少数目 / fewest bases | 6 | 研究现值 / study value | [kn_forecast_measures.R](karst_next_20261205_1433/R/kn_forecast_measures.R) 53 行 |
| 护栏的各个界 / bounds of the guardrails | 1.02；0.01；0.02；0.05；2 倍 / twice | 研究现值 / study value | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 941–944 行 |
| F-b、F-c 的界 / bounds of F-b, F-c | −0.02 nat/细胞；0.03；5% / −0.02 nat per cell; 0.03; 5% | 判定值，沿用 r3 / judgement, kept from r3 | 4.6 节 |
| `M3`、`M4` 的过关线 / pass line of `M3`, `M4` | 0.10 | 研究现值 / study value | 同上 940 行 |
| 失败率；超估算倍数；磁盘 / failure rate; overrun factor; disk | 5%；1.5；300 MiB | 研究现值 / study value | [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) 303 行；[PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md) 366 行 |

---

## 附录 A　相对 r3 的改动（给 Neon）/ Appendix A: changes from r3 (for Neon)

中文：r3 的阶段划分、治理、划分表和大部分因子都保留了。下面是改动之处。

English: The staging, governance, split and most factors of r3 are kept. The changes are these.

| # | 改动 / Change | 理由 / Reason | 本方案位置 / Where |
|---|---|---|---|
| A1 | 加一条臂：原地图配 `mean_model`（`K0m`）/ one more arm: the original map at `mean_model` (`K0m`) | 没有它，`F1` 和 `F4` 的效应分不开 / without it the effects of `F1` and `F4` cannot be separated | 第 8 节 |
| A2 | DET 通过三项检验之前不作任何决定 / DET decides nothing before it passes three checks | 一步期望对得上，管不到 70 天的轨迹 / agreement of the one-step expectation says nothing about a 70-day trajectory | 第 8 节 |
| A3 | DET 的规则从研究内的 ABM 源码推出，规格注明出处；r3 写的步进公式不直接采用 / DET's rules are derived from the ABM source inside the study, with sources named in the spec; the step formula written in r3 is not taken over | 研究目录之外的代码不作来源 / code outside the study folder is not a source | 第 8 节 |
| A4 | `B_h` 换成精确式 `K_h`；说明它对水平和通量是盲的；在公共集合上比较；给后验平均的臂定义等效速率 / `B_h` replaced by the exact `K_h`; stated blind to level and flux; compared on a common set; an effective rate defined for posterior-averaged arms | 二阶近似在 70 天不成立；地图不同则集合不同 / the second-order form fails at 70 days; a different map gives a different set | 4.5 节 |
| A5 | “无作用”规则加一条：每个没有细胞的层也要按节点等权满足 / the "no effect" rule gains a clause: every stratum without cells must meet it by equal node weight too | 没有细胞的节点起点质量是零，原规则看不到它们 / nodes without cells have zero start mass, so the old rule did not see them | 2A.7 |
| A6 | `F2` 指定主设定 `s_floor` 配 `c = 2`；其余只作敏感性，不能晋级；删掉 `s_scaled` / `F2` gets a primary, `s_floor` with `c = 2`; the rest is sensitivity that cannot be promoted; `s_scaled` is dropped | `s_scaled` 等于 `s_model` 配 `c = 5.8` 和 `16.8`，不是新的分母；十几个变体里挑会挑到偶然的赢家 / `s_scaled` equals `s_model` with `c = 5.8` and `16.8` and is no new denominator; choosing among a dozen variants picks a chance winner | 2A.7、`F2` |
| A7 | `F3` 指定主设定 `draws_model`；`draws_cal` 只作对照 / `F3` gets a primary, `draws_model`; `draws_cal` is a contrast only | 校准抽样在长时距下会把被惩罚的节点变成被加成的 / calibrated draws turn penalised nodes into favoured ones at long horizons | `F3` |
| A8 | `F3` 那一级加对照：当前配置的“点估计 × 20 粒”/ a comparator for the `F3` rung: the current configuration as "point estimate × 20 seeds" | 否则后验平均和“多平均几次”分不开 / otherwise posterior averaging cannot be told from averaging more runs | `F3` |
| A9 | 2B 的预算加上 20 次对照，默认用每基景观 15 套的抽样 / the 2B budget includes the 20-run comparators, by default on a 15-per-base subsample | r3 的 2B 预算没有算这一项 / the 2B budget of r3 left it out | 第 10、13 节 |
| A10 | `F1c` 的中心化定为按截断时刻的起点细胞数加权；各组抽样里偏移固定 / the centring of `F1c` is weighted by starting cells at the cutoff; the offset is fixed across draws | r3 没有写 / r3 did not say | `F1` |
| A11 | 阶梯写全：L 级带反转条件；S 级在“无、a、b、c”里逐级上升；晋级的只有一个 ABM 配置 / the ladder is written out: rung L with a reversal condition; rung S moves up through "none, a, b, c"; only one ABM configuration is promoted | r3 没有说三个 `F1` 选项怎么选，也没有“不加 `F1`”这个起点 / r3 did not say how to choose among the three `F1` options and had no "without `F1`" starting point | 4.7 节 |
| A12 | `F4` 加直接读数：两种水平与 `f0` 之比；三种水平下的中性预测 / direct readings for `F4`: the ratio of each level to `f0`; the neutral forecast at three levels | 分数是间接的，比值是直接的 / a score is indirect, the ratio is direct | `F4` |
| A13 | 主读数只用九个两时间点设计 / main readings on the nine two-time-point designs only | 设计表里另有 4 点和 8 点序列 / the design table also holds a 4-point and an 8-point series | 4.2 节 |
| A14 | 旁列表按九个设计（间隔 × 深度），不只按间隔 / side tables by the nine designs (interval × depth), not by interval alone | 深度 65 到 640 相差近十倍，同样决定信息量 / depth runs from 65 to 640, nearly tenfold, and decides the information just as much | 4.5 节 |
| A15 | P3 的验收写成数：12 套里 10 套 / the acceptance of P3 as a number: 10 of 12 sets | “显著改善”不是事前标准 / "significant improvement" is not a criterion fixed in advance | P3 |
| A16 | 阶段 3 的读数明确标为开发读数；十个新耦合基景观留给组合读数 / readings of stage 3 are labelled development readings; the ten new coupled bases are kept for the stack reading | 到阶段 3 所有开发基景观都已用过 / by stage 3 every development base has been used | 第 11 节 |
| A17 | `M4` 的过关线用研究已有的 0.10，并加“平稳数据误差上升 ≤ 2%” / the pass line of `M4` is the study's existing 0.10, with "error on stationary data up by at most 2%" added | `K1a_wide` 就是在这一条上没过的 / this is the line `K1a_wide` failed | 第 11 节 |
| A18 | `M2` 不含分染色体速率；`M3` 明确不在这里开发 / `M2` without per-chromosome rates; `M3` explicitly not developed here | 前者我没能在本机核实其构建；后者有自己的计划和门控 / I could not verify the build of the former on this machine; the latter has its own plan and gates | 第 11 节 |
| A19 | 2B 不过就停，不换配置重来；首行写相对 `N` 的位置 / 2B stops if it does not pass, with no second try; the first lines give the position against `N` | 留出集只能用一次 / a held-out set can be used once | 第 10 节 |
| A20 | 默认臂的读数进报告首行 / the default-arm reading goes into the first lines | 真实使用中速率通常不知道 / in real use the rate is usually unknown | 2A.13 |
| A21 | 撤回两阶段经验贝叶斯（上一轮的 T4）/ two-stage empirical Bayes (T4 of last round) withdrawn | 见第 16 节 / see section 16 | 第 16 节 |
| A22 | 本次批准不放行 2A-1 的主跑，只放行它的规格、编码和计时批 / this approval does not release the main run of 2A-1, only its spec, code and timing batch | `F1c` 进不进、`F1` 有没有必要，要等 G1 / whether `F1c` enters and whether `F1` is needed must wait for G1 | 文首 / header |

---

## 附录 B　我没有核实的 / Appendix B: what I did not verify

中文

- 本方案没有运行任何代码。第 2 节的数量都抄自研究内的计划，没有对着记录核过；0.2 步就是做这件事的。
- “拟合对象没有保存”和“已存预测是否保留单次运行的结果”，我没有查记录。前者影响是否必须重拟，后者影响补种子的做法。
- `pool3` 的 1,502 套里有没有 4 点和 8 点序列，我不知道。每个基景观约 65 套，接近 11 个设计 × 6，所以我推测有。那样的话，两时间点的套数约为 1,502 的 9/11（约 1,230 套），第 10 和 13 节里 `pool3` 的套数和算力要相应下调。
- `pool3` 的 23 个基景观按速率分为 8、7、8，这个说法出自 r3；我没有在研究内的计划里找到它。0.2 步核对。
- 研究内的模拟器源码副本和设计表（`observation_designs.tsv`）不在这台 Mac 上，我没有读到。DET 的规则因此要由规格作者在 RED 上从源码推出。
- 模拟的真实分裂率是多少、`mean_model` 的水平是否接近它，我不知道。
- L2d 线解耦形式的构建和 Amendment 4 的进度，我只看了计划，没有看结果。
- 第 13 节的预算是估算。新成员的单价 0.10 是 [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) 里“假定”的值。
- `s_model` 偏小 1.7 倍和 2.9 倍，是由包的覆盖率说明按正态近似推出的，没有在本研究的数据上量过。
- `M4c` 是否新增 Hessian 非零元，要等 P2 的证明。

English

- This plan ran no code. The counts of section 2 are copied from plans inside the study and were not checked against records; step 0.2 is there to do that.
- "Fit objects are not stored" and "whether stored forecasts keep single-run results": I did not check the records. The first decides whether a refit is needed, the second how seeds are added.
- Whether the 1,502 sets of `pool3` include the 4-point and 8-point series I do not know. There are about 65 sets per base, close to 11 designs × 6, so I infer that they do. In that case the two-time-point sets are about 9/11 of 1,502 (about 1,230), and the `pool3` counts and compute of sections 10 and 13 come down accordingly.
- That the 23 bases of `pool3` divide 8, 7, 8 by rate is a statement of r3; I did not find it in a plan inside the study. Step 0.2 checks it.
- The copy of the simulator source inside the study and the design table (`observation_designs.tsv`) are not on this Mac and I did not read them. DET's rules must therefore be derived from the source on RED by the spec's author.
- I do not know the true division rate of the simulations, or whether the level of `mean_model` is close to it.
- Of the decoupled forms of line L2d and the progress of Amendment 4 I read plans only, not results.
- The budget of section 13 is an estimate. The price of 0.10 for new members is the value "assumed" in [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md).
- That `s_model` is too small by 1.7 and 2.9 times is derived from the package's coverage statement under a normal approximation and was not measured on this study's data.
- Whether `M4c` adds Hessian non-zeros awaits the proof of P2.
