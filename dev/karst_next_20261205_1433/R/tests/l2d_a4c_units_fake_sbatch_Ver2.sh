#!/usr/bin/env bash
# l2d_a4c_units_fake_sbatch_Ver2.sh -- the job scripts of part b of step 2.1 of line L2d, amendment 4 (L2D_A4_2.1b), with a FALSE sbatch: nothing is submitted. A fixture study folder in the scratch area holds copies of   # L2D-A4c fix1
# the scripts and code files, a fake hpc/env.sh (kn_rscript records its calls), a fake sbatch and scontrol, a fake add-hours monitor, a made-up gate and code list.
#   bash R/tests/l2d_a4c_units_fake_sbatch_Ver2.sh      (KN_L2D_A4C_SCRATCH names the scratch folder; it runs Rscript twice, for the code hash: hold the Mac lock)   # L2D-A4c fix1
# Every stop case follows a run of the same records that passes.
# L2D-A4c fix1: Ver2 of l2d_a4c_units_fake_sbatch.sh (which stays), on the _Ver2 scripts and files. Run it as: bash R/tests/l2d_a4c_units_fake_sbatch_Ver2.sh   # L2D-A4c fix1
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; study="$(cd "${here}/../.." && pwd -P)"
SCR="${KN_L2D_A4C_SCRATCH:-${study}/results_local/l2d_a4c_units_dev/shell_test}"
BASH_BIN="${BASH}"
n_ok=0; n_fail=0
ok() { if [[ "$1" == 0 ]]; then echo "PASS $2"; n_ok=$((n_ok + 1)); else echo "FAIL $2"; n_fail=$((n_fail + 1)); [[ -f "${SCR}/out.txt" ]] && sed 's/^/    /' "${SCR}/out.txt" | tail -8; fi; }
is() { "$@" >/dev/null 2>&1; echo $?; }
scripts=(l2d_a4c_units_gate_Ver2.sh l2d_a4c_units_submit_Ver2.sh l2d_a4c_units_array_task_Ver2.sh l2d_a4c_units_job_submit_Ver2.sh l2d_a4c_units_job_Ver2.sh)   # L2D-A4c fix1
for s in "${scripts[@]}"; do ok "$(is "${BASH_BIN}" -n "${study}/hpc/${s}")" "bash -n ${s}"; done

rm -rf "${SCR}"; mkdir -p "${SCR}"; F="${SCR}/study"; B="${SCR}/bin"; H="${SCR}/home"
mkdir -p "${F}/hpc" "${F}/R" "${F}/scripts" "${F}/results_local/l2d_a4_dev" "${F}/log" "${F}/isolation" "${B}" "${H}"
F="$(cd "${F}" && pwd -P)"
for s in "${scripts[@]}" l2d_a4c_settings.sh study_path.sh; do cp "${study}/hpc/${s}" "${F}/hpc/"; done
cp "${study}/scripts/kn_static_check.sh" "${F}/scripts/"; cp "${study}/isolation/SEALED.tsv" "${F}/isolation/"
rfiles=(R/kn_l2d_a4c_rows_Ver2.R R/kn_l2d_a4c_units_Ver2.R R/kn_l2d_a4c_units_settings_Ver2.R R/kn_l2d_a4_unit_states_Ver2.R R/kn_l2d_a4_units_own_Ver2.R R/kn_l2d_a4_score_lib_Ver3.R R/kn_l2d_a4_units_lib_Ver2.R R/kn_l1e_fc_lib.R R/kn_run2_lib.R R/kn_measures.R R/kn_forecast_measures.R R/kn_e4_lib.R R/kn_e2_lib.R R/kn_split_guard.R R/kn_guard.R R/kn_boot_guard.R R/kn_split_guard_check.R)   # L2D-A4c fix1
for f in "${rfiles[@]}"; do cp "${study}/${f}" "${F}/${f}"; done
cat > "${F}/hpc/env.sh" <<EOF
KN_DIR="${F}"
KN_OUT="${F}/results"
KN_EXCLUDE="nodeX,nodeY"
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
if [[ -n "\${FAKE_NO_MONITOR:-}" && "\$*" == *submit_hourly_add_hours.sh* ]]; then exit 1; fi
n=\$(( \$(cat "${SCR}/jobno" 2>/dev/null || echo 1000) + 1 )); echo "\$n" > "${SCR}/jobno"
echo "\$n \$*" >> "${SCR}/sbatch.calls"
env | grep -E '^KN_(L2D|CODE|TABLE|ARRAY|MEM|SUPERSEDE)' | sort > "${SCR}/sbatch.env.\$n"
echo "\$n"
EOF
printf '#!/usr/bin/env bash\necho none\n' > "${B}/scontrol"
chmod +x "${B}/sbatch" "${B}/scontrol"
echo "#!/bin/sh" > "${H}/submit_hourly_add_hours.sh"
echo "verified" > "${F}/log/sif_verified.txt"

