#!/usr/bin/env bash
# Build alfak-dev (alfakR f93b2d2) and alfak-main (alfakR 4ad82b0) from the public GitHub repository into this study's own libraries
# (step SYNC2-prep; PLAN_Ver5 11.3 phase 2.2 and 12; COMMON "alfakR source"). Source code only; the copies under benchmark_rc Data are never read.
#   lib_alfak_dev_f93b2d2/alfakR    and    lib_alfak_main_4ad82b0/alfakR       (under KN_DIR, the HPC study folder)
# Two modes. The clone needs the network, the install needs the image and a compiler:
#   fetch   [--tar-dir DIR]     clone https://github.com/Richard-Beck/alfakR, `git archive` of the two pinned commits into
#                               KN_DIR/build/alfak_src/, and compare each archive's sha256 with the Mac's (log/E2.md): a different
#                               hash, or a commit that does not resolve to the full pinned hash, refuses (exit 1) and stores nothing.
#                               With --tar-dir DIR the two archives are taken from DIR (alfakR_dev_f93b2d2.tar, alfakR_main_4ad82b0.tar,
#                               made on another machine with the same `git archive`) and checked the same way; no network is used.
#                               WHERE THE NETWORK IS (not known before the first try): first on the login node,
#                                   ssh <host> 'bash -lc "cd <study folder> && bash hpc/alfak_build_github.sh fetch"'
#                               if that cannot reach github.com, on a compute node:
#                                   (cd KN_DIR; sbatch --qos=xxlarge --time=00:20:00 --mem=2G --cpus-per-task=1 hpc/alfak_build_github.sh fetch)
#                               if neither can, make the two tar files on the Mac with the commands printed by `show-archive-commands` and
#                               use --tar-dir (the HPC then needs the two files copied there by a person; this script never copies).
#   install dev|main|both       (on a compute node, in the image, from the stored archives)
#                               (cd KN_DIR; sbatch --qos=xxlarge --time=01:00:00 --mem=16G --cpus-per-task=1 hpc/alfak_build_github.sh install both)
#                               (Fix round 1: the library is checked in the node-local folder BEFORE the copy and again in its final folder; the alfakR that R
#                               loads must be the one in that folder, not the image's own, and its folder, version and the sha256 of DESCRIPTION and
#                               R/alfakR.rdb go into ALFAK_BUILD.tsv. A failed check leaves no library folder, no record and no builds.tsv line.)
#                               The archive is compared with its pinned sha256 again, installed with `R CMD INSTALL --library=<node-local>`
#                               in the image (the compiler flags of hpc/d2_build.sh), copied into the library folder; the library is
#                               loaded and `alfak()`'s arguments are checked (dev: correct_efflux and landscape_data_output present;
#                               main: neither, as in R/kn_e2_fit.R). Refuses to overwrite a library (checked for every named library
#                               before anything is built). Writes <library>/ALFAK_BUILD.tsv and appends one line per library to
#                               log/builds.tsv: commit, archive sha256, library hash, signature. Also prints, for the record only, the
#                               version and the `alfak()` arguments of the alfakR that the image itself holds (not used).
#   show-archive-commands       prints the two `git archive` commands and the expected sha256 values (nothing is run)
# The library hash: sha256 over the lines "sha256  file" of DESCRIPTION, R/alfakR.rdb, R/alfakR.rdx and libs/alfakR.so (in this order).
#SBATCH --job-name=kn_alfak_build
#SBATCH --output=logs/alfak_build_%j.out
#SBATCH --error=logs/alfak_build_%j.err
# (the log paths are relative to the folder the job is submitted from, which is KN_DIR)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
KA_URL="${KN_ALFAK_URL:-https://github.com/Richard-Beck/alfakR.git}"
# pinned: name | full commit | sha256 of `git archive --format=tar <commit>` (made on the Mac, log/E2.md; reproduced in SYNC2_prep)
KA_NAMES=(dev main)
KA_COMMIT_dev=f93b2d28550d8a39a9cfff22edf53cf4a50c875a;  KA_TAR_SHA_dev=226685aeb0f93d6f9a3a57c89e86a15c9ee236acdb0ce3c84aaafad3b6442f1e
KA_COMMIT_main=4ad82b0c1a3a3d246222f4e910d79c51fededf61; KA_TAR_SHA_main=9f147b9fc8fd271b0e3878a24972656937b3b3059aac0e3aad03ddccb4945298
ka_short() { echo "${1:0:7}"; }
mode="${1:-}"; shift || true
usage="usage: alfak_build_github.sh fetch [--tar-dir DIR] | install dev|main|both | show-archive-commands"
if [[ "${mode}" == show-archive-commands ]]; then
  for n in "${KA_NAMES[@]}"; do c="KA_COMMIT_${n}"; t="KA_TAR_SHA_${n}"
    echo "git clone ${KA_URL} alfakR && git -C alfakR archive --format=tar ${!c} > alfakR_${n}_$(ka_short "${!c}").tar   # sha256 must be ${!t}"; done
  exit 0
