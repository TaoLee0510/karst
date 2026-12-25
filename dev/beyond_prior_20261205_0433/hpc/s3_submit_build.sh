#!/usr/bin/env bash
# Submit the lib_s3 build job with the maintenance guard (a build of 1 h must end 30 min before the maintenance, or start after it).
#   bash hpc/s3_submit_build.sh        (BP_DRY=1 with BP_SIMULATION=1 prints the command only)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/s3_env.sh"; source "${here}/s3_lib_batch.sh"
bp_refuse_if_simulation dry || exit 1
bp_guard_job "${BP_BUILD_SECONDS:-3600}" || exit 1
cmd=(sbatch --parsable --qos=xxlarge --time=01:00:00 --mem=8G --cpus-per-task=1 --exclude="${BP_EXCLUDE}" "${BP_DIR}/hpc/s3_build_libs.sh")
if [[ "${BP_DRY:-0}" == 1 ]]; then echo "[dry] ${cmd[*]}"; exit 0; fi
bp_load_hpc; mkdir -p "${S3_DIR}/logs"; "${cmd[@]}"
