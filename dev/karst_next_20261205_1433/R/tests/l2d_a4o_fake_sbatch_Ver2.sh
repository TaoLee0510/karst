#!/opt/homebrew/bin/bash
# L2D-A4o fix1: Ver2 of l2d_a4o_fake_sbatch.sh (sha256 5467645b73536306683afab28a8f08a497ffe73c834399ad53b8dbb31d6833dc), step L2D_A4_1.2a_fix; changes against it are marked `L2D-A4o fix1`.
# l2d_a4o_fake_sbatch_Ver2.sh -- the shell scripts hpc/l2d_a4o_*.sh (line L2d, amendment 4, step 1.2 part a) run end to end against a FAKE sbatch, sacct, squeue and scontrol, on the Mac, in a fixture folder.   # L2D-A4o fix1
# A new test in the style of R/tests/l2d_s6_fc_fake_sbatch_Ver6.sh.
#   bash R/tests/l2d_a4o_fake_sbatch_Ver2.sh [FIXTURE_DIR]        (default: <tmp>/l2d_a4o_fake_e2e; nothing is written into the study)   # L2D-A4o fix1
# What is real: the hpc/l2d_a4o_*.sh scripts, the sbatch wrapper hpc/qos_xlarge_v2/sbatch, scripts/kn_static_check.sh, R/kn_split_guard_check.R.
# What is faked: sbatch (records its arguments and runs the job script at once with the --export variables), sacct, squeue, scontrol, the add-hours monitor (an empty script), hpc/env.sh (kn_rscript runs only the
#   real split-guard check; the code hash, the task list and the array pieces are fixed text; every other R call is recorded and not run). No engine, no data set, no table of the study is read. The build
#   constant is replaced, in the fixture's copy of hpc/l2d_a4o_gate_Ver2.sh only, by the hash of a made-up library folder.   # L2D-A4o fix1
# Exit 0 when every check below holds, 1 otherwise.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"           # the study folder (read only: R/, scripts/, isolation/ are linked, hpc/ is copied)
fx="${1:-${TMPDIR:-/tmp}/l2d_a4o_fake_e2e}"; rm -rf "${fx}"; mkdir -p "${fx}/hpc/qos_xlarge_v2" "${fx}/log" "${fx}/bin" "${fx}/userhome"
fx="$(cd "${fx}" && pwd -P)"
ln -s "${here}/R" "${fx}/R"; ln -s "${here}/scripts" "${fx}/scripts"; ln -s "${here}/isolation" "${fx}/isolation"
fails=0; n_ok=0
ok() { if eval "$1"; then echo "PASS $2"; n_ok=$((n_ok + 1)); else echo "FAIL $2"; fails=$((fails + 1)); fi; }
sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
sha1() { sha "$1" | awk '{ print $1 }'; }
# ---- made-up libraries and the constant
lib="${fx}/lib_l2d_form3/karst"; mkdir -p "${lib}/R" "${lib}/libs"; echo "Package: karst" > "${lib}/DESCRIPTION"; echo rdb > "${lib}/R/karst.rdb"; echo rdx > "${lib}/R/karst.rdx"; echo so > "${lib}/libs/karst.so"
B="$(cd "${lib}" && sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | sha | awk '{ print $1 }')"
for d in lib_alfak_dev_f93b2d2 lib_alfak_main_4ad82b0; do mkdir -p "${fx}/${d}/alfakR/R"; echo "Package: alfakR" > "${fx}/${d}/alfakR/DESCRIPTION"; echo "${d}" > "${fx}/${d}/alfakR/R/alfakR.rdb"; done
for s in "${here}"/hpc/l2d_a4o_*.sh; do cp "${s}" "${fx}/hpc/"; done
sed -e "s|^l2d_a4o_build_const=.*|l2d_a4o_build_const=\"${B}\"|" "${here}/hpc/l2d_a4o_gate_Ver2.sh" > "${fx}/hpc/l2d_a4o_gate_Ver2.sh"   # L2D-A4o fix1
cp "${here}/hpc/qos_xlarge_v2/sbatch" "${fx}/hpc/qos_xlarge_v2/sbatch"; chmod 755 "${fx}/hpc/qos_xlarge_v2/sbatch"; cp "${here}/hpc/study_path.sh" "${fx}/hpc/study_path.sh"
# ---- the fake environment
hex() { printf "%064d" "$1"; }
cat > "${fx}/hpc/env.sh" <<'EOF'
KN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"; KN_OUT="${KN_DIR}/results"; KN_EXCLUDE=none
kn_load_hpc() { :; }; kn_verify_sif() { :; }
kn_rscript() {
  echo "kn_rscript $* | LIBS=${APPTAINERENV_R_LIBS:-} METHOD=${APPTAINERENV_KN_RUN2_METHOD:-} PLUGINS=${APPTAINERENV_KN_RUN2_PLUGINS:-} OUT=${APPTAINERENV_KN_RUN2_OUT:-} FC=${APPTAINERENV_KN_L2D_A4O_FC:-}" >> "${KN_DIR}/rscript_calls.txt"
  local h; h="$(printf '%064d' 7)"
  case "$1" in
    R/kn_run2_code_hash.R) printf '%s\nrunner %s\nmethod %s\nlibrary %s\ncode_file R/kn_e2_lib.R\n' "${h}" "${h}" "${h}" "${FAKE_LIBHASH:-${h}}" ;;
    R/kn_l2d_a4o_fc_task.R) if [[ "${2:-}" == --code-hash ]]; then printf '%s\nrunner %s\nmethod %s\nlibrary %s\ncode_file R/kn_l2d_a4o_fc_lib.R\n' "${h}" "${h}" "${h}" "${h}"; fi ;;
    R/kn_e4_task_list.R) printf 'n_rows 3\nall 1-3\n' ;;
    R/kn_run2_arrays.R) printf '0\t%s\t%s\n' "$2" "$(local IFS=,; for p in $2; do if [[ "$p" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "$p"; fi; done | wc -l | tr -d ' ')" ;;
    R/kn_split_guard_check.R) (cd "${KN_DIR}" && R_LIBS= Rscript --vanilla "$@") ;;
    *) : ;;
  esac
}
EOF
cat > "${fx}/bin/sbatch" <<'EOF'
#!/usr/bin/env bash
# fake sbatch: records the call, prints a job id, runs the job script now with the --export variables (a prep job, array task 1, a single job)
fxd="$(cd "$(dirname "$0")/.." && pwd -P)"; n=$(( $(cat "${fxd}/jobid.txt" 2>/dev/null || echo 1000) + 1 )); echo "${n}" > "${fxd}/jobid.txt"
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
printf '#!/usr/bin/env bash\n:\n' > "${fx}/bin/squeue"
printf '#!/usr/bin/env bash\ncase "$*" in *--format=ExitCode*) echo "0:0" ;; *) echo "1001_1|COMPLETED|16G|0:0" ;; esac\n' > "${fx}/bin/sacct"
printf '#!/usr/bin/env bash\necho "JobId=1 Command=$(cat "$(dirname "$0")/../current_cmd.txt")"\n' > "${fx}/bin/scontrol"
printf '#!/usr/bin/env bash\nshasum -a 256 "$@"\n' > "${fx}/bin/sha256sum"; chmod +x "${fx}/bin/"*
printf '#!/usr/bin/env bash\n:\n' > "${fx}/userhome/submit_hourly_add_hours.sh"
export PATH="${fx}/bin:${PATH}" HOME="${fx}/userhome" BASH_BIN="${BASH}"
unset KN_SUPERSEDE KN_L2D_A4O_GATE_ONLY SLURM_JOB_ID SLURM_SUBMIT_DIR
# BSD date has no --iso-8601, and /etc/profile (sourced by the scripts) puts /bin before this fixture's bin on the PATH: a date function exported to the child shells stands in
date() { local a; for a in "$@"; do if [[ "$a" == --iso-8601=seconds ]]; then command date "+%Y-%m-%dT%H:%M:%S%z"; return 0; fi; done; command date "$@"; }; export -f date
cd "${fx}"
lab=l2d_a4own_20261223; root="results_hpc/l2d/${lab}"; tabs="${root}/tables"; mkdir -p "${tabs}" results/run2/truths/truth results_local/l2d_a4_dev
pin="${fx}/lib_alfak_dev_f93b2d2"; pmain="${fx}/lib_alfak_main_4ad82b0"
mf() { local out="$1" f; shift; { printf 'role\tfile\tsha256\n'; for f in "$@"; do printf 'output\ttables/%s\t%s\n' "${f}" "$(sha1 "${tabs}/${f}")"; done; printf 'provisional\tno\tNA\n'; } > "${tabs}/${out}"; }
for t in first rest alfak_dev alfak_main; do printf 'task\trow_id\n1\tx\n2\ty\n3\tz\n' > "${tabs}/tasks_l2d_a4o_${t}.tsv"; done
mf run2_tables_manifest.tsv tasks_l2d_a4o_first.tsv tasks_l2d_a4o_rest.tsv; mf run2_alfak_manifest.tsv tasks_l2d_a4o_alfak_dev.tsv tasks_l2d_a4o_alfak_main.tsv
# the code list of the fixture: its own copies of the shell scripts
list=results_local/l2d_a4_dev/code_set_a4o_run_v2.txt   # L2D-A4o fix1
for f in hpc/l2d_a4o_*.sh hpc/qos_xlarge_v2/sbatch; do printf '%s  %s\n' "$(sha1 "${f}")" "${f}"; done > "${list}"
gate() { case "$1" in code) printf 'PASS\nbuild_sha256=%s\nlabel=%s\ncode_list_sha256=%s\n' "${B}" "${lab}" "$(sha1 "${list}")" > log/gate_l2d_a4_own_code.txt ;; fits) printf 'PASS\nbuild_sha256=%s\nlabel=%s\n' "${B}" "${lab}" > log/gate_l2d_a4_own_fits.txt ;; fc) printf 'PASS\nbuild_sha256=%s\nlabel=%s\n' "${B}" "${lab}" > log/gate_l2d_a4_own_fc.txt ;; esac; }
run() { local s="$1"; shift; out="$("${BASH}" "hpc/${s}" "$@" 2>&1)"; st=$?; }
calls() { rm -f sbatch_calls.txt rscript_calls.txt; }
refused() { ok '[[ ${st} -ne 0 && "${out}" == *"'"$1"'"* && ! -s sbatch_calls.txt ]]' "$2 (exit ${st})"; }

