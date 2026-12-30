---
title: "How KARST runs: a step-by-step explanation || KARST 是怎样运行的：逐步说明"
---

:::zh
本文按 KARST 实际运行的先后顺序，一步一步说明它做了什么、为什么这样做、用到了哪些参数和统计量、它们的数学意义是什么，并在每一步给出 KARST 处理一个真实数据集时的实际数字。说明的是 karst 1.1.4（提交 {{commit}}）的代码；所有数字都由这个版本在本机算出，脚本和中间结果在 `doc/report/Analysis/` 里。
:::

This document follows KARST in the order in which it runs. At every step it
says what the step does, why it is done, which parameters and statistics it
uses and what they mean mathematically, and it shows the actual numbers KARST
produces on one real dataset. It describes the code of karst 1.1.4 (commit
{{commit}}); every number was computed with that version, and the scripts
and intermediate results are in `doc/report/Analysis/`.

:::zh
**怎么读。** 每一步都用同样的几段来写：**做了什么**（这一步的操作和它计算的公式）、**为什么**（不这样做会出什么问题）、**数学意义**（公式里的量代表什么；只做检查、不计算统计量的步骤没有这一段）、**例子中**（KARST 在真实数据上得到的数字）。公式里的符号全文统一，见第 0.5 节的符号表。
:::

**How to read it.** Every step is written in the same parts: **What it does**
(the operation and the formulas it computes), **Why** (what would go wrong
without it), **What it means** (what the quantities in the formulas stand for;
a step that only checks the input and computes no statistic has none) and
**In the example** (the numbers KARST gives on real data). The symbols are the
same throughout; the table in Section 0.5 lists them.

# Part 0. The big picture || 第 0 部分 全局

## 0.1 What KARST estimates || 0.1 KARST 估计什么

:::zh
一个细胞群体里有许多核型（每条染色体的拷贝数组成的向量）。KARST 要回答的是：每种核型的细胞增长得有多快。这个速度就是核型的**适应度**，定义为净增长率：单位时间里细胞数的对数增长。它不仅要给出观测到的核型的适应度，也要给出没有观测到、但与观测核型只差一条染色体的核型的适应度。
:::

A cell population contains many karyotypes, each a vector of copy numbers,
one per chromosome. KARST answers one question: how fast do the cells of each
karyotype grow? That speed is the karyotype's **fitness**, defined as its net
growth rate, the growth of the logarithm of its cell number per unit of time.
KARST gives it not only for the karyotypes it observes, but also for those it
never observes that differ from an observed one by a single chromosome copy.

:::zh
数据只是在几个时间点上抽到的细胞数，反映的是群体的组成，而不是群体的总大小。因此两个时间点只能确定适应度之间的**差**：给所有核型的适应度加上同一个常数，群体会长得更快或更慢，但组成不变。所以 KARST 报告的是**相对适应度**：相对于主要核型（数量多的核型）的加权平均。
:::

The data are numbers of cells drawn at a few time points. They show the
composition of the population, not its total size. Two time points therefore
fix only *differences* in fitness: adding the same constant to every
karyotype's fitness makes the population grow faster or slower but leaves its
composition unchanged. KARST therefore reports **relative fitness**, relative
to the weighted mean of the major (abundant) karyotypes.

## 0.2 Input and output || 0.2 输入与输出

:::zh
**输入**是一个计数矩阵：每一行是一种核型，每一列是一个时间点，元素是在该时间点抽到的该核型的细胞数；另外给出时间（两个时间点之间的间隔 `dt`，或每个时间点的时间 `times`）和错分离率 β。**输出**是一个拟合对象：模型域内每种核型的相对适应度及其不确定性、景观的趋势、诊断信息；可以再用 `predict()` 估计任何其他核型，或用 `as_alfak()` 转成 ALFA-K 的输出格式。
:::

The **input** is a count matrix: one row per karyotype, one column per time
point, each entry the number of cells of that karyotype drawn at that time
point; plus the times (the interval `dt` between two time points, or the time
`times` of each) and the missegregation rate β. The **output** is a fit
object: the relative fitness of every karyotype in the model domain with its
uncertainty, the trend of the landscape, and diagnostics. `predict()` then
estimates any other karyotype, and `as_alfak()` converts the fit to the output
format of ALFA-K.

