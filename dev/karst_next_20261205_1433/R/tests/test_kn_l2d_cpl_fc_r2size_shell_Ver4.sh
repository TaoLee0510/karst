#!/usr/bin/env bash
# test_kn_l2d_cpl_fc_r2size_shell_Ver4.sh -- the shell side of step L2D_C.F5r2: the protocol file made again (hpc/l2d_cpl_fc_protocol_Ver4.sh), the Ver4 submitters through the FAKE sbatch, and what the Ver3 gate does with the new protocol file.
#   bash R/tests/test_kn_l2d_cpl_fc_r2size_shell_Ver4.sh        (needs no R; scratch results_local/l2d_cpl_fc_dev/r2shell, removed by the caller)
# The fake commands are the ones of R/tests/fake_hpc_run_Ver3.sh (a fake sbatch that enforces the queue's time limit and Slurm's comma rule and logs every final line; a fake squeue, sacct, apptainer, stat, date, sha256sum; the REAL queue
# wrapper first on the PATH). Nothing runs on a cluster. A NEW file.
set -u
STUDY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
FAKE="${STUDY}/results_local/l2d_cpl_fc_dev/r2shell"; rm -rf "${FAKE}"; mkdir -p "${FAKE}"
MS="${FAKE}/ms"; LABEL=l2d_cpl_20261221; ROOT="results_hpc/l2d/${LABEL}"
pass=0; fail=0; OUT=""; RC=0
ok() { if [[ "$1" == 0 ]]; then pass=$((pass + 1)); echo "PASS $2"; else fail=$((fail + 1)); echo "FAIL $2"; echo "     (last exit ${RC}; last output: $(echo "${OUT}" | tail -4 | cut -c1-260 | tr '\n' '|'))"; fi; }
sha1() { shasum -a 256 "$1" | awk '{print $1}'; }
mkfix() {
  rm -rf "${MS}"; mkdir -p "${MS}"/{R,hpc/qos_xlarge_v2,scripts,isolation,log,design,"${ROOT}/tables",lib_l2d_cpl_code/sim/landscape,lib_l2d_cpl_rvsim/rvsim,lib_alfak_dev_f93b2d2/alfakR/R}
  cp "${STUDY}"/R/*.R "${MS}/R/"; cp "${STUDY}"/hpc/*.sh "${STUDY}"/hpc/*.txt "${MS}/hpc/"; cp "${STUDY}/hpc/qos_xlarge_v2/sbatch" "${MS}/hpc/qos_xlarge_v2/"; cp "${STUDY}"/scripts/*.sh "${STUDY}"/scripts/*.py "${MS}/scripts/" 2>/dev/null; cp "${STUDY}/isolation/SEALED.tsv" "${MS}/isolation/"
  cp "${STUDY}/design/D2d_COUPLING_FC_r4.md" "${MS}/design/"; cp "${STUDY}/log/ruling_l2d_cpl_fc_R2.txt" "${MS}/log/"
  echo "sif" > "${MS}/sif.img"; printf 'efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9\n7 8\n' > "${MS}/log/sif_verified.txt"
  for f in BUILD.tsv sim/sim_api.R sim/landscape/kn_landscape.R sim/landscape/landscape.R; do echo "dummy $f" > "${MS}/lib_l2d_cpl_code/${f}"; done; echo "dummy" > "${MS}/lib_l2d_cpl_rvsim/rvsim/sources.tsv"; echo d > "${MS}/lib_alfak_dev_f93b2d2/alfakR/DESCRIPTION"; echo r > "${MS}/lib_alfak_dev_f93b2d2/alfakR/R/alfakR.rdb"
  local t="${MS}/${ROOT}/tables"
  for k in landscapes populations datasets manifest; do printf 'a\tb\n1\t2\n' > "${t}/l2d_cpl_${k}.tsv"; done
  for k in ref_first ref_main fc_first fc_main fc_first_u4 fc_main_u4 check probe units; do printf 'task\tx\tsplit\n1\ta\tdevelopment\n2\tb\tdevelopment\n' > "${t}/tasks_l2d_cpl_fc_${k}.tsv"; done
}
# the first protocol file, from the Ver3 list (as the `protocol` job of step C.F4_fix2 made it)
write_first() {
  local pf="${MS}/${ROOT}/protocol_fc_sha256.txt" line p opt; rm -f "${pf}"
  while IFS= read -r line; do line="${line%%#*}"; line="$(echo "${line}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"; [[ -n "${line}" ]] || continue; opt=0; [[ "${line}" == \?* ]] && { opt=1; line="${line#\?}"; }; p="${line//@LABEL@/${LABEL}}"
    [[ -e "${MS}/${p}" ]] || { [[ ${opt} == 1 ]] && continue; echo "fixture: ${p} is missing" >&2; continue; }; printf '%s  %s\n' "$(sha1 "${MS}/${p}")" "${p}" >> "${pf}"; done < "${MS}/hpc/l2d_cpl_fc_protocol_list_Ver3.txt"
}
# fakes: let the helper of the node test make them (it runs `bash -c true` on the fake PATH)
mkfix; mkdir -p "${FAKE}/hm"
bash "${STUDY}/R/tests/fake_hpc_run_Ver3.sh" "${MS}" "${FAKE}" -c true > /dev/null 2>&1
run() {   # [ENV=VALUE ...] -- script args... ; the output in $OUT, the status in $RC
  local envx=(); while [[ $# -gt 0 && "$1" != "--" ]]; do envx+=("$1"); shift; done; shift
  OUT="$(cd "${MS}" && env -i HOME="${FAKE}/hm" PATH="${MS}/hpc/qos_xlarge_v2:${FAKE}/bin:/usr/bin:/bin:/usr/sbin:/sbin" FAKE_DIR="${FAKE}" KN_HPC_STUDY_DIR="${MS}" KN_SIF="${MS}/sif.img" ${envx[@]+"${envx[@]}"} /opt/homebrew/bin/bash -c 'stat() { if [[ "$1" == -c ]]; then echo "7 8"; else command stat "$@"; fi; }; date() { if [[ "${1:-}" == --iso-8601=seconds ]]; then command date "+%Y-%m-%dT%H:%M:%S%z"; else command date "$@"; fi; }; sha256sum() { shasum -a 256 "$@"; }; export -f stat date sha256sum; exec bash "$@"' bash "$@" 2>&1)"; RC=$?
}
PF="${MS}/${ROOT}/protocol_fc_sha256.txt"; KEPT="${MS}/${ROOT}/protocol_fc_sha256_first.txt"
PW=hpc/l2d_cpl_fc_protocol_Ver4.sh; LST=hpc/l2d_cpl_fc_protocol_list_Ver4.txt
echo "== the protocol file made again (hpc/l2d_cpl_fc_protocol_Ver4.sh)"
write_first; FIRST_SHA="$(sha1 "${PF}")"; N1="$(grep -c . "${PF}")"; cp "${PF}" "${FAKE}/first_copy.txt"
run -- "${PW}" --l2d-root "${ROOT}" --list "${LST}"
ok "$([[ ${RC} == 1 && "${OUT}" == *", not ec446813511a8c0a9e68efceb06c0cb2a41c733bc235b3dfc554faa912321895: it is not the file this step makes again"* && ! -e "${KEPT}" && "$(sha1 "${PF}")" == "${FIRST_SHA}" ]] && echo 0 || echo 1)" "a first protocol file with another sha256 than the first version's is refused; nothing moved"
run -- "${PW}" --l2d-root "${ROOT}" --list hpc/l2d_cpl_fc_protocol_list_Ver3.txt
ok "$([[ ${RC} == 1 && "${OUT}" == *"--list must be ${LST}"* ]] && echo 0 || echo 1)" "another list than the Ver4 list is refused"
run -- "${PW}" --l2d-root results_hpc/l2d/other --list "${LST}"
ok "$([[ ${RC} == 1 && "${OUT}" == *"--l2d-root must be results_hpc/l2d/l2d_cpl_<date>"* ]] && echo 0 || echo 1)" "a folder that is not a stage-C label folder is refused"
run SLURM_JOB_ID=1 "KN_L2D_PROTOCOL_TEST_FIRST_SHA=${FIRST_SHA}" -- "${PW}" --l2d-root "${ROOT}" --list "${LST}"
ok "$([[ ${RC} == 1 && "${OUT}" == *"is set under Slurm"* && ! -e "${KEPT}" ]] && echo 0 || echo 1)" "the test hook for the first sha256 is refused under Slurm"
# a file of the first protocol file that changed since
echo "changed" >> "${MS}/${ROOT}/tables/tasks_l2d_cpl_fc_ref_first.tsv"
run "KN_L2D_PROTOCOL_TEST_FIRST_SHA=${FIRST_SHA}" -- "${PW}" --l2d-root "${ROOT}" --list "${LST}"
ok "$([[ ${RC} == 1 && "${OUT}" == *"a line of the first protocol file is not in the new one unchanged"*"tasks_l2d_cpl_fc_ref_first.tsv"* && ! -e "${KEPT}" && ! -e "${MS}/${ROOT}/protocol_fc_sha256_new.tmp" && "$(sha1 "${PF}")" == "${FIRST_SHA}" ]] && echo 0 || echo 1)" "a file of the first protocol file that changed since is a refusal that names it; nothing moved, no half-made file left"
mkfix; write_first
rm -f "${MS}/log/ruling_l2d_cpl_fc_R2.txt"; run "KN_L2D_PROTOCOL_TEST_FIRST_SHA=${FIRST_SHA}" -- "${PW}" --l2d-root "${ROOT}" --list "${LST}"
ok "$([[ ${RC} == 1 && "${OUT}" == *"log/ruling_l2d_cpl_fc_R2.txt, a file of ${LST}, does not exist"* && ! -e "${KEPT}" && ! -e "${MS}/${ROOT}/protocol_fc_sha256_new.tmp" ]] && echo 0 || echo 1)" "a file of the Ver4 list that does not exist (the ruling file) is a refusal; nothing moved, no half-made file left"
# L2D_C.F5r2_fix (S2): a leftover of a killed call is removed, never taken for a protocol file
mkfix; write_first; : > "${MS}/${ROOT}/protocol_fc_sha256_new.tmp"; : > "${MS}/${ROOT}/protocol_fc_sha256_first.part"
HOOK="KN_L2D_PROTOCOL_TEST_FIRST_SHA=${FIRST_SHA}"
run "${HOOK}" "KN_L2D_PROTOCOL_TEST_STOP_AFTER=tmp" -- "${PW}" --l2d-root "${ROOT}" --list "${LST}"
ok "$([[ ${RC} == 137 && "${OUT}" == *"removed the leftover"*"protocol_fc_sha256_first.part"* && "${OUT}" == *"removed the leftover"*"protocol_fc_sha256_new.tmp"* && "$(sha1 "${PF}")" == "${FIRST_SHA}" && ! -e "${KEPT}" && -e "${MS}/${ROOT}/protocol_fc_sha256_new.tmp" ]] && echo 0 || echo 1)" "S2, a call killed after the new file was written: the protocol file is still the first version (it exists at every moment), the stale .part and .tmp of the call before were removed, nothing is kept yet"
run "${HOOK}" "KN_L2D_PROTOCOL_TEST_STOP_AFTER=copy" -- "${PW}" --l2d-root "${ROOT}" --list "${LST}"
ok "$([[ ${RC} == 137 && "$(sha1 "${PF}")" == "${FIRST_SHA}" && "$(sha1 "${KEPT}")" == "${FIRST_SHA}" && ! -e "${MS}/${ROOT}/protocol_fc_sha256_first.part" ]] && echo 0 || echo 1)" "S2, a call killed after the first version was copied: the protocol file is still the first version, the kept copy has its sha256"
run -- hpc/l2d_cpl_fc_job_submit_Ver4.sh protocol-again --fc-label "${LABEL}" --queue xlarge --estimate "repeat after a kill" -- --list "${LST}"
ok "$([[ ${RC} == 0 ]] && echo 0 || echo 1)" "S2, the submitter accepts a repeat when the kept copy stands beside the UNCHANGED first file (a killed call)"
run "KN_L2D_PROTOCOL_TEST_FIRST_SHA=${FIRST_SHA}" -- "${PW}" --l2d-root "${ROOT}" --list "${LST}"
N2="$(grep -c . "${PF}")"
ok "$([[ ${RC} == 0 && -f "${KEPT}" && "$(sha1 "${KEPT}")" == "${FIRST_SHA}" && ${N2} == $((N1 + 6)) && "${OUT}" == *"sha256 of the new protocol file: $(sha1 "${PF}")"* && "${OUT}" == *"every one of the ${N1} lines of the first file is in the new file unchanged"* ]] && echo 0 || echo 1)" "the protocol file is made again: the first version is kept byte for byte (${N1} lines), the new file holds ${N2} (6 more)"
ok "$([[ "${OUT}" == *"holds the first version already (a killed call): going on"* ]] && echo 0 || echo 1)" "S2, the call repeated after the kill reused the kept copy and went on to the end"
ok "$(for p in log/ruling_l2d_cpl_fc_R2.txt R/kn_l2d_cpl_fc_score_Ver4.R hpc/l2d_cpl_fc_job_Ver4.sh hpc/l2d_cpl_fc_job_submit_Ver4.sh hpc/l2d_cpl_fc_protocol_Ver4.sh hpc/l2d_cpl_fc_protocol_list_Ver4.txt; do grep -q "^$(sha1 "${MS}/${p}")  ${p}$" "${PF}" || { echo 1; exit; }; done; echo 0)" "the new file holds each of the six new names with the sha256 of its file now"
ok "$([[ "$(grep -v -x -F -f "${KEPT}" "${PF}" | awk '{print $2}' | sort | tr '\n' ' ')" == "R/kn_l2d_cpl_fc_score_Ver4.R hpc/l2d_cpl_fc_job_Ver4.sh hpc/l2d_cpl_fc_job_submit_Ver4.sh hpc/l2d_cpl_fc_protocol_Ver4.sh hpc/l2d_cpl_fc_protocol_list_Ver4.txt log/ruling_l2d_cpl_fc_R2.txt " ]] && echo 0 || echo 1)" "the lines that are in the new file and not in the first are exactly those six (the printed list says the same: $(echo "${OUT}" | grep -c '^  + ') added)"
run "KN_L2D_PROTOCOL_TEST_FIRST_SHA=${FIRST_SHA}" -- "${PW}" --l2d-root "${ROOT}" --list "${LST}"
ok "$([[ ${RC} == 1 && "${OUT}" == *"the protocol file was made again already"* ]] && echo 0 || echo 1)" "the protocol script run again is refused; nothing overwritten"

echo "== what the Ver3 gate (array submitter and array task) does with the first and the new protocol file"
cp "${PF}" "${FAKE}/new_copy.txt"
gate() {   # script table: the gate-only mode of the Ver3 array scripts, run on the fake PATH (the submitter takes `forecast TABLE --fc-label L --lib ENGINE`, the array task the environment)
  if [[ "$1" == *submit* ]]; then run KN_L2D_CPLFC_GATE_ONLY=1 -- "$1" forecast "$2" --fc-label "${LABEL}" --lib lib_alfak_dev_f93b2d2
  else run KN_L2D_CPLFC_GATE_ONLY=1 "KN_L2D_LABEL=${LABEL}" "KN_TABLE=$2" "KN_RUN2_LIBS=${MS}/lib_alfak_dev_f93b2d2" -- "$1"; fi
}
hash1() { sha1 "$1"; }
gates() {   # the six-line gate files of the ref and the form tables, for the protocol file that is there now
  local code lib eng prot; code="$(hash1 "${MS}/lib_l2d_cpl_code/BUILD.tsv")"; lib="$(hash1 "${MS}/lib_l2d_cpl_rvsim/rvsim/sources.tsv")"; eng="$(hash1 "${MS}/lib_alfak_dev_f93b2d2/alfakR/DESCRIPTION");$(hash1 "${MS}/lib_alfak_dev_f93b2d2/alfakR/R/alfakR.rdb")"; prot="$(hash1 "${PF}")"
  printf 'PASS\nlabel=%s\ncode_build=%s\nlibrary_build=%s\nengine_build=%s\nprotocol_sha256=%s\nwhat was read: a test\n' "${LABEL}" "${code}" "${lib}" "${eng}" "${prot}" > "${MS}/log/gate_l2d_cpl_fc_ref.txt"
}
for SC in hpc/l2d_cpl_fc_submit_Ver3.sh hpc/l2d_cpl_fc_array_task_Ver3.sh; do
  cp "${FAKE}/first_copy.txt" "${PF}"; gate "${SC}" "${ROOT}/tables/tasks_l2d_cpl_fc_check.tsv"
  ok "$([[ ${RC} == 0 ]] && echo 0 || echo 1)" "${SC##*/}: the first protocol file: the gate of a check table passes (exit 0)"
  gates; gate "${SC}" "${ROOT}/tables/tasks_l2d_cpl_fc_ref_main.tsv"
  ok "$([[ ${RC} == 0 ]] && echo 0 || echo 1)" "${SC##*/}: a gate file of ref_main written under the FIRST protocol file passes under it"
  cp "${FAKE}/new_copy.txt" "${PF}"; gate "${SC}" "${ROOT}/tables/tasks_l2d_cpl_fc_check.tsv"
  ok "$([[ ${RC} == 0 ]] && echo 0 || echo 1)" "${SC##*/}: the NEW protocol file: the gate of a check table passes (every name of the Ver3 list is in it, every listed sha256 equal)"
  gate "${SC}" "${ROOT}/tables/tasks_l2d_cpl_fc_ref_main.tsv"
  ok "$([[ ${RC} != 0 && "${OUT}" == *"does not name the protocol file"* ]] && echo 0 || echo 1)" "${SC##*/}: the gate file of ref_main written under the FIRST protocol file is refused under the NEW one (line 6 names the other protocol file): the gates are written after the protocol file is made again"
  gates; gate "${SC}" "${ROOT}/tables/tasks_l2d_cpl_fc_ref_main.tsv"
  ok "$([[ ${RC} == 0 ]] && echo 0 || echo 1)" "${SC##*/}: the gate file written under the NEW protocol file passes"
  echo "tamper" >> "${MS}/R/kn_l2d_cpl_fc_score_Ver4.R"; gate "${SC}" "${ROOT}/tables/tasks_l2d_cpl_fc_check.tsv"
  ok "$([[ ${RC} != 0 && "${OUT}" == *"differs from its listed sha256"* ]] && echo 0 || echo 1)" "${SC##*/}: a Ver4 file edited after the protocol file was made is refused by the gate (the new files are in the protocol file)"
  cp "${STUDY}/R/kn_l2d_cpl_fc_score_Ver4.R" "${MS}/R/"
