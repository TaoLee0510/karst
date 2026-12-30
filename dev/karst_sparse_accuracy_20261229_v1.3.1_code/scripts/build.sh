#!/usr/bin/env bash
# build.sh --run DIR --profiles baseline,patched-off,research [--no-install]      (plan 1.3, steps 2 to 4)
# Each profile is made from the export of BASE in its own disposable folder and installed into its own library: RUN/build/<profile>/{src,lib,BUILD.tsv}.
#   baseline     the export as it is
#   patched-off  the export plus every released patch of config/patches.tsv; its users leave all switches off
#   research     the same sources in a library of its own
# At G0 no patch is released: the three source trees must be identical. Nothing is deleted; a profile that exists is refused.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/study.sh"; source "${CODE}/scripts/patch_lib.sh"
RUN="" PROFILES="" INSTALL=1
while [[ $# -gt 0 ]]; do case "$1" in --run) RUN="$2"; shift 2;; --profiles) PROFILES="$2"; shift 2;; --no-install) INSTALL=0; shift;; *) echo "unknown argument: $1" >&2; exit 2;; esac; done
acc_open_run "${RUN}"
flags='-O2 -ftree-vectorize -fno-math-errno'; [[ "${ACC_SITE}" == red ]] && flags='-O2 -ftree-vectorize -march=x86-64 -fno-math-errno'
build_one() {
  local prof="$1" dir base_tree applied tree so rdb rver inst
  dir="${RUN}/build/${prof}"; acc_sandbox "${dir}"; mkdir -p "${dir}/lib" "${dir}/work"
  base_tree="$(acc_tree_sha "${dir}/src" "${dir}/tree_base.txt")"; applied=none
  [[ "${prof}" == baseline ]] || { acc_apply_stack "${dir}" "${base_tree}"; applied="${ACC_APPLIED}"; }
  tree="$(acc_tree_sha "${dir}/src" "${dir}/tree.txt")"; so=NA; rdb=NA; rver=NA
  if [[ ${INSTALL} -eq 1 ]]; then
    printf 'CXXFLAGS = %s\nCXX17FLAGS = %s\n' "${flags}" "${flags}" > "${dir}/Makevars"
    cp -R "${dir}/src" "${dir}/work/karst"                                            # object files stay in this copy, never beside the recorded sources
    # on RED the shared file system refuses R's write test from inside the image: install on the node's own disk (ACC_LOCAL), then copy
    inst="${dir}/lib"; if [[ -n "${ACC_LOCAL:-}" ]]; then inst="${ACC_LOCAL}/${prof}"; mkdir -p "${inst}"; fi
    TMPDIR="${ACC_LOCAL:-${dir}/work}" R_MAKEVARS_USER="${dir}/Makevars" "${ACC_R:-R}" CMD INSTALL --preclean --library="${inst}" "${dir}/work/karst" > "${dir}/install.log" 2>&1 || { tail -30 "${dir}/install.log" >&2; exit 1; }
    [[ "${inst}" == "${dir}/lib" ]] || cp -a "${inst}/karst" "${dir}/lib/"
    so="$(acc_sha "${dir}/lib/karst/libs/karst.so")"; rdb="$(acc_sha "${dir}/lib/karst/R/karst.rdb")"; rver="$("${ACC_RSCRIPT:-Rscript}" --vanilla -e 'cat(R.version.string)')"
  fi
  { printf 'item\tvalue\n'; printf 'run_id\t%s\nprofile\t%s\nbase\t%s\nexport_tar_sha256\t%s\nbase_tree_sha256\t%s\npatches\t%s\ntree_sha256\t%s\nkarst_so_sha256\t%s\nkarst_rdb_sha256\t%s\nflags\t%s\nR\t%s\nhost\t%s\nfinished_utc\t%s\n' \
      "${ACC_ID}" "${prof}" "${BASE}" "${ACC_TAR_SHA}" "${base_tree}" "${applied}" "${tree}" "${so}" "${rdb}" "${flags}" "${rver}" "$(hostname)" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"; } > "${dir}/BUILD.tsv"
  echo "built ${prof}: tree ${tree:0:12}, patches ${applied}"
}
for prof in ${PROFILES//,/ }; do [[ "${prof}" =~ ^(baseline|patched-off|research)$ ]] || { echo "unknown profile: ${prof}" >&2; exit 2; }; done
# one process per profile (at most three): they share nothing but the export, which is only read
pids=(); for prof in ${PROFILES//,/ }; do ( build_one "${prof}" ) & pids+=("$!"); done
bad=0; for p in "${pids[@]}"; do wait "$p" || bad=1; done; exit ${bad}
