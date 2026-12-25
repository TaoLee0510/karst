# L2d, Amendment 1 | Stage 3 (two trend forms as a cost test) and stage M1 (a missegregation rate per chromosome)

Written by agent `L2D_A1` (claude-fable-5-2, high effort) on 18 December 2026, 10:36 EST, from brief
`briefs/L2D_A1.md`. Status: **proposed**. An Opus agent reviews it. Nothing in it starts until Tao
approves this file by its sha256.

STUDY = `/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433`. Paths are relative to it.
The package is `/Users/4482173/Documents/GitHub/karst`, HEAD `db9893c1fbe507201d1d0c5adc1b0d039f932b31`.

It amends `PLAN_L2d.md` (sha256 `16103433…d2`), which is not edited. "Plan" below means that file.
It details two items of plan section 10: stage 3 and stage M1. Stage 4, stage 5 and gate G-L2d-2 of
the plan stay unreleased.

Words used below, once:

- **Trend forms** (plan section 2; `design/D2d_FORM_r5.md` part A3). `U0`: the default trend, one
  dosage and one curvature coefficient per chromosome, two fitted scales. `U1`: the same columns with
  one shared scale. `U2`: per chromosome one coefficient for copies above a reference karyotype and
  one for copies below it, with independent priors and one scale.
