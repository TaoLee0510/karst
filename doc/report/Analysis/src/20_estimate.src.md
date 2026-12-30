
## Step 9. Assemble the posterior and the objective || 第 9 步 组成后验和目标函数

:::zh
**做了什么。** 把第 5–8 步合成一个函数。潜变量是 $u = (\zeta, g, \gamma, \theta_1)$，超参数是 $\psi = (\log\sigma_d, \log\sigma_c, \log\sigma_r)$。目标函数 $\ell(u, \psi)$ 是"计数的似然 × 初始丰度的先验 × 景观的先验 × 尺度的先验"取负对数。这个函数用 TMB 写成一个 C++ 模板并编译；TMB 用自动微分给出精确的导数和 Hessian。
:::

**What it does.** It joins Steps 5–8 into one function. The latent variables
are $u = (\zeta, g, \gamma, \theta_1)$ and the hyperparameters
$\psi = (\log\sigma_d, \log\sigma_c, \log\sigma_r)$. The objective
$\ell(u, \psi)$ is minus the logarithm of "likelihood of the counts × prior of
the initial abundances × prior of the landscape × prior of the scales". It is
written once as a C++ template in TMB and compiled; TMB supplies exact
derivatives and the Hessian by automatic differentiation.

$$
\ell(u, \psi) = -\log p(y \mid u) - \log p(\zeta \mid g, h) - \log p(g, \gamma \mid \psi) - \log p(\psi),
\qquad \text{posterior} \ \propto\ e^{-\ell(u, \psi)} .
$$

:::zh
**为什么。** 后验 ∝ 似然 × 先验。取负对数以后，"最可能的参数"就变成"目标函数最小的点"，乘积变成求和，数值上也稳定。适应度 $d_i$ 是参数，更准确地说是潜变量：它有先验（景观），所以既能被估计，也能在第 11 步里被积分掉。
:::

**Why.** Posterior ∝ likelihood × prior. Taking minus the logarithm turns
"the most probable parameters" into "the minimum of the objective", turns
products into sums, and is numerically stable. The fitness $d_i$ is a
parameter, more precisely a latent variable: it has a prior (the landscape),
so it can be estimated and can also be integrated out in Step 11.

:::zh
**数学意义。** $e^{-\ell(u, \psi)}$ 与后验密度成正比（差一个不依赖 $u$ 的常数）。$\ell$ 越小，这组潜变量和数据越一致、也越符合先验。整个估计只需要这一个函数和它的导数。
:::

**What it means.** $e^{-\ell(u, \psi)}$ is proportional to the posterior
density (up to a constant that does not depend on $u$). The smaller $\ell$, the
better a setting of the latent variables agrees with the data and the priors.
All of the estimation needs only this one function and its derivatives.

:::zh
**例子中。** 一共有 {{lap_n}} 个潜变量：{{lat_zeta}} 个 $\zeta$、{{lat_g}} 个 $g$、{{lat_coef}} 个 $\gamma$、{{lat_theta1}} 个 $\theta_1$；超参数只有 3 个。
:::

**In the example.** There are {{lap_n}} latent variables: {{lat_zeta}}
$\zeta$, {{lat_g}} $g$, {{lat_coef}} $\gamma$ and {{lat_theta1}} $\theta_1$;
and only 3 hyperparameters.

:::zh
从第 10 步开始是估计。估计分三层，一层套一层：最外层比较 history 候选（第 13 步）；中层对每个 history 搜索三个尺度（第 12 步）；内层在给定尺度下找潜变量的众数，并用 Laplace 近似算出这组尺度的边际似然（第 10、11 步）。下面从最内层讲起。
:::

From Step 10 on, KARST estimates. Estimation has three levels, one inside the
other: the outer level compares candidate histories (Step 13); the middle level
searches the three scales for each history (Step 12); the inner level finds the
mode of the latent variables at given scales and computes the marginal
likelihood of those scales by the Laplace approximation (Steps 10 and 11). The
description starts from the inside.

## Step 10. Inner level: the posterior mode by Newton's method || 第 10 步 内层：用 Newton 法求后验众数

:::zh
**做了什么。** 在一组固定的尺度 $\psi$ 下，找出让目标函数最小的潜变量 $\hat u(\psi)$，也就是后验众数。用的是 Newton 法：每一步用当前点的梯度 $\nabla_u \ell$ 和 Hessian $H$ 跳到 $u - H^{-1}\nabla_u \ell$，离众数越近收敛越快。TMB 的内层优化器就是带步长控制的 Newton 法，从上一次找到的众数出发。
:::

**What it does.** At fixed scales $\psi$ it finds the latent variables that
minimise the objective, $\hat u(\psi)$, the posterior mode. It uses Newton's
method: each step moves from $u$ to $u - H^{-1}\nabla_u \ell$, using the
gradient $\nabla_u \ell$ and the Hessian $H$ at the current point, and
converges fast near the mode. TMB's inner optimiser is Newton's method with
step control, started from the best mode found so far.