echo "== A. the gates (no submission)"
export KN_L2D_A4O_GATE_ONLY=1
run l2d_a4o_submit_Ver2.sh "${tabs}/tasks_l2d_a4o_first.tsv" --label "${lab}"; ok '[[ ${st} -eq 1 && "${out}" == *"gate_l2d_a4_own_code.txt is missing"* ]]' "A1 no code gate file: refused"   # L2D-A4o fix1
gate code
run l2d_a4o_submit_Ver2.sh "${tabs}/tasks_l2d_a4o_first.tsv" --label "${lab}"; ok '[[ ${st} -eq 0 ]]' "A2 with the code gate the first table's gate holds"   # L2D-A4o fix1
run l2d_a4o_submit_Ver2.sh "${tabs}/tasks_l2d_a4o_rest.tsv" --label "${lab}"; ok '[[ ${st} -eq 1 && "${out}" == *"gate_l2d_a4_own_fits.txt is missing"* ]]' "A3 the second fit array needs the carry-over gate"   # L2D-A4o fix1
run l2d_a4o_fc_submit_Ver2.sh forecast "${tabs}/tasks_l2d_a4o_fc_first.tsv" --fc-label "${lab}"; ok '[[ ${st} -eq 1 && "${out}" == *"gate_l2d_a4_own_fits.txt"* ]]' "A4 any forecast needs the carry-over gate"   # L2D-A4o fix1
gate fits
run l2d_a4o_fc_submit_Ver2.sh forecast "${tabs}/tasks_l2d_a4o_fc_first.tsv" --fc-label "${lab}"; ok '[[ ${st} -eq 0 ]]' "A5 with it the first forecast array's gate holds"   # L2D-A4o fix1
run l2d_a4o_fc_submit_Ver2.sh forecast "${tabs}/tasks_l2d_a4o_fc_rest.tsv" --fc-label "${lab}"; ok '[[ ${st} -eq 1 && "${out}" == *"gate_l2d_a4_own_fc.txt is missing"* ]]' "A6 the second forecast array needs the probe-and-comparison gate"   # L2D-A4o fix1
run l2d_a4o_job_submit_Ver2.sh --label l2d_a4own_20261224; ok '[[ ${st} -eq 1 && "${out}" == *"label="* ]]' "A7 a gate written for another label does not hold"   # L2D-A4o fix1
run l2d_a4o_job_submit_Ver2.sh --label l2d_s6_20261220; ok '[[ ${st} -eq 1 && "${out}" == *"is not l2d_a4own_"* ]]' "A8 a label of another stage is refused"   # L2D-A4o fix1
cp hpc/l2d_a4o_job_Ver2.sh job.keep; echo "# changed" >> hpc/l2d_a4o_job_Ver2.sh   # L2D-A4o fix1
run l2d_a4o_job_submit_Ver2.sh --label "${lab}"; ok '[[ ${st} -eq 1 && "${out}" == *"differs from the audited sha256"* ]]' "A9 a file of the code list that changed after the audit: refused"   # L2D-A4o fix1
cp job.keep hpc/l2d_a4o_job_Ver2.sh   # L2D-A4o fix1
sed -e '2s/.*/build_sha256=0000/' log/gate_l2d_a4_own_code.txt > g.tmp && cp log/gate_l2d_a4_own_code.txt g.keep && cp g.tmp log/gate_l2d_a4_own_code.txt
run l2d_a4o_job_submit_Ver2.sh --label "${lab}"; ok '[[ ${st} -eq 1 && "${out}" == *"does not name build"* ]]' "A10 a gate for another build: refused"   # L2D-A4o fix1
cp g.keep log/gate_l2d_a4_own_code.txt
export SLURM_JOB_ID=5; run l2d_a4o_job_submit_Ver2.sh --label "${lab}"; ok '[[ ${st} -eq 1 && "${out}" == *"set under Slurm"* ]]' "A11 the gate-only switch is refused under Slurm"   # L2D-A4o fix1
unset SLURM_JOB_ID KN_L2D_A4O_GATE_ONLY
rm -f log/gate_l2d_a4_own_fits.txt

