#!/usr/bin/env bash
# Test of hpc/run2_submit.sh and hpc/run2_array_task.sh with a mock sbatch (step RUN-2). Runs on the Mac; nothing is
# submitted, nothing is synced.
#   bash R/tests/test_run2_submit.sh
# Copies the runner's code and the four design tables (the split guard's lookup) into a temporary study folder (KN_DIR) and
# puts mocks first on PATH: sbatch (prints job ids and logs its arguments), apptainer (runs the Rscript of kn_rscript
# locally, with the APPTAINERENV_* variables), stat and date (GNU forms through gstat and gdate). The image is a dummy file
# with a matching record. A synthetic task table (ids of no design table, split "development") and its manifest; a test
# plug-in with one code file and one package installed into a temporary library (for --lib). Reads no data.
set -uo pipefail
STUDY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
K="${T}/study"; B="${T}/bin"; H="${T}/home"
mkdir -p "${K}/R" "${K}/hpc" "${K}/scripts" "${K}/isolation" "${K}/log" "${K}/results/run2/tables" "${K}/design/tables" "${B}" "${H}"
cp "${STUDY}"/R/kn_run2_*.R "${STUDY}"/R/kn_split_guard.R "${STUDY}"/R/kn_split_guard_check.R "${STUDY}"/R/kn_guard.R "${STUDY}"/R/kn_boot_guard.R \
   "${STUDY}"/R/kn_measures.R "${STUDY}"/R/kn_forecast_measures.R "${K}/R/"
cp "${STUDY}"/hpc/env.sh "${STUDY}"/hpc/study_path.sh "${STUDY}"/hpc/run2_*.sh "${K}/hpc/"
cp "${STUDY}"/scripts/kn_static_check.sh "${K}/scripts/"; cp "${STUDY}"/isolation/SEALED.tsv "${K}/isolation/"
cp "${STUDY}"/design/tables/{populations,datasets,datasets_bias,landscapes}.tsv "${K}/design/tables/"
echo "dummy image" > "${T}/image.sif"
printf '%s\n%s\n' efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9 "$(gstat -c '%s %Y' "${T}/image.sif")" > "${K}/log/sif_verified.txt"
echo "#!/bin/sh" > "${H}/submit_hourly_add_hours.sh"
# a task table: 141,680 karst fit rows and 10 alfak-dev rows (synthetic ids), and its manifest
TAB=results/run2/tables/tasks_test.tsv
awk 'BEGIN { OFS = "\t"; print "task", "row_id", "kind", "method", "split", "dataset_id"
  for (i = 1; i <= 141690; i++) { m = (i <= 141680) ? "karst" : "alfak-dev"; d = "synthetic_run2_test_" i; print i, d "__fit__" m "__default__default", "fit", m, "development", d } }' > "${K}/${TAB}"
