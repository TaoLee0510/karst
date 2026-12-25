#!/usr/bin/env bash
# L2D_C.F3 (begin; replaces lines 2-18 of the original; header)
# hpc/l2d_cpl_fc_prep.sh -- one compute-node preparation job of a forecast-side array submission of stage C of line L2d (hpc/l2d_cpl_fc_submit.sh; step C.F3; design/D2d_COUPLING_FC_r4.md 6, 7).
# A MARKED COPY of hpc/l2d_s6_fc_prep_Ver4.sh (stage 6's, sha256 35d8f44233564161363a042a62b7812fdd7c197d503fba34cfe9d3d97e7539a6, the version in code_set_s6_v6.txt). Every change is marked `L2D_C.F3`; every other line is the original's.
# Every R helper of the submission runs here, none on the login node (HPC rule of 2026-12-13). It writes plain text files into KN_PREP_DIR and nothing else; the submitter reads them with the shell and decides. The folder must lie under
# log/L2d_cpl/submissions/. Changes: the file names are stage C's; the method of the array (KN_PREP_METHOD: karst, ref_true_landscape or ref_neutral) goes into the code hash call and into the check of the task list; for a reference
# method the PATCHED simulators of stage C are the ones the code-hash call loads (the plug-in loads them for a reference: RVSIM_LIB = lib_l2d_cpl_rvsim, KN_CPL_CODE = lib_l2d_cpl_code); the units step takes its hash from
# R/kn_l2d_cpl_fc_units.R --code-hash.
#   hash.out/hash.err/hash.exit      the code hash of the array (R/kn_l2d_cpl_fc_task.R --code-hash forecast METHOD PLUGINS, or R/kn_l2d_cpl_fc_units.R --code-hash)
#   static.out/static.exit           scripts/kn_static_check.sh (perl) on the files of the job and the code files named by the hash
#   guard.out/guard.exit/guard.expected  R/kn_split_guard_check.R on the R files; the number of files that must be scanned (the checker's exact-name skip list subtracted)
#   list.out/list.err/list.exit      the task numbers of the table through the split guard (R/kn_e4_task_list.R), or the list the submitter gave
#   pieces.out/pieces.err/pieces.exit the array pieces below 100,000 indices and 4,000 characters (R/kn_run2_arrays.R; forecast: checked against the table)
# Environment (--export=ALL): KN_PREP_STEP (forecast|units), KN_PREP_TABLE, KN_PREP_LIST (may be empty), KN_PREP_PLUGINS, KN_PREP_METHOD, KN_PREP_DIR, KN_PREP_OWN (the job's own files, space-separated),
# KN_PREP_CHECK (more files, space-separated, may be empty) and the library settings of the submitter (APPTAINERENV_R_LIBS, KN_BIND_RO, KN_EXTRA_ALLOWED).
# L2D_C.F3 (end)
# L2D_C.F4_fix: hpc/l2d_cpl_fc_prep_Ver3.sh is the fix round of hpc/l2d_cpl_fc_prep.sh (the first version stays): the Ver2 R scripts and plug-in file; KN_PREP_LIST now comes through the exported environment of the submitter (audit 19).   # L2D_C.F4_fix2
source /etc/profile >/dev/null 2>&1 || true
set -uo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_PREP_STEP:?}" "${KN_PREP_TABLE:?}" "${KN_PREP_DIR:?}" "${KN_PREP_OWN:?}"
[[ "${KN_PREP_STEP}" == forecast || "${KN_PREP_STEP}" == units ]] || { echo "refused: KN_PREP_STEP" >&2; exit 1; }
[[ "${KN_PREP_DIR}" == "${KN_DIR}/log/L2d_cpl/submissions/"* ]] || { echo "refused: KN_PREP_DIR is not under log/L2d_cpl/submissions" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
out="${KN_PREP_DIR}"; mkdir -p "${out}"
plugins="${KN_PREP_PLUGINS:-R/kn_l2d_cpl_fc_plugins_Ver3.R}"   # L2D-FC change   # L2D-S6 change   # L2D_C.F3   # L2D_C.F4_fix   # L2D_C.F4_fix2
# L2D_C.F3 (begin; inserted before line 30 of the original; patched simulators for a reference method)
# L2D_C.F3: a reference method loads the patched simulators of stage C already in the code-hash call (the plug-in does it for a reference)
if [[ "${KN_PREP_METHOD:-karst}" == ref_true_landscape || "${KN_PREP_METHOD:-karst}" == ref_neutral ]]; then
  for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing (the patched simulators of stage C)" >&2; exit 1; }; done
  KN_LIB="${KN_DIR}/lib_l2d_cpl_rvsim"; export APPTAINERENV_KN_CPL_CODE="${KN_DIR}/lib_l2d_cpl_code"
fi
# L2D_C.F3 (end)
if [[ "${KN_PREP_STEP}" == units ]]; then st=0; kn_rscript R/kn_l2d_cpl_fc_units_Ver3.R --code-hash > "${out}/hash.out" 2> "${out}/hash.err" || st=$?   # L2D-FC change   # L2D-FC fix S-4c   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix   # L2D_C.F3   # L2D_C.F4_fix   # L2D_C.F4_fix2
else st=0; kn_rscript R/kn_l2d_cpl_fc_task_Ver3.R --code-hash forecast "${KN_PREP_METHOD:-karst}" "${plugins}" > "${out}/hash.out" 2> "${out}/hash.err" || st=$?; fi   # L2D-FC change   # L2D-S6 change   # L2D_C.F3   # L2D_C.F4_fix   # L2D_C.F4_fix2
echo "${st}" > "${out}/hash.exit"
code_files=()
if [[ "${KN_PREP_STEP}" == forecast && ${st} -eq 0 ]]; then while read -r tag f; do [[ "${tag}" == code_file ]] && code_files+=("${f}"); done < "${out}/hash.out"; fi
IFS=' ' read -r -a own <<< "${KN_PREP_OWN}"
paths=("${own[@]}"); [[ "${KN_PREP_STEP}" == forecast ]] && paths+=("${plugins}"); paths+=(${code_files[@]+"${code_files[@]}"})
if [[ -n "${KN_PREP_CHECK:-}" ]]; then IFS=' ' read -r -a more <<< "${KN_PREP_CHECK}"; paths+=("${more[@]}"); fi
mapfile -t paths < <(printf '%s\n' "${paths[@]}" | awk '!seen[$0]++')
r_paths=(); for p in "${paths[@]}"; do if [[ -d "${p}" || "${p}" == *.R || "${p}" == *.r ]]; then r_paths+=("${p}"); fi; done
st=0; bash scripts/kn_static_check.sh "${paths[@]}" > "${out}/static.out" 2>&1 || st=$?; echo "${st}" > "${out}/static.exit"
st=0; kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" > "${out}/guard.out" 2>&1 || st=$?; echo "${st}" > "${out}/guard.exit"
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
n_skip=0; n_files=0
for p in "${r_paths[@]}"; do if [[ -f "${p}" ]]; then n_files=$((n_files + 1)); if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; fi; done
echo $(( n_files - n_skip )) > "${out}/guard.expected"
list="${KN_PREP_LIST:-}"
if [[ -z "${list}" ]]; then
  st=0; kn_rscript R/kn_e4_task_list.R "${KN_PREP_TABLE}" > "${out}/list.out" 2> "${out}/list.err" || st=$?; echo "${st}" > "${out}/list.exit"
  list="$(sed -n 's/^all //p' "${out}/list.out")"
else echo "all ${list}" > "${out}/list.out"; echo 0 > "${out}/list.exit"; fi
st=0
if [[ -z "${list}" ]]; then echo "no list" > "${out}/pieces.err"; : > "${out}/pieces.out"; st=1
elif [[ "${KN_PREP_STEP}" == forecast ]]; then kn_rscript R/kn_run2_arrays.R "${list}" "${KN_PREP_TABLE}" forecast "${KN_PREP_METHOD:-karst}" > "${out}/pieces.out" 2> "${out}/pieces.err" || st=$?   # L2D_C.F3
else kn_rscript R/kn_run2_arrays.R "${list}" > "${out}/pieces.out" 2> "${out}/pieces.err" || st=$?; fi
echo "${st}" > "${out}/pieces.exit"
echo "done" > "${out}/prep.done"
exit 0
