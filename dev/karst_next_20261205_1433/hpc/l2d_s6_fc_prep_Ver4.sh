#!/usr/bin/env bash
# l2d_s6_fc_prep_Ver4.sh, step 6.13fix (L2D_6.13fix, 2026-12-20): Ver4 of l2d_s6_fc_prep_Ver3.sh (unchanged); the names of the R scripts that follow the fix of the unit step for data sets planned in one arm only (kn_l2d_s6_fc_units_Ver4.R, kn_l2d_s6_fc_score_Ver4.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D_6.13fix`. L2D_6.13fix
# l2d_s6_fc_prep_Ver3.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver3 of l2d_s6_fc_prep_Ver2.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver2 of hpc/l2d_s6_fc_prep.sh: the fix round of L2D_6.4 after audit 6.5 (log/L2D_6.5.md, briefs/L2D_6.5_fixB.md); hpc/l2d_s6_fc_prep.sh is unchanged. Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: the names of the Ver2 files.   # L2D-S6 fix1
# L2D-S6 change (begin; replaces lines 2-15 of the original: the header)
# hpc/l2d_s6_fc_prep_Ver4.sh -- one compute-node preparation job of a forecast-side array submission of stage 6 of line L2d (hpc/l2d_s6_fc_submit_Ver2.sh; step 6.4, code B; design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 15.2). A MARKED COPY of   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
# hpc/l2d_fc_prep_Ver3.sh (stage 4's, sha256 d4872394205bda4e828e6023214bd85c578f904063090fd610710748d293df4e, the version in force). Every change is marked `L2D-S6 change`; every other line is the original's. Every R helper of the
# submission runs here, none on the login node (HPC rule of 2026-12-13). It writes plain text files into KN_PREP_DIR and nothing else; the submitter reads them with the shell and decides. The folder must lie under log/L2d_s6/submissions/
# (the copy refuses any other folder). Changes: the file names are stage 6's, the prepare folder is log/L2d_s6/submissions/<time>__fc_prep, the units step takes its hash from R/kn_l2d_s6_fc_units_Ver4.R --code-hash, the default plug-in   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
# is R/kn_l2d_s6_fc_plugins.R.
#   hash.out/hash.err/hash.exit      the code hash of the array (R/kn_l2d_s6_fc_task.R --code-hash forecast karst PLUGINS, or R/kn_l2d_s6_fc_units_Ver4.R --code-hash)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   static.out/static.exit           scripts/kn_static_check.sh (perl) on the files of the job and the code files named by the hash
#   guard.out/guard.exit/guard.expected  R/kn_split_guard_check.R on the R files; the number of files that must be scanned (the checker's exact-name skip list subtracted)
#   list.out/list.err/list.exit      the task numbers of the table through the split guard (R/kn_e4_task_list.R), or the list the submitter gave
#   pieces.out/pieces.err/pieces.exit the array pieces below 100,000 indices and 4,000 characters (R/kn_run2_arrays.R; forecast: checked against the table)
# Environment (--export=ALL): KN_PREP_STEP (forecast|units), KN_PREP_TABLE, KN_PREP_LIST (may be empty), KN_PREP_PLUGINS, KN_PREP_DIR, KN_PREP_OWN (the job's own files, space-separated),
# KN_PREP_CHECK (more files, space-separated, may be empty) and the library settings of the submitter (APPTAINERENV_R_LIBS, KN_BIND_RO, KN_EXTRA_ALLOWED).
# L2D-S6 change (end)
source /etc/profile >/dev/null 2>&1 || true
set -uo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_PREP_STEP:?}" "${KN_PREP_TABLE:?}" "${KN_PREP_DIR:?}" "${KN_PREP_OWN:?}"
[[ "${KN_PREP_STEP}" == forecast || "${KN_PREP_STEP}" == units ]] || { echo "refused: KN_PREP_STEP" >&2; exit 1; }
[[ "${KN_PREP_DIR}" == "${KN_DIR}/log/L2d_s6/submissions/"* ]] || { echo "refused: KN_PREP_DIR is not under log/L2d_s6/submissions" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
out="${KN_PREP_DIR}"; mkdir -p "${out}"
plugins="${KN_PREP_PLUGINS:-R/kn_l2d_s6_fc_plugins.R}"   # L2D-FC change   # L2D-S6 change
if [[ "${KN_PREP_STEP}" == units ]]; then st=0; kn_rscript R/kn_l2d_s6_fc_units_Ver4.R --code-hash > "${out}/hash.out" 2> "${out}/hash.err" || st=$?   # L2D-FC change   # L2D-FC fix S-4c   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
else st=0; kn_rscript R/kn_l2d_s6_fc_task.R --code-hash forecast karst "${plugins}" > "${out}/hash.out" 2> "${out}/hash.err" || st=$?; fi   # L2D-FC change   # L2D-S6 change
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
elif [[ "${KN_PREP_STEP}" == forecast ]]; then kn_rscript R/kn_run2_arrays.R "${list}" "${KN_PREP_TABLE}" forecast karst > "${out}/pieces.out" 2> "${out}/pieces.err" || st=$?
else kn_rscript R/kn_run2_arrays.R "${list}" > "${out}/pieces.out" 2> "${out}/pieces.err" || st=$?; fi
echo "${st}" > "${out}/pieces.exit"
echo "done" > "${out}/prep.done"
exit 0