## 0.3 Three kinds of quantities || 0.3 三类量

:::zh
KARST 的模型里有三类量，后面每一步都会用到这个区分。
:::

KARST's model has three kinds of quantities; every step below uses this
distinction.

| Kind \|\| 类别 | What they are \|\| 是什么 | How KARST obtains them \|\| KARST 怎么得到 |
|---|---|---|
| Latent variables \|\| 潜变量 | each karyotype's log birth rate $g_i$ (from which its fitness $d_i$ follows) and log initial abundance $\zeta_i$; the trend coefficients $\gamma$; the depth offset $\theta_1$ \|\| 每个核型的对数出生率 $g_i$（由它得出适应度 $d_i$）和对数初始丰度 $\zeta_i$；趋势系数 $\gamma$；深度偏移 $\theta_1$ | estimated: posterior mode and its uncertainty (Steps 10 and 14) \|\| 估计：后验众数及其不确定性（第 10、14 步） |
| Hyperparameters \|\| 超参数 | the scales $\sigma_d$, $\sigma_c$, $\sigma_r$ of the landscape prior; the history $h$ of the balance prior \|\| 景观先验的尺度 $\sigma_d$、$\sigma_c$、$\sigma_r$；balance prior 的 history $h$ | chosen by the marginal likelihood (Steps 11–13) \|\| 由边际似然选出（第 11–13 步） |
| Fixed settings \|\| 固定设定 | the missegregation rate $\beta$, the baseline birth rate $b_0$, the spreads of some priors, the calibration constants \|\| 错分离率 $\beta$、基准出生率 $b_0$、部分先验的宽度、校准常数 | given, never estimated \|\| 事先给定，不估计 |

:::zh
超参数是"参数的参数"：它们不直接描述数据，而是决定潜变量的先验长什么样。例如 $\sigma_r$ 规定每个核型能偏离景观趋势多远。潜变量有先验分布，所以可以在 Laplace 近似里被积分掉；超参数没有被积分，而是直接选一组最好的值。
:::

A hyperparameter is a parameter of parameters: it does not describe the data
directly, it sets the shape of the latent variables' prior. $\sigma_r$, for
example, sets how far a karyotype may lie from the trend of the landscape. The
latent variables have a prior distribution, so they can be integrated out in
the Laplace approximation; the hyperparameters are not integrated, a single
best value is chosen for them.

## 0.4 Words from Bayesian statistics || 0.4 贝叶斯统计的几个词

:::zh
下面这些词在后面反复出现。
:::

These words come back at every step.

| Word \|\| 词 | Meaning \|\| 含义 |
|---|----------|
| Prior \|\| 先验 | what is assumed about the unknowns before the data are seen, as a probability distribution; in KARST, chiefly that neighbouring karyotypes have similar fitness \|\| 看数据之前对未知量的假设，写成概率分布；在 KARST 里主要是"相邻核型的适应度相近" |
| Likelihood \|\| 似然 | the probability of the observed counts if the unknowns had given values \|\| 如果未知量取某组值，观测到这些计数的概率 |
| Posterior \|\| 后验 | what is known about the unknowns after the data: posterior ∝ likelihood × prior; a judgement about the parameters, given the data \|\| 看过数据之后对未知量的判断：后验 ∝ 似然 × 先验；是在给定数据时对参数的判断 |
| Mode \|\| 众数 | the point of highest posterior density; KARST's point estimate \|\| 后验密度最高的点；KARST 的点估计 |
| Marginal likelihood \|\| 边际似然 | the probability of the data under given hyperparameters, with all latent variables integrated out; it compares settings of the hyperparameters and penalises a prior that is too flexible \|\| 在给定超参数下、把所有潜变量积分掉之后数据的概率；用来比较超参数，并惩罚过于灵活的先验 |
| Hessian \|\| Hessian 矩阵 | the matrix of second derivatives of the objective at the mode; it says how sharply the data pin down each direction \|\| 目标函数在众数处的二阶导数矩阵；表示数据把每个方向定得有多准 |
| Covariance \|\| 协方差 | how two unknowns vary together; the posterior covariance matrix has the variances on its diagonal \|\| 两个未知量是否一起变化；后验协方差矩阵的对角线是各自的方差 |

