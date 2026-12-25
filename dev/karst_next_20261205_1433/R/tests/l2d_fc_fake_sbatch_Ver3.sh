#!/opt/homebrew/bin/bash
# l2d_fc_fake_sbatch_Ver3.sh -- the Ver3 submitters of stage 4's forecast side (L2D-FC fix S-4c, log/L2D_4.13f.md) run end to end against a FAKE sbatch, sacct and squeue, on the Mac, in a fixture folder.
#   bash R/tests/l2d_fc_fake_sbatch_Ver3.sh [FIXTURE_DIR]        (default: <scratchpad or tmp>/l2d_fc_fake_e2e; nothing is written into the study)
# What is real: the Ver3 scripts as they are in hpc/ (submit, prep, array task, job submit, job), scripts/kn_static_check.sh, R/kn_split_guard_check.R and the code hash of the unit step (R/kn_l2d_fc_units_Ver3.R --code-hash).
# What is faked: sbatch (it records its arguments and runs the job script at once, in this shell, with the --export variables), sacct (0:0), squeue (empty), the add-hours monitor (an empty script), hpc/env.sh (kn_rscript runs only
#   the real code hash and the real split-guard check; the task list and the array pieces are fixed text; every other R call is recorded and not run). No engine, no data set, no design table is read.
# Exit 0 when every check below holds, 1 otherwise. One R process at a time.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"           # the study folder (read only: R/, scripts/, isolation/ are linked, hpc/ is copied)
fx="${1:-${TMPDIR:-/tmp}/l2d_fc_fake_e2e}"; rm -rf "${fx}"; mkdir -p "${fx}/hpc" "${fx}/log" "${fx}/bin" "${fx}/userhome"
fx="$(cd "${fx}" && pwd)"
ln -s "${here}/R" "${fx}/R"; ln -s "${here}/scripts" "${fx}/scripts"; ln -s "${here}/isolation" "${fx}/isolation"
for s in submit prep array_task job_submit job; do cp "${here}/hpc/l2d_fc_${s}_Ver3.sh" "${fx}/hpc/"; done
fails=0; n_ok=0
ok() { if eval "$1"; then echo "PASS $2"; n_ok=$((n_ok + 1)); else echo "FAIL $2"; fails=$((fails + 1)); fi; }
# ---- the fake environment
cat > "${fx}/hpc/env.sh" <<'EOF'
KN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; KN_OUT="${KN_DIR}/results"; KN_EXCLUDE=none
kn_load_hpc() { :; }; kn_verify_sif() { :; }
kn_rscript() {
  echo "kn_rscript $* | UNITS_TAG=${APPTAINERENV_KN_L2D_UNITS_TAG:-} OUT=${APPTAINERENV_KN_L2D_S4_OUT:-}" >> "${KN_DIR}/rscript_calls.txt"
  case "$1" in
    R/kn_e4_task_list.R) echo "n_rows 3"; echo "all 1-3" ;;
    R/kn_run2_arrays.R) printf '0\t1-3\t3\n' ;;
    R/kn_split_guard_check.R) (cd "${KN_DIR}" && Rscript --vanilla "$@") ;;
    R/kn_l2d_fc_units_Ver3.R|R/kn_l2d_fc_task_Ver2.R) if [[ "${2:-}" == --code-hash ]]; then (cd "${KN_DIR}" && Rscript --vanilla "$@"); fi ;;
    *) : ;;
  esac
}
EOF
cat > "${fx}/bin/sbatch" <<'EOF'
#!/usr/bin/env bash
# fake sbatch: records the call, prints a job id, runs the job script now with the --export variables (a prep job, an array task 1, a single job)
fxd="$(cd "$(dirname "$0")/.." && pwd)"; n=$(( $(cat "${fxd}/jobid.txt" 2>/dev/null || echo 1000) + 1 )); echo "${n}" > "${fxd}/jobid.txt"
echo "sbatch $*" >> "${fxd}/sbatch_calls.txt"
exp=""; script=""; array=""; name=""
for a in "$@"; do case "$a" in --export=*) exp="${a#--export=}" ;; --array=*) array="${a#--array=}" ;; --job-name=*) name="${a#--job-name=}" ;; --*) ;; *) [[ -z "$script" ]] && script="$a" ;; esac; done
if [[ "$script" == */submit_hourly_add_hours.sh ]]; then echo "${n}"; exit 0; fi
echo "${script}" > "${fxd}/current_cmd.txt"
( cd "${fxd}"
  IFS=',' read -r -a kv <<< "${exp}"
  # the --export list is a comma list; a value never holds a comma here except KN_RUN2_LIBS (empty) and the estimate-free variables
  for p in "${kv[@]}"; do [[ "$p" == *=* ]] && export "${p%%=*}=${p#*=}"; done
  export SLURM_SUBMIT_DIR="${fxd}" SLURM_JOB_ID="${n}"; [[ -n "${array}" ]] && export SLURM_ARRAY_TASK_ID=1 SLURM_ARRAY_JOB_ID="${n}"
  "${BASH_BIN}" "${script}" > "${fxd}/job_${n}_${name}.out" 2> "${fxd}/job_${n}_${name}.err"; echo "$?" > "${fxd}/job_${n}_${name}.exit" )
