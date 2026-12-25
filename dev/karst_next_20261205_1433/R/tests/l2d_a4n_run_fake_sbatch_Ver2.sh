#!/usr/bin/env bash
# l2d_a4n_run_fake_sbatch_Ver2.sh -- (L2D-A4n fix1: Ver2 of l2d_a4n_run_fake_sbatch.sh, on the _Ver2 files, with the accept file, the records job and the extra gate lines) the shell scripts of part b of step 3.1 (line L2d, Amendment 4, L2D_A4_3.1b) run end to end against a FAKE sbatch, on the Mac, in a fixture folder.
# A new test in the style of R/tests/l2d_a4n_fake_sbatch.sh (part a). It runs NO R (so it needs no R lock).
#   bash R/tests/l2d_a4n_run_fake_sbatch_Ver2.sh [FIXTURE_DIR] (default: <tmp>/l2d_a4n_fix_fake; nothing is written into the study)
# What is real: the hpc/l2d_a4n_*.sh scripts of this step and part a's settings block, and scripts/kn_static_check.sh. What is faked: sbatch (records its arguments and runs the job script at once), squeue,
#   sacct, scontrol, the add-hours monitor, hpc/env.sh (kn_rscript records every R call and writes made-up outputs), the libraries, the tables. In the fixture's copy of the settings the build constant is
#   replaced by the build hash of the made-up library (the study's script takes no such value from the environment).
# Exit 0 when every check below holds, 1 otherwise.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fx="${1:-${TMPDIR:-/tmp}/l2d_a4n_fix_fake}"; rm -rf "${fx}"; mkdir -p "${fx}/log" "${fx}/bin" "${fx}/userhome"
fx="$(cd "${fx}" && pwd -P)"
sha() { shasum -a 256 "$@"; }
sha1() { sha "$1" | awk '{ print $1 }'; }
fails=0; n_ok=0
ok() { if eval "$1"; then echo "PASS $2"; n_ok=$((n_ok + 1)); else echo "FAIL $2"; fails=$((fails + 1)); fi; }

hpc_new=(l2d_a4n_fit_settings.sh l2d_a4n_fit_settings_Ver2.sh l2d_a4n_run_gate_Ver2.sh l2d_a4n_fit_submit_Ver2.sh l2d_a4n_fit_array_task_Ver2.sh l2d_a4n_fc_submit_Ver2.sh l2d_a4n_fc_prep.sh l2d_a4n_fc_array_task_Ver2.sh l2d_a4n_run_job_submit_Ver2.sh l2d_a4n_run_job_Ver2.sh
         l2d_a4n_units_gate_Ver2.sh l2d_a4n_units_submit_Ver2.sh l2d_a4n_units_array_task_Ver2.sh l2d_a4n_units_job_submit_Ver2.sh l2d_a4n_units_job_Ver2.sh l2d_a4n_settings.sh)
r_files=(R/kn_boot_guard.R R/kn_guard.R R/kn_split_guard.R R/kn_split_guard_check.R R/kn_run2_lib.R R/kn_run2_task.R R/kn_run2_code_hash.R R/kn_run2_arrays.R R/kn_e4_task_list.R
         R/kn_l2d_a4n_settings.R R/kn_l2d_a4n_fit_settings.R R/kn_l2d_a4n_fc_lib.R R/kn_l2d_a4n_fit_tables_Ver2.R R/kn_l2d_a4n_checks_Ver2.R R/kn_l2d_a4n_refcheck_Ver2.R R/kn_l2d_a4n_unusable.R R/kn_l2d_a4n_fc_plugins.R R/kn_l2d_a4n_fc_task.R
         R/kn_l2d_a4n_units.R R/kn_l2d_a4n_units_settings.R R/kn_l2d_a4n_states.R R/kn_l2d_a4c_units_Ver2.R R/kn_l2d_a4_units_lib_Ver2.R R/kn_l1e_fc_lib.R R/kn_measures.R R/kn_forecast_measures.R
         R/kn_e4_lib.R R/kn_e2_lib.R R/kn_l2d_a4_unit_states_Ver2.R R/kn_l2d_a4_units_own_Ver2.R R/kn_l2d_a4_score_lib_Ver3.R)
mkdir -p "${fx}/hpc" "${fx}/scripts" "${fx}/R"
for f in "${hpc_new[@]}"; do cp -p "${here}/hpc/${f}" "${fx}/hpc/${f}" || exit 1; done
cp -p "${here}/scripts/kn_static_check.sh" "${fx}/scripts/"
cp -p "${here}/hpc/study_path.sh" "${fx}/hpc/study_path.sh"
mkdir -p "${fx}/isolation"; cp -p "${here}/isolation/SEALED.tsv" "${fx}/isolation/SEALED.tsv"
for f in "${r_files[@]}"; do cp -p "${here}/${f}" "${fx}/${f}" || exit 1; done
# ---- made-up libraries, images and logs
mkdir -p "${fx}/lib_l2d_form3/karst/R" "${fx}/lib_l2d_form3/karst/libs" "${fx}/lib_l2d_cpl_code/sim/landscape" "${fx}/lib_l2d_cpl_rvsim/rvsim"
for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do echo "made up ${f}" > "${fx}/lib_l2d_form3/karst/${f}"; done
for f in BUILD.tsv sim/sim_api.R sim/landscape/kn_landscape.R sim/landscape/landscape.R; do echo "made up ${f}" > "${fx}/lib_l2d_cpl_code/${f}"; done
echo "made up" > "${fx}/lib_l2d_cpl_rvsim/rvsim/sources.tsv"
for l in lib_alfak_dev_f93b2d2 lib_alfak_main_4ad82b0; do mkdir -p "${fx}/${l}/alfakR/R"; echo "made up" > "${fx}/${l}/alfakR/DESCRIPTION"; echo "made up" > "${fx}/${l}/alfakR/R/alfakR.rdb"; done
echo "made up stage 6 gate" > "${fx}/log/gate_l2d_s6_checks.txt"; echo "made up" > "${fx}/log/sif_verified.txt"
build="$( cd "${fx}/lib_l2d_form3/karst" && sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | sha | awk '{ print $1 }' )"
sed -i.bak "s/^l2d_a4nr_build_const=.*/l2d_a4nr_build_const='${build}'/; s/^l2d_a4nr_prep_wait_s=.*/l2d_a4nr_prep_wait_s=1/" "${fx}/hpc/l2d_a4n_fit_settings.sh"; rm -f "${fx}/hpc/l2d_a4n_fit_settings.sh.bak"

