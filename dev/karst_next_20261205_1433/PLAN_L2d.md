# L2d | Direction in the chromosome trend (gain against loss), the centre of its prior, and per-chromosome missegregation rates

Written by the planning session ("KARST prior-selection handoff from Codex", Fable 5.2 at high effort)
on 17 December 2026, 19:30 EST, on Tao's instruction of the same day. Status: **proposed**. Nothing in
it starts until Tao starts the line with `START_PROMPT_20261217_1933_L2d.md`.

STUDY = `/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433`. Paths are relative to it.
The package is `/Users/4482173/Documents/GitHub/karst`, HEAD `db9893c1fbe507201d1d0c5adc1b0d039f932b31`.

## 1. Tao's request, restated

From Tao's two messages of 17 December 2026 in the planning session:

1. In the default model, when only one direction of a chromosome's copy-number change has data, the
   value of the other direction is inferred from it. Tao: this is not reasonable. A direction without
   data should not be presupposed from the opposite direction. It matters for trajectories: a karyotype
   without data that is wrongly given a low value will hardly appear in a forecast.
2. The priors of the dosage and curvature coefficients should not have to be centred on 0. Biologically
   a chromosome loss is usually more harmful than a gain, but not always; it depends on context. This
   belongs in the prior exploration.
3. After the last days' analyses the residual prior probably has no better form left; the trend may
   have more room.
4. Missegregation: can KARST take the input rate as the mean and give each chromosome its own rate?
   Tao's prior: the rate is linear in chromosome length (two references, section 4, F8).
5. See whether this can join the plan of the O-L1e session without a break. If it can, amend that plan;
   if it cannot, open a separate line. The residual prior stays with the O-L1e session.

The planning session's answer to point 5: it cannot (section 3). This plan opens the separate line,
**L2d**.

## 2. What stays fixed

- **O-L1e goes on unchanged** in its own session under `PLAN_OL1e.md` (sha256 `fce47255…e2a7`) and
  `PLAN_OL1e_AMENDMENT_1.md` (`758b0052…dca6`). L2d changes none of its files, takes none of its
  decisions and waits for none of its gates. Every residual-prior question belongs to O-L1e. In L2d the
  residual prior is always the default Gaussian.
- The production package is not changed. No commit, no push. Package E is read, never changed.
- Development simulations only. No real data, no result on real data, no sealed confirmation input.
  L2d is exploratory and reuses development simulations that earlier tests used; its intervals are
  not confirmation. Real data are test data only (Tao, 2026-12-05).
- **What is reopened.** Tao's instruction reopens the chromosome level (L2) for two things only: the
  centre of the trend's prior and the coupling between gain and loss. The stage-3 verdicts on the forms
  L2-T and L2-S stand (both stopped). No heavier tail and no screening is developed here.
- **Author rule of PLAN_Ver5 section 8.3.** The main session writes each brief from this plan's text
  only. Notes, code and audits are written by agents that start clean (start check). No agent of this
  line is given `log/MAIN.md`, `log/VIOLATIONS.md`, `cards/`, a hand-off file or more of this plan than
  its step needs.
- Rules in force: [COMMON](briefs/COMMON.md), [RELAY](RELAY.md), [RECORD_SPEC](design/RECORD_SPEC.md).
  In short: start check by every agent; every table with a `split` column only through
  `R/kn_split_guard.R` and audited readers, header included; every script that reads a population, data
  set, fit or forecast is audited by another agent before it is synced or reads anything; new files
  only; add-only sync; HPC work by sbatch, estimate before and sacct after; author is never auditor.
- **One Opus or Fable agent at high effort or above at a time within this line.** A Sonnet agent may
  run beside it when the two write different new files. Whether L2d and O-L1e may each hold one at the
  same moment is Tao's to say; the start prompt carries his answer.
