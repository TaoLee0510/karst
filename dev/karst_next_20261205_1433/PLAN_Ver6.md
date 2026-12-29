# KARST-next: prior, mixed landscapes, isolated real data, trajectory forecasts (starting abundance closed). Plan, version 6

Study folder: `dev/karst_next_20261205_1433/` (untracked, as all of `dev/`).
Draft 1 was written 2026-12-05 and confirmed by Tao the same day; it is kept unchanged as `PLAN.md`
(sha256 `9944fd9c…`, 820 lines, with its log).

**(v6) Status of version 6: written 2026-12-13 after gate G-B. Not yet in force.**
- Gate G-B ended stage 2 with the verdict PASS WITH CONDITIONS (`log/G-B.md`, Opus 5.5 xhigh).
- Tao decided at the G-B stop on 2026-12-13 18:2x ("I want to keep L1. Adopt the other recommendations and prepare the follow-up plan"; `log/MAIN.md`).
  The decisions are listed in section 16 and written into the sections they govern.
- **Version 6 is version 5 with those decisions, with the close-out of G-B, and with the plan of the corrected
  L1 ceiling (O-L1b) and of stage 3 for L2.** Nothing else changed.
- Author A11 (Opus 5.5 high, `log/A11.md`). Review A11-R (Sonnet 5.5 medium) follows. Then it goes to Tao.
  **Until Tao confirms this file, `PLAN_Ver5.md` stays the plan in force, and nothing of section 11.4 is
  dispatched.**

**(v6)** Version 5 is kept unchanged (`PLAN_Ver5.md`, sha256 `3262bb47…` on 2026-12-13 18:35, with the log entries that were
appended after its last table; those entries are moved into section 16 here).

**(v6)** What version 6 does:
- it records the verdicts of stage 2 per level, with their labels (8.2), and package E's close-out (9.x);
- it keeps L1 and writes its new route: a corrected oracle O-L1b and a rule fixed before any O-L1b fit (8.2);
- it plans stage 3 for L2, with L1 joining only if gate G-B1 passes (8.3, 11.4);
- it settles V2 with Tao's two additions (8.4, 9.4, 14.2);
- it amends the model table by Tao's token rule (11.1, 11.2) and the memory tiers (12);
- it adds G-B1 as a stop (13), the entries of Tao's decisions since 2026-12-12 11:5x (16), and the state on
  2026-12-13 (18).

**(v5) Status of version 5** (kept as a record): written 2026-12-11 after gate G-A; reviewed by A9 (PASS WITH
CHANGES); confirmed by Tao on 2026-12-11 23:04 ("Follow all recommendations"; section 16). It was the plan in force for stage 2.

Versions 2, 3 and 4 are kept unchanged (`PLAN_Ver2.md` `6e677a09…`, `PLAN_Ver3.md` `38eb5d79…`,
`PLAN_Ver4.md` `21d039ca…` on 2026-12-11 21:58; log entries were appended to version 4 after
2026-12-07, which is why its hash differs from the one in `log/VIOLATIONS.md`).

**(v5; v6 tense)** What version 5 did:
- it closes package S and reduces section 17 to its record; the steps S7 to S12 leave the step
  tables, the fit counts and the gates; the oracle B7b stays as a crossing control;
- it writes the decisions P1 to P4 into the sections they govern (3, 8, 9), with what the oracle arm
  decides and what the default arm decides;
- it amends section 12 (one fit per task as before, bundling kept only as a fallback; the memory ladder for fits; no maintenance rule);
- it adds the isolation rules of stage 2 to section 5 (split guard, memory index, the seal);
- it gives stage 2 as step tables with models, efforts, dependencies, gates and stops (section 11.3),
  with fit counts and CPU-hour estimates and their basis (section 12);
- it records the state on 2026-12-11 and what comes next (section 18).

How to read it:
- Sections 0–16 keep draft 1's numbers, because `design/DESIGN.md` 16 cites them. Sections 17–20
  were added in version 2.
- A line that differs from draft 1 is marked **(v2)**; one that version 3 changed is marked
  **(v3)**, one that version 4 changed **(v4)**, one that version 5 changed **(v5)**, **(v6)** one that
  version 6 changed.
- **(v5)** Where version 5 removed a paragraph, a line "(v5) removed" stays in its place. **(v6)** The same
  for version 6. The table at the end lists every change against version 5.
- **(v6)** Once Tao confirms it, this file is the plan in force. Where a brief says `PLAN.md`,
  `PLAN_Ver4.md` or `PLAN_Ver5.md`, read this file.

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
| 2026-12-07 ~13:05 | The HPC holds new jobs; wait until the maintenance ends (2026-12-11 18:00). **(v5)** Void since 2026-12-11 (rows below) | sections 12, 18, 19 |
| 2026-12-07 ~16:25 | The back-projection idea for karyotypes unseen at the first time point; "Prepare a plan" | sections 1 (goal 7), 17 |
| 2026-12-07 ~16:50 | "Integrate your recommendations": the idea becomes part of this study. Read as accepting the four recommendations put to Tao: integrate; flag rule by detection probability with the 50% ratio shown beside; biased sampling as clone-level capture weights at three strengths plus one clone missed; four configurations at confirmation. Write the full plan first; run no job | sections 4, 9.3, 9.4, 11, 17–19 |
| 2026-12-07 ~17:00 | "Fable may use xhigh. Update the plan and wait for my confirmation": Fable 5.2 may run at xhigh. Update the plan and wait for confirmation | section 11.1 (point 9), 11.2, 14 |
| 2026-12-07 ~17:15 | "Confirmed. Start": version 3 confirmed; start | section 18.3 |
| 2026-12-07 ~18:10 | "B": before anything starts, a reviewer who has not seen the forbidden content reviews the plan files | status above; section 16; `log/REVIEW_V3.md` |
| 2026-12-07 ~18:35 | **(v5)** Written permission for the reads of step S5a (P8) | section 17 (record); `isolation/RULES_Ver3.md` |
| 2026-12-07 ~18:40 | **(v5)** The work log is released (P10); alfak's start is verified on the HPC later (P9) | section 2 |
| 2026-12-07 ~18:55 to 20:10 | **(v5)** Bias arm: only the first time point is biased (P6). Rule S-G3 is judged on the level "one clone missed". The back-projection continues and may use recorded divisions | section 17 (record) |
| 2026-12-07 21:4x | **(v5)** Pause: nothing new starts until Tao says so | section 16 |
| 2026-12-08 12:44 | **(v5)** A check of the HPC reads job states only; no computation there unless asked | section 12 |
| 2026-12-11 09:25 to 09:30 | **(v5)** Pause lifted; the HPC is back; submit now, without waiting for 18:00; the identity check of the original lit4 tasks is closed at 8 of 8 | sections 12, 18 |
| 2026-12-11 10:42 | **(v5)** "Remove the rule requiring submissions after 18:00 today. HPC maintenance is complete and the cluster is available at any time." Every maintenance rule is void | section 12 |
| 2026-12-11 11:43 | **(v5)** The data path of S5a is confirmed | section 17 (record) |
| 2026-12-11 17:58 to 17:59 | **(v5)** Arrays are bundled when they are large (the admins' rule: 20 to 60 minutes per task, fewer than 100 pending) | section 12 |
| 2026-12-11 18:01 | **(v5)** The seal of the sealed half is choice A: guard, rules and a sha256 manifest | section 5 |
| 2026-12-11 21:52 | **(v5)** On the G-A report: "Start as recommended". Q1 to Q11 as recommended (section 16) | sections 3, 5, 8, 9, 11, 12, 17 |
| 2026-12-11 23:04 to 23:14 | **(v6)** V1 to V17 as recommended (version 5 in force); one fit per task again | sections 12, 14.2 |
| 2026-12-12 13:0x | **(v6)** Token economy: one high-effort agent at a time; re-checks Sonnet 5.5 medium; narrow briefs; runners Sonnet 5.5 low | section 11.1 (point 13), 11.2 |
| 2026-12-12 17:0x to 17:1x | **(v6)** Stage 2 split over main sessions S3 to S7 as a relay (`RELAY.md`), a phone push at every stop | section 11.1 (point 14) |
| 2026-12-13 01:15 | **(v6)** No multi-core work and nothing longer than 15 minutes on an HPC login node | section 12 |
| 2026-12-13 15:29, 17:3x | **(v6)** The two "b": package E's attribution closes with no deficit; REP-2 quotes the exact win metrics only | sections 9.2, 16 |
| 2026-12-13 18:2x | **(v6)** At the G-B stop: L1 kept and judged again by O-L1b; every other G-B recommendation adopted | sections 8, 9, 11, 12, 13, 14.2, 16, 18 |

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
   - **(v5) Closed at gate G-A (Tao, 2026-12-11).** On this study's simulated data the range could
     not be given reliably (section 17). No start form is developed in this study.

**(v6) Goal 6 after stage 2 (Tao, 2026-12-13).** On the simulations KARST shows no deficit relative to alfak
(section 9.2). The design range is not widened, and package E sends no forecast candidate to stage 3. Goal 6
stays as a no-loss check of the prior configuration (E-keep, section 9.4).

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
- **Where KARST trails alfak.** **(v5)** The numbers that stood here in versions 1 to 4 are removed.
  They were findings on real data, and every developer who reads sections 1 to 4 saw them
  (`log/G-A.md` 5, point 3). What stays is the kind only: a comparison of trajectory forecasts on a
  published real data collection, in a report under `doc/report/`, which lies outside the allowed
  roots and is not opened. It says what goal 6 refers to. Section 3 makes it inadmissible as
  evidence for any choice; the deficit is defined again on simulations (section 9.1).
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
- **How alfak sets the start** (**(v5)** verified on 2026-12-11 by step V-alfak with the alfakR
  0.0.1.0 library of benchmark_rc on the HPC image, read only: `log/V_alfak.md`. First read in
  another repository on Tao's question, `log/VIOLATIONS.md` 2026-12-07 16:17; software only; no
  choice of this plan rests on it. Functions `get_frequent_karyotypes`,
  `optimize_initial_frequencies`, `joint_optimize`, `find_birth_times`).
  - `minobs` asks for 20 cells summed over all time points, not at the first one.
  - For those karyotypes the start and the fitness are found together by maximum likelihood,
    without a prior. **(v5)** The fits run on bootstrap resamples of the counts. With no cell at the
    first time point the likelihood has no lower end for the start; the result rests on a constant of
    1e-6 in the code.
  - Neighbours get no start of their own: the parent's curve is traced back to one cell. **(v5)**
    "One cell" means the frequency 1/n0 (n0 = 1e5 by default), not one cell of the time point.
- **Exploratory looks of 2026-12-07** (simulations; they decide nothing).
  - Default error by interval on the 305 driver-free TB-D data sets, relative to predicting no
    differences, one step from the observed karyotypes: 1.09 (up to 7 days), 1.56 (7–14), 1.12
    (14–30), 0.69 (30–60), 0.53 (60–90) (`log/interval_look/`).
  - The 1,576 majors unseen at the first time point in TB-D (`k1d_rows.tsv` of that study): the true
    expected count at the first time point is 0 for 33%, has a median of 0.04 and is below 3.1 for
    99%. **(v4)** The default centres these majors on their later count scaled to the first depth:
    medians of 7 to 14 cells at the second time point, times 500/700 at the main depth, about 5 to 10
    cells (`log/REVIEW_V3.md` 1.4).
  - alfak's own routines on a two-karyotype example (**(v5)** rerun on the HPC image by V-alfak on
    2026-12-11 and confirmed; made-up counts at the depths 500 and 700 and the 30 days of TB-O
    `short_500_700_30d`): with 100 of 700 cells after 30 days, the fitted advantage is 0.15 per day
    when 1 of 500 cells was seen at first and 0.40 when none was.
- **This study's rates** (`design/DESIGN.md` 4). The main populations use four literature rates per
  chromosome copy per division: lit1 0.00011, lit2 0.00049, lit3 0.0022, lit4 0.01. 5e-5 (r1) is a
  control.

**(v5) Facts added on 2026-12-11** (stage 1 is closed; development half and truth only; no fit of
any method has been run in this study).

- **Data made** (`log/G-A.md` 2; `log/hpc_actual.md`).
  - Populations: 3,560 (1,600 development), 0 failed. Replay gate: 109 of 109 identical.
  - Fair data sets: 39,160 (17,600 development; 14,400 of these have two time points), 0 failed.
  - Bias-arm data sets: 28,480 (12,800 development), 0 failed; paired with the fair draws.
  - Code hashes unchanged since the freeze: population `ba31a2c2…`, data set `d352b427…`, table
    manifest `01fc5a70…`.
- **Qualification** (`report/QUALIFICATION.md`; numbers checked in `log/C8_numcheck.md` and
  recomputed in `log/G-A.md` 3).
  - Q1 met in 12 of 12 rule conditions (lowest 13 of 15 landscapes). Q2 met in 18 of 18. Q3 met (15
    of 15).
  - Q4: 59 of 61 conditions informative. `MD-G0p8-chr-x2` and `N-flat` are selection-poor.
  - Q5 (no pass rule): 25 conditions mixed within data sets, 6 mixed between, 30 not evaluable.
  - Span: all 10 judged columns are spanned by the union of the four levels. No single level spans
    more than 6 of 10 (lit4: 0). Ploidy is not spanned (diploid founders).
- **lit4 carries little selection signal by the 1% rule.** 4 of 221 ABM-Karst lit4 development
  populations are informative. Its time points are nearly all singletons. Whether any method can fit
  them is untested (`design/DESIGN.md` 17, point 3).
- **Truth-invalid.** 16 of 1,600 development populations, all in family E on three base seeds. For
  ABM-alfak, 123 condition × design cells of `MF-E-c2`, `MF-E-P4-g` and `MF-E-P4-s` are removed from
  scoring (ruling M3). 63 of the 14,400 two-time-point development data sets are truth-invalid.
- **Realised divisions** (median, ABM-Karst main): about 8 in 11 days, 19 to 23 in 26 days, 57 to
  71 in 70 days (`report/QUALIFICATION.md` 8).
- **Package S** (`report/S5.md`, `start/CLOSED.md`): the back-projected range failed its gate rule.
  Closed by Tao (section 17).
- **HPC use of stage 1:** about 3,000 CPU-hours (sum of `log/hpc_actual.md`; 1,789 of them the
  literature-rate pilot). All of it made populations and data sets or checked truth. **It holds no
  timing of a fit.**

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
  - **(v5)** Package S is closed (section 17). Nothing of package S enters a fit: no bound on the
    divisions, no growth cap, no back-projected range of the start. The bullet of version 2 on form
    S-b is void.
  - **(v5)** Two external rates stay, and neither is estimated from the counts: the rate told to
    every method in the oracle arm (next bullet), and the external rate range of the forecast
    candidate of E5 (D6; section 9.3).
  - **(v6)** E5 is not run (Tao, G-B; section 9.3). So only the rate of the oracle arm is used in
    stage 3.
  - **(v5) The β given to the methods (P1 = B5; Tao, 2026-12-11).** Two arms, fixed before any fit.
    - **Default arm:** every method is given β = 5e-5, in the fit and in the forecast. This is what
      a user gets who knows no rate.
    - **Oracle arm:** every method is given the generating level of the data set's base landscape
      (lit1 to lit4), in the fit and in the forecast. It is an external value told to the method,
      not an estimate from the counts. It is a best case: a user knows a rate only roughly.
    - On the r1 controls the generating rate is 5e-5, so the two arms are the same runs. They are
      run once.
    - What each arm decides: sections 8.2, 8.4, 9.2, 9.4 and the table in 11.3.
  - The input karyotypes are taken as correct.
  - No RMF landscapes. No cohort fits.
- **Criteria before results.**
  - Every threshold is written before the fits it judges and is not loosened afterwards.
  - "Not evaluable" counts as not passed.
  - Anything looked at beyond the plan is labelled exploratory.
  - **(v5) lit4 (P3; Tao, 2026-12-11; fixed before any fit).** Gain criteria are computed without
    the lit4 data sets. No-loss criteria and fit health include them where evaluable. lit4 is
    always shown by itself beside. The criteria are listed in sections 8.2, 8.4, 9.2 and 9.4.
  - **(v5) "Evaluable" (v6: adopted as written, V13 on 2026-12-11 23:04).** A data set is evaluable for a paired comparison when its truth is valid
    and both fits ended without a recorded error. A recorded error is an outcome
    (`design/DESIGN.md` 16.3): it is counted by level and judged in fit health. A criterion with
    fewer evaluable base landscapes than the smallest number fixed in D1's or E1's note is "not
    evaluable" and counts as not passed.
- **Each simulated set has one purpose:** development or sealed confirmation. A sealed set is fitted
  only at confirmation. **(v5)** From stage 2 on every runner takes its rows through the split guard
  (section 5).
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
- **(v5)** the initial state: package S closed at G-A without a form (section 17), so no start form
  is developed in this study. The full initial-state oracle B7b stays as a crossing control. The
  chromosome-effect prior (level L2) is an ordinary level of package D (P2; section 8.1);
- a Laplace mixture over posterior peaks (undecided since the multi-mode check; not part of this plan).

## 4. Structure, order and gates

