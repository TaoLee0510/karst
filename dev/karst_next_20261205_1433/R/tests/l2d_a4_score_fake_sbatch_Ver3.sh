#!/usr/bin/env bash
# L2D-A4s fix2: Ver3 of R/tests/l2d_a4_score_fake_sbatch_Ver2.sh (unchanged on disk): the units steps with code list v2 and their gate, the score job with code list v3 and a gate of its own.
# L2D-A4s fix1: Ver2 of R/tests/l2d_a4_score_fake_sbatch.sh (unchanged on disk): the second versions; the folder of the stored unit records, the new ARGS, a shorter code list.
# l2d_a4_score_fake_sbatch_Ver3.sh -- the job scripts of step 1.2 part b of line L2d, amendment 4, with a FALSE sbatch: nothing is submitted. A fixture study folder in the scratch area holds copies of the scripts, a fake
# hpc/env.sh (kn_rscript records its calls), a fake sbatch and scontrol, a fake add-hours monitor, a made-up gate and code list.
#   bash R/tests/l2d_a4_score_fake_sbatch_Ver3.sh      (bash 4 or later; KN_L2D_A4_SCRATCH names the scratch folder)
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; study="$(cd "${here}/../.." && pwd -P)"
SCR="${KN_L2D_A4_SCRATCH:-${study}/results_local/l2d_a4_score_dev/shell_test}"
BASH_BIN="${BASH}"
n_ok=0; n_fail=0
ok() { if [[ "$1" == 0 ]]; then echo "PASS $2"; n_ok=$((n_ok + 1)); else echo "FAIL $2"; n_fail=$((n_fail + 1)); fi; }
is() { "$@" >/dev/null 2>&1; echo $?; }
scripts=(l2d_a4_score_gate_Ver2.sh l2d_a4_units_submit_Ver2.sh l2d_a4_units_array_task_Ver2.sh l2d_a4_score_job_submit_Ver2.sh l2d_a4_score_job_Ver2.sh l2d_a4_score_gate_Ver3.sh l2d_a4_score_job_submit_Ver3.sh l2d_a4_score_job_Ver3.sh)   # L2D-A4s fix2
for s in "${scripts[@]}"; do ok "$(is "${BASH_BIN}" -n "${study}/hpc/${s}")" "bash -n ${s}"; done

rm -rf "${SCR}"; mkdir -p "${SCR}"; F="${SCR}/study"; B="${SCR}/bin"; H="${SCR}/home"
mkdir -p "${F}/hpc/qos_xlarge_v2" "${F}/R" "${F}/scripts" "${F}/results_local/l2d_a4_dev" "${F}/log" "${F}/isolation" "${B}" "${H}"
for s in "${scripts[@]}"; do cp "${study}/hpc/${s}" "${F}/hpc/"; done
cp "${study}/hpc/qos_xlarge_v2/sbatch" "${F}/hpc/qos_xlarge_v2/"; cp "${study}/hpc/study_path.sh" "${F}/hpc/"
cp "${study}/scripts/kn_static_check.sh" "${F}/scripts/"; cp "${study}/isolation/SEALED.tsv" "${F}/isolation/"
rfiles=(R/kn_l2d_a4_score_Ver2.R R/kn_l2d_a4_score_lib_Ver2.R R/kn_l2d_a4_units_own_Ver2.R R/kn_l2d_a4_units_lib_Ver2.R R/kn_l1e_fc_lib.R R/kn_run2_lib.R R/kn_measures.R R/kn_forecast_measures.R R/kn_e4_lib.R R/kn_e2_lib.R R/kn_split_guard.R R/kn_guard.R R/kn_boot_guard.R R/kn_split_guard_check.R R/kn_l2d_a4_score_Ver3.R R/kn_l2d_a4_score_lib_Ver3.R)   # L2D-A4s fix2
for f in "${rfiles[@]}"; do cp "${study}/${f}" "${F}/${f}"; done
cat > "${F}/hpc/env.sh" <<EOF
KN_DIR="${F}"
KN_OUT="${F}/results"
KN_EXCLUDE="nodeX"
kn_load_hpc() { :; }
kn_verify_sif() { :; }
kn_rscript() {
  echo "\$*" >> "${SCR}/rscript.calls"
  env | grep '^APPTAINERENV_' | sort > "${SCR}/rscript.env"
  if [[ "\$1" == R/kn_split_guard_check.R ]]; then shift; echo "kn_split_guard_check: scanned \${FAKE_SCANNED:-\$#} R file(s); 0 do not"; return 0; fi
  return "\${FAKE_STATUS:-0}"
}
EOF
cat > "${B}/sbatch" <<EOF
#!/usr/bin/env bash
n=\$(( \$(cat "${SCR}/jobno" 2>/dev/null || echo 1000) + 1 )); echo "\$n" > "${SCR}/jobno"
echo "\$n \$*" >> "${SCR}/sbatch.calls"
env | grep -E '^KN_(L2D|CODE)' | sort > "${SCR}/sbatch.env.\$n"
echo "\$n"
EOF
printf '#!/usr/bin/env bash\necho none\n' > "${B}/scontrol"
chmod +x "${B}/sbatch" "${B}/scontrol" "${F}/hpc/qos_xlarge_v2/sbatch"
echo "#!/bin/sh" > "${H}/submit_hourly_add_hours.sh"
echo "verified" > "${F}/log/sif_verified.txt"

