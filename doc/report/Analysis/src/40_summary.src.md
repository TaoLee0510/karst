
# Part III. The whole run in one table || 第 III 部分 整个流程一览

| Step \|\| 步骤 | What it does \|\| 做了什么 | Why \|\| 为什么 | What it gives \|\| 得到什么 |
|---|---|---|---|
| 1 Input \|\| 输入 | checks labels, copy numbers, times \|\| 检查标签、拷贝数、时间 | later steps find neighbours and growth through them \|\| 后续步骤靠它们找邻居、算增长 | a clean count matrix \|\| 干净的计数矩阵 |
| 2 Majors \|\| 主要核型 | share ≥ 1% and ≥ 3 cells \|\| 份额 ≥ 1% 且 ≥ 3 个细胞 | the backbone whose own counts fix their fitness \|\| 自身计数就能定出适应度的骨架 | $\mathcal{M}$ |
| 3 Domain \|\| 模型域 | majors plus all one-step neighbours \|\| 主要核型加全部一步邻居 | absences become evidence; the model stays sparse \|\| "没看到"成为证据；模型保持稀疏 | $\mathcal{D}$ |
| 4 Kernel \|\| 错分离核 | $P_{ij}$, $P_{ii}$ from $\beta$ \|\| 由 $\beta$ 算 $P_{ij}$、$P_{ii}$ | how fast majors produce neighbours \|\| 主要核型产生邻居的速度 | $M_{ji}$, $d_i$ |
| 5 Landscape prior \|\| 景观先验 | trend plus residual \|\| 趋势加残差 | borrow information for unobserved karyotypes \|\| 为未观测核型借信息 | $p(g, \gamma \mid \psi)$ |
| 6 Dynamics \|\| 动力学 | closed form, first order in the flux \|\| 闭式解，流量取一阶 | links rare abundances to fitness; sparse \|\| 把稀有丰度和适应度联系起来；稀疏 | $n_i(T)$ |
| 7 Initial abundances \|\| 初始丰度 | balance prior over history $h$ \|\| 在 history $h$ 上的 balance prior | a neighbour's abundance reflects its fitness \|\| 邻居的丰度反映它的适应度 | $p(\zeta \mid g, h)$ |
| 8 Likelihood \|\| 似然 | Poisson counts \|\| 泊松计数 | counts, not frequencies; keeps sparsity \|\| 用计数而非频率；保持稀疏 | $p(y \mid u)$ |
| 9 Objective \|\| 目标函数 | $\ell(u, \psi)$ in TMB \|\| 在 TMB 中写成 $\ell(u, \psi)$ | exact derivatives \|\| 精确导数 | the posterior up to a constant \|\| 相差一个常数的后验 |
| 10 Inner \|\| 内层 | Newton to the mode \|\| Newton 法求众数 | the point estimate; centre of the approximation \|\| 点估计；近似的中心 | $\hat u(\psi)$, $H$ |
| 11 Laplace \|\| Laplace | $L(\psi)$ \|\| $L(\psi)$ | compare scales fairly \|\| 公平地比较尺度 | marginal likelihood \|\| 边际似然 |
| 12 Middle \|\| 中层 | nlminb over three scales \|\| nlminb 搜索三个尺度 | how much to borrow \|\| 借多少信息 | $\hat\psi$, convergence label \|\| $\hat\psi$ 和收敛标签 |
| 13 Outer \|\| 外层 | compare candidate histories \|\| 比较 history 候选 | the age of the cloud is unknown \|\| 云的年龄未知 | $\hat h$ |
| 14 Uncertainty \|\| 不确定性 | $H_E^{-1}$, delta method, calibration \|\| $H_E^{-1}$、delta 方法、校准 | honest error bars \|\| 可信的误差范围 | $\rho_i$, $s_i$, $\tilde s_i$ |
| 15 Result \|\| 结果 | summary and `predict()` \|\| summary 和 `predict()` | any karyotype can be asked for \|\| 任何核型都能查询 | the fit object \|\| 拟合对象 |
| 16 Export \|\| 导出 | `as_alfak()` \|\| `as_alfak()` | drop-in for ALFA-K \|\| 直接替换 ALFA-K | ALFA-K's files \|\| ALFA-K 的文件 |

# Appendix || 附录

## A. Default settings || A. 默认设定

