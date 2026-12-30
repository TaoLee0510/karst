
# Part I. Two time points, step by step || 第 I 部分 两个时间点，逐步说明

:::zh
两个时间点是 KARST 的基本情形，也是所有多时间点方法共用的核心。下图是这一部分的流程：第 1–9 步搭建模型，第 10–13 步估计，第 14–16 步给出结果。第 10–12 步在每个 history 候选上各做一遍。
:::

Two time points are KARST's basic case and the core that every
multi-time-point method shares. The chart shows this part: Steps 1–9 build the
model, Steps 10–13 estimate it, and Steps 14–16 report the result. Steps 10–12
are repeated for every candidate history.

<!--FIG:flow_core:The two-time-point fit. The chart numbers its own boxes; boxes 4-7 are run once for every candidate history h, and the candidate with the lowest objective at its posterior mode is kept (box 8). || 两个时间点的拟合。图中的方框有自己的编号；第 4–7 个方框对每个候选 history h 各做一遍，保留后验众数处目标函数最低的那个（第 8 个方框）。-->

| Box of the chart \|\| 图中的方框 | Steps of this document \|\| 本文的步骤 |
|---|---|
| 1 Major karyotypes \|\| 1 主要核型 | 2 |
| 2 Domain \|\| 2 模型域 | 3 |
| 3 Kernel and trend design \|\| 3 错分离核与趋势设计 | 4, 5 |
| 4 Priors \|\| 4 先验 | 5, 7 |
| 5 Likelihood \|\| 5 似然 | 6, 8, 9 |
| 6 Scales by Laplace marginal likelihood \|\| 6 用 Laplace 边际似然选尺度 | 10, 11, 12 |
| 7 Convergence check \|\| 7 收敛检查 | 12 |
| 8 History \|\| 8 history | 13 |
| 9 Posterior, 10 Relative fitness \|\| 9 后验，10 相对适应度 | 14 |
| 11 Output \|\| 11 输出 | 15 |

## Step 1. Read and check the input || 第 1 步 读入并检查输入

:::zh
**做了什么。** 读入计数矩阵、时间和 β。去掉没有细胞的行；把核型标签（用点分隔的整数，如 `4.3.2.2…`）改写成标准形式（去掉前导零），两行指同一核型时报错；检查每个拷贝数都在 $[c_{\min}, c_{\max}]$ 内（$c_{\min}$ 默认 1，$c_{\max}$ 默认为观测到的最大拷贝数加 1），检查每个时间点至少有一个细胞。
:::

**What it does.** It reads the count matrix, the times and β. Rows without
cells are removed. Karyotype labels (integers separated by dots, such as
`4.3.2.2…`) are rewritten in a standard form without leading zeros, and two
rows naming the same karyotype are an error. Every copy number must lie in
$[c_{\min}, c_{\max}]$ ($c_{\min} = 1$ by default, $c_{\max}$ one above the
largest observed copy number), and every time point must have at least one
cell.

:::zh
**为什么。** 后面每一步都靠核型标签找邻居、靠时间算增长。同一核型写成两种标签会被当成两个核型；拷贝数越界的核型在模型里不能存活；没有细胞的时间点不提供任何信息，却会让模型的一个参数没有约束。
:::

**Why.** Every later step finds neighbours through the labels and computes
growth from the times. One karyotype written two ways would be counted as two;
a copy number out of range is not viable in the model; a time point without
cells carries no information but would leave one of the model's parameters
unconstrained.

:::zh
**例子中。** 只取第一个和最后一个时间点后，还剩 {{two_karyotypes}} 种核型，两个时间点各有 {{two_cells0}} 和 {{two_cells1}} 个细胞，相隔 $T = {{two_T}}$ 天。拷贝数范围是 $[{{min_cn}}, {{max_cn}}]$。
:::

