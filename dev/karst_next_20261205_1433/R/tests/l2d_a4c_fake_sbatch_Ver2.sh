#!/usr/bin/env bash
# L2D-A4c fix1 (begin)
# Second version (fix round L2D_A4_2.1a_fix): the _Ver2 scripts and the code list v2; section H: the row list (M1), the wait (remark 1); the sacct files of the timing job (S6).
#   bash R/tests/l2d_a4c_fake_sbatch_Ver2.sh [FIXTURE_DIR]
# L2D-A4c fix1 (end)
# l2d_a4c_fake_sbatch_Ver1.sh -- the shell scripts hpc/l2d_a4c_*.sh (line L2d, amendment 4, stage 2) run end to end against a FAKE sbatch, sacct, squeue and scontrol, on the Mac, in a fixture folder.
# A new test in the style of R/tests/l2d_a4o_fake_sbatch_Ver2.sh.
#   bash R/tests/l2d_a4c_fake_sbatch_Ver1.sh [FIXTURE_DIR]      (default: <tmp>/l2d_a4c_fake_e2e; nothing is written into the study)
# What is real: the hpc/l2d_a4c_*.sh scripts, scripts/kn_static_check.sh, R/kn_split_guard_check.R. Only files of the code list are copied (no folder is listed).
# What is faked: sbatch (records its arguments and runs the job script at once with the --export variables), sacct, squeue, scontrol, the add-hours monitor, hpc/env.sh (kn_rscript runs only the real
#   split-guard check; code hash, task list and array pieces are fixed text; every other R call is recorded and not run). No engine, no data set and no table of the study is read. The build constant
#   is replaced, in the fixture's copy of hpc/l2d_a4c_settings.sh only, by the hash of a made-up library folder, and the login node's wait for a preparation job (600 s) by 2 s: the study's script
#   is not changed and takes no such setting from the environment.
# Exit 0 when every check below holds, 1 otherwise.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fx="${1:-${TMPDIR:-/tmp}/l2d_a4c_fake_e2e}"; rm -rf "${fx}"; mkdir -p "${fx}/log" "${fx}/bin" "${fx}/userhome"
fx="$(cd "${fx}" && pwd -P)"
sha() { shasum -a 256 "$@"; }
sha1() { sha "$1" | awk '{ print $1 }'; }
fails=0; n_ok=0
ok() { if eval "$1"; then echo "PASS $2"; n_ok=$((n_ok + 1)); else echo "FAIL $2"; fails=$((fails + 1)); fi; }
# L2D-A4c fix1 (begin)
list=results_local/l2d_a4_dev/code_set_a4c_run_v2.txt
# L2D-A4c fix1 (end)
[[ -s "${here}/${list}" ]] || { echo "FAIL the code list is missing"; exit 1; }
n_listed=0
while read -r h p; do mkdir -p "${fx}/$(dirname "${p}")"; cp -p "${here}/${p}" "${fx}/${p}" || exit 1; [[ "$(sha1 "${fx}/${p}")" == "${h}" ]] || { echo "FAIL ${p} differs from the code list"; exit 1; }; n_listed=$((n_listed + 1)); done < "${here}/${list}"
mkdir -p "${fx}/isolation"; cp "${here}/isolation/SEALED.tsv" "${fx}/isolation/SEALED.tsv"
ok '[[ ${n_listed} -gt 40 ]]' "0 the fixture holds the ${n_listed} files of the code list, each equal to it"
# ---- made-up libraries and the constant
lib="${fx}/lib_l2d_form3/karst"; mkdir -p "${lib}/R" "${lib}/libs"; echo "Package: karst" > "${lib}/DESCRIPTION"; echo rdb > "${lib}/R/karst.rdb"; echo rdx > "${lib}/R/karst.rdx"; echo so > "${lib}/libs/karst.so"
B="$(cd "${lib}" && sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | sha | awk '{ print $1 }')"
for d in lib_alfak_dev_f93b2d2 lib_alfak_main_4ad82b0; do mkdir -p "${fx}/${d}/alfakR/R"; echo "Package: alfakR" > "${fx}/${d}/alfakR/DESCRIPTION"; echo "${d}" > "${fx}/${d}/alfakR/R/alfakR.rdb"; done
mkdir -p "${fx}/lib_l2d_cpl_code/sim/landscape" "${fx}/lib_l2d_cpl_rvsim/rvsim"
for f in BUILD.tsv sim/sim_api.R sim/landscape/kn_landscape.R sim/landscape/landscape.R; do echo "# made up" > "${fx}/lib_l2d_cpl_code/${f}"; done; echo "made up" > "${fx}/lib_l2d_cpl_rvsim/rvsim/sources.tsv"
S="${fx}/hpc/l2d_a4c_settings.sh"; sed -e "s|^l2d_a4c_build_const=.*|l2d_a4c_build_const='${B}'|" -e "s|^l2d_a4c_prep_wait_s=.*|l2d_a4c_prep_wait_s=2|" "${here}/hpc/l2d_a4c_settings.sh" > "${S}"
ok '[[ "$(diff "${here}/hpc/l2d_a4c_settings.sh" "${S}" | grep -c "^>")" == 2 ]]' "0 the fixture's settings differ from the study's in the build constant and the login-node wait only"
ok 'grep -qx "l2d_a4c_prep_wait_s=600" "${here}/hpc/l2d_a4c_settings.sh"' "0 the study's login-node wait is 600 s"
# ---- the fake environment
cat > "${fx}/hpc/env.sh" <<'EOF'
KN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"; KN_OUT="${KN_DIR}/results"; KN_EXCLUDE=none
kn_load_hpc() { :; }; kn_verify_sif() { :; }
kn_rscript() {
  echo "kn_rscript $* | LIBS=${APPTAINERENV_R_LIBS:-} METHOD=${APPTAINERENV_KN_RUN2_METHOD:-} PLUGINS=${APPTAINERENV_KN_RUN2_PLUGINS:-} OUT=${APPTAINERENV_KN_RUN2_OUT:-} DS=${APPTAINERENV_KN_RUN2_DATASETS:-} NODES=${APPTAINERENV_KN_RUN2_NODES:-} FCOUT=${APPTAINERENV_KN_L2D_A4C_OUT:-} STAGEC=${APPTAINERENV_KN_L2D_A4C_STAGEC:-} CPL=${APPTAINERENV_KN_CPL_CODE:-} KNLIB=${KN_LIB:-} TEST=${KN_L2D_TEST:-}${APPTAINERENV_KN_L2D_TEST:-}" >> "${KN_DIR}/rscript_calls.txt"
  local h; h="$(printf '%064d' 7)"
  case "$1" in
    R/kn_run2_code_hash.R) printf '%s\nrunner %s\nmethod %s\nlibrary %s\ncode_file R/kn_e2_lib.R\n' "${h}" "${h}" "${h}" "${FAKE_LIBHASH:-${h}}" ;;
    R/kn_l2d_a4c_fc_task.R) if [[ "${2:-}" == --code-hash ]]; then printf '%s\nrunner %s\nmethod %s\nlibrary %s\ncode_file R/kn_l2d_a4c_fc_lib.R\n' "${h}" "${h}" "${h}" "${h}"; fi ;;
    R/kn_e4_task_list.R) printf 'n_rows 3\nall 1-3\n' ;;
