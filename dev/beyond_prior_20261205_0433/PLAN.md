# Beyond the landscape prior: attribution, real-data checks and candidates. Plan

Draft 1, written 2026-12-05 by the main session (Fable 5.2). **It waits for Tao's confirmation;
nothing in it has been run.** The evidence behind it is in `SURVEY.md` of this folder; the pilot
scripts and tables are in `pilot/`.

## 1. Tao's request, restated

> Assume the prior has been changed and the problem is not perfectly solved. Research where KARST's
> predictions are most likely to improve, and make a plan, written into the dev folder. Consider the
> real process of karyotype evolution, how the data are sampled, the distribution of real data, which
> mathematical forms can explain them, and how to draw as much information from the data as possible.

What this plan delivers:

1. a measured answer to "where is the accuracy lost", place by place, on data with known truth;
2. a check that the same signs exist in real data;
3. for each place that matters, at most one candidate change, developed and confirmed under criteria
   fixed in advance;
4. a statement of what two time points cannot identify, and how KARST should report it.

It does not change the package. A package change needs its own plan and approval afterwards.

## 2. Rules (all in force)

- **Patch form.** Everything lives in this folder. Nothing in `R/`, `src/`, `benchmark/`,
  `validation/`, `doc/` or another study's folder is edited. Model changes are patch files on an
  exported copy of karst db9893c, built into this study's own libraries.
- **Design premise.** Two sparse time points are the first-class case. No candidate may trade their
  accuracy for a gain elsewhere.
- **Fixed:** β = 5e-5 in every fit; no estimate of β or of a noise term from the counts. The input
  karyotypes are taken as correct. GRF backgrounds only.
- **Not proposed:** the directions of `SURVEY.md`, section 6.
- **Criteria before results.** Every threshold is written before the fits it judges and is not changed
  afterwards. "Not evaluable" counts as not passed. Anything looked at beyond the plan is labelled
  exploratory.
- **Data.**
  - Simulated data sets are made on the Mac (the simulator's draws differ between platforms); the HPC
    only fits.
  - Patient data are read in place, never copied into the repository, and reported only in aggregate.
  - Each test set is used for one purpose: development or confirmation.
- **HPC.**
  - Tao approves each submission after a resource report.
  - `--qos=xxlarge` on the command line; `--time` at most 12:00:00; one fit per task; no throttle.
  - An add-hours monitor in qos small with every array.
  - NODE_FAIL is never resubmitted; memory tiers 8G → 16G → … → 1000G.
  - Results go to `/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433/`.
  - Maintenance: 2026-12-09 06:00 to 2026-12-11 18:00 (decision D6).
- **Local.** At most 2 heavy R processes at a time.
- **Git.** Nothing is committed. No Claude attribution anywhere.
- **Language.** Files, figures and code comments in English; "time point", never "sample".

## 3. Questions

| Id | Question | Step |
|---|---|---|
| Q1 | On data with known truth, how much of the loss in recovering fitness differences comes from each place: the initial state (P1), the passage from majors to neighbours (P2), observed karyotypes outside the domain (P3), the form of a chromosome's effect (P4), the level of the division rate (P5), and the dosage prior? Alone and together? | 1 |
| Q2 | Do fits of real data show the signs of P1: more initial cells than counted for rising karyotypes, long histories? Where a third time point exists, which assumption about the start predicts rising karyotypes best? | 2 |
| Q3 | For each place that matters: is there a form that gains on rising karyotypes and loses nothing on stationary, neutral, short-interval and sparse data? | 3 |
| Q4 | For a karyotype unseen at the first time point, what range of fitness is compatible with the counts, and how should KARST report it? | 3 (K1d) |

## 4. Test sets

| Id | Data | Truth | Role |
|---|---|---|---|
| TB-D | Driver landscapes `drv_L01`–`L15` of `../driver_landscape_20261204_1610/` (seeds 93001–93015): 719 driver and 695 control data sets, both timings; default and "driver known" fits exist | yes | Development |
| TB-D2 | 15 new driver landscapes, seeds 95001–95015 (to be checked against the seed register, handoff section 11), made with the driver study's audited generator; arms A0–A3 | yes | Confirmation, used once |
| TB-O | Own benchmark (benchmark_rc, own round): 8 core and 6 stress scenarios (`short_30d`, `short_60d`, `shift` ×2, `turned` ×2). Development landscapes for choices; the held-out half for confirmation | yes | Development / confirmation (the held-out half has served as a no-loss check before; labelled as reused) |
| TB-M | Paper ABM with the missegregation rate raised ×1 to ×16, fitted at 5e-5 | yes | Report only: does a candidate reduce the harm of too low a β? |
| RD-S | Salehi lines; series with three or more time points | no | Step 2, descriptive. Development lines for anything chosen. All lines have been read by earlier studies; labelled |
| RD-P | Patient data with two time points (GBM, HNSC, ovarian, melanoma) | no | Step 2, descriptive, aggregate only |
| — | Kester | no | Stays sealed (decision D4) |

The frame of every set (which data sets, how many per cell) is fixed in a table before any fit of this
study.

## 5. Step 0: audit of the pilot, inputs from the driver study

No HPC.

- **W0.1.** Another model recomputes the pilot tables T1–T4 and the control table from the fits,
  without reading the pilot code first, and reports every difference.
- **W0.2.** When the driver study's step 1 passes its gate G1, its formal tables (M1 to M5) replace
  the preliminary ones. If a number of `SURVEY.md` changes, the survey is rewritten as
  `SURVEY_Ver2.md`.
- **W0.3.** Checks: the seeds 95001–95015 are free; the TB-O frame can be built from the round's
  manifest; the existing fits needed in step 2 are readable.
- **Gate G0.** The pilot reproduces; the test sets exist. If the pilot's main finding (section 4.3
  and 4.4 of the survey) does not reproduce, stop and report.