**In the example.** With only the first and the last time point,
{{two_karyotypes}} karyotypes remain, with {{two_cells0}} and {{two_cells1}}
cells, $T = {{two_T}}$ days apart. Copy numbers range over
$[{{min_cn}}, {{max_cn}}]$.

## Step 2. Choose the major karyotypes || 第 2 步 选出主要核型

:::zh
**做了什么。** 计算每个核型的份额 $f_v$：它在两个时间点上频率的较大者。份额至少 1%、两个时间点合计至少 3 个细胞的核型是**主要核型**。如果没有核型满足条件，就取细胞最多的那个。
:::

**What it does.** It computes the share $f_v$ of every karyotype, its
larger frequency over the two time points. Karyotypes with a share of at least
1% and at least 3 cells over both time points are the **major karyotypes**. If
none qualifies, the most abundant one is taken.

$$
f_v = \max\Bigl(\frac{y_{0v}}{N_0}, \frac{y_{1v}}{N_1}\Bigr), \qquad
v \in \mathcal{M} \iff f_v \ge f_{\min} = 0.01 \ \text{and}\ y_{0v} + y_{1v} \ge n_{\min} = 3 .
$$

:::zh
**为什么。** 主要核型是群体的骨架：它们细胞多，自己的频率变化就能定出适应度；其他核型的信息大多来自它们（第 7 步的 balance prior）。用份额而不是固定细胞数，是因为 3000 个细胞里的 1 个细胞可能只是某个克隆的错分离"云"；同时要求至少 3 个细胞，是因为细胞很少时，每个细胞都会超过 1%，所有观测核型都会成为主要核型，所有未观测的邻居就都会显得非常不利。
:::

**Why.** The majors are the backbone of the population: they have many cells,
so their own change in frequency fixes their fitness, and most of what is
known about other karyotypes comes from them (the balance prior of Step 7).
The share, rather than a fixed number of cells, is used because one cell among
3000 may belong to the missegregation cloud of a clone. At least 3 cells are
also required because with few cells drawn every cell would exceed 1%: every
observed karyotype would become a major, and every unobserved neighbour would
look strongly deleterious.

:::zh
**数学意义。** $f_v$ 是核型在任一时间点上能达到的最大频率。用两个时间点中的较大者，是为了让只在一个时间点占优势的克隆也成为主要核型：它在另一个时间点几乎没有，正是它适应度高或低的证据。
:::

**What it means.** $f_v$ is the highest frequency the karyotype reaches at
either time point. The larger of the two is used so that a clone dominant at
only one time point is a major too: its near absence at the other time point is
exactly the evidence of its high or low fitness.

:::zh
**例子中。** 有 {{n_major}} 个主要核型。最大的一个是 `{{top_label}}`，两个时间点的细胞数是 {{top_y0}} 和 {{top_y1}}（份额 {{top_share}}）。{{n_major}} 个主要核型中有 {{major_only_one}} 个只在一个时间点出现：在这 {{two_T}} 天里群体组成变化很大，它们在另一个时间点的 0 也是证据。
:::

**In the example.** There are {{n_major}} majors. The largest,
`{{top_label}}`, has {{top_y0}} and {{top_y1}} cells at the two time points
(share {{top_share}}). {{major_only_one}} of the {{n_major}} majors appear at
one time point only: the composition changed a lot over these {{two_T}} days,
and their zero at the other time point is evidence too.

## Step 3. Build the model domain || 第 3 步 建立模型域

:::zh
**做了什么。** 模型域 $\mathcal{D}$ 由主要核型和它们所有的一步邻居组成（某一条染色体多一份或少一份，拷贝数不越界）。每个主要核型有最多 $2p = {{one_step_per_major}}$ 个一步邻居。不在模型域里的观测核型连同它们的细胞一起放在一边，不进入似然。
:::

