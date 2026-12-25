# L2d, Amendment 1 (revision 2) | Stage 3 (two trend forms as a cost test) and stage M1 (a missegregation rate per chromosome)

Written by agent `L2D_A1` (claude-fable-5-2, high effort) on 18 December 2026; revision 2 by the same
author as `L2D_A1_fix`, 10:52 EST, after the review `log/L2D_A1_review.md` (3 must fix, 12 should
fix, 6 remarks; section 10 says what changed). The first draft `PLAN_L2d_AMENDMENT_1.md` (sha256
`c4e7edbe…`) is kept unchanged. Status: **proposed**. Nothing in it starts until Tao approves this
file by its sha256.

STUDY = `/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433`. Paths are relative to it.
The package is `/Users/4482173/Documents/GitHub/karst`, HEAD `db9893c1fbe507201d1d0c5adc1b0d039f932b31`.

It amends `PLAN_L2d.md` (sha256 `16103433…d2`), which is not edited. "Plan" below means that file.
It details two items of plan section 10: stage 3 and stage M1. Stage 4, stage 5 and gate G-L2d-2 of
the plan stay unreleased.

Words used below, once:

- **Trend forms** (plan section 2; `design/D2d_FORM_r5.md` part A3, "form note"). `U0`: the default
  trend, one dosage and one curvature coefficient per chromosome, two fitted scales. `U1`: the same
  columns with one shared scale. `U2`: per chromosome one coefficient for copies above a reference
  karyotype and one for copies below it, with independent priors and one scale.