## 6. Step 1: attribution on simulated data

**Idea.** Change one assumption at a time to its true value or to an alternative, refit, and measure
what is gained on driver data and what is lost on stationary data. The "oracle" variants use the
truth; they are upper bounds, not candidates.

**Data.** TB-D: the primary driver data sets (arms A1–A3; T15, T50, T85 at the main depth; T50
sparse) and their controls. TB-O: the development landscapes, all 14 scenarios, for the variants
that need no truth about a driver.

**Variants.** Each is run on top of the default fit, and on top of "driver known" where it applies.

| Id | Place | Variant | How |
|---|---|---|---|
| A0, A1 | — | Default; driver known | Stored fits of the driver study, reused |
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

Every patch keeps the original behaviour when its option is unset. This is checked as in the driver
study: identical fits on 10 data sets (gate I1).

**Measures.**

- Rate difference between favoured and reference majors over the truth on the same majors
  ("major-level recovery").
- M1 of the driver study, and its driver part by the kind of pair (survey, section 4.2).
- "Inflation": log((expected + 0.5) / (counted + 0.5)) at the first time point, for majors that rise
  from at most 2 cells.
- The benchmark's scores at distance 0, 1, 2 on controls and on TB-O: RMSE relative to predicting
  zero, Spearman, sign accuracy of one-step pairs, coverage.
- Convergence codes, failures, time.

**Statistics.** Per landscape first, then the median over landscapes with a bootstrap over landscapes
(10,000 draws, fixed seed); differences are paired within the draw. At least 10 landscapes per cell,
otherwise "not enough data".

**Output.** One attribution table: for each variant, the gain against A0 and against A1 on the driver
data, and the change on stationary data, each with its interval.

**Rule for step 3 (fixed now).** A place gets a candidate only if both hold on TB-D:

1. its oracle or best variant raises the median major-level recovery, or the median driver part of M1
   over all pairs, by at least 0.10, with the interval of the paired difference above 0;
2. the place is not explained away by a variant of another place (read from X1–X3).

A place that fails is closed, with the table as its record.

## 7. Step 2: checks on real data

No truth, so nothing is chosen here. Each check asks whether the mechanism seen in simulation is
present.

| Id | Check | Data | Output |
|---|---|---|---|
| R1 | Inflation and history in fits of real data | RD-S two-time-point windows; RD-P. Refitted with the study's base build (the same karst as the simulations) | The distribution of the inflation statistic and of history / interval, beside the simulated values of step 1 for timing (a), timing (b) and the controls |
| R2 | The spectrum at the first time point | RD-S, RD-P | Singletons, doubletons and the Good–Turing estimate of the mass below detection, per line or cancer type |
| R3a | Forward check with a third time point | RD-S triples (t_k, t_k+1, t_k+2), development lines | For karyotypes unseen at t_k and with 3 or more cells at t_k+1: fit (t_k, t_k+1) under variants A0, B1, B3, B4, B5; predict their frequency at t_k+2 with the deterministic engine; the log error by variant |
| R3b | Where were the risers before? | The same triples | For karyotypes unseen at t_k and seen at both later time points: the growth measured between t_k+1 and t_k+2, extrapolated back to t_k. The distribution of this implied abundance relative to one cell at t_k says whether risers were just below detection or far below |

R3b gives the one empirical handle on the constant that the pilot found decisive. It assumes a constant
growth rate over two intervals; the report states this limit.

## 8. Step 3: candidates

