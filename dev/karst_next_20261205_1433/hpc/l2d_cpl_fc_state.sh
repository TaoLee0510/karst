#!/usr/bin/env bash
# hpc/l2d_cpl_fc_state.sh JOBID [JOBID ...] -- the state of Slurm jobs of stage C's forecast side, read in seconds (step L2D_C.F4_fix2, N3; it replaces every --wait). A NEW file.
# Run it on the login node, as often as the runner likes; it runs for seconds and ends, it waits for nothing (HPC login-node rule of 2026-12-13). It only asks squeue and sacct.
#   bash hpc/l2d_cpl_fc_state.sh 123456            one job, or an array job (every task of it)
#   bash hpc/l2d_cpl_fc_state.sh 123456 123457     several job ids: the worst of them decides
# Exit code, and the line it prints for each job id:
#   0  every task of every job is COMPLETED with exit code 0:0
#   3  something is still pending or running (PENDING, RUNNING, CONFIGURING, COMPLETING, REQUEUED, SUSPENDED, ...), and nothing has failed. A task that Slurm has requeued after NODE_FAIL counts as running (Slurm runs it again itself:
#      never submit it again; two writers in one folder)
#   1  a task FAILED, was CANCELLED, ran into its TIMEOUT or out of memory, a COMPLETED task has an exit code other than 0:0, a state this script does not know, or the job id is unknown to squeue and sacct (after three tries). The tasks
#      are named with their state and exit code. A failure is reported at once, also while other tasks still run (the line says how many)
#   2  usage error
# The job's own exit codes mean something to the runner (hpc/l2d_cpl_fc_job_Ver3.sh exits with the script's): 10 the node kinds are needed (the script says which command is next), 11 only rows wait for the next reading (not a stop),
# 12 the tables were written but a check is incomplete; the task lines below show them as ExitCode 10:0, 11:0, 12:0.
# For tests only: KN_L2D_STATE_TRIES (default 3) and KN_L2D_STATE_SLEEP (default 5 s) set the tries for an id that nothing knows yet (sacct lags a few seconds behind squeue).
if ! command -v squeue >/dev/null 2>&1 || ! command -v sacct >/dev/null 2>&1; then source /etc/profile >/dev/null 2>&1 || true; fi
set -u
(( $# >= 1 )) || { echo "usage: l2d_cpl_fc_state.sh JOBID [JOBID ...]" >&2; exit 2; }
for j in "$@"; do [[ "${j}" =~ ^[0-9]+$ ]] || { echo "usage: a job id is a number, not '${j}'" >&2; exit 2; }; done
command -v squeue >/dev/null 2>&1 && command -v sacct >/dev/null 2>&1 || { echo "state UNKNOWN: squeue or sacct is not on the PATH" >&2; exit 1; }
tries="${KN_L2D_STATE_TRIES:-3}"; nap="${KN_L2D_STATE_SLEEP:-5}"; [[ "${tries}" =~ ^[0-9]+$ ]] || tries=3; [[ "${nap}" =~ ^[0-9]+$ ]] || nap=5
running_re='^(PENDING|RUNNING|CONFIGURING|COMPLETING|REQUEUED|REQUEUE_HOLD|REQUEUE_FED|RESIZING|SUSPENDED|SIGNALING|STAGE_OUT|STOPPED|NODE_FAIL)$'
bad_re='^(FAILED|CANCELLED|TIMEOUT|OUT_OF_MEMORY|BOOT_FAIL|DEADLINE|PREEMPTED|REVOKED|SPECIAL_EXIT|RESV_DEL_HOLD)'
worst=0
for job in "$@"; do
  n_run=0; n_ok=0; n_bad=0; n_unk=0; bad_lines=(); run_lines=(); unk_lines=()
  have=0; try=1
  while :; do
    q="$(squeue -h -r -j "${job}" -o '%i|%T' 2>/dev/null)" || q=""
    a="$(sacct -j "${job}" -X -n -P -o JobID,State,ExitCode 2>/dev/null)" || a=""
    [[ -n "${q}" || -n "${a}" ]] && { have=1; break; }
    (( try >= tries )) && break
    try=$((try + 1)); sleep "${nap}"
  done
  if (( have == 0 )); then echo "job ${job}: UNKNOWN (squeue and sacct do not know it after ${tries} tries)"; worst=1; continue; fi
  declare -A seen=(); seen=()
  # squeue: tasks that are still in the queue (a requeued NODE_FAIL task is there as PENDING or RUNNING)
  while IFS='|' read -r id st; do
    [[ -n "${id}" ]] || continue; seen["${id}"]=1
    if [[ "${st}" =~ ${running_re} ]]; then n_run=$((n_run + 1)); run_lines+=("${id} ${st}"); else n_unk=$((n_unk + 1)); unk_lines+=("${id} ${st} (squeue)"); fi
  done <<< "${q}"
  # sacct: one row per task (-X), a pending part of an array as one row such as 123_[4-9]; the rows that squeue already counted are not counted again
  while IFS='|' read -r id st ec; do
    [[ -n "${id}" ]] || continue
    st="${st%% *}"                                           # `CANCELLED by 123` -> CANCELLED
    [[ -z "${seen[${id}]:-}" ]] || continue
    if [[ "${st}" == COMPLETED ]]; then
      if [[ "${ec}" == "0:0" ]]; then n_ok=$((n_ok + 1)); else n_bad=$((n_bad + 1)); bad_lines+=("${id} COMPLETED with exit code ${ec}"); fi
    elif [[ "${st}" =~ ${running_re} ]]; then n_run=$((n_run + 1)); run_lines+=("${id} ${st}")
    elif [[ "${st}" =~ ${bad_re} ]]; then n_bad=$((n_bad + 1)); bad_lines+=("${id} ${st} ${ec}")
    else n_unk=$((n_unk + 1)); unk_lines+=("${id} ${st} ${ec} (sacct)"); fi
  done <<< "${a}"
  total=$((n_ok + n_run + n_bad + n_unk))
  if (( n_bad > 0 || n_unk > 0 )); then
    echo "job ${job}: FAILED or unknown state: ${n_bad} failed/cancelled/timed out, ${n_unk} in a state this script does not know; ${n_ok} completed 0:0, ${n_run} still pending or running (of ${total} task rows)"
    for l in ${bad_lines[@]+"${bad_lines[@]}"}; do echo "  failed: ${l}"; done
    for l in ${unk_lines[@]+"${unk_lines[@]}"}; do echo "  unknown state: ${l}"; done
    worst=1
  elif (( n_run > 0 )); then
    echo "job ${job}: RUNNING or pending: ${n_run} of ${total} task rows not finished, ${n_ok} completed 0:0 (read it again later; do not submit the next step)"
    for l in ${run_lines[@]+"${run_lines[@]}"}; do echo "  not finished: ${l}"; done | head -20
    (( worst == 1 )) || worst=3
  else
    echo "job ${job}: COMPLETED 0:0 (${n_ok} task row(s), all exit code 0:0)"
  fi
  unset seen
done
exit "${worst}"