L="l2d_a4own_20261224"; root="results_hpc/l2d/${L}"
T="${F}/${root}/tables"; mkdir -p "${T}"
sha1() { sha256sum "$1" | awk '{ print $1 }'; }
printf 'task\trow_id\n1\tx\n' > "${T}/tasks_l2d_a4o_units.tsv"
write_manifest() { printf 'role\tfile\tsha256\noutput\ttables/tasks_l2d_a4o_units.tsv\t%s\ntasks\t%s\tNA\n' "$(sha1 "${T}/tasks_l2d_a4o_units.tsv")" "$1" > "${T}/tasks_l2d_a4o_units_manifest.tsv"; }
write_manifest 2828
code_list="results_local/l2d_a4_dev/code_set_a4_score_v2.txt"
code_list3="results_local/l2d_a4_dev/code_set_a4_score_v3.txt"   # L2D-A4s fix2
write_code_list() { ( cd "${F}" && sha256sum "${rfiles[@]}" hpc/l2d_a4_*.sh hpc/env.sh hpc/study_path.sh hpc/qos_xlarge_v2/sbatch scripts/kn_static_check.sh > "${code_list}" ); }
write_gate() { printf 'PASS\nlabel=%s\ncode_list_sha256=%s\n' "${L}" "$(sha1 "${F}/${code_list}")" > "${F}/log/gate_l2d_a4_score_code.txt"; }
write_code_list; write_gate
# L2D-A4s fix2: list v3 and the scorer's own gate file
write_code_list3() { ( cd "${F}" && sha256sum "${rfiles[@]}" hpc/l2d_a4_*.sh hpc/env.sh hpc/study_path.sh hpc/qos_xlarge_v2/sbatch scripts/kn_static_check.sh > "${code_list3}" ); }
write_gate3() { printf 'PASS\nlabel=%s\ncode_list_sha256=%s\n' "${L}" "$(sha1 "${F}/${code_list3}")" > "${F}/log/gate_l2d_a4_score_code_Ver3.txt"; }
write_code_list3; write_gate3
SU="results_hpc/l2d/l2d_s4_20261219/fc_units_u3"; mkdir -p "${F}/${SU}" "${F}/results_hpc/l2d/l2d_s4_20261219/fc_units"

run() { ( cd "${F}" && env -u KN_DIR PATH="${B}:${PATH}" HOME="${H}" "${BASH_BIN}" "$@" ) > "${SCR}/out.txt" 2>&1; echo $?; }
said() { grep -q -- "$1" "${SCR}/out.txt"; echo $?; }
units() { run hpc/l2d_a4_units_submit_Ver2.sh "${root}/tables/tasks_l2d_a4o_units.tsv" --fc-label "${L}" --mem 8G --units-tag u1 "$@"; }

