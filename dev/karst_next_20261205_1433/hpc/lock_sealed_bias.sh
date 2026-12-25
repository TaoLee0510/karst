#!/usr/bin/env bash
# The read lock of the sealed bias results (BIAS_ARM.md 9 point 6, the default; the main session may decide otherwise, with a line in its log). Its own step, run by hand ON THE HPC:
#   bash hpc/lock_sealed_bias.sh lock      only after the sealed pairing check (hpc/pair_check_bias.sh sealed) has exited 0 with both integers equal to the number of sealed rows of the table
#   bash hpc/lock_sealed_bias.sh unlock    gives read permission back, at confirmation
#   bash hpc/lock_sealed_bias.sh status    prints whether a sealed file is readable (no file is opened: a permission test)
# lock: D=${KN_OUT}/datasets_bias/sealed; files first, then the folders from the bottom up, and ONLY the read bit is taken, so folders keep x and file.exists still works
#   (R/kn_missing_bias.R): find "$D" -type f -exec chmod a-r {} + && find "$D" -depth -type d -exec chmod a-r {} \;
# A plain `chmod -R a-r` fails: it closes the top folder first, cannot descend, and leaves the files readable. If the folders lost x, every sealed row would be listed as missing.
# unlock: find needs the read bit of a folder to descend, so it opens one level at a time: top folders first, then the files.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -n "${KN_LOCK_TEST_OUT:-}" ]]; then KN_OUT="${KN_LOCK_TEST_OUT}"; KN_TABLE_FILE="${KN_LOCK_TEST_TABLE:?}"; else source "${here}/env.sh"; KN_TABLE_FILE="${KN_DIR}/design/tables/datasets_bias.tsv"; fi   # KN_LOCK_TEST_*: tests only
mode="${1:?lock|unlock|status}"
D="${KN_OUT}/datasets_bias/sealed"
[[ -d "${D}" ]] || { echo "refused: ${D} does not exist" >&2; exit 1; }
sealed_rows="$(awk -F'\t' 'NR == 1 { for (i = 1; i <= NF; i++) if ($i == "split") c = i; next } $c == "sealed" { n++ } END { print n + 0 }' "${KN_TABLE_FILE}")"
case "${mode}" in
  lock)
    done_file="${KN_OUT}/pair_check/sealed_pair_check_done.txt"
    [[ -s "${done_file}" ]] || { echo "refused: ${done_file} is missing: run hpc/pair_check_bias.sh sealed first (it must exit 0)" >&2; exit 1; }
    IFS=$'\t' read -r n_cmp n_eq _ < "${done_file}"
    [[ "${n_cmp}" == "${sealed_rows}" && "${n_eq}" == "${sealed_rows}" ]] || { echo "refused: the sealed pairing check compared ${n_cmp} and found ${n_eq} equal; the table has ${sealed_rows} sealed rows" >&2; exit 1; }
    find "${D}" -type f -exec chmod a-r {} + && find "${D}" -depth -type d -exec chmod a-r {} \;
    echo "locked: ${D} (files and folders unreadable; folders keep x)" ;;
  unlock)
    while :; do
      bad="$(find "${D}" -type d ! -perm -444 2>/dev/null | head -1 || true)"
      [[ -n "${bad}" ]] || break
      chmod a+r "${bad}"
    done
    find "${D}" -type f -exec chmod a+r {} +
    echo "unlocked: ${D}" ;;
  status)
    n=0; r=0; while IFS= read -r f; do n=$((n + 1)); [[ -r "${f}" ]] && r=$((r + 1)); done < <(find "${D}" -type f 2>/dev/null || true)
    echo "top folder readable: $([[ -r "${D}" ]] && echo yes || echo no); sealed files listed: ${n}; readable: ${r} (a locked folder cannot be listed: 0 is then expected); table sealed rows: ${sealed_rows}" ;;
  *) echo "usage: lock_sealed_bias.sh lock|unlock|status" >&2; exit 2 ;;
esac