| Package | Goal | Content |
|---|---|---|
| A | 4 | Data isolation: rules, cards, sealed register, path guard, Salehi time-point summary, provenance ledger |
| B | 5 | Literature survey: data-set table, cards, design ranges |
| C | 2, 3 | Mixed landscapes: definition, generator, qualification, simulated data |
| D | 1 | Prior: ceilings, candidates, confirmation. **(v6)** After G-B: L2 goes on; L1 is judged again by O-L1b (gate G-B1); L3 and L4 closed |
| E | 6 | Trajectory forecasts: deficit map, attribution, candidates, confirmation. **(v6)** Closed after stage 2: no deficit relative to alfak on the simulations; no forecast candidate; E-keep stays as a no-loss criterion |
| **S (v2)** | 7 | Starting abundance. **(v5) Closed at gate G-A; section 17 is its record.** The oracle B7b stays as a crossing control in packages D and E |
| F | 4, 5 | Final real-data test of the frozen configuration (its own plan; Tao's approval) |

| Stage | Work | Ends with |
|---|---|---|
| 1 | A, B, C; **(v2)** S1–S6, which make no fit | **(v5) Done.** Gate G-A on 2026-12-11: PASS WITH CONDITIONS; Tao decided its open points the same day. No fit was run. |
| 2 | **(v5)** D ceilings (oracle arm), E deficit map (default arm) and attribution; the same arrays where possible | Gate G-B, then **stop**. Tao decides which levels and causes go on. **(v6) Done.** G-B on 2026-12-13: PASS WITH CONDITIONS; Tao decided the same day (section 16) |
| 2b (v6) | The corrected L1 ceiling O-L1b (section 11.4, phase 1), beside stage 3 | Gate G-B1, then **stop**. Tao decides whether L1 enters stage 3 or closes |
| 3 | **(v5)** D and E candidates: design notes, patches, checks, development, combination. **(v6)** Package D only: L2, and L1 only if G-B1 passes (section 11.4, phase 2) | Gate G-C, then **stop**. Tao releases the sealed set. |
| 4 | Confirmation on the sealed set, once; report | Gate G-D, then **stop**. |
| 5 | F | Only with Tao's approval. |

**Relation to the other studies** (D7; **(v2)** rewritten).
- "Beyond the prior" is finished (section 2). It is not changed by this plan.
- Reused from it, copied with hashes: `driver_known.patch` and the full initial-state oracle (B7b).
- It chose no P0 and no P1 form. **(v5)** Its forms K0a and K0c are known starting points for the
  design note of level L2 in stage 3 (P2), not given configurations. K1a_wide and K1d are start
  forms; with package S closed no start form is developed here.
- **(v5)** Its development sets TB-D and TB-O, with their stored truth, were read by step S5a
  (done). Its unused sets (TB-D2, the held-out half of TB-O) stay unused; this plan does not spend
  them.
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
- **(v5) State on 2026-12-11.** 233 rows (`log/A4b.md`, `log/A6.md`).
  - The 9 rows that a later row replaced have appended rows "superseded by <id>" (ids 225 to 233);
    the originals are unchanged (Tao, Q10).
  - 14 rows are still `open`. They are inherited defaults of class R or U: the rate, the two shell
    constants, the three initial-state settings, the history rule, the two calibration rows, the
    series method, the scale bounds, the model domain, the observation model, and `auto_level`.
    Each gets evidence from stages 2 to 4, or the entry "kept as inherited, not re-derived", by gate
    G-D. With package S closed the initial-state rows get no evidence from a start form.
  - The rows of package S stay as its record.
  - 26 rows rest on "judgement" alone (section 14.2, V7).
  - The ledger check (`log/A4b_work/check.py`) reports the path `R/forward-closed-form.R` of row 138
    as not found. This is a false alarm: the file belongs to the karst package (`karst/R/`), and
    the check resolves paths against the study folder. The row is right. Package paths are better
    written `karst/R/…` and `karst/src/…` in later rows.
- **(v6) State on 2026-12-13** (G-B 8; REP-2 finding R2-6). Stage 2 added no ledger row. Missing: the 18
  choices of D1's note (section 2), E1's thresholds, the "far end" reading of O-L1 (D3_D2 F6, a judgement),
  Tao's stage-2 rulings, and his G-B decisions. The choices were fixed and hashed in audited notes before
  any fit, so this is a record gap, not an evidence gap. **Step 0.3 (section 11.4) closes it before any
  note of stage 2b or 3 is written** (G-B condition C3). From then on each new note's choices get their
  rows before the first fit they govern.

**A5. Audit of A1–A4.** The auditor reads the rules, the guard's code and tests, the summary script
before it runs and its output after, and the ledger against the audit report.

**(v5) Isolation from stage 2 on** (G-A conditions C2 and C3; Tao, 2026-12-11: Q8, Q9, choice A).

- **Why.** `kn_guard` and `isolation/SEALED.tsv` cover real-data roots only. This study's own
  sealed populations and data sets lie in the same folders as the development ones. In stage 1
  only the split filter of each script kept them apart (`log/G-A.md` 5, point 4). Stage 2 adds many
  runners.
- **Split guard** (`R/kn_split_guard.R`, `R/kn_split_guard_check.R`, tests in
  `R/tests/test_kn_split_guard.R`; close-out step A4-G, `log/A4_guard.md`). Its audit
  (`log/A5_guard_audit.md`, Opus 5.5 high) gave PASS WITH CHANGES on 2026-12-11 22:06: the guard
  refused every sealed id and no development id, but a later `kn_guard_install()` switched it off
  without a message (finding F1), and the static check only matches text (F5). The code is being
  fixed. The guard is in force once the re-check has passed; the hashes named there are the ones
  every runner uses. Whatever the fix covers, these rules hold for every stage-2 runner, table
  script and report script that reads a population, a data set, a fit or a forecast:
  1. **Order of the setup.** `kn_guard_install(...)` first, then every `library()`, then
     `tab <- kn_split_guard_start("<task table>")` as the **last** setup step. No
     `kn_guard_install()` comes after it.
  2. **Liveness.** `kn_split_guard_active()` is checked after the setup and again before each read
     loop. A runner stops if it is not TRUE.
  3. **Rows.** The rows of every table with a `split` column (populations, data sets, bias data
     sets, landscapes, T0, base rates, base seeds) are taken only through `kn_split_guard_start`
     or `kn_dev_rows`. The runner works on those rows only. No file pools the two halves.
  4. **Sealed landscapes** are in the guard's lookup. Nothing rebuilds a sealed landscape or a
     sealed population from a sealed row of a design table.
  5. **File names.** Every per-row input and output file name begins with its own id (`<id>.<ext>`
     or `<id>__<suffix>`). A bundled task still writes one file per row, named this way, never a
     block file that holds several rows. So the guard covers fits and forecasts too.
  6. **No links, no moves.** No symlink into a results folder. No `setwd()` into an id folder.
  7. **No reads in other processes.** No file read in a worker process (PSOCK, callr, a nested
     `Rscript`), and no read of study data through `url`, `pipe`, `system`, `system2` or
     `fread(cmd =)`. Where parallel work is needed inside a task, fork (`mclapply`).
  8. **Static checks before every array.** `scripts/kn_static_check.sh` (exit 0) and
     `Rscript R/kn_split_guard_check.R <runner folders>` (exit 0). Both outputs go into the
     submission log. No array is submitted without them. They run again on the HPC copy after each
     sync.
  9. **Exclusions** from the split-guard check are by exact path, each with a reason: the guard's
     own three files; existing tests; library files that only guarded runners source
     (`kn_tables_lib.R`, `kn_tables_v4.R`, `kn_rules_v4.R`, `kn_pilot_lib.R`); the frozen stage-1
     task runners (`kn_population_task.R`, `kn_dataset_task.R`, `kn_dataset_bias_task.R`, the
     replay and missing-row scripts), which no developer runs in stage 2 and which are not edited.
     A new exclusion needs its reason in the log of its package.
  10. **Code review stays required.** The static check matches text. It cannot show that a guard
      works. So every script that reads a population, a data set, a fit or a forecast is audited
      against rules 1 to 7 **before it is synced and before it reads anything**: the runners in E3
      and D3, the score and table scripts of D4 in D3-T, the score, map and attribution scripts of
      E4 in E4a-1 (section 11.3).
  - The guard stops reads, not writes. Compiled code and readers of other packages are outside it.
  - The task tables of stage 2 are made from the frozen design tables and carry the `split` column.
- **The seal (choice A; Tao, 2026-12-11 18:01).** `chmod` has no effect on the share that holds the
  results. The seal is the split guard, the rules, and a sha256 manifest of every sealed file
  (`isolation/sealed_sha256_20261211.tsv`: 78,400 files; its own sha256 `8ec0286f…`).
  - The manifest is checked first at confirmation (stage 4), before any sealed read.
  - It proves that nothing changed, not that nothing was read. The guard and the logs carry the
    second.
  - Until stage 4 no run of a developer reads or writes a sealed file of this study. The one
    exception is code that prints only pass or fail (the manifest check).
  - **Stage 4, written now so that it is not improvised.** The split guard is not switched off.
    Only the confirmation runner of DE10 reads sealed files, and only after three things: Tao's
    release at G-C, written into section 16; the manifest check passed; and a confirmation mode of
    the guard that admits the sealed rows of DE10's own task table and nothing else. That mode is
    added to the guard in stage 3 as a step of its own (Sonnet 5.5 high; audit Opus 5.5 high). The
    analysis of DE10 reads the score tables the runner writes, not the sealed files. (The audit of
    the guard says "only the steward writes or reads sealed files"; for this study's own sealed
    half that role is the DE10 runner.)
- **The memory index (Q8).** The harness places the user's memory index into the context of every
  session. It held one-line findings from real data (`log/VIOLATIONS.md`, last row).
  - On 2026-12-11 the main session moved the 16 such lines into a file that is not loaded by itself
    (`memory/realdata-findings-index.md`). No agent of this study opens that file or any memory
    note.
  - **Check at every start.** Each developer agent writes into its log, before any work, whether
    the index text in its context holds a line with a finding from real data. It names the kind,
    never the content, and does not use it. A "yes" becomes a row of `log/VIOLATIONS.md` and is
    told to Tao.
  - The author of this version found such lines still in its own context on 2026-12-11 21:53
    (`log/A8.md`): the session that started it had loaded the index before the move. **So stage 2
    is dispatched from a session started after the move, and the check of its first agent must
    read "no" before any note of stage 2 is written** (section 14.2, V8).
  - The main session is a developer too. It logs its own check in `log/MAIN.md` at the start of
    every session. For the session of 2026-12-11 the check is the last row of `log/VIOLATIONS.md`.
- **Plan text.** The real-data numbers of section 2 are removed in this version. Developers read
  version 5, not version 4.
- **Agents for level L2** (P2): section 8.3.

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
  - **(v2) Biased-sampling arm** (package S, step S6; section 17): extra data sets in which only
    the first time point is drawn with unequal capture. A separate table and array; the 39,160
    designed data sets and their draws do not change. **(v5)** Made: 28,480 data sets, used by step
    S5b only. With package S closed they are not fitted. They stay on disk; the sealed half stays
    sealed and is in the manifest.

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

**(v5) Result at G-A** (`report/QUALIFICATION.md`; `log/G-A.md` 3). Q1, Q2 and Q3 are met, so the
generator delivers goal 2. Q1 passes under the statistic V_B, which Tao chose on 2026-12-05 after
the prototypes and before the run on the development landscapes; under the plan's first statistic
it would not pass. Q4: 59 of 61 conditions. Q5 is reported. The limits are in the report, section
12.

## 8. Package D: prior (goal 1)

### 8.1 The idea and the levels

In mixed and driver landscapes the one-step effects are mostly small with a few large ones: a
mixture of scales. The candidate priors differ in the level at which the scale varies.

| Level | Where the scale varies | Landscape that needs it | Candidate forms (stage 3, only if the level passes stage 2) |
|---|---|---|---|
| L1 karyotype | each karyotype's residual | isolated karyotypes | Student-t residual with at least 4 degrees of freedom; a two-scale normal mixture; screening (refit with flagged karyotypes in a wide group) |
| L2 chromosome | each chromosome's dosage coefficient | chromosome drivers | **(v5; P2, Tao 2026-12-11)** an ordinary level, judged like the others. If it goes on: at most two forms, starting from K0a (Student-t) and K0c (screening) of "beyond the prior"; any threshold is calibrated on this study's development half, with the shortest interval (11 days) in the null data |
| L3 neighbourhood | one residual scale per major's neighbourhood | patchy mixtures | hierarchical local scales around a shared scale |
| L4 parent–child | a neighbour's residual is centred on ρ times its parent's residual | "most neighbours resemble the parent, a few jump"; context drivers | ρ estimated (ρ = 0 is the current model), with a normal or a heavy-tailed increment. **(v5; P4)** L4 has a second route to go on (section 8.2) |

**(v6) After stage 2** (Tao, 2026-12-13 18:2x; verdicts and labels in 8.2):
- L1: kept. Its stage-2 pass is not valid evidence; it is judged again by O-L1b (gate G-B1).
- L2: goes on to stage 3.
- L3: closed.
- L4: closed, with the label of 8.2. The forms in the table above are not developed for L3 and L4.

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
  - **Strata:** dominant component (rugged, smooth), patches crossed, observed or not. **(v5)** Also
    the rate level (lit1 to lit4, r1) and the arm. A condition's base landscapes mix four levels, so
    every table is given by level beside the pooled value.
  - **Unit and uncertainty:** the base landscape is the unit. A cell's statistic is the median over
    base landscapes, with a 95% interval from 10,000 bootstrap resamples (fixed seed). Differences are
    paired within data set.
  - **(v5) Fixed in D1's note before any fit:** the large-step threshold and the call rule; the
    smallest numbers of edges, data sets and base landscapes for a statistic and for a criterion;
    how lit4 is left out of the gain statistics and shown beside; the condition groups of each
    level; the RMSE threshold of the second route for L4.
- **D2. Oracle variants,** as patches on the db9893c export:
  - O-L1: the residual scale is wide for the karyotypes at the far end of a large step;
    **(v6)** its correction O-L1b widens only the odd end (end of this section);
  - O-L2: `driver_known.patch`, reused;
  - O-L3: each major's neighbourhood gets the true local one-step SD as its residual scale;
  - O-L4: a neighbour's residual prior is centred on its parent's true residual;
  - O-all: all four.
  - Each is crossed with the full initial-state oracle (B7b), so that a gain that exists only while
    the initial state is wrong can be seen.
  - **(v5)** B7b alone (default prior, true start) is run as a variant of its own. It is the
    reference of the crossed gain: the gain of an oracle with the start right is (the oracle with
    B7b) minus (B7b alone). It is not a start ceiling: package S is closed and step S8 is not run.
    Its difference to the default falls out of the same table, is labelled exploratory and decides
    nothing.
  - Identity check on the HPC image: with every option off, a fit is bit-identical to the base build.
- **D3. Audits** of D1 and D2.
- **D4. Runs and tables. (v5; P1, P3)**
  - **Arm:** the oracle arm. The default fit (base build) and every oracle variant are given the
    generating level. A ceiling measured with a wrong β would mix two errors (`design/DESIGN.md`
    16.1).
  - **Data sets:** the two-time-point designs of the development half of M-G, M-D and the
    developed M-F families.
  - **Populations:** the main populations at lit1, lit2 and lit3 are judged (8,316 data sets). The
    r1 controls (3,420) are run the same way and shown beside, never pooled.
  - **lit4:** the oracle variants are not run at lit4 (2,664 data sets). lit4 is out of every gain
    criterion, and stage 2 has no other use for them. The default fit at lit4 exists from the
    baseline (E2).
  - An oracle runs only on the conditions it applies to (O-L2 on chromosome events, O-L1 where
    large steps exist).
  - The default fit of the oracle arm is the KARST baseline fit of E2 in that arm. It is not run
    twice.
- **Rule for a level to go on** (fixed in draft 1; **(v5)** arm and populations fixed now, before
  any fit). Judged in the oracle arm, on the main populations at lit1 to lit3. Both must hold:
  1. in at least one of its condition groups, the oracle's paired gain in R-large (edges with an
     observed end) over the default has a median of at least 0.10 with its interval above 0;
  2. the gain does not fall below 0.05 when the initial-state oracle is on **(v5: measured against
     B7b alone)**.
  - A level that fails is closed, with the ceiling table as its record.
  - L2 is judged on the M-D chromosome events only **(v5: four conditions, 540 main data sets at
    lit1 to lit3)**.
  - **(v5; P4, Tao 2026-12-11) Second route for L4.** L4 is more likely to lower the error of
    ordinary neighbours than to raise R-large. So L4 also goes on by the RMSE at distance 1. The
    gain is g = 1 − (RMSE of O-L4) / (RMSE of the default), paired by data set.
    - Decided (Q6): in at least one of its condition groups the median g is at least a threshold g*
      fixed in D1's note before any fit, with its interval above 0. Draft: g* = 0.05, a judgement
      (more than twice the 2% tolerance of N-a); the note may tighten it.
    - **(v6) Adopted (V15, Tao 2026-12-11 23:04; REP-2 finding R2-7):** a crossing condition as in
      item 2 above. With the initial-state oracle on (O-L4 with B7b against B7b alone) the median g is
      at least g*/2 (0.025). It changed no verdict of stage 2.
  - **(v5)** The r1 values and the lit4 default fits are shown beside and decide nothing.

**(v6) Verdicts of stage 2** (`results_hpc/d4_tables/main_1/level_rule_verdict.tsv`; REP-2 3; all 28 deciding
cells recomputed equal by G-B 4). Oracle arm, lit1 to lit3 pooled.

| Level | Rule verdict | Deciding cell | Label (G-B 4; Tao 2026-12-13) | Decision |
|---|---|---|---|---|
| L1 | goes on | iso: item 1 0.145 (0.115, 0.193); item 2 0.087 | **Not valid evidence for L1.** The gain is on edges with an unobserved end (+0.183); on edges with both ends observed it is −0.196; the RMSE at distance 0 is worse (g −0.300; 23 of 23 base landscapes below 0). O-L1 widens a median of about 54 states per iso fit, of which 1 carries the driver | kept; judged again by O-L1b (below) |
| L2 | goes on | chr: item 1 0.120 (0.048, 0.199); item 2 0.469 | Clean: RMSE at distances 0 to 2 and Spearman at distance 0 unchanged | goes on to stage 3 (8.3) |
| L3 | closes | patchy: item 1 0.073 | It passes only at r1, shown beside | closed |
| L4 | closes on both routes | R-large item 1 below 0.10 in all four groups; RMSE g −0.068 to −0.156 | **"O-L4 is not an upper bound of L4's family; closing it is not evidence that L4 has no potential."** O-L4 fixes the parent weight at 1 and gives the true major levels; the family estimates ρ and contains ρ = 0 | closed with this label |

Both labels meet the "ill-posed" stop of section 13 (the oracle does not measure what the rule assumes). G-B was
that stop.

**(v6) L1's route via O-L1b** (Tao, 2026-12-13 18:2x; fixed now, before any O-L1b fit).
- **O-L1b.** A corrected oracle. It widens the residual scale only at the odd end of a large step in the
  generator's truth: the end that carries a driver event or is an isolated karyotype. O-L1 (8.2, D2) widened
  the end farther from the reference state, which is not necessarily the odd one (D3_D2 F6;
  `R/kn_d2_oracle.R`, `kn_d2_frame_L1`).
- **Design note D1b first** (step 1.1, section 11.4), before any code. It fixes the technical definition of
  "odd end", and what O-L1b does in condition groups whose landscapes carry no such mark. D1b fixes this
  before any code; section 3's rule ("not evaluable" counts as not passed) applies to any group it leaves
  undefined. (v6, A11-R F1)
