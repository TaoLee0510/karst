#!/usr/bin/env bash
# Build lib_l2d_form inside the image, on a compute node (stage 3 of line L2d, step 3.3 writes it, step 3.5 runs it; design/D2d_PLUGIN_r2.md 2 and 3.1).
#   (cd KN_DIR; sbatch --qos=xxlarge --time=01:00:00 --mem=16G --cpus-per-task=1 --job-name=kn2_l2d_build \
#        --export=ALL,KN_L2D_PATCH_SHA256=<sha256 of R/kn_l2d_form.patch>[,KN_L2D_EXPORT_TAR=<tar of db9893c1>,KN_L2D_EXPORT_SHA256=<its sha256>][,KN_L2D_CLONE=<karst clone>] hpc/l2d_form_build_Ver2.sh)
#   Run from KN_DIR through a login shell (ssh <host> 'bash -lc "cd <study folder> && sbatch ..."'); the build itself runs on a compute node.
# The package at db9893c1 plus the one patch R/kn_l2d_form.patch (three files: R/sparse-joint.R, R/alfak-compat.R, DESCRIPTION), installed in the image with the compiler flags of the
# stage-2 libraries (-O2 -ftree-vectorize -march=x86-64 -fno-math-errno) on the node's local disk, then copied to KN_DIR/lib_l2d_form. One library, in the study's own folder; refuses to
# overwrite one. The export is a tar of db9893c1 (KN_L2D_EXPORT_TAR) or, when none is given, `git archive` of that commit from the karst clone (KN_L2D_CLONE, default the clone beside
# the benchmark image). The patch is checked against KN_L2D_PATCH_SHA256 and must change no file but the three; src/, NAMESPACE, man/ and every other R file stay byte-equal to the export
# (checked by sha256 of every file). <library>/karst/L2D_BUILD.tsv records the hashes; one line is appended to log/builds.tsv.
# build_sha256 (note 3.1) = sha256 of the lines "<sha256>  <path>" of DESCRIPTION, R/karst.rdb, R/karst.rdx and libs/karst.so (paths relative to the package folder, sorted in the C locale).
#SBATCH --job-name=kn2_l2d_build
#SBATCH --output=logs/l2d_build_%j.out
#SBATCH --error=logs/l2d_build_%j.err
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ $# -eq 0 ]] || { echo "usage: l2d_form_build_Ver2.sh (no argument; the settings come in the environment)" >&2; exit 2; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
if [[ -n "${SLURM_JOB_ID:-}" ]]; then
  kn_cmd=""
  for kn_try in $(seq 1 "${KN_SCONTROL_TRIES:-5}"); do
    kn_cmd="$(scontrol show job "${SLURM_JOB_ID}" 2>/dev/null | tr ' ' '\n' | sed -n 's/^Command=//p' | head -1)" || true
    [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] && break
    echo "scontrol check ${kn_try}: Command=${kn_cmd:-none}; trying again in ${KN_SCONTROL_PAUSE:-10} s" >&2
    [[ "${kn_try}" -lt "${KN_SCONTROL_TRIES:-5}" ]] && sleep "${KN_SCONTROL_PAUSE:-10}"
  done
  [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] || { echo "refused: the script this job was submitted from cannot be read from Slurm (Command=${kn_cmd:-none})" >&2; exit 1; }
  [[ "$(cd "$(dirname "${kn_cmd}")/.." && pwd -P)" == "$(cd "${kn_hpc}" && pwd -P)" ]] || { echo "refused: ${kn_cmd} was submitted from ${kn_hpc}, which is another study folder" >&2; exit 1; }