fi
[[ "${mode}" == fetch || "${mode}" == install ]] || { echo "${usage}" >&2; exit 2; }
sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }

# Under sbatch this script runs from Slurm's spool folder: env.sh is looked up in the folder the job was submitted from, which must hold this script
# (the check of hpc/build_lib.sh and hpc/d2_build.sh, copied).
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
  [[ "$(cd "$(dirname "${kn_cmd}")/.." && pwd -P)" == "$(cd "${kn_hpc}" && pwd -P)" ]] || { echo "refused: ${kn_cmd} was submitted from ${kn_hpc}, which is another study folder; cd to the folder of the script first" >&2; exit 1; }
fi
source "${kn_hpc}/hpc/env.sh" || exit 1
cd "${KN_DIR}"; mkdir -p log logs build/alfak_src
SRC="${KN_DIR}/build/alfak_src"
tarfile() { local c="KA_COMMIT_$1"; echo "${SRC}/alfakR_$1_$(ka_short "${!c}").tar"; }
libdir() { local c="KA_COMMIT_$1"; echo "${KN_DIR}/lib_alfak_$1_$(ka_short "${!c}")"; }

# ============================================================ fetch
if [[ "${mode}" == fetch ]]; then
  tardir=""
  while [[ $# -gt 0 ]]; do case "$1" in --tar-dir) tardir="${2:?}"; shift 2 ;; *) echo "unknown option $1" >&2; exit 2 ;; esac; done
  WORK="$(mktemp -d "${TMPDIR:-/tmp}/kn_alfak_fetch.XXXXXX")"; trap 'rm -rf "${WORK:?}"' EXIT
  if [[ -z "${tardir}" ]]; then
    command -v git >/dev/null 2>&1 || { echo "refused: git is not available on this node" >&2; exit 1; }
    git clone --quiet --no-checkout "${KA_URL}" "${WORK}/alfakR" || { echo "refused: cannot clone ${KA_URL} from this node (no network? try the other node, or --tar-dir)" >&2; exit 1; }
  fi
  for n in "${KA_NAMES[@]}"; do
    c="KA_COMMIT_${n}"; t="KA_TAR_SHA_${n}"; out="${WORK}/alfakR_${n}.tar"
    if [[ -n "${tardir}" ]]; then
      f="${tardir}/alfakR_${n}_$(ka_short "${!c}").tar"; [[ -f "${f}" ]] || { echo "refused: ${f} does not exist" >&2; exit 1; }
      cp "${f}" "${out}"
    else
      full="$(git -C "${WORK}/alfakR" rev-parse --verify "${!c}^{commit}" 2>/dev/null)" || { echo "refused: commit ${!c} is not in the repository" >&2; exit 1; }
      [[ "${full}" == "${!c}" ]] || { echo "refused: ${!c} resolves to ${full}" >&2; exit 1; }
      git -C "${WORK}/alfakR" archive --format=tar "${!c}" > "${out}"
    fi
    got="$(sha "${out}")"
    [[ "${got}" == "${!t}" ]] || { echo "refused: the archive of alfak-${n} (${!c}) has sha256 ${got}, not the Mac's ${!t}; nothing is stored" >&2; exit 1; }
    echo "alfak-${n} ${!c}: archive sha256 ${got} (equals the Mac's)"
  done
  for n in "${KA_NAMES[@]}"; do
    dst="$(tarfile "${n}")"; t="KA_TAR_SHA_${n}"
    if [[ -e "${dst}" ]]; then [[ "$(sha "${dst}")" == "${!t}" ]] || { echo "refused: ${dst} exists with another sha256" >&2; exit 1; }; echo "already stored: ${dst}"
    else cp "${WORK}/alfakR_${n}.tar" "${dst}"; echo "stored ${dst}"; fi
  done
  printf '%s\t%s\t%s\t%s\n' "$(date --iso-8601=seconds)" "$(hostname)" "none" "alfakR sources fetched: dev ${KA_COMMIT_dev} tar ${KA_TAR_SHA_dev}; main ${KA_COMMIT_main} tar ${KA_TAR_SHA_main}; from ${tardir:-${KA_URL}}" >> "${KN_DIR}/log/builds.tsv"
  exit 0
fi

# ============================================================ install
which="${1:-}"
case "${which}" in dev) targets=(dev) ;; main) targets=(main) ;; both) targets=(dev main) ;; *) echo "${usage}" >&2; exit 2 ;; esac
kn_load_hpc; kn_verify_sif
# refuse before anything is built: a library or a missing/wrong archive
for n in "${targets[@]}"; do
  [[ ! -e "$(libdir "${n}")/alfakR" ]] || { echo "Refusing to overwrite $(libdir "${n}")/alfakR" >&2; exit 1; }
  t="KA_TAR_SHA_${n}"; f="$(tarfile "${n}")"
  [[ -f "${f}" ]] || { echo "refused: ${f} does not exist (run: hpc/alfak_build_github.sh fetch)" >&2; exit 1; }
  [[ "$(sha "${f}")" == "${!t}" ]] || { echo "refused: ${f} has sha256 $(sha "${f}"), not the pinned ${!t}" >&2; exit 1; }
