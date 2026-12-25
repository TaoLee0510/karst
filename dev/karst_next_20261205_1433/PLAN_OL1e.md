# O-L1e | How much large-step information the default prior suppresses, and which prior form can take it back

**DRAFT, 16 December 2026, 23:02 EST. Not approved. No step has started.** Written by the main session
(Claude, taking over from Codex after O-L1d-N11) at Tao's request. It supplements
[PLAN_Ver6](PLAN_Ver6.md) and follows [PLAN_OL1d](PLAN_OL1d.md); it replaces nothing.

Approval of this plan releases **stages 0, 1 and 2 only**. Stages 3 to 5 are written out so that the
whole path can be judged, but each needs its own release at the gate before it (section 9).

## 1. Tao's request, restated

1. The purpose of choosing a prior is to **reduce or avoid the default prior's underestimation of large
   fitness changes that really exist at one-step or few-step neighbour karyotypes**.
2. The standard is **relative**: against KARST's default prior, and against alfak. A complete,
   high-precision prediction of such events is not the goal.
3. The information bottleneck of two time points with sparse counts is accepted as a fact. The question
   is whether, under that bottleneck, **a suitable mathematical form extracts more of the little
   information there is**.
4. This document must be a very detailed plan: for every step how it is executed, how its result is
   judged and how it is checked; a model and reasoning effort per step by difficulty; and the model and
   effort of the main session that dispatches the steps.

## 2. What stays fixed

- L1 stays open. R3-D (mode search) and N8-6 (development reference) are kept as archives. P1 and the
  formal four-family comparison of O-L1d stay on hold. The N series (N2R to N11) is paused; nothing in
  this plan needs it. No N12.
- The production package is not changed. No commit, no push. Package E is untouched. L2 is not part of
  this plan (it stays deferred under Tao's seal; no L2 role is briefed).
- Development simulations only. No real data, no real-data result, no sealed confirmation input. Every
  earlier verdict stands (G-B1 FAIL, O-L1c FAIL). O-L1e is exploratory and reuses development
  simulations that earlier L1 tests already used; its intervals are not confirmation.
- Rules in force: [COMMON](briefs/COMMON.md), PLAN_Ver6 sections 3, 5, 12 and 13, [RELAY](RELAY.md),
  [RECORD_SPEC](design/RECORD_SPEC.md), the rules of
  [S8 Ver2 section 1](HANDOFF_20261214_1205_S8_codex_Ver2.md) and
  [the N11 handoff section 2](HANDOFF_20261216_2206_N11_codex_to_claude.md). In short: start check by
  every agent; every table with a `split` column only through `R/kn_split_guard.R`; every script that
  reads a population, data set, fit or forecast is audited by another agent before it is synced or
  reads anything; new files only; add-only sync; HPC work by sbatch, estimate before and sacct after;
  one Opus or Fable agent at high effort or above at a time; author is never auditor.
- Names. The new prior family is called **H** (hyperbolic). The letter E is not used for it (package E
  is the forecast package). Families A to D keep their O-L1d meaning. The gates of this plan are
  **G-L1e-1** and **G-L1e-2**.

## 3. Why this plan, in five facts

Every number below is from a report already in the study; the file is named.

1. **The three oracle tests never lowered the error at neighbours** (iso, lit1 to lit3, against the
   default; [REP_2b_Ver2 section 3](report/REP_2b_Ver2.md), [REP_OL1c](report/REP_OL1c.md)):

   | Measure | O-L1 (about 53 states, mostly neighbours) | O-L1b (about 2 states, r included) | O-L1c (r removed) |
   |---|---:|---:|---:|
   | R-large, both ends observed | −0.196 | +0.359 | +0.031 |
   | R-large, one end unobserved | +0.183 | +0.102 | +0.023 |
   | RMSE distance 0 | +30% | +29% | 0% |
   | RMSE distance 1 | +3% | +42% | +0.6% |
   | RMSE distance 2 | +1% | +34% | +0.8% |

2. **With the true start (B7b), O-L1b keeps its gain at a much lower cost**: R-large (both observed)
   +0.311; RMSE +10%, +16%, +20% at distances 0, 1, 2. A good part of O-L1b's damage therefore runs
   through the starting-abundance and history channel, not through the widening itself.
3. **The model's shape** (`src/sparse_joint_model.h`, `R/sparse-joint.R` at db9893c): g_i ~ N(trend_i,
   σ4²) with one σ4 shared by the majors and all their one-step neighbours; trend = intercept + dosage
   + curvature + one shell coefficient. A Gaussian prior shrinks in proportion. The default can
   un-shrink a large residual only by inflating the shared σ4, which loosens every other state too.