$$
\hat u(\psi) = \arg\min_u \ell(u, \psi), \qquad H(\psi) = \nabla_u^2\, \ell\,\big|_{u = \hat u(\psi)} .
$$

:::zh
**为什么。** 众数是 KARST 报告的点估计。它也是第 11 步 Laplace 近似的中心：近似只需要知道山顶在哪里、山顶有多弯。
:::

**Why.** The mode is KARST's point estimate. It is also the centre of the
Laplace approximation of Step 11, which needs only where the peak is and how
curved it is there.

:::zh
**数学意义。** $H$ 是目标函数在众数处对所有潜变量的二阶导数矩阵。某个方向弯得越厉害，数据把那个方向定得越准。因为每个状态只和邻居相连，$H$ 是稀疏的。
:::

**What it means.** $H$ is the matrix of second derivatives of the objective in
all latent variables at the mode. The more sharply the objective curves in a
direction, the more precisely the data fix that direction. Because each state
is linked only to its neighbours, $H$ is sparse.

:::zh
**例子中。** $H$ 是 {{hess_dim}} × {{hess_dim}} 的矩阵，只有 {{hess_nz}} 个非零元素（{{hess_fill}}）。
:::

**In the example.** $H$ is a {{hess_dim}} × {{hess_dim}} matrix with
{{hess_nz}} non-zero entries ({{hess_fill}} of all).

## Step 11. The Laplace marginal likelihood || 第 11 步 Laplace 边际似然

:::zh
**做了什么。** 算出一组尺度的边际似然：数据在这组尺度下出现的概率，把所有潜变量都积分掉。这个积分有 {{lap_n}} 维，直接算不出来；Laplace 近似把被积函数在众数附近看成一个高斯钟形，钟形的体积有公式：
:::

**What it does.** It computes the marginal likelihood of a set of scales: the
probability of the data under those scales, with every latent variable
integrated out. The integral has {{lap_n}} dimensions and cannot be computed
directly. The Laplace approximation treats the integrand near the mode as a
Gaussian bell, whose volume has a formula:

$$
-\log \int e^{-\ell(u, \psi)}\, du \ \approx\ L(\psi) = \ell\bigl(\hat u(\psi), \psi\bigr) + \tfrac12 \log\det H(\psi) - \tfrac{\dim u}{2}\log(2\pi) .
$$

:::zh
**为什么。** 要比较两组尺度，不能只看各自众数处的拟合好坏：尺度越宽，模型越能贴合数据，众数处的拟合总会更好。边际似然把所有可能的潜变量取值都考虑进去，会自动惩罚过于灵活的先验。适应度和丰度之所以能被积分掉，是因为它们在给定尺度时有先验分布；尺度本身没有被积分，而是在第 12 步里直接寻优。
:::

**Why.** Two sets of scales cannot be compared by the fit at their modes
alone: the wider the scales, the closer the model can follow the data, so the
fit at the mode always improves. The marginal likelihood takes all possible
values of the latent variables into account and so penalises a prior that is
too flexible. Fitness and abundances can be integrated out because they have a
prior distribution given the scales; the scales themselves are not
integrated, they are optimised in Step 12.

:::zh
**数学意义。** 边际似然就是"山顶的高度 × 山的体积"。第一项 $\ell(\hat u, \psi)$ 是山顶的高度（取负对数）：它既包含众数处对计数的拟合，也包含先验在众数处的密度。尺度越小，先验越集中，密度越高，但拟合变差；尺度越大，拟合越好，但先验被摊得越薄，密度越低。第二项 $\tfrac12\log\det H$ 是山有多窄：体积正比于 $(\det H)^{-1/2}$，尺度越小，山越尖，体积越小。两者此消彼长，边际似然最大的尺度在其间取得平衡。最后一项是常数，不影响比较。
:::

**What it means.** The marginal likelihood is "height of the peak × volume of
the peak". The first term, $\ell(\hat u, \psi)$, is the height (as minus a
logarithm): it holds both the fit to the counts at the mode and the density of
the prior there. Small scales concentrate the prior, so its density is high but
the fit is worse; large scales let the fit improve, but the prior is spread
thin and its density falls. The second term, $\tfrac12\log\det H$, is how
narrow the peak is: the volume is proportional to $(\det H)^{-1/2}$, and the
smaller the scales, the sharper the peak and the smaller its volume. These pull
against each other, and the scales of highest marginal likelihood balance
them. The last term is a constant and does not affect comparisons.

:::zh
**一个能精确计算的小例子。** 设趋势已知为 0，有 6 个邻居，单看各自的计数，它们偏离趋势的估计 $\hat r$ 是 +0.06、−0.04、+0.09、−0.07、+0.03、+0.05（每天），抽样误差的标准差都是 0.03。先验 $r_i \sim \mathcal{N}(0, \sigma^2)$，似然 $\hat r_i \mid r_i \sim \mathcal{N}(r_i, 0.03^2)$。把 $r_i$ 积分掉，$\hat r_i \sim \mathcal{N}(0, \sigma^2 + 0.03^2)$；高斯情形下 Laplace 近似是精确的。
:::

