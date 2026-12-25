#!/usr/bin/env bash
# Test of hpc/d2_build.sh and hpc/d2_identity.sh with a mock apptainer (step D2). Runs on the Mac; nothing is submitted, nothing is synced.
#   bash R/tests/test_d2_hpc.sh          (about 3 minutes: two real builds of karst and six KARST fits, one R process at a time)
# Version 2 (2026-12-12, fix round after the D3 audit, log/D3_D2.md F2): the reference library is required and named in the gate;
# a failed run writes FAIL. Version 1: log/D2_work/Ver1/R/tests/test_d2_hpc.sh (sha256 061f48a1...).
# Copies the build code into a temporary study folder (KN_DIR) and puts mocks first on PATH: apptainer (runs the command of the
# image locally: the Rscript of kn_rscript, or the install script with the local R and the default compiler flags), stat and date (GNU
# forms through gstat and gdate). The image is a dummy file with a matching record. Reads no data: the identity fits are on the synthetic
# counts of R/kn_d2_identity.R, limited to its first case (KN_D2_IDENTITY_CASES=1, a test switch; never set on the HPC).
set -uo pipefail
STUDY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
K="${T}/study"; B="${T}/bin"; mkdir -p "${K}/R" "${K}/hpc" "${K}/build/d2" "${K}/isolation" "${K}/log" "${K}/results" "${B}"
cp "${STUDY}"/R/kn_d2_identity.R "${STUDY}"/R/kn_guard.R "${STUDY}"/R/kn_boot_guard.R "${K}/R/"
cp "${STUDY}"/hpc/env.sh "${STUDY}"/hpc/study_path.sh "${STUDY}"/hpc/d2_build.sh "${STUDY}"/hpc/d2_identity.sh "${K}/hpc/"
cp -R "${STUDY}"/build/d2/src_db9893c "${K}/build/d2/"; cp "${STUDY}"/build/d2/EXPORT.sha256 "${STUDY}"/build/d2/make_src_d2.sh "${STUDY}"/build/d2/d2_build_common.sh "${K}/build/d2/"
cp -R "${STUDY}"/patches "${K}/"; cp "${STUDY}"/isolation/SEALED.tsv "${K}/isolation/"
echo "dummy image" > "${T}/image.sif"
printf '%s\n%s\n' efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9 "$(gstat -c '%s %Y' "${T}/image.sif")" > "${K}/log/sif_verified.txt"
cat > "${B}/apptainer" <<'MOCK'
#!/usr/bin/env bash
# apptainer exec [options] SIF /bin/bash -c SCRIPT [rscript ARGS...]
#   with "rscript": kn_rscript's call -> Rscript --vanilla ARGS (in the --pwd folder)
#   without:        the install script of hpc/d2_build.sh -> the same script with the local R and without the image's compiler flags
echo "$*" >> "${MOCK_DIR}/apptainer_calls.txt"
pwd_dir="."; while [[ $# -gt 0 && "$1" != /bin/bash ]]; do [[ "$1" == --pwd ]] && pwd_dir="$2"; shift; done
for v in $(env | sed -n 's/^APPTAINERENV_\([A-Za-z0-9_]*\)=.*/\1/p'); do export "${v}=$(printenv "APPTAINERENV_${v}")"; done
if [[ "${4:-}" == rscript ]]; then shift 4; cd "${pwd_dir}" && exec Rscript --vanilla "$@"; fi
script="${3//\/app\/eb\/software\/R\/4.4.2-gfbf-2024a\/bin\/R/R}"
script="${script//R_MAKEVARS_USER=/KN_MOCK_UNUSED=}"
cd "${pwd_dir}" && exec /bin/bash -c "${script}"
MOCK
cat > "${B}/stat" <<'MOCK'
#!/usr/bin/env bash
exec gstat "$@"
MOCK
cat > "${B}/date" <<'MOCK'
#!/usr/bin/env bash
exec gdate "$@"
MOCK
chmod +x "${B}"/*
export PATH="${B}:${PATH}" MOCK_DIR="${T}" KN_DIR="${K}" KN_SIF="${T}/image.sif"
# /etc/profile (sourced by the scripts) runs macOS's path_helper, which puts /usr/bin before the mocks: stat and date are also given as
# exported functions (a function wins over PATH); apptainer is found on PATH.
stat() { gstat "$@"; }; date() { gdate "$@"; }; export -f stat date
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass + 1)); else echo "FAIL $1"; fail=$((fail + 1)); [[ -f "${T}/out.txt" ]] && sed "s/^/   | /" "${T}/out.txt" | tail -12; fi; }
run() { (cd "${K}" && bash "$@") > "${T}/out.txt" 2>&1; echo $?; }
rec() { awk -F'\t' -v k="$2" '$1 == k { print $2 }' "$1"; }
sha() { shasum -a 256 "$1" | cut -d' ' -f1; }

check "a build name other than base or oracle is refused (exit 2)" '[[ "$(run hpc/d2_build.sh fast)" == 2 ]]'
check "base build: exit 0" '[[ "$(run hpc/d2_build.sh base)" == 0 ]]'
check "base build: the library, its record and the install log exist" '[[ -f "${K}/lib_d2_base/karst/libs/karst.so" && -s "${K}/lib_d2_base/D2_BUILD.tsv" && -s "${K}/lib_d2_base/D2_INSTALL.log" ]]'
check "base build record: build base, no patch order, source tree = export tree = EXPORT.sha256" \
  '[[ "$(rec "${K}/lib_d2_base/D2_BUILD.tsv" build)" == base && "$(rec "${K}/lib_d2_base/D2_BUILD.tsv" order_sha256)" == none && "$(rec "${K}/lib_d2_base/D2_BUILD.tsv" source_tree_sha256)" == "$(cut -d" " -f1 "${K}/build/d2/EXPORT.sha256")" && "$(rec "${K}/lib_d2_base/D2_BUILD.tsv" export_tree_sha256)" == "$(cut -d" " -f1 "${K}/build/d2/EXPORT.sha256")" ]]'
check "base build: the installed DESCRIPTION names the build" 'grep -q "^KnD2Build: base$" "${K}/lib_d2_base/karst/DESCRIPTION" && grep -q "^KnD2OrderSha256: none$" "${K}/lib_d2_base/karst/DESCRIPTION"'
check "a second base build is refused (never overwrites)" '[[ "$(run hpc/d2_build.sh base)" == 1 ]] && grep -q "Refusing to overwrite" "${T}/out.txt"'
# a changed patch: refused before anything is installed
cp "${K}/patches/d2/05_d2_OL1.patch" "${T}/05.keep"; echo "# changed" >> "${K}/patches/d2/05_d2_OL1.patch"
check "oracle build with a patch that does not have the sha256 of ORDER.tsv: refused, no library" '[[ "$(run hpc/d2_build.sh oracle)" != 0 ]] && grep -q "is not ORDER.tsv" "${T}/out.txt" && [[ ! -e "${K}/lib_d2_oracle/karst" ]]'
cp "${T}/05.keep" "${K}/patches/d2/05_d2_OL1.patch"
check "identity before the oracle build exists: refused" '[[ "$(run hpc/d2_identity.sh)" == 1 ]] && grep -q "missing library" "${T}/out.txt"'
check "oracle build: exit 0" '[[ "$(run hpc/d2_build.sh oracle)" == 0 ]]'
check "oracle build record: build oracle, the order hash is sha256 of patches/ORDER.tsv, another source tree than the export" \
  '[[ "$(rec "${K}/lib_d2_oracle/D2_BUILD.tsv" build)" == oracle && "$(rec "${K}/lib_d2_oracle/D2_BUILD.tsv" order_sha256)" == "$(sha "${K}/patches/ORDER.tsv")" && "$(rec "${K}/lib_d2_oracle/D2_BUILD.tsv" source_tree_sha256)" != "$(rec "${K}/lib_d2_oracle/D2_BUILD.tsv" export_tree_sha256)" ]]'
check "oracle build: the same source tree hash as the Mac build of the study folder" \
  '[[ ! -s "${STUDY}/build/d2/lib_d2_oracle/D2_BUILD.tsv" || "$(rec "${K}/lib_d2_oracle/D2_BUILD.tsv" source_tree_sha256)" == "$(rec "${STUDY}/build/d2/lib_d2_oracle/D2_BUILD.tsv" source_tree_sha256)" ]]'
# (R writes a long field of the installed DESCRIPTION on a continuation line)
check "oracle build: DESCRIPTION names the build and the patch order" 'grep -q "^KnD2Build: oracle$" "${K}/lib_d2_oracle/karst/DESCRIPTION" && grep -A1 "^KnD2OrderSha256:" "${K}/lib_d2_oracle/karst/DESCRIPTION" | grep -q "$(sha "${K}/patches/ORDER.tsv")"'
check "log/builds.tsv has one line per build, with the build hash of the record" \
  '[[ "$(wc -l < "${K}/log/builds.tsv" | tr -d " ")" == 2 ]] && grep -q "lib_d2_oracle: build_sha256 $(rec "${K}/lib_d2_oracle/D2_BUILD.tsv" build_sha256);" "${K}/log/builds.tsv" && grep -q "lib_d2_base: build_sha256 $(rec "${K}/lib_d2_base/D2_BUILD.tsv" build_sha256);" "${K}/log/builds.tsv"'
check "the install ran in the image call with the node's local folder bound (not --cleanenv-free, not in the study folder)" 'grep -q -- "--cleanenv --no-home --no-mount bind-paths" "${T}/apptainer_calls.txt" && grep -q "CMD INSTALL --library=" "${T}/apptainer_calls.txt" && ! ls "${K}"/build/d2/src_db9893c/src/*.o >/dev/null 2>&1'
export APPTAINERENV_KN_D2_IDENTITY_CASES=1
gate="${K}/log/gate_d2_identity.txt"
gv() { sed -n "s/^$1=//p" "${gate}"; }
# the reference library is required (version 2, D3 F2)
check "identity without KN_D2_REF_LIB: refused, no gate file" '[[ "$(run hpc/d2_identity.sh)" == 1 ]] && grep -q "KN_D2_REF_LIB is required" "${T}/out.txt" && [[ ! -e "${gate}" ]]'
export KN_D2_REF_LIB="${T}/nowhere"
check "a reference library without karst is refused" '[[ "$(run hpc/d2_identity.sh)" == 1 ]] && grep -q "KN_D2_REF_LIB has no karst" "${T}/out.txt" && [[ ! -e "${gate}" ]]'
export KN_D2_REF_LIB="${K}/lib_d2_oracle"
check "a reference library that is not a base build of the export (here the oracle build) is refused" '[[ "$(run hpc/d2_identity.sh)" == 1 ]] && grep -q "is not a base build of this study" "${T}/out.txt" && [[ ! -e "${gate}" ]]'
export KN_D2_REF_LIB="${K}/lib_d2_base"
check "identity check with the base build as reference (first case only): exit 0" '[[ "$(run hpc/d2_identity.sh)" == 0 ]]'
report="$(ls -t "${K}"/log/d2_identity_*.txt 2>/dev/null | head -1)"
check "identity report: both libraries fitted, the reference named as the base build itself, IDENTITY PASS, 4 of 4 objects" \
  '[[ -n "${report}" ]] && grep -q "build base" "${report}" && grep -q "build oracle" "${report}" && grep -q "it is the base build itself: no third fit" "${report}" && grep -q "^IDENTITY PASS: 4 of 4 objects identical" "${report}"'
check "gate file: PASS with the two build hashes" '[[ "$(sed -n 1p "${gate}")" == PASS && "$(gv oracle_build_sha256)" == "$(rec "${K}/lib_d2_oracle/D2_BUILD.tsv" build_sha256)" && "$(gv base_build_sha256)" == "$(rec "${K}/lib_d2_base/D2_BUILD.tsv" build_sha256)" ]]'
check "gate file: the reference library is named, with its build hash and its runner library hash (sha256 of karst:<DESCRIPTION> and karst:<rdb>)" \
  '[[ "$(gv reference_library)" == "${K}/lib_d2_base" && "$(gv reference_build_sha256)" == "$(rec "${K}/lib_d2_base/D2_BUILD.tsv" build_sha256)" && "$(gv reference_is_base)" == yes && "$(gv reference_library_hash_e2)" == "$(printf "karst:%s\nkarst:%s" "$(sha "${K}/lib_d2_base/karst/DESCRIPTION")" "$(sha "${K}/lib_d2_base/karst/R/karst.rdb")" | shasum -a 256 | cut -d" " -f1)" ]]'
check "identity results are under the results root" 'ls "${K}"/results/d2_identity/*/identity.tsv >/dev/null 2>&1 && ls "${K}"/results/d2_identity/*/base.rds "${K}"/results/d2_identity/*/oracle.rds >/dev/null 2>&1'
# another base build as reference (here a copy of the base library outside the study folder): a third fit, bound read only
cp -R "${K}/lib_d2_base" "${T}/lib_ref"
export KN_D2_REF_LIB="${T}/lib_ref"
check "with another base build as reference: three fits, IDENTITY PASS 8 of 8, the gate names it (not the base itself)" \
  '[[ "$(run hpc/d2_identity.sh)" == 0 ]] && grep -q "^IDENTITY PASS: 8 of 8 objects identical" "$(ls -t "${K}"/log/d2_identity_*.txt | head -1)" && [[ "$(sed -n 1p "${gate}")" == PASS && "$(gv reference_library)" == "${T}/lib_ref" && "$(gv reference_is_base)" == no && "$(gv reference_build_sha256)" == "$(gv base_build_sha256)" ]]'
check "a reference library outside the study folder is bound read only for its fit" 'grep -q -- "--bind ${T}/lib_ref:${T}/lib_ref:ro" "${T}/apptainer_calls.txt"'
# a fit that fails: the gate reads FAIL, exit 1 (the oracle library made unloadable for one run)
mv "${K}/lib_d2_oracle/karst/R/karst.rdb" "${T}/karst.rdb.keep"
export KN_D2_REF_LIB="${K}/lib_d2_base"
check "a library that cannot be fitted: exit 1 and FAIL in the gate file (never a stale PASS)" '[[ "$(run hpc/d2_identity.sh)" == 1 ]] && [[ "$(sed -n 1p "${gate}")" == FAIL ]]'
mv "${T}/karst.rdb.keep" "${K}/lib_d2_oracle/karst/R/karst.rdb"
echo
echo "${pass} passed, ${fail} failed"
[[ ${fail} -eq 0 ]]