- **Rule G-B1.** In at least one of L1's condition groups (patchy, chr, ctx, iso; Tao 2026-12-12 01:26), all
  three hold in the same group:
  1. the median paired R-large gain of O-L1b over the default (edges with an observed end) is at least
     0.10, with its 95% interval above 0;
  2. the crossed gain, O-L1b with B7b against B7b alone, has a median of at least 0.05;
  3. the median paired ratio RMSE(O-L1b) / RMSE(default) at distance 0 is at most 1.02.
  Item 2 is read per group, as D4-tab applied 8.2's item 2 in stage 2 (`level_rule_cells.tsv`). (v6, A11-R F2)
- Same arm (oracle), same populations (main, lit1 to lit3; r1 beside, never pooled), same unit (base
  landscape), same bootstrap and same smallest numbers as D1's note.
- The default fits (E2, oracle arm) and "B7b alone" (D4) of stage 2 are reused. This needs the identity test
  of steps 1.3 and 1.7: with every option off, the O-L1b build is bit-identical to the stage-2 base build.
- **The rule is not changed after any result.** D1b may make it exact; it may not loosen it.
- **What follows.** G-B1 is a stop for Tao (section 13). If it passes, Tao decides whether L1 enters stage 3
  (8.3); if it fails, L1 closes, with the O-L1b tables as its record.

### 8.3 Stage 3: candidates (after G-B and Tao's choice)

**(v6) Scope (Tao, 2026-12-13).** Stage 3 develops level L2. Level L1 joins only if gate G-B1 passes and Tao
puts it into stage 3; its candidates (8.1) then follow the same steps D5 to D8. L3 and L4 are closed. Package E
sends no candidate (9.3). Stage 3 starts in a new main session. The steps are in section 11.4, phase 2.

**(v6) L2's exposure rule, applied.** D5 (2.1), D5a (2.2), D6 (2.3) and D7 (2.4) are new agents. None of them
received the exposure logged for card `organoids_005`. The main session writes their briefs from this plan's
text only (8.1, 8.3, the K0a and K0c bullets of section 2, and the stage-2 L2 tables), and D5a checks each brief
for the exposure before it reviews the note.

- **D5. Design notes,** one per level that goes on: the exact form, its hyper-prior, how it enters the
  Laplace approximation, and its thresholds. At most two forms are developed per level, and one is
  kept. **(v5; P2)** The note and the patch of level L2 are written by agents that did not receive
  the exposure logged for card `organoids_005` (`log/VIOLATIONS.md`, 2026-12-07 before 19:15). The
  main session received it; it writes their brief from this plan's text only, and the reviewer D5a
  checks the brief for it.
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
  - **(v5) arms:** identity, modes and null are run in both arms. The gain behind "crossed" is
    measured in the oracle arm; the same check in the default arm is shown beside. **(v6)** Settled (V2,
    Tao 2026-12-13).
  - **(v6) memory:** KARST lit3 fits start at the 16G tier (section 12).
- **Development and combination** are joint with package E (section 9.3). **(v6)** With no forecast
  candidate they are within package D: DE8 and DE9 run on the kept prior forms only.

### 8.4 Criteria at confirmation (fixed now; a design note may tighten them, not loosen them)

| Id | Criterion | Sealed conditions |
|---|---|---|
| G-1 | R-large (edges with an observed end): paired gain over the default with a median of at least 0.10 and its interval above 0, in the condition groups of the levels changed | M-G patchy, M-D |
| N-a | RMSE ratio to the default at most 1.02 at distances 0, 1 and 2; Spearman at distance 0 not lower by more than 0.01; coverage not lower by more than 0.02 | M-G controls; pure levels of M-F; **(v6)** also the judged group of each level changed (chr for L2; for L1 the group in which G-B1 passed) |
| N-b | At the shortest interval of the design grid: RMSE ratio at most 1.02; sign accuracy of one-step pairs not lower by more than 0.01 | all |
| N-c | Fit health: no more failed fits; share of convergence code 1 at most 0.05 above the default; median time at most twice | all |
| N-d | No invented large steps: on landscapes without a driver layer and on flat, edge RMSE relative to zero at distance 1 at most 1.02 times the default's; share of edges called large not above the default's by more than 0.01 | M-G controls, flat |
| N-e | Modes: the modes check of D8 holds on a sealed sample | all |
| N-f | Unseen families: N-a on T, S and M-X | T, S, M-X |

N-a to N-d are the "beyond the prior" plan's criteria, moved to this study's sets.

**(v5) Populations and arms of these criteria** (P1, P3). The populations and the place of lit4 are
decided. The arm of each criterion is proposed here and confirmed with Tao at G-B, before any
candidate is fitted (section 14.2, V2). A design note may tighten, not loosen. **(v6)** Confirmed by Tao on
2026-12-13 (V2) as written below, with two additions: N-a also on the passed groups (table above); E-keep
for K*-prior (9.4).
- **Populations:** the sealed main populations are judged. The sealed r1 controls are shown beside,
  never pooled.
- **G-1 (gain):** oracle arm, lit1 to lit3. The same gain in the default arm is shown beside.
- **N-a to N-f (no loss, fit health, modes):** each must hold in both arms. lit4 data sets are
  included where evaluable; recorded errors are counted in N-c.
- A candidate that changes the β a fit uses is not a prior candidate. It is judged under 9.4.

## 9. Package E: trajectory forecasts (goal 6)

### 9.1 What is being fixed, and on what evidence

"KARST trails alfak" was seen on Salehi. Under the evidence rule that finding cannot guide a choice.
So the deficit is defined again here, on simulations only. Fig. 2d on Salehi is computed again only
in package F.

If the simulations show no deficit, the conclusion is that they lack what makes KARST trail. Their
range is then widened at the design level only (rate, depth, mixing, families), never fitted to a
real outcome, and Tao decides whether to go on.

**(v6) Conclusion of stage 2** (Tao, 2026-12-13). The conclusion is stated as **"no deficit relative to alfak
on the simulations"**. The design range is not widened: no axis has a simulation-based reason, and an axis
chosen to make KARST trail would be steered by the inadmissible real-data finding (G-B 7, risk a).
- **R2-4** (REP-2 8; G-B 5). On the log score KARST trails the neutral reference in all 12 default-arm groups
  (interval below 0 in 11), and both alfak builds trail it by more. KARST wins clearly on the Fig. 2d
  measure. So "no deficit" holds relative to alfak only; the simulations do hold a forecast weakness of
  KARST against a no-selection forecast. Package E's rule was not written to find it. It goes into the final
  report (REP-4) and into package F's plan. A log-score question against neutral would be a new,
  pre-registered question, only if Tao asks.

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
  - **(v5; P1)** Every method is run in both arms (section 3): the default arm on all 17,600
    development data sets, the oracle arm on the 13,420 of the main populations. On r1 the arms
    are the same runs. Both alfak builds take the rate as their argument `pm`.
  - **(v5) References by arm (proposed; Tao decides, section 14.2, V12).** "No change" has no rate. "Neutral" is propagated at the arm's β.
    "True landscape" is propagated at the population's own rate in both arms: it is the ceiling.
    E1's note makes this exact before any forecast is scored.
  - Run on the development half, at every design and forecast horizon of C5a.
- **E3. Audit** of E1 and E2, **(v5)** and of the shared runner RUN-2 (section 11.3).
- **E4. Deficit map and attribution.**
  - **Groups (v5; P3).** Fixed before any forecast is scored: 12 groups = 4 landscape sets × 3 rate
    classes.
    - Sets (`design/DESIGN.md` 4.3): controls (M-G controls, M-G global); patchy (M-G patchy, M-G
      variants); driver (M-D); other families (M-F; with M-X at confirmation).
    - Rate classes: r1; lit1 with lit2; lit3 with lit4.
    - In the class "lit3 with lit4" every verdict uses the lit3 data sets only. lit4 is tabled
      beside, per set. This is the author's reading of "lit4 out of the gain criteria" (section
      14.2, V14).
    - The four r1 groups are groups in their own right. There the default β is the true rate.
    - The cell-level map is exploratory.
  - **A deficit group (v5: judged in the default arm):** KARST minus the better alfak build, paired
    by data set and summarised per base landscape, has an interval below 0 on the Fig. 2d measure
    or on the log score. The same map in the oracle arm is shown beside and decides nothing by
    itself.
  - **Attribution,** in the deficit groups only. One item at a time is replaced by the truth:
    - the rate in the fit, in the forecast, and in both. **(v5)** These come from the oracle arm.
      "Both" is the oracle-arm baseline. "Fit only" and "forecast only" are forecast runs that mix
      the two arms. They need no extra fit. The item is empty in the r1 groups;
    - the landscape inside the domain;
    - the landscape outside the domain;
    - the initial state (B7b). **(v5)** This is draft 1's item. It is a use of B7b beside the
      crossing control of D4 (section 14.2, V16);
    - the size of the fitted differences (rescaled to the true slope).
    - One hybrid: KARST inside the domain with alfak's kriging outside.
    - **(v5)** The items other than the rate are replaced in the default arm. E1's note defines
      each item exactly before any forecast is scored.
  - **A cause goes on** when its replacement removes at least half of the group's deficit, with the
    interval of the gain above 0.
  - **(v5)** If the initial state is such a cause, this study has no candidate for it, because
    package S is closed. It is reported at G-B as a cause without a candidate, and Tao decides.

**(v6) Close-out of 9.2** (`results_hpc/e4_tables/map_1/`; REP-2 4 and 5; E4a-2; G-B 5).
- E1 to E4-map ran as planned. **Deficit groups: none.** In all 12 default-arm groups and on both deciding
  measures, KARST minus the better alfak build is above 0 (interval above 0 in 23 of 24 cells). This holds on
  the units where both gave a forecast (32% to 94% of the planned units).
- E4-att and the cause rule were not run (Tao, 2026-12-13 15:29, "b"). No cause exists, so none lacks a
  candidate.
- REP-2 quotes the three exact win metrics only, no "beats the parent" win share with ties (Tao, 2026-12-13
  17:3x, "b"; E4a-2 F1).

### 9.3 Stage 3: candidates, combination (joint with package D)

**(v6) Not run** (Tao, 2026-12-13): E5, E6 and E7. Package E sends no forecast candidate to stage 3. The text of
E5 to E7 below stays as a record. DE8 and DE9 run for package D only.

- **E5. Design note,** only for causes that go on. Draft candidates:
  - **rate:** an external rate range from `DESIGN_RANGES.tsv` (D6). The fit and the forecast are
    averaged over the range. No rate is estimated from the counts. **(v5; P3)** That range also
    generated the main populations. So on them the candidate is labelled "tested on its own
    range", and it is judged on the r1 groups as well, where the true rate lies outside the range;
  - **size of differences:** package D's prior;
  - **distant karyotypes:** L4 carried beyond the domain in `predict()`, so that a karyotype two or
    more steps away is centred on its nearest fitted relative instead of on the trend alone.
- **E6. Patches. E7. Audit.**
- **DE8. Development and crossed runs:** every candidate under the default and under the oracle of
  the other places.
- **DE9. Combination.**
  - At most 4 combinations of the kept forms of D and E. **(v5)** There is no start form.
  - A combination must not overshoot: the median R-large is at most 1.15, and the median ratio of
    forecast to observed distance moved is at most 1.15. **(v5)** The riser-recovery limit of
    version 2 is removed with package S.
  - It must gain at least 0.03 in R-large, or remove at least a further tenth of the deficit, over
    its best part.
  - **The configurations sent to confirmation, by rule:**
    - K*, the best combination;
    - K*-prior, its prior part alone;
    - K*-forecast, its forecast part alone.
    - **(v5)** K*-start is removed. A part that K* does not contain is not sent.
    - **(v6)** With no forecast part, K* is a prior configuration: K*-prior is K* itself, and
      K*-forecast is not sent. One configuration goes to confirmation. If forms of both L1 and L2 are
      kept, K* is their best combination by the rule above, against its best single-level part.

### 9.4 Stage 4: confirmation (once, on the sealed set)

- **(v5)** The default, K*, K*-prior and K*-forecast are fitted and forecast on the sealed half,
  after the sha256 manifest of the sealed files has been checked (section 5). The alfak builds and
  the references are run as in E2. The sealed bias arm is not read.
- **Criteria for goal 6** (fixed now):

  | Id | Criterion |
  |---|---|
  | E-gain | In every deficit group: the configuration minus the default is above 0 with its interval above 0, and the configuration minus the better alfak build has an interval whose lower end is above −0.05 (Fig. 2d measure) and above −0.02 nat per cell (log score) |
  | E-keep | In every group where the default led alfak: the configuration minus the default has an interval whose lower end is above the same margins |

- **(v5) Arms and populations** (proposed; confirmed with Tao at G-B; section 14.2, V2). E-gain and
  E-keep are judged in the default arm, in the 12 groups of E4 on the sealed half. The verdicts of
  E-gain leave lit4 out. E-keep includes lit4 where evaluable. The oracle arm is shown beside.
- **(v6) Settled** (V2, Tao 2026-12-13). **E-gain is not run:** there is no deficit group and no forecast
  candidate. **E-keep applies to K*-prior** (= K*, 9.3) in the default arm, in every group where the default
  led alfak on the development half. It is a no-loss criterion of the prior configuration.

- **What passing means.**
  - Goal 1 passes for a configuration that meets G-1 and all of N-a to N-f. **(v6)** For K* (= K*-prior)
    also E-keep (V2 addition; Tao 2026-12-13).
  - Goal 6 passes for one that meets E-gain, E-keep and all of N-a to N-f. **(v6)** No configuration is
    judged for goal 6 (no E-gain). Goal 6 ends with "no deficit relative to alfak on the simulations" and
    R2-4; E-keep is part of goal 1's verdict for K*.
  - **(v5)** Goal 7 was closed at G-A (section 17). No configuration is judged for it. The criteria
    G-S, F-S and N-g are removed.
  - **(v5)** Up to three configurations are judged; the report says so and shows all of them.
    **(v6)** One configuration (K*) is judged.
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
5. Gate reviews: Opus 5.5 xhigh. Resource records: Haiku 5.5 high. **(v6)** Resource records: point 13.
6. The author and the auditor of a package are never the same model.
7. A package that fails its acceptance checks twice goes up one level (the model first, then the
   effort). Each escalation is logged.
8. **(v2) The Fable 5.2 limit.** A step assigned to Fable 5.2 is sent to Fable 5.2. If the call is
   refused for the usage limit, Tao's substitution of 2026-12-05 applies: Opus 5.5 at the same
   effort, and where the author is Opus the audit goes to Sonnet 5.5 high. Each case is logged.
9. **(v3) Fable effort.** Tao, 2026-12-07: Fable 5.2 may run at xhigh.
   - The steps that change or define the statistical model keep draft 1's xhigh: C1 (done), D2, D5
     and E5.
   - **(v5)** S1 ran at xhigh (done). S9 is removed with package S.
   - The other Fable steps stay at high: audits, number checks and plan versions.
10. **(v2) Steps already done** ran on the models written in their logs. From 2026-12-05 23:4x the
   Fable steps ran on Opus 5.5 by the substitution.
11. **(v5) Deviations are named.** Stage 1 had 12 deviations from the assignments and rules
    (`log/G-A.md` 6); some were not logged as such. From stage 2 on, a step sent to another model or
    effort than its table says is entered in `log/MAIN.md` at dispatch, with the word "deviation"
    and the reason.
12. **(v5) Start of a developer agent.** Its brief names `briefs/COMMON.md`, this file and the
    split-guard rule of section 5. Its log begins with the model id and the memory-index check of
    section 5.
13. **(v6) Token economy** (Tao, 2026-12-12 13:0x; it amends the model table from then on):
    - at most one high-effort agent (Opus 5.5 or Fable 5.2 at high or xhigh) at a time; HPC runners may run
      beside it;
    - re-checks and re-audits of small fixes: Sonnet 5.5 medium; first audits keep the table's model;
    - briefs name the exact sections and files to read;
    - **HPC run, score and table jobs, and their resource estimates and sacct records, are done by Sonnet
      5.5 low runners** from audited scripts. Reading the tables and the analysis are done by the main
      session (Opus 5.5 high), or by the step the table names;
    - the main session answers Tao when an agent reports, with no extra progress polling.
    - The stage-2 deviations named by G-B (R2-5: runners on Sonnet 5.5 low for the HPC run and table jobs;
      the resource records of D8 made by the runners; SYNC-2 on Sonnet 5.5 medium, approved by Tao) are
      covered by this rule (Tao, 2026-12-13). They are not a "models" stop.
14. **(v6) Relay of main sessions** (Tao, 2026-12-12 17:0x to 17:1x). A long run of steps may be split over
    named main sessions that hand over by `RELAY.md` (handoff file, start prompt, one message to the exact
    next name; a phone push at every stop). Stage 3 starts in a new main session (Tao, 2026-12-13).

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

**(v2)** The table has two more columns: where the step runs, and its state. "Mac" is Tao's Mac;
"HPC" is `red.moffitt.org`. Draft 1's report steps S2 and S4 are renamed REP-2 and REP-4, because S
now names the package. **(v5)** The states are those of 2026-12-11. The steps S7 to S12 are removed
with package S. The steps of stage 2 are in the tables of section 11.3. **(v6)** States of 2026-12-13. The
model columns follow point 13 of 11.1. The steps of stage 2b and stage 3 are in section 11.4.

