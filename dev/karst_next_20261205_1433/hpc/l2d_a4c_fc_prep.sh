#!/usr/bin/env bash
# hpc/l2d_a4c_fc_prep.sh -- the one compute-node preparation job of a forecast array submission (hpc/l2d_a4c_fc_submit.sh): code hash, static checks, task list and array pieces.
# Follows hpc/l2d_a4o_fc_prep.sh (sha256 7d1ef37a...); the patched simulators of the neutral method as hpc/l2d_cpl_fc_prep_Ver3.sh does it. Full hashes: log/L2D_A4_2.1a.md.
# Environment (--export=ALL): KN_PREP_TABLE, KN_PREP_LIST (may be empty), KN_PREP_METHOD, KN_PREP_DIR, KN_PREP_OWN and the library settings of the submitter.
# It writes plain files under KN_PREP_DIR: hash.out/err/exit, static.out/exit, guard.out/exit/expected, list.out/err/exit, pieces.out/err/exit, prep.done.
source /etc/profile >/dev/null 2>&1 || true
set -uo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_PREP_TABLE:?}" "${KN_PREP_DIR:?}" "${KN_PREP_OWN:?}" "${KN_PREP_METHOD:?}"
[[ "${KN_PREP_DIR}" == "${KN_DIR}/log/L2d_a4/submissions/"* ]] || { echo "refused: KN_PREP_DIR is not under log/L2d_a4/submissions" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
out="${KN_PREP_DIR}"; mkdir -p "${out}"
plugins=R/kn_l2d_a4c_fc_plugins.R
if [[ "${KN_PREP_METHOD}" == ref_neutral ]]; then KN_LIB="${KN_DIR}/lib_l2d_cpl_rvsim"; export APPTAINERENV_KN_CPL_CODE="${KN_DIR}/lib_l2d_cpl_code"; fi
st=0; kn_rscript R/kn_l2d_a4c_fc_task.R --code-hash forecast "${KN_PREP_METHOD}" "${plugins}" > "${out}/hash.out" 2> "${out}/hash.err" || st=$?
echo "${st}" > "${out}/hash.exit"
IFS=' ' read -r -a paths <<< "${KN_PREP_OWN}"
if [[ ${st} -eq 0 ]]; then while read -r tag f; do if [[ "${tag}" == code_file ]]; then case " ${paths[*]} " in *" ${f} "*) ;; *) paths+=("${f}") ;; esac; fi; done < "${out}/hash.out"; fi
r_paths=(); for p in "${paths[@]}"; do [[ "${p}" != *.R && "${p}" != *.r ]] || r_paths+=("${p}"); done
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
else kn_rscript R/kn_run2_arrays.R "${list}" "${KN_PREP_TABLE}" forecast "${KN_PREP_METHOD}" > "${out}/pieces.out" 2> "${out}/pieces.err" || st=$?; fi
echo "${st}" > "${out}/pieces.exit"
echo "done" > "${out}/prep.done"
exit 0
