#!/usr/bin/env bash
# Rebuilds the Comp report Ver7 (KARST against alfak; Ver1-Ver6 sources in versions/) from the freeze and report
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
run code/paper/12_fig1g.R code/paper/20_supp2.R code/paper/21_supp2cde.R code/paper/22_supp345.R code/paper/23_cv_sign_accuracy.R \
    code/paper/30_fig2.R
# 3E: E2, E3, E4 (per-method lines of Fig. 2d), E5, E6, E8 (copies of Ver11's scripts; wording, and E4's lines)
run code/rate/30_b2_noise.R code/rate/40_b3_dispersion.R code/rate/50_b4_salehi_grid.R code/rate/60_b5_fit_vs_forecast.R \
    code/rate/70_b6_cost_and_estimates.R code/rate/90_b8_composition.R
# 3B, 3C and 3D (copies of Ver11's scripts; wording only). Ver6: no Kester (B5, E7 dropped)
run code/own/10_own_default.R code/own/20_multi_timepoint.R code/cost/10_cost_methods.R
# Everything else unchanged from Ver11
run code/00_copy_ver11.R
# Every number shared with Ver11 must be equal (stops the build otherwise)
echo "== code/91_check_ver11_numbers.R"; ${RS} code/91_check_ver11_numbers.R
# Flowcharts (16:9 redraws): rebuild the PDFs only when a .tex is newer
for t in flowcharts/flow_*.tex flowcharts/flowstyle.tex; do
  p="flowcharts/$(basename "${t}" .tex).pdf"
  if [[ "${t}" == *flowstyle.tex ]]; then for q in flowcharts/flow_*.pdf; do [[ "${t}" -nt "${q}" ]] && { bash flowcharts/build.sh; break; }; done
  elif [[ ! -e "${p}" || "${t}" -nt "${p}" ]]; then bash flowcharts/build.sh; break; fi
done
node code/build/build.js "$@"