st="$(units --dry-run)"; ok "${st}" "units submit, dry run: exit 0"; [[ "${st}" == 0 ]] || cat "${SCR}/out.txt"
ok "$([[ ! -e ${SCR}/sbatch.calls && ! -e ${F}/${root}/protocol_sha256_a4u_u1.txt && ! -e ${F}/log/L2D_hpc_estimates.md ]]; echo $?)" "a dry run submits and writes nothing"
ok "$([[ $(grep -c '^piece' "${SCR}/out.txt") == 3 ]] && grep -q '^piece 2000 1-828$' "${SCR}/out.txt"; echo $?)" "2,828 tasks in three pieces of at most 1,000"
st="$(units --estimate test)"; ok "${st}" "units submit with the false sbatch: exit 0"; [[ "${st}" == 0 ]] || cat "${SCR}/out.txt"
ok "$([[ $(grep -c -- '--array=' "${SCR}/sbatch.calls") == 3 && $(grep -c -- '--job-name=kn2_l2d_a4o_units' "${SCR}/sbatch.calls") == 3 && $(grep -c 'submit_hourly_add_hours.sh' "${SCR}/sbatch.calls") == 3 ]]; echo $?)" "three arrays, each with its own add-hours monitor"
ok "$([[ $(grep -- '--array=' "${SCR}/sbatch.calls" | grep -c -- '--qos=xlarge --time=04:00:00 --mem=8G --cpus-per-task=1') == 3 ]] && ! grep -q xxlarge "${SCR}/sbatch.calls"; echo $?)" "qos xlarge, 4 hours, one row per task, never xxlarge"
ok "$(grep 'submit_hourly' "${SCR}/sbatch.calls" | head -1 | grep -q -- '--qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=1'; echo $?)" "the monitor goes through the wrapper (qos small, 3 days, threshold 1 h)"
ok "$([[ -f ${F}/log/L2D_hpc_estimates.md ]] && grep -q '2828 tasks.*CPU hours 21.5' "${F}/log/L2D_hpc_estimates.md"; echo $?)" "the estimate is written before the submission"
P="${F}/${root}/protocol_sha256_a4u_u1.txt"
ok "$([[ -f ${P} ]] && ( cd "${F}" && sha256sum --status -c "${P}" ) && grep -q "${root}/tables/tasks_l2d_a4o_units.tsv" "${P}" && grep -q 'R/kn_l2d_a4_units_own_Ver2.R' "${P}" && grep -q 'hpc/l2d_a4_units_array_task_Ver2.sh' "${P}" && grep -q 'log/sif_verified.txt' "${P}"; echo $?)" "the protocol file lists code, scripts, library record and table"
r_hash="$(env -u KN_DIR KN_STUDY= Rscript --vanilla "${F}/R/kn_l2d_a4_units_own_Ver2.R" --code-hash 2>/dev/null)"
sh_hash="$(grep -o 'code hash [0-9a-f]*' "${SCR}/out.txt" | head -1 | awk '{ print $3 }')"
ok "$([[ ${#sh_hash} == 64 && "${r_hash}" == "${sh_hash}" ]]; echo $?)" "the shell's code hash of the units step is R's"
ok "$([[ $(units --estimate test) != 0 ]] && grep -q 'take a new tag' "${SCR}/out.txt"; echo $?)" "a used tag is refused (no overwrite)"
: > "${SCR}/sbatch.calls"
st="$(units --list 5,9-11 --estimate again)"; ok "$([[ ${st} == 0 ]] && grep -q -- '--array=5,9-11 ' "${SCR}/sbatch.calls" && grep -q 'KN_ARRAY_OFFSET=0,' "${SCR}/sbatch.calls"; echo $?)" "--list runs named tasks again under the same protocol file"
ok "$([[ $(units --list 2829 --estimate x) != 0 ]]; echo $?)" "--list outside 1-2828 is refused"
ok "$([[ $(units --list 1-5%2 --estimate x) != 0 ]] && grep -q 'no % throttle' "${SCR}/out.txt"; echo $?)" "a % throttle is refused"
rm -f "${P}"
ok "$([[ $(units --time 05:00:00 --estimate x) != 0 ]] && grep -q 'above 04:00:00' "${SCR}/out.txt"; echo $?)" "more than 4 hours is refused"
for bad in l2d_s6_20261224 l2d_a4cpl_20261224 l2d_a4own_1; do
  ok "$([[ $(run hpc/l2d_a4_units_submit_Ver2.sh "${root}/tables/tasks_l2d_a4o_units.tsv" --fc-label "${bad}" --mem 8G --units-tag u1 --dry-run) != 0 ]] && grep -q 'must be l2d_a4own' "${SCR}/out.txt"; echo $?)" "the label ${bad} is refused"
