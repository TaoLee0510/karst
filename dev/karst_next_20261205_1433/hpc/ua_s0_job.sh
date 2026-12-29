#!/usr/bin/env bash
# ua_s0_job.sh -- line UA, steps 0.2 and 0.3: one compute-node job that runs R/kn_ua_inventory.R or R/kn_ua_split.R (reads stored records, writes counts and tables; no engine, no score, no fit).
# Follows hpc/l2d_gap_start_share_job_Ver2.sh (sha256 3a7b6b27494d92aaeed41f2e641119dedd8ac92cc5800474d423892f9401295a). 1 CPU, 16G, qos xxlarge, 12 h at most, its own add-hours monitor (qos small, 3 days).
#   Submit (login node; submits only, no R there):
#     bash hpc/ua_s0_job.sh --submit inventory|split [--dry-run]
#   Output: results_hpc/ua/ua_s0_20261225/{inventory,split} (never overwritten); log/ua/jobs.tsv, log/ua/slurm/, log/UA_hpc_estimates.md.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
label="results_hpc/ua/ua_s0_20261225"
own=(R/kn_ua_lib.R R/kn_ua_inventory.R R/kn_ua_split.R hpc/ua_s0_job.sh)

# the split refuses to run while the inventory is incomplete or a count is not equal
counts_equal() {
  local f="${label}/inventory/ua_inventory_counts.tsv"
  [[ -s "${label}/inventory/ua_inventory_manifest.tsv" && -s "${f}" ]] || return 1
  awk -F'\t' 'NR==1{for(i=1;i<=NF;i++) if($i=="equal") c=i; next} {n++; if($c!="yes") bad=1} END{exit (!c || !n || bad)}' "${f}"
}

if [[ "${1:-}" == "--submit" ]]; then
  part="${2:-}"; dry=0; [[ "${3:-}" == "--dry-run" ]] && dry=1
  [[ "${part}" == "inventory" || "${part}" == "split" ]] || { echo "usage: ua_s0_job.sh --submit inventory|split [--dry-run]" >&2; exit 2; }
  kn_load_hpc; kn_verify_sif
  cd "${KN_DIR}"
  name="kn2_ua_s0_${part}"
  [[ ! -e "${label}/${part}" || -z "$(ls -A "${label}/${part}")" ]] || { echo "refused: ${label}/${part} is not empty (never overwritten)" >&2; exit 1; }
  [[ "${part}" != "split" ]] || counts_equal || { echo "refused: the inventory is missing or its counts are not all equal" >&2; exit 1; }
  add_hours="$HOME"/submit_hourly_add_hours.sh
  [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor is missing" >&2; exit 1; }
  stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/ua"; mkdir -p "${logd}/submissions" "${logd}/slurm"
  slog="${logd}/submissions/${stamp}__s0_${part}.txt"
  { echo "# ua_s0_job --submit ${part} ${stamp}"; sha256sum "${own[@]}"; bash scripts/kn_static_check.sh "${own[@]}"; } > "${slog}" 2>&1 || { echo "refused: the static check failed; see ${slog}" >&2; cat "${slog}" >&2; exit 1; }
  if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
  if [[ "${part}" == "inventory" ]]; then est="about 1 to 3 h wall, 1 CPU (1 to 3 CPU-hours), 16G"; else est="minutes, 1 CPU (under 0.2 CPU-hours), 16G"; fi
  echo "${stamp} ${name}: 1 task, ${est}, limit 12:00:00 (not measured)" >> log/UA_hpc_estimates.md
  job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem=16G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
    --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL,UA_PART="${part}" "${KN_DIR}/hpc/ua_s0_job.sh")
  echo "job ${job} ${name} mem 16G time 12:00:00" >> "${slog}"
  [[ -f "${logd}/jobs.tsv" ]] || printf 'stamp\tjob_id\tname\tmonitor_id\n' > "${logd}/jobs.tsv"
  if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
    printf '%s\t%s\t%s\t%s\n' "${stamp}" "${job}" "${name}" "FAILED" >> "${logd}/jobs.tsv"
    echo "monitor FAILED of ${job}" >> "${slog}"; cat "${slog}"
    echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted." >&2; exit 3
  fi
  printf '%s\t%s\t%s\t%s\n' "${stamp}" "${job}" "${name}" "${monitor}" >> "${logd}/jobs.tsv"
  echo "monitor ${monitor} of ${job}" >> "${slog}"; cat "${slog}"
  exit 0
fi

# ---- the job ----
part="${UA_PART:?UA_PART is not set: submit with --submit}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
unset APPTAINERENV_R_LIBS
if [[ "${part}" == "inventory" ]]; then script=R/kn_ua_inventory.R; args=(--out "${label}/inventory")
else counts_equal || { echo "refused: the inventory's counts are not all equal" >&2; exit 1; }; script=R/kn_ua_split.R; args=(--inventory "${label}/inventory" --out "${label}/split"); fi
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R R/kn_ua_lib.R "${script}" 2>&1)" || st2=$?
echo "split-guard check: exit ${st2}"; echo "${out2}"
[[ ${st2} -eq 0 && "${out2}" == *"scanned 2 R file"* ]] || { echo "refused: the split-guard check failed or did not scan the files" >&2; exit 1; }
echo "ua_s0 ${part} job ${SLURM_JOB_ID:-local}: ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
sha256sum "${own[@]}"
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "ua_s0 ${part} job: exit ${st}"
exit "${st}"
