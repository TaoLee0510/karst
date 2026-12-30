# KARST report

A single-file HTML report on KARST: how it works, how its model differs from
alfak's, what it improves, and the results of every benchmark group (KARST's
own simulation benchmark, the ALFA-K paper's tests on simulations and on the
Salehi data, forecasts scored against later passages, cost, and KARST's methods
for more than two time points).

The sources and the build scripts are tracked. The built pages
(`karst_report_VerN.html`), their inputs (`data/`), the copies of the sources
of each version (`versions/`) and KaTeX (`vendor/node_modules/`) stay local.

## Build

From `doc/report`:

```sh
npm ci --prefix vendor                       # once: KaTeX for the formulas
KARST_HPC=user@host bash build/fetch_own.sh  # once per round: own benchmark, held-out fits
bash build/build_all.sh Ver2                 # summaries, data/data.json, karst_report_Ver2.html
```

The flowcharts of `doc/flowcharts` (the charts of `doc/karst_method.tex`) are
embedded as SVG; this needs `pdftocairo` (poppler, `brew install poppler`). A PDF
older than its `.tex` or `flowstyle.tex` stops the build: rebuild the PDFs with
`doc/flowcharts/build.sh` (pdflatex) first, so the page shows the charts as they
are in the method document.

Every version is a new file: the build refuses to overwrite an existing
`karst_report_VerN.html` (`node build/build.js VerN --replace` rebuilds one
that has not been handed out). The sources that built a version, with the flowcharts and logo files it embedded, are kept in
`versions/VerN/`.

## Inputs

All numbers come from the results of one KARST round (`KARST_ROUND`, default
`6ae2a24`), except KARST's own benchmark, which comes from the last round that ran
it (`KARST_OWN_ROUND`, default `e7e32f8`); the page says which. Nothing is refitted.

| Input | Where | Read by |
|---|---|---|
| Paper benchmark, analysis tables and per-fit tables | `benchmark/paper/results_<round>/{analysis,tables}` | `build/extract_data.R` |
| Forecasts against later passages | `validation/sparse_joint/salehi_horizon/results/<round>` (`report/`, `report_all/` with their `rows.Rds`) | `build/horizon_data.R` |
| Posterior searches of each fit | `benchmark/paper/results_<round>/report_extra/restart_counts_<round>.tsv` (made on the HPC by `build/restart_counts_<round>.R` of the paper benchmark) | `build/extract_data.R` |
| KARST's own benchmark, held-out split | `data/own_<own round>/` (copied from the HPC by `build/fetch_own.sh`) | `build/own_benchmark_summary.R`, `build/own_coverage.R`, `build/extract_data.R` |
| GBM data summary | `validation/sparse_joint/README.md` | `build/extract_data.R` |
| Flowcharts of the method (Part 1) | `doc/flowcharts/flow_*.pdf`, built from their `.tex` by `doc/flowcharts/build.sh` | `build/flowcharts.js` (called by `build/build.js`) |
| The ALFA-K paper's simulations (page "The two simulated truths") | `data/paper_sims/{ABM,ABM_varyMisseg}/` (copied from the HPC by `build/fetch_paper_sims.sh`, about 15 MB) | `build/truth_sims.R` |
| Assessment of the rule for clones with fitness ≤ 0 | `doc/notes/nonpositive_fitness/*.rds` (`doc/notes/nonpositive_fitness.md`) | `build/truth_sims.R` |
| KARST logo | `doc/logo/` (`karst_wordmark.svg`, `karst_icon.svg`, `karst_icon_64.png`) | `build/build.js` |

The Salehi selection of the paper's Fig. 2 is rebuilt with the benchmark's own
code (`benchmark/paper/R/labels.R`, `R/select.R`) and checked against the
benchmark's tables; any difference stops the build. A label that is missing in
a table, or a number (`{{fact}}`) that the page uses and the data lack, stops
it too.

## Files

| File | Role |
|---|---|
| `src/index.html` | text of the report; `{{fact}}` placeholders, `<tex>`/`<texd>` formulas |
| `src/app.js` | charts and interactive widgets, drawn from the embedded tables |
| `src/style.css` | layout and colours |
| `build/extract_data.R` | every number and chart table, into `data/data.json` |
| `build/horizon_data.R` | the later-passage test (sourced by `extract_data.R`) |
| `build/truth_sims.R` | the two simulated ground truths compared item by item (sourced by `extract_data.R`) |
| `build/salehi_selection.R` | the paper's Fig. 2 selection (sourced by `extract_data.R`) |
| `build/own_benchmark_summary.R`, `build/own_coverage.R` | summaries of KARST's own benchmark |
| `build/fetch_own.sh` | copies the held-out part of the own benchmark from the HPC |
| `build/fetch_paper_sims.sh` | copies the ALFA-K paper's simulations from the HPC |
| `build/flowcharts.js` | turns the flowcharts into inline SVG for each `<!--FLOWCHART:name:label-->` of `src/index.html` |
| `build/build.js` | assembles the self-contained page; embeds the logo (`<!--LOGO:file:alt-->`, `<!--FAVICON:file-->`) as data URIs |
| `build/build_all.sh` | runs the steps above |
