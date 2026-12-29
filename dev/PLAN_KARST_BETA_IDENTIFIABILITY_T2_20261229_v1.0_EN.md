# Joint inference in KARST from one culture sampled twice

**When is β identifiable, and which fitness conclusions survive uncertainty in β?**

2026-12-29 · v1.0 · [中文版](PLAN_KARST_BETA_IDENTIFIABILITY_T2_20261229_v1.0_ZH.md) · **Draft for approval. No study runs have started.** Thresholds, simulation sizes and budgets are proposed preregistration settings. Historical findings are separated from prospective tests.

## 1. Questions and decisions

Each fit receives two columns of karyotype counts $Y_0,Y_T$ from one culture, the copy-number vectors and the interval $T$ in days. Three questions can fail independently.

1. **Structural identifiability.** Given a graph, dynamics and landscape family, could a different β and different fitness values produce the same two exact compositions? Answer separately with fixed and unknown division scales.
2. **Practical identifiability.** At the primary setting of 220 cells per snapshot, 26 days apart, can the counts distinguish 2-fold, 4-fold or larger differences in β? Determine how available depth, interval, number of major karyotypes and neighbour support affect the answer.
3. **Utility for fitness.** When only a broad range of β remains plausible, which relative net growth rates, directions and magnitudes of one-step changes are stable? Can joint inference improve accuracy at high β while protecting low β?

**Central design.** Perform two calculations along the same β axis. First, use the count likelihood alone and reoptimize all nuisance parameters at every β to test whether the data exclude competing explanations. Second, integrate over landscapes and initial compositions at each β to construct a joint distribution. The first calculation tests identification. The second propagates uncertainty. Even if β recovery fails, deliver the defensible fitness conclusions, unresolved edges and failure conditions.

**Input contract.** No extra dates, replicate cultures, lineages, total divisions, culture ages, bottleneck records, external β measurements or future samples. Never share fitted parameters between datasets or choose β from other trajectories of the same line. Simulation replicates measure performance only. Each fit sees one pair of snapshots. Depth and interval vary across evaluation cases, while actual application uses the single available pair. No new experimental data are needed.