echo "== B. hpc/l2d_a4o_submit_Ver2.sh (fit arrays)"   # L2D-A4o fix1
S() { run l2d_a4o_submit_Ver2.sh "$@"; }   # L2D-A4o fix1
first="${tabs}/tasks_l2d_a4o_first.tsv"; base=(--label "${lab}" --nodes results/run2/truths/truth --array 1-3 --mem 16G)
calls; S "${first}" "${base[@]}" --estimate fake; refused "protocol_sha256_fits.txt is missing" "B1 no protocol file: refused"
calls; S protocol --label "${lab}"; refused "--lib must name its library" "B2 protocol with alfak tables but no --lib: refused"
calls; S protocol --label "${lab}" --lib "${pin}" --lib "${pmain}"; ok '[[ ${st} -eq 0 && -s ${root}/protocol_sha256_fits.txt ]]' "B3 the protocol file of the fits is written"
ok '[[ $(grep -c . ${root}/protocol_sha256_fits.txt) -ge 40 ]] && for f in R/kn_run2_task.R R/kn_l2d_a4o_plugins_Ver2.R R/kn_l2d_a4o_checks_Ver2.R R/kn_l2d_form3.patch R/kn_e2_forecast.R hpc/l2d_a4o_array_task_Ver2.sh lib_l2d_form3/karst/libs/karst.so ${tabs}/tasks_l2d_a4o_rest.tsv ${tabs}/tasks_l2d_a4o_alfak_main.tsv "${pin}/alfakR/R/alfakR.rdb"; do grep -qF -- "  ${f}" ${root}/protocol_sha256_fits.txt || exit 1; done' "B4 it names the sourced files, the scripts, the libraries and the tables"   # L2D-A4o fix1
S protocol --label "${lab}" --lib "${pin}" --lib "${pmain}"; ok '[[ ${st} -eq 1 && "${out}" == *"never overwritten"* ]]' "B5 a protocol file is never overwritten"
calls; S "${first}" "${base[@]}"; refused "--estimate TEXT is required" "B6 no estimate: refused"
calls; S "${first}" "${base[@]}" --estimate fake --time 05:00:00; refused "above 04:00:00" "B7 more than 4 hours: refused"
calls; S "${first}" "${base[@]}" --estimate fake --supersede; refused "never overwritten" "B8 --supersede: refused"
calls; KN_SUPERSEDE=1 S "${first}" "${base[@]}" --estimate fake; refused "KN_SUPERSEDE" "B9 KN_SUPERSEDE: refused"
calls; S "${first}" --label l2d_s6_20261220 --nodes results/run2/truths/truth --array 1-3 --mem 16G --estimate fake; refused "--label must be" "B10 a stage-6 label: refused"
calls; S "${first}" --label "${lab}" --nodes results/run2/truths/truth --array 1-3%2 --mem 16G --estimate fake; refused "throttle" "B11 a throttle: refused"
calls; S "${first}" "${base[@]}" --estimate "fake: 3 fits"; ok '[[ ${st} -eq 0 ]]' "B12 the first fit array is submitted (exit ${st})"
ok '[[ $(grep -c "^sbatch" sbatch_calls.txt) -eq 2 ]] && grep -q -- "--qos=xlarge --time=04:00:00 --mem=16G" sbatch_calls.txt && grep -q -- "--array=1-3 .*--job-name=kn2_l2d_a4o_fit_first" sbatch_calls.txt' "B13 one array through the wrapper (qos xlarge, 4 h), job name kn2_l2d_a4o_fit_first"
ok 'grep -q -- "--qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=1,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE,CHECK_INTERVAL_SECONDS=900 .*/submit_hourly_add_hours.sh 100[0-9] 3" sbatch_calls.txt' "B14 its own add-hours monitor, in the form the wrapper recognises"
ok 'grep -q "kn2_l2d_a4o_fit_first: 3 tasks" log/L2D_hpc_estimates.md' "B15 the estimate line is written"
ok 'grep -q "kn_rscript R/kn_run2_task.R ${first} 1 | LIBS=${fx}/lib_l2d_form3 METHOD=karst PLUGINS=R/kn_l2d_a4o_plugins_Ver2.R OUT=${fx}/${root}" rscript_calls.txt && [[ "$(cat job_*_kn2_l2d_a4o_fit_first.exit | tail -1)" == 0 ]]' "B16 the array task runs the runner with the build's library into the label folder"   # L2D-A4o fix1
calls; S "${tabs}/tasks_l2d_a4o_rest.tsv" "${base[@]}" --estimate fake; refused "gate_l2d_a4_own_fits.txt" "B17 the second array without the carry-over gate: refused"
gate fits
calls; S "${tabs}/tasks_l2d_a4o_rest.tsv" "${base[@]}" --estimate fake; ok '[[ ${st} -eq 0 ]] && grep -q "kn2_l2d_a4o_fit_rest" sbatch_calls.txt' "B18 with the gate it is submitted"
cp "${first}" t.keep; echo "4	w" >> "${first}"
calls; S "${first}" "${base[@]}" --estimate fake; refused "is not the manifest" "B19 a changed task table: refused"
cp t.keep "${first}"
cp "${root}/protocol_sha256_fits.txt" p.keep; sed -i '' -e '1s/^[0-9a-f]\{4\}/0000/' "${root}/protocol_sha256_fits.txt"
calls; S "${first}" "${base[@]}" --estimate fake; refused "missing or changed" "B20 a file that differs from the protocol file: refused"
cp p.keep "${root}/protocol_sha256_fits.txt"
ps="$(sha1 "${root}/protocol_sha256_fits.txt")"
task() { local tb="$1" pr="$2" lb="$3"; calls; echo "${fx}/hpc/l2d_a4o_array_task_Ver2.sh" > current_cmd.txt   # L2D-A4o fix1
  out="$(KN_TABLE="${tb}" KN_L2D_LABEL="${lab}" KN_L2D_NODES="${fx}/results/run2/truths/truth" KN_L2D_LIB="${lb}" KN_PROTOCOL_SHA="${pr}" SLURM_ARRAY_TASK_ID=1 SLURM_JOB_ID=9 SLURM_SUBMIT_DIR="${fx}" "${BASH}" hpc/l2d_a4o_array_task_Ver2.sh 2>&1)"; st=$?; }   # L2D-A4o fix1
