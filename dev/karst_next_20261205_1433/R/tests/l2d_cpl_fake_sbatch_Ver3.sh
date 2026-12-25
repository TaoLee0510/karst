#!/opt/homebrew/bin/bash
# Ver2 of R/tests/l2d_cpl_fake_sbatch_Ver2.sh (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): the three builds (reference, patched, measure kernel), partial folders refused, complete builds kept (findings 1 and 5), the other Ver2 and Ver3 file names.   # L2D_C.6afix
# Test of the four HPC scripts of code A of stage C (fix round of step C.3), in the style of R/tests/l2d_s6_fc_fake_sbatch_Ver4.sh:
#   bash R/tests/l2d_cpl_fake_sbatch_Ver3.sh [FIXTURE_DIR]        (default: <tmp>/l2d_cpl_fake_e2e; nothing is written into the study)   # L2D_C.6afix
# What is real: hpc/l2d_cpl_build_Ver3.sh, hpc/l2d_cpl_build_job_Ver3.sh, hpc/l2d_cpl_gates_submit_Ver3.sh, hpc/l2d_cpl_gates_job_Ver3.sh as they are in hpc/   # L2D_C.6afix
# (copied into the fixture), scripts/kn_static_check.sh and R/kn_split_guard_check.R (run for real on the scripts' own files).
# What is faked: sbatch (it records its arguments and runs the job script at once, in this shell, with the environment), the add-hours monitor (an empty
# script), hpc/env.sh (kn_rscript records every call and runs only the split-guard check; the build call makes the folders a build would make; the gate
# calls write the verdict file they are given). No engine, no data set, no design table is read.
# Exit 0 when every check below holds, 1 otherwise. One R process at a time (the split-guard checks).
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"           # the study folder (read only: R/, scripts/, isolation/ are linked, hpc/ is copied)
fx="${1:-${TMPDIR:-/tmp}/l2d_cpl_fake_e2e}"; rm -rf "${fx}"; mkdir -p "${fx}/hpc" "${fx}/log" "${fx}/bin" "${fx}/userhome"
fx="$(cd "${fx}" && pwd)"
ln -s "${here}/R" "${fx}/R"; ln -s "${here}/scripts" "${fx}/scripts"; ln -s "${here}/isolation" "${fx}/isolation"
fails=0; n_ok=0
ok() { if eval "$1"; then echo "PASS $2"; n_ok=$((n_ok + 1)); else echo "FAIL $2"; fails=$((fails + 1)); fi; }
for s in l2d_cpl_build_Ver3 l2d_cpl_build_job_Ver3 l2d_cpl_gates_submit_Ver3 l2d_cpl_gates_job_Ver3; do cp "${here}/hpc/${s}.sh" "${fx}/hpc/${s}.sh"; done   # L2D_C.6afix
# ---- the fake environment
cat > "${fx}/hpc/env.sh" <<'EOF'
KN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; KN_OUT="${KN_DIR}/results"; KN_EXCLUDE=none
kn_load_hpc() { :; }; kn_verify_sif() { :; }
kn_rscript() {
  echo "kn_rscript $*" >> "${KN_DIR}/rscript_calls.txt"
  case "$1" in
    R/kn_split_guard_check.R) (cd "${KN_DIR}" && Rscript --vanilla "$@") ;;
    R/kn_l2d_cpl_build_Ver2.R)   # what a build leaves: the code folder with its tables, the library folder with sources.tsv; with --measure the package folder and its BUILD.tsv   # L2D_C.6afix
      shift   # L2D_C.6afix
      if [[ "${1:-}" == --measure ]]; then mkdir -p "${KN_DIR}/$2/cplmeasure"; echo "fake BUILD" > "${KN_DIR}/$2/BUILD.tsv"; return 0; fi   # L2D_C.6afix
      [[ "${1:-}" == --reference ]] && shift   # L2D_C.6afix
      mkdir -p "${KN_DIR}/$1" "${KN_DIR}/$2/rvsim"; for f in BUILD.tsv SOURCES_ORIGINAL.tsv SOURCES_PATCHED.tsv; do echo "fake ${f}" > "${KN_DIR}/$1/${f}"; done
      echo "fake sources" > "${KN_DIR}/$2/rvsim/sources.tsv" ;;
    R/kn_l2d_cpl_gate_old_Ver2.R|R/kn_l2d_cpl_gate_law.R)
      [[ "${FAKE_FAIL_R:-}" == "$*" ]] && exit 1
      prev=""; for a in "$@"; do [[ "${prev}" == --verdict ]] && { mkdir -p "$(dirname "${a}")"; echo PASS > "${a}"; }; prev="${a}"; done
      prev=""; for a in "$@"; do [[ "${prev}" == --out ]] && mkdir -p "${a}"; prev="${a}"; done ;;
    *) : ;;
  esac
}
EOF
cat > "${fx}/bin/sbatch" <<'EOF'
#!/usr/bin/env bash
# fake sbatch: records the call, prints a job id, runs the job script now (a single job)
fxd="$(cd "$(dirname "$0")/.." && pwd)"; n=$(( $(cat "${fxd}/jobid.txt" 2>/dev/null || echo 1000) + 1 )); echo "${n}" > "${fxd}/jobid.txt"
echo "sbatch $*" >> "${fxd}/sbatch_calls.txt"
script=""; name=""
for a in "$@"; do case "$a" in --job-name=*) name="${a#--job-name=}" ;; --*) ;; *) [[ -z "$script" ]] && script="$a" ;; esac; done
if [[ "$script" == */submit_hourly_add_hours.sh ]]; then [[ -n "${FAKE_MONITOR_FAIL:-}" ]] && exit 1; echo "${n}"; exit 0; fi
( cd "${fxd}"; export SLURM_SUBMIT_DIR="${fxd}" SLURM_JOB_ID="${n}"
  "${BASH_BIN}" "${script}" > "${fxd}/job_${n}_${name}.out" 2> "${fxd}/job_${n}_${name}.err"; echo "$?" > "${fxd}/job_${n}_${name}.exit" )