Only for places that pass the rule of step 1. Each candidate needs a design note with its exact
mathematical form and thresholds (W3.1), a gate review of that note (G3a), an implementation as a
patch with an independent audit, and the "unset = identical" check.

| Id | Place | Candidate forms, simplest first | Notes |
|---|---|---|---|
| K1a | P1 | A pooled level for majors seen only later: ζ ~ N(μ, τ²) with one μ per fit as a latent variable, in place of the centring on the later frequency | Uses no count twice |
| K1b | P1 | Bounded influence of the balance prior: a convex loss with linear tails (log-cosh) on the balance residual, with the present curvature at zero; one bend constant, fixed on development data | A state far from balance stops pulling the fit; states near balance act as now. Convex, so safer under Laplace than a Student-t (survey, section 3.4) |
| K1c | P1 | The history averaged, not chosen: predictions weighted over the candidate histories by exp(−objective) | Every fit already computes the profile |
| K1d | P1, Q4 | An output, not a change of the estimate: for each major unseen at the first time point, its fitness if it started at the detection bound and if it arose during the interval | States what the counts cannot decide |
| K2 | P2 | From step 1 (F1) and the dosage-prior candidates of the driver study's step 2 (decision D3) | |
| K3 | P3 | Rule R1 as a prediction option; a fit-side form only if E1 gains without loss | R1 already passed its main criterion in two simulation families |
| K4 | P4 | Gain and loss slopes about the modal copy number (C2) | The same number of coefficients as now |
| K5 | P5 | No model change: report the range of predictions over a factor of 2 in the division rate | The level is not identified |

**Development.** On TB-D and the TB-O development landscapes. At most one form per place goes to
confirmation, chosen by criterion G-a below; ties go to the simpler form.

**Confirmation.** Once, on TB-D2 and the TB-O held-out half.

**Criteria (fixed now; a design note may tighten them, not loosen them).**

| Id | Criterion | Set |
|---|---|---|
| G-a | Major-level recovery in timing (a), ×1.3 and ×2 together: median over landscapes at least 0.10 above the default, interval of the paired difference above 0 | TB-D2 |
| G-b | Driver part of M1 (pairs with an observed end): paired gain with interval above 0 in timing (a); not below −0.03 in timing (b) | TB-D2 |
| N-a | Core scenarios: RMSE ratio candidate / default at most 1.02 at distance 0, 1 and 2; Spearman at distance 0 not lower by more than 0.01; coverage not lower by more than 0.02 | TB-O held-out |
| N-b | Stationary data at short intervals (controls of TB-D2 with an interval of 14 days or less; `short_30d`, `short_60d`): RMSE ratio at most 1.02; sign accuracy of one-step pairs not lower by more than 0.01 | TB-D2, TB-O held-out |
| N-c | Fit health: no more failed fits; share of convergence code 1 at most 0.05 above the default; median time at most twice | all |

G-a applies to K1 and K2; a candidate for P3 or P4 is judged on G-b in place of G-a. A candidate
passes only if its gain criteria and all of N-a to N-c hold.

**Reported beside the verdict, not changing it:**

- the stress scenarios `shift` and `turned`;
- TB-M;
- alfak on the same data sets, as paired differences in the same panels;
- the real-data checks of step 2 repeated with the candidate (descriptive).

## 9. Step 4: report and stop

- An English report with every number from this study's tables, each landscape beside the pooled
  value, KARST and alfak in the same panel.
- An independent check of every number, then the gate review.
- Then stop. Tao decides what, if anything, goes into a package plan.

## 10. Who does what