- **Weight rules of the rate** (plan section 2; `design/D2d_RATE_r2.md` section 2, "rate note"). The
  rate of chromosome c is the input rate times a weight w_c. `W-uni`: all weights 1 (today's model).
  `W-len`: proportional to chromosome length. `W-lin(r)`: linear in length, the longest autosome at r
  times the rate of the shortest. `W-user`: 22 numbers given by the user.
- **Arms.** Default arm: the fit is given the rate 5e-5. Oracle arm: the fit is given the population's
  own rate (`design/RECORD_SPEC.md` section 1).
- **RED**: the HPC `red.moffitt.org`.
- **Side, unit, informed, level, M4 to M7**: stage 1's definitions (plan section 7.1). A major is a
  karyotype that holds many cells; a unit is one major, one chromosome and its two one-step
  neighbours. A one-sided unit has data on one side only. An event neighbour is a one-step neighbour
  that carries a simulated chromosome or context event (plan F7).
- **Groups** `iso`, `chr`, `ctx`: the three groups of development data sets stage 1 used (plan
  section 7.1); `chr` holds chromosome events, `ctx` context events. `bg-G`, `bg-MG`: their two
  background conditions (`G-w0p8`, `MG-J3-P4-g`). **Rate sets**: the literature levels lit1 to lit3
  and the control rate r1. **Base landscape**: one simulated landscape (`base_seed`).
- **ABM-Karst, ABM-alfak**: the study's two simulators (`design/DESIGN.md` 3.3).
- **`as_alfak`**: the package's export of a fit to alfak's file format; the study's maps come from it.
- **CPU-h**: Slurm's CPU time from sacct (elapsed time × cores allocated). A fit record's `seconds`
  is the wall time of the fit. The two agree for a task on one core; step 3.7 says which core count
  the stored fits had.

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
  gates **G-L2d-2a** (after stage 3) and **G-L2d-2b** (after stage M1); stops **S-3** (stage 3,
  before any new fit, only if the sizing fails), **S-M0** (Tao approves stage M1's outcome rows) and
  **S-M1** (after the pilot of stage M1). The plan's G-L2d-2 (stage 5) keeps its name and is not
  released. The letter T names no route or stratum; "T1 to T9" are only the rate note's item numbers.
- **Models** as plan section 5. The main session is Opus 5.5 at high effort.
- **Compute rules** of `briefs/COMMON.md`: HPC work by sbatch; nothing multi-core and nothing longer
  than 15 minutes on a login node; one fit, one population, one forecast run per Slurm task; no
  throttle; `--qos=xxlarge`; `--time` at most 12:00:00; one add-hours monitor in qos small for 3 days
  with every array; NODE_FAIL is never resubmitted; an estimate is logged before every submission and
  sacct use after. No CPU-hour cap and no approval of resource reports (Tao's standing rule). At most
  one heavy R process on the Mac for this line.
- **Study libraries.** Each study copy of the package is built into its own library folder under the
  study's folder, on RED and, for unit tests, in a temporary folder of the study on the Mac. The
  installed `karst` of the Mac and of RED is never written. Every task loads exactly one library by
  its path; the record's `library_hash` shows which.
- **Three cautions.** They are written into every brief, note and report of both stages.
  1. No form and no weight rule is expected to win. The outcome rows of section 3.6 are equally
     reportable; none is a failure of the stage.
  2. The simulations hold no general asymmetry between loss and gain (plan F7). They can show what a
     form costs. They cannot show that a direction helps.
  3. Which rule or form is true is a question of biology. A row describes the simulator.

## 3. Stage 3: `U2`, with `U1` beside, as study-only plug-ins and a cost test

Purpose: measure in real KARST fits what uncoupling does at a side without data, at a side with data,
and for karyotypes that appear later, against the stored default fits of the same data sets.

### 3.1 What is built

A **study copy** of the package: the package's files at HEAD `db9893c1`, plus one patch file, built
into a **separate library**. The reason: both forms need no change in C++ (form note A3.5), but
package R code must follow (form note A3.6), and that code is internal to the package.

| Form | What the patch changes (form note A3.2, A3.3, A3.6) |
|---|---|
| `U0` | Nothing. The form argument's default is `U0`. With the default, the study copy must give the stored fit bit for bit (section 3.3) |
| `U1` | The design columns are `U0`'s, so prediction outside the domain needs no change. Group vector: all 44 trend coefficients in group 1, the shell in group 4. The curvature scale is not free. **The form is stored in the fit's settings.** `as_alfak` rebuilds the fit from its data and settings (`R/alfak-compat.R` line 430; the review read the rebuild at `R/sparse-joint.R` line 641). Without the form in the settings a `U1` fit would be rebuilt with `U0`'s groups, and the exported draws would be wrong with no error |
| `U2` | Columns: per chromosome, copies above the reference and copies below it, then the shell. Reference: the dominant karyotype (largest total count; the first of tied states). Shape beyond the first step: linear. One scale for the 44 coefficients, with the prior mean of its log at log(0.01·√2). The form and the reference are stored in the fit's settings and in the fit record, the reference under a new name. Prediction outside the domain, the rebuild and the draws of `as_alfak` build the design from the stored form and reference |

Choices that stand from the gate (`log/G-L2d-1.md` section 3; form note C5 items 9 and 10): one scale
in `U2`; reference and linear shape at several majors.

Scope limits, proposed here (amendment's choice):

- **Held-out folds of `as_alfak`** (form note A3.6, `R/alfak-compat.R` lines 207 to 208). The study's
  fits call the export with `xval = FALSE` (rate note section 3.1, row K12). The patch stops with a
  clear error if folds are asked under `U1` or `U2`. The fold follower is priced with stage 4 if a
  form goes on.
- **Series templates** (`R/sparse-joint-series-methods.R`). Stage 1's data sets have two time points.
  The patch leaves the series methods at `U0` and stops if a form is asked there.
- **Open question Q7 of the form note** (does other R code address design columns by position) is
  settled by the note of step 3.1 from the code, before any code is written.

**Records.** A new fit is a fit record as `design/RECORD_SPEC.md` section 4 defines it, written under
`results_hpc/l2d/<label>/`, never under the stage-2 folder. The plug-in writes into `extra`, for
every new fit, the 30 identity fits included: the form, the reference, `patch_sha256`,
`build_sha256`, the final objective (the negative log marginal likelihood), the largest absolute
outer gradient at the mode, the optimiser's message, a restart flag, and the results of the checks of
section 3.3 with their own seconds. The checks run in the fit's own session after the fit, so the
record's `seconds` times the fit alone.

**Seed.** The seed of a new fit is the stored default fit's seed (key
`fit|<dataset_id>|karst|default`, RECORD_SPEC section 1): the form goes into the fit id, not into the
seed key, so that the forms are compared on common random numbers. The note says how. Order of
preference: (1) the shared runner takes the key without an edit; (2) fallback: the plug-in itself
sets the seed from that key inside its run and records both keys in `extra`; (3) if neither can be
done without an edit of the shared runner: **stop for Tao**, with the loss stated (the forms would
then differ also by the random draws of the export).

### 3.2 Data sets of the pilot

Frame: the data sets stage 1 kept (2,828 of 2,970 planned: `iso` 895, `chr` 669, `ctx` 658, `bg-G`
293, `bg-MG` 313; `report/REP_L2d_profile_Ver2.md` section 7), at the rate sets lit1 to lit3 (how
many of the 2,828 these are is counted in step 3.6). Development half only. The control rate r1 is
left to stage 4. The comparator `U0` is the **stored default fit** of each data set. It is not run
again, apart from the identity check. **The frame is conditioned on `U0`'s success**: stage 1 dropped
142 data sets whose default oracle fit ended in error, 140 of them at lit3. The report states this in
its limits.

| Stratum | Data sets | Arms | Why |
|---|---|---|---|
| `avg`, core | 100 from `iso`, `chr`, `ctx`: the first 4 of each base landscape of stage 1's main cell (23 bases) in a seeded order, and a fifth for 8 bases in a seeded order of bases | oracle and default | the average cost (stage 1's main reading: outcome row 3, ratio 0.981 [0.957, 0.988]) |
| `avg`, extension | none, or the next data sets of each base in the same order, up to n per base, n from the sizing below; **cap 16 per base, 368 data sets** | oracle | only so that row `none` of 3.6 can be reached |
| `evt` | up to 100 that hold at least one one-sided unit whose informed side is an event neighbour; a seeded draw spread over base landscapes if more exist; all of them if fewer | oracle | Tao's point. Stage 1 found the coupling hurt there (wrongly low 0.147 against 0.029), on 612 of 22,594 one-sided units from 11 bases. 612 / 22,594 = 2.7% (arithmetic): a random 100 data sets would hold too few such units to read |
| `bkg` | 40: 20 from `bg-G`, 20 from `bg-MG`, by a seeded draw spread over base landscapes | oracle | stage 1 found the coupling informative on background G (row 2), so a cost would show there first |
| check set | 15 of the core of `avg`: 5 per group, spread over lit1 to lit3 | both | identity, gradient, Laplace, modes, timing |

The selection reads stage 1's per-unit table and counts through the guard. It uses the class and the
**primary** status of a unit (observed or unobserved; the secondary status of plan 7.1 is not used in
stage 3's selection or in its primaries) and the truth's event marks. It uses no error of any fit.
The seeded orders are fixed by the note before the sizing is run. How many data sets qualify for
`evt` is not in the report sections this amendment read; step 3.6 counts them.

**Sizing of `avg` (for sizing only, never for selection).** Row `none` of 3.6 needs a whole interval
inside a band. Stage 1's interval came from all data sets of a base; the width at 4 per base is not
known. So, before the lists are frozen:

1. The note of step 3.1 names two proxies that exist in stage 1's per-unit table and have the form of
   a paired error ratio on the same units: one at sides without data, one at sides with data (for
   example the level-only predictor against the fit, and one arm against the other). It says why they
   are fair stand-ins for the spread of the two ratios of 3.5.
2. Step 3.6 runs audited code on that table: for n = 4, 6, 8, 12, 16 data sets per base landscape,
   200 seeded subsamples, the median half-width of the 95% bootstrap interval of each proxy. The
   subsamples use seed keys of their own, not the selection's.
3. Rule, applied mechanically: n is the smallest of the five values at which the half-width is at
   most **0.04** at sides without data and at most **0.015** at sides with data. These leave room
   for the centre to sit off 1 inside the bands of 3.6 (0.05 and 0.02). n = 4 means no extension.
4. If no n up to 16 meets both: **stop S-3, before any new fit.** Tao is told the widths and chooses:
   run at the cap knowing that `none` is unlikely to be reached (the report then says so), a larger
   size, or no pilot.

**Difference from the gate note.** The gate note priced "100 data sets × 2 arms × 2 forms = 400 fits
and 30 for the identity check" (form note C4.3). This amendment adds the strata `evt` (up to 200
fits) and `bkg` (80 fits), a mode check (180 fits) and, only if the sizing asks for it, the extension
of `avg` (up to 536 fits). Tao may strike any of them at approval.

### 3.3 Checks before the pilot (a failure is a stop, not a finding)

All fits of this section run through the new plug-in `R/kn_l2d_form_plugins.R`, with its fit-id
scheme and the stored seed key, so that the checks test the wiring the pilot uses.

| Check | Content | Fits |
|---|---|---|
| Source and nodes (before the identity array is submitted) | The stored default fits of the check set carry `library_hash`, `code_hash`, `method_hash` and `node` (RECORD_SPEC section 4). They are compared with the package source at `db9893c1` as those hashes are defined. A difference is a stop before submission. The 30 identity fits run on nodes of the same kind as the stored fits' `node` fields show. Pilot fits may run on any node: a difference in the last digits is far below the tolerances of 3.6 | none |
| Identity | Form `U0` through the new plug-in on the check set, both arms. The fields `status`, `convergence`, `map`, `domain`, `prediction` equal the stored default fit's with `identical()`. All 30 equal | 30 |
| Gradient | See below | 60 (these are pilot fits), and the 30 identity fits as the control |
| Laplace | Same 90 fits. The inner optimisation converges, the inner Hessian is positive definite at the mode, the reported standard deviations are finite. This is a check of health, not of the accuracy of the Laplace approximation; the report says so | the same |
| Rebuild | For `U1` and `U2` on the check set: the fit rebuilt from its record in a fresh session has the fit's mode (coefficients and objective equal to 1e-8) | the same 60 |
| Modes | Check set, oracle arm, `U0`, `U1`, `U2`, 4 extra seeded starts each, at least one of them off any line of symmetry of the form (form note C5, item 16). An extra start is "lower" when its final objective is below the standard start's by more than **0.01**. Read: in how many of the 15 data sets some extra start is lower, by form. Stop for Tao if that count for `U1` or `U2` exceeds `U0`'s by 3 or more: the pilot would compare the luck of the optimiser, not the forms. Stop for Tao as well if `U0`'s own count is 3 or more: the stored comparator would then often not be at its best mode | 180 |
| Unit tests | On synthetic fixtures, against a library of the study copy in a temporary folder: columns and groups of each form; the rebuild keeps the form, the columns' order and the mode; prediction and `as_alfak` under `U2` agree with a direct computation; the refusals of section 3.1. If the note finds that the identity of form note A3.3 (`U1` and `U2` are one model on the first shell of one major at the centre) can be tested in the package's model, it is a test | none |

**The gradient check, fixed here (the note may tighten it).** g is the model's gradient of the
objective with respect to the free outer parameters, on the optimiser's scale. g_fd is the central
finite difference, computed at two step sizes, 1e-3 and 1e-4. A parameter passes when
|g − g_fd| ≤ 1e-4 · max(1, |g|) at one of the two step sizes at least. A fit passes when every free
outer parameter passes, at the start and at the mode.

Why a correct model passes. The bound is absolute (1e-4) where the gradient is small, as at the
mode, and relative where it is large, as at the start. It never compares two numbers near zero by
their ratio. A central difference has a truncation error that falls with the square of the step and
a rounding error that grows as the step shrinks; with two steps a decade apart one of them is within
the bound for a smooth objective. As a control the same check runs on the 30 `U0` fits: `U0` is the
package's own model. If `U0` fails, the check is at fault, not a form, and that is a stop of its own.

Why a wrong gradient fails. The errors this check is for are a scale left free that the model does
not use, a column in a wrong group, and an inner problem that is not at its optimum. Each moves a
gradient component by an amount of the order of the gradient at the start, where components are of
order 1 or more: four orders of magnitude above the bound. If a parameter fails while the two finite
differences disagree with each other by more than the bound, the result is recorded as "finite
difference not stable"; it is still a stop.

### 3.4 Timing before any array is priced

This line's texts hold no cost per KARST fit (`log/G-L2d-1.md` section 2). A fit record holds
`seconds`, `peak_memory` and `memory_tier` (RECORD_SPEC section 4). So:

1. Step 3.7 first reads these three fields from the stored default fits of all pilot rows, through
   the guard, and the cores per task of those fits. No new fit is needed for `U0`'s cost.
2. The first array (30 identity fits and 60 fits of `U1` and `U2`) is estimated from those stored
   times, doubled (an allowance for the forms; amendment's choice), and logged before it is
   submitted. The checks' seconds are recorded apart from the fits'.
3. That array shows whether today's nodes give the stored times, and what `U1` and `U2` cost against
   `U0` on the same rows.
4. From these the estimate of the mode check and of the pilot is written into
   `log/L2D_hpc_estimates.md` (tasks, memory tier, wall time, CPU-h) before either is submitted. The
   assumption of section 6 is then replaced.

### 3.5 Measures

All on the pilot's units, as stage 1 defined them (unit, primary side status, class, step, level,
the large-step threshold, "wrongly low"), in the revision of stage 1's profile note that the run
`l2d_20261217b` used. The primary status and the class of a unit come from the data, so they are the
same under every form. A unit that has no value under one form is dropped under all forms and
counted.

- **E(F, set)**: root mean square of (fitted step under form F minus true step) over a set of sides.
- **Cu(F)** = E(F) / E(`U0`) over the uninformed sides of one-sided units. The cost of uncoupling
  where there is no data. A value above 1 is a cost.
- **Ci(F)** = E(F) / E(`U0`) over the informed sides of all units with an informed side. New
  definition here; the note makes it exact.
- **M4** per form (error at the uninformed side against the predictor "level only" of the same fit),
  **M5** (wrong-way values at the uninformed side), **M6** (event chromosomes at the founder), **M7**
  (karyotypes without data at the fit that reach at least 1% later: the share that are wrongly low),
  each on the new fits and on the stored `U0` fits of the same rows.
- **Fit health**: share of fits with status `error` where `U0` succeeded, convergence codes, and the
  fitted scales, by form.
- **Where a form can act.** `U2` uncouples the two sides at its reference karyotype only; at another
  major they stay tied (form note A3.3). `U1` uncouples only where the major sits on the centre (form
  note A3.2). So Cu, Ci and the wrongly-low share are also given split: for `U2` by "the unit's major
  is the reference" against "another major"; for `U1` by the distance of the major from the centre at
  the unit's chromosome, in bins the note fixes.
- **Package D's measures** (the study's landscape scores, `design/D1_MEASURES.md`; not read by this
  amendment's author): the note names those it computes on the pilot's fits. In stage 3 they are read
  beside. Plan section 10 makes them primaries in stage 4 only.

### 3.6 Reading rule and tolerance of the cost test (fixed by Tao's approval of this file)

The note of step 3.1 may tighten this rule, never loosen it. The rule's hash is written into the
protocol hash file before the pilot array is submitted (step 3.6).

**Main reading:** stratum `avg` (core and extension), oracle arm, lit1 to lit3, groups pooled per
base landscape, all majors; the median over base landscapes of the per-base ratio, with a 95%
bootstrap interval [lo, hi] over base landscapes, as in stage 1.

**Tolerances** (amendment's choices): t = 0.05 for Cu, the band stage 1 used for "material" (plan
7.2); t = 0.02 for Ci, the bound the plan set for informed sides (plan 8.2, clause 3).

**Step 1: one word for each ratio, by the same rule, symmetric about 1.**

| Word | Condition on a ratio with tolerance t |
|---|---|
| cost | median above 1 + t and lo above 1 |
| help | median below 1 − t and hi below 1 |
| none | lo at least 1 − t and hi at most 1 + t |
| open | none of the three (they exclude each other) |

**Step 2: the row for `U2`.** The same table is filled for `U1` and reported beside. Rows are tested
from the top.

| Row | Condition | Sentence the report uses |
|---|---|---|
| `fail` | more than 5% of the form's fits in the main cell ended in error where `U0` succeeded | "`U2` fails to fit in x% of the data sets where `U0` fits. That is a cost of the form or of its plug-in. The accuracy rows are not read." |
| `open` (counts) | fewer than 10 base landscapes with a value, or fewer than 200 one-sided units | "Too little to tell." |
| `cost` | Cu or Ci is cost, and neither is help | "`U2` costs. On these simulations uncoupling has a material price at [sides without data / sides with data]. The other ratio: [word]." |
| `help` | Cu or Ci is help, and neither is cost | "`U2` helps at [sides without data / sides with data] on these simulations. The other ratio: [word]. The simulator holds no general direction, so this is a property of its landscapes." |
| `mixed` | one is cost and the other is help | "`U2` costs at [..] and helps at [..] on these simulations." |
| `none` | both are none | "No material difference. On accuracy `U0` stays. `U2` is within the tolerance: it could be taken for another reason at no measured cost." |
| `open` | anything else | "Too little to tell. The pilot does not fix the cost of `U2` within the tolerance." |

**Symmetry.** `cost` and `help` are mirror images: each needs one ratio with its word and the other
ratio not opposed. One asymmetry is left and is deliberate: `none` needs both ratios. Reason: "no
material difference" is a claim about every kind of side, so one unresolved ratio leaves it unshown,
while one resolved ratio is enough to say that a cost or a gain exists. The sizing of 3.2 is there so
that `none` can be reached. The report names this asymmetry.

No row decides the form. Whether `U2` is wanted for the biological reason is Tao's, at the gate.

**Read beside every row**, each with the same median and interval, each with its own count:

- Tao's point, on stratum `evt`: the share wrongly low at the uninformed side under `U2`, `U1` and
  `U0`, and the paired difference to `U0`. Words: lower, higher, no difference shown. "Too little" if
  fewer than 100 such units or fewer than 5 base landscapes; flagged below 10 base landscapes.
- M7, read for Tao's point as well: the share wrongly low among karyotypes that appear later, by
  form (stage 1: 0.094 for the coupled fit against 0.155 for its level).
- The splits of 3.5 "where a form can act"; the share of failed fits below 5%.
- M6; Cu on stratum `bkg`; the default arm (core of `avg`); each group apart; the fitted scales;
  package D's measures.
- What drives each number in the simulator (a smooth background, a one-sided event), as stage 1's
  report did.

### 3.7 Steps

| Step | Content | Model · effort |
|---|---|---|
| 3.1 | Note `design/D2d_PLUGIN.md`: the patch made exact (every row of form note A3.6; Q7; the form in the settings), the fit ids and the seed route of 3.1, the fields of `extra`, the checks of 3.3 with their tests, the selection rule and its seeded orders, the sizing proxies of 3.2, the measures and the reading rule of 3.5 and 3.6, the bins of the `U1` split, the tables and their columns, the timing plan. Reads: this amendment sections 2 and 3; form note part A3; `R/sparse-joint.R` and `R/alfak-compat.R` at the lines A3.6 names and the rebuild near lines 430 and 641; `src/sparse_joint_model.h`; `design/RECORD_SPEC.md` sections 1 to 5; stage 1's profile note; the runner's plug-in interface (`R/kn_run2_lib.R`, `R/kn_e2_fit.R`); for the mechanics of a study build and of the checks only, the earlier trend stage's code by name (`R/kn_d5_plugins.R`, `R/kn_d5_identity.R`, `R/kn_d5_modes.R`, `hpc/d5_build.sh`), never a result | Fable 5.2 · high |
| 3.2 | Review: every "must follow" checked in code; can the identity hold bit for bit; can a row of 3.6 be met or missed by construction; does the selection see any fit's error; are the proxies fair. Fix round by the author; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| 3.3 | Code: `R/kn_l2d_form.patch`; `R/kn_l2d_form_plugins.R`; `R/kn_l2d_form_checks.R`; `R/kn_l2d_pilot_size.R`; `R/kn_l2d_pilot_select.R`; `R/kn_l2d_pilot_score.R` (sources stage 1's library, not edited); `hpc/l2d_form_*.sh`; tests `R/tests/test_kn_l2d_form.R`. Tests run against a temporary library of the study copy | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| 3.4 | Code audit before anything is synced: the patch against the note; the default stays `U0`; no package file changed; isolation and guard; the sizing reads no selection seed; the measures against the note. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| 3.5 | RED: add-only sync, dry run first; build of the study copy into its own library by sbatch; sha256 of the patch, of the copied files against HEAD, of the library | Sonnet 5.5 · low |
| 3.6 | By sbatch: the sizing of 3.2, its rule applied (**stop S-3** if no n meets it); then the selection lists and counts per stratum; protocol hash file (this amendment, the note, the sizing table, the lists, the code) with a second check | Sonnet 5.5 · low; second check Haiku 5.5 · low |
| 3.7 | Source and node check; read of stored fit times; estimate logged; identity (30 fits), gradient, Laplace and rebuild (60 fits); sacct into `log/L2D_hpc_actual.md` | Sonnet 5.5 · low |
| 3.8 | Estimate into `log/L2D_hpc_estimates.md`; mode check (180 fits); sacct | Sonnet 5.5 · low |
| 3.9 | Main session reads the checks of 3.3. All pass: go on. One fails: stop for Tao | main session |
| 3.10 | Pilot arrays (label `l2d_s3_<date>`), one fit per task; add-hours monitor; missing rows rerun at the next memory tier; sacct | Sonnet 5.5 · low |
| 3.11 | Scoring by sbatch. Independent re-computation of every summary number from the per-unit table, by other code | Sonnet 5.5 · low; re-computation Sonnet 5.5 · medium |
| 3.12 | Report `report/REP_L2d_stage3.md`: checks, counts, the sizing, the row for `U2` and for `U1`, everything "beside", what drives each number, limits (the frame's condition on `U0`'s success; the asymmetry of `none`), and the price of stage 4 from the measured cost per fit. Number check against the tables | Opus 5.5 · high; check Sonnet 5.5 · medium |
| 3.13 | **Gate G-L2d-2a**: Tao reads the report and the gate note `log/G-L2d-2a.md` | Tao |

Judged by: the frozen rule of 3.6, on the main reading only. Checked by: the review, the audit, the
identity, the re-computation, the protocol hash.

### 3.8 Gate G-L2d-2a

Tao decides: (a) whether stage 4 starts, with `U2`, with `U1`, with both, or not at all; (b) on row
`open`, whether a larger pilot runs first; (c) the price of stage 4, which the report gives from the
measured cost per fit: stage 1's data sets × arms × forms, the fold follower of `as_alfak` if wanted,
and the forecasts.

## 4. Stage M1: a missegregation rate per chromosome, with `W-uni` kept for comparison

Basis: rate note sections 3 and 6. The trend is the default `U0` in every fit of stage M1. Form and
rate are not combined in this amendment.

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
KARST only: alfak takes one rate (rate note 3.1, row K13). **The `W-uni` truths are made through the
same per-chromosome path as the other truths** (22 equal rates given to the simulator), so that the
truths differ in the rule alone.

### 4.2 Study patches (rate note section 3; the package is not changed)

The column "Rate note" gives that note's row labels.

| Piece | What it does | Rate note |
|---|---|---|
| Kernel and self probability | A second study copy of the package (HEAD plus `R/kn_l2d_rate.patch`, its own library, no form patch in it): the functions `sparse_division_kernel` (edge probabilities of one division) and `sparse_joint_self_probability` (the chance that a division changes nothing) take 22 weights. The input rate stays one number, the plain mean | K2, K5, P1 |
| How the weights travel | As an attribute on the one-number rate, so that prediction, `as_alfak` and a rebuilt fit find them; and a guard that stops when a fit's recorded rule and the active weights differ | P2, O6, R5 |
| Prediction and `as_alfak` | Follow the two functions above. The study's maps use `correct_efflux = TRUE`, so the export is on the path | K6 to K9, K12 |
| Fit plug-in | A new plug-in attaches the weights and writes the rule into the fit record. `R/kn_e2_fit.R` is not edited | K12 |
| Generators | Both simulators take a rate per chromosome already. A new population task passes it; the rule enters the population id and the seed key; a new population table | G1 to G7, O7 |
| Truth objects | RECORD_SPEC section 3 says the field `rate` of a truth object is computed with the one-number rate `beta_own`. Under a rate per chromosome the truth must use the population's 22 rates. Found by this amendment from the specification; the note of step M1.1 settles it in code, and section 4.3 has a gate for it | new point |
| Forecast engine | Today's engine takes one rate. A matching engine draws each copy of chromosome c with its own rate. Two routes (rate note 3.4): (E-a) the study's patched alfak simulator with the surrounding steps rebuilt, or (E-b) the same extension applied to the engine's own build, as a third study library | E1 to E4, T7 |
| Records | The three one-number fields stay and mean the plain mean. New fields per role: rule name, the 22 weights as used, the vector as given for `W-user`, the sha256 of the length table. The fit rule goes where the arm goes in the fit id, not into the seed key, by the same route and with the same stop as section 3.1 ("Seed"). A forecast run records the rule of its fit and of its engine | R1 to R5 |

`design/RECORD_SPEC.md` is not edited. The note of step M1.1 holds the new fields.

### 4.3 Gates before any array (rate note 6.2; a failure is a stop)

| Gate | Content |
|---|---|
| Kernel identity (rate note P3) | With all weights 1 the patched functions return the package's values bit for bit, and a patched fit equals the unpatched fit |
| Kernel law (rate note P4) | On a small domain the patched edge probabilities equal a brute-force product of the package's one-chromosome law at each chromosome's rate |
| Round trip of the weights | A fit under `W-len`, saved and read in a fresh session with the study library, gives the same `predict` and the same `as_alfak` output (same seed) as in the fitting session. With a mismatched rule active, the guard of 4.2 stops |
| Generator law (rate note G4) | The copied simulators' own check ("uniform and per chromosome" against closed form) run again on the study's build |
| Population task, old path | Called without a rule, the new population task reproduces one stored development population bit for bit |
| Truth object | For one new population per true rule, the field `rate` of the node table equals the closed form with the population's 22 rates to 1e-12 |
| Engine, old path | Called without a rule, the new engine runs today's code path and returns today's engine's forecast draw for draw on the same seeds. It shows that the wrapper leaves the old path alone. It does not test the new path |
| Engine, law of the new path | See below. With all weights 1 the new path must **not** be routed to the old code |
| Length table | Frozen from a named file with its sha256 (item T1) |

**The engine's law gate, fixed here (the note may tighten it).** A sampler that draws per chromosome
uses random numbers in another order than today's, so equality draw for draw cannot be asked of it.

1. One division against the closed form. At rate 0.01, for 3 start karyotypes the note fixes and for
   two rules (all weights 1; `W-len`): 1,000,000 divisions each; a chi-square test of the counts of
   each chromosome's outcome against the law of one chromosome at its own rate. Today's engine's
   sampler is put through the same test at weights 1. Pass: p at least 0.001 in every case. A case
   below 0.001 is run once more with a second seed and fails if it is below 0.001 again. A wrong law
   fails: under `W-len` the expected number of erring copies of chromosome 1 is 1.9 times that under
   equal rates (weight 1.905, rate note 2.4, not yet frozen): in a diploid cell about 18,000
   events more in 1,000,000 divisions (arithmetic: 2 copies × 0.01 × 1,000,000 × 0.905).
2. Whole forecasts against today's engine, at weights 1. On 3 stored development maps, 200 replicates
   of each engine with seeds of the gate's own: for the 20 most frequent karyotypes at each horizon,
   the difference of the two mean frequencies in units of its standard error. Pass: the largest
   absolute value over all comparisons is at most 4 (180 comparisons; a correct engine fails with a
   probability near 1%, and is then run once more). The note shows from today's engine's own spread
   that a rate off by a factor 1.2 would fail with probability at least 0.95, and raises the 200 if
   not.

### 4.4 Pilot first (rate note 6.4), then the core

**Pilot.** One condition, the simulator ABM-Karst only, mean rate 0.00049, nothing reused: 15
landscape units (development base seeds, through the guard); 3 true rules; 45 populations; 9
observation designs (intervals 11, 26, 70 days × depths 65, 220, 640 cells; `design/DESIGN.md` 7.6);
405 data sets; 3 fit rules; 1,215 fits; 2,565 forecast runs (1,215 with the fit's own engine, 810
references at the true rule, 540 crossings). Proposed condition: the smooth control `G-w0p8`, so
that Q1 and Q2 are read without events; the note of step M1.1 may choose otherwise with its reason.
The pilot answers Q1 and Q2 and shows whether Q3 and Q4 are worth the core.

**Timing unit.** The pilot's first base seed runs first: 3 populations, 27 data sets and their truth
objects, 81 fits, 171 forecast runs (arithmetic: 1,215 / 15 and 2,565 / 15). No measured cost exists
before it, so it is estimated at the top of the range, 3.53 CPU-h for each of its 138 tasks other
than forecasts: 494 CPU-h (arithmetic). Its sacct use gives the cost per population, per data set,
per truth object, per fit and per forecast run. The estimate for the other 14 units is logged from it
before they are submitted.

**Core** (rate note 6.2 and 6.3), only on Tao's word at stop S-M1. Two conditions (one control, one
with chromosome events), both simulators (ABM-Karst 15, ABM-alfak 5 landscapes per condition), mean
rates 5e-5 and 0.00049. If the pilot's rows are a subset of the core's, what remains is 195
populations, 1,755 data sets, 5,265 fits and 11,115 forecast runs (arithmetic: the note's totals
minus the pilot).

