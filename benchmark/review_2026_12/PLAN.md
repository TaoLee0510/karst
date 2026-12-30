# Plan: answering the review of 30 November 2026 (round `review_2026_12`)

Date: 2026-11-30. **Status: approved 2026-11-30 ~20:00 EST** ("as you recommend, start": every recommended option of section 11, D1–D9, and the budget line of 6,500 CPU-hours).

## 1. The request

Noemi reviewed the dev repository after comparison report Ver7 was presented.
Her note has six priorities, a list for the next meeting, and one overall
recommendation: clarify the existing evidence and obtain an independent
real-data test before adding model complexity.

This plan has to:

- resolve every point of the review, either by reorganising results that exist
  or by a new analysis, and answer each with results, figures and tables;
- follow her suggestions and her order of priorities;
- unify the two simulators: alfak's ABM and KARST's ABM must each be able to
  run every simulation the analyses need, and each produces one complete data
  set over the same design;
- fix how code and result files are organised;
- leave KARST as it is. The round uses KARST 1.1.4 rc, alfak dev2 and the
  alfak version of the paper, named **KARST**, **alfak-dev** and
  **alfak-main**.

## 2. Fixed for the whole round

**Methods**

| Name | Package and commit | Source | Note |
|---|---|---|---|
| KARST | karst 50e5889 (tag `v1.1.4-rc1`) | library of the rc freeze | with more than two time points the default is anchored; "KARST pairwise" and "KARST state space" are named when used |
| alfak-dev | alfakR, branch `alfakR_dev2`, f93b2d2 | the benchmark image | called "alfak" in Ver7 |
| alfak-main | alfakR main, 4ad82b0 | new side library, built in the same image | the paper's version (the paper names no commit; inferred from the dates). In Ver7 it appears only as the paper's published fits ("paper") |

Code identifiers and folder names: `karst`, `karst_pairwise`,
`karst_state_space`, `alfak_dev`, `alfak_main`.

**Baselines, the same everywhere**

| Name | What it is |
|---|---|
| no fitness differences | every karyotype equally fit (landscape accuracy) |
| no change | the last training time point's frequencies kept (forecasts) |
| neutral spread | a forecast from the same start with flat fitness, same forecaster and rate; new in this round |
| true landscape | the forecast made with the simulated truth (simulations only) |

**Other fixed points**

- One forecaster for every method: `alfakR::predict_evo()` of the alfak-dev
  build with the paper's settings. Only the landscape differs.
- The missegregation rate is 5e-5 unless a panel names another one. No rate is
  ever chosen because of a method's score.
- No package code changes (`R/`, `src/`). The rc freeze
  (`benchmark/rc_1.1.4`) is read only.
- Rules already in force stay: one fit per Slurm task with an add-hours
  monitor, each array reported before it is submitted; files in English;
  "time point", not "sample"; no results in git; every number from the current
  builds; all methods in one panel, panels by design.

## 3. Every review point and where it is answered

"WP" is a work package of section 5. "Exists" means the result is in the rc
freeze or in the repository and is reorganised; "new" means a new analysis.

