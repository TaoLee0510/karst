#!/usr/bin/env bash
# Test of hpc/alfak_build_github.sh with a mock git and a mock apptainer (step SYNC2-prep). Runs on the Mac; nothing is submitted, no ssh, no HPC.
#   bash R/tests/test_alfak_build_github.sh        (about 3 minutes: two real installs of alfakR, one R process at a time)
# The real archives of the two pinned commits come from a clone of https://github.com/Richard-Beck/alfakR (source code only): KN_TEST_ALFAK_CLONE
# (a folder with a clone) or, if it is not set, a fresh clone into the temporary folder (needs the network on the Mac, made with the real git before the
# mocks are put on PATH). The mock git then answers the script's clone, rev-parse and archive calls from those archives; the pinned values in the script are
# never changed. Mock apptainer as in R/tests/test_d2_hpc.sh (the install runs with the local R and the default compiler flags).
set -uo pipefail
STUDY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
K="${T}/study"; B="${T}/bin"; mkdir -p "${K}/hpc" "${K}/log" "${B}" "${T}/tmp" "${T}/real" "${T}/tardir" "${T}/badtardir"
DEVC=f93b2d28550d8a39a9cfff22edf53cf4a50c875a; MAINC=4ad82b0c1a3a3d246222f4e910d79c51fededf61
DEVSHA=226685aeb0f93d6f9a3a57c89e86a15c9ee236acdb0ce3c84aaafad3b6442f1e; MAINSHA=9f147b9fc8fd271b0e3878a24972656937b3b3059aac0e3aad03ddccb4945298
clone="${KN_TEST_ALFAK_CLONE:-}"
if [[ -z "${clone}" ]]; then clone="${T}/clone"; git clone --quiet --no-checkout https://github.com/Richard-Beck/alfakR.git "${clone}" || { echo "cannot clone alfakR for the test (set KN_TEST_ALFAK_CLONE)"; exit 1; }; fi
git -C "${clone}" archive --format=tar "${DEVC}" > "${T}/real/alfakR_dev.tar"; git -C "${clone}" archive --format=tar "${MAINC}" > "${T}/real/alfakR_main.tar"
cp "${T}/real/alfakR_dev.tar" "${T}/tardir/alfakR_dev_f93b2d2.tar"; cp "${T}/real/alfakR_main.tar" "${T}/tardir/alfakR_main_4ad82b0.tar"
cp "${T}/real/alfakR_dev.tar" "${T}/badtardir/alfakR_dev_f93b2d2.tar"; cp "${T}/real/alfakR_dev.tar" "${T}/badtardir/alfakR_main_4ad82b0.tar"   # main = dev's archive: wrong
cp "${STUDY}"/hpc/env.sh "${STUDY}"/hpc/study_path.sh "${STUDY}"/hpc/alfak_build_github.sh "${K}/hpc/"
echo "dummy image" > "${T}/image.sif"
printf '%s\n%s\n' efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9 "$(gstat -c '%s %Y' "${T}/image.sif")" > "${K}/log/sif_verified.txt"
cat > "${B}/git" <<'MOCK'
#!/usr/bin/env bash
# mock git: clone (fails with MOCK_GIT_NONET=1), -C DIR rev-parse --verify X^{commit}, -C DIR archive --format=tar COMMIT
echo "git $*" >> "${MOCK_DIR}/git_calls.txt"
if [[ "$1" == clone ]]; then [[ "${MOCK_GIT_NONET:-0}" == 1 ]] && { echo "fatal: unable to access" >&2; exit 128; }; for a in "$@"; do d="$a"; done; mkdir -p "$d"; exit 0; fi
[[ "$1" == -C ]] || exit 99; shift 2
case "$1" in
  rev-parse) c="${3%%^*}"; if [[ "${MOCK_GIT_BADCOMMIT:-0}" == 1 ]]; then echo "0000000000000000000000000000000000000000"; else echo "${c}"; fi ;;
  archive) c="$3"; if [[ "${c:0:7}" == f93b2d2 ]]; then f="${MOCK_DIR}/real/alfakR_dev.tar"; else f="${MOCK_DIR}/real/alfakR_main.tar"; fi
           cat "${f}"; if [[ "${MOCK_GIT_TAMPER:-0}" == 1 ]]; then printf 'x'; fi ;;
  *) exit 98 ;;
