#!/usr/bin/env bash
# Submit one array (and its add-hours monitor). Run on the HPC login node. NOT run by a developer package.
#   bash hpc/submit.sh KIND TABLE --report FILE.env [--array LIST] [--mem TIER] [--replay] [--final] [--supersede]
#   KIND    population | dataset            TABLE  task table relative to KN_DIR (design/tables/populations.tsv, pilot_populations.tsv, ...)
#   --report  the resource report's .env file written by R/kn_resources.R (memory tier, time limit, expected end, verdict, CPU-hours).
#             Nothing is typed by hand: submit.sh reads KN_MEM, KN_TIME, KN_EXPECTED_END and KN_VERDICT from it and refuses a report
#             whose verdict is not "ok". --mem is allowed only with --array (a rerun at the next tier, never below the report's tier).
#   --array rows to run (default all; with a per-rate report from R/kn_resources.R --by-rate: that rate's rows, and --array must lie inside them). --replay runs the replay gate's picked rows into the *_replay folder. --final only at 1000G
#           (a task killed there records a failed task; below it nothing is ever recorded as failed).
# One task per array element, qos xxlarge, no throttle, --time at most 12:00:00. The add-hours monitor runs in qos small, for 3 days
# and a --deadline one hour before the maintenance (2026-12-08 12:00 to 2026-12-11 18:00, the HPC reservation 2026Q4Maintenance); the array is refused if its expected end
# is after the start of the maintenance and now is before its end.
#   --supersede (with --array): tasks whose result no longer matches the current table or code rename it .superseded.<time> and rerun
#           (after a T0 change); without it such a task stops.
# Gates (log/gate_*.txt, each PASS and bound to the current library): every population array needs gate_alfak_source and gate_k1;
# the second pilot needs intervals that are not the placeholders (observation_params.tsv) and a task table built from the current
# cards/DESIGN_RANGES.tsv; the production population array also needs t0_active_set.tsv, the matched-scale check of the image
# (results/pilot/matched_scale_verdict.txt = PASS) and tables built from the CURRENT active set and ranges (the sha256 values in
# design/tables/manifest.tsv must equal the files); a data-set array needs the replay verdict of the populations
# (results/replay/populations_verdict.txt = PASS) and the same freeze.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
# Tao, 2026-12-11: the reservation 2026Q4Maintenance was removed early; submit now. Only change against submit.sh: the maintenance end below (verified by `scontrol show reservation` at 09:30; the next MAINT ALL_NODES reservation starts 2027-03-10).
KN_MAINT_END="2026-12-11 09:30:00"
usage="usage: submit.sh KIND TABLE --report FILE.env [--array LIST] [--mem TIER] [--replay] [--final]"
kind="${1:?${usage}}"; table="${2:?${usage}}"; shift 2
report=""; mem_override=""; array_list=""; replay=0; final=""; supersede=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --report) report="${2:?}"; shift 2 ;; --mem) mem_override="${2:?}"; shift 2 ;;
    --array) array_list="${2:?}"; shift 2 ;; --replay) replay=1; shift ;; --final) final=1; shift ;; --supersede) supersede=1; shift ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