L="l2d_a4cpl_20261224"; root="results_hpc/l2d/${L}"; C="results_hpc/l2d/l2d_cpl_20261220"; OWN="l2d_a4own_20261223"; oroot="results_hpc/l2d/${OWN}"
T="${F}/${root}/tables"; mkdir -p "${T}" "${F}/${C}/tables" "${F}/${oroot}/tables" "${F}/${oroot}/a4_units_u1" "${F}/${C}/failed" "${F}/${root}/failed"
sha1() { sha256sum "$1" | awk '{ print $1 }'; }
printf 'task\trow_id\n1\tx\n' > "${F}/${C}/tables/tasks_l2d_cpl_fc_units.tsv"; printf 'role\tfile\tsha256\n' > "${F}/${C}/tables/tasks_l2d_cpl_fc_manifest.tsv"
printf 'task\trow_id\n1\tx\n' > "${T}/tasks_l2d_a4c_units.tsv"
write_manifest() { printf 'role\tfile\tsha256\noutput\ttables/tasks_l2d_a4c_units.tsv\t%s\ntasks\t%s\tNA\n' "$(sha1 "${T}/tasks_l2d_a4c_units.tsv")" "$1" > "${T}/tasks_l2d_a4c_units_manifest.tsv"; }
write_manifest 1980
printf 'x\n' > "${F}/${oroot}/tables/tasks_l2d_a4o_units.tsv"
for f in a b; do printf 'x\n' > "${F}/${C}/failed/${f}__fc_rows.tsv"; printf 'x\n' > "${F}/${C}/failed/${f}__rows.tsv"; done
code_list="results_local/l2d_a4_dev/code_set_a4c_units_v2.txt"   # L2D-A4c fix1
write_code_list() { ( cd "${F}" && sha256sum "${rfiles[@]}" hpc/l2d_a4c_units_*_Ver2.sh hpc/l2d_a4c_settings.sh hpc/env.sh hpc/study_path.sh scripts/kn_static_check.sh > "${code_list}" ); }   # L2D-A4c fix1
GATE="${F}/log/gate_l2d_a4_cpl_units_code.txt"
write_gate() { printf 'PASS\nlabel=%s\ncode_list_sha256=%s\n' "${L}" "$(sha1 "${F}/${code_list}")" > "${GATE}"; [[ -z "${1:-}" ]] || echo "states_label=$1" >> "${GATE}"; }
write_code_list; write_gate

run() { ( cd "${F}" && env -u KN_DIR PATH="${B}:${PATH}" HOME="${H}" "${BASH_BIN}" "$@" ) > "${SCR}/out.txt" 2>&1; echo $?; }
said() { grep -q -- "$1" "${SCR}/out.txt"; echo $?; }
TAB="${root}/tables/tasks_l2d_a4c_units.tsv"
units() { run hpc/l2d_a4c_units_submit_Ver2.sh "${TAB}" --fc-label "${L}" --mem 8G --units-tag u1 "$@"; }   # L2D-A4c fix1
refused() { ok "$([[ "$1" != 0 ]] && grep -q -- "$2" "${SCR}/out.txt"; echo $?)" "$3"; }

