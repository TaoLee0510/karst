#!/usr/bin/env bash
# hpc/ua_s2a2_recompute_job_Ver7.sh -- line UA, steps 2A.6 and 2A.7: submits and runs the second program
# R/kn_ua_s2a2_recompute_Ver7.R. One file for both. From the login node, in the study folder:
#   bash hpc/ua_s2a2_recompute_job_Ver7.sh tests   --estimate TEXT [--dry-run]     made-up records only
#   bash hpc/ua_s2a2_recompute_job_Ver7.sh run     --estimate TEXT [--dry-run]     part B: 15 parts at the same time, then compare
#   bash hpc/ua_s2a2_recompute_job_Ver7.sh early   --estimate TEXT [--dry-run]     what needs no score: sheet and maps (folder recompute_u1_early_Ver4), then their compare
#   bash hpc/ua_s2a2_recompute_job_Ver7.sh compare --estimate TEXT [--dry-run]     the comparison alone
# qos xxlarge, 1 CPU, 32G (early: 8G; --mem SIZE sets another tier), at most 12:00:00; each job (the array, the single jobs) with its own add-hours monitor
# in qos small for 3 days.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
label=ua_s2a_20261225
code_list=results_local/ua/code/code_set_ua_s2a2_recompute_Ver7.txt
parts=(
  "tables --set pilot_own_pool3" "tables --set pilot_cpl_old15" "tables --set pilot_bg-G" "tables --set pilot_bg-MG"
  "fig2d --set pilot_own_pool3" "fig2d --set pilot_cpl_old15" "fig2d --set pilot_bg-G" "fig2d --set pilot_bg-MG"
  "cross" "sheet" "draw"
  "layer --chunk 1 --of 4" "layer --chunk 2 --of 4" "layer --chunk 3 --of 4" "layer --chunk 4 --of 4")
early_parts=("sheet" "maps --chunk 1 --of 4" "maps --chunk 2 --of 4" "maps --chunk 3 --of 4" "maps --chunk 4 --of 4")

code_check() {
  [[ -s "${code_list}" && -s "${code_list%.txt}.sha256" ]] || return 1
  [[ "$(sha256sum "${code_list}" | awk '{print $1}')" == "$(awk 'NR == 1 {print $1}' "${code_list%.txt}.sha256")" ]] || return 1
  sha256sum --quiet -c "${code_list}"
}

if [[ -n "${U2R_WHAT:-}" && -n "${SLURM_JOB_ID:-}" ]]; then
  # ---- on the compute node ----
  cd "${SLURM_SUBMIT_DIR}"
  source hpc/env.sh || exit 1
  [[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set" >&2; exit 1; }
  kn_load_hpc; kn_verify_sif
  cd "${KN_DIR}"
  code_check || { echo "refused: the code differs from ${code_list}" >&2; exit 1; }
  case "${U2R_WHAT}" in
    tests)
      rc=0
      for p in 1 2 3; do kn_rscript R/tests/test_ua_s2a2_recompute_Ver7.R "${p}" || rc=1; done
      kn_rscript R/kn_ua_s2a2_recompute_Ver7.R setup --out "${KN_DIR}/results_hpc/ua/${label}/recompute_u1" || rc=1
      exit ${rc} ;;
    run)
      read -r -a a <<< "${parts[${SLURM_ARRAY_TASK_ID}]}"
      kn_rscript R/kn_ua_s2a2_recompute_Ver7.R "${a[@]}" ;;
    early)
      read -r -a a <<< "${early_parts[${SLURM_ARRAY_TASK_ID}]}"
      kn_rscript R/kn_ua_s2a2_recompute_Ver7.R "${a[@]}" --out "${KN_DIR}/results_hpc/ua/${label}/recompute_u1_early_Ver4" ;;
    draw)
      kn_rscript R/kn_ua_s2a2_recompute_Ver7.R draw --out "${KN_DIR}/results_hpc/ua/${label}/recompute_u1_draw_Ver5" ;;
    cross)
      kn_rscript R/kn_ua_s2a2_recompute_Ver7.R cross --out "${KN_DIR}/results_hpc/ua/${label}/recompute_u1_cross_Ver6" ;;
    layer4)
      kn_rscript R/kn_ua_s2a2_recompute_Ver7.R layer --chunk 4 --of 4 --out "${KN_DIR}/results_hpc/ua/${label}/recompute_u1_layer_Ver7" ;;
    compare7)
      # the tables of the Ver4 run and its layer parts 1 to 3, the failure table of Ver6 and layer part 4 of Ver7, copied by hash
      base="${KN_DIR}/results_hpc/ua/${label}"; new="${base}/recompute_u1_Ver7"
      [[ ! -e "${new}" ]] || { echo "refused: ${new} exists" >&2; exit 1; }
      mkdir "${new}"
      n=0
      for f in "${base}"/recompute_u1/ua_*.tsv "${base}"/recompute_u1/layer__*.tsv; do
        b="$(basename "${f}")"
        [[ "${b}" == ua_failures.tsv ]] && f="${base}/recompute_u1_cross_Ver6/${b}"
        [[ "${b}" == layer__4.tsv ]] && f="${base}/recompute_u1_layer_Ver7/${b}"
        cp "${f}" "${new}/${b}"
        [[ "$(sha256sum "${f}" | awk '{print $1}')" == "$(sha256sum "${new}/${b}" | awk '{print $1}')" ]] || { echo "refused: the copy differs: ${b}" >&2; exit 1; }
        n=$((n+1))
      done
      echo "files copied: ${n}"
      for b in ua_guardrails ua_ladder ua_v3 ua_v2_ls_w1 ua_counts ua_failures; do
        if cmp -s "${base}/recompute_u1/${b}.tsv" "${base}/recompute_u1_cross_Ver6/${b}.tsv"; then echo "  ${b}: Ver6 same as Ver4"; else echo "  ${b}: Ver6 differs from Ver4"; fi
      done
      kn_rscript R/kn_ua_s2a2_recompute_Ver7.R compare --out "${new}"
      sha256sum "${new}/compare.tsv" "${new}/compare_layer.tsv" ;;
    compare6)
      # the tables and layer files of the Ver4 run, copied by hash, with the failure table of Ver6; then the comparison
      base="${KN_DIR}/results_hpc/ua/${label}"; new="${base}/recompute_u1_Ver6"
      [[ ! -e "${new}" ]] || { echo "refused: ${new} exists" >&2; exit 1; }
      mkdir "${new}"
      n=0
      for f in "${base}"/recompute_u1/ua_*.tsv "${base}"/recompute_u1/layer__*.tsv; do
        b="$(basename "${f}")"
        [[ "${b}" == ua_failures.tsv ]] && f="${base}/recompute_u1_cross_Ver6/${b}"
        cp "${f}" "${new}/${b}"
        [[ "$(sha256sum "${f}" | awk '{print $1}')" == "$(sha256sum "${new}/${b}" | awk '{print $1}')" ]] || { echo "refused: the copy differs: ${b}" >&2; exit 1; }
        n=$((n+1))
      done
      echo "files copied: ${n}"
      for b in ua_guardrails ua_ladder ua_v3 ua_v2_ls_w1 ua_counts ua_failures; do
        if cmp -s "${base}/recompute_u1/${b}.tsv" "${base}/recompute_u1_cross_Ver6/${b}.tsv"; then echo "  ${b}: Ver6 same as Ver4"; else echo "  ${b}: Ver6 differs from Ver4"; fi
      done
      kn_rscript R/kn_ua_s2a2_recompute_Ver7.R compare --out "${new}"
      sha256sum "${new}/compare.tsv" "${new}/compare_layer.tsv" ;;
    compare)
      kn_rscript R/kn_ua_s2a2_recompute_Ver7.R compare ;;
    compare_early)
      kn_rscript R/kn_ua_s2a2_recompute_Ver7.R compare --only early --out "${KN_DIR}/results_hpc/ua/${label}/recompute_u1_early_Ver4" ;;
  esac
  exit 0
