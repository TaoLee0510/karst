# KARST-next: prior, starting abundance, mixed landscapes, isolated real data, trajectory forecasts. Plan, version 4

Study folder: `dev/karst_next_20261205_1433/` (untracked, as all of `dev/`).
Draft 1 was written 2026-12-05 and confirmed by Tao the same day; it is kept unchanged as `PLAN.md`
(sha256 `9944fd9c…`, 820 lines, with its log).

**Status of version 4: in force since 2026-12-07 18:3x.**
- Tao confirmed version 3 ("Confirmed. Start", 2026-12-07 about 17:15).
- Before anything started, the main session reported its own forbidden reads of that afternoon
  (`log/VIOLATIONS.md`, rows of 2026-12-07). Tao chose a review by a reviewer who had not seen the
  content ("B").
- The review (`log/REVIEW_V3.md`, Opus 5.5 high) released version 3 after corrections C1 to C14.
- **Version 4 is version 3 with those corrections and with what follows from them** (section 20, last
  row). Nothing else changed.
- Steps S1, S3 and the note of S6 start now. S5a waits for Tao's written instruction (section 14.2,
  P8).

Version 3 (`PLAN_Ver3.md`, sha256 `38eb5d79…`) and version 2 (`PLAN_Ver2.md`, `6e677a09…`) are kept
unchanged. Version 3 differs from version 2 only in the effort of the Fable 5.2 steps (section 11.1,
point 9).

What versions 2 to 4 do:
- it folds the starting-abundance work into this study as **package S** (section 17), so that the
  start and the prior are developed, combined and confirmed together;
- it records what is done and what comes next (section 18), and where each step runs (section 19);
- it brings the text up to the decisions taken since draft 1 (rates, start days, sizes, the HPC
  folders), and lists what still waits for Tao (section 14).

How to read it:
- Sections 0–16 keep draft 1's numbers, because `design/DESIGN.md` 16 cites them. Sections 17–20 are
  new.
- A line that differs from draft 1 is marked **(v2)**; one that version 3 changed is marked
  **(v3)**, one that version 4 changed **(v4)**. Section 20 lists every change.
- Once Tao confirms it, this file is the plan in force. Where a brief says `PLAN.md`, read this file.

## 0. Tao's instructions so far

| When (2026-12-05) | Instruction | Where it is in this plan |
|---|---|---|
| about 14:20 | Six goals (section 1), after reading the sessions "Karst multimodal dev", "Karst dosage dev" and "KARST next verification plan" | sections 1, 5–10 |
| after 14:33 | "Write PLAN.md first. Assign a model and a reasoning effort to every step. No CPU-hour limit or similar on the HPC. Then wait for my confirmation." | section 11 (who does what), section 12 (HPC), status line above |

The decisions D1–D10 of section 14 are confirmed as recommended (Tao, 2026-12-05, after 14:51: the
plan confirmed, D2 explicitly as recommended).

**(v2)** Later instructions are in the log (section 16). Those that shape this version:

| When | Instruction | Where it is in this plan |
|---|---|---|
| 2026-12-06 14:3x | Literature-rate pilot (option b), rates lit1–lit4 | sections 7.3, 12; `design/DESIGN.md` 4 |
| 2026-12-06 20:12 | "Choose 1 as recommended": all four literature rates, one per base landscape; 5e-5 as a control on 23 conditions; start days 30 and 60; 3,560 populations. An exception to pilot outcome C, adopted after seeing the tables | sections 7.3, 12, 18 |
| 2026-12-06 22:01 | The original ABM-alfak lit4 tasks keep running, for the identity comparison only | section 18 |
| 2026-12-07 ~13:05 | The HPC holds new jobs; wait until the maintenance ends (2026-12-11 18:00) | sections 12, 18, 19 |
| 2026-12-07 ~16:25 | The back-projection idea for karyotypes unseen at the first time point; "Prepare a plan" | sections 1 (goal 7), 17 |
| 2026-12-07 ~16:50 | "Integrate your recommendations": the idea becomes part of this study. Read as accepting the four recommendations put to Tao: integrate; flag rule by detection probability with the 50% ratio shown beside; biased sampling as clone-level capture weights at three strengths plus one clone missed; four configurations at confirmation. Write the full plan first; run no job | sections 4, 9.3, 9.4, 11, 17–19 |
| 2026-12-07 ~17:00 | "Fable may use xhigh. Update the plan and wait for my confirmation": Fable 5.2 may run at xhigh. Update the plan and wait for confirmation | section 11.1 (point 9), 11.2, 14 |
| 2026-12-07 ~17:15 | "Confirmed. Start": version 3 confirmed; start | section 18.3 |
| 2026-12-07 ~18:10 | "B": before anything starts, a reviewer who has not seen the forbidden content reviews the plan files | status above; section 16; `log/REVIEW_V3.md` |

## 1. Tao's request, restated

1. **Prior.** KARST's prior only says "nearly neutral". Find out whether a prior form exists in which
   most one-step neighbours are close to their parent's fitness, a few one-step changes are large
   (driver events), and the large ones are not flattened.
2. **Simulated landscapes.** A GRF landscape now has one wavelength, so its ruggedness is the same
   everywhere. Build GRF-based random mixtures: rugged in some places and smooth in others, with two,
   three, four or more wavelengths, and with peaks of different heights. The single-wavelength
   landscapes stay as controls.
3. **Extension.** Carry goal 2 over to the GRF-derived and the non-GRF landscape families designed in
   the session "KARST next verification plan".
4. **Real data.** Start again, so that KARST from its design onward only guesses what real data look
   like. Development may see only a highly summarised sheet: the usual interval between two time
   points, the cells per time point by technology, and an assumed karyotype distribution. Only Salehi
   may actually be looked at, because it is published, and only as a source of the karyotype
   distribution at a time point and of the sampling depth. It is never training data. All training
   data come from the simulations of goals 2 and 3, which have a known truth. Every other real data
   set is kept for later validation.
5. **Literature survey.** Collect public data with several time points from the same patient,
   organoid, cell line or PDX, with potential for single-cell karyotypes. They supply what goal 4
   needs and are candidates for the later validation.
6. **Trajectory forecasts.** Goal 1 may not be enough: changing the prior alone may not fix the
   accuracy and direction of fitness estimates or the forecasts. Starting from KARST 1.1.4 rc, improve
   the cases where KARST forecasts karyotype trajectories worse than alfak.
7. **(v2) Starting abundance (Tao, 2026-12-07).** With two time points, a karyotype with no cell at the
   first time point has an unknown start, and its fitness estimate depends on that start.
   - Project back from its frequency at the second time point over the known interval, using
     outside bounds on the missegregation rate and on the number of divisions (literature). This
     gives a range for its frequency at the first time point.
   - A range above what the first sample should have detected points to a sampling problem, for
     example uneven sampling from spatial structure. A low range is accepted as a rare start.
   - The range is extra information for the fit of two-time-point data.
   - Do it inside this study, with the prior, in one go.

## 2. Facts this plan rests on

- **The current prior** (`src/sparse_joint_model.h`, lines 71–81; `R/sparse-joint.R`, lines 163–173).
  - Log birth rate of a karyotype = trend + residual.
  - The trend has, per chromosome, a dosage and a curvature coefficient, plus a shell term. All 22
    dosage coefficients share one scale, and all curvature coefficients share one scale.
  - The residuals are independent and normal with one shared scale.
  - Each log scale has the prior N(log 0.01, 1.5²), and the scales are boxed to [1e-4, 0.5].
  - Two consequences: a large effect is shrunk; and a neighbour without counts is centred on the
    trend, not on its parent. "A neighbour resembles its parent" is therefore not in the model.
- **Driver-landscape study** (`dev/driver_landscape_20261204_1610/report/REPORT_step1.md`).
  - At a one-step effect of ×2 (timing b, main depth) the default fit recovers a median 0.581 of the
    driver's step, and 0.876 when told which chromosome is the driver.
  - In 9 of 12 tests recovery stays below 0.70 even with the driver known.
  - The verdict "propose step 2" rests on one test and disappears on converged fits only.
- **"Beyond the prior" study** (`dev/beyond_prior_20261205_0433/PLAN_Ver4.md`), finished 2026-12-06
  (v2; `report/REPORT_final.md`; its outcome is in the v2 bullets at the end of this section).
  Simulations only. It attributes the loss to six places: the chromosome-effect
  prior (P0), the initial state (P1), majors to neighbours (P2), observed karyotypes outside the
  domain (P3), the form of a chromosome's effect (P4), the level of the division rate (P5). Its P0
  candidates are a Student-t prior, one scale per chromosome, and screening.
- **Multi-mode check** (`dev/multimode_20261204_1520/report/REPORT.md`). 16.8% of the paper ABM's
  stored modes are flat; distinct second peaks appear in 3 of 140 random fits. KARST's Laplace
  approximation uses one peak, so a heavy-tailed prior has to be checked for extra peaks.
- **Landscape families that exist** (`benchmark/benchmark_rc/PLAN_E.md`;
  `benchmark/benchmark_rc/Code/review/sim/landscape/landscape.h`, shared by ABM-alfak and ABM-Karst):
  - 0 G GRF, 1 A additive optimum, 2 E pairwise epistasis, 3 D dosage balance, 4 N flat;
  - 5 P competing peaks, 6 T three-way epistasis;
  - 7 K multistate NK, 8 S limiting subunit (the two non-GRF families).
  - Every landscape has a single ruggedness. One-step SD of the native GRF (median over landscapes, 44
    steps from the diploid founder): 0.1882, 0.1074, 0.0560, 0.0274 at wavelengths 0.2, 0.4, 0.8, 1.6.
- **Real-data provenance** (`dev/realdata_provenance_20261205/REPORT.md`, `INVENTORY.md`). Of 44
  defaults none was tuned on real data; 2 are open and are being tested on simulations in the
  "beyond the prior" study. Every real data set we hold has been seen before. An unseen test needs
  new data.
- **Where KARST trails alfak** (**(v4)** a comparison report under `doc/report/`, which lies outside
  the allowed roots: a developer does not open it). These are real-data findings and are listed only to say what goal 6 refers to; section 3 makes
  them inadmissible as evidence for any choice.
  - Paper Fig. 2d on Salehi (rank correlation between the forecast and the observed distance moved):
    0.28 against 0.69 with all time points, 0.22 against 0.45 with two time points.
  - KARST's forecast steps are too small.
- **The same deficit in simulation** (same guide, E3; paper ABM with the missegregation rate raised).
  With the fit's rate fixed at 5e-5, KARST falls behind alfak on the Fig. 2d measure when the true
  rate is 2e-4 or higher; with the true rate it is level or ahead. This is admissible.

**(v2) Facts added on 2026-12-07.**

- **Outcome of the "beyond the prior" study** (`dev/beyond_prior_20261205_0433/report/REPORT_final.md`,
  simulations, development data only; nothing was confirmed and the KARST default is unchanged).
  - Accuracy is lost at the chromosome-effect prior (P0) and at the initial state (P1). The other
    four places were closed.
  - **Ceilings.** True initial state: recovery of the fitness difference among majors +0.322 when
    selection changes at the first time point (timing a), +0.137 when it acts from the founder
    (timing b). Driver known: +0.108 in the recovered driver step (a), +0.182 in its driver part (b).
    With every oracle on, the driver part is still only 0.762 (a) and 0.774 (b); the rest is
    unexplained.
  - **P0 forms.** K0c (screening) gains 0.119 in its deciding test and a median of 0 in 6 of 12
    tests; it moves a chromosome in 26.7% of driver-free data sets with an interval of at most 14
    days and fails the short-interval no-loss criterion. K0a (Student-t) passes every no-loss
    criterion and gains 0.091, below the 0.10 asked for.
  - **P1 forms.** K1a_wide (one fitted starting level for all karyotypes first seen at the second
    time point) gains 0.179 and raises the error by 2.3 to 2.4% on ordinary stationary data and by 3.1 to 3.7%
    on 60-day data, over the 2%
    limit. K1d (a fitness range from two assumed starts) is too wide and fails its order check
    (0.948 against 0.99).
  - Its sets TB-D2 and the held-out half of TB-O were never fitted.
- **How the default sets the start** (**(v4)** `R/sparse-joint.R` lines 175-196,
  `sparse_joint_initial_prior_matrix`; `src/sparse_joint_model.h` lines 87-130; default
  `initial_state = "balance"`).
  - A major seen at the first time point: centred on its count, SD 10 on the log scale (almost free).
  - A major seen only later: centred on its **later frequency**, scaled to the first depth (SD 3,
    `initial_frequency`).
  - Every other state of the domain (all are one-step neighbours of a major), seen or not: the balance
    prior (production by missegregation from the majors against removal by selection, over a history
    chosen among candidates), in place of the two priors above.
- **How alfak sets the start** (**(v4)** not verifiable inside the allowed roots: read in another
  repository on Tao's question, `log/VIOLATIONS.md` 2026-12-07 16:17; software only; no choice of this
  plan rests on it. alfakR f93b2d2 functions `get_frequent_karyotypes`,
  `optimize_initial_frequencies`, `joint_optimize`, `find_birth_times`).
  - `minobs` asks for 20 cells summed over all time points, not at the first one.
  - For those karyotypes the start and the fitness are found together by maximum likelihood,
    without a prior. With no cell at the first time point the likelihood has no lower end for the
    start; the result rests on a constant of 1e-6 in the code.
  - Neighbours get no start of their own: the parent's curve is traced back to one cell.
