#!/usr/bin/env bash
# One table job of step E4: R/kn_e4_tables.R. Submitted by hpc/e4_job_submit.sh (not by hand). Environment (--export=ALL):
# KN_E4_JOB_STEP KN_E4_LABEL KN_TABLE KN_E4_ATT KN_E4_CELLS KN_E4_MAP [KN_E4_MISSING_FINAL]. No retry (a table job is rerun by hand).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_E4_JOB_STEP:?}" "${KN_E4_LABEL:?}" "${KN_TABLE:?}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
args=(--step "${KN_E4_JOB_STEP}" --table "${KN_TABLE}" --label "${KN_E4_LABEL}")
[[ -z "${KN_E4_CELLS:-}" ]] || args+=(--cells "${KN_E4_CELLS}")
[[ -z "${KN_E4_ATT:-}" ]] || args+=(--att-table "${KN_E4_ATT}")
[[ -z "${KN_E4_MAP:-}" ]] || args+=(--map "${KN_E4_MAP}")
[[ -z "${KN_E4_MISSING_FINAL:-}" ]] || args+=(--missing-final "${KN_E4_MISSING_FINAL}")   # fix round 1, F4
st=0; kn_rscript R/kn_e4_tables.R "${args[@]}" || st=$?
exit "${st}"
