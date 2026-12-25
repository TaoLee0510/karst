#!/usr/bin/env bash
# Mock dry run of hpc/run2_submit.sh with the oracle plug-in of step D2 and --lib (fix round after the D3 audit, log/D3_D2.md:
# "what must follow" item 3, and F3). Runs on the Mac; nothing is submitted, nothing is synced.
#   bash R/tests/test_d2_submit.sh        (about 2 minutes; short R processes, one at a time; no fit)
# As R/tests/test_run2_submit.sh: the runner's code and the four design tables (the split guard's lookup) are copied into a
# temporary study folder (KN_DIR), with mocks first on PATH: sbatch (prints job ids, logs its arguments), apptainer (runs the
# Rscript of kn_rscript locally with the APPTAINERENV_* variables), stat and date (GNU forms). Added here: the D2 plug-in files, the
# E2 files it sources, the landscape code and the Mac simulator library (the plug-in loads the landscape evaluator), patches/, and
# copies of the two Mac builds of karst (build/d2/lib_d2_base, lib_d2_oracle) as KN_DIR/lib_d2_*. The image is a dummy file with a
# matching record; the task table is synthetic (ids of no design table) with its manifest. Reads no data.
# What it shows: the code hash of an oracle array is taken under the --lib library and is the build hash of that library; the
# plug-in's code files (the patches among them) are in both static checks, with no exclusion; and an array is refused at its
# submission without a gate of the identity check that reads PASS, with a reference library, for exactly that library.
set -uo pipefail
STUDY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
for l in "${STUDY}/build/d2/lib_d2_base" "${STUDY}/build/d2/lib_d2_oracle" "${STUDY}/build/lib_rvsim_kn_V4"; do [[ -d "${l}" ]] || { echo "missing ${l}"; exit 1; }; done
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
K="${T}/study"; B="${T}/bin"; H="${T}/home"
mkdir -p "${K}/R" "${K}/hpc" "${K}/scripts" "${K}/isolation" "${K}/log" "${K}/results/run2/tables" "${K}/design/tables" "${K}/landscape" "${K}/build/d2" "${B}" "${H}"
cp "${STUDY}"/R/kn_run2_*.R "${STUDY}"/R/kn_split_guard.R "${STUDY}"/R/kn_split_guard_check.R "${STUDY}"/R/kn_guard.R "${STUDY}"/R/kn_boot_guard.R \
   "${STUDY}"/R/kn_e2_lib.R "${STUDY}"/R/kn_e2_fit.R "${STUDY}"/R/kn_measures.R "${STUDY}"/R/kn_d2_lib.R "${STUDY}"/R/kn_d2_oracle.R "${STUDY}"/R/kn_d2_fit.R "${STUDY}"/R/kn_d2_plugins.R "${K}/R/"
cp "${STUDY}"/hpc/env.sh "${STUDY}"/hpc/study_path.sh "${STUDY}"/hpc/run2_*.sh "${K}/hpc/"
cp "${STUDY}"/scripts/kn_static_check.sh "${K}/scripts/"; cp "${STUDY}"/isolation/SEALED.tsv "${K}/isolation/"
cp "${STUDY}"/design/tables/{populations,datasets,datasets_bias,landscapes}.tsv "${K}/design/tables/"
cp -R "${STUDY}"/landscape/code "${K}/landscape/"; cp -R "${STUDY}"/patches "${K}/"
cp "${STUDY}"/build/d2/d2_build_common.sh "${STUDY}"/build/d2/EXPORT.sha256 "${K}/build/d2/"
cp -R "${STUDY}"/build/lib_rvsim_kn_V4 "${K}/lib_rvsim_kn"                      # hpc/env.sh: KN_LIB = KN_DIR/lib_rvsim_kn
cp -R "${STUDY}"/build/d2/lib_d2_base "${K}/lib_d2_base"; cp -R "${STUDY}"/build/d2/lib_d2_oracle "${K}/lib_d2_oracle"
echo "dummy image" > "${T}/image.sif"
printf '%s\n%s\n' efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9 "$(gstat -c '%s %Y' "${T}/image.sif")" > "${K}/log/sif_verified.txt"
echo "#!/bin/sh" > "${H}/submit_hourly_add_hours.sh"
# a task table: 60 oracle fit rows of karst (synthetic ids), and its manifest
TAB=results/run2/tables/tasks_d2_test.tsv
awk 'BEGIN { OFS = "\t"; print "task", "row_id", "kind", "method", "split", "dataset_id"
  for (i = 1; i <= 60; i++) { d = "synthetic_d2_test_" i; print i, d "__fit__karst__oracle__O-L1", "fit", "karst", "development", d } }' > "${K}/${TAB}"