**Read-outs** (rate note 6.3). Per fit: fitted minus true step of every one-step neighbour of every
major, by chromosome, against the logarithm of its weight (Q1); trend coefficients, residuals and all
fitted scales (Q2); the forecast measures as paired differences between fit rules on the same data
set and seeds (Q3, Q4). The note of step M1.1 fixes thresholds and outcome rows. They must make these
outcomes equally reportable: the true rule helps; a wrong rule costs; no material difference from
`W-uni`; too little to tell; and they follow the symmetric pattern of section 3.6. **Tao approves
them by the note's sha256 at stop S-M0, before any array of stage M1 is submitted.**

### 4.5 The rate note's items T1 to T9: proposed defaults

"With approval" means: the default stands when Tao approves this file, unless he changes it then.

| Item | Proposed default | Why | Tao must answer |
|---|---|---|---|
| T1, the length table | The assembled lengths of the 22 autosomes of the human reference GRCh38, from one named public file, frozen with its sha256. Not the physical size with the unassembled short arms | Tao's prior is "linear in chromosome length"; the assembled length is one public number per chromosome. The values in the rate note are from its author's memory and are not used | **before step M1.4**: which file, and leave to download it. Best with approval |
| T2, the mean | The plain mean over the 22 autosomes of the rate per copy | Tao's wording "the input rate is the mean"; the other readings make a chromosome's rate depend on the data set (rate note 2.2) | with approval |
| T3, the rule set | Truths `W-uni`, `W-lin(3)`, `W-len`. Rules that fall with length only as the "wrong" fit rule. No other r | `W-len` is Tao's prior; 3 is the one value a source gives ("up to threefold"); the reversed rules measure the harm of a wrong rule (Q4) | with approval |
| T4, the price | No assumed price is carried into an array beyond the timing unit. Section 6 gives the planning range; the timing unit of 4.4 replaces it and the estimate is logged then | the unit costs are not in this line's records | nothing (told in chat) |
| T5, reuse of existing populations | None in the pilot. Decided for the core at S-M1 | a new population has the rule in its id and seed key, so an old one is not its pair; an existing population at 0.00049 covers about one unit in four (rate note 6.2) | **at S-M1**, for the core |
| T6, release and order | Stage M1 is released (decision (iii)). Pilot first; the core only on Tao's word at S-M1 | the pilot shows whether Q3 and Q4 are worth about four times its cost | **at S-M1** |
| T7, the engine | Leave to read the public alfakR source at f93b2d2 (the function `predict_evo` and its simulator), source code only. Route proposed: E-b, chosen for good in the note after the read | E-b keeps the engine's own code around the sampler; E-a rebuilds those steps, and each is a place to differ. Either route must pass both engine gates of 4.3 | **before step M1.1**. Best with approval |
| T8, one source read as an abstract only | Accept. No step of stage M1 rests on it | the simulation tests sensitivity, not the literature | with approval |
| T9, the default of the package | `W-uni` stays the default. A rate per chromosome would be an input the user gives. No simulation can show which rule is true (rate note section 7) | caution 3 of section 2 | **at G-L2d-2b**. Nothing in stage M1 depends on it |