task "${first}" "$(hex 1)" "${fx}/lib_l2d_form3"; ok '[[ ${st} -eq 1 && "${out}" == *"not the protocol file of this submission"* && ! -s rscript_calls.txt ]]' "B21 a task whose protocol hash is another: refused before R"
cp "${first}" t.keep; echo "4	w" >> "${first}"
task "${first}" "${ps}" "${fx}/lib_l2d_form3"; ok '[[ ${st} -eq 1 && ! -s rscript_calls.txt ]]' "B22 a task whose table changed after the submission: refused before R"
cp t.keep "${first}"
dev="${tabs}/tasks_l2d_a4o_alfak_dev.tsv"
calls; S "${dev}" "${base[@]}" --estimate fake; refused "needs exactly one --lib" "B23 an alfak table without --lib: refused"
calls; S "${dev}" "${base[@]}" --lib "${pmain}" --estimate fake; refused "needs exactly one --lib" "B24 alfak-dev rows with the alfak-main library: refused"
calls; S "${dev}" "${base[@]}" --lib "${pin}" --estimate fake; refused "is not package E" "B25 a library whose hash is not package E's: no row runs"
calls; FAKE_LIBHASH=ed866bf49fa1c7b1788fdb64e02ef77032db19dc3ec64ffc4c856c6c931caf1b S "${dev}" "${base[@]}" --lib "${pin}" --estimate fake
ok '[[ ${st} -eq 0 ]] && grep -q "kn2_l2d_a4o_fit_alfak_dev" sbatch_calls.txt && grep -q "R/kn_run2_task.R ${dev} 1 | LIBS=${pin} METHOD=alfak-dev PLUGINS=R/kn_e2_plugins.R" rscript_calls.txt' "B26 alfak-dev with package E's library hash: submitted, the task runs package E's plug-ins"
calls; FAKE_LIBHASH=c17c6175eecfd6066cef84d4dcd4477a7bb2ec72bf0903aa82302b932ba21fc8 S "${tabs}/tasks_l2d_a4o_alfak_main.tsv" "${base[@]}" --lib "${pmain}" --estimate fake
ok '[[ ${st} -eq 0 ]] && grep -q "METHOD=alfak-main" rscript_calls.txt' "B27 alfak-main likewise, as its own array"