# ---- the fake environment
cat > "${fx}/hpc/env.sh" <<'EOF'
KN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"; KN_OUT="${KN_DIR}/results"; KN_EXCLUDE=none
kn_load_hpc() { :; }; kn_verify_sif() { :; }
kn_count() { local p; for p in $(echo "$1" | tr ',' ' '); do if [[ "$p" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "$p"; fi; done | wc -l | tr -d ' '; }
kn_rscript() {
  echo "kn_rscript $* | R_LIBS=${APPTAINERENV_R_LIBS:-} METHOD=${APPTAINERENV_KN_RUN2_METHOD:-} PLUGINS=${APPTAINERENV_KN_RUN2_PLUGINS:-} OUT=${APPTAINERENV_KN_RUN2_OUT:-} DS=${APPTAINERENV_KN_RUN2_DATASETS:-} NODES=${APPTAINERENV_KN_RUN2_NODES:-} FCOUT=${APPTAINERENV_KN_L2D_A4N_OUT:-} A4OUT=${APPTAINERENV_KN_L2D_A4_OUT:-} CPL=${APPTAINERENV_KN_CPL_CODE:-} KNLIB=${KN_LIB:-}" >> "${KN_DIR}/rscript_calls.txt"
  [[ ! -f "${KN_DIR}/r_fails" || "$1" != R/kn_l2d_a4n_* && "$1" != R/kn_run2_task.R ]] || return "$(cat "${KN_DIR}/r_fails")"
  local h; h="$(printf '%064d' 7)"
  case "$1" in
    R/kn_split_guard_check.R) shift; echo "kn_split_guard_check: scanned $# R file(s)" ;;
    R/kn_run2_arrays.R) printf '0\t%s\t%s\n' "$2" "$(kn_count "$2")" ;;
    R/kn_e4_task_list.R) echo "n_rows 4"; echo "all 1-4" ;;
    R/kn_run2_code_hash.R) local lh=none; case "$3" in alfak-dev) lh=ed866bf49fa1c7b1788fdb64e02ef77032db19dc3ec64ffc4c856c6c931caf1b ;; alfak-main) lh=c17c6175eecfd6066cef84d4dcd4477a7bb2ec72bf0903aa82302b932ba21fc8 ;; esac
      [[ ! -f "${KN_DIR}/other_lib_hash" ]] || lh="${h}"; printf '%s\nrunner %s\nmethod %s\nlibrary %s\ncode_file R/kn_run2_lib.R\n' "${h}" "${h}" "${h}" "${lh}" ;;
    R/kn_l2d_a4n_fc_task.R) if [[ "$2" == --code-hash ]]; then printf '%s\nrunner %s\nmethod %s\nlibrary none\ncode_file R/kn_run2_lib.R\n' "${h}" "${h}" "${h}"; fi ;;
    *) : ;;
  esac
}
EOF
cat > "${fx}/bin/sbatch" <<'EOF'
#!/usr/bin/env bash
fxd="$(cd "$(dirname "$0")/.." && pwd -P)"; n=$(( $(cat "${fxd}/jobid.txt" 2>/dev/null || echo 1000) + 1 )); echo "${n}" > "${fxd}/jobid.txt"
echo "sbatch $*" >> "${fxd}/sbatch_calls.txt"
script=""; array=""; name=""
for a in "$@"; do case "$a" in --array=*) array="${a#--array=}" ;; --job-name=*) name="${a#--job-name=}" ;; --*) ;; *) [[ -z "$script" ]] && script="$a" ;; esac; done
if [[ "$script" == */submit_hourly_add_hours.sh ]]; then [[ -f "${fxd}/monitor_fails" ]] && exit 1; echo "${n}"; exit 0; fi
export -p | grep -E "^declare -x (KN_TABLE|KN_ARRAY|KN_MEM|KN_FINAL|KN_L2D|KN_SUPERSEDE|KN_PROTOCOL|KN_CODE|KN_PREP|KN_RUN2)" > "${fxd}/jobexport_${n}" || true
echo "${script}" > "${fxd}/last_script"
[[ -f "${fxd}/do_not_run" ]] || ( cd "${fxd}"; export SLURM_SUBMIT_DIR="${fxd}" SLURM_JOB_ID="${n}"; [[ -n "${array}" ]] && export SLURM_ARRAY_TASK_ID=1 SLURM_ARRAY_JOB_ID="${n}"
  "${BASH_BIN}" "${script}" > "${fxd}/job_${n}_${name}.out" 2> "${fxd}/job_${n}_${name}.err"; echo "$?" > "${fxd}/job_${n}_${name}.exit" )
echo "${n}"
EOF
cat > "${fx}/bin/squeue" <<'EOF'
#!/usr/bin/env bash
fxd="$(cd "$(dirname "$0")/.." && pwd -P)"; [[ -f "${fxd}/squeue_running" ]] && echo "RUNNING"; exit 0
EOF
cat > "${fx}/bin/sacct" <<'EOF'
#!/usr/bin/env bash
fxd="$(cd "$(dirname "$0")/.." && pwd -P)"
case "$*" in *--format=State) echo COMPLETED ;; *--format=ExitCode) echo "0:0" ;; *) echo "1001_1|COMPLETED|8G|0:0" ;; esac
EOF
cat > "${fx}/bin/scontrol" <<'EOF'
#!/usr/bin/env bash
fxd="$(cd "$(dirname "$0")/.." && pwd -P)"; echo "JobId=1 Command=$(cat "${fxd}/scontrol_command" 2>/dev/null || cat "${fxd}/last_script")"
EOF
printf '#!/usr/bin/env bash\nshasum -a 256 "$@"\n' > "${fx}/bin/sha256sum"; chmod +x "${fx}/bin/"*
printf '#!/usr/bin/env bash\n:\n' > "${fx}/userhome/submit_hourly_add_hours.sh"
export PATH="${fx}/bin:${PATH}" HOME="${fx}/userhome" BASH_BIN="${BASH}"
unset KN_SUPERSEDE SLURM_JOB_ID SLURM_SUBMIT_DIR KN_BIND_RO KN_EXTRA_ALLOWED
cd "${fx}"

