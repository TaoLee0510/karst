#!/usr/bin/env bash
# benchmark_rc driver of the review round (round review_2026_12's code, run in
# the workspace Results/review: ROUND_HOME, Code/env/setup_workspaces.sh). Every
# job goes through Results/review/hpc/submit.sh (add-hours monitor, round
# registry) and Code/review/env/round_env.sh (seeded container calls, KARST
# 50e5889, alfak-dev f93b2d2 in the image, alfak-main 4ad82b0 with ALFAK=main).
# Steps are added part by part; each is started by hand once what it reads exists.
#
#   WP3 Curtis pilot (independent of the other parts):
#     bash Code/review/brc_review.sh wp3_tasks          task tables (30_pilot_tasks.R; one job)
#     bash Code/review/brc_review.sh wp3_fits           the fits: one array per method (KARST, alfak-dev, alfak-main)
#     bash Code/review/brc_review.sh wp3_forecast DEP   sister transfers (32_pilot_forecast.R), after DEP (fit arrays, or none);
#                                                       always ALFAK=dev; ONLY="alfak_main" reruns one method
#     bash Code/review/brc_review.sh wp3_collect DEP    summaries (33_pilot_collect.R), after DEP (forecast arrays)
#   Simulation sets U0-U4 (sim/; independent of A1):
#     bash Code/review/brc_review.sh sim_design         design tables U0-U4 (sim/design/10_design.R; one job)
#     bash Code/review/brc_review.sh sim_trajectories TABLE NAME [MEM]
#                                                       true trajectories (sim/20_trajectory.R), one array task
#                                                       per row of TABLE (column trajectory_id)
#     bash Code/review/brc_review.sh sim_datasets TABLE NAME [MEM] [DEP]
#                                                       datasets of each trajectory (sim/30_datasets.R; needs
#                                                       Results/rc/part4_rate_choice/fig2d_truth/salehi_cells.tsv)
#     bash Code/review/brc_review.sh sim_fit_tasks [DEP]  WP4 fit tables (lib/make_fit_tasks.R) after DEP (datasets)
#     bash Code/review/brc_review.sh sim_fits           the WP4 fit arrays, one per method x tier (8/16/64/128G)
#     bash Code/review/brc_review.sh sim_rows METHOD TIER MEM IDS   rerun listed tasks of one table (FINAL=1 at the top tier, 1000G)
#   WP5 low rates (x0.5 = 2.5e-5, x0.25 = 1.25e-5; refits, independent of A1's and B1's fits):
#     bash Code/review/brc_review.sh wp5_l1_tasks       L1 Salehi task tables (40_salehi_low_tasks.R)
#     bash Code/review/brc_review.sh wp5_l1_fits        L1 fits: KARST and alfak-dev, x1_2 and x1_4 (41_salehi_low_task.R)
#     bash Code/review/brc_review.sh regen_alfak NAME LIST_FILE CHUNK MEM   seed records of the alfak-format outputs
#                                                                   of the listed fit folders (karst 1.1.4-rc2)
#     bash Code/review/brc_review.sh wp5_l1_regen CHUNK MEM   seed records of the L1 fits (46_salehi_low_regen.R)
#     bash Code/review/brc_review.sh wp5_l1_retry LABEL METHOD MEM IDS   rerun out-of-memory tasks (FINAL=1 at the top tier, 1000G)
#     bash Code/review/brc_review.sh wp5_l1_score LABEL [DEP]   L1 score + noise arrays, then the label's collect
#     bash Code/review/brc_review.sh wp5_l1_collect LABEL [DEP]   the label's collect alone (reference visible)
#     bash Code/review/brc_review.sh wp5_l1_compare DEP  L1 sensitivity comparison (42_salehi_low_collect.R)
#     bash Code/review/brc_review.sh wp5_l2_tasks       L2 own benchmark task tables (30_own_low_tasks.R)
#     bash Code/review/brc_review.sh wp5_l2_fits        L2 fits: KARST (7,000) and alfak-dev minobs 10 (4,000) per rate
#     bash Code/review/brc_review.sh wp5_l2_collect [DEP]   L2 records and landscape summary (32_own_low_collect.R)
# Run on the RED login node from benchmark_rc.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RH="${B}/Results/review"
[[ -d "${RH}/hpc" && -d "${RH}/.rc_view" ]] || { echo "workspace missing: run Code/env/setup_workspaces.sh" >&2; exit 2; }
SUB="${RH}/hpc/submit.sh"
alfak_of() { [[ "$1" == alfak_main ]] && echo main || echo dev; }
# Memory tiers of out-of-memory reruns (Tao, DECISIONS.md 2026-12-04 12:15): up to 128G as before, then
# 256G, 512G and the top tier 1000G, the largest whole size a node holds (RealMemory 1,030,000 MB; 1T =
# 1,048,576 MB fits no node). FINAL=1 (RC_FINAL_MEMORY=1: an out-of-memory error is recorded as a failed fit)
# only at the top tier; a task that runs out of memory below it is rerun at the next tier
TOP_MEMORY=1000G
final_guard() {  # MEM
  [[ ( "${FINAL:-0}" != 1 && "${RC_FINAL_MEMORY:-0}" != 1 ) || "$1" == "${TOP_MEMORY}" ]] \
    || { echo "FINAL=1 / RC_FINAL_MEMORY=1 only at the top memory tier ${TOP_MEMORY} (got $1)" >&2; exit 2; }
}
jid() { awk '{for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]+$/) {print $i; exit}}'; }  # first job id of a submit line
METHODS="karst alfak_dev alfak_main"

