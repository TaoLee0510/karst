# Plan for KARST report Ver11

Written 2026-11-26 23:49 EST. Status: **approved by the user on 2026-11-26
(after 23:49 EST): every recommended option of D1–D7, including the new HPC
runs N1–N4.**

Inputs: `benchmark/rc_1.1.4` (KARST 1.1.4 rc, 50e5889, tag `v1.1.4-rc1`; the
frozen results, code and inputs). Template: `karst_report_Ver10.html`.

## 1. The request

Write KARST report Ver11 from the results and process in `benchmark/rc_1.1.4`,
with Ver10 as the template. Later revisions are Ver12, Ver13, and so on.

**File rules (standing, from Ver11 on):**
- The HTML goes in `doc/report/`.
- The code that makes it, its figures and its intermediate results go, as
  files, into matching folders of `doc/report/versions/VerXX/`: everything, not
  only what the HTML build needs.
- The HTML only assembles them and does no analysis, but it stays one
  self-contained file with no external figures or data.
- Every figure exists as PDF and PNG.

**Content:** the introduction, the model and the formulas stay as they are for
now. The benchmark part is reordered in three steps:
1. **The paper benchmark.** Every figure of the ALFA-K paper is redone one to
   one, with KARST at the default missegregation rate added to each, to show
   KARST against alfak.
2. **Fig. 2c and 2d, where KARST is behind.** The hypotheses that follow and the
   analyses run to test them (noise, the rate gradient and so on), as one line:
   the question, why it matters, what was done, the result, and how KARST and
   alfak differ.
   - The focus is the paired comparison of the two methods at each rate on
     Salehi.
   - Whether the rate is used for fitting the landscape or for forecasting, in
     figures or tables.
   - The Kester results are added. The Kester data overview goes into the data
     section, together with a new Salehi data figure in the style of
     `dev/kester_sampling/kester_sampling_timeline.svg`.
3. **KARST's own benchmark at the default rate.** Numeric accuracy, direction
   accuracy and far-distance accuracy against alfak; two against several time
   points on the own benchmark; KARST against alfak on the real GBM data and on
   Kester.

## 2. What the review found

1. **The local data suffice for most of the report.**
   - The local `rc_1.1.4` holds every score table, analysis table and report;
     the fits are on the HPC only.
   - Parts 1, 2 and most of part 3 need no refitting.
   - KARST 1.1.4 rc's default fits equal those of 1.1.3 (6ae2a24): 60 of 60
     sampled refits were identical. The report says "KARST 1.1.4 rc"
     throughout.
2. **Three things asked for are not in rc_1.1.4 and need new computing**
   (section 7):
   - the own benchmark has two-time-point fits only, none with more time points;
   - real GBM has inputs and KARST fits, but no alfak fits and no comparison;
   - on Salehi, "a higher rate for forecasting only" was run for KARST only; the
     alfak cell is missing.
3. **What "behind" means exactly.**
   - Fig. 2d (paper rule): KARST 0.22 against alfak 0.45 (two time points);
     0.28 against 0.70 (all time points, significant).
   - Fig. 2c: by the paper rule and paired without selection, KARST's angle is
     slightly smaller, not significantly (72.1° against 83.2°; 79.7° against
     83.9°).
   - Forecasting the 41 daughters from the full parent, alfak's angle is
     smaller (68.2° against 88.6°).
   - The report states these three sets of numbers separately.
4. **One Ver10 conclusion has to change.**
   - "Fig. 2d follows sampling noise" is not supported by the simulations: on
     the ABM at Salehi cell numbers, the true landscape scores 0.89, KARST 0.74,
     alfak 0.58.
   - Another set of simulations does reproduce the Salehi reversal: the rate
     fixed at 5e-5 while the population is more dispersed (varyMisseg).
5. **The studies of "fitting or forecasting" give answers that depend on the
   metric.**
   - Log score on later passages: the gain comes from the forecast rate, and
     raising only the fit rate makes it worse.
   - Angle and W1: forecast-only is worse; fit and forecast together is better.
   - Fig. 2d: the problem is in the fit.
   - The report shows them per metric and does not merge them into one
     sentence.

## 3. How the paper was read

- This session had no tool connected to Chrome, so the tab the user opened
  could not be read, and a direct fetch of nature.com was blocked.
- Read instead:
  - the published open full text at Europe PMC (PMC12848095);
  - the publisher's supplementary PDF (`41467_2025_67750_MOESM1_ESM.pdf`, 23
    pages);
  - the images of the six main figures.