# L2D-A4c fix1 (begin)
    R/kn_run2_arrays.R) if [[ -f "${KN_DIR}/other_pieces" ]]; then printf '0\t1,2\t2\n'; else printf '0\t%s\t%s\n' "$2" "$(local IFS=,; for p in $2; do if [[ "$p" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "$p"; fi; done | wc -l | tr -d ' ')"; fi ;;
# L2D-A4c fix1 (end)
    R/kn_split_guard_check.R) (cd "${KN_DIR}" && R_LIBS= Rscript --vanilla "$@") ;;
    *) : ;;
  esac
}
EOF
cat > "${fx}/bin/sbatch" <<'EOF'
#!/usr/bin/env bash
fxd="$(cd "$(dirname "$0")/.." && pwd -P)"; n=$(( $(cat "${fxd}/jobid.txt" 2>/dev/null || echo 1000) + 1 )); echo "${n}" > "${fxd}/jobid.txt"
echo "sbatch $*" >> "${fxd}/sbatch_calls.txt"; echo "${n} sbatch $*" >> "${fxd}/all_sbatch.txt"
exp=""; script=""; array=""; name=""
for a in "$@"; do case "$a" in --export=*) exp="${a#--export=}" ;; --array=*) array="${a#--array=}" ;; --job-name=*) name="${a#--job-name=}" ;; --*) ;; *) [[ -z "$script" ]] && script="$a" ;; esac; done
if [[ "$script" == */submit_hourly_add_hours.sh ]]; then echo "${n}"; exit 0; fi
# L2D-A4c fix1 (begin)
declare -p exp script array name > "${fxd}/jobenv_${n}"; export -p | grep -E "^declare -x KN_" > "${fxd}/jobexport_${n}" || true
# L2D-A4c fix1 (end)
# hold_prep: a preparation job is not run now (it stays `pending` until the test runs bin/runjob)
[[ -f "${fxd}/hold_prep" && "${name}" == *_fc_prep ]] || "${BASH_BIN}" "${fxd}/bin/runjob" "${n}"
echo "${n}"
EOF
cat > "${fx}/bin/runjob" <<'EOF'
#!/usr/bin/env bash
# L2D-A4c fix1 (begin)
fxd="$(cd "$(dirname "$0")/.." && pwd -P)"; n="$1"; source "${fxd}/jobenv_${n}"; source "${fxd}/jobexport_${n}"
# L2D-A4c fix1 (end)
echo "${script}" > "${fxd}/current_cmd.txt"
( cd "${fxd}"
  IFS=',' read -r -a kv <<< "${exp}"
# L2D-A4c fix1 (begin)
  for p in "${kv[@]}"; do [[ "$p" == *=* ]] && export "${p%%=*}=${p#*=}"; done
  if [[ -f "${fxd}/cut_list" && "${name}" == *_fc_prep ]]; then export KN_PREP_LIST="${KN_PREP_LIST%%,*}"; fi      # what sbatch did to a comma inside --export
# L2D-A4c fix1 (end)
  export SLURM_SUBMIT_DIR="${fxd}" SLURM_JOB_ID="${n}"; [[ -n "${array}" ]] && export SLURM_ARRAY_TASK_ID=1 SLURM_ARRAY_JOB_ID="${n}"
  "${BASH_BIN}" "${script}" > "${fxd}/job_${n}_${name}.out" 2> "${fxd}/job_${n}_${name}.err"; echo "$?" > "${fxd}/job_${n}_${name}.exit" )
EOF
# squeue: `queued` holds the number of looks that still see the job; `squeue_fails` makes it fail, as for an id that has left the queue
cat > "${fx}/bin/squeue" <<'EOF'
#!/usr/bin/env bash
fxd="$(cd "$(dirname "$0")/.." && pwd -P)"
[[ ! -f "${fxd}/squeue_fails" ]] || { echo "slurm_load_jobs error: Invalid job id specified" >&2; exit 1; }
k="$(cat "${fxd}/queued" 2>/dev/null || echo 0)"
if (( k > 0 )); then echo "$(( k - 1 ))" > "${fxd}/queued"; echo "1 pending"; fi
EOF
# sacct: `acct_state` and `acct_exit` replace the state and exit code of a job
cat > "${fx}/bin/sacct" <<'EOF'
#!/usr/bin/env bash
fxd="$(cd "$(dirname "$0")/.." && pwd -P)"
case "$*" in
  *--format=State*) cat "${fxd}/acct_state" 2>/dev/null || echo COMPLETED ;;
  *--format=ExitCode*) cat "${fxd}/acct_exit" 2>/dev/null || echo "0:0" ;;
  *) echo "1001_1|COMPLETED|16G|0:0" ;;
esac
EOF
printf '#!/usr/bin/env bash\necho "JobId=1 Command=$(cat "$(dirname "$0")/../current_cmd.txt")"\n' > "${fx}/bin/scontrol"
printf '#!/usr/bin/env bash\nshasum -a 256 "$@"\n' > "${fx}/bin/sha256sum"; chmod +x "${fx}/bin/"*
printf '#!/usr/bin/env bash\n:\n' > "${fx}/userhome/submit_hourly_add_hours.sh"
export PATH="${fx}/bin:${PATH}" HOME="${fx}/userhome" BASH_BIN="${BASH}"
unset KN_SUPERSEDE SLURM_JOB_ID SLURM_SUBMIT_DIR
cd "${fx}"
lab=l2d_a4cpl_20261223; root="results_hpc/l2d/${lab}"; t="${root}/tables"; C="results_hpc/l2d/l2d_cpl_20261220"; S3="results_hpc/l2d/l2d_s3_20261218"
mkdir -p "${t}" "${C}/tables" "${C}/datasets" "${C}/truths/truth" "${S3}/tables" results/datasets results/run2/truths/truth
# stage C's and stage 3's tables, and the manifest of the fit tables that records them
for f in l2d_cpl_manifest.tsv l2d_cpl_datasets.tsv l2d_cpl_populations.tsv tasks_l2d_cpl_fc_manifest.tsv tasks_l2d_cpl_fc_check.tsv; do echo "made up ${f}" > "${C}/tables/${f}"; done
echo "made up s3" > "${S3}/tables/tasks_l2d_check.tsv"
tt() { printf 'task\trow_id\n1\tx\n2\ty\n3\tz\n' > "${t}/$1"; }
for k in check timing main; do for m in u1 alfak_dev alfak_main; do tt "tasks_l2d_a4c_fit_${k}_${m}.tsv"; done; done
for k in check_alfak_dev check_alfak_main check_neutral rerun_check_neutral timing_u1 timing_alfak_dev timing_alfak_main timing_neutral main_forms main_alfak_dev main_alfak_main main_neutral probe; do tt "tasks_l2d_a4c_fc_${k}.tsv"; done
mf() { local out="$1" f; shift; { printf 'role\tfile\tsha256\n'; for f in "$@"; do printf 'output\ttables/%s\t%s\n' "${f}" "$(sha1 "${t}/${f}")"; done
  if [[ "${out}" == run2_tables_manifest.tsv ]]; then for f in "${C}/tables/l2d_cpl_manifest.tsv" "${C}/tables/l2d_cpl_datasets.tsv" "${C}/tables/l2d_cpl_populations.tsv" "${C}/tables/tasks_l2d_cpl_fc_manifest.tsv" "${C}/tables/tasks_l2d_cpl_fc_check.tsv" "${S3}/tables/tasks_l2d_check.tsv"; do printf 'input\t%s\t%s\n' "${fx}/${f}" "$(sha1 "${f}")"; done; fi; } > "${t}/${out}"; }