fi
source "${kn_hpc}/hpc/env.sh" || exit 1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"; mkdir -p log logs
# note 10: an estimate line before the work and an actual line after it (the job's own wall clock; `bash hpc/l2d_form_sacct.sh <job id>` adds Slurm's figures afterwards)
echo "- $(date +%Y%m%dT%H%M%S) kn2_l2d_build (job ${SLURM_JOB_ID:-none}): 1 task, memory 16G, wall time limit 01:00:00, CPU hours at most 1 (expected 0.2: export, patch, one R CMD INSTALL of the package at db9893c1 with its C++)" >> log/L2D_hpc_estimates.md
: "${KN_L2D_PATCH_SHA256:?the sha256 of R/kn_l2d_form.patch must be given (KN_L2D_PATCH_SHA256)}"
commit="db9893c1fbe507201d1d0c5adc1b0d039f932b31"
lib="${KN_DIR}/lib_l2d_form"
[[ ! -e "${lib}/karst" ]] || { echo "Refusing to overwrite ${lib}/karst" >&2; exit 1; }
command -v patch >/dev/null 2>&1 || { echo "the node has no patch program (needed to make the source)" >&2; exit 1; }
LOCAL="$(mktemp -d "${TMPDIR:-/tmp}/kn_l2d_build.XXXXXX")"; trap 'rm -rf "${LOCAL:?}"' EXIT
mkdir -p "${LOCAL}/export" "${LOCAL}/src"
# ---- the export of db9893c1 ----
if [[ -n "${KN_L2D_EXPORT_TAR:-}" ]]; then
  [[ -f "${KN_L2D_EXPORT_TAR}" ]] || { echo "refused: ${KN_L2D_EXPORT_TAR} is not a file" >&2; exit 1; }
  tar_sha="$(sha256sum "${KN_L2D_EXPORT_TAR}" | awk '{print $1}')"
  [[ -z "${KN_L2D_EXPORT_SHA256:-}" || "${tar_sha}" == "${KN_L2D_EXPORT_SHA256}" ]] || { echo "refused: the export's sha256 ${tar_sha} is not the recorded ${KN_L2D_EXPORT_SHA256}" >&2; exit 1; }
  tar -xf "${KN_L2D_EXPORT_TAR}" -C "${LOCAL}/export"
  export_from="tar $(basename "${KN_L2D_EXPORT_TAR}")"
else
  clone="${KN_L2D_CLONE:-/share/lab_crd/taoli/Project/karst}"
  git -C "${clone}" cat-file -e "${commit}^{commit}" || { echo "refused: ${clone} has no commit ${commit}" >&2; exit 1; }
  git -C "${clone}" archive --format=tar "${commit}" > "${LOCAL}/export.tar"
  tar_sha="$(sha256sum "${LOCAL}/export.tar" | awk '{print $1}')"
  [[ -z "${KN_L2D_EXPORT_SHA256:-}" || "${tar_sha}" == "${KN_L2D_EXPORT_SHA256}" ]] || { echo "refused: the export's sha256 ${tar_sha} is not the recorded ${KN_L2D_EXPORT_SHA256}" >&2; exit 1; }
  tar -xf "${LOCAL}/export.tar" -C "${LOCAL}/export"
  export_from="git archive ${commit} of the karst clone"
fi
[[ -f "${LOCAL}/export/DESCRIPTION" && -d "${LOCAL}/export/src" && -d "${LOCAL}/export/R" ]] || { echo "refused: the export holds no package (DESCRIPTION, R/, src/)" >&2; exit 1; }
# only what the package needs is built; the rest of the export (benchmark, doc, validation) is not copied
for f in DESCRIPTION NAMESPACE LICENSE LICENSE.md NEWS.md R src man; do [[ -e "${LOCAL}/export/${f}" ]] && cp -a "${LOCAL}/export/${f}" "${LOCAL}/src/"; done
# ---- the patch ----
patch_file="${KN_DIR}/R/kn_l2d_form.patch"
patch_sha="$(sha256sum "${patch_file}" | awk '{print $1}')"
[[ "${patch_sha}" == "${KN_L2D_PATCH_SHA256}" ]] || { echo "refused: the patch's sha256 ${patch_sha} is not the recorded ${KN_L2D_PATCH_SHA256}" >&2; exit 1; }
changed="$(grep -E '^\+\+\+ ' "${patch_file}" | sed 's/^+++ b\///' | sort | tr '\n' ' ')"
[[ "${changed}" == "DESCRIPTION R/alfak-compat.R R/sparse-joint.R " ]] || { echo "refused: the patch changes ${changed}, not exactly DESCRIPTION, R/alfak-compat.R and R/sparse-joint.R" >&2; exit 1; }
(cd "${LOCAL}/src" && patch -p1 --batch < "${patch_file}" > "${LOCAL}/patch.log" 2>&1) || { cat "${LOCAL}/patch.log" >&2; echo "refused: the patch does not apply to the export" >&2; exit 1; }
# every other file equals the export, byte for byte
(cd "${LOCAL}/export" && for f in $(find DESCRIPTION NAMESPACE LICENSE LICENSE.md NEWS.md R src man -type f 2>/dev/null | LC_ALL=C sort); do
   case "${f}" in DESCRIPTION|R/alfak-compat.R|R/sparse-joint.R) continue ;; esac
   a="$(sha256sum "${f}" | awk '{print $1}')"; b="$(sha256sum "${LOCAL}/src/${f}" | awk '{print $1}')"
   [[ "${a}" == "${b}" ]] || { echo "refused: ${f} differs from the export" >&2; exit 1; }
 done)
