#!/usr/bin/env bash
# Memory-tier resubmission of batch 1 (before the maintenance), after an array has ended:
#   bash hpc/resubmit_tier.sh ARRAY CURRENT_TIER [JOBID]        e.g.  resubmit_tier.sh tbd_var_A0 8G 23500123
# JOBID defaults to the last array line of log/jobs.tsv for ARRAY batch 1 at CURRENT_TIER. For each row without a result the REASON is read from
# sacct (BP_SACCT_FILE=<file of "JobID|State" lines> replaces sacct in a simulation):
#   * OUT_OF_MEMORY, or FAILED with "cannot allocate / memory exhausted / bad_alloc" in the task's .err log -> the memory tier goes up;
#     it is resubmitted at the next tier only if 1.5 x its central estimate fits in the per-task --time submit.sh would give now (min(12 h, cap - now - 30 min)), else a leftover;
#   * everything else (TIMEOUT, CANCELLED, FAILED for another reason, NODE_FAIL (Slurm requeues it: never resubmitted here), COMPLETED without
#     a result (not started or stopped at the wall-clock limit: the task already listed it), no sacct record) -> NOT resubmitted: listed in
#     step3/log/batch2_leftover.tsv with its reason (leftover.sh keeps one line per row);
#   * the next tier 1000G, or none, before the maintenance: the memory rows are leftovers too. Never a failed-fit record before the
#     maintenance ends. After the maintenance use submit.sh (no cap; 1000G then records a failed fit). BP_DRY=1 prints instead of submitting.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/s3_env.sh"; source "${here}/s3_lib_batch.sh"
bp_refuse_if_simulation dry || exit 1
array_name="${1:?usage: resubmit_tier.sh ARRAY CURRENT_TIER [JOBID]}"; tier="${2:?CURRENT_TIER}"; jobid="${3:-}"; batch=1
[[ " ${BP_TIERS} " == *" ${tier} "* ]] || { echo "refused: ${tier} is not a tier" >&2; exit 1; }
if [[ "${BP_DRY:-0}" != 1 ]] && command -v squeue >/dev/null 2>&1 && [[ -n "$(squeue -h -u "${USER}" -n "bp3_${array_name}_b${batch}" 2>/dev/null)" ]]; then
  echo "refused: bp3_${array_name}_b${batch} is still queued or running" >&2; exit 1; fi
now=$(bp_now); cap=$(bp_cap_epoch); table="tasks_${array_name}_b${batch}.tsv"
if (( now >= $(bp_maint_start_epoch) )); then echo "refused: at or after the maintenance start; use submit.sh (no cap)" >&2; exit 1; fi
missing="$(bash "${here}/s3_missing_rows.sh" "${array_name}" "${batch}")"
[[ -n "${missing}" ]] || { echo "nothing is missing in ${array_name} batch ${batch}"; exit 0; }
if [[ -z "${jobid}" ]]; then
  jobid="$(awk -F'\t' -v a="${array_name} batch ${batch}" -v m="mem ${tier}" '$3 == "array" && index($4, a) == 1 && index($0, m) { id = $1 } END { print id }' "${S3_DIR}/log/jobs.tsv" 2>/dev/null || true)"
fi
# the state of each missing row: "row<TAB>state<TAB>memory(yes/no)"
states="$(mktemp)"; trap 'rm -f "${states}" "${states}.rows"' EXIT
if [[ -n "${BP_SACCT_FILE:-}" ]]; then src="${BP_SACCT_FILE}"; else
  [[ -n "${jobid}" ]] || { echo "no job id for ${array_name} batch ${batch} at ${tier} in log/jobs.tsv: give it as the third argument" >&2; exit 1; }
  src="${states}.sacct"; sacct -j "${jobid}" -X -n -P --format=JobID,State > "${src}"; fi
