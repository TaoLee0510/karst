#!/usr/bin/env bash
# S5b: one task of an S5b array, or the single join job. New file of S5b-R; it only runs the S4 command lines (start/DEFINITION in log/S4.md section 7) for one block of rows.
# Environment (set by the submitting command, --export=ALL):
#   S5B_STAGE   drec | join | method | truth
#   S5B_SET     fair | bias        (method, truth)
#   S5B_BLOCKS  the block table (hpc start/hpc/s5b_blocks.sh), the array index is its idx
#   KN_FINAL_MEMORY=1 only at the top memory tier (a killed task is then recorded in ${KN_OUT}/failed/s5b_failed.tsv)
# Development split only: the runner and kn_drec.R refuse `sealed`; --split development is given explicitly. The task reads populations and data sets only through the runner.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
cd "${SLURM_SUBMIT_DIR}"
source hpc/env.sh || exit 1
kn_load_hpc; kn_verify_sif
: "${S5B_STAGE:?}"
O="${KN_OUT}/start"; mkdir -p "${O}"
SP="--split development"
if [[ "${S5B_STAGE}" == join ]]; then
  mkdir -p "${O}/drec"
  out="${O}/drec.tsv"; tmp="${out}.tmp"; first=1; : > "${tmp}"
  for f in $(ls "${O}"/drec/drec_*.tsv | sort -V); do
    if [[ ${first} == 1 ]]; then cat "${f}" >> "${tmp}"; first=0; else tail -n +2 "${f}" >> "${tmp}"; fi
  done
  n=$(( $(wc -l < "${tmp}") - 1 ))
  dup=$(tail -n +2 "${tmp}" | cut -f1,3,4 | sort | uniq -d | wc -l)   # population_id (col 1), t0 (col 3), t1 (col 4) once each
  echo "drec.tsv: ${n} rows, ${dup} duplicated keys, parts $(ls "${O}"/drec/drec_*.tsv | wc -l)"
  [[ ${dup} == 0 ]] || { echo "refused: duplicated rows in the join" >&2; exit 1; }
  mv "${tmp}" "${out}"; exit 0
fi
: "${S5B_BLOCKS:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
line=$(awk -F'\t' -v k="${SLURM_ARRAY_TASK_ID}" 'NR > 1 && $1 == k' "${S5B_BLOCKS}")
[[ -n "${line}" ]] || { echo "no block ${SLURM_ARRAY_TASK_ID} in ${S5B_BLOCKS}" >&2; exit 2; }
A=$(echo "${line}" | cut -f2); B=$(echo "${line}" | cut -f3)
echo "s5b ${S5B_STAGE} ${S5B_SET:-} block ${SLURM_ARRAY_TASK_ID}: rows ${A}-${B} ($(date '+%F %T'))"
case "${S5B_SET:-fair}" in
  fair) tab=design/tables/datasets.tsv;      droot="${KN_OUT}/datasets";      mdir="${O}/method";      tdir="${O}/truth" ;;
  bias) tab=design/tables/datasets_bias.tsv; droot="${KN_OUT}/datasets_bias"; mdir="${O}/method_bias"; tdir="${O}/truth_bias" ;;
  *) echo "unknown S5B_SET" >&2; exit 2 ;;
esac
status=0
case "${S5B_STAGE}" in
  drec)   mkdir -p "${O}/drec"
          kn_rscript start/kn_drec.R --datasets design/tables/datasets.tsv --pop-root "${KN_OUT}/populations" --out "${O}/drec/drec_${A}_${B}.tsv" --rows "${A}-${B}" ${SP} || status=$? ;;
  method) kn_rscript start/kn_start_s5.R method --datasets "${tab}" --data-root "${droot}" --drec "${O}/drec.tsv" --out "${mdir}" --rows "${A}-${B}" ${SP} || status=$? ;;
  truth)  kn_rscript start/kn_start_s5.R truth  --datasets "${tab}" --data-root "${droot}" --pop-root "${KN_OUT}/populations" --method-dir "${mdir}" --out "${tdir}" --rows "${A}-${B}" ${SP} || status=$? ;;
  *) echo "unknown S5B_STAGE" >&2; exit 2 ;;
esac
if [[ ${status} -ne 0 && "${KN_FINAL_MEMORY:-}" == 1 ]]; then
  mkdir -p "${KN_OUT}/failed"
  printf '%s\t%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${S5B_STAGE}" "${S5B_SET:-fair}" "${SLURM_ARRAY_TASK_ID}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${KN_OUT}/failed/s5b_failed.tsv"
fi
exit "${status}"