**A small example that can be computed exactly.** Let the trend be 0 and take
six neighbours whose deviations from the trend, estimated from their own counts
alone, are $\hat r$ = +0.06, −0.04, +0.09, −0.07, +0.03, +0.05 (per day), each
with sampling SD 0.03. The prior is $r_i \sim \mathcal{N}(0, \sigma^2)$ and the
likelihood $\hat r_i \mid r_i \sim \mathcal{N}(r_i, 0.03^2)$. Integrating $r_i$
out gives $\hat r_i \sim \mathcal{N}(0, \sigma^2 + 0.03^2)$; for a Gaussian the
Laplace approximation is exact.

| $\sigma$ | fit term \|\| 拟合项 | Occam term \|\| 惩罚项 | log marginal likelihood \|\| 对数边际似然 |
|---:|---:|---:|---:|
{{toy_rows}}

:::zh
$\sigma$ 太小，景观被压得太平，解释不了 +0.09、−0.07 这样的偏离；$\sigma$ 太大，模型什么都能容纳，概率被摊得太薄。最好的是 $\hat\sigma = {{toy_best}}$。定下 $\hat\sigma$ 以后，每个观测到的核型的后验均值是 $\hat r \times \hat\sigma^2 / (\hat\sigma^2 + 0.03^2) = {{toy_shrink}} \times \hat r$，标准差 {{toy_post_sd}}；一个从未观测的核型没有 $\hat r$，后验就是先验：均值在趋势上，标准差就是 $\hat\sigma$。
:::

With $\sigma$ too small the landscape is pressed too flat to explain deviations
such as +0.09 and −0.07; with $\sigma$ too large the model accommodates
anything and its probability is spread too thin. The best is
$\hat\sigma = {{toy_best}}$. With $\hat\sigma$ fixed, each observed
karyotype's posterior mean is
$\hat r \times \hat\sigma^2 / (\hat\sigma^2 + 0.03^2) = {{toy_shrink}} \times \hat r$,
with SD {{toy_post_sd}}; a karyotype never observed has no $\hat r$, so its
posterior is its prior: mean on the trend, SD equal to $\hat\sigma$.

:::zh
**例子中。** 在拟合出的尺度下，$L = {{lap_obj}}$。它由三部分组成：众数处的目标函数 $\ell(\hat u) = {{lap_joint}}$，$\tfrac12\log\det H = {{lap_halfdet}}$，常数 $\tfrac{\dim u}{2}\log 2\pi = {{lap_npi}}$（$\dim u$ = {{lap_n}}）。$\ell(\hat u)$ 是负数，因为连续变量的密度可以大于 1。只改变 $\sigma_r$ 时（第 12 步的图），$\ell(\hat u)$ 从 $\sigma_r = {{prof_0p0005_s}}$ 时的 {{prof_0p0005_joint}} 升到 {{prof_0p2_s}} 时的 {{prof_0p2_joint}}，而 $\tfrac12\log\det H$ 从 {{prof_0p0005_det}} 降到 {{prof_0p2_det}}：两者之和在拟合值处最小。
:::

**In the example.** At the fitted scales $L = {{lap_obj}}$, made of the
objective at the mode $\ell(\hat u) = {{lap_joint}}$, the term
$\tfrac12\log\det H = {{lap_halfdet}}$, and the constant
$\tfrac{\dim u}{2}\log 2\pi = {{lap_npi}}$ ($\dim u$ = {{lap_n}}). $\ell(\hat u)$ is
negative because the density of continuous variables can exceed 1. When only
$\sigma_r$ changes (the figure of Step 12), $\ell(\hat u)$ rises from
{{prof_0p0005_joint}} at $\sigma_r = {{prof_0p0005_s}}$ to {{prof_0p2_joint}} at
{{prof_0p2_s}}, while $\tfrac12\log\det H$ falls from {{prof_0p0005_det}} to
{{prof_0p2_det}}: their sum is lowest at the fitted value.

## Step 12. Middle level: choose the scales with nlminb || 第 12 步 中层：用 nlminb 选尺度

:::zh
**做了什么。** 在三个对数尺度上寻找让 $L(\psi)$ 最小的点，也就是边际似然（乘以尺度的弱先验）最大的点。用的是 R 的 `nlminb`：一个带上下界的拟牛顿优化器，范围是每个尺度在 $10^{-4}$ 到 $0.5$ 之间。每试一组尺度，都要做一次第 10、11 步。
:::

