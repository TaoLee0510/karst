#!/usr/bin/env bash
# Dry simulation of the batch-1 logic with fake dates (D6 amended 2026-12-05 13:45): the time-limit cap, the refusals, the capped add-hours
# monitor (with stub squeue / scontrol / s-add-job-hours) and the tier resubmission / leftover list. No HPC, no sbatch, nothing written
# outside a temporary folder. Output: results/step1/dryrun/batch_simulation.txt   bash scripts/bp_batch_simulate.sh
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="${here}/results/step1/dryrun/batch_simulation.txt"
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp}"' EXIT
exec > >(tee "${out}") 2>&1
export BP_DIR="${here}" BP_DRY=1 BP_SIMULATION=1   # the hooks BP_NOW_EPOCH and BP_SIM_CMD act only with BP_SIMULATION=1 (AU-21)
source "${here}/hpc/env.sh"; source "${here}/hpc/lib_batch.sh"
at() { export BP_NOW_EPOCH="$(bp_epoch "$1")"; echo; echo "=== now = $1 (cap = $(bp_epoch_fmt "$(bp_cap_epoch)"); maintenance ${BP_MAINT_START} to ${BP_MAINT_END})"; }
run() { echo "\$ $*"; "$@"; echo "[exit $?]"; }
sub() { run bash "${here}/hpc/submit.sh" "$@"; }

echo "# 1. batch 1 before the maintenance: per-task time = min(12:00:00, cap - now)"
at "2026-12-06 14:00"; sub tbd_base --batch 1 --array 1-20
at "2026-12-08 00:00"; sub tbd_base --batch 1 --array 1-20; sub tbd_var_A0 --batch 1 --time 04:00:00 --array 1-50
echo; echo "# 1b. a start at 2026-12-08 07:00: cap 11:30, so the per-task time is 04:00:00 (cap - now - 30 min); a 4 h limit is allowed exactly, 5 h is trimmed to 4 h, a task needing more than 4 h is refused"
at "2026-12-08 07:00"; sub tbd_base --batch 1 --array 1-20 --time 04:00:00; sub tbd_var_A0 --batch 1 --time 05:00:00 --array 1-50; sub tbd_base --batch 1 --array 1-20 --need-hours 4.5
echo; echo "# 2. refusals"
at "2026-12-08 11:10"; echo "(20 minutes to the cap; the longest central estimate of tbd_var_A0 b1 is $(bp_max_est tasks_tbd_var_A0_b1.tsv) s, of g1 b1 $(bp_max_est tasks_g1_b1.tsv) s)"
sub tbd_var_A0 --batch 1 --array 1-100; sub g1 --batch 1
at "2026-12-08 11:40"; sub tbd_base --batch 1
at "2026-12-08 13:00"; sub tbd_base --batch 1
at "2026-12-07 20:00"; sub tbd_var_A0 --batch 2; sub tbd_base --batch 1 --mem 1000G; sub tbd_base --batch 1 --time 13:00:00; sub tbd_base --batch 1 --mem 100G; sub tbd_base --batch 1 --array 1-5%2
echo; echo "# 3. after the maintenance: no cap (batch 2 = the leftovers, run as batch-1 rows); 1000G records a failed fit"
at "2026-12-12 09:00"; sub tbd_var_A0 --batch 1 --array 5,9 --mem 64G; sub tbd_var_A0 --batch 1 --array 5,9 --mem 1000G

