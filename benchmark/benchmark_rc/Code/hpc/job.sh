#!/usr/bin/env bash
# One Slurm job or array task of benchmark_rc inside the image:
#   Rscript <BENCH_SCRIPT> <arguments>
# BENCH_SCRIPT is relative to BENCH_HOME. Arguments: BENCH_ARGS (space
# separated, '+' for an empty one is not supported) for a single job; for an
# array task, data row SLURM_ARRAY_TASK_ID (0-based) of TASK_FILE (line id + 2,
# header on line 1), as one tab-separated argument list.
#
# The task key is the script, the argument list and the alfak build, so a
# task keeps its seed whatever its row number (Code/env/env.sh bench_rscript).
# An image that does not start is retried, up to 5 times.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${BENCH_HOME:?}/Code/env/env.sh"
script="${BENCH_HOME}/${BENCH_SCRIPT:?}"
if [[ -n "${TASK_FILE:-}" ]]; then
  id=${SLURM_ARRAY_TASK_ID:?}
  line=$(sed -n "$(( id + 2 ))p" "${TASK_FILE}")
  [[ -n "${line}" ]] || { echo "No task ${id} in ${TASK_FILE}" >&2; exit 2; }
  # one argument per tab-separated field, empty fields kept (read -a with IFS=tab would merge them)
  mapfile -t script_args < <(printf '%s\n' "${line}" | tr '\t' '\n')
else
  read -r -a script_args <<< "${BENCH_ARGS:-}"
fi
# A replay of one task (single job only) passes the original key in RC_REPLAY_KEY;
# inherited by an array task (sbatch --export=ALL), it would give every task one seed.
if [[ -n "${RC_REPLAY_KEY:-}" && -n "${SLURM_ARRAY_TASK_ID:-}" ]]; then
  echo "RC_REPLAY_KEY is set in an array task; refusing" >&2; exit 2
fi
export RC_TASK_KEY="${RC_REPLAY_KEY:-${BENCH_SCRIPT}|${script_args[*]}|alfak=${ALFAK:-dev}}"
for h in "${BENCH_HOME}" "$(realpath -m "${BENCH_HOME}")"; do RC_TASK_KEY="${RC_TASK_KEY//"${h}/"/}"; done
echo "Host $(hostname)  job ${SLURM_JOB_ID:-NA} task ${SLURM_ARRAY_TASK_ID:-NA}  ${BENCH_SCRIPT}  alfak ${ALFAK:-dev}  $(date --iso-8601=seconds)"
echo "Task key: ${RC_TASK_KEY}"
echo "CPU: $(grep -m1 '^model name' /proc/cpuinfo | sed 's/.*: //')"
for attempt in 1 2 3 4 5; do
  status=0; started=$(date +%s)
  CONTAINER_PWD="${BENCH_HOME}" bench_rscript "${script}" "${script_args[@]}" || status=$?
  [[ ${status} -ne 0 && ( ${status} -eq 127 || $(( $(date +%s) - started )) -lt 30 ) && ${attempt} -lt 5 ]] || break
  echo "image did not start on $(hostname) (attempt ${attempt}); trying again" >&2; sleep 30
done
[[ ${status} -eq 0 ]] || exit "${status}"
echo "Finished $(date --iso-8601=seconds)"