**What it does.** The model domain $\mathcal{D}$ holds the majors and all of
their one-step neighbours (one copy more or one copy fewer of one chromosome,
within the copy-number range). Each major has up to $2p = {{one_step_per_major}}$
one-step neighbours. Observed karyotypes outside the domain are set aside with
their cells; they do not enter the likelihood.

$$
\mathcal{D} = \mathcal{M} \cup \{x_m \pm e_c : m \in \mathcal{M},\ c = 1, \dots, p,\ c_{\min} \le (x_m \pm e_c)_c \le c_{\max}\}
$$

:::zh
模型域最多 5000 个状态（`max_states`）；超过时，把份额门槛 $f_{\min}$ 提高到刚好满足上限的最小份额。
:::

The domain holds at most 5000 states (`max_states`); beyond that, the share
threshold $f_{\min}$ is raised to the smallest share that keeps within the
bound.

:::zh
**为什么。** KARST 最想知道的正是主要核型的邻居：它们大多没有被观测到。把它们全部放进模型域，"没有观测到"这件事才会作为证据进入似然。只放一步邻居，模型才稀疏：每个状态只和自己的邻居相连，Hessian 是稀疏矩阵，几千个状态也算得动。域外的观测核型不放进来，是因为如果一个核型只因为被观测到才进入模型，而同样距离上没被观测到的核型却不在，它的计数就会被读成高适应度。
:::

**Why.** The neighbours of the majors are what KARST most wants to know, and
most of them are unobserved. Putting all of them in the domain lets "not
observed" enter the likelihood as evidence. Taking only one-step neighbours
keeps the model sparse: each state is linked only to its neighbours, the
Hessian is a sparse matrix, and thousands of states remain tractable. Observed
karyotypes outside the domain are left out because a karyotype that entered
only because it was observed, while its unobserved counterparts at the same
distance did not, would have its count read as high fitness.

:::zh
**数学意义。** $\mathcal{D}$ 是似然覆盖的状态集合，每个主要核型最多贡献 $2p$ 个邻居，邻居可以被几个主要核型共用。模型域外的观测细胞不进入似然，但它们的核型之后仍可以用 `predict()` 估计（第 15 步）。
:::

**What it means.** $\mathcal{D}$ is the set of states the likelihood covers.
Each major contributes up to $2p$ neighbours, and neighbours can be shared
between majors. Observed cells outside the domain do not enter the likelihood,
but their karyotypes can still be estimated afterwards with `predict()`
(Step 15).

:::zh
**例子中。** 模型域有 {{n_states}} 个状态：{{n_major}} 个主要核型和 {{n_neighbours}} 个邻居；邻居里 {{dom_observed}} 个被观测到过，{{dom_unobserved}} 个从未被观测到。域外有 {{dropped_k}} 种观测核型、共 {{dropped_cells}} 个细胞被放在一边；模型域保留了两个时间点 {{frac_in0}} 和 {{frac_in1}} 的细胞。这也说明这条数据很分散：第一个时间点 {{frac_out0}} 的细胞离主要核型两步或更远。
:::

**In the example.** The domain has {{n_states}} states: {{n_major}} majors and
{{n_neighbours}} neighbours, of which {{dom_observed}} were observed and
{{dom_unobserved}} never were. {{dropped_k}} observed karyotypes with
{{dropped_cells}} cells lie outside and are set aside; the domain keeps
{{frac_in0}} and {{frac_in1}} of the cells at the two time points. The data are
diverse: {{frac_out0}} of the cells at the first time point lie two or more
steps from the majors.

## Step 4. The missegregation kernel || 第 4 步 错分离核

:::zh
**做了什么。** 对模型域里每一对相邻的状态，计算一次分裂产生某个邻居的概率。一条有 $\nu$ 份拷贝的染色体，每份以概率 $\beta$ 错分离，错分离的拷贝随机分给两个子细胞；一个子细胞拿到 $\nu'$ 份的概率是 $\tau_\beta(\nu \to \nu')$。各条染色体独立，所以：
:::

