#!/usr/bin/env bash
# Submit the O-L1b fits of steps 1.8 (pilot) and 1.9 (array) of PLAN_Ver6 11.4 (fix round 1 of D4b-tab, A7/A8 and answer 8
# of log/D4b_A.md). A thin wrapper of hpc/run2_submit.sh (not edited) that fixes every setting the G-B1 tables depend on, so
# that their spelling cannot drift: kind fit, the O-L1b task table results/run2/tables/tasks_d4b_fit_ol1b.tsv with its
# manifest d4b_tasks_manifest.tsv (R/kn_d4b_make_tasks.R), `--plugins R/kn_d2b_plugins.R` exactly (the method hash the table
# step checks: R/kn_d4b_table_lib.R KD4BT$method_files) and `--lib <KN_DIR>/lib_d2_oracle` (the stage-2 oracle build).
# Run on the HPC login node through a login shell (it only submits; run2_submit.sh's short single-core checks as stage 2):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/d2b_submit.sh pilot [--mem TIER] [--time HH:MM:SS] [--dry-run]"'
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/d2b_submit.sh array --report FILE.env [--array LIST] [--mem TIER] [--final] [--supersede] [--dry-run]"'
#     pilot   step 1.8: the tasks of results/run2/tables/d4b_pilot_list.txt (96 rows of the production table, kept), --pilot
#             --method karst, memory 128G by default (the first fit tier)
#     array   step 1.9: a group report of R/kn_run2_resources.R (--report); --array / --mem for reruns as run2_submit.sh
# Order: the O-L1b identity gate (hpc/d2b_gate_check.sh <KN_DIR>/lib_d2_oracle, exit 0) first; the task table and the pilot
# list against the manifest; then hpc/run2_submit.sh with the fixed settings. Every other option is refused. The log
# log/d2b_submissions/<time>__<mode>.txt holds the gate output, the exact command and run2_submit.sh's output.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: d2b_submit.sh pilot [--mem TIER] [--time HH:MM:SS] [--dry-run] | array --report FILE.env [--array LIST] [--mem TIER] [--final] [--supersede] [--dry-run]"
mode="${1:?${usage}}"; shift
[[ "${mode}" == pilot || "${mode}" == array ]] || { echo "refused: the mode is pilot or array (${usage})" >&2; exit 1; }
extra=(); mem=""; report=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --mem) mem="${2:?}"; shift 2 ;;
    --dry-run|--final|--supersede) [[ "${mode}" == array || "$1" == --dry-run ]] || { echo "refused: $1 only in mode array" >&2; exit 1; }; extra+=("$1"); shift ;;
    --time) [[ "${mode}" == pilot ]] || { echo "refused: --time only in mode pilot (a report sets the time)" >&2; exit 1; }; extra+=("$1" "${2:?}"); shift 2 ;;
    --report) [[ "${mode}" == array ]] || { echo "refused: --report only in mode array" >&2; exit 1; }; report="${2:?}"; shift 2 ;;
    --array) [[ "${mode}" == array ]] || { echo "refused: the pilot's tasks come from d4b_pilot_list.txt" >&2; exit 1; }; extra+=("$1" "${2:?}"); shift 2 ;;
    *) echo "refused: $1 is not an option of this wrapper (plug-in, library, table and manifest are fixed; ${usage})" >&2; exit 1 ;;
  esac
done
cd "${KN_DIR}"
table=results/run2/tables/tasks_d4b_fit_ol1b.tsv; manifest=results/run2/tables/d4b_tasks_manifest.tsv; plist=results/run2/tables/d4b_pilot_list.txt
plugins=R/kn_d2b_plugins.R; lib="${KN_DIR}/lib_d2_oracle"
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/d2b_submissions
slog="log/d2b_submissions/${stamp}__${mode}.txt"
echo "# d2b_submit ${stamp}: mode ${mode}" > "${slog}"
# ---- the O-L1b identity gate first ----
st_g=0; gate_out="$(bash hpc/d2b_gate_check.sh "${lib}" 2>&1)" || st_g=$?
{ echo "## hpc/d2b_gate_check.sh ${lib}"; echo "${gate_out}"; echo "exit ${st_g}"; } >> "${slog}"
if [[ ${st_g} -ne 0 ]]; then echo "refused: the O-L1b identity gate does not pass (exit ${st_g}); see ${slog}" >&2; echo "${gate_out}" >&2; exit 1; fi
# ---- the task table and the pilot list against the manifest ----
[[ -f "${table}" && -f "${manifest}" ]] || { echo "refused: ${table} or ${manifest} is missing (hpc/d4b_job_submit.sh tasks --)" >&2; exit 1; }
mf_sha() { awk -F'\t' -v b="$(basename "$1")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1; }
for f in "${table}" $([[ "${mode}" == pilot ]] && echo "${plist}"); do
  [[ -f "${f}" ]] || { echo "refused: ${f} is missing" >&2; exit 1; }
  s="$(sha256sum "${f}" | awk '{print $1}')"; m="$(mf_sha "${f}")"
  [[ -n "${m}" && "${m}" == "${s}" ]] || { echo "refused: ${f} is not the manifest's output (sha256 ${s}, manifest ${m:-none})" >&2; exit 1; }
  echo "# ${f} sha256 ${s} = manifest ${manifest}" >> "${slog}"
done
cmd=(fit "${table}")
if [[ "${mode}" == pilot ]]; then
  cmd+=(--pilot --method karst --array "$(cat "${plist}")" --mem "${mem:-128G}")
else
  [[ -n "${report}" ]] || { echo "refused: mode array needs --report FILE.env" >&2; exit 1; }
  cmd+=(--report "${report}"); [[ -z "${mem}" ]] || cmd+=(--mem "${mem}")
fi
cmd+=(--plugins "${plugins}" --lib "${lib}" --manifest "${manifest}" ${extra[@]+"${extra[@]}"})
echo "## bash hpc/run2_submit.sh ${cmd[*]}" >> "${slog}"
st=0; out="$(bash hpc/run2_submit.sh "${cmd[@]}" 2>&1)" || st=$?
{ echo "${out}"; echo "## run2_submit.sh exit ${st}"; } >> "${slog}"
echo "${out}"; echo "d2b_submit: run2_submit.sh exit ${st}; log ${slog}"
exit "${st}"