[[ "${kind}" == population || "${kind}" == dataset ]] || { echo "refused: KIND must be population or dataset" >&2; exit 1; }
[[ -z "${supersede}" || -n "${array_list}" ]] || { echo "refused: --supersede only with --array" >&2; exit 1; }
[[ "${replay}" == 0 || "${kind}" == population ]] || { echo "refused: --replay is for populations" >&2; exit 1; }
[[ -n "${report}" && -f "${report}" ]] || { echo "refused: --report FILE.env (from R/kn_resources.R) is required" >&2; exit 1; }
getv() { grep "^$1=" "${report}" | head -1 | cut -d= -f2- || true; }
for k in KN_MEM KN_TIME KN_EXPECTED_END KN_VERDICT KN_CPU_HOURS; do grep -q "^${k}=" "${report}" || { echo "refused: the report ${report} lacks the key ${k}" >&2; exit 1; }; done
mem="$(getv KN_MEM)"; tl="$(getv KN_TIME)"; expected="$(getv KN_EXPECTED_END)"; verdict="$(getv KN_VERDICT)"; cpu_h="$(getv KN_CPU_HOURS)"
[[ -n "${mem}" && -n "${tl}" && -n "${expected}" ]] || { echo "refused: the report lacks KN_MEM, KN_TIME or KN_EXPECTED_END" >&2; exit 1; }
[[ "${verdict}" == ok ]] || { echo "refused: the resource report's verdict is not ok (${verdict}); see its table (maintenance or a task above 12 h)" >&2; exit 1; }
if [[ -n "${mem_override}" ]]; then
  [[ -n "${array_list}" ]] || { echo "refused: --mem only with --array (a rerun)" >&2; exit 1; }
  idx_of() { local i; for i in "${!KN_TIERS[@]}"; do [[ "${KN_TIERS[$i]}" == "$1" ]] && { echo "$i"; return; }; done; echo -1; }
  [[ "$(idx_of "${mem_override}")" -ge 0 ]] || { echo "refused: --mem ${mem_override} is not a tier (${KN_TIERS[*]})" >&2; exit 1; }
  [[ "$(idx_of "${mem_override}")" -ge "$(idx_of "${mem}")" ]] || { echo "refused: --mem ${mem_override} is below the report's tier ${mem}" >&2; exit 1; }
  mem="${mem_override}"
fi
# a per-rate report (R/kn_resources.R --by-rate) carries KN_ARRAY, the task numbers of one rate, and its memory tier and time limit are that rate's: the array is that list, and a
# given --array must lie inside it (rows of another rate would run at the wrong tier)
rep_array="$(getv KN_ARRAY)"
# the whole-table report written beside per-rate reports (R/kn_resources.R --by-rate: <stem>.env and <stem>_<rate>.env) has no KN_ARRAY and would submit every row at the largest tier,
# a second time for rows already submitted: it is refused unless --array names the rows (the replay array does). Audit C6-V4b F4.
if [[ -z "${rep_array}" && -z "${array_list}" ]] && compgen -G "${report%.env}_*.env" > /dev/null; then
  echo "refused: ${report} is the whole-table report; per-rate reports exist beside it (${report%.env}_*.env): submit one of those, or give --array" >&2; exit 1
fi
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
if [[ -n "${rep_array}" ]]; then
  if [[ -z "${array_list}" ]]; then array_list="${rep_array}"
  else
    outside="$(comm -23 <(expand_list "${array_list}" | sort -u) <(expand_list "${rep_array}" | sort -u) | head -3 | paste -sd, -)"
    [[ -z "${outside}" ]] || { echo "refused: --array holds rows outside the report's rate (${outside}, ...): use the report of their rate" >&2; exit 1; }
  fi