done
ok "$([[ $( cd "${F}" && env -u KN_DIR KN_SUPERSEDE=1 PATH="${B}:${PATH}" HOME="${H}" "${BASH_BIN}" hpc/l2d_a4_units_submit_Ver2.sh "${root}/tables/tasks_l2d_a4o_units.tsv" --fc-label "${L}" --mem 8G --units-tag u1 --dry-run >/dev/null 2>&1; echo $?) != 0 ]]; echo $?)" "KN_SUPERSEDE is refused"
ok "$([[ $(units --supersede) != 0 ]]; echo $?)" "--supersede is refused"
mv "${F}/log/gate_l2d_a4_score_code.txt" "${SCR}/gate.keep"
ok "$([[ $(units --dry-run) != 0 ]] && grep -q 'gate' "${SCR}/out.txt"; echo $?)" "no gate file: refused"
mv "${SCR}/gate.keep" "${F}/log/gate_l2d_a4_score_code.txt"
printf 'FAIL\nlabel=%s\ncode_list_sha256=%s\n' "${L}" "$(sha1 "${F}/${code_list}")" > "${F}/log/gate_l2d_a4_score_code.txt"
ok "$([[ $(units --dry-run) != 0 ]] && grep -q 'not PASS' "${SCR}/out.txt"; echo $?)" "a gate that is not PASS: refused"
write_gate; echo "# changed" >> "${F}/R/kn_l2d_a4_units_lib_Ver2.R"
ok "$([[ $(units --dry-run) != 0 ]] && grep -q 'differs from the audited' "${SCR}/out.txt"; echo $?)" "a code file changed after the audit: refused"
cp "${study}/R/kn_l2d_a4_units_lib_Ver2.R" "${F}/R/kn_l2d_a4_units_lib_Ver2.R"
echo "2	y" >> "${T}/tasks_l2d_a4o_units.tsv"
ok "$([[ $(units --dry-run) != 0 ]] && grep -q 'differs from its manifest' "${SCR}/out.txt"; echo $?)" "a table that differs from its manifest: refused"
write_manifest 2828

ok "$([[ $(units --dry-run --stored-units results_hpc/l2d/l2d_s4_20261219/fc_units) != 0 ]] && grep -q 'never fc_units' "${SCR}/out.txt"; echo $?)" "--stored-units fc_units/ (the first run) is refused"
ok "$([[ $(units --dry-run --stored-units results_hpc/l2d/l2d_s4_20261219/none) != 0 ]] && grep -q 'does not exist' "${SCR}/out.txt"; echo $?)" "a stored-units folder that does not exist is refused"
mkdir -p "${F}/results_hpc/l2d/l2d_a4own_20261224/stagec_units"
ok "$([[ $(units --dry-run --stored-units results_hpc/l2d/l2d_a4own_20261224/stagec_units) == 0 ]]; echo $?)" "another named folder below results_hpc/l2d/ is taken"
cp "${F}/${code_list}" "${SCR}/list.keep"; grep -v 'R/kn_l2d_a4_units_lib_Ver2.R' "${SCR}/list.keep" > "${F}/${code_list}"; write_gate
ok "$([[ $(units --dry-run) != 0 ]] && grep -q 'does not name R/kn_l2d_a4_units_lib_Ver2.R' "${SCR}/out.txt"; echo $?)" "a code list that leaves a file out does not pass the gate"
cp "${SCR}/list.keep" "${F}/${code_list}"; write_gate

# ---- the array task
rm -f "${P}" "${SCR}/sbatch.calls"; units --estimate test >/dev/null
prot_sha="$(sha1 "${P}")"
task() {   # extra env settings
  : > "${SCR}/rscript.calls"
  ( cd "${F}" && env -u KN_DIR PATH="${B}:${PATH}" KN_TABLE="${root}/tables/tasks_l2d_a4o_units.tsv" KN_L2D_LABEL="${L}" KN_L2D_A4_OUT="${F}/${root}" KN_L2D_A4_UNITS_TAG=u1 KN_L2D_A4_PROTOCOL=protocol_sha256_a4u_u1.txt \
      KN_L2D_A4_PROTOCOL_SHA="${prot_sha}" KN_CODE_HASH=abc KN_L2D_A4_STORED_UNITS="${SU}" SLURM_ARRAY_TASK_ID=5 KN_ARRAY_OFFSET=1000 KN_RETRY_PAUSE=0 "$@" "${BASH_BIN}" hpc/l2d_a4_units_array_task_Ver2.sh ) > "${SCR}/out.txt" 2>&1; echo $?; }