**What it does.** It searches the three log scales for the minimum of
$L(\psi)$, the maximum of the marginal likelihood (times the weak prior on the
scales). It uses R's `nlminb`, a quasi-Newton optimiser with bounds, here
$10^{-4}$ to $0.5$ for every scale. Every set of scales it tries runs Steps 10
and 11 once.

$$
\hat\psi = \arg\min_{\psi \in [\log 10^{-4},\, \log 0.5]^3} L(\psi) .
$$

:::zh
**为什么。** 尺度决定了从邻居借多少信息。借得太少，未观测核型的估计全靠先验，大家都一样；借得太多，景观被压平，真实的差异也被抹掉。让数据通过边际似然来定这个程度。界限是因为在界限之外内层问题可能退化。
:::

**Why.** The scales decide how much is borrowed from neighbours. Too little,
and the unobserved karyotypes all look the same; too much, and the landscape is
pressed flat and real differences are lost. The data decide the amount
through the marginal likelihood. The bounds are there because the inner problem
can degenerate outside them.

:::zh
**数学意义。** 这是"经验贝叶斯"的做法：超参数取边际似然最大的一个值，然后当作已知，而不是对它们的不确定性再做积分。所以后面报告的不确定性是"在 $\hat\psi$ 下"的不确定性；第 14 步的校准部分弥补了这一点。尺度的弱先验 $\log\sigma_k \sim \mathcal{N}(\log 0.01, 1.5^2)$ 只在数据几乎不提供信息时起作用。
:::

**What it means.** This is empirical Bayes: the hyperparameters are set to
the single value of highest marginal likelihood and then treated as known,
rather than integrated over. The uncertainty reported later is therefore the
uncertainty given $\hat\psi$, which the calibration of Step 14 partly makes
up for. The weak prior on the scales,
$\log\sigma_k \sim \mathcal{N}(\log 0.01, 1.5^2)$, matters only where the data
say almost nothing.

:::zh
**收敛检查。** `nlminb` 停下不一定就是最优点：细胞很少的核型会让内层问题几乎是平的，$H$ 接近奇异。所以 KARST 在选出的 $\hat\psi$ 处再检查四件事：目标值能从自己的众数重现；$H$ 的最小特征值至少 $2\times10^{-3}$；从初始值重新搜索不会找到更好的众数；投影后的有限差分梯度不超过 0.05。检查只给拟合贴标签，不改结果；`nlminb` 失败时用先验中心的尺度，并记录下来。
:::

**The convergence check.** `nlminb` stopping does not prove an optimum: a
karyotype with very few cells can make the inner problem almost flat and $H$
nearly singular. At the chosen $\hat\psi$ KARST therefore checks four things:
the objective is reproduced from the fit's own mode; the smallest eigenvalue of
$H$ is at least $2\times10^{-3}$; a new inner search from the initial values
finds no better mode; and the projected finite-difference gradient is at most
0.05. The check labels the fit and does not change it; if `nlminb` fails, the
prior-centred scales are used and the failure is recorded.

:::zh
**例子中。** `nlminb` 用了 {{opt_evals}} 次求值（"{{opt_msg}}"），选出 $\hat\sigma_d = {{sig_d}}$、$\hat\sigma_c = {{sig_c}}$、$\hat\sigma_r = {{sig_r}}$。收敛检查通过（{{opt_status}}）：最小特征值 {{opt_min_eigen}}，梯度 {{opt_grad}}。下图把另外两个尺度固定在拟合值，只改变 $\sigma_r$：$L$ 在 $\sigma_r = {{prof_best_s}}$ 处最小（{{prof_best_obj}}）。两个方向都变差，正是第 11 步小例子里的平衡，但并不对称：$\sigma_r$ 减小十倍到 {{prof_0p0005_s}}，$L$ 只增加 {{prof_0p0005_diff}}；增大到 {{prof_0p02_s}}，$L$ 增加 {{prof_0p02_diff}}，到 {{prof_0p2_s}} 增加 {{prof_0p2_diff}}。也就是说，数据明确排除了"核型之间差异很大"，但对"差异比拟合值还小"只给出很弱的证据。
:::

**In the example.** `nlminb` took {{opt_evals}} evaluations ("{{opt_msg}}")
and chose $\hat\sigma_d = {{sig_d}}$, $\hat\sigma_c = {{sig_c}}$ and
$\hat\sigma_r = {{sig_r}}$. The convergence check passed ({{opt_status}}):
smallest eigenvalue {{opt_min_eigen}}, gradient {{opt_grad}}. The figure keeps
the other two scales at their fitted values and varies only $\sigma_r$: $L$ is
lowest at $\sigma_r = {{prof_best_s}}$ ({{prof_best_obj}}). Both directions are
worse, the balance of the small example in Step 11, but not equally:
lowering $\sigma_r$ tenfold to {{prof_0p0005_s}} raises $L$ by only
{{prof_0p0005_diff}}, while raising it to {{prof_0p02_s}} adds
{{prof_0p02_diff}} and to {{prof_0p2_s}} adds {{prof_0p2_diff}}. The data rule
out large differences between neighbouring karyotypes clearly, but give only
weak evidence against differences smaller than the fitted ones.