echo "${n}"
EOF
printf '#!/usr/bin/env bash\n:\n' > "${fx}/bin/squeue"; printf '#!/usr/bin/env bash\necho "0:0"\n' > "${fx}/bin/sacct"
printf '#!/usr/bin/env bash\necho "JobId=1 Command=$(cat "$(dirname "$0")/../current_cmd.txt")"\n' > "${fx}/bin/scontrol"; chmod +x "${fx}/bin/"*   # a fake scontrol: the Command of the running job script
printf '#!/usr/bin/env bash\n:\n' > "${fx}/userhome/submit_hourly_add_hours.sh"
ln -s "${BASH}" "${fx}/bin/bash"   # the scripts use mapfile and associative arrays: bash 4 or later (the HPC has it); `bash` on the PATH is this one
export PATH="${fx}/bin:${PATH}" HOME="${fx}/userhome" BASH_BIN="${BASH}"
unset KN_SUPERSEDE KN_L2D_S4_GATE_ONLY
lab=l2d_s4_20261219; root="${fx}/results_hpc/l2d/${lab}"; mkdir -p "${root}/tables"
tab="results_hpc/l2d/${lab}/tables/tasks_l2d_s4_fc_units.tsv"; rep="results_hpc/l2d/${lab}/tables/tasks_l2d_s4_fc_repro.tsv"
for t in units repro; do printf 'task\trow_id\ndev1\tx\n' > "${root}/tables/tasks_l2d_s4_fc_${t}.tsv"; done
{ printf 'provisional\tno\n'; for t in units repro; do printf 'output\ttables/tasks_l2d_s4_fc_%s.tsv\t%s\n' "${t}" "$(shasum -a 256 "${root}/tables/tasks_l2d_s4_fc_${t}.tsv" | awk '{print $1}')"; done; } > "${root}/tables/tasks_l2d_s4_fc_manifest.tsv"
# shasum for sha256sum (the HPC has sha256sum)
printf '#!/usr/bin/env bash\nshasum -a 256 "$@"\n' > "${fx}/bin/sha256sum"; chmod +x "${fx}/bin/sha256sum"
cd "${fx}"
# BSD date has no --iso-8601, and /etc/profile (sourced by the scripts) puts /bin before this fixture's bin on the PATH: a date function exported to the child shells stands in
date() { local a; for a in "$@"; do if [[ "$a" == --iso-8601=seconds ]]; then command date "+%Y-%m-%dT%H:%M:%S%z"; return 0; fi; done; command date "$@"; }; export -f date
echo "== A. hpc/l2d_fc_submit_Ver3.sh units"
out="$("${BASH}" hpc/l2d_fc_submit_Ver3.sh units "${tab}" --fc-label "${lab}" --mem 8G --units-tag u3 --estimate "fake: 3 tasks" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"protocol_sha256_u3.txt does not exist"* ]]' "A1 a real submission without the tag's protocol file is refused before any sbatch (exit ${st})"
ok '[[ ! -s sbatch_calls.txt ]]' "A2 nothing was submitted"
out="$("${BASH}" hpc/l2d_fc_submit_Ver3.sh units "${tab}" --fc-label "${lab}" --mem 8G --estimate "fake" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"needs --units-tag"* ]]' "A3 without --units-tag: refused (exit ${st})"
echo "fake protocol of the tag" > "${root}/protocol_sha256_u3.txt"
out="$("${BASH}" hpc/l2d_fc_submit_Ver3.sh units "${tab}" --fc-label "${lab}" --mem 8G --units-tag u3 --estimate "fake: 3 tasks" 2>&1)"; st=$?
echo "${out}" | sed -n 1,3p | cut -c1-200
ok '[[ ${st} -eq 0 ]]' "A4 units step with tag u3 and the protocol file: the whole submitter runs (exit ${st})"
ok 'grep -q "^sbatch --parsable --qos=xxlarge --time=00:30:00 --mem=4G" sbatch_calls.txt && grep -c "^sbatch" sbatch_calls.txt | grep -q "^4$"' "A5 four sbatch calls: prep job, its monitor, the array, its monitor"
ok 'grep -q "kn_l2d_fc_units_Ver3.R --code-hash" rscript_calls.txt && ! grep -q "units_Ver2" rscript_calls.txt sbatch_calls.txt log/L2d_s4/submissions/*__fc_units.txt' "A6 the prep job took the code hash from R/kn_l2d_fc_units_Ver3.R; no Ver2 name in the calls or the log"
hash_line="$(grep -E '^[0-9a-f]{64}$' log/L2d_s4/submissions/*__fc_units.txt | head -1)"; arr_line="$(grep '^sbatch .*--array=' sbatch_calls.txt)"
ok '[[ -n "${hash_line}" && "${arr_line}" == *"KN_CODE_HASH=${hash_line}"* ]]' "A7 the array carries the code hash the prep job printed"
ok '[[ "${arr_line}" == *"KN_L2D_UNITS_TAG=u3"* && "${arr_line}" == *"KN_L2D_FC_STEP=units"* && "${arr_line}" == *"hpc/l2d_fc_array_task_Ver3.sh" ]]' "A8 the array is the Ver3 array task with KN_L2D_UNITS_TAG=u3 and STEP units"
ok 'grep -q "R/kn_l2d_fc_units_Ver3.R .*tasks_l2d_s4_fc_units.tsv 1 | UNITS_TAG=u3" rscript_calls.txt' "A9 the array task (run at once by the fake sbatch) called the Ver3 unit step with the tag in the container's environment"
ok '[[ "$(cat job_*_kn2_l2d_fc_units.exit)" == 0 ]]' "A10 the array task script exited 0"
ok 'grep -q "units tag u3" log/L2d_s4/submissions/*__fc_units.txt && grep -q "kn_static_check: clean" log/L2d_s4/submissions/*__fc_units.txt || grep -q "clean" log/L2d_s4/submissions/*__fc_units.txt' "A11 the log names the tag and holds the clean static check"
ok 'grep -q "KN_PREP_OWN=.*R/kn_l2d_fc_units_Ver3.R R/kn_l2d_fc_score_Ver3.R" sbatch_calls.txt && grep -q "hpc/l2d_fc_submit_Ver3.sh hpc/l2d_fc_prep_Ver3.sh hpc/l2d_fc_array_task_Ver3.sh hpc/l2d_fc_job_submit_Ver3.sh hpc/l2d_fc_job_Ver3.sh" sbatch_calls.txt && grep -q "kn_static_check: clean (17 file" log/L2d_s4/submissions/*__fc_units.txt' "A12 the static-check list (the prep job's own list) names the Ver3 files, the static check was clean over 17 files"
ok 'grep -q "scanned [0-9]* R file" log/L2d_s4/submissions/*__fc_units.txt && ! grep -q "scanned 0 R" log/L2d_s4/submissions/*__fc_units.txt' "A13 the split-guard check scanned R files"
echo "== B. hpc/l2d_fc_submit_Ver3.sh forecast (repro table; no gate needed)"
rm -f sbatch_calls.txt rscript_calls.txt
out="$("${BASH}" hpc/l2d_fc_submit_Ver3.sh forecast "${rep}" --fc-label "${lab}" --mem 4G --estimate "fake: forecast" 2>&1)"; st=$?
ok '[[ ${st} -eq 0 ]]' "B1 the forecast step still works with no tag (exit ${st})"
ok 'grep -q "^sbatch .*--array=" sbatch_calls.txt && grep -q "KN_L2D_UNITS_TAG= " sbatch_calls.txt || grep -q "KN_L2D_UNITS_TAG=," sbatch_calls.txt' "B2 the forecast array carries an empty tag"
ok 'grep -q "kn_rscript R/kn_l2d_fc_task_Ver2.R --code-hash forecast karst" rscript_calls.txt && grep "^sbatch .*--array=" sbatch_calls.txt | grep -q "KN_L2D_FC_STEP=forecast.*hpc/l2d_fc_array_task_Ver3.sh"' "B3 the forecast step takes its hash from the unchanged R/kn_l2d_fc_task_Ver2.R and runs the Ver3 array task with STEP forecast"
echo "== C. hpc/l2d_fc_job_submit_Ver3.sh tables"
rm -f sbatch_calls.txt rscript_calls.txt; mkdir -p "${root}/fc_units_u3"; echo x > "${root}/truth_cells.tsv"
jb="results_hpc/l2d/${lab}"
out="$("${BASH}" hpc/l2d_fc_job_submit_Ver3.sh tables --fc-label "${lab}" --score-label S1 --estimate "fake: tables" -- --units-table "${tab}" --truth-cells "${jb}/truth_cells.tsv" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"--units-tag is required"* ]]' "C1 tables without --units-tag: refused (exit ${st})"
out="$("${BASH}" hpc/l2d_fc_job_submit_Ver3.sh tables --fc-label "${lab}" --score-label S1 --estimate "fake: tables" -- --units-table "${tab}" --truth-cells "${jb}/truth_cells.tsv" --units-tag fc_units 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"a tag is u followed by digits"* ]]' "C2 a tag that names the first run's folder: refused (exit ${st})"
out="$("${BASH}" hpc/l2d_fc_job_submit_Ver3.sh tables --fc-label "${lab}" --score-label S1 --estimate "fake: tables" -- --units-table "${tab}" --truth-cells "${jb}/truth_cells.tsv" --units-tag u3 2>&1)"; st=$?
ok '[[ ${st} -eq 0 ]]' "C3 tables with --units-tag u3: the submitter runs (exit ${st})"
ok 'grep -q "R/kn_l2d_fc_score_Ver3.R --tables --l2d-root results_hpc/l2d/${lab} .*--units-tag u3 --score-label S1" rscript_calls.txt' "C4 the job ran R/kn_l2d_fc_score_Ver3.R --tables with --units-tag u3 and the score label"
ok '[[ "$(cat job_*_kn2_l2d_fc_tables.exit)" == 0 ]] && grep -q "split-guard check: exit 0" job_*_kn2_l2d_fc_tables.out' "C5 the job script exited 0 after its own split-guard check"
ok 'grep -q "R/kn_l2d_fc_score_Ver3.R" log/L2d_s4/submissions/*__fc_job.txt && ! grep -qE "(submit|prep|array_task|job_submit|job)_Ver2|(units|score)_Ver2" log/L2d_s4/submissions/*__fc_job.txt' "C6 the submission log of the job names the Ver3 score script and none of the replaced Ver2 files"
rm -f sbatch_calls.txt rscript_calls.txt
out="$("${BASH}" hpc/l2d_fc_job_submit_Ver3.sh presence --fc-label l2d_s3_20261218 --estimate "fake" -- --tasks "${tab}" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 ]]' "C7 a stage-3 label is refused (exit ${st})"
echo
echo "${n_ok} passed, ${fails} failed (fixture ${fx})"
exit $(( fails > 0 ))
