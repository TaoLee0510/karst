#!/usr/bin/env bash
# Copy the study's code and tables to the HPC (key login). Run on the Mac by the main session or C7, never by a package.
#   DRY=1 bash hpc/sync_to_hpc.sh     list what would be copied
# (version 4.1: design/seed_check/out_v4 and kn_seed_check_v4.R are copied too; they are inputs of design/tables/manifest.tsv.)
# Copies R/, landscape/code, landscape/hpc, design/tables (without dry/), hpc/, isolation/SEALED.tsv, the rate-pilot note and its amendment. No result, no library
# (built on the HPC), no real-data file. Deletes nothing there.
# The destination is hpc/study_path.sh (KN_HPC_STUDY_DIR). The sync is refused while a kn_* job of the user RUNS FROM THE DESTINATION FOLDER (squeue's working
# folder, resolved with pwd -P on the HPC, equal to or below the destination): the code hash of a running array must not change. Jobs of another study folder
# (the old folder's arrays) do not block it. The old study folder itself is refused as a destination unless KN_ALLOW_SYNC_TO_OLD=1. If the queue cannot be read, or the folder of a kn_* job cannot be read, the sync is refused.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "${here}/hpc/study_path.sh"
HOST="${KN_HPC_HOST}"
DEST="${KN_HPC_STUDY_DIR}"
# the old study folder is the parent of the old results (KN_HPC_RESULTS_IN): a sync into it needs an explicit KN_ALLOW_SYNC_TO_OLD=1 (also checked on the HPC after resolving links)
OLDDIR="$(dirname "${KN_HPC_RESULTS_IN%/}")"; ALLOW_OLD="${KN_ALLOW_SYNC_TO_OLD:-0}"
[[ "${DEST%/}" != "${OLDDIR}" || "${ALLOW_OLD}" == 1 ]] || { echo "refused: the destination ${DEST} is the old study folder; set KN_ALLOW_SYNC_TO_OLD=1 only on purpose" >&2; exit 1; }
opts=(-az --partial --exclude='.DS_Store' --exclude='*.o' --exclude='*.so')
[[ "${DRY:-0}" == 1 ]] && opts+=(--dry-run -v)
if [[ "${DRY:-0}" != 1 ]]; then
  # a non-login ssh has no squeue on its PATH: the remote part sources the profile first (never assume "nothing runs"). It prints "COUNT n" or "ERR reason".
  answer="$(ssh "${HOST}" "bash -s -- '${DEST}' '${HOST%@*}' '${OLDDIR}' '${ALLOW_OLD}'" < "${here}/hpc/queue_check_remote.sh" 2>/dev/null | grep -E '^(COUNT [0-9]+|ERR .*)$' | tail -1 || true)"
  case "${answer}" in
    "COUNT 0") ;;
    COUNT\ *) echo "refused: ${answer#COUNT } kn_* job(s) run from ${DEST}; the code hash of a running array must not change" >&2; exit 1 ;;
    ERR\ *) echo "refused: ${answer#ERR } (the queue of the HPC must be readable and every kn_* job must show its folder)" >&2; exit 1 ;;
    *) echo "refused: could not read the queue on the HPC (no answer)" >&2; exit 1 ;;
  esac
fi
[[ "${DRY:-0}" == 1 ]] || ssh "${HOST}" "mkdir -p ${DEST}/log ${DEST}/logs ${DEST}/results"
cd "${here}"
rsync "${opts[@]}" --relative R/kn_guard.R R/kn_tables_lib.R R/kn_build.R R/kn_task_common.R R/kn_population_task.R R/kn_dataset_task.R \
  R/kn_tables_v4.R R/kn_rules_v4.R R/kn_replay.R R/kn_missing.R R/kn_resources.R R/kn_timing.R R/kn_check_matched_scale.R R/kn_rate_pilot_report.R R/kn_boot_guard.R R/kn_code_hash.R R/kn_pilot_lib.R R/kn_pilot_report.R R/kn_span_precheck.R R/kn_shared_snapshots.R R/kn_k1_pick.R R/kn_sideline_lit4_report.R "${HOST}:${DEST}/"
rsync "${opts[@]}" --relative landscape/code landscape/hpc isolation/SEALED.tsv hpc "${HOST}:${DEST}/"
rsync "${opts[@]}" --update --exclude='dry' --exclude='dry_v4' --relative design/tables design/seed_check/out design/seed_check/out_v4 design/seed_check/kn_seed_check_v4.R cards/DESIGN_RANGES.tsv cards/salehi_timepoint_summary.tsv design/RATE_PILOT.md design/RATE_PILOT_AMENDMENT_1.md design/RATE_PILOT_AMENDMENT_2.md "${HOST}:${DEST}/"
# every file that any manifest hashes (inputs and outputs of design/tables/manifest.tsv and design/tables/rate_pilot/manifest.tsv, e.g. design/seed_check/kn_seed_check.R):
# the HPC checks the hashes at submission, so the files must be there. A listed file that does not exist here stops the sync.
list="$(mktemp)"; trap 'rm -f "${list}"' EXIT
for m in design/tables/manifest.tsv design/tables/rate_pilot/manifest.tsv; do [[ -f "${m}" ]] && awk -F'\t' 'NR > 1 { print $2 }' "${m}" >> "${list}"; done
sort -u "${list}" -o "${list}"
while read -r f; do [[ -f "${f}" ]] || { echo "refused: a manifest lists ${f}, which does not exist" >&2; exit 1; }; done < "${list}"
rsync "${opts[@]}" --update --files-from="${list}" . "${HOST}:${DEST}/"