4. **Mode-based inference and non-log-concave priors do not fit together.** KARST reports the
   posterior mode with a Laplace approximation. Families B, C and D are not log-concave. N1 counted
   material competitors at fixed scales: A 0, D 1, C 3, B 25
   ([REP_OL1d_N1_tables](report/REP_OL1d_N1_tables.md)). No log-concave heavy-tailed prior has been
   tried in the plans this session may read.
5. **alfak is absent from the L1 line.** The scorer knows the methods `alfak-dev` and `alfak-main`
   and E2 fitted both builds on these populations, but every L1 report compares with KARST's default
   only.

**A caution about the candidate, stated before any work.** In the main session's reply of 22:46 the
arithmetic example for the bounded-pull prior held σ4 fixed. When σ4 is fitted, two things work
against it: the default already recovers part of a large step by inflating σ4, and a bounded-pull
prior's fitted core scale tends to be smaller, which raises its cap κ/σ. Log-concavity forces the
pull to be non-decreasing, so the cap cannot be lower than the pull at the edge of the core. Whether
family H beats the default is therefore **not** settled by the example. Stage 2 exists to settle it
on paper and on synthetic data before anything is implemented, and stage 1 measures whether there
is anything to take back at all.

## 4. Models and efforts

**Main session: Opus 5.5 · high.** It splits the work, writes every brief, dispatches every step,
checks receipts, hashes and counts, keeps `log/MAIN.md` and the ledger, writes the gate notes and
talks to Tao. It authors no design note, no code, no audit and no number check. (This session
currently runs on Fable 5.2; Tao switches it with `/model` before stage 0, or says that Fable is to
stay.)

| Tier | Used for in this plan |
|---|---|
| Fable 5.2 · high | Design notes whose errors are costly (the profile measures, the prior form); the independent mathematical review; code-and-isolation audits of every reader; review of a material anomaly; the final independent audit |
| Opus 5.5 · xhigh | The study-only TMB and R implementation of the chosen prior (stage 3) |
| Opus 5.5 · high | Review of the profile note; reading results and writing the two reports; the main session |
| Sonnet 5.5 · high | Implementation with clear requirements: the profile reader, the synthetic study, validation scripts, runners' scripts |
| Sonnet 5.5 · medium | Re-checks after a fix round; independent number checks; figures; unit tests of formulas |
| Sonnet 5.5 · low | HPC runner work: sync, sbatch, squeue, sacct, receipts; log entries |
| Haiku 5.5 · low | Local tests, static checks, hashes, disk checks, counting |
| Tao | Approvals at every stop; the `/model` switch; choices the plan leaves open |

- One Opus or Fable agent at high effort or above at a time. A Sonnet agent may run beside it when
  the two write different new files.
- If Fable 5.2 is not available, its steps run on Opus 5.5 · xhigh by an agent other than the step's
  author; the substitution is logged in the agent's log and in `log/MAIN.md`.
- Every brief names the files and sections to read and nothing else. No agent receives this plan's
  section 3 narrative beyond what its step needs, `log/MAIN.md`, `log/VIOLATIONS.md` or `cards/`.

## 5. Stage 0: takeover and freeze

| Step | What is done | Check and decision | Model · effort |
|---|---|---|---|
| 0.1 | Start check of the main session (memory index: kinds only). Takeover entry in `log/MAIN.md` with the time from `date`. Ledger rows from 468 for this plan's fixed numbers (section 10). Save this plan and its sha256 | The entry names the handoff, the plan and its hash. A start check "yes" is a stop | Main: Opus 5.5 · high |
| 0.2 | Re-verify `log/N11_20261216/p0.sha256` (1,950 entries) and `log/OL1d_20261215/production.sha256` (31 entries) with `shasum -c`; `git rev-parse HEAD` | All OK; HEAD = db9893c1. (Done once on 16 December 22:1x: 1,950/1,950, 31/31.) A mismatch is a stop | Haiku 5.5 · low |
| 0.3 | Disk check on the Mac (`df -h`). Free space was 529 MiB at 22:1x | Rule for this plan: analyses and builds run on RED; the Mac holds code, notes and mirrored summary tables under 20 MB per label. Below 300 MiB free: stop and tell Tao | Haiku 5.5 · low |
| 0.4 | Main session writes the briefs of stage 1 (`briefs/OL1E_*.md`), each with the common rules, the files to read and the output files | Each brief is checked against section 2 before dispatch | Main: Opus 5.5 · high |

## 6. Stage 1: information profile of large steps (existing fits only, no new fit)

**Question.** In which kinds of large step does the default prior under-recover, by how much, and is
that information the data hold or information the data lack? How does alfak do on the same steps?