fit_names=(); for k in check timing main; do for m in u1 alfak_dev alfak_main; do fit_names+=("tasks_l2d_a4c_fit_${k}_${m}.tsv"); done; done
mf run2_tables_manifest.tsv "${fit_names[@]}"
fc_names=(); for k in check_alfak_dev check_alfak_main check_neutral timing_u1 timing_alfak_dev timing_alfak_main timing_neutral main_forms main_alfak_dev main_alfak_main main_neutral; do fc_names+=("tasks_l2d_a4c_fc_${k}.tsv"); done
mf tasks_l2d_a4c_fc_manifest.tsv "${fc_names[@]}"; mf tasks_l2d_a4c_fc_manifest_probe.tsv tasks_l2d_a4c_fc_probe.tsv; mf tasks_l2d_a4c_fc_manifest_rerun.tsv tasks_l2d_a4c_fc_rerun_check_neutral.tsv
pdev="${fx}/lib_alfak_dev_f93b2d2"; pmain="${fx}/lib_alfak_main_4ad82b0"
relist() { local f; while read -r _ f; do printf '%s  %s\n' "$(sha1 "${f}")" "${f}"; done < "${here}/${list}" > "${list}"; }
mkdir -p "$(dirname "${list}")"; relist
gate() { case "$1" in
  code|checks|main) printf 'PASS\nbuild_sha256=%s\nlabel=%s\ncode_list_sha256=%s\n' "${B}" "${lab}" "$(sha1 "${list}")" > "log/gate_l2d_a4_cpl_$1.txt" ;;
  u4) printf 'PASS\nbuild_sha256=%s\nlabel=l2d_cpl_20261220\n' "${B}" > log/gate_l2d_cpl_u4modes.txt ;; esac; }
run() { local s="$1"; shift; out="$("${BASH}" "hpc/${s}" "$@" 2>&1)"; st=$?; }
calls() { rm -f sbatch_calls.txt rscript_calls.txt job_*; }
refused() { ok '[[ ${st} -ne 0 && "${out}" == *"'"$1"'"* && ! -s sbatch_calls.txt ]]' "$2 (exit ${st})"; [[ ${st} -ne 0 && "${out}" == *"$1"* ]] || echo "${out}" | tail -5; }
# L2D-A4c fix1 (begin)
F() { calls; run l2d_a4c_submit_Ver2.sh "$@"; }
# L2D-A4c fix1 (end)
# L2D-A4c fix1 (begin)
FC() { calls; run l2d_a4c_fc_submit_Ver2.sh "$@"; }
# L2D-A4c fix1 (end)
# L2D-A4c fix1 (begin)
J() { calls; run l2d_a4c_job_submit_Ver2.sh "$@"; }
# L2D-A4c fix1 (end)
fit() { echo "${t}/tasks_l2d_a4c_fit_$1.tsv"; }
fc() { echo "${t}/tasks_l2d_a4c_fc_$1.tsv"; }
base=(--label "${lab}" --array 1-3 --mem 16G --estimate fake)
fcb=(--label "${lab}" --mem 16G --lib "${pdev}" --estimate fake)

echo "== A. the gates: every submission needs the code gate"
F "$(fit check_u1)" "${base[@]}"; refused "gate_l2d_a4_cpl_code.txt is missing" "A1 no code gate: no fit array"
F protocol --label "${lab}" --lib "${pmain}"; refused "gate_l2d_a4_cpl_code.txt is missing" "A2 no code gate: no protocol file"
FC "$(fc check_neutral)" "${fcb[@]}"; refused "gate_l2d_a4_cpl_code.txt is missing" "A3 no code gate: no forecast array"
J --job fit_tables --label "${lab}" --mem 8G --estimate fake; refused "gate_l2d_a4_cpl_code.txt is missing" "A4 no code gate: no job"
gate code
for l in l2d_20261217b l2d_cpl_20261220 l2d_cpl_20261221 l2d_a4own_20261223; do
  F "$(fit check_u1)" --label "${l}" --array 1-3 --mem 16G --estimate fake; refused "--label must be" "A5 the label ${l} is refused (fit array)"
  FC "$(fc check_neutral)" --label "${l}" --mem 16G --lib "${pdev}"; refused "--label must be" "A6 the label ${l} is refused (forecast array)"
  J --job fit_tables --label "${l}" --mem 8G --estimate fake; refused "--label must be" "A7 the label ${l} is refused (job)"
done
F "$(fit check_u1)" "${base[@]}" --time 12:00:01; refused "above 12:00:00" "A8 12:00:01 is refused (fit)"
FC "$(fc check_neutral)" "${fcb[@]}" --time 12:00:01; refused "above 12:00:00" "A9 12:00:01 is refused (forecast)"
J --job fit_tables --label "${lab}" --mem 8G --estimate fake --time 13:00:00; refused "above 12:00:00" "A10 13 hours are refused (job)"
export KN_SUPERSEDE=1
F "$(fit check_u1)" "${base[@]}"; refused "KN_SUPERSEDE" "A11 KN_SUPERSEDE (fit)"
FC "$(fc check_neutral)" "${fcb[@]}"; refused "KN_SUPERSEDE" "A12 KN_SUPERSEDE (forecast)"
J --job fit_tables --label "${lab}" --mem 8G --estimate fake; refused "KN_SUPERSEDE" "A13 KN_SUPERSEDE (job)"
unset KN_SUPERSEDE
F "$(fit check_u1)" "${base[@]}" --supersede; refused "not an option" "A14 --supersede"
F "$(fit check_u1)" --label "${lab}" --array 1-3%2 --mem 16G --estimate fake; refused "throttle" "A15 a throttle"
F "$(fit check_u1)" "${base[@]}"; refused "protocol_sha256_fits.txt is missing" "A16 no protocol file yet"