**What it does.** For every pair of neighbouring states in the domain it
computes the probability that a division produces that neighbour. Each copy of
a chromosome with $\nu$ copies missegregates with probability $\beta$, and the
missegregated copies are allocated at random to the two daughters; a daughter
receives $\nu'$ copies with probability $\tau_\beta(\nu \to \nu')$. Chromosomes segregate
independently, so

$$
P_{ij} = \tau_\beta(x_{ic} \to x_{ic} \pm 1)\prod_{c' \ne c} \tau_\beta(x_{ic'} \to x_{ic'}), \qquad
P_{ii} = \prod_c \tau_\beta(x_{ic} \to x_{ic}),
$$

$$
\tau_\beta(\nu \to \nu') = \sum_{\substack{\mu = |\nu-\nu'| \\ \mu \equiv |\nu-\nu'| \ (\mathrm{mod}\ 2)}}^{\nu} \binom{\nu}{\mu}\beta^\mu (1-\beta)^{\nu-\mu}\, 2^{-\mu}\binom{\mu}{(\mu+\nu-\nu')/2} ,
$$

:::zh
其中 $\mu$ 是错分离的拷贝数，$x_{ic}$ 是核型 $i$ 第 $c$ 号染色体的拷贝数。
:::

where $\mu$ is the number of copies that missegregate and $x_{ic}$ the copy number of chromosome $c$ in karyotype $i$.

:::zh
**为什么。** 未观测核型的信息有很大一部分来自"它应该被主要核型产生出多少"。这个产生速度就由 $P_{ij}$ 决定。只算一步跃迁，是因为 β 在 $10^{-4}$ 量级时，一次分裂里同时有两份拷贝错分离的概率还要再小一个 $p\beta$ 的因子。
:::

**Why.** Much of what is known about an unobserved karyotype comes from how
many cells the majors should have produced of it, and that rate is set by
$P_{ij}$. Only one-step transitions are modelled: with β of order $10^{-4}$, a
division in which two copies missegregate is rarer by a further factor of
order $p\beta$.

:::zh
**数学意义。** $P_{ii}$ 是子细胞保持原核型的概率；$2P_{ii} - 1$ 是一次分裂后"留在原核型的细胞净增加多少"：两个子细胞都保持时净增 1，有一个变了时净增 0（母细胞消失，一个子细胞留下）。所以适应度 $d_i = (2P_{ii} - 1) b_i$ 比出生率略小。
:::

**What it means.** $P_{ii}$ is the probability that a daughter keeps the
mother's karyotype. $2P_{ii} - 1$ is the net gain of cells on that karyotype
per division: one when both daughters keep it, zero when one changes (the
mother is gone and one daughter stays). Fitness $d_i = (2P_{ii} - 1) b_i$ is
therefore slightly below the birth rate.

:::zh
**例子中。** 模型域里一共有 {{n_edges}} 条一步跃迁。最大的主要核型有 {{top_copies}} 份染色体拷贝，$P_{ii} = {{top_pii}}$，$2P_{ii} - 1 = {{top_2pii1}}$。它有 {{edges_per_major}} 个邻居；例如第 {{gain_chr}} 号染色体从 {{gain_from}} 份多一份的概率是 $P_{ij} = {{gain_pij}}$，第 {{loss_chr}} 号染色体从 {{loss_from}} 份少一份的概率是 ${{loss_pij}}$。两者都约等于 $x_{ic}\beta/2$：一条染色体的拷贝越多，它错分离的机会越大。
:::

**In the example.** The domain has {{n_edges}} one-step transitions. The
largest major carries {{top_copies}} chromosome copies, so
$P_{ii} = {{top_pii}}$ and $2P_{ii} - 1 = {{top_2pii1}}$. It has
{{edges_per_major}} neighbours; gaining a copy of chromosome {{gain_chr}} (from
{{gain_from}} copies) has $P_{ij} = {{gain_pij}}$, losing one of chromosome
{{loss_chr}} (from {{loss_from}}) has ${{loss_pij}}$. Both are close to
$x_{ic}\beta/2$: the more copies of a chromosome, the more chances it has to
missegregate.