echo "== C. hpc/l2d_a4o_job_submit_Ver2.sh and hpc/l2d_a4o_job_Ver2.sh"   # L2D-A4o fix1
J() { run l2d_a4o_job_submit_Ver2.sh "$@"; }   # L2D-A4o fix1
jb=(--label "${lab}" --mem 16G --estimate fake)
calls; J --job tasks "${jb[@]}" -- --s1-dir a --s3-dir b --baseline c; refused "exists" "C1 the tasks job with existing tables: refused"
calls; J --job nodes "${jb[@]}" -- --s3-root a/l2d_s3_20261218 --s6-root a/l2d_s6_20261220
ok '[[ ${st} -eq 0 ]] && grep -q "kn_rscript R/kn_l2d_a4o_checks_Ver2.R nodes --s3-root a/l2d_s3_20261218 --s6-root a/l2d_s6_20261220 --l2d-root ${root} --out ${tabs} | LIBS=${fx}/lib_l2d_form3" rscript_calls.txt && grep -q "kn2_l2d_a4o_nodes" sbatch_calls.txt' "C2 the nodes job (exit ${st})"   # L2D-A4o fix1
ok '[[ $(grep -c "^sbatch" sbatch_calls.txt) -eq 2 ]]' "C3 job and monitor"
calls; J --job carryover "${jb[@]}" -- --s3-root a --s6-root b --node-kinds k.tsv; ok '[[ ${st} -eq 0 ]] && grep -q "checks_Ver2.R carryover --s3-root a --s6-root b --node-kinds k.tsv" rscript_calls.txt' "C4 the carry-over job"   # L2D-A4o fix1
calls; J --job classify "${jb[@]}" -- "${first}"; ok '[[ ${st} -eq 0 ]] && grep -q "checks_Ver2.R classify --tasks ${first} --states ${root}/usage/.*__states.txt --jobs ${root}/usage/.*__jobs.txt" rscript_calls.txt' "C5 the classify job writes the states and jobs files of the table (exit ${st})"   # L2D-A4o fix1
ok '[[ -s "$(ls ${root}/usage/tasks_l2d_a4o_first__*__jobs.txt | head -1)" ]] && awk -F"\t" "\$2 != 0 || \$3 < 1 { exit 1 }" ${root}/usage/tasks_l2d_a4o_first__*__jobs.txt' "C6 the jobs file holds job, offset 0, order"
calls; J --job classify "${jb[@]}" -- "${tabs}/tasks_l2d_a4o_first.tsv" extra; refused "table alone" "C7 classify with more than the table: refused"
calls; J --job nodes "${jb[@]}" -- --out somewhere; refused "fixed or refused" "C8 --out in ARGS: refused"
calls; J --job nodes "${jb[@]}" -- --s3-root /abs; refused "relative paths" "C9 an absolute path in ARGS: refused"
calls; J --job bogus "${jb[@]}" --; refused "--job bogus" "C10 an unknown job: refused"
calls; J --job alfak "${jb[@]}" --time 04:00:01 -- --s1-dir a; refused "above 04:00:00" "C11 more than 4 hours: refused"
echo x > "${tabs}/l2d_a4o_carryover.tsv"; calls; J --job carryover "${jb[@]}" -- --s3-root a --s6-root b --node-kinds k.tsv; refused "exists" "C12 an existing carry-over table is never overwritten"; rm "${tabs}/l2d_a4o_carryover.tsv"

