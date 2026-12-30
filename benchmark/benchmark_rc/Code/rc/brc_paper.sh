#!/usr/bin/env bash
# benchmark_rc driver for rc part 1, A1 (the paper benchmark at the default
# rate), following Code/rc/RUN.md with three changes: every KARST library is
# 50e5889; the ALFA-K fits are made here (seeded) instead of linked from the
# alfak2 era; every array gets the add-hours monitor and a replay gate.
#
#   bash Code/rc/brc_paper.sh gate_pre            first task of every tier, twice, into replay roots
#   bash Code/rc/brc_paper.sh gate_pre_compare
#   bash Code/rc/brc_paper.sh karst               the 11 KARST tier arrays (memory and time of the original runs)
#   bash Code/rc/brc_paper.sh alfak_tasks         task tables of the ALFA-K fits (make_tasks.R, method alfak)
#   bash Code/rc/brc_paper.sh alfak SOURCE MEM TIME [ARRAY]   one ALFA-K array (abm | misseg | salehi)
#   bash Code/rc/brc_paper.sh retry TASK_FILE MEM TIME IDS  rerun listed tasks (node failures; out of memory at
#                                 more memory: a fit's seeds come from its identity, not from the table or row)
#   bash Code/rc/brc_paper.sh gate_post TASK_FILE N MEM      replay N random tasks of a finished array (MEM: the tier's)
#   bash Code/rc/brc_paper.sh gate_post_ids NAME TASK_FILE IDS MEM   replay the listed tasks into post/NAME: a
#                                 memory tier of the ALFA-K retries that the random draw of gate_post missed
#   bash Code/rc/brc_paper.sh gate_post_compare NAME         every replayed task must leave all its minobs folders
#   bash Code/rc/brc_paper.sh retry with RC_FINAL_MEMORY=1 only at the top tier (1000G; see TOP_MEMORY)
#   bash Code/rc/brc_paper.sh record_killed TASK_FILE ID JOB  a fit that Slurm killed for out of memory at the top
#                                 tier (1000G, RC_FINAL_MEMORY=1) is recorded as a failed fit (scripts/record_killed_fit.R)
#   bash Code/rc/brc_paper.sh regen_alfak NAME TASK_FILE RESULTS CHUNK MEM [TIME]   seed records of the alfak-format
#                                 outputs (karst 1.1.4-rc2 as_alfak(seed =); alfak_rng.Rds for ALFA-K)
#   bash Code/rc/brc_paper.sh salehi_tables [DEP]  early score_salehi + collect_salehi (unblocks C1, WP2, review datasets)
#   bash Code/rc/brc_paper.sh analysis           A1's analyses, in order (afterok): score_salehi; collect/analyse
#                                 (fig5 both settings; checks every fit); fig2d_noise chunks; fig4 and fig6 with their
#                                 FIG456_EXCLUDE=0 reference runs (they read collect_salehi's tables);
#                                 fig2d_noise analyse; fig456_summary. Start it by hand once every fit array and
#                                 retry has ended and no fit is missing.
# Run on the RED login node from benchmark_rc. Job ids go to
# Results/00_provenance/jobs.tsv (and the paper's own BENCH_RESULTS/jobs.tsv).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export RC_RESULTS="${B}/Results/rc"
cd "${B}/Code/rc/paper"
source hpc/env.sh
load_hpc_environment
REG="${B}/Results/00_provenance/jobs.tsv"
[[ -f "${REG}" ]] || printf 'job\tmonitor\tname\tscript\ttask_file\talfak\tcpus\tmem\ttime\tsubmitted\n' > "${REG}"
REPLAY="${B}/Results/00_provenance/replay/rc_paper"
record() {  # JOB NAME TASK_FILE MEM TIME
  local m; m=$(rc_monitor "$1")
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "${m}" "$2" "paper/scripts/run_task.R" "$3" dev 1 "$4" "$5" \
    "$(date --iso-8601=seconds)" >> "${REG}"
  echo "$2 job $1 monitor ${m}"
}
# Memory tiers of out-of-memory reruns (Tao, DECISIONS.md 2026-12-04 12:15): up to 128G as before, then
# 256G, 512G and the top tier 1000G, the largest whole size a node holds (RealMemory 1,030,000 MB; 1T =
# 1,048,576 MB fits no node). FINAL=1 (RC_FINAL_MEMORY=1: an out-of-memory error is recorded as a failed fit)
# only at the top tier; a task that runs out of memory below it is rerun at the next tier
TOP_MEMORY=1000G
final_guard() {  # MEM
  [[ ( "${FINAL:-0}" != 1 && "${RC_FINAL_MEMORY:-0}" != 1 ) || "$1" == "${TOP_MEMORY}" ]] \
    || { echo "FINAL=1 / RC_FINAL_MEMORY=1 only at the top memory tier ${TOP_MEMORY} (got $1)" >&2; exit 2; }
}
submit_run() {  # TASK_FILE MEM TIME [ARRAY]  -> prints the job id
  final_guard "$2"
  # qos xxlarge allows at most 12 h per job (a longer limit pends forever with
  # QOSMaxWallDurationPerJobLimit); the add-hours monitor in qos small extends running tasks
  local h m s
  IFS=: read -r h m s <<< "$3"
  [[ "$3" =~ ^[0-9]+:[0-9]{2}:[0-9]{2}$ ]] && (( 10#$h * 3600 + 10#$m * 60 + 10#$s <= 43200 )) \
    || { echo "time $3: give at most 12:00:00 (qos xxlarge); the monitor adds hours" >&2; exit 2; }
  bash hpc/submit.sh run "$1" "$2" "$3" ${4:+"$4"} | awk '/^Submitted batch job/ {print $4}'
}
tiers() { awk -F '\t' 'NR > 1 {print $1, $3, $4}' tasks/6ae2a24/tiers.tsv; }
record_step() {  # JOB NAME SCRIPT MEM TIME: an analysis job
  local m; m=$(rc_monitor "$1")
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "${m}" "$2" "$3" "" dev "${CPUS:-1}" "$4" "$5" \
    "$(date --iso-8601=seconds)" >> "${REG}"
  echo "$2 job $1 monitor ${m}"
}
sub() { bash hpc/submit.sh "$@" | awk '/^Submitted batch job/ {print $4}'; }  # MODE ... -> job id
# a replay root must not exist yet: the fit scripts skip existing fits, so a
# reused root would compare an earlier replay (move an old root aside first)
fresh_root() { [[ ! -e "$1" ]] || { echo "replay root exists: $1 (move it aside first)" >&2; exit 2; }; }
# the minobs folders the replayed tasks make: the sum of their minobs lists
expected_dirs() {  # FILE with the task table on line 1 and the ids on line 2
  local tf ids; tf=$(sed -n 1p "$1"); ids=$(sed -n 2p "$1")
  awk -F'\t' -v ids="${ids}" 'BEGIN {n = split(ids, a, ","); for (i = 1; i <= n; i++) want[a[i]] = 1}
    NR == 1 {for (i = 1; i <= NF; i++) if ($i == "minobs") c = i; next}
    (NR - 1) in want {total += split($c, m, ",")} END {print total}' "${tf}"
}

case "${1:?}" in
  gate_pre)
    while read -r f mem t; do
      for rep in a b; do
        [[ -n "${first_done:-}" ]] || { fresh_root "${REPLAY}/pre"; first_done=1; }
        j=$(BENCH_RESULTS="${REPLAY}/pre/${rep}" BENCH_LOGS="${REPLAY}/logs" submit_run "${f}" "${mem}" "${t}" 1)
        echo "${f} ${rep} ${j}"
      done
    done < <(tiers) ;;
  gate_pre_compare)
    CONTAINER_PWD="${B}/Results/00_provenance" RC_TASK_KEY="gate_compare|rc_paper_pre" rc_container_rscript \
      "${B}/Code/common/gate_compare.R" "${REPLAY}/pre/a/fits" "${REPLAY}/pre/b/fits" "${REPLAY}/pre/compare.tsv" ;;
  karst)
    while read -r f mem t; do
      j=$(submit_run "${f}" "${mem}" "${t}")
      record "${j}" "paper_karst_$(basename "${f}" .tsv)" "${f}" "${mem}" "${t}"
    done < <(tiers) ;;
  alfak_tasks)
    SCRIPT_ARGS="scripts/make_tasks.R ${RC_RESULTS}/part1_paper/tasks_alfak alfak" \
      bash hpc/submit.sh script 1 4G 00:30:00 ;;
  alfak)
    f="${RC_RESULTS}/part1_paper/tasks_alfak/tasks_${2:?source}.tsv"
    j=$(submit_run "${f}" "${3:?mem}" "${4:?time}" ${5:+"$5"})
    record "${j}" "paper_alfak_${2}" "${f}" "$3" "$4" ;;
  retry)
    j=$(submit_run "${2:?task file}" "${3:?mem}" "${4:?time}" "${5:?ids}")
    record "${j}" "retry_$(basename "$2" .tsv)_${5}" "$2" "$3" "$4" ;;
  alfak_pilot)  # SOURCE IDS: the listed ALFA-K tasks twice into replay roots (pilot and pre-gate)
    f="${RC_RESULTS}/part1_paper/tasks_alfak/tasks_${2:?source}.tsv"
    fresh_root "${REPLAY}/alfak_pre/${2}"
    for rep in a b; do
      j=$(BENCH_RESULTS="${REPLAY}/alfak_pre/${2}/${rep}" BENCH_LOGS="${REPLAY}/logs" submit_run "${f}" 32G 12:00:00 "${3:?ids}")
      echo "alfak ${2} ${rep} ${j}"
    done ;;
  alfak_pilot_compare)
    CONTAINER_PWD="${B}/Results/00_provenance" RC_TASK_KEY="gate_compare|rc_paper_alfak_pre" rc_container_rscript \
      "${B}/Code/common/gate_compare.R" "${REPLAY}/alfak_pre/${2:?source}/a/fits" "${REPLAY}/alfak_pre/${2}/b/fits" "${REPLAY}/alfak_pre/${2}/compare.tsv" ;;
  gate_post)
    f=$(realpath "${2:?task file}"); n=${3:?number}
    rows=$(( $(wc -l < "${f}") - 1 )); floor=$(( (rows * 2 + 99) / 100 ))   # PLAN: at least 2% of the tasks
    (( n >= floor )) || n=${floor}
    ids=$(awk 'NR > 1' "${f}" | wc -l | xargs -I{} shuf -i 1-{} -n "${n}" --random-source=<(yes "$(basename "${f}")") | sort -n | paste -sd, -)
    name=$(basename "${f}" .tsv)
    fresh_root "${REPLAY}/post/${name}"
    mkdir -p "${REPLAY}/post/${name}"; printf '%s\n' "${f}" "${ids}" > "${REPLAY}/post/${name}.tasks"
    j=$(BENCH_RESULTS="${REPLAY}/post/${name}" BENCH_LOGS="${REPLAY}/logs" submit_run "${f}" "${4:?memory of the tier}" 12:00:00 "${ids}")
    echo "${name}: replay of tasks ${ids} as job ${j} monitor $(rc_monitor "${j}")" ;;
  gate_post_ids)   # NAME TASK_FILE IDS MEM (DECISIONS.md 2026-12-04 04:30): PLAN's replay covers every memory
                   # tier; the ALFA-K retries made fits at 64G/128G, and the fixed draw of gate_post can miss a tier.
                   # NAME must differ from every task file's basename (gate_post's roots)
    name="${2:?name}"; f=$(realpath "${3:?task file}"); ids="${4:?ids}"
    [[ "${name}" != "$(basename "${f}" .tsv)" ]] || { echo "name ${name} is gate_post's root for ${f}" >&2; exit 2; }
    fresh_root "${REPLAY}/post/${name}"
    mkdir -p "${REPLAY}/post/${name}"; printf '%s\n' "${f}" "${ids}" > "${REPLAY}/post/${name}.tasks"
    j=$(BENCH_RESULTS="${REPLAY}/post/${name}" BENCH_LOGS="${REPLAY}/logs" submit_run "${f}" "${5:?memory}" 12:00:00 "${ids}")
    echo "${name}: replay of tasks ${ids} as job ${j} monitor $(rc_monitor "${j}")" ;;
  gate_post_compare)
    CONTAINER_PWD="${B}/Results/00_provenance" RC_TASK_KEY="gate_compare|rc_paper_post|${2:?name}" rc_container_rscript \
      "${B}/Code/common/gate_compare.R" "${RC_RESULTS}/part1_paper/round_6ae2a24/fits" "${REPLAY}/post/${2}/fits" \
      "${REPLAY}/post/${2}/compare.tsv" b_only "$(expected_dirs "${REPLAY}/post/${2}.tasks")" ;;
  record_killed)   # TASK_FILE ID JOB (DECISIONS.md 2026-12-04 12:10, 12:15): the top tier's rule (RC_FINAL_MEMORY=1,
                   # R/fit.R) records an out-of-memory error that R raises; a task the kernel kills writes nothing
    f=$(realpath -e "${2:?task file (absolute path)}") || exit 2; id="${3:?task id}"; job="${4:?job id}"
    IFS='|' read -r st req el < <(sacct -j "${job}_${id}" -X -n -P --format=State,ReqMem,ElapsedRaw)
    [[ "${st}" == OUT_OF_MEMORY && "${req}" == "${TOP_MEMORY}" ]] \
      || { echo "${job}_${id} ended ${st} at ${req}: only an out-of-memory end at the top tier (${TOP_MEMORY}) is recorded" >&2; exit 2; }
    # the mirror of Code/ that containers run in (rc_container_rscript) was built before this script existed
    farm="${RC_RESULTS}/work/Code/paper/scripts"
    [[ ! -d "${farm}" || -e "${farm}/record_killed_fit.R" ]] || ln -s "${RC_CODE}/paper/scripts/record_killed_fit.R" "${farm}/"
    j=$(SCRIPT_ARGS="scripts/record_killed_fit.R ${f} ${id} ${job}_${id} ${req} ${el}" sub script 1 4G 00:30:00)
    record_step "${j}" "record_killed_${id}" scripts/record_killed_fit.R 4G 00:30:00 ;;
  regen_alfak)   # NAME TASK_FILE RESULTS CHUNK MEM [TIME]: seed records of the alfak-format outputs under RESULTS
                 # (scripts/regen_alfak.R with karst 1.1.4-rc2, db9893c: KARST outputs regenerated from karst_fit.Rds
                 # and compared, karst_rng.Rds added; alfak_rng.Rds for ALFA-K; DECISIONS.md 2026-12-04 12:52).
                 # CHUNK task rows per array task; rows to Results/00_provenance/regen_alfak/paper/NAME/
    name="${2:?name}"; f=$(realpath -e "${3:?task file (absolute path)}") || exit 2
    res=$(realpath -e "${4:?results root (absolute path)}") || exit 2; chunk="${5:?task rows per array task}"
    n=$(( ( $(wc -l < "${f}") - 1 + chunk - 1 ) / chunk ))
    o="${B}/Results/00_provenance/regen_alfak/paper/${name}"; mkdir -p "${o}"
    farm="${RC_RESULTS}/work/Code/paper/scripts"
    [[ ! -d "${farm}" || -e "${farm}/regen_alfak.R" ]] || ln -s "${RC_CODE}/paper/scripts/regen_alfak.R" "${farm}/"
    j=$(BENCH_RESULTS="${res}" KARST_LOCK="${RC_CODE}/env/locks/karst_db9893c.lock" \
        KARST_LIB="${RC_CODE}/env/lib/karst_db9893c" SCRIPT_ARGS="scripts/regen_alfak.R ${f} ${o} ${chunk}" \
        sub script "${n}" "${6:?memory}" "${7:-08:00:00}")
    record_step "${j}" "regen_alfak_${name}" scripts/regen_alfak.R "${6}" "${7:-08:00:00}" ;;
  salehi_tables)   # [DEPEND] early Salehi tables (tables/salehi_inputs.Rds and the Salehi collect), after the
                   # Salehi fits: score_salehi, then collect_salehi alone. They unblock C1's cells, WP2 and the
                   # review datasets before the ABM and varyMisseg retries end; 'analysis' later redoes both
                   # (its salehi_inputs.Rds must equal this one: a free determinism check)
    export RC_ALLOW_REFERENCE=1
    j1=$(DEPEND="${2:-}" sub score_salehi 277 8G 02:00:00); record_step "${j1}" score_salehi_early scripts/score_salehi.R 8G 02:00:00
    j3=$(sbatch --parsable --qos="${RC_QOS}" --cpus-per-task=4 --mem=64G --time=08:00:00 --exclude="${RC_EXCLUDE}" \
      --dependency=afterok:${j1} --output="${BENCH_LOGS}/%x_%j.out" --export=ALL,BENCH_DIR=${BENCH_DIR} \
      --job-name=collect_salehi_early hpc/collect_analyse.sh collect_salehi)
    CPUS=4 record_step "${j3}" collect_salehi_early hpc/collect_analyse.sh 64G 08:00:00 ;;
  analysis)
    # A1's analyses show the ALFA-K paper's published fits as a labelled reference arm
    export RC_ALLOW_REFERENCE=1
    j1=$(sub score_salehi 277 8G 02:00:00); record_step "${j1}" score_salehi scripts/score_salehi.R 8G 02:00:00
    j3=$(sbatch --parsable --qos="${RC_QOS}" --cpus-per-task=4 --mem=64G --time=08:00:00 --exclude="${RC_EXCLUDE}" \
      --dependency=afterok:${j1} --output="${BENCH_LOGS}/%x_%j.out" --export=ALL,BENCH_DIR=${BENCH_DIR} \
      --job-name=collect_analyse hpc/collect_analyse.sh \
      check_ksets collect_abm analyse_abm example_abm collect_salehi analyse_salehi cv_score_analysis summary_comparison fig5_wgd)
    CPUS=4 record_step "${j3}" collect_analyse hpc/collect_analyse.sh 64G 08:00:00
    # fig2d_noise after collect/analyse, whose collect steps check that every fit and forecast of the round exists
    j2=$(DEPEND=${j3} SCRIPT_ARGS="scripts/fig2d_noise.R --stage=chunk" sub script 28 8G 03:00:00)
    record_step "${j2}" fig2d_noise_chunks scripts/fig2d_noise.R 8G 03:00:00
    j4=$(DEPEND=${j3} FIG456_EXCLUDE=1 sub fig4 70 8G 04:00:00); record_step "${j4}" fig4 scripts/fig4_cna_effects.R 8G 04:00:00
    j5=$(DEPEND=${j3} FIG456_EXCLUDE=0 sub fig4 70 8G 04:00:00 61-70)   # the paper arm (7) on every input
    record_step "${j5}" fig4_all_inputs scripts/fig4_cna_effects.R 8G 04:00:00
    j6=$(DEPEND=${j3} FIG456_EXCLUDE=1 sub fig6 7 8G 06:00:00); record_step "${j6}" fig6 scripts/fig6_steady_states.R 8G 06:00:00
    j7=$(DEPEND=${j3} FIG456_EXCLUDE=0 sub fig6 7 8G 06:00:00 7)       # the paper arm on every input
    record_step "${j7}" fig6_all_inputs scripts/fig6_steady_states.R 8G 06:00:00
    j8=$(DEPEND=${j2} SCRIPT_ARGS="scripts/fig2d_noise.R --stage=analyse" sub script 1 16G 02:00:00)
    record_step "${j8}" fig2d_noise_analyse scripts/fig2d_noise.R 16G 02:00:00
    j9=$(DEPEND=${j3}:${j4}:${j5}:${j6}:${j7} SCRIPT_ARGS="scripts/fig456_summary.R" sub script 1 16G 02:00:00)
    record_step "${j9}" fig456_summary scripts/fig456_summary.R 16G 02:00:00 ;;
  *) echo "unknown step $1" >&2; exit 2 ;;
esac