st="$(task)"; ok "$([[ ${st} == 0 ]] && grep -qx "R/kn_l2d_a4_units_own_Ver2.R ${root}/tables/tasks_l2d_a4o_units.tsv 1005 --stored-units ${SU}" "${SCR}/rscript.calls"; echo $?)" "the array task runs one row: index 5 plus offset 1000"; [[ "${st}" == 0 ]] || cat "${SCR}/out.txt"
ok "$([[ $(grep -- '--array=' "${SCR}/sbatch.calls" | grep -c "KN_L2D_A4_STORED_UNITS=${SU},") == 3 ]]; echo $?)" "every array of the submission is given the stored-units folder"
ok "$(grep -q "APPTAINERENV_KN_L2D_S4_ROOT=${F}/results_hpc/l2d/l2d_s4_20261219" "${SCR}/rscript.env" && grep -q "APPTAINERENV_KN_RUN2_OUT=${F}/results/run2" "${SCR}/rscript.env" && grep -q 'APPTAINERENV_KN_L2D_A4_UNITS_TAG=u1' "${SCR}/rscript.env"; echo $?)" "the task passes the folders and the tag into the container"
ok "$([[ $(task FAKE_STATUS=1) == 1 && $(grep -c . "${SCR}/rscript.calls") == 2 ]]; echo $?)" "a failure at once is tried once more"
ok "$([[ $(task FAKE_STATUS=5) == 5 && $(grep -c . "${SCR}/rscript.calls") == 1 ]]; echo $?)" "a guard refusal (exit 5) is not tried again"
ok "$([[ $(task KN_L2D_A4_PROTOCOL_SHA=0000) != 0 && $(grep -c . "${SCR}/rscript.calls") == 0 ]]; echo $?)" "another protocol file than the submission's: the task does not start"
ok "$([[ $(task KN_L2D_LABEL=l2d_s6_20261224) != 0 && $(grep -c . "${SCR}/rscript.calls") == 0 ]]; echo $?)" "a task with a label of another stage does not start"
ok "$([[ $(task KN_L2D_A4_OUT="${F}/results_hpc/l2d/other") != 0 && $(grep -c . "${SCR}/rscript.calls") == 0 ]]; echo $?)" "a task whose folder is not the label's does not start"
ok "$([[ $(task KN_SUPERSEDE=1) != 0 && $(grep -c . "${SCR}/rscript.calls") == 0 ]]; echo $?)" "a task with KN_SUPERSEDE does not start"
ok "$([[ $(task KN_L2D_A4_STORED_UNITS=results_hpc/l2d/l2d_s4_20261219/fc_units) != 0 && $(grep -c . "${SCR}/rscript.calls") == 0 ]]; echo $?)" "a task whose stored-units folder is fc_units/ does not start"
echo x >> "${T}/tasks_l2d_a4o_units.tsv"
ok "$([[ $(task) != 0 && $(grep -c . "${SCR}/rscript.calls") == 0 ]] && grep -q 'missing or changed' "${SCR}/out.txt"; echo $?)" "a table changed after the submission: the task does not start"
printf 'task\trow_id\n1\tx\n' > "${T}/tasks_l2d_a4o_units.tsv"

# ---- the single jobs
job() { if [[ "$1" == make-units-tasks ]]; then run hpc/l2d_a4_score_job_submit_Ver2.sh "$@"; else run hpc/l2d_a4_score_job_submit_Ver3.sh "$@"; fi; }   # L2D-A4s fix2
rm -f "${SCR}/sbatch.calls"
ok "$([[ $(job make-units-tasks --fc-label "${L}" --estimate x) != 0 ]] && grep -q 'forecast task tables' "${SCR}/out.txt"; echo $?)" "make-units-tasks without the forecast tables: refused"
echo m > "${T}/tasks_l2d_a4o_fc_manifest.tsv"
ok "$([[ $(job make-units-tasks --fc-label "${L}" --estimate x) != 0 ]] && grep -q 'exists (never overwritten)' "${SCR}/out.txt"; echo $?)" "make-units-tasks over an existing table: refused"
mv "${T}/tasks_l2d_a4o_units.tsv" "${SCR}/u.keep"; mv "${T}/tasks_l2d_a4o_units_manifest.tsv" "${SCR}/m.keep"
st="$(job make-units-tasks --fc-label "${L}" --estimate x)"; ok "$([[ ${st} == 0 ]] && grep -q -- '--job-name=kn2_l2d_a4o_make_units_tasks' "${SCR}/sbatch.calls" && grep -q -- '--qos=xlarge --time=04:00:00 --mem=8G' "${SCR}/sbatch.calls" && [[ $(grep -c 'submit_hourly' "${SCR}/sbatch.calls") == 1 ]]; echo $?)" "make-units-tasks: one job with its monitor"; [[ "${st}" == 0 ]] || cat "${SCR}/out.txt"
jenv() { local n; n="$(grep -v submit_hourly "${SCR}/sbatch.calls" | tail -1 | awk '{ print $1 }')"; cat "${SCR}/sbatch.env.${n}"; }
runjob() {   # L2D-A4s fix2: the job script of the mode that was submitted; runs the job script with the environment the submission exported; extra env settings
  : > "${SCR}/rscript.calls"
  ( cd "${F}" && mapfile -t e < <(jenv) && env -u KN_DIR PATH="${B}:${PATH}" "${e[@]}" "$@" "${BASH_BIN}" "hpc/l2d_a4_score_job_${JV}.sh" ) > "${SCR}/out.txt" 2>&1; echo $?; }