echo "== D. hpc/l2d_a4o_fc_submit_Ver2.sh"   # L2D-A4o fix1
F() { run l2d_a4o_fc_submit_Ver2.sh "$@"; }   # L2D-A4o fix1
for t in probe first rest; do printf 'task\trow_id\n1\tx\n2\ty\n3\tz\n' > "${tabs}/tasks_l2d_a4o_fc_${t}.tsv"; done
mf tasks_l2d_a4o_fc_manifest.tsv tasks_l2d_a4o_fc_probe.tsv tasks_l2d_a4o_fc_first.tsv tasks_l2d_a4o_fc_rest.tsv
probe="${tabs}/tasks_l2d_a4o_fc_probe.tsv"; ff="${tabs}/tasks_l2d_a4o_fc_first.tsv"; fr="${tabs}/tasks_l2d_a4o_fc_rest.tsv"
fb=(--fc-label "${lab}" --mem 8G --lib "${pin}" --estimate fake)
calls; F forecast "${probe}" "${fb[@]}"; refused "protocol_sha256_fc.txt is missing" "D1 no protocol file of the forecasts: refused"
calls; F protocol --fc-label "${lab}" --lib "${pmain}"; refused "lib_alfak_dev_f93b2d2" "D2 protocol with another engine library: refused"
calls; F protocol --fc-label "${lab}" --lib "${pin}"; ok '[[ ${st} -eq 0 && -s ${root}/protocol_sha256_fc.txt ]]' "D3 the protocol file of the forecasts"
ok 'for f in R/kn_l2d_a4o_fc_task.R R/kn_l2d_a4o_fc_lib.R R/kn_l1e_fc_lib.R R/kn_l2d_a4o_fc_plugins.R R/kn_e2_forecast.R R/kn_run2_truth_lib.R hpc/l2d_a4o_fc_array_task_Ver2.sh "${pin}/alfakR/R/alfakR.rdb" lib_l2d_form3/karst/libs/karst.so ${probe} ${ff} ${fr}; do grep -qF -- "  ${f}" ${root}/protocol_sha256_fc.txt || exit 1; done' "D4 it names the sourced files, the libraries and the tables"   # L2D-A4o fix1
calls; F forecast "${probe}" --fc-label "${lab}" --mem 8G --estimate fake; refused "pinned engine library" "D5 a forecast without --lib: refused"
calls; F forecast "${probe}" "${fb[@]}" --lib "${fx}/lib_l2d_form3"; refused "stage library" "D6 a stage library on the path: refused"
calls; F forecast "${probe}" "${fb[@]}" --time 4:30:00; refused "above 04:00:00" "D7 more than 4 hours: refused"
calls; F forecast "${probe}" "${fb[@]}"; ok '[[ ${st} -eq 0 ]]' "D8 the probe array is submitted (exit ${st})"
ok '[[ $(grep -c "^sbatch" sbatch_calls.txt) -eq 4 ]] && grep -q "kn2_l2d_a4o_fc_prep" sbatch_calls.txt && grep -q -- "--array=1-3 .*--job-name=kn2_l2d_a4o_fc_probe" sbatch_calls.txt' "D9 prepare job, array, each with its monitor"
ok 'grep -q "kn_l2d_a4o_fc_task.R --code-hash forecast karst R/kn_l2d_a4o_fc_plugins.R" rscript_calls.txt && grep -q "kn_rscript R/kn_l2d_a4o_fc_task.R ${probe} 1 | LIBS=${pin} METHOD=karst PLUGINS=R/kn_l2d_a4o_fc_plugins.R OUT=${fx}/results/run2 FC=${fx}/${root}" rscript_calls.txt' "D10 the code hash of the forecast task; the task reads package E's run2 and writes the label folder"
calls; F forecast "${ff}" "${fb[@]}"; refused "l2d_a4o_fc_probe.tsv is missing" "D11 the first array before the probe was checked: refused"
# L2D-A4o fix1 (begin; S4: the probe table has 140 rows)
ptab() { local n="$1" badrow="${2:-0}" k; { printf 'variant\tpass\n'; for ((k = 1; k <= n; k++)); do if [[ ${k} == "${badrow}" ]]; then printf 'F-L2d-U3\tFALSE\n'; else printf 'F-L2d-U1\tTRUE\n'; fi; done; } > "${tabs}/l2d_a4o_fc_probe.tsv"; }
ptab 140 2; calls; F forecast "${ff}" "${fb[@]}"; refused "l2d_a4o_fc_probe.tsv" "D12 a probe row that does not pass: refused"
ptab 139; calls; F forecast "${ff}" "${fb[@]}"; refused "does not have 140 rows" "D12a a probe table of 139 passing rows: refused"
ptab 140; calls; F forecast "${ff}" "${fb[@]}"; ok '[[ ${st} -eq 0 ]] && grep -q "job-name=kn2_l2d_a4o_fc_first" sbatch_calls.txt' "D13 with a passing probe of 140 rows the first array is submitted"
# L2D-A4o fix1 (end)
calls; F forecast "${fr}" "${fb[@]}"; refused "gate_l2d_a4_own_fc.txt" "D14 the second array without the probe-and-comparison gate: refused"
gate fc; calls; F forecast "${fr}" "${fb[@]}"; ok '[[ ${st} -eq 0 ]] && grep -q "job-name=kn2_l2d_a4o_fc_rest" sbatch_calls.txt' "D15 with the gate it is submitted"
printf 'task\trow_id\n1\tx\n' > "${tabs}/tasks_l2d_a4o_fc_rerun.tsv"; mf tasks_l2d_a4o_fc_manifest.tsv tasks_l2d_a4o_fc_probe.tsv tasks_l2d_a4o_fc_first.tsv tasks_l2d_a4o_fc_rest.tsv tasks_l2d_a4o_fc_rerun.tsv
calls; F forecast "${tabs}/tasks_l2d_a4o_fc_rerun.tsv" "${fb[@]}" --list 1; refused "protocol_sha256_fc_rerun.txt is missing" "D16 the one-more-run array needs its own protocol file"
calls; F protocol --fc-label "${lab}" --lib "${pin}" --set fc_rerun; ok '[[ ${st} -eq 0 ]]' "D17 protocol --set fc_rerun"
calls; F forecast "${tabs}/tasks_l2d_a4o_fc_rerun.tsv" "${fb[@]}" --list 1; ok '[[ ${st} -eq 0 ]] && grep -q "job-name=kn2_l2d_a4o_fc_rerun" sbatch_calls.txt' "D18 the one-more-run array"
calls; F forecast "${tabs}/tasks_l2d_a4o_fc_rerun.tsv" "${fb[@]}" --list 1 --constraint feat_a; ok '[[ ${st} -eq 0 ]] && grep -q -- "--array=1 --constraint=feat_a .*--job-name=kn2_l2d_a4o_fc_rerun" sbatch_calls.txt' "D18a the one-more-run array on the stored side's kind of node"
calls; F forecast "${tabs}/tasks_l2d_a4o_fc_rerun.tsv" "${fb[@]}" --list 1 --constraint 'a b'; refused "--constraint must be features" "D18b a constraint with a blank: refused"
# L2D-A4o fix1 (begin; R1: several features)
calls; F forecast "${tabs}/tasks_l2d_a4o_fc_rerun.tsv" "${fb[@]}" --list 1 --constraint 'a,b'; refused "--constraint must be features" "D18c a comma in the constraint: refused"
calls; F forecast "${tabs}/tasks_l2d_a4o_fc_rerun.tsv" "${fb[@]}" --list 1 --constraint 'a&&b'; refused "--constraint must be features" "D18d an empty feature: refused"
calls; F forecast "${tabs}/tasks_l2d_a4o_fc_rerun.tsv" "${fb[@]}" --list 1 --constraint 'gen:5.1&ib_hdr&m-512'; ok '[[ ${st} -eq 0 ]] && grep -qF -- "--constraint=gen:5.1&ib_hdr&m-512 " sbatch_calls.txt' "D18e several features joined by & reach sbatch as one argument"
# L2D-A4o fix1 (end)
cp "${probe}" t.keep; echo "4	w" >> "${probe}"; calls; F forecast "${probe}" "${fb[@]}"; refused "differs from the manifest" "D19 a changed forecast table: refused"; cp t.keep "${probe}"
cp "${root}/protocol_sha256_fc.txt" p.keep; sed -i '' -e '1s/^[0-9a-f]\{4\}/0000/' "${root}/protocol_sha256_fc.txt"; calls; F forecast "${probe}" "${fb[@]}"; refused "missing or changed" "D20 a file that differs from the protocol file: refused"; cp p.keep "${root}/protocol_sha256_fc.txt"
calls; echo "${fx}/hpc/l2d_a4o_fc_array_task_Ver2.sh" > current_cmd.txt   # L2D-A4o fix1
out="$(KN_TABLE="${probe}" KN_RUN2_KIND=forecast KN_L2D_LABEL="${lab}" KN_PROTOCOL_SHA="$(hex 2)" KN_L2D_A4O_FC="${fx}/${root}" KN_L2D_FC_STEP=forecast KN_RUN2_METHOD=karst KN_RUN2_PLUGINS=R/kn_l2d_a4o_fc_plugins.R KN_RUN2_LIBS="${pin}" SLURM_ARRAY_TASK_ID=1 SLURM_JOB_ID=9 SLURM_SUBMIT_DIR="${fx}" "${BASH}" hpc/l2d_a4o_fc_array_task_Ver2.sh 2>&1)"; st=$?   # L2D-A4o fix1
ok '[[ ${st} -eq 1 && "${out}" == *"protocol"* && ! -s rscript_calls.txt ]]' "D21 a forecast task with another protocol hash: refused before R"