| # | Review point | Answered in | Shown as | Exists / new |
|---|---|---|---|---|
| 1.1 | Method and code version of every panel | WP1 panel ledger | design strip under each panel | exists, reorganised |
| 1.2 | First and last time point only, or all | WP1 ledger: time points given, time points fitted | design strip; labels reworded | exists |
| 1.3 | Which observations in between enter the likelihood | WP1 inclusion accounting | one table per data set, one figure | new (reads stored fits) |
| 1.4 | First and last sampling time, intervals, cells, horizon | WP1 ledger | design strip | exists |
| 1.5 | What the horizontal axis counts | WP1 ledger; axis titles reworded | axis titles | exists |
| 1.6 | Karyotypes evaluated, exclusions, successful fits | WP1 ledger | counts under each panel | exists |
| 1.7 | Retrospective fit, landscape recovery or held-out forecast | WP1 ledger: measure | a label on every page | exists |
| 1.8 | "Four samples", "eight samples" | WP1 | relabelled everywhere | exists |
| 1.9 | Three multi-time-point methods on one worked example | WP1 walkthrough | count matrix marked per method | new |
| 1.10 | Pairwise uses an in-between time point in two pairs: what it does to uncertainty | WP1 walkthrough, WP6 | coverage of pairwise intervals | new |
| 1.11 | One landscape for all three; pairwise is not piecewise selection | WP1 walkthrough, wording | text | wording |
| 1.12 | Major rule, domain, and what "uses more of the sparse data" means | WP1 walkthrough, wording | text, example | wording |
| 1.13 | Domain coverage and dropped time points beside performance | WP1 inclusion accounting | columns in every score table, one figure | new |
| 2.1 | Keep the four outcomes separate | WP2 evidence matrix | one row per outcome | new arrangement |
| 2.2 | Better retrospective fit is not better landscape recovery, and is not dismissed | WP2 target T2 | fit to sampled against fit to true frequencies | new |
| 2.3 | Horizon results; overlapping trajectories are not independent patients | WP2 rerun on current builds | table by days ahead, with independent units | rerun |
| 2.4 | One summary of retrospective, forecast, sister-lineage and persistence | WP2 evidence matrix | one table, one forest plot | new |
| 2.5 | Common evaluation sets, missing predictions, repeated windows | WP2 rules | counts in every row; non-overlapping subset | new |
| 2.6 | CV scores stay method-specific | WP2 | listed as diagnostics, not in the matrix | exists |
| 3.1 | Curtis inventory (six items) | WP3a | inventory table | new |
| 3.2 | Most useful trajectories and why | WP3a | trajectory table | new |
| 3.3 | Pilot on identical inputs | WP3b | forecast scores, three methods | new |
| 3.4 | RNA-derived copy numbers | WP3a, WP3b | confidence summary; two input versions | new |
| 3.5 | Two time points remain sufficient | WP3b | two-time-point fits are the primary analysis | design |
| 4.1 | Noise or simulation assumptions | WP4 | mismatch table | new |
| 4.2 | Simulated against observed data characteristics | WP4a | one figure per characteristic | partly exists, consolidated |
| 4.3 | Sampling design against dynamics; where sampling falls | WP4b, set U1 | timeline; matched series | new |
| 4.4 | Hundreds against a thousand days | unified ABM, set U0 | one trajectory sampled early and late, both simulators | new |
| 4.5 | Other landscape families, prespecified, with a held-out set | WP4c, set U2 | accuracy by family; sealed split | new |
| 5.1 | No rate chosen to rescue a result | section 2, WP5 | stated on every rate page | principle |
| 5.2 | Sensitivity to the rate | WP5, set U3 | one consolidated figure | exists + new |
| 5.3 | Fabio: four questions | WP5 brief | one page | new |
| 5.4 | Histology-derived CIN is a proposal | WP5 | named as not used | text |
| 6.1 | Uncertainty of event effects, epistasis, sign reversals | WP6 | coverage, false positives, direction | new |
| 6.2 | Zero counts described conditionally | WP6 | wording; one supporting table | wording + new |
| 7.1 | Six items for the next meeting | WP7 | six pages | new |
| 7.2 | Panels linked to scripts, builds and tables | WP0, WP1 | provenance table | new |
| 7.3 | Outputs outside git; versioned archive | WP0 | archive, audit table | new |
| 7.4 | Evidence and real data before model complexity | sections 2 and 4 | order of work; no model change | followed |

## 4. Order of work

| Stage | Content | HPC |
|---|---|---|
| 1 | WP0, WP1, WP2, WP3a. In parallel, without fits: the WP5 brief and step S0 of the unified ABM | light (forecasts and scores on stored fits; alfak-main on Salehi) |
| 2 | WP3b (after the trajectories are approved), WP4a, simulation sets U0–U4 generated | medium |
| 3 | Fits and analyses of WP4b, WP4c, WP5, WP6 | heavy |
| 4 | WP7: comparison report Ver8 | none |

The next-meeting package is the end of stage 1 plus the plans for WP4 and WP6
as pages, and whatever of stage 2 is finished by then.

**Stops** (work waits for the user):
- before every Slurm array (tasks, memory, time, estimated CPU-hours);
- after WP3a, for the choice of trajectories;
- if a gate of S0 or the alfak-main reproduction check fails;
- before anything is published outside the HPC and this machine;
- at the budget line of section 10.

## 5. Work packages

### WP0. Management: builds, ledger, archive

1. **Round folder** `benchmark/review_2026_12/` (section 8), with `env/builds.tsv`:
   method, package, commit, source archive sha256, library path, image.
2. **alfak-main build.** `git archive` of alfakR 4ad82b0, installed into a
   side library with the image's R. A wrapper gives it the same inputs and
   settings as alfak-dev.
   - *Check:* 30 of the paper's published inputs (Salehi and ABM, the paper's
     all-time-points design) are refitted twice. alfak's bootstrap has no seed,
     so the distance between the two refits is the tolerance. Pass: our fits
     differ from the published ones no more than from each other. Fail: stop
     and report.