- **Exploratory looks of 2026-12-07** (simulations; they decide nothing).
  - Default error by interval on the 305 driver-free TB-D data sets, relative to predicting no
    differences, one step from the observed karyotypes: 1.09 (up to 7 days), 1.56 (7–14), 1.12
    (14–30), 0.69 (30–60), 0.53 (60–90) (`log/interval_look/`).
  - The 1,576 majors unseen at the first time point in TB-D (`k1d_rows.tsv` of that study): the true
    expected count at the first time point is 0 for 33%, has a median of 0.04 and is below 3.1 for
    99%. **(v4)** The default centres these majors on their later count scaled to the first depth:
    medians of 7 to 14 cells at the second time point, times 500/700 at the main depth, about 5 to 10
    cells (`log/REVIEW_V3.md` 1.4).
  - alfak's own routines on a two-karyotype example (**(v4)** installed alfakR 0.0.1.0, run outside the
    allowed roots and not verifiable inside them; made-up counts at the depths 500 and 700 and the 30
    days of TB-O `short_500_700_30d`): with 100 of 700
    cells after 30 days, the fitted advantage is 0.15 per day when 1 of 500 cells was seen at
    first and 0.40 when none was.
- **This study's rates** (`design/DESIGN.md` 4). The main populations use four literature rates per
  chromosome copy per division: lit1 0.00011, lit2 0.00049, lit3 0.0022, lit4 0.01. 5e-5 (r1) is a
  control.

## 3. Rules (all in force)

- **Patch form.**
  - Everything lives in this folder.
  - Nothing in `R/`, `src/`, `benchmark/`, `validation/`, `doc/` or another study's folder is edited.
  - Model changes are patch files on an exported copy of karst db9893c (1.1.4 rc), built into this
    study's own libraries.
  - Code taken from another study is copied with its hash recorded; the original is not touched.
- **Design premise.** Two sparse time points are the first-class case. No candidate may trade their
  accuracy for a gain elsewhere.
- **Real data (Tao, 2026-12-05).**
  - Development reads no real data. It reads this study's simulations, the cards of package A and B,
    code, and the literature.
  - Only the data steward (section 5) reads Salehi, and only for the whitelisted statistics.
  - **Evidence rule.** A choice may rest only on simulations, cards, mathematics or the literature.
    A finding from real data in an earlier report, plan, handoff or memory file is not admissible. The
    gate reviews check this for every choice.
  - Real data return only in package F, on a frozen configuration, with Tao's approval.
- **Still fixed.**
  - No estimate of β or of a noise term from the counts. β is 5e-5 unless an external value is given.
  - **(v2)** Package S gives the fit outside bounds on the rate, on the divisions and on growth,
    taken from the literature through the cards. That is an external value, not an estimate from the
    counts. Its second form changes how one zero count is read when those bounds contradict it; S9's
    note has to show that this is not a noise term fitted to the counts, and Tao sees it at G-C.
  - **(v2)** The β that the fits and forecasts use on the literature-rate populations is open
    (section 14, P1).
  - The input karyotypes are taken as correct.
  - No RMF landscapes. No cohort fits.
- **Criteria before results.**
  - Every threshold is written before the fits it judges and is not loosened afterwards.
  - "Not evaluable" counts as not passed.
  - Anything looked at beyond the plan is labelled exploratory.
- **Each simulated set has one purpose:** development or sealed confirmation. A sealed set is fitted
  only at confirmation.
- **Seeds.** Every random step is seeded from SHA-256 of an identity key that holds no path. New
  landscape seeds use a new base (proposed 160001 upward) and are checked against the existing seed
  ranges before any draw (`dev/beyond_prior_20261205_0433/w03/seed_check.R`, copied).
- **Platform of record: the HPC image** (D10). Populations and data sets are made on the HPC only,
  because the simulators' draws differ between platforms and the Mac has little free disk (about
  51 GB on 2026-12-05; **(v2)** about 12 GB on 2026-12-07). The Mac
  runs code tests, truth-only checks on small samples, and pilots.
- **Local.** At most 2 heavy R processes at a time. A running Rscript's files are never edited.
- **Git.** Nothing is committed. No Claude attribution anywhere.
- **Language.** Files, figures and code comments in English. "Time point", never "sample", for a
  column of the input.
- **Reports.** Every number comes from this study's tables and current code. Each landscape is shown
  beside the pooled value. KARST and alfak share a panel. Figures as PDF and PNG.
- **HPC:** section 12.

**Not proposed here** (closed earlier, or belonging to another study):
- estimating β from the counts, a drift term, a caller-specific observation model;
- **(v2)** the initial state is no longer left out: it is package S (section 17). Whether the
  chromosome-effect prior (level L2) is developed here is open (section 14, P2); draft 1 left both to
  the "beyond the prior" study, which ended without a confirmed form;
- a Laplace mixture over posterior peaks (undecided since the multi-mode check; not part of this plan).

## 4. Structure, order and gates