export_tree_sha="$(cd "${LOCAL}/export" && find DESCRIPTION NAMESPACE R src man -type f | LC_ALL=C sort | xargs sha256sum | sha256sum | awk '{print $1}')"
source_tree_sha="$(cd "${LOCAL}/src" && find DESCRIPTION NAMESPACE R src man -type f | LC_ALL=C sort | xargs sha256sum | sha256sum | awk '{print $1}')"
echo "source of lib_l2d_form: ${export_from} (tar sha256 ${tar_sha}), patch ${patch_sha}, export tree ${export_tree_sha}, patched tree ${source_tree_sha}"
printf '%s\n' 'CXXFLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' 'CXX17FLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' > "${LOCAL}/Makevars"
mkdir -p "${LOCAL}/library" "${lib}"
kn_r="$(dirname "${KN_RSCRIPT}")/R"
# R's file.access() reports the share as not writable inside the image: install on the node's local disk, then copy (as the rc libraries).
apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${KN_DIR}" --bind "${KN_DIR}:${KN_DIR}" --bind "${LOCAL}:${LOCAL}" "${KN_SIF}" /bin/bash -c "
  [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
  set -euo pipefail
  export TMPDIR='${LOCAL}' R_MAKEVARS_USER='${LOCAL}/Makevars'
  '${kn_r}' CMD INSTALL --library='${LOCAL}/library' '${LOCAL}/src' > '${LOCAL}/install.log' 2>&1 || { cat '${LOCAL}/install.log' >&2; exit 1; }
  if command -v ldd >/dev/null 2>&1 && ldd '${LOCAL}/library/karst/libs/karst.so' 2>/dev/null | grep -q 'not found'; then echo 'unresolved shared library' >&2; exit 1; fi"
cp -a "${LOCAL}/library/karst" "${lib}/"
cp "${LOCAL}/install.log" "${lib}/L2D_INSTALL.log"
build_sha="$(cd "${lib}/karst" && sha256sum DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | sha256sum | awk '{print $1}')"
so_sha="$(sha256sum "${lib}/karst/libs/karst.so" | awk '{print $1}')"
{ printf 'item\tvalue\n'; printf 'commit\t%s\n' "${commit}"; printf 'export_from\t%s\n' "${export_from}"; printf 'export_tar_sha256\t%s\n' "${tar_sha}"; printf 'patch_sha256\t%s\n' "${patch_sha}"
  printf 'export_tree_sha256\t%s\n' "${export_tree_sha}"; printf 'patched_tree_sha256\t%s\n' "${source_tree_sha}"; printf 'build_sha256\t%s\n' "${build_sha}"; printf 'karst_so_sha256\t%s\n' "${so_sha}"
  printf 'image_sha256\t%s\n' "${KN_SIF_SHA256}"; printf 'flags\t%s\n' '-O2 -ftree-vectorize -march=x86-64 -fno-math-errno'; printf 'job\t%s\n' "${SLURM_JOB_ID:-none}"; printf 'node\t%s\n' "$(hostname)"
  printf 'finished\t%s\n' "$(date --iso-8601=seconds)"; } > "${lib}/karst/L2D_BUILD.tsv"
export APPTAINERENV_R_LIBS="${lib}"
kn_rscript -e 'stopifnot(requireNamespace("karst")); d <- utils::packageDescription("karst"); stopifnot(identical(d$KnL2dBuild, "form1")); stopifnot("trend_form" %in% names(formals(karst::fit_sparse_joint))); cat("karst", d$Version, "build", d$KnL2dBuild, "loads from", dirname(system.file(package = "karst")), "\n")'
cat "${lib}/karst/L2D_BUILD.tsv"
printf '%s\t%s\t%s\t%s\n' "$(date --iso-8601=seconds)" "$(hostname)" "${KN_SIF_SHA256}" "lib_l2d_form: build_sha256 ${build_sha}; karst.so ${so_sha}; patch ${patch_sha}; export tree ${export_tree_sha}; patched tree ${source_tree_sha}; commit ${commit}" >> "${KN_DIR}/log/builds.tsv"
echo "- $(date +%Y%m%dT%H%M%S) kn2_l2d_build (job ${SLURM_JOB_ID:-none}): done in ${SECONDS} s wall clock inside the job, CPU hours about $(awk -v s="${SECONDS}" 'BEGIN { printf "%.2f", s / 3600 }') (one core); build_sha256 ${build_sha}; Slurm's own figures: bash hpc/l2d_form_sacct.sh ${SLURM_JOB_ID:-none}" >> log/L2D_hpc_actual.md