printf 'role\tfile\tsha256\noutput\t%s\t%s\n' "${TAB}" "$(shasum -a 256 "${K}/${TAB}" | awk '{print $1}')" > "${K}/results/run2/tables/run2_tables_manifest.tsv"
# a test plug-in: one code file, one package from a temporary library
mkdir -p "${T}/src/kn2fakelib/R" "${T}/fakelib"
printf 'Package: kn2fakelib\nVersion: 0.0.1\nTitle: Test\nDescription: Test library of the RUN-2 submit test.\nLicense: GPL-2\nAuthor: test\nMaintainer: test <test@example.org>\n' > "${T}/src/kn2fakelib/DESCRIPTION"
echo 'export(kn2_fake)' > "${T}/src/kn2fakelib/NAMESPACE"; echo 'kn2_fake <- function() 1' > "${T}/src/kn2fakelib/R/f.R"
R CMD INSTALL --no-test-load --library="${T}/fakelib" "${T}/src/kn2fakelib" > "${T}/install.txt" 2>&1 || { echo "could not install the test library"; cat "${T}/install.txt"; exit 1; }
cat > "${K}/R/test_plugin.R" <<'EOF'
# a test plug-in for the submit test: one code file, one package
source(file.path(Sys.getenv("KN_STUDY"), "R", "test_plugin_code.R"))
kn_run2_register(list(name = "karst", kind = "fit", variants = "default", packages = "kn2fakelib", code_files = "R/test_plugin_code.R", run = test_run))
EOF
printf 'test_run <- function(input, ctx) list(status = "error", message = "test")\n' > "${K}/R/test_plugin_code.R"
cat > "${B}/sbatch" <<'EOF'
#!/usr/bin/env bash
n=$(( $(cat "${MOCK_DIR}/n" 2>/dev/null || echo 1000) + 1 )); echo "${n}" > "${MOCK_DIR}/n"
echo "$*" >> "${MOCK_DIR}/sbatch_calls.txt"; echo "${n}"
EOF
cat > "${B}/apptainer" <<'EOF'
#!/usr/bin/env bash
# apptainer exec [options] SIF /bin/bash -c SCRIPT rscript ARGS...  ->  Rscript --vanilla ARGS (in the --pwd folder)
echo "$*" >> "${MOCK_DIR}/apptainer_calls.txt"
pwd_dir="."; while [[ $# -gt 0 && "$1" != /bin/bash ]]; do [[ "$1" == --pwd ]] && pwd_dir="$2"; shift; done
shift 4
for v in $(env | sed -n 's/^APPTAINERENV_\([A-Za-z0-9_]*\)=.*/\1/p'); do export "${v}=$(printenv "APPTAINERENV_${v}")"; done
[[ -n "${MOCK_WARN:-}" ]] && echo "WARNING: planted container warning on stderr" >&2
[[ -n "${MOCK_JUNK:-}" && "$*" == *kn_run2_arrays.R* ]] && echo "planted junk line on stdout"
cd "${pwd_dir}" && exec Rscript --vanilla "$@"
EOF
chmod +x "${B}"/*
export PATH="${B}:${PATH}" MOCK_DIR="${T}" HOME="${H}" KN_DIR="${K}" KN_SIF="${T}/image.sif"
# /etc/profile (sourced by the scripts) runs macOS's path_helper, which puts /usr/bin before the mocks: stat and date, which
# exist there, are given as exported functions (a function wins over PATH); sbatch and apptainer are found on PATH.
stat() { gstat "$@"; }; date() { gdate "$@"; }; export -f stat date
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass + 1)); else echo "FAIL $1"; fail=$((fail + 1)); [[ -f "${T}/out.txt" ]] && sed "s/^/   | /" "${T}/out.txt" | tail -8; fi; }
rep() {   # a report .env: $1 file, then KEY=VALUE overrides
  local f="$1"; shift
  printf '%s\n' KN_KIND=fit KN_METHOD=karst KN_TABLE=${TAB} KN_GROUP="fit|karst|default|lit1" KN_TASKS=1-141680 KN_N_TASKS=141680 \
    KN_MEM=8G KN_TIME=12:00:00 KN_CPU_HOURS=1000.0 KN_VERDICT=ok KN_BASIS="test" > "${f}"
  for kv in "$@"; do sed -i '' "/^${kv%%=*}=/d" "${f}"; echo "${kv}" >> "${f}"; done
}
S() { (cd "${K}" && bash hpc/run2_submit.sh "$@") > "${T}/out.txt" 2>&1; echo $?; }
last_log() { ls -t "${K}"/log/run2_submissions/*.txt | head -1; }
rep "${T}/r.env"
STUB=(--plugins R/kn_run2_stub.R)

check "the stub plug-in is refused without KN_RUN2_ALLOW_STUB=1" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --dry-run)" == 1 ]] && grep -q "is the stub" "${T}/out.txt"'
export KN_RUN2_ALLOW_STUB=1
check "dry run: exit 0" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --dry-run)" == 0 ]]'
slog="$(last_log)"
check "both static checks ran and exited 0; their output is in the submission log" 'grep -q "kn_static_check: clean" "${slog}" && grep -q "kn_split_guard_check: scanned" "${slog}" && [[ "$(grep -c "^exit 0$" "${slog}")" == 2 ]]'
check "two exclusion lists (F17): the stub and test_kn_measures.R only in the split-guard list" 'grep -q "exclusions of the path check (rule 9, reasons in the package logs): none" "${slog}" && grep -q "exclusions of the split-guard check.*R/tests/test_kn_measures.R R/kn_run2_stub.R" "${slog}"'
check "the scanned count of the split-guard check is in the log and not below the files named (F19)" 'grep -q "## split-guard check scanned 12 R file(s)" "${slog}" && grep -q "12 R file(s) named directly and not excluded" "${slog}"'
check "the table's sha256 and the manifest are in the log (F7)" 'grep -q "# table sha256 $(shasum -a 256 "${K}/${TAB}" | cut -c1-64) = manifest" "${slog}"'
check "estimate line: tasks, memory, time, CPU-hours" 'grep -q "estimate: tasks 141680, memory 8G, time 12:00:00, cpu_hours 1000.0" "${slog}"'
check "141,680 tasks cut into two arrays (offsets 0 and 99,999)" 'grep -q "^0	1-99999	99999$" "${slog}" && grep -q "^99999	1-41681	41681$" "${slog}"'
check "dry run submits nothing" '[[ ! -f "${T}/sbatch_calls.txt" ]]'

check "submission: exit 0" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}")" == 0 ]]'
check "two arrays and two monitors submitted" '[[ "$(grep -c -- "--qos=xxlarge" "${T}/sbatch_calls.txt")" == 2 && "$(grep -c -- "--qos=small" "${T}/sbatch_calls.txt")" == 2 ]]'
check "array: time 12:00:00, mem 8G, one cpu, no throttle, offset and settings exported; nodes required by default for fits (F8)" 'grep -- "--qos=xxlarge" "${T}/sbatch_calls.txt" | grep -q -- "--time=12:00:00 --mem=8G --cpus-per-task=1" && ! grep -o -- "--array=[^ ]*" "${T}/sbatch_calls.txt" | grep -q "%" && grep -q "KN_ARRAY_OFFSET=99999,KN_RUN2_KIND=fit,KN_RUN2_METHOD=karst" "${T}/sbatch_calls.txt" && [[ "$(grep -c "KN_RUN2_REQUIRE_NODES=1," "${T}/sbatch_calls.txt")" == 2 ]]'
check "monitor: qos small, 3 days, the add-hours script with the array id" 'grep -- "--qos=small" "${T}/sbatch_calls.txt" | head -1 | grep -q -- "--time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${H}/submit_hourly_add_hours.sh 1001 3"'
check "log/run2_jobs.tsv: one line per array (offset, table sha256, mode) and per monitor" '[[ "$(awk -F"\t" "\$3 == \"array\"" "${K}/log/run2_jobs.tsv" | wc -l | tr -d " ")" == 2 && "$(awk -F"\t" "\$3 == \"monitor\"" "${K}/log/run2_jobs.tsv" | wc -l | tr -d " ")" == 2 ]] && awk -F"\t" "\$3 == \"array\" { print \$6 }" "${K}/log/run2_jobs.tsv" | paste -sd, - | grep -q "^0,99999$" && grep -q "table_sha256 [0-9a-f]\{64\}	mode report$" "${K}/log/run2_jobs.tsv"'
check "the array ids are in the submission log" 'grep -q "^1001	" "$(last_log)"'
check "--no-require-nodes switches the node requirement off" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --array 1-3 --no-require-nodes)" == 0 ]] && tail -2 "${T}/sbatch_calls.txt" | head -1 | grep -q "KN_RUN2_REQUIRE_NODES=,"'

check "--array outside the report is refused" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --array 200000 --dry-run)" == 1 ]] && grep -q "outside the report" "${T}/out.txt"'
check "--mem without --array is refused" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --mem 128G --dry-run)" == 1 ]]'
check "a fit rerun off the ladder of Tao (64G) is refused" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --array 5 --mem 64G --dry-run)" == 1 ]] && grep -q "ladder" "${T}/out.txt"'
check "a fit rerun at 128G is accepted" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --array 5,9 --mem 128G --dry-run)" == 0 ]] && grep -q "memory 128G" "${T}/out.txt"'
check "--final below 1000G is refused" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --array 5 --mem 256G --final --dry-run)" == 1 ]]'
check "a throttle is refused" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --array 1-5%2 --dry-run)" == 1 ]]'
rep "${T}/r13.env" KN_TIME=13:00:00
check "a time limit above 12:00:00 is refused" '[[ "$(S fit ${TAB} --report ${T}/r13.env "${STUB[@]}" --dry-run)" == 1 ]]'
rep "${T}/rnp.env" KN_VERDICT=no_pilot
check "a report without a pilot (verdict no_pilot) is refused" '[[ "$(S fit ${TAB} --report ${T}/rnp.env "${STUB[@]}" --dry-run)" == 1 ]]'
check "a report of another kind is refused" '[[ "$(S forecast ${TAB} --report ${T}/r.env "${STUB[@]}" --dry-run)" == 1 ]]'
check "the old --exclude is refused (two lists now)" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --exclude R/x.R --dry-run)" == 2 ]]'
# planted violations: in a --check file, and in a code file of a plug-in (F3)
printf 'x <- 1\ny <- "/%s/someone/elsewhere/file.rds"\n' Users > "${K}/R/planted_path.R"
check "a planted path outside the allowed roots fails the path check: refused" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --check R/planted_path.R --dry-run)" == 1 ]] && grep -q "OUTSIDE" "${T}/out.txt"'
printf 'x <- utils::read.delim("design/tables/datasets.tsv")\n' > "${K}/R/planted_reader.R"
check "a planted unguarded reader fails the split-guard check: refused" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --check R/planted_reader.R --dry-run)" == 1 ]] && grep -q "NO GUARD" "${T}/out.txt"'
check "an exclusion of the path check does not exclude from the split-guard check (F17)" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --check R/planted_reader.R --exclude-path R/planted_reader.R --dry-run)" == 1 ]] && grep -q "NO GUARD" "${T}/out.txt"'
check "an exclusion of the split-guard check lets that file pass it" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --check R/planted_reader.R --exclude-guard R/planted_reader.R --dry-run)" == 0 ]]'
check "the test plug-in without --lib: its package is not found, the code hash fails, refused (D2 log 7)" '[[ "$(S fit ${TAB} --report ${T}/r.env --plugins R/test_plugin.R --dry-run)" == 1 ]] && grep -q "package not installed: kn2fakelib" "${T}/out.txt"'
check "with --lib: the code hash is taken under that R_LIBS and hashes the library (not none)" '[[ "$(S fit ${TAB} --report ${T}/r.env --plugins R/test_plugin.R --lib ${T}/fakelib --dry-run)" == 0 ]] && grep -q "under R_LIBS=${T}/fakelib" "$(last_log)" && grep -q "^library [0-9a-f]\{64\}$" "$(last_log)"'
check "the plug-in's code file is in both static checks (F3)" 'grep "^## scripts/kn_static_check.sh" "$(last_log)" | grep -q "R/test_plugin_code.R" && grep "^## Rscript R/kn_split_guard_check.R" "$(last_log)" | grep -q "R/test_plugin_code.R"'
cp "${K}/R/test_plugin_code.R" "${T}/code_ok.R"; printf 'y <- "/%s/someone/elsewhere/file.rds"\n' Users >> "${K}/R/test_plugin_code.R"
check "a planted path in the plug-in's code file is caught without --check: refused (F3)" '[[ "$(S fit ${TAB} --report ${T}/r.env --plugins R/test_plugin.R --lib ${T}/fakelib --dry-run)" == 1 ]] && grep -q "OUTSIDE R/test_plugin_code.R" "${T}/out.txt"'
cp "${T}/code_ok.R" "${K}/R/test_plugin_code.R"; printf 'z <- function(dataset_id) readRDS(paste0(dataset_id, ".rds"))\n' >> "${K}/R/test_plugin_code.R"
check "a planted unguarded reader in the plug-in's code file is caught without --check: refused (F3)" '[[ "$(S fit ${TAB} --report ${T}/r.env --plugins R/test_plugin.R --lib ${T}/fakelib --dry-run)" == 1 ]] && grep -q "NO GUARD: R/test_plugin_code.R" "${T}/out.txt"'
cp "${T}/code_ok.R" "${K}/R/test_plugin_code.R"
# the table against its manifest (F7)
cp "${K}/${TAB}" "${T}/tab.bak"; echo "141691	x	fit	karst	development	synthetic_run2_test_x" >> "${K}/${TAB}"
check "a table whose sha256 differs from the manifest is refused (F7)" '[[ "$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --dry-run)" == 1 ]] && grep -q "differs from the manifest" "${T}/out.txt"'
cp "${T}/tab.bak" "${K}/${TAB}"
cp "${K}/${TAB}" "${K}/results/run2/tables/tasks_other.tsv"; rep "${T}/ro.env" KN_TABLE=results/run2/tables/tasks_other.tsv
check "a table that is not in the manifest is refused (F7)" '[[ "$(S fit results/run2/tables/tasks_other.tsv --report ${T}/ro.env "${STUB[@]}" --dry-run)" == 1 ]] && grep -q "is not an output of" "${T}/out.txt"'
# the pilot mode (F9)
check "--pilot without --mem is refused" '[[ "$(S fit ${TAB} --pilot --method karst --array 1-10 "${STUB[@]}" --dry-run)" == 1 ]]'
check "--pilot with tasks of another method is refused (the tasks are checked against the table)" '[[ "$(S fit ${TAB} --pilot --method karst --array 141679-141682 --mem 16G "${STUB[@]}" --dry-run)" == 1 ]] && grep -q "not of kind fit and method karst" "${T}/out.txt"'
n0="$(wc -l < "${T}/sbatch_calls.txt")"
check "--pilot submits the listed tasks at the given tier, marked pilot, CPU-hours as an upper bound" '[[ "$(S fit ${TAB} --pilot --method alfak-dev --array 141681-141690 --mem 16G --time 02:00:00 "${STUB[@]}")" == 0 ]] && grep -q "PILOT (no report)" "$(last_log)" && grep -q "estimate: tasks 10, memory 16G, time 02:00:00, cpu_hours at most 20 (pilot" "$(last_log)" && tail -1 "${K}/log/run2_jobs.tsv" | grep -q "monitor" && grep -q "mode pilot$" "${K}/log/run2_jobs.tsv" && [[ "$(( $(wc -l < "${T}/sbatch_calls.txt") - n0 ))" == 2 ]] && grep -q -- "--array=1-10 " "${T}/sbatch_calls.txt" && grep -q "KN_ARRAY_OFFSET=141680" "${T}/sbatch_calls.txt"'
check "--pilot above its cap is refused (--max-tasks 5, 10 tasks) (R6)" '[[ "$(S fit ${TAB} --pilot --method alfak-dev --array 141681-141690 --mem 16G --max-tasks 5 "${STUB[@]}" --dry-run)" == 1 ]] && grep -q "above its cap 5" "${T}/out.txt"'
check "--pilot above the default cap of 2000 is refused (R6)" '[[ "$(S fit ${TAB} --pilot --method karst --array 1-2001 --mem 16G "${STUB[@]}" --dry-run)" == 1 ]] && grep -q "above its cap 2000" "${T}/out.txt"'
check "kn_measures.R and kn_forecast_measures.R are in both static checks (R5)" 'grep "^## scripts/kn_static_check.sh" "$(last_log)" | grep -q "R/kn_measures.R R/kn_forecast_measures.R" && grep "^## Rscript R/kn_split_guard_check.R" "$(last_log)" | grep -q "R/kn_measures.R R/kn_forecast_measures.R"'
check "a planted warning on stderr does not stop a submission; it is written to the submission log (R3)" 'MOCK_WARN=1; export MOCK_WARN; r=$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --array 1-3); unset MOCK_WARN; [[ "${r}" == 0 ]] && [[ "$(grep -c "planted container warning" "$(last_log)")" -ge 2 ]] && grep -q "^code_hash\|^## code hash" "$(last_log)"'
n_mid="$(wc -l < "${T}/sbatch_calls.txt")"
check "a planted junk line on stdout of the piece cutter is refused before the first sbatch (R3)" 'MOCK_JUNK=1; export MOCK_JUNK; r=$(S fit ${TAB} --report ${T}/r.env "${STUB[@]}" --array 1-3); unset MOCK_JUNK; [[ "${r}" == 1 ]] && grep -q "a piece line is not" "${T}/out.txt" && [[ "$(wc -l < "${T}/sbatch_calls.txt")" == "${n_mid}" ]]'
n_before="$(wc -l < "${T}/sbatch_calls.txt")"
check "no refusal or dry run above submitted anything (4 + 2 + 2 + 2 calls)" '[[ "${n_before}" -eq 10 ]]'
# the array task
rm -f "${T}/apptainer_calls.txt"
(cd "${K}" && SLURM_ARRAY_TASK_ID=7 KN_ARRAY_OFFSET=99999 KN_TABLE="${TAB}" KN_RUN2_KIND=fit KN_RUN2_METHOD=karst KN_RUN2_PLUGINS=R/kn_run2_stub.R KN_RETRY_PAUSE=0 \
  bash hpc/run2_array_task.sh) > "${T}/out.txt" 2>&1; st=$?
check "array task: task = index 7 + offset 99,999 = 100006; a failed short attempt is retried once" '[[ ${st} -ne 0 ]] && grep -q "R/kn_run2_task.R ${TAB} 100006$" "${T}/apptainer_calls.txt" && [[ "$(grep -c "R/kn_run2_task.R" "${T}/apptainer_calls.txt")" == 2 ]]'
rm -f "${T}/apptainer_calls.txt"
(cd "${K}" && SLURM_ARRAY_TASK_ID=1 KN_ARRAY_OFFSET=0 KN_TABLE="${TAB}" KN_RUN2_KIND=truth KN_RETRY_PAUSE=0 bash hpc/run2_array_task.sh) > "${T}/out.txt" 2>&1
check "array task of kind truth runs R/kn_run2_truth.R" 'grep -q "R/kn_run2_truth.R ${TAB} 1$" "${T}/apptainer_calls.txt"'
echo; echo "${pass} passed, ${fail} failed"
[[ ${fail} -eq 0 ]]
