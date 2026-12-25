#!/opt/homebrew/bin/bash
# Ver2 of R/tests/l2d_cpl_fake_sbatch_tasks.sh (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): --card is refused (finding 2), the measure kernel's folder is required (finding 5), the other Ver2 file names.   # L2D_C.6afix
# Test of the four HPC scripts of code B of stage C (step C.4), in the style of R/tests/l2d_cpl_fake_sbatch_Ver3.sh (code A) and R/tests/l2d_s6_fc_fake_sbatch_Ver4.sh:   # L2D_C.6afix
#   bash R/tests/l2d_cpl_fake_sbatch_tasks_Ver2.sh [FIXTURE_DIR]        (default: <tmp>/l2d_cpl_fake_tasks; nothing is written into the study)   # L2D_C.6afix
# What is real: hpc/l2d_cpl_submit_Ver2.sh, hpc/l2d_cpl_array_task_Ver2.sh, hpc/l2d_cpl_job_submit_Ver2.sh, hpc/l2d_cpl_job_Ver2.sh as they are in hpc/ (copied into the fixture), scripts/kn_static_check.sh and   # L2D_C.6afix
# R/kn_split_guard_check.R (run for real on the scripts' own files).
# What is faked: sbatch (it records its arguments and runs the job script at once, in this shell, with the environment; for an array once per task with SLURM_ARRAY_TASK_ID), the add-hours monitor (an empty
# script), hpc/env.sh (kn_rscript records every call with the library and code folders it was given and runs only the split-guard check; the tables, qualification and verdict calls leave the files a real
# run would leave). No simulator, no design table, no data set is read.
# Exit 0 when every check below holds, 1 otherwise. One R process at a time (the split-guard checks).
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"           # the study folder (read only: R/, scripts/, isolation/ are linked, hpc/ is copied)
fx="${1:-${TMPDIR:-/tmp}/l2d_cpl_fake_tasks}"; rm -rf "${fx}"; mkdir -p "${fx}/hpc" "${fx}/log" "${fx}/bin" "${fx}/userhome"
fx="$(cd "${fx}" && pwd)"
ln -s "${here}/R" "${fx}/R"; ln -s "${here}/scripts" "${fx}/scripts"; ln -s "${here}/isolation" "${fx}/isolation"
fails=0; n_ok=0
ok() { if eval "$1"; then echo "PASS $2"; n_ok=$((n_ok + 1)); else echo "FAIL $2"; fails=$((fails + 1)); fi; }
for s in l2d_cpl_submit_Ver2 l2d_cpl_array_task_Ver2 l2d_cpl_job_submit_Ver2 l2d_cpl_job_Ver2; do cp "${here}/hpc/${s}.sh" "${fx}/hpc/${s}.sh"; done   # L2D_C.6afix
cat > "${fx}/hpc/env.sh" <<'EOF'
KN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; KN_OUT="${KN_DIR}/results"; KN_EXCLUDE=none; KN_LIB="${KN_DIR}/lib_rvsim_kn"
kn_load_hpc() { :; }; kn_verify_sif() { :; }
kn_rscript() {
  echo "kn_rscript LIB=$(basename "${KN_LIB}") CODE=$(basename "${APPTAINERENV_KN_CPL_CODE:-none}") POPS=$(basename "${APPTAINERENV_KN_L2D_CPL_POPULATIONS:-none}") TASKID=${SLURM_ARRAY_TASK_ID:-none} :: $*" >> "${KN_DIR}/rscript_calls.txt"
  case "$1" in
    R/kn_split_guard_check.R) (cd "${KN_DIR}" && Rscript --vanilla "$@") ;;
    R/kn_run2_arrays.R) n=0; IFS=, read -ra parts <<< "$2"; for p in "${parts[@]}"; do if [[ "${p}" == *-* ]]; then n=$(( n + ${p#*-} - ${p%-*} + 1 )); else n=$(( n + 1 )); fi; done; printf '0\t%s\t%d\n' "$2" "${n}" ;;
    R/kn_l2d_cpl_tables_Ver2.R) [[ "${FAKE_FAIL_R:-}" == tables ]] && return 1; mkdir -p "$2" ;;   # L2D_C.6afix
    R/kn_l2d_cpl_qualify_Ver2.R)   # L2D_C.6afix
      [[ "${FAKE_FAIL_R:-}" == "$2" ]] && return 1
      if [[ "$2" == summary ]]; then prev=""; for a in "$@"; do [[ "${prev}" == --verdict ]] && { mkdir -p "$(dirname "${a}")"; echo PASS > "${a}"; }; [[ "${prev}" == --out ]] && mkdir -p "${a}"; prev="${a}"; done; fi
      if [[ "$2" == dataset ]]; then prev=""; for a in "$@"; do [[ "${prev}" == --out ]] && mkdir -p "${a}"; prev="${a}"; done; fi ;;
    *) : ;;
  esac
}
EOF
cat > "${fx}/bin/sbatch" <<'EOF'
#!/usr/bin/env bash
# fake sbatch: records the call, prints a job id, runs the job script now (one run per task of an array)
fxd="$(cd "$(dirname "$0")/.." && pwd)"; n=$(( $(cat "${fxd}/jobid.txt" 2>/dev/null || echo 1000) + 1 )); echo "${n}" > "${fxd}/jobid.txt"
echo "sbatch $*" >> "${fxd}/sbatch_calls.txt"
script=""; name=""; arr=""; ex=""
for a in "$@"; do case "$a" in --job-name=*) name="${a#--job-name=}" ;; --array=*) arr="${a#--array=}" ;; --export=*) ex="${a#--export=}" ;; --*) ;; *) [[ -z "$script" ]] && script="$a" ;; esac; done
if [[ "$script" == */submit_hourly_add_hours.sh ]]; then [[ -n "${FAKE_MONITOR_FAIL:-}" ]] && exit 1; echo "${n}"; exit 0; fi
# the variables of --export=ALL,K=V,...
IFS=, read -ra kv <<< "${ex}"; for x in "${kv[@]}"; do [[ "${x}" == *=* ]] && export "${x%%=*}=${x#*=}"; done
ids=("none"); if [[ -n "${arr}" ]]; then ids=(); IFS=, read -ra parts <<< "${arr}"; for p in "${parts[@]}"; do if [[ "${p}" == *-* ]]; then for i in $(seq "${p%-*}" "${p#*-}"); do ids+=("$i"); done; else ids+=("$p"); fi; done; fi
for i in "${ids[@]}"; do
  ( cd "${fxd}"; export SLURM_SUBMIT_DIR="${fxd}" SLURM_JOB_ID="${n}"; [[ "${i}" != none ]] && export SLURM_ARRAY_TASK_ID="${i}" SLURM_ARRAY_JOB_ID="${n}"
    "${BASH_BIN}" "${script}" > "${fxd}/job_${n}_${name}_${i}.out" 2> "${fxd}/job_${n}_${name}_${i}.err"; echo "$?" > "${fxd}/job_${n}_${name}_${i}.exit" )