- **Two lines in one folder.** L2d writes only files of its own:

  | Kind | L2d's own file or prefix | Never written by L2d |
  |---|---|---|
  | Main log | `log/L2D_MAIN.md` | `log/MAIN.md` |
  | Ledger | `isolation/LEDGER_L2d.tsv` (rows `L2d-1` on) | `isolation/LEDGER.tsv` |
  | HPC logs | `log/L2D_hpc_estimates.md`, `log/L2D_hpc_actual.md` | `log/hpc_estimates.md`, `log/hpc_actual.md` |
  | Briefs, agent logs | `briefs/L2D_*.md`, `log/L2D_*.md`, `log/L2d_<date>/` | any `OL1E_*`, `L1E_*`, `L1e_*` file |
  | Notes, reports | `design/D2d_*.md`, `report/REP_L2d_*.md` | `design/D1e_*`, `report/REP_OL1e_*` |
  | Code | `R/kn_l2d_*.R`, `R/tests/test_kn_l2d_*.R`, `hpc/l2d_*.sh` | every existing file |
  | Results | `results_hpc/l2d/<label>/`, `results_local/l2d_*/` | `results_hpc/l1e/`, `results_local/l1e_*` |
  | Slurm job names | `kn2_l2d_*` | it never cancels or changes a job it did not submit |

  Existing code and results of O-L1e and of packages D and E are read (through the guard where the
  rule says so) and sourced, never edited. At most one heavy R process on the Mac for this line.