- Every panel of Fig. 1–6, Supp. Fig. 1–5 and Supp. Table 1 was looked at.
- The images and the supplementary PDF will be copied to
  `versions/Ver11/reference/paper/` for panel-by-panel comparison.

## 4. What changed after reading the paper

1. **The panel list is now exact.** The paper has 54 panels in three classes
   (table in section 5.2):
   - 34 result panels that depend on the fits, all redone with KARST added;
   - 12 panels that only describe data and do not depend on the method, redrawn
     once from the frozen data;
   - 8 concept schematics without data (Fig. 1a, 1c, 1d, 3a–d, 6a).
2. **"Adding KARST" needs two ways of adding.** The paper's figures use colour
   for the number of time points or the cell line, which leaves no slot for the
   method.
   - Lines, points, bars, cumulative distributions: KARST is overlaid in the
     same panel.
   - Lineage graph, heat maps, UMAPs, Sankey diagrams: no overlay is possible,
     so the two methods stand side by side on shared scales. This is an
     exception to "panels are never split by method" (decision D5).
3. **The paper's design is every time point of the window** (2, 4 or 8). The
   design "first and last time point only" for windows of 4 and 8 is not in the
   paper; in 3A it becomes an additional row marked "not in the paper".
4. **Panels the first plan missed:**
   - Fig. 2a: the lineage graph with nodes coloured by CV score;
   - Fig. 2h: the number of passages that can be evaluated;
   - Fig. 4a, 4e, 5a: data panels;
   - Fig. 6c–g: steady-state frequencies, UMAPs and histograms of two examples
     (p53 k.o. A, SA532). These need the steady-state distribution per
     karyotype. Whether the freeze stores it is checked first; if not, it is
     recomputed on the HPC from the frozen landscapes (N4).
5. **Three mismatches between the paper and the data,** checked while redrawing
   and noted on the page:
   - the Supp. Fig. 3 legend says 30 simulations per rate; the paper's released
     files have 25;
   - the Supp. Fig. 2c legend says λ = 0.8; the benchmark's example is rep_74 at
     λ = 1.6;
   - the paper states 275 candidate trajectories; the benchmark has 277.
6. **The paper's own fits as a grey reference are available only in part.**
   - The local landscape and Salehi tables contain them; the ABM forecast table
     does not.
   - The grey reference for Fig. 1g and Supp. Fig. 5 is looked for in
     `data/reference` on the HPC, and left out if it is not there.
7. **The decision "the paper's PDF is needed" is dropped**, since the paper was
   read (section 3).

## 5. The plan

### 5.1 Structure

| Section | Content | Status |
|---|---|---|
| Parts 1, 2 | Introduction, pipeline, formulas, the two models; carried over as they are | unchanged |
| 3.0 Data and design | Table of all data sets; Salehi sampling figure (new, Kester-timeline style); Kester sampling figure and overview; the paper's data panels (Fig. 1b, 1e, 1f, Supp. Fig. 1a–e, Supp. Table 1); the two simulated truths (Ver10's page); GBM summary table; versions and rules | new figures |
| 3A The paper's figures, default rate | Every figure of the paper redone (section 5.2) | redrawn, no refits |
| 3B Why behind on Fig. 2c / 2d | The line B0–B8 (section 5.3) | redrawn; one cell computed |
| 3C Own benchmark and real data | C1 numeric; C2 direction; C3 far distance; C4 two against several time points; C5 real GBM; C6 Kester (including all passages against the first and last) | C4, C5 computed |
| 3D, 3E | Time, memory, failures; KARST's three multi-time-point methods, one page each | redrawn |
| Part 4 | Summary table (Ver10's "What KARST improves", rebuilt from Ver11's tables and moved here); limits | rewritten |

The Salehi sampling figure has one row per lineage, passages on the x axis,
the cell number at each point, and treatment branches kept apart.

### 5.2 3A: the paper's panels

**Class:** R = result that depends on the fits; D = data description only;
S = concept schematic.
**Adding:** O = overlaid in the same panel; P = the two methods side by side on
shared scales; – = drawn once.

Every R panel holds KARST 1.1.4 rc (default rate 5e-5) and alfak dev2
(f93b2d2). The paper's own fits are a grey reference where the data exist.
Paths in the last column are under `results_rc/part1_paper/round_6ae2a24/`
(`analysis/…`, `tables/…`) unless stated.

