#!/usr/bin/env bash
# Copy the stage-2 code to the HPC study folder (step SYNC2-prep; for SYNC-2, PLAN_Ver5 11.3 phase 2.2). Run on the Mac by the main session or by SYNC-2.
#   DRY=1 bash hpc/run2_sync.sh                         list what would be copied (with the local sha256) and run `rsync --dry-run -v` AGAINST THE HOST
#                                                       (one ssh connection; with --checksum the HPC hashes the files it already has; nothing is written;
#                                                       NO queue check). Use LIST_ONLY=1 for a list with no ssh and no rsync at all.
#   bash hpc/run2_sync.sh                               queue guard, copy, then the sha256 list of both sides
#   LIST_ONLY=1 bash hpc/run2_sync.sh > FILE            only print the local "sha256  path" list (no ssh, no rsync): the EXPECT file
#   EXPECT=FILE bash hpc/run2_sync.sh                   FILE = lines "sha256  path"; the local list must equal it EXACTLY (same files, same hashes; a file
#                                                       not in FILE, a file of FILE not local, or an empty FILE is refused) before anything is copied
#   ADD_ONLY=1 EXPECT=FILE bash hpc/run2_sync.sh       ADD-ONLY MODE (fix round 2, main-session ruling 2026-12-12 12:25 on audit R4): the list is the paths of FILE (lines
#                                                       "sha256  path", e.g. log/SYNC2_prep_work/expected_sha256_add1.txt), not the fixed list below; the local files must equal FILE
#                                                       exactly. It copies only the files that do NOT exist on the HPC (the sha256 read there says MISSING); a file that exists there with the
#                                                       same bytes is skipped; a file that exists there with other bytes is REFUSED and named (exit 1, nothing copied). It never overwrites
#                                                       and never deletes (rsync --ignore-existing as well). NO queue refusal (allowed while this study's arrays run: such a file is in no
#                                                       running array's code hash only if the caller has checked that; the mode only guarantees no existing file changes). After the copy the
#                                                       sha256 of every file of the list is read on the HPC and paired with the local one BY PATH; any difference or missing file: exit 1.
#                                                       The stage-1 PREREQ files are not looked at. The full mode (no ADD_ONLY) keeps the queue refusal unchanged.
# Copied (only these; nothing is deleted on the HPC):
#   R/kn_run2_*  R/kn_e2_*  R/kn_d2_*  R/kn_measures.R  R/kn_forecast_measures.R  R/kn_split_guard*.R
#   their tests: R/tests/test_kn_{run2,e2,d2,measures,forecast_measures,split_guard}.R  R/tests/test_{run2,d2,alfak}_*.sh
#   hpc/run2_*  hpc/d2_*  hpc/alfak_build_github.sh
#   patches/ (all files)
#   build/d2/src_db9893c/ (the karst db9893c export), build/d2/EXPORT.sha256, build/d2/make_src_d2.sh, build/d2/d2_build_common.sh
#   design/RECORD_SPEC.md  design/D1_MEASURES.md  design/E1_FORECAST_MEASURES.md  scripts/kn_static_check.sh  isolation/SEALED.tsv
# NOT copied: any file under log/ (above all log/gate_d2_identity.txt: the HPC writes its own gate with hpc/d2_identity.sh), any result,
# any library (the Mac libraries under build/), build/d2/stages, build/d2/src_d2, and no task table (the HPC rebuilds the tables with
# R/kn_run2_make_tables.R). A list that holds such a file is refused (exit 1) before anything is sent.
# Queue guard (fix round 1, audit F4): hpc/run2_queue_check_remote.sh, sent through ssh, counts the user's jobs named kn_*, kn2_* or run2_* whose
# working folder is the destination or below it; any such job (or an unreadable queue) refuses. (hpc/queue_check_remote.sh counts kn_* only and is not changed.) The old study folder is refused as destination unless KN_ALLOW_SYNC_TO_OLD=1.
# After the copy: the sha256 of every copied file is computed on both sides and printed (local list, remote list, verdict); any difference
# or missing file: exit 1. Also checked (read only, not copied): the files stage 1 put there that the table rebuild and the truth step read
# (PREREQ list below: 25 files) must equal the Mac's; set SKIP_PREREQ=1 to skip this. The list is also written to log/run2_sync/<time>.tsv (Mac side).
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "${here}/hpc/study_path.sh"
HOST="${KN_HPC_HOST}"; DEST="${KN_HPC_STUDY_DIR}"
OLDDIR="$(dirname "${KN_HPC_RESULTS_IN%/}")"; ALLOW_OLD="${KN_ALLOW_SYNC_TO_OLD:-0}"
[[ "${DEST%/}" != "${OLDDIR}" || "${ALLOW_OLD}" == 1 ]] || { echo "refused: the destination ${DEST} is the old study folder; set KN_ALLOW_SYNC_TO_OLD=1 only on purpose" >&2; exit 1; }
sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
cd "${here}"

