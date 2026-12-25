#!/usr/bin/env bash
# Test of hpc/qos_xlarge_v2/sbatch with a fake real sbatch that prints its arguments one per line.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp}"' EXIT
mkdir -p "${tmp}/wrap" "${tmp}/real"
cp "${here}/sbatch" "${tmp}/wrap/sbatch"
printf '#!/bin/bash\nfor a in "$@"; do printf "%%s\\n" "$a"; done >> "${FAKE_ARGS}"\necho "4242"\nexit "${FAKE_EXIT:-0}"\n' > "${tmp}/real/sbatch"; chmod +x "${tmp}/real/sbatch"
export PATH="${tmp}/wrap:${tmp}/real:${PATH}"
fail=0; ok() { echo "ok   $1"; }; bad() { echo "FAIL $1"; fail=1; }
export FAKE_ARGS="${tmp}/args"
run() { : > "${FAKE_ARGS}"; sbatch "$@" 2>"${tmp}/err" >"${tmp}/stdout"; rc=$?; cp "${FAKE_ARGS}" "${tmp}/out"; }
has() { grep -qxF -- "$1" "${tmp}/out"; }
echo '#!/bin/bash' > "${tmp}/job.sh"

run --parsable --qos=xxlarge --time=03:59:59 "${tmp}/job.sh"; has --qos=xlarge && ! has --qos=xxlarge && ok "--qos=" || bad "--qos="
run --qos xxlarge -t 120 "${tmp}/job.sh"; has --qos && has xlarge && ! has xxlarge && ok "--qos X" || bad "--qos X"
run -q xxlarge --time 4:00:00 "${tmp}/job.sh"; has xlarge && ! has xxlarge && ok "-q X, 4:00:00 edge" || bad "-q X"
run -qxxlarge -t30 "${tmp}/job.sh"; has -qxlarge && ok "-qX" || bad "-qX"
run --qos=small --time=3-00:00:00 "${tmp}/job.sh" 5 3; has --qos=small && has --time=3-00:00:00 && [[ ! -s "${tmp}/err" ]] && ok "small passes, no message" || bad "small"
run --qos=large --time=12:00:00 "${tmp}/job.sh"; has --qos=large && ok "large passes" || bad "large"
for t in 04:00:01 1-00 4:01:00 241 05:00:00 0-4:00:01 12:00:00; do run --qos=xxlarge --time="${t}" "${tmp}/job.sh"; has --time=04:00:00 && [[ ${rc} == 0 ]] && grep -q "cut to 04:00:00" "${tmp}/err" && ok "cut ${t}" || bad "cut ${t}"; done
run --qos=xxlarge --time 12:00:00 "${tmp}/job.sh"; has --time && has 04:00:00 && ! has 12:00:00 && ok "cut --time X" || bad "cut --time X"
run --qos=xxlarge -t 12:00:00 "${tmp}/job.sh"; has -t && has 04:00:00 && ! has 12:00:00 && ok "cut -t X" || bad "cut -t X"
run --qos=xxlarge -t12:00:00 "${tmp}/job.sh"; has -t04:00:00 && ok "cut -tX" || bad "cut -tX"
grep -q "cut to 04:00:00" "${tmp}/wrap/log/qos_xlarge.log" && ok "cut logged" || bad "cut logged"
run --qos=xxlarge --time=abc "${tmp}/job.sh"; [[ ${rc} == 1 ]] && ok "unreadable refused" || bad "unreadable"
run --qos=xxlarge "${tmp}/job.sh"; [[ ${rc} == 1 ]] && ok "refuse no time" || bad "refuse no time"
for t in 30 30:30 04:00:00 0-04 0-04:00 0-03:59:59; do run --qos=xxlarge --time="${t}" "${tmp}/job.sh"; [[ ${rc} == 0 ]] && ok "accept ${t}" || bad "accept ${t}"; done
# quoting, order, script arguments untouched
run --qos=xxlarge --time=01:00:00 --job-name="a b" --export=ALL,X="1,2",Y= --array="1-3" "${tmp}/job.sh" --qos=xxlarge "" "x y" -t 99:00:00
exp=$'--qos=xlarge\n--time=01:00:00\n--job-name=a b\n--export=ALL,X=1,2,Y=\n--array=1-3\n'"${tmp}/job.sh"$'\n--qos=xxlarge\n\nx y\n-t\n99:00:00'
[[ "$(cat "${tmp}/out")" == "${exp}" && "$(cat "${tmp}/stdout")" == 4242 ]] && ok "order/quoting/script args" || { bad "order/quoting"; cat "${tmp}/out"; }
# stdout is only the real program's; one stderr line per change; log written
run --qos=xxlarge --time=01:00:00 --job-name=nm "${tmp}/job.sh"; (( $(wc -l < "${tmp}/err") == 1 )) && ok "one stderr line" || bad "stderr lines"
[[ "$(tail -1 "${tmp}/wrap/log/qos_xlarge.log" | cut -f2)" == nm ]] && ok "log line" || bad "log line"
# environment
SBATCH_QOS=xxlarge run --time=01:00:00 "${tmp}/job.sh"; [[ ${rc} == 0 ]] && ok "SBATCH_QOS ok" || bad "SBATCH_QOS"
SBATCH_QOS=xxlarge run "${tmp}/job.sh"; [[ ${rc} == 1 ]] && ok "SBATCH_QOS no time refused" || bad "SBATCH_QOS refuse"
# exit status and log failure
FAKE_EXIT=7 run --qos=small "${tmp}/job.sh"; [[ ${rc} == 7 ]] && ok "exit status" || bad "exit status"
chmod 500 "${tmp}/wrap"; run --qos=xxlarge --time=01:00:00 "${tmp}/job.sh"; chmod 700 "${tmp}/wrap"; [[ ${rc} == 0 ]] && ok "log failure does not stop" || bad "log failure"
# #SBATCH warning
printf '#!/bin/bash\n#SBATCH --qos=xxlarge\n' > "${tmp}/w.sh"; run --time=01:00:00 "${tmp}/w.sh"; grep -q WARNING "${tmp}/err" && ok "script warning" || bad "script warning"
# no real sbatch
PATH="${tmp}/wrap:/usr/bin:/bin" run --qos=small "${tmp}/job.sh"; [[ ${rc} == 127 ]] && ok "no real: 127" || bad "no real"
# submitters' call lines with dummy values
KN_EXCLUDE=n1,n2 KN_DIR=/d logd=log name=nm tl=02:00:00 mem=16G of=5 add_hours=/h/add.sh array=123 coll=124
cat > "${tmp}/calls.sh" <<'EOC'
array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="1-${of}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" --export=ALL "${KN_DIR}/hpc/job.sh")
echo "ARRAY=${array}"
coll=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --dependency="afterok:${array}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/job.sh")
echo "COLL=${coll}"
monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${array}" 3)
echo "MON=${monitor}"
EOC
export KN_EXCLUDE KN_DIR logd name tl mem of add_hours array coll
export FAKE_ARGS="${tmp}/calls.out"; : > "${FAKE_ARGS}"; bash "${tmp}/calls.sh" > "${tmp}/calls.stdout" 2>"${tmp}/calls.err"
[[ "$(grep -c -- "--qos=xlarge" "${tmp}/calls.out")" == 2 ]] && [[ "$(tr -d "\n" < "${tmp}/calls.stdout")" == "ARRAY=4242COLL=4242MON=4242" ]] && ! grep -q xxlarge "${tmp}/calls.out" && grep -qx -- '--qos=small' "${tmp}/calls.out" && grep -qx -- '--dependency=afterok:4242' "${tmp}/calls.out" && grep -qx -- '--array=1-5' "${tmp}/calls.out" && ok "submitter call lines (array, dependency, monitor)" || { bad "submitter call lines"; cat "${tmp}/calls.out"; }
(( $(wc -l < "${tmp}/calls.err") == 2 )) && ok "two stderr lines for two changes" || bad "stderr count"
# add-hours monitor
M="${tmp}/submit_hourly_add_hours.sh"; echo '#!/bin/bash' > "${M}"
run --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${M}" 123 3
has --export=ALL,THRESHOLD_HOURS=1,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE,CHECK_INTERVAL_SECONDS=900 && has --qos=small && has --time=3-00:00:00 && has 123 && has 3 && ok "monitor --export=X" || { bad "monitor --export=X"; cat "${tmp}/out"; }
(( $(wc -l < "${tmp}/err") == 1 )) && tail -1 "${tmp}/wrap/log/qos_xlarge.log" | grep -q monitor && ok "monitor stderr+log" || bad "monitor stderr+log"
run --qos=small --export "ALL,THRESHOLD_HOURS=3" "${M}" 5 3
has ALL,THRESHOLD_HOURS=1,CHECK_INTERVAL_SECONDS=900 && has --export && ok "monitor --export X" || bad "monitor --export X"
run --export=ALL,THRESHOLD_HOURS=3,CHECK_INTERVAL_SECONDS=600 "${M}" 5 3; has --export=ALL,THRESHOLD_HOURS=1,CHECK_INTERVAL_SECONDS=600 && ok "interval kept" || bad "interval kept"
run --export=ALL,THRESHOLD_HOURS=2 "${M}" 5 3; has --export=ALL,THRESHOLD_HOURS=2 && grep -q 'THRESHOLD_HOURS=2' "${tmp}/err" && ok "other threshold named, untouched" || bad "other threshold"
run --export=ALL "${M}" 5 3; [[ ${rc} == 1 && ! -s "${tmp}/out" ]] && ok "monitor without threshold refused" || bad "monitor no threshold"
run --qos=small "${M}" 5 3; [[ ${rc} == 1 ]] && ok "monitor without --export refused" || bad "monitor no export"
run --export=ALL,THRESHOLD_HOURS=3 "${tmp}/job.sh"; has --export=ALL,THRESHOLD_HOURS=3 && ok "ordinary job export untouched" || bad "ordinary export"
# the sbatch call of l2d_s6_fc_job_submit_Ver4.sh (dummy values)
cat > "${tmp}/fc.sh" <<'EOC'
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --export=ALL "${KN_DIR}/hpc/job.sh")
mon=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)
EOC
export FAKE_ARGS="${tmp}/fc.out"; : > "${FAKE_ARGS}"; add_hours="${tmp}/submit_hourly_add_hours.sh"; bash "${tmp}/fc.sh" 2>/dev/null
grep -qx -- '--time=04:00:00' "${tmp}/fc.out" && ! grep -qx -- '--time=12:00:00' "${tmp}/fc.out" && grep -qx -- '--qos=xlarge' "${tmp}/fc.out" && grep -qx -- '--qos=small' "${tmp}/fc.out" && grep -qx -- '--time=3-00:00:00' "${tmp}/fc.out" && ok "fc_job call line" || bad "fc_job call line"
export FAKE_ARGS="${tmp}/args"
# the two submitters' monitor lines (dummy values)
for sub in l2d_s6_submit_Ver4 l2d_cpl_submit_Ver2; do
  ln=$(grep -h 'sbatch --parsable --qos=small --time=3-00:00:00' "${here}/../${sub}.sh" 2>/dev/null | grep -v echo | head -1 | sed -E 's/^.*monitor=(\$\(.*\)) \|\|.*$/monitor=\1/')
  if [[ -n "${ln}" ]]; then add_hours="${M}"; array=777; : > "${FAKE_ARGS}"; ( eval "${ln}" ) >/dev/null 2>&1 || true
    grep -q 'THRESHOLD_HOURS=1' "${FAKE_ARGS}" && grep -q 'CHECK_INTERVAL_SECONDS=900' "${FAKE_ARGS}" && ok "monitor line of ${sub}" || bad "monitor line of ${sub}"
  else echo "skip ${sub} (monitor line not found beside the test)"; fi
done
# --time after the script name is not read
run --qos=xxlarge --time=01:00:00 "${tmp}/job.sh" --time=99:00:00; [[ ${rc} == 0 ]] && ok "time after script not read" || bad "time after script"
run --qos=xxlarge "${tmp}/job.sh" --time=01:00:00; [[ ${rc} == 1 ]] && ok "time after script not read (none before: refused)" || bad "time after script 2"
bash -n "${here}/sbatch" && ok "bash -n" || bad "bash -n"
if command -v shellcheck >/dev/null; then shellcheck -S warning "${here}/sbatch" && ok shellcheck || bad shellcheck; else echo "skip shellcheck (not installed)"; fi
exit ${fail}
