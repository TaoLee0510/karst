# Identity of the code and the image, recorded with every fit (rc_task_info(),
# Code/common/repro.R). Sourced by Code/rc/rc_env.sh, Code/env/env.sh and
# Code/review/env/round_env.sh. On the login node (no SLURM_JOB_ID), when
# jobs are submitted:
#   RC_CODE_HASH   sha256 of the manifest of Code/ (path and sha256 of every
#                  .R .sh .cpp .h .py .tsv file); the manifest is kept in
#                  Results/00_provenance/code_manifests/<hash>.tsv
#   RC_SIF_SHA256  sha256 of the image (computed once, cached by size and
#                  modification time in Results/00_provenance/sif_sha256.txt)
# and the mirror of Code/rc under Results/rc/work/Code gains links for files
# added since it was built (rc_container_rscript runs scripts there). Jobs
# inherit both values through sbatch --export=ALL. Code used by an array is
# not changed while the array runs (DECISIONS.md, 2026-12-03); the hash shows
# which code was submitted.
bench_identity() {  # HOME_DIR SIF
  [[ -z "${SLURM_JOB_ID:-}" ]] || return 0
  local home="$1" sif="$2" prov="$1/Results/00_provenance" m h stamp
  mkdir -p "${prov}/code_manifests"
  m=$(cd "${home}" && find Code -type f \( -name '*.R' -o -name '*.sh' -o -name '*.cpp' -o -name '*.h' -o -name '*.py' \
        -o -name '*.tsv' \) -not -path '*/env/lib/*' -not -path '*/env/src/*' -print0 | LC_ALL=C sort -z | xargs -0 sha256sum)
  h=$(printf '%s\n' "${m}" | sha256sum | cut -c1-64)
  [[ -s "${prov}/code_manifests/${h}.tsv" ]] || printf '%s\n' "${m}" > "${prov}/code_manifests/${h}.tsv"
  export RC_CODE_HASH="${h}"
  if [[ -n "${sif}" && -e "${sif}" ]]; then
    stamp=$(stat -c '%s %Y' "${sif}")
    if [[ -s "${prov}/sif_sha256.txt" && "$(sed -n 2p "${prov}/sif_sha256.txt")" == "${stamp}" ]]; then
      RC_SIF_SHA256=$(sed -n 1p "${prov}/sif_sha256.txt")
    else
      RC_SIF_SHA256=$(sha256sum "${sif}" | cut -c1-64)
      printf '%s\n%s\n' "${RC_SIF_SHA256}" "${stamp}" > "${prov}/sif_sha256.txt"
    fi
    export RC_SIF_SHA256
  fi
  # the Code/rc mirror: links for files added after it was built (existing links are kept)
  local farm="${home}/Results/rc/work/Code" v
  if [[ -d "${farm}" ]]; then
    for v in "${home}/Code/rc"/*; do [[ "$(basename "${v}")" == env ]] || cp -rsn "${v}" "${farm}/" 2>/dev/null || true; done
  fi
}
