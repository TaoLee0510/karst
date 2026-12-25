#!/usr/bin/env bash
# Test of hpc/e4_submit.sh, hpc/e4_array_task.sh, hpc/e4_job_submit.sh and hpc/e4_job.sh with a mock sbatch (step E4). Runs on
# the Mac; nothing is submitted, nothing is synced.   bash R/tests/test_kn_e4_submit.sh
# The mock set-up is the one of R/tests/test_kn_d4tab_submit.sh (not edited): the code and the four design tables (the split
# guard's lookup) in a temporary study folder; mocks first on PATH: sbatch, apptainer (runs the Rscript locally with the
# APPTAINERENV_* variables), stat and date (GNU forms). Synthetic tables (ids of no design table) with their manifests. Reads no
# data. The simulator is not loaded (KN_E4_NO_SIM=1): no engine runs here.
set -uo pipefail
STUDY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
K="${T}/study"; B="${T}/bin"; H="${T}/home"
mkdir -p "${K}/R" "${K}/hpc" "${K}/scripts" "${K}/isolation" "${K}/log" "${K}/results/run2/tables" "${K}/design/tables" "${K}/landscape/code/sim/landscape" "${B}" "${H}"
cp "${STUDY}"/R/kn_e4_*.R "${STUDY}"/R/kn_e2_lib.R "${STUDY}"/R/kn_e2_forecast.R "${STUDY}"/R/kn_run2_truth_lib.R "${STUDY}"/R/kn_run2_lib.R \
   "${STUDY}"/R/kn_run2_arrays.R "${STUDY}"/R/kn_run2_task.R "${STUDY}"/R/kn_split_guard.R "${STUDY}"/R/kn_split_guard_check.R "${STUDY}"/R/kn_guard.R "${STUDY}"/R/kn_boot_guard.R \
   "${STUDY}"/R/kn_measures.R "${STUDY}"/R/kn_forecast_measures.R "${K}/R/"
cp "${STUDY}"/landscape/code/sim/sim_api.R "${K}/landscape/code/sim/"; cp "${STUDY}"/landscape/code/sim/landscape/{kn_landscape.R,landscape.R} "${K}/landscape/code/sim/landscape/"
cp "${STUDY}"/hpc/env.sh "${STUDY}"/hpc/study_path.sh "${STUDY}"/hpc/e4_*.sh "${K}/hpc/"
cp "${STUDY}"/scripts/kn_static_check.sh "${K}/scripts/"; cp "${STUDY}"/isolation/SEALED.tsv "${K}/isolation/"
cp "${STUDY}"/design/tables/{populations,datasets,datasets_bias,landscapes}.tsv "${K}/design/tables/"
echo "dummy image" > "${T}/image.sif"
printf '%s\n%s\n' efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9 "$(gstat -c '%s %Y' "${T}/image.sif")" > "${K}/log/sif_verified.txt"
echo "#!/bin/sh" > "${H}/submit_hourly_add_hours.sh"
# a score table of 100,010 chunks (one run each) and an attribution forecast table of 30 rows, with their manifests
STAB=results/run2/tables/tasks_e4_score_baseline.tsv; FTAB=results/run2/tables/tasks_e4_att_forecast.tsv
awk 'BEGIN { OFS = "\t"; print "task", "chunk", "row_id", "kind", "purpose", "dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "n_tp", "method", "arm", "variant", "beta_own", "beta_fit", "beta_forecast", "fit_ids", "fc_id", "fc_table"
  for (i = 1; i <= 100010; i++) { d = "e4submit-p" i "__T2-i1-d1"; f = d "__fc__karst__default__none"
    print i, i, f "__score", "score", "E4-score", d, "e4submit-p" i, i, "MG-J2-P4-g", "M-G patchy", "lit1", "abm_karst", "T2-i1-d1", "development", 10, 2, "karst", "default", "none", 0.00011, 0.00005, 0.00005, d "__fit__karst__default__default", f, "test" } }' > "${K}/${STAB}"