This study is separate from [sparse accuracy v1.3.1 §5.5](PLAN_KARST_SPARSE_ACCURACY_20261229_v1.3.1.md#L321) and [Amendment 1](PLAN_KARST_SPARSE_ACCURACY_20261229_v1.3.1_AMENDMENT_1.md). Preserve their fixed β rule, branches, partitions and scoring. Do not open historical sealed sets, access raw patient or experimental culture data, change package defaults, select a forecast engine or claim that a real biological β is known. This document covers methods research only.

## 2. Historical results that determine the controls

| Evidence | Previous finding | Required distinction |
|---|---|---|
| [Early automatic selection](../validation/sparse_joint/beta_choice/README.md#L26) | 675 two-snapshot windows from 225 simulations, 4,200 fits. 93% within a factor of 4. At truth 8e−4 over two passages Pearson r was 0.07 (default), 0.31 (auto), 0.49 (given truth) | Separate coarse rate discrimination from precise recovery. Measure edge errors alongside correlation |
| [Independent e1 check](../validation/sparse_joint/beta_choice/README.md#L114) | At truth 5e−5, ends_auto passed only 6/24 cells, d1 RMSE ratio 1.43. With 200 cells and 18–42 days between endpoints, 71–75% selected at least 4× | Test false high β calls at the default and sparse-count risk. A 6-day cadence does not imply a 6-day endpoint interval |
| [Nine-rate comparison](realdata/beta/report.md#L53) | On development e4/C2, individual E1 marginal likelihood, E2 count term at the penalized mode and E3 held-out non-majors achieved 46%, 18%, 38% within 2×. Respective e1 d1 RMSE ratios were 1.83, 1.65, 2.15. Assuming 4× and 1/4× cost 3.60 and 1.46 | Distinguish E2 from a true unpenalized profile. Separate overestimation and underestimation losses and retain all failures |
| [D3](phase0/report.md#L51) and [R6](phase3/report.md#L36) | With 200 cells, bottleneck 20,000 and 6-day recording, comparing 1× and 4× gave median count contribution −3.1 and other prior plus determinant +4.7. 70% favoured 4×. A log β prior with SD log 4 passed only 8/24 cells | Independently check integration, prior and data contributions. Component medians need not add |
| [TRJ Tables 4.11–4.12](karst_next_20261205_1433/report/REP_TRJ_Ver2_r4.md#L1245) | At 2.2e−3 with the first two samples, sign accuracy across six nonflat groups went from 25–38% to 67–85% when given truth. One-step error remained 2.23 on single-scale random landscapes | Historical summaries lack a formal paired comparison. Measure the value of knowing β separately from recoverability |
| [UA_BAL](karst_next_20261205_1433/report/REP_UA_BAL_Ver3.md#L9) and [P1](karst_next_20261205_1433/design/D_UA_P1_RESULT_r2.md#L9) | Among 577 selected large steps, freeing the starting abundance level lowered errors from 30.6% to 13.2%, but raised them from 9.4% to 13.8% nearest the default. At high β omitted states feed back | Test level, history, propagation order and graph truncation separately. Report low β separately |
| [E4 decomposition](realdata/beta/decomp/report.md#L12) | Historical confirmation gains were +0.03 for fitting alone and +0.45 nat/cell for propagation alone | Never select or certify biological β by forecast scores |

Use these numbers only to design controls and counterexamples. Preserve historical birth, net, sign and eligibility definitions. Never combine the old summaries into paired effects for this study.

## 3. Fixed dynamics, observations and targets

The local `dev` documentation snapshot is `01002cd39be860fc7d3ebca6f4fd0bfa6e18bf67`. The contents of `R/`, `src/`, `DESCRIPTION` and `NAMESPACE` agree with the Amendment 1 baseline `db9893c1fbe507201d1d0c5adc1b0d039f932b31`. Package version is 1.1.4. Recheck source, loaded library, compiler and hashes before execution.

**Dynamics.** β is the [missegregation probability per chromosome copy per division](../R/prepare-data.R#L11), one scalar shared across chromosomes, the culture and the entire interval. Form the single-daughter transition matrix by multiplying [chromosome probabilities](../src/karst_core.h#L101). Rebuild self-retention and neighbour probabilities together at every β. The [first-order propagation](../R/forward-closed-form.R#L1) and [count template](../src/sparse_joint_model.h#L83) give

$$
 b_i=\exp(g_i),\quad d_i=(2P_{ii}(\beta)-1)b_i,\quad M_{ji}=2b_iP_{ij}(\beta)\quad(i\ne j).
$$

$$
 f_j(p,b,\beta,T)=p_j e^{d_jT}+
 \sum_{i\sim j}p_iM_{ji}\frac{e^{d_iT}-e^{d_jT}}{d_i-d_j},
 \qquad q_j=f_j/\sum_k f_k .
$$

At $d_i=d_j$ use $T e^{d_jT}$ and a stable near-zero evaluation. Off-graph and multi-copy changes still count as loss. Leave the retained transitions unscaled. Normalize only when forming the sampled endpoint composition. Never multiply influx alone.

**Counts.** Let $n_0,n_T$ be the sample sizes inside the graph and $p$ the unknown initial composition. Data-only identification uses the joint log likelihood of $Y_0\sim Mult(n_0,p)$ and $Y_T\sim Mult(n_T,q)$. Verify equivalence to the unpenalized Poisson count terms after profiling the two common intensities on a fixed graph. The template’s `theta1` absorbs depth and common growth. Column totals cannot recover absolute division counts. Allow $p_j>0$ when $Y_{0j}=0$. Validate sampling noise and process drift separately.

**Graph and selection effects.** Keep [unmodified U0](../R/sparse-joint.R#L989) as a baseline with both columns used for major selection, graph construction and count-weighted centring. Build the primary study graph $D_0$ from the first column alone using the same 1% and at least 3 cells rule, original fallback and 5,000-state limit. Add legal ±1 neighbours with copies from 1 to the first-column maximum plus 1. Use the most abundant starting major as reference, breaking ties by integer-vector lexicographic order. Hold the graph, reference, centre and thresholds fixed across β and candidates. Record outside labels, cell counts and fractions at both dates. No point claim for β if either column has zero retained cells or >10% outside the graph. Retain these as support failures. Report sensitivity at 5% and 20%.

Inference conditions on the retained graph and depths. Adaptive construction changes sampling properties. Start with prespecified small graphs, then rebuild graphs in end-to-end simulations and resampling. Compare the original two-column graph, small cases with a second neighbour shell added to $D_0$, and an accurate matrix exponential on the same graph to isolate selection, omitted return flow and propagation error. A fixed-graph rank result applies only to that graph.

**Fitness definition.** Primary targets are relative $d_i$ and one-step differences $\Delta d=d_{\rm hi}-d_{\rm lo}$ per day. Also report $b_i$, $\Delta\log b$ and [generator-specific G](PLAN_KARST_SPARSE_ACCURACY_20261229_v1.3.1.md#L195). Use $d$ for continuous dynamics and the following companion check for discrete simulations. $I_A$ equals 1 only for abm_alfak and $\delta$ is the generator step. The scorer applies the same transformation separately to each $(b,\beta)$ draw and to truth. Distinguish a division advantage from a net advantage after loss.

$$
G_i=\delta^{-1}\log\{1+\delta b_i[2P_{ii}(\beta)-1-I_A\beta]\}.
$$

## 4. Which restrictions can separate the effects?

### 4.1 Directional changes and symmetric influx

Compare $m+1$ and $m-1$ for the same chromosome around a major $m$. From the same parent the current kernel gives equal single-daughter probabilities for these changes. Local linear dosage effects have opposite signs on log division rate. Common enrichment on both sides may inform β while differences may constrain dosage. Curvature, shared distance cost, unequal starts, multiple parents and net losses complicate this decomposition. Use sums and differences only for mechanistic diagnostics. They contribute no additional likelihood terms.

Centre $x_{ic}=k_{ic}-k_{rc}$ on major reference $r$. Define $Q_i=\sum_c x_{ic}^2$ and $S_i=\min_m\|k_i-k_m\|_1^{0.85}$. Subtract the reference row from all design columns. Write $g_i=a+X_i\theta+\epsilon_i$, $a=\log b_r$, $\epsilon_r=0$. Nominal contrast dimensions below assume 22 chromosomes. Recalculate rank on each graph. Reuse [components of the current design](../R/sparse-joint.R#L163) and check sensitivity to restoring the original count centre before subtraction of the reference row.

| Model | Terms beyond intercept | Nominal dimension | Purpose |
|---|---|---:|---|
| H0 | None | 0 | Flat division positive control, ineligible for selection |
| H1 | Shared $\sum_c x_{ic}$ and $Q_i$ | 2 | Severe restriction, detect spurious identification from misspecification |
| H2 | One linear coefficient per chromosome | 22 | Preferred starting model, opposite neighbours share a slope |
| H3 | H2 plus common $Q_i$ | 23 | Allow average curvature and test whether it absorbs β |
| H3s | H2 plus common $S_i$ | 23 | Replace common curvature by distance to a major |
| H4 | H2 plus 22 separate squares, without and with $S_i$ | 44 / 45 | Check structural saturation |
| R | H2 or H3 plus karyotype residuals with conditional SD 0.003, 0.01, 0.03 | Graph dependent | Restore flexibility gradually and measure prior dependence |
| U0 | Original linear, square, shell and hierarchical independent residuals | Graph dependent | Package baseline, record actual scales and history selection separately |

**Critical check.** With a single diploid major and 44 neighbours, each chromosome pair in H4 has $g_+-a=l_c+q_c,\ g_--a=-l_c+q_c$. All 44 contrasts are arbitrary and $S=Q=\sum_c x_c^2$. H4 is saturated even after removing random residuals. Collapse H3 and H3s on this graph to avoid duplicate votes. Multiple majors, copy boundaries and missing sides change actual rank. Use pivoted QR and SVD to mark aliases. Remove residuals exactly under hard constraints. Finite shrinkage changes probability weights and cannot establish a structural rank gain.

### 4.2 Division scale and residuals

Test two scale settings for every hard model. F profiles unknown $a$ with the other nuisance parameters. This is the primary analysis for β without an external scale. A fixes $b_r=1$/day as an explicit assumption. Repeat at 0.5 and 2 to detect reversals. A result passing only A is conditional on the division scale. Also profile $\lambda=\beta b_r$ and compute intervals by fixing $\lambda$ directly and reoptimizing. This product is a first-order influx scale and cannot be reported as β. The SD in R refers to $z_i$. R uses $\epsilon_i=z_i-z_r$ with independent normal $z_i$. Check the conditional mapping with free residuals and assess model-dependent information after integrating these random effects separately.

## 5. Analysis I. Can observations alone constrain β?

### 5.1 Local tests and counterexamples without sampling error

Set $u=\log_2(\beta/\beta_*)$ with $\beta_*=5\times10^{-5}$. For fixed support with $J$ karyotypes, let $L(p)$ denote log ratios relative to the reference, omitting its own row. At interior points form $F=(L(p),L(q))$. Unknowns include $J-1$ initial composition coordinates, landscape parameters, $a$ in F and $u$. Also evaluate the ideal limit of a known starting composition. For true initial zeros take logs only on positive support and check boundaries in probability coordinates with one-sided perturbations and constrained profiles. Sampling zeros do not imply structural zeros.

Let $J_\eta$ contain all nuisance columns and $j_u$ the column for $u$. Use the expected information $W$ of the two multinomials in the chosen coordinates. Whiten and project by QR/SVD.

$$
A=W^{1/2}J_\eta,\quad c=W^{1/2}j_u,\quad
I_{u\mid\eta}=\|(I-AA^+)c\|^2,\quad
\rho=\sqrt{I_{u\mid\eta}}/\|c\|.
$$

- Report design rank, $rank[A,c]-rank[A]$, $\rho$, $I_{u\mid\eta}$, singular spectrum and the compensating perturbation $-A^+c$. If $c=0$ set information to 0 and the fraction to NA. Drop initial-state unknowns only in the exact-start limit. Always include them in the count analysis. Use $1/\sqrt{I_{u\mid\eta}}$ only as a local error scale.
- Check raw and column-normalized matrices at relative tolerances 1e−8, 1e−10, 1e−12. Cross-check automatic derivatives against central differences to absolute error ≤1e−8 or relative error ≤1e−5. Recheck unstable ranks at high precision on small graphs. Label unresolved cases indeterminate. Do not claim success by numerically discarding weak columns.
- In a regular constant-rank neighbourhood, a rank increment of 1 supports local identification of β even with aliased nuisance coefficients. For every edge check orthogonality of its gradient to the full Jacobian null space. Some contrasts may be identified even when β is unresolved. At singular points first-order tests alone are inconclusive. For an increment of 0 follow null directions and re-solve at fixed alternative β values. Provide feasible equivalent parameter sets or label the result first-order confounding only.
- Three mandatory controls. (i) A all 2, B one 3 and otherwise 2, $b_A=1$, B/A from 0.01 to 0.02 over 26 days with bidirectional transitions. At β of 5e−5 and 4.9e−4 expect $\Delta d$ near +0.01954 and −0.03642/day. Reproduce the final ratio within 1e−9. (ii) Check H4 saturation on the 45-node single-major graph and compensation by relative growth as β→0. (iii) On a small graph with all $b$ fixed and a nonequilibrium start, recover β where sensitivity is nonzero. Scale both depths by 100 to check whether precision improves while mathematical rank stays unchanged.

### 5.2 Full-range profiles and finite counts

1. Compute $D(u)=2[\max_{v,\eta}\ell_{\rm count}(v,\eta)-\max_\eta\ell_{\rm count}(u,\eta)]$. Exclude balance, coefficient penalties, priors, determinants and history selection. Optimize initial composition on the closed simplex and check boundaries. Sweep β on the fixed graph with warm starts in both directions and 5 seeded cold starts. For F first search $b_i$ in [0.05,4]/day and repeat in [0.01,8]. Record bound contacts and changes in solutions. These are computational bounds. A bound-limited solution cannot establish identification.
2. For exact compositions minimize two-column KL divergence. Search for near-equivalent solutions at least one $u$ unit apart with maximum absolute composition difference ≤1e−9. Recheck independently at high precision. Trace $a$, $\beta b_r$, $\theta$, $\Delta d$ and sign changes along the path. Absence of alternatives in a bounded search does not prove global uniqueness.
3. At finite depth use 3.84 only as a conventional reference. Invert likelihood-ratio tests by simulating both multinomials under constrained fits, retaining disconnected components. Use 199 resamples in each boundary, flat and regular pilot example. On the locked calibration subset use 999 at candidate boundaries and all local minima with adaptive refinement. Separate fixed-graph calibration from coverage when rebuilding the entire graph. For weak identification and boundaries test several nuisance values along the same profile, use the more conservative critical value and verify independently in simulation. Label uncalibrated sets relative support sets. Reserve the term 95% confidence interval for calibrated cases.
4. Save leave-one-chromosome-out diagnostics, major count, number of legal mirrored pairs, both-observed and one-sided pair counts, node fractions at 0, 1, 2–4, 5–19, ≥20 counts and outside fraction. Use consistent marginalization or category aggregation for deletion diagnostics, preserving parent loss probabilities. Explain sources of information without using truth to choose a model for an input.

## 6. Analysis II. Joint inference and uncertainty propagation

### 6.1 An implementable primary model

**B0 is primary.** On the graph chosen from the first sample use $\pi_0(p\mid Y_0)=Dirichlet(Y_0+\kappa/J)$, with $\kappa=1$ and sensitivities 0.1 and 10. Add $\kappa/J$ to each coordinate. This updates a symmetric Dirichlet starting distribution once on the given graph. It introduces no β information through historical balance and retains uncertainty about starting frequencies. Use the first counts once in this conditional distribution. Never multiply by their likelihood again. Adaptive design makes inference conditional on graph selection. Label this a posterior conditional on the initial design and check full-pipeline coverage.

Let $\psi$ contain $p,a,\theta$ and active residuals. The F prior is $a\sim U(\log 0.25,\log 2)$. Widen to $[\log 0.1,\log 4]$ and test a package-like $N(0,0.05^2)$ separately. These are assumptions. Active raw coefficients in hard models have independent $N(0,0.03^2)$ priors with sensitivity SDs 0.01 and 0.10. With aliases use the pushforward of the original prior in estimable coordinates. Dropping a column must preserve the implied prior. Use the same one-step scale for H3 and H3s. State conditioning on fixed scales in the primary analysis. Separately integrate the three coefficient scales using equal prior mass. Never pick the best scale independently for each β.

The primary prior is uniform in $u\in[-4,8]$, spanning about 3.125e−6 to 0.0128. Compare $N(0,2^2)$ and $N(3,2^2)$ truncated to that range, and uniform on $[-6,9]$. Report any boundary effects. Change one assumption at a time. For finalists also cross the widest division scale with strongest and weakest coefficient priors. Downgrade claims if conclusions move substantially with prior location or support.

$$
 Z_m(u)=\int Mult(Y_T\mid n_T,q(p,b,\beta))\,
             \pi_0(p\mid Y_0)\,\pi_m(a,\theta,z)\,d\psi ,
 \qquad
 w_k=\frac{Z_m(u_k)\pi_u(u_k)\Delta u_k}
 {\sum_l Z_m(u_l)\pi_u(u_l)\Delta u_l}.
$$

$Z_m$ is the conditional data probability integrated over the nuisance parameters under model $m$. The $w_k$ are posterior masses on the β grid. Retain the full conditional distribution at each node to form the joint posterior. Use $du$ on the log grid. If a density is supplied on $d\beta$, multiply once by $\beta\log 2$. Report separate results by model. Do not weight models using package objective values.

### 6.2 Test balance assumptions separately

On identical graphs, slopes and rates compare B0, B1 (original balance structure, $\ell=0$), B2 (shared $\ell\sim N(0,3^2)$), B3 (half-normal $\ell\ge0$ with scale 1). Only non-majors directly fed by majors receive the adjustment. Following [the history candidates](../R/sparse-joint.R#L460), integrate with equal masses over $h=T$ and the values greater than $T$ among 30, 100, 300, 1000, 3000 days generated at a fixed nominal scale of 1/day. Also report $h=T$. Selecting a winning history for each β cannot substitute for integration.

$$
 \log v_j\sim N\left(\log\sum_{i\ {\rm major}}v_i M_{ji}
              \phi(d_j-d_i,h)+\ell,\;1^2\right),
 \qquad \phi(s,h)=\frac{\exp(sh)-1}{s},\quad \phi(0,h)=h .
$$

Build a normalized generative prior. Fix $v_r=1$. Independently draw other majors and unfed non-majors on the $\log v$ scale from $N(0,3^2)$ and $N(\log 10^{-5},3^2)$ respectively, then draw fed states and set $p=v/\sum v$. This is a separate test implementation. For B1–B3 use the full two-column likelihood once, integrating $h,\ell$ and latent starts. Avoid treating the [observation-derived initial prior](../R/sparse-joint.R#L175) as independent evidence. Reserve exact package replay for U0. Use B1–B3 to diagnose dependence. Never select between them and B0 by absolute evidence. Report “history-assumption driven” if β concentrates only with fixed $h$ or $\ell$.

### 6.3 Numerical methods and audit

- Start with 25 points $u=-4,-3.5,\ldots,8$. Bisect around every mode, boundary, profile crossing and sign switch down to spacing 1/32. Refine the entire grid once to check for missed peaks. Use actual trapezoid weights and log-sum-exp. Across successive refinements require median change <0.05 in $u$, 95% endpoint changes <0.10 and important edge probability changes <0.01. If >5% mass lies within half a $u$ unit of either boundary, expand the range and withhold a point conclusion.
- Use log ratios or non-centred coordinates in an isolated R/TMB template. Retain normalizing constants and transformation Jacobians. Test Laplace as a fast approximation. Save count, separate prior, curvature determinant, transformation and integration corrections at every node. Independently estimate $Z_m$ by annealed sequential Monte Carlo (SMC) from the starting prior to the endpoint likelihood with adaptive temperatures. Resample below half the particle count in effective sample size and apply invariant moves. For B1–B3 bridge the generative prior to the joint two-column likelihood. Use at least 4 independent streams per check, beginning at 1,024 particles per stream and doubling to check convergence. Preserve rare states near boundaries in particle draws.
- Use direct low-dimensional integration for two karyotypes and SMC checks for 45 nodes and sparse cases. Cover low/high β, flat/multimodal cases, counts of 0–4, alternative division scales and prior conflicts. First require reference stream discrepancies below half the preceding refinement tolerances. Against the reference allow ≤0.10 for median $u$, ≤0.20 for 95% endpoints, ≤0.02 for key sign probabilities and ≤0.25 for error in log evidence differences between main modes. If approximation fails, use validated integration in the affected class or suspend claims there. Never treat missing grid nodes, unresolved nonpositive curvature or disagreement across streams as zero mass.
- Compare unpenalized profiles, penalized modes, Laplace and reference integrals on identical inputs. Flag a narrow peak appearing only after regularization as prior sensitive. Flag peaks unique to Laplace as numerical issues. An artificial constant likelihood must recover the β prior. Unit-test continuous grid weights, half-normal constants and discrete history weights separately.

### 6.4 Integration with current KARST code

| Component | Reused and new work |
|---|---|
| Input and graph | Reuse [major and neighbourhood functions](../R/sparse-joint.R#L35). Freeze the graph before calling `sparse_division_kernel(karyotypes, beta)`. The [current R to TMB interface](../R/sparse-joint.R#L572) passes `log_self` and `edge_log_prob` as data. Declaring β in the template alone would leave these probabilities unchanged |
| Conditional fit | Compute $g=a+X\theta$ directly in an isolated research template. In hard models remove the separate per-karyotype $g$ optimization slots and their normal densities. Do not approximate 0 by tiny residual variance. Add non-centred residuals for R and preserve U0 separately. Distinguish F and A via parameter maps |
| β and derivatives | For the candidate implementation loop over $u$ in R, rebuilding the kernel and required TMB objects at each node. For S1 also implement a differentiable copy-transition function. Compare each term with the C++ kernel and outer finite differences, including derivatives of self and all outgoing probabilities. Cached probabilities cannot supply these derivatives |
| Output | A common interface runs `make_design`, `profile_counts`, `integrate_at_u`, `mix_draws`, `classify` in sequence. Keep truth inaccessible to the first four steps. The fifth reads only frozen applicability rules and that input’s diagnostics. Only the independent `score` joins truth. These are proposed internal function names |

**First implementation check.** At identical graph, $p,b,\beta$ and $T$, match normalized endpoint compositions from reference R propagation, the original template and new template within maximum absolute error 1e−9. Check density transformations from log ratios to the simplex. With reduction and integration disabled in the new template, reproduce unpenalized count terms up to the constant after eliminating common intensities. Retain first-sample zero counts with positive second-sample counts. Reordering grid nodes, seed order or exchangeable chromosome labels should leave deterministic scores unchanged.

## 7. Propagate uncertainty to individual edges

Keep $p,b,\beta$ together in every conditional draw. Recompute $P_{ii}$, $d$, $G$ and the reference centre within that draw. Centre nodes using common fixed first-column weights across methods. Difference the two endpoints before summarizing each edge. If relying on conditional covariance, include $-2Cov(d_i,d_j)$ in edge variance. For any target $X$ compute

$$
\mu=\sum_k w_k\mu_k,\qquad
V_{\rm within}=\sum_k w_k V_k,\qquad
V_{\rm between}=\sum_k w_k(\mu_k-\mu)^2,\qquad
V=V_{\rm within}+V_{\rm between}.
$$

$$
P(\Delta d>\tau\mid Y)=\sum_k w_k P(\Delta d>\tau\mid Y,u_k),\qquad
\tau\in\{0,0.005/{\rm day}\}.
$$

1. $V_{\rm within}$ includes initial abundance, coefficients, division scale and enabled history uncertainty conditional on β. $V_{\rm between}/V$ captures variation in conditional means across β and is NA if the denominator is zero. Verify total variance from joint draws. Compute equal-tail 50%, 80%, 95% intervals from the mixture and display multimodality and disconnected support. Never average interval endpoints or add package calibration variance twice.
2. Compare **P** (refit at the posterior median β), **M** (joint marginalization), **S** (conditional fits and envelope across β), **D** (fixed default) and **O** (given truth for scoring controls only). P and M share model and priors. P→M measures the contribution of propagation, D→P point selection and D→O the scope for improvement. Also mix using prior weights alone to assess the value of updating from data.
3. For each edge report posterior mean, both variance components, $P(\Delta d>0)$, $P(\Delta d>0.005)$, $P(\Delta d<-0.005)$, $P(|\Delta d|\le0.005)$, intervals, first β sign switch and support status. Issue a directional call only after model and interval validation and at ≥0.95 probability of a meaningful effect in one direction. Call near-neutral if neutral-band probability is ≥0.95. Leave other cases undecided. Also give sign probabilities without a magnitude cutoff.
4. **Distinguish two types of robustness.** First, require ≥0.95 probability in the same direction for all conditional fits across the calibrated β support set (or the entire prespecified range when unavailable) and required prior sensitivities. Second, minimize and maximize each contrast over the joint unpenalized likelihood support region, or profile and calibrate the contrast directly, and check whether its interval is wholly on one side. Label the first alone model-conditionally robust. If only the mixture passes but some β reverse the sign, label the edge β-sensitive. A numerical envelope is a sensitivity range without probability content. Deliver these distinctions even when structural identification fails.
5. Keep model uncertainty separate. Display H2, H3, H3s and R results and sign disagreements. Lock one formal model under Section 9. Never select models edge by edge on a given input or count cross-model ranges as β variance.

## 8. From counterexamples to independent validation

### 8.1 Sources and strata

Use only repository development reports, permitted existing simulation development inputs and synthetic samples generated for this study. Record missing historical inputs. Label a rebuilt design a reconstruction. Truth for new simulations is accessible only to generation and scoring. The fitting interface reads anonymous `id, karyotype, y0, yT, T` records. Mask rate and generator in filenames. Withhold true history, full graph, zero-frequency catalogue, seeds and all other snapshots. Run O separately through an isolated diagnostic interface.

| Stage | Proposed data and workload | Question |
|---|---|---|
| S0 Baseline | Four graph types, two nodes, 45 nodes with one major, union of two major neighbourhoods and a graph with one direction missing at a boundary. Separate two majors by 1 and 2 steps. Use near-neutral and asymmetric parameters | Can the package, counterexample, aliases, approximation and probability accounting be reproduced? |
| S1 Noiseless | Cross those graphs and H0–H4, R and unrestricted residuals with 4 core β values, 3 intervals and reference rates 0.5, 1, 2. Use 12 independent interior points per generable cell and add equilibrium, very rare, true-zero starts and accurate continuous dynamics | When does increasing flexibility lose local rank or admit another solution? |
| S2 Numerical pilot | 4 β × 3 truth structures (H2, H3, misspecified GRF) × 2 major structures × 2 independent seeds = 48 pairs at 26 days and 220/220 cells. Preassign 12 pairs by rotating factors for reference integration and profile calibration | Check implementation, stability and cost before selection |
| S3 Development | Central setting of 4 β × 6 truth families × 12 independent bases = 288 pairs, split equally between starting structures in each family. For 4 predetermined bases per cell, add the remaining 8 depth and interval combinations, giving 768 more pairs | Select one model and applicability conditions. Map informative and failure regions |
| S4 Independent confirmation | Initially plan 40 new bases per β × family at the central setting, giving 960 pairs. Include 10 per cell at each of two prespecified corners, 65/11 and 640/70, giving 480 more. Freeze final counts only after the Section 9 precision calculation | Test the single locked method and claims without retuning |

The 4 core β values are 5e−5, 1.1e−4, 4.9e−4, 2.2e−3. Cross depths 65, 220, 640 with intervals 11, 26, 70 days. Every input still has two columns. Other settings cannot supplement the central stratum. The 6 truth families are H2, H3, H4 with chromosome-specific curvature, GRF, local drivers and patchy interactions. The first two test correctly restricted structures. The other four measure the cost of excessive restriction. Include separate flat $b$ and flat $d$ controls. Constant $b$ need not imply constant $d$.

### 8.2 Generators and isolation experiments

**Separate three sources of error.** In S1 and S2 start with first-order expectations and multinomial sampling on the fitted graph to test correct specification. With identical parameters use a matrix exponential on that graph, then a larger graph, to isolate first-order error and omitted return flow. Main S3 and S4 data come from an independent discrete division simulation with drift and bottlenecks. Never use the fitter’s own propagation as final validation truth. Consult the existing [population](karst_next_20261205_1433/R/kn_population_task.R) and [sampling tasks](karst_next_20261205_1433/R/kn_dataset_task.R) using fresh IDs, seeds and isolated copies.

- Use an all-2 generating centre $r_0$, 22 chromosomes and 1–8 copies each. Give the centre 90% for a single major. For two majors give the centre 55% and a second karyotype with gains on two specified chromosomes 35%. Spread the remaining 10% equally over legal non-major neighbours. Draw 20,000 starting cells by multinomial sampling. The first snapshot is a separate nondestructive sample. Record intended and first-snapshot detected major counts separately.
- Generate log division contrasts around $r_0$. Draw independent linear coefficients $N(0,0.02^2)$. Balance the H3 common quadratic between −0.02 and +0.02 and draw H4 coefficients independently from $N(0,0.02^2)$. Use a zero-mean GRF with Gaussian field covariance $0.04^2\exp(-\|k-k'\|_1/2)$, subtracting its centre value. A per-chromosome random feature approximation is permissible after reporting deviations in one-step variance. For drivers add 0.08 and −0.08 on the first gain of two designated chromosomes to the same GRF. Use independent GRFs on either side of chromosome 1 exceeding 2 for patches, plus $0.04\,1(x_2>0)1(x_3<0)$. Permute designated chromosomes by base seed. Set central $b_{r_0}=1$/day. Limit final rates to [0.1,3]. Record clipping and extrapolation per case. Clipped restricted truths do not qualify as exactly matched.
- Every 0.1 day a cell divides with probability $\delta b_i$ and is replaced by two daughters. Each copy independently missegregates with probability β and equiprobable direction. The sisters receive complementary changes. Remove invalid daughters. At 200,000 cells dilute without replacement to 20,000. Batch by karyotype after checking small-system one-step means, variances, sister correlations and dilution. Record true and sampled compositions at both dates. Fit sampled counts only. Freeze streams, the order of events on coincident dates (passage before sampling) and failure logs. Never redraw extinctions or unfavourable cases.
- Add S3 stress cases based on H2, GRF × 4 core β × one/two majors × 2 independent seeds = 32 anchors. Change one factor at a time. Division scale 0.5 or 2, bottleneck 200 or 2,000, total starting neighbour mass 0 or 30% (rescale majors proportionally), depths 220/65 or 65/220, a 4-fold β increase halfway through, or a random single-chromosome ±1 call error in 0.5% of cells give 10 variants and 320 pairs. Add 4 β × 2 flat controls × 4 seeds = 32 pairs. Generate flat $d$ by $b_i=d_*/(2P_{ii}-1)$ over the valid domain and verify. Change β to 1e−2 for the 32 anchors as a separate extreme stress test. Use time-varying β and call errors for false claims only, without scoring recovery of a single true β.
- Add 4 prespecified off-grid rates, 2e−5, 7.5e−5, 2.7e−4, 9e−4, per main S3 family with 4 fresh seeds per cell, giving 96 pairs. Confirm independently with 10 fresh seeds per cell, giving 240 pairs. This tests performance away from grid nodes. Partition development and confirmation by base landscape and all descendants. All variants, depths and intervals sharing a base seed stay together.

### 8.3 Fair comparisons

| Comparison | Held fixed | Purpose |
|---|---|---|
| Package U0-D, U0-O and [current range function](../R/sparse-joint-rates.R#L67) | Original settings, D=5e−5, O=generating rate, range spanning the primary grid | Current user experience. O is an evaluation control only |
| Historical E1, E2, E3, R6 | [Nine-point grid](realdata/beta/PLAN.md#L16) or original six-point grids and history rules, individual datasets only | Replay permitted simulation development inputs. Label ports to new graphs separately and document that old E3 holds full-fit hyperparameters fixed |
| U0 versus free residuals on matched graphs | Hold β fixed. Change graph, observation layer, starting prior and reference scale in sequence, then change design | Record incremental changes so that improvements in the initial model are not credited to β |
| D/P/M/S/O within H2, H3, H3s, H4, R | Same graph, scale, scoring keys and counts | Gains from reduction, cost of estimating β and effect of integration on intervals and signs |
| F versus A, B0 versus B1–B3 | Same structure and observations | Attribute precision to division anchors, history or counts |

Complete all hard designs in S1. Check all controls and R in S2. Carry numerically qualified H2, H3 and H3s to central S3 with H4 and R as failure diagnostics. Run full sensitivity checks and historical replays on prespecified subsets first. In other strata prioritize the Section 9 locked candidate and U0. H1, H4, R, balance variants and A cannot replace F+B0 for the primary claim without an external scale. Deliver the interval approach under Section 9 even if all hard models fail.

## 9. Decisions, selection and stopping rules

### 9.1 Decision for a single pair

Apply the following rules without truth. Limit usable claims to independently validated structures and observable conditions. Simulated family, true β and actual bottleneck are scoring strata only. They are unavailable for operational classification.

| Level | Required evidence | Deliverable |
|---|---|---|
| Q0 Numerical or support failure | Outside fraction exceeds threshold, failed fit, unreliable reference integral or unexplained directional reversal in graph or propagation checks | Reason, missing mass and reproducible conditional results. Withhold a numerical β conclusion |
| Q1 Insufficient | No rank increment, separated equivalent solutions, open or bound-limited profile, or uncalibrated interval | Full profile and conditional sensitivity envelope. Report $\lambda$ separately if constrained |
| Q2 Conditional | Only A, a balance assumption or a specific strong prior succeeds, or β has broad finite support | State exact assumptions, intervals and robust edges. Withhold an unconditional point claim |
| Q3 Estimable at limited precision | F+B0 passes every condition below and lies within the validated regime | Posterior median β, 95% credible interval, count profile set, joint fitness intervals and direction probabilities |

Q3 requires a stable rank increment under F at the primary solution and every supported peak, no equivalent solution at least 1 unit of $u$ away, and a connected, closed, two-sided calibrated 95% count profile set of total width ≤2 in $u$. Require a 95% posterior interval no wider than 2, with median inside the profile set. Across required β, division, coefficient and initial prior changes, allow a maximum median shift of 0.5 in $u$ from primary and no reversal of declared directions. Report prior to posterior width ratio, boundary mass and prior-to-posterior KL. Total width 2 means a factor of 4 between endpoints. Point accuracy within a factor of 2 requires truth-based testing. Exclude Q0 first, then test Q3, then Q2 and assign remaining cases Q1. Retain the F failure flag if only A passes.

### 9.2 Preregistered population performance criteria

The following proposed tolerances must be frozen before inspecting S2 outcomes. Show every β and truth family separately. Use all inputs at 220/26 as the primary denominator. Also report the stable subset and fraction eligible by stratum.

- **β recovery.** Report median bias, median and 90th percentile absolute error for $e=\log_2(\widehat\beta/\beta_{\rm true})$, 2× and 4× success, 95% coverage and width, and false calls. Broad Q3 utility requires a Q3 fraction ≥50% per core β, ≥80% within 2× among Q3 and absolute median bias ≤0.5. Require ≥70% within 2× using medians on all inputs, counting failures as misses. At 5e−5 limit false point estimates ≥4× to ≤10%. False high calls and coarse classes use multiples of the default. Report false calls among Q3, among all inputs and the undecided fraction. Separately test crude ≥4× versus <4× discrimination, which cannot replace numerical recovery.
- **Intervals and probabilities.** Evaluate count profiles, β posteriors, $\Delta d$ and node intervals separately. Require ≥90% coverage for nominal 95% intervals in each main stratum. Investigate width and informativeness above 99%. Report 50% and 80% coverage, interval score, directional Brier score and reliability plots. Separately use 500 prior-generated fixed-graph small cases for simulation-based calibration of randomized posterior ranks for β and prespecified edges. Keep independent misspecification tests separate. Among issued directions require ≤5% reversed signs. Report errors, errors or near-neutral effects and fraction issued. Mark missing classes or insufficient support unevaluable. Claim improved intervals from M over P only if paired interval score falls and coverage passes. Report widening alone as such.
- **Fitness safety and benefit.** Apply [common one-step edge rules](PLAN_KARST_SPARSE_ACCURACY_20261229_v1.3.1.md#L210) on observed karyotypes from both dates and their legal neighbours. Count each edge at L1 distance 1 with at least one observed endpoint once. Orient larger minus smaller in integer-vector order. Compute RMSE by dataset before equally weighting bases and families. Show full key coverage, common keys and a sensitivity substituting a centred constant 0 for missing nodes in all methods. Missing directions count as misses. Compare all-input coverage to prevent gains through removing edges. Pair M against both U0-D and same-structure D.
- At 5e−5 and 1.1e−4 separately require edge RMSE ratio ≤1.03, balanced accuracy (BA) loss ≤0.02 and coverage loss ≤0.02. At 4.9e−4 and 2.2e−3 separately require RMSE ratio ≤0.95 and BA gain ≥0.03 to claim high β improvement. BA averages positive and negative recall for $|\Delta d|\ge0.005$/day. Score recovery by posterior mean sign, separately reporting abstentions and errors under probability thresholds. BA is NA if a class is absent. Use false signals and absolute errors for flat targets. Suppress ratios with zero denominator. Evaluate 0, 1–4 and ≥5 cells, one-sided neighbours and observed versus unobserved edges. If original e1 is verifiable, report the historical 18/24 cell and 1.03 rule as a compatibility check.

### 9.3 Lock, precision and failure handling

1. S3 compares H2, H3 and H3s in that order on the central setting alone. Exclude numerical, low β safety and calibration failures. Then maximize worst-rate all-input 2× recovery, minimize worst-rate edge RMSE, prefer lower actual rank and break ties by the listed order. Treat differences within 0.02 in recovery and 1% in RMSE as ties. Collapse identical designs. Select one global structure without knowing a new input’s true family. Freeze thresholds, reporting keys and failure rules before confirmation. Disclose individual family failures. They cannot justify choosing a true family for future samples.
2. If none passes, stop the broad Q3 claim and retain only prespecified conditional envelopes over β for H2, H3, R and the U0 range control. Validate robust edges and coverage only, without finding a new winner. If success is confined to ideal graphs report “identified within the model, unusable at current sampling.” If β recovery passes and fitness fails, document the cost of restriction and reject replacement of the current method.
3. Fully isolate S4 root seeds, bases and descendants from S3. Use 5,000 paired base-cluster bootstrap draws within rate and family. Provide Wilson intervals for independent proportions. Formal cross-stratum claims use preregistered simultaneous one-sided 95% bounds with Bonferroni correction over the strata and metrics in each claim. Check upper loss bounds for safety and lower bounds for benefit and success. S3 screens point estimates. S4 requires the corresponding confidence bounds to pass too. Distinguish inconclusive, failed and unsupported cases. A nonsignificant difference does not establish safety.
4. Simulate 2,000 confirmation trials using development variance, clustering and actual Q3 frequency. Target expected 95% proportion half-width ≤0.05 for primary columns pooled by β. Check ≥80% simultaneous pass probability under high β RMSE ratio 0.90, BA gain 0.06 and no low β loss. Evaluate 40, 80, 160, 320 bases per cell. If precision or budget is insufficient, narrow claims and resubmit the confirmation size before opening S4. Never add samples after inspecting S4 to reach a pass.
5. Preserve all counts and reasons through `planned → generated → eligible → converged → calibrated → reported`. Allow one identical retry for verified infrastructure failures. Use locked numerical recovery rules and preserve original records. Count failed inputs as unrecovered, unreported and uncovered in all-input tables alongside native results. Every threshold requires a numerator and denominator.

## 10. Execution order, resources and deliverables

### 10.1 Stages and responsibilities

These settings apply only after approval. AI supports design, code review and scientific interpretation. Versioned R, TMB, C++ and fixed random streams perform reproducible calculations. Narrative judgement cannot override a numerical rule.

| Stage | AI model / reasoning effort | Work and release condition |
|---|---|---|
| S0 Contract and unit tests | `gpt-6.3-astra` / high | Freeze source, graph, priors, input masking and test manifest. Check transition probabilities, Poisson equivalence, reference reparameterization and fixed-β agreement with the original template. Stop on failure |
| S1 Mathematical identification | `gpt-6.3-astra` / xhigh | Derive the projection and inspect counterexamples, boundaries and multiple solutions. Require agreement with independent differences and exact graph checks before structural claims |
| S2 Joint solver and numerical pilot | `gpt-6.3-astra` / xhigh | Complete 48 pairs and 12 reference checks before reporting precision and cost. If all hard models under F fail, document the reason and move to the conditional envelope branch |
| S3 Development, misspecification and lock | `gpt-6.3-astra` / high | Run prespecified strata. Select once, report nomination or stop, precision and budget, and a hashed independent confirmation contract. Do not read S4 results before release |
| S4 Independent validation and recomputation | `gpt-6.3-astra` / xhigh | Apply locked rules once. An independent implementation must not import the main scorer. Check denominators, intervals, decisions and every failure |
| S5 Report | `gpt-6.3-astra` / high | Separate data support, structural assumptions, prior contribution, numerical limits and applicability. Retain negative findings. Stop at the research report |

**Escalation.** Suspend affected work for unstable rank, conflict between null paths and positive claims, integration disagreement, systematic low β false signals, changed score denominators, broken data isolation or projected budget overrun. Use `gpt-6.3-astra` / max to review a minimal reproduction, cause and impact. Independent approved checks may continue. Record requested and actual model and effort, versions, reasons for changes, amendment number and rerun list. Refreeze changes affecting primary conclusions before opening fresh validation data. Reclassify exposed validation batches as development data.

### 10.2 Resource controls

- Proposed isolated code directory `dev/karst_beta_t2_20261229_v1_code/` and results directory `dev/karst_beta_t2_20261229_v1_results/`. Preserve historical scripts, package libraries and other outputs. Copy and build snapshots in temporary directories. Start with local unit tests. Submit batch jobs only with execution authorization and a verified RED environment. Scripts, logs and machine tables use English.
- In S2 compute the conditional grid once per input, then reuse records for P/M/S and changes to the β prior alone. Reintegrate or verify reweighting effective sample size for coefficient, starting and division prior changes. A graph change requires a new integral. Time a small batch first and budget median and P90 CPU hours, peak memory and storage by model × inputs × actual grid nodes × start/integration cost. Budget resampling separately. Release approved stages only and report a projected overrun immediately. No computing budget is authorized.
- If constrained, prioritize S0, S1, S2 and the central 220/26 setting. Document any reduction in exploratory sensitivities or claims. Expand S3 grids only for screened structures. Predetermine calibration IDs with at least one single-major and one two-major case per core β. For prospective Q3 cases complete individual boundary calibration or use independently validated conservative critical values. Withhold Q3 for uncalibrated cases. If resources run out, report the supported range and unresolved items without presuming success.
- Log label and graph hashes, input and output hashes, outside fraction, seeds, source and library, CPU threads, time, memory, numerical restarts, failure codes and recovery per input. Separate streams by `stage/family/base/replicate/purpose` without exposing truth-bearing paths to the fitter. Restart only missing or explicitly failed tasks from this study. Leave other jobs untouched.

### 10.3 Minimum deliverables

| Files | Required question |
|---|---|
| `manifest.tsv`, `failures.tsv`, `resources.tsv`, `decisions.md` | Which inputs, code, assumptions and calculations entered the conclusions? |
| `rank.tsv`, `null_paths.tsv`, `counterexamples.tsv` | Where do β and individual edges lose identification and what alternatives are equivalent? |
| `profiles.tsv`, `evidence_terms.tsv`, `integration_audit.tsv` | Do peaks come from data, priors, history or integration error? |
| `beta_recovery.tsv`, `beta_applicability.tsv` | What are the Q0–Q3 denominators, coverage and false signals by depth, interval, majors, visible neighbours and outside mass? |
| `node_intervals.tsv`, `edge_intervals.tsv`, `sign_switch.tsv` | Which edges are most sensitive to β, which have robust signs, and what are the mixture intervals and abstentions? |
| `paired_metrics.tsv`, `coverage.tsv`, `independent_check.tsv` | How much do reduction, β estimation and propagation each contribute? Are results reproducible? |
| `report.md`, PDF and PNG figures | One-page decisions, β–fitness likelihood contours, effective rank and information, depth-by-interval applicability, coverage and sign reliability, error decomposition |

**Final answer format.** For every observable condition report which assumptions are required, attainable β precision, how many fitness directions can be issued and the most frequent error. Explicitly state dependence on landscape structure if only correctly specified low-dimensional simulations succeed. Deliver $\beta b_r$ or individual contrasts and intervals if those alone are reliable. If everything fails, provide minimal counterexamples, ranges of indistinguishable parameters and limits of current fixed-β conclusions. Even a full pass leaves package adoption to a separate decision.

**Current stop.** Deliver the Chinese and English plans for review only. Await confirmation of scope, first stages and resources before implementation. The recommended first release is S0–S2 to establish structural feasibility, validate integration and measure actual costs.