# ---- the units array ------------------------------------------------------------------------------------------------------------
st="$(units --dry-run)"; ok "${st}" "units submit, dry run: exit 0"
ok "$([[ ! -e ${SCR}/sbatch.calls && ! -e ${F}/${root}/protocol_sha256_a4u_u1.txt && ! -e ${F}/log/L2D_hpc_estimates.md ]]; echo $?)" "a dry run submits and writes nothing"
ok "$([[ $(grep -c '^piece' "${SCR}/out.txt") == 2 ]] && grep -q '^piece 1000 1-980$' "${SCR}/out.txt"; echo $?)" "1,980 tasks in two pieces of at most 1,000"
st="$(units --estimate test)"; ok "${st}" "units submit with the false sbatch: exit 0"
ok "$([[ $(grep -c -- '--array=' "${SCR}/sbatch.calls") == 2 && $(grep -c -- '--job-name=kn2_l2d_a4c_units ' "${SCR}/sbatch.calls") == 2 && $(grep -c 'submit_hourly_add_hours.sh' "${SCR}/sbatch.calls") == 2 ]]; echo $?)" "two arrays, each with its own add-hours monitor"
ok "$([[ $(grep -- '--array=' "${SCR}/sbatch.calls" | grep -c -- '--qos=xxlarge --time=12:00:00 --mem=8G --cpus-per-task=1') == 2 ]]; echo $?)" "qos xxlarge, 12 hours, one row per task"
ok "$([[ $(grep -- '--array=' "${SCR}/sbatch.calls" | grep -c -- '--export=ALL /') == 2 ]]; echo $?)" "the arrays pass no value inside --export"
ok "$(grep 'submit_hourly' "${SCR}/sbatch.calls" | head -1 | grep -q -- '--qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE '; echo $?)" "the monitor in part a's form (qos small, 3 days)"
ok "$(grep -q '1980 tasks.*CPU hours 18.0' "${F}/log/L2D_hpc_estimates.md"; echo $?)" "the estimate is written before the submission"
P="${F}/${root}/protocol_sha256_a4u_u1.txt"
ok "$([[ -f ${P} ]] && ( cd "${F}" && sha256sum --status -c "${P}" ); echo $?)" "the protocol file holds"
miss=0; for f in R/kn_l2d_a4c_units_Ver2.R R/kn_l2d_a4c_units_settings_Ver2.R R/kn_l2d_a4_units_lib_Ver2.R R/kn_boot_guard.R R/kn_split_guard_check.R hpc/l2d_a4c_units_gate_Ver2.sh hpc/l2d_a4c_units_array_task_Ver2.sh hpc/l2d_a4c_units_submit_Ver2.sh hpc/l2d_a4c_settings.sh hpc/env.sh hpc/study_path.sh scripts/kn_static_check.sh "${code_list}" "${TAB}" "${T#"${F}"/}/tasks_l2d_a4c_units_manifest.tsv" "${C}/tables/tasks_l2d_cpl_fc_units.tsv" "${C}/tables/tasks_l2d_cpl_fc_manifest.tsv" log/sif_verified.txt; do grep -q "  ${f}\$" "${P}" || { echo "    not listed: ${f}"; miss=1; }; done   # L2D-A4c fix1
ok "${miss}" "it lists code, scripts, image record, units table and stage C's units table"
r_hash="$(env -u KN_DIR KN_STUDY= Rscript --vanilla "${F}/R/kn_l2d_a4c_units_Ver2.R" --code-hash 2>/dev/null)"   # L2D-A4c fix1
sh_hash="$(grep -o 'code hash [0-9a-f]*' "${SCR}/out.txt" | head -1 | awk '{ print $3 }')"
ok "$([[ ${#sh_hash} == 64 && "${r_hash}" == "${sh_hash}" ]]; echo $?)" "the shell's code hash of the units step is R's"
refused "$(units --estimate test)" 'take a new tag' "a used tag is refused (no overwrite)"