fi
[[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle)" >&2; exit 1; }
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
if [[ "${mem}" == 1000G && -z "${final}" ]]; then echo "note: at 1000G a killed task records no failure unless --final is given" >&2; fi
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: KN_TIME must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
(( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
now=$(date +%s); m0=$(kn_epoch "${KN_MAINT_START}"); m1=$(kn_epoch "${KN_MAINT_END}"); end=$(kn_epoch "${expected}")
(( end > now )) || { echo "refused: the expected end ${expected} is not in the future (a stale report)" >&2; exit 1; }
if (( now >= m0 && now < m1 )); then echo "refused: now is inside the maintenance window" >&2; exit 1; fi
if (( now < m1 && end > m0 )); then echo "refused: expected end ${expected} is after ${KN_MAINT_START}; submit after ${KN_MAINT_END}" >&2; exit 1; fi
dl=$(( m0 - 3600 ))   # deadline: one hour before the maintenance (kn_deadline_iso in env.sh)
if (( now < m0 && end + secs > dl )); then echo "refused: a task that starts at the expected end could run past the deadline (one hour before ${KN_MAINT_START})" >&2; exit 1; fi
# the add-hours monitor: 3 days, but it must end before the maintenance starts
# the add-hours monitor and every array get --deadline = maintenance start - 1 h (only before the window); the monitor's --time is
# min(3 days, deadline - now) with --time-min 01:00:00, so Slurm may shorten it and removes it if it cannot start in time. Why the old cap
# gave 3-00:00:00: it counted from the SUBMISSION (3.5 days before the maintenance, so 3 days fitted), but a time limit counts from the
# START of the job, and a pending monitor could start later and run into the maintenance. The deadline is what bounds the start.
mon_secs=259200; deadline_opt=(); mon_deadline_opt=()
if (( now < m0 )); then
  mon_secs=$(( dl - now )); (( mon_secs > 259200 )) && mon_secs=259200
  deadline_opt=(--deadline="$(kn_deadline_iso)"); mon_deadline_opt=(--deadline="$(kn_deadline_iso)" --time-min=01:00:00)
fi
(( mon_secs >= 3600 )) || { echo "refused: less than one hour is left for the add-hours monitor before the deadline (one hour before the maintenance)" >&2; exit 1; }
mon_time="$(printf '%d-%02d:%02d:%02d' $(( mon_secs / 86400 )) $(( mon_secs % 86400 / 3600 )) $(( mon_secs % 3600 / 60 )) $(( mon_secs % 60 )))"
kn_load_hpc; kn_verify_sif
# the maintenance start is read from Slurm at every submission and must equal KN_MAINT_START (env.sh): the next reservation with the MAINT and ALL_NODES flags that starts after now
if (( now < m1 )); then
  res_start="$(scontrol show reservation -o 2>/dev/null | awk -v now="$(date +%Y-%m-%dT%H:%M:%S)" '/Flags=[^ ]*MAINT/ && /Flags=[^ ]*ALL_NODES/ { for (i = 1; i <= NF; i++) if ($i ~ /^StartTime=/ && substr($i, 11) > now) print substr($i, 11) }' | sort | head -1)"
  [[ -n "${res_start}" ]] || { echo "refused: no MAINT reservation found by scontrol show reservation; KN_MAINT_START (${KN_MAINT_START}) cannot be checked" >&2; exit 1; }
  [[ "$(kn_epoch "${res_start/T/ }")" == "${m0}" ]] || { echo "refused: the HPC maintenance reservation starts ${res_start}, KN_MAINT_START is ${KN_MAINT_START}: correct env.sh" >&2; exit 1; }
fi
cd "${KN_DIR}"
[[ -f "${table}" ]] || { echo "the task table is missing: ${table}" >&2; exit 1; }
[[ -d "${KN_LIB}/rvsim" ]] || { echo "the library is not built: ${KN_LIB} (run hpc/build_lib.sh)" >&2; exit 1; }
base="$(basename "${table}" .tsv)"
# ---- gates ----
if [[ "${kind}" == population ]]; then
  kn_gate_ok log/gate_alfak_source.txt || { echo "refused: log/gate_alfak_source.txt is missing or not PASS for this library (hpc/alfak_source_gate.sh)" >&2; exit 1; }
  kn_gate_ok log/gate_k1.txt || { echo "refused: log/gate_k1.txt is missing or not PASS for this library (hpc/k1_compare.sh)" >&2; exit 1; }
fi
# the freeze: the tables must have been built from the current active set and ranges (design/tables/manifest.tsv holds the sha256 values)
mf=design/tables/manifest.tsv
sha() { sha256sum "$1" | awk '{print $1}'; }
mf_hash() { awk -F'\t' -v f="$1" '$2 == f { print $3; exit }' "${mf}"; }
not_placeholder() { ! grep -q "placeholder" design/tables/observation_params.tsv; }
tables_current() {   # $1 = what must match: ranges | active
  [[ -s "${mf}" ]] || { echo "no manifest ${mf}" >&2; return 1; }
  [[ -f cards/DESIGN_RANGES.tsv && "$(mf_hash cards/DESIGN_RANGES.tsv)" == "$(sha cards/DESIGN_RANGES.tsv)" ]] || { echo "the tables were not built from the current cards/DESIGN_RANGES.tsv" >&2; return 1; }
  [[ "$(mf_hash "design/tables/${base}.tsv")" == "$(sha "${table}")" ]] || { echo "the task table ${table} is not the one in the manifest (rebuild: hpc/rebuild_tables.sh)" >&2; return 1; }
  # every output row of the manifest (record days, designs, conditions, ...) must equal its file: a task reads them all
  local f h bad=0
  while IFS=$'\t' read -r f h; do
    [[ -f "${f}" && "$(sha "${f}")" == "${h}" ]] || { echo "manifest output ${f} differs from the file (rebuild: hpc/rebuild_tables.sh)" >&2; bad=1; }
  done < <(awk -F'\t' '$1 == "output" { print $2 "\t" $3 }' "${mf}")
  [[ ${bad} -eq 0 ]] || return 1
  if [[ "$1" == active ]]; then
    # version 4.1: the active set is design/tables/t0_active_set_v4.tsv (days 30 and 60, "rate pilot A_lit; Tao 2026-12-06"); t0_active_set.tsv is the first pilot's file and a rate-pilot input
    [[ -s design/tables/t0_active_set_v4.tsv ]] || { echo "design/tables/t0_active_set_v4.tsv is missing" >&2; return 1; }
    [[ "$(mf_hash design/tables/t0_active_set_v4.tsv)" == "$(sha design/tables/t0_active_set_v4.tsv)" ]] || { echo "the tables were built before (or from another) t0_active_set_v4.tsv: run hpc/rebuild_tables.sh" >&2; return 1; }
  fi
}
# the literature-rate pilot (design/RATE_PILOT.md): its own manifest (design/tables/rate_pilot/manifest.tsv, inputs and outputs, incl. the note's hash);
# the production tables and manifest are not involved
rate_manifest_current() {
  local rmf=design/tables/rate_pilot/manifest.tsv f h bad=0
  [[ -s "${rmf}" ]] || { echo "no ${rmf} (run design/tables/rate_pilot/kn_make_rate_pilot.R)" >&2; return 1; }
  while IFS=$'\t' read -r f h; do
    [[ -f "${f}" && "$(sha "${f}")" == "${h}" ]] || { echo "rate-pilot manifest row ${f} differs from the file (rebuild the rate-pilot tables)" >&2; bad=1; }
  done < <(awk -F'\t' 'NR > 1 { print $2 "\t" $3 }' "${rmf}")
  [[ "$(grep -c "^output" "${rmf}")" -ge 1 && "$(awk -F'\t' -v t="${table}" '$2 == t' "${rmf}" | wc -l)" -eq 1 ]] || { echo "${table} is not an output of the rate-pilot manifest" >&2; bad=1; }
  [[ ${bad} -eq 0 ]]
}
case "${base}" in
  pilot_rate_lit|pilot_rate_probe)
    rate_manifest_current || { echo "refused: stale or unknown rate-pilot tables" >&2; exit 1; }
    if [[ "${base}" == pilot_rate_lit ]]; then   # always: the probe-done gate, and the 8 probe tasks are never in the array (also with --array)
      probe_done=$(ls "${KN_OUT}"/pilot_rate_probe/*/*.rds.run.tsv 2>/dev/null | wc -l)
      [[ "${probe_done}" -ge 8 ]] || { echo "refused: the probe (8 tasks, pilot_rate_probe) has not run (${probe_done} of 8 completed records)" >&2; exit 1; }
      [[ -n "${array_list}" ]] || array_list="$(cat design/tables/rate_pilot/pilot_rate_lit_array.txt)"
      probe_tasks="$(awk -F'\t' 'NR == FNR { if (FNR > 1) p[$2] = 1; next } FNR > 1 && ($2 in p) { print $1 }' design/tables/rate_pilot/pilot_rate_probe.tsv design/tables/rate_pilot/pilot_rate_lit.tsv | paste -sd, -)"
      new_list="$(awk -v list="${array_list}" -v ex="${probe_tasks}" 'BEGIN { n = split(ex, e, ","); for (i = 1; i <= n; i++) skip[e[i]] = 1
          m = split(list, parts, ","); out = ""; for (i = 1; i <= m; i++) { k = split(parts[i], ab, "-"); lo = ab[1] + 0; hi = (k > 1) ? ab[2] + 0 : lo
            for (t = lo; t <= hi; t++) if (!(t in skip)) { if (start == "") { start = t; prev = t } else if (t == prev + 1) { prev = t } else { out = out (out == "" ? "" : ",") (start == prev ? start : start "-" prev); start = t; prev = t } } }
          if (start != "") out = out (out == "" ? "" : ",") (start == prev ? start : start "-" prev); print out }')"
      [[ -n "${new_list}" ]] || { echo "refused: nothing left in the array after removing the probe tasks" >&2; exit 1; }
      array_list="${new_list}"
    fi ;;
  pilot_populations) ;;
  pilot_populations_ext) not_placeholder || { echo "refused: the second pilot needs intervals that are not the placeholders (observation_params.tsv)" >&2; exit 1; }
                         tables_current ranges || { echo "refused: stale tables" >&2; exit 1; } ;;
  populations|datasets)
    not_placeholder || { echo "refused: ${base} needs intervals that are not the placeholders" >&2; exit 1; }
    tables_current active || { echo "refused: stale or unfrozen tables" >&2; exit 1; }
    [[ "${kind}" == population ]] && [[ "$(sed -n 1p "${KN_OUT}/pilot/matched_scale_verdict.txt" 2>/dev/null)" != PASS ]] && { echo "refused: results/pilot/matched_scale_verdict.txt is missing or not PASS (R/kn_check_matched_scale.R in the image)" >&2; exit 1; } ;;
  *) echo "refused: unknown table ${base} (a dry-run table is run locally)" >&2; exit 1 ;;
esac
case "${base}:${kind}" in pilot_populations*:population|pilot_rate_lit:population|pilot_rate_probe:population|populations:population|datasets:dataset) ;; *) echo "refused: table ${base} does not belong to KIND ${kind}" >&2; exit 1 ;; esac
if [[ "${kind}" == dataset ]]; then
  [[ -s "${KN_OUT}/replay/populations_verdict.txt" && "$(sed -n 1p "${KN_OUT}/replay/populations_verdict.txt")" == PASS ]] || { echo "refused: results/replay/populations_verdict.txt is missing or not PASS (the 2% replay gate)" >&2; exit 1; }
fi
n=$(( $(wc -l < "${table}") - 1 ))
[[ -n "${array_list}" ]] || array_list="1-${n}"
[[ ${#array_list} -le 4096 ]] || { echo "refused: the --array list is ${#array_list} characters; slurmctld refuses more than 4,096. Use the per-report lists of R/kn_resources.R (--by-rate splits a long list into several reports) or a shorter list" >&2; exit 1; }
# the array's code hash: every task compares its own with it
code_hash="$(kn_rscript R/kn_code_hash.R "${kind}" | tail -1)"
[[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: could not compute the code hash" >&2; exit 1; }
export KN_CODE_HASH="${code_hash}"
mkdir -p log logs results
name="kn_${kind}"; if [[ ${replay} == 1 ]]; then name="${name}_replay"; fi
array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${array_list}" ${deadline_opt[@]+"${deadline_opt[@]}"} \
  --job-name="${name}" --output="${KN_DIR}/logs/${name}_%A_%a.out" --error="${KN_DIR}/logs/${name}_%A_%a.err" \
  --export=ALL,KN_KIND="${kind}",KN_TABLE="${table}",KN_REPLAY="${replay}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE="${supersede}" "${KN_DIR}/hpc/array_task.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tarray\t%s\t%s\t%s of %s tasks\tmem %s\ttime %s\texpected_end %s\tcpu_hours %s\tcode_hash %s\treport %s\n' "${array}" "${now_s}" "$([[ ${replay} == 1 ]] && echo "${kind}_replay" || echo "${kind}")" "${table}" "${array_list}" "${n}" "${mem}" "${tl}" "${expected}" "${cpu_h}" "${code_hash}" "${report}" | tee -a "${KN_DIR}/log/jobs.tsv"
if ! monitor=$(sbatch --parsable --qos=small --time="${mon_time}" ${mon_deadline_opt[@]+"${mon_deadline_opt[@]}"} --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ~/submit_hourly_add_hours.sh "${array}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${array}" >> "${KN_DIR}/log/jobs.tsv"
  echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit by hand:" >&2
  echo "  sbatch --qos=small --time=${mon_time} ${mon_deadline_opt[*]:-} --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ~/submit_hourly_add_hours.sh ${array} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime %s\n' "${monitor}" "${now_s}" "${array}" "${mon_time}" | tee -a "${KN_DIR}/log/jobs.tsv"