done
echo "${n}"
EOF
chmod +x "${fx}/bin/sbatch"; ln -s "${BASH}" "${fx}/bin/bash"
printf '#!/usr/bin/env bash\n:\n' > "${fx}/userhome/submit_hourly_add_hours.sh"
export PATH="${fx}/bin:${PATH}" HOME="${fx}/userhome" BASH_BIN="${BASH}"
unset KN_SUPERSEDE
cd "${fx}"
mon="${fx}/userhome/submit_hourly_add_hours.sh"
reset() { rm -f sbatch_calls.txt rscript_calls.txt; }
lbl=l2d_cpl_20261220; tb="results_hpc/l2d/${lbl}/tables"; mkdir -p "${tb}" lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_measure   # L2D_C.6afix
for t in l2d_cpl_landscapes l2d_cpl_populations l2d_cpl_datasets; do printf 'task\tx\n1\ta\n2\tb\n3\tc\n4\td\n5\te\n' > "${tb}/${t}.tsv"; done     # a stand-in task table (no real ids: nothing reads it here but sha256sum and awk on the plain manifest)
{ printf 'table\trows\tsha256\tbuilder_sha256\tstage_upto\tnote_sha256\tamendment_sha256\n'
  for t in l2d_cpl_landscapes l2d_cpl_populations l2d_cpl_datasets; do printf '%s.tsv\t5\t%s\tb\tmain\tn\ta\n' "${t}" "$(sha256sum "${tb}/${t}.tsv" | awk '{print $1}')"; done; } > "${tb}/l2d_cpl_manifest.tsv"