echo "== B. the protocol file of the fits"
F protocol --label "${lab}"; refused "lib_alfak_main_4ad82b0" "B1 protocol without the alfak-main library"
F protocol --label "${lab}" --lib "${pmain}" --lib "${pdev}"; ok '[[ ${st} -eq 0 && -s ${root}/protocol_sha256_fits.txt ]]' "B2 the protocol file of the fits is written"
P="${root}/protocol_sha256_fits.txt"
# L2D-A4c fix1 (begin)
for p in hpc/l2d_a4c_array_task_Ver2.sh lib_l2d_form3/karst/libs/karst.so "$(fit main_u1)" "${C}/tables/tasks_l2d_cpl_fc_check.tsv" "${S3}/tables/tasks_l2d_check.tsv" "${pmain}/alfakR/R/alfakR.rdb" R/kn_l2d_a4c_fc_make_tasks.R R/kn_l1e_fc_lib.R hpc/l2d_a4c_settings_Ver2.sh R/kn_l2d_a4c_settings_Ver2.R R/kn_l2d_a4c_checks_Ver2.R; do
# L2D-A4c fix1 (end)
  ok 'grep -qF "  ${p}" "${P}"' "B3 the protocol file names ${p#${fx}/}"
done
F protocol --label "${lab}" --lib "${pmain}"; refused "never overwritten" "B4 the protocol file is not overwritten"
cp "${C}/tables/l2d_cpl_datasets.tsv" keep.tsv; echo changed >> "${C}/tables/l2d_cpl_datasets.tsv"
F "$(fit check_u1)" "${base[@]}"; refused "missing or changed" "B5 a stage C table that changed after the protocol file"
cp keep.tsv "${C}/tables/l2d_cpl_datasets.tsv"

echo "== C. fit arrays"
F "$(fit check_u1)" "${base[@]}"
ok '[[ ${st} -eq 0 && $(grep -c -- "--job-name=kn2_l2d_a4c_fit_check_u1" sbatch_calls.txt) -ge 1 && $(grep -c -- "--qos=small" sbatch_calls.txt) -eq 1 ]]' "C1 the U1 check array is submitted with one add-hours monitor"
ok 'grep -q -- "--parsable --qos=xxlarge --time=12:00:00 --mem=16G .*--job-name=kn2_l2d_a4c_fit_check_u1" sbatch_calls.txt' "C1b it sees qos xxlarge and 12:00:00"
[[ ${st} -eq 0 ]] || echo "${out}" | tail -8
call="$(grep "kn_run2_task.R" rscript_calls.txt 2>/dev/null)"
ok '[[ "${call}" == *"LIBS=${fx}/lib_l2d_form3 METHOD=karst PLUGINS=R/kn_l2d_a4o_plugins_Ver2.R OUT=${fx}/${root}/check DS=${fx}/results/datasets NODES=${fx}/results/run2/truths/truth"* ]]' "C2 its task writes under <label>/check and reads package E's data sets and nodes"
ok '[[ "${call}" == *" TEST=" ]]' "C3 no test switch reaches a task"
FAKE_LIBHASH="$(printf '%064d' 1)" F "$(fit check_alfak_dev)" "${base[@]}"; refused "is not package E's" "C4 an alfak-dev library with another hash"
export FAKE_LIBHASH="$(grep -o "l2d_a4c_libhash_alfak_dev='[0-9a-f]*'" hpc/l2d_a4c_settings.sh | cut -d"'" -f2)"
F "$(fit check_alfak_dev)" "${base[@]}"; ok '[[ ${st} -eq 0 ]]' "C5 the alfak-dev check array with package E's library hash"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -8
F "$(fit check_alfak_main)" "${base[@]}"; refused "needs exactly one --lib" "C6 alfak-main without its library"
F "$(fit check_alfak_main)" "${base[@]}" --lib "${pdev}"; refused "needs exactly one --lib" "C7 alfak-main with the library of alfak-dev"
F "$(fit check_alfak_main)" "${base[@]}" --lib "${pmain}"; refused "is not package E's" "C8 alfak-main with alfak-dev's hash"
export FAKE_LIBHASH="$(grep -o "l2d_a4c_libhash_alfak_main='[0-9a-f]*'" hpc/l2d_a4c_settings.sh | cut -d"'" -f2)"
F "$(fit check_alfak_main)" "${base[@]}" --lib "${pmain}"; ok '[[ ${st} -eq 0 ]]' "C9 the alfak-main check array"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -8
unset FAKE_LIBHASH
F "$(fit check_u1)" "${base[@]}" --lib "${pmain}"; refused "only for the alfak tables" "C10 --lib for a U1 table"
F "$(fit timing_u1)" "${base[@]}"; refused "gate_l2d_a4_cpl_checks.txt is missing" "C11 the timing array needs the checks gate"
gate checks
F "$(fit timing_u1)" "${base[@]}"; ok '[[ ${st} -eq 0 ]]' "C12 with it the timing array is submitted"
call="$(grep "kn_run2_task.R" rscript_calls.txt 2>/dev/null)"
ok '[[ "${call}" == *"OUT=${fx}/${root} DS=${fx}/${C}/datasets NODES=${fx}/${C}/truths/truth"* ]]' "C13 a timing task writes under the label and reads stage C's data sets and node files"
F "$(fit main_u1)" "${base[@]}"; refused "gate_l2d_a4_cpl_main.txt is missing" "C14 the main array needs the main gate"
printf 'PASS\nbuild_sha256=0000\nlabel=%s\ncode_list_sha256=%s\n' "${lab}" "$(sha1 "${list}")" > log/gate_l2d_a4_cpl_main.txt
F "$(fit main_u1)" "${base[@]}"; refused "does not name build" "C15 a gate for another build"
printf 'PASS\nbuild_sha256=%s\nlabel=l2d_a4cpl_20261224\ncode_list_sha256=%s\n' "${B}" "$(sha1 "${list}")" > log/gate_l2d_a4_cpl_main.txt
F "$(fit main_u1)" "${base[@]}"; refused "is not label=" "C16 a gate for another label"
gate main
F "$(fit main_u1)" "${base[@]}"; ok '[[ ${st} -eq 0 ]]' "C17 with the three gates the main array is submitted"
cp "$(fit main_u1)" keep.tsv; echo "4	w" >> "$(fit main_u1)"
F "$(fit main_u1)" "${base[@]}"; refused "is not the manifest's" "C18 a task table that changed after it was made"
cp keep.tsv "$(fit main_u1)"
# L2D-A4c fix1 (begin)
echo "# changed" >> hpc/l2d_a4c_array_task_Ver2.sh
# L2D-A4c fix1 (end)
F "$(fit main_u1)" "${base[@]}"; refused "differs from the audited sha256" "C19 a code file that changed after the audit"
# L2D-A4c fix1 (begin)
cp "${here}/hpc/l2d_a4c_array_task_Ver2.sh" hpc/l2d_a4c_array_task_Ver2.sh
# L2D-A4c fix1 (end)
ok '[[ $(grep -c "^- " log/L2D_hpc_estimates.md) -ge 5 ]]' "C20 every submission wrote its estimate line"