- **Weight rules of the rate** (plan section 2; `design/D2d_RATE_r2.md` section 2). The rate of
  chromosome c is the input rate times a weight w_c. `W-uni`: all weights 1 (today's model).
  `W-len`: proportional to chromosome length. `W-lin(r)`: linear in length, the longest autosome at r
  times the rate of the shortest. `W-user`: 22 numbers given by the user.
- **Arms.** Default arm: the fit is given the rate 5e-5. Oracle arm: the fit is given the population's
  own rate (`design/RECORD_SPEC.md` section 1).
- **RED**: the HPC `red.moffitt.org`.
- **Side, unit, informed, level, M4 to M7**: stage 1's definitions (plan section 7.1). A one-sided
  unit has data on one side only. An event neighbour is a one-step neighbour that carries a simulated
  chromosome or context event (plan F7).
- **Groups** `iso`, `chr`, `ctx`: the three groups of development data sets stage 1 used (plan
  section 7.1); `chr` holds chromosome events, `ctx` context events. `bg-G`, `bg-MG`: their two
  background conditions (`G-w0p8`, `MG-J3-P4-g`). **Rate sets**: the literature levels lit1 to lit3
  and the control rate r1.
- **ABM-Karst, ABM-alfak**: the study's two simulators (`design/DESIGN.md` 3.3).

## 1. Tao's decisions that this amendment carries out

From `log/G-L2d-1.md` section 4 (2026-12-18 10:30 EST):

| Item | Decision |
|---|---|
| (i) | Stage 3 with `U2`, `U1` beside, as a **cost test**: what uncoupling the two sides does in real KARST development fits, with the tolerance fixed before the pilot. At most two forms |
| (ii) | No external centre (m0 = 0). The net-term form `N0` does not go to stage 3 |
| (iii) | Rates per chromosome are wanted, with a `W-uni` result kept for comparison: stage M1 is wanted. Tao's earlier prior: the rate is linear in chromosome length |
| (iv) | L2d does not wait for O-L1e's gate |

Stage 4 (development fits in both arms on all of stage 1's data sets, and forecasts) is not released.
It is priced after stage 3's pilot (section 3.8).

## 2. What stays fixed

- **Everything of plan section 2.** The production package is not changed. No commit, no push. No
  real data, no result on real data, no sealed confirmation input. Development simulations only; the
  line is exploratory and its intervals are not confirmation. The residual prior is the default
  Gaussian. O-L1e's files are not written and its gates are not waited for.
- **Author rule.** The main session writes each brief from this amendment's text and the plan's text
  only. Notes, code and audits are written by agents that start clean (start check). No agent of this
  line is given `log/MAIN.md`, `log/VIOLATIONS.md`, `cards/`, a hand-off file or more of the plan and
  of this amendment than its step needs. Author is never auditor.
- **Split guard.** Every table with a `split` column is read only through `R/kn_split_guard.R` and
  audited readers, header included. Every script that reads a population, a data set, a fit or a
  forecast is audited by another agent before it is synced or reads anything.
- **New files only, add-only sync, two lines in one folder.** L2d writes only files of its own, with
  the prefixes of the plan's table in section 2. Section 8 lists the new ones. Existing code is
  sourced, never edited.
- **Names.** Forms `U0`, `U1`, `U2`; weight rules `W-uni`, `W-len`, `W-lin(r)`, `W-user`. New here:
  gates **G-L2d-2a** (after stage 3) and **G-L2d-2b** (after stage M1), stop **S-M1** (after the
  pilot of stage M1). The plan's G-L2d-2 (stage 5) keeps its name and is not released. The letter T
  names no route or stratum; "T1 to T9" are only the rate note's item numbers.
- **Models** as plan section 5. The main session is Opus 5.5 at high effort.
- **Compute rules** of `briefs/COMMON.md`: HPC work by sbatch; nothing multi-core and nothing longer
  than 15 minutes on a login node; one fit, one population, one forecast run per Slurm task; no
  throttle; `--qos=xxlarge`; one add-hours monitor in qos small for 3 days with every array;
  NODE_FAIL is never resubmitted; an estimate is logged before every submission and sacct use after.
  No CPU-hour cap and no approval of resource reports (Tao's standing rule). At most one heavy R
  process on the Mac for this line.
- **Three cautions.** They are written into every brief, note and report of both stages.
  1. No form and no weight rule is expected to win. The four outcome rows of section 3.6 are equally
     reportable; none is a failure of the stage.
  2. The simulations hold no general asymmetry between loss and gain (plan F7). They can show what a
     form costs. They cannot show that a direction helps.
  3. Which rule or form is true is a question of biology. A row describes the simulator.

## 3. Stage 3: `U2`, with `U1` beside, as study-only plug-ins and a cost test

Purpose: measure in real KARST fits what uncoupling does at a side without data, at a side with data,
and for karyotypes that appear later, against the stored default fits of the same data sets.

### 3.1 What is built

A **study copy** of the package: the package's files at HEAD `db9893c1`, plus one patch file, built
into a **separate library** on RED. The package and its installed library are never touched.
The reason: both forms need no change in C++ (form note A3.5), but package R code must follow
(form note A3.6), and that code is internal to the package.

| Form | What the patch changes (form note A3.2, A3.3, A3.6) |
|---|---|
| `U0` | Nothing. The form argument's default is `U0`. With the default, the study copy must give the stored fit bit for bit (section 3.3) |
| `U1` | The design columns are `U0`'s. Group vector: all 44 trend coefficients in group 1, the shell in group 4. The curvature scale is not free. Prediction and `as_alfak` (the export of a fit to alfak's file format) need no change |
| `U2` | Columns: per chromosome, copies above the reference and copies below it, then the shell. Reference: the dominant karyotype (largest total count; the first of tied states). Shape beyond the first step: linear. One scale for the 44 coefficients, with the prior mean of its log at log(0.01·√2). The fit record stores the form and the reference under a new name. Prediction outside the domain and the draws of `as_alfak` rebuild the design from the stored form and reference |

Choices that stand from the gate (`log/G-L2d-1.md` section 3; form note C5 items 9 and 10): one scale
in `U2`; reference and linear shape at several majors.

Scope limits, proposed here (amendment's choice):

- **Held-out folds of `as_alfak`** (form note A3.6, `R/alfak-compat.R` lines 207 to 208). The study's
  fits call the export with `xval = FALSE` (`design/D2d_RATE_r2.md` section 3.1, row K12). The patch
  stops with a clear error if folds are asked under `U1` or `U2`. The fold follower is priced with
  stage 4 if a form goes on.
- **Series templates** (`R/sparse-joint-series-methods.R`). Stage 1's data sets have two time points.
  The patch leaves the series methods at `U0` and stops if a form is asked there.
- **Open question Q7 of the form note** (does other R code address design columns by position) is
  settled by the note of step 3.1 from the code, before any code is written.

Records. A new fit is a fit record as `design/RECORD_SPEC.md` section 4 defines it, written under
`results_hpc/l2d/<label>/`, never under the stage-2 folder. Its `extra` holds the form, the reference,
`patch_sha256` and `build_sha256`. **The seed of a fit is the stored default fit's seed** (key
`fit|<dataset_id>|karst|default`, RECORD_SPEC section 1): the form goes into the fit id, not into the
seed key, so that the forms are compared on common random numbers. The note says how the runner is
given that key without an edit of the shared runner.

### 3.2 Data sets of the pilot

Frame: the data sets stage 1 kept (2,828 of 2,970 planned: `iso` 895, `chr` 669, `ctx` 658, the two
background conditions `bg-G` 293 and `bg-MG` 313; `report/REP_L2d_profile_Ver2.md` section 7), at
the rate sets lit1 to lit3 (how many of the 2,828 these are is counted in step 3.6). Development
half only. The control rate r1 is left to stage 4.
The comparator `U0` is the **stored default fit** of each data set. It is not run again, apart from
the identity check.

| Stratum | Data sets | Arms | Why |
|---|---|---|---|
| `avg` | 100 from `iso`, `chr`, `ctx`; at least 4 per base landscape of stage 1's main cell (23 bases), the rest by a seeded draw | oracle and default | the average cost (stage 1's main reading: outcome row 3, ratio 0.981 [0.957, 0.988]) |
| `evt` | up to 100 that hold at least one one-sided unit whose informed side is an event neighbour; a seeded draw spread over base landscapes if more exist; all of them if fewer | oracle | Tao's point. Stage 1 found the coupling hurt there (wrongly low 0.147 against 0.029), on 612 of 22,594 one-sided units from 11 bases. 612 / 22,594 = 2.7% (arithmetic): a random 100 data sets would hold too few such units to read |
| `bkg` | 40: 20 from `bg-G`, 20 from `bg-MG`, by a seeded draw spread over base landscapes | oracle | the cost is expected to be largest where stage 1 found the coupling informative (row 2 on background G) |
| check set | 15 of stratum `avg`: 5 per group, spread over lit1 to lit3 | both | identity, gradient, Laplace, modes, timing |

The selection reads stage 1's per-unit table and counts through the guard. It uses the class and the
status of a unit and the truth's event marks. It uses no error of any fit. The lists are written with
their sha256 before any new fit runs (step 3.6). How many data sets qualify for `evt` is not in the
report sections this amendment read; step 3.6 counts them.

**Difference from the gate note.** The gate note priced "100 data sets × 2 arms × 2 forms = 400 fits
and 30 for the identity check" (form note C4.3). This amendment adds the strata `evt` (up to 200
fits) and `bkg` (80 fits) and a mode check (180 fits). Reason: without `evt` the reading that
answers Tao's point would very likely be "too little to tell"; without `bkg` a cost test would leave
out the place where a cost is most expected. Tao may strike any of the three at approval.