JV=Ver2; st="$(runjob)"; ok "$([[ ${st} == 0 ]] && grep -q '^R/kn_split_guard_check.R ' "${SCR}/rscript.calls" && grep -qx "R/kn_l2d_a4_units_own_Ver2.R make-tasks --l2d-root ${root}" "${SCR}/rscript.calls"; echo $?)" "the job runs the split-guard check, then make-tasks"; [[ "${st}" == 0 ]] || cat "${SCR}/out.txt"
ok "$([[ $(runjob FAKE_SCANNED=2) != 0 && $(grep -c 'units_own_Ver2.R make-tasks' "${SCR}/rscript.calls") == 0 ]]; echo $?)" "a split-guard check that scanned too few files stops the job"
mv "${SCR}/u.keep" "${T}/tasks_l2d_a4o_units.tsv"; mv "${SCR}/m.keep" "${T}/tasks_l2d_a4o_units_manifest.tsv"

JV=Ver3   # L2D-A4s fix2: from here the score job
mkdir -p "${F}/inputs"; echo c > "${F}/inputs/cells.tsv"; echo r > "${F}/inputs/rows.tsv"
S=(--units "${root},u1,${root}/tables/tasks_l2d_a4o_units.tsv" --truth-cells inputs/cells.tsv --rows-file inputs/rows.tsv)
rm -f "${SCR}/sbatch.calls"
ok "$([[ $(job score --fc-label "${L}" --score-label s1 --dry-run -- "${S[@]}") == 0 && ! -e ${SCR}/sbatch.calls ]]; echo $?)" "score submit, dry run"
st="$(job score --fc-label "${L}" --score-label s1 --estimate x -- "${S[@]}")"; ok "$([[ ${st} == 0 ]] && grep -q -- '--qos=xlarge --time=04:00:00 --mem=32G' "${SCR}/sbatch.calls" && grep -q 'kn2_l2d_a4o_score' "${SCR}/sbatch.calls"; echo $?)" "score submit: one job, 32G, qos xlarge"; [[ "${st}" == 0 ]] || cat "${SCR}/out.txt"
PS="${F}/${root}/protocol_sha256_a4s_s1.txt"
ok "$([[ -f ${PS} ]] && ( cd "${F}" && sha256sum --status -c "${PS}" ) && for f in "${rfiles[@]}" inputs/cells.tsv inputs/rows.tsv "${root}/tables/tasks_l2d_a4o_units.tsv" "${root}/protocol_sha256_a4u_u1.txt" "${code_list3}" log/sif_verified.txt; do [[ ${f} == R/kn_split_guard_check.R ]] || grep -q "  ${f}\$" "${PS}" || exit 1; done; echo $?)" "the score's protocol file lists every code file, the code list, the units table, its protocol and every input"
r_hash="$(env -u KN_DIR KN_STUDY= Rscript --vanilla "${F}/R/kn_l2d_a4_score_Ver3.R" --code-hash 2>/dev/null)"
sh_hash="$(jenv | sed -n 's/^KN_CODE_HASH=//p')"
ok "$([[ ${#sh_hash} == 64 && "${r_hash}" == "${sh_hash}" ]]; echo $?)" "the shell's code hash of the score is R's"
st="$(runjob)"; ok "$([[ ${st} == 0 ]] && grep -qx "R/kn_l2d_a4_score_Ver3.R --out ${root}/a4_score/s1 --protocol ${root}/protocol_sha256_a4s_s1.txt ${S[*]}" "${SCR}/rscript.calls"; echo $?)" "the score job calls the scorer with --out, --protocol and the arguments"; [[ "${st}" == 0 ]] || cat "${SCR}/out.txt"
ok "$([[ $(runjob FAKE_STATUS=3) == 3 ]]; echo $?)" "the job keeps the scorer's exit code"
echo changed >> "${F}/inputs/cells.tsv"
ok "$([[ $(runjob) != 0 && $(grep -c 'a4_score_Ver3.R --out' "${SCR}/rscript.calls") == 0 ]]; echo $?)" "an input changed after the submission: the job stops"
echo c > "${F}/inputs/cells.tsv"
ok "$([[ $(job score --fc-label "${L}" --score-label s1 --estimate x -- "${S[@]}") != 0 ]] && grep -q 'take a new score label' "${SCR}/out.txt"; echo $?)" "a used score label is refused"
mkdir -p "${F}/${root}/a4_score/s2"; echo x > "${F}/${root}/a4_score/s2/checks.txt"
ok "$([[ $(job score --fc-label "${L}" --score-label s2 --estimate x -- "${S[@]}") != 0 ]] && grep -q 'never overwritten' "${SCR}/out.txt"; echo $?)" "an output folder with files is refused"
echo f > "${F}/inputs/fit_rows.tsv"; echo p > "${F}/inputs/ruling.tsv"; H64="$(printf 'c%.0s' {1..64})"
ok "$([[ $(job score --fc-label "${L}" --score-label s3 --dry-run -- "${S[@]}" --without-stagec) != 0 ]] && grep -q 'not for ARGS' "${SCR}/out.txt"; echo $?)" "--without-stagec in ARGS is refused"
ok "$([[ $(job score --fc-label "${L}" --score-label s3 --dry-run -- "${S[@]}" --units-code-hash abc) != 0 ]] && grep -q 'takes a sha256' "${SCR}/out.txt"; echo $?)" "--units-code-hash takes a sha256"
st="$(job score --fc-label "${L}" --score-label s4 --estimate x -- "${S[@]}" --fit-rows-file inputs/fit_rows.tsv --plan-ruling inputs/ruling.tsv --units-code-hash "${H64}")"
P4="${F}/${root}/protocol_sha256_a4s_s4.txt"
ok "$([[ ${st} == 0 ]] && grep -q '  inputs/fit_rows.tsv$' "${P4}" && grep -q '  inputs/ruling.tsv$' "${P4}" && ! grep -q "${H64}\$" "${P4}"; echo $?)" "the fit rows and the plan ruling are inputs in the protocol file; the hash is a value"; [[ "${st}" == 0 ]] || cat "${SCR}/out.txt"
ok "$([[ $(job score --fc-label "${L}" --score-label s3 --dry-run -- "${S[@]}" --out x) != 0 ]] && grep -q 'not for ARGS' "${SCR}/out.txt"; echo $?)" "--out in ARGS is refused"
ok "$([[ $(job score --fc-label "${L}" --score-label s3 --dry-run -- --units "/abs,u1,t.tsv") != 0 ]] && grep -q 'relative paths' "${SCR}/out.txt"; echo $?)" "an absolute path in ARGS is refused"
ok "$([[ $(job score --fc-label "${L}" --score-label s3 --estimate x -- --units "${root},u1,${root}/tables/tasks_l2d_a4o_units.tsv" --truth-cells inputs/none.tsv) != 0 ]] && grep -q 'input file is missing' "${SCR}/out.txt"; echo $?)" "a missing input file is refused"
ok "$([[ $(job score --fc-label "${L}" --score-label s3 --time 4:00:01 --dry-run -- "${S[@]}") != 0 ]] && grep -q 'above 04:00:00' "${SCR}/out.txt"; echo $?)" "a score job above 4 hours is refused"
ok "$([[ $(job score --fc-label l2d_s6_20261224 --score-label s3 --dry-run -- "${S[@]}") != 0 ]]; echo $?)" "a score with a label of another stage is refused"
mv "${F}/log/gate_l2d_a4_score_code_Ver3.txt" "${SCR}/gate.keep"
ok "$([[ $(job score --fc-label "${L}" --score-label s3 --dry-run -- "${S[@]}") != 0 && $(runjob) != 0 ]]; echo $?)" "without the scorer's own gate neither the submission nor the job runs, though the units gate is there"
mv "${SCR}/gate.keep" "${F}/log/gate_l2d_a4_score_code_Ver3.txt"