echo "== D. forecast arrays"
FC "$(fc check_neutral)" "${fcb[@]}"; refused "protocol_sha256_fc.txt is missing" "D1 no forecast protocol file"
FC protocol --label "${lab}" --lib "${pdev}"; ok '[[ ${st} -eq 0 && -s ${root}/protocol_sha256_fc.txt ]]' "D2 the protocol file of the forecasts"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -5
FC protocol --label "${lab}" --lib "${pdev}" --set fc_probe; ok '[[ ${st} -eq 0 ]]' "D3 the probe's protocol file"
FC protocol --label "${lab}" --lib "${pdev}" --set fc_rerun; ok '[[ ${st} -eq 0 ]]' "D4 the rerun's protocol file"
FC "$(fc check_neutral)" "${fcb[@]}" --lib "${pmain}"; refused "exactly one --lib" "D5 two libraries for a forecast"
FC "$(fc check_neutral)" --label "${lab}" --mem 16G --lib "${pmain}" --estimate fake; refused "lib_alfak_dev_f93b2d2" "D6 the library of alfak-main for a forecast"
FC "$(fc check_neutral)" "${fcb[@]}"
ok '[[ ${st} -eq 0 && $(grep -c -- "--job-name=kn2_l2d_a4c_fc_check_neutral" sbatch_calls.txt) -ge 1 && $(grep -c -- "--qos=small" sbatch_calls.txt) -eq 2 ]]' "D7 the neutral check array: a preparation job, the array, two monitors"
ok 'grep -q -- "--qos=xxlarge --time=00:30:00 --mem=4G .*--job-name=kn2_l2d_a4c_fc_prep" sbatch_calls.txt && grep -q -- "--qos=xxlarge --time=12:00:00 --mem=16G .*--job-name=kn2_l2d_a4c_fc_check_neutral" sbatch_calls.txt' "D7b the preparation job (short limit) and the array see qos xxlarge"
[[ ${st} -eq 0 ]] || echo "${out}" | tail -8
call="$(grep "kn_l2d_a4c_fc_task.R results" rscript_calls.txt 2>/dev/null)"
ok '[[ "${call}" == *"LIBS=${pdev} "* && "${call}" == *"FCOUT=${fx}/${root} STAGEC=${fx}/${C} CPL=${fx}/lib_l2d_cpl_code KNLIB=${fx}/lib_l2d_cpl_rvsim"* ]]' "D8 a neutral task: pinned engine library alone, the patched simulators, the two roots"
FC "$(fc rerun_check_neutral)" "${fcb[@]}" --constraint avx2; ok '[[ ${st} -eq 0 ]] && grep -q -- "--constraint=avx2" sbatch_calls.txt' "D9 the rerun array with the node constraint"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -8
FC "$(fc timing_u1)" "${fcb[@]}"; ok '[[ ${st} -eq 0 ]]' "D10 a timing forecast array (code and checks gates)"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -8
FC "$(fc probe)" "${fcb[@]}"; refused "gate_l2d_cpl_u4modes.txt" "D11 the probe holds U4 rows: stage C's U4 gate is needed"
gate u4
printf 'PASS\nbuild_sha256=%s\nlabel=%s\n' "${B}" "${lab}" > log/gate_l2d_cpl_u4modes.txt
FC "$(fc probe)" "${fcb[@]}"; refused "is not label=l2d_cpl_20261220" "D12 the U4 gate must name stage C's label"
gate u4
FC "$(fc probe)" "${fcb[@]}"; ok '[[ ${st} -eq 0 ]]' "D13 with it the probe array is submitted"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -8
FC "$(fc main_forms)" "${fcb[@]}"; refused "the probe comes before the array" "D14 no main form array before the probe"
{ printf 'row_id\tpass\n'; for i in $(seq 1 81); do printf 'r%s\tTRUE\n' "${i}"; done; printf 'r82\tFALSE\n'; } > "${t}/l2d_a4c_fc_probe.tsv"
FC "$(fc main_forms)" "${fcb[@]}"; refused "the probe comes before the array" "D15 a probe row that does not pass"
{ printf 'row_id\tpass\n'; for i in $(seq 1 81); do printf 'r%s\tTRUE\n' "${i}"; done; } > "${t}/l2d_a4c_fc_probe.tsv"
FC "$(fc main_forms)" "${fcb[@]}"; refused "the probe comes before the array" "D16 a probe table with a row missing"
{ printf 'row_id\tpass\n'; for i in $(seq 1 82); do printf 'r%s\tTRUE\n' "${i}"; done; } > "${t}/l2d_a4c_fc_probe.tsv"
FC "$(fc main_forms)" "${fcb[@]}"; ok '[[ ${st} -eq 0 ]]' "D17 with 82 passing rows and the gates the main form array is submitted"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -8
rm -f log/gate_l2d_a4_cpl_main.txt
for n in main_forms main_alfak_dev main_alfak_main main_neutral; do FC "$(fc ${n})" "${fcb[@]}"; refused "gate_l2d_a4_cpl_main.txt is missing" "D18 ${n} needs the main gate"; done
rm -f log/gate_l2d_a4_cpl_checks.txt
for n in timing_u1 timing_neutral probe; do FC "$(fc ${n})" "${fcb[@]}"; refused "gate_l2d_a4_cpl_checks.txt is missing" "D19 ${n} needs the checks gate"; done
gate checks; gate main
cp "${root}/protocol_sha256_fc.txt" keep.p; sed -e '1s/^./0/' -e '1s/^0/1/' keep.p > "${root}/protocol_sha256_fc.txt"
FC "$(fc check_neutral)" "${fcb[@]}"; refused "missing or changed" "D20 a changed protocol file"
cp keep.p "${root}/protocol_sha256_fc.txt"
# a task started with another protocol sha than the file's: the array task itself refuses
cp "${root}/protocol_sha256_fc.txt" keep.p
# L2D-A4c fix1 (begin)
( export SLURM_SUBMIT_DIR="${fx}" SLURM_ARRAY_TASK_ID=1 KN_TABLE="$(fc check_neutral)" KN_L2D_LABEL="${lab}" KN_PROTOCOL_SHA="$(printf '%064d' 3)" KN_RUN2_METHOD=ref_neutral KN_RUN2_LIBS="${pdev}" KN_ARRAY_OFFSET=0; "${BASH}" hpc/l2d_a4c_fc_array_task_Ver2.sh > task.out 2>&1 ); st=$?
# L2D-A4c fix1 (end)
ok '[[ ${st} -ne 0 ]] && grep -q "is not the protocol file of this submission" task.out' "D21 the forecast task checks the protocol file itself"
# L2D-A4c fix1 (begin)
( export SLURM_SUBMIT_DIR="${fx}" SLURM_ARRAY_TASK_ID=1 KN_TABLE="$(fc check_neutral)" KN_L2D_LABEL="${lab}" KN_PROTOCOL_SHA="$(sha1 "${root}/protocol_sha256_fc.txt")" KN_RUN2_METHOD=ref_neutral KN_RUN2_LIBS="${fx}/lib_l2d_form3" KN_ARRAY_OFFSET=0; "${BASH}" hpc/l2d_a4c_fc_array_task_Ver2.sh > task.out 2>&1 ); st=$?
# L2D-A4c fix1 (end)
ok '[[ ${st} -ne 0 ]] && grep -q "pinned engine library" task.out' "D22 the forecast task refuses a stage library"

