#!/usr/bin/env bash
# One Slurm job or array task of round review_2026_12 inside the image:
#   Rscript <RV_SCRIPT> <arguments>
# RV_SCRIPT is relative to the round's folder. Arguments: RV_ARGS (space
# separated) for a single job; for an array task, data row
# SLURM_ARRAY_TASK_ID (0-based) of TASK_FILE, i.e. line SLURM_ARRAY_TASK_ID + 2
# (header on line 1), passed as one tab-separated argument list. ALFAK=dev|main selects the alfak build (env/round_env.sh).
# An image that does not start is retried, up to 5 times.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${ROUND_HOME:?}/env/round_env.sh"
script="${ROUND_HOME}/${RV_SCRIPT:?}"
if [[ -n "${TASK_FILE:-}" ]]; then
  id=${SLURM_ARRAY_TASK_ID:?}
  line=$(sed -n "$(( id + 2 ))p" "${TASK_FILE}")
  [[ -n "${line}" ]] || { echo "No task ${id} in ${TASK_FILE}" >&2; exit 2; }
  # one argument per tab-separated field, empty fields kept (read -a with IFS=tab would merge them)
  mapfile -t script_args < <(printf '%s\n' "${line}" | tr '\t' '\n')
else
  read -r -a script_args <<< "${RV_ARGS:-}"
fi
# benchmark_rc: an RC_TASK_KEY inherited by an array task (sbatch --export=ALL)
# would give every task one seed; only a single replay job may set it.
if [[ -n "${RC_TASK_KEY:-}" && -n "${SLURM_ARRAY_TASK_ID:-}" ]]; then
  echo "RC_TASK_KEY is set in an array task; refusing" >&2; exit 2
fi
echo "Host $(hostname)  job ${SLURM_JOB_ID:-NA} task ${SLURM_ARRAY_TASK_ID:-NA}  ${RV_SCRIPT}  alfak ${ALFAK:-dev}  $(date --iso-8601=seconds)"
for attempt in 1 2 3 4 5; do
  status=0; started=$(date +%s)
  ROUND_PASS_ENV="${ROUND_PASS_ENV:-}" CONTAINER_PWD="${ROUND_HOME}" round_rscript "${script}" "${script_args[@]}" || status=$?
  [[ ${status} -ne 0 && ( ${status} -eq 127 || $(( $(date +%s) - started )) -lt 30 ) && ${attempt} -lt 5 ]] || break
  echo "image did not start on $(hostname) (attempt ${attempt}); trying again" >&2; sleep 30
done
[[ ${status} -eq 0 ]] || exit "${status}"
echo "Finished $(date --iso-8601=seconds)"