lab=l2d_a4new_20261224; rd="results_hpc/l2d/${lab}"; t="${rd}/tables"; P="${rd}/protocol_sha256_run.txt"
mkdir -p "${t}" "${rd}/datasets" "${rd}/truths/truth" "${rd}/failed" log/L2d_a4
list=results_local/l2d_a4_dev/code_set_a4n_run_v2.txt; ulist=results_local/l2d_a4_dev/code_set_a4n_units_v2.txt
mkdir -p "$(dirname "${list}")"
run_files=("${r_files[@]}" hpc/env.sh scripts/kn_static_check.sh); for f in "${hpc_new[@]}"; do case "${f}" in l2d_a4n_units_*) ;; *) run_files+=("hpc/${f}") ;; esac; done
unit_files=("${r_files[@]}" hpc/env.sh hpc/study_path.sh scripts/kn_static_check.sh); for f in "${hpc_new[@]}"; do unit_files+=("hpc/${f}"); done
relist() { local p; for p in "${run_files[@]}"; do printf '%s  %s\n' "$(sha1 "${p}")" "${p}"; done > "${list}"; for p in "${unit_files[@]}"; do printf '%s  %s\n' "$(sha1 "${p}")" "${p}"; done > "${ulist}"; }
relist
gf=log/gate_l2d_a4_new_fits.txt; g4=log/gate_l2d_a4_new_u4.txt; gu=log/gate_l2d_a4_new_units_code.txt
gate() { printf 'PASS\nbuild_sha256=%s\nlabel=%s\ncode_list_sha256=%s\n' "${build}" "${1:-${lab}}" "$(sha1 "${list}")" > "${gf}"; }
gate4() { printf 'PASS\nbuild_sha256=%s\nlabel=%s\ncode_list_sha256=%s\nmarks=%s\n' "${build}" "${lab}" "$(sha1 "${list}")" "${1:-none}" > "${g4}"; }
gateu() { printf 'PASS\nbuild_sha256=%s\nlabel=%s\ncode_list_sha256=%s\n' "${build}" "${lab}" "$(sha1 "${ulist}")" > "${gu}"; }
fit_tags="first_forms first_u1 first_alfak_dev first_alfak_main modes_forms main_forms main_u1 main_alfak_dev main_alfak_main mainu4_forms"; fc_tags="T N forms formsu4 alfak_dev alfak_main"
for k in ${fit_tags}; do echo "made up fit table ${k}" > "${t}/tasks_l2d_a4n_fit_${k}.tsv"; done
for k in ${fc_tags}; do echo "made up fc table ${k}" > "${t}/tasks_l2d_a4n_fc_${k}.tsv"; done
for k in l2d_a4n_modes_refused.tsv tasks_l2d_a4n_units_source.tsv l2d_a4n_datasets.tsv l2d_a4n_populations.tsv l2d_a4n_unusable.tsv; do echo "made up ${k}" > "${t}/${k}"; done
manifests() { local k
  { printf 'role\tfile\tsha256\n'; for k in ${fit_tags}; do printf 'output\ttables/tasks_l2d_a4n_fit_%s.tsv\t%s\n' "${k}" "$(sha1 "${t}/tasks_l2d_a4n_fit_${k}.tsv")"; done; } > "${t}/tasks_l2d_a4n_manifest.tsv"
  { printf 'role\tfile\tsha256\n'; for k in ${fc_tags}; do printf 'output\ttables/tasks_l2d_a4n_fc_%s.tsv\t%s\n' "${k}" "$(sha1 "${t}/tasks_l2d_a4n_fc_${k}.tsv")"; done; } > "${t}/tasks_l2d_a4n_fc_manifest.tsv"; }
manifests