pops="${tb}/l2d_cpl_populations.tsv"

echo "== A. hpc/l2d_cpl_submit_Ver2.sh (arrays)"   # L2D_C.6afix
reset
out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1-3 --mem 8G 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 1 && "${out}" == *"--estimate TEXT is required"* && ! -s sbatch_calls.txt && ! -e log/L2D_hpc_estimates.md ]]' "A1 a real submission without --estimate is refused before any sbatch, with no estimate line (exit ${st})"
for opt in --supersede --force; do out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1-3 --mem 8G ${opt} --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && ! -s sbatch_calls.txt ]]' "A2 ${opt} is refused"; done   # L2D_C.6afix
out="$(KN_SUPERSEDE=1 "${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1-3 --mem 8G --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"KN_SUPERSEDE"* && ! -s sbatch_calls.txt ]]' "A3 KN_SUPERSEDE in the environment is refused"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1-3 --mem 5G --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"not a tier"* ]]' "A4 a memory that is not a tier is refused"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1-3 --mem 8G --time 12:00:01 --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"above 12:00:00"* ]]' "A5 a time limit above 12 h is refused"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label bad --array 1-3 --mem 8G --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"l2d_cpl_<date>"* ]]' "A6 a label that is not l2d_cpl_<date> is refused"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1-3%2 --mem 8G --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"throttle"* ]]' "A7 a % throttle is refused"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh fit --label ${lbl} --array 1-3 --mem 8G --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"not population, dataset, truth or qual"* ]]' "A8 a KIND other than the four is refused"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1-9 --mem 8G --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"beyond the 5 rows"* && ! -s sbatch_calls.txt ]]' "A9 a task beyond the rows of the manifest is refused"   # L2D_C.6afix
cp "${pops}" "${pops}.orig"; echo "x" >> "${pops}"; out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1-3 --mem 8G --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"is not the manifest"* && ! -s sbatch_calls.txt ]]' "A10 a table whose sha256 is not the manifest's is refused"   # L2D_C.6afix
mv "${pops}.orig" "${pops}"
mv lib_l2d_cpl_measure lib_y; out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1-3 --mem 8G --estimate x 2>&1)"; st=$?; mv lib_y lib_l2d_cpl_measure; ok '[[ ${st} -eq 1 && "${out}" == *"lib_l2d_cpl_measure is missing"* ]]' "A10b a missing measure-kernel folder is refused (finding 5)"   # L2D_C.6afix
mv lib_l2d_cpl_rvsim lib_x; out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1-3 --mem 8G --estimate x 2>&1)"; st=$?; mv lib_x lib_l2d_cpl_rvsim; ok '[[ ${st} -eq 1 && "${out}" == *"lib_l2d_cpl_rvsim is missing"* ]]' "A11 a missing patched library is refused"   # L2D_C.6afix
reset; out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1-3 --mem 8G --dry-run 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 0 && ! -s sbatch_calls.txt && "${out}" == *"dry run"* && ! -e log/L2D_hpc_estimates.md ]]' "A12 a dry run submits nothing and writes no estimate line (exit ${st})"
ok 'grep -q "kn_static_check: clean" log/L2d_cpl/submissions/*__population.txt && grep -q "scanned 7 R file" log/L2d_cpl/submissions/*__population.txt && ! grep -q "^exit [1-9]" log/L2d_cpl/submissions/*__population.txt' "A13 the submission log holds the clean static check and the split-guard check of seven R files"
reset
out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1-3 --mem 8G --estimate "fake: 3 populations, 8G" 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 0 ]]' "A14 the submitter runs (exit ${st})"
ok '[[ "$(grep -- "--job-name=kn2_l2d_cpl_pop_arr" sbatch_calls.txt)" == "sbatch --parsable --qos=xxlarge --time=02:00:00 --mem=8G --cpus-per-task=1 --exclude=none --array=1-3 --job-name=kn2_l2d_cpl_pop_arr --output="*"/log/L2d_cpl/slurm/kn2_l2d_cpl_pop_arr_%A_%a.out --error="*"/log/L2d_cpl/slurm/kn2_l2d_cpl_pop_arr_%A_%a.err --export=ALL,KN_CPL_KIND=population,KN_TABLE=results_hpc/l2d/l2d_cpl_20261220/tables/l2d_cpl_populations.tsv,KN_ARRAY_OFFSET=0,KN_MEM_TIER=8G,KN_FINAL_MEMORY=,KN_SUPERSEDE=,KN_L2D_LABEL=l2d_cpl_20261220 "*"/hpc/l2d_cpl_array_task_Ver2.sh" ]]' "A15 sbatch: qos xxlarge, job name kn2_l2d_cpl_pop_arr, one cpu, the tier, the array list, no throttle, the variables of the task, the array script"   # L2D_C.6afix
jid="$(cat jobid.txt)"; first=$(( jid - 1 ))
ok '[[ "$(grep -c "^sbatch" sbatch_calls.txt)" == 2 && "$(sed -n 2p sbatch_calls.txt)" == "sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${mon} ${first} 3" ]]' "A16 the add-hours monitor exactly as COMMON gives it, for the array just submitted"
ok 'grep -q "kn2_l2d_cpl_pop_arr: 3 tasks (table l2d_cpl_populations.tsv, 1-3), memory 8G, wall time limit 02:00:00, CPU hours at most 6 (tasks x time limit); fake: 3 populations, 8G" log/L2D_hpc_estimates.md && [[ "$(grep -c kn2_l2d_cpl_pop_arr log/L2D_hpc_estimates.md)" == 1 ]]' "A17 one estimate line, written before the submission, with the tasks, memory, wall time and CPU hours"
ok '[[ "$(grep -c ":: R/kn_l2d_cpl_population_task_Ver2.R" rscript_calls.txt)" == 3 ]] && grep -q "LIB=lib_l2d_cpl_rvsim CODE=lib_l2d_cpl_code POPS=populations TASKID=2 :: R/kn_l2d_cpl_population_task_Ver2.R results_hpc/l2d/l2d_cpl_20261220/tables/l2d_cpl_populations.tsv 2$" rscript_calls.txt' "A18 each task runs R/kn_l2d_cpl_population_task_Ver2.R on its own row with the PATCHED library and code (not the study's lib_rvsim_kn)"   # L2D_C.6afix
ok 'for i in 1 2 3; do [[ "$(cat job_${first}_kn2_l2d_cpl_pop_arr_${i}.exit)" == 0 ]] || exit 1; done' "A19 the three array tasks end with exit 0"
ok 'grep -q "^${jid}" log/L2d_cpl/jobs.tsv || grep -q "^$(( jid - 1 ))	.*array" log/L2d_cpl/jobs.tsv && grep -q "monitor" log/L2d_cpl/jobs.tsv' "A20 jobs.tsv records the array and its monitor"
for k in dataset truth qual; do
  reset; case ${k} in dataset) nm=ds_arr; tf=l2d_cpl_datasets.tsv; sc=R/kn_l2d_cpl_dataset_task_Ver2.R; lead="" ;; truth) nm=truth_arr; tf=l2d_cpl_datasets.tsv; sc=R/kn_l2d_cpl_truth_task_Ver2.R; lead="" ;; qual) nm=qual_arr; tf=l2d_cpl_landscapes.tsv; sc=R/kn_l2d_cpl_qualify_Ver2.R; lead="task " ;; esac   # L2D_C.6afix
  out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh ${k} --label ${lbl} --array 2,4 --mem 16G --estimate "fake ${k}" 2>&1)"; st=$?   # L2D_C.6afix
  ok '[[ ${st} -eq 0 && "$(grep -c -- "--job-name=kn2_l2d_cpl_'"${nm}"'" sbatch_calls.txt)" == 1 && "$(grep -- "--job-name=kn2_l2d_cpl_'"${nm}"'" sbatch_calls.txt)" == *"--array=2,4 "* ]]' "A21 ${k}: job name kn2_l2d_cpl_${nm}, the array 2,4 (exit ${st})"
  ok 'grep -q "TASKID=4 :: '"${sc}"' '"${lead}"'results_hpc/l2d/l2d_cpl_20261220/tables/'"${tf}"' 4$" rscript_calls.txt' "A22 ${k}: each task runs ${sc} on its row of ${tf}"