- **Names.** Trend forms: `U0` (default), `U1` (equal scales), `U2` (two sides), each with or without
  the suffix `+net` (net copy-number term). Weight rules of the rate: `W-uni`, `W-len`, `W-lin(r)`,
  `W-user`. Gates **G-L2d-1** and **G-L2d-2**; stop **S-1**. The letter T is not used (route T is
  O-L1e's Student-t).

## 3. Why a separate line and not an amendment to O-L1e

State of the O-L1e session, read from the last entries of `log/MAIN.md` on 17 December, 19:24 EST (the
session was idle; its last entry is of 16:37:52):

- Stage 2: the form note `design/D1e_FORM.md` r5 is frozen after review; the supplementary synthetic
  study (n = 10, 20) is closed. What is left of stage 2 is the gate note.
- Stage F (Amendment 1): steps F.1 to F.4 done. Step F.5 is **stopped at S-F2**: the reproduction item
  found all 24 forecasts different from package E's in the field `build_id` only (the hash of the
  alfakR installation's files); no forecast array was submitted. The session waits for Tao.
- Gate G-L1e-1 waits for stage F's report.

Reasons:

1. `PLAN_OL1e.md` section 2 excludes L2. Its notes, definitions, ledger rows and gate are about the
   residual prior with the trend held fixed. A trend change inside the same plan would change the base
   model of its stage 4 comparison and put two factors before one gate.
2. Its remaining steps before the gate (S-F2, the forecast arrays, scoring, report) would either be
   delayed by trend steps or delay them, because one session holds one high-effort agent at a time.
3. The author rule for L2 wants briefs written from a plan's text alone, by a main session that passes
   on no logs. A fresh session meets it; the O-L1e session carries a day of logs.
4. The rate question needs new simulated populations and a change in the generator and in the forecast
   engine. O-L1e uses existing development simulations and leaves package E untouched.
5. Nothing is lost by the separation: L2d reads the same fits and truth objects through the same
   audited readers, and at its stage 4 it can run O-L1e's stage F code under a new label.

## 4. Why this line, in facts

Each fact names its evidence. "Derived" means derived by the planning session and **unverified**: the
authors of steps 1.1 and 2.1 and their reviewers derive it again, independently.

- **F1. The trend (code).** `R/sparse-joint.R` lines 168 to 170: design `cbind(1, dx, dx^2, shell)`
  with `dx` = karyotype minus the centre (line 577: the count-weighted mean karyotype) and shell = the
  distance to the nearest major to the power 0.85. Per chromosome one dosage and one curvature
  coefficient; Gaussian priors centred on 0; one fitted scale for all dosage coefficients and one for
  all curvature coefficients, both with the log-scale prior N(log 0.01, 1.5²) (lines 594 to 596); the
  shell coefficient has prior SD 0.5.
- **F2. What that implies for gain and loss (derived).** One major at the centre, a neighbour one copy
  of chromosome c above or below it. Step of the gain neighbour: G = b + q + s; of the loss neighbour:
  L = −b + q + s (b dosage, q curvature, s shell coefficient; residuals apart). Then
  (i) the common level s of all one-step neighbours is free in practice (prior SD 0.5 against effects
  near 0.01); (ii) the average of G − L over chromosomes has prior mean 0 and no free term;
  (iii) corr(G − s, L − s) = (σq² − σb²)/(σq² + σb²): negative when the dosage scale is the larger,
  zero when the scales are equal, positive when the curvature scale is the larger. So a direction
  without data takes part of the other direction's value, with a sign and size that come from the
  two fitted scales, that is, from the other chromosomes and the hyper-prior.
- **F3. Size at the medians (simulation, O-L1e stage 1).** `report/REP_OL1e_profile.md` lines 419 and
  420: median fitted scale 0.0144 for dosage and 0.00980 for curvature (204 default fits, oracle build,
  not acting). By F2 that is a correlation of −0.37 (arithmetic of the planning session). The
  distribution over data sets was not tabulated.
- **F4. How little data there is (simulation).** Side file of O-L1e's synthetic study
  (`results_local/l1e_toy/input/`): 879,530 domain states in 2,222 data sets, 97.66% of them with no
  information; 20,586 eligible states, about 9.3 per data set (arithmetic). Against that, 44 chromosome
  coefficients per fit. Most coefficients are therefore set by the prior.
- **F5. No residual prior reaches a state without data (simulation).** Same report, lines 74, 89, 94:
  at unobserved far ends (type T4) the recovery slope is −0.00 to 0.00 for the default, −0.02 to 0.01
  for O-L1 and −0.00 to 0.00 for O-L1b.
- **F6. What L2 tested before (design note).** `design/D5_L2.md` (sha256 `e8727031…`): form L2-T, a
  bivariate Student-t on the pair (dosage, curvature) with location 0 and scale matrix
  diag(σ1², σ2²), and form L2-S, screening. Neither changed the centre or the coupling. Both stopped.
- **F7. What the simulated truth looks like (definition).** `landscape/DEFINITION.md` section 6
  (sha256 `6adcc60e…`): a chromosome event has one chromosome, one direction drawn at random (gain or
  loss) and a multiplier 1.3 or 2; the first copy in the favoured direction gives the whole effect; the
  other direction keeps the background value. A context event is the same inside one context. The
  backgrounds are random fields with no direction. Two consequences. (i) At an event chromosome the
  truth is one-sided, so what the default does at the other side can be measured on existing fits.
  (ii) No simulated landscape has a general "loss is more harmful" asymmetry, so simulations can show
  that a directional term does no harm, not that it helps.
- **F8. The missegregation rate (code and literature).** Code: the rate is one number;
  `R/forward-closed-form.R` lines 26 to 56 (`sparse_division_kernel`) turns it into edge probabilities
  that go to the model as data; `R/sparse-joint.R` line 455 uses it again for prediction. The
  generators and the forecast engine use one rate (`design/RECORD_SPEC.md` section 1: `beta_own`,
  `beta_fit`, `beta_forecast` are scalars). Literature, as the planning session read it:
  Baudoin and Cimini 2018 (doi 10.1016/j.cub.2018.04.036; abstract only, the publisher refused the
  full text) comment on Drpic et al. 2018 (doi 10.1016/j.cub.2018.03.023): in Indian muntjac cells
  chromosomes with larger kinetochores missegregate more. Klaasen and Kops 2022
  (doi 10.3390/cells11223564, read through encyclopedia.pub entry 36396): "Depending on the mode of
  error induction, chromosome missegregation frequencies were found to correlate or anti-correlate
  with their size"; up to threefold for larger chromosomes under Mps1 inhibition; up to 11-fold for
  chromosomes 1 and 2 after release from nocodazole. So unequal rates are supported; a linear law in
  length is not stated in either source.
- **F9. Cost bases (HPC records).** O-L1e's profile run 25458823: three tasks, 10.60 CPU-h, MaxRSS up
  to 9.56 GB (`log/hpc_actual.md`). A forecast: about 115 to 125 CPU-s.

## 5. Models and efforts

Main session: **Opus 5.5 at high effort**. It dispatches, checks receipts, keeps `log/L2D_MAIN.md` and
the ledger, writes the gate notes and talks to Tao. It writes no note, no code, no audit.

| Kind of step | Model · effort |
|---|---|
| Design notes (definitions, algebra, forms, protocol, rate analysis) | Fable 5.2 · high |
| Reviews of notes, code audit, reports | Opus 5.5 · high |
| Code with tests | Sonnet 5.5 · high |
| Re-checks after a fix round, independent re-computation, number checks | Sonnet 5.5 · medium |
| HPC runner (estimate, sync, check-only, submit, sacct) | Sonnet 5.5 · low |
| Running tests and local scripts, hashes | Haiku 5.5 · low |
| Choice of forms, external centre, weight rule, release of stages | Tao |

If Fable 5.2 is unavailable, its step runs on Opus 5.5 at xhigh by an agent other than the step's
reviewer; the substitution is logged.

## 6. Stage 0: start and freeze

| Step | Content | Model · effort |
|---|---|---|
| 0.1 | Start check (does the memory index in context hold a line with a finding from real data; kinds only). Check this plan's sha256 against the start prompt. First entry of `log/L2D_MAIN.md`: Tao's approval, the hash, the time from `date` | main session |
| 0.2 | `isolation/LEDGER_L2d.tsv`: one row per number of section 12, with its kind of evidence | main session |
| 0.3 | Checks: package HEAD `db9893c1`; `shasum -a 256 -c log/OL1d_20261215/production.sha256` expects 31 OK; `shasum` of `landscape/DEFINITION.md` and `design/D5_L2.md` equal to section 4; `df -h` (13 GiB free on 17 December, 19:24) | Haiku 5.5 · low |

Judged by: every check equal. A difference is a stop.

## 7. Stage 1: what the default prior does at a direction without data (existing fits only, no new fit)

Purpose: measure, on fits that exist, how often a chromosome has data on one side only, what the fit
puts at the other side, and whether that is nearer to or further from the truth than borrowing nothing.

### 7.1 Definitions the note must make exact (it may tighten, not loosen)

- **Data sets.** The two-time-point development data sets with a default KARST fit (method `karst`,
  variant `none`) in both arms: the groups `iso`, `chr`, `ctx` as O-L1e used them
  (`design/D1e_PROFILE.md` section 2) and, new here, their two background conditions (`G-w0p8`,
  `MG-J3-P4-g`) wherever development fits exist. Rate sets lit1 to lit3 are the main reading, r1 is
  beside. Development half only, through the split guard.
- **Unit.** A triple (data set, major K, chromosome c) whose two one-step neighbours, one copy above
  and one below, are both in the fitted domain with a valid truth.
- **Side status.** Informed or uninformed. Primary: the observed and unobserved definition of
  O-L1e's stage 1. Secondary: the information measure of O-L1e's information table (information above
  zero). No new definition unless both fail to apply, and then with the reason.
- **Classes of a unit.** Both sides informed; gain only; loss only; none.
- **Steps.** Fitted step = fitted value of the neighbour minus that of K; true step the same on the
  truth object; in the units of `dr` in `design/D1e_PROFILE.md`.
- **Level of a major.** The median fitted step over K's neighbours in units of class "none" (at least 5
  such neighbours, else the major is dropped and counted); the true level likewise on the truth.