# the task, with the environment the submission recorded
ENVF="$(ls "${SCR}"/sbatch.env.1001)"
task() { local envf="$1" id="$2"; shift 2; ( cd "${F}" && set -a && source <(sed "s/=\(.*\)/='\1'/" "${envf}") && set +a && env -u KN_DIR PATH="${B}:${PATH}" HOME="${H}" SLURM_ARRAY_TASK_ID="${id}" "$@" "${BASH_BIN}" hpc/l2d_a4c_units_array_task_Ver2.sh ) > "${SCR}/out.txt" 2>&1; echo $?; }   # L2D-A4c fix1
: > "${SCR}/rscript.calls"
ok "$(task "${ENVF}" 5)" "an array task with the submitted environment: exit 0"
ok "$(grep -qx "R/kn_l2d_a4c_units_Ver2.R ${TAB} 5" "${SCR}/rscript.calls"; echo $?)" "it runs the unit step on its row"   # L2D-A4c fix1
ok "$(grep -q "^APPTAINERENV_KN_L2D_CPL_ROOT=${F}/${C}\$" "${SCR}/rscript.env"; echo $?)" "stage C's folder is passed to the step"
ok "$([[ $(task "${SCR}/sbatch.env.1003" 5) == 0 ]] && grep -qx "R/kn_l2d_a4c_units_Ver2.R ${TAB} 1005" "${SCR}/rscript.calls"; echo $?)" "the second piece adds its offset"   # L2D-A4c fix1
ok "$([[ $(task "${ENVF}" 5 FAKE_STATUS=5) == 5 && $(grep -c "units_Ver2.R ${TAB} 5\$" "${SCR}/rscript.calls") == 2 ]]; echo $?)" "a guard refusal of the step ends the task with 5, without a second try"   # L2D-A4c fix1
cp "${P}" "${P}.bak"; echo "0000000000000000000000000000000000000000000000000000000000000000  R/kn_guard.R" >> "${P}"
refused "$(task "${ENVF}" 5)" 'is not the protocol file of this submission' "a changed protocol file: the task refuses"; mv "${P}.bak" "${P}"
refused "$(task "${ENVF}" 5 KN_SUPERSEDE=1)" 'KN_SUPERSEDE' "KN_SUPERSEDE in a task: refused"
cp "${F}/R/kn_guard.R" "${F}/g.bak"; echo "#" >> "${F}/R/kn_guard.R"; refused "$(task "${ENVF}" 5)" 'differs from the audited sha256' "a changed code file: the task's gate refuses"; mv "${F}/g.bak" "${F}/R/kn_guard.R"
ok "$(task "${ENVF}" 5)" "the same task passes again after the files are put back"

# --list, a list with a comma
: > "${SCR}/sbatch.calls"
st="$(units --list 1,3 --estimate again)"; ok "$([[ ${st} == 0 ]] && grep -q -- '--array=1,3 ' "${SCR}/sbatch.calls"; echo $?)" "--list 1,3 goes to --array whole, under the same protocol file"
E3="${SCR}/sbatch.env.$(head -1 "${SCR}/sbatch.calls" | awk '{ print $1 }')"
ok "$(grep -qx 'KN_L2D_A4_ASKED=1,3' "${E3}" && [[ $(task "${E3}" 3) == 0 && $(task "${E3}" 1) == 0 ]]; echo $?)" "the tasks see the whole list 1,3 and both run"
refused "$(task "${E3}" 2)" 'is not in the asked list' "an index outside the asked list: refused"
sed 's/^KN_L2D_A4_ASKED=1,3$/KN_L2D_A4_ASKED=1/' "${E3}" > "${SCR}/env.cut"; refused "$(task "${SCR}/env.cut" 1)" 'not the ones that were asked for' "a list cut at the comma on the way: refused"
refused "$(units --list 1981 --estimate x)" 'outside 1-1980' "--list outside the table: refused"
refused "$(units --list 1-5%2 --estimate x)" 'no % throttle' "a % throttle is refused"
refused "$(units --supersede)" 'never overwritten' "--supersede is refused"
refused "$(run hpc/l2d_a4c_units_submit_Ver2.sh "${TAB}" --fc-label "${L}" --units-tag u2 --mem 6G --dry-run)" 'is not a tier' "a memory that is not a tier: refused"   # L2D-A4c fix1
mv "${P}" "${P}.bak"
u2() { run hpc/l2d_a4c_units_submit_Ver2.sh "${TAB}" --fc-label "${L}" --mem 8G --units-tag u2 "$@"; }   # L2D-A4c fix1
ok "$(u2 --time 12:00:00 --dry-run)" "12:00:00 is allowed"
refused "$(u2 --time 12:00:01 --dry-run)" 'above 12:00:00' "more than 12 hours is refused"
refused "$(u2)" '' "without --estimate nothing is submitted"
ok "$(grep -q 'estimate TEXT is required' "${SCR}/out.txt"; echo $?)" "and says why"
for bad in l2d_a4own_20261223 l2d_cpl_20261220 l2d_a4cpl_1; do refused "$(run hpc/l2d_a4c_units_submit_Ver2.sh "${TAB}" --fc-label "${bad}" --mem 8G --units-tag u2 --dry-run)" 'fc-label must be' "label ${bad}: refused"; done   # L2D-A4c fix1
refused "$(run hpc/l2d_a4c_units_submit_Ver2.sh "${TAB}" --fc-label l2d_a4cpl_20261231 --mem 8G --units-tag u2 --dry-run)" 'is not label=l2d_a4cpl_20261231' "another coupling label (a new-seed one): the gate refuses it"   # L2D-A4c fix1
refused "$(run hpc/l2d_a4c_units_submit_Ver2.sh "${C}/tables/tasks_l2d_cpl_fc_units.tsv" --fc-label "${L}" --mem 8G --units-tag u2 --dry-run)" 'the table must be' "stage C's table as the units table: refused"   # L2D-A4c fix1
mv "${GATE}" "${GATE}.bak"; refused "$(u2 --dry-run)" 'is missing or has fewer' "no gate file: refused"
printf 'FAIL\nlabel=%s\ncode_list_sha256=x\n' "${L}" > "${GATE}"; refused "$(u2 --dry-run)" 'line 1 of' "a closed gate: refused"
printf 'PASS\nlabel=%s\ncode_list_sha256=%s\n' "${L}" "$(printf 'x' | sha256sum | awk '{ print $1 }')" > "${GATE}"; refused "$(u2 --dry-run)" 'line 3 of' "a gate with another code list: refused"
mv "${GATE}.bak" "${GATE}"; ok "$(u2 --dry-run)" "the gate put back: passes"
refused "$(KN_SUPERSEDE=1 u2 --dry-run)" 'KN_SUPERSEDE' "KN_SUPERSEDE at submission: refused"
refused "$(FAKE_NO_MONITOR=1 u2 --estimate x)" 'was NOT submitted' "a monitor that cannot be submitted: a warning with the command, and a stop"
mv "${P}.bak" "${P}"