echo "== E. the other jobs"
want() {   # job, extra options..., then the expected text of the R call as last argument
  local job="$1"; shift; local exp="${@: -1}"; set -- "${@:1:$(($#-1))}"
  J --job "${job}" --label "${lab}" --mem 8G --estimate fake "$@"
  ok '[[ ${st} -eq 0 ]] && grep -qF -- "kn_rscript ${exp} |" rscript_calls.txt' "E ${job}: ${exp}"
  if ! grep -qF -- "kn_rscript ${exp} |" rscript_calls.txt 2>/dev/null; then echo "${out}" | tail -5; grep "kn_rscript R/kn_l2d" rscript_calls.txt; fi
}
L="--l2d-root ${root}"
want fit_tables "R/kn_l2d_a4c_tasks.R fit ${L} --stagec-root ${C} --s3-root ${S3}"
want fc_tables "R/kn_l2d_a4c_fc_make_tasks.R fc ${L} --stagec-root ${C}"
want probe_table "R/kn_l2d_a4c_fc_make_tasks.R probe ${L} --stagec-root ${C}"
want rerun_tables "R/kn_l2d_a4c_fc_make_tasks.R rerun ${L}"
# L2D-A4c fix1 (begin)
want fit_nodes "R/kn_l2d_a4c_checks_Ver2.R nodes ${L} --s3-root ${S3} --run2-root results/run2"
# L2D-A4c fix1 (end)
echo "node	kind" > "${t}/kinds.tsv"
# L2D-A4c fix1 (begin)
want fit_check --node-kinds "${t}/kinds.tsv" "R/kn_l2d_a4c_checks_Ver2.R checkfit ${L} --s3-root ${S3} --run2-root results/run2 --node-kinds ${t}/kinds.tsv"
# L2D-A4c fix1 (end)
# L2D-A4c fix1 (begin)
want fc_nodes "R/kn_l2d_a4c_fc_checks_Ver2.R nodes ${L} --run2-root results/run2"
# L2D-A4c fix1 (end)
# L2D-A4c fix1 (begin)
want fc_check --node-kinds "${t}/kinds.tsv" "R/kn_l2d_a4c_fc_checks_Ver2.R checkfc ${L} --run2-root results/run2 --node-kinds ${t}/kinds.tsv"
# L2D-A4c fix1 (end)
# L2D-A4c fix1 (begin)
want perfc --scope timing "R/kn_l2d_a4c_fc_checks_Ver2.R perfc ${L} --stagec-root ${C} --scope timing"
# L2D-A4c fix1 (end)
# L2D-A4c fix1 (begin)
want perfc --scope all "R/kn_l2d_a4c_fc_checks_Ver2.R perfc ${L} --stagec-root ${C} --scope all"
# L2D-A4c fix1 (end)
# L2D-A4c fix1 (begin)
# S6: the timing job needs an array of all seven timing tables in the job lists, and writes the output of the one sacct line for them
J --job timing --label "${lab}" --mem 8G --estimate fake; refused "no array of ${t}/tasks_l2d_a4c_fit_timing_alfak_dev.tsv" "E timing with timing arrays not yet submitted"
for k in fit_timing_alfak_dev fit_timing_alfak_main; do printf '2001\t2026-12-23\tarray\t%s\t0\t1-3\t3\n' "${t}/tasks_l2d_a4c_${k}.tsv" >> log/L2d_a4/jobs.tsv; done
for k in fc_timing_alfak_dev fc_timing_alfak_main fc_timing_neutral; do printf '2002\t2026-12-23\tarray\t%s\t0\t1-3\t3\n' "${t}/tasks_l2d_a4c_${k}.tsv" >> log/L2d_a4/fc_jobs.tsv; done
J --job timing --label "${lab}" --mem 8G --estimate fake
ok '[[ ${st} -eq 0 ]] && grep -qF -- "kn_rscript R/kn_l2d_a4c_fc_checks_Ver2.R timing ${L} --sacct ${root}/usage/l2d_a4c_timing__" rscript_calls.txt && grep -qF -- "__jobs.txt |" rscript_calls.txt' "E timing: the sacct file and the job list are passed"
[[ ${st} -eq 0 ]] || echo "${out}" | tail -5
jf="$(ls -t "${root}"/usage/l2d_a4c_timing__*__jobs.txt | head -1)"
ok '[[ -n "${jf}" && $(cut -f3 "${jf}" | sort -u | grep -c "tasks_l2d_a4c_f[ic]t*_timing_") -eq 7 && -s "${jf%__jobs.txt}__sacct.txt" ]]' "E timing: the job list names all seven timing tables and the sacct file is there"
# L2D-A4c fix1 (end)
J --job timing --label "${lab}" --mem 8G --estimate fake --time 12:00:00; ok '[[ ${st} -eq 0 ]] && grep -q -- "--qos=xxlarge --time=12:00:00 .*--job-name=kn2_l2d_a4c_timing" sbatch_calls.txt' "E a job at the limit 12:00:00: xxlarge"
J --job fit_classify --table "$(fit main_u1)" --label "${lab}" --mem 8G --estimate fake
# L2D-A4c fix1 (begin)
ok '[[ ${st} -eq 0 ]] && grep -q "kn_l2d_a4c_checks_Ver2.R classify ${L} --tasks $(fit main_u1) --states ${root}/usage/" rscript_calls.txt' "E fit_classify: the sacct files of the table's array are written and passed"
# L2D-A4c fix1 (end)
J --job fc_classify --table "$(fc timing_u1)" --label "${lab}" --mem 8G --estimate fake
# L2D-A4c fix1 (begin)
ok '[[ ${st} -eq 0 ]] && grep -q "kn_l2d_a4c_fc_checks_Ver2.R classify ${L} --tasks $(fc timing_u1) --states " rscript_calls.txt' "E fc_classify"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -5
# L2D-A4c fix1 (end)
J --job probe_check --label "${lab}" --mem 8G --estimate fake
# L2D-A4c fix1 (begin)
ok '[[ ${st} -eq 0 ]] && grep -q "kn_l2d_a4c_fc_checks_Ver2.R probe ${L} --stagec-root ${C} --states " rscript_calls.txt' "E probe_check"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -5
# L2D-A4c fix1 (end)
J --job fit_classify --table "$(fit check_u1)" --label "${lab}" --mem 8G --estimate fake; ok '[[ ${st} -eq 0 ]]' "E fit_classify of the check table"
J --job fc_classify --table "$(fc main_neutral)" --label "${lab}" --mem 8G --estimate fake; refused "no array of" "E fc_classify of a table that had no array"
J --job fit_check --label "${lab}" --mem 8G --estimate fake; refused "needs --node-kinds" "E fit_check without the node kinds"
J --job perfc --label "${lab}" --mem 8G --estimate fake; refused "needs --scope" "E perfc without the scope"