## 0.5 Notation || 0.5 符号

| Symbol \|\| 符号 | Meaning \|\| 含义 |
|----|----------|
| $x_i \in \mathbb{Z}_{\ge 0}^{p}$ | copy numbers of karyotype $i$ over $p = 22$ autosomes \|\| 核型 $i$ 在 $p = 22$ 条常染色体上的拷贝数 |
| $t_0 < t_1 < \dots < t_K$; $T = t_K - t_0$ | the time points; the span (two time points: $K = 1$) \|\| 各时间点；总时长（两个时间点时 $K = 1$） |
| $y_{ki}$; $N_k$ | cells of karyotype $i$ at time point $k$; cells at time point $k$ \|\| 时间点 $k$ 上核型 $i$ 的细胞数；时间点 $k$ 的细胞总数 |
| $\beta$ | missegregation probability per chromosome copy and division \|\| 每份染色体拷贝、每次分裂的错分离概率 |
| $P_{ij}$; $P_{ii}$ | probability that a daughter of $i$ has karyotype $j$; that it keeps karyotype $i$ \|\| $i$ 的子细胞成为核型 $j$ 的概率；保持核型 $i$ 的概率 |
| $b_i = e^{g_i}$ | birth (division) rate of $i$; $g_i$ its logarithm \|\| $i$ 的出生率（分裂速率）；$g_i$ 是它的对数 |
| $d_i = (2P_{ii} - 1)\,b_i$ | net growth rate, the fitness of $i$ \|\| 净增长率，即 $i$ 的适应度 |
| $M_{ji} = 2P_{ij} b_i$ | missegregation flux from $i$ into its neighbour $j$ \|\| 由 $i$ 流向邻居 $j$ 的错分离流量 |
| $\mathcal{M}$; $\mathcal{D}$ | the major karyotypes; the model domain \|\| 主要核型；模型域 |
| $\zeta_i = \log n_i(t_0)$ | log expected count of $i$ at the first time point \|\| $i$ 在第一个时间点的对数期望计数 |
| $\theta_k$ | depth offset of time point $k$ (log ratio of cell numbers and common growth) \|\| 时间点 $k$ 的深度偏移（细胞数之比与共同增长的对数） |
| $z_i$; $\gamma$ | trend covariates of $i$; trend coefficients \|\| $i$ 的趋势协变量；趋势系数 |
| $\sigma_d$, $\sigma_c$, $\sigma_r$ | dosage, curvature and residual scales \|\| 剂量、曲率、残差三个尺度 |
| $h$; $\mathcal{H}$; $\sigma_\zeta$ | history of the balance prior; the candidate histories; the prior's spread \|\| balance prior 的 history；history 的候选集合；先验的宽度 |
| $b_0$ | specified baseline birth rate \|\| 事先给定的基准出生率 |
| $u$; $\psi$ | all latent variables; the log scales $(\log\sigma_d, \log\sigma_c, \log\sigma_r)$ \|\| 全部潜变量；对数尺度 $(\log\sigma_d, \log\sigma_c, \log\sigma_r)$ |
| $\ell(u, \psi)$ | the objective: minus the log joint density of counts, latent variables and scales \|\| 目标函数：计数、潜变量和尺度的联合密度取负对数 |
| $\hat u(\psi)$; $H$; $H_E$ | inner mode; Hessian of $\ell$ in $u$ at the mode; expected information \|\| 内层众数；$\ell$ 对 $u$ 在众数处的 Hessian；期望信息矩阵 |
| $\rho_i$; $s_i$; $\tilde s_i$ | relative fitness; its model SD; its calibrated SD \|\| 相对适应度；模型给出的标准差；校准后的标准差 |
| $f_v$; $f_{\min}$ | share of karyotype $v$, its larger frequency over the two time points; the threshold of a major \|\| 核型 $v$ 的份额，即两个时间点频率的较大者；主要核型的门槛 |
| $\tau_\beta(\nu \to \nu')$; $\mu$ | probability that a chromosome with $\nu$ copies leaves $\nu'$ copies in a daughter; copies that missegregate \|\| 有 $\nu$ 份拷贝的染色体在子细胞里留下 $\nu'$ 份的概率；错分离的拷贝数 |
| $\varphi_1(\alpha, \alpha'; T)$ | cells flowing in from a state growing at rate $\alpha'$ and then growing at rate $\alpha$, over time $T$ \|\| 从以速率 $\alpha'$ 增长的状态流入、之后以速率 $\alpha$ 增长的细胞，在时长 $T$ 上的累积 |
| $d_{\mathrm{ref}}$; $R$; $w_m$ | fitness of the most abundant state; the cell-weighted mean fitness of the majors; their weights \|\| 细胞最多的状态的适应度；主要核型按细胞数加权的平均适应度；权重 |
| $L(\psi)$; $\dim u$ | the Laplace objective (minus the log marginal likelihood, times the scale prior); the number of latent variables \|\| Laplace 目标函数（边际似然乘尺度先验后取负对数）；潜变量个数 |
| $\Sigma = H_E^{-1}$; $C$, $\Pi$ | posterior covariance; Cholesky factor and its reordering, $H_E = \Pi^\top C C^\top \Pi$ \|\| 后验协方差；Cholesky 因子及其重排，$H_E = \Pi^\top C C^\top \Pi$ |
| $\kappa$; $a$ | calibration constants (proportional term; floor per division) \|\| 校准常数（比例项；每次分裂的下限） |
| $\Delta_k$; $\omega$; $\hat\delta$ | interval before time point $k$; weight of the intermediate time points (anchored); their dispersion \|\| 时间点 $k$ 之前的间隔；中间时间点的权重（anchored）；它们的离散度 |
| $\eta_{ki}$; $\sigma^2_{\mathrm{drift}}$; $v_{\max}$ | latent log intensity of $i$ at time point $k$ (state space); drift per unit time; cap of the drift variance \|\| 状态空间方法中 $i$ 在时间点 $k$ 的潜在对数强度；单位时间的漂变；漂变方差的上限 |

## 0.6 The whole path || 0.6 整条流程

:::zh
下图是 `fit_sparse_joint()` 从输入到拟合对象的路径。两个时间点走"two-time-point fit"这条线；更多时间点时，由参数 `series` 选择三种方法之一，默认是 anchored。所有路径最后都进入同一个核心拟合（第 I 部分）。
:::

The chart shows the path of `fit_sparse_joint()` from the input to the fit
object. Two time points take the two-time-point line; with more time points the
argument `series` picks one of three methods, anchored by default. Every path
ends in the same core fit (Part I).

<!--FIG:flow_overview:The path of fit_sparse_joint(); yellow nodes are the decisions of the code. || fit_sparse_joint() 的路径；黄色节点是代码中的判断。-->

## 0.7 The example dataset || 0.7 例子数据

:::zh
例子用的是 ALFA-K 论文 benchmark 中的一条 Salehi 轨迹 `{{ex_name}}`：PDX 系 SA609 的传代 {{ex_passages}}，共 {{ex_tp}} 个时间点（相邻两次传代间隔 {{ex_dt}} 天，时间为 {{ex_times}} 天），各时间点的细胞数为 {{ex_cells}}，一共 {{ex_karyotypes}} 种核型，其中 {{ex_once}} 只出现在一个细胞里。这就是 KARST 实际面对的稀疏数据。第 I 部分用它的第一个和最后一个时间点（相隔 {{two_T}} 天）；第 II 部分用全部 {{ex_tp}} 个时间点。拟合用 benchmark 的设定：$\beta = 5\times10^{-5}$，$b_0 = 1$ 每天，`min_cn = 0`（这条数据里有拷贝数为 0 的染色体）。
:::

The example is a Salehi trajectory from the ALFA-K paper benchmark,
`{{ex_name}}`: passages {{ex_passages}} of the PDX line SA609, {{ex_tp}} time
points ({{ex_dt}} days between passages, at days {{ex_times}}), with
{{ex_cells}} cells and {{ex_karyotypes}} karyotypes in all, {{ex_once}} of
them seen in a single cell. These are the sparse data KARST is made for. Part I
uses the first and the last time point ({{two_T}} days apart); Part II uses all
{{ex_tp}}. The fits use the benchmark's settings: $\beta = 5\times10^{-5}$,
$b_0 = 1$ per day, and `min_cn = 0` (this trajectory has chromosomes at zero
copies).
