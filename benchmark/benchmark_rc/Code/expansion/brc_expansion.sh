#!/usr/bin/env bash
# benchmark_rc driver of part E, the expansion (PLAN_E.md). Every job goes
# through the review round's submitter, Results/review/hpc/submit.sh (add-hours
# monitor, round registry logs/jobs.tsv, qos xxlarge at most 12 h) and
# Code/review/env/round_env.sh (seeded container calls: task key = script path
# relative to Results/review + arguments; KARST 50e5889, alfak-dev f93b2d2 in
# the image, alfak-main 4ad82b0 with ALFAK=main; rvsim build). Scripts are
# reached as Results/review/expansion -> Code/expansion.
#   Writable inside the container: Results/review (the review round's own
#   workspace) and Results/expansion (ROUND_BIND_RW), where everything of E
#   goes (design tables in Results/expansion/design).
# Steps are added part by part; each is started by hand once what it reads
# exists, and stops at the plan's stop-and-ask points (a failed gate).
#
#   E1 reference strengths and checks:
#     bash Code/expansion/brc_expansion.sh e1_targets     family_targets_4w.tsv (families/targets.R; one job)
#     bash Code/expansion/brc_expansion.sh e1_checks      gate G3 of the new families + regression of the old ones
#                                                         (sim/checks/g3_expansion.R with the rvsim build; one job)
#     bash Code/expansion/brc_expansion.sh e1_rvsim_compare   old (rvsim_pre_e1) vs rebuilt rvsim on the review
#                                                         round's families, same compiler flags (three jobs)
#   E3 design:
#     bash Code/expansion/brc_expansion.sh e3_design [--force]      design tables (design/10_conditions.R; one job)
#     bash Code/expansion/brc_expansion.sh e3_landscapes [--force]  landscape objects (design/20_landscapes.R; after
#                                                         e1_targets and e3_design; one job)
#     bash Code/expansion/brc_expansion.sh e3_status      counts of the written tables (login node)
#   E2 qualification (truth only, exploration replicates):
#     bash Code/expansion/brc_expansion.sh e2_metrics     landscape metrics per condition (qualify/10_landscape_metrics.R;
#                                                         one array task per condition, 49 tasks)
#     bash Code/expansion/brc_expansion.sh e2_summary DEP qualification table and verdict (qualify/11_summary.R),
#                                                         after DEP (the e2_metrics array); a FAIL stops E
#     bash Code/expansion/brc_expansion.sh e2b_informative  informative labels from the exploration populations (qualify/20_informative.R)
#   E4 random-stream gate and populations (after the review round's U0 truth exists):
#     bash Code/expansion/brc_expansion.sh e4_gate_tasks  the 24 stratified U0 trajectories (populations/30_stream_gate.R tasks)
#     bash Code/expansion/brc_expansion.sh e4_gate        replicas with the expansion record days (20_population.R --gate)
#     bash Code/expansion/brc_expansion.sh e4_gate_compare DEP   compare with the stored truth, after DEP (a FAIL stops E)
#     bash Code/expansion/brc_expansion.sh e4_populations [SPLIT] [MEM]  the expansion populations (explore; 4G)
#     bash Code/expansion/brc_expansion.sh e4_replay_tasks        post-run replay pick (>= 2%, by family x generator; 40_replay.R)
#     bash Code/expansion/brc_expansion.sh e4_replay [MEM]        the replicas (20_population.R --replay, 4G)
#     bash Code/expansion/brc_expansion.sh e4_replay_compare DEP  replicas against production, after DEP (a FAIL stops E)
#   E5-E8 (staged, D3: pilot, then stage1 = rolling design on G x 4 strengths + N, then full):
#     bash Code/expansion/brc_expansion.sh e5_design      schedules and forecast-design table (one job)
#     bash Code/expansion/brc_expansion.sh e6_tasks STAGE task tables of a stage (fits/10_make_tasks.R; one job)
#     bash Code/expansion/brc_expansion.sh e5_observations STAGE   drawn counts of the stage's populations
#     bash Code/expansion/brc_expansion.sh e6_fits STAGE [MEM_KARST] [MEM_ALFAK]   one fit per task:
#                                                         KARST, alfak-dev and alfak-main (ALFAK=main) arrays
#     bash Code/expansion/brc_expansion.sh e6_retry STAGE MEM     fits without run.Rds again at MEM
#                                                         (FINAL=1 at the top tier 1000G only: out of memory
#                                                         recorded as a failed fit)
#     bash Code/expansion/brc_expansion.sh e6_rows STAGE GEN MEM IDS   listed array ids of one fit table again
#                                                         (while the stage still runs; FINAL=1 as e6_retry)
#     bash Code/expansion/brc_expansion.sh e7_forecasts STAGE [MEM]  forecasts and scores, one task per population
#                                                         and start visit; refuses while a fit of the stage is missing
# Run on the RED login node from benchmark_rc.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RH="${B}/Results/review"
EX="${B}/Results/expansion"
[[ -d "${RH}/hpc" && -d "${RH}/.rc_view" && -L "${RH}/expansion" ]] \
  || { echo "workspace missing: run Code/env/setup_workspaces.sh" >&2; exit 2; }