### 3.3 Checks before the pilot (a failure is a stop, not a finding)

| Check | Content | Fits |
|---|---|---|
| Identity | `U0` through the study copy on the check set, both arms. The fields `status`, `convergence`, `map`, `domain`, `prediction` equal the stored default fit's with `identical()`. All 30 equal | 30 |
| Gradient | For `U1` and `U2` on the check set, both arms: the model's gradient against central finite differences, at the start and at the mode. Relative difference at most 1e-4; the note may tighten | 60 (these are pilot fits) |
| Laplace | Same 60 fits. The fit integrates the latent values out by the Laplace approximation (plan section 10 names the check). The inner optimisation converges, the inner Hessian is positive definite at the mode, the reported standard deviations are finite. The note states the exact test | the same 60 |
| Modes | Check set, oracle arm, `U0`, `U1`, `U2`, 4 extra seeded starts each, at least one of them off any line of symmetry of the form (form note C5, item 16). Read: in how many data sets an extra start ends at a lower objective than the standard start, by form. Stop for Tao if `U1` or `U2` does so in 3 or more data sets of 15 beyond `U0`'s count: the pilot would then compare the luck of the optimiser, not the forms | 180 |
| Unit tests | On synthetic fixtures: columns and groups of each form; the rebuild of a fit keeps the columns' order; prediction and `as_alfak` under `U2` agree with a direct computation; the refusals of section 3.1. If the note finds that the identity of form note A3.3 (`U1` and `U2` are one model on the first shell of one major at the centre) can be tested in the package's model, it is a test | none |

### 3.4 Timing before any array is priced

This line's texts hold no cost per KARST fit (`log/G-L2d-1.md` section 2). A fit record holds
`seconds`, `peak_memory` and `memory_tier` (RECORD_SPEC section 4). So:

1. Step 3.7 reads these three fields from the stored default fits of all pilot rows, through the
   guard. No new fit is needed for `U0`'s cost.
2. The 30 identity fits show whether today's nodes give the same times as the stored ones.
3. The 60 fits of the gradient check give the cost of `U1` and `U2` against `U0` on the same rows.
4. From these the estimate of the mode check and of the pilot is written into
   `log/L2D_hpc_estimates.md` (tasks, memory tier, wall time, CPU-h) before either array is
   submitted. The assumption of section 6 is then replaced.

### 3.5 Measures

All on the pilot's units, as stage 1 defined them (unit, side status, class, step, level, the
large-step threshold, "wrongly low"), in the revision of stage 1's profile note that the run
`l2d_20261217b` used. Status and class of a unit come from the data, so they are the same under every
form. A unit that has no value under one form is dropped under all forms and counted.

- **E(F, set)**: root mean square of (fitted step under form F minus true step) over a set of sides.
- **Cu(F)** = E(F) / E(`U0`) over the uninformed sides of one-sided units. This is the cost of
  uncoupling where there is no data. A value above 1 is a cost.
- **Ci(F)** = E(F) / E(`U0`) over the informed sides of all units with an informed side. New
  definition here; the note makes it exact.
- **M4** per form (error at the uninformed side against the predictor "level only" of the same fit),
  **M5** (wrong-way values at the uninformed side), **M6** (event chromosomes at the founder), **M7**
  (karyotypes without data at the fit that reach at least 1% later: the share that are wrongly low),
  each on the new fits and on the stored `U0` fits of the same rows.
- **Fit health**: share of fits with status `error`, convergence codes, and the fitted scales, by
  form.
- **Package D's measures** (the study's landscape scores, `design/D1_MEASURES.md`; not read by this
  amendment's author): the note names those it computes on the pilot's fits. In stage 3 they are read
  beside. Plan section 10 makes them primaries in stage 4 only.

### 3.6 Reading rule and tolerance of the cost test (fixed by Tao's approval of this file)

The note of step 3.1 may tighten this rule, never loosen it. The rule's hash is written into the
protocol hash file before the pilot array is submitted (step 3.6).

**Main reading:** stratum `avg`, oracle arm, lit1 to lit3, groups pooled per base landscape; the
median over base landscapes of the per-base ratio, with a 95% bootstrap interval [lo, hi] over base
landscapes, as in stage 1.

