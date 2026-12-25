#!/usr/bin/env bash
# Tests of hpc/qos_xxlarge/sbatch (L2D_QOS2) with a false sbatch; nothing is submitted. Works on copies in a temporary folder.
# Usage: bash hpc/qos_xxlarge/test_wrapper.sh   (runs once with each bash found: /bin/bash, /opt/homebrew/bin/bash)
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"; study="$(cd "${here}/../.." && pwd -P)"
if [[ -z "${BASH_UNDER_TEST:-}" ]]; then
  rc=0; seen=""
  for b in /bin/bash /opt/homebrew/bin/bash "${BASH}"; do
    [[ -x "${b}" ]] || continue
    v="$("${b}" -c 'echo ${BASH_VERSION}')"; [[ " ${seen} " == *" ${v} "* ]] && continue; seen="${seen} ${v}"
    BASH_UNDER_TEST="${b}" "${b}" "${here}/test_wrapper.sh" || rc=1
  done
  exit ${rc}
fi

T="$(mktemp -d "${TMPDIR:-/tmp}/qosxx.XXXXXX")"; T="$(cd "${T}" && pwd -P)"; trap 'rm -rf "${T}"' EXIT
mkdir -p "${T}/hpc/qos_xxlarge" "${T}/hpc/qos_xlarge_v2" "${T}/hpc/qos_xlarge" "${T}/real" "${T}/sh"
cp "${here}/sbatch" "${T}/hpc/qos_xxlarge/sbatch"; cp "${study}/hpc/qos_xlarge_v2/sbatch" "${T}/hpc/qos_xlarge_v2/sbatch"
printf '#!/bin/sh\necho OLD_WRAPPER\nexit 99\n' > "${T}/hpc/qos_xlarge/sbatch"
ln -s "${BASH_UNDER_TEST}" "${T}/sh/bash"
cat > "${T}/real/sbatch" <<'FAKE'
#!/bin/sh
: > "$FAKE_DIR/args"; for a in "$@"; do printf '%s\n' "$a" >> "$FAKE_DIR/args"; done
printf '%s\n' "${SBATCH_QOS-unset}" > "$FAKE_DIR/envqos"; printf '%s\n' "$PATH" > "$FAKE_DIR/path"
echo x >> "$FAKE_DIR/calls"
echo 4242
exit "${FAKE_RC:-0}"
FAKE
chmod +x "${T}"/hpc/*/sbatch "${T}/real/sbatch"
export FAKE_DIR="${T}"; unset SBATCH_QOS
new="${T}/hpc/qos_xxlarge"; old="${T}/hpc/qos_xlarge_v2"; base="${T}/sh:${T}/real:/usr/bin:/bin"
P1="${new}:${base}"
pass=0; fail=0
ok() { if eval "$2"; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $1"; sed 's/^/   err: /' "${T}/err" 2>/dev/null; fi; }
run() {   # PATH, program, args...
  local p="$1"; shift; rm -f "${T}/args" "${T}/calls" "${T}/envqos" "${T}/path"
  out="$(PATH="${p}" "$@" 2>"${T}/err")"; rc=$?
}
W() { run "${P1}" "${new}/sbatch" "$@"; }
got() { printf '%s\n' "$@" | cmp -s - "${T}/args"; }
has() { grep -qxF -e "$1" "${T}/args" 2>/dev/null; }
refused() { [[ ${rc} -ne 0 && ! -e "${T}/calls" && -z "${out}" ]]; }

# 1. spellings of the qos (used alone, point 5)
W --qos=xlarge --time=04:00:00 j.sh;   ok "--qos=" 'got --qos=xxlarge --time=12:00:00 j.sh && [[ $out == 4242 && $rc == 0 ]]'
W --qos xlarge -t 04:00:00 j.sh;       ok "--qos x, -t x" 'got --qos xxlarge -t 12:00:00 j.sh'
W -q xlarge --time 240 j.sh;           ok "-q x, --time x" 'got -q xxlarge --time 12:00:00 j.sh'
W -qxlarge -t4:00:00 j.sh;             ok "-qx, -tx" 'got -qxxlarge -t12:00:00 j.sh'
SBATCH_QOS=xlarge W --time=4:00:00 j.sh; ok "SBATCH_QOS" 'got --time=12:00:00 j.sh && grep -qx xxlarge "${T}/envqos"'
SBATCH_QOS=xlarge W --qos=small --time=04:00:00 j.sh; ok "command line over SBATCH_QOS" 'got --qos=small --time=04:00:00 j.sh'
W --qos=small --time=04:00:00 j.sh;    ok "small unchanged" 'got --qos=small --time=04:00:00 j.sh && [[ ! -s "${T}/err" ]]'
W --qos=xxlarge j.sh;                  ok "xxlarge unchanged, no time rule" 'got --qos=xxlarge j.sh'
W j.sh --qos=xlarge -t 1;              ok "script arguments unchanged" 'got j.sh --qos=xlarge -t 1'
W --nice --qos=xlarge -t 4:00:00 j.sh; ok "optional-value option before qos" 'got --nice --qos=xxlarge -t 12:00:00 j.sh'
W;                                     ok "no arguments" '[[ $rc == 0 && $out == 4242 && $(wc -c < "${T}/args") -eq 0 ]]'
# 2. time limits
for t in 04:00:00 4:00:00 240 240:00 0-4 0-04:00 0-04:00:00; do W --qos=xlarge --time=$t j.sh; ok "4 h as $t" 'has --time=12:00:00'; done
for t in 00:30:00 30 03:59:59 05:00:00 12:00:00 0-12 720; do W --qos=xlarge --time=$t j.sh; ok "$t stays" 'has --time=$t && has --qos=xxlarge'; done
for t in 12:00:01 721 1-0 3-00:00:00 UNLIMITED 0 abc 1:2:3:4 -1 ""; do W --qos=xlarge "--time=$t" j.sh; ok "refuse '$t'" 'refused'; done
W --qos=xlarge j.sh;                   ok "refuse no time" 'refused'
# 3. monitor
M=/h/submit_hourly_add_hours.sh
W --qos=small --export=ALL,THRESHOLD_HOURS=1,DRY_RUN=FALSE,CHECK_INTERVAL_SECONDS=900 $M 7 3
ok "monitor back" 'got --qos=small --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE $M 7 3'
W --qos=small --export ALL,CHECK_INTERVAL_SECONDS=900,THRESHOLD_HOURS=1 $M 7
ok "monitor, separate value, other order" 'got --qos=small --export ALL,THRESHOLD_HOURS=3 $M 7'
W --qos=small --export=ALL,THRESHOLD_HOURS=2,CHECK_INTERVAL_SECONDS=900 $M 7
ok "other threshold left" 'has --export=ALL,THRESHOLD_HOURS=2,CHECK_INTERVAL_SECONDS=900 && grep -q "left alone" "${T}/err"'
W --qos=small --export=ALL,THRESHOLD_HOURS=3 $M 7; ok "3 passes silently" 'has --export=ALL,THRESHOLD_HOURS=3 && [[ ! -s "${T}/err" ]]'
W --qos=small --export=ALL,THRESHOLD_HOURS=1,CHECK_INTERVAL_SECONDS=900 other.sh
ok "not the monitor: unchanged" 'has --export=ALL,THRESHOLD_HOURS=1,CHECK_INTERVAL_SECONDS=900'
# 4. real program, PATH, log, stdout, exit code, quoting
W --qos=xlarge -t 4:00:00 j.sh
ok "own folder off PATH" '! grep -qF "${new}" "${T}/path"'
ok "log line" 'grep -q "qos xlarge changed to xxlarge" "${new}/log/qos_xxlarge.log"'
run "${new}:${old}:${T}/hpc/qos_xlarge:${base}" "${new}/sbatch" --qos=xlarge -t 4:00:00 j.sh
ok "skips both xlarge wrappers" '[[ $out == 4242 ]] && has --qos=xxlarge'
FAKE_RC=7 W --qos=xlarge -t 4:00:00 j.sh; ok "exit code" '[[ $rc == 7 && $out == 4242 ]]'
W --qos=xlarge -t 4:00:00 "--comment=a b, c" --export=ALL,A=1,B=x,y "/p q/j.sh" "x y" ""
ok "spaces and commas" 'got --qos=xxlarge -t 12:00:00 "--comment=a b, c" --export=ALL,A=1,B=x,y "/p q/j.sh" "x y" ""'
W --qos=xlarge -t 4:00:00 -- j.sh --qos=xlarge; ok "script after --" 'got --qos=xxlarge -t 12:00:00 -- j.sh --qos=xlarge'
W --qos=small --export=ALL,THRESHOLD_HOURS=1,CHECK_INTERVAL_SECONDS=900 -- $M 7
ok "monitor after --" 'has --export=ALL,THRESHOLD_HOURS=3'
run "${new}:${T}/sh:/usr/bin:/bin" "${new}/sbatch" --qos=xlarge -t 1 j.sh; ok "no real sbatch" 'refused && [[ $rc == 127 ]]'

# chain, as the callers call: caller -> qos_xlarge_v2/sbatch -> new wrapper (first on PATH) -> real
source "${study}/hpc/l2d_a4o_gate_Ver2.sh"; source "${study}/hpc/l2d_a4_score_gate_Ver2.sh"
C() { run "${P1}" "${old}/sbatch" "$@"; }
C --parsable --qos=xlarge --time="04:00:00" --mem=16G --cpus-per-task=1 --exclude="n1,n2" --array="1-1000" --job-name=kn2_u \
  --output="/o d/u_%A_%a.out" --error=/o/u.err --export=ALL,KN_TABLE=t.tsv,KN_SUPERSEDE= /k/task.sh
ok "chain array" '[[ $out == 4242 && $rc == 0 ]] && got --parsable --qos=xxlarge --time=12:00:00 --mem=16G --cpus-per-task=1 --exclude=n1,n2 --array=1-1000 --job-name=kn2_u "--output=/o d/u_%A_%a.out" --error=/o/u.err --export=ALL,KN_TABLE=t.tsv,KN_SUPERSEDE= /k/task.sh'
C --parsable --qos=xlarge --time=04:00:00 --mem=32G --job-name=kn2_s --export=ALL /k/job.sh
ok "chain single job" '[[ $out == 4242 ]] && got --parsable --qos=xxlarge --time=12:00:00 --mem=32G --job-name=kn2_s --export=ALL /k/job.sh'
C --parsable --qos=xlarge --time=00:30:00 --job-name=kn2_prep --export=ALL /k/prep.sh
ok "chain 00:30:00 job" '[[ $out == 4242 ]] && got --parsable --qos=xxlarge --time=00:30:00 --job-name=kn2_prep --export=ALL /k/prep.sh'
for f in l2d_a4o_monitor l2d_a4s_monitor; do
  rm -f "${T}/args"; out="$(PATH="${P1}" $f "${old}/sbatch" $M 999 2>"${T}/err")"
  ok "chain monitor $f" '[[ $out == 4242 ]] && got --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE $M 999 3'
done
FAKE_RC=5 C --parsable --qos=xlarge --time=04:00:00 /k/job.sh; ok "chain exit code" '[[ $rc == 5 ]]'
# both folders on PATH, either order, plain "sbatch" and the callers' explicit path: ends, one call to the real one
for p in "${new}:${old}:${base}" "${old}:${new}:${base}"; do
  for prog in sbatch "${old}/sbatch" "${new}/sbatch"; do
    for q in xlarge xxlarge; do
      run "${p}" "${prog}" --qos=$q --time=04:00:00 j.sh
      ok "no loop ${p%%:*} ${prog##*/hpc/} $q" '[[ $out == 4242 && $(wc -l < "${T}/calls") -eq 1 ]] && grep -q "xx\?large" "${T}/args"'
    done
  done
done
ok "bash -n" '"${BASH_UNDER_TEST}" -n "${here}/sbatch" && "${BASH_UNDER_TEST}" -n "${here}/test_wrapper.sh"'
echo "bash ${BASH_VERSION}: ${pass} passed, ${fail} failed"
[[ ${fail} -eq 0 ]]