- **Measures.**
  - M1, frequency: units per class and data set; the share of one-sided units among units with an
    informed side.
  - M2, coupling in the fit: over one-sided units, the slope through the origin of (fitted step at the
    uninformed side − level) on (fitted step at the informed side − level); per data set with at least
    3 such units, and pooled per base landscape. Beside it the value F2 gives from that fit's two
    scales.
  - M3, coupling in the truth: the same slope on true steps and true levels over the same units; and
    over units of class "both", gain on loss.
  - M4, error at the uninformed side: root mean square of (fitted step − true step), called A0,
    against the same for the predictor "level only", called A1; the ratio A0/A1.
  - M5, wrong-way values at the uninformed side: "wrongly low" and "wrongly high", defined with the
    large-step threshold of `design/D1e_PROFILE.md` and no new threshold; shares under A0 and A1.
  - M6, event chromosomes (`chr`, `ctx`), at the major in the founder state: (a) favoured side
    informed, other side not: the fitted step at the other side against the truth; (b) other side
    informed, favoured side not: the fitted step at the favoured side against the truth. Under A0 and
    A1.
  - M7, karyotypes that appear later: for karyotypes uninformed at the fit that reach at least 1% at
    a horizon in the target record of package E (the simulated future, not a forecast): their fitted
    step, their class, and the share that are wrongly low. If package E has an inclusion threshold of
    its own the note uses that instead and says so.
- **No refit.** A1 and every other comparison is computed from stored fit records and truth objects.

### 7.2 Reading rules (fixed in the note before any read)

- Main reading: oracle arm (generating rate), lit1 to lit3, groups pooled per base landscape; the
  median over base landscapes with a 95% bootstrap interval over base landscapes, as in O-L1e. Beside:
  the default arm, each group apart, r1.