| Argument \|\| 参数 | Default \|\| 默认值 | Meaning \|\| 含义 |
|---|---|---|
| `beta` | $5\times10^{-5}$ | $\beta$, fixed \|\| $\beta$，固定 |
| `birth_rate` | 1 | $b_0$, per unit of time \|\| $b_0$，每单位时间 |
| `birth_rate_log_sd` | 0.05 | prior SD of $\gamma_0$ \|\| $\gamma_0$ 的先验标准差 |
| `major_frequency`, `major_count` | 0.01, 3 | $f_{\min}$, $n_{\min}$ (Step 2) \|\| $f_{\min}$、$n_{\min}$（第 2 步） |
| `max_states` | 5000 | upper bound on the domain \|\| 模型域的上限 |
| `min_cn`, `max_cn` | 1, largest observed + 1 \|\| 1，最大观测值 + 1 | viable copy numbers \|\| 可存活的拷贝数 |
| `shell_power`, `shell_sd` | 0.85, 0.5 | distance term of the trend \|\| 趋势的距离项 |
| `initial_frequency` | $\log 10^{-5}$, 3 | prior of unobserved initial abundances \|\| 未观测初始丰度的先验 |
| `initial_state` | `"balance"` | prior of non-major initial abundances \|\| 非主要状态初始丰度的先验 |
| `history` | $T$ and 30–3000 divisions longer than $T$ \|\| $T$ 以及比 $T$ 长的 30–3000 次分裂 | candidate histories (Step 13) \|\| history 候选（第 13 步） |
| `balance_sd` | 1 | $\sigma_\zeta$ |
| `calibration` | $a = 0.009$, $\kappa = 0.6$ (1.1 unobserved) \|\| $a = 0.009$，$\kappa = 0.6$（未观测 1.1） | Step 14 \|\| 第 14 步 |
| `series` | `"anchored"` | method for more than two time points \|\| 多时间点的方法 |

:::zh
β 和 $b_0$ 都是固定的，不从数据估计：两个时间点的数据不能可靠地确定它们。对一个速率不确定的数据，可以用 `fit_sparse_joint_rates()` 在一段出生率或错分离率范围上各拟合一次。
:::

β and $b_0$ are fixed, not estimated from the data: two time points do not
identify them reliably. When a rate is uncertain, `fit_sparse_joint_rates()`
fits the model at several birth or missegregation rates across a range.

## B. How this document was made || B. 本文是怎样生成的

:::zh
所有数字都来自 karst {{commit}} 在本机对例子数据的拟合；没有引用旧的运行结果。脚本在 `doc/report/Analysis/code/`，中间结果在 `results/`，图在 `figures/`：
:::

Every number comes from fits of the example made locally with karst
{{commit}}; no earlier run is quoted. The scripts are in
`doc/report/Analysis/code/`, the intermediate results in `results/` and the
figures in `figures/`:

| Script \|\| 脚本 | What it does \|\| 做什么 |
|---|---|
| `00_fit_two.R` | the two-time-point fit (Part I) \|\| 两个时间点的拟合（第 I 部分） |
| `01_fit_series.R` | the anchored, pairwise and state-space fits (Part II) \|\| anchored、pairwise、状态空间三种拟合（第 II 部分） |
| `02_laplace_profile.R` | the parts of the Laplace objective and its profile in $\sigma_r$ \|\| Laplace 目标函数的组成和它随 $\sigma_r$ 的变化 |
| `03_toy_sigma.R` | the small exact example of Step 11 \|\| 第 11 步的小例子 |
| `04_numbers.R` | every number cited, to `results/numbers.json` \|\| 文中引用的所有数字，写入 `results/numbers.json` |
| `05_figures.R` | the profile figure \|\| $\sigma_r$ 的图 |
| `build/build.js` | fills the numbers into the source and builds the md and HTML files \|\| 把数字填入源文件，生成 md 和 HTML |

:::zh
流程图是 `doc/report/Comp/flowcharts` 的副本（`doc/report/Analysis/flowcharts`），只把符号改成本文统一的写法（$f_v$、$d_{\mathrm{ref}}$、$\hat\delta$、$\eta_k$、$v_{\max}$）；由 TikZ 源文件生成 PDF，再用 `pdftocairo` 转成 SVG 嵌入 HTML。Comp 的原图没有改动。
:::

The flowcharts are copies of `doc/report/Comp/flowcharts`
(`doc/report/Analysis/flowcharts`) with only the symbols changed to this
document's notation ($f_v$, $d_{\mathrm{ref}}$, $\hat\delta$, $\eta_k$,
$v_{\max}$); they are built from TikZ sources as PDFs, converted to SVG with
`pdftocairo` and embedded in the HTML. The Comp originals are unchanged.