**Tolerances** (amendment's choices): 1.05 for Cu, the band stage 1 used for "material" (plan 7.2);
1.02 for Ci, the bound the plan set for informed sides (plan 8.2, clause 3); 0.95 for a gain.

The rows are for `U2`. The same table is filled for `U1` and reported beside. Row `open` is tested
first.

| Row | Condition | Sentence the report uses |
|---|---|---|
| `open` | fewer than 10 base landscapes with a value; or fewer than 200 one-sided units; or more than 5% of the form's fits in the main cell ended in error; or none of the three rows below holds | "Too little to tell. The pilot does not fix the cost of `U2` within the tolerance." |
| `cost` | Cu: median above 1.05 and lo above 1. Or Ci: median above 1.02 and lo above 1 | "`U2` costs. On these simulations uncoupling has a material price at [sides without data / sides with data]." |
| `help` | Cu: median below 0.95 and hi below 1. And Ci: hi at most 1.02 | "`U2` helps on these simulations. The simulator holds no general direction, so this is a property of its landscapes." |
| `none` | Cu: lo at least 0.95 and hi at most 1.05. And Ci: hi at most 1.02 | "No material difference. On accuracy `U0` stays. `U2` is within the tolerance: it could be taken for another reason at no measured cost." |

The three lower rows exclude each other (arithmetic of the conditions). No row decides the form.
Whether `U2` is wanted for the biological reason is Tao's, at the gate.

**Read beside every row**, each with the same median and interval, each with its own count:

- Tao's point, on stratum `evt`: the share wrongly low at the uninformed side under `U2`, `U1` and
  `U0`, and the paired difference to `U0`. Words: lower, higher, no difference shown. "Too little" if
  fewer than 100 such units or fewer than 5 base landscapes; flagged below 10 base landscapes.
- M7: the share wrongly low among karyotypes that appear later, by form. Stage 1 found the coupled
  fit wrongly low less often than its level (0.094 against 0.155), so this is where uncoupling may
  cost what Tao cares about.
- M6; Cu on stratum `bkg`; the default arm; each group apart; fit health; the fitted scales; package
  D's measures.
- What drives each number in the simulator (a smooth background, a one-sided event), as stage 1's
  report did.

### 3.7 Steps

| Step | Content | Model · effort |
|---|---|---|
| 3.1 | Note `design/D2d_PLUGIN.md`: the patch made exact (every row of form note A3.6; Q7), the fit ids and the seed key, the record fields, the checks of section 3.3 with their tolerances, the selection rule of section 3.2, the measures and the reading rule of sections 3.5 and 3.6, the tables and their columns, the timing plan. Reads: this amendment sections 2 and 3; `design/D2d_FORM_r5.md` part A3; `R/sparse-joint.R` and `R/alfak-compat.R` at the lines A3.6 names; `src/sparse_joint_model.h`; `design/RECORD_SPEC.md` sections 1 to 5; stage 1's profile note; the runner's plug-in interface (`R/kn_run2_lib.R`, `R/kn_e2_fit.R`); for the mechanics of a study build and of the checks only, the earlier trend stage's code by name (`R/kn_d5_plugins.R`, `R/kn_d5_identity.R`, `R/kn_d5_modes.R`, `hpc/d5_build.sh`), never a result | Fable 5.2 · high |
| 3.2 | Review: every "must follow" checked in code; can the identity hold bit for bit; can a row of 3.6 be met by construction; does the selection see any fit's error. Fix round by the author; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| 3.3 | Code: `R/kn_l2d_form.patch`; `R/kn_l2d_form_plugins.R`; `R/kn_l2d_form_checks.R`; `R/kn_l2d_pilot_select.R`; `R/kn_l2d_pilot_score.R` (sources stage 1's library, not edited); `hpc/l2d_form_*.sh`; tests `R/tests/test_kn_l2d_form.R`. Tests run | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| 3.4 | Code audit before anything is synced: the patch against the note; the default stays `U0`; no package file changed; isolation and guard; the measures against the note. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| 3.5 | RED: add-only sync, dry run first; build of the study copy into its own library by sbatch; sha256 of the patch, of the copied files against HEAD, of the library | Sonnet 5.5 · low |
| 3.6 | Selection lists by sbatch; counts per stratum; protocol hash file (this amendment, the note, the lists, the code) with a second check | Sonnet 5.5 · low; second check Haiku 5.5 · low |
| 3.7 | Identity (30 fits) and the read of stored fit times; gradient and Laplace (60 fits) | Sonnet 5.5 · low |
| 3.8 | Estimate into `log/L2D_hpc_estimates.md`; mode check (180 fits); sacct into `log/L2D_hpc_actual.md` | Sonnet 5.5 · low |
| 3.9 | Main session reads the checks of 3.3. All pass: go on. One fails: stop for Tao | main session |
| 3.10 | Pilot arrays (label `l2d_s3_<date>`), one fit per task; add-hours monitor; missing rows rerun at the next memory tier; sacct | Sonnet 5.5 · low |
| 3.11 | Scoring by sbatch. Independent re-computation of every summary number from the per-unit table, by other code | Sonnet 5.5 · low; re-computation Sonnet 5.5 · medium |
| 3.12 | Report `report/REP_L2d_stage3.md`: checks, counts, the row for `U2` and for `U1`, everything "beside", what drives each number, limits, and the price of stage 4 from the measured cost per fit. Number check against the tables | Opus 5.5 · high; check Sonnet 5.5 · medium |
| 3.13 | **Gate G-L2d-2a**: Tao reads the report and the gate note `log/G-L2d-2a.md` | Tao |

Judged by: the frozen rule of 3.6, on the main reading only. Checked by: the review, the audit, the
identity, the re-computation, the protocol hash.

### 3.8 Gate G-L2d-2a

Tao decides: (a) whether stage 4 starts, with `U2`, with `U1`, with both, or not at all; (b) on row
`open`, whether a larger pilot runs first; (c) the price of stage 4, which the report gives from the
measured cost per fit: stage 1's data sets × arms × forms, the fold follower of `as_alfak` if wanted,
and the forecasts.

## 4. Stage M1: a missegregation rate per chromosome, with `W-uni` kept for comparison

Basis: `design/D2d_RATE_r2.md` sections 3 and 6. The trend is the default `U0` in every fit of stage
M1. Form and rate are not combined in this amendment.

### 4.1 Questions (rate note 6.1) and the comparison Tao asked for

Q1: does the fitted step of a chromosome's neighbours move with its weight as the note derives?
Q2: where does the error land (curvature, dosage, scales)? Q3: does the true rule give better
forecasts than `W-uni` when the truth is not uniform, and how much cancels between a fit and an engine
at the same rule? Q4: what does a wrong rule cost against `W-uni`?