calls() { rm -f sbatch_calls.txt rscript_calls.txt job_* jobexport_* scontrol_command; }
run() { local s="$1"; shift; out="$("${BASH}" "hpc/${s}" "$@" 2>&1)"; st=$?; }
jx() { cat job_*_"$1".exit 2>/dev/null || echo none; }
jo() { cat job_*_"$1".out job_*_"$1".err 2>/dev/null; }
refused() { ok '[[ ${st} -ne 0 && "${out}" == *"'"$1"'"* && ! -s sbatch_calls.txt ]]' "$2 (exit ${st})"; [[ ${st} -ne 0 && "${out}" == *"$1"* ]] || echo "${out}" | tail -5; }
went() { local jn="$1"; ok '[[ ${st} -eq 0 && -s sbatch_calls.txt && $(jx "${jn}") == 0 ]]' "$2"; [[ ${st} -eq 0 && $(jx "${jn}") == 0 ]] || { echo "${out}" | tail -6; jo "${jn}" | tail -6; }; }
# a classification attempt of a table: cls TABLE_TAG fit|fc STAMP [PASS|STOP|PENDING]; without a word the attempt did not finish
cls() { local b="${rd}/failed/$1__$3__$2"; echo now > "${b}_begin.txt"; [[ $# -lt 4 ]] || echo "$4" > "${b}_end.txt"; }
libs=(--lib "${fx}/lib_alfak_main_4ad82b0" --lib "${fx}/lib_alfak_dev_f93b2d2")
dlib=(--lib "${fx}/lib_alfak_dev_f93b2d2")
PR() { calls; run l2d_a4n_fit_submit_Ver2.sh protocol --label "${lab}" "${libs[@]}" "$@"; }
FA() { calls; local k="$1"; shift; run l2d_a4n_fit_submit_Ver2.sh "${t}/tasks_l2d_a4n_fit_${k}.tsv" --label "${lab}" --array 1-3 --mem 8G --estimate fake "$@"; }
FC() { calls; local k="$1"; shift; run l2d_a4n_fc_submit_Ver2.sh "${t}/tasks_l2d_a4n_fc_${k}.tsv" --label "${lab}" --mem 8G --estimate fake "${dlib[@]}" "$@"; }
J() { calls; run l2d_a4n_run_job_submit_Ver2.sh --label "${lab}" --mem 8G --estimate fake "$@"; }

echo "== A. the fits gate"
PR; refused "is missing or has fewer than four lines" "A1 no gate: no protocol file"
gate l2d_a4new_20261225; PR; refused "line 3 of" "A2 a gate for another label"
gate; sed -i.bak '1s/PASS/FAIL/' "${gf}"; PR; refused "line 1 of" "A3 a gate that does not say PASS"
gate; sed -i.bak "2s/=.*/=$(printf '%064d' 1)/" "${gf}"; PR; refused "line 2 of" "A4 a gate for another build"
gate; sed -i.bak "4s/=.*/=$(printf '%064d' 1)/" "${gf}"; PR; refused "line 4 of" "A5 a gate for another code list"
gate; cp R/kn_l2d_a4n_fc_lib.R keep.R; echo "# changed" >> R/kn_l2d_a4n_fc_lib.R; PR; refused "differs from the audited sha256" "A6 a file of the code list changed"; cp keep.R R/kn_l2d_a4n_fc_lib.R
cp lib_l2d_form3/karst/libs/karst.so keep.so; echo x >> lib_l2d_form3/karst/libs/karst.so; PR; refused "is not the constant" "A7 another library build"; cp keep.so lib_l2d_form3/karst/libs/karst.so
# stage C's and stage 2's gate files do not open this stage
rm -f "${gf}"; for f in log/gate_l2d_a4_cpl_code.txt log/gate_l2d_a4_cpl_main.txt log/gate_l2d_cpl_u4modes.txt log/gate_l2d_cpl_checks.txt log/gate_l2d_a4_new_data.txt; do printf 'PASS\nbuild_sha256=%s\nlabel=%s\ncode_list_sha256=%s\n' "${build}" "${lab}" "$(sha1 "${list}")" > "${f}"; done
PR; refused "is missing or has fewer than four lines" "A8 gate files of stage C, stage 2 and part a do not open this stage"
gate

echo "== B. the protocol file"
calls; run l2d_a4n_fit_submit_Ver2.sh protocol --label "${lab}" --lib "${fx}/lib_alfak_main_4ad82b0"; refused "protocol needs two --lib" "B1 both alfak libraries are needed"
PR; ok '[[ ${st} -eq 0 && -s ${P} ]]' "B2 the protocol file is made"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -5
for p in "${list}" hpc/l2d_a4n_fit_array_task_Ver2.sh R/kn_l2d_a4n_fc_task.R "${t}/tasks_l2d_a4n_fit_mainu4_forms.tsv" "${t}/tasks_l2d_a4n_fc_formsu4.tsv" "${t}/tasks_l2d_a4n_units_source.tsv" \
         "${t}/tasks_l2d_a4n_manifest.tsv" "${t}/tasks_l2d_a4n_fc_manifest.tsv" log/gate_l2d_s6_checks.txt lib_l2d_cpl_code/BUILD.tsv lib_l2d_cpl_rvsim/rvsim/sources.tsv lib_l2d_form3/karst/libs/karst.so "${t}/l2d_a4n_unusable.tsv" "${fx}/lib_alfak_dev_f93b2d2/alfakR/DESCRIPTION"; do
  ok 'grep -qF "  ${p}" "${P}"' "B3 the protocol file names ${p##*/}"
done
PR; refused "never overwritten" "B4 the protocol file is made once"

echo "== C. fit arrays"
for k in first_forms first_u1 first_alfak_dev modes_forms main_forms main_u1 main_alfak_dev; do
  FA "${k}"; went "kn2_l2d_a4n_fit_${k}" "C1 ${k}: submitted and its task runs, without a U4 gate"
done
FA first_alfak_main --lib "${fx}/lib_alfak_main_4ad82b0"; went kn2_l2d_a4n_fit_first_alfak_main "C2 first_alfak_main with its library"
FA main_alfak_main --lib "${fx}/lib_alfak_main_4ad82b0"; went kn2_l2d_a4n_fit_main_alfak_main "C3 main_alfak_main with its library"
FA first_forms
ok 'grep -q -- "--qos=xxlarge --time=12:00:00 --mem=8G .*--array=1-3 .*--job-name=kn2_l2d_a4n_fit_first_forms .*--export=ALL " sbatch_calls.txt && ! grep -q -- "--export=ALL,KN" sbatch_calls.txt && ! grep -q "array=[0-9,-]*%" sbatch_calls.txt' "C4 xxlarge, 12 h, no throttle, no value in --export"
ok '[[ $(grep -c -- "--qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE .*submit_hourly_add_hours.sh [0-9]* 3" sbatch_calls.txt) == 1 ]]' "C5 one add-hours monitor, qos small, 3 days"
ok 'grep -q "kn_rscript R/kn_run2_task.R ${t}/tasks_l2d_a4n_fit_first_forms.tsv 1 | R_LIBS=${fx}/lib_l2d_form3 METHOD=karst PLUGINS=R/kn_l2d_s6_plugins_Ver2.R OUT=${fx}/${rd} DS=${fx}/${rd}/datasets NODES=${fx}/${rd}/truths/truth" rscript_calls.txt' "C6 the task: stage C form plug-in, lib_l2d_form3, data, nodes and fits under the new label"
ok 'grep -q "kn2_l2d_a4n_fit_first_forms" log/L2D_hpc_estimates.md' "C7 the estimate line is written"
FA first_u1; ok 'grep -q "PLUGINS=R/kn_l2d_a4o_plugins_Ver2.R" rscript_calls.txt' "C8 U1 by the U1 plug-in"
FA first_alfak_main; refused "needs exactly one --lib" "C9 alfak-main without its library"
FA first_forms --lib "${fx}/lib_alfak_dev_f93b2d2"; refused "--lib is only for the alfak tables" "C10 --lib on a form table"
touch other_lib_hash; FA first_alfak_dev; refused "is not package E's" "C11 another alfak library hash"; rm other_lib_hash
touch monitor_fails; FA first_u1; ok '[[ ${st} -eq 3 && "${out}" == *"monitor"*"NOT submitted"* ]]' "C12 a failed monitor: exit 3"; rm monitor_fails

echo "== D. the U4 gate"
FA mainu4_forms; refused "is missing or has fewer than four lines" "D1 the U4 fits of the main data sets are refused at submission without the U4 gate"
gate4 U4a:str; sed -i.bak '5s/.*/marks=U9:str/' "${g4}"; FA mainu4_forms; refused "is not marks=" "D2 a U4 gate with a bad marks line"
printf 'PASS\nbuild_sha256=%s\nlabel=%s\ncode_list_sha256=%s\n' "${build}" "${lab}" "$(sha1 "${list}")" > "${g4}"; FA mainu4_forms; refused "is not marks=" "D3 a U4 gate without the fifth line"
gate4; FA mainu4_forms; went kn2_l2d_a4n_fit_mainu4_forms "D4 with the U4 gate (marks=none) they run"
gate4 U4a:str,U4b:m0p25; FA mainu4_forms; went kn2_l2d_a4n_fit_mainu4_forms "D5 with marks of two form:level pairs they run"
# the task itself refuses without the U4 gate
psha="$(sha1 "${P}")"
task() { ( cd "${fx}"; echo "${fx}/hpc/l2d_a4n_fit_array_task_Ver2.sh" > scontrol_command; export SLURM_SUBMIT_DIR="${fx}" SLURM_JOB_ID=9 SLURM_ARRAY_TASK_ID=1 KN_TABLE="${t}/tasks_l2d_a4n_fit_$1.tsv" KN_L2D_LABEL="${lab}" KN_PROTOCOL_SHA="${2:-${psha}}" KN_ARRAY_OFFSET=0 KN_L2D_LIB="${fx}/lib_l2d_form3"; "${BASH}" hpc/l2d_a4n_fit_array_task_Ver2.sh 2>&1 ); }
mv "${g4}" g4.keep; rm -f rscript_calls.txt; out="$(task mainu4_forms)"; st=$?; ok '[[ ${st} -ne 0 && "${out}" == *"U4"* && ! -f rscript_calls.txt ]]' "D6 the task of a U4 row stops without the U4 gate, before R"
rm -f rscript_calls.txt; out="$(task main_forms)"; st=$?; ok '[[ ${st} -eq 0 ]] && grep -q kn_run2_task rscript_calls.txt' "D7 the task of another form row runs without it"; mv g4.keep "${g4}"

echo "== E. refusals"
for l in l2d_cpl_20261220 l2d_a4cpl_20261223 l2d_20261217b l2d_s3_20261218 l2d_a4new_2026122 l2d_a4new_20261224x; do
  calls; run l2d_a4n_fit_submit_Ver2.sh "${t}/tasks_l2d_a4n_fit_first_u1.tsv" --label "${l}" --array 1 --mem 8G --estimate fake; refused "--label must be" "E1 fit array: the label ${l}"
  calls; run l2d_a4n_fc_submit_Ver2.sh "${t}/tasks_l2d_a4n_fc_T.tsv" --label "${l}" --mem 8G --estimate fake "${dlib[@]}"; refused "--label must be" "E2 forecast array: the label ${l}"
  calls; run l2d_a4n_run_job_submit_Ver2.sh --job tables --label "${l}" --mem 8G --estimate fake; refused "--label must be" "E3 job: the label ${l}"
  calls; run l2d_a4n_units_job_submit_Ver2.sh make-units-tasks --fc-label "${l}" --estimate fake; refused "--fc-label must be" "E4 units job: the label ${l}"
done
FA first_u1 --time 12:00:01; refused "above 12:00:00" "E5 12:00:01 (fit)"
FC T --time 13:00:00; refused "above 12:00:00" "E6 13 hours (forecast)"
export KN_SUPERSEDE=1
FA first_u1; refused "KN_SUPERSEDE" "E7 KN_SUPERSEDE (fit)"
FC T; refused "KN_SUPERSEDE" "E8 KN_SUPERSEDE (forecast)"
J --job tables; refused "KN_SUPERSEDE" "E9 KN_SUPERSEDE (job)"
unset KN_SUPERSEDE
FA first_u1 --supersede; refused "not an option" "E10 --supersede"
calls; run l2d_a4n_fit_submit_Ver2.sh "${t}/tasks_l2d_a4n_fit_first_u1.tsv" --label "${lab}" --array 1-3%2 --mem 8G --estimate fake; refused "throttle" "E11 a throttle"
calls; run l2d_a4n_fit_submit_Ver2.sh "${t}/tasks_l2d_a4n_fit_first_u1.tsv" --label "${lab}" --array 1 --mem 8G; refused "--estimate TEXT is required" "E12 no estimate"
FA first_u1 --mem 7G; refused "not a tier" "E13 no memory tier"
FA first_u1 --final; refused "--final only" "E14 --final below 1000G"
cp "${t}/tasks_l2d_a4n_fit_first_u1.tsv" keep.tsv; echo changed >> "${t}/tasks_l2d_a4n_fit_first_u1.tsv"
FA first_u1; refused "is not the manifest's" "E15 a changed table (manifest)"
FA main_u1; refused "missing or changed" "E16 a changed file of the protocol"
rm -f rscript_calls.txt; out="$(task main_forms)"; st=$?; ok '[[ ${st} -ne 0 && "${out}" == *"missing or changed"* && ! -f rscript_calls.txt ]]' "E17 the task stops on a changed protocol file"
cp keep.tsv "${t}/tasks_l2d_a4n_fit_first_u1.tsv"
rm -f rscript_calls.txt; out="$(task main_forms "$(printf '%064d' 1)")"; st=$?; ok '[[ ${st} -ne 0 && "${out}" == *"is not the protocol file of this submission"* && ! -f rscript_calls.txt ]]' "E18 the task stops on another protocol sha256"
echo 4 > r_fails; FA first_u1 --array 1 --mem 1000G --final; ok '[[ $(jx kn2_l2d_a4n_fit_first_u1) == 4 && -s ${rd}/failed/final_memory_failed.tsv ]]' "E19 out of memory at 1000G with --final: a row in the final list, exit kept"; rm r_fails

echo "== F. forecasts"
FC T; went kn2_l2d_a4n_fc_T "F1 T: preparation job, then the array, its task runs"
ok 'grep -q "kn_rscript R/kn_l2d_a4n_fc_task.R ${t}/tasks_l2d_a4n_fc_T.tsv 1 | R_LIBS=${fx}/lib_alfak_dev_f93b2d2 METHOD=ref_true_landscape PLUGINS=R/kn_l2d_a4n_fc_plugins.R OUT= DS= NODES= FCOUT=${fx}/${rd} A4OUT= CPL=${fx}/lib_l2d_cpl_code KNLIB=${fx}/lib_l2d_cpl_rvsim" rscript_calls.txt' "F2 T task: the patched simulators, one root (the new label)"
ok 'grep -q "kn_l2d_a4n_fc_task.R --code-hash forecast ref_true_landscape R/kn_l2d_a4n_fc_plugins.R .*CPL=${fx}/lib_l2d_cpl_code KNLIB=${fx}/lib_l2d_cpl_rvsim" rscript_calls.txt' "F3 T preparation: code hash with the patched code"
ok '[[ $(grep -c -- "--qos=small" sbatch_calls.txt) == 2 ]]' "F4 one monitor for the preparation job and one for the array"
FC forms; went kn2_l2d_a4n_fc_forms "F5 forms U0 to U3 without a U4 gate"
ok 'grep -q "fc_task.R ${t}/tasks_l2d_a4n_fc_forms.tsv 1 | .* METHOD=karst .* CPL= KNLIB=" rscript_calls.txt' "F6 a forecast of a fit: no patched code"
FC alfak_dev; went kn2_l2d_a4n_fc_alfak_dev "F7 alfak_dev"
FC alfak_main; went kn2_l2d_a4n_fc_alfak_main "F8 alfak_main"
mv "${g4}" g4.keep; FC formsu4; refused "is missing or has fewer than four lines" "F9 U4a and U4b forecasts are refused at submission without the U4 gate"
psha="$(sha1 "${P}")"
fctask() { ( cd "${fx}"; echo "${fx}/hpc/l2d_a4n_fc_array_task_Ver2.sh" > scontrol_command; export SLURM_SUBMIT_DIR="${fx}" SLURM_JOB_ID=9 SLURM_ARRAY_TASK_ID=1 KN_TABLE="${t}/tasks_l2d_a4n_fc_$1.tsv" KN_L2D_LABEL="${lab}" KN_PROTOCOL_SHA="${psha}" KN_RUN2_METHOD="$2" KN_RUN2_LIBS="${fx}/lib_alfak_dev_f93b2d2"; "${BASH}" hpc/l2d_a4n_fc_array_task_Ver2.sh 2>&1 ); }
rm -f rscript_calls.txt; out="$(fctask formsu4 karst)"; st=$?; ok '[[ ${st} -ne 0 && "${out}" == *"U4"* && ! -f rscript_calls.txt ]]' "F10 the task of a U4 forecast stops without the U4 gate, before R"
rm -f rscript_calls.txt; out="$(fctask forms karst)"; st=$?; ok '[[ ${st} -eq 0 ]] && grep -q fc_task rscript_calls.txt' "F11 the task of a U0 to U3 forecast runs without it"
mv g4.keep "${g4}"; FC formsu4; went kn2_l2d_a4n_fc_formsu4 "F12 with the U4 gate they run"
rm -f rscript_calls.txt; out="$(fctask forms alfak-dev)"; st=$?; ok '[[ ${st} -ne 0 && "${out}" == *"does not belong to"* && ! -f rscript_calls.txt ]]' "F13 a method that is not the table's"
FC N; refused "has not been classified" "F14 N is refused before T's table is classified"
cls tasks_l2d_a4n_fc_T fc 20261224T100000; FC N; refused "did not finish" "F15 a classification that did not finish does not count"
cls tasks_l2d_a4n_fc_T fc 20261224T100000 PASS; FC N; went kn2_l2d_a4n_fc_N "F16 N after T's classification passed"
cls tasks_l2d_a4n_fc_T fc 20261224T110000 STOP; FC N; refused "is STOP, not PASS" "F16b an older pass followed by a STOP does not pass"
cls tasks_l2d_a4n_fc_T fc 20261224T120000 PENDING; FC N; refused "is PENDING, not PASS" "F16c nor one followed by PENDING"
cls tasks_l2d_a4n_fc_T fc 20261224T130000; FC N; refused "did not finish" "F16d nor one followed by an unfinished attempt"
cls tasks_l2d_a4n_fc_T fc 20261224T140000 PASS; FC N; went kn2_l2d_a4n_fc_N "F16e a newer pass counts again"
calls; run l2d_a4n_fc_submit_Ver2.sh "${t}/tasks_l2d_a4n_fc_T.tsv" --label "${lab}" --mem 8G --estimate fake --lib "${fx}/lib_alfak_main_4ad82b0"; refused "lib_alfak_dev_f93b2d2" "F17 a forecast takes the engine library alone"
FC T --list 1-2; went kn2_l2d_a4n_fc_T "F18 a list of tasks"
ok 'grep -q -- "--array=1-2 " sbatch_calls.txt' "F19 its array list"
# the wait limit: the preparation job is still in the queue, nothing is submitted, the printed command goes on
touch squeue_running do_not_run; FC forms; ok '[[ ${st} -eq 4 && "${out}" == *"to go on:"* ]] && ! grep -q -- "--array=" sbatch_calls.txt' "F20 the wait limit: exit 4, no array"
go="$(echo "${out}" | sed -n 's/.*to go on: \(.*\)$/\1/p' | head -1)"; prepdir="$(echo "${go}" | sed -n 's/.*--prep-dir \([^ ]*\).*/\1/p')"; pj="$(echo "${go}" | sed -n 's/.*--prep-job \([0-9]*\).*/\1/p')"
rm -f squeue_running do_not_run
( export SLURM_SUBMIT_DIR="${fx}" SLURM_JOB_ID="${pj}" KN_PREP_TABLE="${t}/tasks_l2d_a4n_fc_forms.tsv" KN_PREP_METHOD=karst KN_PREP_LIST="" KN_PREP_DIR="${fx}/${prepdir}" KN_PREP_OWN="R/kn_run2_lib.R"; "${BASH}" hpc/l2d_a4n_fc_prep.sh >/dev/null 2>&1 )
calls; out="$(eval "${BASH} ${go#bash }" 2>&1)"; st=$?; went kn2_l2d_a4n_fc_forms "F21 the printed command goes on with that preparation"
calls; out="$(eval "${BASH} ${go#bash }" 2>&1)"; st=$?; refused "already submitted" "F22 one preparation serves one array"

echo "== G. jobs"
J --job tables; went kn2_l2d_a4n_tables "G1 the tables job (fits gate, no protocol file needed)"
ok 'grep -q "kn_rscript R/kn_l2d_a4n_fit_tables_Ver2.R tables --l2d-root ${rd} | R_LIBS=${fx}/lib_l2d_form3" rscript_calls.txt' "G2 its R call"
printf '1001\t%s\tarray\t%s\t0\t1-3\t3\n' now "${t}/tasks_l2d_a4n_fit_first_u1.tsv" > log/L2d_a4/jobs.tsv
printf '1001\t%s\tarray\t%s\t0\t1-3\t3\n' now "${t}/tasks_l2d_a4n_fc_T.tsv" > log/L2d_a4/fc_jobs.tsv
J --job fit_classify --table "${t}/tasks_l2d_a4n_fit_first_u1.tsv"; went kn2_l2d_a4n_fit_classify "G3 fit_classify"
ok 'grep -q "kn_l2d_a4n_checks_Ver2.R fit_classify --l2d-root ${rd} --tasks ${t}/tasks_l2d_a4n_fit_first_u1.tsv --states ${rd}/usage/tasks_l2d_a4n_fit_first_u1__.*__states.txt --jobs ${rd}/usage/.*__jobs.txt" rscript_calls.txt' "G4 its R call with the sacct files"
J --job fc_classify --table "${t}/tasks_l2d_a4n_fc_T.tsv"; went kn2_l2d_a4n_fc_classify "G5 fc_classify"
J --job fit_classify --table "${t}/tasks_l2d_a4n_fit_main_u1.tsv"; refused "no array of" "G6 a table with no array in the job list"
J --job start_check; went kn2_l2d_a4n_start_check "G7 start_check"
J --job perfc; went kn2_l2d_a4n_perfc "G8 perfc"
J --job refcheck; went kn2_l2d_a4n_refcheck "G9 refcheck reading 1"
printf 'x\n' > "${t}/rows.txt"; printf 'node\tkind\n' > "${t}/kinds.tsv"
J --job refcheck_kinds --rows-file "${t}/rows.txt" --node-kinds "${t}/kinds.tsv"; went kn2_l2d_a4n_refcheck_kinds "G10 refcheck_kinds"
ok 'grep -q "kn_l2d_a4n_refcheck_Ver2.R --l2d-root ${rd} --tag kinds --rows-file ${t}/rows.txt --node-kinds ${t}/kinds.tsv" rscript_calls.txt' "G11 its R call"
J --job refcheck_eval --rows-file "${t}/rows.txt" --constraint "avx512&x1"; went kn2_l2d_a4n_refcheck_eval "G12 refcheck_eval on a node of a kind"
ok 'grep -q -- "--constraint=avx512&x1 " sbatch_calls.txt && grep -q "eval-only --rows-file ${t}/rows.txt | .*CPL=${fx}/lib_l2d_cpl_code KNLIB=${fx}/lib_l2d_cpl_rvsim" rscript_calls.txt' "G13 its constraint and patched simulators"
J --job refcheck_eval --rows-file "${t}/rows.txt"; refused "needs --rows-file and --constraint" "G14 an evaluation without a constraint"
J --job refcheck_second --rows-file "${t}/rows.txt" --node-kinds "${t}/kinds.tsv"; went kn2_l2d_a4n_refcheck_second "G15 refcheck_second"
J --job refcheck_collect; went kn2_l2d_a4n_refcheck_collect "G16 refcheck_collect"
J --job refcheck_kinds --rows-file /etc/hosts --node-kinds "${t}/kinds.tsv"; refused "relative paths" "G17 an absolute rows file"
J --job perfc --table "${t}/tasks_l2d_a4n_fc_T.tsv"; refused "takes no --table" "G18 a table where none belongs"
rm "${gf}"; J --job perfc; refused "is missing or has fewer" "G19 jobs need the fits gate"; gate
mv "${P}" P.keep; J --job perfc; refused "is missing (the protocol mode" "G20 jobs need the protocol file"; mv P.keep "${P}"

echo "== H. unit records"
U() { calls; run l2d_a4n_units_job_submit_Ver2.sh "$@" --fc-label "${lab}" --estimate fake; }
U make-units-tasks; refused "is missing or has fewer than four lines" "H1 the unit step needs its own gate (the fits gate does not open it)"
printf 'PASS\nbuild_sha256=%s\nlabel=%s\ncode_list_sha256=%s\n' "${build}" "${lab}" "$(sha1 "${list}")" > "${gu}"; U make-units-tasks; refused "line 4 of" "H2 a units gate that names the run code list"
printf 'PASS\nlabel=%s\ncode_list_sha256=%s\n' "${lab}" "$(sha1 "${ulist}")" > log/gate_l2d_a4_cpl_units_code.txt; rm -f "${gu}"; U make-units-tasks; refused "is missing or has fewer" "H3 stage 2's units gate does not open it"
gateu; U make-units-tasks; went kn2_l2d_a4n_units_make_units_tasks "H4 the units table job"
ok 'grep -q "kn_l2d_a4n_units.R make-tasks --l2d-root ${rd}" rscript_calls.txt' "H5 its R call"
echo "made up units" > "${t}/tasks_l2d_a4n_units.tsv"
U make-units-tasks; went kn2_l2d_a4n_units_make_units_tasks "H5b a units table without its manifest (a run that died) can be made again"
printf 'role\tfile\tsha256\noutput\ttables/tasks_l2d_a4n_units.tsv\t%s\ntasks\t4\t\n' "$(sha1 "${t}/tasks_l2d_a4n_units.tsv")" > "${t}/tasks_l2d_a4n_units_manifest.tsv"
US() { calls; run l2d_a4n_units_submit_Ver2.sh "${t}/tasks_l2d_a4n_units.tsv" --fc-label "${lab}" --mem 8G --units-tag u1 --estimate fake "$@"; }
rm -f "${rd}/failed/"*; US; refused "has not been classified" "H6 unit records only after every forecast table is classified"
for k in T N forms formsu4 alfak_dev; do cls "tasks_l2d_a4n_fc_${k}" fc 20261224T100000 PASS; done
US; refused "tasks_l2d_a4n_fc_alfak_main has not been classified" "H7 one table missing is refused"
cls tasks_l2d_a4n_fc_alfak_main fc 20261224T100000 PASS; cls tasks_l2d_a4n_fc_forms fc 20261224T110000 STOP
US; refused "tasks_l2d_a4n_fc_forms is STOP" "H7b one newest classification that stops is refused"
cls tasks_l2d_a4n_fc_forms fc 20261224T120000 PASS
US; went kn2_l2d_a4n_units "H8 the unit array, its task runs"
ok 'grep -q "kn_l2d_a4n_units.R ${t}/tasks_l2d_a4n_units.tsv 1 | .*A4OUT=${fx}/${rd}" rscript_calls.txt' "H9 its R call"
ok '[[ -s ${rd}/protocol_sha256_a4u_u1.txt ]] && grep -q "R/kn_l2d_a4n_units.R" ${rd}/protocol_sha256_a4u_u1.txt && grep -q "tasks_l2d_a4n_units_source.tsv" ${rd}/protocol_sha256_a4u_u1.txt' "H10 the unit protocol names the code and the source table"
mkdir -p "${rd}/a4_units_u1"
U make-units-tasks; refused "table and its manifest exist" "H10b with the manifest the units table is made once"
U states --units-tag u1 --states-tag s1; went kn2_l2d_a4n_units_states "H11 the state count job"
ok 'grep -q "kn_l2d_a4n_states.R --l2d-root ${rd} --units-tag u1 --table ${t}/tasks_l2d_a4n_units.tsv --states-tag s1" rscript_calls.txt' "H12 its R call"
U states --units-tag u1 --states-tag x; refused "needs --units-tag uN and --states-tag sN" "H13 a bad states tag"
calls; run l2d_a4n_units_job_submit_Ver2.sh rows --fc-label "${lab}" --estimate fake; refused "MODE rows" "H14 the rows job is not run for new seeds"

echo "== I. the accept file for a STOP that stands (fix round 1, audit S2)"
ac=log/gate_l2d_a4_new_accept.txt
end_of() { echo "${rd}/failed/tasks_l2d_a4n_fc_$1__$2__fc_end.txt"; }
stop_end() { printf 'STOP\npending=%s\n' "${2:-0}" > "$(end_of "$1" "$3")"; }        # TAG PENDING STAMP, on an attempt that cls made
accept() { local lb="${lab}" p; [[ "$1" == --label ]] && { lb="$2"; shift 2; }; { printf 'PASS\nlabel=%s\ncode_list_sha256=%s\n' "${lb}" "$(sha1 "${list}")"; for p in "$@"; do printf 'accept=%s\n' "${p}"; done; } > "${ac}"; }
item() { echo "tasks_l2d_a4n_fc_$1__$2 $(sha1 "$(end_of "$1" "$2")")"; }
rm -f "${rd}/failed/"*
cls tasks_l2d_a4n_fc_T fc 20261224T200000 STOP; stop_end T 0 20261224T200000
rm -f "${ac}"; FC N; refused "is STOP, not PASS" "I1 a STOP without the accept file: refused, as before"
accept "$(item T 20261224T200000)"; FC N; went kn2_l2d_a4n_fc_N "I2 the accepted STOP of T lets N be submitted"
ok '[[ "${out}" == *"ACCEPTED STOP: the classification tasks_l2d_a4n_fc_T__20261224T200000"* ]] && cat log/L2d_a4/submissions/*__a4n_fc_N.txt | grep -q "^## ACCEPTED STOP: the classification tasks_l2d_a4n_fc_T__20261224T200000"' "I3 its use is printed and kept in the submission's log"
accept "tasks_l2d_a4n_fc_T__20261224T190000 $(sha1 "$(end_of T 20261224T200000)")"; FC N; refused "is STOP, not PASS" "I4 the wrong stamp"
accept "tasks_l2d_a4n_fc_T__20261224T200000 $(printf '%064d' 1)"; FC N; refused "is STOP, not PASS" "I5 the wrong sha256"
accept --label l2d_a4new_20261225 "$(item T 20261224T200000)"; FC N; refused "is STOP, not PASS" "I6 the file of another label"
accept "$(item T 20261224T200000)"; sed -i.bak '1s/PASS/FAIL/' "${ac}"; FC N; refused "is STOP, not PASS" "I7 a file whose line 1 is not PASS"
accept "$(item T 20261224T200000)"; sed -i.bak "3s/=.*/=$(printf '%064d' 1)/" "${ac}"; FC N; refused "is STOP, not PASS" "I8 a file of another code list"
cls tasks_l2d_a4n_fc_T fc 20261224T210000 STOP; stop_end T 0 20261224T210000
accept "$(item T 20261224T200000)"; FC N; refused "is STOP, not PASS" "I9 a newer attempt after the accepted one"
cls tasks_l2d_a4n_fc_T fc 20261224T220000 PENDING; accept "tasks_l2d_a4n_fc_T__20261224T220000 $(sha1 "$(end_of T 20261224T220000)")"; FC N; refused "is PENDING, not PASS" "I10 a pending attempt is never accepted"
cls tasks_l2d_a4n_fc_T fc 20261224T230000 STOP; stop_end T 3 20261224T230000; accept "$(item T 20261224T230000)"; FC N; refused "is STOP, not PASS" "I11 nor a STOP that still has pending rows"
cls tasks_l2d_a4n_fc_T fc 20261224T233000; accept "tasks_l2d_a4n_fc_T__20261224T233000 $(printf '%064d' 1)"; FC N; refused "did not finish" "I12 nor an unfinished attempt"
# the unit records: two tables stop, each needs its own line
rm -f "${rd}/failed/"*
for k in T N formsu4 alfak_dev; do cls "tasks_l2d_a4n_fc_${k}" fc 20261224T100000 PASS; done
for k in forms alfak_main; do cls "tasks_l2d_a4n_fc_${k}" fc 20261224T100000 STOP; stop_end "${k}" 0 20261224T100000; done
rm -f "${ac}"; US; refused "is STOP, not PASS" "I13 unit records after a STOP: refused"
accept "$(item forms 20261224T100000)"; US; refused "tasks_l2d_a4n_fc_alfak_main is STOP" "I14 one of two accepted is not enough"
accept "$(item forms 20261224T100000)" "$(item alfak_main 20261224T100000)"; US --list 1-2; went kn2_l2d_a4n_units "I15 both accepted: the unit array"
ok '[[ $(cat log/L2d_a4/submissions/*__a4n_units.txt | grep -c "^## ACCEPTED STOP: ") == 2 ]] && cat log/L2d_a4/submissions/*__a4n_units.txt | grep -q "^## ACCEPTED STOP: the classification tasks_l2d_a4n_fc_alfak_main__20261224T100000"' "I16 both uses are in the submission's log"
rm -f "${ac}"

echo "== J. the gates with the extra lines of the main session"
rm -f "${rd}/failed/"*
gate4; printf 'start_check=20261224T101500 NOTICE: a form and level misses the start check; tell Tao and go on (amendment 2.9)\n' >> "${g4}"; FA mainu4_forms; went kn2_l2d_a4n_fit_mainu4_forms "J1 the U4 gate with the line of the start check after its five lines"
for k in T N forms formsu4 alfak_dev alfak_main; do cls "tasks_l2d_a4n_fc_${k}" fc 20261224T100000 PASS; done
gateu; printf 'perfc=20261224T120000 PASS\nrefcheck_collect=20261224T130000 PASS\n' >> "${gu}"; US --list 1-3; went kn2_l2d_a4n_units "J2 the units gate with the lines of the per-forecast check and of collect after its four lines"
gateu

echo "== K. the records job"
printf '1001\t%s\tarray\t%s\t0\t1-3\t3\n' now "${t}/tasks_l2d_a4n_fit_first_u1.tsv" > log/L2d_a4/jobs.tsv
printf '1001\t%s\tarray\t%s\t0\t1-3\t3\n' now "${t}/tasks_l2d_a4n_fc_T.tsv" > log/L2d_a4/fc_jobs.tsv
J --job records --table "${t}/tasks_l2d_a4n_fit_first_u1.tsv" --list 1,3-4; went kn2_l2d_a4n_records "K1 records of a fit table"
ok 'grep -q "kn_l2d_a4n_checks_Ver2.R records --l2d-root ${rd} --tasks ${t}/tasks_l2d_a4n_fit_first_u1.tsv --list 1,3-4 --states ${rd}/usage/tasks_l2d_a4n_fit_first_u1__.*__states.txt --jobs ${rd}/usage/.*__jobs.txt" rscript_calls.txt' "K2 its R call"
J --job records --table "${t}/tasks_l2d_a4n_fc_T.tsv" --list 1; went kn2_l2d_a4n_records "K3 records of a forecast table (its own job list)"
J --job records --table "${t}/tasks_l2d_a4n_fit_first_u1.tsv"; refused "needs --list" "K4 records without a list"
J --job records --list 1; refused "needs --table" "K5 records without a table"
J --job records --table "${t}/tasks_l2d_a4n_fit_first_u1.tsv" --list '1;x'; refused "needs --list" "K6 a list that is not numbers"
J --job perfc --list 1; refused "only records takes --list" "K7 --list elsewhere"

echo
echo "l2d_a4n_run_fake_sbatch_Ver2: ${n_ok} passed, ${fails} failed"
[[ ${fails} -eq 0 ]]
