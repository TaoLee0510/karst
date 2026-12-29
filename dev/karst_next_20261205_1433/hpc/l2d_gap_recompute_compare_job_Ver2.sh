#!/usr/bin/env bash
# hpc/l2d_gap_recompute_compare_job_Ver2.sh -- Ver2 of hpc/l2d_gap_recompute_compare_job.sh (which stays). Differs: name tables Ver3; the extra tables of the first run are read, not
# written again; output compare_output_Ver2.txt. Plan L2d-GAP step 3.2, part B: the comparison with the scorer's folder (tag u1) as one job.
#   login node:  bash hpc/l2d_gap_recompute_compare_job_Ver2.sh submit
# Writes, on the compute node: the extra tables of my side into <label>/recompute_u1/, and compare_output.txt there.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
label_name=l2d_gap_20261224
list=results_local/l2d_gap/code_set_gap_recompute_v4.txt
if [[ "${1:-}" == submit ]]; then
  source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/env.sh"
  cd "${KN_DIR}"
  sha256sum --quiet -c "${list}" || { echo "refused: the code differs from ${list}" >&2; exit 1; }
  echo "hash list ${list} sha256 $(sha256sum "${list}" | awk '{print $1}')"
  name=kn2_l2d_gaprc_compare
  queued="$(squeue -h -u "$(id -un)" -t all --name="${name}" -o '%i %T')" || { echo "refused: squeue failed" >&2; exit 1; }
  [[ -z "${queued}" ]] || { echo "refused: a job named ${name} is in the queue" >&2; exit 1; }
  add_hours="$HOME"/submit_hourly_add_hours.sh
  [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor is missing" >&2; exit 1; }
  logd="results_hpc/l2d/${label_name}/recompute_log"; mkdir -p "${logd}"
  echo "- $(date +%Y%m%dT%H%M%S) ${name}: 1 task, memory 8G, wall time limit 01:00:00; expected wall under 0.2 h, CPU-h under 0.2" >> log/L2D_hpc_estimates.md
  job="$(sbatch --parsable --qos=xxlarge --time=01:00:00 --mem=8G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
    --output="${KN_DIR}/${logd}/${name}_%j.out" --error="${KN_DIR}/${logd}/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_gap_recompute_compare_job_Ver2.sh")"
  [[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
  printf '%s\t%s\t%s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${name}" | tee -a "${logd}/jobs.tsv"
  mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=kn2_l2d_gaprc_addhours --output="${KN_DIR}/${logd}/monitor_${job}_%j.out" \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "submit the monitor of job ${job} by hand" >&2; exit 3; }
  printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logd}/jobs.tsv"
  exit 0
fi

kn_hpc="${SLURM_SUBMIT_DIR:?run me through: submit}"
source "${kn_hpc}/hpc/env.sh" || exit 1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
sha256sum --quiet -c "${list}" || { echo "refused: the code differs from ${list}" >&2; exit 1; }
label="${KN_DIR}/results_hpc/l2d/${label_name}"
mine="${label}/recompute_u1"; theirs="${label}/score_u1"
names=R/kn_l2d_gap_recompute_names_Ver3.tsv; flag=R/kn_l2d_gap_recompute_names_flag_Ver3.tsv
echo "d77f70504d31c3b75e36ad9ffea2c48add35ae537c75a225b2e2fe31750cc747  ${theirs}/gap_manifest.tsv" | sha256sum --quiet -c - || { echo "refused: the scorer's manifest differs" >&2; exit 1; }
awk -F'\t' 'NR > 1 { print $2 "  " $1 }' "${theirs}/gap_manifest.tsv" | (cd "${theirs}" && sha256sum --quiet -c -) || { echo "refused: a scorer file differs from its manifest" >&2; exit 1; }
echo "## static check"; bash scripts/kn_static_check.sh "${names}" "${flag}" hpc/l2d_gap_recompute_compare_job_Ver2.sh
out="${mine}/compare_output_Ver2.txt"
[[ ! -e "${out}" ]] || { echo "refused: ${out} exists" >&2; exit 1; }
{
  for type in number word; do
    part="${mine}/names_${type}_Ver2.tsv"
    [[ ! -e "${part}" ]] || { echo "refused: ${part} exists" >&2; exit 1; }
    awk -F'\t' -v t="${type}" '/^#/ || $1 == "table" || $1 ~ /^@/ || $5 == t' "${names}" > "${part}"
    echo "## ${type}s"
    kn_rscript R/kn_l2d_gap_recompute_Ver2.R compare --mine "${mine}" --theirs "${theirs}" --names "${part}"
  done
  echo "## failures flag"
  kn_rscript R/kn_l2d_gap_recompute_Ver2.R compare --mine "${mine}" --theirs "${theirs}" --names "${KN_DIR}/${flag}"
} > "${out}"
cat "${out}"
echo "compare_output sha256 $(sha256sum "${out}" | awk '{print $1}')"
echo "## second draw: words that depend on the draw (set, quantity)"
awk -F'\t' 'NR == 1 { for (i = 1; i <= NF; i++) c[$i] = i; next } { n++; if ($c["depends_on_draw"] == 1) { d++; print $c["set"], $c["quantity"] } } END { print "count", d + 0, "of", n }' "${mine}/second_draw.tsv"
