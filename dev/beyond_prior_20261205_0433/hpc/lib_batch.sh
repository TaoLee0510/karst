# Batch logic of step 1 (D6 amended 2026-12-05 13:45). Sourced by submit.sh, resubmit_tier.sh, leftover.sh,
# add_hours_capped.sh, monitor_capped.sh and scripts/bp_batch_simulate.sh. Needs hpc/env.sh sourced first.
#   Batch 1 = every task (E2 was dropped 2026-12-05 13:59), submitted BEFORE the maintenance; no fit runs past BP_MAINT_START minus 35 min.
#   Batch 2 = the leftovers of batch 1, only after BP_MAINT_END.
# Simulation: BP_NOW_EPOCH replaces the clock (bash scripts/bp_batch_simulate.sh).
BP_CAP_MARGIN_S="${BP_CAP_MARGIN_S:-1800}"                       # 30 minutes before the maintenance
BP_DEADLINE_MIN_S="${BP_DEADLINE_MIN_S:-120}"                    # a task is not started with less than this left to the cap
bp_epoch() {  # "YYYY-MM-DD HH:MM" (cluster local time) -> epoch seconds; GNU date on the HPC, BSD date on a Mac
  date -d "$1" +%s 2>/dev/null || date -j -f "%Y-%m-%d %H:%M:%S" "$1:00" +%s
}
bp_epoch_fmt() {  # epoch -> "YYYY-MM-DD HH:MM:SS"
  date -d "@$1" "+%Y-%m-%d %H:%M:%S" 2>/dev/null || date -r "$1" "+%Y-%m-%d %H:%M:%S"
}
# The simulation hooks (BP_NOW_EPOCH, BP_SIM_CMD) act ONLY with an explicit BP_SIMULATION=1 (AU-21). A real task or submission never has them:
# bp_refuse_if_simulation stops any script that finds one of the three variables set outside a simulation.
bp_now() { if [[ "${BP_SIMULATION:-}" == 1 && -n "${BP_NOW_EPOCH:-}" ]]; then echo "${BP_NOW_EPOCH}"; else date +%s; fi; }
#   bp_refuse_if_simulation dry   OK only with BP_SIMULATION=1 and BP_DRY=1 (a printed submission) or no variable at all
#   bp_refuse_if_simulation sim   OK with BP_SIMULATION=1 (stub commands)
#   bp_refuse_if_simulation       OK only with no variable at all (replays, builds)
bp_refuse_if_simulation() {
  [[ -n "${BP_SIMULATION:-}${BP_NOW_EPOCH:-}${BP_SIM_CMD:-}" ]] || return 0
  if [[ "${BP_SIMULATION:-}" == 1 ]]; then
    case "${1:-}" in dry) [[ "${BP_DRY:-0}" == 1 ]] && return 0 ;; sim) return 0 ;; esac
  fi
  echo "refused: BP_SIMULATION / BP_NOW_EPOCH / BP_SIM_CMD is set in a real run (they are for scripts/bp_batch_simulate.sh only): unset them" >&2
  return 1
}
# The maintenance guard of a job that is not a task (the lib_bp build): refuse if it could run into the maintenance.
#   bp_guard_job SECONDS      SECONDS = the job's own time limit; allowed before now + SECONDS + 30 min <= BP_MAINT_START, or after BP_MAINT_END
bp_guard_job() {
  local now m0 m1; now=$(bp_now); m0=$(bp_maint_start_epoch); m1=$(bp_maint_end_epoch)
  (( now >= m1 )) && return 0
  if (( now >= m0 )); then echo "refused: now is inside the maintenance (${BP_MAINT_START} to ${BP_MAINT_END})" >&2; return 1; fi
  (( now + $1 + 1800 <= m0 )) || { echo "refused: a job of $(bp_hms "$1") started now ($(bp_epoch_fmt "${now}")) could run into the maintenance at ${BP_MAINT_START}" >&2; return 1; }
}
bp_maint_start_epoch() { bp_epoch "${BP_MAINT_START}"; }
bp_maint_end_epoch()   { bp_epoch "${BP_MAINT_END}"; }
bp_cap_epoch()         { echo $(( $(bp_maint_start_epoch) - BP_CAP_MARGIN_S )); }
bp_hms() {  # seconds -> HH:MM:SS (hours may exceed 24)
  local s="$1"; printf '%02d:%02d:%02d' $(( s / 3600 )) $(( (s % 3600) / 60 )) $(( s % 60 ))
}
bp_dhms() {  # seconds -> D-HH:MM:SS (for sbatch --time)
  local s="$1"; printf '%d-%02d:%02d:%02d' $(( s / 86400 )) $(( (s % 86400) / 3600 )) $(( (s % 3600) / 60 )) $(( s % 60 ))
}
# The longest central estimate (seconds) of rows in a table: bp_max_est TABLE [ROWLIST]; ROWLIST like 1-20,35 or empty (all rows).
# Reads results/step1/task_estimates.tsv (table, row, est_c, est_u).
bp_max_est() {
  local table="$1" rows="${2:-}" est="${BP_DIR}/results/step1/task_estimates.tsv"
  [[ -f "${est}" ]] || { echo "no ${est}" >&2; return 1; }
  awk -F'\t' -v t="${table}" -v rows="${rows}" '
    BEGIN { n = split(rows, parts, ","); for (i = 1; i <= n; i++) { if (parts[i] ~ /-/) { split(parts[i], ab, "-"); lo[i] = ab[1]; hi[i] = ab[2] } else { lo[i] = parts[i]; hi[i] = parts[i] } } }
    NR == 1 { next }
    $1 != t { next }
    { ok = (rows == ""); for (i = 1; !ok && i <= n; i++) if ($2 + 0 >= lo[i] + 0 && $2 + 0 <= hi[i] + 0) ok = 1
      if (ok && $4 + 0 > m) m = $4 + 0 }
    END { printf "%d\n", m + 0.999 }' "${est}"
}
# The wall clock at which a fit started before the maintenance must be over (the task stops it there): BP_MAINT_START minus 35 minutes
# = 2026-12-08 11:25 (ruling 3 of 2026-12-05 14:32). The CAP (maintenance start minus 30 minutes) bounds the add-hours monitor.
BP_TASK_STOP_MARGIN_S="${BP_TASK_STOP_MARGIN_S:-2100}"
bp_task_stop_epoch() { echo $(( $(bp_maint_start_epoch) - BP_TASK_STOP_MARGIN_S )); }
# The per-task --time (seconds) of batch 1 submitted at `now`: min(12 h, cap - now - 30 min), rounded down to whole minutes. Returns 1 if
# that is under 5 minutes (nothing sensible fits). Slurm rounds a limit up to the minute, so the 30-minute slack keeps the job limit
# inside the cap whatever the start time within the limit.
bp_batch1_time_limit_s() {
  local now="$1" cap left
  cap=$(bp_cap_epoch); left=$(( cap - now - 1800 ))
  (( left >= 300 )) || return 1
  (( left > 43200 )) && left=43200
  echo $(( left / 60 * 60 ))
}