esac
MOCK
cat > "${B}/apptainer" <<'MOCK'
#!/usr/bin/env bash
echo "$*" >> "${MOCK_DIR}/apptainer_calls.txt"
pwd_dir="."; while [[ $# -gt 0 && "$1" != /bin/bash ]]; do [[ "$1" == --pwd ]] && pwd_dir="$2"; shift; done
for v in $(env | sed -n 's/^APPTAINERENV_\([A-Za-z0-9_]*\)=.*/\1/p'); do export "${v}=$(printenv "APPTAINERENV_${v}")"; done
if [[ "${MOCK_IGNORE_RLIBS:-0}" == 1 ]]; then unset R_LIBS; fi   # an image that ignores R_LIBS: R loads the Mac's own alfakR (dev arguments)
if [[ "${4:-}" == rscript ]]; then shift 4; cd "${pwd_dir}" && exec Rscript --vanilla "$@"; fi
script="${3//\/app\/eb\/software\/R\/4.4.2-gfbf-2024a\/bin\/R/R}"
script="${script//R_MAKEVARS_USER=/KN_MOCK_UNUSED=}"
cd "${pwd_dir}" && exec /bin/bash -c "${script}"
MOCK
printf '#!/usr/bin/env bash\nexec gstat "$@"\n' > "${B}/stat"; printf '#!/usr/bin/env bash\nexec gdate "$@"\n' > "${B}/date"
chmod +x "${B}"/*
export TMPDIR="${T}/tmp" PATH="${B}:${PATH}" MOCK_DIR="${T}" KN_DIR="${K}" KN_SIF="${T}/image.sif"
# /etc/profile (sourced by the script) puts /usr/bin before the mocks on PATH: git, stat and date are also exported functions (a function wins over PATH)
stat() { gstat "$@"; }; date() { gdate "$@"; }; git() { "${B}/git" "$@"; }; export -f stat date git; export B
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass + 1)); else echo "FAIL $1"; fail=$((fail + 1)); [[ -f "${T}/out.txt" ]] && sed "s/^/   | /" "${T}/out.txt" | tail -12; fi; }
run() { (cd "${K}" && bash "$@") > "${T}/out.txt" 2>&1; echo $?; }
rec() { awk -F'\t' -v k="$2" '$1 == k { print $2 }' "$1"; }
sha() { shasum -a 256 "$1" | cut -d' ' -f1; }
DT="${K}/build/alfak_src/alfakR_dev_f93b2d2.tar"; MT="${K}/build/alfak_src/alfakR_main_4ad82b0.tar"
LD="${K}/lib_alfak_dev_f93b2d2"; LM="${K}/lib_alfak_main_4ad82b0"

check "the archives made from the real clone have the pinned sha256 (the Mac's, log/E2.md)" '[[ "$(sha "${T}/real/alfakR_dev.tar")" == "${DEVSHA}" && "$(sha "${T}/real/alfakR_main.tar")" == "${MAINSHA}" ]]'
check "no mode, or an unknown mode: usage, exit 2" '[[ "$(run hpc/alfak_build_github.sh)" == 2 && "$(run hpc/alfak_build_github.sh build)" == 2 ]]'
check "show-archive-commands prints both commits and both expected sha256 (nothing run)" '[[ "$(run hpc/alfak_build_github.sh show-archive-commands)" == 0 ]] && grep -q "${DEVC}" "${T}/out.txt" && grep -q "${MAINSHA}" "${T}/out.txt" && [[ ! -e "${K}/build/alfak_src/alfakR_dev_f93b2d2.tar" ]]'
check "install before fetch: refused (no archive), no library" '[[ "$(run hpc/alfak_build_github.sh install dev)" == 1 ]] && grep -q "does not exist" "${T}/out.txt" && [[ ! -e "${LD}" ]]'
check "install with a bad target name: exit 2" '[[ "$(run hpc/alfak_build_github.sh install all)" == 2 ]]'
export MOCK_GIT_NONET=1
check "fetch without network: refused, nothing stored" '[[ "$(run hpc/alfak_build_github.sh fetch)" == 1 ]] && grep -q "cannot clone" "${T}/out.txt" && [[ ! -e "${DT}" && ! -e "${MT}" ]]'
export MOCK_GIT_NONET=0 MOCK_GIT_TAMPER=1
check "fetch: an archive with another sha256 is refused, nothing stored (not even the first)" '[[ "$(run hpc/alfak_build_github.sh fetch)" == 1 ]] && grep -q "not the Mac" "${T}/out.txt" && [[ ! -e "${DT}" && ! -e "${MT}" ]]'
export MOCK_GIT_TAMPER=0 MOCK_GIT_BADCOMMIT=1
check "fetch: a commit that does not resolve to the pinned full hash is refused" '[[ "$(run hpc/alfak_build_github.sh fetch)" == 1 ]] && grep -q "resolves to" "${T}/out.txt" && [[ ! -e "${DT}" ]]'
export MOCK_GIT_BADCOMMIT=0
check "fetch --tar-dir with a wrong archive (main = dev): refused, nothing stored" '[[ "$(run hpc/alfak_build_github.sh fetch --tar-dir "${T}/badtardir")" == 1 ]] && grep -q "not the Mac" "${T}/out.txt" && [[ ! -e "${DT}" && ! -e "${MT}" ]]'
check "fetch --tar-dir with the right archives: exit 0, both stored with the pinned sha256" '[[ "$(run hpc/alfak_build_github.sh fetch --tar-dir "${T}/tardir")" == 0 && "$(sha "${DT}")" == "${DEVSHA}" && "$(sha "${MT}")" == "${MAINSHA}" ]]'
rm -f "${DT}" "${MT}"
check "fetch: exit 0, both archives stored with the pinned sha256, 'equals the Mac' printed" '[[ "$(run hpc/alfak_build_github.sh fetch)" == 0 && "$(sha "${DT}")" == "${DEVSHA}" && "$(sha "${MT}")" == "${MAINSHA}" ]] && grep -c "equals the Mac" "${T}/out.txt" | grep -q 2'
check "fetch: the clone URL is the public alfakR repository, and the commits are the pinned full hashes" 'grep -q "clone .*github.com/Richard-Beck/alfakR" "${T}/git_calls.txt" && grep -q "archive --format=tar ${DEVC}" "${T}/git_calls.txt" && grep -q "archive --format=tar ${MAINC}" "${T}/git_calls.txt"'
check "fetch a second time: exit 0, 'already stored', files unchanged" '[[ "$(run hpc/alfak_build_github.sh fetch)" == 0 ]] && grep -c "already stored" "${T}/out.txt" | grep -q 2 && [[ "$(sha "${DT}")" == "${DEVSHA}" ]]'
check "fetch recorded in log/builds.tsv (commits and archive sha256 of both)" 'grep -q "${DEVC} tar ${DEVSHA}" "${K}/log/builds.tsv" && grep -q "${MAINC} tar ${MAINSHA}" "${K}/log/builds.tsv"'
# a stored archive that was changed: install refuses before building
cp "${DT}" "${T}/dev.keep"; echo x >> "${DT}"
check "install with a changed stored archive: refused before any build, no library" '[[ "$(run hpc/alfak_build_github.sh install dev)" == 1 ]] && grep -q "not the pinned" "${T}/out.txt" && [[ ! -e "${LD}" ]] && [[ ! -s "${T}/apptainer_calls.txt" ]]'
cp "${T}/dev.keep" "${DT}"
export MOCK_IGNORE_RLIBS=1
check "install dev with an image that loads another alfakR (the Mac's own, with the dev arguments): refused (audit F3), no library folder, no record, no builds.tsv line, no temp folder left (F8)" \
  '[[ "$(run hpc/alfak_build_github.sh install dev)" == 1 ]] && grep -q "not in the library being built" "${T}/out.txt" && [[ ! -e "${LD}" ]] && ! grep -q "lib_alfak_dev" "${K}/log/builds.tsv" && [[ -z "$(ls "${T}/tmp")" ]]'
export MOCK_IGNORE_RLIBS=0
# R3 (fix round 2): the image ignores R_LIBS for the final folder only, so the first check passes and the second (on the copy) fails
cp "${B}/apptainer" "${B}/apptainer.keep"
sed 's|^if \[\[ "${MOCK_IGNORE_RLIBS:-0}" == 1 \]\]; then unset R_LIBS; fi.*|case "${R_LIBS:-}" in "${KN_DIR}"/*) unset R_LIBS ;; esac|' "${B}/apptainer.keep" > "${B}/apptainer"; chmod +x "${B}/apptainer"
check "a failed second check on a new folder: refused (exit 1), the folder just made is removed, no record, no builds.tsv line, no temp folder (R3, empty folder case)" \
  '[[ "$(run hpc/alfak_build_github.sh install dev)" == 1 && ! -e "${LD}" && -z "$(ls "${T}/tmp")" ]] && grep -q "copied library" "${T}/out.txt" && ! grep -q "lib_alfak_dev" "${K}/log/builds.tsv"'
mkdir -p "${LD}"; echo mine > "${LD}/OTHER.txt"
check "a failed second check in a folder that held another file: only alfakR and ALFAK_INSTALL.log are removed, the other file stays, the folder stays (R3)" \
  '[[ "$(run hpc/alfak_build_github.sh install dev)" == 1 && -f "${LD}/OTHER.txt" && ! -e "${LD}/alfakR" && ! -e "${LD}/ALFAK_INSTALL.log" && -z "$(ls "${T}/tmp")" ]]'
rm -rf "${LD}"; cp "${B}/apptainer.keep" "${B}/apptainer"; chmod +x "${B}/apptainer"
check "install dev: exit 0" '[[ "$(run hpc/alfak_build_github.sh install dev)" == 0 ]]'
check "install dev: the library, its install log and its record exist; main was not built" '[[ -f "${LD}/alfakR/libs/alfakR.so" && -s "${LD}/ALFAK_INSTALL.log" && -s "${LD}/ALFAK_BUILD.tsv" && ! -e "${LM}" ]]'
check "install dev: record has the commit, the archive sha256, a 64-hex library hash and alfak() with correct_efflux and landscape_data_output" \
  '[[ "$(rec "${LD}/ALFAK_BUILD.tsv" commit)" == "${DEVC}" && "$(rec "${LD}/ALFAK_BUILD.tsv" archive_sha256)" == "${DEVSHA}" && "$(rec "${LD}/ALFAK_BUILD.tsv" library_hash)" =~ ^[0-9a-f]{64}$ && "$(rec "${LD}/ALFAK_BUILD.tsv" alfak_args)" == *correct_efflux* && "$(rec "${LD}/ALFAK_BUILD.tsv" alfak_args)" == *landscape_data_output* ]]'
check "install dev: the record has the sha256 of DESCRIPTION and R/alfakR.rdb, the package version and the loaded path (the library's own folder) (F9)" \
  '[[ "$(rec "${LD}/ALFAK_BUILD.tsv" file_sha256:DESCRIPTION)" == "$(sha "${LD}/alfakR/DESCRIPTION")" && "$(rec "${LD}/ALFAK_BUILD.tsv" file_sha256:R/alfakR.rdb)" == "$(sha "${LD}/alfakR/R/alfakR.rdb")" && -n "$(rec "${LD}/ALFAK_BUILD.tsv" package_version)" && "$(cd "$(rec "${LD}/ALFAK_BUILD.tsv" loaded_path)" && pwd -P)" == "$(cd "${LD}" && pwd -P)" ]]'
check "install dev: the library hash is the sha256 of the lines of DESCRIPTION, rdb, rdx and so" \
  '[[ "$(for f in DESCRIPTION R/alfakR.rdb R/alfakR.rdx libs/alfakR.so; do printf "%s  %s\n" "$(sha "${LD}/alfakR/${f}")" "${f}"; done | shasum -a 256 | cut -d" " -f1)" == "$(rec "${LD}/ALFAK_BUILD.tsv" library_hash)" ]]'
check "install dev: the image's own alfakR is printed for the record" 'grep -q "the image.s own alfakR (record only)" "${T}/out.txt"'
check "install dev: log/builds.tsv has the line (commit, archive sha256, library hash)" 'grep -q "lib_alfak_dev_f93b2d2: commit ${DEVC}; archive sha256 ${DEVSHA}; library hash $(rec "${LD}/ALFAK_BUILD.tsv" library_hash)" "${K}/log/builds.tsv"'
check "install ran in the image call with the node-local folder bound" 'grep -q -- "--cleanenv --no-home --no-mount bind-paths" "${T}/apptainer_calls.txt" && grep -q "CMD INSTALL --library=" "${T}/apptainer_calls.txt"'
check "install dev again: refused, nothing overwritten" '[[ "$(run hpc/alfak_build_github.sh install dev)" == 1 ]] && grep -q "Refusing to overwrite" "${T}/out.txt"'
check "install both while dev exists: refused before building main (no main library)" '[[ "$(run hpc/alfak_build_github.sh install both)" == 1 ]] && grep -q "Refusing to overwrite" "${T}/out.txt" && [[ ! -e "${LM}" ]]'
check "install main: exit 0, record has alfak() without correct_efflux and landscape_data_output" '[[ "$(run hpc/alfak_build_github.sh install main)" == 0 && "$(rec "${LM}/ALFAK_BUILD.tsv" commit)" == "${MAINC}" && "$(rec "${LM}/ALFAK_BUILD.tsv" alfak_args)" != *correct_efflux* && "$(rec "${LM}/ALFAK_BUILD.tsv" alfak_args)" != *landscape_data_output* ]]'
check "log/builds.tsv: one fetch line (+1 for --tar-dir) and one line per library; two libraries differ in hash" '[[ "$(grep -c "^.*lib_alfak_" "${K}/log/builds.tsv")" == 2 && "$(rec "${LD}/ALFAK_BUILD.tsv" library_hash)" != "$(rec "${LM}/ALFAK_BUILD.tsv" library_hash)" ]]'
rm -rf "${LD}" "${LM}" "${K}/log/builds.tsv"
check "install both from nothing: exit 0, both libraries with their records, dev with and main without the two arguments, two lines in builds.tsv, no temp folder left" \
  '[[ "$(run hpc/alfak_build_github.sh install both)" == 0 && "$(rec "${LD}/ALFAK_BUILD.tsv" alfak_args)" == *landscape_data_output* && "$(rec "${LM}/ALFAK_BUILD.tsv" alfak_args)" != *correct_efflux* && "$(grep -c "lib_alfak_" "${K}/log/builds.tsv")" == 2 && -z "$(ls "${T}/tmp")" ]]'
echo "== ${pass} passed, ${fail} failed =="; [[ ${fail} == 0 ]]
