#!/usr/bin/env bash
# Submit one bias array (and its add-hours monitor). Run on the HPC login node by the main session. NOT run by a developer package. A new file: hpc/submit.sh is not edited.
#   bash hpc/submit_bias.sh TABLE --report FILE.env [--array LIST] [--mem TIER] [--replay] [--final] [--c14 ROOT]
#   TABLE    design/tables/datasets_bias.tsv (the only table this script submits); with --c14: design/tables/datasets.tsv (the fair table; check C14)
#   --report the resource report of ONE RATE written by R/kn_resources_bias.R (<stem>_<time>_<rate>[_pK].env: KN_MEM, KN_TIME, KN_EXPECTED_END, KN_VERDICT, KN_CPU_HOURS, KN_ARRAY, KN_RATE). Nothing is
#            typed by hand; a verdict other than ok is refused. The memory tier is the rate's: one array per rate report. A report whose timing is the dry run says so (KN_TIMING_NOTE): it is printed here.
#   --array  rows to run (bias_task numbers; default the report's KN_ARRAY, 50001-78480). A report that carries KN_RATE accepts any row of that rate (a rerun or the replay may span the pieces of the rate) and refuses a row of another rate; a report without KN_RATE accepts only rows of its KN_ARRAY. --mem only with --array: a rerun at the next tier of KN_TIERS (never below the report's tier, up to 1000G).
#   --final  only at 1000G: a task killed there records a failed task (failed/dataset_bias_failed.tsv); below it nothing is ever recorded as failed.
#   --replay the replay of R/kn_replay_bias.R (rows picked from the development rows; result in <stem>_replay/).
#   --c14 ROOT  check C14: --array = the 20 numbers of <ROOT>/c14_array.txt; the FAIR task runs through hpc/array_task_bias.sh into the fresh root ROOT (inside KN_DIR; it links the population folder).
# Gates: every row of design/tables/manifest_bias.tsv equals its file; design/tables/manifest.tsv still verifies (every row); the population and data-set code hashes are those of the last arrays of
# design/tables/populations.tsv and design/tables/datasets.tsv logged in log/jobs.tsv; the replay verdict of the populations is PASS (results/replay/populations_verdict.txt, as for a data-set array); a resource report with verdict ok; the Slurm rules of PLAN_Ver4.md 12:
# one task per array element, qos xxlarge, --time at most 12:00:00, no throttle, the add-hours monitor in qos small for 3 days; no array across the maintenance (2026-12-08 12:00 to 2026-12-11 18:00).
# The array is a separate array with its own job name (kn_dataset_bias; _replay, _c14 beside it); jobs.tsv gets the kind dataset_bias (dataset_bias_replay, dataset_bias_c14).
# Not enforced here: "after the fair data-set array" (BIAS_ARM.md 10); the pairing check needs the fair files, the arrays do not.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
# Tao, 2026-12-11: the reservation 2026Q4Maintenance was removed early; submit now. Only change against submit_bias.sh: the maintenance end below (verified by `scontrol show reservation` at 09:30; the next MAINT ALL_NODES reservation starts 2027-03-10).
KN_MAINT_END="2026-12-11 09:30:00"
usage="usage: submit_bias.sh TABLE --report FILE.env [--array LIST] [--mem TIER] [--replay] [--final] [--c14 ROOT]"
table="${1:?${usage}}"; shift
report=""; mem_override=""; array_list=""; replay=0; final=""; c14=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --report) report="${2:?}"; shift 2 ;; --mem) mem_override="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;;
    --replay) replay=1; shift ;; --final) final=1; shift ;; --c14) c14="${2:?}"; shift 2 ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