# remote_hashes: stdin = file names (one per line); prints "<sha256 or MISSING>  <path>" for each, computed on the HPC by `bash -s` (the loop and the list
# are the script text; a banner or other text on stdout of the login is dropped, only lines of exactly that form are kept)
remote_hashes() {
  local names; names="$(cat)"
  { printf '%s\n' "cd '${DEST}' || exit 1" 'while IFS= read -r f; do if [ -f "$f" ]; then h=$( (sha256sum "$f" 2>/dev/null || shasum -a 256 "$f") | cut -d" " -f1 ); printf "%s  %s\n" "$h" "$f"; else printf "MISSING  %s\n" "$f"; fi; done <<'"'"'KN_LIST_END'"'"'' "${names}" 'KN_LIST_END'; } \
    | ssh "${HOST}" "bash -s" 2>/dev/null | grep -E '^([0-9a-f]{64}|MISSING)  .+$' || true
}

# pair_report LOCAL REMOTE TSV: pairs the two "sha256  path" lists BY PATH (a path the remote list does not hold reads ABSENT), prints "local12 remote12 same|DIFFERENT path"
# and writes the tsv; returns 1 if any path is not "same"
pair_report() {
  awk 'NR == FNR { r[$2] = $1; next }
       { h = ($2 in r) ? r[$2] : "ABSENT"; printf "%s  %s  %s  %s\n", substr($1, 1, 12), substr(h, 1, 12), ($1 == h ? "same" : "DIFFERENT"), $2 }' "$2" "$1" | tee "${1}.pairs"
  { printf 'sha256_local\tsha256_remote\tpath\n'
    awk 'NR == FNR { r[$2] = $1; next } { printf "%s\t%s\t%s\n", $1, (($2 in r) ? r[$2] : "ABSENT"), $2 }' "$2" "$1"; } > "$3"
  ! grep -q ' DIFFERENT  ' "${1}.pairs"
}

