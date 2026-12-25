#!/usr/bin/env bash
# Hash the image once (a few minutes; run as a Slurm job or on a login node) and write log/sif_verified.txt.
#   sbatch --qos=small --time=01:00:00 --mem=2G hpc/verify_sif.sh
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# Under sbatch this script runs from Slurm's spool folder, so env.sh is looked up in the folder the job was submitted from (KN_DIR). That must be the folder this
# script was submitted FROM: Slurm's own record of the job (scontrol show job: Command=<the script as typed>) is compared with the submit folder; if the job
# is a Slurm job and its Command cannot be read, or it belongs to another folder (sbatch NEW/hpc/x.sh typed while standing in the old folder), the job stops.
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
if [[ -n "${SLURM_JOB_ID:-}" ]]; then
  # scontrol can fail for a moment on a busy controller: ask up to KN_SCONTROL_TRIES (5) times, KN_SCONTROL_PAUSE (10) seconds apart, before refusing
  kn_cmd=""
  for kn_try in $(seq 1 "${KN_SCONTROL_TRIES:-5}"); do
    kn_cmd="$(scontrol show job "${SLURM_JOB_ID}" 2>/dev/null | tr ' ' '\n' | sed -n 's/^Command=//p' | head -1)" || true
    [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] && break
    echo "scontrol check ${kn_try}: Command=${kn_cmd:-none}; trying again in ${KN_SCONTROL_PAUSE:-10} s" >&2
    [[ "${kn_try}" -lt "${KN_SCONTROL_TRIES:-5}" ]] && sleep "${KN_SCONTROL_PAUSE:-10}"
  done
  [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] || { echo "refused: the script this job was submitted from cannot be read from Slurm (Command=${kn_cmd:-none})" >&2; exit 1; }
  [[ "$(cd "$(dirname "${kn_cmd}")/.." && pwd -P)" == "$(cd "${kn_hpc}" && pwd -P)" ]] || { echo "refused: ${kn_cmd} was submitted from ${kn_hpc}, which is another study folder; cd to the folder of the script first" >&2; exit 1; }
fi
source "${kn_hpc}/hpc/env.sh" || exit 1
mkdir -p "${KN_DIR}/log"
sha=$(sha256sum "${KN_SIF}" | awk '{print $1}')
[[ "${sha}" == "${KN_SIF_SHA256_EXPECTED}" ]] || { echo "image hash ${sha} is not the freeze's ${KN_SIF_SHA256_EXPECTED}" >&2; exit 1; }
printf '%s\n%s\n' "${sha}" "$(stat -c '%s %Y' "${KN_SIF}")" > "${KN_DIR}/log/sif_verified.txt"
echo "image verified: ${sha}"
