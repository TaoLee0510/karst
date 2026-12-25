#!/usr/bin/env bash
# Ver3 (L2D_M1.7_fix2): the file-list check of the patch compares sets of paths, not strings (Ver2 refused a correct patch because of a trailing blank); nothing else changed.
# Build the libraries of stage M1 of line L2d inside the image, on a compute node (step M1.7 writes it; the main session runs it after the audit; design/D2d_RATE_M1_r2.md 3.1, 3.7 E1, E5b, 6).
#   (cd KN_DIR; sbatch --qos=xxlarge --time=01:00:00 --mem=16G --cpus-per-task=1 --job-name=kn2_l2d_m1_build_rate   \
#        --export=ALL,KN_M1_MODE=rate,KN_L2D_PATCH_SHA256=<sha256 of R/kn_l2d_rate.patch>[,KN_L2D_EXPORT_TAR=<tar of db9893c1>,KN_L2D_EXPORT_SHA256=<its sha256>][,KN_L2D_CLONE=<karst clone>] hpc/l2d_m1_build_Ver3.sh)
#   (cd KN_DIR; sbatch --qos=xxlarge --time=01:00:00 --mem=16G --cpus-per-task=1 --job-name=kn2_l2d_m1_build_engine \
#        --export=ALL,KN_M1_MODE=engine,KN_L2D_PATCH_SHA256=<sha256 of R/kn_l2d_m1_engine_Ver2.patch> hpc/l2d_m1_build_Ver3.sh)
# Run from KN_DIR through a login shell (ssh <host> 'bash -lc "cd <study folder> && sbatch ..."'); the build itself runs on a compute node.
#   rate    lib_l2d_rate (karst at db9893c1 plus R/kn_l2d_rate.patch: two files, R/forward-closed-form.R and R/sparse-joint.R) and lib_l2d_rate_base (the same export, unpatched, same flags: the
#           reference of gates 1 and 3). The patched library must hold the marker kn_l2d_rate_patch; every other file equals the export byte for byte.
#   engine  lib_l2d_engine (alfakR f93b2d2 plus R/kn_l2d_m1_engine_Ver2.patch: four files) and lib_l2d_engine_base (the same source, unpatched, same flags: a diagnostic beside gate 7, whose
#           reference is the image's own alfakR). The source is the archive that hpc/alfak_build_github.sh fetch stored (build/alfak_src/alfakR_dev_f93b2d2.tar), checked against its pinned sha256.
#           The patched library must hold the marker kn_l2d_engine_patch and predict_evo(p_chr =).
# Submit with hpc/l2d_m1_job_submit_Ver2.sh build ... (it appends the estimate line first); the estimate line the job writes is a record of the start.
# Both: compiler flags -O2 -ftree-vectorize -march=x86-64 -fno-math-errno (E5b: those of the image's alfakR, hpc/alfak_build_github.sh); a refusal to overwrite a library; one line appended to log/builds.tsv per
# library and a record <library>/<pkg>/L2D_M1_BUILD.tsv. Estimate line before, actual line after (log/L2D_hpc_estimates.md, log/L2D_hpc_actual.md).
#SBATCH --job-name=kn2_l2d_m1_build
#SBATCH --output=logs/l2d_m1_build_%j.out
#SBATCH --error=logs/l2d_m1_build_%j.err
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/l2d_m1_common.sh"
kn_m1_init
mode="${KN_M1_MODE:?KN_M1_MODE must be rate or engine}"
: "${KN_L2D_PATCH_SHA256:?the sha256 of the patch must be given (KN_L2D_PATCH_SHA256)}"
kn_m1_estimate "RECORD at start (the estimate was written before sbatch by hpc/l2d_m1_job_submit_Ver2.sh) kn2_l2d_m1_build_${mode} (job ${SLURM_JOB_ID:-none}): 1 task, memory 16G, wall time limit 01:00:00, CPU hours at most 1 (expected 0.3: two R CMD INSTALL of one package, patched and unpatched)"
command -v patch >/dev/null 2>&1 || { echo "the node has no patch program (needed to make the source)" >&2; exit 1; }
sha() { sha256sum "$1" | awk '{print $1}'; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/kn_m1_build.XXXXXX")"; trap 'rm -rf "${WORK:?}"' EXIT
tree_sha() { (cd "$1" && find "${@:2}" -type f | LC_ALL=C sort | xargs sha256sum | sha256sum | awk '{print $1}'); }
if [[ "${mode}" == rate ]]; then
  commit="db9893c1fbe507201d1d0c5adc1b0d039f932b31"; pkg=karst; patch_file="${KN_DIR}/R/kn_l2d_rate.patch"; marker=kn_l2d_rate_patch
  want_files="R/forward-closed-form.R R/sparse-joint.R "
  lib_p="${KN_DIR}/lib_l2d_rate"; lib_b="${KN_DIR}/lib_l2d_rate_base"
  [[ ! -e "${lib_p}/karst" && ! -e "${lib_b}/karst" ]] || { echo "Refusing to overwrite ${lib_p}/karst or ${lib_b}/karst" >&2; exit 1; }
  mkdir -p "${WORK}/export" "${WORK}/base"
  if [[ -n "${KN_L2D_EXPORT_TAR:-}" ]]; then
    [[ -f "${KN_L2D_EXPORT_TAR}" ]] || { echo "refused: ${KN_L2D_EXPORT_TAR} is not a file" >&2; exit 1; }
    tar_sha="$(sha "${KN_L2D_EXPORT_TAR}")"; [[ -z "${KN_L2D_EXPORT_SHA256:-}" || "${tar_sha}" == "${KN_L2D_EXPORT_SHA256}" ]] || { echo "refused: the export's sha256 ${tar_sha} is not the recorded one" >&2; exit 1; }
    tar -xf "${KN_L2D_EXPORT_TAR}" -C "${WORK}/export"; export_from="tar $(basename "${KN_L2D_EXPORT_TAR}")"
  else
    clone="${KN_L2D_CLONE:-/share/lab_crd/taoli/Project/karst}"
    git -C "${clone}" cat-file -e "${commit}^{commit}" || { echo "refused: ${clone} has no commit ${commit}" >&2; exit 1; }
    git -C "${clone}" archive --format=tar "${commit}" > "${WORK}/export.tar"; tar_sha="$(sha "${WORK}/export.tar")"
    [[ -z "${KN_L2D_EXPORT_SHA256:-}" || "${tar_sha}" == "${KN_L2D_EXPORT_SHA256}" ]] || { echo "refused: the export's sha256 ${tar_sha} is not the recorded one" >&2; exit 1; }
    tar -xf "${WORK}/export.tar" -C "${WORK}/export"; export_from="git archive ${commit} of the karst clone"
  fi
  [[ -f "${WORK}/export/DESCRIPTION" && -d "${WORK}/export/src" && -d "${WORK}/export/R" ]] || { echo "refused: the export holds no package" >&2; exit 1; }
  for f in DESCRIPTION NAMESPACE LICENSE LICENSE.md NEWS.md R src man; do [[ -e "${WORK}/export/${f}" ]] && { cp -a "${WORK}/export/${f}" "${WORK}/base/"; }; done
  mkdir -p "${WORK}/src"; cp -a "${WORK}/base/." "${WORK}/src/"
else
  [[ "${mode}" == engine ]] || { echo "KN_M1_MODE must be rate or engine" >&2; exit 1; }
  commit="f93b2d28550d8a39a9cfff22edf53cf4a50c875a"; pkg=alfakR; patch_file="${KN_DIR}/R/kn_l2d_m1_engine_Ver2.patch"; marker=kn_l2d_engine_patch
  want_files="R/RcppExports.R R/prediction_functions.R src/RcppExports.cpp src/abm_core.cpp "
  lib_p="${KN_DIR}/lib_l2d_engine"; lib_b="${KN_DIR}/lib_l2d_engine_base"
  [[ ! -e "${lib_p}/alfakR" && ! -e "${lib_b}/alfakR" ]] || { echo "Refusing to overwrite ${lib_p}/alfakR or ${lib_b}/alfakR" >&2; exit 1; }
  tarf="${KN_DIR}/build/alfak_src/alfakR_dev_f93b2d2.tar"; pinned=226685aeb0f93d6f9a3a57c89e86a15c9ee236acdb0ce3c84aaafad3b6442f1e
  [[ -f "${tarf}" ]] || { echo "refused: ${tarf} is missing (hpc/alfak_build_github.sh fetch)" >&2; exit 1; }
  tar_sha="$(sha "${tarf}")"; [[ "${tar_sha}" == "${pinned}" ]] || { echo "refused: ${tarf} has sha256 ${tar_sha}, not the pinned ${pinned}" >&2; exit 1; }
  mkdir -p "${WORK}/base" "${WORK}/src"; tar -xf "${tarf}" -C "${WORK}/base"; tar -xf "${tarf}" -C "${WORK}/src"; export_from="build/alfak_src/alfakR_dev_f93b2d2.tar"
  [[ -f "${WORK}/base/DESCRIPTION" ]] || { echo "the archive has no DESCRIPTION at its top" >&2; exit 1; }
fi
patch_sha="$(sha "${patch_file}")"; [[ "${patch_sha}" == "${KN_L2D_PATCH_SHA256}" ]] || { echo "refused: the patch's sha256 ${patch_sha} is not the recorded ${KN_L2D_PATCH_SHA256}" >&2; exit 1; }
# the file list of the patch against the expected one: the two sets of paths, one path per element, sorted, no blank at either end (Ver3: Ver2 compared two strings that differed by a trailing blank)
changed="$(grep -E '^\+\+\+ ' "${patch_file}" | sed -e 's/^+++ b\///' -e 's/[[:space:]].*$//' | LC_ALL=C sort -u)"
expected="$(printf '%s\n' ${want_files} | LC_ALL=C sort -u)"
[[ "${changed}" == "${expected}" ]] || { echo "refused: the patch changes [$(echo ${changed})], not exactly [$(echo ${expected})]" >&2; exit 1; }
(cd "${WORK}/src" && patch -p1 --batch < "${patch_file}" > "${WORK}/patch.log" 2>&1) || { cat "${WORK}/patch.log" >&2; echo "refused: the patch does not apply to the source" >&2; exit 1; }
# every file the patch does not name equals the source, byte for byte
(cd "${WORK}/base" && for f in $(find . -type f | LC_ALL=C sort); do
   f="${f#./}"; case " ${want_files}" in *" ${f} "*) continue ;; esac
   [[ "$(sha "${f}")" == "$(sha "${WORK}/src/${f}")" ]] || { echo "refused: ${f} differs from the source although the patch does not name it" >&2; exit 1; }
 done)