3. **Panel ledger** `ledger/panel_ledger.tsv`, one row per panel (columns in
   WP1). Analysis scripts register their panels; the report build stops on a
   panel without a row.
4. **Audit of outputs outside git** `ledger/outputs_outside_git.tsv`: every
   result file a README under `benchmark/` or `validation/` cites, with where
   it is now (rc freeze, HPC path, alfak2-era backup, or gone), its sha256, and
   whether this round replaces it.
5. **Versioned archive** of the compact tables (score tables, summary tables,
   ledger, manifest; no fits), with its file list and sha256 tracked in git
   (decision D6).

### WP1. Unambiguous benchmark and multi-time-point comparisons

**Question.** For each panel: what did each method receive, what did it use,
and what does the panel measure?

**A. Ledger columns**

| Group | Columns |
|---|---|
| Identity | panel id, page, question, figure file |
| Measure | landscape recovery / retrospective fit / held-out forecast / data description / cost / diagnostic |
| Methods | method, build, settings (minobs, rate, series method) |
| Data | data set, simulator, truth known or not, rate simulated |
| Time points | window; time points given; time points fitted (first and last / all); first and last sampling day; interval lengths; cells per time point; forecast horizon in days and passages |
| Inclusion | share of cells in the likelihood per time point; time points dropped; weight of the time points in between (from the inclusion accounting) |
| Evaluation | karyotype set scored; inputs attempted, fitted, scored, per method; exclusions and their reason; paired on common inputs or each method's own selection |
| Replication | unit (landscape, lineage, overlapping window); number of independent units |
| Axis | what the horizontal axis counts |
| Provenance | script path and commit, input table and sha256, archive version |

Every panel of Ver7 gets a row from the freeze and the Comp scripts, with no
refit. Each panel then carries a one-line design strip made
from its row. Labels such as "4 samples" become "window of 4 passages, fitted
with its first and last time point" or "... with all 4 time points".

**B. Inclusion accounting** (`wp1_ledger/inclusion.R`; reads stored fits).
Per fit and time point:
- cells in total, on major karyotypes, in the domain, outside the domain;
- for KARST with more than two time points: weight of each time point in
  between (`diagnostics$intermediate_weight`), time points dropped
  (`diagnostics$dropped_samples`), a raised major threshold if any;
- for alfak-dev and alfak-main: cells on the frequent karyotypes (at least
  minobs cells), and on their one-step neighbours.

Deliverables: `inclusion_<dataset>.tsv`; coverage and dropped-time-point
columns joined to every score table; one figure of performance against domain
coverage, per data set.

**C. Walkthrough** (one page group in the report)
1. A small constructed example: four chromosomes, four time points, about a
   dozen karyotypes, written so that every case occurs: a major at both ends, a
   karyotype that is major only in between, an unobserved one-step neighbour,
   an observed karyotype two steps away. The page says it is constructed.
2. The count matrix, drawn once per fit: two time points, anchored, pairwise,
   state space, alfak-dev, alfak-main. Each cell is marked: in the likelihood,
   in it with a weight, used as a start, or left out.
3. Beside it, the existing equations (`doc/karst_method.tex`) and flowcharts
   (`doc/report/Comp/flowcharts`), and the estimates with their standard
   deviations from each fit.
4. The same marking on one real Salehi trajectory with a clonal sweep, where
   anchored drops passages.
5. Statements made explicit, on the page and in the docs (decision D8):
   - major rule: at least 1% at either end and at least 3 cells in total;
   - the likelihood covers the majors and their one-step neighbours; observed
     karyotypes outside are left out of it and predicted separately;
   - the claim is "abundant, rare and zero-count information is used jointly
     within the fitted domain", not "every observed cell is used";
   - all three multi-time-point methods fit one landscape; pairwise is not
     piecewise-changing selection;
   - pairwise uses a time point in between twice, as the end of one pair and
     the start of the next; what that does to its intervals is measured in WP6.

### WP2. One reconciled summary of the real-data results

**Question.** On Salehi, which method is better at what, against which
baseline, on how many independent units?

**Targets, kept as separate rows**

| Target | Definition | Data | State |
|---|---|---|---|
| T1 landscape recovery | estimate against the true landscape | simulations only | exists; extended by U0–U2 |
| T2 retrospective fit | the fitted model's frequencies of the frequent karyotypes at the training time points | Salehi; simulations, where the true population frequencies are also known | new: so far one example simulation (Supp. Fig. 2c–e) |
| T3 left-out time points in between | fit the first and last time point, score the passages in between | Salehi, simulations | new |
| T4 forecast, next passage | Fig. 2c angle, Fig. 2d, share closer than "no change", log score per cell | Salehi | exists; recomputed on common sets |
| T5 forecast, later passages | log score per cell by days ahead (up to 15, 16–30, 31–60, over 60) | Salehi | rerun: so far on KARST 1.0.0 fits, outside the freeze |
| T6 the data's own references | forked sister passages (Fig. 2g) and unrelated lineages; forecasts scored on each sister of a fork | Salehi | exists; sister scoring new |
| T7 baselines | no change; neutral spread | all of the above | neutral spread new |