**Inputs** (all exist; step 1.7 verifies presence without reading values): truth objects
(`nodes` with `count_t0`, `count_t1`, `multiplier`, `distance`, `fitness`, `rate`); fit records with
`prediction` on the nodes for KARST default, B7b, O-L1, O-L1+B7b, O-L1b, O-L1b+B7b, O-L1c,
O-L1c+B7b (O-L1c: iso only), alfak-dev and alfak-main. Populations: the two-time-point development
data sets of the groups iso (900: lit1 198, lit2 162, lit3 180, r1 360), chr (720) and ctx (720).
**iso at lit1 to lit3 in the oracle arm is the main reading**; r1, the default arm, chr and ctx are
shown beside and never pooled.

### 6.1 Definitions the note must make exact (the note may tighten, not loosen)

- **Edge, large edge, Δr, Δp, R-large:** exactly D1 sections 3.1 and 3.2 (`km_edge_truth`), the same
  node table and the same threshold θ.
- **Reference r:** the first most-counted state (KARST's rule). **Major:** the package rule (at least
  1% of the cells at a time point and at least 3 cells in total), recomputed from the node counts and
  cross-checked against the record's `domain` where it lists majors first.
- **Odd end:** D1b's definition (the end whose driver multiplier is not 1, where the two ends differ).
  **Far end:** the end with fewer cells in total; the unobserved end if there is one.
- **Edge type** (one label per large edge): T1 odd end is r; T2 odd end is another major; T3 odd end
  is an observed non-major; T4 odd end is unobserved; T5 a large edge with no event (background step).
- **Information class of the far end** by its cells c = `count_t0 + count_t1`: 0; 1; 2 to 4; 5 to 19;
  20 or more. Beside: seen at both time points, at the first only, at the second only.
- **Information index** (a proxy that uses no prior): for a far end seen at both time points,
  I = dt² · c0·c1 / (c0 + c1), from the Poisson variance 1/c0 + 1/c1 of the log count ratio; 0
  otherwise. Signal-to-noise z = |Δr| · sqrt(I), classes below 1, 1 to 2, 2 to 4, 4 or more. It
  ignores inflow from the major and the balance prior; the note says so.
- **Other strata, one at a time:** effect (×1.3, ×2, multiplier below 1), direction of the true step
  seen from the more-counted end, rate level, interval (11, 26, 70 days), generator, start (plain,
  B7b).
- **Stratified statistic.** A stratum is too thin for D1's five-edge rule per data set. For a stratum
  and a base landscape: R = Σ Δp Δr / Σ Δr² pooled over all large edges of that stratum in the base's
  data sets, with at least 20 edges from at least 3 data sets, else missing. A cell is the median over
  base landscapes, at least 10 of them, else "insufficient". Paired differences use the same edges in
  both variants. Intervals: 10,000 resamples of whole base landscapes with `km_cell` and new keys
  `d1|table|l1e|…`.
- **Measures per stratum and variant:** (a) recovery slope R; (b) signed step error
  Σ(Δp − Δr)·sign(Δr) / Σ|Δr| (below 0 is underestimation); (c) normalised edge error
  sqrt(Σ(Δp − Δr)² / ΣΔr²); (d) bias and RMSE of the far end's relative fitness, with the scorer's
  centring and also relative to r; (e) share of bases with R above 1; (f) share of edges with a finite
  prediction. Per data set, unstratified: D1's AUC, precision and recall of large edges, R-small, and
  RMSE at distances 0, 1, 2.
- **Fitted scales.** Where a fit record holds the fitted σ4 (and the other scales), its distribution
  per variant is tabulated. Step 1.7 reports whether the records hold it. No replay is run in stage 1.
- **alfak and missing predictions.** Three versions side by side: own support; common support (edges
  finite in every method compared); and the scorer's rule (a missing prediction is a zero step). The
  share of edges with a prediction is always shown. Selection by complete cases is named as a limit.

### 6.2 Comparisons and reading rules (fixed in the note before any read)

- **C1, against alfak.** KARST default minus alfak-dev, and minus alfak-main, per stratum, paired on
  common support. Reading: "ahead" or "behind" when the 95% interval of the paired slope difference
  excludes 0, else "tie". No gate.
- **C2, suppressed information.** A released fit against the default on the same edges: O-L1b for
  edges whose odd end it widened, O-L1 for edges whose far end it widened (membership from the
  record's oracle fields, or rebuilt with the frame functions of D2 and D1b and asserted equal to the
  stored counts). G = paired slope gain; Q = ratio of normalised edge errors.
  - **suppressed:** G median at least 0.10 with its interval above 0, and Q median at most 1.00. The
    data hold information that the default prior shrinks away. G is the ceiling a new form can reach
    in that stratum.
  - **trade-off:** G as above but Q above 1.00. The gain is bought with error. Sub-label "through the
    start" when the same comparison under B7b has Q at most 1.00.
  - **bottleneck:** G median below 0.05. No prior form helps there.
  - **unclear** otherwise; **insufficient** below the smallest numbers.