# ---- the list --------------------------------------------------------------------------------------------------------------------------
list="$(mktemp)"; rawl="$(mktemp)"; trap 'rm -f "${list}" "${rawl}" "${list}.sha" "${list}.remote" "${list}.prereq" "${list}.expect" "${list}.sha.sorted" "${list}.sha.pairs" "${list}.remote.pairs" "${list}.tocopy" "${list}.tocopy.f"' EXIT
add_glob() { local g f n=0; for g in "$@"; do for f in ${g}; do [[ -f "${f}" ]] && { echo "${f}" >> "${rawl}"; n=$((n + 1)); }; done; done; [[ ${n} -gt 0 ]] || { echo "refused: nothing matches $*" >&2; exit 1; }; }
add_file() { local f; for f in "$@"; do [[ -f "${f}" ]] || { echo "refused: ${f} does not exist" >&2; exit 1; }; echo "${f}" >> "${rawl}"; done; }
if [[ "${ADD_ONLY:-0}" == 1 ]]; then
  [[ -n "${EXPECT:-}" ]] || { echo "refused: ADD_ONLY=1 needs EXPECT=<file of 'sha256  path' lines> (it is the add-only list)" >&2; exit 1; }
  [[ -s "${EXPECT}" ]] || { echo "refused: the EXPECT file ${EXPECT} does not exist or is empty" >&2; exit 1; }
  awk 'NF { print $2 }' "${EXPECT}" | LC_ALL=C sort -u > "${rawl}"
  while IFS= read -r f; do
    case "${f}" in /*|..|../*|*/../*) echo "refused: the add-only list holds a path that is not inside the study: ${f}" >&2; exit 1 ;; esac
    [[ -f "${f}" ]] || { echo "refused: ${f} does not exist" >&2; exit 1; }
  done < "${rawl}"
else
shopt -s nullglob
add_glob 'R/kn_run2_*.R' 'R/kn_e2_*.R' 'R/kn_d2_*.R' 'R/kn_split_guard*.R'
add_file R/kn_measures.R R/kn_forecast_measures.R
add_file R/tests/test_kn_run2.R R/tests/test_kn_e2.R R/tests/test_kn_d2.R R/tests/test_kn_measures.R R/tests/test_kn_forecast_measures.R R/tests/test_kn_split_guard.R
add_glob 'R/tests/test_run2_*.sh' 'R/tests/test_d2_*.sh' 'R/tests/test_alfak_*.sh'
add_glob 'hpc/run2_*' 'hpc/d2_*'
add_file hpc/alfak_build_github.sh
while IFS= read -r f; do echo "${f}" >> "${rawl}"; done < <(find patches build/d2/src_db9893c -type f ! -name .DS_Store ! -name '*.o' ! -name '*.so' | LC_ALL=C sort)
add_file build/d2/EXPORT.sha256 build/d2/make_src_d2.sh build/d2/d2_build_common.sh
add_file design/RECORD_SPEC.md design/D1_MEASURES.md design/E1_FORECAST_MEASURES.md scripts/kn_static_check.sh isolation/SEALED.tsv
shopt -u nullglob
fi
LC_ALL=C sort -u "${rawl}" > "${list}"
# the list must hold no log file, result, library, gate, table output or Mac build
bad="$(grep -E '^(log/|results|results_|lib_|build/lib_|build/d2/(lib_|stages|src_d2|edits))|gate_|\.rds$|(^|/)tasks_run2_|run2_tables_' "${list}" || true)"
[[ -z "${bad}" ]] || { echo "refused: the list holds files that are never copied:" >&2; echo "${bad}" >&2; exit 1; }
n="$(wc -l < "${list}" | tr -d ' ')"
while IFS= read -r f; do printf '%s  %s\n' "$(sha "${f}")" "${f}"; done < "${list}" > "${list}.sha"

if [[ -n "${EXPECT:-}" ]]; then
  [[ -f "${EXPECT}" ]] || { echo "refused: EXPECT file ${EXPECT} does not exist" >&2; exit 1; }
  [[ -s "${EXPECT}" ]] || { echo "refused: the EXPECT file ${EXPECT} is empty" >&2; exit 1; }
  awk 'NF { print $1 "  " $2 }' "${EXPECT}" | LC_ALL=C sort > "${list}.expect"; LC_ALL=C sort "${list}.sha" > "${list}.sha.sorted"
  ex="$(diff "${list}.expect" "${list}.sha.sorted" || true)"
  [[ -z "${ex}" ]] || { echo "refused: the local list is not exactly the EXPECT list ('<' = only in EXPECT or another hash, '>' = only local or another hash):" >&2; echo "${ex}" >&2; exit 1; }
  echo "EXPECT: the local list of ${n} file(s) equals the EXPECT list exactly"
fi

if [[ "${LIST_ONLY:-0}" == 1 ]]; then cat "${list}.sha"; exit 0; fi   # LIST_ONLY=1: print the "sha256  path" list (usable as EXPECT) and stop; no ssh, no rsync
opts=(-a --partial --checksum --exclude='.DS_Store' --exclude='*.o' --exclude='*.so')
# add-only: no --partial (a truncated file must never stay under its final name), --no-perms (no mode on the HPC is changed), --ignore-existing
[[ "${ADD_ONLY:-0}" == 1 ]] && opts=(-a --no-perms --checksum --ignore-existing --exclude='.DS_Store' --exclude='*.o' --exclude='*.so')
if [[ "${DRY:-0}" == 1 ]]; then
  echo "DRY: ${n} file(s) would be copied to ${HOST}:${DEST}/ (sha256 of the local files):"
  cat "${list}.sha"
  rsync "${opts[@]}" --dry-run -v --files-from="${list}" . "${HOST}:${DEST}/"
  echo "DRY: nothing copied"
  exit 0
fi

# ---- add-only mode: copy what is absent, skip what is equal, refuse what differs; no queue refusal ------------------------------------------------------------
if [[ "${ADD_ONLY:-0}" == 1 ]]; then
  remote_hashes < "${list}" > "${list}.remote"
  [[ -s "${list}.remote" ]] || { echo "refused: no answer from the HPC (the sha256 of the files there could not be read); nothing copied" >&2; exit 1; }
  awk 'NR == FNR { r[$2] = $1; next }
       { h = ($2 in r) ? r[$2] : "NOANSWER"; if (h == "MISSING") print "COPY " $2; else if (h == "NOANSWER") print "NOANSWER " $2; else if (h == $1) print "EQUAL " $2; else print "DIFFERENT " $2 }' "${list}.remote" "${list}.sha" > "${list}.tocopy"
  if grep -q '^NOANSWER ' "${list}.tocopy"; then echo "refused: no answer from the HPC for these file(s); nothing copied:" >&2; grep '^NOANSWER ' "${list}.tocopy" | cut -d' ' -f2- >&2; exit 1; fi
  if grep -q '^DIFFERENT ' "${list}.tocopy"; then
    echo "refused: these file(s) exist on the HPC with other bytes (add-only mode never overwrites); nothing copied:" >&2; grep '^DIFFERENT ' "${list}.tocopy" | cut -d' ' -f2- >&2; exit 1; fi
  nc="$(grep -c '^COPY ' "${list}.tocopy" || true)"; ne="$(grep -c '^EQUAL ' "${list}.tocopy" || true)"
  echo "ADD-ONLY: ${nc} file(s) to copy (absent on the HPC), ${ne} equal there (skipped), 0 different"
  grep '^COPY ' "${list}.tocopy" | cut -d' ' -f2- > "${list}.tocopy.f" || true
  if [[ "${nc}" -gt 0 ]]; then rsync "${opts[@]}" --itemize-changes --files-from="${list}.tocopy.f" . "${HOST}:${DEST}/"; fi
  rm -f "${list}.tocopy.f"
  remote_hashes < "${list}" > "${list}.remote"
  [[ -s "${list}.remote" ]] || { echo "refused (exit 1): no answer from the HPC after the copy" >&2; exit 1; }
  stamp="$(date +%Y%m%d_%H%M%S)"; mkdir -p "${here}/log/run2_sync"
  echo "== sha256 of the ${n} file(s) of the add-only list: local | remote (paired by path) =="
  if ! pair_report "${list}.sha" "${list}.remote" "${here}/log/run2_sync/${stamp}_add.tsv"; then
    echo "refused (exit 1): a file differs on the HPC or is missing; see the list above (log/run2_sync/${stamp}_add.tsv)" >&2; exit 1; fi
  echo "OK: ${n} file(s), every sha256 equal on both sides (log/run2_sync/${stamp}_add.tsv; add-only: ${nc} copied, ${ne} already there)"
  exit 0
fi

# ---- queue guard (kn_*, kn2_* and run2_* jobs; hpc/run2_queue_check_remote.sh) --------------------------------------------------------------------------------------
answer="$(ssh "${HOST}" "bash -s -- '${DEST}' '${HOST%@*}' '${OLDDIR}' '${ALLOW_OLD}'" < "${here}/hpc/run2_queue_check_remote.sh" 2>/dev/null | grep -E '^(COUNT [0-9]+|ERR .*)$' | tail -1 || true)"
case "${answer}" in
  "COUNT 0") ;;
  COUNT\ *) echo "refused: ${answer#COUNT } kn_*, kn2_* or run2_* job(s) run from ${DEST}; the code hash of a running array must not change" >&2; exit 1 ;;
  ERR\ *) echo "refused: ${answer#ERR } (the queue of the HPC must be readable and every kn_* job must show its folder)" >&2; exit 1 ;;
  *) echo "refused: could not read the queue on the HPC (no answer)" >&2; exit 1 ;;
esac

# ---- copy -----------------------------------------------------------------------------------------------------------------------------
ssh "${HOST}" "mkdir -p '${DEST}/log' '${DEST}/logs' '${DEST}/results'"
rsync "${opts[@]}" --itemize-changes --files-from="${list}" . "${HOST}:${DEST}/"

# ---- hashes of both sides ---------------------------------------------------------------------------------------------------------------
remote_hashes < "${list}" > "${list}.remote"
[[ -s "${list}.remote" ]] || { echo "refused (exit 1): no answer from the HPC when the sha256 of the copied files was read" >&2; exit 1; }
echo "== sha256 of the ${n} copied file(s): local | remote (paired by path) =="
stamp="$(date +%Y%m%d_%H%M%S)"; mkdir -p "${here}/log/run2_sync"
if ! pair_report "${list}.sha" "${list}.remote" "${here}/log/run2_sync/${stamp}.tsv"; then
  echo "refused (exit 1): a copied file differs on the HPC or is missing; see the list above (log/run2_sync/${stamp}.tsv)" >&2; exit 1
fi
echo "OK: ${n} file(s), every sha256 equal on both sides (log/run2_sync/${stamp}.tsv)"

# ---- prerequisites put there by stage 1 (not copied here) --------------------------------------------------------------------------------
if [[ "${SKIP_PREREQ:-0}" != 1 ]]; then
  pre=(hpc/env.sh hpc/study_path.sh hpc/queue_check_remote.sh R/kn_boot_guard.R R/kn_guard.R R/kn_rules_v4.R design/tables/datasets.tsv design/tables/populations.tsv
       R/kn_task_common.R R/kn_tables_lib.R R/kn_tables_v4.R R/kn_build.R design/tables/datasets_bias.tsv design/tables/landscapes.tsv
       landscape/code/sim/sim_api.R landscape/code/sim/landscape/kn_landscape.R landscape/code/sim/landscape/landscape.R landscape/code/sim/landscape/landscape.h
       landscape/code/sim/landscape/landscape_eval.cpp landscape/code/sim/abm_karst/abm.cpp landscape/code/sim/abm_alfak/extensions.patch
       landscape/code/sim/abm_alfak/speed_B.patch landscape/code/expansion/families/params/nk.tsv landscape/code/expansion/families/params/subunit.tsv hpc/verify_sif.sh)
  for f in "${pre[@]}"; do printf '%s  %s\n' "$(sha "${f}")" "${f}"; done > "${list}.prereq"
  printf '%s\n' "${pre[@]}" | remote_hashes > "${list}.remote"
  if cmp -s "${list}.prereq" "${list}.remote"; then echo "PREREQ: ${#pre[@]} stage-1 file(s) on the HPC equal the Mac's"
  else echo "refused (exit 1): stage-1 files on the HPC differ from the Mac's or are missing (run hpc/sync_to_hpc.sh first, or SKIP_PREREQ=1 on purpose):" >&2
       diff "${list}.prereq" "${list}.remote" >&2 || true; exit 1; fi
fi