if [[ -n "${c14}" ]]; then
  [[ "${table}" == design/tables/datasets.tsv ]] || { echo "refused: --c14 submits the fair table design/tables/datasets.tsv" >&2; exit 1; }
  [[ "${replay}" == 0 && -n "${array_list}" ]] || { echo "refused: --c14 needs --array (the 20 numbers of c14_array.txt) and no --replay" >&2; exit 1; }
  [[ "${c14}" == "${KN_DIR}"/* && -d "${c14}" && -e "${c14}/populations" ]] || { echo "refused: the C14 root must be a folder inside ${KN_DIR} that links the population folder (hpc/c14_bias.sh prepare)" >&2; exit 1; }
  kind=dataset_bias_c14; export KN_KIND=dataset_c14
else
  [[ "${table}" == design/tables/datasets_bias.tsv ]] || { echo "refused: this script submits design/tables/datasets_bias.tsv only (a dry-run table is run locally)" >&2; exit 1; }
  kind=dataset_bias; export KN_KIND=dataset_bias
fi
[[ -n "${report}" && -f "${report}" ]] || { echo "refused: --report FILE.env (from R/kn_resources_bias.R) is required" >&2; exit 1; }
getv() { grep "^$1=" "${report}" | head -1 | cut -d= -f2- || true; }
for k in KN_MEM KN_TIME KN_EXPECTED_END KN_VERDICT KN_CPU_HOURS; do grep -q "^${k}=" "${report}" || { echo "refused: the report ${report} lacks the key ${k}" >&2; exit 1; }; done
timing_note="$(getv KN_TIMING_NOTE)"; [[ -z "${timing_note}" ]] || echo "note: timing of this report: ${timing_note}" >&2
mem="$(getv KN_MEM)"; tl="$(getv KN_TIME)"; expected="$(getv KN_EXPECTED_END)"; verdict="$(getv KN_VERDICT)"; cpu_h="$(getv KN_CPU_HOURS)"; rep_array="$(getv KN_ARRAY)"; rep_rate="$(getv KN_RATE)"
[[ -n "${mem}" && -n "${tl}" && -n "${expected}" ]] || { echo "refused: the report lacks KN_MEM, KN_TIME or KN_EXPECTED_END" >&2; exit 1; }
[[ "${verdict}" == ok ]] || { echo "refused: the resource report's verdict is not ok (${verdict}); see its table (maintenance or a task above 12 h)" >&2; exit 1; }
idx_of() { local i; for i in "${!KN_TIERS[@]}"; do [[ "${KN_TIERS[$i]}" == "$1" ]] && { echo "$i"; return; }; done; echo -1; }
[[ "$(idx_of "${mem}")" -ge 0 ]] || { echo "refused: the report's tier ${mem} is not a tier (${KN_TIERS[*]})" >&2; exit 1; }
if [[ -n "${mem_override}" ]]; then
  [[ -n "${array_list}" ]] || { echo "refused: --mem only with --array (a rerun)" >&2; exit 1; }
  [[ "$(idx_of "${mem_override}")" -ge 0 ]] || { echo "refused: --mem ${mem_override} is not a tier (${KN_TIERS[*]})" >&2; exit 1; }
  [[ "$(idx_of "${mem_override}")" -ge "$(idx_of "${mem}")" ]] || { echo "refused: --mem ${mem_override} is below the report's tier ${mem}" >&2; exit 1; }
  mem="${mem_override}"
fi
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
[[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle)" >&2; exit 1; }
if [[ -z "${c14}" ]]; then
  if [[ -z "${array_list}" ]]; then array_list="${rep_array:?refused: the report has no KN_ARRAY and no --array was given}"
  elif [[ -n "${rep_rate}" ]]; then   # C1 (re-check S6-A2-R): a report carries one rate; a rerun or replay list may hold any row of that rate (the report's KN_ARRAY is only one piece of it), never a row of another rate
    [[ -f "${KN_DIR}/${table}" ]] || { echo "the task table is missing: ${table}" >&2; exit 1; }
    rate_rows="$(awk -F'\t' -v r="${rep_rate}" 'NR == 1 { for (i = 1; i <= NF; i++) { if ($i == "rate_id") c = i; if ($i == "bias_task") t = i }; next } $c == r { print $t }' "${KN_DIR}/${table}" | sort -u)"
    [[ -n "${rate_rows}" ]] || { echo "refused: the table has no row of the report's rate ${rep_rate}" >&2; exit 1; }
    outside="$(comm -23 <(expand_list "${array_list}" | sort -u) <(printf '%s\n' "${rate_rows}") | head -3 | paste -sd, - || true)"   # (|| true: head closes the pipe early)
    [[ -z "${outside}" ]] || { echo "refused: --array holds rows of another rate than the report's ${rep_rate} (${outside}, ...)" >&2; exit 1; }
  elif [[ -n "${rep_array}" ]]; then
    outside="$(comm -23 <(expand_list "${array_list}" | sort -u) <(expand_list "${rep_array}" | sort -u) | head -3 | paste -sd, - || true)"   # (|| true: head closes the pipe early)
    [[ -z "${outside}" ]] || { echo "refused: --array holds rows outside the report's list (${outside}, ...)" >&2; exit 1; }
  fi
fi
[[ ${#array_list} -le 4096 ]] || { echo "refused: the --array list is ${#array_list} characters; slurmctld refuses more than 4,096 (R/kn_missing_bias.R cuts a list into pieces)" >&2; exit 1; }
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
mon_secs=259200; deadline_opt=(); mon_deadline_opt=()
if (( now < m0 )); then
  mon_secs=$(( dl - now )); (( mon_secs > 259200 )) && mon_secs=259200
  deadline_opt=(--deadline="$(kn_deadline_iso)"); mon_deadline_opt=(--deadline="$(kn_deadline_iso)" --time-min=01:00:00)
fi
(( mon_secs >= 3600 )) || { echo "refused: less than one hour is left for the add-hours monitor before the deadline (one hour before the maintenance)" >&2; exit 1; }
mon_script="$(cd "${HOME}" && pwd)/submit_hourly_add_hours.sh"   # the add-hours monitor script in the login home (as hpc/submit.sh), built at run time
mon_time="$(printf '%d-%02d:%02d:%02d' $(( mon_secs / 86400 )) $(( mon_secs % 86400 / 3600 )) $(( mon_secs % 3600 / 60 )) $(( mon_secs % 60 )))"
kn_load_hpc; kn_verify_sif
if (( now < m1 )); then   # the maintenance start is read from Slurm at every submission and must equal KN_MAINT_START (env.sh)
  res_start="$(scontrol show reservation -o 2>/dev/null | awk -v now="$(date +%Y-%m-%dT%H:%M:%S)" '/Flags=[^ ]*MAINT/ && /Flags=[^ ]*ALL_NODES/ { for (i = 1; i <= NF; i++) if ($i ~ /^StartTime=/ && substr($i, 11) > now) print substr($i, 11) }' | sort | head -1)"
  [[ -n "${res_start}" ]] || { echo "refused: no MAINT reservation found by scontrol show reservation; KN_MAINT_START (${KN_MAINT_START}) cannot be checked" >&2; exit 1; }
  [[ "$(kn_epoch "${res_start/T/ }")" == "${m0}" ]] || { echo "refused: the HPC maintenance reservation starts ${res_start}, KN_MAINT_START is ${KN_MAINT_START}: correct env.sh" >&2; exit 1; }
fi
cd "${KN_DIR}"
[[ -f "${table}" ]] || { echo "the task table is missing: ${table}" >&2; exit 1; }
[[ -d "${KN_LIB}/rvsim" ]] || { echo "the library is not built: ${KN_LIB} (run hpc/build_lib.sh)" >&2; exit 1; }
# ---- gates ----
sha() { sha256sum "$1" | awk '{print $1}'; }
bad=0
mf=design/tables/manifest_bias.tsv; [[ -s "${mf}" ]] || { echo "no ${mf}" >&2; exit 1; }
while IFS=$'\t' read -r f h; do   # every row of manifest_bias.tsv (role, file, sha256) equals its file
  [[ -f "${f}" && "$(sha "${f}")" == "${h}" ]] || { echo "manifest_bias row ${f} differs from the file" >&2; bad=1; }
done < <(awk -F'\t' 'NR > 1 { print $2 "\t" $3 }' "${mf}")
mf0=design/tables/manifest.tsv; [[ -s "${mf0}" ]] || { echo "no ${mf0}" >&2; exit 1; }
while IFS=$'\t' read -r f h; do   # manifest.tsv still verifies
  [[ -f "${f}" && "$(sha "${f}")" == "${h}" ]] || { echo "manifest row ${f} differs from the file" >&2; bad=1; }
done < <(awk -F'\t' 'NR > 1 { print $2 "\t" $3 }' "${mf0}")
[[ ${bad} -eq 0 ]] || { echo "refused: a manifest does not verify" >&2; exit 1; }
# the code hashes of the fair kinds are those of the arrays already logged: no existing file changed (BIAS_ARM.md 8)
for k in population dataset; do
  logged="$(awk -F'\t' -v k="${k}" -v t="design/tables/${k}s.tsv" '$3 == "array" && $4 == k && $5 == t { for (i = 1; i <= NF; i++) if ($i ~ /^code_hash /) h = substr($i, 11) } END { print h }' log/jobs.tsv 2>/dev/null || true)"
  if [[ -n "${logged}" ]]; then
    now_hash="$(kn_rscript R/kn_code_hash.R "${k}" | tail -1)"
    [[ "${now_hash}" == "${logged}" ]] || { echo "refused: the ${k} code hash ${now_hash} is not the logged array's ${logged} (an existing file changed)" >&2; exit 1; }
  else echo "note: no ${k} array is logged in log/jobs.tsv: its code hash is not compared" >&2; fi
done
[[ -s "${KN_OUT}/replay/populations_verdict.txt" && "$(sed -n 1p "${KN_OUT}/replay/populations_verdict.txt")" == PASS ]] || { echo "refused: results/replay/populations_verdict.txt is missing or not PASS (the 2% replay gate of the populations)" >&2; exit 1; }
n=$(( $(wc -l < "${table}") - 1 ))
[[ -n "${array_list}" ]] || { echo "refused: no array list" >&2; exit 1; }
# the array's code hash and library hash: every task compares its own with them
if [[ -n "${c14}" ]]; then code_hash="$(kn_rscript R/kn_code_hash.R dataset | tail -1)"; else code_hash="$(kn_rscript R/kn_code_hash_bias.R code | tail -1)"; fi
lib_hash="$(kn_rscript R/kn_code_hash_bias.R lib | tail -1)"
[[ "${code_hash}" =~ ^[0-9a-f]{64}$ && "${lib_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: could not compute the code hash or the library hash" >&2; exit 1; }
export KN_CODE_HASH="${code_hash}" KN_BIAS_LIB_SHA256="${lib_hash}"
mkdir -p log logs results
name="kn_dataset_bias"; if [[ ${replay} == 1 ]]; then name="${name}_replay"; fi; if [[ -n "${c14}" ]]; then name="${name}_c14"; fi
exp_opts=(KN_KIND="${KN_KIND}",KN_TABLE="${table}",KN_REPLAY="${replay}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_BIAS_LIB_SHA256="${lib_hash}")
if [[ -n "${c14}" ]]; then exp_opts+=(KN_OUT_OVERRIDE="${c14}",KN_EXTRA_ALLOWED="${KN_OUT}",KN_BIND_RO="${KN_OUT}")
else exp_opts+=(KN_OUT_OVERRIDE=,KN_EXTRA_ALLOWED=,KN_BIND_RO=,KN_SUPERSEDE=); fi   # nothing of the submitting shell reaches a bias task (--export=ALL)
array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${array_list}" ${deadline_opt[@]+"${deadline_opt[@]}"} \
  --job-name="${name}" --output="${KN_DIR}/logs/${name}_%A_%a.out" --error="${KN_DIR}/logs/${name}_%A_%a.err" \
  --export=ALL,"$(IFS=,; echo "${exp_opts[*]}")" "${KN_DIR}/hpc/array_task_bias.sh")
now_s="$(date --iso-8601=seconds)"
jk="${kind}"; if [[ ${replay} == 1 ]]; then jk="${kind}_replay"; fi
printf '%s\t%s\tarray\t%s\t%s\t%s of %s tasks\tmem %s\ttime %s\texpected_end %s\tcpu_hours %s\tcode_hash %s\treport %s\n' "${array}" "${now_s}" "${jk}" "${table}" "${array_list}" "${n}" "${mem}" "${tl}" "${expected}" "${cpu_h}" "${code_hash}" "${report}" | tee -a "${KN_DIR}/log/jobs.tsv"
if ! monitor=$(sbatch --parsable --qos=small --time="${mon_time}" ${mon_deadline_opt[@]+"${mon_deadline_opt[@]}"} --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${mon_script}" "${array}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${array}" >> "${KN_DIR}/log/jobs.tsv"
  echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit by hand:" >&2
  echo "  sbatch --qos=small --time=${mon_time} ${mon_deadline_opt[*]:-} --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${mon_script}" ${array} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime %s\n' "${monitor}" "${now_s}" "${array}" "${mon_time}" | tee -a "${KN_DIR}/log/jobs.tsv"
