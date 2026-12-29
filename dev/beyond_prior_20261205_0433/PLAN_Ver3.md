# Beyond the landscape prior: attribution and candidates. Plan, version 3

- **Status:** version 2 confirmed by Tao on 2026-12-05 at about 10:25 EST ("Confirmed. Follow the D1–D8 recommendations and incorporate these two points
  into the plan. Write out the full plan."). Version 3 applies Tao's rule of 10:4x that real data are test data only, and
  the amendments of the log entries of 10:36 (inputs); Tao agreed at about 10:50 ("Agreed. Make the recommended changes and prepare a separate plan
  once the audit results are available").
- **Written** by the main session (Opus 5.5). `PLAN.md` (draft 1) and `PLAN_Ver2.md` are kept unchanged.
- **Evidence:** `SURVEY.md` of this folder; the pilot scripts and tables are in `pilot/`.
- **The driver study's step 1** (`../driver_landscape_20261204_1610/report/REPORT_step1.md`) passed its
  gate G1 at 10:09 the same day. Its formal tables are an input here.

## 0. Tao's decisions and what changed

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
2. a check that the same signs exist in real data;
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
  - Tao approves each submission after a resource report.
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
| — | Real data: Salehi, GBM, HNSC, ovarian, melanoma, Kester | no | Not used in this study's development. Only in the final test of section 9, with Tao's approval |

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
| A0, A1 | P0 | Default; driver known (oracle of the chromosome-effect prior) | Stored fits of the driver study, reused |
| B1 | P1 | History = interval | Argument |
| B2 | P1 | History = true age of the population (timing b and controls) | Argument |
| B3 | P1 | Free initial state | Argument |
| B4 | P1 | No later-frequency centring, under balance and under free | Patch (R) |
| B5 | P1 | Never-seen level 1e-4, 1e-5, 1e-6, 1e-7 (free) | Argument |
| B6 | P1 | Balance SD 3 | Argument |
| B7 | P1, oracle | True initial abundances: the prior of every state centred on its true expected count, SD 0.1 | Patch (R) |
| C1 | P4, oracle | A step covariate for the driver chromosome in place of its dosage and curvature | Patch (R) |
| C2 | P4 | Gain slope and loss slope about the modal copy number, for all chromosomes | Patch (R) |
| D1 | P5, oracle | `birth_rate` = the true cell-weighted mean rate of the majors | Argument |
| D2 | P5 | `birth_rate_log_sd` 1 in place of 0.05 | Argument |
| E1 | P3 | Observed karyotypes outside the domain ranked by the trend (rule R1 of `patch/outside_rank`) | Prediction only, no refit |
| F1 | P2 | A separate residual scale for the majors | Patch (C++ template) |
| G1 | all | Counts drawn at 100 times the depth from the true frequencies | New data sets; separates sampling noise from model bias |
| X1–X3 | together | A1 + B7; A1 + B7 + C1; A1 + B7 + C1 + D1 + E1 | What remains after all oracles is P2 or unexplained |

- **Identity check (gate I1).** Every patch keeps the original behaviour when its option is unset:
  identical fits on 10 data sets, as in the driver study.
- **Patches that must work together.** The B, C and F patches must also build and pass I1 together
  with `driver_known.patch`.

**Measures.**

- **Major-level recovery:** the fitted rate difference between favoured and reference majors, over
  the true difference on the same majors.
- **M1** of the driver study, and its driver part by the kind of pair (survey, section 4.2).
- **Inflation:** log((expected + 0.5) / (counted + 0.5)) at the first time point, for majors that
  rise from at most 2 cells.
- **The benchmark's scores** at distances 0, 1 and 2, on controls and on TB-O: RMSE relative to
  predicting zero, Spearman, sign accuracy of one-step pairs, coverage.
- **Fit health:** convergence codes, failures, time.

**Statistics.**
- Per landscape first, then the median over landscapes, with a bootstrap over landscapes (10,000
  draws, fixed seed).
- Differences are paired within the draw.
- At least 10 landscapes per cell, otherwise "not enough data".
- Reports state that interval bounds of a median over 10–15 landscapes depend on the draws (the
  driver study's check, finding F8). No rule of this plan uses a bound to more precision than 0.01.

**Output.** One attribution table. For each variant on A0 and on A1, it gives:
- the gain against A0 on the driver data;
- the gain against A1 on the driver data;
- the change on stationary data.

Each with its interval. It also gives an interaction table: for each P1 variant, its gain on A0 minus
its gain on A1.

**Rule for step 3 (fixed now).** A place gets candidates only if both hold on TB-D:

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
| P0 (K0a–K0c) | initial state default; initial state oracle (B7) | B7 |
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
| W1.1 | Variant patches B4, B7, C1, C2 (R) and F1 (C++), with the identity checks, also together with `driver_known.patch` | Fable 5.2 | xhigh |
| W1.2 | Frames, task tables, runner, resource script, HPC scripts (reusing the driver study's) | Sonnet 5.5 | medium |
| W1.3 | Measures, attribution and interaction tables, unit tests | Opus 5.5 | high |
| W1.4 | Independent audit of W1.1 to W1.3 | Opus 5.5 xhigh for W1.1; Fable 5.2 high for W1.2 and W1.3 | |
| R1, R2, R3 | Resource reports before each submission | Haiku 5.5 | high |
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

## 11. Resources (provisional; each submission follows its own report)

| Step | Fits | CPU-hours, central | CPU-hours, upper |
|---|---|---|---|
| 1, TB-D, crossed (on A0 and A1) | about 600 primary + 600 control data sets × about 15 variants × 2 = 36,000 | 300 | 2,000 |
| 1, TB-O development | 168 data sets × about 11 variants (A0 included) = 1,850 | 100 | 350 |
| 3, development and cross-condition, per form | about 2,700 (TB-D under both settings of the other prior, TB-O development) | 40 | 250 |
| 3, eight forms (K0a–c, K1a–c, two others) | about 21,600 | 320 | 2,000 |
| 3, combinations (at most 4) | about 10,800 | 160 | 1,000 |
| 3, confirmation (TB-D2 about 1,200 data sets × 3 fits; TB-O held-out × 2) | about 4,200 | 120 | 600 |
| TB-D2 data sets | made on the Mac (about 1 h, as in the driver study) | — | — |
| **Total** | **about 76,000** | **about 1,000** | **about 5,950** |

- The central values use the driver study's measured times:
  - median 39 s for a default fit with six histories;
  - the HPC was 0.83 times as fast as the Mac;
  - 3,985 fits ended within 20 minutes of wall time.
- TB-O fits are larger (longer intervals); their time is measured in a pilot before the report.
- The upper values assume the slowest fits of the driver study for every task.
- **Ask line.** Tao is told the numbers before each submission. Tao is asked again if the running total
  would pass 3,000 CPU-hours.

## 12. Order and timing

| Stage | What | When |
|---|---|---|
| Step 0 | W0.1–W0.3, G0 (local) | Now; about one day |
| Step 1 code | W1.1–W1.4, G1a (local) | After G0; before the maintenance |
| Step 1 arrays | W1.5 | After 2026-12-11 18:00 (D6) |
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
- a criterion turns out to be ill-posed;
- the CPU total would pass the ask line.

## 14. Folder

    beyond_prior_20261205_0433/
      SURVEY.md               the evidence
      PLAN.md                 draft 1 (kept)
      PLAN_Ver2.md            version 2 (kept)
      PLAN_Ver3.md            this plan; later revisions as PLAN_VerN.md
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
