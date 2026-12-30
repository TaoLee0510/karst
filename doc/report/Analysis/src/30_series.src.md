
# Part II. More than two time points || 第 II 部分 多于两个时间点

:::zh
有三个或更多时间点时，`fit_sparse_joint()` 按参数 `series` 选一种方法：`"anchored"`（默认）、`"pairwise"` 或 `"state_space"`。三种方法都共用第 I 部分的大部分内容，只在模型域、初始丰度、似然这几处不同。
:::

With three or more time points, `fit_sparse_joint()` picks a method by the
argument `series`: `"anchored"` (the default), `"pairwise"` or
`"state_space"`. All three share most of Part I and differ only in the domain,
the initial abundances and the likelihood.

## II.0 What is shared and what changes || II.0 共用的部分和改变的部分

:::zh
**三种方法共用的：** 第 1 步的输入检查（时间点按时间顺序）；第 4 步的错分离核；第 5 步的景观先验（全部时间点共用一个景观：同一组出生率和趋势，适应度在整个时间段里不变）；第 6 步的动力学闭式解；第 9–14 步的估计（同样的三层：history、尺度、众数；Laplace 近似；期望信息、Cholesky、相对适应度和校准）；第 15–16 步的输出。history 的候选值以总时长 $T = t_K - t_0$ 为下限。
:::

**Shared by all three:** the input checks of Step 1 (time points in time
order); the missegregation kernel of Step 4; the landscape prior of Step 5
(one landscape for all time points: the same birth rates and trend, fitness
constant over the whole span); the closed form of Step 6; the estimation of
Steps 9–14 (the same three levels of history, scales and mode; the Laplace
approximation; the expected information, Cholesky factor, relative fitness and
calibration); and the output of Steps 15–16. The candidate histories start at
the span $T = t_K - t_0$.

:::zh
**各方法不同的：** 主要核型和模型域从哪些时间点选；中间时间点怎样进入似然；初始丰度从哪里开始；是否允许群体在时间点之间随机漂变。下面三节各讲一种方法。最后一节把三种方法在例子上的结果放在一起。
:::

**What each method changes:** from which time points the majors and the
domain are chosen; how the time points in between enter the likelihood; where
the initial abundances start; and whether the population may drift at random
between time points. The next three sections take one method each; the last
compares them on the example.

:::zh
**一个共同的规则：没有细胞的时间点被去掉。** 如果中间某个时间点在它要用到的状态上一个细胞也没有，它的深度偏移 $\theta_k$ 就没有任何约束（偏移趋于负无穷时似然最大），这个时间点不提供任何关于景观的信息。KARST 把它去掉，这正是那个极限。第一个和最后一个时间点必须在模型域里有细胞。
:::

**A common rule: a time point without cells is left out.** If a time point in
between has no cell on the states it is used for, its depth offset $\theta_k$
is unconstrained (the likelihood is largest as the offset goes to minus
infinity) and the time point says nothing about the landscape. KARST leaves it
out, which is that limit. The first and the last time point must have cells in
the domain.

## II.1 Anchored (default) || II.1 Anchored（锚定方法，默认）

<!--FIG:flow_anchored:The anchored method. || anchored 方法。-->

:::zh
**做了什么。** 用同一组潜变量，从第一个时间点出发，把第 6 步的闭式解算到每一个后面的时间点，每个时间点有自己的深度偏移 $\theta_k$：
:::

**What it does.** With the same latent variables, it starts at the first time
point and evaluates the closed form of Step 6 at every later time point, each
with its own depth offset $\theta_k$:

$$
y_{ki} \sim \mathrm{Poisson}(\lambda_{ki}), \qquad \lambda_{ki} = \exp\{\theta_k - d_{\mathrm{ref}} t_k\}\, n_i(t_k), \qquad k = 1, \dots, K .
$$

:::zh
主要核型和模型域只从第一个和最后一个时间点选。中间的时间点默认只对主要核型计入似然，而且乘一个权重 $\omega = 1/\max(1, \hat\delta)$；$\hat\delta$ 是先在 $\omega = 1$ 下拟合一次（用最短的 history）以后，主要核型在中间时间点的计数相对于期望的平均 Pearson 统计量。动力学在中间时间点不重新开始。
:::