done
kn_r="$(dirname "${KN_RSCRIPT}")/R"
lib_hash() {
  local lib="$1" f
  for f in DESCRIPTION R/alfakR.rdb R/alfakR.rdx libs/alfakR.so; do
    [[ -f "${lib}/alfakR/${f}" ]] || { echo "missing ${lib}/alfakR/${f}" >&2; return 1; }
    printf '%s  %s\n' "$(sha "${lib}/alfakR/${f}")" "${f}"
  done | { if command -v sha256sum >/dev/null 2>&1; then sha256sum; else shasum -a 256; fi; } | cut -d' ' -f1
}
LOCAL=""; trap '[[ -z "${LOCAL}" ]] || rm -rf "${LOCAL:?}"' EXIT   # (fix round 1, audit F8) the node-local folder is removed on every exit
# ka_loaded LIBPARENT: loads alfakR in the image with R_LIBS = LIBPARENT (read-only bind when outside KN_DIR); sets ka_sig (alfak() arguments, comma list),
# ka_path (the folder of the loaded alfakR) and ka_ver. (fix round 1, audit F3/F9)
ka_loaded() {
  local out ro=""; [[ "$1" == "${KN_DIR}"/* ]] || ro="$1"
  out="$(APPTAINERENV_R_LIBS="$1" KN_BIND_RO="${ro}" kn_rscript -e 'stopifnot(requireNamespace("alfakR")); cat("ALFAKSIG", paste(names(formals(alfakR::alfak)), collapse = ","), "\n"); cat("ALFAKPATH", dirname(find.package("alfakR")), "\n"); cat("ALFAKVER", as.character(utils::packageVersion("alfakR")), "\n")')" || return 1
  ka_sig="$(printf '%s\n' "${out}" | sed -n 's/^ALFAKSIG //p' | tr -d ' ')"
  ka_path="$(printf '%s\n' "${out}" | sed -n 's/^ALFAKPATH //p' | sed 's/ *$//')"
  ka_ver="$(printf '%s\n' "${out}" | sed -n 's/^ALFAKVER //p' | tr -d ' ')"
}
# ka_check NAME LIBPARENT: the alfakR R loaded is the one in LIBPARENT (same physical folder), and its alfak() arguments are those of the build
ka_check() {
  local n="$1" lp="$2" a b has_ce=0 has_ld=0
  ka_loaded "${lp}" || { echo "alfakR of ${lp} cannot be loaded" >&2; return 1; }
  a="$(cd "${ka_path}" 2>/dev/null && pwd -P)" || a="${ka_path}"; b="$(cd "${lp}" && pwd -P)"
  [[ "${a}" == "${b}" ]] || { echo "the alfakR that R loaded is in ${ka_path}, not in the library being built (${lp}); the check does not show this build (the image's own alfakR?)" >&2; return 1; }
  [[ ",${ka_sig}," == *,correct_efflux,* ]] && has_ce=1; [[ ",${ka_sig}," == *,landscape_data_output,* ]] && has_ld=1
  if [[ "${n}" == dev ]]; then
    [[ ${has_ce} == 1 && ${has_ld} == 1 ]] || { echo "the library of alfak-dev lacks correct_efflux or landscape_data_output in alfak(): ${ka_sig}" >&2; return 1; }
  else
    [[ ${has_ce} == 0 && ${has_ld} == 0 ]] || { echo "the library of alfak-main has an argument of the newer build in alfak(): ${ka_sig}" >&2; return 1; }
  fi
}
for n in "${targets[@]}"; do
  c="KA_COMMIT_${n}"; t="KA_TAR_SHA_${n}"; lib="$(libdir "${n}")"
  LOCAL="$(mktemp -d "${TMPDIR:-/tmp}/kn_alfak_build.XXXXXX")"
  mkdir -p "${LOCAL}/src" "${LOCAL}/library"; tar -xf "$(tarfile "${n}")" -C "${LOCAL}/src"
  [[ -f "${LOCAL}/src/DESCRIPTION" ]] || { echo "the archive has no DESCRIPTION at its top" >&2; exit 1; }
  printf '%s\n' 'CXXFLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' 'CXX17FLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' > "${LOCAL}/Makevars"
  # R's file.access() reports the share as not writable inside the image: install on the node's local disk, check there, then copy (as hpc/d2_build.sh)
  apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${KN_DIR}" --bind "${KN_DIR}:${KN_DIR}" --bind "${LOCAL}:${LOCAL}" "${KN_SIF}" /bin/bash -c "
    [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
    set -euo pipefail
    export TMPDIR='${LOCAL}' R_MAKEVARS_USER='${LOCAL}/Makevars'
    '${kn_r}' CMD INSTALL --library='${LOCAL}/library' '${LOCAL}/src' > '${LOCAL}/install.log' 2>&1 || { cat '${LOCAL}/install.log' >&2; exit 1; }
    if command -v ldd >/dev/null 2>&1 && ldd '${LOCAL}/library/alfakR/libs/alfakR.so' 2>/dev/null | grep -q 'not found'; then echo 'unresolved shared library' >&2; exit 1; fi" \
    || { echo "the install of alfak-${n} failed; no library folder was made" >&2; exit 1; }
  # the check before the copy: a failed check leaves no library folder, no record and no line in builds.tsv
  ka_check "${n}" "${LOCAL}/library" || { echo "the check of alfak-${n} failed before the copy; no library folder was made" >&2; exit 1; }
  mkdir -p "${lib}"; cp -a "${LOCAL}/library/alfakR" "${lib}/"; cp "${LOCAL}/install.log" "${lib}/ALFAK_INSTALL.log"
  # the same check on the copy in its final folder (the loaded path must be that folder); on failure the folder just made is removed
  ka_check "${n}" "${lib}" || { echo "the check of the copied library of alfak-${n} failed; what it made in ${lib} (alfakR, ALFAK_INSTALL.log) was removed, and the folder if it is then empty" >&2; rm -rf "${lib}/alfakR" "${lib}/ALFAK_INSTALL.log"; rmdir "${lib}" 2>/dev/null; exit 1; }
  lh="$(lib_hash "${lib}")"
  # the image's own alfakR, for the record only (the R_LIBS of this study is not set for it)
  img="$(APPTAINERENV_R_LIBS="" kn_rscript -e 'if (requireNamespace("alfakR", quietly = TRUE)) cat("IMAGE_ALFAKR", as.character(utils::packageVersion("alfakR")), paste(names(formals(alfakR::alfak)), collapse = ","), "\n") else cat("IMAGE_ALFAKR not installed\n")' | sed -n 's/^IMAGE_ALFAKR //p' | tr -d '\n')"
  {
    printf 'item\tvalue\n'
    printf 'build\talfak-%s\n' "${n}"
    printf 'commit\t%s\n' "${!c}"
    printf 'archive_sha256\t%s\n' "${!t}"
    printf 'library_hash\t%s\n' "${lh}"
    printf 'file_sha256:DESCRIPTION\t%s\n' "$(sha "${lib}/alfakR/DESCRIPTION")"
    printf 'file_sha256:R/alfakR.rdb\t%s\n' "$(sha "${lib}/alfakR/R/alfakR.rdb")"
    printf 'package_version\t%s\n' "${ka_ver}"
    printf 'loaded_path\t%s\n' "${ka_path}"
    printf 'alfak_args\t%s\n' "${ka_sig}"
    printf 'image_alfakR_record_only\t%s\n' "${img}"
    printf 'built\t%s\n' "$(date --iso-8601=seconds)"
    printf 'host\t%s\n' "$(hostname)"
    printf 'note\t%s\n' "image ${KN_SIF_SHA256}; R CMD INSTALL in the image; CXX17FLAGS -O2 -ftree-vectorize -march=x86-64 -fno-math-errno; job ${SLURM_JOB_ID:-none}"
  } > "${lib}/ALFAK_BUILD.tsv"
  echo "alfak-${n} ${!c}: library ${lib}; library hash ${lh}"; echo "  loaded alfakR: ${ka_path} (version ${ka_ver})"; echo "  alfak() arguments: ${ka_sig}"; echo "  the image's own alfakR (record only): ${img}"
  printf '%s\t%s\t%s\t%s\n' "$(date --iso-8601=seconds)" "$(hostname)" "${KN_SIF_SHA256}" "lib_alfak_${n}_$(ka_short "${!c}"): commit ${!c}; archive sha256 ${!t}; library hash ${lh}; loaded ${ka_path}; alfak() args ${ka_sig}" >> "${KN_DIR}/log/builds.tsv"
  rm -rf "${LOCAL:?}"; LOCAL=""
done