**`W-uni` is in every table twice**: as a truth (populations made with equal rates) and as a fit rule
on every truth (what a user gets today). The reports give, for each true rule, the fit under the true
rule, under `W-uni` and under a wrong rule, side by side.

| True rule | Fit: true | Fit: uniform | Fit: wrong |
|---|---|---|---|
| `W-uni` | `W-uni` | the same fit | `W-lin(3)` and `W-len` |
| `W-lin(3)` | `W-lin(3)` | `W-uni` | `W-lin(1/3)` (reversed) |
| `W-len` | `W-len` | `W-uni` | `W-lin(1/5.33)` (reversed) |

Every fit is given the population's own mean rate, so that only the rule differs (rate note 6.2).
KARST only: alfak takes one rate (rate note 3.1, row K13).

### 4.2 Study patches (rate note section 3; the package is not changed)

| Piece | What it does | Rate note |
|---|---|---|
| Kernel and self probability | A second study copy of the package (HEAD plus `R/kn_l2d_rate.patch`, its own library, no form patch in it): `sparse_division_kernel` and `sparse_joint_self_probability` take 22 weights. The input rate stays one number, the plain mean | K2, K5, P1 |
| How the weights travel | As an attribute on the one-number rate, so that prediction, `as_alfak` and a rebuilt fit find them; and a guard that stops when a fit's recorded rule and the active weights differ | P2, O6, R5 |
| Prediction and `as_alfak` | Follow the two functions above. The study's maps use `correct_efflux = TRUE`, so the export is on the path | K6 to K9, K12 |
| Fit plug-in | A new plug-in attaches the weights and writes the rule into the fit record. `R/kn_e2_fit.R` is not edited | K12 |
| Generators | Both simulators take a rate per chromosome already. A new population task passes it; the rule enters the population id and the seed key; a new population table | G1 to G7, O7 |
| Truth objects | RECORD_SPEC section 3 says the field `rate` of a truth object is computed with the one-number rate `beta_own`. Under a rate per chromosome the truth must use the population's 22 rates. Found by this amendment from the specification; not checked in code; the note of step M1.1 settles it | new point |
| Forecast engine | Today's engine takes one rate. A matching engine draws each copy of chromosome c with its own rate. Two routes (rate note 3.4): (E-a) the study's patched alfak simulator with the surrounding steps rebuilt, or (E-b) the same extension applied to the engine's own build as a second library | E1 to E4, T7 |
| Records | The three one-number fields stay and mean the plain mean. New fields per role: rule name, the 22 weights as used, the vector as given for `W-user`, the sha256 of the length table. The fit rule goes where the arm goes in the fit id, not into the seed key. A forecast run records the rule of its fit and of its engine | R1 to R5 |

`design/RECORD_SPEC.md` is not edited. The note of step M1.1 holds the new fields.

### 4.3 Gates before any array (rate note 6.2; a failure is a stop)

| Gate | Content |
|---|---|
| P3, identity of the kernel | With all weights 1 the patched functions return the package's values bit for bit, and a patched fit equals the unpatched fit |
| P4, law of the kernel | On a small domain the patched edge probabilities equal a brute-force product of the package's one-chromosome law at each chromosome's rate |
| G4, law of the generators | The copied simulators' own check ("uniform and per chromosome" against closed form) run again on the study's build |
| Engine identity | With all weights 1 the new engine returns today's engine's forecast draw for draw on the same seeds |
| Population task | Called without a rule, the new population task reproduces one stored development population bit for bit (added here) |
| Length table | Frozen from a named file with its sha256 (item T1) |

### 4.4 Pilot first (rate note 6.4), then the core

**Pilot.** One condition, the simulator ABM-Karst only, mean rate 0.00049, nothing reused: 15
landscape units (development base seeds, through the guard); 3 true rules; 45 populations; 9
observation designs (intervals 11, 26, 70 days × depths 65, 220, 640 cells; `design/DESIGN.md` 7.6);
405 data sets; 3 fit rules; 1,215 fits; 2,565 forecast runs (1,215 with the fit's own engine, 810
references at the true rule, 540 crossings). Proposed condition: the smooth control `G-w0p8`, so
that Q1 and Q2 are read without events; the note of step M1.1 may choose otherwise with its reason.
The pilot answers Q1 and Q2 and shows whether Q3 and Q4 are worth the core.

**Timing unit.** The pilot's first base seed runs first: 3 populations, 27 data sets and their truth
objects, 81 fits, 171 forecast runs (arithmetic: 1,215 / 15 and 2,565 / 15). Its sacct use gives the
cost per population, per data set, per truth object, per fit and per forecast run. The estimate for
the other 14 units is logged before they are submitted.

**Core** (rate note 6.2 and 6.3), only on Tao's word at stop S-M1. Two conditions (one control, one
with chromosome events), both simulators (ABM-Karst 15, ABM-alfak 5 landscapes per condition), mean
rates 5e-5 and 0.00049. If the pilot's rows are a subset of the core's, what remains is 195
populations, 1,755 data sets, 5,265 fits and 11,115 forecast runs (arithmetic: the note's totals
minus the pilot).

**Read-outs** (rate note 6.3). Per fit: fitted minus true step of every one-step neighbour of every
major, by chromosome, against the logarithm of its weight (Q1); trend coefficients, residuals and all
fitted scales (Q2); the forecast measures as paired differences between fit rules on the same data
set and seeds (Q3, Q4). **Thresholds and outcome rows are fixed in the note of step M1.1 before any
read.** They must make four outcomes equally reportable: the true rule helps; a wrong rule costs;
no material difference from `W-uni`; too little to tell.

### 4.5 The rate note's items T1 to T9: proposed defaults