done
reset; out="$(FAKE_MONITOR_FAIL=1 "${BASH}" hpc/l2d_cpl_submit_Ver2.sh population --label ${lbl} --array 1 --mem 8G --estimate "fake monitor" 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 3 && "${out}" == *"monitor"*"NOT submitted"* ]] && grep -q "monitor FAILED" log/L2d_cpl/jobs.tsv' "A23 a failed monitor submission is reported and recorded (exit 3)"
reset; rm -rf results_hpc/l2d/${lbl}/failed; out="$(FAKE_FAIL_R=task KN_RETRY_PAUSE=1 "${BASH}" hpc/l2d_cpl_submit_Ver2.sh qual --label ${lbl} --array 1 --mem 1000G --final --estimate "fake final" 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ -s results_hpc/l2d/'"${lbl}"'/failed/final_memory_failed.tsv && "$(cat job_$(cat jobid.txt | awk "{print \$1-1}")_kn2_l2d_cpl_qual_arr_1.exit)" == 1 ]]' "A24 a task killed at the top tier (--final) records a failed row and exits with its status"
out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh qual --label ${lbl} --array 1 --mem 8G --final --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"only at the top tier"* ]]' "A25 --final below the top tier is refused"   # L2D_C.6afix

reset; out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh dataset --label ${lbl} --array 1 --mem 8G --after 777 --estimate "fake after" 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 0 && "$(grep -- "--job-name=kn2_l2d_cpl_ds_arr" sbatch_calls.txt)" == *"--dependency=afterok:777"* ]]' "A26 --after JOBID gives --dependency=afterok:JOBID"
out="$("${BASH}" hpc/l2d_cpl_submit_Ver2.sh dataset --label ${lbl} --array 1 --mem 8G --after x7 --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"--after needs a job id"* ]]' "A27 a job id that is not a number is refused"   # L2D_C.6afix