### 4.6 Steps

| Step | Content | Model · effort |
|---|---|---|
| M1.1 | Design note `design/D2d_RATE_M1.md`: conditions and base seeds (names, through the guard); rules and weights; each patch of 4.2 as requirements; the truth object's rate; ids, seed keys and new record fields; how new design tables are read through the split guard with no edit of the guard (if that cannot be done: a stop for Tao); the engine route after the read of T7; the gates of 4.3 with their tests; read-outs, thresholds and outcome rows for Q1 to Q4; the comparison tables of 4.1; rows of the timing unit, the pilot and the core. Reads: this amendment sections 2 and 4; the rate note; the code at the lines its section 3 names; where the functions of its open point O7 are defined; `design/RECORD_SPEC.md` sections 1 to 7; `design/DESIGN.md` 3.3, 4 to 7; `design/E1_FORECAST_MEASURES.md` as the rate note cites it; alfakR at f93b2d2 if T7 is granted | Fable 5.2 · high |
| M1.2 | Review: every "must change" checked in code; the counts done again; can an outcome row or a gate be met or missed by construction. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| M1.3 | **Stop S-M0**: Tao approves the note's thresholds and outcome rows by its sha256. Code steps go on meanwhile; no array of stage M1 is submitted before it | Tao |
| M1.4 | Length table frozen (after T1): the file, its sha256, `design/tables/l2d_m1_lengths.tsv`, `design/tables/l2d_m1_weights.tsv`; the weights computed a second time by other code; differences from the rate note's illustrative values reported | Haiku 5.5 · low; second computation Sonnet 5.5 · medium |
| M1.5 | Code A, package side: `R/kn_l2d_rate.patch`, `R/kn_l2d_rate_plugins.R`, tests with the kernel gates and the round trip | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| M1.6 | Code B, generators and tables: `R/kn_l2d_m1_tables.R`, `R/kn_l2d_m1_population_task.R`, data-set and truth tasks for the new populations, tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| M1.7 | Code C, engine and read-outs: `R/kn_l2d_m1_engine.R`, the forecast task and its record fields, `R/kn_l2d_m1_gates.R`, `R/kn_l2d_m1_score.R`, `hpc/l2d_m1_*.sh`, tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| M1.8 | Code audit of M1.5 to M1.7 before anything is synced: each patch against the note; no package or existing study file changed; guard and isolation; ids and seeds; the new engine path is not routed to the old code at weights 1. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| M1.9 | RED: sync; builds by sbatch (rate library; engine library if E-b); the nine gates of 4.3 by sbatch; hashes | Sonnet 5.5 · low |
| M1.10 | Main session reads the gates of 4.3 and checks that S-M0 is answered. All pass: go on. One fails: stop for Tao | main session |
| M1.11 | Timing unit (4.4): estimate at the top of the range before, sacct after; estimate for the other 14 units logged | Sonnet 5.5 · low |
| M1.12 | Pilot arrays (label `l2d_m1p_<date>`), in order: populations; data sets and truth objects; fits; forecasts. One add-hours monitor per array | Sonnet 5.5 · low |
| M1.13 | Scoring by sbatch; independent re-computation of every summary number by other code | Sonnet 5.5 · low; re-computation Sonnet 5.5 · medium |
| M1.14 | Pilot report `report/REP_L2d_rate_pilot.md`: gates, counts, Q1 and Q2, what Q3 and Q4 show so far, the tables of 4.1, the measured price of the core. Number check | Opus 5.5 · high; check Sonnet 5.5 · medium |
| M1.15 | **Stop S-M1**: Tao reads the pilot report: core or not; T5 | Tao |
| M1.16 | Core arrays (label `l2d_m1c_<date>`), on Tao's word only; as M1.12; scoring; re-computation | Sonnet 5.5 · low; re-computation Sonnet 5.5 · medium |
| M1.17 | Report `report/REP_L2d_rate.md` and gate note `log/G-L2d-2b.md` | Opus 5.5 · high; check Sonnet 5.5 · medium |
| M1.18 | **Gate G-L2d-2b**: Tao | Tao |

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
| 5 | M1.2 review, fix round; then S-M0 goes to Tao | 3.5 to 3.8: build, sizing, lists, identity, checks, timing |
| 6 | none | 3.10 pilot array of stage 3; M1.4; then M1.5, M1.6, M1.7 one after another |
| 7 | M1.8 audit of stage-M1 code, fix round | 3.11 scoring and re-computation |
| 8 | 3.12 report of stage 3 | M1.9 builds and gates; M1.10; M1.11 timing unit |
| 9 | G-L2d-2a (Tao) | M1.12 pilot arrays of stage M1; M1.13 |
| 10 | M1.14 pilot report | |
| 11 | S-M1 (Tao) | |
| 12 | M1.17 report, after M1.16 | |

