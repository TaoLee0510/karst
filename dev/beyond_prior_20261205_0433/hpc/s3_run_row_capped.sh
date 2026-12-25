#!/usr/bin/env bash
# One row of a task table with the cap held INSIDE the task (rulings of 2026-12-05 14:32, AU-8 / AU-9 / AU-13 / AU-20 / AU-21 / AU-22).
# Used by array_task.sh and replay.sh.
#   bash hpc/s3_run_row_capped.sh TABLE ROW      TABLE as in BP_TABLE (results/step3/dev/tasks_<array>_b<batch>.tsv); BP_OUT as in env.sh
# By the clock at the start of the task:
#   * before BP_MAINT_START: STOP = BP_MAINT_START minus 35 min (2026-12-08 11:25). If now + 1.5 x the row's central estimate (at least
#     BP_DEADLINE_MIN_S) is after STOP the fit is not started; otherwise the fit runs under `timeout` until STOP. In both cases the row goes to
#     step3/log/batch2_leftover.tsv (hpc/s3_leftover.sh) and the task exits 0. For a REPLAY (BP_OUT is a replay folder) the row is written to
#     <BP_OUT>/replay_skipped.tsv instead (bp_replay_compare.R reads it) and to log/deadline_skipped.tsv. A fit stopped by the limit leaves no
#     result file: the runner writes the result last, in one piece. Never a failed-fit record.
#   * inside the maintenance: not started, recorded as above.
#   * at or after BP_MAINT_END: runs normally, no limit.
# STOPPED BY THE LIMIT versus KILLED (AU-20): `timeout` exits 124 when its limit fired; it exits 137 when it had to send KILL after
# --kill-after, and a process killed by the kernel for memory also ends with 137. So 137 counts as a time stop only if the run lasted the whole limit
# (within 3 s); a kill (137 or 143 after less than the limit) is an out-of-memory-type kill: the task exits with that status (never 0, never listed
# as a time stop), so that Slurm reports OUT_OF_MEMORY or FAILED and hpc/resubmit_tier.sh sees it. It is not retried.
# The container start is retried once after 30 s if the first attempt failed within 60 s with an ordinary error status. BP_SIM_CMD (with
# BP_SIMULATION=1 and BP_DRY=1 only) replaces the container call in a simulation.
set -uo pipefail
here="${BP_HPC_DIR:-/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433/hpc}"
source "${here}/s3_env.sh"; source "${here}/s3_lib_batch.sh"
bp_refuse_if_simulation dry || exit 1
TABLE="${1:?usage: run_row_capped.sh TABLE ROW}"; ROW="${2:?ROW}"
tname="$(basename "${TABLE}")"; out_root="${BP_OUT:-${S3_DIR}}"
log_skip() {  # reason
  mkdir -p "${S3_DIR}/log"
  printf '%s\t%s\t%s\t%s\t%s\n' "$(bp_epoch_fmt "$(bp_now)")" "${SLURM_ARRAY_JOB_ID:-}" "${tname}" "${ROW}" "$1" >> "${S3_DIR}/log/deadline_skipped.tsv"
  echo "$1"
  if [[ "${out_root}" == "${S3_DIR}" ]]; then
    if [[ "${tname}" =~ ^tasks_(.+)_b([0-9]+)\.tsv$ ]]; then bash "${here}/s3_leftover.sh" "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "$1" "${ROW}" || true; fi
  else   # a replay: record the skipped row in the replay folder (AU-22)
    mkdir -p "${out_root}"; printf '%s\t%s\t%s\t%s\n' "$(bp_epoch_fmt "$(bp_now)")" "${tname}" "${ROW}" "$1" >> "${out_root}/replay_skipped.tsv"
  fi
}
fit_command() {  # the command line of one fit, as text for `bash -c` (so that `timeout` can run it; it sources env.sh itself)
  if [[ -n "${BP_SIM_CMD:-}" ]]; then printf '%s' "${BP_SIM_CMD}"; return; fi   # only reachable with BP_SIMULATION=1 and BP_DRY=1 (checked above)
  printf "source '%s/s3_env.sh'; export BP_OUT='%s' DL_SIF_SHA256='%s'; cd '%s'; bp_rscript scripts/s3_run_task.R '%s' '%s'" \
    "${here}" "${out_root}" "${DL_SIF_SHA256:-}" "${BP_DIR}" "${ROW}" "${TABLE}"
}
now=$(bp_now); m0=$(bp_maint_start_epoch); m1=$(bp_maint_end_epoch)
if (( now >= m1 )); then
  limit=0
elif (( now >= m0 )); then
  log_skip "not started: inside the maintenance"; exit 0
else
  stop=$(bp_task_stop_epoch)
  need=$(bp_max_est "${tname}" "${ROW}" 2>/dev/null || echo 0); need=$(( need * 3 / 2 )); (( need >= BP_DEADLINE_MIN_S )) || need=${BP_DEADLINE_MIN_S}
  if (( now + need > stop )); then log_skip "not started: 1.5 x the estimate (${need} s) does not end before $(bp_epoch_fmt "${stop}")"; exit 0; fi
  limit=$(( stop - now ))
fi
cd "${BP_DIR}"
for attempt in 1 2; do
  status=0; started=$SECONDS
  if (( limit > 0 )); then
    timeout --kill-after=30 "${limit}" bash -c "$(fit_command)" || status=$?   # GNU timeout signals the whole process group
    ran=$(( SECONDS - started ))
    if (( status == 124 )) || { (( status == 137 || status == 143 )) && (( ran >= limit - 3 )); }; then
      log_skip "stopped by the wall-clock limit ending $(bp_epoch_fmt "${stop}") (no result written)"; exit 0
    fi
  else
    bash -c "$(fit_command)" || status=$?
  fi
  (( status == 0 )) && exit 0
  if (( status == 137 || status == 143 )); then
    echo "killed (status ${status}) after $(( SECONDS - started )) s, before any wall-clock limit: treated as an out-of-memory-type kill; exiting ${status} (not a time stop, not retried)" >&2
    exit "${status}"
  fi
  (( SECONDS - started < 60 && attempt == 1 )) || exit "${status}"
  sleep 30
done