printf 'role\tfile\tsha256\noutput\t%s\t%s\n' "${STAB}" "$(shasum -a 256 "${K}/${STAB}" | awk '{print $1}')" > "${K}/${STAB%.tsv}.manifest.tsv"
awk 'BEGIN { OFS = "\t"; print "task", "row_id", "kind", "purpose", "dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "n_tp", "method", "arm", "variant", "beta_own", "beta_fit", "beta_forecast", "fit_ids", "seed_key"
  for (i = 1; i <= 30; i++) { d = "e4submit-p" i "__T2-i1-d1"
    print i, d "__fc__karst__default__L_in", "forecast", "E4", d, "e4submit-p" i, i, "MG-J2-P4-g", "M-G patchy", "lit1", "abm_karst", "T2-i1-d1", "development", 10, 2, "karst", "default", "L_in", 0.00011, 0.00005, 0.00005, d "__fit__karst__default__default", "E1|forecast_abm|" d } }' > "${K}/${FTAB}"
printf 'role\tfile\tsha256\noutput\t%s\t%s\n' "${FTAB}" "$(shasum -a 256 "${K}/${FTAB}" | awk '{print $1}')" > "${K}/results/run2/tables/e4_att_tables_manifest.tsv"
cat > "${B}/sbatch" <<'EOS'
#!/usr/bin/env bash
n=$(( $(cat "${MOCK_DIR}/n" 2>/dev/null || echo 1000) + 1 )); echo "${n}" > "${MOCK_DIR}/n"
echo "$*" >> "${MOCK_DIR}/sbatch_calls.txt"; echo "${n}"
EOS
cat > "${B}/sacct" <<'EOS'
#!/usr/bin/env bash
# mock sacct: the first array job of -j: chunk 3 killed for memory at 8G, chunk 1 completed
echo "$*" >> "${MOCK_DIR}/sacct_calls.txt"
ids=""; while [[ $# -gt 0 ]]; do [[ "$1" == -j ]] && ids="$2"; shift; done
j="${ids%%,*}"
printf '%s_3|OUT_OF_MEMORY|8G|0:125\n%s_1|COMPLETED|8G|0:0\n' "${j}" "${j}"
EOS
cat > "${B}/apptainer" <<'EOS'
#!/usr/bin/env bash
echo "$*" >> "${MOCK_DIR}/apptainer_calls.txt"
pwd_dir="."; while [[ $# -gt 0 && "$1" != /bin/bash ]]; do [[ "$1" == --pwd ]] && pwd_dir="$2"; shift; done
shift 4
for v in $(env | sed -n 's/^APPTAINERENV_\([A-Za-z0-9_]*\)=.*/\1/p'); do export "${v}=$(printenv "APPTAINERENV_${v}")"; done
cd "${pwd_dir}" && exec Rscript --vanilla "$@"
EOS
chmod +x "${B}"/*
export PATH="${B}:${PATH}" MOCK_DIR="${T}" HOME="${H}" KN_DIR="${K}" KN_SIF="${T}/image.sif" APPTAINERENV_KN_E4_NO_SIM=1 APPTAINERENV_R_LIBS_USER="${R_LIBS_USER:-}"
stat() { gstat "$@"; }; date() { gdate "$@"; }; export -f stat date
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass + 1)); else echo "FAIL $1"; fail=$((fail + 1)); [[ -f "${T}/out.txt" ]] && sed "s/^/   | /" "${T}/out.txt" | tail -8; fi; }
S() { (cd "${K}" && bash hpc/e4_submit.sh "$@") > "${T}/out.txt" 2>&1; echo $?; }
last_log() { ls -t "${K}"/log/e4_submissions/*.txt | head -1; }

check "refused: a step that is not score or forecast" '[[ "$(S fit ${STAB} --mem 4G --dry-run)" == 1 ]]'
check "refused: no --mem; a throttle; time above 12 h; --final below 1000G; --supersede without --list" '[[ "$(S score ${STAB} --dry-run)" == 1 && "$(S score ${STAB} --mem 4G --list 1-10%5 --dry-run)" == 1 && "$(S score ${STAB} --mem 4G --time 13:00:00 --dry-run)" == 1 && "$(S score ${STAB} --mem 4G --final --dry-run)" == 1 && "$(S score ${STAB} --mem 4G --supersede --dry-run)" == 1 ]]'
check "score: dry run of every chunk: exit 0" '[[ "$(S score ${STAB} --mem 4G --dry-run)" == 0 ]]'
slog="$(last_log)"
check "score: both static checks exit 0; every R file named was scanned" 'grep -q "kn_static_check: clean" "${slog}" && [[ "$(grep -c "^exit 0$" "${slog}")" == 2 ]] && grep -q "## split-guard check scanned 12 R file(s); 12 R file(s) named directly" "${slog}"'
hash="$(cd "${K}" && KN_STUDY="${K}" Rscript R/kn_e4_score.R --code-hash 2>/dev/null)"
check "score: the code hash is the score step's; the table sha256 is logged" '[[ "${hash}" =~ ^[0-9a-f]{64}$ ]] && grep -q "^${hash}$" "${slog}" && grep -q "# table sha256 $(shasum -a 256 "${K}/${STAB}" | cut -c1-64) = manifest" "${slog}"'
check "score: chunks checked through the split guard; two pieces below the Slurm limits" 'grep -q "^n_chunks 100010$" "${slog}" && grep -q "^0	1-99999	99999$" "${slog}" && grep -q "^99999	1-11	11$" "${slog}"'
check "score: refused: a chunk outside the table" '[[ "$(S score ${STAB} --mem 4G --list 5,100011 --dry-run)" == 1 ]] && grep -q "not chunks of the table" "${T}/out.txt"'
cp "${K}/${STAB}" "${T}/tab.bak"; echo "extra" >> "${K}/${STAB}"
check "score: refused: a table whose sha256 differs from the manifest" '[[ "$(S score ${STAB} --mem 4G --dry-run)" == 1 ]] && grep -q "differs from the manifest" "${T}/out.txt"'
cp "${T}/tab.bak" "${K}/${STAB}"
mkdir -p "${K}/extra"; printf 'f <- function(dataset_id) readRDS(paste0(dataset_id, ".rds"))\n' > "${K}/extra/planted_reader.R"
check "score: refused: a planted unguarded reader in a --check file" '[[ "$(S score ${STAB} --mem 4G --check extra/planted_reader.R --dry-run)" == 1 ]] && grep -q "kn_split_guard_check 1" "${T}/out.txt"'
rm -f "${T}/sbatch_calls.txt"
check "score: submission of chunks 1-5 and 100001-100010: two arrays, two monitors, the e4 array task, step and hash exported" '[[ "$(S score ${STAB} --mem 8G --list 1-5,100001-100010)" == 0 ]] && [[ "$(grep -c -- "--array=" "${T}/sbatch_calls.txt")" == 2 && "$(grep -c -- "--qos=small --time=3-00:00:00" "${T}/sbatch_calls.txt")" == 2 ]] && grep -q "KN_E4_STEP=score" "${T}/sbatch_calls.txt" && grep -q "KN_CODE_HASH=${hash}" "${T}/sbatch_calls.txt" && [[ "$(grep -c "hpc/e4_array_task.sh" "${T}/sbatch_calls.txt")" == 2 ]] && ! grep -o -- "--array=[^ ]*" "${T}/sbatch_calls.txt" | grep -q "%"'
check "log/e4_jobs.tsv: one line per array and monitor" '[[ "$(grep -c "	array	" "${K}/log/e4_jobs.tsv")" == 2 && "$(grep -c "	monitor	" "${K}/log/e4_jobs.tsv")" == 2 ]]'
check "forecast: dry run: exit 0; the code hash of R/kn_e4_task.R with the plug-in file; the plug-in's code files in both checks" '[[ "$(S forecast ${FTAB} --mem 8G --dry-run)" == 0 ]] && grep -q "^runner [0-9a-f]\{64\}$" "$(last_log)" && grep -q "^code_file R/kn_e2_forecast.R$" "$(last_log)" && grep -q "kn_static_check.sh.*R/kn_e4_plugins.R.*R/kn_e2_forecast.R" "$(last_log)"'
fhash="$(sed -n 2p "$(last_log | head -1)" >/dev/null; grep -A1 "^## code hash; stdout:" "$(last_log)" | tail -1)"
check "F2: forecast without --list: the task numbers counted through the split guard (R/kn_e4_task_list.R), not by a line count" 'grep -q "^## tasks of the table (through the split guard)" "$(last_log)" && grep -q "^n_rows 30$" "$(last_log)" && grep -q "^all 1-30$" "$(last_log)" && grep -q "^0	1-30	30$" "$(last_log)"'
check "F2: forecast with --list still works (no table count)" '[[ "$(S forecast ${FTAB} --mem 8G --list 2-6 --dry-run)" == 0 ]] && grep -q "^1	1-5	5$" "$(last_log)" && ! grep -q "^## tasks of the table" "$(last_log)"'
check "forecast: refused: a task of another kind or method (checked against the table)" '[[ "$(cd "${K}" && KN_STUDY="${K}" Rscript R/kn_run2_arrays.R 1-30 ${FTAB} forecast alfak-dev >/dev/null 2>&1; echo $?)" == 1 ]]'
check "forecast: refused: the stub plug-in" '[[ "$(S forecast ${FTAB} --mem 8G --plugins R/kn_run2_stub.R --dry-run)" == 1 ]]'
rm -f "${T}/sbatch_calls.txt"
check "forecast: submission: one array of 30, one monitor, KN_RUN2_PLUGINS and the hash exported" '[[ "$(S forecast ${FTAB} --mem 8G)" == 0 ]] && grep -q -- "--array=1-30 " "${T}/sbatch_calls.txt" && grep -q "KN_E4_STEP=forecast" "${T}/sbatch_calls.txt" && grep -q "KN_RUN2_PLUGINS=R/kn_e4_plugins.R" "${T}/sbatch_calls.txt" && grep -q "KN_CODE_HASH=${fhash}" "${T}/sbatch_calls.txt"'
rm -f "${T}/apptainer_calls.txt"
st=0; (cd "${K}" && SLURM_ARRAY_TASK_ID=2 KN_ARRAY_OFFSET=3 KN_E4_STEP=score KN_TABLE="${STAB}" KN_RUN2_KIND=forecast KN_CODE_HASH="${hash}" KN_RETRY_PAUSE=0 bash hpc/e4_array_task.sh) > "${T}/out.txt" 2>&1 || st=$?
check "array task (score): chunk 5 = 2 + 3 by R/kn_e4_score.R; no target record -> exit 3, no retry" '[[ ${st} == 3 ]] && [[ "$(grep -c "kn_e4_score.R ${STAB} 5" "${T}/apptainer_calls.txt")" == 1 ]] && grep -q "target record is missing" "${T}/out.txt"'
rm -f "${T}/apptainer_calls.txt"
st=0; (cd "${K}" && SLURM_ARRAY_TASK_ID=1 KN_ARRAY_OFFSET=0 KN_E4_STEP=forecast KN_TABLE="${FTAB}" KN_RUN2_KIND=forecast KN_RUN2_METHOD=karst KN_RUN2_PLUGINS=R/kn_e4_plugins.R KN_CODE_HASH="${fhash}" KN_RETRY_PAUSE=0 bash hpc/e4_array_task.sh) > "${T}/out.txt" 2>&1 || st=$?
check "array task (forecast): task 1 by R/kn_e4_task.R; the data set is missing -> exit 3, no retry" '[[ ${st} == 3 ]] && [[ "$(grep -c "kn_e4_task.R ${FTAB} 1" "${T}/apptainer_calls.txt")" == 1 ]]'
# ---- F3: hpc/e4_missing_rows.sh (mock sacct) ----
# completed forecast records of chunks 1-5 (so that each chunk has a run to score; no score record exists)
for i in 1 2 3 4 5; do f="${K}/results/run2/forecasts/karst/lit1/e4submit-p${i}__T2-i1-d1__fc__karst__default__none.rds"; mkdir -p "$(dirname "${f}")"; : > "${f}"; : > "${f}.run.tsv"; done
st=0; (cd "${K}" && bash hpc/e4_missing_rows.sh "${STAB}" --tasks 1-5 --label f3) > "${T}/out.txt" 2>&1 || st=$?
check "F3: e4_missing_rows.sh: the score arrays from log/e4_jobs.tsv, sacct, R/kn_e4_missing.R; chunk 3 OOM at 8G -> rerun at 16G; chunk 1 COMPLETED without its score = died (final)" '[[ ${st} == 0 ]] && grep -q "^-j " "${T}/sacct_calls.txt" && grep -q "rerun oom at 16G: 1 task(s): 3" "${T}/out.txt" && grep -q "score|patchy|lit12|lit1: 1 of 2 submitted rows failed" "${T}/out.txt" && [[ -f "${K}/results/run2/failed/tasks_e4_score_baseline__f3__summary.tsv" ]]'
# ---- the table job ----
printf 'condition_id\tdesign_id\tgenerator\tmeasure\trate_set\tlabel\n' > "${K}/cells.tsv"
J() { (cd "${K}" && bash hpc/e4_job_submit.sh "$@") > "${T}/out.txt" 2>&1; echo $?; }
check "job: dry run of the map: exit 0; 5 R files scanned; 128G" '[[ "$(J map lab1 --table ${STAB} --cells cells.tsv --dry-run)" == 0 ]] && grep -q "scanned 5 R file(s); 5 named" "${T}/out.txt" && grep -q "memory 128G" "${T}/out.txt"'
check "job: refused: map without --cells; cause without --map; a label with a path" '[[ "$(J map lab1 --table ${STAB} --dry-run)" == 1 && "$(J cause lab2 --table ${STAB} --cells cells.tsv --dry-run)" == 1 && "$(J map a/b --table ${STAB} --cells cells.tsv --dry-run)" == 1 ]]'
rm -f "${T}/sbatch_calls.txt"
check "job: one job (xxlarge, 12:00:00, 128G) and one monitor" '[[ "$(J map lab1 --table ${STAB} --cells cells.tsv)" == 0 ]] && [[ "$(grep -c -- "--qos=xxlarge --time=12:00:00 --mem=128G --cpus-per-task=1" "${T}/sbatch_calls.txt")" == 1 && "$(grep -c -- "--qos=small" "${T}/sbatch_calls.txt")" == 1 ]] && grep -q "hpc/e4_job.sh" "${T}/sbatch_calls.txt"'
st=0; (cd "${K}" && KN_E4_JOB_STEP=check KN_E4_LABEL=chk KN_TABLE="${STAB}" bash hpc/e4_job.sh) > "${T}/out.txt" 2>&1 || st=$?
check "job body (check): runs R/kn_e4_tables.R; every run missing but the 5 made for F3 (listed for a rescore); exit 0" '[[ ${st} == 0 ]] && grep -q "100005 runs missing; 5 completed without a current score (rerun chunks: 1-5)" "${T}/out.txt"'
check "F14: job: refused: check into an existing folder whose label does not begin with check_" '[[ "$(J check chk --table ${STAB} --dry-run)" == 1 ]] && grep -q "F14" "${T}/out.txt" && [[ "$(J check check_new --table ${STAB} --dry-run)" == 0 ]]'
rm -f "${T}/sbatch_calls.txt"
check "F4: job: --missing-final passed to the job (logged, exported); refused for check or with other characters" '[[ "$(J map lab9 --table ${STAB} --cells cells.tsv --missing-final failed/x__f3__summary.tsv)" == 0 ]] && grep -q "KN_E4_MISSING_FINAL=failed/x__f3__summary.tsv" "${T}/sbatch_calls.txt" && grep -q "missing-final failed/x__f3__summary.tsv" "$(ls -t "${K}"/log/e4_submissions/*job_map.txt | head -1)" && [[ "$(J check check_b --table ${STAB} --missing-final x --dry-run)" == 1 && "$(J map lab9 --table ${STAB} --cells cells.tsv --missing-final "a,b" --dry-run)" == 1 ]]'
echo "${pass} passed, ${fail} failed"
[[ ${fail} == 0 ]]