"With approval" means: the default stands when Tao approves this file, unless he changes it then.

| Item | Proposed default | Why | Tao must answer |
|---|---|---|---|
| T1, the length table | The assembled lengths of the 22 autosomes of the human reference GRCh38, from one named public file, frozen with its sha256. Not the physical size with the unassembled short arms | Tao's prior is "linear in chromosome length"; the assembled length is one public number per chromosome. The values in the rate note are from its author's memory and are not used | **before step M1.3**: which file, and leave to download it. Best with approval |
| T2, the mean | The plain mean over the 22 autosomes of the rate per copy | Tao's wording "the input rate is the mean"; the other readings make a chromosome's rate depend on the data set (rate note 2.2) | with approval |
| T3, the rule set | Truths `W-uni`, `W-lin(3)`, `W-len`. Rules that fall with length only as the "wrong" fit rule. No other r | `W-len` is Tao's prior; 3 is the one value a source gives ("up to threefold"); the reversed rules measure the harm of a wrong rule (Q4) | with approval |
| T4, the price | No assumed price is carried into an array. Section 6 gives the planning range; the timing unit of 4.4 replaces it and the estimate is logged then | the unit costs are not in this line's records | nothing (told in chat) |
| T5, reuse of existing populations | None in the pilot. Decided for the core at S-M1 | a new population has the rule in its id and seed key, so an old one is not its pair; an existing population at 0.00049 covers about one unit in four (rate note 6.2) | **at S-M1**, for the core |
| T6, release and order | Stage M1 is released (decision (iii)). Pilot first; the core only on Tao's word at S-M1 | the pilot shows whether Q3 and Q4 are worth about four times its cost | **at S-M1** |
| T7, the engine | Leave to read the public alfakR source at f93b2d2 (`predict_evo` and its simulator), source code only. Route proposed: E-b, chosen for good in the note after the read | the identity gate asks for today's forecasts draw for draw; keeping the engine's own code path makes that most likely. E-a rebuilds the steps around the simulator, and each is a place to differ | **before step M1.1**. Best with approval |
| T8, one source read as an abstract only | Accept. No step of stage M1 rests on it | the simulation tests sensitivity, not the literature | with approval |
| T9, the default of the package | `W-uni` stays the default. A rate per chromosome would be an input the user gives. No simulation can show which rule is true (rate note section 7) | caution 3 of section 2 | **at G-L2d-2b**. Nothing in stage M1 depends on it |

### 4.6 Steps

| Step | Content | Model · effort |
|---|---|---|
| M1.1 | Design note `design/D2d_RATE_M1.md`: conditions and base seeds (names, through the guard); rules and weights; each patch of 4.2 as requirements; the truth object's rate; ids, seed keys and new record fields; how new design tables are read through the split guard with no edit of the guard (if that cannot be done: a stop for Tao); the engine route after the read of T7; the gates of 4.3 with their tests; read-outs, thresholds and outcome rows for Q1 to Q4; the comparison tables of 4.1; rows of the timing unit, the pilot and the core. Reads: this amendment sections 2 and 4; `design/D2d_RATE_r2.md`; the code at the lines its section 3 names; where the functions of its open point O7 are defined; `design/RECORD_SPEC.md` sections 1 to 7; `design/DESIGN.md` 3.3, 4 to 7; `design/E1_FORECAST_MEASURES.md` as the rate note cites it; alfakR at f93b2d2 if T7 is granted | Fable 5.2 · high |
| M1.2 | Review: every "must change" checked in code; the counts done again; can an outcome row be met by construction. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| M1.3 | Length table frozen (after T1): the file, its sha256, `design/tables/l2d_m1_lengths.tsv`, `design/tables/l2d_m1_weights.tsv`; the weights computed a second time by other code; differences from the rate note's illustrative values reported | Haiku 5.5 · low; second computation Sonnet 5.5 · medium |
| M1.4 | Code A, package side: `R/kn_l2d_rate.patch`, `R/kn_l2d_rate_plugins.R`, tests with gates P3 and P4 | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| M1.5 | Code B, generators and tables: `R/kn_l2d_m1_tables.R`, `R/kn_l2d_m1_population_task.R`, data-set and truth tasks for the new populations, tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| M1.6 | Code C, engine and read-outs: `R/kn_l2d_m1_engine.R`, the forecast task and its record fields, `R/kn_l2d_m1_score.R`, `hpc/l2d_m1_*.sh`, tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| M1.7 | Code audit of M1.4 to M1.6 before anything is synced: each patch against the note; no package or existing study file changed; guard and isolation; ids and seeds. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| M1.8 | RED: sync; builds by sbatch (rate library; engine library if E-b); the six gates of 4.3; hashes | Sonnet 5.5 · low |
| M1.9 | Timing unit (4.4): estimate before, sacct after; estimate for the other 14 units logged | Sonnet 5.5 · low |
| M1.10 | Pilot arrays (label `l2d_m1p_<date>`), in order: populations; data sets and truth objects; fits; forecasts. One add-hours monitor per array | Sonnet 5.5 · low |
| M1.11 | Scoring by sbatch; independent re-computation of every summary number by other code | Sonnet 5.5 · low; re-computation Sonnet 5.5 · medium |
| M1.12 | Pilot report `report/REP_L2d_rate_pilot.md`: gates, counts, Q1 and Q2, what Q3 and Q4 show so far, the tables of 4.1, the measured price of the core. Number check | Opus 5.5 · high; check Sonnet 5.5 · medium |
| M1.13 | **Stop S-M1**: Tao reads the pilot report: core or not; T5 | Tao |
| M1.14 | Core arrays (label `l2d_m1c_<date>`), on Tao's word only; as M1.10; scoring; re-computation | Sonnet 5.5 · low; re-computation Sonnet 5.5 · medium |
| M1.15 | Report `report/REP_L2d_rate.md` and gate note `log/G-L2d-2b.md` | Opus 5.5 · high; check Sonnet 5.5 · medium |
| M1.16 | **Gate G-L2d-2b**: Tao | Tao |