# L2D-A4c fix1 (begin): the lists of R files are those of R, and the label pattern stands in one place on the shell side (audit S4)
for part in units rows; do
  r_list="$(cd "${F}" && env -u KN_DIR KN_STUDY= Rscript --vanilla -e "source('R/kn_l2d_a4c_units_Ver2.R'); cat(ka4u_code_files('${part}'), sep = '\n')" 2>/dev/null)"
  sh_list="$(cd "${F}" && "${BASH_BIN}" -c "source hpc/l2d_a4c_units_gate_Ver2.sh; printf '%s\n' \"\${l2d_a4cu_${part}_files[@]}\"")"
  ok "$([[ -n "${r_list}" && "${r_list}" == "${sh_list}" ]]; echo $?)" "the ${part} files of the shell are R's, in R's order"
done
ok "$([[ -z "$(grep -l 'l2d_a4c_label_re\|l2d_a4c_label_word' "${study}"/hpc/l2d_a4c_units_gate_Ver2.sh "${study}"/hpc/l2d_a4c_units_submit_Ver2.sh "${study}"/hpc/l2d_a4c_units_array_task_Ver2.sh "${study}"/hpc/l2d_a4c_units_job_submit_Ver2.sh "${study}"/hpc/l2d_a4c_units_job_Ver2.sh)" && $(grep -c '^l2d_a4cu_label_re=' "${study}/hpc/l2d_a4c_units_gate_Ver2.sh") == 1 ]]; echo $?)" "no script of this step reads part a's label pattern; its own stands once, in the gate"
NL="l2d_a4new_20261224"; nroot="results_hpc/l2d/${NL}"; mkdir -p "${F}/${nroot}/tables"; cp "${T}/tasks_l2d_a4c_units.tsv" "${T}/tasks_l2d_a4c_units_manifest.tsv" "${F}/${nroot}/tables/"
nunits() { run hpc/l2d_a4c_units_submit_Ver2.sh "${nroot}/tables/tasks_l2d_a4c_units.tsv" --fc-label "${NL}" --mem 8G --units-tag u1 --dry-run; }
printf 'PASS\nlabel=%s\ncode_list_sha256=%s\n' "${NL}" "$(sha1 "${F}/${code_list}")" > "${GATE}"
refused "$(nunits)" 'fc-label must be' "this stage refuses the label l2d_a4new_<date>"
cp "${F}/hpc/l2d_a4c_units_gate_Ver2.sh" "${F}/gate.bak"
sed "s/^l2d_a4cu_label_re='[^']*'/l2d_a4cu_label_re='^l2d_a4(cpl|new)_[0-9]{8}\$'/" "${F}/gate.bak" > "${F}/hpc/l2d_a4c_units_gate_Ver2.sh"
write_code_list; printf 'PASS\nlabel=%s\ncode_list_sha256=%s\n' "${NL}" "$(sha1 "${F}/${code_list}")" > "${GATE}"
ok "$(nunits)" "with the one line of the gate changed, the units array takes that label"
ok "$([[ $(run hpc/l2d_a4c_units_job_submit_Ver2.sh make-units-tasks --fc-label l2d_a4new_20261231 --estimate x --dry-run) != 0 ]] && ! grep -q 'fc-label must be' "${SCR}/out.txt" && grep -q 'is not label=l2d_a4new_20261231' "${SCR}/out.txt"; echo $?)" "and so do the single jobs (the gate then asks for the label it names)"
mv "${F}/gate.bak" "${F}/hpc/l2d_a4c_units_gate_Ver2.sh"; rm -rf "${F}/${nroot}"; write_code_list; write_gate
# L2D-A4c fix1 (end)

