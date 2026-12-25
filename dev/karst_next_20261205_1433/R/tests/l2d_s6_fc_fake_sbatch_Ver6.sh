#!/opt/homebrew/bin/bash
# l2d_s6_fc_fake_sbatch_Ver6.sh -- Ver6 of R/tests/l2d_s6_fc_fake_sbatch_Ver5.sh (unchanged), step 6.13fix (L2D_6.13fix): the scripts of the set v6 by their Ver5 names (hpc/l2d_s6_fc_{submit,array_task,job_submit,job}_Ver5.sh, hpc/l2d_s6_fc_prep_Ver4.sh; the xb dscores scripts stay Ver4) and the R scripts kn_l2d_s6_fc_units_Ver4.R and kn_l2d_s6_fc_score_Ver4.R; only names differ from Ver5. The earlier text follows.
# l2d_s6_fc_fake_sbatch_Ver6.sh -- Ver5 of R/tests/l2d_s6_fc_fake_sbatch_Ver4.sh (unchanged), step 6.12fix: the scripts of the set v5 by their Ver4 names (hpc/l2d_s6_fc_{submit,array_task,job_submit,job}_Ver4.sh, hpc/l2d_s6_fc_prep_Ver4.sh, hpc/l2d_s6_xb_dscores_{submit,job}_Ver4.sh) and the R scripts kn_l2d_s6_fc_units_Ver4.R and kn_l2d_s6_fc_score_Ver4.R; only names differ from Ver4. The earlier text follows.
# l2d_s6_fc_fake_sbatch_Ver6.sh -- Ver4 of R/tests/l2d_s6_fc_fake_sbatch_Ver3.sh (unchanged), step 6.6c: the xb dscores scripts are now hpc/l2d_s6_xb_dscores_{submit,job}_Ver3.sh and the launcher R/kn_l2d_s6_xb_dscores_Ver2.R; nothing else differs. The earlier text follows (its own file names read as Ver4 where they were Ver3): Ver2 of R/tests/l2d_s6_fc_fake_sbatch.sh (unchanged) for the Ver2 scripts of the fix round after audit 6.5 (S5: the xb table needs the fc gate too; M2: the xb dscores submitter and job; section D). the stage-6 submitters of the forecast side (hpc/l2d_s6_fc_*.sh; L2d step 6.4, code B; design/D2d_U3U4_r2.md 083f41fe) run end to end against a FAKE sbatch, sacct and squeue, on the Mac, in a fixture folder.
# A new test in the style of R/tests/l2d_fc_fake_sbatch_Ver3.sh (stage 4's, not edited):
#   bash R/tests/l2d_s6_fc_fake_sbatch_Ver6.sh [FIXTURE_DIR]        (default: <tmp>/l2d_s6_fc_fake_e2e; nothing is written into the study)
# What is real: the stage-6 scripts as they are in hpc/ (submit, prep, array task, job submit, job), scripts/kn_static_check.sh, R/kn_split_guard_check.R and the code hashes of the unit step and of the forecast task (--code-hash).
# What is faked: sbatch (it records its arguments and runs the job script at once, in this shell, with the --export variables), sacct (0:0), squeue (empty), the add-hours monitor (an empty script), hpc/env.sh (kn_rscript runs only the two real
#   code hashes and the real split-guard check; the task list and the array pieces are fixed text; every other R call is recorded and not run). No engine, no data set, no design table is read. The build constant of G1 is filled in by this
#   script with the hash of a made-up library folder, in the copies of the scripts only.
# Exit 0 when every check below holds, 1 otherwise. One R process at a time.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"           # the study folder (read only: R/, scripts/, isolation/ are linked, hpc/ is copied)
fx="${1:-${TMPDIR:-/tmp}/l2d_s6_fc_fake_e2e}"; rm -rf "${fx}"; mkdir -p "${fx}/hpc" "${fx}/log" "${fx}/bin" "${fx}/userhome"
fx="$(cd "${fx}" && pwd)"
ln -s "${here}/R" "${fx}/R"; ln -s "${here}/scripts" "${fx}/scripts"; ln -s "${here}/isolation" "${fx}/isolation"
fails=0; n_ok=0
ok() { if eval "$1"; then echo "PASS $2"; n_ok=$((n_ok + 1)); else echo "FAIL $2"; fails=$((fails + 1)); fi; }
sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
# ---- the made-up library of the build and its constant (the same pipeline as the scripts')
lib="${fx}/lib_l2d_form3/karst"; mkdir -p "${lib}/R" "${lib}/libs"; echo "Package: karst" > "${lib}/DESCRIPTION"; echo rdb > "${lib}/R/karst.rdb"; echo rdx > "${lib}/R/karst.rdx"; echo so > "${lib}/libs/karst.so"
B="$(cd "${lib}" && sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | sha | awk '{ print $1 }')"
for s in l2d_s6_fc_submit_Ver5 l2d_s6_fc_prep_Ver4 l2d_s6_fc_array_task_Ver5 l2d_s6_fc_job_submit_Ver5 l2d_s6_fc_job_Ver5 l2d_s6_xb_dscores_submit_Ver4 l2d_s6_xb_dscores_job_Ver4; do
  sed -e "s|^l2d_s6_build_const=.*|l2d_s6_build_const=\"${B}\"|" "${here}/hpc/${s}.sh" > "${fx}/hpc/${s}.sh"
