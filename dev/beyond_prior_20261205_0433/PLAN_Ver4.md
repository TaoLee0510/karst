# Beyond the landscape prior: attribution and candidates. Plan, version 4

- **Status:** version 2 confirmed by Tao on 2026-12-05 at about 10:25 EST ("Confirmed. Follow the D1–D8 recommendations and incorporate these two points
  into the plan. Write out the full plan."). Version 3 applies Tao's rule of 10:4x that real data are test data only, and
  the amendments of the log entries of 10:36 (inputs); Tao agreed at about 10:50 ("Agreed. Make the recommended changes and prepare a separate plan
  once the audit results are available").
- **Version 4** (2026-12-05, about 11:40) gathers into the text what version 3 carried only in its log:
  - the provenance variants (11:10);
  - Tao's HPC rule (11:13);
  - the inventory (11:19);
  - the conditions C1–C7 of gate G0 (11:34).

  It changes no decision of Tao's.
- **Written** by the main session (Opus 5.5). `PLAN.md` (draft 1), `PLAN_Ver2.md` and `PLAN_Ver3.md` are
  kept unchanged.
- **Evidence:** `SURVEY.md` of this folder; the pilot scripts and tables are in `pilot/`.
- **The driver study's step 1** (`../driver_landscape_20261204_1610/report/REPORT_step1.md`) passed its
  gate G1 at 10:09 the same day. Its formal tables are an input here.

## 0. Tao's decisions and what changed

**Version 4 (2026-12-05, about 11:40).** No new decision. Written into the text:
- the provenance variants B8, E2, E3, H1–H4 (Tao confirmed `../realdata_provenance_20261205/PLAN.md` at
  11:10);
- Tao's HPC rule of 11:13: no CPU-hour cap, no approval of resource reports; estimate before, record
  actual use after;
- the inventory of 11:19: every real data set has been seen by KARST before, Kester and Curtis only
  descriptively;
- gate G0's conditions C1–C7 (`log/G0.md`): one platform, refitted baselines, identity checks with
  code-1 data sets, the code-1 sensitivity, measures fixed before any fit, and the definitions of B2,
  B7 and G1.


**Version 3 (2026-12-05, about 10:50).**

- **Real data are test data only** (Tao, 10:4x): "I want to keep all Salehi data unseen by KARST. Real datasets like Salehi and GBM should
  be reserved for testing the method."
  - No real data set (Salehi, GBM, HNSC, ovarian, melanoma, Kester, any other) is used in development,
    attribution, selection or as side evidence.
  - Step 2 of version 2 (real-data checks R1–R3b) is removed from development. Real data enter only in
    the final test (section 9), after the configuration is frozen and confirmed on simulations, and only
    with Tao's separate approval.
  - The item "real-data checks repeated with the chosen configuration" is removed from the items
    reported beside the verdict; it is part of that final test.
  - D5 (Salehi development lines) is withdrawn.
  - Cost: development has no real-data side evidence, and the never-seen level of the initial state has
    no empirical handle (R3b); it rests on simulations and theory.
- **KARST defaults already shaped by real data** (for example `initial_state = "balance"`, kept in
  348addd after Salehi results) are not re-derived in this plan. A read-only audit
  (`../realdata_provenance_20261205/`) lists them; a separate plan follows (Tao, about 10:50).
- **Inputs** (log 10:36, W0.3): TB-D2 seeds 105001–105015 with ids `drv2_L01`–`L15`; TB-O development is
  12 landscapes × 14 scenarios = 168 data sets (no w0.2 class); the TB-O held-out default fits are rerun
  with db9893c.

**Version 2.**

**Decisions D1–D8**, all as recommended (section 13 of draft 1):

| Id | Decision |
|---|---|
| D1 | The attribution covers all places P1–P5 and the chromosome-effect prior (P0) together. |
| D2 | Step 0 starts now. The step-1 code starts after the driver study's G1, which has passed. |
| D3 | The driver study's step 2 (changing the chromosome-effect prior) is folded into this study. Its candidates are judged here together with the initial-state candidates. The driver study stops after its step 1. |
| D4 | Kester stays sealed. |
| D5 | Withdrawn in version 3: no real data in development (Tao's rule). |
| D6 | The step-1 arrays go after the HPC maintenance, i.e. after 2026-12-11 18:00. |
| D7 | Roles as in section 10. |
| D8 | Confirmation on 15 new driver landscapes (seeds 105001–105015 since version 3; 95001–95015 were taken). The held-out half of the own benchmark is reused as a no-loss check. |

**Added at Tao's request (10:24 exchange):**

1. **Cross-condition development** (section 8.3). Each candidate for one prior is developed under both
   settings of the other prior:
   - initial-state candidates under the default and the "driver known" chromosome prior;
   - chromosome-prior candidates under the default and the true initial state.

   A candidate is kept only if it helps under the default and does not hurt or overshoot under the
   other side's oracle.
2. **A combination stage with an overshoot check** (section 8.4). The best candidates of different
   places are combined only after each passed on its own. The combination is kept only if it does not
   overshoot and gains over the better single candidate.

**Other changes from draft 1:**

- The driver study's three step-2 candidates appear as place P0, forms K0a–K0c (section 8.1). Their
  gain criterion G-c (section 8.5) takes over the driver study's primary tests.
- Every variant of step 1 is now run on both A0 and A1 (a crossed design), not "where it applies".
- Resources updated for the extra candidates and the crossed runs (section 11).
- Step-0 package W0.2 is now concrete: the driver study's formal tables exist.

## 1. Tao's request, restated

> Assume the prior has been changed and the problem is not perfectly solved. Research where KARST's
> predictions are most likely to improve, and make a plan, written into the dev folder. Consider the
> real process of karyotype evolution, how the data are sampled, the distribution of real data, which
> mathematical forms can explain them, and how to draw as much information from the data as possible.

**What this plan delivers:**

1. a measured answer to "where is the accuracy lost", place by place, on data with known truth;
2. (removed in version 3: real data enter only the final test of section 9, with Tao's approval);
3. for each place that matters, at most one candidate change, developed and confirmed under criteria
   fixed in advance;
4. where places interact, one combination judged as a whole;
5. a statement of what two time points cannot identify, and how KARST should report it.

**What it does not do:** change the package. A package change needs its own plan and approval
afterwards.

## 2. Rules (all in force)

- **Patch form.**
  - Everything lives in this folder.
  - Nothing in `R/`, `src/`, `benchmark/`, `validation/`, `doc/` or another study's folder is edited.
  - Model changes are patch files on an exported copy of karst db9893c, built into this study's own
    libraries. The driver study's `driver_known.patch` is reused unchanged.
- **Design premise.** Two sparse time points are the first-class case. No candidate may trade their
  accuracy for a gain elsewhere.
- **Fixed.**
  - β = 5e-5 in every fit; no estimate of β or of a noise term from the counts.
  - The input karyotypes are taken as correct.
  - GRF backgrounds only (no RMF).
  - No cohort fits.
- **Not proposed:** the directions of `SURVEY.md`, section 6.
- **Criteria before results.**
  - Every threshold is written before the fits it judges, and is not changed afterwards.
  - "Not evaluable" counts as not passed.
  - Anything looked at beyond the plan is labelled exploratory.
- **Data.**
  - Simulated data sets are made on the Mac, because the simulator's draws differ between platforms.
    The HPC only fits.
  - Patient data are read in place, never copied into the repository, and reported only in aggregate.
  - Each test set is used for one purpose: development or confirmation.
- **HPC.**
  - No CPU-hour cap and no approval of resource reports (Tao, 11:13; global rule). Before each
    submission an estimate goes into the log (tasks, memory, time, CPU-hours); jobs are submitted
    without waiting; after each array the actual use (sacct CPU-hours, wall time, failures) goes into
    the log and the report. Tao is told in chat what was submitted.
  - `--qos=xxlarge` on the command line; `--time` at most 12:00:00; one fit per task; no throttle.
  - An add-hours monitor in qos small, for 3 days, with every array.
  - NODE_FAIL is never resubmitted (Slurm requeues it).
  - Memory tiers: 8G → 16G → … → 1000G; a fit is recorded as failed only at the top tier.
  - Results go to `/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433/`.
  - Maintenance: 2026-12-09 06:00 to 2026-12-11 18:00. No array runs across it (D6).
- **Local.** At most 2 heavy R processes at a time. A running Rscript's files are never edited.
- **Git.** Nothing is committed. No Claude attribution anywhere.
- **Language.** Files, figures and code comments in English. Write "time point", never "sample" for a
  column of the input.

## 3. Questions

| Id | Question | Step |
|---|---|---|
| Q1 | On data with known truth, how much of the loss in recovering fitness differences comes from each place? Alone and together? The places: the chromosome-effect prior (P0), the initial state (P1), the passage from majors to neighbours (P2), observed karyotypes outside the domain (P3), the form of a chromosome's effect (P4), the level of the division rate (P5). | 1 |
| Q3 | For each place that matters: is there a form that gains on rising karyotypes or on the driver's step, and loses nothing on stationary, neutral, short-interval and sparse data? | 3 |
| Q4 | Do the changes to P0 and P1 add up, or does one replace the other? Does their combination overshoot? | 1 (crossed design), 3 (combination stage) |
| Q5 | For a karyotype unseen at the first time point, what range of fitness is compatible with the counts, and how should KARST report it? | 3 (K1d) |

## 4. Test sets

| Id | Data | Truth | Role |
|---|---|---|---|
| TB-D | Driver landscapes `drv_L01`–`L15` of `../driver_landscape_20261204_1610/` (seeds 93001–93015): 719 driver and 695 control data sets, both timings. Default and "driver known" fits exist. | yes | Development |
| TB-D2 | 15 new driver landscapes `drv2_L01`–`L15`, seeds 105001–105015 (free in the seed register, `w03/seed_check_alt_105001.tsv`), made with the driver study's audited generator; arms A0–A3, both timings, the same time points and depths as TB-D | yes | Confirmation, used once |
| TB-O | Own benchmark (benchmark_rc, own round): 8 core and 6 stress scenarios (`short_30d`, `short_60d`, `shift` ×2, `turned` ×2). Development: 12 landscapes with data (w0.4–w1.6, 3 each; none of w0.2) × 14 = 168 data sets. Held-out: 500 × 14. | yes | Development / confirmation. The held-out half has served as a no-loss check before; labelled as reused (D8). |
| TB-M | Paper ABM with the missegregation rate raised ×1 to ×16, fitted at β = 5e-5 | yes | Report only: does a candidate reduce the harm of too low a β? |
| — | Real data: Salehi, GBM, HNSC, ovarian, melanoma, Kester, Curtis | no | Not used in this study's development. Only in the final test of section 9, with Tao's approval. Every set has been seen by KARST before (`../realdata_provenance_20261205/INVENTORY.md`); Kester and Curtis only descriptively. "Sealed" for Kester means only that no decision was taken on it |

The frame of every set (which data sets, how many per cell) is fixed in a table before any fit of this
study.

## 5. Step 0: audit of the pilot, inputs from the driver study

No HPC. Starts now (D2).

- **W0.1, pilot recomputation.**
  - Another model recomputes the pilot tables T1–T4 and the control table from the stored fits.
  - It works from `SURVEY.md`'s definitions without reading the pilot code first, then compares, and
    reports every difference.
  - It reruns the refits of the pilot (mech1–mech3), at most 2 at a time.
- **W0.2, the driver study's formal tables.**
  - The formal step-1 tables (M1 to M5, `../driver_landscape_20261204_1610/results/step1/analysis/`)
    replace the preliminary scratch tables used by the survey.
  - Every number of `SURVEY.md` that came from the scratch tables is compared with the formal ones.
  - If any changes, the survey is rewritten as `SURVEY_Ver2.md`.
- **W0.3, inputs.**
  - The TB-D2 seeds are free in the seed register (done: 95001–95015 were taken; 105001–105015 are free).
  - The TB-O frame (development and held-out landscapes, 14 scenarios) can be built from the round's
    manifest.
  - (Version 2 only; not needed since step 2 was removed.) The real-data inputs are where the records
    say.
  - The driver study's generator, task runner and HPC scripts can be reused as they are: list what
    must change.
- **Gate G0.**
  - The pilot reproduces, and the test sets exist.
  - If the pilot's main finding (survey, sections 4.3 and 4.4: inflated initial abundance of rising
    majors, and recovery that moves with the initial-state settings) does not reproduce: stop and
    report.

## 6. Step 1: attribution on simulated data

**Idea.**
- Change one assumption at a time to its true value or to an alternative, refit, and measure what is
  gained on driver data and what is lost on stationary data.
- The "oracle" variants use the truth. They are upper bounds, not candidates.

**Data.**
- TB-D: the primary driver data sets and their controls. The primary data sets are arms A1–A3 at T15,
  T50 and T85 at the main depth, and T50 at the sparse depth.
- TB-O: the development landscapes, all 14 scenarios, for the variants that need no truth about a
  driver.

**Crossed design.** Every variant B to G is run twice:
- on top of the default chromosome prior (A0);
- on top of "driver known" (A1).

So for each place the table shows its gain with the chromosome prior at its default and at its oracle.
On TB-O there is no driver, so only the A0 versions run there.

| Id | Place | Variant | How |
|---|---|---|---|
| A0, A1 | P0 | Default; driver known (oracle of the chromosome-effect prior) | Refitted in the step-1 arrays with this study's builds (C2); the driver study's stored fits serve only as a replay check |
| B1 | P1 | History = interval | Argument |
| B2 | P1 | History = true age of the population at the first time point (timing b and its controls): days since the founder, times `birth_rate` (1), in KARST's history unit | Argument |
| B3 | P1 | Free initial state | Argument |
| B4 | P1 | No later-frequency centring, under balance and under free | Patch (R) |
| B5 | P1 | Never-seen level 1e-4, 1e-5, 1e-6, 1e-7 (free) | Argument |
| B6 | P1 | Balance SD 3 | Argument |
| B7 | P1, oracle | True initial abundances: a state present in the true population at the first time point gets a prior centred on log(true frequency × depth at the first time point), SD 0.1; a state absent from the true population keeps the default prior of its kind (C7) | Patch (R and C++: one integer data vector; W1.1) |
| B7b | P1, oracle | Full initial-state oracle (Tao 2026-12-05, option ii of W1.4a A1): states present in the true population at the first time point as in B7; every domain state absent from it is also listed, at mean log(0.5 × cells sampled at the first time point / true population size at the first time point), SD 1. B7b is P1's oracle in criterion 2 and in X1–X3; B7 is reported beside it as the oracle for present states only | Frame only (uses B7's patch) |
| C1 | P4, oracle | A step covariate for the driver chromosome in place of its dosage and curvature | Patch (R) |
| C2 | P4 | Gain slope and loss slope about the modal copy number, for all chromosomes | Patch (R) |
| D1 | P5, oracle | `birth_rate` = the true cell-weighted mean rate of the majors | Argument |
| D2 | P5 | `birth_rate_log_sd` 1 in place of 0.05 | Argument |
| E1 | P3 | Observed karyotypes outside the domain ranked by the trend (rule R1 of `patch/outside_rank`) | Prediction only, no refit |
| F1 | P2 | A separate residual scale for the majors | Patch (C++ template) |
| G1 | all | Counts drawn at 100 times the depth from the true frequencies | New data sets, made on the Mac with new keys (`<id>|depth100`); separates sampling noise from model bias |
| X1–X3 | together | A1 + B7b; A1 + B7b + C1; A1 + B7b + C1 + D1 + E1 (B7b in place of B7 since 2026-12-05 15:04) | What remains after all oracles is P2 or unexplained |
| B8 | P1 | History averaged over the candidates, weights exp(−objective), in place of rule B; run whether or not P1 passes (provenance plan, A) | Patch (R, prediction side) |
| E2 | P3 | **Dropped 2026-12-05 13:59 (Tao, option b; see log).** Was: larger domain, majors plus two-step neighbours ("wide"); a reconstruction of an alfak2 variant judged earlier on Salehi only. The patch stays in the build, unset, and is not run | Patch (R), not run |
| E3 | P3 | Observed karyotypes outside the domain in the likelihood with their own residuals ("observed"); a reconstruction, as E2 | Patch (R, maybe C++) |
| H1 | — | `shell_power` 0.5, 1.2 (default 0.85); on A0 only; descriptive | Argument |
| H2 | — | `shell_sd` 0.25, 1 (default 0.5); on A0 only; descriptive | Argument |
| H3 | — | `initial_frequency` sd 1, 5 (default 3; the level is B5); on A0 only; descriptive | Argument |
| H4 | — | Scale bounds [1e-4, 0.5]: the share of fits with a scale at a bound, from the step-1 fits; no refit; descriptive | — |

- **Identity check (gate I1).** Every patch keeps the original behaviour when its option is unset:
  identical fits on 10 data sets, as in the driver study. The check runs on the HPC with the study's
  builds, and at least 3 of the 10 data sets have convergence code 1 (C3). If a code-1 fit differs
  while all code-0 fits are identical, the patch is not accepted until the cause is found; most likely
  for the C++ patch F1.
- **One platform (C1).** Only HPC fits enter the tables: one image, the study's builds, the CPU model
  recorded in every sidecar. No Mac fit is compared with an HPC fit. (Mac and HPC fits of the same
  data set differed in 5 of 9 default refits, all with code 1; each platform repeats itself exactly.)
- **Patches that must work together.** The B, C and F patches must also build and pass I1 together
  with `driver_known.patch`.

**Measures.**

- **Major-level recovery:** the fitted rate difference between favoured and reference majors, over
  the true difference on the same majors.
- **M1** of the driver study, and its driver part by the kind of pair (survey, section 4.2).
- **Inflation (C5), fixed now:**
  - *primary:* log((expected + 0.5) / (counted + 0.5)) at the first time point for the favoured class
    of the data set's first driver: expected = the fit's initial abundance summed over the favoured
    majors, counted = their cells at the first time point (the survey's version);
  - *secondary:* the same per state, for "risers": majors with at most 2 cells at the first time point
    and at least 5 at the second;
  - both reported, with the median over landscapes.
- **Major-level recovery (C5):** weights count at the first time point + count at the second; the
  visibility filter of the driver study (P-A data sets visible at the second time point); at least 10
  landscapes per cell.
- **The benchmark's scores** at distances 0, 1 and 2, on controls and on TB-O: RMSE relative to
  predicting zero, Spearman, sign accuracy of one-step pairs, coverage.
- **Fit health:** convergence codes, failures, time; the code-1 share per variant and cell, and the
  history switches against its baseline (C4).
- **Code-0 sensitivity (C4):** the attribution recomputed on pairs with code 0 on both sides.

**Statistics.**
- Per landscape first, then the median over landscapes, with a bootstrap over landscapes (10,000
  draws, fixed seed).
- Differences are paired within the draw.
- At least 10 landscapes per cell, otherwise "not enough data".
- Reports state that interval bounds of a median over 10–15 landscapes depend on the draws (the
  driver study's check, finding F8). No rule of this plan uses a bound to more precision than 0.01.
- **From step 3 on (Tao 2026-12-06):** every interval a rule reads (8.3, 8.4 O-2, 8.5 G-a, G-b, G-c and the N criteria where they use an interval) is the **exact bootstrap quantile** of the median over landscapes (computed exactly, no random draws); results with the fixed seed 20261205 are reported beside it and do not decide.

**Output.** One attribution table. For each variant on A0 and on A1, it gives:
- the gain against A0 on the driver data;
- the gain against A1 on the driver data;
- the change on stationary data.

Each with its interval. It also gives an interaction table: for each P1 variant, its gain on A0 minus
its gain on A1.

**Rule for step 3 (fixed now; cells fixed by C5).** The rule is evaluated per timing, on the ×1.3 and
×2 cells pooled (each landscape's mean over those two effects, as G-a pools them). A place passes if it
passes in either timing; the report says in which. ×1.1, ×1.3 and ×2 are also reported separately,
outside the rule. A place gets candidates only if both hold on TB-D:

1. its oracle or best variant raises one of these by at least 0.10, with the interval of the paired
   difference above 0:
   - the median major-level recovery;
   - the median driver part of M1 over all pairs;
   - for P0 only, the driver study's M1_all in its primary tests;
2. the place is not explained away by a variant of another place (read from X1–X3 and from the
   crossed runs).

A place that fails is closed, with the table as its record.

- The driver study's step 1 already gives A1 − A0 for P0: a paired gain of 0.266 [0.122, 0.329] in
  timing (b), ×2, P-A.
- The attribution table recomputes it with this study's measures.

## 7. Step 2: removed (version 3)

Version 2 had real-data checks here (R1–R3b). Under Tao's rule they are removed from development. Their
questions are asked once, in the final test (section 9), of the frozen configuration.

## 8. Step 3: candidates

### 8.1 Candidate forms

Only for places that pass the rule of step 1. Each candidate needs:
- a design note with its exact mathematical form and thresholds (W3.1);
- a gate review of that note (G3a);
- an implementation as a patch, with an independent audit;
- the "unset = identical" check.

| Id | Place | Candidate forms, simplest first | Notes |
|---|---|---|---|
| K0a | P0 | Heavy-tailed prior on the dosage coefficients: Student-t with fixed degrees of freedom (at least 5) in place of the normal, the shared scale kept | Most coefficients stay shrunk, a large one much less. Under the Laplace approximation it is reliable only near-Gaussian (Martins & Rue 2014): the design note sets ν and adds a check against MCMC (tmbstan) on at least 5 TB-D data sets, or states why that check cannot be run |
| K0b | P0 | One scale per chromosome for dosage (and curvature), each with the present log-normal prior on the scale | The same type of prior, a different hierarchy. 44 scales in place of 2: the design note checks identifiability on sparse data |
| K0c | P0 | Screening: a chromosome moves to a wide-scale group (scale 1, as in "driver known") when that raises the marginal likelihood by more than a fixed amount; at most 3 chromosomes | The mechanism of "driver known", without being told the drivers. The threshold is set on TB-O controls so that false moves stay rare |
| K1a | P1 | A pooled level for majors seen only later: ζ ~ N(μ, τ²) with one μ per fit as a latent variable, in place of the centring on the later frequency | Uses no count twice |
| K1b | P1 | Bounded influence of the balance prior: a convex loss with linear tails (log-cosh) on the balance residual, with the present curvature at zero; one bend constant, fixed on development data | A state far from balance stops pulling the fit; states near balance act as now. Convex, so safer under the Laplace approximation than a Student-t (survey, section 3.4) |
| K1c | P1 | The history averaged, not chosen: predictions weighted over the candidate histories by exp(−objective) | Every fit already computes the profile |
| K1d | P1, Q5 | An output, not a change of the estimate: for each major unseen at the first time point, its fitness if it started at the detection bound and if it arose during the interval | States what the counts cannot decide |
| K2 | P2 | From step 1 (F1) | |
| K3 | P3 | Rule R1 as a prediction option; a fit-side form only if E1 gains without loss | R1 already passed its main criterion in two simulation families |
| K4 | P4 | Gain and loss slopes about the modal copy number (C2) | The same number of coefficients as now |
| K5 | P5 | No model change: report the range of predictions over a factor of 2 in the division rate | The level is not identified |

### 8.2 Development, place by place

- On TB-D and the TB-O development landscapes.
- Within a place, at most one form goes on, chosen by that place's gain criterion (8.5) after it has
  passed 8.3. Ties go to the simpler form.

### 8.3 Cross-condition development (added in version 2)

The places interact (survey, section 4.4; the driver study's history pairs). So each candidate is
developed under both settings of the other prior.

| Candidate of | Run under | Oracle of the other side |
|---|---|---|
| P0 (K0a–K0c) | initial state default; initial state oracle (B7b; B7 reported beside, Tao 2026-12-06) | B7b |
| P1 (K1a–K1c) | chromosome prior default (A0); "driver known" (A1) | A1 |
| P2–P4 | A0 and A1 | A1 |

A candidate stays in development only if all three hold on TB-D (fixed now):

1. **It helps under the default other side.** Its place's gain criterion (8.5) on development data,
   with the default setting of the other prior.
2. **It does not hurt under the other side's oracle.** With the other prior at its oracle, the
   candidate's paired difference against the oracle alone is not below −0.03 in median, in each
   timing. This applies to major-level recovery and to the driver part of M1.
3. **It does not overshoot under the other side's oracle.** In each cell (timing × effect × test),
   the median major-level recovery and the median driver part of M1 are at most 1.15. The share of
   landscapes above 1.5 is at most 0.20.

A candidate that only works when the other prior is wrong is compensating, not correcting. Condition 3
rejects it.

### 8.4 Combination stage (added in version 2)

**When it runs.** When candidates of two or more places pass 8.2 and 8.3.

**Which combinations.**
- The best candidate of P0 with the best of P1, and each with any other passed place.
- At most 4 combinations.
- Each runs on the development sets: TB-D and the TB-O development landscapes.

**The combination's checks (fixed now):**

- **O-1, no overshoot.** As condition 3 of 8.3, with no oracle: in each cell, median major-level
  recovery and median driver part of M1 at most 1.15, and the share of landscapes above 1.5 at most
  0.20.
- **O-2, gain over its parts.** Its paired gain over the better of its single candidates, on the
  criterion of 8.5 that both share (G-b), has a median of at least 0.03, with the interval above
  −0.01.
- **O-3, no loss.** N-a to N-d of 8.5 hold on the development sets.

**The rule:**
- If one or more combinations pass O-1 to O-3, the one with the largest G-b gain goes to confirmation.
- Otherwise the single candidate with the largest G-b gain that passed 8.2 and 8.3 goes, and the
  report says why no combination was kept.
- Exactly one configuration goes to confirmation, so the confirmation sets are used once.

### 8.5 Confirmation and criteria

**Confirmation.** Once, on TB-D2 and the TB-O held-out half, for the one configuration chosen by 8.4.
Beside it, for reference: the default, and "driver known" on TB-D2.

**Criteria** (fixed now; a design note may tighten them, not loosen them):

| Id | Criterion | Set |
|---|---|---|
| G-a | Major-level recovery in timing (a), ×1.3 and ×2 together: median over landscapes at least 0.10 above the default, interval of the paired difference above 0 | TB-D2 |
| G-b | Driver part of M1 (pairs with an observed end): paired gain with interval above 0 in timing (a); not below −0.03 in timing (b) | TB-D2 |
| G-c | The driver study's primary tests: in timing (b), ×2, P-A, the paired gain in M1_all over the default at least 0.10, interval above 0; in no primary test of the driver study a paired loss with interval below 0 | TB-D2 |
| N-a | Core scenarios: RMSE ratio candidate / default at most 1.02 at distances 0, 1 and 2; Spearman at distance 0 not lower by more than 0.01; coverage not lower by more than 0.02 | TB-O held-out |
| N-b | Stationary data at short intervals (controls of TB-D2 with an interval of 14 days or less; `short_30d`, `short_60d`): RMSE ratio at most 1.02; sign accuracy of one-step pairs not lower by more than 0.01 | TB-D2, TB-O held-out |
| N-c | Fit health: no more failed fits; share of convergence code 1 at most 0.05 above the default; median time at most twice | all |
| N-d | No invented drivers (P0 candidates and any combination with one): on the controls of TB-D2 and the TB-O core scenarios, edge RMSE relative to zero at distance 1 at most 1.02 times the default's | TB-D2, TB-O held-out |

**Which gain criterion applies:**
- G-a: P1 and P2;
- G-c: P0;
- G-b: P3 and P4, and every combination;
- a combination must also meet the gain criteria of its parts.

**What passing means.** A configuration passes only if its gain criteria and all of N-a to N-d hold.

**Reported beside the verdict, not changing it:**

- the stress scenarios `shift` and `turned`;
- TB-M;
- alfak on the same data sets, as paired differences in the same panels;
- the code-0 sensitivity (as in the driver study): the criteria recomputed on fits with convergence
  code 0 only.

## 9. Step 4: report, final real-data test, stop

**Report on simulations first.**

- An English report:
  - every number from this study's tables;
  - each landscape beside the pooled value;
  - KARST and alfak in the same panel;
  - the attribution table, the interaction table and the cross-condition results in full.
- An independent check of every number, then the gate review.
- Then stop and report to Tao.

**Final real-data test (only with Tao's approval).**
- The configuration is frozen before any real data are read: code, build, every argument, and the
  analysis script, with their hashes.
- The test is written as its own plan, with its measures and how they will be read, before it runs.
- It covers the real data sets of Tao's choice (Salehi, patient cohorts; Kester stays sealed unless Tao
  releases it), the default and the frozen configuration side by side, and alfak as reference.
- It is run once. Nothing is changed after it. Its result goes to Tao, who decides what, if anything,
  goes into a package plan.

## 10. Who does what

The roles follow the driver study (Tao's choices of 2026-12-04; D7).

| Package | Work | Model | Effort |
|---|---|---|---|
| Main session | Dispatch, rulings, plan log, talking to Tao | Opus 5.5 | high |
| W0.1 | Recompute the pilot tables and refits | Opus 5.5 | high |
| W0.2 | Survey numbers against the driver study's formal tables | Fable 5.2 | high |
| W0.3 | Input checks | Sonnet 5.5 | medium |
| G0, G1a, G1, G3a, G3b, G3 | Gate reviews, from the code and outputs | Opus 5.5 | xhigh |
| W1.1 | Variant patches B4, B7, B8, C1, C2, E2, E3 (R; E3 may need C++) and F1 (C++), with the identity checks on the HPC (C3), also together with `driver_known.patch` | Fable 5.2 | xhigh |
| W1.2 | Frames, task tables, runner, resource script, HPC scripts (reusing the driver study's) | Sonnet 5.5 | medium |
| W1.3 | Measures, attribution and interaction tables, unit tests | Opus 5.5 | high |
| W1.4 | Independent audit of W1.1 to W1.3 | Opus 5.5 xhigh for W1.1; Fable 5.2 high for W1.2 and W1.3 | |
| R1, R2, R3 | Resource estimates before each submission, and the actual-use record after it (not for approval) | Haiku 5.5 | high |
| W1.5 | HPC runs: sync, build, replay, arrays, monitors, sacct, 2% replay | Sonnet 5.5 | medium |
| W1.6 | Analysis run, tables, figures | Sonnet 5.5 | medium |
| W1.7 | Attribution report | Opus 5.5 | high |
| W1.8 | Check of every number in the report | Fable 5.2 | high |
| W5.1, W5.2 | Final real-data test (only with Tao's approval): its plan and analysis; its runs | Opus 5.5 high; Sonnet 5.5 medium | |
| W3.1 | Design notes of the candidates (K0–K5): forms, thresholds, the MCMC check of K0a | Fable 5.2 | xhigh |
| W3.2 | Implementation as patches | Opus 5.5 | xhigh |
| W3.3 | Audit of W3.2 | Fable 5.2 | high |
| W3.4 | Development runs, cross-condition runs (8.3), combination runs (8.4) | Sonnet 5.5 medium (runs); Opus 5.5 high (analysis) | |
| G3b | Gate before confirmation: the choice of 8.4 follows its rule | Opus 5.5 | xhigh |
| W3.5 | Confirmation runs and analysis | Sonnet 5.5 medium (runs); Opus 5.5 high (analysis) | |
| W4.1, W4.2 | Final report; its check | Opus 5.5 high; Fable 5.2 high | |

**Rules for the roles:**
- An audit is never made by the model that wrote the code.
- Each subagent writes its model id into its log. If the id is not the planned one, the main session
  stops and tells Tao.
- **Report files.** The harness may refuse a subagent's Write of a report file. The subagent then
  returns the full text, and the main session saves it unchanged and logs this. Any later edit by the
  main session is logged and goes to the checker.

## 11. Resources (estimates; actual use is recorded after each array)

| Step | Fits | CPU-hours, central | CPU-hours, upper |
|---|---|---|---|
| 1, TB-D, crossed (on A0 and A1) | about 600 primary + 600 control data sets × about 15 variants × 2 = 36,000 | 300 | 2,000 |
| 1, TB-O development | 168 data sets × about 11 variants (A0 included) = 1,850 | 100 | 350 |
| 1, provenance variants B8, E2, E3, H1–H3 | about 15,000 | 130 | 900 |
| 1, A0 and A1 refitted (C2) | about 1,800 | 20 | 120 |
| 3, development and cross-condition, per form | about 2,700 (TB-D under both settings of the other prior, TB-O development) | 40 | 250 |
| 3, eight forms (K0a–c, K1a–c, two others) | about 21,600 | 320 | 2,000 |
| 3, combinations (at most 4) | about 10,800 | 160 | 1,000 |
| 3, confirmation (TB-D2 about 1,200 data sets × 3 fits; TB-O held-out × 2) | about 4,200 | 120 | 600 |
| TB-D2 data sets | made on the Mac (about 1 h, as in the driver study) | — | — |
| **Total** | **about 93,000** | **about 1,170** | **about 6,970** |

- The central values use the driver study's measured times:
  - median 39 s for a default fit with six histories;
  - the HPC was 0.83 times as fast as the Mac;
  - 3,985 fits ended within 20 minutes of wall time.
- TB-O fits are larger (longer intervals); their time is measured in a pilot before the report.
- The upper values assume the slowest fits of the driver study for every task.
- No cap (Tao, 11:13). The estimate of each array goes into the log before it is submitted; the actual
  CPU-hours from sacct go into the log after it ends, and into the reports.

## 12. Order and timing

| Stage | What | When |
|---|---|---|
| Step 0 | W0.1–W0.3, G0 (local) | Done 2026-12-05 11:34 (G0 PASS WITH CONDITIONS) |
| Step 1 code | W1.1–W1.4, G1a (local) | After G0; before the maintenance |
| Step 1 arrays | W1.5 | Batch 1 (every task; E2 dropped) before 2026-12-09 06:00; batch 2 (leftovers only) after 2026-12-11 18:00 (D6 as amended 13:45) |
| Step 3 | W3.1–W3.4: design notes, patches and development (P0 and P1 written in parallel; their runs in the same arrays), then 8.3, then 8.4, then G3b | After the step-1 attribution report and G1 |
| Confirmation | TB-D2 and TB-O held-out, once | After G3b |
| Step 4 | Report, check, gate; stop | After confirmation |
| Final real-data test | Its own plan; run once | Only with Tao's approval, after step 4 |

**What can run at the same time:**
- Within step 3, the P0 and P1 forms: their code sits in different places, the trend's prior and the
  initial-state prior.

**What must wait:**
- The combination stage waits for both P0 and P1 to finish 8.3.
- Confirmation waits for the combination stage.

## 13. Stop rules

Stop, report, wait:

- the pilot does not reproduce (G0);
- an identity check of a patch fails, alone or together with `driver_known.patch`;
- more than 5% of the tasks of an array fail;
- no place passes the rule of step 1 (the question closes with the attribution table);
- no candidate passes 8.3 (the report says which condition failed);
- a criterion turns out to be ill-posed.

## 14. Folder

    beyond_prior_20261205_0433/
      SURVEY.md               the evidence
      PLAN.md                 draft 1 (kept)
      PLAN_Ver2.md            version 2 (kept)
      PLAN_Ver3.md            version 3 (kept)
      PLAN_Ver4.md            this plan; later revisions as PLAN_VerN.md
      SURVEY_Ver2.md          the survey corrected after W0.1
      literature_check.md     the subagent's literature brief
      pilot/code, pilot/out   pilot scripts and tables (unaudited until W0.1)
      briefs/, log/           one brief and one log per package (as in the driver study)
      patches/, build/, lib_* variant and candidate builds
      R/, scripts/, hpc/      study code
      results/, report/       tables, figures, reports

## 15. Log

- 2026-12-05 04:05: Tao's request.
- 2026-12-05 04:08–04:41: survey: records, code, pilot analyses and refits, literature check.
  `SURVEY.md`, `literature_check.md` and `pilot/` written.
- 2026-12-05 04:44: `PLAN.md` draft 1 written; waiting for Tao.
- 2026-12-05 10:09: the driver study's step 1 passed G1 (verdict "propose step 2", timing b only; fragile
  on code-0 fits).
- 2026-12-05 10:20–10:24: Tao asked what the driver study's step 2 is, and whether it interacts with
  this study. Main session: yes, both explain the same rise; develop crossed, combine last.
- 2026-12-05 about 10:25: **Tao confirmed**: D1–D8 as recommended; add cross-condition development and
  the combination stage with an overshoot check; write the complete plan.
- 2026-12-05 10:26: `PLAN_Ver2.md` written. Step 0 to start (D2).
- 2026-12-05 10:29: briefs W0.1 (Opus 5.5 high), W0.2 (Fable 5.2 high), W0.3 (Sonnet 5.5 medium) written; started in parallel (W0.1 holds the 2 heavy local processes).
- 2026-12-05 10:36: W0.2 (Fable 5.2 high, `log/W0.2.md`): 26 survey numbers from the driver study checked against its formal tables, 0 changed; the preliminary decision table and raw-step table are byte-identical to the formal ones. No `SURVEY_Ver2.md`. Its remarks (status word "preliminary", the exploratory label of the raw-count ratio, code 1 in 5 of the 14 stored fits of the refitted data sets, 48% is for the visible main-depth subset) go to the step-1 report, not to a survey revision.
- 2026-12-05 10:36: W0.3 (Sonnet 5.5 medium, `log/W0.3.md`). Main-session rulings, amending sections 4, 6 and 7 before any fit of this study:
  - **TB-D2 seeds:** 95001–95015 collide with the lattice-residual study (base 95000, register). TB-D2 uses seeds **105001–105015** (0 collisions under the register's derivations, `w03/seed_check_alt_105001.tsv`) and new ids `drv2_L01`–`drv2_L15`, because the driver study's stream keys hash the landscape id.
  - **TB-O development:** data exist for 12 development landscapes (w0.4–w1.6, 3 each); none for the w0.2 class (dev_L13–L15). TB-O development is these 12 × 14 scenarios = 168 data sets; no new simulation. The w0.2 class is covered in development by TB-D (L13–L15) and in confirmation by the held-out half. Stated in the report.
  - **Default fits of TB-O development** do not exist locally; they are run in step 1 as A0 (already in section 11). The held-out default fits are on the HPC (freeze manifest).
  - **RD-P:** 39 strictly two-time-point data sets (GBM 20, HNSC 4, ovarian 13, melanoma 2) are the R1/R2 set; the 3 melanoma data sets with 3–5 time points enter as consecutive two-time-point windows, labelled separately. RD-S: 277 windows from 6 lines (155 with a later time point).
  - **Driver-study machinery:** reused with a parametrised copy in this folder (ids, seed base, fit-type table with variant arguments, paths, memory tiers to 1000G, DL_DIR); work for W1.2. This study's libraries are built on the HPC.
  - **Note for the record:** the driver study's landscape seeds 93001–93015 lie inside base 93000 of the register (short-interval study). Whether its GRF backgrounds coincide with an earlier study's is not checked; it does not affect TB-D's use for development here. Reported to Tao.
- 2026-12-05 10:43: Tao asked whether Salehi counts as development data. Clarification, amending sections 4 and 7 (no fit run yet): RD-S follows the split of `dev/realdata/PLAN.md` (handoff Ver8, line 1040): **development lines SA609 and SA039** (141 windows); the other four lines (SA906, SA532, SA535, SA1035; 136 windows) are reported separately and descriptively only. R3a and R3b use the development lines; R1 and R2 report both groups apart. Nothing is chosen on any Salehi line: every choice in this plan is made on simulated data. All six lines were read by earlier KARST studies (β grid, Fig. 2d, horizon, cloud level, realdata D4), so none is clean confirmation data; the report says so.
- 2026-12-05 10:47: **Tao's rule**: "Reserve real data such as Salehi and GBM for testing the method. KARST should have no prior exposure to any part of Salehi." Real data are test data only. This withdraws the 10:43 clarification and D5's "development lines": no Salehi or patient data set is used in development. Step 2 (R1–R3b) and the "beside the verdict" real-data repeat need an amendment (proposal sent to Tao, waiting). Tao also asked how many current KARST defaults would change if every real-data influence were removed; a read-only provenance audit started (`../realdata_provenance_20261205/`). Step 0 (W0.1) continues; it uses simulated data only.
- 2026-12-05 10:51: Tao agreed ("Agreed. Make the changes as recommended and prepare a separate plan after the audit results arrive"). `PLAN_Ver3.md` written: step 2 removed from development; real data only in a final test of the frozen configuration with Tao's approval; D5 withdrawn; inputs of 10:36 folded in (TB-D2 seeds 105001–105015, ids drv2_*, TB-O development 168 data sets); resources about 1,000 CPU-h central, 5,950 upper. Real-data-shaped KARST defaults go to a separate plan after the provenance audit. Version 3 is the plan in force.
- 2026-12-05 10:59: Main-session check of the seed overlap (Tao asked): base 93000 was used only by the short-interval diagnosis set (`validation/sparse_joint/short_interval/setup.R`, si_L01–L20, seeds 93001–93020; `cloud_level` reuses it). Both studies draw GRF centroids with `stt_generate_centroids()` after `set.seed(landscape_seed)`, but every one of the 15 shared seeds has a different wavelength in the two studies, and the first centroid draw was rejected in at least one study for all 15, so no landscape has the same centroids. Correlation of the two studies' fitness on the diploid, its 44 one-step neighbours and 500 random karyotypes: median 0.187 (0.106–0.283), against 0.194 (0.122–0.333) for unrelated seeds. **The driver landscapes do not repeat the short-interval landscapes**; TB-D is independent of them. Scripts in `../beyond_prior_20261205_0433/w03/seed93000_overlap_*.R`.
- 2026-12-05 11:10: Tao confirmed `../realdata_provenance_20261205/PLAN.md` (D-R1–D-R4 as recommended). **Amendment of section 6 (step 1), before any fit:** extra variants
  - **B8** (P1): history averaged over the candidates, weights exp(−objective), in place of rule B; on A0 and A1; run whether or not P1 passes.
  - **E2** (P3): larger domain, majors plus two-step neighbours ("wide"); **E3** (P3): observed karyotypes outside the domain in the likelihood with their own residuals ("observed"). Both reconstructions of the alfak2 Salehi variants, labelled so; on A0 and A1; patches with identity checks (W1.1).
  - **H1** `shell_power` 0.5, 1.2; **H2** `shell_sd` 0.25, 1; **H3** `initial_frequency` sd 1, 5 (the level is B5); on A0 only. **H4** scale bounds: the share of fits with a scale at a bound, from stored fits, no refit. H1–H4 are descriptive (is the default within 0.02 RMSE ratio of the best value tried); no choice.
  - About 15,000 extra fits, about 130 CPU-h central, 900 upper; plan total about 1,150 central, 6,850 upper; ask line 3,000 unchanged.
  - D-R1: the `diverse` and `e2` simulation sets are not used in this study (they were not in it).
- 2026-12-05 11:13: **Tao's rule for all HPC work** ("For future HPC jobs, estimate core-hours and record actual usage without imposing a cap. Resource reports do not require my approval"): no CPU-hour cap and no ask line; resource reports are estimates written into the log before submission and are not approved by Tao; jobs are submitted without waiting; actual use (sacct CPU-hours, wall time, failures) is recorded after each array and in the reports. Amends PLAN_Ver3 sections 2 (HPC: "Tao approves each submission"), 11 (ask line), 13 (stop rule "the CPU total would pass the ask line" removed) and this plan's section 5. The other HPC rules stay (qos xxlarge, ≤ 12 h, one fit per task, no throttle, add-hours monitor, NODE_FAIL, memory tiers, maintenance).
- 2026-12-05 11:15: W0.1 (Opus 5.5 high, `log/W0.1.md`): the pilot's main finding reproduces. Part (i) firmly only at ×2 (driver known, a − b major-level recovery −0.36 [−0.42, −0.16]; ×1.3 −0.19 [−0.32, +0.24]; ×1.1 +0.10 [−0.07, +0.40]); inflation in timing (a) in all 110 data sets. Part (ii) on the hard case (+0.06 to +0.10 from the chromosome prior, +0.23 to +1.18 from initial-state settings), one hand-picked data set; centring removal overshoots where no favoured cell was seen. Six presentation differences (ranges, aggregation, one Mac-vs-HPC control, a typo). Platform: 5 of 9 refitted default fits (all code 1) differ between Mac and HPC, 2 chose another history. W0.2 author (Fable 5.2) asked to write `SURVEY_Ver2.md` from these. G0 brief written (`briefs/G0.md`); G0 starts after `SURVEY_Ver2.md`.
- 2026-12-05 11:19: Inventory F done (`../realdata_provenance_20261205/INVENTORY.md`, Sonnet 5.5): every real data set has been seen by KARST. Salehi (all six lines), GBM (also the benchmark's design reference), ovarian, HNSC and melanoma were used in development (HNSC and melanoma at candidate level only); Kester was fitted descriptively on 2026-11-26 (476 fits, rc β grid) and rescanned on 12-03 and 12-05, so "sealed" in D4 means only that no decision was taken on it; Curtis gastric organoids (108 fits, 12-01 to 12-03) descriptive. No real data set is unseen. Per D-R4 the final test labels each data set by its inventory row; a test on unseen real data would need a new data set.
- 2026-12-05 11:21: `SURVEY_Ver2.md` written (Fable 5.2, `log/W0.2.md` section 5; 23 replacements, diff `w02/SURVEY_Ver1_to_Ver2.diff`): W0.1's nine corrections plus three 0.01 rounding fixes and two scope notes; `SURVEY.md` unchanged. G0 (Opus 5.5 xhigh, `briefs/G0.md`) started. Note for G0: Kester and Curtis were fitted descriptively before (inventory); not relevant to step 0, which used no real data.
- 2026-12-05 11:36: G0 (Opus 5.5 xhigh, `log/G0.md`): PASS WITH CONDITIONS. Main finding reproduces from its own code; part (i) firm at ×2 (a − b −0.360 [−0.418, −0.143], 12/14 landscapes; also on code-0 fits), not at ×1.3 or ×1.1; part (ii) holds on the hard case only and is a hypothesis for step 1. W0.1 independent and sound; SURVEY_Ver2 correct; inputs ready; no real data used. Conditions C1–C7 written into `PLAN_Ver4.md` (one platform, A0/A1 refitted in the step-1 arrays, I1 on the HPC with code-1 data sets, code-1 sensitivity, inflation and recovery definitions and the step-3 rule cells fixed now, B2/B7/G1 definitions). Non-blocking survey notes N1–N4 go to the step-1 report. **Step 0 done. `PLAN_Ver4.md` is the plan in force.** Next: step-1 code packages W1.1–W1.3 (briefs from PLAN_Ver4).
- 2026-12-05 11:38: Step 1 code started: W1.1 (Fable 5.2 xhigh: one build `lib_bp` = db9893c + driver_known + variant patches; local I1), W1.2 (Sonnet 5.5 medium: frames, G1 data sets, tasks, runner, HPC scripts, estimates; TB-D2 not made now), W1.3 (Opus 5.5 high: measures, tables, step-3 rule, unit tests). Briefs in `briefs/W1.1–W1.3.md`. **Fixed now (before any fit), section 6 criterion 2:** a place is "explained away" if, with another place's oracle on, its gain falls below 0.05 or its interval reaches 0.
- 2026-12-05 12:19: W1.3 done (Opus 5.5 high, `log/W1.3.md`): 65/65 unit tests; smoke test on the driver study's stored fits reproduces its formal tables exactly (all 12 M1 medians, the b ×2 P-A gain interval) and G0's recovery and inflation within 0.0005. **Main-session rulings, fixed before any fit:**
  1. **Inflation, primary:** over every domain state of the favoured class (u ≥ 1) of the first driver, as the survey and G0 computed it ("the survey's version"); secondary: over the favoured majors only, and per riser. None enters the rule.
  2. **Test in the step-3 rule:** P-A only (main depth, visible, mean of T15–T85). P-B is reported beside it and does not decide. One test, so no inflation of the chance to pass.
  3. **Criterion 2 as implemented is accepted:** contexts with several other oracles on (from X1–X3) count; B2 counts as an oracle of P1; a context with fewer than 10 landscapes fails criterion 2 ("not evaluable counts as not passed"); a variant that is not an oracle is judged in the A1 context.
  4. **Smaller choices accepted as coded:** gain = median of paired differences (difference of medians reported beside); failed fits leave the pairs; kinds of pair from the A0 fit's domain; B8 inflation from the chosen history; bootstrap seed 20261205.
  5. W1.3's runner requirements forwarded to W1.2.
- 2026-12-05 12:22: W1.1 interim: argument names final as in the brief; exact value formats (B7 data frame karyotype/mean/sd with depth = all cells at the first time point; C1 list chromosome/reference/direction; B8 one fit gives both average and choose, not with B1–B3) forwarded to W1.2, with the extract fix for C1/C2 (trend from `sparse_joint_fit_design(fit) %*% coefficients`). Local I1 passed on the first build (10/10 unset vs lib_base, 4 with HPC code 1; 10/10 with driver_chromosomes vs lib_known, 6 with code 1), being repeated on the final build. **Open: E2** — with `max_states = 5000` a two-step domain drops majors (hard case 33 → 7 majors; 20,251 states uncapped). W1.1 asked to time an uncapped E2 fit and count majors lost on 5 more data sets; ruling on E2 before any fit.
- 2026-12-05 13:30: W1.2 done (Sonnet 5.5 medium, `log/W1.2.md`): frames TB-D 612 data sets (307 driver, 305 control; A1 cells exactly 10 landscapes), TB-O development 168, G1 612 at depth ×100 (1,836 distinct seeds, none a driver-study seed); 26,844 tasks (TB-D 22,229, TB-O 3,696, G1 919); runner, sidecars, HPC scripts (`bash -n` only), I1 rows (10 data sets, 5 code 1, 17 fits); Mac dry run 47 tasks, all exit 0, reruns skip. Estimate (information, no cap): 3,187 CPU-h central / 149,315 upper, of which E2 alone 2,677 / 136,173 at `max_states` 5,000; without E2 510 / 13,143. **Main-session rulings:**
  1. **Oracles on controls kept** (B7, D1, and B2 on the controls of timing b, which the variant table already names): they give the "change on controls" column of the attribution table.
  2. **D1 reading accepted:** mean of the majors' true rates weighted by count at the first + second time point (the plan's "cell-weighted", same weights as major-level recovery). **B2 reading accepted:** `history` = `t0_day` (days since the founder × birth rate 1).
  3. E2 still open (cost and lost majors); ruling after W1.1's measurement, before any fit.
- 2026-12-05 13:45: **Tao amends D6** ("Agreed. Submit in two batches"): step-1 arrays go in two batches on one build and one platform (C1 unchanged).
  - **Batch 1, before the maintenance:** after W1.4 and G1a pass and the HPC build and the HPC identity replay I1 pass, every task except E2. Each task's time limit ends before 2026-12-09 06:00; a task that would need more time or a higher memory tier reaching into the maintenance is not extended across it and waits for batch 2.
  - **Batch 2, after 2026-12-11 18:00:** E2 (once ruled) and whatever batch 1 left.
  - Sections 2 (D6), 5 and the timeline rows "Step 1 arrays" read accordingly. No array runs across the maintenance.
- 2026-12-05 13:46: W1.2 asked to adapt `hpc/` for batch 1: per-task `--time` capped to end 30 min before the maintenance; add-hours monitor ends then and never extends past it; memory-tier resubmissions that cannot end in time go to a batch-2 leftover list (no failed-fit record); task tables split into batch 1 (no E2) and batch 2 (E2). The existing guard refused any batch-1 submission (it required the 3-day monitor to end before the maintenance).
- 2026-12-05 13:50: Two stale lines brought in line with the log: section 1 item 2 (real-data check, removed in version 3) and section 12 row "Step 1 arrays" (two batches, D6 amended 13:45). No decision changed.
- 2026-12-05 13:51: W1.2 batch adaptation done (`log/W1.2.md` section 9; simulation `results/step1/dryrun/batch_simulation.txt`): tables split `tasks_<array>_b1/_b2.tsv` (batch 1 25,757 tasks, 510 CPU-h central / 13,143 upper, longest task 0.49 h central; batch 2 = 1,087 E2 rows); cap 2026-12-09 05:30; `submit.sh --batch`, capped per-task `--time`, `--deadline`, capped add-hours monitor, in-task deadline check, tier resubmission only if it ends before the cap, else `batch2_leftover.tsv`; no failed-fit record before the maintenance ends. Simulated with fake dates only. Open: whether the cluster accepts `--deadline` with qos xxlarge (if not, drop it; the in-task check stays). Goes to the W1.2 audit (W1.4).
- 2026-12-05 13:59: **Tao drops E2** (option b of three: "b"). Evidence (`log/W1.1.md` section 9): with `max_states` 5,000 the two-step domain drops majors in 976 of 1,414 TB-D data sets (69%; hard case 33 → 7), so E2 would measure "fewer majors plus a wider domain"; without the cap the hard case passed 14 GB in 25 s (Cholesky factor of the inner Hessian about two-thirds dense, memory ~ states², work ~ states³); the 31% of data sets without lost majors are the simple ones. P3 is judged on E1 and E3 only. E2's patch stays in `lib_bp` unset (I1 covers it); no E2 tasks, no exploratory subset. Batch 2 holds only batch-1 leftovers. W1.1 told to stop E2 work; W1.2 told to remove the E2 rows and rebuild the tables. The step-1 report states why E2 was dropped.
- 2026-12-05 14:05: W1.2 rebuilt without E2 (`log/W1.2.md` section 10): batch 1 = 25,757 tasks (TB-D 21,310, TB-O 3,528, G1 919; tbd_base 919, tbd_var_A0 10,419, tbd_var_A1 5,379, tbd_X 921, tbd_H 3,672, tbo 3,528, g1 919); 509.8 CPU-h central / 13,142.5 upper (estimate only); longest task 0.49 h central, 5.97 h upper; no batch-2 tables (leftovers only). W1.4b (audit of W1.2 and W1.3, Fable 5.2 high, `briefs/W1.4b.md`) started; W1.4a (W1.1, Opus 5.5 xhigh) waits for W1.1's final report.
- 2026-12-05 14:06: W1.1 final (Fable 5.2 xhigh, `log/W1.1.md`): argument names unchanged; nine patches + `driver_known.patch`, recipe `build/make_src_bp.sh` (reproducible sums). Check 1 code paths listed; **check 2 local I1 PASS** (10/10 vs lib_base, 4 HPC code 1; 10/10 with driver_chromosomes vs lib_known, 6 code 1; whole objects identical) plus 14 other paths; check 3 PASS for B4, B7, B8, C1, C2, E3, F1 (E2 incomplete, dropped); check 4 combinations build/run/rebuild, 143/143 guards stop (only A1 + E2 missed a rebuild tolerance, 3.5e-11 vs 1e-12; E2 dropped); check 5 PASS (B4 "none" = W0.1 refits). B7 and F1 add one integer data vector each to the C++ template (no new parameter when unset); variant table B7 row corrected. Notes for the analysis and report: B7 leaves the history almost nothing to do (B7 + B8 weights 1/6 on a control); objectives not comparable across variants; F1 with one major rests on its prior; B4 under balance acts only where a major was unseen at t0; fits with an option must be read with `lib_bp` only (W1.5). W1.4a (Opus 5.5 xhigh, `briefs/W1.4a.md`) started.
- 2026-12-05 14:28: W1.4a (Opus 5.5 xhigh, `log/W1.4a.md`): 0 blockers, 1 major, 5 minor, 8 notes. Source and `lib_bp` reproduce from the recipe; B7, F1 and C2 recomputed independently (≤1e-11); local I1, guards and check 5 hold. **Major A1:** B7 as defined (C7) is a partial oracle: 296 of 1,337 favoured majors (22%, 106 of 307 driver data sets) are absent from the true t0 population and keep the later-frequency centring (the inflation mechanism); only 5–9% (median) of favoured non-major domain states are listed. This weakens P1's criterion 1 and criterion 2 and the X1–X3 reading. **Waits on Tao** (design change; options: amend B7, add B7b as P1's oracle, or keep B7 with "present states only" wording). **Main-session rulings on the minors:** A2 — B4b is analysed split by whether a major was unseen at t0 (37% of TB-D have none: there B4b = default model, other starts); A3 — history switches under B7 on controls with tied candidates are not counted; A4 — F1 reported by number of majors (1 / ≥2); A5 — history switches for D1 and X3 compared in divisions, not days; A6 — B8 is not patched: a B8 fit with a NaN average but a finite `prediction_choose` is counted separately in fit health, not as a failed fit (no rebuild of `lib_bp`, no new I1). Notes A7–A14 go to W1.5 (HPC I1 contents, `karst.choose_accepted` unset), W1.6 (E3 = A0 identity on data sets without observed out-of-domain karyotypes: 115 TB-D, 18 TB-O) and the report.
- 2026-12-05 14:32: W1.4b (Fable 5.2 high, `log/W1.4b.md`): 1 blocker, 9 majors, 9 minors, 12 notes; frames, task arguments (0 mismatches over all tasks), runner fields, resources and the rule's arithmetic verified independently. None touches a data set, seed, task argument or stored field; analysis findings need no refit. **Main-session rulings:**
  1. **AU-10 (C1 in criterion 2):** C1 carries the driver chromosome, reference and direction, i.e. A1's knowledge. It does **not** count as another place's oracle when judging whether P0 is explained away. For P4, C1's oracle gain is C1 on A1 against A1 (form beyond knowing the driver); C1 on A0 against A0 is reported, outside the rule.
  2. **AU-11 (pooled cell):** a landscape's pooled value is the mean over the effects it has among ×1.3 and ×2; the number of landscapes with both is reported beside it.
  3. **AU-9 / AU-8 (cap):** `--deadline` is dropped. The cap is enforced inside the task: a task that starts before the maintenance runs its fit under a wall clock ending at 2026-12-09 05:25 and goes to the leftover list if it would not finish (start check with 1.5 × estimate) or is stopped; a task that starts after the maintenance ends runs normally. `--time` = min(12 h, cap − submission time − 30 min); the capped monitor never extends past the cap.
  4. Fixes go to the authors: W1.2 (Sonnet 5.5) AU-5, AU-6 (task-table side), AU-7, AU-8, AU-9, AU-12, AU-13, AU-14, and the G1 identifiers of AU-3; W1.3 (Opus 5.5) AU-1, AU-2, AU-3, AU-4, AU-6 (reader side), AU-11, AU-16, AU-19. Then W1.4b re-checks the fixes; then G1a.
- 2026-12-05 14:36: W1.2 fix round 1 done (`log/W1.2.md` section 11): AU-7 replay compare with self-test; `--deadline` dropped, cap inside the task (`hpc/run_row_capped.sh`, `timeout` to 2026-12-09 05:25; leftover list; tasks starting after 12-11 18:00 run normally); capped monitor ends at the cap and cancels the rest; AU-13 replay guard; AU-14 runner no longer sources `bp_measures.R` (verbatim copy `R/bp_e1_runner.R`, checked by `scripts/bp_check_e1_copy.R`); AU-5 `sidecar` element in every result; AU-3 `source_id` column. Tables unchanged except `source_id`. Untested: `timeout` killing an apptainer process group (W1.5 runs one short test job first). W1.2 also asked for AU-15, AU-17, AU-18; field names and roots forwarded to W1.3.
- 2026-12-05 14:39: W1.2 fix round 1b (`log/W1.2.md` section 11b): AU-15 coefficient tables labelled for every design (checked on A0, A1, B8, C1, C2, F1, X3); AU-17 memory tier raised only on OUT_OF_MEMORY (or an allocation error), other missing rows go to `batch2_leftover.tsv` with their sacct reason, NODE_FAIL never resubmitted, actual-use summary adds rows without a result and an `over_5pct` flag (synthetic test); AU-18 comments, `resources.md` and the simulation regenerated. Dry run 11 tasks, `bash -n` clean. W1.2 waits for B7 (Tao) and the W1.4b re-check.
- 2026-12-05 14:43: W1.3 fix round done (Opus 5.5, `log/W1.3.md` section 10): 96/96 unit tests; chain runs end to end on W1.2's real task table and dry-run records (smoke only). AU-1, AU-2, AU-3, AU-4, AU-5, AU-6, AU-10, AU-11, AU-16 and W1.4a minors A2–A6 done; `bp_e1_r1` unchanged (copy check "identical" 14:42). **Main-session rulings:**
  1. History switches are not counted for any fit whose candidate histories tie (objectives equal within 1e-8 relative), not only B7: a switch between tied candidates carries no information.
  2. **G1 scoring:** a G1 fit is scored on its TB-D source's node table with `prediction_base` (same truth, same karyotypes, paired with the source); its majors and inflation come from its own fit.
  3. The B4b and F1 subsets are reported beside the full rows; the step-3 rule uses all data sets.
  4. The platform check stays global (one CPU model, one karst.so hash, one build for every scored fit), as G0 C1 and the driver study (all 3,985 fits on AMD EPYC 75F3). Batch-2 leftovers must run on the same build and CPU model; W1.5 restricts them to that node type if needed; a mix is reported to Tao before any table.
  W1.4b re-check of the fixes started; B7 still waits on Tao.
- 2026-12-05 14:56: W1.4b re-check (`log/W1.4b.md` section 6): AU-1 to AU-19 fixed in the code (blocker and nine majors closed); AU-8 still needs the real-container `timeout` proof (W1.5 short test job). Three new minors sent to W1.2: AU-20 (OOM kill exit 137 taken as a wall-clock stop), AU-21 (simulation clock hooks live in real tasks), AU-22 (I1 compare does not check that all 17 fits are present); plus a maintenance guard on the build job. Unit tests 93/93 in the auditor's copy; task arguments rebuilt again, 0 mismatches; end-to-end collect on 43 dry-run records passes. G1a waits for these fixes and Tao's B7 decision.
- 2026-12-05 15:01: W1.2 fix round 2 (`log/W1.2.md` section 11c): AU-20 (`timeout` exit 124 = time stop; a kill before the full limit exits non-zero so the tier logic sees it), AU-21 (simulation hooks only with `BP_SIMULATION=1`; every real script refuses if any hook is set), AU-22 (replay skips recorded; compare FAILs unless all expected fits are present), build-job guard (only before 12-09 04:30 or after 12-11 18:00). G1a (Opus 5.5 xhigh, `briefs/G1a.md`) started on everything except B7; B7 gets an addendum after Tao's decision.
- 2026-12-05 15:04: **Tao chooses option (ii) for B7** ("Choose ii for B7 and add B7b"). New variant **B7b** (variant table): B7's present states plus every domain state absent from the true t0 population at mean log(0.5 × cells sampled at t0 / true population size at t0), SD 1; frame only, B7's patch unchanged. B7b runs on TB-D on A0 and A1 (crossed, like B7); it is P1's oracle in criterion 2 and replaces B7 in X1–X3; B7 stays and is reported as "oracle for present states only". Criterion 1 for P1 may pass on either. Work: W1.2 builds the B7b frames and tasks and switches X1–X3; W1.3 adds B7b to the tables and makes it P1's oracle in criterion 2; W1.4a (who raised A1) reviews the B7b frame and the switch; then the G1a addendum.
- 2026-12-05 15:09: W1.2 added B7b (`log/W1.2.md` section 12): 26,676 tasks (B7b.A0 612, B7b.A1 307; X1–X3 switched to B7b, keys changed, arguments not); 529.8 CPU-h central / 13,541.1 upper (estimate). Frame: domain from `karst:::sparse_joint_domain` with the fit's own arguments (equals the fitted A0 domain on 4 data sets); N_t0 from the driver study's simulator traces at t0_day, stored in the task row (whole-number check passed on all 612). Dry run on `drv_L01_a_A1_T50_sparse`: absent favoured major (0 cells at t0, 47 at t1) gets mean −9.087, sd 1; its fitted t0 expected count 0.64 (A0), 0.62 (B7), 0.00 (B7b); the three B7b fits there have code 1 (A0 and B7 code 0) — to be watched in fit health and the code-0 sensitivity. W1.4a asked to review B7b; W1.3 finishing its side.
- 2026-12-05 15:11: W1.3 B7b done (`log/W1.3.md` section 11): B7b@A0/@A1 in every table; criterion-2 oracles are A1, B7b, B2, C1 (not for P0), D1; B7 a P1 variant only (may pass criterion 1, no longer a context); meaning columns added; 100/100 tests. Smoke chain stopped correctly at the platform check: W1.2's `build_hash` string carried a path that differs between dry runs → W1.2 makes it a stable build identifier (commit + source hash). X1 (A1 + B7b) duplicates B7b@A1: kept as a free identity check, reported in fit health.
- 2026-12-05 15:17: W1.4a B7b review (`log/W1.4a.md` section "B7b review"): frames rebuilt independently on 5 data sets (exact; hashes match; N_t0 = trace cells at t0_day), X rows and B7 rows correct, patch path as intended, W1.3's criterion 2 correct. **Major B1:** B7b pins absent-at-t0 states at 3e-5–0.012 expected sampled cells, so t1 cells there must come from first-order influx plus growth; where t1 counts are far above that the fit is poorly conditioned (dry run `drv_L01_a_A1_T50_sparse`: 49% of t1 cells on such states, all three B7b/X1 fits code 1 "false convergence", scales never moved). 443 of 612 TB-D data sets have such a state, 233 with ≥ 10 such cells (T85 drivers 35/36 a, 38/40 b). Minor B2: under B7b no state keeps the balance prior (history inert). Notes: B7b ~3× slower on such data sets; floor varies with N_t0 (20,828–1,549,553). **Action:** W1.4a runs a time-boxed Mac diagnostic (≤ 24 fits, `checks/b7b_diag/`, exploratory): B7b vs a probe with sd 3 for absent states with t1 cells, and whether the misfit is a flux (P2/P5) shortfall. Then Tao decides between (a) keep B7b with reporting by absent-state cells and code-0 pairs, and (b) loosen sd. Batch 1 does not wait: if needed, it is submitted without the B7b and X tasks, which follow before the cap.
- 2026-12-05 15:24: W1.2 made `build_hash` a stable build identifier (`db9893c1+driver_known+bp_variants:<source hash>`, `log/W1.2.md` section 12b) and regenerated the dry run. W1.3 (`log/W1.3.md` section 12): smoke chain on 15 data sets / 55 records passes the platform check with no override (one CPU, one karst.so, one build); identity tables added (X1 vs B7b@A1; B5 at 1e-5 vs B3), identical on the dry run; 101/101 tests. Smoke only, not a result.
- 2026-12-05 15:25: **G1a (Opus 5.5 xhigh, `log/G1a.md`): PASS WITH FIXES.** Required fix F1: oracle frames rebuilt on the HPC would not match the Mac's hash (the Mac's `log()` is not correctly rounded on 73 of 289,246 means in 35 data sets; ~150 oracle tasks, 48 of 921 in tbd_X, would stop) → W1.2 writes the frames as Mac files checked by file hash, no `digest` dependency. Rules for W1.5 (log section 4): sync with per-file hashes; build hash must equal `d828b8b9…`; timeout tests T1 (wall-clock stop) and T2 (OOM at 500M); HPC I1 + smoke replay with three extra A1 code-1 rows (90, 176, 308 of `tasks_tbd_base_b1.tsv`), identical() on all 20 fits, rule C3 as G1a states; submit from a fresh shell with no `BP_*` tunables; one CPU type checked first; `resubmit_tier.sh` always with the job id; `leftover.sh` and `scancel` by hand at the cap; `--time 04:00:00` (g1 08:00:00); array order tbd_base, tbd_X, g1, tbo, tbd_H, tbd_var_A1, tbd_var_A0. G1a-4 (dry run from current code) and B7b checks A-1 to A-10 go to the addendum. Estimate (recorded, not for approval): 529.8 CPU-h central, 13,541 upper; first tiers ≥ 7× the measured peaks.
- 2026-12-05 15:26: G1a supplement (`log/G1a.md` section 9): verdict unchanged; source hash on the Mac confirmed (`…:d828b8b9…`), two build-identifier checks added to HPC step 2. **New required fix G11:** B7b.A0/A1 move into their own array `tbd_B7b` (sent to W1.2 with F1), because the runner reads tables by row number and tables must be frozen while their arrays run. **Batch 1 in two parts:** 1a = tbd_base, g1, tbo, tbd_H, tbd_var_A1, tbd_var_A0 (B7 included, B7b not), after F1, timeout tests, HPC I1 and a B7-only smoke replay; tables frozen and hashed at sync. 1b = tbd_B7b and tbd_X, after Tao's B7b decision and the addendum, sync of only their files, a check that 1a tables are unchanged, a smoke replay on `drv_L02_b_A2_T50_sparse` and `drv_L01_a_A1_T50_sparse`; submitted by 2026-12-08 18:00 at the latest; B7b's final form may change only its frames, never `build/src_bp` (else stop and replan).
- 2026-12-05 15:29: B7b diagnostic (W1.4a, `log/W1.4a.md` "B7b diagnostic", `checks/b7b_diag/`; 24 Mac fits, exploratory, not a result): on 8 driver data sets, B7b-specific code 1 only where absent risers hold 49% and 86% of t1 cells (2 of 8); there B7b recovers 0.72 and 0.76 (A0 0.29 and 0.42, B7 0.29 and 0.43), and a probe with sd 3 for absent states seen at t1 converges (code 0) with recovery within 0.016–0.03. Where no favoured major is absent, B7b = B7 within 0.002. **Not a flux shortage:** under the truth the first-order influx at β = 5e-5 gives the absent states' t1 share within 0.48–4.9× of the truth, and B7b's fits explain their t1 cells (observed/fitted 1.0–1.9 on 6 of 7); the code 1 is a ridge between a tiny own start and influx. (This corrects the main session's 15:17 conjecture to Tao.) Gap: no timing-b data set with ≥ 40% absent t1 cells in the sample (33 driver data sets in TB-D, 30 of them timing b). W1.4a prefers (a). Waits on Tao: (a) keep sd 1 with the reporting rules, or (b) sd 3 for absent states seen at t1 (per-state rule).
- 2026-12-05 15:44: **Tao chooses (a)** ("a, keep the existing definition of B7b"): B7b stays as defined (absent domain states at sd 1). Reporting rules, fixed now: (1) B7b's code-1 share is shown by the class of t1 cells on absent states (0, 1–9, 10–39%, ≥ 40% of t1 cells); (2) code-1 B7b fits stay in, as every code-1 fit; the report cites the diagnostic (estimates within 0.02 of a converged probe, Mac, exploratory); (3) the code-0 sensitivity of B7b and X1–X3 is labelled a selected subset that drops the absent-riser data sets; (4) the history is inert under B7b (all candidates tie; the tie rule applies); (5) the B7b strain is not a flux shortage at β = 5e-5 (diagnostic). B7b's frames are final; W1.3 adds the class split (1); then the G1a addendum.
- 2026-12-05 15:47: W1.2 F1 and G11 done (`log/W1.2.md` section 13): 1,224 oracle frame files written on the Mac (`results/step1/frame/oracle/`), task rows carry `oracle_file` and `oracle_sha256`, runner reads and hash-checks them (fallback to openssl/sha256sum), D1/B2/C1 unpacked exactly from `args_hex`; `tbd_B7b` own array (919); counts tbd_base 919, tbd_var_A0 10,419, tbd_var_A1 5,379, tbd_B7b 919, tbd_X 921, tbd_H 3,672, tbo 3,528, g1 919 = 26,676; table hashes recorded in `results/step1/table_hashes.tsv`; estimate 529.8 CPU-h central / 16,457.5 upper (B7b/X upper ×10); full dry run regenerated (48 tasks, one code/build/so/CPU). **Incident:** W1.2's test of the rebuild rule ran on the real study instead of a copy and replaced `tasks.tsv`, the tbd_B7b and tbd_X tables and 530 `__b7b.rds` frames (as the rule allows; no 1a table); restored at once from the `.superseded` copies; a fresh build reproduced every table; nothing synced or run on them. The G1a addendum must verify the restored state independently. Rule for W1.5: `bp_make_tasks.R` runs only in the real study and only on purpose.
- 2026-12-05 15:49: W1.3 B7b reporting rules done (`log/W1.3.md` section 13): absent-t1 share per data set from the truth and the A0 fit's domain, classes 0 / 1–9% / 10–39% / ≥ 40%; B7b and X1–X3 gains and fit health split by class beside the full rows; code-0 rows with B7b/X labelled "selected subset"; 108/108 tests; smoke chain on the final dry run passes the platform check without override (at ≥ 40% every B7b/X fit code 1 and ~5× slower; A0/A1/B7 code 0 in every class). G1a addendum (section 10) started, incl. independent verification of W1.2's restored tables and frames.
- 2026-12-05 15:58: **G1a addendum (`log/G1a.md` section 10): PASS, no fix required.** The incident's restored state verified independently (all 1,224 frames rebuilt and identical; B7b sd only 0.1 and 1; 24,836 1a rows and 1,840 1b rows equal to the pre-incident reading except intended changes; no stray files); A-1 to A-10, F1, G11, G1a-4 hold; 108/108 tests. Sequence amended (10.5): one sync for 1a and 1b; table hashes checked on the HPC; smoke replay rows fixed; tbd_base first, then tbd_B7b, tbd_X and the rest of 1a; 1b by 12-08 18:00. Limits the report must carry for B7b: the ≥ 40% class (30 of 33 driver data sets in timing b) was not in the diagnostic sample; "within 0.02 of a converged probe" means insensitivity to the prior, not that a code-1 fit is at B7b's optimum; failed or code-1 fits are counted by class and timing before any table is read. **W1.5 (Sonnet 5.5 medium, `briefs/W1.5.md`) started:** steps 1–5 (sync, build, timeout tests, HPC I1 and smoke replay, arrays). Estimate (recorded, not for approval): 26,676 tasks, 529.8 CPU-h central, 16,457 upper, first tiers 8G (g1 16G).
- 2026-12-05 16:23: W1.5 (Sonnet 5.5, `log/hpc.md`) stopped after step 3, as its brief requires. Step 1 GO (2,946 files hash-equal incl. 1,224 frames; table hashes equal; data, benchmark_rc and image records equal; Slurm limits allow all arrays at once, xxlarge cpu=3000 per user). Step 2 GO (build 23601061; source hash `d828b8b9…` equals Mac and `bp_build_record`; HPC `karst.so` SHA-256 `aa4c612a…`, every HPC sidecar must carry it). Step 3: T1 PASS (stop at 120 s, exit 0, no R left, leftover line); **T2 differs**: at --mem=500M (and an extra test at 200M) the fit was not killed but slowed (COMPLETED, MaxRSS 439/225 MB, 162 s vs 369 s), so the cluster throttles rather than kills at the memory limit. **Also: the maintenance reservation starts 2026-12-08 12:00, not 12-09 06:00.** **Main-session rulings:**
  1. **Maintenance start = 2026-12-08 12:00** (the reservation is authoritative): in-task stop 2026-12-08 11:25, --time cap 11:30; arrays with --time 04:00:00 must start by 12-08 07:25; batch 1b by 2026-12-07 18:00 at the latest (was 12-08 18:00). D6's rule (no task across the maintenance) unchanged. W1.2 changes the date in its scripts (no table, frame or estimate change); W1.5 re-syncs `hpc/` and re-checks hashes.
  2. **T2 accepted with a manual memory rule:** the 8G first tier is ≥ 7× the measured peaks; a task outgrowing its tier is expected to slow, not die. After each array, any row that is TIMEOUT or without a result and whose MaxRSS ≥ 0.8 × its request is treated as a memory row and resubmitted by hand at the next tier (`submit.sh ARRAY --batch 1 --array <rows> --mem <tier>`) if it can end before the cap, else listed as leftover with reason "memory (throttled)"; `resubmit_tier.sh` keeps its OOM rule. Median MaxRSS / request per array goes into `log/hpc.md`.
- 2026-12-05 16:26: W1.2 moved the maintenance start to 2026-12-08 12:00 (`log/W1.2.md` section 14; one definition in `hpc/env.sh`, everything derived in `hpc/lib_batch.sh`; tables, frames, estimates and runner code hash unchanged; simulation regenerated). W1.5 resumed: re-sync of the changed `hpc/` files with hash check, then steps 4 (HPC I1, smoke replay) and 5 (arrays).
- 2026-12-05 16:40: W1.5 (`log/hpc.md`): re-sync GO; smoke replay PASS (9 rows ok, one CPU AMD EPYC 75F3, so_hash `aa4c612a…`, B7b/X on the ≥ 40% data set code 1 as expected, peak ≤ 1.1 GB). **HPC I1: FAIL as defined** — 20 of 20 "different", 17/17 present, same CPU, same status/code/history; predictions, coefficients and the 25 extract fields identical; only `extract$states$trend` and `residual` differ, by ~1 ulp (≤ 5.6e-16). W1.5 stopped (no array). Main-session hypothesis: the difference is the extract's formula (this study: design %*% coefficients, ruling 12:22; driver study: explicit sum), not the fit. A Mac recompute cannot settle it (OpenBLAS on the HPC vs reference BLAS on the Mac). W1.5 asked to run, in the task image on the HPC, the driver study's formula on the new records and test identical() with the references. No array until this is settled.
- 2026-12-05 16:43: **HPC I1 ruled PASS.** Diagnostic job 23603601 (task image, OpenBLAS; `replay/pre/i1_trend/`): the driver study's trend formula applied to the new records is identical() to the reference trend and residual in 20 of 20; every other states column, the predictions, coefficient estimates and se, and all 25 extract fields are identical in 20 of 20. So the lib_bp fits are bit-identical to the driver study's HPC fits (8 references with code 1); the only difference is the extract's trend formula (design %*% coefficients, ruling 12:22), 3.5e-18 to 5.6e-16. **Amended I1 definition (fixed now):** trend and residual are compared after recomputing them with one formula; all else identical() as before. The post-array 2% replay compares records of this study (same formula), so no script change. W1.5 resumes at step 5.
- 2026-12-05 16:57: **Step-1 batch 1 submitted** (W1.5, `log/hpc.md`). tbd_base 23603632 (monitor 23603633): 919/919 COMPLETED in 12.7 min, 0 missing, one CPU (AMD EPYC 75F3), so_hash `aa4c612a…`, build string and code hash as expected, time ratio median 1.00 (max 1.72), MaxRSS ≤ 0.13 of 8G; actual 29.6 CPU-h (sacct; fits 19.6). Then at 16:57: tbd_B7b 23605032 (mon 23605033), tbd_X 23605034 (23605035), g1 23605036 (23605037; 16G, 08:00:00), tbo 23605039 (23605040), tbd_H 23605041 (23605042), tbd_var_A1 23605043 (23605044), tbd_var_A0 23605045 (23605046); 04:00:00 and 8G except g1; qos xxlarge, no throttle, capped monitors in qos small; cap 2026-12-08 11:30. Estimate for the seven: about 510 CPU-h central. W1.5 checks each array as it ends.
- 2026-12-05 17:47: **All 8 step-1 arrays complete** (W1.5, `log/hpc.md`): 26,676 of 26,676 tasks have a result, all sacct COMPLETED (no TIMEOUT/OOM/NODE_FAIL), no resubmission, no leftover. **Actual use: 517.7 CPU-h by sacct** (estimate 529.8 central); wall time 8–29 min per array; one CPU model (AMD EPYC 75F3), one so_hash, one build string, one code hash in all sidecars; max MaxRSS/request 0.172. Failed fits 6 (D2.A1 ×3, D2.A0 ×2: no usable candidate history; B4f.A0 ×1: inner optimisation failed). Code 1: tbd_base 273/919, tbd_B7b 96, tbd_X 96, g1 120, tbo 1,157, tbd_H 1,109, tbd_var_A1 1,167, tbd_var_A0 2,322. B7b/X at ≥ 40% absent-t1 cells: B7b code 1 in 22 of 75 (69 of the 75 in timing b), X1 12/32, X2 14/32, X3 12/32; X1 = B7b.A1 counts in every class. Next: step 6 (fetch all fits, 2% replay, free identity checks, end checks), then W1.6 analysis.
- 2026-12-05 18:06: Step 6 done (W1.5, `log/hpc.md`): no leftovers; actual use 517.7 CPU-h (sacct CPUTimeRAW; 436.4 TotalCPU), longest task 0.32 h, max MaxRSS 1,409 MB; all 53,352 files (fits + sidecars, 6.6 GB) fetched and SHA-256-equal; **2% replay 588 of 588 identical()** (124 with code 1, one CPU model; one NODE_FAIL requeued by Slurm, not resubmitted); free identity checks all identical (E3 = A0 where nothing dropped 133 + 53; B8 choose = A0/A1 780 + 307; X1 = B7b.A1 307; B5 at 1e-5 = B3 780 + 307); HPC karst clone unchanged; all 16 capped monitors cancelled. **Step-1 HPC runs complete.** W1.6 (Sonnet 5.5 medium, `briefs/W1.6.md`) started: analysis chain on all fits, tables of record, figures.
- 2026-12-05 20:55: W1.6 done (Sonnet 5.5, `log/W1.6.md`): 1,392 analysis tasks (612 TB-D, 168 TB-O, 612 G1), 2 h 10 min; collect all and per set complete; platform check passed (26,670 scored fits, one CPU, one karst.so, one build); no override; identity tables agree with W1.5's. **Step-3 verdict as the code wrote it** (`results/step1/analysis/all/step3_verdict.tsv`): **P0 and P1 go to step 3 (timings a and b, P-A); P2, P3, P4, P5 closed.** Best per place (`step3_places.tsv`): P0 A1 vs A0 — a: M1_all +0.108 [0.068, 0.198], b: driver part +0.182 [0.096, 0.237]; P1 B7b@A0 vs A0 major-level recovery — a: +0.322 [0.219, 0.371], b: +0.137 [0.108, 0.173]; P2 F1 +0.020 / +0.007; P3 E3 +0.028 / +0.019; P4 C2 +0.018, C1@A1 +0.006; P5 D2 a +0.095 [0.016, 0.193] (below 0.10), b +0.40 [−0.22, 0.53] (explained away by A1). Figures in `report/figures/` (16). Preliminary: not yet reported, checked or gated. W1.7 (Opus 5.5 high, `briefs/W1.7.md`) started on the report; then W1.8 (number check) and G1.
- 2026-12-05 21:19: W1.7 report written (Opus 5.5 high; `report/REPORT_step1.md`, 733 lines, saved unchanged by the main session from the returned text after the harness refused the subagent's Write, md5 in `log/W1.7.md`; `scripts/w17_numbers.R` → 54 tables in `report/tables/`, recomputation checks all agree). Main limits it names: P0's timing-(a) gains are only 0.006–0.008 above 0.10; P1's timing-(b) pass does not hold on code-0 pairs (exploratory); the B7b strain sits in the ≥ 40% class (40 of 43 data sets in timing b). W1.8 (Fable 5.2 high, `briefs/W1.8.md`) started: every number, own recomputation of the rule, code-0 sensitivity.
- 2026-12-05 21:47: W1.8 (Fable 5.2 high, `log/check_report.md`): FIXES NEEDED — 0 blockers, 3 majors, 9 minors, 10 notes. Own recomputation from per-data-set values reproduces all 86 candidate rows, 116 contexts, 12 place rows, the verdict (P0, P1 to step 3; P2–P5 closed), seed-independent at the place level. Majors: K1 P1's timing-(b) pass on B7b@A0 depends on the draws (criterion-2 lower bounds ≈ 0; exact 2.5% point −0.002); under every seed P1 passes (b) only through B4_free@A0 (0.108; 0.092 on code-0 pairs) — to be stated; K2 one wrong number (L15 0.023, not 0.160); K3 the stated reason for "selected subset" is not what this run shows. Code-0 sensitivity confirmed. Correction: the 2% replay had 130 references with code 1, not 124 (entry 18:06). Fixes sent to W1.7 (Edit, logged); then W1.8 re-check; then G1.
- 2026-12-05 21:51: W1.7 applied K1–K12 (`log/W1.7.md`; report md5 1e8b9d73…, 785 lines; `w17_numbers.R` adds t19/t19b exact 2.5% bounds for timing b and t20 code-0 pairs kept; the 54 earlier tables byte-identical). K1 stated in five places: B7b@A0's timing-(b) pass depends on the draws (both contexts' bounds ≈ 0; "explained away" at the exact 2.5% point), and under any draws P1 passes timing (b) through B4_free@A0 alone (0.108 [0.052, 0.187]; with A1 on 0.108 [0.077, 0.214]; every landscape > 0; 0.092 on code-0 pairs). One K12 edit made by a scripted string replacement (asserted unique), logged. **K10 ruling:** figure 6a gets the B7 series (W1.6, its script), cells under 10 landscapes marked; then W1.7 adjusts the one sentence, then the W1.8 re-check.
- 2026-12-05 21:52: K10 done: figure 6a redrawn with B7@A0/@A1 beside B7b and X1 (W1.6; plotted numbers `report/figures/fig06a_series.tsv`, figure-computed, exploratory; only the 1–9% class has ≥ 10 landscapes in both timings); W1.7 updated section 8 accordingly (report md5 2938eea2…). W1.8 re-check started.
- 2026-12-05 21:59: W1.8 re-check **CLEAN** (`log/check_report.md` "Re-check"): K1–K12 fixed, diff of old and new text shows only logged edits, 57 tables byte-identical on rerun, figure 6a correct; notes R1–R5 only. Main session fixed the report's status line (R1), logged in `log/W1.7.md` (md5 5acc36a0b46782b88a4e45d552afe924). G1 (Opus 5.5 xhigh) next.
- 2026-12-05 22:16: **G1 (Opus 5.5 xhigh, `log/G1.md`): PASS WITH FIXES** (wording only). Independent: all 26,676 sidecars read (one CPU, one build, one code hash, task rows equal the tables); 196 per-data-set values recomputed (max diff 7e-15); all 86 candidates and 116 contexts and the verdict reproduced; P0 passes both timings under any draws and on converged fits; P1 (a) robust; P1 (b) passes under any draws only via B4_free@A0. Fixes F-1 to F-4 applied by the main session as worded (summary adds code-1 shares and the non-oracle P1 costs on TB-O core, RMSE ratio 1.054–1.170, and B4_free's −0.110 driver part in timing b; two labels), logged in `log/W1.7.md` (report md5 383c5891…). Correction: `log/hpc.md`'s "124" replay code-1 count is 130. **Step 1 done; the study stops and reports to Tao.** Open for Tao: (1) start step 3 for P0 and P1; (2) ratify the 16:43 amendment of the HPC I1 definition; (3) how interval bounds are read in step 3 and confirmation (fixed seed vs exact bootstrap point), before any design note; (4) which initial-state oracle 8.3 uses for P0 candidates (B7 as written, or B7b).
- 2026-12-06 02:36: **Tao: "Follow all recommendations"** — all four open points of G1 as recommended:
  1. **Step 3 starts for P0 and P1.** First W3.1 (Fable 5.2 xhigh): design notes of the candidate forms K0a–K0c and K1a–K1d (section 8.1), with thresholds, informed by the step-1 report; then G3a.
  2. **The 16:43 amendment of the HPC I1 definition is ratified** (trend and residual compared after recomputing with one formula; fits bit-identical, checked by G1).
  3. **Bounds:** every interval a rule reads from step 3 on is the exact bootstrap quantile (seed-free); fixed-seed results beside, not deciding (section 6, Statistics).
  4. **8.3 uses B7b** as the initial-state oracle for P0 candidates; B7 reported beside (section 8.3 table).
- 2026-12-06 02:37: W3.1 (Fable 5.2 xhigh, `briefs/W3.1.md`) started: design notes NOTE_P0.md (K0a–K0c), NOTE_P1.md (K1a–K1d), SUMMARY.md under `step3/design/`; at most 20 exploratory Mac probe fits on development data; then G3a.
- 2026-12-06 03:31: W3.1 done (Fable 5.2 xhigh; `step3/design/NOTE_P0.md`, `NOTE_P1.md`, `SUMMARY.md` saved by the main session; `log/W3.1.md`; 20 exploratory probe fits). Proposed: keep K0a (ν = 5, dosage and curvature), K0b (weakest), K0c (threshold on TB-O dev core, "rare" ≤ 5%), K1a (latent level for later-seen majors), K1d (output); drop K1b (inert: balance residuals > 1.5 in 0.1–1.2% of fed states) and K1c (= B8, gain ≈ 0). Findings: all three P0 forms predicted to miss G-c as defined; part of P0's step-1 gain may come from the scale search's start (two probes); P1's lever is the level of later-seen states (+2.1 log units on driver data). Open for Tao: P0-1 search control "A0s", P0-9 run P0 forms as defined, P1-1 a wide-pool K1a, the two drops; plus gate choices P0-2…P1-8. Estimate (only): 8,837 tasks, 458 CPU-h central, 2,762 upper. G3a (Opus 5.5 xhigh) next.
- 2026-12-06 03:55: **G3a (Opus 5.5 xhigh, `log/G3a.md`): PASS WITH FIXES** (10 text fixes, sent to W3.1; the main session checks them against the list, no new gate). Recomputed and confirmed the notes' numbers. New: K0c's own eligibility rule blocks the true driver in 8 of 45 G-c data sets, so G-c needs T ≤ 1 (best case 0.103 at T = 1); the scale-search finding is both a search problem and several modes (the probes' default fits carry the package's near-singular inner-Hessian flag; 3 of 5 residual-type data sets recover from a second start; with `karst.choose_accepted` + `karst.convergence_restarts` drv_L10_b reaches 0.758); P1-1's stated reason was wrong (under balance, fed states first seen at t1 are near the truth; only favoured ones are high, +1.09/+1.18). CPU estimate about 700 CPU-h central (116 s per TB-D task). G3a recommends: A0s yes (reported, decides nothing), run P0 forms as defined, wide pool weak yes, drop K1b and K1c, ν = 5, both groups, keep K0b, 3 candidates per stage, P0-7 yes, P0-8 withdrawn; tmbstan needs a CRAN download into a study library (Tao's OK). Waits on Tao.
- 2026-12-06 04:03: W3.1 applied G3a's F1–F10 and the optional item (`log/W3.1.md` section 7; NOTE_P0 02e647df…, NOTE_P1 239e6340…, SUMMARY 7467b9c2…; pre-fix copies in the session scratchpad). Main session checked each fix's text is present (keep_path F(S_{s−1}) and threshold = Inf; eligibility row and T ≤ 1; MCMC "not runnable" rule; P0-8 withdrawn; corrected P1-1 levels; K0b + separate stops; balance_residual 0; K1d bracket when bound > new; TB-O stress reasoning; near-singular flag and G3a's fits; CPU 701 central). Noted: the MCMC grid (17 points per log scale, step 0.53) may be coarse against its 0.25 threshold — to be judged when the check runs. Design notes final pending Tao's choices a–e.
- 2026-12-06 04:03: **Tao: "Follow the recommendations for a–e"** — (a) search control A0s added (default model from two starts of the scale search, better kept by the notes' rule; reported beside P0 gains and P1's G-a cell; decides nothing); (b) P0 forms K0a, K0b, K0c run as defined (no amendment before development); (c) K1a with the wide pool developed beside K1a (reasoning as corrected by F5, F8); (d) K1b and K1c dropped (step-1 evidence in SUMMARY section 3); (e) tmbstan installed from CRAN into a study library on the Mac for K0a's MCMC check. Gate choices as G3a recommended: K0a on dosage and curvature, ν = 5; keep K0b; K0c 3 candidates per stage; P0-6 with F3; P0-7/P1-8 tightening adopted; P0-8 withdrawn; P1-4 to P1-7 as written. Development set: comparators (A0, A1, B7b@A0, B7@A0), K0a, K0b, K0c, A0s, K1a, K1a-wide, K1d; estimate 8,837 tasks, ~701 CPU-h central (only an estimate). Next: W3.2 patches (Opus 5.5 xhigh) and, in parallel, W3.4m machinery (Sonnet 5.5 medium) and W3.4s step-3 analysis code (Opus 5.5 high); then W3.3 audits; then the MCMC check, the HPC build, I1, arrays (after the maintenance unless ready before 12-08 ~07:00).
- 2026-12-06 04:05: Step-3 code started in parallel: W3.2 (Opus 5.5 xhigh, `briefs/W3.2.md`: patches K0a, K0b, K0c, A0s, K1a, K1a-wide, K1d on `src_bp` → `src_s3`/`lib_s3`, local I1), W3.4m (Sonnet 5.5 medium, `briefs/W3.4m.md`: development task tables, runner, HPC scripts, estimates; K0c calibration array first), W3.4s (Opus 5.5 high, `briefs/W3.4s.md`: analysis code with exact quantiles, 8.2–8.3, N-a–N-d, K0c's T, unit tests). Then W3.3 audits.
- 2026-12-06 04:12: W3.2 argument names fixed (coefficient_prior/coefficient_df; coefficient_scales; driver_screen list; scale_search single/two_starts/second_start; initial_pool none/majors/later; unseen_range) and slots (log/W3.2.md). Rulings: A0s only alone; K1d allowed with free and with overrides (runs only on A0, A1, K1a, K1a-wide in development); K1a's μ stays latent with its hyperprior when the pool is empty; K1a's m0 uses exactly the N0 of the package's existing never-seen prior (stated with the code line). Field lists agreed between W3.4m and W3.4s (amendments A–J) and forwarded.
- 2026-12-06 04:15: W3.4m done (Sonnet 5.5, `log/W3.4m.md`): 8,837 tasks in 8 arrays (s3_comp 1,701; s3_cal 96 first, to freeze K0c's T; s3_K0a 1,394; s3_K0b 1,394; s3_K0c 1,298; s3_A0s 780; s3_K1a 1,087; s3_K1a_wide 1,087); comparators keep step-1 keys (identity checkable); K1d on 2,450 TB-D tasks outside key/seed; estimate (only) 701.6 CPU-h central, 4,210 upper, longest task ~2.2 h central, first tiers 8G (16G for s3_cal, s3_K0c); HPC scripts `hpc/s3_*` reuse step 1's cap, memory rule and leftovers; I1 27 comparator fits (≥ 3 code-1 A1 and B7b rows); 2% replay 189 tasks. Dry run only with lib_bp on 4 comparator rows (lib_s3 not built yet). Open: forms extraction tested on a mock only; W3.2 to confirm `control` and $data.
- 2026-12-06 04:16: W3.2 confirmed: `control` is an existing argument passed to nlminb for every fit and every sub-fit; it must be set ONLY in K0b tasks (anywhere else the fit would differ from lib_bp) — the W3.3 audit of W3.4m's tables must check this; stored path/start fits rebuild and predict with `f$data <- fit$data`, each with its own settings.
- 2026-12-06 04:28: W3.4s done (Opus 5.5, `log/W3.4s.md`): `R/s3_analyse.R`, `scripts/s3_analysis.R` (calibrate / task / collect), 131/131 unit tests (exact quantile = brute force n ≤ 8, = W3.1's function, = Monte Carlo n 10–15; step-1 values reproduced as known answers: A1 as a P0 form G-c 0.266 [0.103, 0.385]; B7b@A0 G-a +0.322; B4_free fails N-a 1.137/1.146/1.160). **Main-session rulings on its open points, fixed before any development fit:** (1) N-a coverage at d0, d1, d2 each; Spearman d0 only. (2) N-b as coded (RMSE ratio and sign accuracy at d0–d2; TB-D controls with interval ≤ 14 days as one cell; short_30d, short_60d each). (3) N statistics = median over landscapes of per-landscape values, no interval; not evaluable = not passed. (4) N-c on the default-setting runs (form@A0 vs A0, 780 data sets); K0c at T with the time a run at T would take. (5) N-d as coded (TB-D controls one cell; TB-O pooled core; edge RMSE at d1 from the benchmark scorer). (6) Condition 3 decided on the 12 unpooled cells (pooled beside); condition 2 and G-b on the pooled ×1.3 + ×2 P-A cell per timing; 8.4 ranks by the timing-(a) G-b median. (7) G-c not evaluable if any of its 12 tests has < 10 landscapes — kept as coded (plan: not evaluable = not passed); fit health reports landscapes lost per test. (8) Within P1, K1a is simpler than K1a-wide. (9) K0a's MCMC status "pending" keeps K0a eligible, a K0a choice marked provisional until the check. (10) **A failed K0c calibration task counts as a move (G = +Inf)** — conservative against false drivers. (11) Fixed-seed bootstrap beside, resampling landscapes with a value; reported only. (12) K1d as coded. (13) Comparator equality decided on the HPC records. (14) First lib_s3 dry-run records go through the smoke chain before any array.
- 2026-12-06 04:31: W3.4s implemented rulings (10) and (7): failed calibration task = a move (G1 = +Inf); `fit_health_landscapes_lost.tsv`; 135/135 tests (`log/W3.4s.md` section 9). Waiting on W3.2.
- 2026-12-06 05:59: **W3.2 done** (Opus 5.5 xhigh, `log/W3.2.md`, `patches/step3/01–07` + `NOTES.md`, `build/make_src_s3.sh`; `src_s3` source hash f1b2836a168b1107 by the recipe that gives d828b8b9… for `src_bp`; `lib_s3` karst.so md5 048b45cb…, karst.rdb md5 4630ffa7…). No deviation from the notes. Checks (Mac): (1) code paths listed (`NOTES.md` 1–9); (2) **I1 local PASS on the final build**: lib_s3 = lib_bp identical() on whole fits, predictions, rebuild gradient — unset 11/11 (5 HPC code 1), `driver_chromosomes` 10/10 (5), B7b 10/10 (4), all step-3 arguments at default 3/3; code-1 rule not needed; (3) each form's proof holds (K0a t term ≤ 3e-11, curvature ≤ 8e-11; K0b 48 scales / 45 free; K0c gains exact, S0 = default, S1 = driver known, T = 2 fit = lib_bp driver-known fit, true driver chosen at stage 1; A0s rule by hand 3/3, first start = default; K1a/wide pool by hand, pooled fed balance residual 0, empty pool = default, m0's N0 = `colSums(domain$y)[1]` as the never-seen prior; K1d truth inside the bracket every time, rest of fit unchanged); (4) combinations PASS, guards 184/184; (5) probes 16/16 identical apart from settings, K1d 15/15. **Not as specified:** the rebuilt relative-fitness variance misses W1.1's 1e-12 limit by rounding in 2 of 46 option fits and 4 of 28 K0c path fits (1.05e-12 to 8.75e-12), all with the wide-scale (driver-known) group; lib_bp's own driver-known fits show the same (drv_L05_b 1.02e-12), so `out/opt.txt` keeps its FAIL rows (K0c, K1d, general) with the explanation — W3.3 to confirm. W3.2 edited a check script while an Rscript read it (04:52; run stopped, rerun; no package file affected). Open: HPC I1 on the HPC build of `src_s3` (alone, with `driver_chromosomes`, with B7b; ≥ 3 code-1 data sets) before any array; read step-3 fits with lib_s3 only; `f$data <- fit$data` for stored sub-fits; partial argument `initial_p =` is now ambiguous (full names only). Next: W3.4m dry run with lib_s3 (3 tasks per array family), W3.4s smoke chain on those records, then W3.3 audits.
- 2026-12-06 06:00: tmbstan 1.0.91 installed from CRAN (binary, no dependencies) into the study library `lib_mcmc/` on the Mac (Tao's choice e); with the system rstan 2.32.7, TMB 1.9.19, R 4.4.2. The MCMC check of K0a (NOTE_P0 section 6) runs after W3.2's audit, as the note says. W3.4m resumed for the lib_s3 dry run (3 tasks per array family; comparator identity; `control` only in K0b rows).
- 2026-12-06 06:00: W3.3a (Fable 5.2 high, `briefs/W3.3a.md`) started: independent audit of W3.2's patches (mathematics against the notes, unset = identical, settings and rebuild, guards, `control`, the rebuild-limit misses, reproducibility, one proof number per form). The audit of W3.4m and W3.4s (W3.3b) follows after the lib_s3 dry run and the smoke chain.
- 2026-12-06 06:09: W3.4m lib_s3 dry run done (`log/W3.4m.md`, `results/step3/dev/dry_run/`; Mac, not a result): 39 fits over all 8 families (timing a, timing b, a control each; code-1 comparator rows A1 838 (HPC) and B7b.A0 1383 (Mac); K1d non-empty on A0 rows 183, 323), all exit 0, rerun skips without changing files, 2–57 s, peak 0.3–0.6 GB, build string `…+step3:f1b2836a…`. Extraction on real objects without field errors (K0c four path fits with predictions and extracts, A0s both starts, K1a pool, K1d 16-column table, K0b 48 scales). `control` only in K0b: 1,394/1,394 rows of `tasks_s3_K0b`, 0 elsewhere. The four lib_s3 comparator records equal W3.4m's lib_bp Mac records (identical(), K1d's own entries left out); against step 1's HPC records only platform differences (≤ 2.6e-8; A1 row 838 code 0 on the Mac vs 1 on the HPC, 1.1e-4), so bit identity with step 1 is judged by the HPC I1. W3.4s resumed: smoke chain on these records.
- 2026-12-06 06:14: W3.4s smoke chain on the lib_s3 dry run done (`log/W3.4s.md` section 10, `checks/out_s3/smoke/libs3/`; NOT A RESULT): platform check passes (72 scored rows incl. K0c path fits and A0s starts; one CPU, .so, build); calibrate refuses with fewer than 96 rows (no T written); stored K0c gains and eligibility = recomputed (0 mismatches over 9 stages); A0s rule = stored choice 3/3; K1a pool and K1d rows read; collect INCOMPLETE as expected (cells of 1–2 landscapes → not evaluable). Reader fixes: `driver_chr` NA for controls (a control's K0c move had been labelled 'moved another'); K1d 'usable' requires a C2 group with ≥ 10 landscapes; 137/137 unit tests. Not exercised by records (unit tests only): criteria at ≥ 10 landscapes, failed K0c candidate/task, A0s 'none accepted', K1d scenario failure, B7 rows, comparator 'equal' (HPC). md5: R/s3_analyse.R 6ce12978…, scripts/s3_analysis.R 4bcd2ebc…, checks/unit_s3.R feda9c49….
- 2026-12-06 06:15: W3.3b (Fable 5.2 high, `briefs/W3.3b.md`) started: independent audit of W3.4m (task tables, runner, HPC scripts incl. the cap, estimates) and W3.4s (exact quantile, G-a/G-c, 8.3, N-a–N-d per the 04:28 rulings, K0c calibration, choice within a place, unit tests). Runs in parallel with W3.3a.
- 2026-12-06 06:22: **W3.3a (Fable 5.2 high, `log/W3.3a.md`): PASS** — no blocker, no major; the patches go to the HPC build as they are. Independently: every form term by term against the notes (template and R); unset = identical by reading and recomputed from the stored fits (11/11, 10/10, 10/10, 3/3), check 2 run on the final build (every fit records karst.so 048b45cb…, karst.rdb 4630ffa7…); no option dropped on any path (candidate histories, sub-fits, rebuild, expected information, predict); guards 184 + own 72/72; patches set no nlminb limits; `make_src_s3.sh` and `make_src_bp.sh` reproduce f1b2836a… and d828b8b9… in scratch, patches regenerate byte for byte; one proof number per form recomputed (≤ 3e-11); 30 mock cases of K0c's and A0s's rare branches; 0 new fits. Rebuild-limit misses confirmed as rounding (lib_bp's own driver-known fits: drv_L05_b 1.02e-12, drv_L07_a 9.9e-13; at most 7.2e-12 relative at the state with the largest difference, against condition number × eps 2e-8 to 1e-7). **Correction to the 05:59 entry (M1):** the K1d FAIL row of `checks/w32/out/opt.txt` is not rounding: `opt_fit.R` compares `diagnostics$initial_pool` including the two entries K1d adds (`pooled_left_bound`, `pooled_left_new`); `out/k1d_rest/` shows the rest of the fit identical 6/6. **Ruling (M2), fixed before any HPC check:** every rebuild check from now on passes when the largest absolute difference of the rebuilt model variances is ≤ max(1e-12, 1e-10 × the fit's largest model variance); W1.1's 1e-12 absolute limit is the special case for small variances; identity checks (I1, replays) stay `identical()` as defined. Notes N1–N8 need no action (N1: read `initial_pool` by name; N2: `driver_s` also ambiguous — full names only; N4: K0c with K0a/K0b not refused, no task calls it; N8: the HPC source comes from `make_src_s3.sh`, not the Mac `build/src_s3`). Next: K0a's MCMC check (W3.4c, Opus 5.5 high) on the Mac, in parallel with W3.3b.
- 2026-12-06 06:23: W3.4c (Opus 5.5 high, `briefs/W3.4c.md`) started: K0a's MCMC check exactly as NOTE_P0 section 6 (7 data sets, parts 1 and 2, default model as yardstick, verdict by the note's rule); grid resolution reported beside, rule unchanged; cost estimate first; outputs `step3/mcmc/`.
- 2026-12-06 06:33: W3.4c cost and questions. 14 Mac fits with lib_s3 (all code 0 except the default on drv_L06_a_A2_T15_main, code 1 on the Mac); chosen histories equal between models; three free log scales per model; grid inner start fixed with `sparse_joint_fix_inner_start()` at the initial latent values (grid objective at the fitted scales = the fit's objective); tmbstan run with `debug = TRUE` (karst registers its routines without dynamic symbols; same target, slower). Estimate (only): ~1.5–2 h wall central, 6 h upper. **Main-session rulings on the note's open readings (before any verdict is computed):** (1) "evaluable" thresholds (R-hat ≤ 1.01, bulk ESS ≥ 400) are read over the compared quantities of each run (part 1: the 44 coefficients and the majors' relative fitness per draw; part 2's `laplace = FALSE` run: the three log scales); no divergent transition in the whole run; the all-parameters reading reported beside. Reason: the absolute level is not identified by two time points in either model and is not compared; reading all parameters would fail the check through a defect both models share (what F3 prevents). Thresholds applied exactly. (Known before the ruling: on the timing run, compared quantities max R-hat 1.0109, all parameters 1.024.) (2) "The coefficient with the largest absolute value" = largest by the fit's mode; the MCMC-mean choice beside. (3) W3.4c's readings accepted: "not worse" per threshold (shares ≥ the default's; T2 d ≤ the default's; |difference| per scale ≤ the default's); grid median by linear interpolation of cumulative mass to 0.5 (lowest point if the first holds ≥ 0.5).
- 2026-12-06 06:35: **W3.3b (Fable 5.2 high, `log/W3.3b.md`): PASS WITH FIXES** — no blocker; no task runs a wrong configuration, no rule coded against the plan or rulings, no path past the cap (latest constructible end ~11:27; held by the in-task stop, the reservation and the monitor's scancel). Confirmed independently: 8,837 rows and crossings, all argument lists decoded (`control` only in the 1,394 K0b rows; K1d only in `extra_hex`), keys/seeds/614 oracle frame hashes, I1 27 rows (11 code 1), estimates 701.6 / 4,209.6 CPU-h; exact quantile by own brute force (n 1–7), own exact formula (n 8–16) and Monte Carlo; every rule as the plan and the 14 rulings; 137/137 tests (rerun rewrote `checks/out_s3/unit_s3.*` outputs). **Majors (W3.4m, before the build job):** M1 the runner does not check its library and a K1d "unseen" fallback would hide a wrong library (lib_bp → comparator records without K1d); M2 the build job records but does not check the src_s3 hash. **Minors:** m1 K0c drops out of the P0 choice silently before T is frozen; m2 K0c reader trusts the stored `chosen` flag; m3 an unscored stage-0 K0c reading not counted failed; m4 no I1 row with every option unset (add 3 TB-O A0 rows); m5 the manual memory rule not in the scripts; m6 texts (wrong script names, leftover path, K1d count 2,757 not 2,450). Notes to Tao: N3 four of the twelve primary cells (×1.1) have exactly 10 landscapes, so one failed fit makes G-c / condition 3 not evaluable there (ruling 7); N4 K0c (and K0b) can hardly pass N-c's time rule (K0c's time ≥ F(∅) + 3 candidate fits) — in development only through the tightening P0-7, in confirmation 8.5 requires N-a–N-d. Fixes sent: W3.4m M1, M2, m4, m5, m6, N2, N12 and the 06:22 rebuild-limit ruling; W3.4s m1, m2, m3, N5, N7, N9, N14; then W3.3b re-checks.
- 2026-12-06 06:39: W3.4m fixes done (`log/W3.4m.md`, md5s there; no task table or key changed; nothing submitted): M1 runner stops unless the library's name equals the row's `lib` and it has every step-3 argument; K1d fallback removed; a lib_bp run of TB-D A0 row 712 stops; rows 183 and 838 rerun identical to the dry-run records. M2 expected src_s3 SHA-256 f1b2836a168b1107443d…a87098 in `hpc/s3_env.sh`; build stops and submit refuses on a mismatch; the sync builds the source with `make_src_s3.sh` in a temp folder, checks the hash and rsyncs that clean tree (`--delete`). m4 `identity/i1_rows_default.tsv`: TB-O A0 rows 37, 59, 126 (59, 126 code 1 in step 1), no K1d. m5 `hpc/s3_memory_report.sh` (MaxRSS/ReqMem per row without a result, flag ≥ 0.8). m6 texts; K1d 2,757 tasks (5.6 CPU-h; total 701.6 unchanged). N12 sync stops on rsync errors; N2 add-hours, build hash and builds.tsv under `step3/log/`. Incident: one K1a row run by mistake into `results/step3/dev/dryrun/`, removed. Failure paths of submit/build untestable without Slurm (`bash -n` only). Waiting for W3.4s's fixes, then W3.3b re-check.
- 2026-12-06 06:47: W3.4s fixes done (`log/W3.4s.md` section 11; md5 R/s3_analyse.R 577c1f65…, scripts/s3_analysis.R 95185be4…, checks/unit_s3.R 70430efa…): m2 K0c reader recomputes k* (ties to the first row, as the patch), `chosen_mismatch`, calibration refuses on any mismatch; m1 T file written also when 'not calibratable'; without a frozen T, K0c values dropped and forms.tsv carries a K0c row ('not evaluated: T not frozen' → P0 choice provisional, or 'not calibratable'); m3 an unscored K0c reading at any stage counts failed; N7 inputs_8_4 sorted; N9 T file carries provenance (record count, MD5 over the 96 records) checked by read_T(); N5 N-c compares the fits' own seconds (`fit_seconds`, without K1d and E1); N14 `comparator_value` column. 151/151 tests; smoke chain clean (0 mismatches over 21 path stages). W3.3b re-check of both authors' fixes started.
- 2026-12-06 06:55: **W3.3b re-check: machinery CLEAN** (build job, I1 and arrays can go; tables, keys and table hashes unchanged: tasks.tsv md5 7529bfcf…; the cap unchanged; M1 lib_bp runs stop before any fit; M2 hash reproduced). Analysis: m1–m3 confirmed; N5 like for like; K0c time at T follows ruling 4. Two new minors from the N9 change, both before the first `collect` is read: R1 a T through `S3_SMOKE_T` leaves no mark in the tables; R2 `collect TB-D` stops once a real T file exists (read_T on the cut table). Notes: R3 three log files of the mistaken K1a dry run remain in `dryrun/logs/` (`s3_dry_run.sh` default DRY_DIR); R4 a K0c reading at T should refuse on mismatch counts > 0; R5 memory report prints median MaxRSS in MB, not the ratio; I1 script has no hash guard (gate = build job). R1, R2, R4 sent to W3.4s. **HPC runs started: W3.4r (Sonnet 5.5 medium, `briefs/W3.4r.md`)**: sync, build lib_s3 (hash-checked), HPC I1 (27 + 3 default rows, identical() with step-1 HPC records), then s3_comp, s3_cal, and the six form arrays; estimate (only, `results/step3/dev/resources.md`): 8,837 tasks, 22,163 fits, 701.6 CPU-h central, 4,209.6 upper; first tiers 8G (16G s3_cal, s3_K0c); --time 08:00:00 or 12:00:00; longest task central 2.2 h (K0c), upper 13.3 h (one K0c task); all to end before the cap 2026-12-08 11:30. T is frozen by the main session from s3_cal before any K0c TB-D reading.
- 2026-12-06 06:59: W3.4s fixed R1 (smoke T marks: SMOKE_T.md banner, checks.tsv k0c row, `banner` column in forms.tsv and choice_8_2.tsv; S3_SMOKE_T refused unless S3_ALLOW_INCOMPLETE=1), R2 (read_T on the whole table before the cut), R4 (a K0c reading at a frozen T refuses on any path mismatch; K0c 'not evaluated: path records inconsistent', P0 choice provisional); 158/158 tests; smoke chain clean (`log/W3.4s.md` section 12; md5 R/s3_analyse.R b5747a37…, scripts/s3_analysis.R f034ab27…, checks/unit_s3.R add454d3…). W3.3b asked to re-check these three.
- 2026-12-06 07:01: **W3.3b re-check 2: CLEAN** (`log/W3.3b.md`): R1, R2, R4 fixed; 158/158 tests; rules unchanged (A1's G-c on step-1 values 0.266 [0.103, 0.385]); tasks.tsv md5 7529bfcf… unchanged. **W3.3 audits complete: patches PASS (W3.3a), machinery and analysis CLEAN (W3.3b).** Open notes, no code fix: R3 (three stray dry-run log files; `s3_dry_run.sh` default folder), R5 (the median MaxRSS/request is computed by the runner from the per-row listing), N3 (×1.1 cells at exactly 10 landscapes), N4 (K0c and N-c's time rule: Tao's choice (a)/(b) pending).
- 2026-12-06 07:34: W3.4r (`log/hpc_s3.md`): sync and hashes OK (1,512 files; 780 data files, 614 oracle frames); lib_s3 built on the HPC (job 23869117; karst.so SHA-256 a574c7a163ad…, every step-3 sidecar must carry it); **HPC I1 PASS**: 27/27 and 3/3 default rows identical() to the step-1 HPC records (13 with code 1), one CPU model (AMD EPYC 75F3), all present. s3_comp being submitted.
- 2026-12-06 07:34: **s3_comp submitted** 07:34:39 (W3.4r): array 23901774 (1,701 tasks, 8G, per-task --time 12:00:00 as `s3_submit.sh` sets for batch 1 (resources.md lists 08:00:00; both ≤ 12 h and held by the in-task stop at 12-08 11:25), central 49.5 CPU-h, upper 297), capped monitor 23901775 (qos small).
- 2026-12-06 07:42: **K0a's MCMC check: verdict fixed — 'not runnable on this model'; K0a stays eligible** (NOTE_P0 section 6 rule). The default model's own part-1 run is not evaluable (over the compared quantities, ruling 06:33) on 3 of 7 data sets — drv_L02_a (max R-hat 1.0343, min bulk ESS 144), drv_L08_b (1.0309, 180), drv_L06_b (1.0172, 307) — so at most 4 can be evaluable for both models (< 5). Descriptive so far (8 of 28 runs, 0 divergences): both models pass T1–T3 on 7 of 8 runs; K0a misses T1 on drv_L06_b (93.6% of quantities with d ≤ 0.5). Ruling 9's 'provisional' mark on a K0a choice is lifted (the check has its verdict). Main session: W3.4c finishes all runs as written (~8–15 h more on the Mac, descriptive only, deciding nothing), stops if past ~18 h.
- 2026-12-06 08:10: **s3_comp done and checked** (W3.4r, `log/hpc_s3.md`): 1,701/1,701 COMPLETED, 0 missing, one CPU model, so_hash a574c7a1… in every sidecar, time ratio median 0.96, max MaxRSS 0.158 of 8G, actual 42.8 CPU-h allocated (estimate 49.5); **comparator equality against step 1: 1,701/1,701 identical() (505 with code 1)**. **Submitted 08:10** (env clean; per-task --time 12:00:00; cap 12-08 11:30): s3_cal 23941209 (monitor 23941210), s3_K0a 23941393 (23941394), s3_K0b 23941436 (23941437), s3_K0c 23941444 (23941445), s3_A0s 23941478 (23941479), s3_K1a 23941519 (23941520), s3_K1a_wide 23941530 (23941533). Estimate (only) for these seven: ~652 CPU-h central, ~3,900 upper.
- 2026-12-06 09:23: **s3_cal done; K0c's T frozen at T = 0** (main session, `S3_OUT=results/step3/dev/hpc Rscript scripts/s3_analysis.R calibrate`, W3.4s code, before any K0c TB-D record was read). W3.4r: s3_cal 23941209 96/96 COMPLETED, 0 missing, code 0/1 = 58/38, one CPU model, so_hash a574c7a1… on all, time ratio median 0.77, max MaxRSS 0.071 of 16G, 18.9 CPU-h; records fetched with SHA-256 checks to `results/step3/dev/hpc/fits/s3_cal/K0c/`. Calibration: 96 TB-O development core data sets, at most 4 may have G1 > T; count with G1 > T on the grid T = 0/1/2/3/4/5/6/8/10: 4/2/1/1/0/0/0/0/0 → **T = 0** (smallest grid value with ≤ 4). 15 of 96 had no eligible candidate (G1 = −Inf); no failed task. The four with G1 > 0: 0.008, 0.896, 1.340, 3.345. Files `results/step3/dev/analysis/k0c_calibration/k0c_T.tsv` (status calibrated, T 0, n 96, allowed 4, records_md5 fc6f80da88643010deaf1fc1206e6ddd, tasks_md5 7529bfcf…), `k0c_T.md`, `k0c_G1.tsv`; SHA-256 below this entry in `log/k0c_T_freeze.txt`. Also finished and checked clean by W3.4r (all COMPLETED, 0 missing, no memory flags, one CPU / so_hash / build): s3_K0a, s3_K0b, s3_A0s, s3_K1a, s3_K1a_wide (time-ratio medians 0.59–1.03). s3_K0c (23941444) still running (~47 tasks left). Note beside (decides nothing): T = 0 sits on the grid's lower end; the 0.008 case is a near-tie.
- 2026-12-06 10:19: **All eight step-3 development arrays done and checked** (W3.4r, `log/hpc_s3.md`; model claude-sonnet-5-5): 8,837 tasks, 22,163 fits; every array 0 failed / TIMEOUT / OOM / NODE_FAIL / no-result; one CPU model (EPYC 75F3), so_hash a574c7a1…, build `…+step3:f1b2836a…`, lib_s3, one code record; MaxRSS ≤ 0.175 of request (no tier resubmission, no leftover). Time-ratio medians 0.59–1.03 (stop limit 3). Actual **475.2 CPU-h allocated** (estimate 701.6 central / 4,209.6 upper); per array s3_comp 42.8, s3_cal 18.9, K0a 32.7, K0b 62.8, K0c 226.3, A0s 35.9, K1a 32.7, K1a_wide 23.1. Wall 07:37–10:17. Code 0/1 per array: comp 1,196/505, cal 58/38, K0a 968/426, K0b 925/469, K0c 916/382, A0s 593/187, K1a 727/360, K1a_wide 874/213. All fits and sidecars fetched with SHA-256 checks to `results/step3/dev/hpc/`. The eight idle capped monitors (23901775, 23941210, 23941394, 23941437, 23941445, 23941479, 23941520, 23941533) cancelled by the main session at 10:19 after checking their job names; no other job touched. Mac disk ~21 GB free. K0c results not read yet: K0c's N-c time rule (a/b) still waits on Tao.
- 2026-12-06 10:21: Main session started the analysis `task` mode over all 780 step-3 data sets (612 TB-D, 168 TB-O) on the Mac, 2 light R processes (`log/s3_analysis_run/run_tasks.sh`, `datasets.tsv`; ~11 s per data set; S3_OUT=results/step3/dev/hpc, T file as frozen 09:23). Per-data-set measures only; `collect` (the tables of record and every verdict) waits on Tao's K0c N-c choice (a/b). W3.4r resumed for the 2% replay (189 tasks, `scripts/s3_replay_select.R`, seed 20261205).
- 2026-12-06 10:21: **2% replay submitted** 10:21 (W3.4r, `log/hpc_s3.md`): selection = existing `results/step3/dev/replay/` files, reproduced byte for byte by `s3_replay_select.R` (md5 post_rows 5041e55d…, post_sample 79ada267…); 189 tasks (2.14%): A0s 16, cal 2, comp 37, K0a 30, K0b 30, K0c 28, K1a 23, K1a_wide 23. Jobs (monitor): A0s 24069642 (24069643), cal 24069782 (24069783), comp 24069876 (24069877), K0a 24069923 (24069924), K0b 24069925 (24069930), K0c 24069947 (24069948), K1a 24069976 (24069977), K1a_wide 24070047 (24070056). Estimate 11.3 CPU-h central / 67.7 upper. W3.4r cancels the monitors after the replay leaves the queue.
- 2026-12-06 11:29: **2% replay: 189/189 identical apart from timing — ruled PASS by the main session.** W3.4r (`log/hpc_s3.md`, '2% replay'): 189/189 COMPLETED (last end ~11:27), one CPU model, 11.2 CPU-h allocated (estimate 11.3 / 67.7); 8 replay monitors cancelled by W3.4r 11:28; `s3_replay_compare.R post` gave 104 identical, 85 DIFFERENT, every difference only in `extract$diagnostics_extra` (status, code, predictions all equal; 55 code-1 in the sample). Cause (main session): the script drops `seconds`, `fit_seconds`, `forms`, `sidecar` at the top level but not the step-3 timing columns inside `diagnostics_extra`: `driver_screen$stages$seconds`, `driver_screen$path$seconds` (K0c, cal), `scale_search$seconds` (A0s), `unseen_range$scenarios$seconds` (K1d rows of comp, K1a, K1a_wide); W3.4m had seen the K1d seconds in its dry run. Main-session check (`log/s3_analysis_run/replay_check_without_timing.R`, stricter than the script: whole record incl. `forms` and `build`, only `sidecar` and every element named seconds / fit_seconds / seconds_k1d_failed_attempt at any depth removed): **189/189 identical()** (`results/step3/dev/hpc_replay/main_check_without_timing.tsv`). The compare script is not changed.
- 2026-12-06 11:43: **Tao chose (b) for K0c's N-c time rule** ("b, as recommended"): for K0c only, the median-seconds part of N-c (form / comparator ≤ 2) is reported and does not decide; failed fits (form ≤ comparator) and the code-1 share (at most 0.05 above) still decide. All other forms keep N-c as written. Decided before any K0c result was read (only per-data-set measures computed so far; no collect run).
- 2026-12-06 12:45: Analysis `task` mode done (780/780 data sets, 0 failed, 10:21–12:43). **Choice (b) implemented by the main session** (no R process was reading the files): `R/s3_analyse.R` (b5747a37… → e6b7384e…): new rule `nc_time_reported_only = "K0c"`; in `s3_nc()` the median-seconds row of K0c is written with `decides = FALSE` (row still shown with its pass/fail); every other row and form unchanged. `checks/unit_s3.R` (add454d3… → 68f12c83…): 3 new tests (K0c at 3× passes N-c with the time row failing and not deciding; a failed K0c fit still fails N-c; K1a at 3× still fails): **161/161 pass**. Before-copies and diffs in `log/s3_nc_k0c/`. s3_nc is used only by `collect`, so the 780 task outputs stay valid. K0a's MCMC verdict file for collect: `log/s3_analysis_run/mcmc_verdict.tsv` (K0a, not runnable). Independent audit W3.3c (Fable 5.2 high) of this change before `collect`.
- 2026-12-06 12:52: **W3.3c (Fable 5.2 high, `log/W3.3c.md`): PASS** — the change does exactly (b); 161/161; only K0c's N-c time row (rule, decides) and K0c's N_c / N_all differ from the before-copy, in the 3× world only; MCMC file read as intended (K0a not runnable: eligible, not provisional). Minors m1 (unfound S3_MCMC_FILE silently = pending; use an absolute path) and m2 (no test for K0c's code-1 share) not fixed now; notes N1 (whether (b) covers K0c inside 8.4 combinations / 8.5 confirmation needs a ruling before that code is written), N2 (report states (b) beside K0c's N-c with the time value), N3, N4. Running `collect all`.
- 2026-12-06 12:53: **Step-3 development read (8.2/8.3)** — main session, `collect all` 12:52 (S3_OUT=results/step3/dev/hpc, S3_MCMC_FILE absolute; checks: complete, one platform, K0c read at T = 0, 0 stage mismatches; tables `results/step3/dev/analysis/all/`). Intervals = exact bootstrap quantiles of the median over landscapes.
  - **P0** (G-c: timing b, ×2, P-A, M1_all gain ≥ 0.10, interval > 0; no primary test with a loss below 0): K0a 0.091 [0.020, 0.235], fails (below 0.10, and a loss in a P-B cell, median −0.003 [−0.031, −0.00005]); K0b 0.066 [−0.00004, 0.251], fails; **K0c 0.119 [0.042, 0.296], passes; 8.3 conditions 2 and 3 pass** (B7b; B7 beside). No-loss in development: K0a passes N-a–N-d; K0b fails N-b, N-c (time 100.3 s vs 42.1 s), N-d; **K0c fails N-b** on TB-D controls with interval ≤ 14 d: RMSE ratio d1 1.035 [1.000, 1.166], d2 1.023 [1.000, 1.200] (limit 1.02); K0c's time 204.6 s vs 42.1 s (4.9×) reported only (choice b). K0a MCMC: not runnable (eligible, not provisional).
  - **P1** (G-a: timing a, ×1.3 + ×2 P-A, major-level recovery gain ≥ 0.10, interval > 0): K1a 0.028 [0.011, 0.096], fails; **K1a_wide 0.179 [0.120, 0.254], passes; 8.3 conditions 2 and 3 pass** (A1). K1a_wide fails **N-a** (TB-O core RMSE ratio d1 1.023 [1.012, 1.034], d2 1.024 [1.021, 1.039]) and **N-b** (TB-D short controls d0 1.024; short_60d d1 1.037, d2 1.031).
  - **8.2 choice** (`choice_8_2.tsv`): P0 → **K0c**, P1 → **K1a_wide**, both "no eligible form passes N-a–N-d: among forms passing 8.3, largest gain"; the tightening P0-7/P1-8 does not act (no other form of either place passes 8.3). Not provisional.
  - **8.4 inputs** (G-b, driver part of M1, timing a): K0c 0.072 [0.056, 0.124], G-b pass; K1a_wide −0.041 [−0.079, 0.039], G-b fail.
  - Next by the plan: 8.4 with one combination (K0c + K1a_wide on TB-D and TB-O development; O-1 to O-3); else the single candidate with the largest G-b (K0c); then G3b; then confirmation once. Open for Tao: whether choice (b) also covers K0c inside the combination and in confirmation (W3.3c N1).
- 2026-12-06 13:03: **Tao: (b) also applies to every configuration containing K0c** ("Applicable. Proceed as recommended"): in the 8.4 combination (O-3) and in 8.5 confirmation, the median-time part of N-c is reported and does not decide for K0c and for any combination containing K0c; failed fits and the code-1 share still decide. Answers W3.3c N1.
- 2026-12-06 13:04: 8.4 started. One combination **C1 = K0c + K1a_wide @A0** (K0c's development arguments, threshold Inf + keep_path, read at the frozen T = 0; plus initial_pool = "later"; no K1d) on the 780 development data sets. **W3.6m** (Sonnet 5.5 medium, `briefs/W3.6m.md`) started: task table `tasks_84.tsv` / array `s3_C1` (existing tables untouched), runner check, Mac dry run incl. S_0 vs K1a_wide, estimate, HPC script support, C1 replay selection. Then: audit of the machinery (Fable 5.2 high), HPC run (W3.4r), the 8.4 analysis code (Opus 5.5 high, W3.6s: O-1 to O-3 with (b), G-a/G-c/G-b beside) and its audit, the 8.4 rule, G3b (Opus 5.5 xhigh).
- 2026-12-06 13:12: **W3.6m done** (Sonnet 5.5 medium, `log/W3.6m.md`): C1 args = K0c development args + initial_pool "later" (decoded; base A0); `tasks_84.tsv` = `tasks_s3_C1_b1.tsv` 780 rows (612 TB-D + 168 TB-O dev; md5 d9ba79e6…), key/seed by the common rule, none shared with tasks.tsv; tasks.tsv and all existing tables unchanged (s3_make_tasks.R reproduces them byte for byte in scratch); runner unchanged (C1 record carries K0c path/stages and K1a_wide pool; pool stored for the returned fit only); Mac dry run 6 rows ok (one code 1 = K1a_wide's own), **S_0 = K1a_wide Mac fit identical in 6/6**; estimate 140.5 CPU-h central / 843.1 upper allocated, longest 1.59 h central, 16G, 12:00:00; HPC scripts extended (s3_env, s3_lib_batch, s3_resubmit_tier, s3_submit comment, s3_sync_to_hpc; md5 before/after in the log); C1 replay selection 16 rows (`replay_84/`). Open: s3_replay_compare.R reads tasks.tsv only (needs a C1 path for the replay comparison). Audit W3.3d next.
- 2026-12-06 13:13: W3.3d (Fable 5.2 high, `briefs/W3.3d.md`) started: audit of W3.6m's machinery incl. the C1 replay-comparison gap. W3.6s (Opus 5.5 high, `briefs/W3.6s.md`) started in parallel (new files only: `R/s3_combine.R`, `scripts/s3_combine.R`, `checks/unit_s3_84.R`; output `results/step3/dev/analysis_84/`): O-1 (8.3-3 on C1@A0, 12 cells), O-2 (paired G-b gain over the better part by development G-b median: ≥ 0.03, exact interval > −0.01), O-3 (N-a–N-d vs A0, time reported only), G-a/G-c/G-b, code-0, moves and μ beside; the 8.4 rule.
- 2026-12-06 13:16: Main-session rulings for W3.6s (corner cases, none can change C1's verdict at today's values): (1) exact tie of the parts' timing-(a) G-b medians → O-2 must pass against each tied part; (2) inconsistent C1 path records → collect refuses (REFUSED.md), C1 not marked 'not kept', main session decides; (3) parts' G-b medians recomputed from analysis/tasks, refusal on a difference > 1e-9 from inputs_8_4.tsv, its md5 in checks.tsv. Confirmed readings: comparator label A0; O-2 exact 2.5% point strictly > −0.01; fallback pool = inputs_8_4 rows chosen = TRUE; C1's μ from the stage chosen at T (stored per stage), S_0's μ beside K1a_wide's.
- 2026-12-06 13:28: **W3.6s done** (Opus 5.5 high, `log/W3.6s.md`): new files `R/s3_combine.R` (a8e17888…), `scripts/s3_combine.R` (f5b3892f…), `checks/unit_s3_84.R` (35268efe…), 63/63 tests; existing code and development tables unchanged; smoke on the 6 dry-run records (SMOKE, NOT A RESULT) refuses correctly without switches; O-1 = s3_c3 on C1@A0 (12 cells), O-2 = s84_o2 (G-b cell timing a pooled ×1.3+×2 P-A driver_part_all, C1 − better part per data set → landscape means → median ≥ 0.03, exact 2.5% point > −0.01), O-3 = s3_na–s3_nd vs A0 with C1's time row reported only, rule s84_rule → rule_8_4.tsv. Audit W3.3e (Fable 5.2 high) started.
- 2026-12-06 13:32: **W3.3d (Fable 5.2 high, `log/W3.3d.md`): PASS** — no blocker/major; s3_C1 may be synced and submitted. Minors: m1 (a missing task_estimates_84.tsv on the HPC would silently give estimates 0 → the HPC worker diffs `s3_table_hashes_84.sh` against `table_hashes_84.tsv` before submitting); m2 (W3.6m's log wrong: per-stage pool/μ are stored; C1's μ from the stage read, as ruled 13:16); m3 (the replay gap is the compare script's strip, not the table). Notes: N3 (existing chain would score C1 as K1a_wide — W3.3e to confirm W3.6s does not), N4 (free check: C1's S_0 identical() to the K1a_wide HPC record on all 780, first check after the fetch), N5 (T = 0 was calibrated on K0c without the pool; C1's count with G1 > 0 on the 96 TB-O core sets reported beside, decides nothing), N7 (W3.6m's before-copies of the five HPC scripts copied by the main session from scratch to `log/W3.6m_before/`). Next: W3.4r syncs and submits s3_C1; W3.6m writes `scripts/s3_replay_compare_84.R` as W3.3d check 7 specifies.
- 2026-12-06 13:33: W3.4r resumed for s3_C1 (sync with the table-hash checks of W3.3d m1/N1, submission, watch, fetch, C1 2% replay of 16 rows); W3.6m resumed to correct its log (m2, m3) and write `scripts/s3_replay_compare_84.R` per W3.3d check 7.
- 2026-12-06 13:33: W3.6m follow-up done (`log/W3.6m.md` section 9): log corrected (m2, m3); new `scripts/s3_replay_compare_84.R` (md5 4e097172…; old script unchanged ed4cb8fb…): strips sidecar and every timing element at any depth, identical() on the rest incl. forms and build, refuses to overwrite; tests on the dry-run records: self 6/6 identical, a 1e-12 change in a path-fit prediction caught (forms$k0c_path[[2]]), timing-only changes 6/6 identical. Small script per an audit's exact spec; checked by its tests, no separate audit.
- 2026-12-06 13:34: **s3_C1 submitted** 13:34:05 (W3.4r): array 24219379 (780 tasks, 16G, --time 12:00:00; estimate 140.5 central / 843.1 upper CPU-h allocated), capped monitor 24219380. Sync checks passed (1,528 files equal; the 5 changed scripts at W3.6m's md5; table_hashes: exactly one extra line for tasks_s3_C1_b1.tsv; table_hashes_84 diff empty; karst.so a574c7a1… and src hash unchanged).
- 2026-12-06 13:44: **W3.3e (Fable 5.2 high, `log/W3.3e.md`): PASS** — no blocker/major; O-1/O-2/O-3/rule as plan 8.4, the rulings and (b); C1 added to nc_time_reported_only only through a local `s84_rules` copy (s3_rules unchanged); O-2 exact quantile checked on 120 random worlds and at n = 14 (the real G-b cell); pseudo-C1 from K0c reproduces K0c's development O-3 rows 30/30; 63/63. Minors m1 (a refused collect leaves an earlier run's tables beside REFUSED.md) and m2 (unit tests use odd n only; even branch checked in scratch) — not fixed; main session runs the first collect into a non-existent `analysis_84/all/` with absolute paths (N1) and records the md5 of scripts/s3_analysis.R, R/s3_combine.R, scripts/s3_combine.R, inputs_8_4.tsv. N2 (exact tie of single candidates → no configuration named): moot — the singles' G-b medians are already fixed in development (K0c 0.0722 vs K1a_wide −0.0408), so no tie can occur; no ruling needed. N7: four ×1.1 cells of O-1 have exactly 10 landscapes (one lost value → not evaluable → C1 not kept); look at fit_health_landscapes_lost.tsv first if so.
- 2026-12-06 14:46: **s3_C1 done and fetched** (W3.4r): array 24219379, 780/780 COMPLETED, 0 missing, SHA-256 1,560/1,560; code 0/1 = 619/161; one CPU model; so_hash a574c7a1 and build f1b2836a on all; time ratio to the estimate median 0.93 / p95 1.85 / max 4.0; MaxRSS max 0.089 of 16G; **121.2 CPU-h allocated** (estimate 140.5 central / 843.1 upper); wall 13:49–14:43; monitor 24219380 cancelled; 16-row replay started. **S_0 check (W3.3d N4): C1's S_0 identical to the K1a_wide HPC record on 780/780** (prediction and extract; `log/s3_analysis_run/c1_s0_identity.tsv`). 8.4 analysis task mode started (2 workers, `log/s3_analysis_run/run_tasks_84.sh`); md5 before collect in `log/s3_analysis_run/md5_before_collect_84.txt`.
- 2026-12-06 14:55: **W3.4c final (Opus 5.5, `log/W3.4c.md`)**: verdict unchanged, "not runnable on this model" (evaluable 0/7 default, 0/7 K0a; rule needs 5); K0a stays eligible; this does not show its Laplace approximation is adequate. All 28 MCMC runs and 14 grids completed (7 h 50 min on the Mac, at most 2 chains). Descriptive: K0a's reported coefficient sds about 25% too narrow (median r 0.75 vs 0.99 default; cause not tested); Part 1 without divergences, Part 2 13/14 runs with divergences (funnel); the grid lower than the scale search on two fits (default drv_L02_a −0.755, K0a drv_L07_b −0.259). Flaw found afterwards: the accepted grid-median reading shifts every median by half a step (0.266 > the 0.25 threshold), so Part 2 could not have passed as written; the verdict rests on evaluability and is not affected. For the step-4 report.
- 2026-12-06 15:09: **C1 2% replay PASS** (W3.4r, `log/hpc_s3.md`): array 24283224, 16/16 COMPLETED, 16 compared, 16 identical (`scripts/s3_replay_compare_84.R`), 2.07 CPU-h allocated (estimate 2.7 central / 16.3 upper). Replay submitted under the name post/s3_C1_84 (the submit script refuses post_84/…). Both monitors cancelled; nothing of this study in the queue.
- 2026-12-06 15:38: **8.4 read (collect 15:38, 780/780, one platform, T = 0, no refusal, md5 unchanged; `results/step3/dev/analysis_84/all/`): C1 not kept → K0c goes to confirmation.** O-1 pass (24/24 rows). **O-2 fail:** C1 − K0c on G-b −0.012 [−0.076, 0.214] (needs ≥ 0.03 and lower end > −0.01). **O-3 fail, 6 rows:** N-a TB-O core RMSE ratio d1 1.034, d2 1.037; N-b TB-D controls ≤ 14 d d0 1.021, short 60 d d1 1.037, d2 1.031; N-d TB-D controls 1.045 (limit 1.02 each); N-c passes (failed 0 vs 0, code-1 share 0.185 vs 0.324; time 165.5 vs 42.1 s = 3.9×, reported only). Single candidates' G-b (timing a): K0c 0.0722, K1a_wide −0.0408. Beside, deciding nothing: C1 G-c 0.126 [0.023, 0.254] pass, G-a 0.220 [0.155, 0.329] pass, G-b a 0.061 [−0.020, 0.309], b 0.066 [0.034, 0.140]; code-0 only: O-2 and O-3 fail as well, O-1 not evaluable in three ×1.1 cells; G1 > 0 on the 96 TB-O core data sets: C1 7 (7.3%), K0c 4 (4.2%) (W3.3d N5). Next: gate G3b.
- 2026-12-06 15:39: **G3b** (Opus 5.5 xhigh, `briefs/G3b.md`) and, in parallel, **W3.5m** (Sonnet 5.5 medium, `briefs/W3.5m.md`: TB-D2 data sets, frames, confirmation task tables, estimate) started. No fit on a confirmation set before G3b passes. Frames: TB-D2 by the rule of `tbd.tsv`; TB-O held-out 500 × 14 = 7,000 data sets as section 4 says (section 11's "about 4,200 fits, 120 CPU-h" did not count all of them). First estimate from development means: about 900 CPU-h for TB-O and 90 for TB-D2 with K0c's full path, less at threshold 0; no cap applies. K0c runs at threshold 0, its frozen form, if shown identical to the development path read at T = 0.
- 2026-12-06 15:46: **G3b (Opus 5.5 xhigh, `log/G3b.md`): PASS WITH CONDITIONS; all four come before the first confirmation fit.** Records and numbers confirmed with the reviewer's own code (77 + 142 rows, largest difference 5e-15). Conditions: **C-1** Tao confirms the reading of P0-7/P1-8 (blocks all runs); **C-2** count, without any fit, the TB-D2 landscapes usable in each of G-c's 12 tests and in N-b's short-control cell, stop for Tao if any is < 10; **C-3** readings of 8.5 fixed in this log; **C-4** K0c at threshold 0 identical to the development path at T = 0.
  - **M1, checked by the main session: correct.** P0-7's text (adopted 04:03) bars a form that fails N-a–N-d in development "while another form of its place passes them", because it "would spend [the confirmation sets] for nothing". K0a and K1a pass the N criteria, so literally K0c and K1a_wide are barred, and nothing goes to confirmation (K0a and K1a fail 8.3). The code (`s3_choice`) lets only forms that passed 8.3 bar another; written and audited before the results, never put to Tao. The 12:53 entry "P0-7 does not act" holds only under the coded reading. Waiting for Tao.
  - M2: at TB-D's rate the ×1.1 cells of TB-D2 may have < 10 landscapes, which would make G-c impossible to pass. M3 (exploratory): chance that K0c passes N-b's TB-D RMSE rows, N-d on controls and G-c's gain together about 0.23, before M2; false moves 14.8% on TB-D controls, 26.7% at ≤ 14 days (4.2% on the calibration set). n1 (exploratory, T stays frozen): at T = 1, G-c 0.103 [0.017, 0.273], N-b's TB-D RMSE rows and N-d 1.000.
  - **C-3, fixed now, before any confirmation fit:** rulings 1–5, 7 and 11 of 04:28 carry over to the confirmation sets; N-c is read on TB-D2 and on TB-O held-out separately and must hold on both (time reported only). Beside the verdict (m2): share moved, mean and upper tail of the ratios.
- 2026-12-06 16:12: **W3.5m, first part (Sonnet 5.5, `log/W3.5m.md`), stopped as told:** TB-D2 made on the Mac (15 landscapes drv2_L01–L15, seeds 105001–105015, 744 data sets; the same script with TB-D ids reproduces 60/60 stored TB-D data sets, SHA-256 equal). Frame `results/step3/confirm/frame/tbd2.tsv`: 596 data sets (299 driver, 297 control); the same rule on TB-D gives `tbd.tsv` (612). **C-2 FAILS: timing b ×1.1 has 8 landscapes in P-A and in P-B (< 10)**, a ×1.1 exactly 10, every other test 12–15; N-b's short controls 99 data sets in 15 landscapes. G-c is therefore not evaluable on TB-D2 for any form, whatever its fits: ill-posed, section 13, stop for Tao. No fit on a confirmation set; nothing submitted. Not done: TB-O held-out frame, threshold-0 identity, task tables, scripts, estimate, replay selection. Correction: the development means used for the estimate (371/373 s) are already K0c's time at T = 0, so about 990 CPU-h is the central estimate at threshold 0, not an upper value.
- 2026-12-06 16:20: **Tao: "a"** (16:20): P0-7 read literally; no configuration goes to confirmation; the report is written now. TB-D2 stays made and counted but never fitted; the TB-O held-out half is not used. W3.5m's remaining items are dropped. **W4.1** (Opus 5.5 high, `briefs/W4.1.md`) started: `report/REPORT_final.md`. Then W4.2 (Fable 5.2 high, every number), gate G3 (Opus 5.5 xhigh), stop for Tao.
- 2026-12-06 16:31: **W4.1 done** (Opus 5.5 high, `log/W4.1.md`): `report/REPORT_final.md` (362 lines, md5 55b7837a…; the Write was refused, the main session saved the returned text unchanged), 27 tables in `report/tables_final/`, 8 figures in `report/figures_final/`. W4.1 notes: development CPU-hours 475.1 by the sacct tables (logs 475.2, a sum of rounded values). **W4.2** (Fable 5.2 high, `briefs/W4.2.md`) started.
- 2026-12-06 16:47: **W4.2 done** (Fable 5.2 high, `log/check_report_final.md`): FIXES NEEDED, minor only (0 blocker, 0 major, 9 minor, 6 notes); no verdict, table cell or bold mark wrong; 865 table numbers by program, 553 by hand, `w41_numbers.R` rerun byte-identical. The main session applied K1–K9, N1, N2 and N5 (15 lines and one caption; before-copies, script and diff in `log/W4.2_fixes/`; report md5 now 0bc50cf080c68a8452d020d00e44ebd9). **G3** (Opus 5.5 xhigh, `briefs/G3.md`) started; it also checks the applied changes.
- 2026-12-06 16:52: **G3 (Opus 5.5 xhigh, `log/G3.md`): PASS WITH FIXES**, no blocker; conclusion right, every recomputed number agrees; no confirmation fit, no real data, package and benchmark unchanged (local evidence). F1–F9 concern what the report left out or put too far back (the P0-7 ruling came after the results and on the main session's recommendation; K0c's median gain is 0 in 6 of 12 tests; size of the error where K0c moves; what no oracle explains). Applied by the main session (`log/G3_fixes/`, report md5 d2f93d19d50b9f5e7ed7259e06d05cef); by G3 no new gate is needed. **The study is complete. Stop for Tao.** HPC use of the study, allocated: step 1 517.7, step-3 development 475.1, its replay 11.2, C1 121.2, its replay 2.1 = 1,127.3 CPU-h (builds and identity checks not counted).
