#!/usr/bin/env bash
# Test of the HPC scripts of D4b-tab (step 1.5 of PLAN_Ver6 11.4) with a mock sbatch: hpc/d4b_submit.sh, hpc/d4b_array_task.sh,
# hpc/d4b_job_submit.sh, hpc/d4b_job.sh. Runs on the Mac; nothing is submitted, nothing is synced.
#   bash R/tests/test_kn_d4b_submit.sh
# The mock set-up is the one of R/tests/test_kn_d4tab_submit.sh (stage 2; not edited): the code and the four design tables (the
# split guard's lookup) are copied into a temporary study folder (KN_DIR); mocks first on PATH: sbatch (prints job ids, logs
# its arguments and whether KN_D4B_ARGS reached it through the environment), apptainer (runs the Rscript of kn_rscript locally
# with the APPTAINERENV_* variables), stat and date (GNU forms through gstat and gdate). hpc/d2b_gate_check.sh is replaced by
# a mock that passes or fails on MOCK_GATE (the real one is tested in step 1.3). A synthetic D4b score table (ids of no design
# table, split "development"). The job body "tasks" runs the real task-table maker on the copied design tables. Reads no data.
set -uo pipefail
STUDY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
K="${T}/study"; B="${T}/bin"; H="${T}/home"
mkdir -p "${K}/R" "${K}/hpc" "${K}/scripts" "${K}/isolation" "${K}/log" "${K}/results/run2/tables" "${K}/results/run2/d4b/score_table" "${K}/design/tables" "${B}" "${H}"
cp "${STUDY}"/R/kn_d4_*.R "${STUDY}"/R/kn_d4b_*.R "${STUDY}"/R/kn_run2_lib.R "${STUDY}"/R/kn_run2_arrays.R "${STUDY}"/R/kn_split_guard.R \
   "${STUDY}"/R/kn_split_guard_check.R "${STUDY}"/R/kn_guard.R "${STUDY}"/R/kn_boot_guard.R "${STUDY}"/R/kn_measures.R "${K}/R/"
cp "${STUDY}"/hpc/env.sh "${STUDY}"/hpc/study_path.sh "${STUDY}"/hpc/d4b_*.sh "${STUDY}"/hpc/d2b_submit.sh "${K}/hpc/"
cat > "${K}/hpc/run2_submit.sh" <<'EOF2'
#!/usr/bin/env bash
# mock of hpc/run2_submit.sh (test only): records its arguments, one per line
printf '%s\n' "$@" > "${MOCK_DIR}/run2_args.txt"; echo "mock run2_submit: $# arguments"
EOF2
cat > "${K}/hpc/d2b_gate_check.sh" <<'EOF'
#!/usr/bin/env bash
# mock of hpc/d2b_gate_check.sh (test only)
if [[ "${MOCK_GATE:-PASS}" == PASS ]]; then echo "D2B GATE PASS"; exit 0; else echo "D2B GATE FAIL"; exit 1; fi
EOF
cp "${STUDY}"/scripts/kn_static_check.sh "${K}/scripts/"; cp "${STUDY}"/isolation/SEALED.tsv "${K}/isolation/"
cp "${STUDY}"/design/tables/{populations,datasets,datasets_bias,landscapes}.tsv "${K}/design/tables/"
echo "dummy image" > "${T}/image.sif"
printf '%s\n%s\n' efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9 "$(gstat -c '%s %Y' "${T}/image.sif")" > "${K}/log/sif_verified.txt"
echo "#!/bin/sh" > "${H}/submit_hourly_add_hours.sh"
# a D4b score table: 2,340 data sets x 4 variants (synthetic ids), one chunk per data set, and its manifest
TAB=results/run2/d4b/score_table/tasks_d4b_score.tsv
awk 'BEGIN { OFS = "\t"; print "task", "chunk", "row_id", "kind", "purpose", "dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "n_tp", "method", "arm", "variant", "beta_own", "beta_fit", "fit_id", "fit_table"
  split("default B7b O-L1b O-L1b_B7b", tag, " "); split("default B7b O-L1b O-L1b+B7b", var, " "); t = 0
  for (i = 1; i <= 2340; i++) { d = "d4bsubmit-p" i "__T2-i1-d1"
    for (v = 1; v <= 4; v++) { t++; f = d "__fit__karst__oracle__" tag[v]
      print t, i, f "__score", "score", "D4b-tab", d, "d4bsubmit-p" i, i, "MD-G0p8-chr-x2", "main", "lit1", "abm_karst", "T2-i1-d1", "development", 10, 2, "karst", "oracle", var[v], 0.00011, 0.00011, f, "test" } } }' > "${K}/${TAB}"