done
# ---- the fake environment
cat > "${fx}/hpc/env.sh" <<'EOF'
KN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; KN_OUT="${KN_DIR}/results"; KN_EXCLUDE=none
kn_load_hpc() { :; }; kn_verify_sif() { :; }
kn_rscript() {
  echo "kn_rscript $* | UNITS_TAG=${APPTAINERENV_KN_L2D_UNITS_TAG:-} OUT=${APPTAINERENV_KN_L2D_S6_OUT:-} LIBS=${APPTAINERENV_R_LIBS:-}" >> "${KN_DIR}/rscript_calls.txt"
  case "$1" in
    R/kn_e4_task_list.R) echo "n_rows 3"; echo "all 1-3" ;;
    R/kn_run2_arrays.R) printf '0\t1-3\t3\n' ;;
    R/kn_split_guard_check.R) (cd "${KN_DIR}" && Rscript --vanilla "$@") ;;
    R/kn_l2d_s6_fc_units_Ver4.R|R/kn_l2d_s6_fc_task.R) if [[ "${2:-}" == --code-hash ]]; then (cd "${KN_DIR}" && R_LIBS= Rscript --vanilla "$@"); fi ;;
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
  for p in "${kv[@]}"; do [[ "$p" == *=* ]] && export "${p%%=*}=${p#*=}"; done
  export SLURM_SUBMIT_DIR="${fxd}" SLURM_JOB_ID="${n}"; [[ -n "${array}" ]] && export SLURM_ARRAY_TASK_ID=1 SLURM_ARRAY_JOB_ID="${n}"
  "${BASH_BIN}" "${script}" > "${fxd}/job_${n}_${name}.out" 2> "${fxd}/job_${n}_${name}.err"; echo "$?" > "${fxd}/job_${n}_${name}.exit" )