mkdir -p "${EX}"
SUB="${RH}/hpc/submit.sh"
export ROUND_BIND_RW="${EX}"
# Memory tiers of out-of-memory reruns (Tao, DECISIONS.md 2026-12-04 12:15): up to 128G as before, then
# 256G, 512G and the top tier 1000G, the largest whole size a node holds (RealMemory 1,030,000 MB; 1T =
# 1,048,576 MB fits no node). FINAL=1 (RC_FINAL_MEMORY=1: an out-of-memory error is recorded as a failed fit)
# only at the top tier; a task that runs out of memory below it is rerun at the next tier
TOP_MEMORY=1000G
final_guard() {  # MEM
  [[ ( "${FINAL:-0}" != 1 && "${RC_FINAL_MEMORY:-0}" != 1 ) || "$1" == "${TOP_MEMORY}" ]] \
    || { echo "FINAL=1 / RC_FINAL_MEMORY=1 only at the top memory tier ${TOP_MEMORY} (got $1)" >&2; exit 2; }
}
DESIGN="${EX}/design"

case "${1:?}" in
  e1_targets)
    [[ ! -s "${EX}/families/family_targets_4w.tsv" ]] || { echo "exists: ${EX}/families/family_targets_4w.tsv" >&2; exit 2; }
    NO_MONITOR=1 MEM=4G TIME=01:00:00 bash "${SUB}" ex_e1_targets expansion/families/targets.R ;;
  e1_checks)
    RV_ARGS="${EX}/families/checks_red" NO_MONITOR=1 MEM=8G TIME=02:00:00 bash "${SUB}" ex_e1_checks sim/checks/g3_expansion.R ;;
  e1_rvsim_compare)
    o="${EX}/families/checks_red"; mkdir -p "${o}"
    L="${B}/Code/env/lib"
    j1=$(RV_ARGS="run ${L}/rvsim_pre_e1 ${o}/rvsim_old.rds" NO_MONITOR=1 MEM=8G TIME=01:00:00 \
      bash "${SUB}" ex_e1_rvsim_old expansion/families/check_rvsim_old_new.R | awk '{print $2}')
    j2=$(RV_ARGS="run ${L}/rvsim ${o}/rvsim_new.rds" NO_MONITOR=1 MEM=8G TIME=01:00:00 \
      bash "${SUB}" ex_e1_rvsim_new expansion/families/check_rvsim_old_new.R | awk '{print $2}')
    RV_ARGS="compare ${o}/rvsim_old.rds ${o}/rvsim_new.rds ${o}/rvsim_old_new.tsv" DEPEND="${j1}:${j2}" DEPEND_TYPE=afterok \
      NO_MONITOR=1 MEM=4G TIME=00:30:00 bash "${SUB}" ex_e1_rvsim_compare expansion/families/check_rvsim_old_new.R ;;
  e4_gate_tasks)
    [[ -s "${RH}/data/sim/design/trajectories.tsv" ]] || { echo "the review round's design is missing" >&2; exit 2; }
    NO_MONITOR=1 MEM=4G TIME=00:30:00 RV_ARGS=tasks bash "${SUB}" ex_e4_gate_tasks expansion/populations/30_stream_gate.R ;;
  e4_gate)
    t="${EX}/populations/gate/tasks.tsv"
    [[ -s "${t}" ]] || { echo "run e4_gate_tasks first" >&2; exit 2; }
    g="${EX}/tasks/e4_gate.tsv"; mkdir -p "${EX}/tasks"
    { echo -e "flag\ttrajectory_id"; tail -n +2 "${t}" | sed 's/^/--gate\t/'; } > "${g}"
    MEM=16G TIME=12:00:00 bash "${SUB}" ex_e4_gate expansion/populations/20_population.R "${g}" ;;
  e4_gate_compare)
    DEPEND="${2:?gate array id}" DEPEND_TYPE=afterok NO_MONITOR=1 MEM=8G TIME=02:00:00 RV_ARGS=compare \
      bash "${SUB}" ex_e4_gate_compare expansion/populations/30_stream_gate.R ;;
  e4_replay_tasks)   # post-run replay: >= 2% of the exploration populations, stratified by family x generator
    NO_MONITOR=1 MEM=4G TIME=00:30:00 RV_ARGS=tasks bash "${SUB}" ex_e4_replay_tasks expansion/populations/40_replay.R ;;
  e4_replay)
    t="${EX}/populations/replay/tasks.tsv"
    [[ -s "${t}" ]] || { echo "run e4_replay_tasks first" >&2; exit 2; }
    g="${EX}/tasks/e4_replay.tsv"; mkdir -p "${EX}/tasks"
    { echo -e "flag\ttrajectory_id"; tail -n +2 "${t}" | sed 's/^/--replay\t/'; } > "${g}"
    MEM="${2:-4G}" TIME=12:00:00 bash "${SUB}" ex_e4_replay expansion/populations/20_population.R "${g}" ;;
  e4_replay_compare)
    DEPEND="${2:?replay array id}" DEPEND_TYPE=afterok NO_MONITOR=1 MEM=8G TIME=02:00:00 RV_ARGS=compare \
      bash "${SUB}" ex_e4_replay_compare expansion/populations/40_replay.R ;;
  e4_populations)
    split="${2:-explore}"
    [[ "${split}" == explore ]] || { echo "only the exploration split before the freeze (PLAN_E.md E11)" >&2; exit 2; }
    grep -qx PASS <(head -1 "${EX}/populations/gate/verdict.txt" 2>/dev/null) \
      || { echo "the random-stream gate has not passed" >&2; exit 2; }
    p="${EX}/tasks/e4_populations_${split}.tsv"; mkdir -p "${EX}/tasks"
    awk -F'\t' -v s="${split}" 'NR == 1 {for (i = 1; i <= NF; i++) h[$i] = i; print "trajectory_id"; next}
      $h["split"] == s {print $h["trajectory_id"]}' "${DESIGN}/trajectories.tsv" > "${p}"
    MEM="${3:-4G}" TIME=12:00:00 bash "${SUB}" "ex_e4_pop_${split}" expansion/populations/20_population.R "${p}" ;;
  e5_design)
    [[ -s "${DESIGN}/record_days.txt" ]] || { echo "run e3_design first" >&2; exit 2; }
    NO_MONITOR=1 MEM=4G TIME=01:00:00 bash "${SUB}" ex_e5_design expansion/schedules/10_forecast_design.R ;;
  e6_tasks)
    [[ -s "${EX}/schedules/fits.tsv" ]] || { echo "run e5_design first" >&2; exit 2; }
    NO_MONITOR=1 MEM=4G TIME=00:30:00 RV_ARGS="${2:?stage}" bash "${SUB}" "ex_e6_tasks_${2}" expansion/fits/10_make_tasks.R ;;
  e5_observations)
    t="${EX}/tasks/${2:?stage}/populations.tsv"; [[ -s "${t}" ]] || { echo "run e6_tasks ${2} first" >&2; exit 2; }
    MEM=4G TIME=02:00:00 bash "${SUB}" "ex_e5_obs_${2}" expansion/schedules/20_observations.R "${t}" ;;
  e6_fits)
    st="${2:?stage}"; d="${EX}/tasks/${st}"
    # every population of the stage needs its observations first
    while read -r tid; do
      [[ "${tid}" == trajectory_id ]] && continue
      sim="${tid%%__*}"; f="${EX}/observations/${sim}/${tid}.rds"
      [[ -s "${f}" && -s "${f}.prov.tsv" ]] || { echo "observations missing: ${f} (run e5_observations ${st})" >&2; exit 2; }
    done < "${d}/populations.tsv"
    for g in karst alfak_dev alfak_main; do
      t="${d}/fit_${g}.tsv"; [[ -s "${t}" ]] || { echo "missing ${t}" >&2; exit 2; }
      m="${3:-16G}"; [[ "${g}" == karst ]] || m="${4:-32G}"
      a=dev; [[ "${g}" == alfak_main ]] && a=main
      ALFAK="${a}" MEM="${m}" TIME=12:00:00 bash "${SUB}" "ex_e6_${g}_${st}" expansion/fits/20_fit_task.R "${t}"
    done ;;
  e6_retry)
    # fits of a stage without run.Rds (out of memory, node faults), rerun at MEM; at the top
    # tier (FINAL=1) an out-of-memory error is recorded as a failed fit (RC_FINAL_MEMORY=1)
    st="${2:?stage}"; m="${3:?memory, e.g. 64G}"; d="${EX}/tasks/${st}"; final_guard "${m}"
    for g in karst alfak_dev alfak_main; do
      r="${d}/retry_${g}_$(date +%Y%m%d%H%M%S).tsv"
      awk -F'\t' -v ex="${EX}" 'NR == 1 {print; next} {sim = $1; sub(/__.*/, "", sim)
        if (system("test -s " ex "/fits/" sim "/" $1 "/" $2 "/run.Rds") != 0) print}' "${d}/fit_${g}.tsv" > "${r}"
      n=$(( $(wc -l < "${r}") - 1 )); echo "${g}: ${n} fits to rerun"
      (( n > 0 )) || { rm -f "${r}"; continue; }
      a=dev; [[ "${g}" == alfak_main ]] && a=main
      RC_FINAL_MEMORY="${FINAL:-0}" ROUND_PASS_ENV="RC_FINAL_MEMORY" ALFAK="${a}" MEM="${m}" TIME=12:00:00 \
        bash "${SUB}" "ex_e6_retry_${g}_${st}" expansion/fits/20_fit_task.R "${r}"
    done ;;
  e6_rows)
    # STAGE GEN MEM IDS: rerun the listed array ids (0-based rows) of a stage's fit table (node faults, out of
    # memory) while the stage's arrays still run (e6_retry would also take the tasks still queued or running).
    # Same task table, so the same task keys; FINAL=1 as e6_retry. Through this driver for ROUND_BIND_RW
    # (DECISIONS.md 2026-12-03 23:40)
    st="${2:?stage}"; g="${3:?karst|alfak_dev|alfak_main}"; m="${4:?memory}"; ids="${5:?array ids}"; final_guard "${m}"
    t="${EX}/tasks/${st}/fit_${g}.tsv"; [[ -s "${t}" ]] || { echo "missing ${t}" >&2; exit 2; }
    a=dev; [[ "${g}" == alfak_main ]] && a=main
    RC_FINAL_MEMORY="${FINAL:-0}" ROUND_PASS_ENV="RC_FINAL_MEMORY" ALFAK="${a}" MEM="${m}" TIME=12:00:00 ARRAY="${ids}" \
      bash "${SUB}" "ex_e6_rows_${g}_${st}" expansion/fits/20_fit_task.R "${t}" ;;
  e7_forecasts)
    # submitted by hand once every fit of the stage has run (no long afterok wait: the
    # add-hours monitor starts with the array)
    st="${2:?stage}"; d="${EX}/tasks/${st}"; t="${d}/forecast.tsv"; [[ -s "${t}" ]] || { echo "missing ${t}" >&2; exit 2; }
    miss=0
    for g in karst alfak_dev alfak_main; do
      miss=$(( miss + $(awk -F'\t' -v ex="${EX}" 'NR > 1 {sim = $1; sub(/__.*/, "", sim)
        if (system("test -s " ex "/fits/" sim "/" $1 "/" $2 "/run.Rds") != 0) n++} END {print n + 0}' "${d}/fit_${g}.tsv") ))
    done
    (( miss == 0 )) || { echo "${miss} fits of stage ${st} have not run (e6_retry first)" >&2; exit 2; }
    ALFAK=dev MEM="${3:-16G}" TIME=12:00:00 bash "${SUB}" "ex_e7_${st}" expansion/forecast/30_forecast_task.R "${t}" ;;
  e3_landscapes)
    [[ -s "${DESIGN}/landscapes.tsv" && -s "${EX}/families/family_targets_4w.tsv" ]] \
      || { echo "run e3_design and e1_targets first" >&2; exit 2; }
    RV_ARGS="${2:-}" NO_MONITOR=1 MEM=8G TIME=04:00:00 bash "${SUB}" ex_e3_landscapes expansion/design/20_landscapes.R ;;
  e2_metrics)
    [[ -s "${DESIGN}/landscapes_built.tsv" ]] || { echo "run e3_landscapes first" >&2; exit 2; }
    mkdir -p "${EX}/tasks"
    t="${EX}/tasks/e2_metrics.tsv"
    { echo condition_id; cut -f1 "${DESIGN}/conditions.tsv" | tail -n +2; } > "${t}"
    MEM=8G TIME=04:00:00 bash "${SUB}" ex_e2_metrics expansion/qualify/10_landscape_metrics.R "${t}" ;;
  e2_summary)
    DEPEND="${2:?e2_metrics array id}" DEPEND_TYPE=afterok NO_MONITOR=1 MEM=4G TIME=00:30:00 \
      bash "${SUB}" ex_e2_summary expansion/qualify/11_summary.R ;;
  e2b_informative)   # after every exploration population: the informative labels (qualify/20_informative.R)
    MEM=16G TIME=04:00:00 bash "${SUB}" ex_e2b_informative expansion/qualify/20_informative.R ;;
  e3_design)
    # --force rewrites the design (refused by the script once any population exists)
    [[ "${2:-}" == --force || ! -s "${DESIGN}/trajectories.tsv" ]] || { echo "the expansion design exists: ${DESIGN} (--force)" >&2; exit 2; }
    RV_ARGS="${2:-}" NO_MONITOR=1 MEM=8G TIME=02:00:00 bash "${SUB}" ex_e3_design expansion/design/10_conditions.R ;;
  e3_status)
    for f in conditions bases landscapes trajectories landscapes_built; do
      [[ -s "${DESIGN}/${f}.tsv" ]] && printf '%-16s %6d rows\n' "${f}" $(( $(wc -l < "${DESIGN}/${f}.tsv") - 1 )) \
        || printf '%-16s missing\n' "${f}"
    done
    [[ -s "${DESIGN}/design_meta.tsv" ]] && column -t -s $'\t' "${DESIGN}/design_meta.tsv" || true ;;
  *) echo "unknown step $1" >&2; exit 2 ;;
esac