If the core is not released, the pilot report is stage M1's report and G-L2d-2b follows S-M1 at once.

### 4.7 Gate G-L2d-2b

Tao decides: (a) whether a rate per chromosome is to be offered as an input, and with which named
rules; (b) T9, the default; (c) whether rate and trend form are ever combined, which is asked only
after G-L2d-2a as well. A rule's truth is not decided by any row (caution 3).

## 5. Order and concurrency

One Opus or Fable agent at high effort or above at a time in this line (plan section 2). A Sonnet or
Haiku agent may run beside it when the two write different new files. Steps that write code run one
after another, never two at once. Arrays on RED need no high-effort agent while they run.

Proposed order: stage 3 first; the design note of stage M1 is written beside stage 3's code step.

| Slot | The one high-effort agent | Beside it |
|---|---|---|
| 1 | 3.1 plug-in note | |
| 2 | 3.2 review, fix round | |
| 3 | M1.1 rate design note | 3.3 stage-3 code |
| 4 | 3.4 audit of stage-3 code, fix round | |
| 5 | M1.2 review, fix round | 3.5 to 3.8: build, lists, identity, checks, timing |
| 6 | none | 3.10 pilot array of stage 3; M1.3; then M1.4, M1.5, M1.6 one after another |
| 7 | M1.7 audit of stage-M1 code, fix round | 3.11 scoring and re-computation |
| 8 | 3.12 report of stage 3 | M1.8 builds and gates; M1.9 timing unit |
| 9 | G-L2d-2a (Tao) | M1.10 pilot arrays of stage M1; M1.11 |
| 10 | M1.12 pilot report | |
| 11 | S-M1 (Tao) | |
| 12 | M1.15 report, after M1.14 | |

Stage M1 does not wait for G-L2d-2a, and stage 4's pricing does not wait for S-M1. If a stop of one
stage is open, the other stage goes on. Tao may ask for a strict sequence at approval.

**Stops.** Stage 3: a failed check of 3.3 (step 3.9); G-L2d-2a. Stage M1: a failed gate of 4.3; the
guard cannot serve the new tables without an edit; S-M1; G-L2d-2b. Standing stops of plan section 11
apply to both: a forbidden read; a guard or isolation failure; a start check answered yes; a hash
that differs; a frozen definition that would have to change; an estimate exceeded by more than half;
free disk below 300 MiB. At a stop: an entry in `log/L2D_MAIN.md`, one phone push as `RELAY.md`
section 3 says, the same in chat, then wait.

## 6. Costs

### 6.1 Agent steps

| Stage | High-effort steps (Fable or Opus) | Sonnet steps | Haiku steps |
|---|---|---|---|
| 3 | 4: 3.1, 3.2, 3.4, 3.12; fix rounds beside | about 11: code, re-checks, runner steps, re-computation, number check | 2 |
| M1 to S-M1 | 4: M1.1, M1.2, M1.7, M1.12 | about 12 | 4 |
| M1 core | 1: M1.15 | about 3 | none |

The gate note's "about 8 agent steps, 3 at high effort" for stage 3 did not count the code audit as
a step of its own.

### 6.2 HPC CPU-hours

**No cost per fit or per population is in this line's records.** The numbers below use the rate
note's planning assumption of 1 CPU-h per fit and per population, with its range from 0.25 CPU-h to
10.60 / 3 = 3.53 CPU-h (plan F9: three tasks of another kind). They are replaced by the timing steps
(3.4, and the timing unit of 4.4) before any array, and the estimate is logged then.

| Stage | Tasks | At 1 CPU-h per fit and population | Range | Basis |
|---|---|---|---|---|
| 3, checks | 30 identity + 180 mode fits | 210 | 53 to 742 | assumption |
| 3, pilot | at most 680 fits: `avg` 400 (60 of them run in the gradient check), `evt` up to 200, `bkg` 80 | 680 | 170 to 2,403 | assumption |
| 3, scoring | a few tasks | under 10 | | plan section 13: 10 to 25 CPU-h for all 2,828 data sets |
| **3, all** | **at most 890 fits** | **about 900** | **about 230 to 3,150** | |
| M1, timing unit | 3 populations, 81 fits, 171 forecast runs | 90 | 27 to 303 | assumption; forecasts 125 CPU-s each (plan F9) |
| M1, pilot (timing unit included) | 45 populations, 1,215 fits, 2,565 forecast runs | 1,349 | 404 to 4,541 | rate note 6.4 |
| M1, core (after S-M1) | 195 populations, 5,265 fits, 11,115 forecast runs | 5,846 | 1,751 to 19,678 | rate note 6.4 minus the pilot |

Not in the rate note's count and not priced here: the data-set tasks and the truth-object tasks of
stage M1 (405 each in the pilot, 2,160 each in all). The timing unit measures them. Builds and gates:
a few CPU-h.

Stage 3's 890 fits against the gate note's 430: plus 180 (mode check), plus up to 200 (`evt`), plus
80 (`bkg`).