Stage M1 does not wait for G-L2d-2a, and stage 4's pricing does not wait for S-M1. If a stop of one
stage is open, the other stage goes on. Tao may ask for a strict sequence at approval.

**Stops.** Stage 3: S-3 (the sizing meets no n; before any new fit); the seed route of 3.1 cannot be
had without an edit; a failed check of 3.3 (step 3.9); G-L2d-2a. Stage M1: S-M0; a failed gate of
4.3 (step M1.10); the guard cannot serve the new tables without an edit; S-M1; G-L2d-2b. Standing
stops of plan section 11 apply to both: a forbidden read; a guard or isolation failure; a start check
answered yes; a hash that differs; a frozen definition that would have to change; an estimate
exceeded by more than half; free disk below 300 MiB. At a stop: an entry in `log/L2D_MAIN.md`, one
phone push as `RELAY.md` section 3 says, the same in chat, then wait.

## 6. Costs

### 6.1 Agent steps

| Stage | High-effort steps (Fable or Opus) | Sonnet steps | Haiku steps |
|---|---|---|---|
| 3 | 4: 3.1, 3.2, 3.4, 3.12; fix rounds beside | about 11: code, re-checks, runner steps, re-computation, number check | 2 |
| M1 to S-M1 | 4: M1.1, M1.2, M1.8, M1.14 | about 12 | 4 |
| M1 core | 1: M1.17 | about 3 | none |

