#!/usr/bin/env bash
# Ver2 of l2d_cpl_build_job.sh (which is unchanged), fix round of step C.3: the job body of hpc/l2d_cpl_build_Ver2.sh (sbatch, qos xxlarge, job
# kn2_l2d_cpl_build), in the form of hpc/l2d_s6_job_Ver3.sh: env.sh from the submit directory, kn_load_hpc and kn_verify_sif, then kn_rscript from KN_DIR.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
l2d_cpl_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a library folder of stage C is never overwritten)" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim; do
  [[ ! -e "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} exists (never overwritten)" >&2; exit 1; }
done
echo "l2d cpl job ${SLURM_JOB_ID:-local} (build): R/kn_l2d_cpl_build.R twice, reference and patched ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0
kn_rscript R/kn_l2d_cpl_build.R --reference lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim || st=$?
if [[ ${st} -eq 0 ]]; then kn_rscript R/kn_l2d_cpl_build.R lib_l2d_cpl_code lib_l2d_cpl_rvsim || st=$?; fi
if [[ ${st} -eq 0 ]]; then
  mkdir -p log/L2d_cpl
  done_file="log/L2d_cpl/build_done_${SLURM_JOB_ID:-local}.txt"
  { echo "build finished $(date '+%Y-%m-%dT%H:%M:%S%z')"
    l2d_cpl_sha lib_l2d_cpl_code/BUILD.tsv lib_l2d_cpl_code/SOURCES_ORIGINAL.tsv lib_l2d_cpl_code/SOURCES_PATCHED.tsv lib_l2d_cpl_ref_code/BUILD.tsv lib_l2d_cpl_ref_code/SOURCES_ORIGINAL.tsv \
      lib_l2d_cpl_rvsim/rvsim/sources.tsv lib_l2d_cpl_ref_rvsim/rvsim/sources.tsv R/kn_l2d_cpl_landscape.patch; } > "${done_file}"
  cat "${done_file}"
fi
echo "l2d cpl job: exit ${st}"
exit "${st}"