echo "${n}"
EOF
chmod +x "${fx}/bin/sbatch"; ln -s "${BASH}" "${fx}/bin/bash"
printf '#!/usr/bin/env bash\n:\n' > "${fx}/userhome/submit_hourly_add_hours.sh"
export PATH="${fx}/bin:${PATH}" HOME="${fx}/userhome" BASH_BIN="${BASH}"
unset KN_SUPERSEDE
cd "${fx}"
mon="${fx}/userhome/submit_hourly_add_hours.sh"
reset() { rm -f sbatch_calls.txt rscript_calls.txt; }

echo "== A. hpc/l2d_cpl_build_Ver3.sh"   # L2D_C.6afix
reset
out="$("${BASH}" hpc/l2d_cpl_build_Ver3.sh 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 1 && "${out}" == *"--estimate TEXT is required"* && ! -s sbatch_calls.txt ]]' "A1 a real submission without --estimate is refused before any sbatch (exit ${st})"
ok '[[ ! -e log/L2D_hpc_estimates.md ]]' "A2 and writes no estimate line"
out="$("${BASH}" hpc/l2d_cpl_build_Ver3.sh --supersede --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && ! -s sbatch_calls.txt ]]' "A3 --supersede is refused"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_build_Ver3.sh --force --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && ! -s sbatch_calls.txt ]]' "A4 --force is refused"   # L2D_C.6afix
out="$(KN_SUPERSEDE=1 "${BASH}" hpc/l2d_cpl_build_Ver3.sh --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"KN_SUPERSEDE"* && ! -s sbatch_calls.txt ]]' "A5 KN_SUPERSEDE in the environment is refused"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_build_Ver3.sh --mem 5G --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"not a tier"* ]]' "A6 a memory that is not a tier is refused"   # L2D_C.6afix
out="$("${BASH}" hpc/l2d_cpl_build_Ver3.sh --time 12:00:01 --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"above 12:00:00"* ]]' "A7 a time limit above 12 h is refused"   # L2D_C.6afix
mkdir lib_l2d_cpl_code
out="$("${BASH}" hpc/l2d_cpl_build_Ver3.sh --estimate x 2>&1)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"partial folder of a failed or killed build"* && "${out}" == *"patched partial"* && ! -s sbatch_calls.txt ]]' "A8 a partial library folder (no BUILD.tsv) is never overwritten and is named: refused before sbatch (finding 1)"   # L2D_C.6afix
rmdir lib_l2d_cpl_code
out="$("${BASH}" hpc/l2d_cpl_build_Ver3.sh --dry-run 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 0 && ! -s sbatch_calls.txt && "${out}" == *"dry run"* && ! -e log/L2D_hpc_estimates.md ]]' "A9 a dry run submits nothing and writes no estimate line (exit ${st})"
ok 'grep -q "kn_static_check: clean" log/L2d_cpl/submissions/*__build.txt && grep -q "scanned 2 R file" log/L2d_cpl/submissions/*__build.txt && ! grep -q "^exit [1-9]" log/L2d_cpl/submissions/*__build.txt' "A10 the submission log holds the clean static check and the split-guard check of two R files"
reset
out="$("${BASH}" hpc/l2d_cpl_build_Ver3.sh --estimate "fake: 2 builds, 0.2 CPU-h" 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 0 ]]' "A11 the submitter runs (exit ${st})"
job_line="$(grep -- '--job-name=kn2_l2d_cpl_build' sbatch_calls.txt)"
ok '[[ "${job_line}" == "sbatch --parsable --qos=xxlarge --time=01:00:00 --mem=8G --cpus-per-task=1 --exclude=none --job-name=kn2_l2d_cpl_build --output="*"/log/L2d_cpl/slurm/kn2_l2d_cpl_build_%j.out --error="*"/log/L2d_cpl/slurm/kn2_l2d_cpl_build_%j.err --export=ALL "*"/hpc/l2d_cpl_build_job_Ver3.sh" ]]' "A12 sbatch: qos xxlarge, job name kn2_l2d_cpl_build, one cpu, the tier, --export=ALL, the job script"   # L2D_C.6afix
jid="$(cat jobid.txt)"; first=$(( jid - 1 ))
ok '[[ "$(grep -c "^sbatch" sbatch_calls.txt)" == 2 && "$(sed -n 2p sbatch_calls.txt)" == "sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${mon} ${first} 3" ]]' "A13 the add-hours monitor exactly as COMMON gives it, for the job just submitted"
ok 'grep -q "kn2_l2d_cpl_build: 1 task(s), memory 8G, wall time limit 01:00:00, CPU hours at most 1 (tasks x time limit); fake: 2 builds, 0.2 CPU-h" log/L2D_hpc_estimates.md' "A14 the estimate line was appended to log/L2D_hpc_estimates.md before sbatch"
ok 'grep -q "kn_rscript R/kn_l2d_cpl_build_Ver2.R --reference lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim" rscript_calls.txt && grep -q "kn_rscript R/kn_l2d_cpl_build_Ver2.R lib_l2d_cpl_code lib_l2d_cpl_rvsim" rscript_calls.txt && grep -q "kn_rscript R/kn_l2d_cpl_build_Ver2.R --measure lib_l2d_cpl_measure" rscript_calls.txt && [[ "$(grep -c "^kn_rscript R/kn_l2d_cpl_build_Ver2.R" rscript_calls.txt)" == 3 ]]' "A15 the job ran the reference build, the patched build and the measure build through kn_rscript from KN_DIR, with relative folder names"   # L2D_C.6afix
ok '[[ "$(cat job_*_kn2_l2d_cpl_build.exit)" == 0 && -s log/L2d_cpl/build_done_${first}.txt ]]' "A16 the job exited 0 and wrote its done record"
ok 'grep -q "^[0-9]*	.*	job	build" log/L2d_cpl/jobs.tsv && grep -q "monitor	of ${first}" log/L2d_cpl/jobs.tsv' "A17 jobs.tsv holds the job and its monitor"
reset
out="$("${BASH}" hpc/l2d_cpl_build_Ver3.sh --estimate x 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 1 && "${out}" == *"every build of stage C exists already"* && ! -s sbatch_calls.txt ]]' "A18 a second build over the built folders is refused (exit ${st})"   # L2D_C.6afix
out="$(KN_SUPERSEDE=1 SLURM_SUBMIT_DIR="${fx}" "${BASH}" hpc/l2d_cpl_build_job_Ver3.sh 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 1 && "${out}" == *"KN_SUPERSEDE"* ]]' "A19 the job script itself refuses KN_SUPERSEDE"
rm -rf lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim lib_l2d_cpl_measure; reset   # L2D_C.6afix
out="$(FAKE_MONITOR_FAIL=1 "${BASH}" hpc/l2d_cpl_build_Ver3.sh --estimate x 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 3 && "${out}" == *"WARNING: the add-hours monitor"* && "${out}" == *"--qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE"* ]]' "A20 a monitor that fails to start: exit 3 and the exact command to run by hand (exit ${st})"
rm -rf lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim lib_l2d_cpl_measure; reset   # L2D_C.6afix
mv userhome/submit_hourly_add_hours.sh userhome/hidden.sh
out="$("${BASH}" hpc/l2d_cpl_build_Ver3.sh --estimate x 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 1 && "${out}" == *"add-hours monitor"*"missing"* && ! -s sbatch_calls.txt ]]' "A21 without the monitor script nothing is submitted (exit ${st})"
mv userhome/hidden.sh userhome/submit_hourly_add_hours.sh
# A22 to A24 (finding 1): a partial folder is named and refused by the job too; a complete build is kept and not rebuilt (a rerun builds only what is missing)   # L2D_C.6afix
rm -rf lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim lib_l2d_cpl_measure; reset   # L2D_C.6afix
mkdir lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim; out="$(SLURM_SUBMIT_DIR="${fx}" "${BASH}" hpc/l2d_cpl_build_job_Ver3.sh 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 1 && "${out}" == *"partial folder"* && "${out}" == *"reference partial"* && ! -s rscript_calls.txt ]]' "A22 the job refuses a partial folder before it builds anything, and says which build it is (exit ${st})"   # L2D_C.6afix
rm -rf lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim; reset   # L2D_C.6afix
mkdir -p lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim/rvsim lib_l2d_cpl_code lib_l2d_cpl_rvsim/rvsim; for d in lib_l2d_cpl_ref_code lib_l2d_cpl_code; do for f in BUILD.tsv SOURCES_ORIGINAL.tsv SOURCES_PATCHED.tsv; do echo fake > ${d}/${f}; done; done; for d in lib_l2d_cpl_ref_rvsim lib_l2d_cpl_rvsim; do echo fake > ${d}/rvsim/sources.tsv; done   # L2D_C.6afix
out="$(SLURM_SUBMIT_DIR="${fx}" "${BASH}" hpc/l2d_cpl_build_job_Ver3.sh 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 0 && "$(grep -c "^kn_rscript R/kn_l2d_cpl_build_Ver2.R" rscript_calls.txt)" == 1 && "$(grep "^kn_rscript R/kn_l2d_cpl_build_Ver2.R" rscript_calls.txt)" == "kn_rscript R/kn_l2d_cpl_build_Ver2.R --measure lib_l2d_cpl_measure" && -f lib_l2d_cpl_ref_code/BUILD.tsv && "$(cat lib_l2d_cpl_code/BUILD.tsv)" == fake ]]' "A23 complete builds are kept and not rebuilt: a rerun runs only the measure build (exit ${st})"   # L2D_C.6afix
rm -rf lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim lib_l2d_cpl_measure; reset   # L2D_C.6afix
mkdir -p lib_l2d_cpl_measure; out="$("${BASH}" hpc/l2d_cpl_build_Ver3.sh --dry-run 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 1 && "${out}" == *"measure partial"* ]]' "A24 a measure folder without BUILD.tsv is a partial build and is refused by the submitter too (exit ${st})"   # L2D_C.6afix
rm -rf lib_l2d_cpl_measure; reset   # L2D_C.6afix