On simulations T2 separates two readings: a fit closer to the *sampled*
frequencies but not to the *true* ones follows sampling noise.

**Rules for every row**
- One evaluation set per comparison: the inputs every compared method fitted.
  Beside it: attempted, fitted and scored per method, and what the other
  methods score on the inputs one method lacks. A second version scores a
  missing forecast as "no change".
- The two designs (first and last; all time points) are compared on a common
  karyotype support only.
- Independent units are stated next to row counts (lineage types, models,
  sub-lines). Intervals come from the cluster bootstrap over lineage types
  already in use.
- A non-overlapping subset: one trajectory per sub-line by a rule fixed before
  scoring (the longest; ties by the earliest start). Every row is repeated on
  it.
- CV scores are reported per method as diagnostics and stay out of the matrix.

**Runs.** No KARST or alfak-dev refit (round 6ae2a24 fits equal 1.1.4 rc).
New: alfak-main fits of the first-and-last design (the paper fitted all time
points only); forecasts and scores for T3, T5, T6 and neutral spread.

**Deliverables.** `tables/wp2/evidence_matrix.tsv`; a forest plot (KARST minus
alfak-dev, KARST minus alfak-main, each method minus each baseline, by target
and horizon); the units table; one page whose message is stated only after the
numbers are in.

### WP3. A focused subset of the Curtis data

