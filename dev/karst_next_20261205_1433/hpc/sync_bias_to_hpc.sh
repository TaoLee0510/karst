#!/usr/bin/env bash
# Copy the bias arm's files to the HPC (key login). Run on the Mac by the main session, never by a package. A new file: hpc/sync_to_hpc.sh is not edited and not used for these files.
#   DRY=1 bash hpc/sync_bias_to_hpc.sh     compare with the HPC and list what would be copied (it connects, it writes nothing)
# What is copied: every file that design/tables/manifest_bias.tsv lists (the new R files, the new hpc/ scripts, the table, and the inputs, which are only compared) and manifest_bias.tsv itself.
# Three rules (BIAS_ARM.md 6.4):
#   (1) only files that are ABSENT on the HPC are copied (rsync --ignore-existing as well);
#   (2) a file is never overwritten with other content: an existing file with the same sha256 is skipped; one with other content stops the sync, naming it, and NOTHING is copied
#       (a bias file that must be replaced after a correction is replaced by the main session by hand, when no dataset_bias job runs, with a line in its log);
#   (3) the sync is refused only while a dataset_bias job (kn_dataset_bias*, running or pending) runs from the destination, as hpc/queue_check_bias_remote.sh counts. It may run while
#       the fair data-set array runs: it adds files that no code hash of a fair task lists and changes none.
# NOTE: the existing hpc/sync_to_hpc.sh copies hpc/ without --update, so it would overwrite a bias script that was corrected by hand on the HPC with the Mac copy. A hand correction on the HPC is therefore
# made on the Mac copy too, before any run of hpc/sync_to_hpc.sh. (That sync is refused while a bias job runs: hpc/queue_check_remote.sh counts every kn_* job.)
# The destination is hpc/study_path.sh (KN_HPC_STUDY_DIR). After the sync the main session checks the population code hash and the manifests (PLAN_Ver4.md 19); the commands are printed.
# Test mode: KN_BIAS_SYNC_LOCAL_DEST=<folder> lets a local folder play the HPC (no ssh, no queue check).
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "${here}/hpc/study_path.sh"
HOST="${KN_HPC_HOST}"; DEST="${KN_HPC_STUDY_DIR}"; LOCAL="${KN_BIAS_SYNC_LOCAL_DEST:-}"
OLDDIR="$(dirname "${KN_HPC_RESULTS_IN%/}")"
[[ -n "${LOCAL}" || "${DEST%/}" != "${OLDDIR}" || "${KN_ALLOW_SYNC_TO_OLD:-0}" == 1 ]] || { echo "refused: the destination ${DEST} is the old study folder; set KN_ALLOW_SYNC_TO_OLD=1 only on purpose" >&2; exit 1; }
cd "${here}"
mf=design/tables/manifest_bias.tsv
[[ -s "${mf}" ]] || { echo "refused: ${mf} is missing (build it with design/tables/kn_make_bias_tables.R)" >&2; exit 1; }
list="$(mktemp)"; trap 'rm -f "${list}" "${list}".*' EXIT
awk -F'\t' 'NR > 1 { print $2 }' "${mf}" > "${list}"; echo "${mf}" >> "${list}"; sort -u "${list}" -o "${list}"
lsha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'; else shasum -a 256 "$1" | awk '{print $1}'; fi; }
while read -r f; do [[ -f "${f}" ]] || { echo "refused: the manifest lists ${f}, which does not exist" >&2; exit 1; }; done < "${list}"
# the remote part: for every listed file print "<file><TAB><sha256 or ABSENT>" (the destination's view). Runs in DEST over ssh, or in the local test folder.
mkremote() { { echo 'cd "$1" || exit 3'; echo 'S=sha256sum; command -v sha256sum >/dev/null 2>&1 || S="shasum -a 256"'
  echo 'for f in \'; sed 's/$/ \\/' "${list}"; echo ' ; do if [ -e "$f" ]; then printf "%s\t%s\n" "$f" "$($S "$f" | cut -d" " -f1)"; else printf "%s\tABSENT\n" "$f"; fi; done'; } > "$1"; }
mkremote "${list}.r"
view() {
  if [[ -n "${LOCAL}" ]]; then mkdir -p "${LOCAL}"; bash "${list}.r" "${LOCAL}"
  else ssh "${HOST}" "bash -s -- '${DEST}'" < "${list}.r"; fi
}
if [[ -z "${LOCAL}" ]]; then   # rule 3: the queue (never assume "nothing runs")
  answer="$(ssh "${HOST}" "bash -s -- '${DEST}' '${HOST%@*}'" < "${here}/hpc/queue_check_bias_remote.sh" 2>/dev/null | grep -E '^(COUNT [0-9]+|ERR .*)$' | tail -1 || true)"
  case "${answer}" in
    "COUNT 0") ;;
    COUNT\ *) echo "refused: ${answer#COUNT } dataset_bias job(s) run or wait from ${DEST}" >&2; exit 1 ;;
    ERR\ *) echo "refused: ${answer#ERR } (the queue of the HPC must be readable and every dataset_bias job must show its folder)" >&2; exit 1 ;;
    *) echo "refused: could not read the queue on the HPC (no answer)" >&2; exit 1 ;;
  esac
fi
view > "${list}.v"
[[ "$(wc -l < "${list}.v")" -eq "$(wc -l < "${list}")" ]] || { echo "refused: the destination's answer is incomplete" >&2; exit 1; }
: > "${list}.absent"; : > "${list}.same"; : > "${list}.conflict"
while IFS=$'\t' read -r f h; do
  if [[ "${h}" == ABSENT ]]; then echo "${f}" >> "${list}.absent"
  elif [[ "${h}" == "$(lsha "${f}")" ]]; then echo "${f}" >> "${list}.same"
  else echo "${f}" >> "${list}.conflict"; fi
done < "${list}.v"
if [[ -s "${list}.conflict" ]]; then
  echo "refused: these files exist on the destination with OTHER content; nothing is copied (rule 2):" >&2; sed 's/^/  /' "${list}.conflict" >&2; exit 1
fi
echo "already there with the same content: $(wc -l < "${list}.same"); to copy (absent): $(wc -l < "${list}.absent")"
sed 's/^/  copy /' "${list}.absent"
[[ "${DRY:-0}" == 1 ]] && { echo "DRY=1: nothing copied"; exit 0; }
[[ -s "${list}.absent" ]] || { echo "nothing to copy"; exit 0; }
opts=(-a --ignore-existing --partial --files-from="${list}.absent")
if [[ -n "${LOCAL}" ]]; then rsync "${opts[@]}" . "${LOCAL}/"; else rsync "${opts[@]}" . "${HOST}:${DEST}/"; fi
view > "${list}.v2"
while IFS=$'\t' read -r f h; do [[ "${h}" == "$(lsha "${f}")" ]] || { echo "FAIL: ${f} on the destination differs after the copy" >&2; exit 1; }; done < "${list}.v2"
echo "synced: every listed file is on the destination with the local content"
cat <<MSG
Next, on the HPC (PLAN_Ver4.md 19), from ${DEST}:
  population code hash: source hpc/env.sh && kn_load_hpc && kn_rscript R/kn_code_hash.R population      (must equal the logged array's, ba31a2c2... on 2026-12-07)
  data-set code hash:   kn_rscript R/kn_code_hash.R dataset                                               (d352b427...)
  manifests:            hpc/submit_bias.sh checks every row of manifest.tsv and manifest_bias.tsv at each submission
MSG
