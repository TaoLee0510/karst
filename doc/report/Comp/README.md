# Comparison report: KARST against alfak

`karst_comparison_Ver7.html` (current; Ver1–Ver6 kept as
`karst_comparison_Ver1.html` to `_Ver6.html`, their sources in `versions/Ver1/`
to `versions/Ver6/`) is a condensed version of report Ver11
(`doc/report/karst_report_Ver11.html`). It compares KARST 1.1.4 rc and alfak
dev2 (f93b2d2) on every test of Ver11 that it keeps. Every comparison page
opens with a verdict: KARST ahead, KARST behind, mixed, no clear difference,
or not a comparison. Part 4 collects every comparison in one table.

The page does no analysis. Every number, figure and table on it is either
written by a script in `code/` from the frozen results of KARST 1.1.4 rc
(`benchmark/rc_1.1.4`, read only), or copied unchanged from Ver11
(`doc/report/versions/Ver11`, read only). Plan approved 2026-11-29.

## Rebuild

```sh
cd doc/report/Comp
bash code/run_all.sh --replace     # about 1 minute; builds karst_comparison_Ver7.html
```

**Requirements:**
- R 4.x with ggplot2, patchwork, ragg, data.table and jsonlite.
- node, with KaTeX in `doc/report/vendor`.
- pdflatex and pdftocairo (poppler) for the flowcharts.
- Ver11's `results/` folder; Comp reads its copy of the HPC-only frozen files and of the freeze manifest.

**Order:**
1. The Comp scripts.
2. `code/00_copy_ver11.R`, which copies only what no Comp script makes.
3. The flowchart PDFs, when a `.tex` file is newer than its PDF.
4. The page.

**Checks:**
- Every input's sha256 is compared with the freeze's `MANIFEST.tsv` (`logs/inputs/`).
- Every redrawn panel is recomputed and compared with the frozen analysis table (`check ... equal to the frozen table`).
- The build stops on a missing fact, figure, table or provenance, or on any external reference.

## What differs from Ver11