**Found on the workstation (read only so far):**
`/mnt/ix1/Projects/M010_ALFAK_2023/data/cellLinesXenograftsAndOrganoids/EarlyGastricCancer_phs003249.v1/`
- `METADATA/`: the paper ("Deterministic evolution and stringent selection
  during pre-neoplasia"), Table S2 (passaging of all donors and cultures),
  Table S3 (shallow whole-genome sequencing), the SRA table;
- `Numbat_CNVs/` (101 GB, 2024): one folder per donor and culture (D1C1–D1C3,
  D2C1–D2C3, D3C1–D3C3, some with replicates R1–R3), a sample summary and a
  README.

**WP3a. Inventory (no fits).** One table per culture with the items of the
review:
1. study, accession, location, processing version (Numbat version, reference,
   date, who ran it);
2. sampling days and cells per time point;
3. replicate cultures of one donor under comparable conditions;
4. treatment changes, passaging, bottlenecks (Table S2);
5. calling method and confidence: Numbat posterior per cell and segment;
   agreement of the pooled single-cell calls with shallow whole-genome
   sequencing at matched time points, where both exist;
6. which later time points can be held out.

Also needed, and written down as rules before any fit:
- how segment calls become 22 whole-chromosome copy numbers;
- two input versions: each cell's own call, and each cell given the karyotype
  of its Numbat clone;
- the time axis in days, and the population sizes alfak needs.

KARST takes its input as correct. Calling uncertainty is reported as a data
note and tested through the two input versions, not modelled.

*Deliverable:* `curtis_inventory.md` and `trajectories.tsv`: the candidate
trajectories ranked, each with the reason for and against. **Stop here.**

**WP3b. Pilot (after the choice).**
- Three or four cultures. Each culture is fitted on its own.
- Primary: the first and a later time point, forecasting every time point
  after it. Secondary: all time points up to the same one.
- Three methods on identical inputs; scores as WP2 T5 and T7.
- Replicates as an independent test: a landscape fitted on one culture
  forecasts its sister culture of the same donor from that culture's own start;
  a culture of another donor is the negative control.
- Characteristics of the inputs go to WP4a.

The data are controlled access (dbGaP). Nothing from them goes into git or
off the institute's machines (decision D7).

### WP4. Do the simulations reproduce the hard features of real data?

Two hypotheses, both open: the real data are too noisy or too weakly
replicated to show the improvement; or the simulations favour assumptions that
do not hold.

**WP4a. Characteristics, one function for every data set**
(`lib/profile.R`, extending `stt_count_profile()`):

| Characteristic | Measure |
|---|---|
| abundance distribution | rank-abundance curve; share of the top 1, 5, 10 karyotypes |
| singletons | share of karyotypes, and of cells, seen once |
| dominance | share of the largest clone |
| overlap of successive time points | shared karyotypes, cells on them, total-variation distance |
| new states | share of karyotypes and of cells not seen before; their abundance |
| distance of new states | steps to the nearest karyotype seen before, and to the nearest major |
| fitted domain | share of cells in the domain per time point |

- Computed on: every simulated input (both simulators), Salehi, the four
  patient cohorts of the freeze (GBM, ovarian, HNSC, melanoma), Curtis.
- Compared at matched depth (subsampled to 200 and to 1,000 cells), because
  the singleton share grows with the cells sequenced.
- A calling-error layer in the sampler (a copy number off by one with a given
  probability per cell and chromosome) shows which mismatches miscalls alone
  can produce.
- Existing work is consolidated: the GBM table of the own benchmark, the
  Ver7 figure on the two simulated truths, the noise studies of the freeze.
  The cloud-level study predates the freeze: only what this round recomputes
  with the current builds is shown.

*Deliverables:* one figure per characteristic (simulated designs against real
data sets); the **mismatch table**: per real data set, the characteristics no
simulated design covers; the simulated designs closest to each real data set,
at which the accuracy results are then read. The mismatch table is the
"targeted robustness plan" of the next meeting.

**WP4b. Sampling design against dynamics** (set U1, section 6)
- A timeline per landscape: mean fitness, share of the dominant clone and
  turnover against time, with every sampling window marked.
- Each window gets measured dynamics from the true populations: turnover
  (total-variation distance per 30 days), change of mean fitness per day,
  dominant share.
- Five matched series, each a paired comparison within landscape:

| Factor | Held fixed | Varied |
|---|---|---|
| number of time points | span | 2, 4, 8 time points |
| span | spacing | 2, 4, 8 time points |
| spacing | number of time points | short against long |
| depth | everything else | 200 against 1,000 cells; and 2,000 cells spread over 2, 4 or 8 time points |
| dynamics | everything else | start at day 60, 480, 1,440; then by measured turnover |

*Deliverables:* accuracy and forecast scores along each series, three methods
per panel, panels by simulator.

**WP4c. Other landscape families** (set U2, section 6). Families and levels
are fixed before any fit; an explore split is analysed and a sealed split is
generated, checksummed and not fitted. It is kept for confirming any later
change.

### WP5. The missegregation rate: outside information and sensitivity

1. **Principle**, printed on every rate page: independently supported rate
   information, or sensitivity; never a rate chosen for the result. The
   attempts to estimate the rate from the data stay closed.
2. **Consolidated sensitivity** from the freeze, redrawn with the ledger:
   Salehi at 1–64 times the default; KARST's own benchmark at 1–64 times; the
   paper's varied-rate simulations; the rate used for fitting against the rate
   used for forecasting.
3. **New, set U3:** populations simulated at a higher uniform rate and at
   chromosome-specific rates proportional to chromosome length, fitted at the
   default and at the true mean rate. It measures what a wrong rate, and what
   ignoring chromosome-specific rates, costs each method. It does not estimate
   a rate.
4. **Brief for the exchange with Fabio** (one page): the four questions of the
   review; a units table (per chromosome copy and division, as both methods
   use it, against per cell division and other reported units); the data
   format that would let a measurement enter as a rate or a range
   (`fit_sparse_joint_rates(beta_range = )` exists for a range).
5. Histology-derived CIN is recorded as a proposal that needs validation and
   is not used.

### WP6. Uncertainty for the contrasts the grant needs

**Question.** Are the exported uncertainties usable for chromosome-event
effects and interactions?

**Data.** Stored fits of U0 (GRF), U2 (the additive family, where epistasis is
zero by construction; the epistatic family, where it is known) and U4 (flat:
every effect is zero).

**Draws.** Contrasts are computed within each joint draw:
- KARST: the model's posterior draws, and the calibrated draws of
  `as_alfak()`;
- alfak-dev and alfak-main: their bootstrap draws.

**Contrasts**

| Contrast | Definition |
|---|---|
| one-step event effect | f(k with one copy more or fewer of chromosome c) − f(k), k a frequent karyotype |
| four-corner epistasis | f(k + a + b) − f(k + a) − f(k + b) + f(k) |
| sign reversal | the same event with opposite sign in two backgrounds |

**Measures.** Coverage at 50, 80 and 95%; false positives where the truth is
zero or below 0.005 per day; power at 0.02, 0.05 and 0.1 per day; direction
among calls and overall. Split by whether every corner is in the domain, by
design, by multi-time-point method, by simulator.

**Step 0.** On the small example, the contrast standard deviation from the
draws must equal the one from the posterior covariance.

**Known in advance.** The calibrated marginal 95% intervals always contain
zero, and the calibrated draws add independent noise per karyotype, so
contrast intervals may be too wide. The round measures this; it changes
nothing in KARST. The result is a statement of what can and cannot be tested
with the current export.

**Zero counts.** Wording in the docs and the report: an absent neighbour
constrains fitness under the model's assumptions about sampling, influx at the
assumed rate, and history; it is not proof that the state is unfit. Supporting
table from the simulations: how often an unobserved neighbour of a major is
truly less fit, by dynamics, by rate error and by family.

### WP7. Report and next-meeting package

Comparison report Ver8 (Ver7 sources archived first). New or changed:

| Page group | From |
|---|---|
| every existing panel: design strip, reworded labels | WP1 |
| methods walkthrough | WP1 |
| reconciled real-data summary | WP2 |
| Curtis: inventory, trajectories, pilot | WP3 |
| simulations against real data: mismatch table, robustness results | WP4 |
| missegregation rate: sensitivity, brief, state of the exchange | WP5 |
| uncertainty of contrasts | WP6 |
| provenance: panel, script, build, table, archive version | WP0 |

## 6. The unified ABM

**Principle.** Two simulators, one interface, one design. Each simulator keeps
the rules of its origin and gains what it lacks, so that both can run every
simulation of this round. Every simulation set is run once by each.

**Rules that stay different (this is what "simulator" means as a factor)**

| Rule | alfak's ABM | KARST's ABM |
|---|---|---|
| origin | alfakR `src/abm_core.cpp`, the paper's simulations | `benchmark/sparse_two_timepoint/abm.cpp` |
| divisions per step | Poisson, capped at the clone size | binomial |
| clone with fitness ≤ 0 | dies in that step | does not divide, survives |
| copy-number limits | zero copies lethal, no upper limit | outside 1–8 lethal |

**Capabilities both must have**

| Capability | alfak's ABM | KARST's ABM |
|---|---|---|
| GRF landscape | has | has |
| other landscape families (shared code) | add | add |
| run to day 2,520 | check speed and memory (the paper ran 300 days) | has |
| records at passages | has | add |
| records at requested days | add | has |
| restart from a stored population (bottleneck, changed landscape or rate) | add | has |
| rate per chromosome | add | add |
| flat fitness (neutral control) | add | has as a separate copy; merged |

Sampling of cells, calling error, scoring and dataset files are shared R code
and do not depend on the simulator.

**How, without touching either package.** The simulators live in the round's
`sim/` folder. alfak's is built from the alfakR source at the chosen commit
plus a patch file that adds the capabilities (decisions D2, D3); KARST's is a
copy of `abm.cpp` with the same additions.

**S0. Gates before any data set is generated**

| Gate | Test | If it fails |
|---|---|---|
| G1 | alfak's ABM with the additions switched off equals `alfakR::run_abm_simulation_grf()` of the same commit, bit for bit, on 10 settings including the paper's | stop |
| G2 | KARST's ABM with the additions switched off reproduces 10 stored truth populations of the own benchmark, bit for bit, on the HPC | stop |
| G3 | both pass the closed-form checks of `validate_abm.R`; the expected deviations of alfak's rules are listed | stop if unexplained |
| G4 | each simulator on its original design reproduces the data characteristics of its original set (the paper's 400 simulations; the own benchmark) | report |
| G5 | same landscapes and design, both simulators: how far the dynamics differ | a result, not a gate |

**Landscape families** (22 chromosomes, diploid founder; decision D4)

| Family | Definition | Why |
|---|---|---|
| G, GRF | the current one, wavelength 0.2, 0.4, 0.8, 1.6 | reference |
| A, additive optimum | each chromosome has an optimal copy number; fitness falls with the squared distance, weighted by gene content. Levels: optimum 3 or 8 copy changes from the founder | one peak, no interaction between chromosomes; the opposite of GRF's waves |
| E, pairwise epistasis | a weaker additive part plus interaction terms for a sparse set of chromosome pairs, with both signs. Levels: 10 or 40 pairs | known interactions and known absent ones, for WP6 |
| D, dosage balance with lethal losses | cost of each chromosome's imbalance against the cell's mean ploidy, a few favoured events, monosomy of a fixed set of chromosomes lethal. Levels: weak or strong balance cost | effects depend on the whole karyotype; cliffs; whole-genome-doubled states near balance |
| N, flat | every viable karyotype equally fit from day 0 | control for false positives; a stationary neutral start, which the earlier neutral set lacked |

Uncorrelated random landscapes are left out (decision of 2026-11-20). The
scale of each family is set from the truth alone (founder fitness, spread of
one-step effects equal to GRF at wavelength 0.8), written into
`sim/design/families.tsv` before any fit, and not adjusted afterwards.

**Simulation sets** (each by both simulators; same landscapes and seeds table)

| Set | Question | Trajectories per simulator | Inputs per simulator |
|---|---|---|---|
| U0 bridge | does a conclusion depend on the simulator or on when and how the population is sampled? | 100 (4 wavelengths × 25), day 0 to 2,520 | 1,300: per trajectory the paper's 5 inputs (windows of 2, 4, 8 passages before day 120) and the own benchmark's 8 core designs from day 1,440 |
| U1 sampling and dynamics | WP4b | none new: 30 of U0's (10 per wavelength 0.4, 0.8, 1.6) | 2,160 (72 designs) |
| U2 families | WP4c | 90 explore (3 families × 2 levels × 15) + 90 sealed | 540 fitted (6 core designs) + 540 sealed |
| U3 rate | WP5 | 60 (4 rate conditions × 15, wavelength 0.8) | 360, each fitted at two rates |
| U4 flat | WP6 | 15 | 90 |

The six core designs of U2–U4: start at day 60 or 1,440, each with (2 time
points 42 days apart), (8 time points over 42 days), (2 time points 336 days
apart), 1,000 cells per time point.

**One scoring module, two views**, on every set:
- the paper's view: each method's own karyotype sets, Pearson, Spearman, R²;
- the common view: the same scored karyotypes for every method, error against
  "no fitness differences", rank correlation, direction, coverage.

The truth is the growth rate the counts follow, with karyotypes of fitness
≤ 0 reported separately. Forecasts against later records of the same
trajectory are scored for U0 and for the two-time-point designs of U1.

## 7. Methods on each data set

| Data set | KARST | KARST pairwise, state space | alfak-dev | alfak-main |
|---|---|---|---|---|
| Ver7 panels (freeze) | stored | stored | stored | the paper's published fits |
| Salehi, first and last | stored | – | stored | new fits |
| Salehi, all time points | stored | stored | stored | published fits |
| Curtis pilot | new | new | new | new |
| U0, U2, U3, U4 | all inputs | inputs with more than two time points, 10 landscapes per level | all inputs | all inputs |
| U1 | all inputs | 4 and 8 time points at 1,000 cells, 10 landscapes | all inputs | all inputs, or one third (decision D5) |

alfak-dev and alfak-main use minobs 10; minobs 5 and 20 are added on the
paper-design inputs of 40 U0 landscapes. KARST gives every minobs from one fit.

## 8. Code layout (tracked: code and English Markdown only)

```
benchmark/review_2026_12/
  README.md                 the round, the methods table, how to run, WP -> folder
  PLAN.md                   this plan once approved
  env/                      builds.tsv, build_karst.sh, build_alfak_main.sh, round_env.sh
                            (every path from ROUND_HOME; refuses to write into rc_1.1.4)
  lib/                      shared R
    methods.R               one wrapper per method -> the same output files
    forecast.R  baselines.R scoring.R  profile.R  inclusion.R  ledger.R  io.R
  sim/                      the unified ABM
    README.md               rules and capabilities of both simulators
    landscape/              landscape.h, landscape.R: families G, A, E, D, N
    abm_alfak/              build.sh, extensions.patch, wrapper.R
    abm_karst/              abm.cpp, wrapper.R
    sim_api.R               sim_run(simulator, landscape, schedule, seed)
    sampler.R               cells per time point, calling error
    design/                 families.tsv, landscapes.tsv, designs.tsv, sets U0-U4
    checks/                 gates G1-G5
  wp1_ledger/               ledger of the Ver7 panels, inclusion accounting, worked example
  wp2_realdata/             targets T2-T7 on Salehi, evidence matrix
  wp3_curtis/               inventory, chromosome-level conversion, trajectories, pilot
  wp4_robustness/           characteristics, sampling and dynamics, families
  wp5_rate/                 consolidated sensitivity, set U3, units table
  wp6_uncertainty/          contrasts from joint draws
  hpc/                      submit.sh, task runner, monitor, job registry
```

Each `wpN_*` folder has numbered scripts (`10_…R` makes tables, `20_…R` makes
figures) and a `run_all.sh`. A script reads only `data/`, `fits/` or `scores/`
and writes only under its own `tables/` and `figures/` folder.

## 9. Results layout (not in git)

```
benchmark/review_2026_12/
  data/
    sim/abm_alfak/<set>/    landscapes/  truth/  datasets/  index.tsv
    sim/abm_karst/<set>/    the same folders and the same ids
    real/salehi, real/pancan   pointers into rc_1.1.4/data (not copied)
    real/curtis/            count tables (institute machines only)
  fits/<data set>/<method>/<dataset_id>/     HPC only; run.Rds: status, time, memory, build
  scores/<wp>/              long tables, one row per fit and target
  tables/<wp>/              compact tables: what the panels read; archived
  figures/<wp>/             PDF and PNG
  ledger/                   panel_ledger.tsv, inclusion_*.tsv, outputs_outside_git.tsv
  logs/  tasks/  jobs.tsv
  MANIFEST.tsv              path, bytes, sha256, whether local
  archive/                  review_2026_12_tables_vN.tar.gz
```

- **HPC** (complete): `/share/lab_crd/taoli/Project/karst/benchmark/review_2026_12`.
- **Local**: code, `scores/`, `tables/`, `figures/`, `ledger/`; no fits, as for
  the freeze.
- **Dataset id:** `<simulator>__<set>__<family>-<level>__L<nnn>__<design>`, for
  example `abm_alfak__U1__G-w0p8__L012__d0480_s042_n4_c1000`. The same id
  without the simulator names the paired dataset of the other simulator.
- **Common tables:** `datasets.tsv` (design, times, cells, measured dynamics,
  seed, sha256), `fits.tsv` (method, build, status, time points given, fitted
  and dropped, domain coverage), `scores.tsv` (target, metric, karyotype set,
  value, baseline), `forecasts.tsv` (start, horizon, held-out record, scores).
  Every analysis and the ledger read these four.

## 10. Compute

Estimates use assumed costs per fit (KARST 4 minutes, alfak 10 minutes with
500 bootstrap draws, one trajectory 1 CPU-hour). A timing pilot of 1% of each
array replaces them before the array is reported.

| Part | Fits | CPU-hours, about |
|---|---|---|
| Stage 1: alfak-main on Salehi, forecasts and scores (WP2), checks | 900 + forecasts | 500 |
| Trajectories of U0, U2 (with sealed), U3, U4 | 710 runs | 700 |
| U0 | 2,600 inputs × 3 methods | 1,050 |
| U1 | 4,320 inputs × 3 methods | 1,750 |
| U2, U3, U4 | 1,080 + 1,440 + 180 fit inputs × 3 methods | 1,100 |
| KARST pairwise and state space | about 1,000 | 500 |
| Forecasts on simulations, WP3b, WP6 draws | | 700 |
| **All three methods everywhere** | | **about 6,300** |
| **With alfak-main on one third of U1** | | **about 5,800** |

This is four times the largest earlier round (1,400). Stage 1 needs about 500.
Proposed line: ask again at 6,500.

## 11. Decisions

| # | Decision | Recommended |
|---|---|---|
| D1 | Round folder and names: `benchmark/review_2026_12/`, tracked code, results beside it and git-ignored; the two simulators called "alfak's ABM simulator" and "KARST's ABM simulator" (the second replaces "Sparse ABM simulator", since the design is now shared) | as stated |
| D2 | Which alfak ABM: the paper's (alfakR 4ad82b0), or alfak-dev's (f93b2d2; its `abm_core.cpp` differs in 186 lines) | the paper's, with G5-style comparison against alfak-dev's on 10 settings |
| D3 | alfak's ABM source: a patch applied to alfakR at build time (no alfakR code in karst), or a copy with attribution | patch |
| D4 | Landscape families A, E, D and N; worth showing to Noemi before the design is frozen | as stated |
| D5 | alfak-main on all of U1, or on one third of its landscapes | all, if the timing pilot keeps the total under the line |
| D6 | Compact result tables: (a) versioned archive as a release file of the repository, file list and sha256 in git; (b) tables tracked in git as an exception to the rule; (c) HPC only, manifest in git | (a); published only when you say so |
| D7 | Curtis count tables copied from the workstation to the HPC for fitting, nowhere else; or everything fitted on the workstation | copy to the HPC, after the data-use terms are checked |
| D8 | Wording changes in tracked docs (zero counts, pairwise, "uses more of the sparse data", the missing HPC route of the series study) as doc-only commits in this round | yes |
| D9 | Report: comparison report Ver8, or a separate review-response report | Ver8 |

## 12. Not in this round

- Any change to KARST, including chromosome-specific rates in the model,
  recalibrated intervals or a different observation model.
- Estimating the missegregation rate from the data.
- Kester (removed from the report on 2026-11-30).
- The stress designs with a landscape that changes at the first time point:
  their existing results stand; the simulators can run them through restart.
- Refitting the paper's stored simulations with alfak-main: U0 covers the
  paper's design with all three methods.
