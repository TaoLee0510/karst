#!/usr/bin/env bash
# Test of hpc/d4_submit.sh and hpc/d4_array_task.sh with a mock sbatch (step D4-tab). Runs on the Mac; nothing is submitted,
# nothing is synced.
#   bash R/tests/test_kn_d4tab_submit.sh
# The mock set-up is the one of R/tests/test_run2_submit.sh (RUN-2; not edited): the code and the four design tables (the
# split guard's lookup) are copied into a temporary study folder (KN_DIR); mocks first on PATH: sbatch (prints job ids, logs
# its arguments), apptainer (runs the Rscript of kn_rscript locally with the APPTAINERENV_* variables), stat and date (GNU forms
# through gstat and gdate). A synthetic score table (ids of no design table, split "development", 100,010 chunks) and its
# manifest. Reads no data.
set -uo pipefail
STUDY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
K="${T}/study"; B="${T}/bin"; H="${T}/home"
mkdir -p "${K}/R" "${K}/hpc" "${K}/scripts" "${K}/isolation" "${K}/log" "${K}/results/run2/tables" "${K}/design/tables" "${B}" "${H}"
cp "${STUDY}"/R/kn_d4_*.R "${STUDY}"/R/kn_run2_lib.R "${STUDY}"/R/kn_run2_arrays.R "${STUDY}"/R/kn_split_guard.R "${STUDY}"/R/kn_split_guard_check.R \
   "${STUDY}"/R/kn_guard.R "${STUDY}"/R/kn_boot_guard.R "${STUDY}"/R/kn_measures.R "${K}/R/"
cp "${STUDY}"/hpc/env.sh "${STUDY}"/hpc/study_path.sh "${STUDY}"/hpc/d4_*.sh "${K}/hpc/"
cp "${STUDY}"/scripts/kn_static_check.sh "${K}/scripts/"; cp "${STUDY}"/isolation/SEALED.tsv "${K}/isolation/"
cp "${STUDY}"/design/tables/{populations,datasets,datasets_bias,landscapes}.tsv "${K}/design/tables/"
echo "dummy image" > "${T}/image.sif"
printf '%s\n%s\n' efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9 "$(gstat -c '%s %Y' "${T}/image.sif")" > "${K}/log/sif_verified.txt"
echo "#!/bin/sh" > "${H}/submit_hourly_add_hours.sh"
# a score table: 100,010 chunks of one fit each (synthetic ids), and its manifest
TAB=results/run2/tables/tasks_d4_score.tsv
awk 'BEGIN { OFS = "\t"; print "task", "chunk", "row_id", "kind", "purpose", "dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "n_tp", "method", "arm", "variant", "beta_own", "beta_fit", "fit_id", "fit_table"
  for (i = 1; i <= 100010; i++) { d = "d4tabsubmit-p" i "__T2-i1-d1"; f = d "__fit__karst__oracle__default"
    print i, i, f "__score", "score", "D4-tab", d, "d4tabsubmit-p" i, i, "MG-J2-P4-g", "main", "lit1", "abm_karst", "T2-i1-d1", "development", 10, 2, "karst", "oracle", "default", 0.00011, 0.00011, f, "test" } }' > "${K}/${TAB}"