The gate note's "about 8 agent steps, 3 at high effort" for stage 3 did not count the code audit as
a step of its own.

### 6.2 HPC CPU-hours

**No cost per fit or per population is in this line's records.** The numbers below use the rate
note's planning assumption of 1 CPU-h per fit and per population, with its range from 0.25 CPU-h to
10.60 / 3 = 3.53 CPU-h (plan F9: three tasks of another kind). They are replaced by measured costs
before any array other than the two first ones: stage 3's first array is estimated from the stored
`U0` times (3.4), stage M1's timing unit at the top of the range (4.4).

| Stage | Tasks | At 1 CPU-h per fit and population | Range | Basis |
|---|---|---|---|---|
| 3, checks | 30 identity + 180 mode fits | 210 | 53 to 742 | assumption |
| 3, pilot | at most 680 fits: core of `avg` 400 (60 of them run in the gradient check), `evt` up to 200, `bkg` 80 | 680 | 170 to 2,403 | assumption |
| 3, extension of `avg` | 0 to 536 fits, as the sizing says (cap 368 data sets, oracle arm, 2 forms) | 0 to 536 | 0 to 1,894 | assumption |
| 3, sizing and scoring | a few tasks | under 15 | | plan section 13: 10 to 25 CPU-h for all 2,828 data sets |
| **3, all** | **at most 1,426 fits** | **about 900 without the extension; about 1,440 at the cap** | **about 230 to 5,050** | |
| M1, gates | builds, law gates, 1,200 forecast replicates | under 20 | | 125 CPU-s per forecast run of 5 replicates (plan F9) |
| M1, timing unit | 3 populations, 81 fits, 171 forecast runs; 27 data-set and 27 truth tasks | 90, and the data-set and truth tasks | logged at the top: 494 | assumption |
| M1, pilot (timing unit included) | 45 populations, 1,215 fits, 2,565 forecast runs | 1,349 | 404 to 4,541 | rate note 6.4 |
| M1, core (after S-M1) | 195 populations, 5,265 fits, 11,115 forecast runs | 5,846 | 1,751 to 19,678 | rate note 6.4 minus the pilot |