echo "== G. the login node's wait for the preparation job is bounded"
prep_dir() { echo "${out}" | sed -n 's/^not submitted: .*--prep-dir \([^ ]*\).*/\1/p'; }
prep_id() { echo "${out}" | sed -n 's/^not submitted: .*--prep-job \([0-9]*\) .*/\1/p'; }
goline() { echo "${out}" | sed -n 's/^not submitted: .*to go on: //p'; }
n_arr() { grep -c -- " --array=" sbatch_calls.txt 2>/dev/null || true; }
n_prep() { grep -c -- "_fc_prep " sbatch_calls.txt 2>/dev/null || true; }
n_monitor() { grep -c "submit_hourly_add_hours.sh" sbatch_calls.txt 2>/dev/null || true; }
again() { calls; out="$(eval "\"${BASH}\" ${1#bash }" 2>&1)"; st=$?; }      # runs a printed command
T0="$(fc check_neutral)"
echo 1 > queued; FC "${T0}" "${fcb[@]}"
ok '[[ ${st} -eq 0 && $(n_arr) -eq 1 && $(n_prep) -eq 1 && $(cat queued) -eq 0 ]]' "G1 a job that ends within the wait: the array is submitted"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -8
touch squeue_fails; FC "${T0}" "${fcb[@]}"; rm -f squeue_fails
ok '[[ ${st} -eq 0 && $(n_arr) -eq 1 ]]' "G2 squeue fails for a job that has left the queue and sacct says COMPLETED: the array is submitted"
touch hold_prep; echo 100000 > queued; t0=${SECONDS}; FC "${T0}" "${fcb[@]}"; dt=$(( SECONDS - t0 ))
ok '[[ ${st} -eq 4 && $(n_arr) -eq 0 && $(n_prep) -eq 1 && $(n_monitor) -eq 1 && ${dt} -lt 40 ]]' "G3 a job still pending at the limit: exit 4, no array, the preparation job and its monitor stay (${dt} s)"
id="$(prep_id)"; pd="$(prep_dir)"; go="$(goline)"
# L2D-A4c fix1 (begin)
ok '[[ -n "${id}" && "${go}" == "bash hpc/l2d_a4c_fc_submit_Ver2.sh ${T0} --label ${lab} --mem 16G --lib ${pdev} --estimate fake --prep-job ${id} --prep-dir ${pd}" && $(echo "${out}" | grep -c "to go on: ") -eq 1 ]]' "G4 one line gives the exact command to go on"
# L2D-A4c fix1 (end)
ok '[[ -s "${pd}/request.tsv" && ! -e "${pd}/prep.done" && ! -e "${pd}/submitted" ]]' "G5 the preparation folder holds what it was made for and no result yet"
again "${go}"
ok '[[ ${st} -eq 4 && ! -s sbatch_calls.txt && "$(goline)" == "${go}" ]]' "G6 the printed command while the job is still pending: exit 4, nothing submitted, the same command"
rm -f queued; echo PENDING > acct_state; again "${go}"
ok '[[ ${st} -eq 4 && ! -s sbatch_calls.txt ]]' "G7 squeue shows nothing but sacct says PENDING: still waiting, nothing submitted"
rm -f acct_state hold_prep
"${BASH}" bin/runjob "${id}"
ok '[[ -f "${pd}/prep.done" ]]' "G8 the held preparation job has now run"
o=(--label "${lab}" --mem 16G --lib "${pdev}" --estimate fake --prep-job "${id}" --prep-dir "${pd}")
FC "$(fc timing_neutral)" "${o[@]}"; refused "made for other values: table " "G9 the preparation with another table"
FC "${T0}" "${o[@]}" --list 1-2; refused "made for other values: list" "G10 the preparation with another row list"
cp "${T0}" keep.tsv; echo "4	w" >> "${T0}"
FC "${T0}" "${o[@]}"; refused "is not the manifest's" "G11 the preparation with a changed table"
cp "${t}/tasks_l2d_a4c_fc_manifest.tsv" keep.mf; cp "${root}/protocol_sha256_fc.txt" keep.p; mf tasks_l2d_a4c_fc_manifest.tsv "${fc_names[@]}"; rm "${root}/protocol_sha256_fc.txt"
FC protocol --label "${lab}" --lib "${pdev}"; FC "${T0}" "${o[@]}"; refused "made for other values: table_sha256" "G12 the same, with a new manifest and protocol file: the preparation itself refuses"
cp keep.tsv "${T0}"; cp keep.mf "${t}/tasks_l2d_a4c_fc_manifest.tsv"; cp keep.p "${root}/protocol_sha256_fc.txt"
cp R/tests/test_kn_l2d_a4c_tables_Ver1.R keep.R; echo "# changed" >> R/tests/test_kn_l2d_a4c_tables_Ver1.R; relist; gate code; gate checks; gate main
FC "${T0}" "${o[@]}"; refused "made for other values: code_list_sha256" "G13 the preparation with another code list"
cp keep.R R/tests/test_kn_l2d_a4c_tables_Ver1.R; relist; gate code; gate checks; gate main
FC "${T0}" --label "${lab}" --mem 16G --lib "${pdev}" --estimate fake --prep-job 1 --prep-dir "${pd}"; refused "made for other values: job" "G14 the folder with another job id"
FC "${T0}" --label "${lab}" --mem 16G --lib "${pdev}" --estimate fake --prep-job "${id}"; refused "go together" "G15 --prep-job without --prep-dir"
FC "${T0}" --label "${lab}" --mem 16G --lib "${pdev}" --estimate fake --prep-job "${id}" --prep-dir "${pd}/../x"; refused "must be a job id" "G16 a folder of another form"
n_est=$(grep -c "^- " log/L2D_hpc_estimates.md); again "${go}"
ok '[[ ${st} -eq 0 && $(n_arr) -eq 1 && $(n_prep) -eq 0 && $(n_monitor) -eq 1 && $(grep -c "^- " log/L2D_hpc_estimates.md) -eq $((n_est + 1)) ]]' "G17 the printed command after the job ended: one array and its monitor, no second preparation job, one estimate line"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -8
ok '[[ -d "${pd}/submitted" ]]' "G18 the preparation is marked as used"
again "${go}"
ok '[[ ${st} -ne 0 && ${st} -ne 4 && ! -s sbatch_calls.txt && "${out}" == *"already submitted"* ]]' "G19 the same preparation a second time is refused"
echo "1:0" > acct_exit; FC "${T0}" "${fcb[@]}"
ok '[[ ${st} -ne 0 && $(n_arr) -eq 0 && "${out}" == *"ended with exit code 1:0"* ]]' "G20 a failed preparation job: no array"
rm -f acct_exit
touch hold_prep; echo 100000 > queued; FC "${T0}" "${fcb[@]}"; go="$(goline)"; rm -f queued hold_prep
again "${go}"
ok '[[ ${st} -ne 0 && ${st} -ne 4 && ! -s sbatch_calls.txt && "${out}" == *"ended with exit code 0:0"* ]]' "G21 a job that left the queue without its result (no prep.done): refused, nothing submitted"
echo "1:0" > acct_exit; again "${go}"; rm -f acct_exit
ok '[[ ${st} -ne 0 && ! -s sbatch_calls.txt && "${out}" == *"ended with exit code 1:0"* ]]' "G22 the printed command after a failed preparation job: refused"
# L2D-A4c fix1 (begin)
n_wait=0; for f in hpc/l2d_a4c_settings.sh hpc/l2d_a4c_settings_Ver2.sh hpc/l2d_a4c_submit_Ver2.sh hpc/l2d_a4c_job_submit_Ver2.sh hpc/l2d_a4c_fc_submit_Ver2.sh; do n_wait=$(( n_wait + $(grep -vE "^[[:space:]]*#" "${f}" | grep -cE "(^|[^_a-z])(squeue|srun|salloc)([^_a-z]|$)|--wait") )); done
# L2D-A4c fix1 (end)
ok '[[ ${n_wait} -eq 0 ]]' "G23 no script of the login node waits for a job outside l2d_a4c_wait_job"