case "${1:?}" in
  wp3_tasks)
    NO_MONITOR=1 MEM=8G TIME=01:00:00 bash "${SUB}" wp3_tasks wp3_curtis/30_pilot_tasks.R ;;
  wp3_fits)
    for m in ${METHODS}; do
      t="${RH}/tasks/curtis_pilot/fit_${m}.tsv"
      [[ -s "${t}" ]] || { echo "missing ${t}: run wp3_tasks first" >&2; exit 2; }
      ALFAK=$(alfak_of "${m}") MEM=16G TIME=12:00:00 bash "${SUB}" "wp3_fit_${m}" wp3_curtis/31_pilot_fit.R "${t}"
    done ;;
  wp3_forecast)
    # every fit method is forecast with alfak-dev's predict_evo (32_pilot_forecast.R
    # requires ALFAK=dev); the method only picks the landscape. DEP "none" when the
    # fits are done; ONLY="m ..." limits the methods (a rerun)
    dep="${2:?fit array ids, colon separated, or none}"; [[ "${dep}" != none ]] || dep=""
    for m in ${ONLY:-${METHODS}}; do
      ALFAK=dev DEPEND="${dep}" DEPEND_TYPE=afterok MEM=16G TIME=12:00:00 \
        bash "${SUB}" "wp3_forecast_${m}" wp3_curtis/32_pilot_forecast.R "${RH}/tasks/curtis_pilot/fit_${m}.tsv"
    done ;;
  wp3_collect)
    DEPEND="${2:?forecast array ids, colon separated}" DEPEND_TYPE=afterok MEM=16G TIME=04:00:00 \
      bash "${SUB}" wp3_collect wp3_curtis/33_pilot_collect.R ;;
  sim_design)
    [[ ! -s "${RH}/data/sim/design/trajectories.tsv" ]] || { echo "the review design exists" >&2; exit 2; }
    NO_MONITOR=1 MEM=8G TIME=02:00:00 bash "${SUB}" sim_design sim/design/10_design.R ;;
  sim_trajectories)
    t="${2:?task table with a trajectory_id column}"; n="${3:?job name}"
    [[ -s "${t}" && "$(head -1 "${t}")" == trajectory_id ]] || { echo "${t}: needs one column trajectory_id" >&2; exit 2; }
    MEM="${4:-16G}" TIME=12:00:00 bash "${SUB}" "sim_${n}" sim/20_trajectory.R "${t}" ;;
  sim_datasets)   # TABLE NAME [MEM] [DEP]: the datasets of each trajectory (sim/30_datasets.R), one array task per row
                  # of TABLE (column trajectory_id), after DEP (the trajectory array and C1's salehi_cells.tsv job)
    t="${2:?task table with a trajectory_id column}"; n="${3:?job name}"
    [[ -s "${t}" && "$(head -1 "${t}")" == trajectory_id ]] || { echo "${t}: needs one column trajectory_id" >&2; exit 2; }
    DEPEND="${5:-}" DEPEND_TYPE=afterok MEM="${4:-8G}" TIME=12:00:00 bash "${SUB}" "simdata_${n}" sim/30_datasets.R "${t}" ;;
  sim_fit_tasks)   # [DEP]: the WP4 fit tables (lib/make_fit_tasks.R) into tasks/sim_fits, after DEP (the datasets array)
    DEPEND="${2:-}" DEPEND_TYPE=afterok NO_MONITOR=1 MEM=8G TIME=02:00:00 RV_ARGS="tasks/sim_fits" \
      bash "${SUB}" sim_fit_tasks lib/make_fit_tasks.R ;;
  sim_fits)   # every table tasks/sim_fits/fit_<method>__<tier>.tsv (lib/fit_task.R); memory by tier (make_fit_tasks.R)
    d="${RH}/tasks/sim_fits"; ls "${d}"/fit_*__*.tsv >/dev/null 2>&1 || { echo "run sim_fit_tasks first" >&2; exit 2; }
    for t in "${d}"/fit_*__*.tsv; do
      b=$(basename "${t}" .tsv); m=${b#fit_}; m=${m%__*}; tier=${b##*__}
      case "${tier}" in small) mem=8G ;; mid) mem=16G ;; big) mem=64G ;; huge) mem=128G ;; *) echo "unknown tier ${tier}" >&2; exit 2 ;; esac
      ALFAK=$(alfak_of "${m}") MEM="${mem}" TIME=12:00:00 bash "${SUB}" "simfit_${m}_${tier}" lib/fit_task.R "${t}"
    done ;;
  sim_rows)   # METHOD TIER MEM IDS: rerun the listed array ids (0-based rows) of tasks/sim_fits/fit_METHOD__TIER.tsv
              # (out of memory, node faults) at MEM. Same table, so the same task keys; FINAL=1 at the top tier
              # (1000G) records an out-of-memory error as a failed fit (DECISIONS.md 2026-12-04 10:46, 12:15)
    t="${RH}/tasks/sim_fits/fit_${2:?method}__${3:?tier}.tsv"; [[ -s "${t}" ]] || { echo "missing ${t}" >&2; exit 2; }
    final_guard "${4:?memory}"
    RC_FINAL_MEMORY="${FINAL:-0}" ROUND_PASS_ENV="RC_FINAL_MEMORY" ARRAY="${5:?array ids}" ALFAK=$(alfak_of "$2") \
      MEM="${4:?memory}" TIME=12:00:00 bash "${SUB}" "simfit_rows_${2}_${3}" lib/fit_task.R "${t}" ;;
  regen_alfak)   # NAME LIST_FILE CHUNK MEM: seed records of the alfak-format outputs of the fit folders listed in
                 # LIST_FILE (one per line; lib/regen_alfak_task.R with karst 1.1.4-rc2 db9893c: KARST outputs
                 # regenerated from karst_fit.Rds and compared, karst_rng.Rds added; alfak_rng.Rds for ALFA-K;
                 # DECISIONS.md 2026-12-04 12:52). CHUNK folders per task; rows to Results/review/regen_alfak/NAME/.
                 # Folders under Results/expansion are bound writable (ROUND_BIND_RW)
    name="${2:?name}"; list=$(realpath -e "${3:?list file}") || exit 2; chunk="${4:?folders per task}"
    [[ "${list}" == "${RH}/"* ]] || { echo "the list must lie under ${RH} (visible in the image)" >&2; exit 2; }
    o="${RH}/regen_alfak/${name}"; mkdir -p "${o}"
    n=$(grep -c . "${list}")
    t="${RH}/tasks/regen_alfak/${name}.tsv"; mkdir -p "$(dirname "${t}")"
    { printf 'list\tout\tfrom\tto\n'
      for ((s = 1; s <= n; s += chunk)); do printf '%s\t%s\t%d\t%d\n' "${list}" "${o}" "${s}" "$((s + chunk - 1))"; done; } > "${t}"
    bind=""; ! grep -q "/Results/expansion/" "${list}" || bind="$(realpath "${B}/Results/expansion")"
    ROUND_BIND_RW="${bind}" REGEN_KARST_LIB="${B}/Code/env/lib/karst_db9893c" ROUND_PASS_ENV="REGEN_KARST_LIB" \
      MEM="${5:?memory}" TIME=08:00:00 bash "${SUB}" "regen_alfak_${name}" lib/regen_alfak_task.R "${t}" ;;
  wp5_l1_regen)  # CHUNK MEM: seed records of the WP5 L1 fits (paper fits at 1/2 and 1/4 of the rate under
                 # work/salehi_rate_grid, out of the rc image's sight): wp5_rate/46_salehi_low_regen.R runs the paper
                 # benchmark's scripts/regen_alfak.R in this image; CHUNK task rows per array task; rows to
                 # Results/review/regen_alfak/wp5_l1_<label>/
    chunk="${2:?task rows per array task}"
    t="${RH}/tasks/regen_alfak/wp5_l1.tsv"; mkdir -p "$(dirname "${t}")"
    { printf 'label\tchunk_index\tchunk\n'
      for label in x1_2 x1_4; do
        f="${RH}/tasks/salehi_rate_low/${label}/tasks_salehi.tsv"; [[ -s "${f}" ]] || { echo "missing ${f}" >&2; exit 2; }
        n=$(( ( $(wc -l < "${f}") - 1 + chunk - 1 ) / chunk ))
        for ((i = 1; i <= n; i++)); do printf '%s\t%d\t%d\n' "${label}" "${i}" "${chunk}"; done
      done; } > "${t}.tmp$$" && mv "${t}.tmp$$" "${t}"
    REGEN_KARST_LIB="${B}/Code/env/lib/karst_db9893c" ROUND_PASS_ENV="REGEN_KARST_LIB" \
      MEM="${3:?memory}" TIME=08:00:00 bash "${SUB}" regen_alfak_wp5_l1 wp5_rate/46_salehi_low_regen.R "${t}" ;;
  wp5_l1_tasks) NO_MONITOR=1 MEM=8G TIME=01:00:00 bash "${SUB}" wp5_l1_tasks wp5_rate/40_salehi_low_tasks.R ;;
  wp5_l1_fits)
    for label in x1_2 x1_4; do for m in karst alfak; do
      t="${RH}/tasks/salehi_rate_low/${label}/fit_${m}.tsv"
      [[ -s "${t}" ]] || { echo "missing ${t}: run wp5_l1_tasks first" >&2; exit 2; }
      ALFAK=dev MEM=16G TIME=12:00:00 bash "${SUB}" "l1_fit_${m}_${label}" wp5_rate/41_salehi_low_task.R "${t}"
    done; done ;;
  wp5_l1_retry)
    # rerun listed array tasks of an L1 fit table at more memory; FINAL=1 at the
    # top tier (1000G) records an out-of-memory error as a failed fit
    label="${2:?x1_2 | x1_4}"; m="${3:?karst | alfak}"; mem="${4:?memory}"; ids="${5:?array task ids}"; final_guard "${mem}"
    t="${RH}/tasks/salehi_rate_low/${label}/fit_${m}.tsv"
    [[ -s "${t}" ]] || { echo "missing ${t}" >&2; exit 2; }
    RC_FINAL_MEMORY="${FINAL:-0}" ROUND_PASS_ENV="RC_FINAL_MEMORY" ARRAY="${ids}" ALFAK=dev MEM="${mem}" TIME=12:00:00 \
      bash "${SUB}" "l1_retry_${m}_${label}" wp5_rate/41_salehi_low_task.R "${t}" ;;
  wp5_l2_retry)   # TABLE_NAME MEM IDS (0-based array ids): rerun rows of an L2 table (e.g. karst_x1_2)
    t="${RH}/tasks/own_rate_low/${2:?table name}.tsv"; [[ -s "${t}" ]] || { echo "missing ${t}" >&2; exit 2; }
    final_guard "${3:?memory}"
    RC_FINAL_MEMORY="${FINAL:-0}" ROUND_PASS_ENV="RC_FINAL_MEMORY" ARRAY="${4:?array ids}" ALFAK=dev MEM="${3:?memory}" TIME=12:00:00 \
      bash "${SUB}" "l2_retry_${2}" wp5_rate/31_own_low_task.R "${t}" ;;
  wp5_l1_score)   # LABEL [DEP]: L1's score (score.tsv, 277) and noise (noise.tsv, 28) arrays of one label after DEP
                  # (its fit arrays), then its collect (check_ksets, collect, analyse, fig2d_noise analyse, copied to
                  # scores/wp5/salehi_rate_grid/LABEL; one job after both); memory as the A2 rate grid's steps
    label="${2:?x1_2 | x1_4}"; d="${RH}/tasks/salehi_rate_low/${label}"
    js=$(DEPEND="${3:-}" DEPEND_TYPE=afterok ALFAK=dev MEM=8G TIME=06:00:00 \
      bash "${SUB}" "l1_score_${label}" wp5_rate/41_salehi_low_task.R "${d}/score.tsv" | awk '{print $2}')
    jn=$(DEPEND="${3:-}" DEPEND_TYPE=afterok ALFAK=dev MEM=8G TIME=06:00:00 \
      bash "${SUB}" "l1_noise_${label}" wp5_rate/41_salehi_low_task.R "${d}/noise.tsv" | awk '{print $2}')
    jc=$(DEPEND="${js}:${jn}" DEPEND_TYPE=afterok RC_ALLOW_REFERENCE=1 ALFAK=dev CPUS=4 MEM=48G TIME=08:00:00 \
      RV_ARGS="collect ${label} 0" bash "${SUB}" "l1_collect_${label}" wp5_rate/41_salehi_low_task.R | awk '{print $2}')
    echo "l1 ${label}: score ${js} noise ${jn} collect ${jc}" ;;
  wp5_l1_collect)   # LABEL [DEP]: the label's collect alone. collect_salehi.R adds the published Salehi fits as the
                    # labelled reference rows (alfak_paper), so the reference data must be visible
                    # (RC_ALLOW_REFERENCE=1; DECISIONS.md 2026-12-04 10:45: the masked collects failed in rbind)
    label="${2:?x1_2 | x1_4}"
    DEPEND="${3:-}" DEPEND_TYPE=afterok RC_ALLOW_REFERENCE=1 ALFAK=dev CPUS=4 MEM=48G TIME=08:00:00 \
      RV_ARGS="collect ${label} 0" bash "${SUB}" "l1_collect_${label}" wp5_rate/41_salehi_low_task.R ;;
  wp5_l1_compare)   # DEP: 42_salehi_low_collect.R (the frozen sensitivity comparison) after both labels' collects
    DEPEND="${2:?collect jobs}" DEPEND_TYPE=afterok NO_MONITOR=1 MEM=16G TIME=02:00:00 \
      bash "${SUB}" l1_compare wp5_rate/42_salehi_low_collect.R ;;
  wp5_l2_collect)   # [DEP]: 32_own_low_collect.R (every one of the 22,000 L2 records, then the landscape summary)
    DEPEND="${2:-}" DEPEND_TYPE=afterok NO_MONITOR=1 MEM=16G TIME=02:00:00 bash "${SUB}" l2_collect wp5_rate/32_own_low_collect.R ;;
  wp5_l2_tasks) NO_MONITOR=1 MEM=8G TIME=01:00:00 bash "${SUB}" wp5_l2_tasks wp5_rate/30_own_low_tasks.R ;;
  wp5_l2_fits)
    for m in karst alfak_dev; do for d in 2 4; do
      t="${RH}/tasks/own_rate_low/${m}_x1_${d}.tsv"
      [[ -s "${t}" ]] || { echo "missing ${t}: run wp5_l2_tasks first" >&2; exit 2; }
      ALFAK=dev MEM=16G TIME=12:00:00 bash "${SUB}" "l2_fit_${m}_x1_${d}" wp5_rate/31_own_low_task.R "${t}"
    done; done ;;
  *) echo "unknown step $1" >&2; exit 2 ;;
esac