echo "${n}"
EOF
printf '#!/usr/bin/env bash\n:\n' > "${fx}/bin/squeue"; printf '#!/usr/bin/env bash\necho "0:0"\n' > "${fx}/bin/sacct"
printf '#!/usr/bin/env bash\necho "JobId=1 Command=$(cat "$(dirname "$0")/../current_cmd.txt")"\n' > "${fx}/bin/scontrol"; chmod +x "${fx}/bin/"*
printf '#!/usr/bin/env bash\n:\n' > "${fx}/userhome/submit_hourly_add_hours.sh"
ln -s "${BASH}" "${fx}/bin/bash"
export PATH="${fx}/bin:${PATH}" HOME="${fx}/userhome" BASH_BIN="${BASH}"
unset KN_SUPERSEDE KN_L2D_S6_GATE_ONLY
lab=l2d_s6_20261221; root="${fx}/results_hpc/l2d/${lab}"; mkdir -p "${root}/tables" "${fx}/lib_alfak_dev_f93b2d2"
tabs="results_hpc/l2d/${lab}/tables"
for t in units repro xbprobe fc xb; do printf 'task\trow_id\ndev1\tx\n' > "${root}/tables/tasks_l2d_s6_fc_${t}.tsv"; done
{ printf 'provisional\tno\n'; for t in units repro xbprobe fc xb; do printf 'output\ttables/tasks_l2d_s6_fc_%s.tsv\t%s\n' "${t}" "$(shasum -a 256 "${root}/tables/tasks_l2d_s6_fc_${t}.tsv" | awk '{print $1}')"; done; } > "${root}/tables/tasks_l2d_s6_fc_manifest.tsv"
printf '#!/usr/bin/env bash\nshasum -a 256 "$@"\n' > "${fx}/bin/sha256sum"; chmod +x "${fx}/bin/sha256sum"
cd "${fx}"
# BSD date has no --iso-8601, and /etc/profile (sourced by the scripts) puts /bin before this fixture's bin on the PATH: a date function exported to the child shells stands in
date() { local a; for a in "$@"; do if [[ "$a" == --iso-8601=seconds ]]; then command date "+%Y-%m-%dT%H:%M:%S%z"; return 0; fi; done; command date "$@"; }; export -f date
pin="${fx}/lib_alfak_dev_f93b2d2"
echo "== A. hpc/l2d_s6_fc_submit_Ver5.sh units"
out="$("${BASH}" hpc/l2d_s6_fc_submit_Ver5.sh units "${tabs}/tasks_l2d_s6_fc_units.tsv" --fc-label "${lab}" --mem 8G --units-tag u1 --estimate "fake: 3 tasks" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"protocol_sha256_u1.txt does not exist"* ]]' "A1 a real submission without the tag's protocol file is refused before any sbatch (exit ${st})"
ok '[[ ! -s sbatch_calls.txt ]]' "A2 nothing was submitted"
echo "fake protocol of the tag" > "${root}/protocol_sha256_u1.txt"
out="$("${BASH}" hpc/l2d_s6_fc_submit_Ver5.sh units "${tabs}/tasks_l2d_s6_fc_units.tsv" --fc-label "${lab}" --mem 8G --units-tag u1 --estimate "fake: 3 tasks" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"protocol_xb_sha256.txt does not exist"* ]]' "A3 with the tag's protocol file but without the third protocol hash file: refused (exit ${st})"
out="$("${BASH}" hpc/l2d_s6_fc_submit_Ver5.sh units "${tabs}/tasks_l2d_s6_fc_units.tsv" --fc-label "${lab}" --mem 8G --estimate "fake" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"needs --units-tag"* ]]' "A4 without --units-tag: refused (exit ${st})"
echo "fake third protocol file" > "${root}/protocol_xb_sha256.txt"
out="$("${BASH}" hpc/l2d_s6_fc_submit_Ver5.sh units "${tabs}/tasks_l2d_s6_fc_units.tsv" --fc-label "${lab}" --mem 8G --units-tag u1 --estimate "fake: 3 tasks" 2>&1)"; st=$?
echo "${out}" | sed -n 1,3p | cut -c1-200
ok '[[ ${st} -eq 0 ]]' "A5 units step with tag u1 and both protocol files: the whole submitter runs (exit ${st})"
ok 'grep -q "^sbatch --parsable --qos=xxlarge --time=00:30:00 --mem=4G" sbatch_calls.txt && grep -c "^sbatch" sbatch_calls.txt | grep -q "^4$"' "A6 four sbatch calls: prep job, its monitor, the array, its monitor"
ok 'grep -q "kn_l2d_s6_fc_units_Ver4.R --code-hash" rscript_calls.txt && ! grep -qE "kn_l2d_fc_" rscript_calls.txt sbatch_calls.txt log/L2d_s6/submissions/*__fc_units.txt' "A7 the prep job took the code hash from R/kn_l2d_s6_fc_units_Ver4.R; no stage-4 file name in the calls or the log"
hash_line="$(grep -E '^[0-9a-f]{64}$' log/L2d_s6/submissions/*__fc_units.txt | head -1)"; arr_line="$(grep '^sbatch .*--array=' sbatch_calls.txt)"
ok '[[ -n "${hash_line}" && "${arr_line}" == *"KN_CODE_HASH=${hash_line}"* ]]' "A8 the array carries the code hash the prep job printed"
ok '[[ "${arr_line}" == *"KN_L2D_UNITS_TAG=u1"* && "${arr_line}" == *"KN_L2D_FC_STEP=units"* && "${arr_line}" == *"KN_L2D_S6_OUT="* && "${arr_line}" == *"KN_L2D_S6_GATE_ONLY=,"* && "${arr_line}" == *"hpc/l2d_s6_fc_array_task_Ver5.sh" ]]' "A9 the array is the stage-6 array task with KN_L2D_UNITS_TAG=u1, STEP units and the gate-only switch exported empty"
ok 'grep -q "R/kn_l2d_s6_fc_units_Ver4.R .*tasks_l2d_s6_fc_units.tsv 1 | UNITS_TAG=u1" rscript_calls.txt' "A10 the array task (run at once by the fake sbatch) called the unit step with the tag in the container's environment"
ok '[[ "$(cat job_*_kn2_l2d_s6_fc_units.exit)" == 0 ]]' "A11 the array task script exited 0 (the gate of the units table: the build constant only)"
ok 'grep -q "units tag u1" log/L2d_s6/submissions/*__fc_units.txt && grep -q "kn_static_check: clean" log/L2d_s6/submissions/*__fc_units.txt' "A12 the log names the tag and holds the clean static check"
ok 'grep -q "KN_PREP_OWN=.*R/kn_l2d_s6_fc_units_Ver4.R R/kn_l2d_s6_fc_score_Ver4.R" sbatch_calls.txt && grep -q "hpc/l2d_s6_fc_submit_Ver5.sh hpc/l2d_s6_fc_prep_Ver4.sh hpc/l2d_s6_fc_array_task_Ver5.sh hpc/l2d_s6_fc_job_submit_Ver5.sh hpc/l2d_s6_fc_job_Ver5.sh" sbatch_calls.txt' "A13 the static-check list (the prep job's own list) names the stage-6 files"
ok 'grep -q "scanned [0-9]* R file" log/L2d_s6/submissions/*__fc_units.txt && ! grep -q "scanned 0 R" log/L2d_s6/submissions/*__fc_units.txt' "A14 the split-guard check scanned R files"
ok 'grep -q "kn2_l2d_s6_fc_units" sbatch_calls.txt && grep -q "kn2_l2d_s6_fc_prep" sbatch_calls.txt && ! grep -q "kn2_l2d_fc_" sbatch_calls.txt' "A15 the job names are kn2_l2d_s6_fc_*"
echo "== B. hpc/l2d_s6_fc_submit_Ver5.sh forecast (the pinned library, the gates)"
rm -f sbatch_calls.txt rscript_calls.txt
out="$("${BASH}" hpc/l2d_s6_fc_submit_Ver5.sh forecast "${tabs}/tasks_l2d_s6_fc_repro.tsv" --fc-label "${lab}" --mem 4G --estimate "fake: forecast" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"pinned engine library"* && ! -s sbatch_calls.txt ]]' "B1 a forecast step without the pinned library is refused before any sbatch (exit ${st})"
out="$("${BASH}" hpc/l2d_s6_fc_submit_Ver5.sh forecast "${tabs}/tasks_l2d_s6_fc_repro.tsv" --fc-label "${lab}" --mem 4G --lib "${pin}" --estimate "fake: forecast" 2>&1)"; st=$?
ok '[[ ${st} -eq 0 ]]' "B2 the repro table with the pinned library: the submitter runs (exit ${st})"
ok 'grep -q "kn_rscript R/kn_l2d_s6_fc_task.R --code-hash forecast karst R/kn_l2d_s6_fc_plugins.R" rscript_calls.txt && grep "^sbatch .*--array=" sbatch_calls.txt | grep -q "KN_L2D_FC_STEP=forecast.*KN_RUN2_LIBS=${pin}.*hpc/l2d_s6_fc_array_task_Ver5.sh"' "B3 the forecast step takes its hash from the stage-6 task and runs the stage-6 array task with the pinned library on KN_RUN2_LIBS"
ok 'grep -q "R/kn_l2d_s6_fc_task.R .*tasks_l2d_s6_fc_repro.tsv 1 |.*LIBS=${pin}" rscript_calls.txt && ! grep -q "kn_l2d_fc_task" rscript_calls.txt' "B4 the array task called the stage-6 task with the pinned library in the container's environment"
rm -f sbatch_calls.txt rscript_calls.txt
out="$("${BASH}" hpc/l2d_s6_fc_submit_Ver5.sh forecast "${tabs}/tasks_l2d_s6_fc_fc.tsv" --fc-label "${lab}" --mem 4G --lib "${pin}" --estimate "fake: forecast" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"forecast gate"* && ! -s sbatch_calls.txt ]]' "B5 the fc table without the forecast gate is refused before any sbatch (exit ${st})"
printf 'PASS\nbuild_sha256=%s\nlabel=%s\n' "${B}" "${lab}" > log/gate_l2d_s6_fc.txt
out="$("${BASH}" hpc/l2d_s6_fc_submit_Ver5.sh forecast "${tabs}/tasks_l2d_s6_fc_fc.tsv" --fc-label "${lab}" --mem 4G --lib "${pin}" --estimate "fake: forecast" 2>&1)"; st=$?
ok '[[ ${st} -eq 0 ]]' "B6 the fc table with the forecast gate: the submitter runs (exit ${st})"
rm -f sbatch_calls.txt rscript_calls.txt
out="$("${BASH}" hpc/l2d_s6_fc_submit_Ver5.sh forecast "${tabs}/tasks_l2d_s6_fc_xb.tsv" --fc-label "${lab}" --mem 4G --lib "${pin}" --estimate "fake: forecast" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && ! -s sbatch_calls.txt ]]' "B7 the xb table without the checks gate and the export gate is refused before any sbatch (exit ${st})"
printf 'PASS\nbuild_sha256=%s\nlabel=%s\n' "${B}" "${lab}" > log/gate_l2d_s6_checks.txt
out="$("${BASH}" hpc/l2d_s6_fc_submit_Ver5.sh forecast "${tabs}/tasks_l2d_s6_fc_xb.tsv" --fc-label "${lab}" --mem 4G --lib "${pin}" --estimate "fake: forecast" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && ! -s sbatch_calls.txt ]]' "B8 the checks gate alone does not open the xb table (exit ${st})"
printf 'PASS\nbuild_sha256=%s\nlabel=%s\n' "${B}" "${lab}" > log/gate_l2d_s6_xb.txt
out="$("${BASH}" hpc/l2d_s6_fc_submit_Ver5.sh forecast "${tabs}/tasks_l2d_s6_fc_xb.tsv" --fc-label "${lab}" --mem 4G --lib "${pin}" --estimate "fake: forecast" 2>&1)"; st=$?
ok '[[ ${st} -eq 0 ]] && grep -q "kn2_l2d_s6_fc_xb" sbatch_calls.txt' "B9 with the checks gate and the export gate the xb table is submitted, as kn2_l2d_s6_fc_xb (exit ${st})"
rm -f sbatch_calls.txt rscript_calls.txt
out="$("${BASH}" hpc/l2d_s6_fc_submit_Ver5.sh forecast "${tabs}/tasks_l2d_s6_fc_xbprobe.tsv" --fc-label "${lab}" --mem 4G --lib "${pin}" --estimate "fake: forecast" 2>&1)"; st=$?
ok '[[ ${st} -eq 0 ]] && grep -q "kn2_l2d_s6_fc_xbprobe" sbatch_calls.txt' "B10 the xb probe table needs no gate beyond G1: submitted as kn2_l2d_s6_fc_xbprobe (exit ${st})"
echo "== C. hpc/l2d_s6_fc_job_submit_Ver5.sh"
rm -f sbatch_calls.txt rscript_calls.txt; mkdir -p "${root}/fc_units_u1"; echo x > "${root}/truth_cells.tsv"; jb="results_hpc/l2d/${lab}"
out="$("${BASH}" hpc/l2d_s6_fc_job_submit_Ver5.sh tables --fc-label "${lab}" --score-label S1 --estimate "fake: tables" -- --units-table "${tabs}/tasks_l2d_s6_fc_units.tsv" --truth-cells "${jb}/truth_cells.tsv" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"--units-tag is required"* ]]' "C1 tables without --units-tag: refused (exit ${st})"
out="$("${BASH}" hpc/l2d_s6_fc_job_submit_Ver5.sh tables --fc-label "${lab}" --score-label S1 --estimate "fake: tables" -- --units-table "${tabs}/tasks_l2d_s6_fc_units.tsv" --truth-cells "${jb}/truth_cells.tsv" --units-tag fc_units 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"a tag is u followed by digits"* ]]' "C2 a tag that names a folder: refused (exit ${st})"
out="$("${BASH}" hpc/l2d_s6_fc_job_submit_Ver5.sh tables --fc-label "${lab}" --score-label S1 --estimate "fake: tables" -- --units-table "${tabs}/tasks_l2d_s6_fc_units.tsv" --truth-cells "${jb}/truth_cells.tsv" --units-tag u1 2>&1)"; st=$?
ok '[[ ${st} -eq 0 ]]' "C3 tables with --units-tag u1 and both protocol files: the submitter runs (exit ${st})"
ok 'grep -q "R/kn_l2d_s6_fc_score_Ver4.R --tables --l2d-root results_hpc/l2d/${lab} .*--units-tag u1 --score-label S1" rscript_calls.txt' "C4 the job ran R/kn_l2d_s6_fc_score_Ver4.R --tables with --units-tag u1 and the score label"
ok '[[ "$(cat job_*_kn2_l2d_s6_fc_tables.exit)" == 0 ]] && grep -q "split-guard check: exit 0" job_*_kn2_l2d_s6_fc_tables.out' "C5 the job script exited 0 after its own split-guard check"
ok 'grep -q "R/kn_l2d_s6_fc_score_Ver4.R" log/L2d_s6/submissions/*__fc_job.txt && ! grep -qE "kn_l2d_fc_" log/L2d_s6/submissions/*__fc_job.txt' "C6 the submission log of the job names the stage-6 score script and no stage-4 file"
rm -f sbatch_calls.txt rscript_calls.txt; mkdir -p "${root}/fit_run" "${root}/xb_run"
out="$("${BASH}" hpc/l2d_s6_fc_job_submit_Ver5.sh dscores --fc-label "${lab}" --score-label S2 --estimate "fake: dscores" -- --fit-dir "${jb}/fit_run" --xb-dir "${jb}/xb_run" --units-tag u1 2>&1)"; st=$?
ok '[[ ${st} -eq 0 ]] && grep -q "R/kn_l2d_s6_fc_score_Ver4.R --dscores-xb --l2d-root results_hpc/l2d/${lab} .*--score-label S2" rscript_calls.txt' "C7 the dscores job runs the --dscores-xb mode with the score label (exit ${st})"
rm -f sbatch_calls.txt rscript_calls.txt
out="$("${BASH}" hpc/l2d_s6_fc_job_submit_Ver5.sh xbprobe --fc-label "${lab}" --estimate "fake: xbprobe" -- --tasks "${tabs}/tasks_l2d_s6_fc_xbprobe.tsv" 2>&1)"; st=$?
ok '[[ ${st} -eq 0 ]] && grep -q "R/kn_l2d_s6_fc_score_Ver4.R --xbprobe --l2d-root" rscript_calls.txt && grep -q "APPTAINERENV_R_LIBS\|LIBS=${fx}/lib_l2d_form3" rscript_calls.txt' "C8 the xb probe job runs the --xbprobe mode under lib_l2d_form3 (the usage files written from the job log) (exit ${st})"
ok 'ls results_hpc/l2d/${lab}/usage/*__states.txt >/dev/null 2>&1 && ls results_hpc/l2d/${lab}/usage/*__jobs.txt >/dev/null 2>&1' "C9 the usage files of the probe were written before the submission"
rm -f sbatch_calls.txt rscript_calls.txt
out="$("${BASH}" hpc/l2d_s6_fc_job_submit_Ver5.sh presence --fc-label l2d_s3_20261218 --estimate "fake" -- --tasks "${tabs}/tasks_l2d_s6_fc_fc.tsv" 2>&1)"; st=$?
ok '[[ ${st} -eq 1 ]]' "C10 a stage-3 label is refused (exit ${st})"
sed -e "s|^l2d_s6_build_const=.*|l2d_s6_build_const=\"NOT FILLED IN: x\"|" "${here}/hpc/l2d_s6_fc_job_Ver5.sh" > "${fx}/hpc/l2d_s6_fc_job_Ver5.sh"
out="$("${BASH}" hpc/l2d_s6_fc_job_submit_Ver5.sh probe --fc-label "${lab}" --estimate "fake: probe" -- --tasks "${tabs}/tasks_l2d_s6_fc_fc.tsv" 2>&1)"; st=$?
ok '[[ "$(cat job_*_kn2_l2d_s6_fc_probe.exit | tail -1)" == 1 ]] && grep -q "not the constant of G1" job_*_kn2_l2d_s6_fc_probe.err' "C11 a probe job whose build constant is not filled in refuses to use lib_l2d_form3"
echo "== D. hpc/l2d_s6_xb_dscores_submit_Ver4.sh (package D of the -xb records)"
rm -f sbatch_calls.txt rscript_calls.txt; mkdir -p s1d run2d s3d s4d
xs() { "${BASH}" hpc/l2d_s6_xb_dscores_submit_Ver4.sh --fc-label "${lab}" --of 3 --mem 8G --s1-dir s1d --run2-root run2d --s3-dir s3d --s4-root s4d --estimate "fake: xb dscores" "$@" 2>&1; }
out="$(xs --supersede)"; st=$?
ok '[[ ${st} -eq 1 && ! -s sbatch_calls.txt ]]' "D1 --supersede is refused before any sbatch"
out="$(KN_SUPERSEDE=1 xs)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"KN_SUPERSEDE"* && ! -s sbatch_calls.txt ]]' "D2 KN_SUPERSEDE is refused"
rm -f log/gate_l2d_s6_fc.txt
out="$(xs)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"gate"* && ! -s sbatch_calls.txt ]]' "D3 without the forecast gate (S5: the xb gate needs all three) the xb dscores run is refused (exit ${st})"
printf 'PASS\nbuild_sha256=%s\nlabel=%s\n' "${B}" "${lab}" > log/gate_l2d_s6_fc.txt
rm -f "${root}/protocol_xb_sha256.txt"
out="$(xs)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"protocol_xb_sha256.txt does not exist"* && ! -s sbatch_calls.txt ]]' "D4 without the third protocol hash file: refused (exit ${st})"
echo "fake third protocol file" > "${root}/protocol_xb_sha256.txt"
out="$("${BASH}" hpc/l2d_s6_xb_dscores_submit_Ver4.sh --fc-label "${lab}" --of 3 --mem 8G --s1-dir /abs --run2-root run2d --s3-dir s3d --s4-root s4d --estimate x 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"relative to KN_DIR"* ]]' "D5 an absolute folder is refused (exit ${st})"
out="$(xs --dry-run)"; st=$?
ok '[[ ${st} -eq 0 && ! -s sbatch_calls.txt && "${out}" == *"dry run"* ]]' "D6 a dry run submits nothing and passes the static check (exit ${st})"
out="$(xs)"; st=$?
ok '[[ ${st} -eq 0 ]] && [[ "$(grep -c "^sbatch" sbatch_calls.txt)" == 4 ]] && [[ "$(grep -c "kn2_l2d_s6_xb_dscores" sbatch_calls.txt)" == 2 ]] && grep -q -- "--array=1-3" sbatch_calls.txt && grep -q -- "--dependency=afterok:" sbatch_calls.txt && grep -q -- "--qos=xxlarge" sbatch_calls.txt' "D7 an array of 3 parts and a collect job after it, each with a monitor, job name kn2_l2d_s6_xb_dscores (exit ${st})"
ok 'grep -q "R/kn_l2d_s6_xb_dscores_Ver2.R units --s1-dir s1d --run2-root run2d --s3-dir s3d --s4-root s4d --of 3 --l2d-root results_hpc/l2d/${lab} --out results_hpc/l2d/${lab}/xb_dscores --part 1" rscript_calls.txt && grep -q "LIBS=${fx}/lib_l2d_form3" rscript_calls.txt' "D8 the array task ran the launcher in units mode with its part, the folder xb_dscores and lib_l2d_form3"
ok 'grep -q "R/kn_l2d_s6_xb_dscores_Ver2.R collect --s1-dir s1d .*--of 3 --l2d-root results_hpc/l2d/${lab} --out results_hpc/l2d/${lab}/xb_dscores" rscript_calls.txt' "D9 the collect job ran the launcher in collect mode"
ok '[[ "$(cat job_*_kn2_l2d_s6_xb_dscores.exit | sort -u)" == 0 ]]' "D10 both jobs exited 0"
mkdir -p "${root}/xb_dscores/parts"; out="$(xs)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"never overwritten"* ]]' "D11 a second run over an existing parts folder is refused (exit ${st})"
rm -f log/gate_l2d_s6_xb.txt; rm -rf "${root}/xb_dscores"; out="$(KN_L2D_XB_JOB=units KN_L2D_LABEL=${lab} SLURM_ARRAY_TASK_ID=1 SLURM_SUBMIT_DIR="${fx}" "${BASH}" hpc/l2d_s6_xb_dscores_job_Ver4.sh 2>&1)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"gate of the xb forecasts does not hold"* ]]' "D12 the job itself refuses without the export gate (exit ${st})"

echo
echo "${n_ok} passed, ${fails} failed (fixture ${fx})"
exit $(( fails > 0 ))
