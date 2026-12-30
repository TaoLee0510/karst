# How KARST runs: the explainer document

A step-by-step explanation of how KARST fits a landscape, in the order in which
it runs, with the statistics behind each step and the numbers KARST produces on
one real dataset (Salehi SA609, passages X4–X7).

| File | What it is |
|---|---|
| `karst_analysis_explained_Ver1.md`, `.html` | the bilingual version (Chinese and English) |
| `../../karst_analysis_explained.md`, `.html` | the English version (in `doc/`) |
| `src/*.src.md` | the single source of both versions (see `code/build/build.js` for its conventions) |
| `code/00_fit_two.R` … `05_figures.R` | the example fits, the Laplace profile, the small exact example, the numbers and the figure |
| `code/build/` | the build: fills the numbers into the source and writes the md and HTML files |
| `results/` | the fits, `numbers.json` (every number the text cites) and the tables behind them |
| `figures/` | the profile figure (SVG, PDF, PNG) and the flowcharts as SVG |
| `flowcharts/` | copies of `../Comp/flowcharts` with this document's notation; `build.sh` builds the PDFs |

The HTML files are single files: the figures, the formulas (KaTeX) and their
fonts are embedded.

## Rebuilding

With karst installed in a library `LIB` from the commit the document describes:

```sh
Rscript code/00_fit_two.R LIB results
for m in anchored pairwise state_space; do Rscript code/01_fit_series.R LIB $m results; done
Rscript code/02_laplace_profile.R LIB results
Rscript code/03_toy_sigma.R results
Rscript code/04_numbers.R LIB results COMMIT
Rscript code/05_figures.R results figures
node code/build/build.js
```

The build needs `pandoc`, `pdftocairo` (poppler) and the KaTeX copy in
`doc/report/vendor`. It stops on a missing number or figure, on Chinese in the
English version, and on any external reference in the HTML.