## Step 5. The prior on the fitness landscape || 第 5 步 适应度景观的先验

:::zh
**做了什么。** 规定"相邻核型的适应度相近"。每个状态的对数出生率 $g_i$ 围绕一条平滑的趋势 $z_i^\top\gamma$ 波动，波动幅度是残差尺度 $\sigma_r$：
:::

**What it does.** It states that neighbouring karyotypes have similar fitness.
Each state's log birth rate $g_i$ varies around a smooth trend
$z_i^\top\gamma$ with the residual scale $\sigma_r$:

$$
g_i \sim \mathcal{N}\bigl(z_i^\top\gamma,\ \sigma_r^2\bigr), \qquad
z_i = \Bigl(1,\ (x_i - \bar x)^\top,\ \bigl((x_i - \bar x)^{\circ 2}\bigr)^\top,\ \mathrm{dist}(x_i, \mathcal{M})^{0.85}\Bigr)^\top .
$$

:::zh
趋势的协变量是：截距；每条染色体相对于平均核型 $\bar x$（按细胞数加权）的拷贝数差（剂量效应）；这个差的平方（曲率）；到最近主要核型的距离的 0.85 次方（shell 项）。系数的先验是：
:::

The covariates are an intercept; for each chromosome, the copy-number
difference from the cell-weighted mean karyotype $\bar x$ (the dosage effect)
and its square (the curvature); and the distance to the nearest major raised
to 0.85 (the shell term). The coefficients have priors

$$
\begin{gathered}
\gamma_0 \sim \mathcal{N}(\log b_0, 0.05^2), \quad
\gamma_{\mathrm{dos}} \sim \mathcal{N}(0, \sigma_d^2), \quad
\gamma_{\mathrm{curv}} \sim \mathcal{N}(0, \sigma_c^2), \quad
\gamma_{\mathrm{dist}} \sim \mathcal{N}(0, 0.5^2), \\
\log\sigma_k \sim \mathcal{N}(\log 0.01, 1.5^2),\quad k \in \{d, c, r\} .
\end{gathered}
$$

:::zh
**为什么。** 大多数邻居没有被观测到，它们自己的计数几乎不提供信息。要估计它们，只能从相邻的核型借信息：趋势描述"多一份某条染色体平均来说有利还是不利"，残差允许每个核型在趋势附近有自己的偏离。距离项只量到主要核型，因为如果量到所有观测核型，一个邻居的协变量就会取决于它自己的计数，而它的计数正是似然要解释的东西。
:::

**Why.** Most neighbours are unobserved, so their own counts say little. They
can only be estimated by borrowing from nearby karyotypes: the trend says
whether an extra copy of a chromosome helps or hurts on average, and the
residual lets each karyotype deviate from the trend. The distance is measured
to the majors only; measured to all observed karyotypes, a neighbour's
covariate would depend on its own count, which is what the likelihood has to
explain.

:::zh
**数学意义。** 三个尺度是超参数。$\sigma_d$ 和 $\sigma_c$ 决定趋势能有多陡、多弯；$\sigma_r$ 决定单个核型能离趋势多远。对未观测的核型，$\sigma_r$ 几乎就是它全部的不确定性。尺度先验的中心是每一步 1% 的效应，宽到可以容纳 0.05% 到 20%。代码里还有一个"交互"尺度，但设计矩阵里没有交互项，它固定在 0.01，不参与估计。
:::