echo "== E. hpc/l2d_a4o_fc_job_submit_Ver2.sh and hpc/l2d_a4o_fc_job_Ver2.sh"   # L2D-A4o fix1
G() { run l2d_a4o_fc_job_submit_Ver2.sh "$@"; }   # L2D-A4o fix1
gb=(--fc-label "${lab}" --estimate fake)
mkdir -p s1 s6 k; echo x > missing.tsv; echo x > k/kinds.tsv
# L2D-A4o fix1 (begin; S1: the forecast tables of the protocol files are put back after each make mode)
mkdir -p fckeep; cp "${tabs}"/tasks_l2d_a4o_fc_*.tsv fckeep/
# L2D-A4o fix1 (end)
rm "${tabs}"/tasks_l2d_a4o_fc_*.tsv
calls; G make-fc "${gb[@]}" -- --s1-dir s1 --missing missing.tsv; ok '[[ ${st} -eq 0 ]] && grep -q "kn_l2d_a4o_fc_make_tasks_Ver2.R fc --l2d-root ${root} --s1-dir s1 --missing missing.tsv" rscript_calls.txt && grep -q "kn2_l2d_a4o_fc_make-fc" sbatch_calls.txt' "E1 make-fc (exit ${st})"   # L2D-A4o fix1
ok '[[ $(grep -c "^sbatch" sbatch_calls.txt) -eq 2 ]] && grep -q -- "--qos=xlarge --time=04:00:00" sbatch_calls.txt' "E2 job and monitor"
cp fckeep/*.tsv "${tabs}/"; rm "${probe}"   # L2D-A4o fix1
calls; G make-probe "${gb[@]}" --; ok '[[ ${st} -eq 0 ]] && grep -q "kn_l2d_a4o_fc_make_tasks_Ver2.R probe --l2d-root ${root} --run2-root ${fx}/results/run2 | LIBS=${fx}/lib_l2d_form3" rscript_calls.txt' "E3 make-probe without ARGS; package E's run2 added by the job; the build's library (exit ${st})"   # L2D-A4o fix1
cp fckeep/*.tsv "${tabs}/"   # L2D-A4o fix1
calls; G perfc "${gb[@]}" --; ok '[[ ${st} -eq 0 ]] && grep -q "kn_l2d_a4o_fc_checks_Ver2.R perfc --l2d-root ${root} |" rscript_calls.txt' "E4 perfc without ARGS (exit ${st})"   # L2D-A4o fix1
cp fckeep/*.tsv "${tabs}/"; rm "${tabs}/tasks_l2d_a4o_fc_rerun.tsv"   # L2D-A4o fix1
calls; G make-rerun "${gb[@]}" --; ok '[[ ${st} -eq 0 ]] && grep -q "make_tasks_Ver2.R rerun" rscript_calls.txt' "E5 make-rerun"   # L2D-A4o fix1
calls; G nodes "${gb[@]}" -- --s6-root s6; ok '[[ ${st} -eq 0 ]] && grep -q "checks_Ver2.R nodes --l2d-root ${root} --s6-root s6 | LIBS= " rscript_calls.txt' "E6 nodes (no stage library)"   # L2D-A4o fix1
calls; G compare "${gb[@]}" -- --s6-root s6 --node-kinds k/kinds.tsv; ok '[[ ${st} -eq 0 ]] && grep -q "checks_Ver2.R compare --l2d-root ${root} --s6-root s6 --node-kinds k/kinds.tsv" rscript_calls.txt' "E7 compare"   # L2D-A4o fix1
cp fckeep/*.tsv "${tabs}/"   # L2D-A4o fix1
calls; G probe "${gb[@]}" -- --tasks "${probe}"; refused "never overwritten" "E8a an existing probe table is never overwritten"; rm "${tabs}/l2d_a4o_fc_probe.tsv"
calls; G probe "${gb[@]}" -- --tasks "${probe}"; ok '[[ ${st} -eq 0 ]] && grep -q "checks_Ver2.R probe --l2d-root ${root} --tasks ${probe} --states ${root}/usage/.*__states.txt --jobs ${root}/usage/.*__jobs.txt" rscript_calls.txt' "E8 probe writes the usage files of the probe array (exit ${st})"   # L2D-A4o fix1
ok 'awk -F"\t" "\$2 != 0 || \$3 < 1 { exit 1 }" ${root}/usage/tasks_l2d_a4o_fc_probe__*__jobs.txt && [[ -s "$(ls ${root}/usage/tasks_l2d_a4o_fc_probe__*__jobs.txt | head -1)" ]]' "E9 job, offset, order from the log of the arrays"
calls; G classify "${gb[@]}" -- --tasks "${ff}"; ok '[[ ${st} -eq 0 ]] && grep -q "checks_Ver2.R classify --l2d-root ${root} --tasks ${ff}" rscript_calls.txt' "E10 classify"   # L2D-A4o fix1
calls; G classify "${gb[@]}" -- --tasks "${tabs}/tasks_l2d_a4o_fc_rerun.tsv"; ok '[[ ${st} -eq 0 ]] && grep -q "checks_Ver2.R classify --l2d-root ${root} --tasks ${tabs}/tasks_l2d_a4o_fc_rerun.tsv" rscript_calls.txt && grep -q "protocol_sha256_fc_rerun.txt" <<< "${out}"' "E10a classify of the rerun table carries the protocol file of the fc_rerun set"   # L2D-A4o fix1
jn="make-fc make-probe perfc make-rerun nodes compare probe classify"
ok '(for m in ${jn}; do grep -q "split-guard check: exit 0" job_*_kn2_l2d_a4o_fc_${m}.out && [[ "$(cat job_*_kn2_l2d_a4o_fc_${m}.exit | sort -u)" == 0 ]] || exit 1; done)' "E11 every forecast job ran its split-guard check and exited 0"
calls; G make-fc "${gb[@]}" -- --s1-dir s1; refused "--missing is required" "E12 make-fc without the list: refused"
calls; G perfc "${gb[@]}" -- --tasks x; refused "unknown argument" "E13 an argument the mode has not: refused"
calls; G compare "${gb[@]}" -- --s6-root s6 --node-kinds nothere; refused "missing" "E14 a missing input: refused"
calls; G make-probe --fc-label l2d_s3_20261218 --estimate fake --; refused "l2d_a4own" "E15 a label of another stage: refused"
calls; G make-probe "${gb[@]}" --time 12:00:00 --; refused "above 04:00:00" "E16 more than 4 hours: refused"
echo x > "${tabs}/l2d_a4o_fc_perfc.tsv"; calls; G perfc "${gb[@]}" --; refused "never overwritten" "E17 an existing table is never overwritten"; rm "${tabs}/l2d_a4o_fc_perfc.tsv"
mkdir -p "${root}/rerun/forecasts"; echo x > "${tabs}/l2d_a4o_fc_compare.tsv"; calls; G compare "${gb[@]}" -- --s6-root s6 --node-kinds k/kinds.tsv; ok '[[ ${st} -eq 0 ]]' "E18 after a one-more-run the second comparison writes under its own name"
rm -f log/gate_l2d_a4_own_code.txt; calls; G make-probe "${gb[@]}" --; refused "gate" "E19 without the code gate nothing is submitted"

# L2D-A4o fix1 (begin; S1: the jobs check the protocol file. S1SUF= (empty) runs the same cases on the first version's job scripts, which must fail them)
echo "== F. the protocol file in the job scripts"
suf="${S1SUF-_Ver2}"
cp fckeep/*.tsv "${tabs}/"
if [[ -z "${suf}" ]]; then
  sed -i '' -e "s/^l2d_a4o_build_const=.*/l2d_a4o_build_const=\"${B}\"/" hpc/l2d_a4o_gate.sh
  list=results_local/l2d_a4_dev/code_set_a4o_run_v1.txt
  for f in hpc/l2d_a4o_*.sh hpc/qos_xlarge_v2/sbatch; do printf '%s  %s\n' "$(sha1 "${f}")" "${f}"; done > "${list}"