- **C3, the start.** C1 and C2 repeated on the B7b pairs.
- **Headroom:** the share of all large edges, and of Σ Δr², that lies in "suppressed" strata.
- **Primary tables:** the profile by information class alone and by edge type alone. The cross of the
  two is secondary (many cells will be insufficient).
- The thresholds 0.10, 0.05, 1.00, the classes and the smallest numbers are judgement values. They go
  into the ledger as such and are not changed after the first read.

### 6.3 Steps

| Step | What is done | Check and decision | Model · effort |
|---|---|---|---|
| 1.1 | Design note `design/D1e_PROFILE.md`: makes 6.1 and 6.2 exact (formulas, keys, seeds, smallest numbers, output schema, the reproduction targets of step 1.8) | Every definition computable from RECORD_SPEC fields; nothing reads a fit's truth-dependent field into a fit; the note lists every judgement value | Fable 5.2 · high |
| 1.2 | Independent review of the note: definitions, the pooled statistic, selection effects (observed ends are observed because they were lucky), the alfak support rule | Verdict PASS, PASS WITH CHANGES or FAIL in `log/D1e_PROFILE_A.md`. Changes go back to 1.1's author. A point that needs Tao's choice is a stop | Opus 5.5 · high |
| 1.3 | Freeze: sha256 of the note; ledger rows; the brief of 1.4 | Hash in `log/MAIN.md` before any code is written | Main: Opus 5.5 · high |
| 1.4 | Code, new files only, on the pattern of `R/kn_l1dec*.R`: `R/kn_l1e_lib.R` (pure functions: strata, pooled R, cells, reading rules), `R/kn_l1e.R` (runner: `kn_boot_guard`, sources, `kn_split_guard_start` last, `kn_run2_assert_guard` before the read loop and for every data set; `--check-only`), `R/tests/test_kn_l1e.R` (constructed records: tie of the reference, far end with 0 cells, alfak NA, both released variants), `hpc/l1e_job.sh`, `hpc/l1e_job_submit.sh` (as `hpc/l1dec_job_submit.sh`: manifests, label folder, both static checks, qos xxlarge, one task, 16G, 12 h, add-hours monitor) | The author's log holds every test's output. The reading rules are in the code before any result exists | Sonnet 5.5 · high |
| 1.5 | Code-and-isolation audit (rule 10) by another agent: guard order; no plain read of a table with `split`; development rows only; no path to real data, `doc/` or `benchmark_rc/Data`; outputs only under the label folder; statistics equal to the note; seeds from `km_seed` | PASS, PASS WITH CHANGES or FAIL in `log/L1E_A.md`. Fix round by 1.4's author; re-check by Sonnet 5.5 · medium. FAIL twice is a stop | Fable 5.2 · high |
| 1.6 | Local run of the tests on constructed records, `scripts/kn_static_check.sh` and `R/kn_split_guard_check.R` | All pass; outputs saved under `log/OL1e_<date>/`. A failure returns to 1.4 | Haiku 5.5 · low |
| 1.7 | Estimate into `log/hpc_estimates.md` (base: L1-DEC read 2,340 data sets and two variants in 1.31 CPU-hours; here ten variants and edge tables: 6 to 10 CPU-hours, three tasks, one per group). Add-only sync (`DRY=1` first, `EXPECT` list). `--check-only` job on RED | Counts equal 900, 720, 720 and the rate splits above; every KARST variant present for every planned row; alfak errors are outcomes and are counted. A missing KARST record that an earlier report counted as present is a stop. The job reports whether records hold the fitted scales | Sonnet 5.5 · low |
| 1.8 | Full run, one sbatch task per group. Inside the job, before any table is written: per fit, RMSE at distance 0 and R-large (all, obs, unobs) equal the stored measures to 1e-10; the iso lit1 to lit3 cells equal the reports (O-L1b gain 0.125881 and ratio 1.294625; O-L1c 0.023362 and 0.999997; O-L1 0.145, −0.196, +0.183) | Any reproduction failure: the job writes no table and exits 1; that is a stop for a Fable 5.2 · high review, not a retry. sacct into `log/hpc_actual.md` | Sonnet 5.5 · low |
| 1.9 | Mirror only the summary tables, `checks.txt` and `manifest.tsv` to `results_hpc/l1e/<label>/`; sha256 on both sides | Hashes equal; total under 20 MB. Row-level tables stay on RED | Sonnet 5.5 · low |
| 1.10 | Independent number check: separate code (`log/L1e_numbers_work/review.R --released`, through the guards, by sbatch) recomputes every primary cell and every reading label from the row-level table | Exact agreement to 1e-12 on cells and identical labels, in `log/L1e_numbers.md`. A difference is a stop | Sonnet 5.5 · medium |
| 1.11 | Figures, PDF and PNG: recovery slope against information class and against edge type, all methods in one panel (default, alfak-dev, alfak-main, O-L1, O-L1b), panels by start and by rate level, never by method | Every plotted value traceable to a table row | Sonnet 5.5 · medium |
| 1.12 | Report `report/REP_OL1e_profile.md`: the two primary profiles, C1 to C3, the headroom, the fitted scales, limits (reuse of development data, selection on observation, the proxy index). Then a number check of the report against the tables | The check lists every number with its file and line; zero differences | Opus 5.5 · high (report); Sonnet 5.5 · medium (check) |