**Disk.** New fits, populations and forecasts stay on RED. The Mac mirrors summaries only, under
20 MB per label (plan section 13).

## 7. Numbers this amendment fixes or uses, and their kind of evidence

| Number | Value | Kind |
|---|---|---|
| Tolerance of the cost test at sides without data; band for a gain | 1.05; 0.95 | amendment's choice, the bands of plan 7.2 |
| Tolerance at sides with data | 1.02 | amendment's choice, clause 3 of plan 8.2 |
| Row `open`: base landscapes; one-sided units; failed fits | fewer than 10; fewer than 200; more than 5% | amendment's choice; 200 from plan 7.2; 10 from stage 1's flag |
| "Too little" for Tao's point on `evt` | fewer than 100 units or 5 base landscapes | amendment's choice; 5 from plan 7.2 |
| Strata: `avg`, `evt`, `bkg`; check set | 100, up to 100, 40; 15 | amendment's choice; 100 from form note C4.3 |
| Extra starts; stop of the mode check | 4; 3 of 15 beyond `U0` | amendment's choice |
| Gradient tolerance | 1e-4, relative | amendment's choice |
| Stage 1: main ratio; bases; one-sided units | 0.981 [0.957, 0.988]; 23; 22,594 | simulation (`log/G-L2d-1.md` section 1) |
| Stage 1: event neighbours | 612 units, 11 bases; wrongly low 0.147 against 0.029 | simulation (form note C4.2) |
| Stage 1: later karyotypes wrongly low | 0.094 against 0.155 | simulation (form note C4.2) |
| Share of event-neighbour units | 2.7% | arithmetic, 612 / 22,594 |
| Stage 1's data sets | 2,970 planned; 2,828 kept: 895, 669, 658, 293, 313 | simulation (stage 1 report, section 7) |
| Fits of stage 3 | 30; 60; 180; 400; 200; 80; 890 in all | arithmetic of section 3 |
| Unit cost of a fit and a population | 0.25, 1, 3.53 CPU-h | assumption (rate note 6.4); 3.53 = 10.60 / 3, plan F9 |
| A forecast run | 125 CPU-s | HPC record (plan F9, upper value) |
| Stage M1 pilot | 15; 45; 405; 1,215; 2,565; 89 CPU-h of forecasts; 1,349 CPU-h | rate note 6.4 (arithmetic there) |
| Timing unit | 3; 27; 81; 171 | arithmetic, the pilot / 15 |
| Stage M1 core remainder | 195; 1,755; 5,265; 11,115; 5,846 CPU-h | arithmetic, rate note 6.3 and 6.4 minus the pilot |
| r of `W-lin(r)`; ratio of the longest to the shortest autosome | 3; 5.33 | literature, one source (plan F8); 5.33 from the rate note author's memory, not frozen |
| Mean rates; designs | 5e-5, 0.00049; 11, 26, 70 days × 65, 220, 640 cells | `design/DESIGN.md` 7.6; rate note 6.2 |

## 8. Files this amendment will create

Stage 3: `briefs/L2D_3.*.md`, `log/L2D_3.*.md`; `design/D2d_PLUGIN.md`; `R/kn_l2d_form.patch`,
`R/kn_l2d_form_plugins.R`, `R/kn_l2d_form_checks.R`, `R/kn_l2d_pilot_select.R`,
`R/kn_l2d_pilot_score.R`, `R/tests/test_kn_l2d_form.R`, `hpc/l2d_form_*.sh`;
`results_hpc/l2d/l2d_s3_<date>/` (lists, protocol hash file, summaries); `report/REP_L2d_stage3.md`;
gate note `log/G-L2d-2a.md`.

Stage M1: `briefs/L2D_M1.*.md`, `log/L2D_M1.*.md`; `design/D2d_RATE_M1.md`;
`design/tables/l2d_m1_*.tsv`; `R/kn_l2d_rate.patch`, `R/kn_l2d_rate_plugins.R`,
`R/kn_l2d_m1_tables.R`, `R/kn_l2d_m1_population_task.R`, `R/kn_l2d_m1_engine.R`,
`R/kn_l2d_m1_score.R`, their tests, `hpc/l2d_m1_*.sh`; `results_hpc/l2d/l2d_m1p_<date>/`,
`results_hpc/l2d/l2d_m1c_<date>/`; `report/REP_L2d_rate_pilot.md`, `report/REP_L2d_rate.md`; gate
note `log/G-L2d-2b.md`.

Both: new rows in `isolation/LEDGER_L2d.tsv` (one per number of section 7), entries in
`log/L2D_MAIN.md`, `log/L2D_hpc_estimates.md`, `log/L2D_hpc_actual.md`. On RED the two study
libraries are built under the study's own folder, never into the package's library. Slurm job names
begin with `kn2_l2d_`. A later version of any file is a new file (`_Ver2`, `_r2`).

## 9. What Tao is asked, and when

| When | What |
|---|---|
| With approval of this file | The pilot of stage 3 as section 3.2 has it (three strata, 890 fits at most), or without `evt`, `bkg` or the mode check. The tolerances of 3.6 (1.05, 1.02, 0.95). T1: the length table's file and leave to download it. T7: leave to read alfakR's source at f93b2d2. T2, T3, T8: the defaults of 4.5. The order of section 5, or a strict sequence |
| G-L2d-2a, after stage 3 | Whether stage 4 starts, with which form, at the measured price |
| S-M1, after stage M1's pilot | Whether the core runs; T5 (reuse) |
| G-L2d-2b, after stage M1 | Whether a rate per chromosome becomes an input, with which rules; T9 (the default) |