# L2D-A4c fix1 (begin)
echo "== H. the row list (M1) and a preparation job not yet shown (remark 1)"
rm -f queued acct_state acct_exit hold_prep squeue_fails
F "$(fit check_u1)" --label "${lab}" --array 1,3 --mem 16G --estimate fake
ok '[[ ${st} -eq 0 ]] && grep -q -- "--array=1,3 " sbatch_calls.txt' "H1 a fit array with a comma list: --array=1,3"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -5
FC "$(fc check_neutral)" "${fcb[@]}" --list 1,3
ok '[[ ${st} -eq 0 ]] && grep -q -- "--array=1,3 " sbatch_calls.txt && grep -q "_fc_check_neutral: 2 tasks" log/L2D_hpc_estimates.md' "H2 a forecast array with a comma list: both rows are submitted (2 tasks, --array=1,3)"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -5
ok '[[ $(grep -v "submit_hourly_add_hours.sh" sbatch_calls.txt | grep -c -- "--export=[^ ]*,") -eq 0 && $(grep -v "submit_hourly_add_hours.sh" sbatch_calls.txt | grep -vc -- " --export=ALL ") -eq 0 && $(grep -vc "submit_hourly_add_hours.sh" sbatch_calls.txt) -ge 1 ]]' "H3 no job or array is given a value inside --export"
touch cut_list; FC "$(fc check_neutral)" "${fcb[@]}" --list 1,3; rm -f cut_list
ok '[[ ${st} -ne 0 && $(n_arr) -eq 0 && "${out}" == *"is not the list asked for (1,3)"* ]]' "H4 a list that comes back cut is refused, no array"
touch other_pieces; FC "$(fc check_neutral)" "${fcb[@]}" --list 1,3; rm -f other_pieces
ok '[[ ${st} -ne 0 && $(n_arr) -eq 0 && "${out}" == *"do not hold exactly the tasks of the list asked for"* ]]' "H5 pieces of the right count that are not the list are refused for that reason, no array"
touch hold_prep; : > acct_state; FC "$(fc check_neutral)" "${fcb[@]}"
ok '[[ ${st} -eq 4 && $(n_arr) -eq 0 && $(n_prep) -eq 1 && "${out}" == *"is not shown by the queue or by the accounting (it may not be registered yet)"* ]]' "H6 neither squeue nor sacct shows the preparation job: not reported as ended, exit 4"
go="$(goline)"; id="$(prep_id)"
ok '[[ "${go}" == "bash hpc/l2d_a4c_fc_submit_Ver2.sh "*" --prep-job ${id} --prep-dir "* ]]' "H7 it gives the command to go on"
rm -f acct_state hold_prep; "${BASH}" bin/runjob "${id}"; again "${go}"
ok '[[ ${st} -eq 0 && $(n_arr) -eq 1 && $(n_prep) -eq 0 ]]' "H8 that command submits the array, no second preparation job"; [[ ${st} -eq 0 ]] || echo "${out}" | tail -5
# L2D-A4c fix1 (end)
echo "== F. queue, limit and monitor over every submission made above"
mon="^[0-9]+ sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "
mon+="$HOME"'/submit_hourly_add_hours.sh [0-9]+ 3$'
n_jobs="$(grep -vc "submit_hourly_add_hours.sh" all_sbatch.txt)"; n_mon="$(grep -Ec "${mon}" all_sbatch.txt)"
ok '[[ ${n_jobs} -ge 20 && ${n_mon} -eq ${n_jobs} && $(grep -c "submit_hourly_add_hours.sh" all_sbatch.txt) -eq ${n_mon} ]]' "F1 one monitor in the stated form per job and array (${n_jobs} and ${n_mon})"
ok '[[ $(grep -v "submit_hourly_add_hours.sh" all_sbatch.txt | grep -vc -- " --qos=xxlarge --time=") -eq 0 ]]' "F2 every job and array is submitted to xxlarge"
ok '[[ $(grep -v "submit_hourly_add_hours.sh" all_sbatch.txt | grep -v -- "_fc_prep " | grep -vc -- " --time=12:00:00 ") -eq 0 ]]' "F3 the limit is 12:00:00 (the preparation job keeps 00:30:00)"
ok '[[ $(awk "/submit_hourly_add_hours.sh/ { if (\$(NF-1) != prev) bad++; next } { prev = \$1 } END { print bad + 0 }" all_sbatch.txt) -eq 0 ]]' "F4 each monitor watches the job submitted just before it"
ok '[[ $(grep -c -- "qos_xlarge" hpc/l2d_a4c_*.sh | awk -F: "{ n += \$2 } END { print n }") -eq 0 && ! -e hpc/qos_xlarge_v2 ]]' "F5 no script names the old wrapper and the fixture does not hold it"

echo; echo "${n_ok} passed, ${fails} failed"
[[ ${fails} -eq 0 ]]