<!--FIG:profile_sigma_r:The Laplace objective L of the example along the residual scale, the dosage and curvature scales held at their fitted values; lower is better, the dashed line marks the fitted value. a, the whole range; b, the same near its minimum, as the difference from the minimum. || 例子的 Laplace 目标函数 L 随残差尺度的变化，剂量和曲率尺度固定在拟合值；越低越好，虚线是拟合值。a：全范围；b：最小值附近，画的是与最小值之差。-->

## Step 13. Outer level: choose the history || 第 13 步 外层：选 history

:::zh
**做了什么。** balance prior 的 history $h$ 不是连续地优化，而是从几个候选值里选：间隔 $T$ 本身，以及以基准出生率 $b_0$ 计 30、100、300、1000、3000 次分裂的时间中比 $T$ 长的那些。每个候选都完整地做一遍第 10–12 步，比较各自众数处的 $L$，保留最小的那个。内层在某个候选上找不到众数时，这个候选不参与比较。
:::

**What it does.** The history $h$ of the balance prior is not optimised
continuously but chosen among candidates: the interval $T$ itself, and those of
30, 100, 300, 1000 and 3000 divisions at the baseline birth rate $b_0$ that are
longer than $T$. Steps 10–12 are run in full for each candidate, the values of
$L$ at their modes are compared, and the lowest is kept. A candidate at which
the inner search fails takes no part.

:::zh
**为什么。** 群体在第一个时间点之前已经演化了多久，数据并不直接告诉我们，但它决定了邻居的云有多大（第 7 步）。用边际似然在几个数量级上比较，让数据来选。候选值都不短于 $T$，是因为在验证中，自由选择时较短的 history 曾在长间隔数据上被选中、反而预测得更差。
:::

**Why.** How long the population evolved before the first time point is not
in the data directly, yet it sets the size of the cloud of neighbours (Step 7).
Comparing candidates over several orders of magnitude by the marginal
likelihood lets the data choose. No candidate is shorter than $T$: in
validation, freely chosen histories shorter than the interval were picked on
long-interval data and predicted worse.

:::zh
**数学意义。** history 在这里被当作一个离散的超参数。比较它的标准和比较尺度的一样，都是 $L$；但它只在几个相差数倍的值之间比较，而不是连续优化：重要的是它的数量级，而每个值都要做一次完整的拟合。
:::

**What it means.** The history is treated here as a discrete hyperparameter.
It is compared by the same criterion as the scales, $L$, but over a few values
several-fold apart rather than continuously: what matters is its order of
magnitude, and every value needs a complete fit.

:::zh
**例子中。** 这里 $T = {{two_T}}$ 天、$b_0 = 1$ 每天，所以 30 次分裂（30 天）短于 $T$，被排除；共有 {{n_hist}} 个候选。选中的是 $h = {{history}}$ 天。
:::

**In the example.** Here $T = {{two_T}}$ days and $b_0 = 1$ per day, so 30
divisions (30 days) is shorter than $T$ and left out; there are {{n_hist}}
candidates. The one chosen is $h = {{history}}$ days.

| History $h$ (days) \|\| history $h$（天） | $L$ at the mode \|\| 众数处的 $L$ | Difference from the best \|\| 与最好者之差 |
|---:|---:|---:|
| {{h1_h}} | {{h1_obj}} | {{h1_diff}} |
| {{h2_h}} | {{h2_obj}} | {{h2_diff}} |
| {{h3_h}} | {{h3_obj}} | {{h3_diff}} |
| {{h4_h}} | {{h4_obj}} | {{h4_diff}} |
| {{h5_h}} | {{h5_obj}} | {{h5_diff}} |

## Step 14. Uncertainty || 第 14 步 不确定性

:::zh
**做了什么。** 在选定的尺度和 history 下，把潜变量的后验近似成以众数为中心的多元正态分布，协方差是**期望信息矩阵**的逆 $H_E^{-1}$。$H_E$ 是把计数换成拟合期望值之后的 Hessian（balance prior 的曲率在残差为零处取）。$H_E$ 用稀疏 Cholesky 分解一次，$H_E = \Pi^\top C C^\top \Pi$（$C$ 是下三角因子，$\Pi$ 是为保持稀疏而做的行列重排），之后的方差、协方差和抽样都从这个分解得到。
:::

**What it does.** At the chosen scales and history it approximates the
posterior of the latent variables by a multivariate normal distribution
centred at the mode, with covariance $H_E^{-1}$, the inverse of the **expected
information**. $H_E$ is the Hessian with the counts replaced by their fitted
expectations (and the curvature of the balance prior taken at zero residual).
It is factorised once by sparse Cholesky decomposition, $H_E = \Pi^\top C C^\top \Pi$
($C$ lower triangular, $\Pi$ a reordering that keeps it sparse), and every variance, covariance and posterior draw comes from that factor.