printf 'role\tfile\tsha256\noutput\t%s\t%s\n' "${TAB}" "$(shasum -a 256 "${K}/${TAB}" | awk '{print $1}')" > "${K}/results/run2/tables/d4_score_tables_manifest.tsv"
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
cd "${pwd_dir}" && exec Rscript --vanilla "$@"
EOF
chmod +x "${B}"/*
export PATH="${B}:${PATH}" MOCK_DIR="${T}" HOME="${H}" KN_DIR="${K}" KN_SIF="${T}/image.sif"
stat() { gstat "$@"; }; date() { gdate "$@"; }; export -f stat date
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass + 1)); else echo "FAIL $1"; fail=$((fail + 1)); [[ -f "${T}/out.txt" ]] && sed "s/^/   | /" "${T}/out.txt" | tail -8; fi; }
S() { (cd "${K}" && bash hpc/d4_submit.sh "$@") > "${T}/out.txt" 2>&1; echo $?; }
last_log() { ls -t "${K}"/log/d4_submissions/*.txt | head -1; }

check "refused: no --mem" '[[ "$(S ${TAB} --dry-run)" == 1 ]] && grep -q "must be a tier" "${T}/out.txt"'
check "refused: --mem that is not a tier" '[[ "$(S ${TAB} --mem 3G --dry-run)" == 1 ]]'
check "refused: a % throttle" '[[ "$(S ${TAB} --mem 4G --chunks 1-10%5 --dry-run)" == 1 ]] && grep -q "throttle" "${T}/out.txt"'
check "refused: a time limit above 12:00:00" '[[ "$(S ${TAB} --mem 4G --time 13:00:00 --dry-run)" == 1 ]]'
check "refused: --final below 1000G" '[[ "$(S ${TAB} --mem 4G --final --dry-run)" == 1 ]]'
check "refused: --supersede without --chunks" '[[ "$(S ${TAB} --mem 4G --supersede --dry-run)" == 1 ]]'
check "dry run of every chunk: exit 0" '[[ "$(S ${TAB} --mem 4G --dry-run)" == 0 ]]'
slog="$(last_log)"
check "both static checks ran and exited 0; output in the submission log" 'grep -q "kn_static_check: clean" "${slog}" && grep -q "kn_split_guard_check: scanned" "${slog}" && [[ "$(grep -c "^exit 0$" "${slog}")" == 2 ]]'
check "the split-guard check scanned every R file named (8 of 8)" 'grep -q "## split-guard check scanned 8 R file(s); 8 R file(s) named directly" "${slog}"'
check "the table sha256 and the manifest are in the log" 'grep -q "# table sha256 $(shasum -a 256 "${K}/${TAB}" | cut -c1-64) = manifest" "${slog}"'
hash="$(cd "${K}" && KN_STUDY="${K}" Rscript R/kn_d4_score.R --code-hash 2>/dev/null)"
check "the code hash is the score step's (R/kn_d4_score.R --code-hash)" '[[ "${hash}" =~ ^[0-9a-f]{64}$ ]] && grep -q "^${hash}$" "${slog}"'
check "every chunk checked against the table through the split guard (n_chunks 100010)" 'grep -q "^n_chunks 100010$" "${slog}" && grep -q "^all 1-100010$" "${slog}"'
check "estimate line: 100010 tasks, 4G, 12:00:00, CPU-hours" 'grep -q "## estimate: tasks 100010 (one data set each), memory 4G, time 12:00:00, cpu_hours" "${slog}"'
check "two pieces below the Slurm limits (offsets 0 and 99999)" 'grep -q "^0	1-99999	99999$" "${slog}" && grep -q "^99999	1-11	11$" "${slog}"'
check "refused: a chunk that is not in the table" '[[ "$(S ${TAB} --mem 4G --chunks 5,100011 --dry-run)" == 1 ]] && grep -q "not chunks of the table" "${T}/out.txt"'
cp "${K}/${TAB}" "${T}/tab.bak"; echo "extra" >> "${K}/${TAB}"
check "refused: a table whose sha256 differs from the manifest" '[[ "$(S ${TAB} --mem 4G --dry-run)" == 1 ]] && grep -q "differs from the manifest" "${T}/out.txt"'
cp "${T}/tab.bak" "${K}/${TAB}"
cp "${K}/${TAB}" "${K}/results/run2/tables/other.tsv"
check "refused: a table that is not an output of the manifest" '[[ "$(S results/run2/tables/other.tsv --mem 4G --dry-run)" == 1 ]] && grep -q "is not an output" "${T}/out.txt"'
mkdir -p "${K}/extra"; printf 'x <- readRDS("/%s/someone/elsewhere/file.rds")\n' Users > "${K}/extra/planted_path.R"   # assembled at run time: this file stays clean
check "refused: a planted outside path in a --check file (path check)" '[[ "$(S ${TAB} --mem 4G --check extra/planted_path.R --dry-run)" == 1 ]] && grep -q "static check did not exit 0" "${T}/out.txt"'
printf 'f <- function(dataset_id) readRDS(paste0(dataset_id, ".rds"))\n' > "${K}/extra/planted_reader.R"
check "refused: a planted unguarded reader in a --check file (split-guard check)" '[[ "$(S ${TAB} --mem 4G --check extra/planted_reader.R --dry-run)" == 1 ]] && grep -q "kn_split_guard_check 1" "${T}/out.txt"'
rm -f "${T}/sbatch_calls.txt"
check "submission of chunks 1-5 and 100001-100010 at 8G: exit 0" '[[ "$(S ${TAB} --mem 8G --chunks 1-5,100001-100010)" == 0 ]]'
check "two arrays and two monitors" '[[ "$(grep -c -- "--array=" "${T}/sbatch_calls.txt")" == 2 && "$(grep -c -- "--qos=small --time=3-00:00:00" "${T}/sbatch_calls.txt")" == 2 ]]'
check "array settings: qos xxlarge, 12:00:00, 8G, one CPU, no throttle, the d4 array task" '! grep -- "--array=" "${T}/sbatch_calls.txt" | grep -v -- "--qos=xxlarge --time=12:00:00 --mem=8G --cpus-per-task=1" | grep -q . && ! grep -o -- "--array=[^ ]*" "${T}/sbatch_calls.txt" | grep -q "%" && [[ "$(grep -c "hpc/d4_array_task.sh" "${T}/sbatch_calls.txt")" == 2 ]]'
check "the code hash and the offsets are exported to the tasks" 'grep -q "KN_CODE_HASH=${hash}" "${T}/sbatch_calls.txt" && grep -q "KN_ARRAY_OFFSET=0," "${T}/sbatch_calls.txt" && grep -q "KN_ARRAY_OFFSET=100000," "${T}/sbatch_calls.txt"'
check "log/d4_jobs.tsv: one line per array and per monitor" '[[ "$(grep -c "	array	" "${K}/log/d4_jobs.tsv")" == 2 && "$(grep -c "	monitor	" "${K}/log/d4_jobs.tsv")" == 2 ]]'
# the array task: chunk = index + offset; the score step runs; a missing truth record is exit 3 and is not retried
rm -f "${T}/apptainer_calls.txt"
st=0; (cd "${K}" && SLURM_ARRAY_TASK_ID=2 KN_ARRAY_OFFSET=3 KN_TABLE="${TAB}" KN_CODE_HASH="${hash}" KN_RETRY_PAUSE=0 bash hpc/d4_array_task.sh) > "${T}/out.txt" 2>&1 || st=$?
check "array task: chunk 5 (= 2 + 3) scored by R/kn_d4_score.R; no truth record -> exit 3, no retry" '[[ ${st} == 3 ]] && [[ "$(grep -c "kn_d4_score.R ${TAB} 5" "${T}/apptainer_calls.txt")" == 1 ]] && grep -q "truth record is missing" "${T}/out.txt"'

# ---- the table job (hpc/d4_tables_submit.sh, hpc/d4_tables_job.sh) ----
mkdir -p "${K}/results/run2/truth_counts/t"
printf 'condition_id\tdesign_id\tgenerator\tmeasure\trate_set\tlabel\nMG-J2-P4-g\tT2-i1-d1\tabm_karst\tfit\tmain\t\n' > "${K}/results/run2/truth_counts/t/truth_cells.tsv"
CELLS=results/run2/truth_counts/t/truth_cells.tsv
TS() { (cd "${K}" && bash hpc/d4_tables_submit.sh "$@") > "${T}/out.txt" 2>&1; echo $?; }
check "tables: dry run exit 0; both static checks exit 0, 5 R files scanned; default memory 128G" '[[ "$(TS ${TAB} ${CELLS} lab1 --dry-run)" == 0 ]] && grep -q "kn_static_check: clean" "${T}/out.txt" && grep -q "scanned 5 R file(s); 5 named" "${T}/out.txt" && grep -q "memory 128G" "${T}/out.txt"'
check "tables: refused: a memory that is not a tier; a label with a path" '[[ "$(TS ${TAB} ${CELLS} lab1 --mem 100G --dry-run)" == 1 && "$(TS ${TAB} ${CELLS} a/b --dry-run)" == 1 ]]'
rm -f "${T}/sbatch_calls.txt"
check "tables: one job (xxlarge, 12:00:00, 128G, one CPU) and one monitor" '[[ "$(TS ${TAB} ${CELLS} lab1)" == 0 ]] && [[ "$(grep -c -- "--qos=xxlarge --time=12:00:00 --mem=128G --cpus-per-task=1" "${T}/sbatch_calls.txt")" == 1 && "$(grep -c -- "--qos=small --time=3-00:00:00" "${T}/sbatch_calls.txt")" == 1 ]] && grep -q "hpc/d4_tables_job.sh" "${T}/sbatch_calls.txt"'
mkdir -p "${K}/results/run2/d4_tables/lab1"
check "tables: refused when the label's folder exists (never overwritten)" '[[ "$(TS ${TAB} ${CELLS} lab1 --dry-run)" == 1 ]] && grep -q "never overwritten" "${T}/out.txt"'
check "tables: refused when the label's folder exists, also with --check-only (D3-T F3)" '[[ "$(TS ${TAB} ${CELLS} lab1 --check-only --dry-run)" == 1 ]] && grep -q "never overwritten" "${T}/out.txt"'
rm -f "${T}/sbatch_calls.txt"
check "tables: --allow-missing is logged and passed to the job (D3-T F2)" '[[ "$(TS ${TAB} ${CELLS} lab2 --allow-missing)" == 0 ]] && grep -q "KN_TABLES_ALLOW=--allow-missing" "${T}/sbatch_calls.txt" && grep -q "missing fits: --allow-missing" "$(ls -t "${K}"/log/d4_submissions/*__tables.txt | head -1)"'
st=0; (cd "${K}" && KN_TABLE="${TAB}" KN_CELLS="${CELLS}" KN_LABEL=chk KN_TABLES_MODE=--check-only bash hpc/d4_tables_job.sh) > "${T}/out.txt" 2>&1 || st=$?
check "tables job body (--check-only): runs R/kn_d4_tables.R, every fit missing, exit 0" '[[ ${st} == 0 ]] && grep -q "fit missing (no completed fit record): 100010" "${T}/out.txt" && [[ -f "${K}/results/run2/d4_tables/chk/missing.tsv" ]]'
echo "${pass} passed, ${fail} failed"
[[ ${fail} == 0 ]]