echo "== B. hpc/l2d_cpl_gates_submit_Ver3.sh and its job"   # L2D_C.6afix
mkdir -p results_hpc/l2d/l2d_cpl_20261221; printf 'check\ttask_id\tcondition_id\tlandscape_id\tsplit\tfile\n' > results_hpc/l2d/l2d_cpl_20261221/tasks_gate.tsv
tsk="results_hpc/l2d/l2d_cpl_20261221/tasks_gate.tsv"; reset
gs() { "${BASH}" hpc/l2d_cpl_gates_submit_Ver3.sh "$@" 2>&1; }   # L2D_C.6afix
out="$(gs --label l2d_cpl_20261221 --tasks "${tsk}" --estimate x)"; st=$?
ok '[[ ${st} -eq 1 && "${out}" == *"is missing: run hpc/l2d_cpl_build_Ver3.sh first"* && ! -s sbatch_calls.txt ]]' "B1 without the built libraries: refused before any sbatch (exit ${st})"   # L2D_C.6afix
"${BASH}" hpc/l2d_cpl_build_Ver3.sh --estimate "fake build" > /dev/null 2>&1; reset   # L2D_C.6afix
out="$(gs --label l2d_s6_20261221 --tasks "${tsk}" --estimate x)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"l2d_cpl_<date>"* ]]' "B2 a label that is not l2d_cpl_<date> is refused"
out="$(gs --label l2d_cpl_20261221 --tasks /abs/tasks.tsv --estimate x)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"relative path"* ]]' "B3 an absolute path is refused"
out="$(gs --label l2d_cpl_20261221 --tasks results_hpc/../x.tsv --estimate x)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"relative path"* ]]' "B4 a path with .. is refused"
out="$(gs --label l2d_cpl_20261221 --tasks results_hpc/none.tsv --estimate x)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"is not a file"* ]]' "B5 a task table that is not a file is refused"
out="$(gs --label l2d_cpl_20261221 --estimate x)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"--tasks is required"* ]]' "B6 without --tasks: refused"
out="$(gs --label l2d_cpl_20261221 --tasks "${tsk}" --supersede --estimate x)"; st=$?; ok '[[ ${st} -eq 1 && ! -s sbatch_calls.txt ]]' "B7 --supersede is refused"
out="$(gs --label l2d_cpl_20261221 --tasks "${tsk}")"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"--estimate TEXT is required"* && ! -s sbatch_calls.txt ]]' "B8 a real submission without --estimate is refused (exit ${st})"
out="$(gs --label l2d_cpl_20261221 --tasks "${tsk}" --dry-run)"; st=$?
ok '[[ ${st} -eq 0 && ! -s sbatch_calls.txt && "${out}" == *"dry run"* ]] && grep -q "kn_static_check: clean" log/L2d_cpl/submissions/*__gates.txt && grep -q "scanned 3 R file" log/L2d_cpl/submissions/*__gates.txt' "B9 a dry run submits nothing; the static check is clean and scanned the three R files (exit ${st})"
reset; : > log/L2D_hpc_estimates.md
out="$(gs --label l2d_cpl_20261221 --tasks "${tsk}" --landscapes "${tsk}" --estimate "fake: gates")"; st=$?
ok '[[ ${st} -eq 0 ]]' "B10 the submitter runs (exit ${st})"
ok 'grep -q "^sbatch --parsable --qos=xxlarge --time=01:00:00 --mem=8G --cpus-per-task=1 --exclude=none --job-name=kn2_l2d_cpl_gates " sbatch_calls.txt && grep -q -- "--export=ALL .*hpc/l2d_cpl_gates_job_Ver3.sh$" sbatch_calls.txt' "B11 sbatch: qos xxlarge, job name kn2_l2d_cpl_gates, --export=ALL"   # L2D_C.6afix
ok '[[ "$(sed -n 2p sbatch_calls.txt)" == "sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${mon} $(( $(cat jobid.txt) - 1 )) 3" ]]' "B12 the add-hours monitor exactly as COMMON gives it"
ok 'grep -q "kn2_l2d_cpl_gates: 1 task(s), memory 8G, wall time limit 01:00:00, CPU hours at most 1 (tasks x time limit); fake: gates" log/L2D_hpc_estimates.md' "B13 the estimate line was written"
g="R/kn_l2d_cpl_gate_old_Ver2.R"
ok 'grep -q "kn_rscript ${g} --mode values --side old --home lib_l2d_cpl_ref_code --lib lib_l2d_cpl_ref_rvsim --tasks ${tsk} --out results_hpc/l2d/l2d_cpl_20261221/c7gates/old_path" rscript_calls.txt && grep -q "kn_rscript ${g} --mode values --side new --home lib_l2d_cpl_code --lib lib_l2d_cpl_rvsim --tasks ${tsk} --out" rscript_calls.txt' "B14 the job ran the two value modes with the reference and the patched library"
ok 'grep -q "kn_rscript ${g} --mode population --home lib_l2d_cpl_code --lib lib_l2d_cpl_rvsim --tasks ${tsk}" rscript_calls.txt && grep -q "kn_rscript ${g} --mode compare --out results_hpc/l2d/l2d_cpl_20261221/c7gates/old_path --verdict log/L2d_cpl/gate_old_path_l2d_cpl_20261221.txt" rscript_calls.txt' "B15 then the population mode with the patched library and the comparison"
ok 'grep -q "kn_rscript ${g} --mode population --home lib_l2d_cpl_ref_code --lib lib_l2d_cpl_ref_rvsim --tasks ${tsk} --out results_hpc/l2d/l2d_cpl_20261221/c7gates/old_path_ref" rscript_calls.txt' "B15b and the diagnostic re-run of the populations with the reference library (no verdict of its own)"
ok 'grep -q "kn_rscript R/kn_l2d_cpl_gate_law.R --out results_hpc/l2d/l2d_cpl_20261221/c7gates/law --verdict log/L2d_cpl/gate_law_l2d_cpl_20261221.txt --landscapes ${tsk}" rscript_calls.txt' "B16 and the law gate, with the landscape table when it is given"
ok '[[ "$(cat job_*_kn2_l2d_cpl_gates.exit)" == 0 && "$(head -1 log/L2d_cpl/gate_old_path_l2d_cpl_20261221.txt)" == PASS ]]' "B17 the job exited 0 and both verdict files exist"
reset
out="$(gs --label l2d_cpl_20261221 --tasks "${tsk}" --estimate x)"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"never overwritten"* && ! -s sbatch_calls.txt ]]' "B18 the same label again is refused (exit ${st})"
reset; rm -rf results_hpc/l2d/l2d_cpl_20261221/c7gates log/L2d_cpl/gate_*; rm -f job_*gates*
out="$(FAKE_FAIL_R="${g} --mode compare --out results_hpc/l2d/l2d_cpl_20261222/c7gates/old_path --verdict log/L2d_cpl/gate_old_path_l2d_cpl_20261222.txt" gs --label l2d_cpl_20261222 --tasks "${tsk}" --estimate x)"; st=$?
ok '[[ ${st} -eq 0 && "$(cat job_*_kn2_l2d_cpl_gates.exit)" == 1 ]]' "B19 a failing R call makes the job exit 1 (the submitter still returns 0: the job ran)"
out="$(KN_SUPERSEDE=1 SLURM_SUBMIT_DIR="${fx}" KN_CPL_LABEL=l2d_cpl_20261230 KN_CPL_TASKS="${tsk}" "${BASH}" hpc/l2d_cpl_gates_job_Ver3.sh 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 1 && "${out}" == *"KN_SUPERSEDE"* ]]' "B20 the job script itself refuses KN_SUPERSEDE"
out="$(SLURM_SUBMIT_DIR="${fx}" KN_CPL_LABEL=l2d_cpl_20261230 KN_CPL_TASKS="/abs/x.tsv" "${BASH}" hpc/l2d_cpl_gates_job_Ver3.sh 2>&1)"; st=$?   # L2D_C.6afix
ok '[[ ${st} -eq 1 && "${out}" == *"relative path"* ]]' "B21 the job script refuses an absolute task table"
echo "== C. the four scripts side by side with hpc/l2d_s6_job_submit_Ver3.sh and hpc/l2d_s6_job_Ver3.sh (the same line, same text)"
for pat in 'source /etc/profile >/dev/null 2>&1 || true' 'set -euo pipefail' 'kn_load_hpc; kn_verify_sif' '--qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3' '--qos=xxlarge' '--export=ALL' 'KN_SUPERSEDE' 'scripts/kn_static_check.sh' 'echo "${line}" >> log/L2D_hpc_estimates.md'; do
  ok 'grep -qF -- "${pat}" "${here}/hpc/l2d_s6_job_submit_Ver3.sh" && grep -qF -- "${pat}" hpc/l2d_cpl_build_Ver3.sh && grep -qF -- "${pat}" hpc/l2d_cpl_gates_submit_Ver3.sh' "C line of s6 present in both submitters: ${pat:0:60}"   # L2D_C.6afix
done
for pat in 'source /etc/profile >/dev/null 2>&1 || true' 'set -euo pipefail' 'source "${kn_hpc}/hpc/env.sh" || exit 1' 'kn_load_hpc; kn_verify_sif' 'cd "${KN_DIR}"'; do
  ok 'grep -qF -- "${pat}" "${here}/hpc/l2d_s6_job_Ver3.sh" && grep -qF -- "${pat}" hpc/l2d_cpl_build_job_Ver3.sh && grep -qF -- "${pat}" hpc/l2d_cpl_gates_job_Ver3.sh' "C line of the s6 job script present in both job scripts: ${pat:0:60}"   # L2D_C.6afix
done
echo
echo "${n_ok} passed, ${fails} failed (fixture ${fx})"
exit $(( fails > 0 ))
