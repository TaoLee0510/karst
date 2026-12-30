#!/usr/bin/env bash
# Rebuilds the Comp report Ver2 (KARST against alfak; Ver1 sources in versions/Ver1) from the freeze and report
# Ver11. Run from anywhere:
#   bash code/run_all.sh            (all scripts, then the page; refuses to overwrite a built page)
#   bash code/run_all.sh --replace  (rebuild an undelivered page)
# Order: the Comp analysis scripts, then the copy of the unchanged Ver11 files
# (it skips what the scripts made), then the flowcharts if their PDFs are older
# than the .tex, then the page.
set -euo pipefail
cd "$(dirname "$0")/.."
export COMP_ROOT="$PWD"
RS="Rscript --vanilla"
run() { for s in "$@"; do echo "== ${s}"; ${RS} "${s}" 2>&1 | grep -v -E "annotation\\\$theme is not a valid theme|Please use .theme\\(\\). to construct|^Warning messages?:$|position_jitterdodge|^$" || true; done; }
# Part 1: the patient data
run code/part1/10_patient_data.R
# 3.0: sampling figures, then the overview (reads the sampling tables)
run code/data/01_sampling.R code/data/02_overview.R code/data/03_simulator_timeline.R code/data/04_truthsims_compare.R
# 3A: the paper's tests (copies of Ver11's scripts with the changes of this report)
run code/paper/12_fig1g.R code/paper/20_supp2.R code/paper/21_supp2cde.R code/paper/22_supp345.R code/paper/30_fig2.R
# 3B: B4 with the per-method lines of Fig. 2d
run code/rate/50_b4_salehi_grid.R
# Everything else unchanged from Ver11
run code/00_copy_ver11.R
# Flowcharts (16:9 redraws): rebuild the PDFs only when a .tex is newer
for t in flowcharts/flow_*.tex flowcharts/flowstyle.tex; do
  p="flowcharts/$(basename "${t}" .tex).pdf"
  if [[ "${t}" == *flowstyle.tex ]]; then for q in flowcharts/flow_*.pdf; do [[ "${t}" -nt "${q}" ]] && { bash flowcharts/build.sh; break; }; done
  elif [[ ! -e "${p}" || "${t}" -nt "${p}" ]]; then bash flowcharts/build.sh; break; fi
done
node code/build/build.js "$@"