awk -F'|' -v jid="${jobid}" '{ id = $1; sub(/^[0-9]+_/, "", id); st = $2; sub(/ .*/, "", st); print id "\t" st }' "${src}" > "${states}.rows"
[[ -z "${BP_SACCT_FILE:-}" ]] && rm -f "${states}.sacct"
mem_rows=""; other=""   # other: "row|reason" lines
IFS=',' read -ra want <<< "${missing}"
expand() { local x; for x in "${want[@]}"; do if [[ "$x" == *-* ]]; then seq "${x%-*}" "${x#*-}"; else echo "$x"; fi; done; }
while read -r row; do
  st="$(awk -F'\t' -v r="${row}" '$1 == r { print $2; exit }' "${states}.rows")"
  case "${st}" in
    OUT_OF_MEMORY) mem_rows="${mem_rows:+${mem_rows},}${row}" ;;
    FAILED)
      err="${S3_DIR}/logs/${array_name}_b${batch}_${jobid}_${row}.err"
      if [[ -f "${err}" ]] && grep -qE "cannot allocate|memory exhausted|bad_alloc" "${err}"; then mem_rows="${mem_rows:+${mem_rows},}${row}"
      else other="${other}${row}|FAILED (not a memory error)"$'\n'; fi ;;
    NODE_FAIL) other="${other}${row}|NODE_FAIL (Slurm requeues it; not resubmitted here)"$'\n' ;;
    "") other="${other}${row}|no sacct record"$'\n' ;;
    COMPLETED) other="${other}${row}|COMPLETED without a result (not started, stopped at the wall-clock limit, or a memory row: see hpc/s3_memory_report.sh)"$'\n' ;;
    *) other="${other}${row}|${st} (not raised automatically; may be a memory row slowed at its limit: see hpc/s3_memory_report.sh, MaxRSS >= 0.8 x ReqMem, and resubmit by hand at the next tier)"$'\n' ;;
  esac
done < <(expand)
while IFS='|' read -r row reason; do [[ -n "${row}" ]] || continue; bash "${here}/s3_leftover.sh" "${array_name}" "${batch}" "${reason}" "${row}"; done <<< "${other}"
[[ -n "${mem_rows}" ]] || { echo "no row failed for memory: nothing to resubmit at a higher tier"; exit 0; }
next="$(bp_next_tier "${tier}")"
if [[ -z "${next}" || "${next}" == "1000G" ]]; then
  bash "${here}/s3_leftover.sh" "${array_name}" "${batch}" "out of memory at ${tier}; no tier below 1000G left before the maintenance" "${mem_rows}"; exit 0
fi
lim="$(bp_batch1_time_limit_s "${now}" || echo 0)"     # the per-task --time submit.sh would give now (cap - now - 30 min, at most 12 h)
eligible="$(awk -F'\t' -v t="${table}" -v rows="${mem_rows}" -v lim="${lim}" '
  BEGIN { n = split(rows, parts, ","); for (i = 1; i <= n; i++) want[parts[i]] = 1 }
  FNR == 1 { next }
  $1 == t && ($2 in want) { if (1.5 * $4 <= lim) ok = ok (ok == "" ? "" : ",") $2; else no = no (no == "" ? "" : ",") $2 }
  END { print ok "|" no }' "${BP_DIR}/results/step3/dev/task_estimates.tsv" $( [[ -f "${BP_DIR}/results/step3/dev/task_estimates_84.tsv" ]] && echo "${BP_DIR}/results/step3/dev/task_estimates_84.tsv" ))"
ok="${eligible%%|*}"; no="${eligible##*|}"
[[ -z "${no}" ]] || bash "${here}/s3_leftover.sh" "${array_name}" "${batch}" "out of memory at ${tier}; would not end before the cap at ${next}" "${no}"
if [[ -z "${ok}" ]]; then echo "no row can end before the cap $(bp_epoch_fmt "${cap}") at ${next}"; exit 0; fi
echo "resubmitting rows ${ok} (out of memory at ${tier}) at ${next}"
bash "${here}/s3_submit.sh" "${array_name}" --batch 1 --array "${ok}" --mem "${next}"
