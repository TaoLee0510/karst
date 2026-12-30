#!/usr/bin/env bash
# WP2 (reconciled real-data summary): the steps in order, on the HPC, from the
# round's folder (ROUND_HOME). tables/wp2/DESIGN.md defines every target and
# gives the tasks, memory, time and CPU-hours of each array.
#
#   bash wp2_realdata/run_all.sh STAGE [METHOD]
#
#   tables     step 10 (trajectories, descendants, coverage check) and step 11
#              (task table of the alfak-main fits); a single short job
#   fits       the alfak-main array (step 12, ALFAK=main)            [array]
#   registry   steps 13, 14 and 16 (fits, supports, forecast task tables and
#              pilot rows); a single job, after every alfak-main fit has ended
#   forecasts  the forecast-and-score array (step 15, ALFAK=dev) for the
#              named method                                           [array]
#   analyse    steps 20, 30, 40 (collect, evidence matrix, figures); a single job
#
# Arrays are submitted only with CONFIRMED=1, after the user has approved
# them (PLAN.md, section 4). Memory and time below are from the timing test
# (step 90; DESIGN.md); change them there first.
set -euo pipefail
export ROUND_HOME="${ROUND_HOME:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
cd "${ROUND_HOME}"
stage=${1:?stage: tables | fits | registry | forecasts | analyse}
T=tasks/wp2
need_confirm() { [[ "${CONFIRMED:-0}" == 1 ]] || { echo "arrays need CONFIRMED=1 (approved by the user)" >&2; exit 1; }; }
single() {  # name script [args]
  local name=$1 script=$2; shift 2
  NO_MONITOR=1 MEM="${MEM:-8G}" TIME="${TIME:-01:00:00}" RV_ARGS="$*" bash hpc/submit.sh "${name}" "${script}"
}
chain() {  # one job running several scripts in order
  local name=$1; shift
  mkdir -p work
  printf '%s\n' "$@" > "work/wp2_${name}.steps"
  single "${name}" wp2_realdata/run_steps.R "work/wp2_${name}.steps"
}
case "${stage}" in
  tables)   MEM=4G TIME=00:30:00 chain tables wp2_realdata/10_inputs.R wp2_realdata/11_fit_tasks.R ;;
  fits)     need_confirm
            ALFAK=main MEM="${FIT_MEM:-4G}" TIME=12:00:00 \
              bash hpc/submit.sh wp2_fit_alfak_main wp2_realdata/12_fit_task.R "${T}/alfak_main_ends.tsv" ;;
  registry) MEM=8G TIME=01:00:00 chain registry wp2_realdata/13_registry.R wp2_realdata/14_forecast_tasks.R wp2_realdata/16_forecast_pilots.R ;;
  forecasts) need_confirm
            m=${2:?forecast method required}
            case "${m}" in
              karst|karst_pairwise|karst_state_space|alfak_dev|alfak_main) ;;
              *) echo "unknown method ${m}" >&2; exit 2 ;;
            esac
            f="${T}/forecast_${m}.tsv"
            [[ -f "${f}" && $(wc -l < "${f}") -gt 1 ]] || { echo "no tasks in ${f}" >&2; exit 2; }
            ALFAK=dev MEM="${FC_MEM:-8G}" TIME=12:00:00 bash hpc/submit.sh "wp2_fc_${m}" wp2_realdata/15_forecast_score.R "${f}" ;;
  analyse)  MEM=16G TIME=04:00:00 chain analyse wp2_realdata/20_collect.R wp2_realdata/30_evidence.R wp2_realdata/40_figures.R ;;
  *) echo "unknown stage ${stage}" >&2; exit 2 ;;
esac