$$
u \mid y \ \approx\ \mathcal{N}\bigl(\hat u,\ \Sigma\bigr), \qquad \Sigma = H_E^{-1} .
$$

:::zh
**为什么用 $H_E$ 而不是 $H$。** 计数的期望值对 $g$ 不是对数线性的，在拟合得不好的地方，观测到的 Hessian 可能有负曲率的方向，它的逆会给出无意义或过大的标准差。$H_E$ 在构造上就是正定的。Cholesky 分解把一个对称正定矩阵写成下三角矩阵的乘积，解方程、算行列式、抽样都因此又快又稳；稀疏版本让几千个状态也算得动。
:::

**Why $H_E$ and not $H$.** The expected counts are not log-linear in $g$, so
where the counts are poorly fitted the observed Hessian can have directions of
negative curvature, and its inverse gives undefined or implausibly large
standard deviations. $H_E$ is positive definite by construction. The Cholesky
decomposition writes a symmetric positive-definite matrix as a product of
triangular matrices, which makes solving, determinants and draws fast and
stable; its sparse version keeps thousands of states tractable.

:::zh
**相对适应度和它的标准差。** 适应度 $d_i = (2P_{ii} - 1)e^{g_i}$，报告的是相对于主要核型（按细胞数加权）的差 $\rho_i$。它的方差用 delta 方法从 $\Sigma$ 算出；协方差在这里起作用：所有对数出生率共有的偏移在 $d_i$ 和参照 $R$ 里同样出现，在差里抵消。$\Sigma$ 的对角线就是每个潜变量的方差，开平方是标准差；完整的逆矩阵太大，只借助 Cholesky 因子分批算出需要的元素。
:::

**Relative fitness and its standard deviation.** Fitness is
$d_i = (2P_{ii} - 1)e^{g_i}$, and what is reported is its difference $\rho_i$
from the cell-weighted mean of the majors. Its variance follows from $\Sigma$ by
the delta method, and the covariances matter here: a shift common to all log
birth rates moves $d_i$ and the reference $R$ alike and cancels in the
difference. The diagonal of $\Sigma$ holds the variance of each latent
variable, its square root the SD; the full inverse is too large, so only the
needed entries are computed, in batches, from the Cholesky factor.

$$
\rho_i = d_i - R, \quad R = \sum_{m \in \mathcal{M}} w_m d_m, \quad w_m \propto y_{0m} + y_{1m}, \qquad
s_i^2 \approx d_i^2\,\Sigma_{g_i g_i} + q^\top \Sigma q - 2 d_i (\Sigma q)_{g_i},
$$

:::zh
其中向量 $q$ 在 $g_m$ 的位置上是 $w_m d_m$，其余为 0。
:::

where the vector $q$ holds $w_m d_m$ at the positions of $g_m$ and zero elsewhere.

:::zh
**校准。** $s_i$ 是在 $\hat\psi$ 下、假定模型完全正确时的标准差。在模拟中它偏小：名义 95% 区间覆盖的真值明显少于 95%，未观测核型更少。所以报告的标准差加上两个模型误差项：
:::

**Calibration.** $s_i$ assumes $\hat\psi$ and a correctly specified model. In
simulations it was too small: its nominal 95% intervals covered clearly fewer
than 95% of the true values, and fewer still for unobserved karyotypes. The
reported SD therefore adds two model-error terms:

$$
\tilde s_i^2 = s_i^2 + (\kappa\rho_i)^2 + \bigl(a\, b_0\, (1 + \mathrm{dist}(x_i, \mathcal{M}))\bigr)^2, \qquad
\kappa = {{cal_kappa}}\ (\text{observed}),\ {{cal_kappa_u}}\ (\text{unobserved}),\quad a = {{cal_floor}} .
$$

:::zh
第一项让不确定性和离参照的距离成正比；第二项是每次分裂不可消除的误差，离主要核型越远越大。因为 $\tilde s_i \ge \kappa|\rho_i|$，校准后的 95% 区间总包含 0：它描述估计的误差，不能用来检验一个核型是否不同于参照。要检验，用 $|\rho_i|/s_i$ 和在中性数据上定的阈值比较。
:::

The first term makes the uncertainty proportional to the distance from the
reference; the second is an irreducible error per division that grows with
distance from the majors. Since $\tilde s_i \ge \kappa|\rho_i|$, the calibrated
95% intervals always contain zero: they describe the error of the estimate and
cannot test whether a karyotype differs from the reference. A test uses
$|\rho_i|/s_i$ against a threshold set on neutral data.

:::zh
**例子中。** 下表是三个状态的结果：最大的主要核型、细胞最多的观测非主要核型，以及最大主要核型的一个未观测邻居。最后一列用上面的公式从 $s_i$ 重算 $\tilde s_i$，与 KARST 报告的一致。
:::