fi
gate code; gate fits; gate fc
pf="${root}/protocol_sha256_fits.txt"; pc="${root}/protocol_sha256_fc.txt"
if [[ -z "${suf}" ]]; then for x in "${pf}" "${pc}"; do while read -r h p; do sha "${p}"; done < "${x}" > px.tmp; cp px.tmp "${x}"; done; fi
JJ() { calls; echo "${fx}/hpc/l2d_a4o_job${suf}.sh" > current_cmd.txt
  out="$(KN_L2D_JOB="$1" KN_L2D_ARGS="$2" KN_PROTOCOL_SHA="$3" KN_L2D_LABEL="${lab}" SLURM_JOB_ID=9 SLURM_SUBMIT_DIR="${fx}" "${BASH}" "hpc/l2d_a4o_job${suf}.sh" 2>&1)"; st=$?; }
FJ() { calls; echo "${fx}/hpc/l2d_a4o_fc_job${suf}.sh" > current_cmd.txt
  out="$(KN_L2D_FC_MODE="$1" KN_L2D_FC_ARGS="$2" KN_PROTOCOL_SHA="$3" KN_L2D_FC_OWN="R/kn_run2_lib.R" KN_L2D_LABEL="${lab}" SLURM_JOB_ID=9 SLURM_SUBMIT_DIR="${fx}" "${BASH}" "hpc/l2d_a4o_fc_job${suf}.sh" 2>&1)"; st=$?; }
noR() { ok '[[ ${st} -ne 0 && "${out}" == *"'"$1"'"* ]] && ! grep -qE "a4o_checks|a4o_fc_checks|make_tasks|a4o_tasks" rscript_calls.txt 2>/dev/null' "$2 (exit ${st})"; }
sf="$(sha1 "${pf}")"; sc="$(sha1 "${pc}")"; na="--s3-root a --s6-root b"
JJ nodes "${na}" "${sf}"; ok '[[ ${st} -eq 0 ]] && grep -q "nodes --s3-root a" rscript_calls.txt' "F1 the nodes job with the submitted protocol file runs (exit ${st})"
JJ nodes "${na}" "$(hex 3)"; noR "not the protocol file of this submission" "F2 nodes with another protocol hash: refused before R"
JJ carryover "${na} --node-kinds k/kinds.tsv" ""; noR "not the protocol file" "F3 carry-over without a protocol hash: refused before R"
JJ classify "--tasks ${tabs}/tasks_l2d_a4o_fc_first.tsv --states a --jobs b" "${sf}"; noR "does not name the table" "F4 classify of a table the protocol file does not name: refused before R"
cp "${first}" t.keep; echo "4	w" >> "${first}"; JJ nodes "${na}" "${sf}"; noR "missing or changed" "F5 a fit table changed since the protocol file: refused before R"; cp t.keep "${first}"
FJ compare "--s6-root s6 --node-kinds k/kinds.tsv" "${sc}"; ok '[[ ${st} -eq 0 ]] && grep -q "compare --l2d-root" rscript_calls.txt' "F6 the comparison with the submitted protocol file runs (exit ${st})"
FJ compare "--s6-root s6 --node-kinds k/kinds.tsv" "$(hex 4)"; noR "not the protocol file of this submission" "F7 the comparison with another protocol hash: refused before R"
FJ perfc "" ""; noR "not the protocol file" "F8 the per-forecast checks without a protocol hash: refused before R"
echo "task	row_id" > "${tabs}/tasks_l2d_a4o_fc_alfak_dev.tsv"; FJ perfc "" "${sc}"; noR "does not name the table" "F9 an alfak forecast table that the protocol file does not name: refused before R"; rm "${tabs}/tasks_l2d_a4o_fc_alfak_dev.tsv"
grep -v 'tasks_l2d_a4o_fc_first' "${tabs}/tasks_l2d_a4o_fc_manifest.tsv" > m.tmp; cp "${tabs}/tasks_l2d_a4o_fc_manifest.tsv" m.keep; cp m.tmp "${tabs}/tasks_l2d_a4o_fc_manifest.tsv"
FJ make-probe "" "${sf}"; noR "is not the table of the forecast manifest" "F10 make-probe with a forecast table that the manifest does not hold: refused before R"; cp m.keep "${tabs}/tasks_l2d_a4o_fc_manifest.tsv"
if [[ -n "${suf}" ]]; then
  mv "${pf}" pf.keep; calls; J --job nodes "${jb[@]}" -- --s3-root a --s6-root b; refused "protocol_sha256_fits.txt is missing" "F11 the nodes job is not submitted without the protocol file"; mv pf.keep "${pf}"
  mv "${pc}" pc.keep; calls; G nodes "${gb[@]}" -- --s6-root s6; refused "protocol_sha256_fc.txt is missing" "F12 no forecast job without its protocol file"; mv pc.keep "${pc}"
fi
# L2D-A4o fix1 (end)

echo
echo "${n_ok} passed, ${fails} failed (fixture ${fx})"
exit $(( fails > 0 ))