- Outcome rows, on M4 in the main reading:

  | Row | Condition | Meaning |
  |---|---|---|
  | 1 | ratio above 1.05 and interval above 1 | the coupling hurts on these simulations; stage 2 is proposed |
  | 2 | ratio below 0.95 and interval below 1 | the coupling carries real information here; uncoupling would cost, and stage 2 would have to weigh that cost |
  | 3 | otherwise, with enough units | no material difference on average |
  | 4 | fewer than 5 base landscapes with a value, or fewer than 200 one-sided units | too little to tell |

- M5, M6 and M7 are reported beside every row. They answer Tao's point (a karyotype wrongly put low)
  whatever the average says.
- The report says which feature of the simulator drives each number (a smooth background gives a
  negative true coupling, a one-sided event none). A row describes the simulator; Tao's argument is
  about biology and is not decided by a row.

### 7.3 Steps

| Step | Content | Model · effort |
|---|---|---|
| 1.1 | Note `design/D2d_PROFILE.md`: section 7.1 made exact, F2 derived again, the tables and their columns, the checks of step 1.5, the estimate. Reads: this plan sections 4, 7; `R/sparse-joint.R` lines 163 to 172, 570 to 600; `design/D1e_PROFILE.md` sections 2 to 5; `design/RECORD_SPEC.md` sections 2 to 4, 6; `landscape/DEFINITION.md` section 6 | Fable 5.2 · high |
| 1.2 | Review of the note (own derivation of F2; are the definitions computable from the records; can a rule be met by construction). Fix round by the author; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| 1.3 | Code `R/kn_l2d_profile.R`, `R/kn_l2d_lib.R`, `hpc/l2d_profile_*.sh`, tests on synthetic fixtures (`R/tests/test_kn_l2d_profile.R`). Reads records only through the guard and the audited readers of O-L1e (`R/kn_l1e_lib_Ver3.R`, sourced, not edited). Tests run | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| 1.4 | Code audit before anything is synced: isolation, guard, definitions against the note, the no-refit rule. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| 1.5 | RED: estimate into `log/L2D_hpc_estimates.md`; add-only sync, dry run first; check-only job; full run by sbatch (label `l2d_<date>`); sacct into `log/L2D_hpc_actual.md` | Sonnet 5.5 · low |
| 1.6 | Independent re-computation of every summary number from the per-unit table, by other code | Sonnet 5.5 · medium |
| 1.7 | Report `report/REP_L2d_profile.md`: M1 to M7, the outcome row, what drives each number, limits. Number check against the tables | Opus 5.5 · high; check Sonnet 5.5 · medium |
| 1.8 | **Stop S-1**: Tao reads the report | Tao |

Checks built into step 1.5 (a failure is a stop, not a finding):

- For edges that are also in O-L1e's edge tables (`l1e_edges`, `l1e_edge_pred`, label `l1e_20261217b`),
  the true step and the fitted step agree with them to 1e-12.
- Per data set, M2's slope agrees with the value from the scales within the tolerance the note derives.
- Counts: data sets planned, kept, dropped with the reason; units per class.

## 8. Stage 2: forms for the trend (mathematics and synthetic data only; no KARST fit)

Stage 2 starts on Tao's word at S-1.

### 8.1 Forms the note must analyse

- `U0`, the default.
- `U1`, equal scales: one fitted scale for dosage and curvature coefficients together (by F2, no
  coupling one step from the centre).
- `U2`, two sides: per chromosome one coefficient for copies above a reference and one for copies
  below it, with independent priors. The note chooses and justifies the reference (the centre is
  fractional; the dominant karyotype is an alternative) and the shape beyond the first step.
- `+net`: one extra coefficient on the net copy-number change (gain +1, loss −1 per copy), prior
  N(m0, s0²), with **m0 = 0 in every development comparison**; the note proposes s0 with reasons.
- At most three forms beyond `U0` go into the synthetic study. At most two are proposed for stage 3.
- A centre m0 other than 0 ("a loss is more harmful than a gain") is **not developed on simulations**
  (F7). The note says what a value of m0 means in plain units and lists it for Tao at the gate.

### 8.2 What the note must settle, and on what evidence

1. F2 derived again for one major; then for a fractional centre and for two majors that differ at
   chromosome c: what `U0` implies at a side without data in general.
2. Redundancy: shell against the mean curvature; `+net` against the intercept and a shift of the
   centre; with one major and with several.
