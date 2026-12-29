# PLAN_TRJ: trajectory and landscape check of the KARST default against alfak (line TRJ)

Written by the planning session (claude-fable-5-2), 2026-12-18. Approved by Tao, 2026-12-18 ("Use only the development half,
follow the recommendations for the other three items"). STUDY = `dev/karst_next_20261205_1433/`; every path is relative to it. Simulated development
data only. This plan is not edited after approval: a change is a new file `PLAN_TRJ_AMENDMENT_<n>.md`.

## 1. The question and what is delivered

**Question.** With the default prior and default settings, does KARST fit a karyotype landscape that is
"relatively correct", judged in two ways, and how does it differ from alfak-dev and alfak-main?

1. **Analysis 1, trajectory.** The fitted landscape is run forward by one common ABM engine from the last input
   time point. At each later time point the forecast is compared with what was observed at the same day
   (correlation, similarity).
2. **Analysis 2, landscape.** The fitted landscape itself is compared with the true fitness (numerical accuracy
   and directional accuracy).

**Delivered.** `report/REP_TRJ.md` with figures: both analyses by landscape type, missegregation rate and input
case, and one combined table that states how the KARST default performs relative to alfak-dev and alfak-main.

**Not in scope.** No non-default prior, no oracle variant (O-L1, O-L1b, O-L1c, O-L1d, B7b), no change to the
karst package, no new method, no real data, no sealed data. This line decides nothing for O-L1e, L2d or stage 3.

## 2. Tao's decisions (2026-12-18)

| # | Decision |
|---|---|
| T1 | Development half only. The sealed half stays sealed; the types that exist only there (families T and S, M-X) are not reported |
| T2 | Two β arms, as package E: the **default arm** (β = 5e-5 in fit and forecast) is the main reading; the **oracle arm** (the population's generating rate) stands beside |
| T3 | The series is the 8 time points 26 days apart at 220 cells. The later days T0 + 193, 208, 252 are not used |
| T4 | lit4 is included |
| T5 | Three input cases (section 3.3); in the 4-time-point case KARST is run with all three series methods |

## 3. Definitions (the design note may tighten them, not loosen them)

### 3.1 Populations

Every development population: 1,600 populations on 300 base landscapes and 61 conditions (DESIGN.md section 1),
both generators (`abm_karst`, `abm_alfak`), the rate levels lit1, lit2, lit3, lit4 (main populations, 1,220) and
r1 (controls, 380). All rows come through `kn_dev_rows`; step 0.2 re-derives every count of this plan that way.

Landscape types (DESIGN.md section 2), 6 in the development half:

| Type | Conditions | What it is |
|---|---|---|
| M-G controls | 5 | one GRF with a single wavelength (0.2, 0.4, 0.8, 1.6), and the flat landscape `N-flat` |
| M-G global | 3 | J = 2, 3, 4 GRF components mixed the same way everywhere |
| M-G patchy | 18 | J = 2, 3, 4 GRF components in patches; patch level 2, 4, 8; gradual or sharp boundary |
| M-G variants | 3 | three variants of `MG-J3-P4-g` (continuous, equal heights, matched strength) |
| M-F | 20 | families A, E, D, P, K: two pure levels and their two patchy mixtures each |
| M-D | 12 | a driver layer (chr, ctx, iso; ×1.3, ×2) on the background `G-w0p8` or `MG-J3-P4-g` |

`N-flat` is reported on its own (it has no fitness differences to recover).

### 3.2 Time points

tp1 to tp8 of a population are the days T0 + 26 (k − 1), k = 1..8 (T0 = 30 or 60 by base landscape), at depth
d2 = 220 cells. These are the columns of its `S8-d2` data set. Shared days hold the same cells in every design
(DESIGN.md 7.4), so `T2-i2-d2` = tp1, tp2 and `S4-d2` = tp1..tp4 of the same series. The note states how this
identity is checked (item R2).

### 3.3 Input cases

| Case | Input time points | Data set | Last input day (cutoff) | Trajectory time points | Days ahead |
|---|---|---|---|---|---|
| A | tp1, tp2 | the existing `T2-i2-d2` data set | tp2 | tp3..tp8 (6) | 26, 52, 78, 104, 130, 156 |
| B | tp1, tp2, tp3, tp4 | the existing `S4-d2` data set | tp4 | tp5..tp8 (4) | 26, 52, 78, 104 |
| C | tp1, tp4 (tp2, tp3 unused) | columns 1 and 4 of the `S4-d2` data set (a derived view, no new draw) | tp4 | tp5..tp8 (4) | 26, 52, 78, 104 |

- In case C, tp2 and tp3 are neither input nor trajectory.
- **Common trajectory points:** tp5..tp8 exist in all three cases. B and C have the same start and the same
  horizons, so B against C isolates the two middle time points. A reaches tp5..tp8 from an earlier start
  (78 to 156 days ahead): A against B or C mixes "more input" with "shorter horizon", and the report says so.

### 3.4 Methods and fits

| Method | Call (as package E's `R/kn_e2_fit.R`, sourced, never edited) | Cases |
|---|---|---|
| KARST default | karst 1.1.4 rc2 (db9893c, package E's library on RED): `fit_sparse_joint(counts, dt = diff(times), beta)`, every other argument at its default; `as_alfak(minobs = 10, nboot = 500, n0 = 5e4, nb = 2e6, correct_efflux = TRUE, first_time = times[1], xval = FALSE, seed)` | A, C: two time points. B: `series = "anchored"` (the default of the rc round), `"pairwise"`, `"state_space"`: three fits |
| alfak-dev | alfakR f93b2d2, package E's call | A, B, C |
| alfak-main | alfakR 4ad82b0, package E's call | A, B, C |

- **Arms.** Default arm: β = 5e-5 in the fit (`pm` for alfak) and in the forecast, all 1,600 populations. Oracle
  arm: β = the population's generating rate, the 1,220 main populations. At r1 the two arms are the same runs.
- **Reused, not refitted:** package E's fit records of `T2-i2-d2` (case A, three methods) and of `S4-d2` (case
  B: KARST anchored, alfak-dev, alfak-main), both arms. They are read through the guard and identified by id and
  sha256.
- **New fits:** case B pairwise and state_space (KARST); case C (three methods).
- In case B, KARST anchored is "the KARST default" of the main reading; pairwise and state_space stand beside it
  and are compared with it.

### 3.5 Forecast, references, targets

- **Engine:** package E's common engine unchanged (`kn_e2_engine`: alfak-dev's `predict_evo`, ABM, package E's
  settings, 5 replicates, seeds shared by every method, arm and case of a population where the start is the same;
  the note fixes the seed keys). One run goes to the farthest trajectory day and reports at every trajectory day.
  Start: the cells observed at the last input time point at depth 220 (case A: tp2; cases B and C: tp4).
- **References, per case and arm, as E1 section 3:** "no change" (Q = the parent), the neutral reference, the
  true-landscape reference (at the generating rate, one run for both arms).
- **Targets at a trajectory day:** (i) the observed time point, the 640-cell draw of that day (E1's target draw);
  (ii) beside, its 220-cell subsample, which is the `S8-d2` column of that day; (iii) the whole true population.
  A day on or after the population's first truth-invalid day is not scored (E1 section 5).

### 3.6 Analysis 1: trajectory measures

Unit = (population, case, arm, trajectory time point). Per unit and method, on the support S_h of E1 1.1:

| Measure | Definition | Role |
|---|---|---|
| Change correlation | Pearson correlation over S_h of the forecast change (q − p) with the observed change (y − p); p = the parent's frequencies, y = target (i) | **primary (correlation)** |
| Cosine similarity | cosine of q and y (E1 2.3) | **primary (similarity)** |
| Log score | LS(Q; T_h) against the whole true population, ε = 0.01 (E1 2.1) | **primary (link to package E)** |
| Frequency correlation | Pearson and Spearman of q with y | beside (it is high for any method when the population moves little) |
| Overlap, Euclidean, Wasserstein W1(Q, Y) | E1 2.3, 2.4 | beside |
| Angle of the centroid change; ratio of forecast to observed distance moved | E1 2.2, 2.6 | beside |
| Wins against "no change" | E1 2.3 | beside |
| Fig. 2d rank correlation | E1 2.5, per trajectory point | beside |
| The same measures against targets (ii) and (iii) | | beside |

Every paired difference is written so that **a positive value means the first member is better**, also for
measures where lower is better (the sign is flipped there). The note fixes the formulas, the treatment of a
zero change vector, and which measures are primary, before any result exists.

Trajectory summary of a data set: the mean of a measure over its scored trajectory points; also on tp5..tp8 only.

### 3.7 Analysis 2: landscape measures

Per fit, against the true fitness, with D1's audited code (`design/D1_MEASURES.md` section 3; functions `km_*`):

| Kind | Measure | Where |
|---|---|---|
| Numerical | RMSE; RMSE relative to predicting zero; Pearson and Spearman correlation | observed karyotypes (distance 0), one-step and two-step neighbours (distances 1, 2); D1 3.5 |
| Directional | sign accuracy of the fitness difference over pairs one copy apart (D1 3.5, edge scores); R-large, the recovery slope of large steps (D1 3.2); edge RMSE relative to zero | the same node table |

- The node table of a data set is fixed before any fit, per case (the observed karyotypes differ by case).
- For comparisons between cases: also on the nodes scored in all three cases of a population (common support).
- **Primary:** RMSE relative to zero at distance 0 and at distance 1 (numerical); sign accuracy (directional).

### 3.8 Comparisons, statistic, labels

| Family | Pairs (first member − second) | Read |
|---|---|---|
| M (methods) | KARST − alfak-dev; KARST − alfak-main; per case (A, B with KARST anchored, C), per arm | **main** |
| S (series, case B) | pairwise − anchored; state_space − anchored (KARST); each of the three − alfak-dev, − alfak-main | beside |
| C (cases, within a method) | B − C on tp5..tp8 and on the common nodes; B − A and C − A on tp5..tp8 (confounded, 3.3) | beside |
| R (references) | each method − no change, − neutral; the true landscape − each method (headroom) | beside |

- **Statistic (E1 section 7):** per base landscape the mean of the paired unit differences; over base landscapes
  the median; 95% percentile interval from 10,000 resamples of whole base landscapes. Fewer than 6 base
  landscapes in a cell: `not evaluable`.
- **Labels:** `better` (interval above 0), `worse` (interval below 0), `unclear`, `not evaluable`. For the log
  score the headroom Γ and D / Γ are written as in stage F.
- **Cells:** landscape type (6, `N-flat` apart; M-F by family and M-D by driver kind beside); rate (lit1, lit2,
  lit3, lit4, r1; lit1-3 pooled beside; r1 never pooled with lit); case; arm; trajectory point (pooled, each one,
  tp5..tp8); generator beside.
- **Main reading:** family M, default arm, landscape type × rate × case, trajectory points pooled, the primary
  measures of 3.6 and 3.7.
- **Combined table (the answer):** one row per landscape type × rate × case with the labels of analysis 1 and of
  analysis 2 against each alfak build side by side, and counts of rows where both agree. It is descriptive: no
  new test is made from two labels.
- Units are complete cases for the members of a pair; the counts lost by each member are shown (alfak fits fail
  on some data sets).

### 3.9 Identity and reproduction, before any value is read

| Item | Check |
|---|---|
| R1 | The TRJ wrapper reproduces package E: on a fixed sample (the first population of each type × rate cell in SHA-256 order of `karst_next\|trj\|repro\|<population_id>`, 30 populations) the KARST default fit of `T2-i2-d2` and its forecast at package E's horizons (11, 26, 70) equal the stored records bit for bit |
| R2 | Case A's counts equal columns 1, 2 of `S4-d2`; case C's equal columns 1, 4; the trajectory days' 220-cell counts equal the `S8-d2` columns |
| R3 | Determinism: one task run twice gives the same record |
| R4 | A KARST anchored fit of `S4-d2` made by the TRJ wrapper equals package E's record on the sample |
| I1 (information) | Whether the trajectory run's value at +26 days equals package E's 26-day record (the ABM may depend on the reporting days); reported, not a pass rule |

## 4. Expected counts (planned; the note and step 3.1 make them exact)

| Quantity | Default arm | Oracle arm | Total |
|---|---|---|---|
| Populations | 1,600 | 1,220 | |
| Reused fits (A: 3; B: 3) | 9,600 | 7,320 | 16,920 |
| New fits (B: 2; C: 3) | 8,000 | 6,100 | 14,100 |
| Forecast runs per population (A 5, B 7, C 5, references included; the true-landscape run is shared by the arms) | 17 | 14 | |
| Forecast runs | 27,200 | 17,080 | 44,280 |
| Trajectory units per population (A 6, B 4, C 4) | 14 | 14 | |

## 5. How the main session works

- **Main session: Opus 5.5 · high. It dispatches; it does not author.** It writes each step's brief
  (`briefs/TRJ_<step>.md`, saved before the agent starts), starts each agent with exactly the model and effort of
  section 6, checks what comes back (receipts, hashes, counts, verdicts), keeps the logs, writes the gate notes
  and talks to Tao. The author of a step never audits it.
- **One Opus or Fable agent at high effort or above at a time in this line.** A Sonnet or Haiku agent may run
  beside it when the two write different new files. Steps that change code run one after another.
- If Fable 5.2 is unavailable, its step runs on Opus 5.5 · xhigh by an agent other than the step's author; the
  substitution is logged.
- **Briefs are narrow:** the files and sections to read, the output files, the checks, `briefs/COMMON.md`. Every
  agent does its own start check and writes `log/TRJ_<step>.md`.
- **Own logs, because line L2d works in the same folder:** `log/TRJ_MAIN.md` (every step, with the time from
  `date`), `log/TRJ_LEDGER.tsv` (numbers and decisions, ids `TRJ-1`, `TRJ-2`, ...), `log/TRJ_hpc_estimates.md`,
  `log/TRJ_hpc_actual.md`. This line does not write `log/MAIN.md`, `isolation/LEDGER.tsv`, `log/hpc_estimates.md`
  or `log/hpc_actual.md`. `log/VIOLATIONS.md` is shared: one appended row when a rule is broken, nothing else.
- **New files only.** Prefix `kn_trj_` in `R/`, `trj_` in `hpc/`, `TRJ_` in `briefs/` and `log/`. No file of
  package E, of O-L1e or of L2d is edited; package E's code is sourced. No change to the karst package, no
  commit, no push.
- **Isolation:** `briefs/COMMON.md` and `isolation/RULES_Ver3.md` hold. Any table with a `split` column is read
  only through `R/kn_split_guard.R` (`kn_dev_rows`), header included. Rules 1 to 10 of PLAN_Ver5 section 5 hold
  for every new script; every script that reads a population, a data set, a fit or a forecast is audited before
  it is synced and before it reads anything (step 2.6).
- **HPC:** RED, `source hpc/study_path.sh`, Slurm through a login shell. Everything that computes goes through
  sbatch: qos xxlarge, one fit or one forecast per task, no throttle, an add-hours monitor in qos small for 3
  days with every array, memory tiers 128G → 256G → 512G → 1000G, NODE_FAIL never resubmitted. No CPU-hour cap
  and no approval: the estimate is written before a submission, the sacct use after, and Tao is told in chat
  what was submitted. Login nodes: sbatch, squeue, sacct, short single-core checks, file sync. Sync is add-only,
  dry run first. Results on RED under `<KN_OUT>/run2/trj/<label>/`; unit tables stay on RED; only summary tables
  are mirrored to `results_hpc/trj/<label>/` (under 20 MB per label, with `mirror.sha256`).
- **Mac:** `df -h` before writing; below 300 MiB free is a stop. At most 2 heavy R processes.

## 6. Steps

### Phase 0: start (no record is read)

| Step | What is done, and how | Check | Model · effort |
|---|---|---|---|
| 0.1 | Start of the line. The main session checks `shasum -a 256 PLAN_TRJ.md` against the start prompt; writes its start check (does the memory index in its context hold a line with a finding from real data: kind only) and Tao's approval with the hash into `log/TRJ_MAIN.md`; opens `log/TRJ_LEDGER.tsv` with rows for T1 to T5 and for the judgement values of section 3; confirms git HEAD `db9893c1`; `df -h` | Hash equal; start check "no"; else stop | Main: Opus 5.5 · high |
| 0.2 | Development counts through the guard. A short R script `R/kn_trj_counts.R` (boot guard, `kn_split_guard_start`, `kn_dev_rows` on the design tables; it reads no population, data set or record) writes `log/TRJ_counts_dev.tsv`: populations and base landscapes by type × condition × rate × generator, the data-set ids of `T2-i2-d2`, `S4-d2`, `S8-d2` per population (counts only in the log) | Totals equal section 3.1 and section 4 (1,600; 1,220; 300; 61). A difference is corrected in the ledger and told to Tao in chat, not a stop | Sonnet 5.5 · medium (script); Haiku 5.5 · low (run, hashes) |
| 0.3 | First price. From `log/hpc_actual.md` and package E's submission logs (read only): CPU time per fit by method, design and rate level, and per forecast run by rate level; scaled to section 4's counts and to the longer horizons. Written to `log/TRJ_hpc_estimates.md` as estimate 0 | The estimate names its source lines | Haiku 5.5 · low |

### Phase 1: design note (fixed before any code)

| Step | What is done, and how | Check | Model · effort |
|---|---|---|---|
| 1.1 | Design note `design/DT_TRJ.md`. It makes section 3 exact from the code and the specifications, reading no record: (a) names, ids and keys of the case data sets, fits, forecasts and targets, with their own variant names so that no TRJ record can be taken for a package E record (as `design/D1e_FORECAST.md` section 2); (b) how case C's data set is derived and how R2 is checked; (c) how the wrapper is built from package E's code without editing it (two roots: package E's records read from `<KN_OUT>/run2`, TRJ records written under `<KN_OUT>/run2/trj/<label>`; pattern `R/kn_l1e_fc_task.R`); (d) the trajectory target record (E1 10.1 extended to the trajectory days), and from which stored objects the 640-cell draw, the 220-cell time point and the true population of a trajectory day come (from `R/kn_run2_truth_lib.R`, `R/kn_e2_forecast.R`, `design/RECORD_SPEC.md`, DESIGN.md 7.4 and 9); (e) every formula of 3.6 and 3.7 by E1 or D1 section, with the new ones (change correlation, Pearson) written out and their edge cases; (f) the node tables and the common support; (g) cells, statistic, labels, smallest numbers, the combined table; (h) items R1 to R4 and I1, the sample; (i) seeds; (j) output schema, expected counts, paths on RED; (k) the estimate method; (l) a list of open points, each with a default | Every definition computable from RECORD_SPEC fields, E1 and D1 sections; nothing loosened against section 3; no record read | Fable 5.2 · high |
| 1.2 | Independent review of the note by another agent. Given: the note, this plan's sections 2 and 3, E1 sections 1 to 3, 6, 7, 10, D1 sections 3, 7, 8, RECORD_SPEC sections 1, 2, 4, 6, 7, the headers of `R/kn_e2_fit.R` and `R/kn_e2_forecast.R`. It checks pairing and identity, the orientation of every difference, the complete-case rule, the confound of 3.3, whether any rule has a built-in preference for a method, and that the primaries are fixed | Verdict PASS, PASS WITH CHANGES or FAIL in `log/TRJ_1_2.md`. Changes go back to the author of 1.1 | Opus 5.5 · high |
| 1.3 | Fix round by the author of 1.1 (revision kept beside the old one as `_r0`); re-check of the changed points | Re-check PASS | Fable 5.2 · high (fix); Sonnet 5.5 · medium (re-check) |
| 1.4 | **Stop S-T1.** The main session writes `log/G-TRJ-1.md`: a one-page summary of the note (the primaries, the targets, the label rule, the open points with their defaults, the counts, the estimate) | **Tao confirms or changes.** Nothing of phase 2 starts before | Main: Opus 5.5 · high; Tao |

### Phase 2: code and tests (one step after another; new files only)

| Step | What is done, and how | Check | Model · effort |
|---|---|---|---|
| 2.1 | `R/kn_trj_lib.R` (pure functions: names, cases, keys, identity checks, measures of 3.6 and 3.7 that are new, cells, statistic, labels, table writers; E1's and D1's functions are sourced and called, not copied) and `R/kn_trj_make_tasks.R` (through the guard, from the frozen design tables and package E's task tables: the fit table, the forecast table, the target table, their counts and manifest). Tests in `R/tests/test_kn_trj.R` on synthetic records | Unit tests with mutation tests that fail as they should; counts of the tables equal the note | Sonnet 5.5 · high |
| 2.2 | Fit side: `R/kn_trj_plugins.R` registers the fit plug-ins from package E's `kn_e2_run_karst` and `kn_e2_run_alfak`, given the case's time-point columns. `kn_e2_run_karst` fixes `series = "anchored"`; for pairwise and state_space the plug-in extends it the way `R/kn_d2_fit.R` (`kn_d2_extend_e2`) does, changing that one statement and nothing else; `R/kn_trj_task.R`, a marked copy of the runner with two roots (as `R/kn_l1e_fc_task.R`), `--code-hash` mode, refusal of `KN_SUPERSEDE` | Tests: with `series = "anchored"` the extended function gives package E's function output bit for bit on a synthetic data set; the extension differs from the original in that one statement only (checked on the deparsed body); every write lands under the TRJ root | Sonnet 5.5 · high |
| 2.3 | Forecast and target side: the forecast plug-ins (methods and the two references) call `kn_e2_engine` with the trajectory horizons of the case; the true-landscape plug-in writes the trajectory target record of the note. `hpc/trj_*.sh` on the pattern of `hpc/l1e_fc_*.sh` (prep, submit, array task, job) | Tests on synthetic populations with a small engine population (`KN_E2_TEST_ENGINE_POP`): horizons, statuses, the target record's fields; a run with package E's horizons equals package E's function output | Opus 5.5 · high |
| 2.4 | Scoring: `R/kn_trj_units.R` (one task per population: identity, then the unit measures of analysis 1 for every member and the per-fit measures of analysis 2 with D1's code; writes `<population_id>__trj_units.rds`) and `R/kn_trj_score.R` (`--check-only`, `--repro`, and the table step: unit table, cells, labels, combined table, counts, checks, manifest) | Tests: every difference oriented as 3.6 says (a mutation that drops a sign flip must fail); labels on made-up cells; complete-case counts | Sonnet 5.5 · high |
| 2.5 | Local tests and static checks: `Rscript R/tests/test_kn_trj.R`; `scripts/kn_static_check.sh`; `Rscript R/kn_split_guard_check.R` on the new runner files; sha256 of every new file into `log/TRJ_2_5.md` | All exit 0 | Haiku 5.5 · low |
| 2.6 | Code-and-isolation audit of every new file that reads a population, a data set, a fit or a forecast, against rules 1 to 7 of PLAN_Ver5 section 5 and against the note, by an agent that wrote none of it, before anything is synced | Verdict in `log/TRJ_2_6.md`; fix round by the step's author; re-check | Fable 5.2 · high (audit); Sonnet 5.5 · medium (re-check) |

### Phase 3: presence check, reproduction, pilot (RED)

| Step | What is done, and how | Check | Model · effort |
|---|---|---|---|
| 3.1 | Estimate 1 into `log/TRJ_hpc_estimates.md`. Add-only sync (`DRY=1` first, with an `EXPECT` list). Static checks again on the HPC copy. `--check-only` by sbatch: presence of every reused fit record with a map (case A and case B, both arms), of every data set and population object the note names, and the first truth-invalid day per population, without reading a value; counts per cell | Counts equal the note. A reused record that is missing: **stop S-T2** (Tao decides: refit it in this line, or leave the population out) | Sonnet 5.5 · low |
| 3.2 | Items R1 to R4 and I1 as a small array on the fixed sample | R1 to R4 equal bit for bit; I1 reported. A failure: **stop S-T2** | Sonnet 5.5 · low |
| 3.3 | Pilot: 60 populations (the first two of each type × rate cell in the same SHA-256 order, so the R sample is inside it), every case, method and arm, fits then forecasts then units, with label `trj_<date>_pilot` | 0 defects; recorded outcomes counted; CPU time per fit and per forecast by rate level. The main session writes estimate 2 from it and tells Tao in chat. No stop if the checks pass | Sonnet 5.5 · low (run); Sonnet 5.5 · medium (reads the pilot's checks and timings) |

### Phase 4: full run (RED)

| Step | What is done, and how | Check | Model · effort |
|---|---|---|---|
| 4.1 | New fits, one fit per task: arrays by method and case, default arm first, then the oracle arm; lit4 in arrays of its own. A failed task goes up the memory tiers; a fit that fails at 1000G is a recorded outcome | sacct states and exit codes into `log/TRJ_hpc_actual.md`. More than 5% failed tasks in an array: **stop S-T2**. NODE_FAIL: wait for the requeue (`sacct -D`) | Sonnet 5.5 · low |
| 4.2 | Forecasts, one run per task: the references first (they write the target records), then the methods; default arm, then oracle arm; lit4-rate runs in arrays of their own | As 4.1. Recorded forecast outcomes of E1 section 6 are counted, not failures | Sonnet 5.5 · low |
| 4.3 | Unit array (one population per task), then the scoring job; the summary tables mirrored with `mirror.sha256` (`shasum -c` on the Mac) | `checks.txt`: identity failures 0, R3 holds, counts equal the note | Sonnet 5.5 · low |
| 4.4 | Actual use from sacct (CPU-hours, wall time, failed tasks) per array into `log/TRJ_hpc_actual.md`; told to Tao in chat | | Haiku 5.5 · low |

### Phase 5: verification

| Step | What is done, and how | Check | Model · effort |
|---|---|---|---|
| 5.1 | Independent recomputation of every main-reading cell, label and combined-table row from the unit table, by another agent with its own code (`R/kn_trj_recompute.R`), on RED by sbatch. It is given the note, not the scorer | Equal after the note's rounding; labels identical. A difference goes to the author of 2.4, then a re-check | Sonnet 5.5 · medium |

### Phase 6: report

| Step | What is done, and how | Check | Model · effort |
|---|---|---|---|
| 6.1 | Figures from the mirrored tables only (`R/kn_trj_fig.R`; PDF, PNG and a `_data.tsv` per figure in `report/TRJ_fig/`): all methods in one panel; panels by case, rate and landscape type, never by method. Planned: (1) trajectory curves of the primaries by trajectory point; (2) paired differences KARST − alfak with intervals by type × rate × case; (3) landscape accuracy by distance; (4) position between the references; (5) the combined table as a tile figure | Each plotted value equals its table row | Sonnet 5.5 · medium |
| 6.2 | Report `report/REP_TRJ.md` (English, short sentences, every number with its file and key): the question; data and cases; analysis 1; analysis 2; the series methods in case B; the cases against each other; the combined table and the statement on KARST default against alfak-dev and alfak-main; what the oracle arm changes; numerical health and procedure; limits (section 8) | The author reads the mirrored tables only | Opus 5.5 · high |
| 6.3 | Number check of every value of the report against the mirrored tables | Verdict in `log/TRJ_6_3.md`; wrong 0 after the fix round | Sonnet 5.5 · medium |
| 6.4 | Independent review of the report's reading by an agent that wrote nothing of this line: does each statement follow from the tables, is a limit missing, is the combined statement stronger than the labels allow | Verdict in `log/TRJ_6_4.md`; changes go to the author of 6.2 | Fable 5.2 · high |
| 6.5 | **Stop G-TRJ.** Gate note `log/G-TRJ.md`: the combined statement, the labels of the main reading, the limits, the actual compute, what is left open | **Tao reads the report.** Then hand-off or closing as Tao says | Main: Opus 5.5 · high; Tao |

## 7. Stops

| Stop | When | What Tao decides |
|---|---|---|
| S-T1 | Step 1.4 | Confirms the note's summary, or changes it |
| S-T2 | A reused record is missing (3.1); an item R fails (3.2); more than 5% of an array's tasks fail (4.1, 4.2) | How to go on |
| G-TRJ | Step 6.5 | Reads the report |
| Standing | A forbidden read; a guard or static-check failure; a start check "yes"; an unresolved numerical defect; free disk below 300 MiB; a definition of section 3 or of the confirmed note that would have to change; anything that would need a sealed row | |

At a stop: write it into `log/TRJ_MAIN.md` (what, why, what Tao must decide), send one phone push as `RELAY.md`
section 3 says, say the same in chat, and wait. An estimate that is exceeded is told to Tao in chat; it is not a
stop (no CPU-hour cap).

## 8. Limits the report must state

- One forecast engine for every method, alfak-dev's `predict_evo`. The comparison is of the fitted landscapes.
  Where the engine is not the population's generator, the true-landscape reference is a ceiling in name only.
- Default arm: at lit1 to lit4 the fit and the forecast use β = 5e-5, 2.2 to 200 times below the generating
  rate, for every method. The oracle arm shows what a correct rate changes.
- Cases A and B/C differ in input and in horizon together; only B against C is a clean contrast.
- Late trajectory points are lost where a population becomes truth-invalid, mostly at high rates; counts by cell.
- Complete cases: alfak fits fail on some data sets; the counts lost by each member are shown.
- Development data only, reused by earlier lines; intervals are descriptive; many cells, no correction for
  multiplicity. The sealed-only types (families T and S, M-X) are not covered.
- Analysis 2's node table is chosen from the observed karyotypes of each case; between cases only the common
  support is comparable.

## 9. Rough compute (to be re-priced at 0.3, 3.1 and after the pilot)

Forecast runs at lit1 to lit3 and r1 rates: about 39,000 runs at about 4 CPU-minutes (stage F measured 2.3
CPU-minutes for a 70-day run; the trajectories are 104 and 156 days) = about 2,500 CPU-hours. Runs at the lit4
rate (about 5,000) cost several times more each; their price is not known before the pilot. New fits: 14,100,
price from package E's records at step 0.3. Planning figure: 6,000 to 16,000 CPU-hours in all.