Not in the rate note's count and not in the two rows below the timing unit: the data-set tasks and
the truth-object tasks of stage M1 (405 each in the pilot, 2,160 each in all). The timing unit
measures them.

Stage 3's fits against the gate note's 430: plus 180 (mode check), plus up to 200 (`evt`), plus 80
(`bkg`), plus 0 to 536 (extension).

**Disk.** New fits, populations and forecasts stay on RED. The Mac mirrors summaries only, under
20 MB per label (plan section 13). A temporary library for unit tests is removed after the tests.

## 7. Numbers this amendment fixes or uses, and their kind of evidence

| Number | Value | Kind |
|---|---|---|
| Tolerance t of the cost test: sides without data; sides with data | 0.05; 0.02 | amendment's choice, the band of plan 7.2 and clause 3 of plan 8.2 |
| Row `fail`; row `open` (counts) | more than 5% failed fits; fewer than 10 bases or 200 one-sided units | amendment's choice; 200 from plan 7.2; 10 from stage 1's flag |
| Sizing: values of n; targets; subsamples; cap | 4, 6, 8, 12, 16; half-width 0.04 and 0.015; 200; 16 per base, 368 data sets | amendment's choice; 368 = 16 × 23 |
| "Too little" for Tao's point on `evt` | fewer than 100 units or 5 base landscapes | amendment's choice; 5 from plan 7.2 |
| Strata: core of `avg`, `evt`, `bkg`; check set | 100, up to 100, 40; 15 | amendment's choice; 100 from form note C4.3 |
| Gradient check | steps 1e-3 and 1e-4; bound 1e-4 · max(1, \|g\|) | amendment's choice (section 3.3 gives the reason) |
| Rebuild check | 1e-8 | amendment's choice |
| Mode check: extra starts; "lower"; stops | 4; by more than 0.01; 3 of 15 beyond `U0`, or 3 of 15 for `U0` | amendment's choice |
| First array's estimate | stored `U0` time × 2 | amendment's choice |
| Engine law gate | rate 0.01; 1,000,000 divisions; 6 cases and today's sampler; p at least 0.001; 3 maps, 200 replicates, 20 karyotypes, largest value 4; factor 1.2 at power 0.95 | amendment's choice; 180 = 3 maps × 3 horizons × 20 |
| Truth gate | 1e-12 | amendment's choice |
| Stage 1: main ratio; bases; one-sided units | 0.981 [0.957, 0.988]; 23; 22,594 | simulation (`log/G-L2d-1.md` section 1) |
| Stage 1: event neighbours | 612 units, 11 bases; wrongly low 0.147 against 0.029 | simulation (form note C4.2) |
| Stage 1: later karyotypes wrongly low | 0.094 against 0.155 | simulation (form note C4.2) |
| Share of event-neighbour units | 2.7% | arithmetic, 612 / 22,594 |
| Stage 1's data sets; dropped | 2,970 planned; 2,828 kept: 895, 669, 658, 293, 313; 142 dropped, 140 at lit3 | simulation (stage 1 report, section 7) |
| Fits of stage 3 | 30; 60; 180; 400; 200; 80; 536; 1,426 in all at most | arithmetic of section 3; 536 = (368 − 100) × 2 |
| Unit cost of a fit and a population | 0.25, 1, 3.53 CPU-h | assumption (rate note 6.4); 3.53 = 10.60 / 3, plan F9 |
| A forecast run | 125 CPU-s, 5 replicates, 3 horizons | HPC record (plan F9, upper value); rate note 6.3 |
| Stage M1 pilot | 15; 45; 405; 1,215; 2,565; 89 CPU-h of forecasts; 1,349 CPU-h | rate note 6.4 (arithmetic there) |
| Timing unit | 3; 27; 81; 171; 138 tasks; 494 CPU-h at the top | arithmetic: the pilot / 15; 3 + 27 + 27 + 81; 138 × 10.60 / 3 + 6 |
| Stage M1 core remainder | 195; 1,755; 5,265; 11,115; 5,846 CPU-h | arithmetic, rate note 6.3 and 6.4 minus the pilot |
| r of `W-lin(r)`; ratio of the longest to the shortest autosome; weight of chromosome 1 under `W-len` | 3; 5.33; 1.905 | literature, one source (plan F8); the last two from the rate note author's memory, not frozen |
| Mean rates; designs | 5e-5, 0.00049; 11, 26, 70 days × 65, 220, 640 cells | `design/DESIGN.md` 7.6; rate note 6.2 |