| Panel | Class | Add | Content | Source in rc_1.1.4 |
|---|---|---|---|---|
| Fig. 1a, 1c, 1d | S | – | population, landscape, estimation region | not redrawn (D4) |
| Fig. 1b | D | – | example karyotype counts over time | Salehi inputs |
| Fig. 1e, 1f | D | – | GRF examples; ABM sampling windows | `data/paper/raw/ABM` |
| Fig. 1g | R | O | beat baseline by passage, λ 0.4 / 0.8, CV > 0 | `analysis/abm`, `abm_dfp` |
| Fig. 2a | R | P | lineage graph, CV score | `salehi_runs`, metadata |
| Fig. 2b | R | O | CV score by training length | `fig2b_*` |
| Fig. 2c | R | O | angle CDF with forked / unrelated / theoretical | `fig2c_angle_test`, `salehi_reference` |
| Fig. 2d | R | O | predicted against actual Wasserstein distance | `fig2d_wasserstein` |
| Fig. 2e, 2f | R | O | beat baseline by day; at the next passage | `fig2e_*`, `fig2f_*` |
| Fig. 2g | D | – | sister passages beat baseline | `fig2g_sister_reference` |
| Fig. 2h | R | O | passages available | `salehi_scores` |
| Fig. 3a–d | S | – | emergence concept, sets, distance feature | not redrawn (D4) |
| Fig. 3e, 3f | R | O | share significant; share most significant | `fig3ef_novel_karyotypes` |
| Fig. 4a, 4e | D | – | bootstrap lineage sets; overlap between passages | lineages, inputs |
| Fig. 4b | R | P | Δf profiles | `fig456/fig4` |
| Fig. 4c, 4d, 4f | R | O | Δf CDF; context and treatment effects; correlation model | `fig4_estimates`, `fig4_deltaf` |
| Fig. 5a | D | – | altered chromosomes by passage, WGD status | Salehi inputs |
| Fig. 5b | R | P | fitness by chromosomes altered | `fig5.Rds` |
| Fig. 5c | R | O | CDF of one-step effects | `fig5_tests` |
| Fig. 6a | S | – | two scenarios | not redrawn (D4) |
| Fig. 6b | R | P | screen heat map over rates | `fig456/fig6` |
| Fig. 6c, 6f, 6g | R | O | group frequencies; fitness and ploidy histograms | `fig6`, else N4 |
| Fig. 6d, 6e | R | P | UMAPs by frequency and by fitness | `fig6`, else N4 |
| Supp. Fig. 1a–e | D | – | example runs, GRF, mean fitness, sampling | `data/paper/raw/ABM` |
| Supp. Fig. 2a, 2b | R | O | accuracy by λ, minobs, samples; R² by frequent-subset R² | `supp2a_*`, `supp2b_*` |
| Supp. Fig. 2c, 2f | R | P | example estimated against true; Sankey | `supp2c_example`, `supp2f_flows` |
| Supp. Fig. 2d, 2e | R | O | example frequency trajectories | `supp2de_example` |
| Supp. Fig. 3 | R | O | Pearson r by missegregation rate | `supp3_misseg_pearson` |
| Supp. Fig. 4a, 4c | R | O | CV score; accuracy by CV sign | `supp4a_*`, `supp4c_*` |
| Supp. Fig. 4b | R | P | Sankey by CV sign | `supp4b_*` |
| Supp. Fig. 5a, 5b | R | O | angle CDF by CV sign; beat baseline by metric | `supp5a_*`, `supp5b_*` |

**Closing table of 3A:** ahead, level or behind for KARST on every result
panel.
- KARST is behind on Fig. 2d (paper rule 0.22 against 0.45; all time points
  0.28 against 0.70) and on the Fig. 2c angle when the 41 daughters are
  forecast from the full parent (88.6° against 68.2°).
- By the paper rule and paired without selection, KARST's Fig. 2c angle is
  slightly smaller, not significantly.
- Fig. 4–6 report agreement with the paper's conclusions only, with no
  biological reading.

### 5.3 3B: the line of argument

- **B0 The question:** the metrics and numbers of 3A where KARST is behind.
- **B1 Hypothesis 1, the selection by CV score causes it:**
  - without selection, Fig. 2d with two time points is 0.29 against 0.32;
  - the three choices of CV target (`reports/paper/xv_target_6ae2a24_Ver2.md`);
  - alfak aligned to KARST's karyotype list
    (`reports/paper/align_karst_6ae2a24.md`).
- **B2 Hypothesis 2, sampling noise causes it:**
  - on Salehi, ranking by noise alone gives 0.73–0.77;
  - but on the ABM at Salehi cell numbers the order stays true landscape 0.89
    > KARST 0.74 > alfak 0.58 (`part4_rate_choice/fig2d_truth`);
  - so noise is not the main cause.