echo "== B. hpc/l2d_cpl_job_submit_Ver2.sh (single jobs)"   # L2D_C.6afix
reset; rm -rf "${tb}.keep"
out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh tables --label ${lbl} --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"never overwritten"* && ! -s sbatch_calls.txt ]]' "B1 the tables job refuses a label whose tables folder exists (exit ${st})"   # L2D_C.6afix
lbl2=l2d_cpl_20261221
out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh tables --label ${lbl2} 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"--estimate TEXT is required"* && ! -s sbatch_calls.txt ]]' "B2 a real submission without --estimate is refused"   # L2D_C.6afix
for opt in --supersede --force; do out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh tables --label ${lbl2} ${opt} --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && ! -s sbatch_calls.txt ]]' "B3 ${opt} is refused"; done   # L2D_C.6afix
out="$(KN_SUPERSEDE=1 "${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh tables --label ${lbl2} --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && ! -s sbatch_calls.txt ]]' "B4 KN_SUPERSEDE in the environment is refused"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh tables --label ${lbl2} --mem 7G --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"not a tier"* ]]' "B5 a memory that is not a tier is refused"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh tables --label ${lbl2} --block 4x --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"not valid"* ]]' "B6 a block that is not a number is refused"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh qualsum --label ${lbl2} --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"is missing"* ]]' "B7 the summary job refuses a label without tables and qual results"   # L2D_C.6afix
reset; out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh tables --label ${lbl2} --dry-run 2>&1)"; st=$?; ok '[[ ${st} -eq 0 && ! -s sbatch_calls.txt && "${out}" == *"dry run"* ]]' "B8 a dry run submits nothing"   # L2D_C.6afix
reset
out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh tables --label ${lbl2} --block 41 --n-solve 4000 --estimate "fake tables: 25 seeds, 1 CPU, 3 CPU-h, 16G" 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 0 ]]' "B9 the tables job is submitted (exit ${st})"
ok '[[ "$(grep -- "--job-name=kn2_l2d_cpl_qual_tables" sbatch_calls.txt)" == "sbatch --parsable --qos=xxlarge --time=03:00:00 --mem=16G --cpus-per-task=1 --exclude=none --job-name=kn2_l2d_cpl_qual_tables --output="*"/log/L2d_cpl/slurm/kn2_l2d_cpl_qual_tables_%j.out --error="*"/log/L2d_cpl/slurm/kn2_l2d_cpl_qual_tables_%j.err --export=ALL "*"/hpc/l2d_cpl_job_Ver2.sh" ]]' "B10 sbatch: qos xxlarge, job name kn2_l2d_cpl_qual_tables, one cpu, --export=ALL, the job script"   # L2D_C.6afix
jid="$(cat jobid.txt)"; first=$(( jid - 1 ))
ok '[[ "$(sed -n 2p sbatch_calls.txt)" == "sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${mon} ${first} 3" ]]' "B11 the add-hours monitor exactly as COMMON gives it"
ok 'grep -q "LIB=lib_l2d_cpl_rvsim CODE=lib_l2d_cpl_code .* :: R/kn_l2d_cpl_tables_Ver2.R results_hpc/l2d/'"${lbl2}"'/tables --block 41 --n-solve 4000 --stage main$" rscript_calls.txt && [[ -d results_hpc/l2d/'"${lbl2}"'/tables ]]' "B12 the job runs R/kn_l2d_cpl_tables_Ver2.R into the label's tables folder with the patched library and code"   # L2D_C.6afix
ok '[[ "$(cat job_${first}_kn2_l2d_cpl_qual_tables_none.exit)" == 0 ]]' "B13 the job ends with exit 0"
reset; mkdir -p results_hpc/l2d/${lbl2}/qual; cp "${tb}/l2d_cpl_landscapes.tsv" results_hpc/l2d/${lbl2}/tables/; cp "${tb}/l2d_cpl_datasets.tsv" results_hpc/l2d/${lbl2}/tables/; mkdir -p results_hpc/l2d/${lbl2}/populations
out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh qualsum --label ${lbl2} --estimate "fake summary" 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 0 && "$(grep -- "--job-name=" sbatch_calls.txt | head -1)" == *"--job-name=kn2_l2d_cpl_qual_sum "* ]] && grep -q ":: R/kn_l2d_cpl_qualify_Ver2.R summary results_hpc/l2d/'"${lbl2}"'/tables/l2d_cpl_landscapes.tsv --root results_hpc/l2d/'"${lbl2}"'/qual --out results_hpc/l2d/'"${lbl2}"'/qual_summary --verdict log/L2d_cpl/gate_qual_'"${lbl2}"'.txt$" rscript_calls.txt && [[ "$(head -n 1 log/L2d_cpl/gate_qual_'"${lbl2}"'.txt)" == PASS ]]' "B14 the summary job runs the summary with its verdict file (first line PASS)"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh qualsum --label ${lbl2} --estimate "fake summary again" 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"never overwritten"* ]]' "B15 a second summary on the same label is refused (the verdict file and folder exist)"   # L2D_C.6afix
reset; out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh qualds --label ${lbl2} --card x.tsv --estimate "fake ds" 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 1 && "${out}" == *"--card is not an option"* && ! -s sbatch_calls.txt ]]' "B16a --card is refused by the submitter, before any sbatch (finding 2)"   # L2D_C.6afix
out="$(KN_CPL_CARD=x.tsv SLURM_SUBMIT_DIR="${fx}" KN_CPL_JOB=qualds KN_CPL_LABEL=${lbl2} "${BASH}" hpc/l2d_cpl_job_Ver2.sh 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 1 && "${out}" == *"KN_CPL_CARD is set"* ]]' "B16b the job script refuses a KN_CPL_CARD in its environment"   # L2D_C.6afix
ok '! grep -n -i "card" hpc/l2d_cpl_*_Ver2.sh | grep -v "refused\|is not an option\|not part of this line\|removed\|--card|--card=\|Tao, 2026-12-20\|KN_CPL_CARD\|no --card\|no card\|card file\|a card\|the --card path\|the card path\|names a card\|--card is\|no option" | grep -q .' "B16c no line of the Ver2 scripts holds a card path or passes a card on (only refusals and notes)"   # L2D_C.6afix
reset; out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh qualds --label ${lbl2} --estimate "fake ds" 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 0 ]] && grep -q ":: R/kn_l2d_cpl_qualify_Ver2.R dataset results_hpc/l2d/'"${lbl2}"'/tables/l2d_cpl_datasets.tsv --populations results_hpc/l2d/'"${lbl2}"'/populations --out results_hpc/l2d/'"${lbl2}"'/qual_dataset$" rscript_calls.txt' "B16 the data-set qualification job runs with the populations folder and its own output folder, and no card"   # L2D_C.6afix
reset; out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh qualds --label ${lbl2} --after 888 --estimate "fake after ds" 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 1 && "${out}" == *"never overwritten"* ]]' "B17a a second data-set qualification on the same label is refused (its folder exists)"
rm -rf results_hpc/l2d/${lbl2}/qual_dataset; out="$("${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh qualds --label ${lbl2} --after 888 --estimate "fake after ds" 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 0 && "$(grep -- "--job-name=kn2_l2d_cpl_qual_ds" sbatch_calls.txt)" == *"--dependency=afterok:888"* ]]' "B17b --after JOBID gives --dependency=afterok:JOBID for a single job"
reset; lbl3=l2d_cpl_20261222; out="$(FAKE_FAIL_R=tables "${BASH}" hpc/l2d_cpl_job_submit_Ver2.sh tables --label ${lbl3} --estimate "fake fail" 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ "$(cat job_$(( $(cat jobid.txt) - 1 ))_kn2_l2d_cpl_qual_tables_none.exit)" == 1 ]]' "B17 a failing R step (a stop S-C2 of the tables) makes the job exit 1"
ok '! grep -rn "supersede" hpc/*.sh | grep -v "refused\|is not an option\|--supersede|--force\|never overwritten\|KN_SUPERSEDE\|#" | grep -q .' "B18 no option of the four scripts supersedes a result (only refusals and the unset variable)"
echo
echo "${n_ok} check(s) passed, ${fails} failed"
[[ ${fails} -eq 0 ]]