The majors and the domain are chosen from the first and the last time point
only. The time points in between count, by default, for the majors only, with
the weight $\omega = 1/\max(1, \hat\delta)$, where $\hat\delta$ is the mean Pearson
statistic of the majors' counts there about a first fit at $\omega = 1$ (with
the shortest history). The dynamics are not restarted at the intermediate time
points.

:::zh
**为什么。** 一个在两次取样之间出现、偶然长大、又丢失的克隆，或者被传代瓶颈削减的克隆，会在好几个中间时间点被看到；确定性的模型会把每一次都读成高适应度的独立证据。如果从每个时间点都选主要核型，这些短暂的克隆也会变成主要核型，模型域也会围绕它们扩大。$\omega$ 是过度离散计数的准似然权重：漂变小时 $\hat\delta \approx 1$，中间时间点照常计入；漂变大时它们贡献很少。
:::

**Why.** A clone that arises between samplings, grows by chance and is lost
again, or is thinned by a passage, is seen at several intermediate time points;
the deterministic model would read each sighting as independent evidence of
high fitness. Choosing majors from every time point would also make such
transient clones majors and widen the domain around them. $\omega$ is the
quasi-likelihood weight of an overdispersed count: with little drift
$\hat\delta \approx 1$ and the intermediate time points count in full; with
strong drift they contribute little.

:::zh
**例子中。** 主要核型和模型域与第 I 部分相同（{{anchored_majors}} 个主要核型，{{anchored_states}} 个状态），因为它们都从第一个和最后一个时间点选出。第一次拟合得到 $\hat\delta = {{anchored_phi}}$，所以 $\omega = {{anchored_omega}}$：中间两个时间点的计数大约只算一半。被去掉的时间点：{{anchored_left_out_zh}}。选中的 history 是 {{anchored_history}} 天；拟合用了 {{anchored_seconds}} 秒。
:::

**In the example.** The majors and the domain are those of Part I
({{anchored_majors}} majors, {{anchored_states}} states), since both come from
the first and the last time point. The first fit gives
$\hat\delta = {{anchored_phi}}$, so $\omega = {{anchored_omega}}$: the counts of
the two time points in between count about half. Time points left out:
{{anchored_left_out}}. The history chosen is {{anchored_history}} days; the
fit took {{anchored_seconds}} seconds.

## II.2 Pairwise || II.2 Pairwise（逐对方法）

<!--FIG:flow_pairwise:The pairwise method. || pairwise 方法。-->

:::zh
**做了什么。** 把每一对相邻的时间点 $(t_{k-1}, t_k)$ 当成一个两时间点的问题：每一对从这两个时间点选出自己的主要核型 $\mathcal{M}_k$ 和模型域 $\mathcal{D}_k$，有自己的初始丰度 $\zeta_k$ 和深度偏移 $\theta_k$；所有的对共用一个景观。状态是各对模型域的并集。记 $\Delta_k = t_k - t_{k-1}$：
:::

**What it does.** It treats every pair of consecutive time points
$(t_{k-1}, t_k)$ as a two-time-point problem: each pair chooses its own majors
$\mathcal{M}_k$ and domain $\mathcal{D}_k$ from its two time points and has its
own initial abundances $\zeta_k$ and depth offset $\theta_k$; all pairs share
one landscape. The states are the union of the pairs' domains. With
$\Delta_k = t_k - t_{k-1}$,

$$
y_{k-1,i} \sim \mathrm{Poisson}\bigl(e^{\zeta_{ki}}\bigr), \qquad
y_{ki} \sim \mathrm{Poisson}\bigl(\exp\{\theta_k - d_{\mathrm{ref}}\Delta_k\}\, n^{(k)}_i(\Delta_k; \zeta_k)\bigr), \qquad i \in \mathcal{D}_k .
$$

:::zh
每一对的非主要状态用 balance prior，由这一对的主要核型喂养，history 是 $h$ 加上群体在这一对起点时的年龄 $t_{k-1}$。中间的时间点既是前一对的终点又是后一对的起点，所以计两次。
:::

The non-major states of a pair have the balance prior, fed by the pair's
majors, over the history $h$ plus the population's age $t_{k-1}$ at the
pair's start. A time point in between ends one pair and starts the next, so it
counts twice.

:::zh
**为什么。** 群体组成变化很大（例如克隆扫荡）时，只从两端选主要核型会漏掉中间才占优势的克隆。每一对各选自己的主要核型，就能跟上这种变化。代价是：每一对都从观测计数重新开始，传代时的随机漂变会被读成选择。
:::