- **B3 Hypothesis 3, the population is more dispersed than the 5e-5
  simulations, so the rate is too low** (`part4_rate_choice/fig2d_misseg`):
  - dispersion table: the Salehi median lies between 1e-4 and 2e-4, and the
    cell lines differ widely;
  - varyMisseg: with the rate fixed at 5e-5, the order reverses from 2e-4 up;
    at the true rate KARST stays ahead;
  - why KARST is affected more: its likelihood reads the abundance of rare and
    unseen karyotypes against the missegregation influx; alfak's landscape
    hardly changes with the rate.
- **B4 The test on Salehi, rate ×1–×64, both methods at the same value, shown
  paired** (`part1_paper/salehi_rate_grid`, `part1_paper/paper_grid`):
  - one panel per test and design: the multiple on the x axis, both methods
    together with intervals, and a strip below for the paired difference. The
    tests are Fig. 2c (no selection, paper rule) and Fig. 2d (paper rule, raw,
    noise held fixed);
  - small multiples in the paper's layout: one Fig. 2c and one Fig. 2d for each
    of the 7 rates, both methods in each;
  - a paired scatter per trajectory;
  - per cell line, the change from the default to the best rate.
- **B5 The rate for fitting or for forecasting, shown per metric:**
  - a heat map of fit multiple × forecast multiple for KARST on later passages
    (`part4_rate_choice/dev_results/realdata/beta/decomp`);
  - angle, W1, overlap, direction and new-karyotype error of each arm on the 41
    Salehi daughters (`part4_rate_choice/forecast_rate`);
  - on varyMisseg, three arms for both methods (default; forecast only; true
    rate in both);
  - one summary table of "where the rate is used" × metric.
- **B6 What a higher rate costs, and whether the data can set it:**
  - the own benchmark's true rate is 5e-5, and overstating it shifts KARST's
    fitness values down: error ratio 0.55 at ×1 and 1.65 at ×4, with direction
    accuracy unchanged; alfak hardly moves (`part2_own/rate_grid`);
  - the attempts to estimate the rate from the data (noise N1–N3 and v2–v7,
    dispersion gate, marginal pseudo-likelihood, E1–E3) go in one verdict
    table; none passed.
- **B7 The rate grid on Kester:** log score and angle for both methods
  (`part3_kester`).
- **B8 What Fig. 2d does not measure:**
  - on the 45 paired daughters, KARST's forecast composition is closer to the
    observed one (smaller W1 in 37)
    (`reports/paper/fig2d_salehi_paired_daughters_6ae2a24.md`);
  - out-of-domain high-copy cells, the SA906a case
    (`reports/paper/sa906a_alfak_karst_high_copy_6ae2a24.md`).
- **Summary:** question, cause, what was done, result and the difference
  between the methods, in one table. The default stays 5e-5, and the rate has
  to come from outside the data.

### 5.4 Folders and build

```
doc/report/
  karst_report_Ver11.html          single self-contained file
  versions/Ver11/
    README.md                      how to rebuild, inputs, versions
    code/
      00_config.R  lib/            paths (RC_HOME), theme, palette, checks
      data/  paper/  rate/  own/  realdata/     one script per figure or table
      hpc/                         code of the new runs
      build/                       assembles the HTML only
      run_all.sh
    results/<section>/             intermediate tables (.tsv, .rds), each with source path and sha256
    figures/<section>/             <name>.pdf and <name>.png
    tables/                        tables shown on the page; facts.json = every number cited in the text
    reference/paper/               the paper's figure images and supplementary PDF
    src/  flowcharts/  logo/  logs/
```

- Analysis scripts only read `rc_1.1.4` and only write `results/`, `figures/`
  and `tables/`.
- The build reads only those three and embeds the PNGs as base64, with click to
  enlarge.
- A missing figure or number, or a figure older than its script, stops the
  build.
- The interactive charts that Ver10's JS drew in the benchmark part become
  static figures; the widgets of Parts 1 and 2 stay.
- `rc_1.1.4` stays read only. `versions/` is ignored by git at present, and
  nothing is committed this time. The report is in English.
- From Ver12 on: copy `versions/Ver11` to `versions/Ver12` and edit there; a
  delivered version is never overwritten.

## 6. Decisions for the user

Replying "as recommended" takes every recommended option.

- **D1 Several time points on the own benchmark:**
  - (a, recommended) compute N1 + N1b;
  - (b) no new runs: show the paper's ABM and Kester only, and state that the
    own benchmark has no such data.
- **D2 Real GBM:**
  - (a, recommended) the cell holdout of N2, with the same counts for both
    methods (all-diploid karyotype restored). The page shows a summary and one
    point per patient (IDs P1–P21, no clinical information);
  - (b) description only, no score;
  - (c) leave GBM out.