# ---- every file a script sources or runs is in the code list of its side, and the lists of code files agree with R
in_list() { local s="$1" list="$2" f; for f in $(grep -v '^[[:space:]]*#' "${study}/hpc/${s}" | grep -oE '(hpc|R|scripts)/[A-Za-z0-9_./-]+\.(sh|R)|qos_xlarge_v2/sbatch|\$\{(here|kn_hpc)\}(/hpc)?/[A-Za-z0-9_]+\.sh|\)/l2d_a4_[A-Za-z0-9_]+\.sh' | sed -E 's#\$\{(here)\}/#hpc/#; s#\$\{kn_hpc\}/##; s#^qos_xlarge#hpc/qos_xlarge#; s#^\)/#hpc/#' | sort -u); do grep -q "  ${f}\$" "${F}/${list}" || { echo "missing: ${s}: ${f}" >&2; return 1; }; done; }
ok "$(for s in "${scripts[@]:0:5}"; do in_list "${s}" "${code_list}" || { echo 1; exit; }; done; echo 0)" "every file the five scripts of the second version source or run is in list v2"
ok "$(for s in "${scripts[@]:5}"; do in_list "${s}" "${code_list3}" || { echo 1; exit; }; done; echo 0)" "every file the three scripts of the third version source or run is in list v3"
r_list="$(cd "${F}" && Rscript --vanilla -e 'source("R/kn_l2d_a4_units_own_Ver2.R"); u <- ka4u_code_files("units"); source("R/kn_l2d_a4_score_lib_Ver3.R"); stopifnot(identical(u, ka4u_code_files("units"))); cat(ka4u_code_files("units"), "|", ka4u_code_files("score"))' 2>/dev/null)"
sh_list="$(source "${F}/hpc/l2d_a4_score_gate_Ver3.sh"; echo "${l2d_a4s_units_files[*]} | ${l2d_a4s_score_files[*]}")"
ok "$([[ "${r_list}" == "${sh_list}" ]]; echo $?)" "the shell's lists of code files are R's (scorer: third version; units: unchanged)"
ok "$([[ "$(source "${F}/hpc/l2d_a4_score_gate_Ver2.sh"; echo "${l2d_a4s_code_list} ${l2d_a4s_gate_name}")" == "results_local/l2d_a4_dev/code_set_a4_score_v2.txt log/gate_l2d_a4_score_code.txt" ]]; echo $?)" "the units side still reads list v2 and its own gate file"
ok "$([[ $(job make-units-tasks --fc-label "${L}" --estimate x >/dev/null; run hpc/l2d_a4_score_job_submit_Ver3.sh make-units-tasks --fc-label "${L}" --estimate x) != 0 ]] && grep -q 'belongs to hpc/l2d_a4_score_job_submit_Ver2.sh' "${SCR}/out.txt"; echo $?)" "the third version does not make the units table"
printf 'FAIL\nlabel=%s\ncode_list_sha256=%s\n' "${L}" "$(sha1 "${F}/${code_list3}")" > "${F}/log/gate_l2d_a4_score_code_Ver3.txt"
st="$(job score --fc-label "${L}" --score-label s9 --dry-run -- "${S[@]}")"; cp "${SCR}/out.txt" "${SCR}/out.score"; write_manifest 2828; st_u="$(units --units-tag u9 --dry-run)"
ok "$([[ ${st} != 0 && ${st_u} == 0 ]] && grep -q 'not PASS' "${SCR}/out.score"; echo $?)" "a scorer gate that is not PASS stops the score and not the units"; [[ ${st} != 0 && ${st_u} == 0 ]] || { echo "score ${st}, units ${st_u}"; cat "${SCR}/out.score" "${SCR}/out.txt"; }
write_gate3
if [[ -f "${study}/${code_list3}" ]]; then
  ok "$( ( cd "${study}" && sha256sum --status -c "${code_list}" && sha256sum --status -c "${code_list3}" ); echo $?)" "the study's lists v2 and v3 both verify"
  ok "$(source "${study}/hpc/l2d_a4_score_gate_Ver3.sh"; for f in "${l2d_a4s_units_files[@]}" "${l2d_a4s_score_files[@]}" "${l2d_a4s_shell_files[@]}"; do awk -v p="${f}" '$2 == p { found = 1 } END { exit !found }' "${study}/${l2d_a4s_code_list}" || { echo 1; exit; }; done; echo 0)" "the study's list v3 names every file the scorer's gate asks for"
else
  ok 1 "the study's list v3 exists"
fi

echo; echo "${n_ok} passed, ${n_fail} failed"
[[ ${n_fail} -eq 0 ]]