**Why.** When the composition changes a lot, as in a clonal sweep, majors
chosen at the two ends miss clones that dominate only in the middle. Each pair
choosing its own majors keeps up with such changes. The cost: every pair
restarts from the observed counts, so random drift at passaging is read as
selection.

:::zh
**例子中。** 三对各自选主要核型，合起来有 {{pairwise_majors}} 个主要核型、{{pairwise_states}} 个状态，比 anchored 多。被去掉的时间点：{{pairwise_left_out_zh}}。选中的 history 是 {{pairwise_history}} 天；拟合用了 {{pairwise_seconds}} 秒。
:::

**In the example.** The three pairs choose their own majors, {{pairwise_majors}}
in all, with {{pairwise_states}} states, more than the anchored method. Time
points left out: {{pairwise_left_out}}. The history chosen is
{{pairwise_history}} days; the fit took {{pairwise_seconds}} seconds.

## II.3 State space || II.3 State space（状态空间）

<!--FIG:flow_state_space:The state-space method. || 状态空间方法。-->

:::zh
**做了什么。** 模型域和被去掉的时间点与 pairwise 相同。但每个时间点有自己的潜在对数强度 $\eta_k$（$\eta_0 = \zeta$），每个时间点只观测一次：$y_{ki} \sim \mathrm{Poisson}(e^{\eta_{ki}})$。从一个时间点到下一个，$\eta$ 按动力学前进，再加上随机漂变：
:::

**What it does.** The domain and the time points left out are those of the
pairwise method. But every time point has latent log intensities $\eta_k$
($\eta_0 = \zeta$), and each time point is observed once,
$y_{ki} \sim \mathrm{Poisson}(e^{\eta_{ki}})$. From one time point to the next,
$\eta$ follows the dynamics plus random drift:

$$
\eta_{ki} \sim \mathcal{N}\Bigl(\log n^{(k)}_i(\Delta_k; \eta_{k-1}) - d_{\mathrm{ref}}\Delta_k + \theta_k,\ \frac{v_{\max}\, v_{ki}}{v_{\max} + v_{ki}}\Bigr), \qquad
v_{ki} = \frac{\sigma^2_{\mathrm{drift}}\, \Delta_k}{f_{ki}}, \quad v_{\max} = 4,
$$

:::zh
其中 $f_{ki}$ 是这个状态在两个时间点的平均份额加半个细胞。方差是中性漂变在对数频率上的方差，并被平滑地封顶在 $v_{\max}$。漂变强度 $\sigma^2_{\mathrm{drift}}$ 是中层优化的第四个尺度，先验是中位数每天 $10^{-4}$ 的对数正态分布（对数标准差 2.5），范围 $10^{-9}$ 到 1。
:::

where $f_{ki}$ is the state's mean share at the two time points plus half a
cell. The variance is that of neutral drift in frequency on the log scale,
capped smoothly at $v_{\max}$. The drift $\sigma^2_{\mathrm{drift}}$ is a fourth scale of the
middle level, with a log-normal prior of median $10^{-4}$ per day (log SD 2.5)
and bounds $10^{-9}$ and 1.

:::zh
**为什么。** 它用一个明确的漂变项，把"传代瓶颈造成的随机变化"和"选择"分开，而不是像 anchored 那样只给中间时间点降权，也不像 pairwise 那样每一对都从观测计数重新开始。漂变趋于 0 时，它就变成每个时间点都对所有核型计入的 anchored 模型。代价是潜变量多了每个时间点一组，拟合慢得多。
:::

**Why.** An explicit drift term separates random change from passaging
bottlenecks from selection, rather than down-weighting the time points in
between as the anchored method does, or restarting from the observed counts at
every pair as the pairwise method does. As the drift goes to 0 it becomes the
anchored model with every time point used for every karyotype. The cost is a
set of latent variables per time point and a much slower fit.

:::zh
**例子中。** {{state_space_majors}} 个主要核型、{{state_space_states}} 个状态（与 pairwise 相同的模型域）。拟合出的漂变强度是 $\hat\sigma^2_{\mathrm{drift}} = {{state_space_drift}}$ 每天。选中的 history 是 {{state_space_history}} 天；拟合用了 {{state_space_seconds}} 秒。
:::

**In the example.** {{state_space_majors}} majors and {{state_space_states}}
states (the pairwise domain). The fitted drift is
$\hat\sigma^2_{\mathrm{drift}} = {{state_space_drift}}$ per day. The history
chosen is {{state_space_history}} days; the fit took {{state_space_seconds}}
seconds.