**In the example.** The table shows three states: the largest major, the
observed non-major with the most cells, and an unobserved neighbour of the
largest major. The last column recomputes $\tilde s_i$ from $s_i$ with the
formula above and agrees with KARST's value.

| State \|\| 状态 | Cells (t0, t1) \|\| 细胞数 | $\rho_i$ | $s_i$ | $\kappa$ | Distance \|\| 距离 | $\tilde s_i$ | Recomputed \|\| 重算 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Largest major \|\| 最大主要核型 | {{u_major_y}} | {{u_major_rho}} | {{u_major_s}} | {{u_major_kappa}} | {{u_major_dist}} | {{u_major_st}} | {{u_major_check}} |
| Observed non-major \|\| 观测到的非主要核型 | {{u_observed_y}} | {{u_observed_rho}} | {{u_observed_s}} | {{u_observed_kappa}} | {{u_observed_dist}} | {{u_observed_st}} | {{u_observed_check}} |
| Unobserved neighbour \|\| 未观测的邻居 | {{u_unobserved_y}} | {{u_unobserved_rho}} | {{u_unobserved_s}} | {{u_unobserved_kappa}} | {{u_unobserved_dist}} | {{u_unobserved_st}} | {{u_unobserved_check}} |

:::zh
未观测邻居的模型标准差 $s_i$ 比主要核型大，因为它的信息只来自先验和"没被看到"；校准又把它放宽了不少。
:::

The unobserved neighbour's model SD $s_i$ is larger than the major's, since
all it has is the prior and the fact that it was not seen; calibration widens
it considerably more.

## Step 15. The result, and karyotypes outside the domain || 第 15 步 结果，以及模型域外的核型

:::zh
**做了什么。** 拟合对象的 `summary` 对模型域里的每个状态给出：两个时间点的计数和期望、对数出生率、适应度、相对适应度 $\rho_i$、校准标准差 $\tilde s_i$ 和模型标准差 $s_i$。另外保存趋势系数及其协方差、设定、后验众数（可以据此重建后验）和诊断信息。`predict(fit, karyotypes)` 估计任何核型：模型域内的直接取后验；被放在一边的观测核型取模型域内观测到的非主要核型的平均水平；其他核型从趋势预测，方差是趋势的方差加 $\hat\sigma_r^2$。
:::

**What it does.** The fit's `summary` gives, for every state of the domain, its
counts and expectations at the two time points, log birth rate, fitness,
relative fitness $\rho_i$, calibrated SD $\tilde s_i$ and model SD $s_i$. The
fit also stores the trend coefficients with their covariance, the settings,
the posterior mode (from which the posterior can be rebuilt) and the
diagnostics. `predict(fit, karyotypes)` estimates any karyotype: a domain
state from its posterior; an observed karyotype set aside in Step 3 at the mean
level of the observed non-majors inside the domain; any other karyotype from
the trend, with the trend's variance plus $\hat\sigma_r^2$.

$$
\hat g(x) = z(x)^\top\hat\gamma, \qquad \mathrm{Var}\,\hat g(x) = z(x)^\top \Sigma_{\gamma\gamma}\, z(x) + \hat\sigma_r^2 .
$$

:::zh
**为什么。** 被放在一边的观测核型不按趋势预测，是因为一个被观测到的核型，适应度通常比同样距离上没被观测到的核型更接近主要核型；用观测核型的平均水平更合适。
:::

**Why.** An observed karyotype set aside is not predicted from the trend
because an observed karyotype is usually much closer in fitness to the majors
than an unobserved one at the same distance; the mean level of observed
karyotypes fits it better.

:::zh
**例子中。** 主要核型的 $\rho$ 中位数是 {{rho_major_med}}，观测到的非主要核型是 {{rho_obs_med}}，未观测的状态是 {{rho_unobs_med}}（范围 {{rho_unobs_min}} 到 {{rho_unobs_max}}）：没被看到的核型被估计得更不利。一个被放在一边的观测核型（离主要核型 {{pred_drop_dist}} 步）预测为 $\rho = {{pred_drop_rho}}$、$\tilde s = {{pred_drop_st}}$；把最大主要核型的第 {{pred_two_chr}} 号染色体各加一份、得到的从未出现过的核型（{{pred_two_dist}} 步）从趋势预测为 $\rho = {{pred_two_rho}}$、$\tilde s = {{pred_two_st}}$。
:::

**In the example.** The median $\rho$ is {{rho_major_med}} for the majors,
{{rho_obs_med}} for observed non-majors and {{rho_unobs_med}} for unobserved
states (range {{rho_unobs_min}} to {{rho_unobs_max}}): karyotypes not seen are
estimated to be less fit. An observed karyotype set aside ({{pred_drop_dist}}
steps from the majors) is predicted at $\rho = {{pred_drop_rho}}$ with
$\tilde s = {{pred_drop_st}}$. A karyotype never seen, made by adding one copy
each of chromosomes {{pred_two_chr}} to the largest major
({{pred_two_dist}} steps), is predicted from the trend at
$\rho = {{pred_two_rho}}$ with $\tilde s = {{pred_two_st}}$.