echo; echo "# 4. the capped add-hours monitor (stub squeue, scontrol, s-add-job-hours)"
stub="${tmp}/bin"; mkdir -p "${stub}" "${tmp}/log"
cat > "${stub}/squeue" <<'EOS'
#!/usr/bin/env bash
printf '%s\n' "9001_1|02:30:00" "9001_2|04:30:00" "9001_3|00:45:00" "9001_4|02:50:00" "9001_5|01:10:00" "9001_6|02:00:00"
EOS
cat > "${stub}/scontrol" <<'EOS'
#!/usr/bin/env bash
echo "JobId=${3/_/0} ArrayJobId=9001 ArrayTaskId=${3#*_}"
EOS
cat > "${stub}/s-add-job-hours" <<'EOS'
#!/usr/bin/env bash
echo "  [stub s-add-job-hours $*]"
EOS
chmod +x "${stub}"/*
export BP_DIR="${tmp}"; mkdir -p "${tmp}/log"
export PATH="${stub}:${PATH}"
at "2026-12-08 07:00"; export BP_CAP_EPOCH="$(bp_cap_epoch)"
echo "tasks running at 07:00 with TimeLeft 02:30 (end 03:30, room 2 h), 04:30 (above the threshold), 00:45 (room 3.75 h), 02:50 (room 1.7 h), 01:10 (room 3.3 h), 02:00 (room 2.5 h); +3 h asked:"
THRESHOLD_HOURS=3 DRY_RUN=FALSE bash "${here}/hpc/add_hours_capped.sh" 9001 3
at "2026-12-08 10:20"; export BP_CAP_EPOCH="$(bp_cap_epoch)"
echo "tasks running at 10:20 (the cap is 11:30): all within or past it:"
THRESHOLD_HOURS=3 DRY_RUN=FALSE bash "${here}/hpc/add_hours_capped.sh" 9001 3
echo "--- log/addhours_capped.tsv"; cat "${tmp}/log/addhours_capped.tsv"
export PATH="${PATH#${stub}:}"; unset BP_CAP_EPOCH

echo; echo "# 5. memory-tier resubmission and the leftover list (a temporary folder with a 5-row table; no result exists, so every row is missing)"
export BP_DIR="${tmp}"; mkdir -p "${tmp}/results/step1" "${tmp}/hpc"
cp "${here}/hpc/"*.sh "${tmp}/hpc/"
printf 'row\ttask_id\tconfig\tdataset_id\toutput\n' > "${tmp}/results/step1/tasks_tbd_X_b1.tsv"
for i in 1 2 3 4 5 6 7; do printf '%s\ttbd|d%s|X1\tX1\td%s\tresults/step1/fits/tbd_X/X1/d%s.rds\n' "$i" "$i" "$i" "$i" >> "${tmp}/results/step1/tasks_tbd_X_b1.tsv"; done
printf 'table\trow\ttask_id\test_c\test_u\n' > "${tmp}/results/step1/task_estimates.tsv"
i=0; for e in 100 2000 2400 2401 9000 1 1; do i=$((i+1)); printf 'tasks_tbd_X_b1.tsv\t%s\ttbd|d%s|X1\t%s\t%s\n' "$i" "$i" "$e" "$((e*3))" >> "${tmp}/results/step1/task_estimates.tsv"; done
mkdir -p "${tmp}/results/step1/tasks_dummy"; touch "${tmp}/results/step1/tasks_g1_b1.tsv"
at "2026-12-08 10:30"; echo "(1 h to the cap; central estimates 100, 2000, 2400, 2401, 9000 s; a row fits if 1.5 x estimate <= 3600 s, i.e. <= 2400 s)"
printf '777_1|OUT_OF_MEMORY\n777_2|OUT_OF_MEMORY\n777_3|TIMEOUT\n777_4|OUT_OF_MEMORY\n777_5|CANCELLED by 0\n777_6|COMPLETED\n' > "${tmp}/sacct.psv"
echo "(sacct: rows 1, 2, 4 OUT_OF_MEMORY; 3 TIMEOUT; 5 CANCELLED; 6 COMPLETED without a result. Only the memory rows may go up a tier; 4 does not fit before the cap; 3, 5, 6 are leftovers with their reason)"
export BP_SACCT_FILE="${tmp}/sacct.psv"
run bash "${tmp}/hpc/resubmit_tier.sh" tbd_X 8G 777
echo "--- results/step1/batch2_leftover.tsv"; cat "${tmp}/results/step1/batch2_leftover.tsv"
echo; echo "(next tier would be 1000G: every missing row is a leftover, never a failed-fit record)"; rm -f "${tmp}/results/step1/batch2_leftover.tsv"
run bash "${tmp}/hpc/resubmit_tier.sh" tbd_X 512G 777
cat "${tmp}/results/step1/batch2_leftover.tsv"
echo; echo "(after the cap: the resubmission is refused)"; at "2026-12-08 12:30"; run bash "${tmp}/hpc/resubmit_tier.sh" tbd_X 8G 777

echo; echo "# 6. the cap held inside the task (hpc/array_task.sh -> hpc/run_row_capped.sh; BP_SIM_CMD stands in for the container call)"
export BP_HPC_DIR="${here}/hpc" BP_DRY=1 BP_TABLE=results/step1/tasks_tbd_X_b1.tsv; rm -f "${tmp}/results/step1/batch2_leftover.tsv" "${tmp}/log/deadline_skipped.tsv"
task() { echo "\$ row $1 at the fake clock, command: $2"; ( export SLURM_ARRAY_TASK_ID="$1" BP_SIM_CMD="$2"; bash "${here}/hpc/array_task.sh" ); echo "[exit $?]"; }
STOP="$(bp_epoch "2026-12-08 11:25")"
echo "(the stop wall clock is $(bp_epoch_fmt "${STOP}"); a fit may run until then)"
export BP_NOW_EPOCH=$(( STOP - 3 )); echo "== a task that STARTS 3 s before the stop (clock $(bp_epoch_fmt "${BP_NOW_EPOCH}")), row 6 (estimate 1 s), fit takes 20 s -> stopped by the limit"
BP_DEADLINE_MIN_S=1 task 6 "echo fitting; sleep 20; echo finished-should-not-print"
export BP_NOW_EPOCH=$(( STOP - 60 )); echo "== a task that starts 60 s before the stop, row 1 (estimate 100 s, x1.5 = 150 s) -> not started"
task 1 "echo should-not-run"
export BP_NOW_EPOCH=$(( STOP - 3600 )); echo "== a task that starts 1 h before the stop, row 2 (estimate 2000 s, x1.5 = 3000 s) -> runs under a 1 h limit and finishes"
task 2 "echo fit-ran; sleep 1"
export BP_NOW_EPOCH="$(bp_epoch "2026-12-08 13:00")"; echo "== a task that starts INSIDE the maintenance -> not started, listed"
task 3 "echo should-not-run"
export BP_NOW_EPOCH="$(bp_epoch "2026-12-11 18:30")"; echo "== a task that starts AFTER the maintenance, row 5 (estimate 9000 s): no limit, runs normally, no leftover"
task 5 "echo fit-ran-without-limit; sleep 2"
echo "== a fit KILLED (kill -9, as the kernel does for memory) 40 s before the stop: not a time stop; the task must exit 137 (never 0), no leftover line"
export BP_NOW_EPOCH=$(( STOP - 40 ))
BP_DEADLINE_MIN_S=1 task 6 'echo fitting; kill -9 $$'
echo "== another row (7) with a fit that simply runs past the limit (sleep 60, limit 40 s): a time stop, exit 0"
BP_DEADLINE_MIN_S=1 task 7 "sleep 60"
unset BP_NOW_EPOCH BP_SIM_CMD BP_TABLE
echo "--- log/deadline_skipped.tsv"; cat "${tmp}/log/deadline_skipped.tsv"
echo "--- results/step1/batch2_leftover.tsv"; cat "${tmp}/results/step1/batch2_leftover.tsv"

echo; echo "# 7. the simulation hooks must not act in a real task or submission (AU-21): BP_NOW_EPOCH / BP_SIM_CMD without BP_SIMULATION=1, or BP_SIMULATION without BP_DRY=1"
export BP_HPC_DIR="${here}/hpc" BP_DIR="${tmp}"
real() { local v="$1"; shift; echo "\$ (real run, hooks set: ${v}) ${*#${here}/}"; ( unset BP_SIMULATION BP_DRY BP_NOW_EPOCH BP_SIM_CMD; export ${v}; bash "$@" ); echo "[exit $?]"; }
real "BP_NOW_EPOCH=$(bp_epoch '2026-12-06 14:00')" "${here}/hpc/submit.sh" tbd_base --batch 1
real "BP_SIM_CMD=true BP_TABLE=results/step1/tasks_tbd_X_b1.tsv SLURM_ARRAY_TASK_ID=1" "${here}/hpc/array_task.sh"
real "BP_SIMULATION=1" "${here}/hpc/submit.sh" tbd_base --batch 1
real "BP_NOW_EPOCH=$(bp_epoch '2026-12-06 14:00')" "${here}/hpc/replay.sh" pre/x results/step1/tasks_tbd_X_b1.tsv 1
real "BP_NOW_EPOCH=$(bp_epoch '2026-12-06 14:00')" "${here}/hpc/build_libs.sh"
real "BP_NOW_EPOCH=$(bp_epoch '2026-12-06 14:00')" "${here}/hpc/submit_build.sh"
echo "(and with no variable at all the same script goes on:)"; echo "\$ BP_DRY=1 submit.sh tbd_base --batch 1 (clock = the real clock, which is before 2026-12-08 12:00 only until then)"; ( unset BP_SIMULATION BP_NOW_EPOCH BP_SIM_CMD; export BP_DRY=1 BP_DIR="${here}"; bash "${here}/hpc/submit.sh" tbd_base --batch 1 --array 1-2 2>&1 | cut -c1-110 | tail -3 ); echo "[exit $?]"
echo "(bp_now ignores BP_NOW_EPOCH without BP_SIMULATION: ${BP_SIMULATION:+}$(unset BP_SIMULATION; BP_NOW_EPOCH=1 bash -c "source ${here}/hpc/env.sh; source ${here}/hpc/lib_batch.sh; [[ \$(bp_now) -gt 1000000 ]] && echo yes-the-real-clock-is-used"))"

echo; echo "# 8. the build job's maintenance guard"
export BP_SIMULATION=1 BP_DRY=1 BP_DIR="${here}"
for t in "2026-12-07 20:00" "2026-12-08 10:00" "2026-12-08 10:45" "2026-12-10 12:00" "2026-12-11 18:30"; do at "$t"; run bash "${here}/hpc/submit_build.sh"; done

echo; echo "# 9. a replay row skipped by the cap guard is recorded in the replay folder (AU-22; the comparison script then lists it)"
export BP_DIR="${tmp}" BP_OUT="${tmp}/replay/pre/i1sim" BP_TABLE=results/step1/tasks_tbd_X_b1.tsv
mkdir -p "${BP_OUT}"; STOP="$(bp_epoch "2026-12-08 11:25")"; export BP_NOW_EPOCH=$(( STOP - 60 ))
task 1 "echo should-not-run"; echo "--- ${BP_OUT}/replay_skipped.tsv (the leftover list is not touched by a replay)"; cat "${BP_OUT}/replay_skipped.tsv"