| Id | Work | Model | Effort | Checked by | Where | State |
|---|---|---|---|---|---|---|
| Main | Briefs, dispatch, rulings, the log of section 16, talking to Tao. Writes no study code. | Opus 5.5 by D8; Tao sets it with `/model` (Fable 5.2 since 2026-12-07) | high | — | Mac | running |
| G-A, G-B, G-C, G-D | Gate reviews, from the code, the check outputs and the tables, not from the authors' summaries; `log/G-<id>.md` | Opus 5.5 | xhigh | main session relays to Tao | Mac, on tables synced from the HPC | **(v5)** G-A done 2026-12-11 (PASS WITH CONDITIONS); **(v6)** G-B done 2026-12-13 (PASS WITH CONDITIONS); G-B1 (v6) after step 1.12 |
| R-C7, R-D4, R-E2, R-DE8, R-DE10 | Resource estimate before each submission and the record of actual use after it, from the resource script only. Not for approval. | Haiku 5.5 high; **(v6)** from 2026-12-12: the Sonnet 5.5 low runner of the array (11.1, point 13) | | main session | HPC | with each array |
| **Stage 1** | | | | | | |
| A1 | Isolation rules, card schema, Salehi whitelist, evidence rule | Fable 5.2 | high | A5 | Mac | done (`RULES_Ver2.md` in force) |
| A2 | Sealed register, path guard, static check, their tests | Sonnet 5.5 | medium | A5 | Mac | done |
| A3 | Salehi time-point summary (data steward) | Sonnet 5.5 | medium | A5 | Mac | done |
| A4 | Provenance ledger from the audit's 44 defaults | Sonnet 5.5 | high | A5 | Mac | done |
| A4b (v2) | Ledger rows still to enter: `DESIGN.md` 13 and 13b, and the choices of package S | Sonnet 5.5 | high | G-A | Mac | **(v5)** done (106 rows; `log/A4b.md`) |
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
| C7 | HPC: timing pilot, rate pilot, populations, replay gate, data sets, sacct | Sonnet 5.5 | medium | main session; R-C7 | HPC | **(v5)** done: populations 3,560, replay 109 of 109, fair data sets 39,160, bias arm 28,480, all with 0 failed (the resumed runs were at Sonnet 5.5 high: deviation) |
| C8 | Qualification run, tables, figures; the report; the check of its numbers | Sonnet 5.5 medium (run); Opus 5.5 high (report); Fable 5.2 high (number check) | | G-A | phase 1 Mac; phase 2 HPC; report and check Mac | **(v5)** done: `report/QUALIFICATION.md`. The number check ran on Sonnet 5.5 high (deviation); G-A recomputed Q1 to Q4 |
| MAP (v2) | `ANALYSIS_MAP.xlsx`, the bilingual step map, brought up to this version | Sonnet 5.5 | low | main session | Mac | **(v5)** done at G-A (`ANALYSIS_MAP_Ver2.xlsx`); again at G-B |
| V-alfak (v5) | Check of section 2's description of alfak's start with the alfak library of benchmark_rc (P9) | Sonnet 5.5 | medium | main session | HPC | done 2026-12-11 (`log/V_alfak.md`) |
| **S1–S6 (v2)** | Package S, stage 1: definition and its audit, bounds, code and its audit, the truth checks S5a and S5b with their readings and number checks, the bias arm. Models and efforts as in version 4 (S5a and S5b were run by Opus 5.5 high and Sonnet 5.5 high: deviations, logged) | — | — | G-A | Mac; HPC | **(v5)** done; the package is closed (section 17) |
| **Close-out of G-A (v5)** | | | | | | |
| CO-mem | The 16 index lines with real-data findings moved out of the memory index that is loaded by itself (Q8) | main session | — | Tao | Mac | done 2026-12-11 21:52; the check of section 5 has still to read "no" in a new session |
| A4-G | Split guard, its static check and tests (G-A condition C3; Q9); then the changes its audit asks for | Sonnet 5.5 | high | A5-G | Mac | written 2026-12-11 21:57 (`log/A4_guard.md`); being fixed after the audit |
| A5-G | Audit of A4-G (`log/A5_guard_audit.md`); re-check after the fix | Opus 5.5 | high | main session | Mac | audit done 2026-12-11 22:06: PASS WITH CHANGES; re-check next |
| A6 | Ledger rows 225 to 233, which supersede nine rows (Q10); the card label of `organoids_005` | Sonnet 5.5 | low | main session | Mac | done |
| A7 | `start/CLOSED.md` and the erratum N1 of the definition | Sonnet 5.5 | low | main session | Mac | done |
| A8, A9 | This plan (A8); its independent review (A9, `log/A9_plan_review.md`) | Fable 5.2 high (plan); Opus 5.5 high (review) | | Tao | Mac | written; reviewed 2026-12-11 22:17: PASS WITH CHANGES; the changes are made |
| A10 | The dry leftovers of S5b removed on `_main` (Q11) | Haiku 5.5 | low | main session | HPC | done |
| **Stage 2 (v5)** | | | | | | |
| D1, E1, RUN-2, E2, D2, D3, D3-T, E3, P-fit, D4, E4, E4a-1, E4a-2, REP-2, MAP | **(v5)** Rewritten: every step with its content, model, effort, dependency, check and place is in section 11.3 | | | | | **(v6)** done 2026-12-13; E4-att not run (Tao "b"); runners as in 11.1 point 13 |
| **Close-out of G-B and stage 2b (v6)** | | | | | | |
| A11, A11-R | This plan (A11); its review (A11-R) | Opus 5.5 high (plan); Sonnet 5.5 medium (review) | | Tao | Mac | written 2026-12-13; review next |
| 0.3, 0.4; 1.1 to 1.13 | Ledger batch, clean-up; the O-L1b steps and gate G-B1 | section 11.4 | | | | after Tao confirms version 6 |
| S7, S8 | **(v5) Removed** with package S (start measures; start ceiling). D3 no longer audits S7 | | | | | — |
| **Stage 3** | | | | | | |
| D5 | Design notes of the prior candidates | Fable 5.2 | xhigh | D5a | Mac | after G-B; **(v6)** step 2.1 (L2); L1 only after G-B1 passes |
| D5a | Review of the notes before any code | Opus 5.5 | xhigh | main session | Mac | after G-B; **(v6)** step 2.2 |
| D6 | Prior candidates as patches | Opus 5.5 | xhigh | D7 | Mac; builds on the HPC | after G-B; **(v6)** step 2.3 |
| D7 | Audit of D6 | Fable 5.2 | high | G-C | Mac | after G-B; **(v6)** step 2.4 |
| D8 | Candidate checks (identity, modes, null, crossed) | Sonnet 5.5 medium (runs); Opus 5.5 high (analysis). **(v6)** Runs: Sonnet 5.5 low; analysis: main session, Opus 5.5 high | | G-C | HPC | after G-B; **(v6)** step 2.6 |
| E5 | Design note of the forecast candidates | Fable 5.2 | xhigh | D5a's reviewer (Opus 5.5 xhigh) | Mac | **(v6)** not run (Tao, G-B) |
| E6 | Forecast candidates as patches or study code | Opus 5.5 | xhigh | E7 | Mac; builds on the HPC | **(v6)** not run |
| E7 | Audit of E6 | Fable 5.2 | high | G-C | Mac | **(v6)** not run |
| S9, S10 | **(v5) Removed** with package S (design note of the start forms; their patches) | | | | | — |
| DE8 | Development and crossed runs; analysis. **(v5)** No start form (S11 removed). **(v6)** Prior forms only | Sonnet 5.5 medium (runs); Opus 5.5 high (analysis). **(v6)** Runs: Sonnet 5.5 low | | R-DE8; G-C | HPC | after G-B; **(v6)** step 2.7 |
| DE9 | Combination runs; the choice of K*, K*-prior and K*-forecast by rule **(v5: no K*-start)**. **(v6)** K* only (9.3) | Sonnet 5.5 medium (runs); Opus 5.5 high (analysis). **(v6)** Runs: Sonnet 5.5 low | | G-C | HPC | after G-B; **(v6)** step 2.8 |
| **Stage 4** | | | | | | |
| DE10 | **(v5)** The check of the sealed manifest; then the confirmation runs on the sealed set; analysis (S12 removed; the sealed bias arm is not read) | Sonnet 5.5 medium (runs); Opus 5.5 high (analysis). **(v6)** Runs: Sonnet 5.5 low | | R-DE10; G-D | HPC | after G-C |
| REP-4 | Final report on the simulations; the check of its numbers; the ledger closed (A4) | Opus 5.5 high (report); Fable 5.2 high (number check) | | G-D | Mac | after G-C |
| **Stage 5** | | | | | | |
| F1 | Plan of the final real-data test | Opus 5.5 | high | Tao | Mac | only with Tao's approval |
| F2 | Its runs (data steward) | Sonnet 5.5 | medium | Fable 5.2 high (number check) | where the data are | only with Tao's approval |

Work without a dependency runs at the same time. Steps that change code run one after another in the
shared folder; read-only work (notes, audits, reviews, number checks) runs in parallel with them. At
most 2 heavy R processes on the Mac. **(v5)** The order of stage 2 is in section 11.3.

### 11.3 (v5) Stage 2: steps, order, gates and stops

Stage 2 answers two questions on the development half. Which level of the prior has a ceiling worth
developing (package D)? Where does KARST forecast worse than alfak, and why (package E)? It changes
no default and fits no sealed file.

**(v6) Done on 2026-12-13; the tables below are its record.** How it ran (G-B 1 to 3, 6):
- Every step ran except E4-att and the cause rule (Tao, "b", 2026-12-13 15:29). Added steps: TRUTH, SYNC2-prep,
  its audit and fixes, SYNC-ADD1. The "new session" of phase 2.0 was replaced by Tao's "Go ahead"; from
  2026-12-12 17:0x the work went through the relay S3 to S7 (11.1, point 14).
- Counts as planned: 93,060 baseline fits, 106,434 D4 fits (O-L1 and its crossing off N-flat), 141,680 forecast
  runs, 131,814 D4 scores. The 5% rule read 0.00% in every array; no fit ran out of memory.