base_tree="$(tree_sha "${WORK}/base" .)"; patched_tree="$(tree_sha "${WORK}/src" .)"
echo "source ${mode}: ${export_from} (tar sha256 ${tar_sha}), patch ${patch_sha}, source tree ${base_tree}, patched tree ${patched_tree}"
for which in patched base; do
  if [[ "${which}" == patched ]]; then s="${WORK}/src"; lib="${lib_p}"; ps="${patch_sha}"; else s="${WORK}/base"; lib="${lib_b}"; ps="none"; fi
  kn_m1_install "${s}" "${lib}" "${pkg}"
  bs="$(kn_m1_build_sha "${lib}" "${pkg}")"; so="$(sha "${lib}/${pkg}/libs/${pkg}.so")"
  { printf 'item\tvalue\n'; printf 'library\t%s\n' "$(basename "${lib}")"; printf 'package\t%s\n' "${pkg}"; printf 'commit\t%s\n' "${commit}"; printf 'export_from\t%s\n' "${export_from}"; printf 'export_tar_sha256\t%s\n' "${tar_sha}"
    printf 'patch_sha256\t%s\n' "${ps}"; printf 'source_tree_sha256\t%s\n' "${base_tree}"; printf 'built_tree_sha256\t%s\n' "$([[ ${which} == patched ]] && echo "${patched_tree}" || echo "${base_tree}")"
    printf 'build_sha256\t%s\n' "${bs}"; printf 'so_sha256\t%s\n' "${so}"; printf 'image_sha256\t%s\n' "${KN_SIF_SHA256}"; printf 'flags\t%s\n' '-O2 -ftree-vectorize -march=x86-64 -fno-math-errno'
    printf 'job\t%s\n' "${SLURM_JOB_ID:-none}"; printf 'node\t%s\n' "$(hostname)"; printf 'finished\t%s\n' "$(date --iso-8601=seconds)"; } > "${lib}/${pkg}/L2D_M1_BUILD.tsv"
  # the library must load from its own folder; the marker is present in the patched build only
  export APPTAINERENV_R_LIBS="${lib}"
  has="$(kn_rscript -e "stopifnot(requireNamespace('${pkg}')); cat('LOADED', dirname(find.package('${pkg}')), exists('${marker}', envir = asNamespace('${pkg}'), inherits = FALSE), if ('${pkg}' == 'alfakR') 'p_chr' %in% names(formals(alfakR::predict_evo)) else NA, '\n')" | sed -n 's/^LOADED //p')"
  want_marker=$([[ "${which}" == patched ]] && echo TRUE || echo FALSE)
  [[ "$(echo "${has}" | awk '{print $1}')" == "${lib}" && "$(echo "${has}" | awk '{print $2}')" == "${want_marker}" ]] || { echo "the library ${lib} did not load from its own folder or holds the wrong marker state: ${has}" >&2; rm -rf "${lib:?}/${pkg}"; exit 1; }
  unset APPTAINERENV_R_LIBS
  printf '%s\t%s\t%s\t%s\n' "$(date --iso-8601=seconds)" "$(hostname)" "${KN_SIF_SHA256}" "$(basename "${lib}"): build_sha256 ${bs}; ${pkg}.so ${so}; patch ${ps}; source tree ${base_tree}; commit ${commit}" >> "${KN_DIR}/log/builds.tsv"
  cat "${lib}/${pkg}/L2D_M1_BUILD.tsv"
done
kn_m1_actual "kn2_l2d_m1_build_${mode} (job ${SLURM_JOB_ID:-none}): done in ${SECONDS} s wall clock inside the job, CPU hours about $(awk -v s="${SECONDS}" 'BEGIN { printf "%.2f", s / 3600 }') (one core); Slurm's own figures: bash hpc/l2d_m1_sacct.sh ${SLURM_JOB_ID:-none}"