**What it means.** The three scales are hyperparameters. $\sigma_d$ and
$\sigma_c$ set how steep and how curved the trend can be; $\sigma_r$ sets how
far a single karyotype can lie from it. For an unobserved karyotype $\sigma_r$
is almost all of its uncertainty. The scale prior is centred on an effect of
1% per step and is wide enough for 0.05% to 20%. The code also has an
interaction scale, but the design has no interaction terms, so it stays fixed
at 0.01.

:::zh
**例子中。** 趋势有 {{n_coef}} 个系数（1 + 22 + 22 + 1）。平均核型 $\bar x$ 在第 1 号染色体上是 {{centre_c1}}，第 3 号是 {{centre_c3}}。拟合后的尺度见第 12 步。
:::

**In the example.** The trend has {{n_coef}} coefficients (1 + 22 + 22 + 1).
The mean karyotype $\bar x$ has {{centre_c1}} copies of chromosome 1 and
{{centre_c3}} of chromosome 3. The fitted scales are in Step 12.

## Step 6. The dynamics || 第 6 步 群体动力学

:::zh
**做了什么。** 把出生率和错分离连成一个增长模型。核型 $j$ 的期望细胞数 $n_j(t)$ 满足：
:::

**What it does.** It links birth rates and missegregation in one growth model.
The expected number of cells of karyotype $j$, $n_j(t)$, follows

$$
\frac{dn_j}{dt} = d_j\, n_j + \sum_{i \sim j} M_{ji}\, n_i, \qquad d_j = (2P_{jj} - 1)\, b_j, \quad M_{ji} = 2P_{ij}\, b_i .
$$

:::zh
KARST 把自身增长 $e^{d_j t}$ 精确地保留，错分离流量 $M$ 只取一阶，得到一个闭式解：
:::

KARST keeps the growth $e^{d_j t}$ exact and takes the flux $M$ to first
order, which gives a closed form:

$$
n_j(T) = e^{d_j T} n_j(0) + \sum_{i \sim j} M_{ji}\, \varphi_1(d_j, d_i; T)\, n_i(0), \qquad
\varphi_1(\alpha, \alpha'; T) = \int_0^T e^{\alpha(T-s) + \alpha' s} ds = \frac{e^{\alpha T} - e^{\alpha' T}}{\alpha - \alpha'} .
$$

:::zh
**为什么。** 闭式解让一个状态只依赖它自己和它的一步邻居，Hessian 因此是稀疏的。忽略的是二阶项：在一个间隔里经过两次或更多次错分离、或者又变回来的细胞。流量对整个间隔积分，而不是增长完了再加一次，这样稀有核型的丰度才和它的适应度联系起来。
:::

**Why.** The closed form makes each state depend only on itself and its
one-step neighbours, which keeps the Hessian sparse. What it neglects is of
second order: cells that arise two or more missegregations away within the
interval, or that revert. The influx is integrated over the whole interval,
not added once after growth, which ties the abundance of a rare karyotype to
its fitness.

:::zh
**数学意义。** $\varphi_1$ 是"在间隔里某个时刻从 $i$ 流进 $j$、之后按 $j$ 自己的速度增长"的所有贡献之和。$d_j$ 越低，流进来的细胞越留不住。
:::

**What it means.** $\varphi_1$ adds up all cells that flow from $i$ into $j$
at some moment within the interval and then grow at $j$'s own rate. The lower
$d_j$, the fewer of them remain.

## Step 7. The prior on initial abundances || 第 7 步 初始丰度的先验

:::zh
**做了什么。** 给每个状态在第一个时间点的对数期望计数 $\zeta_i$ 一个先验。主要核型的先验几乎不提供信息（第一个时间点观测到时以 $\log y_{0i}$ 为中心，标准差 10）。其他状态默认用 **balance prior**：以"主要核型在过去 $h$ 时间里按现在的速度增长、不断产生它"所累积的量为中心：
:::

**What it does.** It gives each state a prior for $\zeta_i$, its log expected
count at the first time point. For the majors the prior says almost nothing
(centred on $\log y_{0i}$ with SD 10 when seen at the first time point). For
every other state the default is the **balance prior**: it is centred on what
its major neighbours would have produced over a history $h$ before the first
time point, had they grown at their present rates:

$$
\zeta_j \sim \mathcal{N}\Bigl(\log \sum_{m \in \mathcal{M},\, m \sim j} M_{jm}\, e^{\zeta_m - d_m h}\, \varphi_1(d_j, d_m; h),\ \sigma_\zeta^2\Bigr),
\qquad j \in \mathcal{D} \setminus \mathcal{M},\quad \sigma_\zeta = 1 .
$$

:::zh
**为什么。** 一个比主要核型差的邻居，被不断产生、又被选择淘汰，最终会稳定在一个水平上：$n_j / n_m \approx M_{jm} / (d_m - d_j)$。这叫突变–选择平衡。所以邻居在第一个时间点有多少细胞，本身就说明了它有多不利；没有观测到也是证据。history $h$ 是这个"云"形成了多久：太短的话，云还没长起来，邻居的观测丰度会被读成高适应度。$h$ 是一个超参数，在第 13 步从候选值里选。
:::

**Why.** A neighbour less fit than its major is produced continually and
removed by selection, and settles at a level
$n_j / n_m \approx M_{jm} / (d_m - d_j)$, the mutation–selection balance. How
many cells a neighbour has at the first time point therefore says how
deleterious it is, and not seeing it is evidence too. The history $h$ is how
long this cloud has had to form; if it were too short, the cloud would not
have built up and a neighbour's observed abundance would be read as high
fitness. $h$ is a hyperparameter, chosen in Step 13 among candidates.

:::zh
**数学意义。** 这个先验把邻居的初始丰度和它的适应度 $d_j$ 绑在一起，所以第一个时间点的计数也为 $d_j$ 提供信息。宽度 $\sigma_\zeta = 1$ 允许偏离平衡大约 $e$ 倍。另有两个选项：`initial_state = "free"`，每个 $\zeta_i$ 有独立的先验，不和适应度绑定；`"auto"`，先测量云的大小，云比平衡大 $e$ 倍以上时改用 free。默认是 balance。
:::

**What it means.** This prior ties a neighbour's initial abundance to its
fitness $d_j$, so the count at the first time point also informs $d_j$. The
spread $\sigma_\zeta = 1$ allows departures from balance of about a factor
$e$. Two options exist: `initial_state = "free"`, an independent prior for
every $\zeta_i$, not tied to fitness; and `"auto"`, which first measures the
cloud and switches to free when it is more than $e$ times the balance. The
default is balance.

:::zh
**例子中。** 选中的 history 是 $h = {{history}}$ 天（第 13 步）。在后验众数处，最大主要核型的一个未观测邻居（第 {{unobs_chr}} 号染色体{{unobs_dir_zh}}一份）在第一个时间点的期望计数只有 {{u_unobserved_e0}} 个细胞；在 {{two_cells0}} 个细胞里看不到它，正符合这个水平。
:::

**In the example.** The history chosen is $h = {{history}}$ days (Step 13).
At the posterior mode, an unobserved neighbour of the largest major (it
{{unobs_dir}} one copy of chromosome {{unobs_chr}}) has an expected count of
only {{u_unobserved_e0}} cells at the first time point; not seeing it among
{{two_cells0}} cells is what this level predicts.

## Step 8. The likelihood of the counts || 第 8 步 计数的似然

:::zh
**做了什么。** 把每个状态在两个时间点的计数写成泊松分布：
:::

**What it does.** It models the counts of every state at the two time points
as Poisson:

$$
y_{0i} \sim \mathrm{Poisson}\bigl(e^{\zeta_i}\bigr), \qquad
y_{1i} \sim \mathrm{Poisson}\bigl(e^{\theta_1 - d_{\mathrm{ref}} T}\, n_i(T)\bigr), \qquad i \in \mathcal{D},
$$

:::zh
其中 $\mathrm{ref}$ 是细胞最多的状态，$\theta_1$ 吸收两个时间点细胞数之比和群体的共同增长。
:::

where $\mathrm{ref}$ is the most abundant state and $\theta_1$ absorbs the ratio of the
numbers of cells drawn and the common growth of the population.

:::zh
**为什么。** 在给定两个时间点总细胞数的条件下，独立的泊松计数就是多项分布：泊松写法和"从群体里随机抽细胞"是同一个模型。不直接写多项分布，是因为多项分布的归一化会把模型域里每一对状态都连起来，Hessian 就不再稀疏。似然用计数而不用频率：1/500 和 10/5000 的频率相同，但后者的信息多十倍；3000 个细胞里的一个 0，比 50 个细胞里的一个 0 更说明问题。
:::

**Why.** Given the totals at the two time points, independent Poisson counts
are multinomial: the Poisson form is the same model as drawing cells at random
from the population. The multinomial is not written directly because its
normalisation would couple every pair of states in the domain, and the
Hessian would no longer be sparse. The likelihood uses counts, not
frequencies: 1/500 and 10/5000 are the same frequency, but the second carries
ten times the information, and a zero among 3000 cells says more than a zero
among 50.

:::zh
**数学意义。** $e^{\zeta_i}$ 是状态 $i$ 在第一个时间点的期望细胞数，$e^{\theta_1 - d_{\mathrm{ref}} T} n_i(T)$ 是它在第二个时间点的期望细胞数。把群体按参照状态的增长"折算回去"以后，剩下的就是各状态相对于参照的增长，所以似然只能确定适应度之差。观测数和期望数越接近，似然越大；期望很小而观测到 0，也是好的吻合。
:::

**What it means.** $e^{\zeta_i}$ is the expected number of cells of state $i$
at the first time point, and $e^{\theta_1 - d_{\mathrm{ref}} T} n_i(T)$ its
expected number at the second. Once the population's growth is taken out
through the reference state, what remains is each state's growth relative to
the reference, which is why the likelihood fixes only differences in fitness.
The closer observed and expected counts, the higher the likelihood; a small
expectation and an observed zero agree well too.

:::zh
**例子中。** 最大的主要核型观测到 {{top_y0}} 和 {{top_y1}} 个细胞，模型在众数处的期望是 {{top_e0}} 和 {{top_e1}}。拟合出的 $\theta_1 = {{theta1}}$。两个时间点都出现的主要核型里，一个从 {{maj_down_y0}} 个细胞降到 {{maj_down_y1}} 个，对数频率每天变化 {{maj_down_rate}}；另一个从 {{maj_up_y0}} 个升到 {{maj_up_y1}} 个，每天 {{maj_up_rate}}。KARST 估计它们的相对适应度为 {{maj_down_rho}} 和 {{maj_up_rho}}：方向与频率变化一致。两者的大小不能直接对比：相对适应度是相对于主要核型的加权平均，而频率变化是相对于整个群体；而且先验会把每个估计拉向趋势。
:::

**In the example.** The largest major has {{top_y0}} and {{top_y1}} cells; at
the posterior mode the model expects {{top_e0}} and {{top_e1}}. The fitted
$\theta_1 = {{theta1}}$. Of the majors seen at both time points, one falls
from {{maj_down_y0}} to {{maj_down_y1}} cells, a change in log frequency
of {{maj_down_rate}} per day, and another rises from {{maj_up_y0}} to
{{maj_up_y1}}, {{maj_up_rate}} per day. KARST estimates their relative fitness
at {{maj_down_rho}} and {{maj_up_rho}}: the direction follows the change in
frequency. The sizes are not directly comparable: relative fitness is measured
against the weighted mean of the majors, the change in frequency against the
whole population, and the prior pulls each estimate towards the trend.