printf 'role\tfile\tsha256\noutput\t%s\t%s\n' "${TAB}" "$(shasum -a 256 "${K}/${TAB}" | awk '{print $1}')" > "${K}/results/run2/d4b/score_table/d4b_score_tables_manifest.tsv"
cat > "${B}/sbatch" <<'EOF'
#!/usr/bin/env bash
n=$(( $(cat "${MOCK_DIR}/n" 2>/dev/null || echo 1000) + 1 )); echo "${n}" > "${MOCK_DIR}/n"
echo "$*" >> "${MOCK_DIR}/sbatch_calls.txt"; echo "env KN_D4B_ARGS=${KN_D4B_ARGS:-}" >> "${MOCK_DIR}/sbatch_env.txt"; echo "${n}"
EOF
cat > "${B}/apptainer" <<'EOF'
#!/usr/bin/env bash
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
S() { (cd "${K}" && bash hpc/d4b_submit.sh "$@") > "${T}/out.txt" 2>&1; echo $?; }
J() { (cd "${K}" && bash hpc/d4b_job_submit.sh "$@") > "${T}/out.txt" 2>&1; echo $?; }
last_log() { ls -t "${K}"/log/d4b_submissions/*"$1".txt | head -1; }

# ---- the score array (hpc/d4b_submit.sh, hpc/d4b_array_task.sh) ----
check "score: refused without --mem" '[[ "$(S ${TAB} --dry-run)" == 1 ]] && grep -q "must be a tier" "${T}/out.txt"'
check "score: refused when the O-L1b gate does not pass (no score before the identity test)" '[[ "$(MOCK_GATE=FAIL S ${TAB} --mem 4G --dry-run)" == 1 ]] && grep -q "identity gate does not pass" "${T}/out.txt"'
check "score: dry run of every chunk: exit 0" '[[ "$(S ${TAB} --mem 4G --dry-run)" == 0 ]]'
slog="$(last_log __score)"
check "score: gate output, both static checks (exit 0) in the submission log" 'grep -q "D2B GATE PASS" "${slog}" && grep -q "kn_static_check: clean" "${slog}" && [[ "$(grep -c "^exit 0$" "${slog}")" == 3 ]]'
check "score: the split-guard check scanned every R file named (7 of 7)" 'grep -q "## split-guard check scanned 7 R file(s); 7 R file(s) named directly" "${slog}"'
hash="$(cd "${K}" && KN_STUDY="${K}" Rscript R/kn_d4b_score.R --code-hash 2>/dev/null)"
check "score: the code hash is R/kn_d4b_score.R --code-hash" '[[ "${hash}" =~ ^[0-9a-f]{64}$ ]] && grep -q "^${hash}$" "${slog}"'
check "score: every chunk checked against the table (n_chunks 2340, n_rows 9360)" 'grep -q "^n_chunks 2340$" "${slog}" && grep -q "^n_rows 9360$" "${slog}"'
check "score: estimate line" 'grep -q "## estimate: tasks 2340 (one data set each), memory 4G, time 12:00:00, cpu_hours" "${slog}"'
cp "${K}/${TAB}" "${T}/tab.bak"; echo "extra" >> "${K}/${TAB}"
check "score: refused: a table whose sha256 differs from the manifest" '[[ "$(S ${TAB} --mem 4G --dry-run)" == 1 ]] && grep -q "differs from the manifest" "${T}/out.txt"'
cp "${T}/tab.bak" "${K}/${TAB}"
rm -f "${T}/sbatch_calls.txt"
check "score: submission of chunks 1-5: exit 0" '[[ "$(S ${TAB} --mem 8G --chunks 1-5)" == 0 ]]'
check "score: one array (xxlarge, 12:00:00, 8G, one CPU, hpc/d4b_array_task.sh, output under DEST/log) and one monitor" \
  'grep -- "--array=1-5" "${T}/sbatch_calls.txt" | grep -q -- "--qos=xxlarge --time=12:00:00 --mem=8G --cpus-per-task=1" && grep -q "hpc/d4b_array_task.sh" "${T}/sbatch_calls.txt" && grep -q -- "--output=${K}/results/run2/d4b/log/kn2_d4b_score_%A_%a.out" "${T}/sbatch_calls.txt" && [[ "$(grep -c -- "--qos=small --time=3-00:00:00" "${T}/sbatch_calls.txt")" == 1 ]]'
check "score: log/d4b_jobs.tsv holds the array and the monitor" '[[ "$(grep -c "	array	" "${K}/log/d4b_jobs.tsv")" == 1 && "$(grep -c "	monitor	" "${K}/log/d4b_jobs.tsv")" == 1 ]]'
rm -f "${T}/apptainer_calls.txt"
st=0; (cd "${K}" && SLURM_ARRAY_TASK_ID=2 KN_ARRAY_OFFSET=3 KN_TABLE="${TAB}" KN_CODE_HASH="${hash}" KN_RETRY_PAUSE=0 bash hpc/d4b_array_task.sh) > "${T}/out.txt" 2>&1 || st=$?
check "array task: chunk 5 (= 2 + 3) by R/kn_d4b_score.R; no truth record -> exit 3, no retry" '[[ ${st} == 3 ]] && [[ "$(grep -c "kn_d4b_score.R ${TAB} 5" "${T}/apptainer_calls.txt")" == 1 ]] && grep -q "truth record is missing" "${T}/out.txt"'

# ---- the jobs (hpc/d4b_job_submit.sh, hpc/d4b_job.sh) ----
check "job: refused: unknown step; ARGS without --; an absolute path in ARGS; a memory that is not a tier" \
  '[[ "$(J other -- x)" == 1 && "$(J tables x)" == 2 && "$(J free_check -- /tmp/x --label a)" == 1 && "$(J tasks --mem 3G --)" == 1 ]]'
check "job tasks: dry run exit 0; both static checks; default memory 16G" '[[ "$(J tasks --dry-run --)" == 0 ]] && grep -q "kn_static_check: clean" "${T}/out.txt" && grep -q "scanned 4 R file(s); 4 named" "${T}/out.txt" && grep -q "memory 16G" "${T}/out.txt"'
rm -f "${T}/sbatch_calls.txt" "${T}/sbatch_env.txt"
check "job tasks (A2): submitted with no ARGS: one job, KN_D4B_ARGS empty in the environment" '[[ "$(J tasks --)" == 0 ]] && grep -q -- "--export=ALL,KN_D4B_STEP=tasks ${K}/hpc/d4b_job.sh" "${T}/sbatch_calls.txt" && grep -qx "env KN_D4B_ARGS=" "${T}/sbatch_env.txt"'
st=0; (cd "${K}" && KN_D4B_STEP=tasks KN_D4B_ARGS="" bash hpc/d4b_job.sh) > "${T}/out.txt" 2>&1 || st=$?
check "job body tasks (A2): empty ARGS = the maker's default --out <KN_OUT>/run2/tables: exit 0, 4,680 rows, the pilot list" '[[ ${st} == 0 ]] && grep -q "O-L1b task table: 4680 fits (3240 main, 1440 r1) on 2340 data sets; pilot 96 fits" "${T}/out.txt" && [[ -f "${K}/results/run2/tables/d4b_pilot_list.txt" ]]'
OT=results/run2/tables/tasks_d4b_fit_ol1b.tsv
PL="$(cat "${K}/results/run2/tables/d4b_pilot_list.txt")"
check "job free_check: refused without --label" '[[ "$(J free_check --dry-run -- ${OT})" == 1 ]] && grep -q "needs --label" "${T}/out.txt"'
check "job free_check: refused when the O-L1b gate does not pass" '[[ "$(MOCK_GATE=FAIL J free_check --dry-run -- ${OT} --label p1)" == 1 ]] && grep -q "identity gate does not pass" "${T}/out.txt"'
check "job free_check: dry run with the pilot list exit 0; table = manifest; 32G" '[[ "$(J free_check --dry-run -- ${OT} --label p1 --tasks ${PL})" == 0 ]] && grep -q "= manifest results/run2/tables/d4b_tasks_manifest.tsv" "${T}/out.txt" && grep -q "memory 32G" "${T}/out.txt"'
rm -f "${T}/sbatch_calls.txt" "${T}/sbatch_env.txt"
check "job free_check: submitted: one job (xxlarge, 12:00:00, 32G, one CPU, DEST/log) and one monitor; the task list reaches the job through the environment, not the --export list" \
  '[[ "$(J free_check -- ${OT} --label p1 --tasks ${PL})" == 0 ]] && grep -q -- "--qos=xxlarge --time=12:00:00 --mem=32G --cpus-per-task=1" "${T}/sbatch_calls.txt" && grep -q -- "--export=ALL,KN_D4B_STEP=free_check ${K}/hpc/d4b_job.sh" "${T}/sbatch_calls.txt" && ! grep -q "KN_D4B_ARGS=" "${T}/sbatch_calls.txt" && grep -q "env KN_D4B_ARGS=${OT} --label p1 --tasks ${PL}$" "${T}/sbatch_env.txt" && grep -q -- "--output=${K}/results/run2/d4b/log/kn2_d4b_free_check_%j.out" "${T}/sbatch_calls.txt" && [[ "$(grep -c -- "--qos=small" "${T}/sbatch_calls.txt")" == 1 ]]'
mkdir -p "${K}/results/run2/truth_counts/t"; printf 'condition_id\tdesign_id\tgenerator\tmeasure\trate_set\tlabel\n' > "${K}/results/run2/truth_counts/t/truth_cells.tsv"
CELLS=results/run2/truth_counts/t/truth_cells.tsv
FC=results/run2/d4b/free_check/f1; mkdir -p "${K}/${FC}" "${K}/results/run2/d4b/free_check/f2"
printf 'PASS\nrows=4680\nmismatch=0\nacts_unknown=0\nnot_comparable=0\nacts_differ=0\nmissing=0\ntasks=all\n' > "${K}/${FC}/free_check_verdict.txt"
printf 'FAIL\nrows=4680\nmismatch=1\nacts_unknown=0\nnot_comparable=0\nacts_differ=0\nmissing=0\ntasks=all\n' > "${K}/results/run2/d4b/free_check/f2/free_check_verdict.txt"
check "job tables (A3): refused without --free-check" '[[ "$(J tables --dry-run -- ${TAB} ${CELLS} --label t1)" == 1 ]] && grep -q "needs --free-check" "${T}/out.txt"'
check "job tables (A3): refused on a free check that reads FAIL" '[[ "$(J tables --dry-run -- ${TAB} ${CELLS} --label t1 --free-check results/run2/d4b/free_check/f2)" == 1 ]] && grep -q "free check reads FAIL" "${T}/out.txt"'
check "job tables: dry run exit 0, 128G, 7 R files scanned, the free check in the log" '[[ "$(J tables --dry-run -- ${TAB} ${CELLS} --label t1 --free-check ${FC})" == 0 ]] && grep -q "memory 128G" "${T}/out.txt" && grep -q "scanned 7 R file(s); 7 named" "${T}/out.txt" && grep -q "# free check ${FC}/free_check_verdict.txt sha256 .*: PASS, tasks=all" "${T}/out.txt"'
mkdir -p "${K}/results/run2/d4b/tables/t1"
check "job tables: refused when the label's folder exists" '[[ "$(J tables --dry-run -- ${TAB} ${CELLS} --label t1 --free-check ${FC})" == 1 ]] && grep -q "never overwritten" "${T}/out.txt"'
check "job tables: refused when the score table is not the manifest's" '[[ "$(J tables --dry-run -- ${OT} ${CELLS} --label t2 --free-check ${FC})" == 1 ]] && grep -q "no manifest" "${T}/out.txt"'
printf 'role\tfile\tsha256\n' > "${K}/results/run2/tables/run2_tables_manifest.tsv"
for f in tasks_run2_fit_baseline tasks_run2_fit_d4; do echo "x" > "${K}/results/run2/tables/${f}.tsv"; printf 'output\tresults/run2/tables/%s.tsv\t%s\n' "${f}" "$(shasum -a 256 "${K}/results/run2/tables/${f}.tsv" | awk '{print $1}')" >> "${K}/results/run2/tables/run2_tables_manifest.tsv"; done
check "job score_table: dry run exit 0 (three tables against their manifests)" '[[ "$(J score_table --dry-run -- --out results/run2/d4b/st ${OT} results/run2/tables/tasks_run2_fit_baseline.tsv results/run2/tables/tasks_run2_fit_d4.tsv)" == 0 ]] && [[ "$(grep -c "= manifest" "${T}/out.txt")" == 3 ]]'
# the job body removes the gate overrides of the tests: a gate given by APPTAINERENV_KN_D4B_GATE_* is not used
mkdir -p "${T}/g"; printf 'PASS\n' > "${T}/g/gate.txt"
st=0; (cd "${K}" && KN_D4B_STEP=tables KN_D4B_ARGS="${TAB} ${CELLS} --label t3 --free-check ${FC}" APPTAINERENV_KN_D4B_GATE_D2B="${T}/g/gate.txt" KN_D4B_GATE_D2B="${T}/g/gate.txt" bash hpc/d4b_job.sh) > "${T}/out.txt" 2>&1 || st=$?
check "job body tables: the test overrides of the gate files are removed; with no gate in KN_DIR/log the table step refuses" '[[ ${st} == 1 ]] && grep -q "G-B1 refused: no O-L1b identity gate .*/study/log/gate_d2b_identity.txt" "${T}/out.txt" && ! grep -q "${T}/g/gate.txt" "${T}/out.txt"'
st=0; (cd "${K}" && KN_D4B_STEP=tables KN_D4B_ARGS="${TAB};rm" bash hpc/d4b_job.sh) > "${T}/out.txt" 2>&1 || st=$?
check "job body: ARGS with a character outside the set are refused" '[[ ${st} == 1 ]] && grep -q "outside" "${T}/out.txt"'
# ---- the wrapper of steps 1.8 and 1.9 (hpc/d2b_submit.sh; A8, answer 8) ----
D() { rm -f "${T}/run2_args.txt"; (cd "${K}" && bash hpc/d2b_submit.sh "$@") > "${T}/out.txt" 2>&1; echo $?; }
check "d2b wrapper: refused when the O-L1b gate does not pass (run2_submit.sh not called)" '[[ "$(MOCK_GATE=FAIL D pilot --dry-run)" == 1 ]] && grep -q "identity gate does not pass" "${T}/out.txt" && [[ ! -f "${T}/run2_args.txt" ]]'
check "d2b wrapper: refused: another plug-in, library or table option; --array in pilot mode; array without --report" \
  '[[ "$(D pilot --plugins ./R/kn_d2b_plugins.R)" == 1 && "$(D pilot --lib x)" == 1 && "$(D array --report r.env --manifest m)" == 1 && "$(D pilot --array 1-3)" == 1 && "$(D array)" == 1 ]] && [[ ! -f "${T}/run2_args.txt" ]]'
check "d2b wrapper pilot (dry run): run2_submit.sh fit <O-L1b table> --pilot --method karst --array <pilot list> --mem 128G --plugins R/kn_d2b_plugins.R --lib <KN_DIR>/lib_d2_oracle --manifest d4b_tasks_manifest.tsv --dry-run" \
  '[[ "$(D pilot --dry-run)" == 0 ]] && [[ "$(paste -sd" " "${T}/run2_args.txt")" == "fit results/run2/tables/tasks_d4b_fit_ol1b.tsv --pilot --method karst --array ${PL} --mem 128G --plugins R/kn_d2b_plugins.R --lib ${K}/lib_d2_oracle --manifest results/run2/tables/d4b_tasks_manifest.tsv --dry-run" ]] && grep -q "D2B GATE PASS" "$(ls -t "${K}"/log/d2b_submissions/*__pilot.txt | head -1)"'
check "d2b wrapper array: the report, a rerun list and tier passed on; plug-in and library fixed" \
  '[[ "$(D array --report log/r.env --array 5-9 --mem 256G --dry-run)" == 0 ]] && [[ "$(paste -sd" " "${T}/run2_args.txt")" == "fit results/run2/tables/tasks_d4b_fit_ol1b.tsv --report log/r.env --mem 256G --plugins R/kn_d2b_plugins.R --lib ${K}/lib_d2_oracle --manifest results/run2/tables/d4b_tasks_manifest.tsv --array 5-9 --dry-run" ]]'
cp "${K}/${OT}" "${T}/ot.bak"; echo "x" >> "${K}/${OT}"
check "d2b wrapper: refused when the O-L1b task table is not the manifest's" '[[ "$(D pilot --dry-run)" == 1 ]] && grep -q "is not the manifest" "${T}/out.txt" && [[ ! -f "${T}/run2_args.txt" ]]'
cp "${T}/ot.bak" "${K}/${OT}"
echo "${pass} passed, ${fail} failed"
[[ ${fail} == 0 ]]