| Package | Goal | Content |
|---|---|---|
| A | 4 | Data isolation: rules, cards, sealed register, path guard, Salehi time-point summary, provenance ledger |
| B | 5 | Literature survey: data-set table, cards, design ranges |
| C | 2, 3 | Mixed landscapes: definition, generator, qualification, simulated data |
| D | 1 | Prior: ceilings, candidates, confirmation |
| E | 6 | Trajectory forecasts: deficit map, attribution, candidates, confirmation |
| **S (v2)** | 7 | Starting abundance: back-projected range, sampling flag, biased-sampling data, ceiling, candidates, confirmation |
| F | 4, 5 | Final real-data test of the frozen configuration (its own plan; Tao's approval) |

| Stage | Work | Ends with |
|---|---|---|
| 1 | A, B, C (in parallel; C's observation designs wait for B5 and A3); **(v2)** S1–S6, which make no fit | Gate G-A, then **stop and report to Tao**. No fit before it. |
| 2 | D ceilings, E deficit map and attribution, **(v2)** S ceiling (same arrays where possible) | Gate G-B, then **stop**. Tao decides which levels and causes go on. |
| 3 | D, E and **(v2)** S candidates: design notes, patches, checks, development, combination | Gate G-C, then **stop**. Tao releases the sealed set. |
| 4 | Confirmation on the sealed set, once; report | Gate G-D, then **stop**. |
| 5 | F | Only with Tao's approval. |

**Relation to the other studies** (D7; **(v2)** rewritten).
- "Beyond the prior" is finished (section 2). It is not changed by this plan.
- Reused from it, copied with hashes: `driver_known.patch` and the full initial-state oracle (B7b).
- It chose no P0 and no P1 form. Its forms K0a, K0c, K1a_wide and K1d are known starting points for
  the design notes of stage 3, not given configurations.
- Its development sets TB-D and TB-O, with their stored truth, are read by step S5a. Its unused sets
  (TB-D2, the held-out half of TB-O) stay unused; this plan does not spend them.
- benchmark_rc part E continues; its simulator and landscape code are copied, never edited.

## 5. Package A: data isolation (goal 4)

**Two roles.**
- **Data steward.** A subagent whose brief names real-data paths. It writes cards and the Salehi
  summary and nothing else. It takes no part in development.
- **Developer.** Every other subagent and the main session. Their briefs list the allowed roots: this
  folder, its HPC folder, the copied code, the cards.

**A1. Isolation rules** (`isolation/RULES.md`, `cards/SCHEMA.md`).
- The two roles, the allowed and the forbidden reads, and what a brief must say.
- **Card schema.** One card per data source:
  - system (patient, PDX, organoid, cell line) and tissue;
  - technology and copy-number resolution;
  - number of time points;
  - interval between time points, in days, in passages, and in estimated divisions where the paper
    gives a doubling time;
  - cells per time point after quality control;
  - treatment; ploidy or genome doubling as stated in the paper; lineage structure (serial, branching);
  - access (open, controlled), accession, licence;
  - the source of every field: a quote and a link.
- **Sources of a card:** the paper's text, its supplementary tables that describe the experiment, and
  repository metadata. Never a cell-level file.
- **Salehi whitelist** (D2). Statistics within one time point, without chromosome identity:
  - cells;
  - distinct karyotypes;
  - share of the largest clone;
  - share of karyotypes seen once;
  - effective number of karyotypes;
  - the distribution of steps from the modal karyotype;
  - share of cells by ploidy class.
  - Separately, the distribution of intervals between consecutive time points (days and passages).
- **Salehi, not allowed:**
  - any quantity across time points (change, turnover, sweep);
  - any fit;
  - which chromosome is gained or lost;
  - karyotype labels.
- **Form of the Salehi summary.** One row per time point with the line and passage removed and the
  rows shuffled with a fixed seed, so that no row can be paired with its successor. The system type
  (PDX, cell line) is kept.
- **Evidence rule** as in section 3, and the ledger format (A4).

**A2. Sealed register and guard** (`isolation/SEALED.tsv`, `R/kn_guard.R`, `scripts/kn_static_check.sh`).
- The register lists every real-data root on the Mac, on the HPC and on the workstation, taken from
  `dev/realdata_provenance_20261205/INVENTORY.md` and from directory names, with how each set was used
  before.
- The guard has two parts:
  - a static check of the study's code for sealed roots and for reads outside the allowed roots, run
    before every launch;
  - a run-time wrapper around file reads that stops on a sealed root.
- No directory is moved or locked (D3).
- Checks:
  - a read of each sealed root fails;
  - reads of the allowed roots pass;
  - a planted violation is caught by the static check.

**A3. Salehi time-point summary** (steward; `steward/salehi_summary.R`,
`cards/salehi_timepoint_summary.tsv`).
- The script is audited (A5) before it runs.
- Its output holds only the whitelisted columns. A check script refuses any other column, any
  karyotype label, and any line or passage identifier.
- The steward's log names the files read.

**A4. Provenance ledger** (`isolation/LEDGER.tsv`).
- One row for each of the 44 defaults of the provenance audit, with the audit's class, and one row for
  every later choice of this study.
- Columns: the choice, its value, the evidence, the kind of evidence (simulation, card, mathematics,
  literature), where the evidence is.
- "Start again" (D1) means: the code starts from 1.1.4 rc, and by gate G-D every default of class R
  (real data among the evidence) or U (no recorded origin) has either evidence from this study's
  simulations or the entry "kept as inherited, not re-derived".

**A5. Audit of A1–A4.** The auditor reads the rules, the guard's code and tests, the summary script
before it runs and its output after, and the ledger against the audit report.

## 6. Package B: literature survey (goal 5)

**B1. Protocol** (`survey/PROTOCOL.md`).
- **Inclusion:**
  - the same patient, PDX, organoid or cell line;
  - at least 2 time points;
  - public or controlled-access data.
- **Tiers by technology:**
  - tier 1, single-cell DNA copy number (DLP+, ACT, 10x CNV, scKaryo-seq and similar);
  - tier 2, copy number inferred from single-cell RNA or multiome;
  - tier 3, karyotyping of single cells (M-FISH, SKY).
- **Sources:** PubMed, bioRxiv, GEO, SRA, EGA, Zenodo, Synapse, HTAN, and citation tracking.
- **Starting points** (to be verified like every other row):
  - Salehi 2021 and its follow-ups;
  - the DLP+ resource papers;
  - longitudinal single-cell copy-number studies of treated tumours;
  - long-term culture and experimental-evolution studies of organoids and cell lines;
  - the SCOUT bioRxiv paper Noemi pointed to.
- **Extraction sheet:** the card fields, plus whether a processed copy-number matrix exists and
  whether KARST has seen the set (against INVENTORY.md).

**B2. Search and extraction.** Four streams at the same time: patients; PDX; organoids; cell lines.
Each row carries a quote and a link for every field (`survey/raw/<stream>.tsv`). The streams read
papers and metadata only and open no cell-level file.

**B3. Verification.** Another model checks every row and field against its source and marks it
verified, corrected or not found. Rows that cannot be verified are dropped and listed. Duplicates are
merged.

**B4. Cards and table.** `cards/<id>.yml` for each tier-1 and tier-2 set; `survey/DATASETS.md` and
`.tsv`, tiered by use as unseen validation data:
- V1: open, processed copy number, at least 100 cells per time point, unseen;
- V2: needs copy-number calling or controlled access;
- V3: tier 2 or 3, or seen before.

A validator checks every card against the schema.

**B5. Design ranges** (`cards/DESIGN_RANGES.tsv`). From the verified cards and A3:
- intervals;
- cells per time point by technology;
- number of time points;
- the range of the per-time-point statistics;
- external missegregation-rate ranges by system from the literature, each with its source (D6).

**B6. Audit of B5** against the cards and the sources.

## 7. Package C: mixed landscapes (goals 2, 3)

### 7.1 Definition (made exact in C1's note, `landscape/DEFINITION.md`)

Notation: k is a karyotype, k0 the founder.

- **Component.** F_j(k), j = 1..J: an instance of one existing family (codes 0–8) with its own
  parameters and seed, at its native scale. Centred at the founder: F̃_j(k) = F_j(k) − F_j(k0).
- **Gate.** u_j(k): J independent smooth random fields, made with the GRF constructor at a long gate
  wavelength, each with its own centroids. Weights w_j(k) = exp(u_j(k)/τ) / Σ_i exp(u_i(k)/τ), so
  they are positive and sum to 1.
  - The gate wavelength sets the **patch size**. Three levels, aimed at 2, 4 and 8 one-copy steps and
    measured in qualification.
  - τ sets the **boundary**: gradual or sharp.
- **Heights.** Each component has an amplitude a_j, log-normal with log SD 0.3. A height field
  H(k) = exp(η v(k)), with v a standardised smooth field, makes peaks differ in height across the
  landscape. η = 0.5; η = 0 in the equal-heights control.
- **Mixed fitness.** f(k) = f_founder + c · H(k) · Σ_j a_j w_j(k) F̃_j(k). The founder's fitness is
  exactly f_founder. c = 1 (native scale) in the main conditions. In the matched-strength variant c
  makes the median one-step SD equal to the wavelength-0.8 reference.
- **Mixed GRF (goal 2).** All components are GRFs.
  - J is 2, 3 or 4, each with probability 1/3 (a variant draws J from 2 to 6).
  - Wavelengths are drawn without replacement from 0.2, 0.4, 0.8, 1.6 (a variant draws them
    log-uniformly between 0.2 and 1.6).
  - Each component has its own centroids.
- **Controls:**
  - single-wavelength GRF (the existing constructor, unchanged);
  - a global mixture, w_j = 1/J everywhere (several scales, no patches);
  - flat.
- **Other families (goal 3).** The same operator, with components from one family at different
  ruggedness:

  | Family | Ruggedness knob of the components |
  |---|---|
  | A additive optimum | curvature; unevenness of the chromosome weights |
  | E pairwise epistasis | number and strength of chromosome pairs (10, 40) |
  | T three-way epistasis | number of triplets (4, 12) |
  | D dosage balance | weak or strong imbalance penalty |
  | P competing peaks | number (2–4), height, width and separation of peaks, drawn unequal |
  | K multistate NK | interacting neighbours per chromosome (1, 4), also unequal between chromosomes |
  | S limiting subunit | disjoint or shared subunit sources; number and size of complexes |

- **Cross-family mixtures.** Components from different families (for example GRF with NK). Built only
  for the sealed set (D5).
- **Sparse driver layer.** It multiplies any background: f_D(k) = f(k) · exp(Σ_e s_e I_e(k)), with
  effects ×1.3 and ×2 per event and a random sign. There are three kinds of event, one for each level
  at which a prior can vary (section 8):
  - a chromosome driver, as in the driver study (step shape, everywhere);
  - a context driver: the same step, acting only where one named component dominates;
  - isolated karyotypes: a karyotype is affected when a hash of it and the seed falls below a share π.
    This can be evaluated without listing the lattice.
- **Truth labels,** for scoring:
  - per karyotype: the dominant component and the local ruggedness (the SD of its 44 one-step effects);
  - per edge: the true difference and whether it is a **large step**. The threshold is fixed in D1's
    note before any fit. Draft: at least 3 times the median absolute one-step difference of the data
    set's scored edges.
- **Viability and f ≤ 0:** as in the review round. Each ABM keeps its own rule, and the scores leave
  f ≤ 0 karyotypes out and count them.

### 7.2 Why the patch size is a design factor

A population explores only a few steps around its founder. If patches are larger than that, a data
set sees one ruggedness, and the mixture shows only between data sets. If patches are 2 to 4 steps,
the neighbourhoods of different majors in one data set differ in ruggedness. Only the second case
tests the assumption of one shared residual scale. Qualification counts how many patches each
population crosses.

### 7.3 Conditions (draft; frozen in C5a at gate G-A)

| Set | Conditions | Count |
|---|---|---|
| M-G controls | GRF at 0.2, 0.4, 0.8, 1.6; flat | 5 |
| M-G global | Global mixture, J = 2, 3, 4 | 3 |
| M-G patchy | J = 2, 3, 4 × patch 2, 4, 8 × gradual, sharp | 18 |
| M-G variants | Continuous wavelengths with J from 2 to 6; equal heights; matched strength (each at patch 4, gradual) | 3 |
| M-F | A, E, D, P, K, T, S: two pure levels each (existing) and the patchy mixture of the levels at patch 4, gradual and sharp | 28 |
| M-D | Backgrounds (GRF 0.8; patchy GRF with J = 3, patch 4, gradual) × event kind (chromosome, context, isolated) × effect (×1.3, ×2) | 12 |
| M-X | Cross-family mixtures, sealed only | 6 |
| **Total** | | **75** |

- **Generators** (D9): ABM-Karst with 15 development and 15 sealed base landscapes per condition;
  ABM-alfak with 5 and 5.
- **Rates (v2; Tao 2026-12-06, `design/DESIGN.md` 4).** The main populations use the four literature
  rates lit1–lit4 (0.00011, 0.00049, 0.0022, 0.01), one per base landscape, balanced within pairing
  block and half. 5e-5 (r1) is a control on 23 conditions and replaces ×4 and ×16. The first time
  point is on day 30 or 60.
- **Split:** by base landscape; all designs, rates and generators of a base landscape on one side.
- **Confirmation only** (D5): T, S and M-X have no development half; their 15 sealed base landscapes
  are their only use.
- **Observation designs** (from B5 and A3):
  - draft grid: three intervals and three depths taken at the lower quartile, median and upper
    quartile of the card ranges, with two time points (9 designs);
  - one 4-point and one 8-point series.
  - The grid is fixed in C5a. Until B5 exists, pilots use the own benchmark's core scenarios.
  - **(v2) Frozen** (`design/tables/observation_designs.tsv`): intervals 11, 26 and 70 days; depths
    65, 220 and 640 cells; nine two-time-point designs `T2-i<a>-d<b>`, and the series `S4-d2` and
    `S8-d2`. 11 designs per population.
  - **(v2) Biased-sampling arm** (package S, step S6; section 17.4): extra data sets in which only
    the first time point is drawn with unequal capture. A separate table and array; the 39,160
    designed data sets and their draws do not change.

### 7.4 Work items

- **C1. Definition note:** section 7.1 made exact. It gives every distribution and constant, the
  founder rule, the large-step threshold rule, and the qualification measures with formulas.
- **C2. Implementation.** The shared `landscape.h`, `landscape.R`, `landscape_eval.cpp` and both ABMs
  are copied from `benchmark/benchmark_rc/Code/review/sim/` and `Code/expansion/families/`. The gated
  mixture and the driver layer are appended. Checks:
  - **K1.** Families 0–8 return bit-identical fitness on 10,000 random karyotypes each, and both ABMs
    reproduce a stratified sample of the review round's stored trajectories.
  - **K2.** The C++ fitness equals C3's independent R formula (abs ≤ 1e-12) on 10,000 karyotypes for
    every kind of mixture and driver event.
  - **K3.** Weights are positive and sum to 1 (abs ≤ 1e-12). A mixture with one component equals that
    component. Constant weights give the global mixture.
  - **K4.** With effect 1 the driver layer changes nothing. A favoured step multiplies fitness by
    exactly the effect. A context driver is inactive outside its patch.
  - **K5.** A repeated generation is identical. The seed base is free.
  - **K6.** In both ABMs, a one-component GRF mixture reproduces the native GRF populations bit for
    bit.
- **C3. Independent reference and audit.** Another model writes the R formula from C1's note without
  reading C2's code, then audits C2 against the note.
- **C4. Qualification measures** (`R/kn_qualify.R`, extending the copied
  `Code/expansion/qualify/10_landscape_metrics.R`), with unit tests on constructed cases:
  - one-step effects: SD, excess kurtosis, share above 3 times the median;
  - local ruggedness per karyotype, and its **patchiness**: the share of the variance of log local
    ruggedness that lies between neighbourhoods of radius 2, 4 and 8;
  - the measured patch size;
  - fitness correlation by distance 1 to 8;
  - local peaks found by hill climbing from random starts, and the spread of their heights;
  - shares of one- and two-step neighbours with f ≤ 0; viable-neighbour share;
  - from the true populations: the informative-condition rule of part E (a non-founder karyotype
    reaches 1%), and the number of patches crossed by karyotypes that reach 1%.
- **C5a. Design note:** the conditions, the split, the observation designs, the seeds.
  **C5b.** Design tables, task tables, the runner and the HPC scripts (reusing the expansion's).
- **C6. Audits** of C4, C5a and C5b.
- **C7. Populations and data sets** on the HPC: a timing pilot first, then the arrays, a replay gate
  (at least 2% of the populations regenerated and compared), then the sampled data sets.
- **C8. Qualification run and report** (`report/QUALIFICATION.md`), truth only.

### 7.5 What the generator must show (fixed now; judged at gate G-A)

- **Q1 patches.** In the main patchy conditions at patch 2 and 4, patchiness at the matching radius
  is above the 95th percentile of the single-wavelength controls in at least 80% of the base
  landscapes.
- **Q2 tails.** In patchy conditions whose components span at least a factor 4 in wavelength, the
  median excess kurtosis of one-step effects is above that of every single-wavelength control.
- **Q3 heights.** The spread of peak heights is larger with η = 0.5 than in the equal-heights control.
- **Q4 informative.** The informative-condition rule holds in at least half of the development base
  landscapes of a condition. A condition that fails stays in, labelled selection-poor.
- **Q5 within-data mixing.** Reported, not a pass rule: the share of populations crossing at least 2
  patches, by patch size. A condition below 20% is labelled "mixed between data sets".

If Q1, Q2 or Q3 fails for the main patchy conditions, the generator does not deliver goal 2: stop and
report.

## 8. Package D: prior (goal 1)

### 8.1 The idea and the levels

In mixed and driver landscapes the one-step effects are mostly small with a few large ones: a
mixture of scales. The candidate priors differ in the level at which the scale varies.

| Level | Where the scale varies | Landscape that needs it | Candidate forms (stage 3, only if the level passes stage 2) |
|---|---|---|---|
| L1 karyotype | each karyotype's residual | isolated karyotypes | Student-t residual with at least 4 degrees of freedom; a two-scale normal mixture; screening (refit with flagged karyotypes in a wide group) |
| L2 chromosome | each chromosome's dosage coefficient | chromosome drivers | **(v2)** open (section 14, P2): that study confirmed no P0 form, so there is none to take as given. Proposed: an ordinary level with at most two forms, starting from its K0a (Student-t) and K0c (screening), with any threshold calibrated on this study's development half, the shortest interval included in the null data |
| L3 neighbourhood | one residual scale per major's neighbourhood | patchy mixtures | hierarchical local scales around a shared scale |
| L4 parent–child | a neighbour's residual is centred on ρ times its parent's residual | "most neighbours resemble the parent, a few jump"; context drivers | ρ estimated (ρ = 0 is the current model), with a normal or a heavy-tailed increment |

**A limit, stated before any result.** A neighbour with no cell at either time point leaves nothing
in the counts. No prior can tell whether it is a driver; the achievable result for it is a correct
uncertainty. A prior can improve the karyotypes that have counts and are shrunk anyway, and the
neighbours that share a level with them.

### 8.2 Stage 2: ceilings

- **D1. Measures** (`R/kn_measures.R`, unit tests). The driver study's edge table, generalised:
  - **R-large:** over large-step edges, Σ Δp Δr / Σ Δr². Reported for all such edges, for edges with
    both ends observed, and for edges from an observed to an unobserved karyotype. At least 5 edges,
    else missing.
  - **R-small:** edge RMSE relative to zero on the other edges.
  - **Detection:** the area under the curve of |Δp| for large against other edges; precision and
    recall of a call rule fixed in the note.
  - **Whole landscape:** the benchmark scorer's RMSE, RMSE relative to zero, Spearman and 95% coverage
    at distances 0, 1 and 2.
  - **Strata:** dominant component (rugged, smooth), patches crossed, observed or not.
  - **Unit and uncertainty:** the base landscape is the unit. A cell's statistic is the median over
    base landscapes, with a 95% interval from 10,000 bootstrap resamples (fixed seed). Differences are
    paired within data set.
- **D2. Oracle variants,** as patches on the db9893c export:
  - O-L1: the residual scale is wide for the karyotypes at the far end of a large step;
  - O-L2: `driver_known.patch`, reused;
  - O-L3: each major's neighbourhood gets the true local one-step SD as its residual scale;
  - O-L4: a neighbour's residual prior is centred on its parent's true residual;
  - O-all: all four.
  - Each is crossed with the full initial-state oracle (B7b), so that a gain that exists only while
    the initial state is wrong can be seen.
  - **(v2)** B7b alone, with no prior oracle, is run as a variant of its own: it is the ceiling of
    package S (step S8).
  - Identity check on the HPC image: with every option off, a fit is bit-identical to the base build.
- **D3. Audits** of D1 and D2.
- **D4. Runs and tables.** The default fit (base build) and the oracle variants on the development
  half of M-G, M-D and the developed M-F families, at the generating rate 5e-5 and the two-time-point
  designs. An oracle runs only on the conditions it applies to (O-L2 on chromosome events, O-L1 where
  large steps exist).
  - **(v2)** "At the generating rate 5e-5" no longer names the main populations. Which populations
    D4 runs on, and with which β, is open (section 14, P1 and P3).
- **Rule for a level to go on** (fixed now). Both must hold:
  1. in at least one of its condition groups, the oracle's paired gain in R-large (edges with an
     observed end) over the default has a median of at least 0.10 with its interval above 0;
  2. the gain does not fall below 0.05 when the initial-state oracle is on.
  - A level that fails is closed, with the ceiling table as its record.
  - L2 is judged on the M-D chromosome events only.

### 8.3 Stage 3: candidates (after G-B and Tao's choice)

- **D5. Design notes,** one per level that goes on: the exact form, its hyper-prior, how it enters the
  Laplace approximation, and its thresholds. At most two forms are developed per level, and one is
  kept.
- **D6. Patches.** **D7. Audit** of the patches.
- **D8. Checks of every candidate** (fixed now):
  - **identity:** with the option off, bit-identical to the base build on the HPC image;
  - **modes:** the multi-start check of the multi-mode study (its engine copied) on a stratified
    sample of 140 development fits. The share of fits with a distinct comparable or better second
    peak may exceed the default's by at most 0.03, and the share of flat stored modes by at most
    0.05;
  - **null:** criterion N-d below, on the development half;
  - **crossed:** the candidate keeps at least half of its gain under the initial-state oracle and
    under `driver_known`. One that helps only while another place is wrong is dropped.
- **Development and combination** are joint with package E (section 9.3).

### 8.4 Criteria at confirmation (fixed now; a design note may tighten them, not loosen them)

| Id | Criterion | Sealed conditions |
|---|---|---|
| G-1 | R-large (edges with an observed end): paired gain over the default with a median of at least 0.10 and its interval above 0, in the condition groups of the levels changed | M-G patchy, M-D |
| N-a | RMSE ratio to the default at most 1.02 at distances 0, 1 and 2; Spearman at distance 0 not lower by more than 0.01; coverage not lower by more than 0.02 | M-G controls; pure levels of M-F |
| N-b | At the shortest interval of the design grid: RMSE ratio at most 1.02; sign accuracy of one-step pairs not lower by more than 0.01 | all |
| N-c | Fit health: no more failed fits; share of convergence code 1 at most 0.05 above the default; median time at most twice | all |
| N-d | No invented large steps: on landscapes without a driver layer and on flat, edge RMSE relative to zero at distance 1 at most 1.02 times the default's; share of edges called large not above the default's by more than 0.01 | M-G controls, flat |
| N-e | Modes: the modes check of D8 holds on a sealed sample | all |
| N-f | Unseen families: N-a on T, S and M-X | T, S, M-X |

N-a to N-d are the "beyond the prior" plan's criteria, moved to this study's sets.

## 9. Package E: trajectory forecasts (goal 6)

### 9.1 What is being fixed, and on what evidence

"KARST trails alfak" was seen on Salehi. Under the evidence rule that finding cannot guide a choice.
So the deficit is defined again here, on simulations only. Fig. 2d on Salehi is computed again only
in package F.

If the simulations show no deficit, the conclusion is that they lack what makes KARST trail. Their
range is then widened at the design level only (rate, depth, mixing, families), never fitted to a
real outcome, and Tao decides whether to go on.

### 9.2 Stage 2: deficit map and attribution

- **E1. Forecast measures and references** (`R/kn_forecast_measures.R`, unit tests).
  - The paper's trajectory measures: the angle of the change of the centroid (Fig. 2c), the rank
    correlation of the distance moved (Fig. 2d), the share of forecasts that beat the parent under
    the paper's four metrics, and the Wasserstein distance.
  - The log score per cell.
  - References: no change (the parent), neutral (all karyotypes at one rate, propagated), and the
    true landscape.
- **E2. Forecast runner and baseline runs.** The expansion's forecast task is copied
  (`Code/expansion/forecast/30_forecast_task.R`, ABM propagation, 5 replicates). Methods:
  - KARST 1.1.4 rc default;
  - alfak-dev f93b2d2 and alfak-main 4ad82b0, with seeds recorded;
  - the three references.
  - Draft 1: every method fits and forecasts at 5e-5; the rate ratio (×1, ×4, ×16) is in the
    generator only. **(v2)** The generator's ratios to 5e-5 are now ×1 (control), ×2.2, ×9.8, ×44 and
    ×200, and the β of the fits, the forecasts and the references is open (section 14, P1).
  - Run on the development half, at every design and forecast horizon of C5a.
- **E3. Audit** of E1 and E2.
- **E4. Deficit map and attribution.**
  - **Groups.** The cells are grouped before any forecast is scored into at most 12 groups: landscape
    set (controls, patchy, driver, other families) × rate ratio (×1, ×4, ×16). The cell-level map is
    exploratory. **(v2)** The rate classes of the groups are open (section 14, P3).
  - **A deficit group:** KARST minus the better alfak build, paired by data set and summarised per
    base landscape, has an interval below 0 on the Fig. 2d measure or on the log score.
  - **Attribution,** in the deficit groups only. One item at a time is replaced by the truth:
    - the rate in the fit, in the forecast, and in both;
    - the landscape inside the domain;
    - the landscape outside the domain;
    - the initial state (B7b);
    - the size of the fitted differences (rescaled to the true slope).
    - One hybrid: KARST inside the domain with alfak's kriging outside.
  - **A cause goes on** when its replacement removes at least half of the group's deficit, with the
    interval of the gain above 0.

### 9.3 Stage 3: candidates, combination (joint with package D)

- **E5. Design note,** only for causes that go on. Draft candidates:
  - **rate:** an external rate range from `DESIGN_RANGES.tsv` (D6). The fit and the forecast are
    averaged over the range. No rate is estimated from the counts;
  - **size of differences:** package D's prior;
  - **distant karyotypes:** L4 carried beyond the domain in `predict()`, so that a karyotype two or
    more steps away is centred on its nearest fitted relative instead of on the trend alone.
- **E6. Patches. E7. Audit.**
- **DE8. Development and crossed runs:** every candidate under the default and under the oracle of
  the other places.
- **DE9. Combination.**
  - At most 4 combinations of the kept forms of D, E and **(v2)** S.
  - A combination must not overshoot: the median R-large is at most 1.15, and the median ratio of
    forecast to observed distance moved is at most 1.15. **(v2)** With a start part, the median
    riser recovery (section 17.5) is at most 1.15 as well.
  - It must gain at least 0.03 in R-large, or remove at least a further tenth of the deficit, over
    its best part.
  - **The configurations sent to confirmation, by rule:**
    - K*, the best combination;
    - K*-prior, its prior part alone;
    - K*-forecast, its forecast part alone.
    - **(v2)** K*-start, its starting-abundance part alone. A part that K* does not contain is
      not sent.

### 9.4 Stage 4: confirmation (once, on the sealed set)

- The default, K*, K*-prior, K*-forecast and **(v2)** K*-start are fitted and forecast on the sealed
  half; the configurations with a start part also on the sealed bias arm. The alfak
  builds and the references are run as in E2.
- **Criteria for goal 6** (fixed now):

  | Id | Criterion |
  |---|---|
  | E-gain | In every deficit group: the configuration minus the default is above 0 with its interval above 0, and the configuration minus the better alfak build has an interval whose lower end is above −0.05 (Fig. 2d measure) and above −0.02 nat per cell (log score) |
  | E-keep | In every group where the default led alfak: the configuration minus the default has an interval whose lower end is above the same margins |

- **What passing means.**
  - Goal 1 passes for a configuration that meets G-1 and all of N-a to N-f.
  - Goal 6 passes for one that meets E-gain, E-keep and all of N-a to N-f.
  - **(v2)** Goal 7 (start) passes for a configuration that meets G-S and all of N-a to N-g
    (section 17.6).
  - **(v2)** Up to four configurations are judged; the report says so and shows all of them.
- **Reported beside the verdict, not changing it:**
  - the criteria on fits with convergence code 0 only;
  - each base landscape;
  - the cell-level map.

## 10. Package F: final real-data test

- Only after gate G-D and with Tao's approval.
- Its own plan (F1) is written before it runs: the frozen configuration with hashes, the data sets,
  the measures and how they will be read.
- The data steward runs it (F2). Salehi and the other seen sets are labelled "seen" from
  INVENTORY.md. Unseen sets found by package B are fetched and processed by the steward only then.
- It is run once. Nothing is changed after it.

## 11. Who does what

### 11.1 Principles (the driver study's, kept)

1. Changing or interpreting the statistical model, and defining the truth: Fable 5.2, high or xhigh.
2. Statistical code whose silent error changes a conclusion (measures, audits, reports): Opus 5.5 or
   Fable 5.2, high.
3. Well-specified code with executable acceptance checks (simulator copy, runners, HPC scripts,
   figures): Sonnet 5.5, medium or high.
4. Scripted or read-only operations: Sonnet 5.5 low or Haiku 5.5.
5. Gate reviews: Opus 5.5 xhigh. Resource records: Haiku 5.5 high.
6. The author and the auditor of a package are never the same model.
7. A package that fails its acceptance checks twice goes up one level (the model first, then the
   effort). Each escalation is logged.
8. **(v2) The Fable 5.2 limit.** A step assigned to Fable 5.2 is sent to Fable 5.2. If the call is
   refused for the usage limit, Tao's substitution of 2026-12-05 applies: Opus 5.5 at the same
   effort, and where the author is Opus the audit goes to Sonnet 5.5 high. Each case is logged.
9. **(v3) Fable effort.** Tao, 2026-12-07: Fable 5.2 may run at xhigh.
   - The steps that change or define the statistical model keep draft 1's xhigh: C1 (done), D2, D5
     and E5.
   - The two steps of package S of the same kind get xhigh as well: S1, which defines the
     back-projection (as C1 defined the landscapes), and S9, the design note of the start forms (as
     D5 and E5).
   - The other Fable steps stay at high: audits, number checks, and the design note of the bias arm
     in S6 (as C5a).
10. **(v2) Steps already done** ran on the models written in their logs. From 2026-12-05 23:4x the
   Fable steps ran on Opus 5.5 by the substitution.

**How a subagent is started.**
- The Agent tool, with `model` = `fable`, `opus`, `sonnet` or `haiku` and `effort` as in the table.
  Tao's instruction of 2026-12-05 is what allows the effort to be set.
- Each subagent writes the model id it runs on into its log. If it is not the planned one, the main
  session stops and tells Tao.
- Each package has a brief, `briefs/<id>.md` (goal, inputs, files to write, acceptance checks, the
  rules of sections 3 and 12, the allowed roots), and returns a log, `log/<id>.md`.
- If the harness refuses a subagent's write of a report file, the subagent returns the full text and
  the main session saves it unchanged and logs this.

### 11.2 Assignment of every step

**(v2)** The table has two more columns: where the step runs, and its state on 2026-12-07. "Mac" is
Tao's Mac; "HPC" is `red.moffitt.org`. Draft 1's report steps S2 and S4 are renamed REP-2 and REP-4,
because S now names the package.

| Id | Work | Model | Effort | Checked by | Where | State |
|---|---|---|---|---|---|---|
| Main | Briefs, dispatch, rulings, the log of section 16, talking to Tao. Writes no study code. | Opus 5.5 by D8; Tao sets it with `/model` (Fable 5.2 since 2026-12-07) | high | — | Mac | running |
| G-A, G-B, G-C, G-D | Gate reviews, from the code, the check outputs and the tables, not from the authors' summaries; `log/G-<id>.md` | Opus 5.5 | xhigh | main session relays to Tao | Mac, on tables synced from the HPC | G-A after C8 and S5 |
| R-C7, R-D4, R-E2, R-DE8, R-DE10 | Resource estimate before each submission and the record of actual use after it, from the resource script only. Not for approval. | Haiku 5.5 | high | main session | HPC | with each array |
| **Stage 1** | | | | | | |
| A1 | Isolation rules, card schema, Salehi whitelist, evidence rule | Fable 5.2 | high | A5 | Mac | done (`RULES_Ver2.md` in force) |
| A2 | Sealed register, path guard, static check, their tests | Sonnet 5.5 | medium | A5 | Mac | done |
| A3 | Salehi time-point summary (data steward) | Sonnet 5.5 | medium | A5 | Mac | done |
| A4 | Provenance ledger from the audit's 44 defaults | Sonnet 5.5 | high | A5 | Mac | done |
| A4b (v2) | Ledger rows still to enter: `DESIGN.md` 13 and 13b, and the choices of package S | Sonnet 5.5 | high | G-A | Mac | ready |
| A5 | Audit of A1–A4 | Opus 5.5 | high | G-A | Mac | done |
| B1 | Survey protocol and extraction sheet | Opus 5.5 | high | main session | Mac | done |
| B2 | Search and extraction, four streams at once | Opus 5.5 | high | B3 | Mac | done |
| B3 | Verification of every row and field against its source; duplicates; seen or unseen | Fable 5.2 | high | G-A | Mac | done |
| B4 | Cards, data-set table, schema validator | Sonnet 5.5 | medium | the validator; main session | Mac | done |
| B5 | Design ranges, with external rate ranges and sources | Opus 5.5 | high | B6 | Mac | done (`DESIGN_RANGES.tsv` 975f5342) |
| B6 | Audit of B5 | Fable 5.2 | high | G-A | Mac | done |
| C1 | Definition note of the mixed landscapes, the driver layer, the truth labels and the qualification measures | Fable 5.2 | xhigh | C3 | Mac | done |
| C2 | Implementation in the copied `landscape.h`, R side and both ABMs; checks K1–K6 | Sonnet 5.5 | high | C3 | Mac; HPC for K1, K6 | done; the fast ABM-alfak patch added 2026-12-06 with identical output |
| C3 | Independent R reference from the note; audit of C2 | Opus 5.5 | high | G-A | Mac | done |
| C4 | Qualification measures and unit tests | Opus 5.5 | high | C6 | Mac | done |
| C5a | Design note: conditions, split, rates, observation designs, seeds | Fable 5.2 | high | C6 | Mac | done (`DESIGN.md` version 4.1) |
| C5b | Design tables, task tables, runner, HPC scripts, resource script | Sonnet 5.5 | medium | C6 | Mac | done (tables version 4) |
| C6 | Audits: of C4 and C5b; of C5a | Fable 5.2 for C4 and C5b; Opus 5.5 for C5a | high | G-A | Mac | done (last: C6-V4, C6-V4b) |
| C7 | HPC: timing pilot, rate pilot, populations, replay gate, data sets, sacct | Sonnet 5.5 | medium | main session; R-C7 | HPC | populations 3,560 of 3,560 and replay 109 of 109 done; the data sets wait for the HPC |
| C8 | Qualification run, tables, figures; the report; the check of its numbers | Sonnet 5.5 medium (run); Opus 5.5 high (report); Fable 5.2 high (number check) | | G-A | phase 1 Mac; phase 2 HPC; report and check Mac | phase 1 done (Q1–Q3 met on the 915 development landscapes); phases 2 and 3 wait for the data sets |
| MAP (v2) | `ANALYSIS_MAP.xlsx`, the bilingual step map, brought up to this version | Sonnet 5.5 | low | main session | Mac | at G-A |
| **S1 (v2)** | Definition note of the back-projection (17.2): the formula from KARST's closed form, the bounds as inputs, the three classes, the flag and its rule for many karyotypes, the cap levels, what a method is given in simulation, the relation to K1d | Fable 5.2 | xhigh **(v3)** | S2 | Mac | ready |
| **S2 (v2)** | Audit of S1: an independent derivation, and a numeric check against exact propagation on small cases | Opus 5.5 | high | G-A | Mac | after S1 |
| **S3 (v2)** | Bounds table (17.3): rate and divisions from the cards; division rates and the growth cap by system from the literature, a quote and a link per row | Sonnet 5.5 high (table); Opus 5.5 medium (check of every row) | | G-A | Mac | ready |
| **S4 (v2)** | Back-projection code and unit tests (`start/`); audit | Sonnet 5.5 high (code); Opus 5.5 high (audit) | | G-A | Mac | after S2 |
| **S5a (v2)** | Truth check without any fit on the stored development data of the driver and "beyond the prior" studies: coverage, width, false flags | Haiku 5.5 low (run); Opus 5.5 high (tables and reading); Sonnet 5.5 high (number check) | | G-A | Mac | after S4 and **(v4)** P8 |
| **S5b (v2)** | The same on the development half of this study, by rate, interval and depth, and the flag on the bias arm | Haiku 5.5 low (run); Opus 5.5 high (tables and reading); Sonnet 5.5 high (number check) | | G-A | HPC | waits for the data sets |
| **S6 (v2)** | Biased-sampling arm (17.4): design note; audit of the note, the tables and the code; tables and data-set code; the array (by C7) | Fable 5.2 high (note); Opus 5.5 high (audits); Sonnet 5.5 high (tables, code); Sonnet 5.5 medium (array) | | G-A | Mac; the array on the HPC | note ready; array waits for the HPC |
| **Stage 2** | | | | | | |
| D1 | Measures of package D and unit tests | Opus 5.5 | high | D3 | Mac | after G-A |
| D2 | Oracle variants as patches; identity checks on the HPC image | Fable 5.2 | xhigh | D3 | Mac (patches); HPC (builds, identity) | after G-A |
| D3 | Audits: of D1 and S7; of D2 | Fable 5.2 high for D1 and S7; Opus 5.5 xhigh for D2 | | G-B | Mac | after G-A |
| D4 | Default and oracle runs; ceiling tables | Sonnet 5.5 medium (runs); Opus 5.5 high (tables) | | R-D4; G-B | HPC | after G-A |
| E1 | Forecast measures and references, unit tests | Opus 5.5 | high | E3 | Mac | after G-A |
| E2 | Forecast runner; baseline runs of KARST, both alfak builds and the references | Sonnet 5.5 | medium | E3; R-E2 | Mac (code); HPC (runs) | after G-A |
| E3 | Audit of E1 and E2 | Fable 5.2 | high | G-B | Mac | after G-A |
| E4 | Deficit map; attribution variants and their analysis | Opus 5.5 | high | E4a | HPC (runs); Mac (analysis) | after G-A |
| E4a | Audit of E4 | Fable 5.2 | high | G-B | Mac | after G-A |
| **S7 (v2)** | Start measures (17.5) in `R/kn_measures.R`, unit tests | Opus 5.5 | high | D3 | Mac | after G-A |
| **S8 (v2)** | Start ceiling: B7b alone on D4's data sets; the default and B7b on the development bias arm; tables | Sonnet 5.5 medium (runs); Opus 5.5 high (tables) | | R-D4; G-B | HPC | after G-A |
| REP-2 | Stage-2 report (ceilings, deficit map, attribution, start ceiling); the check of its numbers | Opus 5.5 high (report); Fable 5.2 high (number check) | | G-B | Mac | after G-A |
| **Stage 3** | | | | | | |
| D5 | Design notes of the prior candidates | Fable 5.2 | xhigh | D5a | Mac | after G-B |
| D5a | Review of the notes before any code | Opus 5.5 | xhigh | main session | Mac | after G-B |
| D6 | Prior candidates as patches | Opus 5.5 | xhigh | D7 | Mac; builds on the HPC | after G-B |
| D7 | Audit of D6 | Fable 5.2 | high | G-C | Mac | after G-B |
| D8 | Candidate checks (identity, modes, null, crossed) | Sonnet 5.5 medium (runs); Opus 5.5 high (analysis) | | G-C | HPC | after G-B |
| E5 | Design note of the forecast candidates | Fable 5.2 | xhigh | D5a's reviewer (Opus 5.5 xhigh) | Mac | after G-B |
| E6 | Forecast candidates as patches or study code | Opus 5.5 | xhigh | E7 | Mac; builds on the HPC | after G-B |
| E7 | Audit of E6 | Fable 5.2 | high | G-C | Mac | after G-B |
| **S9 (v2)** | Design note of the start forms S-a and S-b and of the output S-out (17.6); review before any code | Fable 5.2 xhigh (note) **(v3)**; Opus 5.5 high (review) | | main session | Mac | after G-B |
| **S10 (v2)** | Start forms as patches; audit; identity on the HPC image | Sonnet 5.5 high (patches); Fable 5.2 high (audit); Haiku 5.5 low (identity run) | | G-C | Mac; HPC | after G-B |
| DE8 | Development and crossed runs; analysis. **(v2) S11:** the start forms run here with the others, on the fair and the bias arm | Sonnet 5.5 medium (runs); Opus 5.5 high (analysis) | | R-DE8; G-C | HPC | after G-B |
| DE9 | Combination runs; the choice of K*, K*-prior, K*-forecast and K*-start by rule | Sonnet 5.5 medium (runs); Opus 5.5 high (analysis) | | G-C | HPC | after G-B |
| **Stage 4** | | | | | | |
| DE10 | Confirmation runs on the sealed set; analysis. **(v2) S12:** with K*-start and the sealed bias arm | Sonnet 5.5 medium (runs); Opus 5.5 high (analysis) | | R-DE10; G-D | HPC | after G-C |
| REP-4 | Final report on the simulations; the check of its numbers; the ledger closed (A4) | Opus 5.5 high (report); Fable 5.2 high (number check) | | G-D | Mac | after G-C |
| **Stage 5** | | | | | | |
| F1 | Plan of the final real-data test | Opus 5.5 | high | Tao | Mac | only with Tao's approval |
| F2 | Its runs (data steward) | Sonnet 5.5 | medium | Fable 5.2 high (number check) | where the data are | only with Tao's approval |

Work without a dependency runs at the same time: A1–A4, B1–B2, C1 at the start; C2, C4, C5a after C1;
D1, D2, E1, E2 after G-A. **(v2)** S1, S3 and the note of S6 start together; S2 follows S1; S4 follows
S2; S5a follows S4; S7 starts with D1 after G-A. Steps that change code run one after another in the
shared folder; read-only work runs in parallel. At most 2 heavy R processes on the Mac.

## 12. HPC and resources

**Rules.**
- **No CPU-hour cap, no compute threshold that stops the work, and no approval of resource reports**
  (Tao, 2026-12-05; global rule).
  - Before each submission the estimate goes into the log: tasks, memory, time limit, CPU-hours.
  - Jobs are then submitted without waiting.
  - After each array the actual use from sacct (CPU-hours, wall time, failures) goes into the log
    and the reports.
  - Tao is told in chat what was submitted.
- One fit, one population or one forecast per task. No array throttle.
- `--qos=xxlarge`, `--time` at most 12:00:00.
- With every array, an add-hours monitor in qos small for 3 days. After each array, sacct is checked
  for TIMEOUT.
- NODE_FAIL is never resubmitted (Slurm requeues it).
- Memory: the starting tier comes from the pilot. An out-of-memory task is rerun at the next tier, up
  to 1000G. It is recorded as failed only at the top tier.
- Results, outside the clone, under `/share/lab_crd/taoli/Project/karst_dev/`. **(v2)** Three folders:
  - `karst_next_20261205_1433_main`: the main line. All work goes here.
  - `karst_next_20261205_1433`: the first folder, with the rate pilot and the original ABM-alfak
    lit4 tasks. Read only.
  - `karst_next_20261205_1433_sideline`: the fast lit4 pilot results. Read only.
- Image and libraries:
  - the rc image of benchmark_rc, read only;
  - the alfak libraries of benchmark_rc, read only;
  - this study's builds in its own `lib_*`.
- Maintenance **(v2)**: Slurm reservation 2026Q4Maintenance, 2026-12-08 12:00 to 2026-12-11 18:00. No
  array or monitor runs across it; every job submitted before it carries
  `--deadline=2026-12-08T11:00:00`.
- **(v2) State of the cluster on 2026-12-07.** Since about 03:19 most users' new jobs are held at
  launch (JobHeldAdmin, "slurm_cred_create failure"); at 13:01 a submission was refused ("Invalid
  account": the controller did not resolve the uid of 551 of 590 users). Running jobs are not
  affected. Tao: wait until the maintenance ends. Held jobs are not released, cancelled or
  resubmitted.
- **(v2) First action after the maintenance:** a 1-hour, 1-CPU launch test, and
  `scontrol show assoc_mgr users=4482173 flags=users` (the uid must read 107865). No array before the
  test has run and ended. New deadlines are set then.
- **(v2)** Slurm commands need a login shell (`bash -lc`). The array size limit is 100,001.

**Sizes (v2;** `design/DESIGN.md` 1; not limits). Estimates are logged before each array and the
sacct record after it (`log/hpc_estimates.md`, `log/hpc_actual.md`).

| Item | Count | State or estimate |
|---|---|---|
| Conditions | 75 (61 with a development half; T, S and M-X are sealed only) | fixed |
| Base landscapes | 720 base seeds (300 development); 2,040 landscapes for ABM-Karst, 680 also for ABM-alfak | fixed |
| Populations | 3,560 (1,600 development): 2,720 at lit1–lit4 and 840 at r1 | made: 215.9 CPU-hours (estimate 409), longest task 2.00 h, peak 4.19 GB, 0 failed |
| Data sets, 11 designs | 39,160 (17,600 development) | to make: about 665 CPU-hours by the flat median; memory for lit4 from a 22-row probe at 16G |
| Bias-arm data sets (S6) | at most 28,480 (12,800 development): 2 designs × 4 levels per population | to make: about 480 CPU-hours at the same 61 s per data set; estimated properly by R-C7 |
| S5b truth check | 1,600 development populations, one task each | a few CPU-hours |
| Stage-2 baseline fits (3 methods, development) | 52,800 for one β per method | after G-A |
| Stage-2 oracle fits | at most 109,800 on the main development populations (5 variants × 2 initial states × 10,980 two-time-point data sets), or 34,200 at r1 only (P3) | after G-A |
| S8 | B7b alone: at most 10,980 fits; the default and B7b on the development bias arm: 25,600 fits | after G-A; for orientation about 480 CPU-hours at 13 CPU-hours per 1,000 KARST fits |
| Stage-2 forecast units | 316,800 (development data sets × 6 methods × 3 horizons) | after G-A |
| Stages 3 and 4 | set after G-B | |

For orientation only: the "beyond the prior" study used 517.7 CPU-hours for 26,676 fits in its step 1
and 1,127 CPU-hours in all. alfak fits and forecasts have no estimate until their pilots.

## 13. Stop rules

Stop, report to Tao, wait:

- **isolation:** a developer subagent read a sealed root, or the guard's tests fail (reported at once);
- **bit identity:** K1 or K6 fails, or an identity check of a patch fails;
- **generator:** Q1, Q2 or Q3 fails for the main patchy conditions;
- **runs:** more than 5% of the tasks of an array fail;
- **stage 2:** no level passes the rule of 8.2 and no deficit group has a cause that goes on (the
  question closes with the stage-2 report);
- **ill-posed:** a criterion turns out to be ill-posed;
- **models:** a subagent runs on a model other than the planned one.
- **(v2) launch test:** the test job after the maintenance is held or refused;
- **(v2) back-projection:** S2 finds the bound of S1 wrong, or S5 shows that the range misses the true
  start more often than its rule allows at every cap level (package S then closes at G-A, with its
  tables as the record);
- **(v2) identity of the simulator:** an original ABM-alfak lit4 result differs from its fast copy
  (the merged rate-pilot report is withdrawn and the ABM-alfak populations are set aside).

The four gates are stops as well (section 4).

## 14. Decisions waiting for Tao

| Id | Question | Recommended |
|---|---|---|
| D1 | What "start again" means | The code starts from 1.1.4 rc, not from a blank page. Every default is entered in the ledger with evidence from the new simulations, or as "kept as inherited" (A4). |
| D2 | What may be read from Salehi | The whitelist of A1: statistics within one time point, without chromosome identity, with line and passage removed; plus depth and intervals. This re-admits quantities like "the diversity of one passage", which D-R1 (2026-12-05 morning) excluded as matching to an outcome. |
| D3 | How far sealing goes | Register, static check and run-time guard. No real-data directory is moved or locked, because other rounds link to them. |
| D4 | Design of the mixed landscapes | Section 7.1 and 7.3: J of 2 to 4 (a variant up to 6); wavelengths from the four reference values (a continuous variant); patches aimed at 2, 4 and 8 steps; heights varying; native scale; mixtures within a family as the main sets. |
| D5 | What is kept for confirmation only | Three-way epistasis, limiting subunit and the cross-family mixtures. |
| D6 | An external missegregation-rate range in package E | Allowed as a candidate: the range comes from the literature through the cards and is not estimated from the counts. |
| D7 | Relation to the "beyond the prior" study | It continues unchanged. Chromosome prior and initial state stay there; levels L1, L3 and L4 and the forecasts are here; everything is confirmed on this study's sealed set. |
| D8 | Roles | Section 11: main session Opus 5.5 high; gates Opus 5.5 xhigh; resource records Haiku 5.5 high; the other steps as assigned. |
| D9 | Generators and replicates | ABM-Karst with 15 development and 15 sealed base landscapes per condition; ABM-alfak with 5 and 5. |
| D10 | Where simulated data are made | On the HPC image only. (The driver and "beyond the prior" studies made theirs on the Mac; this corpus is too large for it.) |

D1–D10 above were confirmed on 2026-12-05. **(v2)** D7 is overtaken: the "beyond the prior" study has
ended, the initial state is package S, and level L2 is open (P2).

### 14.1 (v2) Decided since draft 1

| When | Decision |
|---|---|
| 2026-12-05 | Q1 uses V_B. SA501 and SA604: option C, cells per time point alone do not make a set seen (`RULES_Ver2.md` 5.1). Fable steps on Opus 5.5 while the limit lasts. |
| 2026-12-06 | Literature-rate pilot; the fast ABM-alfak patch in the main line once its output was shown identical; option 1 for the rates (an exception to pilot outcome C); the original lit4 tasks keep running for the identity comparison. |
| 2026-12-07 | Wait for the maintenance to end before any submission. |
| 2026-12-07 | **Package S is part of this study.** Flag rule: the probability that the first sample would have shown the karyotype, with the ratio to the later frequency (Tao's 50%) shown beside. Biased sampling in simulation: capture weights per clone at three strengths, plus one clone missed. Up to four configurations at confirmation. |
| 2026-12-07 | **(v3) Fable 5.2 may run at xhigh** (Tao: "Fable may use xhigh"). D2, D5 and E5 keep draft 1's xhigh; S1 and S9 get it (section 11.1, point 9). |
| 2026-12-07 | **(v4)** Tao confirmed version 3 and the start ("Confirmed. Start"). After the main session's report of its forbidden reads he chose "B": a review by a reviewer who had not seen the content. Verdict (`log/REVIEW_V3.md`): `PLAN_Ver3.md` released after corrections C1–C14, which are this version; `PLAN_Ver2.md` released as a superseded record; `log/interval_look/` released, the alfak example as a record only. |

If Tao's "As you recommend" was meant for the integration only, the flag rule returns to him before S1,
the bias model before S6, and the number of configurations before DE9.

### 14.2 (v2) Waiting for Tao

| Id | Question | When | Proposed |
|---|---|---|---|
| P0 | **(v4)** Closed on 2026-12-07: Tao confirmed and the Mac steps start (S5a after P8) | — | — |
| P1 | The β that fits, forecasts and references use on the literature-rate populations (`DESIGN.md` 16.2, options B1–B5) | at G-A, before stage 2 | brought with the G-A report, after the qualification tables |
| P2 | Level L2: no P0 form exists to take as given | at G-A | treat L2 as an ordinary level (section 8.1) |
| P3 | Which populations D4 and the criteria of 8.4 use; the groups of E4; what "not evaluable" means at lit4; how the external-range candidate is judged (`DESIGN.md` 16.1, 18) | at G-A, before stage 2 | brought with the G-A report |
| P4 | Level L4 is more likely to lower the error of ordinary neighbours than to raise R-large, so the rule of 8.2 may close it for the wrong reason | at G-A, before any fit | add a second route for L4: an oracle gain in RMSE at distance 1, with a threshold fixed in D1's note |
| P5 | **(v3)** Closed on 2026-12-07: Fable 5.2 may run at xhigh (14.1) | — | — |
| P6 | Bias arm: only the first time point biased, or both | in S6, before its tables | only the first, so that its effect is isolated |
| P7 | The points for the G-A report that are not choices: the exception to outcome C; founders are diploid only; a thin interval grid; first time points on day 30 or 60; D_1 = 65 cells; few landscapes per rate; Q4 hard to judge at lit4; day 60 passes the speed rule at 1.994 against 2 | at G-A | reported, with what each limits |
| P8 **(v4)** | A written instruction that allows the reads S5a needs and the two reports that section 2 cites (review, Q5): reports, development tables and development data sets with stored truth of `dev/driver_landscape_20261204_1610/` and `dev/beyond_prior_20261205_0433/`; never `results/step3/confirm/`, TB-D2, the held-out half of TB-O, or a table that pools real data. It becomes a row of `isolation/RULES_Ver3.md` 3.1 | before S5a | give it |
| P9 **(v4)** | How the description of alfak's start in section 2 is verified inside the allowed roots: with the alfak library of benchmark_rc on the HPC, with `dev/driver_landscape_20261204_1610/lib_alfak/`, or not at all. No choice rests on it | before REP-2 | the benchmark_rc library, once the HPC is back |
| P10 **(v4)** | Release of the `log/MAIN.md` entries of 2026-12-07 from 16:0x on. They were quarantined with the plan; the reviewer read them, found no value of the exposed kinds, and left the call to Tao | now | release |

## 15. Folder

    karst_next_20261205_1433/
      PLAN.md                 draft 1 with its log (kept unchanged)
      PLAN_Ver2.md            version 2 (kept unchanged)
      PLAN_Ver3.md            version 3 (kept unchanged)
      PLAN_Ver4.md            this plan
      isolation/              RULES.md, SEALED.tsv, LEDGER.tsv
      cards/                  SCHEMA.md, one card per data source, salehi_timepoint_summary.tsv,
                              DESIGN_RANGES.tsv
      steward/                the data steward's scripts and logs (the only code that names real data)
      survey/                 PROTOCOL.md, raw/, DATASETS.md, DATASETS.tsv
      landscape/              DEFINITION.md, the copied and extended landscape code, both ABMs
      start/                  (v2) package S: DEFINITION_START.md, BOUNDS.tsv, BIAS_ARM.md, code and tests
      design/                 condition, split, observation and task tables (frozen at G-A)
      patches/, build/, lib_* oracle and candidate builds
      R/, scripts/, hpc/      study code
      briefs/, log/           one brief and one log per package; gate records
      results/, report/       tables, figures, reports

## 16. Log

- 2026-12-05 14:33. Plan presented in chat (six goals restated, packages A–F, decisions D1–D8).
- 2026-12-05. Tao: write PLAN.md first, with a model and a reasoning effort for every step; no
  CPU-hour limit or similar on the HPC; then wait for confirmation. This file written as draft 1.
  D9 and D10 added. Nothing has run.
- 2026-12-05 14:55. Tao: "Plan confirmed. Follow your recommendation for D2". Plan confirmed; D2 as recommended; D1, D3–D10 as
  recommended. Main session now Opus 5.5 (high). Stage 1 starts: A1, A2, A3 (script only; it runs
  after A5 audits it), A4, B1, C1 as subagents, with the models and efforts of section 11.
- 2026-12-05 (after 16:10). Tao: Q1 uses V_B as proposed in DEFINITION.md 13.1. Q1 now reads: in the main
  patchy conditions at patch 2 and 4, V_B(r) at the matching radius is above the 95th percentile of the
  single-wavelength controls in at least 80% of the base landscapes, judged on C8's development
  landscapes. The plan's share is still reported. Rulings 2–6 of DEFINITION.md 13 taken by the main
  session (log/MAIN.md).
- 2026-12-05 ~18:15. Tao, on SA501 and SA604 (the steward had counted rows per passage in Funnell 2022
  Supplementary Table 2, sample-id columns only): "Did you only look at cell counts by time point for SA501 and SA604? Then choose C. That qualifies as exploring
  engineering metrics for experimental designs. Without seeing the actual karyotype distributions, Karst has not seen the data." Option C: both stay unseen and become V1;
  reading cells per time point without any karyotype distribution does not make a data set seen.
  Written into isolation/RULES_Ver2.md section 5.1 (RULES.md kept as version 1); SCHEMA 2.4.
- 2026-12-05. Main-session rulings during stage 1 are logged in log/MAIN.md; violations and exposures in
  log/VIOLATIONS.md.
- 2026-12-05 23:4x. Fable 5.2 usage limit reached (resets 2026-12-09 01:00). Tao: "Until Fable is available again, use Opus 5.5 for the steps
  originally assigned to Fable 5.2, keeping the same effort". Until then every step assigned to Fable 5.2 in section 11 runs on Opus 5.5 at the
  same effort; author and auditor stay different models (where the author is Opus, the audit goes to Sonnet 5.5
  high). Each substituted run is noted in its log.

- 2026-12-06 14:3x. Tao confirmed: the 42 running ABM-alfak lit4 populations stay, but everything that depends on them
  becomes a side line (`sideline_alfak_lit4/`) with its own analysis; the main line does not wait; the two are combined
  at the end only if needed. ABM-alfak gets no upper copy-number limit. Rules: `design/RATE_PILOT_AMENDMENT_1.md`.
- 2026-12-06 16:3x. Tao: "Apply the accelerated version and run it on HPC. If its speed is comparable to lit3, merge abm-alfak lit4 into the main analysis and retire its separate branch".
  Condition and order in `design/RATE_PILOT_AMENDMENT_2.md`; if it holds, the side line ends and the frozen rule applies in full.
- 2026-12-06 20:12. Rate pilot outcome C (RATE_PILOT.md 4.4; 9 of 10 columns spanned). Tao: "Choose 1 as recommended". Option 1 as put to Tao:
  production uses all four literature rates (lit1-lit4), one per base landscape, results also shown by rate; 5e-5 stays as a
  control on the 23 extra-rate conditions and replaces x4 and x16; start days 30 and 60; 3,560 populations instead of 4,400.
  Recorded as an exception: the frozen rule gave C; adoption is Tao's decision, made after seeing the span tables. The β the
  fits use is decided later, before stage 2.

**(v2) Entries after draft 1's last one.** Rulings of the main session are in `log/MAIN.md`.

- 2026-12-06 22:01. Tao: the original ABM-alfak lit4 tasks (array 24123855, probe 23730334_8) keep running, for the
  identity comparison only.
- 2026-12-06 23:23. Production populations submitted from `_main` (design 4.1): r1 24588515, lit1 24590524, lit2
  24590866, lit3 24591123, lit4 24591378.
- 2026-12-07 03:38. Populations complete, 3,560 of 3,560. 03:40: replay gate passed, 109 of 109 identical.
- 2026-12-07 03:44. Data-set probe 24877151 (22 rows, 16G) held by Slurm. 04:06: C8 phase 1 done, Q1–Q3 met.
- 2026-12-07 13:01. A 1-hour launch test asked for by Tao was refused at submission. Tao: wait until the maintenance
  ends.
- 2026-12-07 13:06. Original lit4 results: 8 of 8 finished tasks identical to their fast copies; 34 still running.
- 2026-12-07 ~16:25. Tao's back-projection idea; a plan given in chat. ~16:50: "Integrate your recommendations. Write out the full combined plan first,
  including completed work, next steps, and which tasks run locally or on HPC. Specify the model and reasoning effort for each step. Do not run any jobs yet".
  Version 2 written (`PLAN_Ver2.md`). Nothing run.
- 2026-12-07 ~17:00. Tao: "Fable may use xhigh. Update the plan and wait for my confirmation". Version 3 written (this file): D2, D5 and E5 keep xhigh,
  S1 and S9 raised to xhigh, P5 closed. Nothing run; waits for Tao's confirmation.
- 2026-12-07 ~17:15. Tao: "Confirmed. Start". Version 3 confirmed.
- 2026-12-07 18:06. Before any dispatch the main session noticed its own forbidden reads of the afternoon and
  reported them (`log/VIOLATIONS.md`). Versions 2 and 3 and `log/interval_look/` quarantined. ~18:10 Tao: "B".
- 2026-12-07 18:22. Review REVIEW-V3 (Opus 5.5 high, `log/REVIEW_V3.md`): released after corrections C1–C14.
  Version 4 written (this file) with them. S1, S3 and the note of S6 dispatched; S5a waits for P8.
- 2026-12-07 ~18:35. Tao, in writing: "You may read the reports, development results and development datasets with ground truth from the driver_landscape and beyond_prior simulation studies.
  Do not read their confirmation data (TB-D2 and the reserved half of TB-O) or any tables containing real data." P8 of section 14.2 is closed: the row is in
  `isolation/RULES_Ver3.md` 3.1 (in force). S5a may start after S4. P9 and P10 stay open.
- 2026-12-07 ~18:40. Tao: "Proceed with the work log and use your recommended starting point for alfak". P10 closed: the `log/MAIN.md` entries of 2026-12-07 from 16:0x on
  are released. P9 closed: the description of alfak's start in section 2 is verified with the alfak library of
  benchmark_rc on the HPC once the HPC is back (step V-alfak: Sonnet 5.5 medium; it prints the library's functions
  and reruns the two-karyotype example there; checked by the main session; before REP-2). Until then the bullets
  keep their label "not verifiable inside the allowed roots".
- 2026-12-07 ~18:55. S6 part 1 done (`start/BIAS_ARM.md`; audit running). Tao on P6: "Start with A as recommended. If the marker works on A, consider
  adding B as a more realistic test." P6 closed: only the first time point is biased. The variant with both time points biased
  and new weights at the second (Appendix A2 of the note) is considered later, if the flag works on the first arm; it is
  not built now.
- 2026-12-07 ~19:05. Audit S6-A1 (Opus 5.5 high): pass with changes; it found that rule S-G3 of 17.4 may not be evaluable at
  the strongest capture level, because only about 4 to 6% of eligible karyotypes become hidden there. Tao: "A (recommended). Apply this rule only when
  the “one clone missed” level". **S-G3 now reads:** on the level "one clone missed", at least half of the affected karyotypes
  are flagged (the smallest evaluable numbers are fixed in S1's note). The capture-weight levels (σ = 0.5, 1, 2) are used
  for the share of false flags and for whether a fit gets worse under unfair sampling; where enough karyotypes are
  affected, the share flagged is shown beside and decides nothing. No level is added. Decided before any result.
- 2026-12-07 19:30 to 20:10. S3 closed: `start/BOUNDS.tsv`, 58 rows, every row checked against its source
  (`log/S3_check.md`). S1 done (`start/DEFINITION_START.md`): the bound is valid; S1 judged it nearly useless on the frozen
  grid. Audit S2 (Opus 5.5 high, `log/S2.md`): validity confirmed; the verdict not confirmed as stated. A tighter valid
  bound is informative at 11 days (caps 1.1 and 1.3) and at 26 days (cap 1.1); nothing can be inferred at the caps 2 and 4,
  at the cap 1.3 from 26 days, or at 70 days. What decides is how well the divisions are known, not the rate range.
  Tao: "1. Proceed. 2. Permitted". **The back-projection continues, and a method may use recorded divisions** (the population's own
  cell counts at passage, with a 10% margin; never a landscape's truth). The gate rule of 17.4 is judged on the scenario
  "divisions recorded" for the simulated systems, which are passaged cultures; "divisions unknown" (the factor 2 of
  S1's first rule) is shown beside. A flag means "the first sample was not fair, or the growth exceeds the cap"; the
  method cannot tell the two apart. The note is being revised by its author and is audited again before S4.

## 17. (v2) Package S: starting abundance (goal 7)

### 17.1 The problem and the idea

A karyotype is seen at the second time point and not at the first. Three things can have happened:

1. **It arose during the interval,** or was so rare that no sample could have shown it.
2. **It was present below the detection limit,** and a fair sample missed it by chance.
3. **It was present above the detection limit and was still missed:** the first sample was not a
   fair draw from the population (spatial structure, a clone left out of the biopsy).

The counts cannot tell these apart, because a lower start with faster growth explains the same two
numbers. **(v4)** For a major seen only later, the default assumes a start near the later frequency, which the stored truth of the earlier
studies shows to be too high (section 2). alfak, as section 2 describes it (not verifiable inside the allowed roots), lets the start fall to a
constant.

**What is added is outside information, not information from the counts:**
- the missegregation rate lies in a literature range;
- the population divided a bounded number of times in the interval;
- no karyotype grows faster than a cap above the population's own growth.

With these, the frequency at the second time point can be projected back to a **range** for the
frequency at the first. The lower end separates case 1 from the others. Comparing it with what the
first sample would have detected separates case 2 from case 3.

**Difference from K1d** of the "beyond the prior" study: K1d assumed two starts and reported the two
fitted fitness values, with no outside bound; its range was too wide. Here the outside bounds limit
the start, and the range enters the fit.

### 17.2 The back-projection (draft; S1 makes it exact, S2 audits it)

Notation: karyotype j; interval T; depths N0, N1; x_j(0), x_j(T) its true frequencies; d_j its net
growth rate; M_ji the production of j by its one-step neighbours i (it holds the rate β).

- **Forward** (KARST's closed form, **(v4)** `R/forward-closed-form.R` lines 3-11 and
  `src/sparse_joint_model.h` lines 6-11):
  n_j(T) = exp(d_j T) n_j(0) + Σ_i M_ji φ1(d_j, d_i; T) n_i(0).
- **Bounds given from outside:** β in [β_lo, β_hi]; divisions of the population per day in
  [g_lo, g_hi]; the cap c, meaning that no karyotype's rate is above c times the population's mean
  rate. From them: the largest and smallest fold change in frequency that j can have over T, and the
  largest and smallest production of j from the parents seen in the first sample.
- **Range of the start:**
  - lower end = (lower confidence limit of x_j(T) − largest production) / largest fold change, not
    below 0;
  - upper end = the smaller of the detection limit of the first sample (0 of N0 cells) and
    (upper confidence limit of x_j(T) − smallest production) / smallest fold change.
- **Detection probability:** the chance that N0 cells would show at least one cell of j at the lower
  end of the range.
- **Classes.**
  - "May have arisen in the interval": the lower end is 0.
  - "Present below detection": the lower end is above 0 and the detection probability is below its
    threshold.
  - "Inconsistent with a fair first sample": the detection probability is at or above its threshold.
    This is the sampling flag.
- **Many karyotypes.** A data set has many karyotypes unseen at first. S1 fixes how the threshold is
  adjusted so that the chance of any false flag in a fairly sampled data set stays at most 0.05.
- **Shown beside,** deciding nothing: the lower end as a share of the later frequency. This is the
  ratio Tao named (flag at 50%); the tables show how the two rules differ.
- **The cap is the weak point** (section 17.7). S1 fixes a small set of cap levels before any
  result. Every table is given per level. The level used further on is chosen by a rule fixed in S1:
  the tightest level that meets the gate rule of 17.4 on development data.
- **What a method is given in simulation.** The interval, the depths and the counts, as always; the
  rate range of the literature row of the cards, the same for every data set; a division range
  stated for the simulated system by a rule that does not read a landscape's truth; the cap level.
  Never the generating rate, the true rates or the true start.
- **Outside the range.** The r1 control populations were generated at 5e-5, below the low end of the
  **(v4)** cancer cell-line row (0.00011; it lies inside the non-cancer row, 0 to 0.00174). They show what a rate range that misses the truth costs. Reported beside.

**(v4)** A rough example (not a result; it decides nothing): 14% at the second time point (100 of 700
cells), none of 500 cells at the first (the main depth of "beyond the prior"), 0.9 divisions per day (the
benchmark populations, `dev/driver_landscape_20261204_1610/PLAN.md` line 62), rate 5e-5, caps at the
driver effects ×1.3 and ×2 of section 7.1. Largest fold change exp((c − 1) 0.9 ln 2 T); production
neglected (`log/REVIEW_V3.md` 1.5). S1 replaces it by an example on the frozen grid (11 and 26 days;
65, 220 and 640 cells).

| Interval | Cap | Lower end of the start | Expected cells at first | Class |
|---|---|---|---|---|
| 10 days | 1.3 | 2.2% | 11 | inconsistent with a fair first sample |
| 10 days | 2 | 0.03% | 0.1 | present below detection |
| 30 days | 1.3 | 0.05% | 0.3 | present below detection |

So the range is tight at short intervals and low rates, where the start matters most, and loose at
long intervals or at a rate of 0.01, where production alone can explain a rise.

### 17.3 The bounds (step S3)

`start/BOUNDS.tsv`, one row per bound and system, each with a quote and a link, checked row by row by
another model.

- **Missegregation rate:** from `cards/DESIGN_RANGES.tsv` (rows `missegregation_rate`: cancer cell
  lines 0.00011 to 0.01; non-cancer or stable lines 0 to 0.00174; one patient value 0.0068). No new
  search unless a system has no row.
- **Divisions in an interval:** the cards hold `interval_divisions_est` for only 4 sources (10 to 24
  divisions). S3 adds division rates or doubling times by system (cell line, organoid, PDX, patient
  tumour) from the literature.
- **Growth cap:** new. The shortest cell-cycle times reported, and the largest growth advantages of a
  subclone measured in competition or lineage-tracing experiments on sets outside those named below,
  by system.
- **Rules.** Literature and cards only; no real data file is opened (developer role). Every row goes
  into the ledger (A4b). A bound with no source is not used.
- **(v4) Not from test data.** No bound comes from a quantity across time points of Salehi or of any
  data set in `survey/DATASETS.tsv`, `isolation/SEALED.tsv` or the final-test inventory: no growth
  advantage, fitness or selection coefficient, clone expansion rate, or division or missegregation
  rate that its authors estimated from that set's clone or karyotype dynamics. Such a row is listed
  only, marked `overlaps_test_data`, and not used (as B5 did for the organoid rate rows). A doubling
  time or passage schedule that a paper states as an experimental condition, measured without the
  karyotype data, may be used through a card.

### 17.4 Stage 1 work (no fit) and the rule at gate G-A

- **S1, S2.** The note `start/DEFINITION_START.md` and its audit (17.2).
- **S3.** The bounds table (17.3).
- **S4. Code** in `start/`: the range, the classes and the flag for one data set, from the counts and
  the bounds only. Unit tests:
  - the range contains the true start on exact, noise-free small cases propagated with the copied
    simulators;
  - a wider bound never gives a narrower range;
  - a karyotype seen at the first time point gets no range;
  - the code reads no truth column (static check, as the guard of A2).
- **S5a. Truth check on stored data, on the Mac.** The development data sets of the driver study and
  of "beyond the prior" (TB-D 612, TB-O 168) have the true start stored. No fit is made or read.
- **S5b. Truth check on this study's development half, on the HPC,** once the data sets exist: by
  rate (lit1–lit4, r1), interval (11, 26, 70 days), depth (65, 220, 640) and generator, and on the
  bias arm.
- **Tables of S5** (per cap level): how often the range contains the true start; its width; how
  often it excludes the centre the default uses; the share of fairly sampled data sets with a flag,
  for driver-free and for driver data; on the bias arm, the share of affected karyotypes flagged.
- **S6. Biased-sampling arm** (`start/BIAS_ARM.md`, then tables and code).
  - **Why:** every data set of the design is a fair multinomial draw, so the flag can only be
    tested for false alarms. Its power needs first samples that are not fair.
  - **Draft** (the note fixes it; P6):
    - designs `T2-i1-d2` and `T2-i2-d2` (11 and 26 days, 220 cells), all 3,560 populations;
    - only the first time point is drawn again. The second keeps the cells of the fair design, so
      each biased data set is paired with a fair one;
    - **three strengths:** each karyotype gets a capture weight exp(σ z), z standard normal from a
      hash of the karyotype and the base seed, σ = 0.5, 1 and 2; cells are drawn in proportion to
      frequency × weight. **(v4)** The three values are a judgement (mild, medium, strong) with no
      evidence behind them; the note may replace them from the literature on uneven sampling, and the
      ledger records what they rest on;
    - **one clone missed:** the karyotype that rises most between the two time points among those
      below a share fixed in the note at the first gets weight 0;
    - a variant with weights that are similar for related karyotypes (a smooth field over the
      lattice) is described in the note and built only if Tao asks.
  - **Counts:** at most 2 designs × 4 levels × 3,560 = 28,480 data sets (12,800 development).
  - **Rules:** a separate table `design/tables/datasets_bias.tsv`, a new seed key, a separate array.
    The 39,160 designed data sets, their draws, the population code hash and both manifests do not
    change; the audit checks this by hash. The sealed half is generated and not read.
  - If the arm is not ready when the HPC returns, the main data-set array goes first.

**Rule at G-A for package S** (fixed now; S1 may tighten it, not loosen it). At the cap level chosen
by S1's rule, on development data:

| Id | Asked for | If it fails |
|---|---|---|
| S-G1 | The range contains the true start for at least 95% of the karyotypes unseen at first (median over base landscapes) | package S closes |
| S-G2 | At most 5% of fairly sampled data sets carry a flag; judged separately on driver-free data, on driver data and at each rate | the flag is dropped; the range can go on |
| S-G3 | **Amended 2026-12-07 on Tao's decision (section 16, entry of ~19:05):** on the level "one clone missed", at least half of the affected karyotypes are flagged; the capture-weight levels serve the share of false flags and fit robustness, and their share flagged is shown beside. Before the amendment the row read: at the strongest bias level and with one clone missed, at least half of the affected karyotypes are flagged (**(v4)** "half" is a judgement with no evidence behind it; S1 may tighten it) | the flag and form S-b are dropped; the range can go on |
| S-G4 | Reported, not a pass rule: how often the range excludes the default's centre, by interval | — |

The exploratory look of section 2 suggests S-G4 will be high at short intervals; that is why it is
not a pass rule.

### 17.5 Stage 2: measures and ceiling

- **S7. Measures** (in `R/kn_measures.R`, fixed in D1's note before any fit).
  - **Riser:** a karyotype with no cell at the first time point and at least 3 cells at the second
    (**(v4)** draft: karst's `major_count` of 3, `R/sparse-joint.R` line 35; "beyond the prior" used at
    most 2 and at least 5 for majors, its `R/bp_measures.R`; the note fixes the count before any fit).
  - **Start error:** the fitted log expected count at the first time point minus the true one, for
    risers.
  - **Riser recovery:** over pairs of a riser and the modal major, Σ Δp Δr / Σ Δr², with Δ the
    difference of the rates (fitted p, true r). At least 5 pairs, else missing. 1 is exact.
  - **Major-level recovery,** as in "beyond the prior", where it can be defined.
  - Unit, interval and pairing as in D1.
- **S8. Ceiling runs.**
  - B7b alone (true start, default prior) on D4's data sets, beside the default and the crossings
    that D2 already has.
  - The default and B7b on the development bias arm: what unfair first samples cost the default,
    and how much of it the true start gives back.
- **Rule for the start to go on** (fixed now). All must hold:
  1. S-G1 held at G-A;
  2. in at least one group (interval 11 or 26 days × rate class), B7b's paired gain over the default
     in riser recovery has a median of at least 0.10 with its interval above 0;
  3. the gain does not fall below 0.05 with every prior oracle on (O-all).
  - If it fails, the start closes with its ceiling table as the record, and B7b stays what it was in
    draft 1: a crossing control.

### 17.6 Stages 3 and 4: forms, checks, criteria

- **S9. Design note.** At most two forms are developed and one is kept.
  - **S-a, range prior.** For a state seen only later, the prior of its log expected count at the
    first time point is placed inside the back-projected range, by a rule the note fixes (centre
    and spread), in place of the later frequency.
  - **S-b, range prior with a relaxed zero.** S-a, and for a flagged karyotype the zero at the first
    time point is not taken at face value. The note fixes how (for example: its start is free
    above the detection limit) and shows that nothing is estimated from all counts together.
    Developed only if S-G2 and S-G3 held.
  - **S-out, an output,** reported with any fit: per karyotype the range, the class and the ratio to
    the later frequency; per data set whether any karyotype is flagged. It changes no fit.
  - The note states how each form enters the Laplace approximation and what it does when the bounds
    are missing (it must then equal the default).
- **S10. Patches and audit.** On the db9893c export, as every model change (section 3).
- **Checks of every start form** (as D8):
  - identity: with the option off, bit-identical to the base build on the HPC image;
  - modes: the multi-start check, with D8's limits;
  - crossed: the form keeps at least half of its gain with O-all on. A prior form must likewise keep
    half of its gain with B7b on (already in D8);
  - no loss on fair data: criteria N-a to N-c of section 8.4 on the development half.
- **S11, S12.** Development, crossing and combination run in DE8 and DE9, and confirmation in DE10,
  under their rules.
- **Criteria at confirmation** (fixed now; a note may tighten them):

| Id | Criterion | Sealed data |
|---|---|---|
| G-S | Riser recovery: paired gain over the default with a median of at least 0.10 and its interval above 0, in the groups where the start went on | two-time-point designs at 11 and 26 days, fair arm |
| F-S | Only for a configuration with S-b, or to call S-out usable: S-G1, S-G2 and S-G3 hold on sealed data | fair and bias arms |
| N-a to N-f | As section 8.4 | as there |
| N-g | On the bias arm: RMSE ratio to the default at most 1.02 at distances 0, 1 and 2 | bias arm |

### 17.7 Limits, stated before any result

1. **A strong driver can look like a sampling problem.** A clone that rises fast because of a large
   one-step effect is flagged when the cap is below that effect. A loose cap avoids this and makes
   the range wide. This trade-off decides the package; S5 measures it without a fit, on driver data
   among others (rule S-G2).
2. **The range helps where intervals are short and rates low.** At the rate 0.01 production alone can
   explain a rise, and at 70 days growth can. The tables are given by rate and interval so that
   this is seen, not averaged away.
3. **The bounds are assumptions.** The fit becomes only as good as they are. Division counts are
   poorly known for patient tumours. The r1 control shows one wrong bound; others are not tested.
4. **(v4) S-b is close to a noise term,** which section 3 forbids when it is estimated from the counts.
   S-b is therefore narrow, tied to an outside bound, and developed last.
5. **The simulated bias is a stand-in.** Capture weights per clone are not a spatial model. A flag
   that works on them has not been shown to work on real spatial structure.
6. **The start competes with the prior** for the same counts ("beyond the prior": with the true
   start, knowing the driver adds almost nothing at the majors). The crossed checks and the
   overshoot rule of DE9 exist for this.
7. **More configurations, more chances of a lucky pass.** Up to four are judged; the report says so.

### 17.8 Data and isolation

- Development reads simulations, the cards and the literature only. No step of package S opens a
  real data file. Real data return in package F, on a frozen configuration, with Tao's approval.
- **(v4)** S5a reads, of the two finished simulation studies, only their development data sets with
  their stored truth and their development tables (`dev/beyond_prior_20261205_0433/results/step3/dev/`,
  TB-D 612 and TB-O 168 development; the driver study's TB-D files named in S5a's brief). It never
  opens `dev/beyond_prior_20261205_0433/results/step3/confirm/`, TB-D2 (`drv2_*`, seeds
  105001-105015), the held-out half of TB-O, or any table that pools real data. These reads, and the
  reports `REPORT_final.md` and `REPORT_step1.md` that section 2 cites, lie outside RULES_Ver2.md
  3.1: they need Tao's written instruction, recorded in section 16 and in `isolation/RULES_Ver3.md`
  3.1. S5a does not start before both exist (section 14.2, P8).
- S5b and every later step read the development half only. The sealed half, bias arm included, is
  read once, at confirmation.

## 18. (v2) State on 2026-12-07 and what comes next

### 18.1 Done

| Item | Result | Record |
|---|---|---|
| Package A | Rules (version 2), sealed register and guard, Salehi time-point summary, ledger; audited | `isolation/`, `cards/`, `log/A*.md` |
| Package B | Survey, cards, data-set table, design ranges; verified and audited | `survey/`, `cards/DESIGN_RANGES.tsv` (975f5342) |
| C1–C6 | Definition, generator in both ABMs (K1–K6), independent reference, qualification measures, design (version 4.1), tables (version 4), audits | `landscape/`, `design/`, `log/C*.md` |
| Pilots | Timing pilot; span check; literature-rate pilot: outcome C, 9 of 10 columns spanned; start days 30 and 60 | `results_hpc/pilot/` |
| Fast ABM-alfak | Patch with identical output: 71 of 71 short settings and 42 of 42 full populations; in the main build | `sideline_alfak_lit4/` |
| Truth validity | No karyotype with a division probability above 1 per step in 728 literature-rate and 182 r1 pilot populations (largest 0.83 by day 312) | `design/phi_all_check/` |
| Gates in `_main` | Build, source, matched scale, K1 replay (20 of 20), tables | jobs 24548540, 24548570, 24548571, 24548572, 24548577 |
| Populations | 3,560 of 3,560 completed, 0 failed, 215.9 CPU-hours | jobs 24588515, 24590524, 24590866, 24591123, 24591378 |
| Replay gate | 109 of 109 regenerated populations identical | jobs 24730820, 24807580 |
| C8 phase 1 | Q1 met in 12 of 12 conditions (lowest 13 of 15 landscapes), Q2 in 18 of 18, Q3 in 15 of 15; the scripts for Q4, Q5, span and validity pass their 34 checks | `results/qualification/`, `log/C8.md` |
| Identity of the originals | 8 of 8 finished original ABM-alfak lit4 results identical to their fast copies | `log/MAIN.md` |

Q1–Q3 still need their number check by another model (with the report, C8 phase 3).

### 18.2 Running or held

| Item | State |
|---|---|
| Original ABM-alfak lit4 tasks | 34 running; Slurm ends them by 2026-12-08 11:00. Each one that finishes is compared; any difference stops the work (section 13). |
| Data-set probe 24877151 (22 rows) and its monitor 24877152 | Held by the cluster fault. Left as they are; Slurm removes them at their deadline. A new probe is submitted after the maintenance. |

### 18.3 Next, in order

**Now, on the Mac, once Tao says go** (no fit, no HPC):

| Order | Step | Depends on |
|---|---|---|
| 1 | S1 definition note; S3 bounds table; S6 note of the bias arm (the three together) | Tao's go |
| 2 | S2 audit of S1; audit of the S6 note | S1; the S6 note |
| 3 | S4 code and tests, then its audit; S6 tables and data-set code, then their audit (one after the other: both change code) | S2; the audited S6 note |
| 4 | S5a truth check on stored data | S4; **(v4)** P8: Tao's written instruction and `isolation/RULES_Ver3.md` |
| 5 | A4b ledger rows | S1, S3, S6 |
| 6 | While the login node answers: compare each original lit4 result that finishes before 2026-12-08 11:00 | — |

**After the maintenance (2026-12-11 18:00), on the HPC:**

| Order | Step | Depends on |
|---|---|---|
| 7 | Launch test (1 hour, 1 CPU) and the account check | the cluster |
| 8 | Final comparison of the original lit4 results; sacct record of jobs 24123855 and 23730334 | 7 |
| 9 | Data-set probe (22 rows of the two largest lit4 populations, 16G); the memory tier is at least 1.5 times its peak and at least 8G | 7 |
| 10 | The 39,160 data sets, one array, with the monitor; about 200 tasks checked | 9 |
| 11 | The bias-arm data sets | 10 (shares the cores), S6 audited |
| 12 | S5b truth check on the development half | 10, 11, S4 |
| 13 | C8 phase 2: Q4, Q5, span and validity on the development populations and data sets | 10 |

**Then, on the Mac:**

| Order | Step | Depends on |
|---|---|---|
| 14 | C8 phase 3: `report/QUALIFICATION.md`, then the check of its numbers | 13 |
| 15 | Tables of S5 against the rule of 17.4 | 5, 12 |
| 16 | MAP: the step map updated | — |
| 17 | Gate G-A review, from the code and the tables | 14, 15 |
| 18 | **Report to Tao and stop.** With it: P1–P7 of section 14.2. No fit before Tao confirms. | 17 |

## 19. (v2) Where each step runs

| Where | What | Limits |
|---|---|---|
| Mac | Notes, audits and reviews; tables and code with their tests; truth checks on small or stored data (S5a, C8 phase 1); reports and their number checks; gate reviews; the ledger; the step map | At most 2 heavy R processes. About 12 GB of free disk: no populations, no fit results are copied here beyond summary tables. A running Rscript's files are never edited. |
| HPC | Everything that makes or reads populations, data sets, fits or forecasts: builds and identity checks; all arrays (C7, bias arm, D4, S8, E2, E4, D8, DE8, DE9, DE10); truth checks over the whole development half (S5b, C8 phase 2); resource records | Rules of section 12. Nothing before the launch test of 2026-12-11 or later has passed. |
| Both | A step whose code is written and tested on the Mac and run on the HPC (C7, S6, D2, E2, D6, E6, S10) is synced to `_main` only after its audit. | The population code hash and the manifests of frozen tables are checked after every sync. |

Until the maintenance ends, only the Mac rows can move. They are steps 1 to 6 of section 18.3.

## 20. (v2) Changes from draft 1

| Section | Change |
|---|---|
| Title, status | Version 2; waits for Tao's go |
| 0 | Table of the later instructions |
| 1 | Goal 7, starting abundance |
| 2 | "Beyond the prior" finished, with its outcome; how the default and alfak set the start; the exploratory looks of 2026-12-07; the literature rates |
| 3 | Outside bounds are external values; the β of the fits is open; the initial state is no longer left out; free disk |
| 4 | Package S in the package and stage tables; relation to the other studies rewritten |
| 7.3 | Rates and start days as decided on 2026-12-06; the frozen observation designs; the bias arm |
| 8.1, 8.2 | L2 open (P2); B7b alone as a variant; D4's populations open |
| 9.2–9.4 | β and rate classes open; combinations of D, E and S; K*-start; goal 7; up to four configurations |
| 11.1 | The Fable limit; Fable effort; who ran the finished steps |
| 11.2 | Columns "Where" and "State"; steps A4b, MAP, S1–S10 added, S11 and S12 inside DE8 and DE10; report steps renamed REP-2 and REP-4; D3 also audits S7 |
| 12 | The three HPC folders; the true maintenance window; the cluster fault and the launch test; sizes as designed and as made |
| 13 | Three stop rules |
| 14 | Decisions since draft 1; what waits for Tao (P0–P7) |
| 15 | `PLAN_Ver2.md`, `start/` |
| 16 | Log entries to 2026-12-07 |
| 17–20 | New |
| **Version 3 against version 2** | Fable 5.2 may run at xhigh: D2, D5 and E5 keep draft 1's xhigh and P5 is closed; S1 and S9 raised from high to xhigh. Changed: title, status and header, sections 0, 11.1 (point 9), 11.2, 14.1, 14.2, 15, 16, 20 |
| **Version 4 against version 3** | The corrections of review REVIEW-V3 (`log/REVIEW_V3.md` section 6). C1: the closed form cited from the code. C2: how the default sets the start, corrected to the code. C3, C6, C8: origins written out. C4, C5: the alfak statements labelled as not verifiable inside the allowed roots. C7: the rate row named. C9: limit 4 reworded. C10: the reads of S5a bounded, and made to wait for P8. C11: no bound from test data. C13: a number made exact. C14: this table. Following from them: the pointer to a report under `doc/` removed from section 2; the bias spreads and "half" in S-G3 labelled as judgements; title, status and header; sections 0, 11.2 (S5a), 14.1, 14.2 (P0 closed; P8–P10 added), 15, 16, 18.3, 20 |
- 2026-12-11 10:39. V-alfak (Sonnet 5.5 medium, log/V_alfak.md; jobs 24939110, 24939114, 24939120, 24939127, 3 s each): the five bullets of section 2 on alfak's start are CONFIRMED with benchmark_rc's alfakR 0.0.1.0 (rc image, read only); their label "not verifiable inside the allowed roots" is replaced by "verified 2026-12-11 (V-alfak)". Wording corrections that hold from now on: bullet 2, fits run on bootstrap resamples of the counts; bullet 4, "one cell" means frequency 1/n0 (default n0 = 1e5), not one cell of the sample. Checked by the main session (source lines in log/V_alfak_work/).
- 2026-12-11 11:43. Tao: "Yes, continue" on S5a's data path: the TB-D development data sets under dev/driver_landscape_20261204_1610/results/step1/datasets/ and the TB-O development data sets under dev/beyond_prior_20261205_0433/results/step1/frame/tbo/ (the 780 files named by the development task table) are allowed reads for S5a and its checks, within RULES_Ver3 3.1. The never-read list is unchanged.
- 2026-12-11 18:01. Tao chose A for the sealed half (chmod has no effect on the SMB/NFS share /lab_crd): the seal is the code guard (kn_guard, isolation/SEALED.tsv) plus the rules, and a sha256 manifest of every sealed file (populations, fair data sets, bias data sets of the sealed split) is recorded now and checked first at confirmation. It proves no change, not no read.
- 2026-12-11 21:52. Tao, on the G-A report (log/G-A.md, verdict PASS WITH CONDITIONS): "Start as recommended". Decisions, all as the main session recommended: Q1 package S closes (B7b kept only as a crossing control); Q2 S8 is not run; Q3 P1 = B5 (beta 5e-5 by default plus a true-beta oracle arm; D's levels judged in the oracle arm, E's deficit map in the default arm); Q4 P2 as proposed; Q5 P3 = main populations judged, r1 shown beside, E4 groups {r1, lit1-2, lit3-4} x 4 sets, lit4 out of the gain criteria but kept in no-loss and fit-health; Q6 P4 = RMSE route at distance 1; Q7 large fit arrays bundled (20-60 min per task, one record per fit), amending section 12; Q8 the 16 auto-memory index lines holding real-data findings moved to a file that is not auto-loaded (memory/realdata-findings-index.md; memory notes not opened); Q9 a shared development-only split guard for every stage-2 runner; Q10 the 9 superseded ledger rows get appended "superseded" rows, originals unchanged; Q11 the S5b dry leftovers on _main are deleted. Stage A of the close-out starts (log/MAIN.md); stage 2 starts only after Tao confirms PLAN_Ver5.
