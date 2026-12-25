#!/usr/bin/env bash
# Serial replay of rows of a task table into a separate folder (identity check I1, small replays). Run as a Slurm
# job, never on the login node:
#   sbatch --qos=xxlarge --time=04:00:00 --mem=8G --cpus-per-task=1 --exclude="${BP_EXCLUDE}" --wrap "bash hpc/replay.sh NAME TABLE ROW [ROW ...]"
#   NAME   pre/<name> or post/<name> (letters, digits, underscore): the output goes to ${BP_DIR}/replay/NAME
#   TABLE  task table, relative to BP_DIR (results/step1/tasks_<array>_b<batch>.tsv)
# The cap of batch 1 applies (hpc/run_row_capped.sh): a replay row started before the maintenance stops at 11:25 on 2026-12-08, one started inside it is not run.
# For a replay of many rows use hpc/submit.sh ARRAY --replay NAME --array LIST (one fit per task). The
# container call is bp_rscript() of hpc/env.sh with BP_OUT changed. Rows run one after another; a failed row is
# recorded and the next row runs; the exit status is non-zero if any row failed.
#   I1 (C3): rows of tasks_tbd_base_b1.tsv for the configurations A0 and A1 of the 10 data sets of
#   results/step1/identity/i1_datasets.tsv (at least 3 with convergence code 1): the list of rows is
#   results/step1/identity/i1_rows.tsv.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
BP_HPC_DIR="${BP_HPC_DIR:-/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433/hpc}"
source "${BP_HPC_DIR}/env.sh"; source "${BP_HPC_DIR}/lib_batch.sh"
bp_refuse_if_simulation || exit 1
NAME="${1:?usage: replay.sh NAME TABLE ROW [ROW ...]}"; TABLE="${2:?TABLE}"; shift 2
[[ $# -gt 0 ]] || { echo "no rows" >&2; exit 2; }
[[ "${NAME}" =~ ^(pre|post)/[A-Za-z0-9_]+$ ]] || { echo "refused: NAME '${NAME}' must match ^(pre|post)/[A-Za-z0-9_]+$" >&2; exit 2; }
for row in "$@"; do [[ "${row}" =~ ^[0-9]+$ ]] || { echo "refused: row '${row}' is not a number" >&2; exit 2; }; done
[[ "${TABLE}" =~ ^results/step1/tasks_[A-Za-z_0-9]+\.tsv$ ]] || { echo "refused: TABLE '${TABLE}'" >&2; exit 2; }
bp_load_hpc
bp_verify_sif
cd "${BP_DIR}"
mkdir -p "${BP_DIR}/replay/${NAME}"
export BP_OUT="${BP_DIR}/replay/${NAME}"
failed=0
for row in "$@"; do
  status=0
  # the same cap guard as an array task (AU-13): before the maintenance a row that does not fit before 11:25, or is stopped, is skipped and logged
  bash "${BP_HPC_DIR}/run_row_capped.sh" "${TABLE}" "${row}" || status=$?
  printf '%s\t%s\t%s\t%s\texit %d\n' "$(date --iso-8601=seconds)" "${NAME}" "${TABLE}" "${row}" "${status}" >> "${BP_DIR}/replay/${NAME}/rows.tsv"
  [[ ${status} -eq 0 ]] || failed=$((failed + 1))
done
echo "replay ${NAME}: ${failed} of $# rows failed"
[[ ${failed} -eq 0 ]]