3. For each form: its exact design columns and prior groups; whether the present model template takes
   it through its data (design matrix, coefficient groups, a tied scale) with no change in C++
   (`src/sparse_joint_model.h`), or what change it needs; which other code rebuilds the design
   (prediction, `as_alfak`) and must follow.
4. What each form puts at a side without data, with its uncertainty.
5. The price of uncoupling when the truth is linear dosage.
6. Synthetic protocol `L2D_TOY_v1`: a Gaussian model of one major, 22 chromosomes, two sides;
   which sides are informed drawn from stage 1's M1 table; observation noise from O-L1e's information
   table; scales fitted by marginal likelihood as the model fits them. Truth regimes: R1 dosage only;
   R2 curvature only; R3 independent sides; R4 a one-sided step of the study's two sizes on R1 and on
   R3; R5 the mixture that stage 1's M3 measured on the study's landscapes; R6 a net shift, absent and
   present.
7. The selection rule, fixed before any run (the note may tighten):
   - clause 1: at R3 and at R4, error at uninformed sides at least 10% below `U0`'s;
   - clause 2: at R5, error at uninformed sides at most 2% above `U0`'s;
   - clause 3: at informed sides, ratio to `U0` at most 1.02 in every regime;
   - clause 4, for `+net`: with no shift, ratio at most 1.02 everywhere; with a shift, a gain;
   - R1 is reported as the price of uncoupling and is not a clause.
8. Replicates, Monte Carlo error, budget.

### 8.3 Steps

| Step | Content | Model · effort |
|---|---|---|
| 2.1 | Note `design/D2d_FORM.md`, part A (points 1 to 5) and part B (points 6 to 8). Reads: this plan sections 4, 8; `report/REP_L2d_profile.md`; `R/sparse-joint.R` as in 1.1; `src/sparse_joint_model.h` | Fable 5.2 · high |
| 2.2 | Review: every derivation done again independently; the rule cannot be met by construction. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| 2.3 | Code `R/kn_l2d_toy.R` with tests; protocol hash file with a second check; run (Mac, one process, or RED); independent re-computation | code Sonnet 5.5 · high; run Haiku 5.5 · low; re-computation Sonnet 5.5 · medium |
| 2.4 | Note part C, same author as 2.1: the results read by the frozen rule; proposal for stage 3 (forms, what to implement, workload) | Fable 5.2 · high |
| 2.5 | Review of part C; fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |

Judged by: the frozen rule of point 7, on primaries only. Checked by: the review's own derivations,
the re-computation, the protocol hash.

## 9. Stage M: per-chromosome missegregation rate (on paper only)

No code, no simulation, no fit. Stage M may start when no other high-effort agent of this line is
running; it needs nothing from stages 1 and 2.

| Step | Content | Model · effort |
|---|---|---|
| M.1 | Note `design/D2d_RATE.md`, points (a) to (g) below. Reads: this plan sections 4 (F8), 9; `R/forward-closed-form.R` lines 20 to 60; `src/karst_core.h` lines 95 to 120; `R/sparse-joint.R` around lines 455, 572, 1458; `design/RECORD_SPEC.md` section 1; `design/DESIGN.md` sections on the generators; `design/E1_FORECAST_MEASURES.md` on the engine; the two sources of F8 and no other literature | Fable 5.2 · high |
| M.2 | Review: the sensitivity derivation done again; every "must change" checked in code. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |

The note must settle:

- (a) What the two sources support and what they do not, in the author's own reading.
- (b) Weight rules: `W-uni` (today's), `W-len` (proportional to length), `W-lin(r)` (linear in length
  with ratio r between the longest and the shortest autosome; r = 3 as one value), `W-user` (a vector
  given by the user). Normalisation: Tao's wording is "the input rate is the mean"; the note states
  whether that is the plain mean over the 22 autosomes or a copy-weighted mean, and what each does to
  the total number of events per division.
- (c) Where the rate enters: the kernel, prediction, the export of `as_alfak`, the two generators, the
  forecast engine, the records. What each needs, as study patches; the package is not changed.
- (d) Sensitivity on paper: how a factor w on one chromosome's rate moves the fitted step of that
  chromosome's neighbours, for the study's intervals and depths, and in which regime it matters.
- (e) Interaction with the trend: a rate error is the same for gain and loss; where it goes under
  `U0`, `U1`, `U2`.
- (f) The simulation that would test it: new populations with per-chromosome rates, fits under the
  true, the uniform and a wrong rule, forecasts with a matching engine; tasks and CPU-hours.