## II.4 The three methods on the example || II.4 三种方法在例子上的结果

:::zh
下表把两个时间点（第 I 部分）和三种多时间点方法放在一起。目标函数 $L$ 不能在方法之间比较：它们的似然用了不同的数据和不同的潜变量。最后两行是各方法与两时间点拟合在共有状态上的相对适应度相关系数。
:::

The table puts the two-time-point fit (Part I) beside the three methods. The
objective $L$ cannot be compared across methods: their likelihoods use
different data and different latent variables. The last rows give the
correlation of relative fitness with the two-time-point fit over the states
they share.

| | Two time points \|\| 两个时间点 | Anchored | Pairwise | State space |
|---|---:|---:|---:|---:|
| Time points used \|\| 用到的时间点 | 2 | {{ex_tp}} | {{ex_tp}} | {{ex_tp}} |
| Majors \|\| 主要核型 | {{n_major}} | {{anchored_majors}} | {{pairwise_majors}} | {{state_space_majors}} |
| States \|\| 状态 | {{n_states}} | {{anchored_states}} | {{pairwise_states}} | {{state_space_states}} |
| History $h$ (days) \|\| history（天） | {{history}} | {{anchored_history}} | {{pairwise_history}} | {{state_space_history}} |
| $\hat\sigma_d$ | {{sig_d}} | {{anchored_sig_d}} | {{pairwise_sig_d}} | {{state_space_sig_d}} |
| $\hat\sigma_c$ | {{sig_c}} | {{anchored_sig_c}} | {{pairwise_sig_c}} | {{state_space_sig_c}} |
| $\hat\sigma_r$ | {{sig_r}} | {{anchored_sig_r}} | {{pairwise_sig_r}} | {{state_space_sig_r}} |
| Other \|\| 其他 | – | $\omega = {{anchored_omega}}$ | – | $\hat\sigma^2_{\mathrm{drift}} = {{state_space_drift}}$ |
| $\rho$ of the largest major \|\| 最大主要核型的 $\rho$ | {{u_major_rho}} | {{anchored_major_rho}} | {{pairwise_major_rho}} | {{state_space_major_rho}} |
| $\rho$ of the unobserved neighbour \|\| 未观测邻居的 $\rho$ | {{u_unobserved_rho}} | {{anchored_unobserved_rho}} | {{pairwise_unobserved_rho}} | {{state_space_unobserved_rho}} |
| Shared states \|\| 共有状态 | – | {{anchored_shared}} | {{pairwise_shared}} | {{state_space_shared}} |
| Pearson correlation with two time points \|\| 与两时间点的 Pearson 相关 | – | {{anchored_cor}} | {{pairwise_cor}} | {{state_space_cor}} |
| Spearman correlation with two time points \|\| 与两时间点的 Spearman 相关 | – | {{anchored_cor_sp}} | {{pairwise_cor_sp}} | {{state_space_cor_sp}} |
| Convergence check \|\| 收敛检查 | {{opt_status}} | {{anchored_status}} | {{pairwise_status}} | {{state_space_status}} |
| Seconds \|\| 用时（秒） | {{two_seconds}} | {{anchored_seconds}} | {{pairwise_seconds}} | {{state_space_seconds}} |

:::zh
**为什么默认是 anchored。** 在包的验证中（`doc/karst_method.tex` 的 “More Than Two Time Points” 一节），pairwise 在小瓶颈的传代培养和中性培养上会把漂变读成选择，明显不如只用两端；state space 在这些情形下与两端相当或稍差，但慢得多；两者只在克隆扫荡时比 anchored 更准。在 ALFA-K 论文的 benchmark 上，两者对 Salehi 数据的预报都不如 anchored。所以默认是 anchored，另外两种方法由 `series` 选用。
:::

**Why anchored is the default.** In the package's validation
(`doc/karst_method.tex`, section "More Than Two Time Points"), the pairwise method read drift as
selection on passaged cultures with small bottlenecks and on neutral cultures,
and was clearly less accurate than the two ends alone; the state-space method
was about as accurate or slightly worse there, and much slower; both were more
accurate than the anchored method only in clonal sweeps. On the ALFA-K paper
benchmark, both forecast the Salehi data less well than the anchored method.
The anchored method is therefore the default, and the other two are chosen
with `series`.
