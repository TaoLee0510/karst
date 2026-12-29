# L2d, Amendment 3 | Stage 6 (`U3`: a trend form that uncouples gain and loss at every major karyotype, with a pilot) and stage C (landscapes with a set coupling, read as a curve)

Written by agent `L2D_A3` (claude-fable-5-2, high effort) on 19 December 2026, 22:24 EST. First draft,
for the review. Status: **proposed**. Nothing in it starts until Tao approves this file by its sha256.

STUDY = `/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433`. Paths are relative to it.
The package is `/Users/4482173/Documents/GitHub/karst`, HEAD `db9893c1`. It is not changed.

It amends `PLAN_L2d.md` (sha256 `16103433…d2`, "the plan"), `PLAN_L2d_AMENDMENT_1_r2.md` (`ff4d9830…`,
"amendment 1") and `PLAN_L2d_AMENDMENT_2_r2.md` (`ea1f7294…`, "amendment 2"). None is edited. It adds two
stages, **stage 6** and **stage C**, and two gates, **G-L2d-3a** and **G-L2d-3b**. Stage M1 (amendment 1
section 4) is not changed; section 10 below only orders the stages.

**What the author read.** The plan (sections 2, 5, 10 to 14); amendments 1 and 2; `briefs/COMMON.md`; the
gate notes `log/G-L2d-2.md` and `log/G-L2d-2a.md`; `report/REP_L2d_stage4_Ver2.md` (`0d2ece44…`, "the
stage-4 report"); `report/REP_L2d_stage3_Ver2.md` (`f784df87…`, "the stage-3 report") sections 1 to 4, 6, 7;
`design/D2d_FORM_r5.md` (`2a559d9d…`, "the form note") sections 0 and A1 to A7; `design/D2d_PLUGIN_r3.md`
(`6b0fd873…`, "the plug-in note") sections 0 to 3, 7 to 10, 12, 13; `design/D2d_STAGE4_r2.md`
(`9e2ca13a…`, "the stage-4 note") sections 3.1, 3.2 and 8.1; the two lists of the code sets in force and
the comment headers of the files they name; file names under `R/`, `hpc/`, `design/`, `landscape/`. After
two additions to the brief by the main session, also: `report/REP_L2d_profile_Ver2.md` (`32f71ec0…`, "the
stage-1 report") section 3.2; `landscape/DEFINITION.md` (`6adcc60e…`, "the landscape definition") sections
0 to 5, 8, 10, 11; `design/DESIGN.md` (`d26863c7…`, "the design note") sections 1, 2.6, 3.1 to 3.3, 7.6 and the
first part of 10. No result table, no fit or forecast record, no table with a `split` column, no main log,
no log, brief or report of O-L1e (the separate line on the residual prior) was opened. Every number below
comes from one of the files named here. **Not read, and needed:** stage M1's measured costs per
population, data set and truth object; no file given to the author holds them (section 11.3). Start
check: no line of the memory index holds a finding from real data.

Words used below, once:

- **Trend forms.** `U0`: the package's default trend. Per chromosome one dosage coefficient and one
  curvature coefficient, two fitted prior scales. Data at one side of a chromosome also move the fitted
  value at the other side. `U2`: per chromosome one coefficient for copies above a reference karyotype
  and one for copies below it, independent priors, one scale. `U1` (one shared scale) was tested in stage
  3 and is not used here. **`U3`**: the new form of this amendment, defined in section 3.
- **Reference, r**: under `U2`, the karyotype with the most cells over both time points. r_c is its copy
  number of chromosome c.
- **Major karyotype** (the stage-4 report's term): a karyotype that holds many cells. The fit's domain is
  the majors and their one-step neighbours (form note A1.1). The exact rule is stage 1's (its profile note,
  section 3.1, as the plug-in note section 1 cites it); the note of step 6.1 quotes it word for word.
- **Unit**: one data set, one major K, one chromosome c, with both one-step neighbours (one copy of c
  more: the gain side; one copy less: the loss side). **Informed side**: its neighbour has at least one
  cell. **One-sided unit**: exactly one informed side; the other is the "side without data".
- **Step**: fitted or true value of a side minus that of its major, on the log birth scale.
- **Coupling**: how far the gain step of a unit tells its loss step. −1: a loss undoes exactly what a
  gain does (straight-line dosage). 0: the two say nothing about each other. Above 0: both tend to move
  the same way (an optimum copy number). **True coupling, ρ**: this in the simulated truth; stage 1
  measured it as −0.531 [−0.618, −0.385] in its main cell (its measure M3, column `m3_split`). **Fitted
  coupling, κ**: the same in the fit; −0.700 for `U0` in the main cell (measure M2).
- **Hinge**: the copy number of chromosome c at which `U2` changes from its "below" coefficient to its
  "above" coefficient. It is r_c. A unit (K, c) is **at the hinge** when K_c = r_c and **off the hinge**
  when K_c ≠ r_c (section 3.1).
- **Arms.** Oracle arm: the fit is given the population's own missegregation rate. Default arm: 5e-5.
- **Rate sets.** lit1, lit2, lit3: the generating rates 1.1e-4, 4.9e-4, 2.2e-3. r1: the control rate 5e-5.
- **Groups.** `iso`, `chr`, `ctx`: stage 1's development groups (no events, chromosome events, context
  events). `bg-G`, `bg-MG`: the two background conditions (`G-w0p8`, a single smooth wave field;
  `MG-J3-P4-g`, a patchy mixture). **Base**: one simulated base landscape (one base seed).
- **Driver event**: in the study's landscapes, a multiplier of fitness (×1.3 or ×2) that acts on one
  side of one chromosome (a chromosome event) or in one region (a context event).
- **ABM-Karst, ABM-alfak**: the study's two simulators of cell populations. **Landscape code**: the C++
  header `landscape.h` and its R side, which both simulators use to compute a karyotype's fitness.
- **Pilot strata of stage 3.** `avg`: 16 data sets per base from `iso`, `chr`, `ctx` (368 data sets; its
  first 100 are the "core"). `evt`: 100 data sets with a one-sided unit whose informed side is next to a
  driver event (Tao's point). `bkg`: 40 data sets from the two backgrounds. **Check set**: 15 data
  sets of the core.
- **Cu, Ci**: root mean square error of a form's fitted steps over that of `U0`, at sides without data
  (Cu) and at sides with data (Ci). Above 1 means the form is further from the truth.
- **M4**: stage 1's measure: the fit's error at the side without data over the error of "level only"
  (the median fitted step of the major's neighbours without data). Below 1 means the fit's borrowing
  from the informed side helps. **Wrongly low**: fitted step minus true step at most −θ, θ the data
  set's large-step threshold.
- **Package D's measures**: the study's landscape scores per fit. **Package E**: the study's forecast
  package (engine: alfak-dev's `predict_evo`, 5 replicates, horizons 11, 26, 70 days). **`K0`**: package
  E's stored forecast of the stored `U0` fit. **`T`**, **`N`**: its stored forecasts from the true
  landscape and the neutral one.
- **Stored `U0` fit**: the stage-2 default fit of the same data set and arm. It is never run again,
  apart from an identity check.
- **`as_alfak`**: the package's export of a fit to alfak's file format; the study's maps come from it.
- **RED**: the HPC `red.moffitt.org`. **CPU-h**: Slurm's CPU time from sacct.
- **S-3**: the stop of stage 3 where Tao ruled that "no material difference" is judged at sides without
  data.

## 1. Tao's decisions that this amendment carries out

From `log/G-L2d-2.md` section 4 (2026-12-19 22:01 EST):

| Item | Decision |
|---|---|
| (a) | a2: `U0` stays the default. `U2` is kept as an optional form for a later implementation plan. That plan is not part of this line; the package is not changed in this line |
| (b) | **Yes**: a form that uncouples gain and loss at **every** major karyotype is wanted. Tao's reason is biological: no inference from a gain to a loss of the same chromosome. It starts again at a design note, after this amendment is approved |
| (c) | Combining a trend form with an outcome of O-L1e: later, after O-L1e's gate |

From Tao in chat, as the main session gave them to the author in two additions to the brief:

| When | Decision |
|---|---|
| 2026-12-19 22:07 EST | "It looks like I need a new landscape with decoupled effects": a new landscape is wanted in which gain and loss are uncoupled, so that a form like `U3` is tested where uncoupling can matter |
| 2026-12-19 22:11 EST | "Agreed. Make the correlation adjustable along a curve": the landscape's coupling is a **set parameter with several levels**, and the result is read as a **curve**. This is fixed. The exact levels, the number of landscapes per level and the use of driver events are proposed here with defaults (section 12) |

This amendment releases: for `U3`, a design note, a plug-in with its checks and a pilot on stage 3's
pilot rows (stage 6); for the landscapes, a definition note, their code in a study copy, their
qualification, populations, data sets and truths in both simulators, and fits of `U0`, `U2` and `U3` on
them (stage C). It does not release a run of `U3` on all of stage 1's data sets, and no forecasts on the
new landscapes. Both are priced at the gates.

## 2. What stays fixed

- **Everything of plan section 2.** The package is not changed. No commit, no push. Development
  simulations only; no real data and no result on real data; no sealed input. **Real data stay test
  data only.** The line is exploratory and its intervals are not confirmation. The residual prior is the
  default Gaussian. O-L1e's files are not written, its results are not read, its gates are not waited
  for.
- **Amendments 1 and 2**, wherever this file does not say otherwise: the author rule (the main session
  writes each brief from the plan's and the amendments' text only; agents start clean; author is never
  auditor); the split guard; new files only, add-only sync; the compute rules of `briefs/COMMON.md`
  (sbatch only; nothing multi-core or longer than 15 minutes on a login node; one fit, one population or
  one forecast run per task; no throttle; `--qos=xxlarge`; `--time` at most 12:00:00; one add-hours
  monitor in qos small for 3 days per array; NODE_FAIL never resubmitted; an estimate logged before
  every submission and sacct use after; no CPU-hour cap); every task loads exactly one study library by
  its path; at most one heavy R process on the Mac for this line.
- **The results of stages 3 and 4 stand.** `U2`: row `none` in the fits and in the forecasts; `U1`: row
  `none`. Neither is fitted again on the existing data sets, except 30 `U2` control fits (section 5.3).
  The library `lib_l2d_form`, its patch and its plug-in are not rebuilt, not edited, not overwritten.
- **The study's landscape code, simulators, design tables and stored populations are not edited.** Stage
  C works on a study copy with a patch, built apart, as stage M1 did for its rate patches.
- **Tao's decisions of section 1.** `U0` stays the default whatever stages 6 and C find. `U3` is
  study-only.
- **Models** as plan section 5. The main session is Opus 5.5 at high effort.
- **Three cautions.** They go into every brief, note and report of stages 6 and C.
  1. No form is expected to win. Every outcome row of sections 6.4, 6.5 and 8.6 is equally reportable,
     row `fail` included. None is a failure of a stage.
  2. A simulation shows how a form behaves on landscapes that were built in a certain way. The study's
     landscapes hold no general direction between loss and gain, and they hold a true coupling of about
     −0.53. On them a form that uncouples can show a cost. A landscape with another coupling is an
     assumption of ours; a gain found on it follows from that assumption. Section 4 gives the numbers.
  3. Which coupling real cells have is a question of biology. No row and no curve answers it.
- **Names.** Form `U3`. Stage 6 with steps 6.0 to 6.17, stops **S-6a** (Tao approves the design note;
  before any code of the form), **S-6b** (a failed check before the pilot), **S-6c** (a failed forecast
  start check, or many failed fits), **S-6d** (a failed defect check of the scoring), gate **G-L2d-3a**,
  label `l2d_s6_<date>`. Stage C with steps C.1 to C.18, stops **S-C0** (Tao approves the landscape
  definition; before any landscape code), **S-C1** (after the qualification and the timing unit; before
  the population arrays), **S-C2** (a failed gate or defect check), gate **G-L2d-3b**, label
  `l2d_cpl_<date>`. The letter T still names no route.

## 3. What `U3` must do, and what is left to its design note

### 3.1 Where `U2` uncouples, exactly

The stage-4 report says that `U2` "uncouples only at its reference", which holds 24% of the one-sided
units (8,375 of 34,801). That sentence is a simplification by karyotype. The form note (A3.3) gives the
exact statement. `U2`'s columns for chromosome c are up_c = max(k_c − r_c, 0) and down_c = max(r_c − k_c, 0).
So, for a unit (K, c), shell term apart:

| Where the major K sits at chromosome c | Gain step | Loss step | Before data |
|---|---|---|---|
| K_c = r_c (at the hinge) | u_c | d_c | independent: **uncoupled** |
| K_c above r_c (off the hinge) | u_c | −u_c | one coefficient: **tied**, slope −1 |
| K_c below r_c (off the hinge) | −d_c | d_c | one coefficient: **tied**, slope −1 |

u_c and d_c are `U2`'s two coefficients of chromosome c. Three things follow.

1. `U2` uncouples **per chromosome**, not per karyotype. A major other than the reference is uncoupled
   at every chromosome where it has the reference's copy number. It is tied only at the chromosomes
   where it differs from the reference.
2. So the true share of units that `U2` uncouples is **above 24%**. How far above is not in the stage-4
   tables: they split units by "the major is the reference" against "another major", not by K_c = r_c.
   Step 6.0 (section 5.1) counts it from the stored tables.
3. At a unit off the hinge the tie is strict. If K is one copy of c above r, the loss side of K is r
   itself, a major with many cells. `U2` then puts at the gain side of K the step from r to K again,
   with no trend uncertainty (form note A3.3: "stronger than `U0`, which leaves 2σq"). `U0` does the
   same in the mean when the two majors have equal weight (form note A1.4: slopes −1 and +1 "whatever
   the scales are"). These are the units where an inference from one side to the other is strongest,
   because the informed side is a major. `U2` does not remove it there.

### 3.2 What "uncouple at every major" means

**Requirement R1 (the definition).** Take any data set, any major K of it and any chromosome c. Before
data, given the prior scales, the trend's gain step and the trend's loss step of (K, c) are independent
(zero prior covariance, shell term apart). This holds at the hinge and off the hinge, whatever the
centre of the data is, however many majors there are, and also when one of the two sides is itself a
major.

What R1 says about each form: `U0` fails it at almost every unit (form note A1.3: the covariance is
(1 − 4x²)σq² − σb², x the offset of the major from the centre). `U1` meets it only at x = 0. `U2` meets
it at the hinge only. `U3` must meet it at every unit.

What R1 does not ask, and the note must say for the form it proposes:

- R1 is about the prior. After the fit, two sides still share the fitted level, the fitted scale and
  the intercept. That is not a coupling of gain against loss.
- R1 allows one side to learn from **the same side of the same chromosome** at another major with the
  same copy number. `U0` and `U2` both do that through additivity (form note A1.7, item 2).
- R1 does not settle one case, which is Tao's to rule on (design choice D1 below): the same change of
  copy number seen from its two ends at two different majors.

### 3.3 What `U3` must keep

| # | Requirement |
|---|---|
| R2 | **Off means `U0`, bit for bit.** The form argument's default is `U0`. With the default, the study copy gives the stored default fit with `identical()` on the ten fields of stage 3's identity check |
| R3 | **`U2` is untouched.** The new study copy still holds `U2`. A `U2` fit through it equals stage 3's record of the same fit id on the same fields |
| R4 | **The form reaches every rebuild.** The form and everything needed to build its columns again are stored in the fit's settings and in the fit record. The rebuild, prediction outside the domain and the draws of `as_alfak` build the design from the stored values, and a stored value that differs from the recomputed one is a stop (plug-in note 2.3, 2.4) |
| R5 | **Refusals as in stage 3.** Held-out folds of `as_alfak` under `U3`, data with more than two time points, a replaced design in a rebuild: each stops with a clear message and has a unit test |
| R6 | **No change in C++** unless the note shows one is needed. If one is needed: a stop for Tao before any code, because the identity of the compiled library with stage 2's (stage-3 report 4.1) would be lost |
| R7 | **Common random numbers.** A `U3` fit uses the stored default fit's seed key. The form is in the fit id, never in a seed key |
| R8 | **One major gives `U2`.** In a data set where every major has the reference's copy number at every chromosome, `U3` and `U2` are the same model inside the domain. The note says how exact the identity is (bit for bit if the two designs are identical matrices) and makes it a check |
| R9 | **A structure check on every fit**, as in stage 3, extended to what `U3` stores |

### 3.4 Candidates the note must weigh

The note of step 6.1 weighs at least these, derives R1 for the one it proposes, and says why the others
are not proposed.

| Candidate | What it is | For | Against |
|---|---|---|---|
| **I, independent level steps** (the form note's own third shape, A3.3, "independent increments") | Per chromosome, every one-copy step between two neighbouring copy numbers seen in the domain has its own coefficient, with independent priors. The trend stays a sum over chromosomes of one function of the copy number | Meets R1 at every unit: the gain step of (K, c) is the step above K_c, the loss step is the step below it, and they are two coefficients. No reference is needed for the fit. With one major it is `U2` (R8). The columns of `U0` and of `U2` both lie in its column space inside the domain | More coefficients: 44 plus, per chromosome, the spread of the majors' copy numbers. The set of copy numbers must be stored and rebuilt. No dosage: a second gain learns nothing from the first. Copy numbers outside the fitted set have no coefficient (D4) |
| **L, local sides** | Gain and loss coefficients are counted from the **nearest major**, not from one reference. Either shared over majors (44 coefficients) or one pair per major | Meets R1 and also cuts the case of D1: a gain seen at one major says nothing about a loss at another | The trend is no longer a sum over chromosomes. "Nearest major" enters the design, with ties, and changes between folds. The differences between majors need a model of their own. Prediction two steps out needs a rule. Much more code must follow |
| Partial forms | `U0` or `U2` plus extra free terms; a wider curvature scale; `U1` | Small changes | They weaken the tie and do not remove it. R1 fails. **Not candidates** |

A derived point the review must check (new here, unverified). If the trend stays additive over
chromosomes, R1 at a major with copy number n of chromosome c says exactly this: the step from n − 1 to n
and the step from n to n + 1 have independent priors. So every additive form that meets R1 has
independent priors for the two steps that meet at any major's copy number. Candidate I is the simplest
such form. Ties between steps that do not meet at a major (a gain and the next gain but one) are not
forbidden by R1; the note names what it does with them.

### 3.5 Open design choices, with candidate answers and a proposed default

The note settles each from mathematics and from the package's code. It does not settle any of them from
a simulated score: choosing a form because it scores well on these landscapes would fit the form to the
simulator (form note A3.3 gives the same reason against the plateau shape). Items marked **Tao** are
decided by Tao at stop S-6a.

| # | Choice | Candidate answers | Proposed default and why |
|---|---|---|---|
| D1 (**Tao**) | The same change of copy number seen from two ends. Major K has n copies of c; major K′ has n + 1. The gain step of K and the loss step of K′ are the same step, read forwards and backwards. Does Tao's rule forbid using one for the other? | (a) No: it is one step, not an inference from a gain to a loss. Candidate I. (b) Yes, also across karyotypes. Candidate L | **(a), candidate I.** When K′ is K plus one copy of c, the two steps are the same pair of karyotypes and the statement is an identity. When K and K′ also differ elsewhere, it is the additivity over chromosomes that the trend has always had; the residual term still fits what is not additive where there are cells. (b) gives up the additive trend and costs far more code. The note counts, from the data alone, how many one-sided units are of this kind, so that Tao sees what (a) leaves in |
| D2 | Scales | (a) One scale for all step coefficients, prior mean of its log at log(0.01·√2), as `U2`. (b) Two scales, by direction away from the reference | **(a).** A first step has the same prior as under `U2`, so `U3` against `U2` differs in the coupling alone, and R8 holds. A shared scale lets the size of gains inform the size of losses, not their sign; the note says so plainly. (b) needs two scales from few informed sides each (form note A3.3) |
| D3 | The reference of the parameterisation | The dominant karyotype, as `U2`; or none | **The dominant karyotype.** Under candidate I it only fixes which karyotype the intercept describes and the signs of the columns. The note shows what in a fit depends on it (the intercept's prior) and how much |
| D4 (**Tao**) | Copy numbers outside the fitted set (prediction outside the domain, the map of `as_alfak`, so the forecasts and package D's scores two steps from the data) | (a) Continue the outermost fitted step of that side, as `U2` does: a gain continues a gain, a loss a loss. (b) No further step in the mean, with the prior variance of an unseen step added: what the model's own prior says. (c) Shell term only | **(a) for the pilot.** With (a), `U3` and `U2` give the same map wherever every major has the reference's copy number, so the pilot changes one thing at a time: the tie off the hinge. (a) infers from a gain to a further gain, never from a gain to a loss. (b) is the consistent reading of independent steps and is the natural rule if `U3` is ever proposed for the package; it changes two things at once against `U2`. The note says whether the same fit can be exported under both rules at no new fit, and at what forecast cost |
| D5 | Does a design whose number of columns differs between data sets break any code on the fit, rebuild, prediction or `as_alfak` path? | Settled from the code, as question Q7 was in stage 3 (plug-in note 2.7) | No default. If a path assumes 2 × 22 trend columns and cannot follow by data alone: a stop for Tao before any code |
| D6 | Steps that only appear in a sum (two majors three or more copies apart at one chromosome) | Keep each as a coefficient with its prior; or merge them | The note decides and shows the fit is well posed |
| D7 | Redundancy with the shell term and the intercept | As form note A2.1 for `U2` at one major; derived again for several majors | The note derives it |
| D8 | The start values of the mode check | Four extra seeded starts, at least one off every line of symmetry of the form (amendment 1, 3.3) | The note fixes them for `U3`'s variable number of coefficients |
| D9 | What is stored | The form, the reference, the per-chromosome set of copy numbers; each recomputed and compared at every rebuild | The note names the fields; `trend$reference` keeps its present meaning |

Limits the note carries forward unchanged: the calibrated standard deviation uses constants fitted on
`U0` fits (plug-in note 2.8); held-out folds and series data are refused (R5).

## 4. What the simulations can and cannot show

### 4.1 Direction and coupling are two things

- **Direction.** Is a loss worse than a gain on average? The study's landscapes hold no such general
  direction (plan F7). Nothing about a direction can be learned from them.
- **Coupling.** At one karyotype, does the true gain step of a chromosome tell the true loss step of
  the same chromosome? In the study's landscapes it does. They are built from smooth wave fields
  (landscape definition sections 1 to 4), so a gain step and a loss step tend to have opposite signs.
  Stage 1 measured the true coupling at −0.531 and `U0`'s fitted coupling at −0.700 in its main cell.

"The conclusion is set when the simulator is set up" means this. The simulator is the pair of programs
that grow a cell population on a landscape (ABM-Karst, ABM-alfak) together with the landscape they are
given. The true coupling of every simulated population was fixed when the landscape families were
defined (the landscape definition of 5 December 2026 and the design note of 5 and 6 December), for
reasons that had nothing to do with coupling. Every later fit inherits it.

### 4.2 Why uncoupling has cost so far, in numbers

Form note A5. λ is the share of an informed side's deviation that the fit believes, between 0 and 1.

- A fit that carries the informed side across with slope κ has, at the side without data, a mean square
  error of V · (1 − λ · (2κρ − κ²)). A form that predicts the level has V.
- So borrowing beats the level exactly when 2κρ is above κ²: when the true coupling has the fit's sign
  and is more than half as strong as the fitted one. Here 0.531 is above 0.350. Borrowing is right on
  average on these landscapes.
- With stage 1's numbers the ratio fit / level is √(1 − 0.2534 · λ), which is the measured M4 of 0.981
  at λ = 0.149. A form that gives up all borrowing should then be about 1 / 0.981 = 1.019 times worse at
  sides without data. Stage 4 measured 1.023 for `U2` (1.0275 on the units of M4). The cost seen in
  stages 3 and 4 is the size the algebra gives.

So the cost is a consequence of how the landscapes were built. It is not a finding about chromosomes.

**What the stored results already hint**, for the reader only (cells differ in more than their coupling,
and two of them have few bases): where the true coupling is stronger, `U2` cost more.

| Cell (oracle arm, lit1 to lit3) | True coupling, stage 1 (`m3_split`) | Cu of `U2`, stage 4 |
|---|---|---|
| `bg-G` | −0.981 | 1.127 [1.017, 1.199], 7 bases |
| `chr` | −0.675 | 1.021 |
| `iso` | −0.637 | 1.021 |
| `ctx` | −0.448 | 1.015 |
| `bg-MG` | −0.284 | 1.006 [0.993, 1.045], 12 bases |

### 4.3 What stage 6 (the pilot on the study's own landscapes) can and cannot show

It can show: what `U3` costs on landscapes with a true coupling near −0.53, at sides without data, at
sides with data and in forecasts, beside `U2` and `U0` on the same data sets and random numbers; whether
`U3` fits where `U0` fits; and what happens at the units off the hinge, the only place where `U3` differs
from `U2`. Read through the formula above with slope −1 (new here, unverified; a reading, not a
measurement): borrowing beats the level there only when the true coupling is stronger than −0.5, and the
overall −0.531 is barely past that. The ratio would be √(1 − 0.062 · λ): 0.995 at λ = 0.15 and 0.969 at
λ = 1. So at these units the study's landscapes sit near break-even, and the true coupling at exactly
these units was not measured in anything this amendment read. `U3` may cost a little there, or help a
little. The note of step 6.1 writes its own predictions before any fit.

It cannot show whether `U3` would pay under another coupling. Stage C is for that.

### 4.4 What stage C (landscapes with a set coupling) can and cannot show

**It can show** a curve: for each set level of the true coupling, the error of `U3` and of `U2` against
`U0`. From it: at which coupling uncoupling starts to pay in real KARST fits (the formula puts the
break-even near half the fitted coupling, which itself moves with the truth); how far `U0` adapts by
itself through its two scales (it cannot adapt at units off the hinge beside a second major, where its
slope is −1 whatever the scales are); and that the plug-in and the scorer report a gain as readily as a
cost.

**It cannot show** which coupling real cells have. **Every landscape of stage C is an assumption.** A
level of the curve says how each form behaves if chromosomes were coupled that much. It does not say
that they are. A gain of `U3` at the level 0 follows from having built landscapes at the level 0. Real
data stay test data only: they are not read to choose a level, and no level is called "realistic" in any
report of this line.

## 5. Stage 6: the steps before the pilot

### 5.1 Step 6.0: a re-reading of the stored stage-4 tables by hinge (no new fit)

Purpose: to set `U3` beside `U2` fairly, one must know where `U2` is already uncoupled. That is not in
any stored summary (section 3.1).

- **Input.** Stage 4's per-unit table (`results_hpc/l2d/l2d_s4_20261219/tables/l2d_s4_units.tsv.gz`), its
  fits table and its base table. No fit record, no forecast record. None of these tables has a `split`
  column (stage-4 note 5.6); the script still starts the split guard first, as every script does.
- **The split, fixed here.** For every unit: `at_hinge` (K_c = r_c) or `off_hinge` (K_c ≠ r_c), K and r
  taken from the table's `major` and `form_reference` columns. Within `off_hinge`: the informed side is
  itself a major, or not. r depends on the counts only, so the split is a property of the data and is the
  same for every form and arm.
- **What is computed**, for stage 4's main cell (`iso`, `chr`, `ctx` pooled per base, oracle arm, lit1 to
  lit3), and beside for the default arm, r1, and stage 3's pilot data sets alone: the counts of units,
  one-sided units, informed sides and bases per level; Cu and Ci of `U2` against `U0` per level, with
  stage 4's base rule (at least 20 sides from at least 3 data sets), median over bases, 95% interval
  from 10,000 resamples of whole bases, and the words of section 6.4; Tao's point per level (shares
  wrongly low under `U0` and `U2`, the four pooled counts); the shares of wrongly low and wrongly high at
  the side without data per level. Seed keys begin `d1|table|l2d_s6r|`.
- **Checks of the script (a failure is a stop for the main session).** The two levels sum to stage 4's
  counts (34,801 one-sided units and 68,793 informed sides in the main cell). Without the split, the
  per-base Cu and Ci equal stage 4's base table to 1e-10. Every unit at the reference karyotype is
  `at_hinge`. An independent re-computation by other code agrees on every count and value.
- **How it is read.** Beside. It makes no row and decides nothing. Its counts go to the note of step 6.1
  and to Tao at S-6a. Its error ratios go to Tao at S-6a and into the stage-6 report; **the note does not
  use them to choose between candidates** (section 3.5).
- **The stratum `hng`, by a rule fixed here.** If stage 3's stratum `avg` (368 data sets, oracle arm)
  holds fewer than 200 one-sided units off the hinge, or fewer than 10 bases with a value for Cu off the
  hinge, the pilot gets one more stratum, `hng`: up to 100 data sets of `iso`, `chr`, `ctx` at lit1 to
  lit3 that are not in stage 3's pilot and hold at least one one-sided unit off the hinge, drawn by a
  seeded order spread over bases as stage 3 drew `evt` (plug-in note 5.4), oracle arm. The selection
  reads classes and copy numbers only, no error of any fit. `hng` is read beside and never enters the
  main reading. It costs only `U3` fits and forecasts: the `U2` fits and forecasts of every frame data
  set exist from stage 4. Tao may strike it (section 12, Q5).

Why a re-reading and not only the pilot: the stored tables hold `U2` and `U0` on all 2,828 data sets,
about six times the pilot's 476. The pilot then adds `U3` on its own data sets with the same split.

### 5.2 Steps 6.1 and 6.2: the design note, its review, stop S-6a

The note `design/D2d_U3.md` holds: the major's definition quoted; section 3.1's table derived again; R1
proved for the form it proposes; the candidates of 3.4 weighed; every choice D1 to D9 settled or put to
Tao with a recommendation; the columns, groups, free scales and prior means; a table of what `U3` puts at
a side without data and its uncertainty, beside `U0` and `U2` (as form note A4); the price by the algebra
of form note A5, with its predictions for the pilot **and for every level of stage C's curve**, written
before any fit; the patch as requirements, row by row of form note A3.6 and plug-in note 2.3; what is
stored and compared at a rebuild; the fit ids, variants and seed route; the checks of section 5.3 with
their tests; the unit tests; the scorer's changes; rows U and F made exact (it may tighten sections 6.4
and 6.5, never loosen them); the forecast wrapper file by file; the tables and their columns; the timing
plan; "can a row or a check be met or missed by construction?".

The review (another agent) derives the algebra again; checks every "must follow" in the code; asks
whether R1 really holds at every unit, also where a side is a major and where two majors are several
copies apart; whether a row can be met or missed by construction; whether any choice was made with a
simulated score in view. A fix round by the author gives `design/D2d_U3_r2.md`; a re-check follows.

**Stop S-6a.** Tao reads the note's summary, the review's verdict and the numbers of step 6.0, decides D1
and D4, and approves the note by its sha256. No code of the form is written before.

### 5.3 The study copy, the plug-in and the checks before the pilot

A **second study copy** of the package: the files at `db9893c1` plus a new patch `R/kn_l2d_form3.patch`,
built into its own library `lib_l2d_form3` (`DESCRIPTION` line `KnL2dBuild: form3`). The new patch is the
stage-3 patch (`9ce8d30c…`) plus `U3`; the audit shows that it differs from the stage-3 patch only where
marked. The form argument becomes `c("U0", "U1", "U2", "U3")`, default `U0`. `lib_l2d_form` is never
loaded in stage 6 or stage C. Stage M1's libraries are never loaded either.

All fits of this section run through the new plug-in, with its fit-id scheme and the stored seed key.

| Check | Content | Fits | Pass, or stop S-6b |
|---|---|---|---|
| Source, compiled library, nodes | As stage 3 (plug-in note 4.1), for the check set's stored fits. If the note finds no C++ change, `karst.so` of `lib_l2d_form3` equals stage 2's | none | a difference is a stop before submission |
| Identity (R2) | `U0` through the new plug-in on the check set, both arms: the ten fields of stage 3's identity equal the stored default fit's with `identical()`, on nodes of the stored fits' kind | 30 | 30 of 30 |
| `U2` control (R3) | `U2` through the new plug-in on the check set, both arms, against stage 3's records of the same fit ids: the fields of stage 4's carry-over check (amendment 2, 3.4), with its rule for another kind of node (1e-8 on `map` and `prediction`) | 30 | 30 of 30 |
| Gradient | The check of amendment 1, 3.3, unchanged (steps 1e-3 and 1e-4; bound 1e-4 · max(1, \|g\|)), on the `U3` fits of the check set; the 30 identity fits are the control. Judged on converged fits only (Tao's ruling (a) of stage 3) | 30 `U3` (these are pilot fits) | every judged `U3` fit passes. A failing `U0` control is a stop of its own; the one control that failed in stage 3 and that Tao accepted as a limit of the check is named in advance and does not stop again if it fails in the same way |
| Laplace | Same fits: the inner optimisation converges, the inner Hessian is positive definite at the mode, the standard deviations are finite. A check of health | the same | every judged fit passes |
| Structure (R9) | On every new fit: columns, groups, free scales, prior means and the stored fields of `U3` against a direct computation | all | the scorer stops on a record whose check is not TRUE |
| Rebuild (R4) | `U3`, `U2` and `U0` fits of the check set rebuilt from their records in a fresh session: joint objective and coefficients equal to 1e-8; `as_alfak` again gives the same map | 90 tasks, no new fit | judged fits all pass |
| One major gives `U2` (R8) | On the pilot's data sets where every major has the reference's copy number at every chromosome (their number is counted from the data; if there is none, on a synthetic fixture only): the `U3` fit against the `U2` fit, as exact as the note says | pilot fits | all pass |
| Modes | Check set, oracle arm, `U3`, 4 extra seeded starts. A start is "lower" when its final objective is below the standard start's by more than 0.01. Stage 3 found a lower start in 2 of 15 data sets for `U0` and 1 of 15 for `U2`; these counts are reused, because the identity and the `U2` control show the same fits | 60 | stop if `U3`'s count is 5 or more (3 above `U0`'s 2), or if fewer than 12 of 15 data sets give a reading |
| Unit tests | On synthetic fixtures against a temporary library of the study copy: columns and groups of `U3`; R1 on the built prior (zero covariance of the two steps at every unit of a fixture with several majors); R8; the rebuild keeps form, columns and mode; prediction and `as_alfak` under `U3` agree with a direct computation; the refusals of R5; D4's rule | none | all pass |

**Timing before the arrays are priced.** The first array (30 + 30 + 30 fits) is estimated from the
stored `U0` times of its rows × 3, as in stage 3 (plug-in note 10). From its sacct use and its timing
table, the estimates of the mode check and of the pilot array are written into
`log/L2D_hpc_estimates.md` before either is submitted. The assumption of section 11.2 is then replaced.

**Gate files.** `log/gate_l2d_s6_checks.txt` (written by the main session in step 6.9 after it has read
the checks) must read `PASS` for the build of `lib_l2d_form3` and name the label, before any pilot fit
runs. It is checked at submission and in every task, as stage 4's gate was (stage-4 note 3.1), with the
build hash as a constant in the scripts and `--supersede` refused. **The fits of stage C need the same
file** (section 8.5).

## 6. Stage 6: the pilot

### 6.1 Frame and counts

The pilot's rows are **stage 3's pilot rows, unchanged**: no new selection, no new sizing. The size in
force is 16 data sets per base in `avg` (Tao at S-3).

| Stratum | Data sets | Arm | Source |
|---|---|---|---|
| `avg` | 368 (23 bases × 16); core 100 | oracle; the core also in the default arm | stage-3 report 4.2 |
| `evt` | 100 | oracle | the same |
| `bkg` | 40 | oracle | the same |
| all | 476 distinct data sets in the oracle arm, 100 in the default arm: **576 rows** | | the same; 576 = 546 pilot rows + the 30 rows of the check set, run first |
| `hng` | 0, or up to 100 more (oracle), only by the rule of 5.1 | oracle | this amendment |

The lists are read from stage 3's own selection table. Step 6.7 counts the rows per stratum and arm
against this table; **a count that differs is a stop S-6b before the first array.**

For every row three fits are set side by side:

| Form | Where the fit comes from |
|---|---|
| `U0` | the stored default fit (stage 2). Never run again |
| `U2` | stage 4's record of the same row (label `l2d_s4_20261219`), which stage 4 showed identical to stage 3's record in all 576 rows. Read only |
| `U3` | new, label `l2d_s6_<date>` |

The frame is conditioned on `U0`'s success: stage 1 dropped 142 data sets whose default oracle fit ended
in error. The report says so in its limits.

### 6.2 Measures of the fits

All as the plug-in note sections 7.1 to 7.7 and the stage-4 note section 5 define them, with these
differences only:

- **Forms:** `U0`, `U2`, `U3`. The **common set** is the units with a value under all three. Dropped
  units are counted by form and reason. The pair set of each form with `U0` is read beside.
- **Cu, Ci** for `U3` against `U0`, and again for `U2` against `U0` on the same common set and with stage
  6's resample seeds, so that the two stand side by side. A scorer check: the per-base Cu and Ci of `U2`
  on `avg` equal stage 3's (`l2d_s3_base.tsv`) to 1e-10 wherever the common set is the same.
- **`U3` against `U2` directly:** the same two ratios with `U2` in the denominator. They get the words of
  6.4 with the same tolerances and are reported beside. They make no row.
- **Where a form can act:** the split of 5.1 (`at_hinge`, `off_hinge`, and within `off_hinge` whether the
  informed side is a major), for every form. Beside it the two older splits (the major is the reference
  or not; the three bins of the distance from the centre).
- **Tao's point** on stratum `evt`, as stage 3 read it (stage 1's base rule; 10 units per base beside),
  under `U0`, `U2` and `U3`, also split by hinge and by the event mark (at the informed side alone; at
  both sides).
- **The coupling itself:** the fitted coupling of each form (stage 1's M2) beside the true coupling
  (M3), overall and by hinge. Under `U3` the fitted coupling should be near 0 at every unit; the report
  says whether it is.
- **M4 to M7**, fit health, the fitted scales, **package D's measures** (all columns; sign words and no
  band, as Tao chose at Q2 of amendment 2; the pooled error ratios R_0, R_1, R_2 of amendment 2, 4.3, at
  karyotypes 0, 1 and 2 copy steps from the data).
- **Under candidate I only:** the split of the one-sided units by whether the step at the side without
  data is seen elsewhere in the data set (the same step at another major; the same step read backwards,
  D1). Counts from the data alone.

### 6.3 Forecasts are part of the pilot (default: yes)

**Default: the pilot includes forecasts of the `U3` fits.** Reasons:

1. A forecast is how a user meets the form. Tao kept `U2` as an option at G-L2d-2 on the forecast row.
2. `U3`'s map differs from `U2`'s most plainly outside the fit's domain (D4), and only the forecasts and
   package D's two-step scores read the map there.
3. It is cheap in compute. `K0` exists for every row and passed identity (a) in stage 4; the `U2`
   forecasts of every row exist from stage 4. Only the `U3` forecasts are new: 576 runs, about 15 CPU-h.
4. It may make a run on the whole frame unnecessary. Stage 4's forecast interval was far inside its
   margin (D from −0.0060 to +0.0020 against ±0.134). If the pilot's is too, Tao can decide at G-L2d-3a
   without a stage like stage 4.

Against: a second code step (marked copies of the stage-4 forecast files) and a larger audit. Stage 4's
forecast side also caused its three defect stops. Tao may strike the forecasts at approval (Q2); steps
6.4, 6.12 and 6.13 and row F then fall away, and the gate has row U only.

Members per row: `F-L2d-U3` (new: the forecast of the `U3` fit); the default member `K0`; `F-L2d-U2`
(stage 4's stored forecast, read only); `T`, `N` and the target record (package E's, read only). The pair
of row F is (`F-L2d-U3`, `K0`). The checks of amendment 2, 5.3, apply to this pair: identity (a) is read
from stage 4's presence table for the pilot's rows and its sha256 comparison is made again; identity (b)
and (c), item D and item S as there. **Item R** (the wrapper reproduces package E: a new forecast of the
stored `U0` fit equals `K0` in the eleven fields) is run again on the check set in both arms, 30 runs,
because the wrapper files are new copies. A **probe** of 30 `F-L2d-U3` runs on the check set's fits goes
before the forecast array, as in stage 4. Every forecast task uses the pinned engine library
`lib_alfak_dev_f93b2d2` (the cause of stage 4's stop S-4b was that a brief did not name it; the briefs of
steps 6.12 and 6.13 name it).

### 6.4 Row U: the reading rule of the fits, fixed by Tao's approval of this file, before any `U3` fit

The rule is the one in force in stages 3 and 4 (plug-in note 8.1 and 8.2 in revision 3; amendment 2,
4.3), **unchanged**. It was fixed before any `U2` fit was seen. No tolerance is chosen anew. The note of
step 6.1 may tighten it, never loosen it. Its hash goes into the protocol hash file before the pilot
array.

**Main reading:** stratum `avg`, oracle arm, lit1 to lit3, groups pooled per base, all majors, the common
set, raw fitted steps; the median over bases of the per-base ratio, with a 95% interval [lo, hi] from
10,000 resamples of whole bases. Tolerances: t = 0.05 for Cu, t = 0.02 for Ci.

| Word | Condition on a ratio with tolerance t |
|---|---|
| cost | median above 1 + t and lo above 1 |
| help | median below 1 − t and hi below 1 |
| none | lo at least 1 − t and hi at most 1 + t |
| open | none of the three; also every ratio with fewer than 5 bases |

The row for `U3`, tested from the top:

| Row | Condition | Sentence the report uses |
|---|---|---|
| `fail` | more than 5% of the planned `U3` fits of the main reading ended in error, or have no completed record that is final, where `U0` succeeded | "`U3` fails to fit in x% of the data sets where `U0` fits. That is a cost of the form or of its plug-in. The accuracy rows are not read." |
| `open` (counts) | fewer than 10 bases with a value for Cu or for Ci, or fewer than 200 one-sided units | "Too little to tell." |
| `cost` | Cu or Ci is cost, and neither is help | "`U3` costs. On these simulations uncoupling at every major has a material price at [sides without data / sides with data]. The other ratio: [word]." |
| `help` | Cu or Ci is help, and neither is cost | "`U3` helps at [..] on these simulations. The other ratio: [word]. This is a property of how these landscapes were built." |
| `mixed` | one is cost and the other is help | "`U3` costs at [..] and helps at [..] on these simulations." |
| `none` | Cu is none, and Ci is neither cost nor help | Ci none: "No material difference. On accuracy `U0` stays. `U3` is within the tolerance at sides without data and at sides with data: it could be taken for another reason at no measured cost." Ci open: "No material difference at sides without data: `U3` is within the tolerance there. Sides with data are within no tolerance band but show no material cost: the ratio is m [lo, hi]. On accuracy `U0` stays. `U3` could be taken for another reason at no measured cost at sides without data." |
| `open` | anything else | "Too little to tell. The pilot does not fix the cost of `U3` within the tolerance." |

- Row `none` is S-3's ruling, as carried into stage 4 by Tao's answer to Q1 of amendment 2. **The strict
  reading** (`none` needs Cu and Ci both none) is reported beside in every table. Q1 of this file asks
  Tao to confirm.
- The same table is filled for `U2` on the same common set and reported beside. `U2`'s row of record
  stays stage 4's.
- `cost` and `help` are mirror images. No row decides the form.

**Read beside every row**, each with median, interval and its own count: the strict reading; the default
arm (the core of `avg`); `evt` and `bkg` (and `hng` if drawn); each group; each rate; `U3` against `U2`
directly; the splits of 6.2; Tao's point; M4 to M7; fit health and the scales; package D's measures; Cu
and Ci with the kernel term taken out, and on the units of M4; what drives each number in the simulator.
A word with an interval end within 0.005 of a bound is listed and checked against a 200,000-resample
reference; if the word differs there, the report gives both in its first lines (in stage 4 the main Cu's
upper end moved from 1.0474 to 1.0274 between the two).

### 6.5 Row F: the reading rule of the forecasts, fixed here, before any `U3` forecast

The rule is amendment 2's section 5.5, **unchanged**. It was written before any forecast of a `U2` fit
existed.

Unit: one data set, one arm, one horizon. d = log score per cell of `F-L2d-U3` minus that of `K0`, in
nat per cell; above 0 means `U3` is better. D = the median over bases of the per-base mean of d. Γ (the
headroom) = the same for `T` minus `K0` on the same units. Intervals from 10,000 resamples of whole
bases, one set for both. Margin m = 0.10 · Γ̂, where Γ's interval lies above 0.

**Main cell:** stratum `avg`, oracle arm, lit1 to lit3, horizons pooled (368 data sets, 1,104 units
planned: 368 × 3).

| Word | Condition |
|---|---|
| cost | D below −m and the upper end of D's interval below 0 |
| help | D above +m and the lower end of D's interval above 0 |
| none | D's whole interval inside [−m, +m] |
| open | none of the three; also where Γ's interval does not lie above 0 |

Tested from the top: `fail` (among the main cell's units with a valid truth and an `ok` default member,
more than 5% have no `ok` forecast under `U3`); `open` (counts: fewer than 6 bases); then the word, with
the sentences of amendment 2, 5.5, `U3` in the place of `U2`. Stage F's own label (stage F is O-L1e's
forecast check; its code is sourced, its results are not read) is written beside every word and never
changes it.

Beside: the same rule for `U2` on the same cell from stage 4's stored forecasts; the paired difference
`U3` minus `U2`; the default arm; `evt`, `bkg` (and `hng`); each horizon; each group; the other measures
of package E; the position of each form between the neutral forecast (0) and the true-landscape forecast
(1); the map facts (how many map values differ and by how much, inside and outside the domain, `U3`
against `U0` and against `U2`), which show what D4's rule does.

Rows U and F are given side by side and are not combined. The limits of amendment 2, 5.5, are repeated in
the report (one engine; complete cases; development data reused; many cells and no correction for
multiplicity; no noise floor).

### 6.6 Checks of the scorer and the independent re-computation

Defect checks, read by the main session in step 6.15. A failure is **stop S-6d**; no word or row is
issued before it is resolved.

- The scorer check of 6.2 against stage 3's `U2` values (1e-10). For `U0`, the error at the side without
  data equals stage 1's value of the same unit to 1e-12.
- Every new record: `domain`, `seed`, `seed_key` and the `as_alfak` seed equal the stored record's; the
  structure check is TRUE; the build hash is `lib_l2d_form3`'s.
- Forecasts: identity (b) and (c) for every pair of the main cell; items D and S.
- **Independent re-computation** of every summary number, word and row of rows U and F from the per-unit,
  fits, D and forecast unit tables alone, by other code and another agent. The brief gives **every**
  resample seed key the scorer uses, with its exact form, and the rule for a cell's units inside a
  resample (two of stage 4's reservations came from a key and a rule that the brief did not give).
  Agreement: fits to 1e-10, forecasts to 1e-9 · max(1, |value|), words, rows and counts identical.

## 7. Steps of stage 6

| Step | Content | Model · effort |
|---|---|---|
| 6.0a | Code of the re-reading (5.1): `R/kn_l2d_s6_hinge.R`, its job script, tests on a synthetic unit table | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| 6.0b | Audit of 6.0a before it is synced (short: one script that reads three stored tables) | Opus 5.5 · high |
| 6.0c | RED: sync, the job by sbatch, sacct; independent re-computation by other code | Sonnet 5.5 · low; re-computation Sonnet 5.5 · medium |
| 6.1 | Design note `design/D2d_U3.md` (5.2). Reads: this amendment; the form note parts A1 to A5 and A3.6; the plug-in note sections 2 to 4, 7, 8, 11; the stage-4 note sections 3, 5, 6, 8 to 10; the keys, outcomes and limits of the stage-3 and stage-4 reports; `R/kn_l2d_form.patch`; the package's `R/sparse-joint.R`, `R/alfak-compat.R`, `src/sparse_joint_model.h` and the functions the review of stage 3 named for Q7; `design/RECORD_SPEC.md` sections 1 to 5; the counts of step 6.0 when they exist (counts only). No result besides; no log, brief or report of O-L1e | Fable 5.2 · high |
| 6.2 | Review of the note (5.2). Fix round by the author; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| S-6a | **Stop.** Tao: D1, D4, the note by its sha256; the numbers of 6.0; `hng` by the rule | Tao |
| 6.3 | Code A, fits and their scoring: `R/kn_l2d_form3.patch`; the plug-in, checks, task-table and scorer files and the HPC scripts of section 13; tests against a temporary library | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| 6.4 | Code B, the forecast wrapper (marked copies of stage 4's forecast files), after 6.3, never beside it; tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| 6.5 | Code audit of 6.3 and 6.4 before anything is synced: the patch against the note and against the stage-3 patch; the default stays `U0`; no package file and no existing study file changed; every marked copy differs from its original only where marked; the gate check at submission and in every task; `--supersede` refused; guard and isolation; ids and seeds; nothing written under stage 3's or stage 4's labels, package E's or O-L1e's folders; the engine call is package E's; the measures and both rows against the note. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| 6.6 | RED: add-only sync, dry run first; build of `lib_l2d_form3` by sbatch; sha256 of the patch, of the copied files against HEAD, of the library | Sonnet 5.5 · low |
| 6.7 | By sbatch: the task tables from stage 3's lists (and `hng` if the rule drew it); counts against 6.1; the source and node check; the stored times; protocol hash file (this amendment, the note, the lists, the code) with a second check | Sonnet 5.5 · low; second check Haiku 5.5 · low |
| 6.8 | First array (30 `U0`, 30 `U2`, 30 `U3`, with the gradient and Laplace checks), estimate logged before; identity and `U2` control comparisons; rebuild array (90 tasks); timing table; then the mode check (60 fits) with its own estimate; sacct | Sonnet 5.5 · low |
| 6.9 | Main session reads the checks of 5.3 and the counts of 6.7. All pass: it writes `log/gate_l2d_s6_checks.txt`. One fails: **stop S-6b** | main session |
| 6.10 | Pilot array: the other 546 `U3` rows (and `hng`), one fit per task; monitor; missing rows rerun at the next memory tier (128G, 256G, 512G, 1000G); sacct | Sonnet 5.5 · low |
| 6.11 | Scoring of the fits by sbatch (units in parts, one summary) | Sonnet 5.5 · low |
| 6.12 | Forecast start checks by sbatch: identity (a) for the pilot's rows; item R (30 runs) and the probe (30 runs) with the pinned engine library; sacct; the estimate of the forecast array logged | Sonnet 5.5 · low |
| 6.13 | Main session reads item R, the probe and the fit health. Item R or the probe fails, or more than 5% of the `U3` fits failed: **stop S-6c**. Else it writes `log/gate_l2d_s6_fc.txt`; then the forecast array (576 runs, and `hng`), the unit tasks and the forecast tables; sacct | main session; runner Sonnet 5.5 · low |
| 6.14 | Independent re-computation of rows U and F and everything beside (6.6) | Sonnet 5.5 · medium |
| 6.15 | Main session reads the defect checks of 6.6. All pass: go on. One fails: **stop S-6d** | main session |
| 6.16 | Report `report/REP_L2d_stage6.md` (section 9.1). Number check against the tables by another agent; a fix round gives `_Ver2` | Opus 5.5 · high; check Sonnet 5.5 · medium |
| 6.17 | Gate note `log/G-L2d-3a.md`, from the report only; **gate G-L2d-3a** | main session; Tao |

Judged by: the frozen rules of 6.4 and 6.5, on the main reading only. Checked by: the review, the audit,
the identity, the `U2` control, the checks of 5.3, item R, the scorer checks, the re-computation, the
protocol hash.

Failed fits are handled as in amendment 2, 3.3: a stop on many failed fits asks only whether a defect is
at work. Without a defect the failures stand, are never refitted with other settings and never leave a
denominator, and row `fail` is read and reported like any other row.

## 8. Stage C: landscapes with a set coupling, read as a curve

Tao's ruling of 22:11 fixes the idea: the coupling is a parameter with several levels, and the result is
a curve. This section says what the landscape family must do, what its definition note must settle, and
how the curve is read.

### 8.1 What the family must do

| # | Requirement |
|---|---|
| L1 | **One parameter sets the coupling.** For a set level ρ*, the true coupling between the gain step and the loss step of a chromosome around a karyotype is ρ*, by construction and as measured (8.4) |
| L2 | **Only the coupling changes between levels.** The size of one-copy steps (their standard deviation at the founder and over the qualification region of the landscape definition, section 0) is the same at every level within a tolerance the note fixes. Everything else of the landscape (interactions between chromosomes, driver events, founder, viability rule) is the same |
| L3 | **Levels are paired.** The levels of one base seed share every random draw that is not the coupling itself, so that the curve is read within a base, as the study pairs conditions on purpose (design note 3.1) |
| L4 | **Not a purely additive truth.** The trend forms are additive over chromosomes. A landscape that is additive too would be the home ground of every form and would leave the residual term nothing to do. The family keeps interactions between chromosomes of the kind the study's landscapes have, and the note says how much |
| L5 | **The existing landscapes are untouched.** With the new family switched off, the patched landscape code returns every existing landscape's fitness bit for bit, in both simulators, and a patched simulator reproduces a stored development population bit for bit (the pattern of stage M1's "old path" gates, amendment 1, 4.3) |
| L6 | **Both simulators** run the family, on the same base seeds, as the study does (design note 3.3) |
| L7 | **Truth objects, labels and scored karyotypes** are made by the study's own code paths (landscape definition section 8), so that stage 1's units and measures apply unchanged |
| L8 | **Development only.** New base seeds, from a range that the seed check shows unused. There is no sealed half. The design tables are read through the split guard with no edit of the guard, as stage M1's were; if that cannot be done: a stop for Tao |

### 8.2 What the definition note must settle, with candidates

The note `design/D2d_COUPLING.md` (step C.1) settles each point from mathematics, from the landscape
code, and from truth-only prototypes (landscapes drawn and evaluated; no population, no fit), as the
landscape definition itself was made.

**The measure.** The note quotes stage 1's definition of the true coupling (M3, `m3_split`) and defines a
landscape-level coupling on the truth alone (over the karyotypes of the qualification region), so that a
set level, the landscape's measured level and the level realised at the majors of a population can be
set side by side. The three can differ: majors are fit karyotypes, not random ones.

**Candidates for the family.**

| Candidate | What it is | For | Against |
|---|---|---|---|
| **F-S, a chromosome-step layer** | Per chromosome a function of the copy number whose successive one-copy steps have a set correlation φ (φ = 1: a straight line; 0: independent steps; below 0: a zig-zag, an optimum copy number). The coupling of the layer is −φ. It is added to a background of the study's kind, with the mixing chosen so that the whole landscape has the set coupling | Direct control: the parameter is the coupling. Levels can share the background and the layer's raw draws (L3). Step size is matched by one scale factor (L2). At φ = 0 the layer is exactly `U3`'s prior under candidate I, and at φ = 1 it is straight-line dosage | New code in `landscape.h` (a new family or component code), so both simulators are rebuilt in a study copy. The background brings its own coupling (about −0.5 for the patchy mixtures, −0.98 for the smooth control), so the note must derive the mix that reaches each level and which levels can be reached |
| **F-W, the wavelength of the existing wave fields** | The study's single-wave-field control at several wavelengths (the family exists; four wavelengths have stored development data sets). A long wave gives a coupling near −1 (stage 1: −0.98 at wavelength 0.8); a short wave gives a coupling near 0 or above | No new landscape code. For wavelengths that have stored data sets: no new population either, only fits of `U2` and `U3` | The wavelength changes everything at once: how rugged the landscape is, how far any neighbour predicts any other. A curve over wavelength is not a curve over coupling alone (L2 fails). The level reached is found, not set |
| **F-L, a local construction** | Around every karyotype the two steps are drawn with a set correlation directly | Exact at every karyotype | Hard to make consistent as one function of the karyotype; far from the study's code |

A rough check of F-W by this author (new, unverified): for one sine wave whose phase moves by δ per copy,
the coupling of the two steps is −cos δ. Short waves move the phase more per copy, so the coupling rises
from −1 towards 0 and beyond as the wavelength falls.

**Proposed default: F-S on a background of the study's kind, and the stored single-wave-field controls
(F-W) read beside as a free cross-check if the note finds it worth a few fits.** Reason: Tao asked for a
set coupling and a curve; only F-S makes the coupling the one thing that changes.

**Other points the note settles:** the background (default: the reference patchy mixture `MG-J3-P4-g`,
because `iso`, `chr` and `ctx` are built on the study's mixtures and the driver layer already wraps it);
which levels can be reached with it and with which mixing; the scale that keeps the step size equal; how
driver events are laid on top (the study's driver layer, unchanged, same event at every level of a base
seed); the viability and reject rules; the seeds and keys (the level is in the landscape id; the keys
shared between levels are listed); the identity gates of L5; the law gates of 8.4 with their tolerances;
the new record fields; counts per level; what the qualification reports; the base seeds.

### 8.3 Design: levels, landscapes per level, events (proposed defaults; open questions for Tao)

| Item | Proposed default | Why | Alternatives |
|---|---|---|---|
| **Levels of the set coupling** (Q9) | **Five: −0.9, −0.5, −0.25, 0, +0.25** | −0.5 is the study's present level (−0.531), so the new family can be checked against what is known. 0 is the uncoupled landscape Tao asked for. −0.25 lies between them, where the formula of 4.2 puts the break-even (near half the fitted coupling: −0.35 at stage 1's fitted −0.70). −0.9 is a positive control at the other end: uncoupling must cost there, as it did on `bg-G`. +0.25 shows whether the gain keeps growing past 0. A curve needs points on both sides of its crossing | Four, without −0.9 (one fifth cheaper; the main session's example). Six, with −0.75 (one fifth more) |
| **Base landscapes per level** (Q10) | **15 base seeds**, shared by all levels; ABM-Karst runs all 15, ABM-alfak the first 5 | It is the size of every condition's development half in the study (design note 3.2, 3.3). A row needs at least 10 bases. The curve is read within base, which the pairing sharpens | 10 (the least a row allows; a quarter cheaper, ABM-alfak staying on 5). 23 (the main cell of stages 3 and 4; about 40% more) |
| **Driver events** (Q11) | **Both: every base seed and level once without events and once with one chromosome event** (multiplier ×2; the same chromosome and direction at every level of a base seed) | Tao's point is about a karyotype without data next to an event, and stage 4 found `U2` nearer the truth exactly where the informed side alone carries an event mark. Without events the curve is the clean reading of coupling. Together they cost twice the populations | Without events only (half the cost). With context events as well (half as much again) |
| Generating rate | lit2, 4.9e-4, alone | The middle literature rate; stage M1's pilot used it | lit1 to lit3 (three times the cost) |
| Observation designs | The nine of the design note 7.6: intervals 11, 26, 70 days × depths 65, 220, 640 cells | The study's frozen values; stage M1 used the same nine | fewer |
| Forms and arms | `U0`, `U2`, `U3`; oracle and default arm. All three are fitted anew through the stage-6 plug-in, with one seed key per data set | No stored `U0` fit exists on new data sets. One library and one plug-in for all three keeps them comparable; stage 6's identity check shows that `U0` through the plug-in is the package's `U0` | oracle arm only (half the fits) |
| Forecasts on the new landscapes (Q12) | **Not released here.** Priced at S-C1 and again at G-L2d-3b | They need package E's references and targets for new populations, which is the larger part of the cost (11.3). In stage 4 the forecasts did not move while the fits did. The curve of the fits comes first | released with the fits |

Counts with the defaults: 5 levels × 2 event conditions × (15 + 5) populations = **200 populations**;
× 9 designs = **1,800 data sets** and 1,800 truth objects; × 3 forms × 2 arms = **10,800 fits**. The
bootstrap unit is the base seed (15), with every level, condition, design and simulator of a base seed
going with it (design note 3.1).

### 8.4 Qualification (truth first, then populations)

| Gate | Content | When |
|---|---|---|
| Old path, landscapes (L5) | With the family off, the patched code gives the stored fitness of existing landscapes bit for bit, in both simulators' styles | after the build |
| Old path, populations (L5) | Each patched simulator reproduces one stored development population bit for bit | after the build |
| Law of the layer | On the layer alone, for every level: the measured correlation of successive steps equals the set φ within the note's tolerance, over the note's number of draws; a wrong φ fails (the note shows the power) | truth only |
| **Set against measured coupling (L1)** | Per level, over all 15 base landscapes: the landscape's measured coupling in the qualification region equals the set level within the tolerance (proposed: 0.05). **A level that misses is a stop S-C2**: the curve's axis would be wrong | truth only |
| Step size (L2) | Per level: the one-step standard deviation at the founder and over the region, against the reference level −0.5; ratio within the note's tolerance (proposed: 0.9 to 1.1) | truth only |
| The study's own qualification measures | Ruggedness, patches, peaks, reject rate, share of f ≤ 0 (landscape definition section 9), per level; reported, with a stop only where the note sets one | truth only |
| **Realised coupling at the majors** | After the populations exist: stage 1's M3 on each level's data sets, with its interval. Reported beside the set level. If it does not rise with the set level, or the five levels realise a range narrower than the note's bound: **stop S-C2**, because the fits would then not be tested on different couplings | after C.10 |
| Data-set qualification | The study's span and informativeness checks on the new data sets (design note 8.2, 9), and the counts of units, one-sided units and bases per level against the row's needs (10 bases, 200 one-sided units) | after C.10 |

### 8.5 Fits on the new landscapes

- Library `lib_l2d_form3` and the stage-6 plug-in, unchanged. **No fit of stage C runs before
  `log/gate_l2d_s6_checks.txt` reads `PASS`** (step 6.9): the checks of the form come first.
- Variants `L2d-U0`, `L2d-U2`, `L2d-U3`; fit id `<dataset_id>__fit__karst__<arm>__<variant>`; the data-set
  id holds the level. Seed key: one per data set, `fit|<dataset_id>|karst|default`, for all three forms
  (the route of plug-in note 3.4), so that the forms share random numbers.
- `xval = FALSE`, as in every fit of this line. Memory tiers and failed fits as amendment 2, 3.3.
- The comparator `U0` is fitted in the same array as the forms. A data set whose `U0` fit fails has no
  units; it is counted per level and reported (the frame of stage C is then conditioned on `U0`'s
  success, as stage 1's was).

### 8.6 The reading rule of the curve, fixed by Tao's approval of this file, before any fit of stage C

The note of step C.1 may tighten it, never loosen it.

**Per level**, row U exactly as section 6.4 (same words, same tolerances 0.05 and 0.02, same row table,
S-3's ruling with the strict reading beside), for `U3` against `U0` and for `U2` against `U0`. Main cell
of a level: oracle arm, the event-free condition, both simulators pooled per base, all designs, all
majors, the common set of the three forms, raw fitted steps; median over the 15 bases with a 95%
interval from 10,000 resamples of whole bases. The condition with events is a full row beside, and so is
the default arm.

**The curve.** For each form, the five (or as many as Tao chooses) values of Cu and of Ci with their
intervals and words, set against the set level and, beside, against the realised coupling at the majors.
Three things are read from it, each fixed here:

1. **The words along the curve.** The report lists, from the most negative level upwards, the word of Cu
   and of Ci at each level. "Uncoupling pays from level x" is said only when the word is `help` at x and
   at every level above x. "Uncoupling costs up to level y" is said only when the word is `cost` at y and
   at every level below y. Between them the report says `none` or `open`, level by level. It names no
   single break-even number beyond that.
2. **The trend within base.** Per base, the slope of log Cu on the set level over the levels (a least
   squares line through that base's values); the median slope over bases with its interval from
   resamples of whole bases. Words: "falls with weaker coupling" (interval below 0), "rises" (above 0),
   else "no trend shown". The same for Ci. This uses the pairing of L3.
3. **`U0`'s own adaptation.** The fitted coupling of `U0` (stage 1's M2) at each level, beside the
   realised true coupling. If `U0`'s fitted coupling follows the truth, the report says so: the default
   then adapts by itself through its scales, at the hinge.

**Read beside every level:** the hinge split of 5.1; Tao's point in the condition with events; M4 per
form; fit health (row `fail` per level); the fitted scales; package D's measures with sign words; the
note's predictions of step 6.1 for that level against what was found; the single-wave-field cross-check,
if it was run.

**Every level is equally reportable.** A curve that is flat, that never crosses 1, or that crosses where
the formula did not put it, is a result. No level is called realistic. The first lines of the report
repeat caution 2 in these words: "Each level is an assumption about how chromosomes behave. The curve
says how each form does under that assumption. It does not say which assumption holds."

**Checks of the scorer and re-computation**, as section 6.6: for `U0`, `U2` and `U3` every summary
number, word, row, slope and count recomputed from the per-unit and fits tables by other code, with all
seed keys given. A failure is stop S-C2.

### 8.7 Steps of stage C

| Step | Content | Model · effort |
|---|---|---|
| C.1 | Definition note `design/D2d_COUPLING.md` (8.2): the measure; the candidates weighed; the family made exact (formula, evaluation order, fields passed to `landscape.h`, seeds and keys, pairing); which levels can be reached; the gates of 8.4 with tolerances and their power; counts; the reading rule made exact; the code as requirements; prototypes on truth only, run by the author on calibration seeds. Reads: this amendment sections 2, 4, 8; the landscape definition; the design note sections 1 to 3, 6 to 9; the stage-1 report 3.2 and the profile note's definition of M3; the landscape code under `landscape/code/` and the simulators' landscape header; stage M1's design note only for the mechanics of new populations, tables and the split guard; `design/RECORD_SPEC.md`. No fit, no population result besides | Fable 5.2 · high |
| C.2 | Review: the algebra derived again; can a gate or a level be met or missed by construction; is anything but the coupling changing between levels; is every tolerance stated with its power; are the counts right. Fix round by the author; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| S-C0 | **Stop.** Tao approves the note by its sha256: the family, the levels (Q9), the number of base landscapes (Q10), the events (Q11), the tolerances of the gates. No landscape code before | Tao |
| C.3 | Code A: the landscape patch (`R/kn_l2d_cpl_landscape.patch` against a copy of the study's landscape code and of each simulator's header), the R constructor of the family, the build scripts, the old-path and law gates, tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| C.4 | Code B, after C.3: design tables for the new base seeds; population, data-set and truth tasks (marked copies of stage M1's task files); the truth-only qualification; tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| C.5 | Code C, after stage 6's audit (6.5) and C.4: fit task tables and submit scripts for the new data sets (marked copies of stage 6's); the scorer of the curve (stage 6's scorer with the level as a key, the slopes, M2 and M3 per level); tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| C.6 | Code audit of C.3 to C.5 before anything is synced: the patch against the note; nothing of the study's landscape code, simulators, tables or stored populations changed; the old path cannot be reached by the new one; ids, seeds and pairing; the guard; the gates' tests; the scorer against the reading rule. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| C.7 | RED: sync; builds of the patched simulators and landscape library by sbatch; the old-path gates and the law gate; hashes | Sonnet 5.5 · low |
| C.8 | Truth-only qualification of all landscapes by sbatch (8.4): set against measured coupling, step size, the study's measures; a second computation of the coupling by other code | Sonnet 5.5 · low; second computation Sonnet 5.5 · medium |
| C.9 | **Timing unit**: one base seed, all levels and both event conditions, both simulators: 20 populations, 180 data sets, 180 truth objects. Estimate logged before at the top of the range (11.3); sacct after; from it the estimate of the other 14 base seeds | Sonnet 5.5 · low |
| S-C1 | **Stop.** Main session reads C.7 to C.9. A gate fails: stop S-C2 instead. Else Tao sees: the measured coupling per level, the realised coupling at the majors of the timing unit, the measured price of the rest, the price of forecasts (Q12), and says go | main session; Tao |
| C.10 | Arrays (label `l2d_cpl_<date>`), in order: populations; data sets and truth objects. One monitor per array; sacct. Then the realised coupling and the data-set qualification of 8.4 by sbatch | Sonnet 5.5 · low |
| C.11 | Main session reads C.10 and checks that step 6.9's gate file reads `PASS`. The realised coupling fails its gate: **stop S-C2**. Else it writes `log/gate_l2d_cpl_fits.txt` | main session |
| C.12 | Fit arrays: a first array of one base seed (1,080 fits: 180 data sets × 3 forms × 2 arms) for timing, then the rest; reruns at the next memory tier; sacct | Sonnet 5.5 · low |
| C.13 | Scoring by sbatch: units, the rows per level, the curve | Sonnet 5.5 · low |
| C.14 | Independent re-computation of every row, word, slope and count | Sonnet 5.5 · medium |
| C.15 | Main session reads the defect checks. One fails: **stop S-C2**; no word, row or curve is issued before | main session |
| C.16 | Report `report/REP_L2d_coupling.md` (section 9.2). Number check by another agent; a fix round gives `_Ver2` | Opus 5.5 · high; check Sonnet 5.5 · medium |
| C.17 | Gate note `log/G-L2d-3b.md`, from the two reports only | main session |
| C.18 | **Gate G-L2d-3b** | Tao |

## 9. Reports and gates

### 9.1 Stage 6: the report and gate G-L2d-3a

**The report** holds, in this order: the three cautions and a plain-words key to every code, before the
outcome; where `U2` uncouples and where `U3` does (section 3.1), with the counts of step 6.0; **outcome
first:** rows U and F for `U3`, each with word, median, interval, counts and sentence, how each row was
reached, the strict reading beside, and `U2` and `U0` side by side on the same data sets; the checks of
5.3 with their tables; fit health and compute used against the estimates; everything "beside"; what
drives each number in the simulator and in the form; the note's predictions against what was found; the
limits (the frame's condition on `U0`'s success; a pilot of 476 data sets; the rule reused from stages 3
and 4 after `U2`'s values on these data sets were seen, with nothing chosen anew; S-3's ruling and the
strict reading; D1 and D4 as Tao decided them, and what each leaves in; the accepted gradient control;
the forecast limits; landscapes with a true coupling near −0.53 and no general direction; development
evidence, not confirmation); the re-computation's verdict with every reservation; the measured price of
a run on the whole frame.

**Gate G-L2d-3a.** Tao decides, or defers to G-L2d-3b:

- (a) whether a run of `U3` on all of stage 1's data sets follows, like stage 4 (4,576 fits, forecasts,
  scoring), at the price the report gives from the pilot's measured costs. For orientation only, at
  `U2`'s measured costs that run would be about 225 CPU-h (stage 4 used about 242, of which about 17 were
  set aside or diagnostics). It would need an amendment of its own;
- (b) whether anything of stage C should change in the light of the pilot. Stage C does not wait for
  this gate.

### 9.2 Stage C: the report and gate G-L2d-3b

**The report** holds: the cautions in the words of 8.6 and the key; what was built (the family, the
levels) and the qualification of 8.4, with the set, the measured and the realised coupling per level;
**the curve first:** per level the rows of `U3` and `U2`, the words along the curve, the trend within
base, `U0`'s own adaptation; then everything beside; the predictions against what was found; counts,
fit health, compute against the estimates; the limits (every level an assumption; one family of
landscapes; one generating rate; 15 base seeds; the realised coupling at majors differs from the set
one; no forecasts unless Tao released them; development evidence); the re-computation's verdict.

**Gate G-L2d-3b.** Tao decides:

- (a) the line's conclusion on `U3`: dropped; or kept beside `U2` as an optional form for the later
  implementation plan. `U0` stays the default in either case;
- (b) whether forecasts on the new landscapes are wanted, at the measured price;
- (c) whether more levels, more base seeds or another family are wanted;
- (d) anything deferred from G-L2d-3a.

No row and no curve decides (a). Combining a form with an outcome of O-L1e stays for later (Tao's
decision (c) of section 1). Combining a form with a rate per chromosome stays with gate G-L2d-2b.

## 10. Order and concurrency

Stage M1 is running: its core forecasts are on RED now; then its scoring and re-computation, its report
(step M1.17, Opus 5.5 at high effort) and gate G-L2d-2b. Rules (plan section 2; amendment 2 section 8):
one Opus or Fable agent at high effort or above at a time in this line; a Sonnet or Haiku agent may run
beside it when the two write different new files; steps that write code other steps source or run go one
after another, never two at once (6.0a, 6.3, 6.4, C.3, C.4, C.5, and every fix round of a code step or of
an audit; a fix round of stage M1 that writes code takes the code slot first); an independent
re-computation may run beside a code step; arrays of all stages may run on RED at the same time, each
with its own estimate, monitor and sacct line.

Stage C has the longest chain (note, code, builds, qualification, populations, data sets, truths, then
fits). Stage 6 must reach step 6.9 before stage C's fits. So the two notes go first, one after the other.

| Slot | The one high-effort agent | Beside it (code steps one at a time) |
|---|---|---|
| 1 | 6.1 design note of `U3` | 6.0a code of the re-reading; M1's core forecasts and scoring on RED |
| 2 | 6.0b audit of the re-reading (short), then 6.2 review of the `U3` note, fix round, re-check | 6.0c the re-reading job and its re-computation |
| 3 | C.1 definition note of the landscapes | **S-6a** goes to Tao; after his word, 6.3 code A of stage 6 |
| 4 | C.2 review of the landscape note, fix round, re-check; then **S-C0** goes to Tao | 6.4 code B of stage 6 |
| 5 | 6.5 audit of stage-6 code, fix round | after S-C0: C.3 code A of stage C (after 6.5's fix round, if that writes code) |
| 6 | M1.17 report of stage M1, when its inputs are complete | C.4, then C.5; 6.6 to 6.9 of stage 6 (build, tables, checks) |
| 7 | C.6 audit of stage-C code, fix round | 6.10 to 6.15: pilot array, scoring, forecasts, re-computation |
| 8 | 6.16 report of stage 6; then **G-L2d-3a** (Tao) | C.7 to C.9: builds, gates, qualification, timing unit; then **S-C1** (Tao) |
| 9 | none | C.10 to C.15: populations, data sets, truths, fits, scoring, re-computation |
| 10 | C.16 report of stage C | |
| 11 | **G-L2d-3b** (Tao) | |

Rule for a clash: when two high-effort steps are ready at the same moment, the one whose inputs were
complete first runs; the other waits. M1.17 is under the same rule. No stage waits for a stop or a gate
of another, with one exception that is a gate file and not a decision: stage C's fits wait for step 6.9.
Waiting for Tao at S-6a, S-C0 or S-C1 costs the other stages nothing. Tao may ask for a strict sequence,
or for the landscape note before the `U3` note, at approval (Q7).

## 11. Costs

### 11.1 Agent steps

| Stage | High effort (Fable or Opus) | Sonnet | Haiku |
|---|---|---|---|
| 6 | 5: 6.1 (Fable), 6.0b (Opus, short), 6.2, 6.5, 6.16 (Opus); fix rounds beside | about 14: three code steps, three re-checks, six runner steps, two re-computations, the number check | 4 |
| C | 4: C.1 (Fable), C.2, C.6, C.16 (Opus); fix rounds beside | about 13: three code steps, two re-checks, six runner steps, the second coupling computation, the re-computation, the number check | 3 |

Stage 6 without forecasts (Q2 = no): one code step, two runner steps and part of the audit less.

### 11.2 Stage 6, HPC CPU-hours

Basis: stage 3 measured 0.0189 CPU-h per pilot fit, post-fit work included (20.63 CPU-h for 1,092 fits);
1.78 CPU-h for its first array of 90 fits with checks; 2.70 CPU-h for 180 mode fits; 0.71 CPU-h for the
rebuild array and comparisons; 1.11 CPU-h for units and summary. Stage 4 measured 120.05 CPU-h for 4,576
forecast runs (0.0262 CPU-h per run), 3.13 CPU-h for 104 runs of item R and the probe, 13.20 CPU-h for
2,828 forecast unit tasks, 0.39 CPU-h for the forecast tables. **Assumption, marked:** a `U3` fit costs
what a `U2` fit costs. `U3` has more coefficients in data sets whose majors differ in copy number, so the
upper column takes twice the cost per `U3` fit. The first array's sacct use replaces the assumption.

| Item | Tasks | Expected CPU-h | Upper CPU-h | Basis |
|---|---|---|---|---|
| 6.0c re-reading and its checks | 1 job | 0.5 | 1 | assumption (it reads stored tables; stage 4's unit step, which built them, took 3.90) |
| Build of `lib_l2d_form3` | 1 job | 0.2 | 0.5 | assumption |
| First array | 90 fits with checks | 1.8 | 2.4 | measured, stage 3 (same shape); upper: the 30 `U3` fits twice |
| Rebuild array and comparisons | 90 tasks | 0.7 | 1 | measured, stage 3 |
| Mode check | 60 fits | 0.9 | 1.8 | measured, stage 3: 0.015 per fit |
| Pilot array | 546 `U3` fits | 10.3 | 20.6 | measured, stage 3: 0.0189 per fit |
| Scoring of the fits | units in parts, one summary | 1.1 | 1.5 | measured, stage 3 (the same data sets) |
| **Fits and their scoring** | | **about 15.5** | **about 29** | |
| Item R and the probe | 60 forecast runs | 1.8 | 2.3 | measured, stage 4: 0.030 per run |
| `U3` forecasts | 576 runs | 15.1 | 18.9 | measured, stage 4: 0.0262 per run; upper + 25% |
| Forecast unit tasks and tables | 476 unit tasks, tables | 2.6 | 3.3 | measured, stage 4, scaled |
| **Forecasts** | | **about 19.5** | **about 24.5** | |
| Small jobs (tables, counts, hashes, comparisons) | about 25 jobs | 1 | 2 | stage 4: under 1 in all |
| **Total without `hng`** | | **about 36** | **about 55** | |
| Stratum `hng`, only by the rule of 5.1 | up to 100 fits, 100 forecast runs, 100 unit tasks | 5 | 7 | the same unit costs |
| **Total with `hng`** | | **about 41** | **about 62** | |

Without forecasts (Q2 = no) the expected total is about 17 CPU-h. For comparison, stage 3 used 26.9
CPU-h and stage 4 about 242.

### 11.3 Stage C, HPC CPU-hours

**What is measured and what is not.** The cost per fit is measured in this line (0.0189 CPU-h, stage 3;
0.0181 for stage 4's main array). **The cost per population, per data-set task and per truth-object task
was measured by stage M1, and no file given to this amendment's author holds those figures.** The
main session writes them into the column "M1 measured" below from stage M1's sacct records before the
review; the review checks them. Until then the table uses amendment 1's planning assumption for a
population (1 CPU-h, range 0.25 to 3.53) and leaves the data-set and truth tasks unpriced. The timing
unit of step C.9 replaces every assumption before the arrays; its own estimate is logged at the top of
the range.

With the defaults of 8.3 (5 levels, 15 base seeds, both event conditions, one rate, 9 designs, 3 forms,
2 arms):

| Item | Tasks | CPU-h at the planning value | Range | M1 measured (main session fills in) | Basis |
|---|---|---|---|---|---|
| Truth-only prototypes of the note (C.1), on the Mac | — | 0 | | | landscape evaluation only |
| Builds, old-path and law gates (C.7) | a few jobs; 2 populations rerun for the old path | under 5 | | | assumption |
| Truth-only qualification (C.8) | 150 landscapes (5 × 2 × 15), two simulator styles | under 5 | | | assumption |
| Populations | 200 (150 ABM-Karst, 50 ABM-alfak) | 200 | 50 to 706 | per population: ____ | **assumption** (amendment 1, 6.2); ABM-alfak evaluates the landscape for every clone at every step (landscape definition 11), so it is the dearer simulator |
| Data-set tasks | 1,800 | not priced | | per task: ____ | amendment 1 left them to its timing unit |
| Truth-object tasks | 1,800 | not priced | | per task: ____ | the same |
| Realised coupling, data-set qualification | a few jobs | under 5 | | | assumption, after stage 1's 10 to 25 CPU-h for 2,828 data sets |
| Fits | 10,800 (3,600 per form) | 204 | 204 to 272 | | measured, stages 3 and 4: 0.0189 per fit; upper: `U3` at twice the cost. Assumes the new data sets cost what the frame's cost |
| Scoring | units in parts, rows, curve | 4 | 4 to 8 | | measured, stage 4: 3.90 for the units of 2,828 data sets and two forms, scaled |
| **Total without data-set and truth tasks** | | **about 420** | **about 270 to 1,000** | | |
| of it, the timing unit (C.9) and the first fit array | 20 populations, 180 + 180 tasks, 1,080 fits | 40 | logged at the top: about 91 + the tasks | | one tenth of the above |

Price of each alternative of 8.3, by the same arithmetic: each level is one fifth of the populations,
tasks and fits (four levels: about 340); 10 base seeds with ABM-alfak still on 5: three quarters (about
320); without events: one half (about 220); oracle arm only: half of the fits (about 320 in all).

**Forecasts on the new landscapes (not released; Q12).** 10,800 forecast runs at stage 4's 0.0262 CPU-h
are 283 CPU-h. On top come package E's references for 1,800 new data sets in two arms (the forecast from
the true landscape, the neutral forecast, the target records), whose unit costs are stage M1's and are
filled in by the main session with the others. The whole is priced at S-C1.

**Stated plainly for Tao's approval:** stage 6 is about 36 CPU-h expected (55 upper; 41 and 62 with
`hng`). Stage C is about 420 CPU-h at the planning value plus the data-set and truth tasks, and its real
price is known only after stage M1's unit costs are written in and, finally, after the timing unit. No
CPU cap applies. Every estimate is logged before its submission and the sacct use after. An estimate
exceeded by more than half is a standing stop.

**Disk.** Stage 6: 636 new records at stage 3's median of 0.18 MB and largest 0.72 MB: about 0.1 GB, at
most 0.5 GB. Stage C: 10,800 fit records, about 2 GB at the median and at most 7.8 GB; populations, data
sets and truth objects at stage M1's sizes, which the timing unit measures before the arrays.
Everything stays on RED. The Mac mirrors summaries only, under 20 MB per label.

## 12. Stops, and what Tao is asked

**Stops.**

| Stop | When | What Tao decides |
|---|---|---|
| Approval | before steps 6.0a and 6.1 | this file by its sha256; Q1 to Q12 below (a default stands unless he changes it) |
| **S-6a** | after 6.2 and 6.0c, before any code of the form | D1 (the same step seen from two ends: candidate I or L); D4 (copy numbers outside the fitted set); the design note by its sha256; `hng` as the rule gives it |
| **S-6b** | step 6.9, only if a check before the pilot fails (5.3), a count differs from 6.1, or a C++ change or a path that cannot follow a variable design turns up (R6, D5) | how to go on, with the failing rows listed |
| **S-6c** | step 6.13, only if item R or the probe fails, or more than 5% of the `U3` fits failed | how to go on; for failed fits, whether a defect is at work (if none is found the failures stand and row `fail` is read) |
| **S-6d** | step 6.15, only if a defect check of 6.6 fails | whether the defect is fixed by a new code version with its own audit and the scoring is done again, or the reading goes into the report with the reservation named |
| **G-L2d-3a** | after step 6.17 | section 9.1 |
| **S-C0** | after C.2, before any landscape code | the definition note by its sha256: the family, the levels, the base seeds per level, the events, the gates' tolerances |
| **S-C1** | after C.9, before the population arrays | go or not, with the measured coupling per level, the realised coupling of the timing unit and the measured price; forecasts (Q12) |
| **S-C2** | only on a failed gate of 8.4 (old path; law; a level whose measured coupling misses its set value; step size; the realised coupling), the guard cannot serve the new tables without an edit, or a failed defect check of the scoring | how to go on. A level that cannot be reached is dropped or replaced only on Tao's word |
| **G-L2d-3b** | after step C.17 | section 9.2 |

Standing stops of plan section 11 apply: a forbidden read; a guard or isolation failure; a start check
answered yes; a hash that differs; a frozen definition that would have to change; an estimate exceeded by
more than half; free disk below 300 MiB. At a stop: an entry in `log/L2D_MAIN.md`, one phone push as
`RELAY.md` section 3 says, the same in chat, then wait. Outcome rows and levels of the curve are not
stops.

**Open questions, each with a proposed default.**

| # | Question | Proposed default | Why |
|---|---|---|---|
| Q1 | Does S-3's ruling ("no material difference" judged at sides without data) hold for `U3`'s row U, in the pilot and at every level of the curve? | Yes, unchanged; the strict reading beside in every table | It is the rule in force in stages 3 and 4. All forms and levels are then read by one rule. A material cost at sides with data still gives row `cost` |
| Q2 | Does the pilot of stage 6 include forecasts? | Yes | Section 6.3: a forecast is how a user meets the form; `U3` differs most outside the domain; `K0` and `U2`'s forecasts exist, so it costs about 20 CPU-h; it may spare a whole-frame run. Against: one more code step and a larger audit |
| Q3 | Is the re-reading of the stored stage-4 tables by hinge (step 6.0) run? | Yes | It is the only way to know where `U2` is already uncoupled; it costs no fit and under 1 CPU-h; it answers on 2,828 data sets what the pilot answers on 476 |
| Q4 | Does the work wait for Tao after step 6.0, before the design note? | No. Its numbers go to Tao in chat when they exist and formally at S-6a | Tao decided (b) already; the note runs beside the re-reading; no code of the form is written before S-6a in any case |
| Q5 | Is the stratum `hng` drawn when the rule of 5.1 says so? | Yes | Without it the pilot might hold too few units off the hinge to say anything about the one place where `U3` differs from `U2`. It costs about 5 CPU-h and is read beside |
| Q6 | Which `U2` fits stand beside `U3` in the pilot: stage 4's records or stage 3's? | Stage 4's | They are identical in all 576 rows (stage 4's carry-over check), and stage 4's forecasts name them |
| Q7 | Order | Section 10: the `U3` note first, then the landscape note; no strict sequence of the stages | The `U3` note's predictions for every level are wanted before the landscapes are fitted; stage C's fits need stage 6's checks anyway |
| Q8 | Does the stage-6 pilot on the study's own landscapes still run, now that stage C exists? | Yes | It is the one reading on the study's full landscapes, with stored `U0` and `U2` fits and forecasts, for about 36 CPU-h; and its checks are what releases stage C's fits |
| Q9 | Which levels of the set coupling? | Five: −0.9, −0.5, −0.25, 0, +0.25 | Section 8.3. Confirmed or changed at S-C0, after the note has shown which levels the family can reach |
| Q10 | How many base landscapes per level? | 15 base seeds shared by all levels; ABM-alfak on the first 5 | Section 8.3 |
| Q11 | With driver events? | Both: without events, and with one chromosome event (×2) | Section 8.3 |
| Q12 | Forecasts on the new landscapes? | Not now; priced at S-C1 and asked again at G-L2d-3b | Section 8.3 and 11.3 |

Decided by Tao later and not now: D1 and D4 at S-6a (the note gives the facts first); the family and the
gates' tolerances at S-C0. Not asked of Tao (technical, settled by the notes): D2, D3, D5 to D9, and the
points of 8.2, unless a note finds a reason to ask.

## 13. Reuse, and how the new stages are kept apart

**Reused unchanged (read or sourced, never edited, never written):**

- the stored `U0` fits of stage 2; stage 3's selection lists, node-kinds table (70 nodes) and stored
  times; stage 4's `U2` records and `U2` forecasts of the pilot's rows, its per-unit, fits and base
  tables, and its presence table of `K0`, `T` and the target records; package E's `K0`, `N`, `T`, target
  records, stored scores and its forecast cells file; the pinned engine library `lib_alfak_dev_f93b2d2`;
- the runner library, the guards, stage 1's library, the measures libraries of packages D and E, and the
  one file of stage F's code that stage 4 sourced (`R/kn_l1e_fc_lib.R`);
- `hpc/l2d_form_sacct.sh` and `hpc/l2d_form_nodekinds.sh`, which take job ids or any file with a `node`
  column (stage-4 note 3.2);
- `R/kn_l2d_fc_lib_Ver2.R`, if the note finds that none of its functions is bound to the name `U2`;
  else a marked copy;
- for stage C: the study's landscape code, simulators, constructors, driver layer, truth and
  qualification code, as the base of the study copy and as the unchanged path for everything but the
  new family.

**Marked copies** (each a copy of the named file with every change marked; the audits of steps 6.5 and
C.6 show that it differs only where marked). They are needed because the stage-3, stage-4 and stage-M1
files refuse every label, variant and library but their own (their headers; stage-4 note 3.2).

| New file | Copy of | Changes |
|---|---|---|
| `R/kn_l2d_form3.patch` | `R/kn_l2d_form.patch` | `U3` added; `KnL2dBuild: form3` |
| `hpc/l2d_s6_build.sh` | `hpc/l2d_form_build_Ver2.sh` | the new patch; library `lib_l2d_form3`; refuses to overwrite |
| `R/kn_l2d_s6_plugins.R` | `R/kn_l2d_form_plugins_Ver2.R` | library `lib_l2d_form3` and its build; variants `L2d-U0`, `L2d-U2`, `L2d-U3`, `L2d-U3-m1` to `-m4`; the new fields of `extra`; the gate file of stage 6; the purposes of stages 6 and C |
| `R/kn_l2d_s6_checks.R` | `R/kn_l2d_form_checks_Ver3.R` | the structure, gradient, rebuild and mode checks for `U3` |
| `R/kn_l2d_s6_tasks.R` | `R/kn_l2d_s4_tasks.R` | rows from stage 3's lists; purposes and label of stage 6 |
| `R/kn_l2d_s6_score.R` | `R/kn_l2d_s4_score_Ver2.R` | forms `U0`, `U2`, `U3`; stage 3's strata; the hinge split; `U3` against `U2`; M2 and M3 per form |
| `hpc/l2d_s6_submit.sh`, `hpc/l2d_s6_array_task.sh`, `hpc/l2d_s6_job.sh`, `hpc/l2d_s6_job_submit.sh` | the four stage-4 scripts in force | label `l2d_s6_*`; the stage-6 tables, jobs and gate; logs under `log/L2d_s6/` |
| `R/kn_l2d_s6_fc_plugins.R`, `R/kn_l2d_s6_fc_task.R`, `R/kn_l2d_s6_fc_make_tasks.R`, `R/kn_l2d_s6_fc_units.R`, `R/kn_l2d_s6_fc_score.R`, `hpc/l2d_s6_fc_*.sh` | the stage-4 forecast files in force | variants `F-L2d-U3` and, for item R, `F-L2d-U0`; fit ids that end in `__L2d-U3`; label `l2d_s6_*`; `U2`'s stored forecasts read as a third member |
| `R/kn_l2d_cpl_tables.R`, `R/kn_l2d_cpl_population_task.R`, `R/kn_l2d_cpl_dataset_task.R`, `R/kn_l2d_cpl_truth_task.R`, `hpc/l2d_cpl_*.sh` | stage M1's table and task files and scripts in force | the new family and its level in the ids and keys; no rate rule; label `l2d_cpl_*` |
| `R/kn_l2d_cpl_fit_tasks.R`, `R/kn_l2d_cpl_score.R`, `hpc/l2d_cpl_fit_*.sh` | stage 6's task-table, scorer and fit scripts | the new data sets' folder; three forms fitted; the level as a key; the curve |

**New:** `R/kn_l2d_s6_hinge.R` and its job script (step 6.0); `R/kn_l2d_s6_recompute.R`;
`R/kn_l2d_cpl_landscape.patch` and the R constructor `R/kn_l2d_cpl_landscape.R`;
`R/kn_l2d_cpl_qualify.R`; `R/kn_l2d_cpl_recompute.R`; the tests `R/tests/test_kn_l2d_s6*.R` and
`R/tests/test_kn_l2d_cpl*.R`; the notes `design/D2d_U3.md` and `design/D2d_COUPLING.md`.

**How the stages are kept apart.**

| Thing | Stage 6 | Stage C | Never |
|---|---|---|---|
| Label | `l2d_s6_<date>` (the date of the first array). The re-reading of 6.0 writes under `results_hpc/l2d/l2d_s6r_<date>/` | `l2d_cpl_<date>`: populations, data sets, truths, fits and tables under `results_hpc/l2d/l2d_cpl_<date>/` | `l2d_s3_*`, `l2d_s4_*`, stage M1's labels, the stage-2 folders; a label is never overwritten |
| Library | `lib_l2d_form3`, by its path, with its build hash in every record | the same for fits; the patched simulators and landscape library in folders of their own (`lib_l2d_cpl_*`) | `lib_l2d_form`, stage M1's libraries, the study's own simulator builds |
| Ids | fit `<dataset_id>__fit__karst__<arm>__L2d-U3`; controls `…__L2d-U0`, `…__L2d-U2`; mode fits `…__L2d-U3-m1` to `-m4`. The control ids equal stage 3's strings and are kept apart by the label folder | the level and the family are in the condition id, so in every landscape, population and data-set id; fit ids as stage 6's | an id of the design's 75 conditions |
| Seeds | fit: the stored default fit's key, `fit\|<dataset_id>\|karst\|default`, for every form; the plug-in stops otherwise. Mode starts have a key of their own with `U3` in it | landscape, population and data-set keys by the study's rules (`karst_next\|` prefix, base seed and level in the key; the keys shared between levels listed in the note); new base seeds from an unused range; fit key one per data set for all three forms | a form in a seed key; a base seed of the design |
| Forecasts | `<dataset_id>__fc__karst__<arm>__F-L2d-U3`; package E's 5 replicate seeds, `E1\|forecast_abm\|<dataset_id>\|<i>` | none in this amendment | package E's folder is read only |
| Resample seed keys | `d1\|table\|l2d_s6\|…` for the fits; `L2F\|boot\|…` with the pair `U3` and the label in it for the forecasts. `U2`'s intervals are computed again under stage 6's keys; stage 3's and stage 4's own intervals are quoted beside | `d1\|table\|l2d_cpl\|…`, the level in the key | reuse of a key of another stage |
| Purposes | `L2d-s6-check`, `L2d-s6-modes`, `L2d-s6-pilot`, `L2d-s6-fc` | `L2d-cpl-fit` and the population, data-set and truth purposes the note names | |
| Slurm job names | `kn2_l2d_s6_fit_<check\|modes\|pilot>`, `kn2_l2d_s6_<job>`, `kn2_l2d_s6_fc_*`, `kn2_l2d_s6r_*` | `kn2_l2d_cpl_<pop\|ds\|truth\|qual\|fit\|job>_*` | a job this line did not submit is never cancelled or changed |
| Gate files | `log/gate_l2d_s6_checks.txt`, `log/gate_l2d_s6_fc.txt`, each with the build hash and the label | `log/gate_l2d_cpl_fits.txt`, and stage 6's checks file | |
| Logs | `log/L2d_s6/`; `log/L2D_6.*.md` | `log/L2d_cpl/`; `log/L2D_C.*.md` | `log/MAIN.md`, any file of O-L1e |

## 14. Numbers this amendment fixes or uses, and their kind of evidence

| Number | Value | Kind |
|---|---|---|
| Tolerances of row U; row `fail`; row `open` (counts) | 0.05 and 0.02; more than 5%; fewer than 10 bases or 200 one-sided units | amendment 1's choice, fixed before stage 3's pilot; reused unchanged, in the pilot and at every level of the curve |
| Row `none` of row U | Cu none, Ci neither cost nor help | Tao's ruling at S-3, kept at Q1 of amendment 2; reused (Q1 here) |
| Margin and word pattern of row F; smallest number of bases | 0.10 of the headroom; 6 | amendment 2's (the margin is O-L1e's judgement); reused unchanged |
| Gradient, rebuild, mode check | 1e-3, 1e-4, 1e-4 · max(1, \|g\|); 1e-8; 4 starts, 0.01, stop at 3 above `U0` | amendment 1's choices; reused |
| Mode counts reused; stop for `U3` | 2 of 15 (`U0`), 1 of 15 (`U2`); 5 or more, or fewer than 12 readings | simulation (stage-3 report 4.1); arithmetic 2 + 3; the plug-in note's tightening T5 |
| Rule for stratum `hng` | fewer than 200 one-sided units off the hinge, or fewer than 10 bases; up to 100 data sets | this amendment's choice, after row `open` (counts) and the size of `evt` |
| Re-reading: agreement with stage 4; sums | 1e-10; 34,801 one-sided units, 68,793 informed sides | stage 4's agreement; simulation (stage-4 report, outcome) |
| Near-bound words | within 0.005 of a bound; 200,000 resamples | stage 4's practice (its report 6.2) |
| Item R and probe of the pilot | 30 runs each: the check set in both arms | this amendment's choice |
| Pilot rows | 368, 100, 40; 476 oracle and 100 default; 576 = 546 + 30; 1,104 = 368 × 3; 2,828 / 476 = 5.9 | simulation (stage-3 report 4.2); arithmetic |
| New fits of stage 6 | 30 + 30 + 30 in the first array; 60 mode fits; 546 in the pilot array; 696 in all, 636 of them `U3` (576 + 60) | arithmetic |
| Share of one-sided units at the reference karyotype | 24.1% (8,375 of 34,801) | simulation (stage-4 report 2.1) |
| True coupling; fitted coupling of `U0`; λ | −0.531 [−0.618, −0.385]; −0.700 [−0.743, −0.643]; 0.149 | simulation (stage-1 report 3.2; form note A5); the last a reading, not a measurement |
| True coupling by cell | `bg-G` −0.981; `chr` −0.675; `iso` −0.637; `ctx` −0.448; `bg-MG` −0.284 | simulation (stage-1 report 3.2, `m3_split`; the two backgrounds on 2 to 9 bases) |
| Cu of `U2` by cell | 1.127 [1.017, 1.199]; 1.021; 1.021; 1.015; 1.006 [0.993, 1.045] | simulation (stage-4 report 3.1) |
| 0.350; 0.2534; 1.019; 3.5% | half of 0.700; 2 · 0.700 · 0.531 − 0.700²; 1 / 0.981; √(1 + 0.149 · 0.49) − 1 | arithmetic on the rows above (form note A5) |
| 0.062; 0.995; 0.969 | 2 · 0.531 − 1; √(1 − 0.062 · 0.15); √(1 − 0.062) | arithmetic, **new here and unverified**: the formula of form note A5 with slope −1 |
| Coupling of one sine wave | −cos δ | derived by this author, **unverified**; for the definition note to check |
| M4 of `U0` and `U2`; Cu and Ci of `U2` | 0.981, 0.999; 1.0227 [1.0137, 1.0474], 1.0157 [1.0081, 1.0282]; 1.0275 on the units of M4 | simulation (stage-4 report) |
| Forecast row of `U2` | D −0.00025 [−0.0060, +0.0020]; margin 0.134 | simulation (stage-4 report) |
| Stage 3's 19 wrongly low units of `U0` | all at majors other than the reference, 17 at a distance of 0.25 or more from the centre | simulation (stage-3 report 2.1) |
| Levels of the set coupling | −0.9, −0.5, −0.25, 0, +0.25 | this amendment's proposal (Q9); −0.5 after the measured −0.531; −0.25 and 0 around the formula's break-even |
| Base seeds per level; simulators | 15; ABM-Karst 15, ABM-alfak 5 | the study's development half (design note 3.2, 3.3); proposal (Q10) |
| Designs; rate; driver multiplier | 9 (11, 26, 70 days × 65, 220, 640 cells); 4.9e-4; ×2 | design note 7.6 and 2.6; proposals |
| Counts of stage C | 200 = 5 × 2 × 20; 150 landscapes; 1,800 = 200 × 9; 10,800 = 1,800 × 6; timing unit 20, 180, 1,080 | arithmetic |
| Gates of 8.4 | coupling within 0.05 of the set level; step size within 0.9 to 1.1 of the level −0.5 | this amendment's proposals; the note fixes them with their power, Tao approves at S-C0 |
| Cost per fit; first array; modes; rebuild; scoring | 0.0189 CPU-h; 1.78 for 90; 2.70 for 180; 0.71; 1.11 | HPC record (stage-3 report 4.5, 7) |
| Cost per fit, stage 4's main array | 0.0181 CPU-h (71.74 / 3,960) | HPC record (stage-4 report 7); arithmetic |
| Cost per forecast run; item R and probe; unit tasks; tables | 0.0262 CPU-h (120.05 / 4,576); 3.13 for 104; 13.20 for 2,828; 0.39 | HPC record (stage-4 report 7); arithmetic |
| A `U3` fit costs a `U2` fit; upper: twice | | **assumption**, replaced by the first array's sacct use |
| Cost per population | 1 CPU-h; range 0.25 to 3.53 | **assumption** (amendment 1, 6.2); to be replaced by stage M1's measured figure, which the author did not have |
| Cost per data-set task and per truth task | not priced | stage M1's measured figures, to be written in by the main session |
| Stage C totals | 204 = 10,800 × 0.0189; 272 = 204 + 3,600 × 0.0189; about 420 = 200 + 204 + 4 + up to 15; 91 = 20 × 3.53 + 1,080 × 0.0189 | arithmetic |
| Forecasts on the new landscapes, runs alone | 283 CPU-h = 10,800 × 0.0262 | arithmetic; not released |
| Whole-frame run of `U3`, for orientation | about 225 CPU-h | arithmetic on stage 4's use (242 less about 17 set aside or diagnostics); priced anew at the gate |
| Stage 3 and stage 4 totals | 26.9 CPU-h; about 242 CPU-h | HPC record (the two reports) |
| Record size | median 0.18 MB, largest 0.72 MB; 10,800 × these = 1.9 GB and 7.8 GB | HPC record (stage-3 report 7); arithmetic |

## 15. Files this amendment will create

Stage 6: `briefs/L2D_6.*.md`, `log/L2D_6.*.md`; `design/D2d_U3.md` (and `_r2` after its fix round);
`R/kn_l2d_s6_hinge.R`, `R/kn_l2d_form3.patch`, `R/kn_l2d_s6_plugins.R`, `R/kn_l2d_s6_checks.R`,
`R/kn_l2d_s6_tasks.R`, `R/kn_l2d_s6_score.R`, `R/kn_l2d_s6_recompute.R`, `R/kn_l2d_s6_fc_plugins.R`,
`R/kn_l2d_s6_fc_task.R`, `R/kn_l2d_s6_fc_make_tasks.R`, `R/kn_l2d_s6_fc_units.R`,
`R/kn_l2d_s6_fc_score.R`, `R/tests/test_kn_l2d_s6*.R`; `hpc/l2d_s6_build.sh`, `hpc/l2d_s6_submit.sh`,
`hpc/l2d_s6_array_task.sh`, `hpc/l2d_s6_job.sh`, `hpc/l2d_s6_job_submit.sh`, `hpc/l2d_s6_fc_*.sh`,
`hpc/l2d_s6_hinge_job.sh`; the library `lib_l2d_form3` on RED (and a temporary one on the Mac for unit
tests, removed after them); `log/gate_l2d_s6_checks.txt`, `log/gate_l2d_s6_fc.txt`; `log/L2d_s6/`;
`results_hpc/l2d/l2d_s6r_<date>/` and `results_hpc/l2d/l2d_s6_<date>/` (fits, forecasts, units, tables,
protocol hash file; summaries mirrored), `results_local/l2d_s6_*/`; `report/REP_L2d_stage6.md`; gate note
`log/G-L2d-3a.md`.

Stage C: `briefs/L2D_C.*.md`, `log/L2D_C.*.md`; `design/D2d_COUPLING.md` (and `_r2`), its prototypes
under `results_local/l2d_cpl_proto/`; `design/tables/l2d_cpl_*.tsv`; `R/kn_l2d_cpl_landscape.patch`,
`R/kn_l2d_cpl_landscape.R`, `R/kn_l2d_cpl_tables.R`, `R/kn_l2d_cpl_population_task.R`,
`R/kn_l2d_cpl_dataset_task.R`, `R/kn_l2d_cpl_truth_task.R`, `R/kn_l2d_cpl_qualify.R`,
`R/kn_l2d_cpl_fit_tasks.R`, `R/kn_l2d_cpl_score.R`, `R/kn_l2d_cpl_recompute.R`,
`R/tests/test_kn_l2d_cpl*.R`; `hpc/l2d_cpl_*.sh`; the patched simulator and landscape libraries
`lib_l2d_cpl_*` on RED; `log/gate_l2d_cpl_fits.txt`; `log/L2d_cpl/`;
`results_hpc/l2d/l2d_cpl_<date>/`, `results_local/l2d_cpl_*/`; `report/REP_L2d_coupling.md`; gate note
`log/G-L2d-3b.md`.

Both: new rows in `isolation/LEDGER_L2d.tsv` (one per number of section 14), entries in
`log/L2D_MAIN.md`, `log/L2D_hpc_estimates.md`, `log/L2D_hpc_actual.md`. Slurm job names begin with
`kn2_l2d_s6` or `kn2_l2d_cpl`. A later version of any file is a new file (`_Ver2`, `_r2`). No existing
file is edited.