- (g) What simulations cannot tell: which rule is true is a biological question; simulations show
  sensitivity and the harm of a wrong rule.

## 10. Stages 3 to 5 (not released by this plan; priced at G-L2d-1)

- **Stage 3.** Study-only implementation of at most two forms as plug-ins. Identity (form off equals
  the stored default fit bit for bit), gradient and Laplace checks, mode checks, a pilot.
- **Stage 4.** Development fits in both arms on stage 1's data sets; scoring with package D's measures
  and with M4 to M7 on the new fits; forecasts through O-L1e's stage F code under a new label, with the
  default residual prior and package E as the baseline.
- **Stage 5.** Report and gate G-L2d-2. Whether a trend form is combined with an outcome of O-L1e is
  asked only after both lines have passed their gates.
- **Stage M1** (rate): new populations, fits, forecasts, as M.1 (f) prices them. Only on Tao's word.

## 11. Where the work stops and waits for Tao

- **S-1**, after step 1.7: Tao reads `report/REP_L2d_profile.md` and says whether stage 2 starts.
- **G-L2d-1**, after stages 2 and M: Tao decides (i) which forms, if any, go to stage 3; (ii) whether
  an external centre m0 is wanted, and its value; (iii) the weight rule or rules and whether stage M1
  is released; (iv) the order against O-L1e's own gate.
- Standing stops: a forbidden read (reported at once, content not repeated); a guard or isolation
  failure; a start check answered yes; a hash that differs; a failed built-in check of step 1.5; a
  frozen definition that would have to change; an estimate exceeded by more than half; free disk below
  300 MiB.
- At a stop: an entry in `log/L2D_MAIN.md` (what, why, what Tao must decide), one phone push as
  `RELAY.md` section 3 says, the same in chat, then wait.

## 12. Numbers this plan fixes, and their kind of evidence

| Number | Value | Kind |
|---|---|---|
| Bands of M4's ratio | 0.95 and 1.05 | plan's choice |
| Row 4 limits | 5 base landscapes; 200 one-sided units | plan's choice |
| Neighbours of class "none" for a level | at least 5 | plan's choice |
| One-sided units for a per-data-set slope | at least 3 | plan's choice |
| Share for "appears later" (M7) | 1%, or package E's own threshold | plan's choice |
| Agreement with O-L1e's edge tables | 1e-12 | plan's choice |
| Clauses of 8.2 point 7 | 10%, 2%, 1.02 | plan's choice, after O-L1e's rule |
| Forms: into the synthetic study; to stage 3 | at most 3; at most 2 | plan's choice |
| r of `W-lin(r)` | 3 | literature (F8), one source |
| Median scales; correlation | 0.0144, 0.00980; −0.37 | simulation (F3); arithmetic |
| Share of states with no information; eligible per data set | 97.66%; 9.3 | simulation (F4) |
| Slopes at unobserved far ends | −0.02 to 0.01 | simulation (F5) |

## 13. Resources

- Stage 1: one array of a few tasks on RED. Expected 10 to 25 CPU-h, memory tier 16 GB (basis F9; more
  conditions and M7 added). The note of step 1.1 gives the estimate that is logged.
- Stage 2: the synthetic study, under 5 CPU-h (O-L1e's was about 3.7 CPU-h for 80 indices).
- Stage M: none.
- High-effort agent steps before G-L2d-1: ten (1.1, 1.2, 1.4, 1.7, 2.1, 2.2, 2.4, 2.5, M.1, M.2).
- Mac: 13 GiB free on 17 December. Mirrored summaries under 20 MB per label; analyses run on RED.

## 14. Files this plan will create

`log/L2D_MAIN.md`, `isolation/LEDGER_L2d.tsv`, `log/L2D_hpc_estimates.md`, `log/L2D_hpc_actual.md`,
`briefs/L2D_*.md`, `log/L2D_*.md`; `design/D2d_PROFILE.md`, `design/D2d_FORM.md`, `design/D2d_RATE.md`;
`R/kn_l2d_profile.R`, `R/kn_l2d_lib.R`, `R/kn_l2d_toy.R`, their tests, `hpc/l2d_*.sh`;
`results_hpc/l2d/<label>/`, `results_local/l2d_toy/`; `report/REP_L2d_profile.md`; gate note
`log/G-L2d-1.md`.
