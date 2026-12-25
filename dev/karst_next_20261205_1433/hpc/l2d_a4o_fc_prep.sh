#!/usr/bin/env bash
# L2D-A4o change (begin; replaces lines 2-18 of the original)
# l2d_a4o_fc_prep.sh -- one compute-node preparation job of a forecast array submission (hpc/l2d_a4o_fc_submit.sh): code hash, static checks, task list and array pieces.
# A MARKED COPY of hpc/l2d_s6_fc_prep_Ver4.sh (sha256 35d8f44233564161363a042a62b7812fdd7c197d503fba34cfe9d3d97e7539a6). Every change is marked `L2D-A4o change` (one line, or a block between
# `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's. Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3, 8.4.
# Environment (--export=ALL): KN_PREP_STEP (forecast), KN_PREP_TABLE, KN_PREP_LIST, KN_PREP_METHOD, KN_PREP_PLUGINS, KN_PREP_DIR, KN_PREP_OWN, KN_PREP_CHECK (may be empty) and the library settings of the submitter.
# It writes plain files under KN_PREP_DIR: hash.out/err/exit, static.out/exit, guard.out/exit/expected, list.out/err/exit, pieces.out/err/exit, prep.done.
# L2D-A4o change (end)
source /etc/profile >/dev/null 2>&1 || true
set -uo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_PREP_STEP:?}" "${KN_PREP_TABLE:?}" "${KN_PREP_DIR:?}" "${KN_PREP_OWN:?}"
# L2D-A4o change (begin; replaces lines 24-25 of the original)
[[ "${KN_PREP_STEP}" == forecast ]] || { echo "refused: KN_PREP_STEP" >&2; exit 1; }
: "${KN_PREP_METHOD:?}"
[[ "${KN_PREP_DIR}" == "${KN_DIR}/log/L2d_a4/submissions/"* ]] || { echo "refused: KN_PREP_DIR is not under log/L2d_a4/submissions" >&2; exit 1; }
# L2D-A4o change (end)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
out="${KN_PREP_DIR}"; mkdir -p "${out}"
# L2D-A4o change (begin; replaces lines 29-31 of the original)
plugins="${KN_PREP_PLUGINS:-R/kn_l2d_a4o_fc_plugins.R}"
st=0; kn_rscript R/kn_l2d_a4o_fc_task.R --code-hash forecast "${KN_PREP_METHOD}" "${plugins}" > "${out}/hash.out" 2> "${out}/hash.err" || st=$?
# L2D-A4o change (end)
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
# L2D-A4o change (begin; replaces lines 53-54 of the original)
elif [[ "${KN_PREP_STEP}" == forecast ]]; then kn_rscript R/kn_run2_arrays.R "${list}" "${KN_PREP_TABLE}" forecast "${KN_PREP_METHOD}" > "${out}/pieces.out" 2> "${out}/pieces.err" || st=$?
else echo "no step" > "${out}/pieces.err"; st=1; fi
# L2D-A4o change (end)
echo "${st}" > "${out}/pieces.exit"
echo "done" > "${out}/prep.done"
exit 0
