#!/usr/bin/env bash
# Ver3 of l2d_cpl_build_job_Ver2.sh (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a. Changed lines carry `L2D_C.6afix`: three builds (the reference pair, the patched pair, and the measure kernel,
# finding 5) by R/kn_l2d_cpl_build_Ver2.R, which takes absolute destinations (finding 1: the relative folder names of this script reached utils::tar() after setwd() on RED);   # L2D_C.6afix
# a build that is complete (its code folder holds BUILD.tsv) is kept and skipped, a partial folder (a job that was killed) is refused with its name; a failed build removes its own folders.   # L2D_C.6afix
# The job body of hpc/l2d_cpl_build_Ver3.sh (sbatch, qos xxlarge, job kn2_l2d_cpl_build), in the form of hpc/l2d_s6_job_Ver3.sh: env.sh from the submit directory, kn_load_hpc and kn_verify_sif, then kn_rscript from KN_DIR.   # L2D_C.6afix
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
l2d_cpl_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a library folder of stage C is never overwritten)" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# state of one build: complete (the code folder holds BUILD.tsv, which is written last), absent, or partial (something exists, the build did not finish)   # L2D_C.6afix
l2d_cpl_state() { local c="$1" l="${2:-}"; if [[ -f "${KN_DIR}/${c}/BUILD.tsv" && ( -z "${l}" || -d "${KN_DIR}/${l}/rvsim" ) ]]; then echo complete; elif [[ ! -e "${KN_DIR}/${c}" && ( -z "${l}" || ! -e "${KN_DIR}/${l}" ) ]]; then echo absent; else echo partial; fi; }   # L2D_C.6afix
s_ref="$(l2d_cpl_state lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim)"; s_new="$(l2d_cpl_state lib_l2d_cpl_code lib_l2d_cpl_rvsim)"; s_meas="$(l2d_cpl_state lib_l2d_cpl_measure)"   # L2D_C.6afix
if [[ "${s_ref}" == partial || "${s_new}" == partial || "${s_meas}" == partial ]]; then   # L2D_C.6afix
  echo "refused: a partial folder of a failed or killed build exists (reference ${s_ref}, patched ${s_new}, measure ${s_meas}); remove it by hand (rm -r on the lib_l2d_cpl_* folders that have no BUILD.tsv) and submit again" >&2; exit 1   # L2D_C.6afix
fi   # L2D_C.6afix
echo "l2d cpl job ${SLURM_JOB_ID:-local} (build): R/kn_l2d_cpl_build_Ver2.R: reference ${s_ref}, patched ${s_new}, measure ${s_meas} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"   # L2D_C.6afix
st=0
if [[ "${s_ref}" == absent ]]; then kn_rscript R/kn_l2d_cpl_build_Ver2.R --reference lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim || st=$?; fi   # L2D_C.6afix
if [[ ${st} -eq 0 && "${s_new}" == absent ]]; then kn_rscript R/kn_l2d_cpl_build_Ver2.R lib_l2d_cpl_code lib_l2d_cpl_rvsim || st=$?; fi   # L2D_C.6afix
if [[ ${st} -eq 0 && "${s_meas}" == absent ]]; then kn_rscript R/kn_l2d_cpl_build_Ver2.R --measure lib_l2d_cpl_measure || st=$?; fi   # L2D_C.6afix
if [[ ${st} -eq 0 ]]; then
  mkdir -p log/L2d_cpl
  done_file="log/L2d_cpl/build_done_${SLURM_JOB_ID:-local}.txt"
  { echo "build finished $(date '+%Y-%m-%dT%H:%M:%S%z')"
    l2d_cpl_sha lib_l2d_cpl_code/BUILD.tsv lib_l2d_cpl_code/SOURCES_ORIGINAL.tsv lib_l2d_cpl_code/SOURCES_PATCHED.tsv lib_l2d_cpl_ref_code/BUILD.tsv lib_l2d_cpl_ref_code/SOURCES_ORIGINAL.tsv \
      lib_l2d_cpl_rvsim/rvsim/sources.tsv lib_l2d_cpl_ref_rvsim/rvsim/sources.tsv lib_l2d_cpl_measure/BUILD.tsv R/kn_l2d_cpl_landscape.patch R/kn_l2d_cpl_measure.cpp; } > "${done_file}"   # L2D_C.6afix
  cat "${done_file}"
fi
echo "l2d cpl job: exit ${st}"
exit "${st}"