- **D3 N3 and N4:**
  - (a, recommended) run both;
  - (b) skip them and leave the cell and the panels empty with a note.
- **D4 Concept schematics (Fig. 1a, 1c, 1d, 3a–d, 6a):**
  - (a, recommended) not redrawn; listed in the mapping table as "no data";
  - (b) redrawn as well.
- **D5 Panels that cannot be overlaid:**
  - (a, recommended) lineage graph, heat maps, UMAPs and Sankey diagrams side by
    side on shared scales; everything else overlaid in one panel;
  - (b) another rule of the user's.
- **D6 Fig. 4–6:** on 2026-11-16 the user ruled that the accuracy report
  carries no biological reading.
  - (a, recommended) redo them as the paper's figures and report only agreement
    with the paper's conclusions;
  - (b) leave them out.
- **D7 Ver10 content outside the new logic:**
  - "Forecasts against later passages" (horizon) is not in the rc freeze; the
    recommendation is to leave it out of Ver11;
  - the CV-target and alfak-aligned-to-KARST pages fold into B1;
  - the summary table is rebuilt and moved to the end;
  - cost and the method comparison get one page each.

## 7. New computing

Everything runs on the HPC:
- qos xxlarge, one fit per Slurm task, an add-hours monitor per array;
- the rc image and the `karst_50e5889` library.

Results go to `/share/lab_crd/taoli/Project/karst_report/Ver11/`, outside the
clone and the freeze. Tables are synced to `versions/Ver11/results/`.

**N1 Several time points on the own benchmark (C4).**
- **Data:** the held-out truth files store a population snapshot every 60
  days, so intermediate time points are sampled from the snapshots without
  re-simulating.
- **Design:** 500 landscapes × 2 designs (`sparse_200_200_360d`,
  `typical_500_700_360d`) × 2 / 3 / 7 time points.
  - The first and last time points keep the counts of the existing data sets,
    so the two-time-point results are the round's fits.
  - Each intermediate time point gets the cell number of that design's first
    time point.
- **Methods:** KARST default (anchored) and alfak at minobs 5 / 10 / 20.
- **Scoring:** on the nodes of the two-time-point data set, so every arm is
  scored on the same karyotypes, paired by landscape.
- **N1b control:** the total cell number held fixed and only spread over more
  time points, on 100 landscapes, to separate "more time points" from "more
  cells".
- **Estimate:** N1 about 150–250 CPU-hours, N1b about 40.

**N2 Real GBM (C5).**
- **Data:** 20 patients, two time points each.
- **Protocol:** as for Kester's A3 / AP1:
  - a seeded three-fold cell holdout within each time point;
  - both methods fitted on the remaining cells;
  - the negative log likelihood per held-out cell at the later time point.
- **Arms compared:** KARST's own expected composition, both methods through the
  same deterministic engine, neutral, and persistence.
- **Also reported:** fit failures and the rank correlation between the two
  methods' landscapes.
- This is a holdout score within one harvest, not a forecast of the future, and
  the page says so.
- **Estimate:** at most 30 CPU-hours.

**N3 alfak with a higher rate for forecasting only on Salehi** (the missing
cell of B5).
- From the existing ×1 fits, forecasts of the 41 daughters at ×8, ×16 and ×64,
  with the engine and scores of the KARST arms.
- **Estimate:** at most 10 CPU-hours.

**N4 Steady-state distributions per karyotype for Fig. 6c–g.**
- Computed only if the freeze does not store them, as eigenvectors from the
  frozen landscapes.
- **Estimate:** at most 10 CPU-hours.

**Budget:** about 200–340 CPU-hours in all. Ask the user before going past 400.

## 8. Steps and checks

1. Scaffold `versions/Ver11`. The sha256 of every input file is checked against
   `MANIFEST.tsv`; a mismatch stops the work.
2. Submit the approved ones of N1–N4, in parallel with the steps below.
3. Data section: the Salehi and Kester sampling figures, the table of data sets,
   the paper's data panels.
4. 3A:
   - a redrawn panel is used only when its numbers equal the frozen analysis
     tables item by item (difference 0);
   - every figure is compared by eye with the paper's original for layout;
   - the three mismatches (section 4, item 5) are checked one by one.
5. 3B, 3C, 3D, 3E: figures and tables. Every number in the text is written to
   `facts.json` by a script.
6. Build and check:
   - headless render with no console errors;
   - no externally linked resources in the page;
   - PDF and PNG present for every figure;
   - every number placeholder filled.
7. Deliver Ver11. The differences from Ver10 are listed in the chat, not on the
   page.