- Runners, resource records and re-checks ran on the models of 11.1 point 13 (covered by Tao's token rule).

**Phase 2.0: close-out of G-A (no fit).**

| Step | Content | Model · effort | Depends on | Check or gate | Where |
|---|---|---|---|---|---|
| A4-G fix | The changes the audit asks for (F1 at least: the liveness check; sealed landscapes in the lookup) | Sonnet 5.5 · high | audit A5-G (done: PASS WITH CHANGES) | A5-G re-check | Mac |
| A5-G re-check | Re-check of the fixed split guard and its static check | Opus 5.5 · high | A4-G fix | main session | Mac |
| A9 | Independent review of this plan (done 2026-12-11 22:17: PASS WITH CHANGES; changes made by A8) | Opus 5.5 · high | A8 | Tao | Mac |
| Tao | Confirms version 5 and settles the points of section 14.2 | person | A9 | — | — |
| New session | Tao starts the main session anew, so that the reduced memory index is the one loaded. The first agent's check of section 5 must read "no" | person; then the first agent | Tao's confirmation | a "yes" is logged and told to Tao | Mac |

**Phase 2.1: notes and code (Mac; no fit).** Notes may be written at the same time. Code steps run
in the order of the table. The score, table and attribution scripts (D4-tab code, E4 code) may be
written while the arrays of phase 2.3 run, but each is audited and synced before it reads a result.

| Step | Content | Model · effort | Depends on | Check or gate | Where |
|---|---|---|---|---|---|
| D1 | Note and code of package D's measures (`R/kn_measures.R`) with unit tests. The note fixes before any fit: the large-step threshold and call rule, the strata with the rate level, the condition groups of each level, the smallest numbers, how lit4 is left out of the gain statistics, the RMSE threshold of L4's second route | Opus 5.5 · high | version 5 confirmed | D3 | Mac |
| E1 | Note and code of the forecast measures and references (`R/kn_forecast_measures.R`) with unit tests. The note fixes before any forecast is scored: the references by arm, the 12 groups, the deficit rule without lit4, each attribution item, the smallest numbers | Opus 5.5 · high | version 5 confirmed; code after D1's | E3 | Mac |
| RUN-2 | Shared runner of stage 2, written to the ten rules of section 5: task tables for both arms from the frozen design tables (development rows through the split guard); the array task for fits and for forecasts, one fit or run per task; one file and one record per fit, named by its id; skip of existing results; failed-row lists and tier reruns; arrays cut below the Slurm limits, one add-hours monitor per array; the resource script; tests and a dry run | Opus 5.5 · high | D1, E1 (record formats); the split guard re-checked | E3 | Mac |
| E2 (code) | Fit task for KARST 1.1.4 rc and both alfak builds with the rate as an argument; the forecast task copied from the expansion (`Code/expansion/forecast/30_forecast_task.R`) and given the arms and the references | Sonnet 5.5 · medium | RUN-2 | E3 | Mac |
| D2 (patches) | Oracle variants O-L1 to O-L4 and O-all as patches on the db9893c export; `driver_known.patch` and B7b copied with hashes; the build script and the identity check | Fable 5.2 · xhigh | version 5 confirmed (design); code after E2's | D3 | Mac |
| D3 | Audit of D1; audit of D2 | Fable 5.2 · high (D1); Opus 5.5 · xhigh (D2) | D1; D2 | G-B | Mac |
| D4-tab (code) | Score and table scripts of D4: per-fit scores, ceiling tables, the level rule with both routes | Opus 5.5 · high | D1 | D3-T | Mac |
| D3-T | Audit of the D4-tab scripts against D1's note and rules 1 to 7 of section 5, before they are synced or read a fit | Fable 5.2 · high | D4-tab (code) | G-B | Mac |
| E4 (code) | Scripts of E4: forecast scores, the deficit map, the attribution variants and their task tables | Opus 5.5 · high | E1; RUN-2 | E4a-1 | Mac |
| E4a-1 | Audit of the E4 scripts against E1's note and rules 1 to 7 of section 5, before they are synced, before any score job and before any attribution array | Fable 5.2 · high | E4 (code) | G-B | Mac |
| E3 | Audit of E1, RUN-2 and E2: the code read against the ten rules of section 5, with the outputs of the two static checks | Fable 5.2 · high | E2 (code) | G-B | Mac |

**Phase 2.2: sync, builds, identity, pilot (HPC).**

| Step | Content | Model · effort | Depends on | Check or gate | Where |
|---|---|---|---|---|---|
| SYNC-2 | Audited code synced to `_main`; the hashes of the frozen tables and code checked; the two static checks on the HPC copy. Repeated for each later piece of audited code | Haiku 5.5 · low | E3 for the baseline code; D3 for the oracle builds; D3-T and E4a-1 for the score, table and attribution scripts | main session | HPC |
| D2 (builds) | Oracle libraries built; identity: with every option off a fit is bit-identical to the base build | Haiku 5.5 · low (runs the audited script) | D3, SYNC-2 | stop rule "bit identity" | HPC |
| P-fit | Pilot. About 1,200 baseline fits (three methods, both arms, every rate level, design and generator; rows of the production tables, kept) and their forecasts; then about 100 fits per oracle build. It reads time, peak memory and status only, never a score. It gives the starting memory tiers and the estimates | Sonnet 5.5 · medium (run); Haiku 5.5 · high (record) | SYNC-2; D2 (builds) for the oracle part | main session; told to Tao in chat, no waiting | HPC |

**Phase 2.3: arrays (HPC; one fit per task).** The three arrays
may run at the same time.

| Step | Content | Model · effort | Depends on | Check or gate | Where |
|---|---|---|---|---|---|
| E2-fit | Baseline fits of KARST, alfak-dev and alfak-main: 52,800 in the default arm, 40,260 in the oracle arm | Sonnet 5.5 · medium; R-E2: Haiku 5.5 · high | P-fit | completeness list; 5% rule counted per fit | HPC |
| E2-fc | Baseline forecasts and references: at most 141,680 runs | Sonnet 5.5 · medium | E2-fit, per method and arm | the same | HPC |
| D4-fit | Oracle fits in the oracle arm: at most 107,064 | Sonnet 5.5 · medium; R-D4: Haiku 5.5 · high | P-fit (oracle part); identity | the same | HPC |

**Phase 2.4: tables, attribution, report.**

| Step | Content | Model · effort | Depends on | Check or gate | Where |
|---|---|---|---|---|---|
| D4-tab (run) | Ceiling tables by level, arm and rate level; the level rule with both routes | Opus 5.5 · high | D4-fit; E2-fit (the default of the oracle arm); D3-T and its sync | REP-2 number check; G-B | HPC (score jobs); Mac |
| E4-map | Deficit map: the default arm decides, the oracle arm is beside. The deficit groups are written down before any attribution run | Opus 5.5 · high | E2-fc; E4a-1 and its sync | E4a-2 | HPC (score jobs); Mac |
| E4-att | Attribution in the deficit groups: at most 14,344 fits with B7b (3,420 of them are D4's r1 fits, reused) and at most 92,048 forecast runs; analysis; the cause rule | Opus 5.5 · high (analysis); Sonnet 5.5 · medium (runs) | E4-map; E4a-1 | E4a-2 | HPC; Mac |
| E4a-2 | Audit of the results of E4: the map, the groups, the attribution tables and the cause rule, from the per-run records | Fable 5.2 · high | E4-att | G-B | Mac |
| REP-2 | Stage-2 report: fit health by level and arm, ceilings, deficit map, attribution; then the check of its numbers | Opus 5.5 · high (report); Fable 5.2 · high (number check) | D4-tab (run), E4a-2 | G-B | Mac |
| MAP | The step map updated | Sonnet 5.5 · low | REP-2 | main session | Mac |
| G-B | Gate review, from the code, the check outputs, the per-fit records and the tables | Opus 5.5 · xhigh | REP-2 | Tao | Mac |

D2 keeps the xhigh of versions 3 and 4 (Tao, 2026-12-07). The resource records keep Haiku 5.5 high
(D8). RUN-2 is at Opus 5.5 high on the reviewer's advice: it holds the failure rules, the tier reruns
and the cutting of arrays (scheduling and timing), and every guard rule rests on it. Version 4 split
E4a from E4 as one audit after the runs; here the code is audited before it runs (D3-T, E4a-1) and the
results after (E4a-2; the number check of REP-2).

**What each arm decides at the gates (v5).**

| Gate | The oracle arm decides | The default arm decides | Both arms |
|---|---|---|---|
| G-B | The level rule of 8.2: the R-large route for L1 to L4 and the RMSE route for L4, on lit1 to lit3 | The deficit groups; the causes that go on for the items other than the rate | Fit health by level, lit4 included; completeness and the per-fit records; the rate items compare the two arms; the split-guard and static-check outputs of every array; the code audits made before each script ran |
| G-C | The development gain of each prior candidate and its crossed check | The development gain of each forecast candidate; the external-range candidate also on r1 | No loss on the development half, modes, identity; the overshoot rule of DE9; lit4 only in no-loss and fit health |
| G-D | G-1 | E-gain, E-keep | N-a to N-f |

The G-C and G-D rows are the proposal of sections 8.3, 8.4 and 9.4; Tao confirms them at G-B (V2). **(v6)**
Confirmed on 2026-12-13, with N-a also on the passed groups and E-keep for K*-prior; E-gain is not run (9.4).

**Stops for Tao in stage 2.**
1. **Before stage 2:** the confirmation of this version, with the points of section 14.2.
2. **During stage 2:** any stop rule of section 13.
3. **Gate G-B:** the report, then stop. Tao decides which levels and causes go on; what happens to a
   cause without a candidate; the arms of the later criteria (8.4, 9.4); whether stage 3 starts.

Told to Tao in chat without waiting: the pilot's costs and the memory tiers; every submission; the
sacct record of every array.

Only a person can do: the confirmations above, and the start of a new main session.

### 11.4 (v6) Stage 2b and stage 3: steps, order, gates and stops

Two lines run after Tao confirms this version. **Phase 1 (stage 2b)** judges L1 again with the corrected oracle
O-L1b (8.2). **Phase 2 (stage 3)** develops L2 (8.3). Phase 0 comes first.
- At most one high-effort agent at a time (11.1, point 13). Runners on the HPC may run beside it.
- Code steps run one after another in the shared folder. Phase 2 starts its first step (2.1) once step 1.6 is
  done, so that its notes and code run beside phase 1's HPC steps (1.7 to 1.10).
- When a step of each phase is ready at the same time, the step of phase 1 goes first: G-B1 decides whether L1
  joins stage 3.
- Every developer agent starts as in 11.1, point 12. Every script that reads a population, a data set, a fit or
  a forecast follows rules 1 to 10 of section 5 and is audited before it is synced or reads anything.

**Phase 0: close-out of G-B (no fit).**

| Step | Content | Model · effort | Depends on | Check or gate | Where |
|---|---|---|---|---|---|
| 0.1 | Review A11-R of this version; A11 makes the changes | Sonnet 5.5 · medium | A11 | Tao | Mac |
| 0.2 | Tao confirms version 6 | person | 0.1 | — | — |
| 0.3 | Ledger batch (G-B condition C3; section 5): rows for the 18 choices of D1's note section 2; E1's thresholds (eps, the minimum of 6 base landscapes, the folds); the "far end" reading of O-L1 (D3_D2 F6, judgement); Tao's stage-2 rulings; his G-B decisions, with rule G-B1 as fixed before any O-L1b fit. In the format of `isolation/LEDGER_FORMAT.md`; appended rows only | Sonnet 5.5 · high | 0.2 | the main session's format and prefix check (as done 2026-12-13 18:37); main session | Mac |
| 0.4 | Clean-up (Tao, 2026-12-13): delete `log/E4a_2_work/run2/` (the copy of development score records; the other files of `log/E4a_2_work/` stay); on the HPC, a README in `results/run2/usage/` that labels the scripts "unaudited, feeds nothing, never run by an array" (kept by Tao, 2026-12-12 14:4x) | Sonnet 5.5 · low | 0.2 | listing before and after; main session | Mac; HPC (file write on a login node only) |
| 0.5 | New main session for stage 2b and stage 3 (Tao, 2026-12-13). The current session writes the handoff and the start prompt; the new session logs its start check in `log/MAIN.md` | person; then the main session | 0.2 | start check "no" | Mac |

Steps 0.3 and 0.4 may run in either session. Both end before steps 1.1 and 2.1.
**(v6) State 2026-12-13 18:5x:** 0.3 done before confirmation (A12, Sonnet 5.5 medium; `isolation/LEDGER.tsv` rows 234-286; check by the main session 18:37); the row of rule G-B1 is added once Tao confirms this version. 0.4 done (18:35: `log/E4a_2_work/run2/` deleted; HPC `results/run2/usage/README.md` written). In `log/MAIN.md` the chat numbering calls A11 "0.1" and A11-R "0.2".

**Phase 1: the corrected L1 ceiling O-L1b (stage 2b).**

| Step | Content | Model · effort | Depends on | Check or gate | Where |
|---|---|---|---|---|---|
| 1.1 | **D1b**, design note, before any code. The technical definition of "odd end" (which large steps, which end, from which field of the generator's truth); what O-L1b does in groups whose landscapes carry no such mark (D1b fixes it; section 3 applies to any group it leaves undefined); the per-fit record (states widened, of them carrying the mark); rule G-B1 made exact without loosening; the fit list and its count; its choices for the ledger | Fable 5.2 · high | 0.3 | 1.2 | Mac |
| 1.2 | Review of D1b against 8.2 and G-B 4; then D1b's ledger rows (Sonnet 5.5 · medium) before step 1.8 | Opus 5.5 · high | 1.1 | main session | Mac |
| 1.3 | O-L1b as a patch on the db9893c export, an option of the stage-2 oracle build so that it crosses with B7b; build script; identity test: with every option off, bit-identical to the stage-2 base build, and O-L1 unchanged | Opus 5.5 · high (Tao, 2026-12-13 18:4x: Opus, not Fable, for this step; author and auditor 1.4 are separate agents) | 1.2 | 1.4; stop rule "bit identity" | Mac |
| 1.4 | Audit of 1.3 against D1b and rules 1 to 7 of section 5 | Opus 5.5 · xhigh; re-checks Sonnet 5.5 · medium | 1.3 | main session | Mac |
| 1.5 | D4-tab code: the label O-L1b in the score and table scripts; item 3 of G-B1 (median paired ratio RMSE(O-L1b) / RMSE(default) at distance 0, by group, with its interval shown); the G-B1 verdict file | Opus 5.5 · high | 1.2; code after 1.4 | 1.6 | Mac |
| 1.6 | Audit of 1.5 against D1's note, D1b and rules 1 to 7 of section 5, before the scripts are synced or read a fit | Fable 5.2 · high; re-checks Sonnet 5.5 · medium | 1.5 | main session | Mac |
| 1.7 | Sync of the audited code to `_main` (add-only; hashes; both static checks on the HPC copy); O-L1b build; identity on the HPC image | Sonnet 5.5 · low | 1.4, 1.6 | stop rule "bit identity"; static checks | HPC |
| 1.8 | Pilot: about 100 O-L1b fits, with and without B7b, over rate levels and generators (rows of the production table, kept). Time, peak memory, status and states widened only; never a score | Sonnet 5.5 · low | 1.7; D1b's ledger rows | main session; told to Tao in chat, no waiting | HPC |
| 1.9 | Array: O-L1b and O-L1b with B7b, oracle arm, main populations at lit1 to lit3 and r1 beside, on the two-time-point development data sets of the groups where D1b defines O-L1b: **at most about 23,472 fits** (11,736 data sets × 2; 8,316 main and 3,420 r1). One fit per task; static checks before; estimate in `log/hpc_estimates.md` before, sacct in `log/hpc_actual.md` after | Sonnet 5.5 · low | 1.8 | completeness; the 5% rule per fit | HPC |
| 1.10 | Score and table jobs with the audited scripts (sbatch to a compute node, never on a login node); the G-B1 cells and verdict; copies of the tables to the Mac | Sonnet 5.5 · low | 1.9 | the main session reads the tables | HPC; Mac |
| 1.11 | **REP-2b**, addendum to REP-2: O-L1b against the default and beside O-L1, by group and rate level; the three items of G-B1; R-large by edge set (all, both ends observed, one end unobserved); RMSE, Spearman and coverage at distances 0 to 2; states widened per fit; fit health | Opus 5.5 · high | 1.10 | 1.12 | Mac |
| 1.12 | Number check of REP-2b | Fable 5.2 · high | 1.11 | 1.13 | Mac |
| 1.13 | **Gate G-B1**, from the code, the check outputs, the per-fit records and the tables | Opus 5.5 · xhigh | 1.12 | **stop for Tao**: L1 into stage 3, or closed | Mac |

**Phase 2: stage 3 for L2** (beside phase 1's HPC steps; 8.3). The fit counts of stage 3 are set by D5's note
and estimated before each array (section 12).

| Step | Content | Model · effort | Depends on | Check or gate | Where |
|---|---|---|---|---|---|
| 2.1 | **D5** for L2: at most two forms, starting from K0a (Student-t) and K0c (screening); the exact form, its hyper-prior, how it enters the Laplace approximation, its thresholds (calibrated on the development half, with the 11-day interval in the null data); the fit lists of D8 and DE8; its choices for the ledger. Brief from this plan's text only (8.3) | Fable 5.2 · xhigh | 0.3; 1.6 done | 2.2 | Mac |
| 2.2 | **D5a**, review of D5 before any code, and of the briefs of 2.1 and 2.3 for the `organoids_005` exposure; then D5's ledger rows (Sonnet 5.5 · medium) before the first fit | Opus 5.5 · xhigh | 2.1 | main session | Mac |
| 2.3 | **D6**, the L2 forms as patches on the db9893c export; build script; identity test | Opus 5.5 · xhigh | 2.2 | 2.4; stop rule "bit identity" | Mac; builds on the HPC |
| 2.4 | **D7**, audit of D6 | Fable 5.2 · high; re-checks Sonnet 5.5 · medium | 2.3 | G-C | Mac |
| 2.5 | Sync, builds and identity on the HPC image; static checks | Sonnet 5.5 · low | 2.4 | stop rule "bit identity" | HPC |
| 2.6 | **D8**, the checks of each candidate (8.3: identity, modes, null, crossed) in the arms settled by V2 | Sonnet 5.5 · low (runs, estimates, sacct); main session, Opus 5.5 · high (analysis) | 2.5 | G-C | HPC; Mac |
| 2.7 | **DE8**, development and crossed runs of the forms that pass D8; analysis | as 2.6 | 2.6 | G-C | HPC; Mac |
| 2.8 | **DE9**, combination and the choice of K* (9.3) | as 2.6 | 2.7; L1's D8 if L1 joined | G-C | HPC; Mac |
| 2.9 | Confirmation mode of the split guard (section 5, "The seal"); its audit | Sonnet 5.5 · high; audit Opus 5.5 · high | none (before G-C) | G-C | Mac |
| 2.10 | **Gate G-C** | Opus 5.5 · xhigh | 2.8, 2.9 | **stop for Tao**: release of the sealed set | Mac |

- **L1's candidates join only after G-B1 passes** and Tao puts L1 into stage 3. Then L1 gets its own D5 note
  (Fable 5.2 xhigh), D5a, D6, D7 and D8, as steps 2.1 to 2.6. DE8 of L2 does not wait for them; DE9 does.
- If G-B1 fails, L1 closes, with the O-L1b tables as its record, and phase 2 goes on for L2 alone.

**Stops for Tao in stage 2b and stage 3.**
1. **Before:** the confirmation of this version (0.2).
2. **Any stop rule of section 13,** including the new G-B1.
3. **D1b (1.1):** if no group of L1 carries a mark that defines the odd end, rule G-B1 cannot pass in any group.
   This is the "ill-posed" stop of section 13, before any code.
4. **Gate G-B1 (1.13):** Tao decides whether L1 enters stage 3 or closes. **(v6; V21, Tao 2026-12-13 18:4x)**
   Phase 2 (L2) does not wait for G-B1: it goes on; only L1's candidates wait for Tao's decision.
5. **Gate G-C (2.10):** the report, then stop. Tao releases the sealed set.

Told to Tao in chat without waiting: the pilot's costs and memory tiers; every submission; the sacct record of
every array.

Only a person can do: the confirmation of this version, the start of the new main session, the decision at G-B1,
and the release at G-C.

## 12. HPC and resources

**(v5)** This section is amended by Tao's decisions of 2026-12-11: the HPC is usable at any time;
one fit per task (bundling only as a fallback on Tao's word); fits climb a fixed memory ladder. The maintenance rules of versions 2 to 4,
the note on the cluster fault of 2026-12-07 and the launch test are removed. The maintenance is over
and the launch test passed (job 24878511, 2026-12-11 09:24).

**Rules.**
- **No CPU-hour cap, no compute threshold that stops the work, and no approval of resource reports**
  (Tao, 2026-12-05; global rule).
  - Before each submission the estimate goes into the log: tasks, memory, time limit, CPU-hours.
  - Jobs are then submitted without waiting.
  - After each array the actual use from sacct (CPU-hours, wall time, failures) goes into the log
    and the reports.
  - Tao is told in chat what was submitted.
- **(v5) One fit per task** (Tao, 2026-12-11 23:1x: the HPC load is low; use the original way of
  submitting). One Slurm array task runs one fit, one forecast run or one table row, as in stage 1.
  No throttle. One add-hours monitor per array (qos small, 3 days).
  - One record per fit: each fit and each forecast run has its own result file, whose name begins with
    its id (section 5), and its own run record: seed, status, seconds, peak memory, memory tier, code
    hash, arm and the β given. A task skips a row whose result exists.
  - Slurm limits: an array has at most 100,000 elements (`MaxArraySize` 100001) and an `--array` list
    at most about 4,000 characters, so the larger arrays are cut into pieces below both limits.
  - Fallback: the admins said on 2026-12-11 that the backfill scheduler looks at no more than 500 jobs
    per cycle. If this project's jobs again stay pending with reason "Priority" while many cores are
    idle, the main session tells Tao and offers the bundled form (20 to 60 minutes per task, fewer
    than 100 pending), kept in `log/bundling_version/PLAN_Ver5_bundled.md` section 12. It is not used
    without Tao's word.
- `--qos=xxlarge`, `--time` at most 12:00:00.
- With every array, an add-hours monitor in qos small for 3 days. After each array, sacct is checked
  for TIMEOUT.
- NODE_FAIL is never resubmitted (Slurm requeues it).
- **(v5) Memory.** The starting tier comes from the pilot.
  - **(v6) Starting tiers from stage 2** (G-B 3): KARST fits at 4G (r1), 8G (lit1, lit2), 32G (lit4).
    **KARST lit3 fits start at 16G** (Tao, 2026-12-13): in stage 2 they peaked at 8.0 GB on the 8G tier, with
    no margin. This holds for every KARST fit of stage 2b and stage 3 (O-L1b, candidates, DE8 to DE10). A new
    build's pilot may raise a tier, never lower it below these.
  - **Fits:** a fit that runs out of memory is rerun alone at 128G, then 256G, then 512G, then 1000G
    (Tao's ladder; `log/MAIN.md`, 2026-12-11 20:06). It is recorded as a failed fit only at 1000G.
  - Populations, data sets and forecasts: rerun at the next tier, up to 1000G.
  - A table job that pools every score starts at 128G (the S5b score needed 58 GB).
- **(v5) The 5% stop rule counts fits,** not tasks: crashes, time-outs, out-of-memory at the top
  tier and missing files. A caught and recorded error of a method is an outcome and does not count
  (`design/DESIGN.md` 16.3).
- **(v5)** Before every array the two static checks of section 5 run, and their outputs are logged.
- Results, outside the clone, under `/share/lab_crd/taoli/Project/karst_dev/`. **(v2)** Three folders:
  - `karst_next_20261205_1433_main`: the main line. All work goes here.
  - `karst_next_20261205_1433`: the first folder, with the rate pilot and the original ABM-alfak
    lit4 tasks. Read only.
  - `karst_next_20261205_1433_sideline`: the fast lit4 pilot results. Read only.
- Image and libraries:
  - the rc image of benchmark_rc, read only;
  - the alfak libraries of benchmark_rc, read only;
  - this study's builds in its own `lib_*`.
- **(v2)** Slurm commands need a login shell (`bash -lc`). The array size limit is 100,001.
- **(v5)** A check of the HPC reads job states only (Tao, 2026-12-08). Jobs of other projects in the
  queue are never touched.
- **(v6) Login nodes** (Tao, 2026-12-13 01:15; HPC requirement): no multi-core work and nothing longer than 15
  minutes on a login node. Score, table, check and missing-row jobs, R analyses and builds go to a compute node
  with sbatch (`--qos=xxlarge`, one task); their exit code is read with sacct.
- **(v5) Removed:** the maintenance window and its deadline; the state of the cluster on 2026-12-07;
  the launch test as a first action. The frozen files that still refuse before 2026-12-11 18:00 work
  as they are after that time.

**Sizes (v2;** `design/DESIGN.md` 1; not limits). Estimates are logged before each array and the
sacct record after it (`log/hpc_estimates.md`, `log/hpc_actual.md`).

| Item | Count | State, actual use or estimate |
|---|---|---|
| Conditions | 75 (61 with a development half; T, S and M-X are sealed only) | fixed |
| Base landscapes | 720 base seeds (300 development); 2,040 landscapes for ABM-Karst, 680 also for ABM-alfak | fixed |
| Populations | 3,560 (1,600 development): 2,720 at lit1–lit4 and 840 at r1 | made: 215.9 CPU-hours (estimate 409), longest task 2.00 h, peak 4.19 GB, 0 failed |
| Data sets, 11 designs | 39,160 (17,600 development) | **(v5)** made: 470.5 CPU-hours (estimate 455.6), 43 s per data set, peak 1.72 GB, 0 failed |
| Bias-arm data sets (S6) | 28,480 (12,800 development) | **(v5)** made: 344.1 CPU-hours (estimate 482), 0 failed. Not fitted (package S closed) |
| S5b truth check | 1,600 development populations | **(v5)** done: 55.7 CPU-hours (estimate 120). The pooled score ran out of memory at 16G and 32G and needed 64G |
| C8 phase 2 | 1,600 development populations, 17,600 data sets | **(v5)** done: 15.8 CPU-hours (estimate 24) |
| **Stage 2 (v5)** | | |
| Development data sets | 17,600: main 13,420 (lit1 3,597; lit2 3,245; lit3 3,322; lit4 3,256) and r1 4,180. With two time points 14,400: main 10,980 (lit1 to lit3 8,316; lit4 2,664) and r1 3,420 | counted from `design/tables/datasets.tsv`, development rows |
| Pilot P-fit | about 1,200 baseline fits and about 500 oracle fits | a few tens of CPU-hours |
| Baseline fits, default arm | 52,800 = 3 methods × 17,600 | as version 4 |
| Baseline fits, oracle arm | 40,260 = 3 methods × 13,420 (the r1 fits are those of the default arm) | new with P1 = B5 |
| Oracle fits (D4), oracle arm | at most 107,064. Main, lit1 to lit3: 75,924 = 8,316 × 9 + 540 × 2. r1: 31,140 = 3,420 × 9 + 180 × 2. The 9 are O-L1, O-L3, O-L4 and O-all, each with and without B7b, and B7b alone; the 2 are O-L2 with and without B7b on the chromosome events. Fewer where a condition has no large step | version 4: up to 109,800, with 10,980 and 25,600 for S8 |
| Attribution fits (E4) | at most 14,344: B7b in the default arm, in deficit groups only, without lit4. 3,420 of them (r1, two time points) are the same runs as D4's "B7b alone" at r1 and are reused; at most 10,924 are new | depends on the number of deficit groups |
| **All fits of stage 2** | at most 211,048: KARST 149,008, the two alfak builds 62,040 | |
| Forecast runs, baseline | at most 141,680. Default arm 88,000: four propagated methods at 5e-5 and the true-landscape reference at the own rate. Oracle arm 53,680. In version 4's unit (method × data set × horizon): 477,840 = 316,800 + 161,040 | one run to the farthest horizon reports at all three |
| Forecast runs, attribution | at most 92,048 = 2 × 10,164 (the two mixed rate items) + 5 × 14,344 | in deficit groups only |
| Stages 3 and 4 | set after G-B | |
| **(v6) Stage 2, as run** | 93,060 baseline fits; 106,434 D4 fits; 141,680 forecast runs; 131,814 D4 scores; 0.00% failed by the 5% rule | G-B 3; the sacct records in the stage-2 run logs |
| **(v6) O-L1b (stage 2b)** | at most about 23,472 fits: O-L1b with and without B7b on 11,736 two-time-point development data sets (8,316 main at lit1 to lit3; 3,420 r1). Fewer where D1b leaves a group out. The default fits and "B7b alone" are reused | estimate from the pilot (1.8) and the sacct of the stage-2 oracle arrays, logged before 1.9 |
| **(v6) Stage 3** | set by D5's note (D8 and DE8 lists); package E adds nothing | estimate before each array |

**(v5) CPU-hour estimates of stage 2, and what they rest on.** Stage 1 ran no fit, so it holds no
fit time. It gives the cost of a population by rate level, the cost of reading data sets, the
memory of a pooled score, and how far its own estimates were off.

| Item | Estimate | Basis |
|---|---|---|
| KARST fits (at most 149,008) | 2,000 to 3,000 CPU-hours | 13 CPU-hours per 1,000 fits (the estimate draft 1 took from the "beyond the prior" plan) and 19.4 per 1,000 (that study's step 1: 517.7 CPU-hours for 26,676 fits). Those fits had other depths and one rate. At lit3 and lit4 a time point holds many more karyotypes; the cost there is unknown |
| alfak fits (62,040) | none before the pilot | no timing of an alfak fit exists inside this study |
| Baseline forecast runs | about 5,700 CPU-hours if a run costs one population: 740 for the runs at 5e-5, 1,030 for the true-landscape reference, 3,950 for the oracle arm. About 4,100 of the 5,700 are lit4 runs at their own rate. **About 28,500 CPU-hours if the cost scales with the 5 replicates of a run** | the stage-1 cost of one population by level (r1 38 s, lit1 12 s, lit2 31 s, lit3 135 s, lit4 912 s; `log/hpc_actual.md`). A forecast run has 5 replicates over at most 70 days; a population is one run over 282 or 312 days. Whether a run costs one population or five is not known |
| Attribution forecast runs | at most about 1,000 CPU-hours, or 5,000 with the factor 5 | the same basis |
| Tables and scores | about 500 CPU-hours | the S5b truth stage: 17 CPU-hours for 14,400 data sets |
| **Sum without the alfak fits** | **about 10,000 CPU-hours** as a planning value; up to about 37,000 if a forecast run costs five populations; plausible range 4,000 to 40,000 | the production arrays of stage 1 used 0.46 to 1.03 times their estimates; its two first pilots used 1.6 and 5.7 times theirs |

- The pilot P-fit replaces every number of this table before the first large array.
- One fit per task: the 149,008 fits are about 149,000 array tasks, cut into arrays of at most
  100,000 elements.
- The estimates are not limits and need no approval.

## 13. Stop rules

Stop, report to Tao, wait:

- **isolation:** a developer subagent read a sealed root, or the guard's tests fail (reported at once);
- **(v5) split guard:** a run stops with `kn_sealed_split_read`; `kn_split_guard_active()` is not
  TRUE in a runner; or one of the two static checks of section 5 fails for an array about to be
  submitted;
- **(v5) memory index:** the start check of a developer agent reads "yes" (section 5);
- **bit identity:** an identity check of a patch fails (**(v5)** K1 and K6 passed in stage 1);
- **generator:** Q1, Q2 or Q3 fails for the main patchy conditions (**(v5)** passed at G-A);
- **runs:** more than 5% of the fits of an array fail (**(v5)** counted per fit; section 12);
- **(v5) pilot (the author's addition; section 14.2, V17):** at lit1, lit2 or lit3 more than half of the default KARST fits of the pilot end
  with a recorded error. That level could then not be judged, and the design of stage 2 is put to
  Tao before the arrays;
- **stage 2:** no level passes the rule of 8.2 and no deficit group has a cause that goes on (the
  question closes with the stage-2 report);
- **ill-posed:** a criterion turns out to be ill-posed;
- **models:** a subagent runs on a model other than the planned one;
- **(v5) seal:** at confirmation the sha256 manifest of the sealed files does not match.
- **(v5) Removed:** the launch test (passed 2026-12-11); the back-projection rule (package S closed
  at G-A by that rule); the identity of the simulator (closed by Tao on 2026-12-11 at 8 of 8
  identical).

The four gates are stops as well (section 4). **(v6)** So is gate G-B1 (8.2; step 1.13): after it the main
session stops, and Tao decides whether L1 enters stage 3 or closes.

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
**(v5)** D7 is overtaken once more: package S is closed, so the initial state is not developed here,
and level L2 is an ordinary level (P2).

### 14.1 (v2) Decided since draft 1

| When | Decision |
|---|---|
| 2026-12-05 | Q1 uses V_B. SA501 and SA604: option C, cells per time point alone do not make a set seen (`RULES_Ver2.md` 5.1). Fable steps on Opus 5.5 while the limit lasts. |
| 2026-12-06 | Literature-rate pilot; the fast ABM-alfak patch in the main line once its output was shown identical; option 1 for the rates (an exception to pilot outcome C); the original lit4 tasks keep running for the identity comparison. |
| 2026-12-07 | Wait for the maintenance to end before any submission. |
| 2026-12-07 | **Package S is part of this study.** Flag rule: the probability that the first sample would have shown the karyotype, with the ratio to the later frequency (Tao's 50%) shown beside. Biased sampling in simulation: capture weights per clone at three strengths, plus one clone missed. Up to four configurations at confirmation. |
| 2026-12-07 | **(v3) Fable 5.2 may run at xhigh** (Tao: "Fable may use xhigh"). D2, D5 and E5 keep draft 1's xhigh; S1 and S9 get it (section 11.1, point 9). |
| 2026-12-07 | **(v4)** Tao confirmed version 3 and the start ("Confirmed. Start"). After the main session's report of its forbidden reads he chose "B": a review by a reviewer who had not seen the content. Verdict (`log/REVIEW_V3.md`): `PLAN_Ver3.md` released after corrections C1–C14, which are this version; `PLAN_Ver2.md` released as a superseded record; `log/interval_look/` released, the alfak example as a record only. |
| 2026-12-07 | **(v5)** P8 given in writing (`isolation/RULES_Ver3.md`); P9 and P10 closed. P6: only the first time point is biased. S-G3 is judged on "one clone missed". The back-projection continues and may use recorded divisions. Pause from 21:4x. |
| 2026-12-08 | **(v5)** A check of the HPC reads job states only. The 10 timed-out original lit4 tasks are not rerun. |
| 2026-12-11 | **(v5)** Pause lifted. The identity check of the original lit4 tasks is closed at 8 of 8. The HPC is usable at any time; every "after 18:00" rule is void. The data path of S5a is confirmed. Large arrays are bundled. The seal is choice A. One NODE_FAIL task (25001843_1) was replaced with Tao's approval; the rule is unchanged. |
| 2026-12-11 21:52 | **(v5) After G-A, all as recommended.** Q1: package S closes; B7b stays only as a crossing control. Q2: S8 is not run. Q3: P1 = B5 (5e-5 by default and a true-rate oracle arm; D's levels judged in the oracle arm, E's deficit map in the default arm). Q4: P2 as proposed. Q5: P3 = the main populations are judged, r1 beside; E4 groups {r1, lit1–2, lit3–4} × 4 sets; lit4 out of the gain criteria, kept in no-loss and fit health. Q6: P4 = the RMSE route at distance 1. Q7: large fit arrays bundled. Q8: the memory-index lines moved. Q9: a shared development-only split guard. Q10: appended "superseded" ledger rows. Q11: the dry leftovers of S5b deleted. |
| 2026-12-11 23:04 to 2026-12-13 17:3x | **(v6)** V1 to V17 as recommended; one fit per task again; the token rule; the relay; the login-node rule; the two "b" of package E (section 16) |
| 2026-12-13 18:2x | **(v6) At G-B:** L1 kept and judged again by O-L1b under rule G-B1 (8.2); L2 goes on; L3 closes; L4 closes with its label; package E: no widening, no forecast candidate, R2-4 to REP-4 and package F; V2 with two additions; stage 3 in a new session; KARST lit3 fits at 16G; clean-up; ledger batch and PLAN entries; the stage-2 model deviations covered by the token rule |

If Tao's "As you recommend" was meant for the integration only, the flag rule returns to him before S1,
the bias model before S6, and the number of configurations before DE9.
**(v5)** That sentence is moot: package S is closed.

### 14.2 (v2) Waiting for Tao

**(v5)** P0 to P10 of version 4 are closed: P1 to P4 by the decisions of 2026-12-11 (14.1); P6, P8,
P9 and P10 on 2026-12-07; P5 and P0 earlier. P7 (the points that are not choices) was reported at
G-A (`log/G-A.md` 8, with its additions: lit4 nearly uninformative; the span holds only for the
union of levels; ploidy not spanned; the ABM-alfak E conditions mostly removed from scoring).

**(v6) Settled.** V1 and V3 to V17 on 2026-12-11 23:04, as the column "Proposed" says (section 16). **V2 on
2026-12-13 18:2x**: as proposed, with two additions, N-a also on the passed groups (8.4) and E-keep for K*-prior
(9.4). The table below is kept as the record of version 5.

What waited (version 5):

| Id | Question | When | Proposed |
|---|---|---|---|
| V1 | Confirmation of this version, after its review | now | confirm |
| V2 | The arm of each criterion in stages 3 and 4: the checks of D8 (8.3), the criteria of 8.4 and 9.4, and the rows G-C and G-D of the arm table in 11.3. Tao decided the arms of stage 2 only | at G-B, before any candidate is fitted | D8: identity, modes and null in both arms, the crossed gain in the oracle arm. G-1 in the oracle arm; N-a to N-f in both arms; E-gain and E-keep in the default arm |
| V3 | "B7b alone" stays in D4 (at most 11,736 fits). It is the reference of the crossed gain in rule 8.2, item 2. S8 is not run, and no start ceiling is read from it | now | keep it; the rule cannot be computed without it |
| V4 | The four r1 groups of E4 are groups in their own right (they can be deficit groups). This is how the plan reads "E4 groups {r1, lit1–2, lit3–4} × 4 sets" | now | as written |
| V5 | lit4 in stage 2. The oracle variants are not run at lit4 (no criterion uses them). The baseline fits and forecasts are run at lit4 in both arms; the oracle-arm lit4 forecasts are the largest single cost (about 3,300 of 5,700 CPU-hours, or five times both if the cost scales with the replicates; a guess) and decide nothing | now | as written; say if the oracle-arm lit4 forecasts are to be dropped |
| V6 | Both alfak builds also run in the oracle arm (40,260 baseline fits instead of 13,420). B5 as written in `design/DESIGN.md` 16.2 gives every method both arms | now | as written |
| V7 | The 26 ledger rows that rest on "judgement" alone (`log/G-A.md` 7): 14 process rows and 12 rows of package S. Not among Q1 to Q11 | now | "judgement" allowed as a labelled kind for process rows; the 12 rows of package S closed with it |
| V8 | The memory index. The move of 2026-12-11 does not reach a session that started before it: the author of this version still had such lines in context. Stage 2 has to start from a new session | before stage 2 | Tao starts a new main session; its first agent reports the check |
| V9 | The draft threshold of L4's second route (a gain of 0.05 in RMSE at distance 1, a judgement), and whether Tao wants to see the thresholds of D1's and E1's notes before the first fit. As written, the notes are audited and the fits do not wait | now | fits do not wait; the thresholds are told in chat |
| V10 | Carried over from G-A: the list `survey/NEEDS_BROWSER.md`; the mouse value in `cards/DESIGN_RANGES.tsv` (outside every range) | any time | leave both as they are until package F |
| V11 | D2 stays at Fable 5.2 xhigh (versions 3 and 4). The user's general tier rule names high for Fable unless a gain is measured | now | keep xhigh for D2 only |
| V12 | The rates of the forecast references (9.2). Written: "true landscape" at the population's own rate in both arms; "neutral" at the arm's β. `design/DESIGN.md` 16.1 leaves this to Tao; option B1 read literally gives every reference 5e-5 in the default arm | now, before E1's note | as written: a reference that is called the truth runs at the true rate |
| V13 | The exact meaning of "evaluable" (section 3). Written: a data set leaves a paired comparison when either fit ended with a recorded error; recorded errors are counted by level and judged in fit health (N-c: no more of them than the default). `design/DESIGN.md` 16.3 leaves this to Tao. The weak side: a candidate that errors more is compared on fewer data sets, and only N-c catches it. The stricter choice: a data set that the default fits and the candidate does not counts as a loss for the candidate | now, before D1's and E1's notes | as written, with N-c judged by level |
| V14 | In E4 the class "lit3 with lit4" is judged on lit3 only, so it is a lit3 group with lit4 beside. This follows from "lit4 out of the gain criteria" only if a deficit verdict counts as a gain criterion. E-keep includes lit4 where evaluable, but the groups it applies to ("where the default led alfak") are then found without lit4 | now, before E1's note | as written |
| V15 | L4's second route: a crossing condition. Written as a proposal: with the initial-state oracle on, the median gain in RMSE at distance 1 is at least half the threshold (draft 0.025 for 0.05). Tao's decision (Q6) named the route only. Without the condition, a gain that exists only while the start is wrong lets L4 go on | now, before D1's note | adopt it, as item 2 of the R-large route |
| V16 | B7b is used in E4 too, as the attribution item "initial state" of draft 1: at most 14,344 fits, of which 3,420 are D4's own r1 fits. Q1 says "only as a crossing control", and V3 covers D4 only | now | keep the item: it costs at most 10,924 new fits and shows whether the start is a cause of a forecast deficit. No start form follows from it |
| V17 | The stop rule "pilot" of section 13 (more than half of the default KARST fits at lit1, lit2 or lit3 end with a recorded error) is the author's addition | now | keep |

**(v6) What waits now** (points of this version that Tao's decisions do not settle; proposed answers):

| Id | Question | When | Proposed |
|---|---|---|---|
| V18 | L1's groups include patchy (Tao, 2026-12-12 01:26), but a pure patchy mixture has no driver layer, so the generator's truth may mark no odd end there. Then L1 can pass G-B1 only in chr, ctx or iso | left to D1b (1.1), not a question for Tao (A11-R F3) | as in 8.2: a group without a mark is not evaluable and counts as not passed; no substitute mark is invented after results |
| V19 | For chromosome and context drivers, every state beyond the driver step carries the multiplier. Widening every such state would repeat O-L1's flaw (many states widened). The odd end is better defined per large step (the end at which the multiplier changes) than per state | left to D1b (1.1), not a question for Tao (A11-R F3) | let D1b define it per step and record per fit how many states are widened (n_wide) |
| V20 | Item 3 of G-B1 (distance-0 ratio) has no interval condition and no crossed counterpart, as decided | recorded, not open (A11-R F4) | as decided; the interval and the crossed ratio are shown beside |
| V21 | While Tao decides at G-B1, phase 2 steps that already run finish and nothing new is dispatched (11.4, stop 4) | decided | **Tao 2026-12-13 18:4x: phase 2 (L2) goes on without waiting for G-B1** (11.4 stop 4) |
| V22 | Step 1.3 (the O-L1b patch) is at Fable 5.2 high by Tao's table; the D2 patches of stage 2 were at Fable 5.2 xhigh (PLAN_Ver5 11.3: "D2 keeps the xhigh of versions 3 and 4 (Tao, 2026-12-07)") | decided | **Tao 2026-12-13 18:4x: step 1.3 on Opus 5.5 high, not Fable** (only this step; other Fable steps unchanged) |

## 15. Folder

    karst_next_20261205_1433/
      PLAN.md                 draft 1 with its log (kept unchanged)
      PLAN_Ver2.md            version 2 (kept unchanged)
      PLAN_Ver3.md            version 3 (kept unchanged)
      PLAN_Ver4.md            version 4 (kept; in force until Tao confirms version 5)
      PLAN_Ver5.md            (v5) version 5 (in force for stage 2; kept unchanged)
      PLAN_Ver6.md            (v6) this plan
      RELAY.md                (v6) the relay of main sessions
      isolation/              RULES_Ver3.md, SEALED.tsv, LEDGER.tsv,
                              (v5) sealed_sha256_20261211.tsv (manifest of the sealed half)
      cards/                  SCHEMA.md, one card per data source, salehi_timepoint_summary.tsv,
                              DESIGN_RANGES.tsv
      steward/                the data steward's scripts and logs (the only code that names real data)
      survey/                 PROTOCOL.md, raw/, DATASETS.md, DATASETS.tsv
      landscape/              DEFINITION.md, the copied and extended landscape code, both ABMs
      start/                  (v2) package S; (v5) closed: a record only (CLOSED.md, the definition and
                              its erratum, BOUNDS.tsv, BIAS_ARM.md, code and tests)
      design/                 condition, split, observation and task tables (frozen)
      patches/, build/, lib_* oracle and candidate builds
      R/, scripts/, hpc/      study code; (v5) R/kn_split_guard.R and R/kn_split_guard_check.R
      briefs/, log/           one brief and one log per package; gate records
      results/, report/       tables, figures, reports (QUALIFICATION.md, S5.md, (v6) REP_2_Ver2.md in force;
                              REP-2b next)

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

**(v5) Entries after version 4's last one.** Four of them (10:39, 11:43, 18:01 and 21:52 of 2026-12-11) were
appended to the end of `PLAN_Ver4.md` and are copied word for word. Rulings of the main session are in `log/MAIN.md`.

- 2026-12-07 20:4x. S1 revision 2: `start/DEFINITION_START.md` `b3d7c206…`; the gate rules of package S are frozen from
  here, before any result. 21:4x: Tao pauses the study ("Start no new tasks. Pause after the current tasks finish").
- 2026-12-08 12:44. Tao: a check of the HPC reads job states only. 15:57: the 10 timed-out original lit4 tasks are not
  rerun.
- 2026-12-11 09:25. Tao: "HPC is back online. Check its status and continue. The previously submitted tasks are gone, so resubmit them". Pause lifted. Launch test 24878511
  passed. 09:29: the identity check of the original lit4 tasks is closed at 8 of 8. 09:30: submit now, without waiting for
  18:00 (post-maintenance copies of two frozen files; the originals are not edited).
- 2026-12-11 09:37 to 10:17. Data sets: probe 24878539, then array 24878569: 39,160 of 39,160, 470.5 CPU-hours, 0 failed.
  10:36: C8 phase 2 done. 10:42 to 10:47: `report/QUALIFICATION.md` written, its numbers checked, four items corrected.
- 2026-12-11 10:39. V-alfak (Sonnet 5.5 medium, log/V_alfak.md; jobs 24939110, 24939114, 24939120, 24939127, 3 s each): the five bullets of section 2 on alfak's start are CONFIRMED with benchmark_rc's alfakR 0.0.1.0 (rc image, read only); their label "not verifiable inside the allowed roots" is replaced by "verified 2026-12-11 (V-alfak)". Wording corrections that hold from now on: bullet 2, fits run on bootstrap resamples of the counts; bullet 4, "one cell" means frequency 1/n0 (default n0 = 1e5), not one cell of the sample. Checked by the main session (source lines in log/V_alfak_work/).
- 2026-12-11 10:42. Tao: "Remove the rule requiring submissions after 18:00 today. HPC maintenance is complete and the cluster is available at any time." Every maintenance rule is void.
- 2026-12-11 10:46. S5a done (780 stored data sets, scenario "unknown" only); its number check at 10:51.
- 2026-12-11 11:43. Tao: "Yes, continue" on S5a's data path: the TB-D development data sets under dev/driver_landscape_20261204_1610/results/step1/datasets/ and the TB-O development data sets under dev/beyond_prior_20261205_0433/results/step1/frame/tbo/ (the 780 files named by the development task table) are allowed reads for S5a and its checks, within RULES_Ver3 3.1. The never-read list is unchanged.
- 2026-12-11 13:47 to 14:33. Bias arm: 28,480 of 28,480, 344.1 CPU-hours, 0 failed. Pairing, replay (C12) and C14 passed
  later the same day.
- 2026-12-11 17:11. The admins: the backfill scheduler looks at no more than 500 jobs per cycle; bundle. 17:58 to 17:59, Tao:
  bundle when an array is large; the jobs already queued run as submitted.
- 2026-12-11 18:01. Tao chose A for the sealed half (chmod has no effect on the SMB/NFS share /lab_crd): the seal is the code guard (kn_guard, isolation/SEALED.tsv) plus the rules, and a sha256 manifest of every sealed file (populations, fair data sets, bias data sets of the sealed split) is recorded now and checked first at confirmation. It proves no change, not no read.
- 2026-12-11 18:10. Sealed manifest written (job 25001826): 78,400 files, sha256 `8ec0286f…`.
- 2026-12-11 21:14 to 21:23. S5b done (55.7 CPU-hours). `report/S5.md` written and its numbers checked (0 wrong): under the
  frozen rule package S closes. A4b: 106 ledger rows. MAP: `ANALYSIS_MAP_Ver2.xlsx`.
- 2026-12-11 21:34. Gate review G-A (Opus 5.5 xhigh, `log/G-A.md`): PASS WITH CONDITIONS C1 to C4.
- 2026-12-11 21:52. Tao, on the G-A report (log/G-A.md, verdict PASS WITH CONDITIONS): "Start as recommended". Decisions, all as the main session recommended: Q1 package S closes (B7b kept only as a crossing control); Q2 S8 is not run; Q3 P1 = B5 (beta 5e-5 by default plus a true-beta oracle arm; D's levels judged in the oracle arm, E's deficit map in the default arm); Q4 P2 as proposed; Q5 P3 = main populations judged, r1 shown beside, E4 groups {r1, lit1-2, lit3-4} x 4 sets, lit4 out of the gain criteria but kept in no-loss and fit-health; Q6 P4 = RMSE route at distance 1; Q7 large fit arrays bundled (20-60 min per task, one record per fit), amending section 12; Q8 the 16 auto-memory index lines holding real-data findings moved to a file that is not auto-loaded (memory/realdata-findings-index.md; memory notes not opened); Q9 a shared development-only split guard for every stage-2 runner; Q10 the 9 superseded ledger rows get appended "superseded" rows, originals unchanged; Q11 the S5b dry leftovers on _main are deleted. Stage A of the close-out starts (log/MAIN.md); stage 2 starts only after Tao confirms PLAN_Ver5.
- 2026-12-11 21:53 to 21:57. Close-out: A6 (ledger rows 225 to 233; the card label), A7 (`start/CLOSED.md`, erratum N1), A10
  (dry leftovers removed on `_main`), A4-G (split guard written). 22:06: its audit (Opus 5.5 high,
  `log/A5_guard_audit.md`): PASS WITH CHANGES; the code is being fixed, and the rules the audit asks for are in section 5.
- 2026-12-11 22:1x. Version 5 written (this file; step A8, Fable 5.2 high, `log/A8.md`). Nothing run.
- 2026-12-11 22:17. Review A9 (Opus 5.5 high, `log/A9_plan_review.md`): PASS WITH CHANGES. Must change: F1 (section 3 forbade
  the external rate of E5 and of the oracle arm), F2 (the code of E4 audited only after it ran), F3 (score and table scripts
  without a code audit). To Tao: F4 to F8. 22:2x: the changes are made in this file (reviewed text kept as
  `log/A8_work/PLAN_Ver5_draft1.md`, sha256 `66267f11…`); F4 to F8 are V12 to V16 of section 14.2. It waits for Tao's
  confirmation.

**(v6) Entries appended to the end of version 5,** moved here word for word:

- 2026-12-11 23:04. Tao: "Follow all recommendations" on V1-V17 (section 14.2): every V-point as the recommendation column says. V1: this version (sha256 5c4dfe53 before this entry) is confirmed and is the plan in force from now on; PLAN_Ver4.md is superseded. Stage 2 starts in a new main session (V8).
- 2026-12-11 23:14. Tao: "The current HPC load is low. Restore the original submission method and keep a backup of this version". Section 12 changed: one fit per task as in stage 1 (no throttle, one monitor per array, arrays cut below 100,000 elements and the --array length limit); bundling is kept only as a fallback that needs Tao's word. RUN-2, P-fit, phase 2.3 and section 11 rows adjusted. The bundled version is kept: log/bundling_version/PLAN_Ver5_bundled.md (0d3a5a26), with COMMON and HANDOFF copies.
- 2026-12-12 00:27 EST. Tao: "Proceed according to the plan". The main session of 2026-12-11 carries stage 2 by this plan; this replaces V8's new main session.
  Its start check reads "no" after the context summary (`log/MAIN.md`). Every developer subagent still logs its own check
  before any work. Phase 2.1 starts.
- 2026-12-12 01:26 EST. Tao: "Follow all recommendations" on two points of the D3 audit of D1 (`log/D3_D1.md`). F3: in package E the smallest number of base
  landscapes for a group's verdict is 6 (E1's note), so `driver|lit34` can be judged; package D keeps 10 base landscapes
  and 20 data sets. F12: L1 is judged in the groups patchy, chr, ctx and iso; the other five groups are computed and shown
  beside (pooled lit1 to lit3 cell).
- 2026-12-12 03:45 EST. Tao: alfakR dev and main are built from the public repository https://github.com/Richard-Beck/alfakR (dev = f93b2d2,
  same tree as the dev head eddeb5e; main = 4ad82b0, same code as the main head 1aa9072, which adds a README and a figure).
  The sealed Mac copy under benchmark_rc/Data is not used (VIOLATIONS row of 2026-12-12, F21 of `log/E3.md`). F4 of E3: a
  KARST fit that succeeds without an alfak-format map is a scored fit in package D; its forecast is the outcome "fit has
  no map".
- 2026-12-12 03:47 EST. Tao: attribution item H ("KARST inside the domain with alfak's kriging outside") uses alfak's table values outside
  KARST's domain, for both builds. The kriging that E2 reconstructs for alfak-main enters no deciding statistic.
- 2026-12-12 05:06 EST. Correction to the 03:47 entry (E3 re-check 1, R1): an alfak build's own landscape table already holds kriged values
  for the neighbours of the neighbour set. Item H therefore takes, outside KARST's domain, the build's own landscape table
  (its own kriging included), as the plan's text says; what is kept out is alfak-dev's separate kriging object and the
  alfak-main reconstruction. Both alfak builds are built from GitHub (f93b2d2, 4ad82b0) on the HPC into this study's
  own libraries.
- 2026-12-12 11:5x Tao ("As recommended"): SYNC-2 runner model changed from Haiku 5.5 low to Sonnet 5.5 medium after the Haiku start check answered "yes" (judged a misreading; five other agents "no").

**(v6) Entries after version 5's last one** (Tao's decisions since 2026-12-12 11:5x; G-B condition C4). Rulings of
the main session are in `log/MAIN.md`.

- 2026-12-12 13:0x. Tao ("Proceed as recommended"), token economy: (1) at most one high-effort agent (Opus or Fable at high or
  xhigh) at a time, HPC runners beside it; (2) re-checks and re-audits of small fixes on Sonnet 5.5 medium, first
  audits on the plan's model; (3) briefs name the exact sections and files; (4) **runners on Sonnet 5.5 low**; the
  main session answers when an agent reports, with no extra polling; (5) a new main session after the P-fit pilot.
  Section 11.1, point 13.
- 2026-12-12 14:4x. Tao: keep the scripts under the HPC folder `results/run2/usage/` (do not delete).
- 2026-12-12 17:0x. Tao ("As you recommend"): stage 2 split over main sessions S4 to S7. 17:1x: "Use the handoff workflow and send a phone notification at each stop":
  a relay without a hub, a phone push at every stop (`RELAY.md`). Section 11.1, point 14.
- 2026-12-13 01:15. Tao, standing HPC rule: no multi-core work and nothing longer than 15 minutes on a login node.
  Section 12.
- 2026-12-13 15:29. Tao at the E4-map stop: "Choose b". Package E's attribution closes with "no deficit on the
  simulations"; E4-att is not run; the design range is not widened then.
- 2026-12-13 17:3x. Tao at the E4a-2 stop: "Choose b". REP-2 quotes the three exact win metrics only; no tie rule, no
  rerun.
- 2026-12-13 18:09. Gate review G-B (Opus 5.5 xhigh, `log/G-B.md`): PASS WITH CONDITIONS C1 to C6.
- 2026-12-13 18:2x. Tao at the G-B stop: "I want to keep L1. Adopt the other recommendations and prepare the follow-up plan". Decisions:
  1. **L1 is kept.** Its stage-2 ceiling is not valid evidence (G-B 4). L1 is judged again by O-L1b, which widens
     only the odd end in the generator's truth. **Rule G-B1, fixed before any O-L1b fit:** the rule of 8.2 as it
     stands plus, in the same group, a median paired ratio RMSE(O-L1b) / RMSE(default) at distance 0 of at most
     1.02; same arm, populations, unit, bootstrap and smallest numbers as D1's note. D1b fixes "odd end" and the
     families without a mark before any code. The rule is not changed after any result (8.2).
  2. L2 goes on. L3 closes. L4 closes with the label "O-L4 is not an upper bound of L4's family; closing it is not
     evidence that L4 has no potential".
  3. Package E: no widening of the design range; no forecast candidate to stage 3 (E5 to E7 and E-gain not run);
     R2-4 goes into the final report and package F. PLAN 9.1's conclusion: "no deficit relative to alfak on the
     simulations".
  4. V2 confirmed as proposed, with two additions: N-a on the passed groups; E-keep for K*-prior.
  5. Stage 3 starts in a new session. KARST lit3 fits start at the 16G tier.
  6. Clean-up: `log/E4a_2_work/run2/` deleted; HPC `results/run2/usage/` kept with a README label.
  7. C3: a ledger batch before stage 3 (step 0.3). C4: these entries in section 16.
  8. "models" stop rule: the stage-2 deviations (runners on Sonnet 5.5 low for the HPC run and table jobs, the D8
     resource records, SYNC-2) are covered by the token rule. The model table is amended: HPC run, score and table
     jobs by Sonnet 5.5 low runners; reading the tables and the analysis by the main session (Opus 5.5 high).
- 2026-12-13 18:3x. Version 6 written (this file; step A11, Opus 5.5 high, `log/A11.md`). Nothing run. Review A11-R
  next; then Tao's confirmation.
- 2026-12-13 21:2x. Tao ("Adopt the recommendation", S8): rule G-B1 is read with reading B of `design/D1b_OL1B.md` 4.3: in a group,
  item 3 (distance-0 RMSE ratio, median at most 1.02) must also hold on the acting-only cell (`item3_act`). A
  tightening, fixed before the pilot (step 1.8) and before any O-L1b result (D1b-R F2).
- 2026-12-13 22:5x. Tao ("Choose A", S8): for L2, the D8 item "crossed" under `driver_known` (L2's own oracle; ill-posed for
  L2, PLAN 13; D5 open point 1, D5a F-02) is read as "no harm, no overshoot": the gain under `driver_known` at least
  -0.03, and the median R-large of form + O-L2 at most 1.15. The B7b part of "crossed" stays as written. Fixed before
  any L2 fit.
- 2026-12-14 12:2x. Tao ("Yes", S8): while Fable 5.2 needs usage credits, every step planned for Fable 5.2 runs on Opus 5.5
  xhigh, by an agent other than the step's author; the model is logged per agent.
- 2026-12-14 16:29 EST. Tao confirmed the revised O-L1c plan in Codex, with independent Codex reviewers
  and model assignments in log/OL1c_20261214/coordination.md. One third exploratory ceiling test on the
  iso development sets only. Remove the most-counted reference from the O-L1b widening list before
  fitting, leaving its fitness free with the usual prior. No translation. Keep scale 1, B7b crossing,
  reading B and the original minima. Freeze design and verify reuse before release. The 24 pilot fits
  are part of the 544 changed fits, with identity checks separate. No change to the original G-B1 verdict.
  No decision here about L2, G-B1 C1-C3, production changes, forecasts or confirmation.

- 2026-12-14 22:26 EST. Tao retained L1 and asked for all four alternatives. After O-L1c failed, Tao
  approved the written O-L1d extension [PLAN_OL1d.md](PLAN_OL1d.md), SHA-256 d9d0c7809b8a.
  This supersedes the L1 stop and two-form restriction only for this exploration. All four families
  enter both the target-informed and adaptive experiments. No outcome in one cancels any other.
  Grouped calibration, diagnostics and independent verification apply. G-B1 and D1c remain failed.
  No advance to confirmation, no package release, no L2, C1–C3 or new forecasting decision.

## 17. (v2) Package S: starting abundance (goal 7). (v5) Closed at gate G-A; this section is its record

**(v5)** Sections 17.1 to 17.8 of version 4 are reduced to this record. Their full text stays in
`PLAN_Ver4.md`. The definition is `start/DEFINITION_START.md` (revision 2, `b3d7c206…`, with the
erratum `start/DEFINITION_START_errata.md`). The closing note is `start/CLOSED.md`. The reading of
the results is `report/S5.md`.

### 17.1 (v5) What was asked

- A karyotype is seen at the second time point and not at the first. It arose in the interval, or
  it was present below detection, or the first time point was not a fair draw.
- The counts cannot tell these apart. Package S added outside information: a literature range of
  the missegregation rate, a bound on the divisions in the interval, and a cap on how much faster
  than the population a karyotype can grow.
- From these it projected the later frequency back to a range for the start, and flagged a
  karyotype whose range said the first time point should have shown it.
- The range was to enter the fit (forms S-a and S-b) after a ceiling run with the true start (S8).

### 17.2 (v5) What was done in stage 1 (no fit)

| Step | Result | Record |
|---|---|---|
| S1, S2 | The definition and its audit. The bound is valid. It is informative only at short intervals and low caps. Tao allowed recorded divisions (2026-12-07) | `start/DEFINITION_START.md`; `log/S1.md`, `log/S2.md` |
| S3 | The bounds table, every row checked against its source | `start/BOUNDS.tsv`; `log/S3_check.md` |
| S4 | Code and tests; an audit and four re-checks. Exact propagation of 327,240 and of 163,620 karyotypes: none below the lower end | `start/`; `log/S4_audit.md` |
| S5a | Truth check on 780 stored data sets of two earlier studies; the scenario "divisions unknown" only | `log/S5a.md`, `log/S5a_numcheck.md` |
| S6 | Bias arm: note, audits, 28,480 data sets, pairing, replay | `start/BIAS_ARM.md`; `log/S6*.md`; `log/C7_resume.md` |
| S5b | Truth check on this study's development half: 14,337 fair data sets scored (63 truth-invalid); bias arm 11,066 built | `results/s5b/`; `report/S5.md`; `log/S5_numcheck.md` (0 wrong) |

### 17.3 (v5) The rule and the result

The rules were frozen on 2026-12-07 20:45, before any result (`log/G-A.md` 4). Judged: divisions
recorded, the main rate range, the main populations.

| Rule | Cap 1.1 | Cap 1.3 | Caps 2 and 4 |
|---|---|---|---|
| S-G1: the range contains the true start (median share at least 0.95) | pass (1) | pass (1) | pass (1) |
| S-G1b: the lower end, where above 0, lies at or below the true start (median share at least 0.95; needs 10 landscapes and 30 karyotypes) | fail (median 0; pooled 0.064; 68 landscapes, 357 karyotypes) | not evaluable (23 karyotypes) | not evaluable (no lower end above 0) |
| S-G2: at most 5% of fair data sets flagged, in each of 7 strata | pass (largest 0.0166) | pass | pass |
| S-G3: at least half of the missed karyotypes flagged | fail (pooled 0.180; median 0) | fail (0.018; 0) | fail (0; 0) |

- **Level rule** (definition 6.2): the caps at which S-G1 and S-G1b both hold form the set C1. C1 is
  empty, so package S closes. "Divisions unknown" gives the same result.
- **Cause.** The lower end is valid only while the cap holds. 0.996 to 1 of the karyotypes that get a
  lower end above 0 grow faster than the cap allows (`report/S5.md` 3.1). At the caps that hold (2
  and 4) no karyotype gets a lower end. Every flag on fair data is a broken cap.
- **The closing rests on S-G1b.** S1 added it as a tightening of S-G1, which section 17.4 of version
  4 allowed, before any result. Under S-G1 alone every cap would have passed.
- At cap 1.3 S-G1b is not a measured failure: it has too few karyotypes (23 of the 30 needed).

### 17.4 (v5) The decision

Tao, 2026-12-11 21:52 (section 16; Q1 and Q2): package S closes; B7b is kept only as a crossing
control; S8 is not run.

- Not done and not planned: S7 (start measures), S8 (start ceiling), S9 and S10 (start forms and
  their patches), S11 and S12 (their runs). No output S-out, no form S-a, no form S-b.
- Goal 7 ends with a negative result: on this design the back-projected range cannot be given
  reliably.
- What the result does not say: it covers the four cap levels, the simulated systems of this
  design and the two scenarios for the divisions. It says nothing about other ways to set the
  start. None is developed in this study.

### 17.5 (v5) What is kept

- **B7b, the full initial-state oracle** (true start; copied from "beyond the prior"), as a crossing
  control only.
  - In D2 and D4 each prior oracle is run with and without it. "B7b alone" is the reference of the
    crossed gain (section 8.2).
  - In E4 it is one attribution item, as in draft 1.
  - No start measure is computed, no start ceiling is read, and no rule lets a start go on.
- **The code under `start/` and the results of S5** as a record. No step of stage 2 uses them.
  Re-check note R4-1 of S4 stays open and has no effect.
- **The bias-arm data sets** on disk, not fitted. The sealed half stays sealed and is in the
  manifest. It is not read at confirmation.
- **The ledger rows of package S** as its record (section 5; section 14.2, V7).
- **Two facts that still bear on packages D and E** (section 2, simulations): the default centres a
  major seen only later on its later frequency, which is too high; and the start competes with the
  prior for the same counts. The crossed checks of 8.2 and 8.3 exist for the second.

### 17.6 (v5) What changed elsewhere in this plan because of the closing

Sections 1 (goal 7), 3 (nothing of package S in a fit; the initial state not developed), 4 (package and
stage tables), 7.3 (bias arm not fitted), 8.2 (B7b alone as a reference), 9.2 (a cause without a
candidate), 9.3 and 9.4 (no start form, no K*-start, three configurations; G-S, F-S and N-g
removed), 11.2 (steps S7 to S12 removed), 12 (no S8 fits), 13 (the back-projection stop rule removed).

### 17.7 (v5) Open notes (from `start/CLOSED.md`)

- O8: at cap 1.3 S-G1b is not evaluable, so it is not a measured failure.
- O12: a two-sided range exists for 215 karyotypes at cap 1.1 (60% of those with a lower end above
  0), but about 94% of the lower ends lie above the true start.
- The level "one clone missed" of the bias arm has no lit4 data set.
- Erratum N1: `start/DEFINITION_START_errata.md`.

## 18. (v2) State and what comes next. (v6) State on 2026-12-13

**(v6)** The state on 2026-12-11 (stage 1 done, G-A conditions) is in `PLAN_Ver5.md` 18. Its open conditions of
G-A were closed in stage 2 (G-B 1: split guard re-checked PASS 2026-12-11 22:37; version 5 confirmed 23:04; the
check of section 5 read "no" in the sessions of stage 2).

### 18.1 (v6) Done in stage 2

| Item | Result | Record |
|---|---|---|
| Notes, code, audits (phase 2.1) | D1, E1, RUN-2, E2, D2 with their audits D3, E3, D3-T, E4a-1, and re-checks | `log/D3_*.md`, `log/E3.md`, `log/D3_T.md`, `log/E4a_1.md` |
| Sync, builds, identity, pilot (2.2) | Code synced at the audited hashes; oracle identity 24 of 24 on the Mac and on the HPC; P-fit | `log/run2_sync/`, `log/PFIT.md` |
| Arrays (2.3) | 93,060 baseline fits; 106,434 D4 fits; 141,680 forecast runs; 0.00% failed; no out-of-memory | run logs; G-B 3 |
| Ceilings (D4-tab) | L1 on (iso), L2 on (chr), L3 and L4 closed; labels in 8.2 | `results_hpc/d4_tables/main_1/`; REP-2 3 |
| Deficit map (E4-map) | Deficit groups: none; E4-att not run (Tao "b"); E4a-2 PASS with F1 settled by "b" | `results_hpc/e4_tables/map_1/`; `log/E4a_2.md` |
| Report | REP-2 (Ver2 in force) and its number check; MAP Ver3 | `report/REP_2_Ver2.md`; `log/REP_2_numcheck.md`; `ANALYSIS_MAP_Ver3.xlsx` |
| Gate G-B | PASS WITH CONDITIONS; Tao decided on 2026-12-13 18:2x | `log/G-B.md`; section 16 |

No sealed file has been fitted or scored. No default of KARST changed.

### 18.2 (v6) The conditions of G-B

| Condition of G-B | State |
|---|---|
| C1: Tao decides L1 with G-B 4 in view | met: L1 kept and judged again by O-L1b under rule G-B1 (8.2) |
| C2: L4 closed with the label of G-B 4 | met (8.2) |
| C3: the ledger batch before the first stage-3 note | **open:** step 0.3 |
| C4: PLAN 16 entries for Tao's decisions since 2026-12-12 11:5x, and the amended model table | met by this version (16; 11.1 points 13 and 14; 11.2), once Tao confirms it |
| C5: V2 confirmed before any candidate fit | met (14.2; 8.4; 9.4) |
| C6: PLAN 8.3's L2 exposure rule applied | written into 8.3 and step 2.2; applied when the briefs are written |

V21 and V22 decided by Tao 2026-12-13 18:4x (V18-V20 left to D1b or recorded); the clean-up (0.4) is done. Nothing of this study runs on the HPC.

### 18.3 (v6) Next, in order

The steps, models and dependencies are in section 11.4. In short:

| Order | Step | Where | Depends on |
|---|---|---|---|
| 1 | Review A11-R of this version; changes made | Mac | — |
| 2 | **Tao confirms version 6** and answers V21 and V22 (done 2026-12-13 18:4x) | — | 1 |
| 3 | Ledger batch (0.3) and clean-up (0.4) | Mac; HPC (a README only) | 2 |
| 4 | New main session (0.5); its start check reads "no" | Mac | 2 |
| 5 | Phase 1: D1b, its review, the O-L1b patch and audit, the D4-tab code and audit (1.1 to 1.6) | Mac | 3, 4 |
| 6 | Phase 1 on the HPC: sync, build, identity, pilot, array, score and table jobs (1.7 to 1.10). Beside it, phase 2: D5, D5a, D6, D7 (2.1 to 2.4) | HPC; Mac | 5 |
| 7 | REP-2b, its number check, gate G-B1 (1.11 to 1.13); **stop for Tao** | Mac | 6 |
| 8 | Phase 2 on: sync and builds, D8, DE8, DE9, the guard's confirmation mode (2.5 to 2.9); L1's steps only if G-B1 passed and Tao put L1 in | HPC; Mac | 6; 7 for L1 |
| 9 | Gate G-C; **stop for Tao** (release of the sealed set) | Mac | 8 |

Stage 4 keeps the order of section 11.2. Its fit counts are set after G-C.

## 19. (v2) Where each step runs

| Where | What | Limits |
|---|---|---|
| Mac | Notes, audits and reviews; tables and code with their tests and dry runs; reports and their number checks; gate reviews; the ledger; the step map | At most 2 heavy R processes. Little free disk: no populations, data sets, fits or forecasts are copied here, only summary tables. A running Rscript's files are never edited. |
| HPC | Everything that makes or reads populations, data sets, fits or forecasts: builds and identity checks; the pilot; all arrays (E2, D4, E4, **(v6)** O-L1b (1.9), D8, DE8, DE9, DE10); the score jobs; resource records. **(v5)** S8 and the bias-arm fits are gone | Rules of section 12. **(v5)** Usable at any time. Every reader runs behind the split guard (section 5). |
| Both | A step whose code is written and tested on the Mac and run on the HPC (RUN-2, E2, D2, the D4-tab and E4 scripts, D6, E6) is synced to `_main` only after its audit. | The population and data-set code hashes and the manifests of the frozen tables are checked after every sync. **(v5)** The two static checks run on the HPC copy after every sync. |

**(v5)** The sentence of version 4 on waiting for the maintenance is removed.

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
| **(v5) Version 5 against version 4** | The close-out of gate G-A and the plan of stage 2. Every change is in the table "Version 5 against version 4" |
| **(v6) Version 6 against version 5** | The close-out of gate G-B, the corrected L1 ceiling O-L1b (stage 2b) and stage 3 for L2. Every change is in the last table |

## Version 5 against version 4

| Section | Change in version 5 | Why |
|---|---|---|
| Title, status, how to read | Version 5, not yet in force; what it does; the mark (v5) | this version |
| 0 | Eleven rows: the instructions from 2026-12-07 18:35 to 2026-12-11 21:52. The maintenance row marked void | record |
| 1 | Goal 7 closed at G-A | Q1 |
| 2 | The real-data numbers on the forecast deficit removed (kind only stays). The bullets on alfak's start relabelled "verified", with two wording corrections. A block of facts of 2026-12-11: data made, qualification, lit4, truth-invalid, realised divisions, package S, HPC use, no fit timing | G-A 5 point 3; V-alfak; G-A |
| 3 | Package S bullet replaced: nothing of package S enters a fit; the two external rates that stay are named. The two arms of β (P1 = B5). lit4 and "evaluable" (proposed, V13). Runners go through the split guard. The initial state is not developed; L2 an ordinary level | Q1, Q3, Q4, Q5, Q9; review F1, F5 |
| 4 | Package S row; stage rows 1 to 3; the bullets on K0a, K0c, K1 forms and on S5a | Q1, Q3 |
| 5 | Ledger state (233 rows, 14 open, superseded rows, judgement rows; the path finding of the ledger check is a false alarm). New block "Isolation from stage 2 on": the split guard with ten rules for every runner, code audits before any script reads a result, the seal (choice A), how sealed files are read at stage 4, the memory-index handling and its start check (the main session too), the plan text, the agents for L2 | Q8, Q9, Q10; choice A; G-A C2, C3; audit A5-G; review F3 and point 4 |
| 7.3, 7.5 | The bias arm is made and not fitted. The result of Q1 to Q5 at G-A | Q1; G-A |
| 8.1 | L2 an ordinary level with at most two forms; L4 has a second route | Q4, Q6 |
| 8.2 | Strata with the rate level and the arm. What D1's note fixes. B7b alone as the reference of the crossed gain, not a start ceiling. D4: oracle arm; main populations at lit1 to lit3 judged; r1 beside; no oracle variant at lit4. The level rule: arm and populations; the RMSE route for L4 on the gain scale with a draft threshold, and a crossing condition as a proposal (V15) | Q1 to Q6; review F7 |
| 8.3 | L2 notes by agents without the logged exposure. D8 by arm | Q4, Q3 |
| 8.4 | Populations and arms of the confirmation criteria (arms proposed; confirmed at G-B) | Q3, Q5 |
| 9.2 | E2 in both arms; references by arm (proposed, V12). E4: the 12 groups; lit3 decides in the class "lit3 with lit4" (V14); the default arm decides; the rate items come from the oracle arm; B7b as an attribution item (V16); a cause without a candidate | Q3, Q5, Q1; review F4, F6, F8 |
| 9.3 | The external-range candidate labelled and judged on r1 too. DE9 without a start form and without K*-start | Q5, Q1 |
| 9.4 | Confirmation without K*-start and without the bias arm, after the manifest check; arms; goal 7 closed; three configurations | Q1, Q3; choice A |
| 11.1 | Point 9 (S1 done, S9 removed). Point 11: deviations are named. Point 12: how a developer agent starts | Q1; G-A 6; Q8 |
| 11.2 | States of 2026-12-11. Rows V-alfak, S1–S6 (one row), the close-out steps. S7 to S12 removed. Stage 2 points to 11.3 | G-A; Q1, Q2 |
| 11.3 (new) | Stage 2 in five phase tables: step, content, model and effort, dependency, check or gate, place. New steps RUN-2 (Opus 5.5 high), P-fit, SYNC-2, D4-tab (code), E4 (code). E4a of version 4 split: code audits before any run (D3-T, E4a-1) and a results audit after (E4a-2). What each arm decides at G-B, G-C and G-D. The stops for Tao | the brief of this version; Q3, Q7, Q9; review F2, F3 |
| 12 | One fit per task as in stage 1, one monitor per array, arrays cut below the Slurm limits (Tao, 2026-12-11 23:1x; the bundled form of 17:58, one record per fit and fewer than 100 tasks pending, is kept only as a fallback in `log/bundling_version/`). The memory ladder 128G, 256G, 512G, 1000G for fits. The 5% rule counted per fit. The static checks before every array. Maintenance rules, cluster-fault note and launch test removed. Sizes: stage-1 actual use; stage-2 fit counts (at most 211,048 fits) and forecast runs; CPU-hour estimates with their basis, with and without the factor 5 for the replicates of a forecast | Q7; Tao 2026-12-11 10:42; `log/MAIN.md` 2026-12-11 20:06; stage-1 sacct; review |
| 13 | New stop rules: split guard, memory index, seal; and "pilot", which is the author's addition (V17). Three removed: launch test, back-projection, identity of the simulator | Q8, Q9; choice A; `log/A8.md` 6 item 8; closed items |
| 14 | D7 overtaken again. 14.1: four rows of decisions. 14.2: P0 to P10 closed; V1 to V17 wait (V12 to V16 from the review) | Q1 to Q11; review F4 to F8 |
| 15 | `PLAN_Ver5.md`; the manifest; `start/` as a record; the split-guard files | this version |
| 16 | The four entries appended to version 4 moved here, with the other entries of 2026-12-07 to 2026-12-11 | record |
| 17 | Reduced from eight subsections to the record of package S: what was asked, what was done, the rule and the result, the decision, what is kept (B7b as a crossing control), what changed elsewhere, open notes | Q1, Q2 |
| 18 | The state on 2026-12-11: what is done, the conditions of G-A (with the one gap in C4), what comes next | G-A; review |
| 19 | No S8; the HPC usable at any time; the split guard and static checks | Q2, Q9; Tao 2026-12-11 |
| 20 | One row for version 5; this table | this version |
| Unchanged | Sections 6, 7.1, 7.2, 7.4, 10, and the decisions D1 to D10 of section 14 | — |

## Version 6 against version 5

| Section | Change in version 6 | Why |
|---|---|---|
| Title, status, how to read | Version 6, not yet in force; what it does; the mark (v6); version 5 kept with its hash; the status of version 5 as a record | this version |
| 0 | Six rows: Tao's instructions from 2026-12-11 23:04 to 2026-12-13 18:2x | C4 |
| 1 | Goal 6 after stage 2: no deficit relative to alfak; no forecast candidate; E-keep stays | decision 3 |
| 3 | E5 not run, so only the oracle arm's rate stays external; "evaluable" adopted (V13) | decision 3; V13 |
| 4 | Package rows D and E; stage 2 done; new stage 2b (O-L1b, gate G-B1); stage 3 for package D only | decisions 1 to 3 |
| 5 | Ledger state on 2026-12-13: stage 2 added no row; step 0.3 closes the gap | C3; R2-6 |
| 8.1 | The levels after stage 2 | decisions 1, 2 |
| 8.2 | O-L1b named beside O-L1; V15 adopted; the verdicts of stage 2 per level with their labels; L1's route via O-L1b and rule G-B1, fixed before any O-L1b fit | decisions 1, 2; G-B 4; R2-7 |
| 8.3 | Scope of stage 3 (L2; L1 only after G-B1); L2's exposure rule applied to steps 2.1 to 2.4; D8 arms settled; 16G for lit3; development within package D | decisions 1, 4, 5; C6 |
| 8.4 | N-a also on the judged group of each changed level; arms confirmed | decision 4 (V2) |
| 9.1 | Conclusion "no deficit relative to alfak on the simulations"; no widening; R2-4 to REP-4 and package F | decision 3 |
| 9.2 | Close-out: deficit groups none; E4-att not run; exact win metrics only | the two "b"; REP-2 4, 5 |
| 9.3 | E5 to E7 not run; K* = K*-prior, K*-forecast not sent; one configuration | decision 3 |
| 9.4 | E-gain not run; E-keep for K*-prior; goal 6 judged for no configuration; goal 1 for K* includes E-keep | decisions 3, 4 |
| 11.1 | Point 5 points to point 13. Point 13: the token rule, with the amended model table and the stage-2 deviations covered. Point 14: the relay; stage 3 in a new session | decisions 5, 8; C4 |
| 11.2 | States of 2026-12-13; resource records and HPC runs by Sonnet 5.5 low runners; rows A11, A11-R, phase 0 and 1; D5 to D8 and DE8 to DE10 mapped to 11.4; E5 to E7 not run | decisions 3, 8 |
| 11.3 | Stage 2 marked done; how it ran (E4-att not run, added steps, relay, counts, runner models) | G-B 1 to 3, 6 |
| 11.4 (new) | Phase 0 (review, confirmation, ledger batch, clean-up, new session); phase 1 (O-L1b, steps 1.1 to 1.13, gate G-B1); phase 2 (stage 3 for L2, steps 2.1 to 2.10, gate G-C); the stops for Tao | the brief of this version; decisions 1, 5, 6, 7 |
| 12 | Starting memory tiers from stage 2, KARST lit3 at 16G; the login-node rule; sizes: stage 2 as run, O-L1b (at most about 23,472 fits), stage 3 | decision 5; Tao 2026-12-13 01:15 |
| 13 | G-B1 is a stop | decision 1 |
| 14.1 | Two rows: the decisions from 2026-12-11 23:04 to 2026-12-13 17:3x, and those at G-B | C4 |
| 14.2 | V1 to V17 settled (V2 with two additions); V21 and V22 decided 2026-12-13 18:4x (V18-V20 left to D1b or recorded) | decision 4; this version |
| 15 | `PLAN_Ver6.md`, `RELAY.md`, REP-2 Ver2 and REP-2b | this version |
| 16 | The entries appended to version 5 moved here; eight entries of Tao's decisions since 2026-12-12 13:0x, the G-B decisions as items 1 to 8, and this version | C4 |
| 18 | The state on 2026-12-13: what stage 2 did, the conditions of G-B, what comes next | this version |
| 19 | The O-L1b array among the HPC arrays | phase 1 |
| 20 | One row for version 6; this table | this version |
| Unchanged | Sections 2, 6, 7, 10, 17; the decisions D1 to D10 of section 14; the text of 8.2 rule items 1 and 2, of 9.2 to 9.4 before their (v6) bullets, and of 11.3's step tables | — |