# ---- the single jobs ------------------------------------------------------------------------------------------------------------
job() { run hpc/l2d_a4c_units_job_submit_Ver2.sh "$@"; }   # L2D-A4c fix1
jobrun() { local envf="$1"; shift; ( cd "${F}" && set -a && source <(sed "s/=\(.*\)/='\1'/" "${envf}") && set +a && env -u KN_DIR PATH="${B}:${PATH}" HOME="${H}" "$@" "${BASH_BIN}" hpc/l2d_a4c_units_job_Ver2.sh ) > "${SCR}/out.txt" 2>&1; echo $?; }   # L2D-A4c fix1
lastenv() { echo "${SCR}/sbatch.env.$(grep -v submit_hourly "${SCR}/sbatch.calls" | tail -1 | awk '{ print $1 }')"; }
refused "$(job make-units-tasks --fc-label "${L}" --estimate x)" 'exists (never overwritten)' "make-units-tasks while the table exists: refused"
mv "${T}" "${T}.bak"; mkdir -p "${T}"; : > "${SCR}/sbatch.calls"
ok "$([[ $(job make-units-tasks --fc-label "${L}" --estimate x) == 0 ]] && grep -q -- '--qos=xxlarge --time=12:00:00 --mem=8G .*--job-name=kn2_l2d_a4c_units_make_units_tasks .*--export=ALL ' "${SCR}/sbatch.calls" && [[ $(grep -c submit_hourly "${SCR}/sbatch.calls") == 1 ]]; echo $?)" "make-units-tasks: one job in xxlarge with its monitor"
E="$(lastenv)"; : > "${SCR}/rscript.calls"
ok "$(jobrun "${E}")" "the job itself: split-guard check, then the step"
ok "$(grep -qx "R/kn_l2d_a4c_units_Ver2.R make-tasks --l2d-root ${root}" "${SCR}/rscript.calls" && grep -q '^R/kn_split_guard_check.R R/kn_l2d_a4c_units_Ver2.R ' "${SCR}/rscript.calls"; echo $?)" "the calls of the job"   # L2D-A4c fix1
refused "$(jobrun "${E}" FAKE_SCANNED=1)" 'scanned too few' "a split-guard check that scans too few files: the job stops"
refused "$(jobrun "${E}" KN_SUPERSEDE=1)" 'KN_SUPERSEDE' "KN_SUPERSEDE in a job: refused"
mv "${GATE}" "${GATE}.bak"; refused "$(jobrun "${E}")" 'is missing or has fewer' "a job without the gate: refused"; mv "${GATE}.bak" "${GATE}"
rm -rf "${T}"; mv "${T}.bak" "${T}"
# rows: two files of each kind, handed over in the environment
: > "${SCR}/sbatch.calls"
RA=(--fc-rows "${C}/failed/a__fc_rows.tsv" --fc-rows "${C}/failed/b__fc_rows.tsv" --fit-rows "${C}/failed/a__rows.tsv" --fit-rows "${C}/failed/b__rows.tsv")
st="$(job rows --fc-label "${L}" --rows-tag r1 --estimate x -- "${RA[@]}")"; ok "${st}" "rows job submitted with two files of each kind"
E="$(lastenv)"; ok "$(grep -qx "KN_L2D_A4_FC_ROWS=${C}/failed/a__fc_rows.tsv ${C}/failed/b__fc_rows.tsv" "${E}"; echo $?)" "the list arrives whole in the environment"
: > "${SCR}/rscript.calls"; ok "$(jobrun "${E}")" "the rows job runs"
ok "$(grep -qx "R/kn_l2d_a4c_rows_Ver2.R --l2d-root ${root} --rows-tag r1 --fc-rows ${C}/failed/a__fc_rows.tsv --fc-rows ${C}/failed/b__fc_rows.tsv --fit-rows ${C}/failed/a__rows.tsv --fit-rows ${C}/failed/b__rows.tsv" "${SCR}/rscript.calls"; echo $?)" "with every file it was asked for"   # L2D-A4c fix1
sed 's/^\(KN_L2D_A4_FC_ROWS=[^ ]*\) .*/\1/' "${E}" > "${SCR}/env.cut"; refused "$(jobrun "${SCR}/env.cut")" 'not the ones that were asked for' "a list cut on the way: refused"
refused "$(job rows --fc-label "${L}" --rows-tag r2 --dry-run -- --fc-rows "a,b")" 'without blanks or commas' "a file name with a comma: refused"
refused "$(job rows --fc-label "${L}" --rows-tag r2 --dry-run -- --fc-rows "${C}/failed/none__fc_rows.tsv")" 'rows file is missing' "a rows file that is not there: refused"
mkdir -p "${F}/${root}/a4_rows_r3"; refused "$(job rows --fc-label "${L}" --rows-tag r3 --dry-run -- "${RA[@]}")" 'exists (never overwritten)' "a used rows tag: refused"
refused "$(job rows --fc-label "${OWN}" --rows-tag r1 --dry-run -- "${RA[@]}")" 'fc-label must be' "the rows job on stage 1's label: refused"
refused "$(job make-units-tasks --fc-label "${OWN}" --dry-run)" 'fc-label must be' "make-units-tasks on stage 1's label: refused"
# states on stage 1's label: the gate must name it
S=(states --fc-label "${OWN}" --units-tag u1 --states-tag s1)
refused "$(job "${S[@]}" --dry-run)" 'is missing or has fewer than 4 lines' "unit states on stage 1's label with a gate that does not name it: refused"
write_gate l2d_a4own_20261224; refused "$(job "${S[@]}" --dry-run)" 'is not states_label=l2d_a4own_20261223' "a gate that names another label: refused"
write_gate "${OWN}"; : > "${SCR}/sbatch.calls"; st="$(job "${S[@]}" --estimate x)"; ok "$([[ ${st} == 0 ]] && grep -q -- '--mem=16G' "${SCR}/sbatch.calls"; echo $?)" "the gate with states_label=<stage 1 label>: the states job is submitted"
E="$(lastenv)"; : > "${SCR}/rscript.calls"; ok "$(jobrun "${E}")" "the states job runs"
ok "$(grep -qx "R/kn_l2d_a4_unit_states_Ver2.R --l2d-root ${oroot} --units-tag u1 --table ${oroot}/tables/tasks_l2d_a4o_units.tsv --states-tag s1" "${SCR}/rscript.calls"; echo $?)" "on stage 1's units table"   # L2D-A4c fix1
ok "$([[ $(jobrun "${E}" FAKE_STATUS=1) == 1 ]]; echo $?)" "the states job ends with the step's exit code"
ok "$(units --list 1 --estimate x --dry-run)" "the gate with a fourth line still opens the units array"
mkdir -p "${F}/${oroot}/unit_states"; : > "${F}/${oroot}/unit_states/states_s2.txt"; refused "$(job states --fc-label "${OWN}" --units-tag u1 --states-tag s2 --dry-run)" 'has files already' "a used states tag: refused"
refused "$(job states --fc-label l2d_cpl_20261220 --units-tag u1 --states-tag s1 --dry-run)" 'fc-label must be' "unit states on stage C's label: refused"
ok "$([[ -z "$(ls "${F}/${C}" | grep -v -e '^tables$' -e '^failed$')" ]]; echo $?)" "nothing was written below stage C's folder"

echo; echo "${n_ok} passed, ${n_fail} failed"
[[ ${n_fail} == 0 ]]
