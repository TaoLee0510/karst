#!/usr/bin/env bash
# Copy the frozen tables, the active set and the pilot reports back from the HPC to the Mac (run on the Mac), so that the Mac tables
# are the ones the production arrays used. Never run by a package.   DRY=1 bash hpc/pull_freeze.sh
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "${here}/hpc/study_path.sh"
HOST="${KN_HPC_HOST}"
SRC="${KN_HPC_STUDY_DIR}"
opts=(-az --partial --exclude='.DS_Store'); [[ "${DRY:-0}" == 1 ]] && opts+=(--dry-run -v)
rsync "${opts[@]}" --exclude='dry' "${HOST}:${SRC}/design/tables/" "${here}/design/tables/"
mkdir -p "${here}/results_hpc/pilot"
rsync "${opts[@]}" --include='*/' --include='*.tsv' --include='*.md' --include='*.txt' --exclude='*' "${HOST}:${SRC}/results/pilot/" "${here}/results_hpc/pilot/"