fi

# ---- on the login node ----
what="${1:-}"; shift || true
case "${what}" in tests|run|early|compare|draw|cross|compare6|layer4|compare7) ;; *) echo "usage: ua_s2a2_recompute_job_Ver7.sh tests|run|early|compare|draw|cross|compare6|layer4|compare7 --estimate TEXT [--dry-run]" >&2; exit 2 ;; esac
estimate=""; dry=0; mem=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; --mem) mem="${2:?}"; shift 2 ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
cd "${KN_DIR}"
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required" >&2; exit 1; }
code_check || { echo "refused: the code differs from ${code_list}" >&2; exit 1; }
if [[ -z "${mem}" ]]; then if [[ "${what}" == early ]]; then mem=8G; else mem=32G; fi; fi
root="results_hpc/ua/${label}"
logs="${root}/recompute_logs"
name="kn2_ua_s2a2_recompute_${what}"
queued="$(squeue -h -u "$(id -un)" --name="${name}" -o '%i %T')" || { echo "refused: squeue failed" >&2; exit 1; }
[[ -z "${queued}" ]] || { echo "refused: a job named ${name} is in the queue" >&2; exit 1; }
if [[ "${what}" == run && -e "${root}/recompute_u1" ]] && compgen -G "${root}/recompute_u1/*.tsv" >/dev/null; then
  echo "refused: ${root}/recompute_u1 holds tables" >&2; exit 1; fi
if [[ "${what}" == early ]] && compgen -G "${root}/recompute_u1_early_Ver4/*.tsv" >/dev/null; then
  echo "refused: ${root}/recompute_u1_early_Ver4 holds tables" >&2; exit 1; fi
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${name} memory ${mem}, 12:00:00; ${estimate}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor is missing" >&2; exit 1; }
mkdir -p "${logs}"
echo "- $(date '+%Y-%m-%dT%H:%M:%S%z') ${name}: memory ${mem}, wall time limit 12:00:00; ${estimate}" >> "${logs}/estimate.txt"

submit() {   # $1 what, $2 job name, further arguments to sbatch
  local w="$1" n="$2" job mon; shift 2
  export U2R_WHAT="${w}" KN_SUPERSEDE=""
  job="$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" "$@" \
    --job-name="${n}" --output="${KN_DIR}/${logs}/%x_%j.out" --error="${KN_DIR}/${logs}/%x_%j.err" --export=ALL "${KN_DIR}/hpc/ua_s2a2_recompute_job_Ver7.sh")"
  [[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
  printf '%s\t%s\t%s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${n}" | tee -a "${logs}/jobs.tsv"
  mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logs}/monitor_${job}_%j.out" \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
  printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logs}/jobs.tsv"
  last_job="${job}"
}

case "${what}" in
  tests) submit tests "${name}" ;;
  compare) submit compare "${name}" ;;
  draw) submit draw "${name}" ;;
  cross) submit cross "${name}" ;;
  compare6) submit compare6 "${name}" ;;
  layer4) submit layer4 "${name}" ;;
  compare7) submit compare7 "${name}" ;;
  early)
    submit early "${name}" --array="0-$(( ${#early_parts[@]} - 1 ))"
    submit compare_early kn2_ua_s2a2_recompute_compare_early --dependency="afterok:${last_job}" ;;
  run)
    submit run "${name}" --array="0-$(( ${#parts[@]} - 1 ))"
    submit compare kn2_ua_s2a2_recompute_compare --dependency="afterok:${last_job}" ;;
esac