| Page | Change | Script |
|---|---|---|
| Title | What KARST is and does (Ver7); the structure table (part, content, question, data used; Ver5), the brief summary (Ver5), the verdict chips | `src/sections/00_title.html` |
| Part 1 | New main line: what sparse data can tell about a landscape. Patient data of four cancer types (GBM 20, ovarian 13, HNSC 4, melanoma 5), by cancer type and by sample. Ver11's "why" page without the KARST-vs-alfak numbers | `code/part1/10_patient_data.R` |
| Part 1 flowcharts | All five redrawn at exactly 16:9 for this report (`flowcharts/*.tex`, `\sixteennine` in `flowstyle.tex`). `doc/flowcharts` is unchanged; one arrow was added to the overview, and some lines are broken differently | `flowcharts/build.sh` |
| 3.0 | Ver2: a figure on "the two simulated truths" (the inputs both simulators give the methods; the truth each scores against). New figure on the overview page: every data set on one time axis (start, cells, records, time points given to the methods, scoring). Salehi sampling figure at 16:9, without Fig. 1b. Ver11's page on the data of alfak's ABM simulator (Supp. Fig. 1, Fig. 1e–f) dropped. "The two simulated truths" condensed, without the f ≤ 0 table. Overview without GBM. Ver6: no Kester (page, table row, timeline row); "Used in" as the title page's table | `code/data/01_sampling.R`, `02_overview.R`, `03_simulator_timeline.R`, `04_truthsims_compare.R` |
| 3A | Panel map dropped. Fig. 1g: both figures the same size and layout. Supp. Fig. 2a: one figure. Supp. Fig. 2c and Fig. 2d: one least-squares line per method. Supp. Fig. 3: two rows from B3 (Salehi cell numbers, true rate / fitted at 5e-5; minobs 10 in every row, as the paper's fits). Fig. 2b: KARST's like-for-like CV score, a table of how each method computes its CV score, and points no longer shifted along the CV axis (Ver11 dodged along it). Fig. 2e–h: reading table. Fig. 4–6 pages and the 3A summary dropped. Ver6: Supp. Fig. 4 dropped; Fig. 1g's y axis says what the share is; Supp. Fig. 2a compares its two designs; Fig. 2a–b explains why the CV scores cannot be compared, with a table of CV sign against accuracy (`code/paper/23_cv_sign_accuracy.R`) | `code/paper/12_fig1g.R`, `20_supp2.R`, `21_supp2cde.R`, `22_supp345.R`, `30_fig2.R` |
| 3B | GBM dropped; Kester (C6 in Ver11) dropped in Ver6 | – |
| 3E | E4 Fig. 2d: one least-squares line per method, and the slopes in the text. Summary: full questions. Ver6: Kester page (B7 in Ver11) dropped; Ver11's B8 is E7 | `code/rate/50_b4_salehi_grid.R` |
| Part 4 | One row per comparison of this report, with verdicts | `src/sections/90_summary.html` |

The scripts in `code/paper/`, `code/data/` and `code/rate/` are copies of
Ver11's, with the changes described in each file's header. Every other figure
and table comes unchanged from Ver11. Each copied file is listed with its
sha256 in `logs/copied_from_ver11.tsv`.

## Layout

| Folder | Contents |
|---|---|
| `code/lib/` | `common.R` (Ver11's, with Comp as the output root), `paper_bench.R`, `sankey.R` |
| `code/part1`, `data`, `paper`, `rate` | the analysis scripts of this report |
| `code/00_copy_ver11.R` | the unchanged figures, tables and facts of Ver11 |
| `code/build/` | `build.js` and `flowcharts.js` (page assembly only) |
| `flowcharts/` | the 16:9 flowcharts (`.tex`, `.pdf`, `build.sh`) |
| `src/` | page text (`sections/*.html`), `style.css`, `app.js` |
| `figures/<section>/` | every figure as PDF and PNG |
| `tables/`, `results/` | page tables; intermediate tables and `facts/` |
| `logs/` | input checks, figure provenance, the copy log, `build_manifest.json` |

## Versions

| Version | Date | What changed | Sources |
|---|---|---|---|
| Ver1 | 2026-11-29 | The comparison report; the 3.0 overview's timeline figure (`code/data/03_simulator_timeline.R`) added before Ver2 | `versions/Ver1/` (code, page sources, figures, tables, results, logs as they built Ver1; `karst_comparison_Ver1.html.sha256` checks the kept page) |
| Ver2 | 2026-11-29 | "The two simulated truths" gains a figure (`code/data/04_truthsims_compare.R`): the inputs the two simulators give the methods, and the truth each scores against | `versions/Ver2/` |
| Ver3 | 2026-11-29 | Wording, in the text, figures and tables: the ALFA-K paper's simulations are "alfak's ABM simulator", KARST's own simulations "Sparse ABM simulator"; the word "benchmark" is replaced by evaluation, evaluation pipeline, performance analysis, sensitivity analysis (to the missegregation rate) or computational performance; file paths keep their names. Nine Ver11 scripts are copied in for their figure wording (`code/cost/10`, `code/own/10`, `20`, `code/rate/30`, `40`, `60`, `70`, `90`, `code/realdata/20`); `code/91_check_ver11_numbers.R` checks that every shared number equals Ver11's | `versions/Ver3/` |
| Ver4 | 2026-11-29 | Order: the old 3B (why KARST is behind on Fig. 2c/2d, the missegregation rate) moves to the end of Part 3, before Part 4 (`src/sections/80_why_behind.html`), so that the comparison comes first and the shortcomings after it. Renumbered in reading order: 3B performance analysis (old 3C; C1–C5 → B1–B5), 3C computational performance (old 3D), 3D KARST's methods (old 3E), 3E where KARST falls short (old 3B; B0–B8 → E0–E8); figures, tables, Part 4 and the guide follow. The earlier beta studies E1–E3, E4 are written "beta study". The build refuses to overwrite a page whose sha256 is recorded under `versions/` | `versions/Ver4/` |
| Ver5 | 2026-11-30 | Text only; no number, figure or script changed. Title: the four roadmap boxes become a structure table (part, content, question it answers, data used; 3C and 3D on separate rows), followed by a brief summary. Every page's text follows the reading guide: "What this page asks", then the figures and tables, then "How to read" and "What it shows" boxes (`.howto`, `.takeaway` in `style.css`); the three information cards and the step-by-step equations carry the guide's explanations. Part 1 is split into `05_part1.html`, `06_steps.html`, `07_series.html` | `versions/Ver5/` |
| Ver6 | 2026-11-30 | Kester removed everywhere (3.0 page, B5, E7, the overview table and timeline rows, the title and Part 4 tables; `code/realdata/` gone); the old E8 is E7. Supp. Fig. 4 removed. No "How to read" on Part 1's question, method, pipeline and flowchart pages. Fig. 1g's y axis relabelled (a share from 0 to 1). Supp. Fig. 2a: what each design gives the methods, and the two designs compared (new facts in `code/paper/20_supp2.R`). Fig. 2a–b: why the two CV scores cannot be compared, and why KARST's landscape is mostly accurate with a negative score (new `code/paper/23_cv_sign_accuracy.R`, checked against the frozen Supp. Fig. 4b table). Ver6 was built after deleting `results/facts/`, so no fact of a removed page is left; `code/data/04_truthsims_compare.R` now reads the carried tp facts from Ver11 | `versions/Ver6/` |
| Ver7 | 2026-11-30 | Text only; no number, figure or script output changed. No small print on the page: the title page's version line and closing note, the "Figure files … script" line under each figure (`code/build/build.js` still checks every figure's provenance) and every page's source line are gone, their substantive sentences moved into the boxes; internal remarks ("Ver11 run N1", "round 6ae2a24", "added here") removed or reworded; the last page lists the ALFA-K paper as its reference. The title's first paragraph introduces KARST. Formal labels: Question, Method, Legend, Findings; the step tabs Purpose, Equations, Assumptions, Rationale · vs alfak. Fig. 1g defines "no change" and how forecasts are made and scored; Supp. Fig. 5 defines its baseline and its four metrics. Provenance stays in `logs/` and this README | this folder |

A delivered version is never overwritten: `code/build/build.js` stops if
`OUT_NAME` is a page whose sha256 is recorded under `versions/`. For Ver8,
copy this folder's sources to `versions/Ver7/` (with the page's sha256) first,
then change `OUT_NAME`.

Nothing in this folder is committed to git.