**What stage 1 decides** (the main session writes it into the gate note; Tao decides at G-L1e-1):

| Outcome of the main reading | Consequence for stage 2 and later |
|---|---|
| Some stratum with 5 or more cells at the far end, or with a major as the odd end, is "suppressed" | The prior form is the limiting factor there. Stage 2 targets those strata |
| Only "trade-off" strata, and B7b removes the error | The start and history channel is the limiting factor. Stage 2 adds the `balance_level = "free"` crossing as a main arm |
| Every stratum "bottleneck" or "insufficient" | No evidence that a residual prior can help on iso. The main session recommends not to implement; Tao decides on L1 |
| KARST default "behind" alfak in a stratum | That stratum is reported first and becomes a target whatever its C2 label |

## 7. Stage 2: design analysis of the prior form (mathematics and synthetic data only; no KARST fit)

**Question.** Given how KARST estimates (mode, Laplace, one fitted scale), which residual prior form
reduces the underestimation of large residuals most, at what cost to the other states, and does the
answer survive a fitted scale?

### 7.1 Candidate forms the note must analyse

| Form | Negative log density (up to its normaliser) | Pull on a residual e | Log-concave |
|---|---|---|---|
| G, Gaussian (default) | e²/(2σ²) | e/σ², unbounded | yes |
| H-κ, hyperbolic, tail tied to the core | κ²·sqrt(1 + e²/(κσ)²) | at most κ/σ | yes |
| H-a, hyperbolic, absolute tail rate a | a·sqrt(a²σ⁴ + e²) (curvature 1/σ² at 0) | at most a | yes |
| S2, two fitted Gaussian scales by class (majors; non-majors) | as G, per class | as G, per class | yes |
| T, Student-t with 6 degrees of freedom (O-L1d's D2) | as D1d | returns to 0 | no |
| C1 of O-L1d | as D1d | drops between two scales | no |

For H the planning session derived, to be re-derived independently in the note: the normalised
density is the hyperbolic distribution, p(e) = exp(−α·sqrt(δ² + e²)) / (2δ·K₁(αδ)), with
(α, δ) = (κ/σ, κσ) for H-κ and (a, aσ²) for H-a; it is a normal scale mixture with a generalised
inverse Gaussian mixing law, and the conditional mean precision is q = α / sqrt(δ² + e²), which is
the weight the expected-information solver needs (as D1d section 1 used for A to D); the curvature
of the negative log density is αδ² / (δ² + e²)^(3/2), positive everywhere.

### 7.2 What the note must settle, and on what evidence

1. **The shrinkage profile of each form at a fixed scale:** estimate as a function of the data value
   x and the data information λ, in closed form or by a one-dimensional solve; where each form has
   more than one root (a second mode), as a region in (x, λ).
2. **The fitted scale.** With n states sharing one scale and a few large residuals, how the
   marginal-likelihood scale moves under each form, and what that does to the large residuals and to
   the others. This is the caution of section 3. The hyperprior N(log 0.01, 1.5²) and the support
   [1e-4, 0.5] are kept.
3. **The limit set by log-concavity** (the pull cannot fall, so the cap is at least the pull at the
   edge of the core), and what it implies for the largest step a log-concave form can leave unshrunk
   at a given λ.
4. **A synthetic risk study** (protocol fixed in the note before it is run; step 2.3). Sparse normal
   means with heterogeneous information: n states (50, 200, 1,000); information λ_j drawn from the
   distribution of the information index of stage 1 (a development summary table; until it exists, a
   stated grid); 0, 1, 2 or 5 large residuals of size 0.26 and 0.69 (log 1.3 and log 2) placed on
   states of each information class; the scale fitted by marginal likelihood with the Laplace
   approximation, as KARST does; the estimate is the joint mode. Outputs per form: recovery slope of
   the large residuals, RMSE of the other states, share of data sets with a second mode at the fitted
   scale (40 starts), fitted scale. Limit: 2 CPU-hours on the Mac, at most 2 R processes.
5. **The selection rule for the form that goes on** (fixed before the synthetic study is run): a form
   goes on only if, against G in the synthetic study, the recovery slope of large residuals rises by
   at least 0.10 in some information class and the RMSE of the other states does not rise by more
   than 2%, at every n; among the forms that qualify, log-concave before non-log-concave, then the
   larger gain. If no log-concave form qualifies and T or C1 does, the note says so plainly: the
   remaining route is a non-log-concave prior with a fixed multi-start search (R3-D) whose
   instability is measured, not removed; that route is Tao's decision at the gate.
6. **Constants.** At most one primary and two sensitivities per form that goes on. Proposals to be
   argued in the note: κ = 2 (sensitivities 1 and 3); a = 10 (sensitivities 5 and 20; a·log 2 is the
   prior cost in nats of a ×2 step). The effect sizes ×1.3 and ×2 are design facts of the
   simulations, not outcomes; the note marks any constant that stage 1's tables informed as
   "development-informed".
7. **How the chosen form enters the fit:** the log density subtracted once per state from the joint
   objective, no added latent variable, AD-safe expressions, no clipping of curvature; the weight q in
   the expected-information solver, rebuilds, draws and domain predictions; everything else of the
   fit unchanged (history search, restarts, convergence rule, calibration, prediction outside the
   domain). Which states get it: all domain states as the primary; "majors only" and "non-majors only"
   beside, only if stage 1 points to one class.
8. **The numerical checks before any release** (as D1d section 2): unit integral, symmetry, stable
   logs, first and second derivatives in (e, log σ) with cross terms against independent
   high-precision integration on the grid of D1d section 2; small synthetic fits (singleton, full and
   empty frame, tied reference, B7b): objective against explicit assembly, outer gradients against
   step-halved central differences (1e-4), solver against a dense inverse (1e-7 scaled), minimum
   eigenvalue with the corrected diagnostic of REP_OL1d_numerical; bit identity with the option off.
9. **The evaluation rule for a relative goal** (proposal for Tao; fixed at G-L1e-1 before any fit of
   stage 4). A form **improves on the default** when all hold on iso, lit1 to lit3, generating rate,
   paired by data set, base landscape as unit:
   - (i) the R-large gain (all edges) has a median above 0 with its 95% interval above 0;
   - (ii) the RMSE ratio to the default is at most 1.02 at each of distances 0, 1 and 2;
   - (iii) on driver-free and flat development sets, criterion N-d holds (edge RMSE relative to zero
     at distance 1 at most 1.02 times the default's; share of edges called large not above the
     default's by more than 0.01);
   - (iv) fit health N-c holds (no more failed fits; code-1 share at most 0.05 above; median time at
     most twice);
   - (v) on the 12 pilot data sets, material changes between the native solver and the wide search
     are not more frequent than for the matched default fits.
   The size of the gain is reported with its interval and is not thresholded at 0.10; the registered
   thresholds of G-B1 (0.10, 0.05) are shown beside, unchanged. Against alfak: the same paired
   measures on common support, shown beside, with the share of data sets where alfak returns a
   prediction; no gate.

### 7.3 Steps

| Step | What is done | Check and decision | Model · effort |
|---|---|---|---|
| 2.1 | Design note `design/D1e_FORM.md`, part A: items 1 to 6 of 7.2 (derivations, the log-concavity limit, the protocol and selection rule of the synthetic study, the constants) | Every formula derived in the note, none taken from this plan unchecked. May run beside step 1.4 | Fable 5.2 · high |
| 2.2 | Independent mathematical review of part A by another agent, given only the note, D1d sections 1 and 2 and the header of `src/sparse_joint_model.h` | Re-derives density, normaliser, derivatives and q; checks the selection rule for a built-in preference. Verdict in `log/D1e_FORM_A.md`. FAIL returns to 2.1 | Fable 5.2 · high |
| 2.3 | Synthetic study: `R/kn_l1e_toy.R` and its test, written to the frozen protocol; unit test of the H density and derivatives against high precision (`R/tests/test_l1e_h_density.R`); run after stage 1's information table exists | Protocol hash before the first run; seeds from SHA-256 of identity keys; CPU seconds logged; one run, no re-run with changed settings. Independent re-computation of the summary table | Sonnet 5.5 · high (code); Haiku 5.5 · low (runs); Sonnet 5.5 · medium (re-computation) |
| 2.4 | Part B of the note: the form or forms that go on by the rule of 7.2 item 5, with constants; items 7 to 9; the workload of stages 3 and 4 re-priced | The choice follows the frozen rule; a deviation is named and is Tao's decision | Fable 5.2 · high |
| 2.5 | Review of part B (the Laplace treatment, the uncertainty weight, the checks, the evaluation rule) | Verdict in `log/D1e_FORM_B_A.md` | Opus 5.5 · high |
| 2.6 | Gate note `log/G-L1e-1.md` by the main session: stage 1's reading, stage 2's choice, the evaluation rule, the estimate for stage 3. Number check of the gate note | **Stop for Tao** (section 9) | Main: Opus 5.5 · high; Sonnet 5.5 · medium (check) |

## 8. Stages 3 to 5 (not released by this plan; re-priced at each gate)

### Stage 3: study-only implementation and numerical validation (no development fit)

| Step | What is done | Check and decision | Model · effort |
|---|---|---|---|
| 3.1 | New study build `build/d2e/` on the isolated R1 build of O-L1d (d2d untouched; no production file): edits to the TMB template and the R side; option `ol1e = list(setting, labels)`, exclusive with `ol1d`; summary and probe functions as `ol1d_summary` and `ol1d_probe` | Off means bit-identical; the patch is self-contained; its sha256 recorded | Opus 5.5 · xhigh |
| 3.2 | Code-and-isolation review of the patch by another agent | Verdict in `log/D2e_A.md`; fix round; re-check Sonnet 5.5 · medium | Fable 5.2 · high |
| 3.3 | Build on RED by sbatch (as `hpc/d2d_build.sh`; a new library, never an existing one). No local library while the Mac has less than 1.5 GiB free | Job state, exit code, build record, loaded DLL hash | Sonnet 5.5 · low |
| 3.4 | Numerical validation on synthetic inputs: the checks of 7.2 item 8 | Tolerances as D1d section 2. A defect in integral, gradient or Hessian is a stop for Fable 5.2 · high review | Sonnet 5.5 · high (scripts); Haiku 5.5 · low (runs) |
| 3.5 | Off-option identity on the RED image, with and without B7b, on the IDs of D1d section 5's identity rule | Bitwise equality of fits, predictions and `as_alfak` output; errors cannot establish equality | Sonnet 5.5 · low; Sonnet 5.5 · medium (verdict) |
| 3.6 | Validation report and re-priced stage 4. **Stop for Tao** | Tao releases the pilot or not | Main: Opus 5.5 · high |

### Stage 4: pilot, reference curve and development comparison

| Step | What is done | Check and decision | Model · effort |
|---|---|---|---|
| 4.1 | Plan, preflight and freeze on D2c's sequence: task tables, manifests, identity, ledger. Audit of every new reader | As D1d section 3 and section 7 | Sonnet 5.5 · high (code); Fable 5.2 · high (audit) |
| 4.2 | Pilot on the 12 frozen pilot data sets of O-L1d: the chosen settings, both starts; then N1's wide search on the primary setting's 33 rows (the matched controls exist from N1) | Numerical health only, no scores: warnings, codes, material changes against the controls (rule (v) of 7.2 item 9). **Stop for Tao** before expansion | Sonnet 5.5 · low (runs); Opus 5.5 · high (reading) |
| 4.3 | Reference curve: Oracle A1 to A4 on W (the 4,912 fits D1d planned; about 65 CPU-hours at O-L1c's 47.5 s per fit) and the chosen form on W | A curve of gain against cost, not a pass or fail | Sonnet 5.5 · low |
| 4.4 | The chosen form on all states, per setting: 900 generating-rate plain, 900 with B7b, 540 default-rate plain (2,340 fits, about 31 CPU-hours per setting). If stage 1 pointed to the start channel: the default and the primary setting again with `balance_level = "free"` | One fit per task; estimates and sacct logged; more than 5% failed fits in an array is a stop | Sonnet 5.5 · low |
| 4.5 | Null sets for N-d: the driver-free and flat development IDs of D5 section 7.1, ordinary start, primary setting (2,160 fits, about 29 CPU-hours) | As D1d section 4 for provenance; no threshold is fitted | Sonnet 5.5 · low |
| 4.6 | Scoring with D1's measures and stage 1's strata (the same audited code), alfak-dev and alfak-main beside; the rule of 7.2 item 9; the frontier figure (gain against RMSE ratio at distances 0, 1, 2, all forms and alfak in one panel) | Independent recomputation of every deciding cell | Sonnet 5.5 · high (scoring); Sonnet 5.5 · medium (recomputation) |
| 4.7 | Solver sensitivity of the decision: a random 5% of the primary setting's fits and their controls refitted with the wide search; each criterion recomputed with the refits | Reported as the change of each criterion; a criterion that changes side is named | Sonnet 5.5 · low (runs); Opus 5.5 · high (reading) |

Provisional total for stage 4 with one primary and two sensitivities: 300 to 450 CPU-hours. It is
re-estimated from the pilot before any array.

### Stage 5: report and gate

| Step | What is done | Check and decision | Model · effort |
|---|---|---|---|
| 5.1 | Report `report/REP_OL1e.md`: the relative result against the default and against alfak, by stratum; the cost; numerical health; limits | Number check of every value | Opus 5.5 · high; Sonnet 5.5 · medium (check) |
| 5.2 | Final independent audit of the chain from records to verdict | Verdict in `log/G-L1e-2_A.md` | Fable 5.2 · high |
| 5.3 | Gate note `log/G-L1e-2.md`. **Stop for Tao**: whether the form becomes L1's candidate for stage 3 of PLAN_Ver6 (steps D5 to D8, then G-C) | Tao decides; nothing is promoted automatically | Main: Opus 5.5 · high |

## 9. Where the work stops and waits for Tao

| Stop | When | What Tao decides |
|---|---|---|
| S-0 | Now | Approve this plan (stages 0 to 2), with or without changes; the main session's model |
| S-1 | After 1.2 or 2.2, only if the review finds a definition that needs a choice | The choice |
| S-2 | After 1.7, only if planned records are missing or counts differ | How to proceed |
| **G-L1e-1** | After stage 1's report and stage 2's note are reviewed | The reading of stage 1; the form and constants; the evaluation rule of 7.2 item 9; release of stage 3 |
| S-3 | After stage 3's validation | Release of the pilot and the re-priced stage 4 |
| S-4 | After the pilot | Expansion to the arrays |
| **G-L1e-2** | After stage 5 | Whether the form goes on, and the next decision on L1 |

Standing stops at any time, with a push as RELAY section 3 says: a forbidden read or an isolation
or guard failure; a start check "yes"; a reproduction mismatch; an identity failure; an unresolved
numerical defect; more than 5% failed fits in an array; free disk below 300 MiB; a need to change
a definition frozen in a note; an estimate exceeded by more than half.

## 10. Numbers this plan fixes, and their kind of evidence (ledger rows from 468)

| Number | Value | Kind |
|---|---|---|
| Information classes of the far end | 0; 1; 2 to 4; 5 to 19; 20 or more cells | judgement |
| Smallest numbers of a stratum cell | 20 edges from 3 data sets per base; 10 bases | judgement (D1 section 6 scaled to pooled edges) |
| "suppressed", "bottleneck" | G at least 0.10 with interval above 0 and Q at most 1.00; G below 0.05 | judgement (0.10 is the level rule's size) |
| Synthetic study: selection rule | slope +0.10 in some class; RMSE of the others at most +2% | judgement (2% is N-a's tolerance) |
| Constants proposed | κ = 2 (1, 3); a = 10 (5, 20) | mathematics and design facts; to be argued in the note |
| Relative rule, no-harm limits | 1.02 at distances 0, 1, 2; N-c; N-d | PLAN_Ver6 section 8.4, unchanged |

## 11. Resources

| Stage | Where | Estimate |
|---|---|---|
| 0 | Mac | minutes |
| 1 | RED, three single tasks plus one check | 6 to 10 CPU-hours; under 20 MB mirrored |
| 2 | Mac, synthetic only | at most 2 CPU-hours |
| 3 | RED build and validation | under 5 CPU-hours (re-priced at G-L1e-1) |
| 4 | RED arrays | 300 to 450 CPU-hours (provisional; re-priced after the pilot) |

## 12. Files this plan will create

`briefs/OL1E_*.md`; `design/D1e_PROFILE.md`, `design/D1e_FORM.md`; `R/kn_l1e_lib.R`, `R/kn_l1e.R`,
`R/kn_l1e_toy.R`, `R/tests/test_kn_l1e.R`, `R/tests/test_l1e_h_density.R`; `hpc/l1e_job.sh`,
`hpc/l1e_job_submit.sh`; `log/OL1e_<date>/`, `log/D1e_PROFILE_A.md`, `log/L1E_A.md`,
`log/L1e_numbers.md`, `log/D1e_FORM_A.md`, `log/D1e_FORM_B_A.md`, `log/G-L1e-1.md`;
`results_hpc/l1e/<label>/`; `report/REP_OL1e_profile.md` and its figures. Stages 3 to 5 add
`build/d2e/`, their logs, `report/REP_OL1e.md` and `log/G-L1e-2.md`. Nothing existing is edited.