printf 'role\tfile\tsha256\noutput\t%s\t%s\n' "${TAB}" "$(shasum -a 256 "${K}/${TAB}" | awk '{print $1}')" > "${K}/results/run2/tables/run2_tables_manifest.tsv"
cat > "${B}/sbatch" <<'MOCK'
#!/usr/bin/env bash
n=$(( $(cat "${MOCK_DIR}/n" 2>/dev/null || echo 1000) + 1 )); echo "${n}" > "${MOCK_DIR}/n"
echo "$*" >> "${MOCK_DIR}/sbatch_calls.txt"; echo "${n}"
MOCK
cat > "${B}/apptainer" <<'MOCK'
#!/usr/bin/env bash
# apptainer exec [options] SIF /bin/bash -c SCRIPT rscript ARGS...  ->  Rscript --vanilla ARGS (in the --pwd folder)
echo "$*" >> "${MOCK_DIR}/apptainer_calls.txt"
pwd_dir="."; while [[ $# -gt 0 && "$1" != /bin/bash ]]; do [[ "$1" == --pwd ]] && pwd_dir="$2"; shift; done
shift 4
for v in $(env | sed -n 's/^APPTAINERENV_\([A-Za-z0-9_]*\)=.*/\1/p'); do export "${v}=$(printenv "APPTAINERENV_${v}")"; done
cd "${pwd_dir}" && exec Rscript --vanilla "$@"
MOCK
chmod +x "${B}"/*
export PATH="${B}:${PATH}" MOCK_DIR="${T}" HOME="${H}" KN_DIR="${K}" KN_SIF="${T}/image.sif"
stat() { gstat "$@"; }; date() { gdate "$@"; }; export -f stat date
export D2_STUDY="${K}"; source "${K}/build/d2/d2_build_common.sh"
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass + 1)); else echo "FAIL $1"; fail=$((fail + 1)); [[ -f "${T}/out.txt" ]] && sed "s/^/   | /" "${T}/out.txt" | tail -10; fi; }
printf '%s\n' KN_KIND=fit KN_METHOD=karst KN_TABLE=${TAB} KN_GROUP="fit|karst|oracle|lit1" KN_TASKS=1-60 KN_N_TASKS=60 KN_MEM=8G KN_TIME=12:00:00 KN_CPU_HOURS=1.0 KN_VERDICT=ok KN_BASIS="test" > "${T}/r.env"
S() { (cd "${K}" && bash hpc/run2_submit.sh "$@") > "${T}/out.txt" 2>&1; echo $?; }
last_log() { ls -t "${K}"/log/run2_submissions/*.txt | head -1; }
D2=(--plugins R/kn_d2_plugins.R --lib "${K}/lib_d2_oracle")
gate="${K}/log/gate_d2_identity.txt"
osha="$(d2_build_sha "${K}/lib_d2_oracle")"; zero="$(printf '0%.0s' $(seq 1 64))"

check "no gate file of the identity check: the array is refused at its submission (the code hash cannot be taken)" \
  '[[ "$(S fit ${TAB} --report ${T}/r.env "${D2[@]}" --dry-run)" == 1 ]] && grep -q "could not compute the code hash" "${T}/out.txt" && grep -q "no oracle fit without a passed identity check: no gate file" "${T}/out.txt"'
d2_write_gate "${gate}" FAIL "${K}/lib_d2_oracle" "${K}/lib_d2_base" "${K}/lib_d2_base" yes none
check "a gate that reads FAIL: refused" '[[ "$(S fit ${TAB} --report ${T}/r.env "${D2[@]}" --dry-run)" == 1 ]] && grep -q "did not pass" "${T}/out.txt"'
printf 'PASS\noracle_build_sha256=%s\nbase_build_sha256=%s\nreference_library=none\ntime=x\n' "${osha}" "${zero}" > "${gate}"
check "a PASS without a reference library: refused" '[[ "$(S fit ${TAB} --report ${T}/r.env "${D2[@]}" --dry-run)" == 1 ]] && grep -q "had no reference library" "${T}/out.txt"'
printf 'PASS\noracle_build_sha256=%s\nbase_build_sha256=%s\nreference_library=%s\nreference_build_sha256=%s\ntime=x\n' "${zero}" "${zero}" "${K}/lib_d2_base" "${zero}" > "${gate}"
check "a PASS for another oracle build than the --lib library: refused" '[[ "$(S fit ${TAB} --report ${T}/r.env "${D2[@]}" --dry-run)" == 1 ]] && grep -q "passed for another oracle build" "${T}/out.txt"'
d2_write_gate "${gate}" PASS "${K}/lib_d2_oracle" "${K}/lib_d2_base" "${K}/lib_d2_base" yes none
check "with the gate PASS for this library and a reference library: dry run exit 0" '[[ "$(S fit ${TAB} --report ${T}/r.env "${D2[@]}" --dry-run)" == 0 ]]'
slog="$(last_log)"
check "the code hash is taken under the --lib R_LIBS; its library hash is the build hash of lib_d2_oracle (= the gate's)" \
  'grep -q "## code hash (under R_LIBS=${K}/lib_d2_oracle)" "${slog}" && grep -q "^library ${osha}$" "${slog}" && [[ "$(sed -n "s/^oracle_build_sha256=//p" "${gate}")" == "${osha}" ]]'
check "the plug-in's code files are listed: the D2 and E2 files, the landscape code, ORDER.tsv and the 8 patches" \
  '[[ "$(grep -c "^code_file " "${slog}")" == 20 && "$(grep -c "^code_file patches/.*\.patch$" "${slog}")" == 8 ]] && grep -q "^code_file patches/ORDER.tsv$" "${slog}" && grep -q "^code_file R/kn_d2_fit.R$" "${slog}" && grep -q "^code_file R/kn_e2_fit.R$" "${slog}" && grep -q "^code_file landscape/code/sim/sim_api.R$" "${slog}"'
check "both static checks ran on them and exited 0, with no exclusion of the path check and only the default one of the split-guard check" \
  'grep -q "kn_static_check: clean" "${slog}" && grep -q "kn_split_guard_check: scanned" "${slog}" && [[ "$(grep -c "^exit 0$" "${slog}")" == 2 ]] && grep -q "exclusions of the path check (rule 9, reasons in the package logs): none" "${slog}" && grep -q "exclusions of the split-guard check (rule 9, reasons in the package logs): R/tests/test_kn_measures.R$" "${slog}" && grep "^## scripts/kn_static_check.sh" "${slog}" | grep -q "patches/d2/07_d2_OL4.patch" && grep "^## Rscript R/kn_split_guard_check.R" "${slog}" | grep -q "R/kn_d2_oracle.R"'
check "the estimate line and one array piece of 60 tasks; a dry run submits nothing" 'grep -q "estimate: tasks 60, memory 8G, time 12:00:00" "${slog}" && grep -q "^0	1-60	60$" "${slog}" && [[ ! -f "${T}/sbatch_calls.txt" ]]'
check "without --lib: refused (no karst in the session: not the oracle build)" '[[ "$(S fit ${TAB} --report ${T}/r.env --plugins R/kn_d2_plugins.R --dry-run)" == 1 ]] && grep -q "could not compute the code hash" "${T}/out.txt"'
check "with the base build as --lib: refused (the oracle variants need the oracle build)" '[[ "$(S fit ${TAB} --report ${T}/r.env --plugins R/kn_d2_plugins.R --lib "${K}/lib_d2_base" --dry-run)" == 1 ]] && grep -q "need the D2 oracle build of karst" "${T}/out.txt"'
cp "${K}/patches/d2/06_d2_OL3.patch" "${T}/06.keep"; echo "# changed after the build" >> "${K}/patches/d2/06_d2_OL3.patch"
check "a patch file changed after the build: refused" '[[ "$(S fit ${TAB} --report ${T}/r.env "${D2[@]}" --dry-run)" == 1 ]] && grep -q "does not have the sha256 of patches/ORDER.tsv" "${T}/out.txt"'
cp "${T}/06.keep" "${K}/patches/d2/06_d2_OL3.patch"
check "a submission (mock sbatch): exit 0, one array and its monitor" '[[ "$(S fit ${TAB} --report ${T}/r.env "${D2[@]}")" == 0 ]] && [[ "$(grep -c -- "--qos=xxlarge" "${T}/sbatch_calls.txt")" == 1 && "$(grep -c -- "--qos=small" "${T}/sbatch_calls.txt")" == 1 ]]'
check "the array carries the plug-in file, the library path, the code hash and the node requirement to its tasks" \
  'grep -- "--qos=xxlarge" "${T}/sbatch_calls.txt" | grep -q "KN_RUN2_PLUGINS=R/kn_d2_plugins.R" && grep -- "--qos=xxlarge" "${T}/sbatch_calls.txt" | grep -q "KN_RUN2_LIBS=${K}/lib_d2_oracle" && grep -- "--qos=xxlarge" "${T}/sbatch_calls.txt" | grep -q "KN_CODE_HASH=$(sed -n "/^## code hash/{n;p;}" "$(last_log)")" && grep -- "--qos=xxlarge" "${T}/sbatch_calls.txt" | grep -q "KN_RUN2_REQUIRE_NODES=1"'
echo
echo "${pass} passed, ${fail} failed"
[[ ${fail} -eq 0 ]]