The roles follow the driver study (Tao's choices of 2026-12-04), subject to decision D7.

| Package | Work | Model | Effort |
|---|---|---|---|
| Main session | Dispatch, rulings, plan log, talking to Tao | Opus 5.5 | high |
| W0.1 | Recompute the pilot tables | Opus 5.5 | high |
| G0, G1a, G1, G3a, G3 | Gate reviews, from the code and outputs | Opus 5.5 | xhigh |
| W1.1 | Variant patches B4, B7, C1, C2 (R) and F1 (C++), with the identity checks | Fable 5.2 | xhigh |
| W1.2 | Frames, task tables, runner, resource script, HPC scripts (reusing the driver study's) | Sonnet 5.5 | medium |
| W1.3 | Measures, attribution table, unit tests | Opus 5.5 | high |
| W1.4 | Independent audit of W1.1 to W1.3 | Fable 5.2 (for W1.2, W1.3); Opus 5.5 xhigh (for W1.1) | high |
| R1, R2, R3 | Resource reports before each submission | Haiku 5.5 | high |
| W1.5 | HPC runs: sync, build, replay, arrays, monitors, sacct, 2% replay | Sonnet 5.5 | medium |
| W1.6 | Analysis run, tables, figures | Sonnet 5.5 | medium |
| W1.7 | Attribution report | Opus 5.5 | high |
| W1.8 | Check of every number in the report | Fable 5.2 | high |
| W2.1 | Design of the real-data checks R1–R3b, and their analysis | Opus 5.5 | high |
| W2.2 | Their runs | Sonnet 5.5 | medium |
| W3.1 | Design notes of the candidates: forms, thresholds | Fable 5.2 | xhigh |
| W3.2 | Implementation as patches | Opus 5.5 | xhigh |
| W3.3 | Audit of W3.2 | Fable 5.2 | high |
| W3.4, W3.5 | Development and confirmation runs; analysis | Sonnet 5.5 medium (runs); Opus 5.5 high (analysis) | |
| W4.1, W4.2 | Final report; its check | Opus 5.5 high; Fable 5.2 high | |

An audit is never made by the model that wrote the code.

## 11. Resources (provisional; each submission follows its own report)

| Step | Fits | CPU-hours, central | CPU-hours, upper |
|---|---|---|---|
| 1, TB-D | about 600 data sets × about 30 variants = 18,000 | 150 | 1,100 |
| 1, TB-O development | about 280 data sets × 10 variants = 2,800 | 150 | 500 |
| 2 | about 500 windows × 6 variants = 3,000 | 60 | 300 |
| 3, per candidate | about 6,000 (TB-D, TB-D2, TB-O) | 200 | 600 |
| Total with four candidates | about 48,000 | 1,200 | 4,300 |

- The central values use the driver study's measured times (median 39 s for a default fit with six
  histories; the HPC was 0.83 times as fast as the Mac; 3,985 fits ended within 20 minutes).
- TB-O fits are larger (longer intervals); their time is measured in a pilot before the report.
- **Ask line:** Tao is told the numbers before each submission, and asked again if the running total
  would pass 3,000 CPU-hours.

## 12. Stop rules

Stop, report, wait:

- the pilot does not reproduce (G0);
- an identity check of a patch fails;
- more than 5% of the tasks of an array fail;
- no place passes the rule of step 1 (the question closes with the attribution table);
- a criterion turns out to be ill-posed;
- the CPU total would pass the ask line.

## 13. Decisions for Tao

| Id | Decision | Options | Recommended |
|---|---|---|---|
| D1 | Scope of the attribution | (a) all places P1–P5 and the dosage prior; (b) P1 only | (a): the places interact, and one table is cheaper than five studies |
| D2 | When to start | (a) step 0 now, step 1 code after the driver study's G1; (b) everything after G1 | (a) |
| D3 | The driver study's step 2 (changing the dosage prior) | (a) fold its candidates into this study's step 3, so that prior and initial state are judged together; (b) keep it a separate study | (a): the pilot shows the two interact (survey, section 4.4) |
| D4 | Kester | (a) stays sealed; (b) released as the final external test of a candidate that passed | (a) for now; ask again only if a candidate passes confirmation |
| D5 | Salehi | (a) used as described: descriptive, development lines for anything chosen, labelled as read before; (b) not used | (a) |
| D6 | HPC and the maintenance of 12-09 06:00 to 12-11 18:00 | (a) step-1 arrays after 12-11 18:00; (b) before it, with the 3-day monitor cancelled when its array ends, as on 12-05, if the code and audits are ready before 12-06 06:00 | (a): the code and audits need more than one day |
| D7 | Roles | (a) as in section 10; (b) other models or efforts | (a) |
| D8 | Confirmation data | (a) 15 new driver landscapes (seeds 95001–95015) plus the own held-out half as a reused no-loss check; (b) also new own-benchmark landscapes for the no-loss check | (a); (b) if Tao wants the no-loss check on untouched data (about 400 CPU-hours more) |

## 14. Folder

    beyond_prior_20261205_0433/
      SURVEY.md               the evidence
      PLAN.md                 this file; revisions as PLAN_VerN.md
      literature_check.md     the subagent's literature brief
      pilot/code, pilot/out   pilot scripts and tables (unaudited)
      briefs/, log/           one brief and one log per package (as in the driver study)
      patches/, build/, lib_* variant and candidate builds
      R/, scripts/, hpc/      study code
      results/, report/       tables, figures, reports

## 15. Log

- 2026-12-05 04:05: Tao's request.
- 2026-12-05 04:08–04:41: survey: records, code, pilot analyses and refits, literature check.
  `SURVEY.md`, `literature_check.md` and `pilot/` written.
- 2026-12-05 04:44: `PLAN.md` draft 1 written. Waiting for Tao's confirmation and decisions D1–D8.