## Step 16. Optional: export in the ALFA-K format || 第 16 步 可选：导出成 ALFA-K 的格式

:::zh
**做了什么。** `as_alfak(fit)` 产生和 `alfakR::alfak()` 同名、同列、同核型集合的对象。核型集合按 ALFA-K 定义：频繁核型（所有时间点合计至少 `minobs` 个细胞），它们不含零拷贝的一步邻居，以及景观（频繁核型、它们的邻居、再加上邻居的一步邻居）。ALFA-K 有 bootstrap 重复的地方，KARST 用后验抽样代替：从 $\mathcal{N}(0, H_E^{-1})$ 联合抽样，成对镜像，并放大到校准标准差，所以每一行的均值就是预测、标准差就是 $\tilde s$，核型之间的相关来自模型。交叉验证按 ALFA-K 的折：每个频繁核型连同它的一步邻居为一折，把这一折的计数拿掉、在固定的 $\hat\psi$ 下重找众数，预测这些核型。
:::

**What it does.** `as_alfak(fit)` produces the objects of `alfakR::alfak()`,
with the same names, columns and karyotype sets. The sets follow ALFA-K: the
frequent karyotypes (at least `minobs` cells over all time points), their
one-step neighbours without nullisomy, and the landscape (the frequent
karyotypes, their neighbours and the neighbours' one-step neighbours). Where ALFA-K has bootstrap replicates, KARST
uses posterior draws: drawn jointly from $\mathcal{N}(0, H_E^{-1})$, in mirrored
pairs, widened to the calibrated SD, so that each row's mean is the prediction
and its SD is $\tilde s$, while the correlations between karyotypes come from
the model. Cross-validation uses ALFA-K's folds: each frequent karyotype with
its one-step neighbours; a fold's counts are withheld, the mode is found again
at the fixed $\hat\psi$, and its karyotypes are predicted.

:::zh
交叉验证把预测和什么比较，由 `xval_target` 决定。默认（`"model"`）是和模型用全部数据得到的适应度比较。`"own"` 则只用这个核型自己的计数来估计它的适应度：先把计数按细胞重抽一次（种子 `xval_seed`），相当于 ALFA-K 的一次 bootstrap 抽样。这是 KARST 的拟合和导出中唯一重抽细胞的地方，而且只影响交叉验证的比较对象，不影响拟合。
:::

What a held-out prediction is compared with is set by `xval_target`. The
default, `"model"`, compares it with the model's fitness from all the data.
`"own"` estimates the karyotype's fitness from its own counts only, after
resampling them once cell by cell (seed `xval_seed`), the counterpart of one
bootstrap draw of ALFA-K. This is the only place in KARST's fitting and export where cells are
resampled, and it changes only what the cross-validation compares with, not
the fit.

:::zh
**为什么。** 这样 KARST 可以直接替换 ALFA-K 接入它的下游分析（例如 benchmark 中的预报）。KARST 自己没有 bootstrap 步骤：不重抽细胞，也不重复拟合；不确定性来自一次拟合的后验。这些抽样没有在包里设定随机种子，所以重跑只在分布上一致；本例在调用前设定了 `set.seed(1)`。
:::

**Why.** KARST can then replace ALFA-K in its downstream analyses, such as the
forecasts of the benchmark. KARST itself has no bootstrap step: it resamples no
cells and refits nothing, and its uncertainty is the posterior of one fit. The
package sets no seed for these draws, so a rerun agrees only in distribution;
this example calls `set.seed(1)` first.

:::zh
**例子中。** `minobs = {{alfak_minobs}}` 时，两个时间点合计只有 {{alfak_F}} 个频繁核型，有 {{alfak_N}} 个邻居，景观共 {{alfak_K}} 个核型，每个核型 {{alfak_nboot}} 次抽样。交叉验证的 $R^2_{\mathrm{xv}} = {{alfak_r2}}$；它衡量的是把一个核型和它邻居的计数都拿掉以后，模型能多准地预测它，不是整个拟合的准确度，也不能和 ALFA-K 的同名统计量直接比较。
:::

**In the example.** With `minobs = {{alfak_minobs}}` there is only
{{alfak_F}} frequent karyotype over the two time points, with {{alfak_N}}
neighbours, and the landscape holds {{alfak_K}} karyotypes, each with
{{alfak_nboot}} draws. The cross-validation gives
$R^2_{\mathrm{xv}} = {{alfak_r2}}$. It measures how well the model predicts a
karyotype whose own counts and those of its neighbours were withheld; it is
not the accuracy of the whole fit, and it is not comparable with ALFA-K's
statistic of the same name.