done

echo "== the Ver4 submitter through the fake sbatch"
J=hpc/l2d_cpl_fc_job_submit_Ver4.sh; J3=hpc/l2d_cpl_fc_job_submit_Ver3.sh; TBL="${ROOT}/tables"
cp "${FAKE}/new_copy.txt" "${PF}"; : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"
run -- "${J}" checks --fc-label "${LABEL}" --queue xlarge --estimate "R2 by size, a test" -- --tasks "${TBL}/tasks_l2d_cpl_fc_check.tsv" --tag r2size
fin="$(grep 'script=l2d_cpl_fc_job_Ver4.sh' "${FAKE}/sbatch.log" | tail -1)"
ok "$([[ ${RC} == 0 && "${fin}" == *"qos=xlarge"*"time=04:00:00"*"name=kn2_l2d_cpl_fc_checks"*"script=l2d_cpl_fc_job_Ver4.sh"* ]] && echo 0 || echo 1)" "checks --tag r2size: submitted as one job of hpc/l2d_cpl_fc_job_Ver4.sh, qos xlarge, 04:00:00 (final line: ${fin:0:100})"
ok "$([[ "$(grep -c 'script=submit_hourly_add_hours.sh' "${FAKE}/sbatch.log")" == 1 ]] && echo 0 || echo 1)" "the job has its add-hours monitor (qos small, 3 days)"
SLOG="$(ls "${MS}"/log/L2d_cpl/submissions/*fc_job.txt | tail -1)"
ok "$(grep -q -- '--tag r2size' "${SLOG}" && echo 0 || echo 1)" "the submission log names the arguments (--tag r2size)"
ok "$(grep -q 'kn_l2d_cpl_fc_score_Ver4.R' "${SLOG}" && grep -q 'hpc/l2d_cpl_fc_protocol_Ver4.sh' "${SLOG}" && grep -q 'hpc/l2d_cpl_fc_job_Ver4.sh' "${SLOG}" && ! grep -q 'kn_l2d_cpl_fc_score_Ver3.R' "${SLOG}" && echo 0 || echo 1)" "the static check of the submission covers the Ver4 score script, the Ver4 job script and the protocol script, and not the Ver3 score script"
run -- "${J}" checks --fc-label "${LABEL}" --queue xlarge --estimate t -- --tasks "${TBL}/tasks_l2d_cpl_fc_check.tsv" --tag r2size --node-kinds "${TBL}/tasks_l2d_cpl_fc_probe.tsv"
ok "$([[ ${RC} == 1 && "${OUT}" == *"--tag r2size takes no --node-kinds"* ]] && echo 0 || echo 1)" "checks --tag r2size with --node-kinds: refused"
run -- "${J}" checks --fc-label "${LABEL}" --queue xlarge --estimate t -- --tasks "${TBL}/tasks_l2d_cpl_fc_check.tsv" --tag r2size2
ok "$([[ ${RC} == 1 && "${OUT}" == *"--tag is kinds, r2rerun or r2size"* ]] && echo 0 || echo 1)" "checks with another tag: refused (kinds, r2rerun or r2size)"
run -- "${J3}" checks --fc-label "${LABEL}" --queue xlarge --estimate t -- --tasks "${TBL}/tasks_l2d_cpl_fc_check.tsv" --tag r2size
ok "$([[ ${RC} == 1 && "${OUT}" == *"--tag is kinds or r2rerun"* ]] && echo 0 || echo 1)" "Ver3 submitter: --tag r2size is refused (why a Ver4 submitter is needed)"
printf 'item\tx\n' > "${MS}/${ROOT}/tables/l2d_cpl_fc_checks_r2size.tsv"
run -- "${J}" checks --fc-label "${LABEL}" --queue xlarge --estimate t -- --tasks "${TBL}/tasks_l2d_cpl_fc_check.tsv" --tag r2size
ok "$([[ ${RC} == 1 && "${OUT}" == *"the checks table of this reading exists (never overwritten)"* ]] && echo 0 || echo 1)" "an existing r2size table: refused (a reading is never overwritten)"
rm -f "${MS}/${ROOT}/tables/l2d_cpl_fc_checks_r2size.tsv"
# every mode that ran the Ver3 score script runs the Ver4 one, and no mode runs the old one
nv4="$(grep -c 'script=R/kn_l2d_cpl_fc_score_Ver4.R' "${STUDY}/hpc/l2d_cpl_fc_job_Ver4.sh")"; nv3="$(grep -c 'script=R/kn_l2d_cpl_fc_score_Ver3.R' "${STUDY}/hpc/l2d_cpl_fc_job_Ver4.sh")"; nv3o="$(grep -c 'script=R/kn_l2d_cpl_fc_score_Ver3.R' "${STUDY}/hpc/l2d_cpl_fc_job_Ver3.sh")"
ok "$([[ ${nv4} == ${nv3o} && ${nv3} == 0 && ${nv4} == 8 ]] && echo 0 || echo 1)" "the Ver4 job script runs R/kn_l2d_cpl_fc_score_Ver4.R in all ${nv4} modes that ran the Ver3 score script (${nv3o}); none runs the Ver3 one"
ok "$(grep -q 'protocol-again) script=hpc/l2d_cpl_fc_protocol_Ver4.sh' "${STUDY}/hpc/l2d_cpl_fc_job_Ver4.sh" && grep -q 'KN_L2D_FC_MODE}" == protocol-again ]]; then bash' "${STUDY}/hpc/l2d_cpl_fc_job_Ver4.sh" && echo 0 || echo 1)" "the Ver4 job script runs the protocol script with bash (not Rscript) in mode protocol-again"
echo "== MODE protocol-again"
: > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"; cp "${FAKE}/first_copy.txt" "${PF}"; rm -f "${KEPT}"
run -- "${J}" protocol-again --fc-label "${LABEL}" --queue xlarge --estimate "the protocol file made again, a test" -- --list "${LST}"
fin="$(grep 'script=l2d_cpl_fc_job_Ver4.sh' "${FAKE}/sbatch.log" | tail -1)"
ok "$([[ ${RC} == 0 && "${fin}" == *"name=kn2_l2d_cpl_fc_protocol-again"* && "${fin}" == *"qos=xlarge"* ]] && echo 0 || echo 1)" "protocol-again: submitted as one job (final line: ${fin:0:110})"
run -- "${J}" protocol-again --fc-label "${LABEL}" --queue xlarge --estimate t -- --list hpc/l2d_cpl_fc_protocol_list_Ver3.txt
ok "$([[ ${RC} == 1 && "${OUT}" == *"--list is ${LST}"* ]] && echo 0 || echo 1)" "protocol-again with the Ver3 list: refused"
run -- "${J}" protocol-again --fc-label "${LABEL}" --queue xlarge --estimate t --
ok "$([[ ${RC} != 0 ]] && echo 0 || echo 1)" "protocol-again without ARGS: refused"
cp "${FAKE}/new_copy.txt" "${PF}"; echo kept > "${KEPT}"; run -- "${J}" protocol-again --fc-label "${LABEL}" --queue xlarge --estimate t -- --list "${LST}"
ok "$([[ ${RC} == 1 && "${OUT}" == *"protocol_fc_sha256_first.txt exists and the protocol file is not the first version: it was made again already"* ]] && echo 0 || echo 1)" "protocol-again when the first version is kept and the protocol file is changed: refused at the submitter"
rm -f "${KEPT}" "${PF}"; run -- "${J}" protocol-again --fc-label "${LABEL}" --queue xlarge --estimate t -- --list "${LST}"
ok "$([[ ${RC} == 1 && "${OUT}" == *"there is no protocol file to make again"* ]] && echo 0 || echo 1)" "protocol-again with no protocol file: refused"
# L2D_C.F5r2_fix (S2)
cp "${FAKE}/first_copy.txt" "${PF}"; rm -f "${KEPT}"; echo "kn2_l2d_cpl_fc_checks" > "${FAKE}/squeue.out"
run -- "${J}" protocol-again --fc-label "${LABEL}" --queue xlarge --estimate t -- --list "${LST}"
ok "$([[ ${RC} == 1 && "${OUT}" == *"1 job(s) of stage C's forecast side (kn2_l2d_cpl_fc_*) are pending or running"* ]] && echo 0 || echo 1)" "protocol-again while a job of the forecast side is pending or running: refused at the submitter"
rm -f "${FAKE}/squeue.out"
echo "not the first version" > "${KEPT}"
run "KN_L2D_PROTOCOL_TEST_FIRST_SHA=${FIRST_SHA}" -- "${PW}" --l2d-root "${ROOT}" --list "${LST}"
ok "$([[ ${RC} == 1 && "${OUT}" == *"it is not the first version; look at it, do not remove it"* && "$(sha1 "${PF}")" == "${FIRST_SHA}" ]] && echo 0 || echo 1)" "a kept file that is not the first version beside the first file: refused, nothing touched"
rm -f "${KEPT}"; mv "${PF}" "${PF}.gone"
run "KN_L2D_PROTOCOL_TEST_FIRST_SHA=${FIRST_SHA}" -- "${PW}" --l2d-root "${ROOT}" --list "${LST}"
ok "$([[ ${RC} == 1 && "${OUT}" == *"there is no protocol file"*"put it back with: cp"* ]] && echo 0 || echo 1)" "no protocol file at all: refused with the sentence that says what to do"
mv "${PF}.gone" "${PF}"
echo "== syntax"
ok "$(for f in hpc/l2d_cpl_fc_protocol_Ver4.sh hpc/l2d_cpl_fc_job_Ver4.sh hpc/l2d_cpl_fc_job_submit_Ver4.sh R/tests/test_kn_l2d_cpl_fc_r2size_shell_Ver4.sh; do bash -n "${STUDY}/${f}" || { echo 1; exit; }; done; echo 0)" "bash -n on the three new scripts and this test"
echo
echo "r2size shell: ${pass} passed, ${fail} failed"
exit $(( fail > 0 ? 1 : 0 ))