## 8. Files this amendment will create

Stage 3: `briefs/L2D_3.*.md`, `log/L2D_3.*.md`; `design/D2d_PLUGIN.md`; `R/kn_l2d_form.patch`,
`R/kn_l2d_form_plugins.R`, `R/kn_l2d_form_checks.R`, `R/kn_l2d_pilot_size.R`,
`R/kn_l2d_pilot_select.R`, `R/kn_l2d_pilot_score.R`, `R/tests/test_kn_l2d_form.R`,
`hpc/l2d_form_*.sh`; `results_hpc/l2d/l2d_s3_<date>/` (sizing table, lists, protocol hash file,
summaries); `report/REP_L2d_stage3.md`; gate note `log/G-L2d-2a.md`.

Stage M1: `briefs/L2D_M1.*.md`, `log/L2D_M1.*.md`; `design/D2d_RATE_M1.md`;
`design/tables/l2d_m1_*.tsv`; `R/kn_l2d_rate.patch`, `R/kn_l2d_rate_plugins.R`,
`R/kn_l2d_m1_tables.R`, `R/kn_l2d_m1_population_task.R`, `R/kn_l2d_m1_engine.R`,
`R/kn_l2d_m1_gates.R`, `R/kn_l2d_m1_score.R`, their tests, `hpc/l2d_m1_*.sh`;
`results_hpc/l2d/l2d_m1p_<date>/`, `results_hpc/l2d/l2d_m1c_<date>/`;
`report/REP_L2d_rate_pilot.md`, `report/REP_L2d_rate.md`; gate note `log/G-L2d-2b.md`.

Both: new rows in `isolation/LEDGER_L2d.tsv` (one per number of section 7), entries in
`log/L2D_MAIN.md`, `log/L2D_hpc_estimates.md`, `log/L2D_hpc_actual.md`. Study libraries on RED: the
form library, the rate library, and with route E-b the engine library; each in its own folder under
the study's folder. Slurm job names begin with `kn2_l2d_`. A later version of any file is a new file
(`_Ver2`, `_r2`).

## 9. What Tao is asked, and when

**Tao answers with approval of this file** (a default stands unless he changes it):

| Item | Default | Needed before |
|---|---|---|
| Pilot of stage 3: strata `evt`, `bkg`, mode check | all three kept | step 3.1 |
| Extension of `avg` if the sizing asks for it | allowed up to the cap: 16 per base landscape, 368 data sets, oracle arm, at most 536 more fits | step 3.6 |
| Tolerances of the cost test | 0.05 at sides without data, 0.02 at sides with data, symmetric; `fail` above 5% | step 3.1 |
| T1, length table | GRCh38 assembled autosome lengths, one named public file; leave to download it | step M1.4 |
| T7, engine | leave to read alfakR's source at f93b2d2; route E-b proposed | step M1.1 |
| T2, T3, T8 | plain mean; truths `W-uni`, `W-lin(3)`, `W-len`, reversed rules only as the wrong fit rule; the abstract-only source accepted | step M1.1 |
| Order | section 5 (stage M1 beside stage 3), not a strict sequence | slot 3 |

**Later:**

| When | What |
|---|---|
| S-3, only if the sizing meets no n | run at the cap, a larger size, or no pilot |
| S-M0, after the review of stage M1's note | its thresholds and outcome rows, by its sha256; before any array of stage M1 |
| G-L2d-2a, after stage 3 | whether stage 4 starts, with which form, at the measured price |
| S-M1, after stage M1's pilot | whether the core runs; T5 (reuse) |
| G-L2d-2b, after stage M1 | whether a rate per chromosome becomes an input, with which rules; T9 (the default) |

## 10. What changed from the first draft (review `log/L2D_A1_review.md`)

| Finding | Severity | Answer | Where |
|---|---|---|---|
| 1. Gradient tolerance near zero | must fix | fixed: absolute and relative bound, two step sizes, `U0` as control, reasons | 3.3, 7 |
| 2. Row `none` may be out of reach; tilt of the rule | must fix | fixed: sizing before the lists, rule for n, cap for Tao, stop S-3; words per ratio by one symmetric rule; `cost` and `help` mirrored, row `mixed`; the one asymmetry left is stated with its reason | 3.2, 3.6, 9 |
| 3. Engine identity gate | must fix | fixed: old-path identity, and a law gate of the new path against the closed form and today's engine, with tests and tolerances | 4.3, 7 |
| 4. Identity precondition, nodes | should fix | fixed: hashes compared before submission; node policy | 3.3 |
| 5. Identity through the new plug-in | should fix | fixed | 3.3 |
| 6. Checks not computable from records | should fix | fixed: fields in `extra`, checks in the fit's session, timed apart | 3.1, 3.4 |
| 7. "Lower objective" without a tolerance | should fix | fixed: 0.01; a stop also when `U0` itself shows it | 3.3 |
| 8. Where a form can act | should fix | fixed: splits beside every row | 3.5, 3.6 |
| 9. Failed fits fall into `open` | should fix | fixed: row `fail`; the frame's condition in the limits | 3.2, 3.6 |
| 10. `U1` and `as_alfak` | should fix | fixed: form in the fit's settings; rebuild check | 3.1, 3.3 |
| 11. Seed key without a runner edit | should fix | fixed: order of routes and a stop | 3.1, 4.2 |
| 12. No reading step before M1's first array | should fix | fixed: step M1.10 | 4.6 |
| 13. Two missing gates of M1 | should fix | fixed: round trip, truth object | 4.3 |
| 14. M1's thresholds not shown to Tao | should fix | fixed: stop S-M0 | 4.4, 4.6, 9 |
| 15. First arrays estimated on an assumption | should fix | fixed: stored times × 2; top of the range | 3.4, 4.4, 6.2 |
| 16. HPC wording | remark | taken: `--time`, CPU-h defined, three libraries, one library per task | words, 2, 8 |
| 17. Wording that leans | remark | taken | 3.2, 3.6 |
| 18. Unit tests on the Mac | remark | taken: temporary library | 2, 3.3, 3.7 |
| 19. `W-uni` truths | remark | taken: same per-chromosome path | 4.1 |
| 20. Side status | remark | taken: primary status only | 3.2, 3.5 |
| 21. Laplace check | remark | taken: a health check, said so | 3.3 |
