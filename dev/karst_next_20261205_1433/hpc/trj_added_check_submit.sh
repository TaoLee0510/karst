#!/usr/bin/env bash
# trj_added_check_submit.sh -- submit the one compute-node job of step 7.2 (brief briefs/TRJ_7_2.md). Form of trj_local/step3_3b/est2_submit.sh (not edited).
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/trj_added_check_submit.sh OUTNAME RFILE [--mem TIER]"'
# One job, qos xxlarge, 12:00:00, one CPU, 128G (ladder 128G 256G 512G 1000G), one add-hours monitor (qos small, 3 days).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; study="$(cd "${here}/.." && pwd)"; source "${study}/hpc/env.sh"
outname="${1:?usage: trj_added_check_submit.sh OUTNAME RFILE [--mem TIER]}"; rfile="${2:?RFILE}"; shift 2
mem=128G
while [[ $# -gt 0 ]]; do case "$1" in --mem) mem="${2:?}"; shift 2 ;; *) echo "unknown option $1" >&2; exit 2 ;; esac; done
case "${mem}" in 128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier of the ladder" >&2; exit 1 ;; esac
[[ "${outname}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: OUTNAME" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ ! -e "trj_local/step7_2/${outname}" ]] || { echo "refused: trj_local/step7_2/${outname} exists (never overwritten)" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
mkdir -p trj_local/step7_2/slurm
export KN_AC_OUT="trj_local/step7_2/${outname}" KN_AC_R="${rfile}"
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name=kn2_trj_acheck \
  --output="${KN_DIR}/trj_local/step7_2/slurm/acheck_%j.out" --error="${KN_DIR}/trj_local/step7_2/slurm/acheck_%j.err" --export=ALL \
  "${KN_DIR}/hpc/trj_added_check.sh")
now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
echo "job ${job} submitted ${now_s}, mem ${mem}, out ${KN_AC_OUT}, R ${KN_AC_R}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
echo "monitor ${monitor} of ${job}"
