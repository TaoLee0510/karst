#!/usr/bin/env bash
# d5_submit_Ver2.sh -- Ver2 of hpc/d5_submit.sh (fix round 1 of D5-tab, finding A2 of log/D5_TAB_A.md; the old file is
# unchanged and stays on the HPC, but is not used for the D8 tables). Only change: before anything else, every pilot or array
# of the three D8 tables (pilot d8, modes-forms, ref; array d8, modes-forms; ref) is refused unless R/kn_d5t_tie_check.R
# passes on results/run2/tables (the ledger tie holds for the frozen calibration, and d5_tables_manifest_d8.tsv was written
# by R/kn_d5_make_tables_Ver2.R under that tie and that calibration, with the tables as they are now). Its output goes into the
# submission log. Test hooks (KN_D5T_ROOT, KN_D5_DESIGN_ROOT with their APPTAINERENV_ / SINGULARITYENV_ forms) are refused
# too. Everything else is the old file (log/D5_TAB.md gives the diff).
#
# Submit the L2 tasks of stage 3 (step D6 of karst_next writes it; steps 2.6 and later run it; design/D5_L2.md 8.5, 10.1, 10.3).
# A thin wrapper of hpc/run2_submit.sh (not edited) that fixes every setting the L2 tables depend on, so that their spelling
# cannot drift (as hpc/d2b_submit.sh for O-L1b): kind fit, method karst, the task table and its manifest
# (R/kn_d5_make_tables.R), the plug-in file and the library:
#   L2 rows          --plugins R/kn_d5_plugins.R --lib <KN_DIR>/lib_d5_l2
#   D8 references    --plugins R/kn_d2_plugins.R --lib <KN_DIR>/lib_d2_oracle (stage 2's plug-in and library, unchanged; note 8.4)
# Run on the HPC login node through a login shell (it only submits; run2_submit.sh's short single-core checks):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/d5_submit.sh pilot cal-S|cal-T|modes|only|d8|modes-forms|ref [--mem TIER] [--time HH:MM:SS] [--dry-run]"'
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/d5_submit.sh array cal|d8|modes-default|modes-forms --report FILE.env [--array LIST] [--mem TIER] [--final] [--supersede] [--dry-run]"'
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/d5_submit.sh ref --report FILE.env [--array LIST] [--mem TIER] [--final] [--supersede] [--dry-run]"'
#     pilot   the task numbers of a pilot list: d5_pilot_cal_S.txt, d5_pilot_cal_T.txt (tasks_d5_cal.tsv), d5_pilot_modes.txt
#             (tasks_d5_modes_default.tsv), d5_pilot_only.txt (tasks_d5_pilot_only.tsv): note 10.3; and (fix round 1, log/D7.md
#             F2, an addition to note 10.3) d5_pilot_d8.txt (tasks_d5_d8.tsv), d5_pilot_modes_forms.txt
#             (tasks_d5_modes_forms.tsv), d5_pilot_ref.txt (tasks_d5_d8_ref.tsv; stage 2's plug-in). --pilot of run2_submit.sh;
#             memory 128G by default; never below the highest floor of note 8.5 among the table's rates (below)
#     array   a group report of R/kn_run2_resources.R (--report) on one table: cal (tasks_d5_cal.tsv), d8 (tasks_d5_d8.tsv),
#             modes-default (tasks_d5_modes_default.tsv), modes-forms (tasks_d5_modes_forms.tsv); --array / --mem for reruns
#     ref     the D8 references (tasks_d5_d8_ref.tsv: B7b and O-L2 alone, default arm, chr lit1-3) with stage 2's plug-in
# Memory floors (fix round 1, F1; note 8.5, PLAN 12): a KARST fit starts at r1 4G, lit1 and lit2 8G, lit3 16G, lit4 32G; a
# modes task (the two modes tables) one tier up: r1 8G, lit1 and lit2 16G, lit3 32G, lit4 64G. For array and ref the wrapper
# reads the group's rate from the report's KN_GROUP (exactly one of r1, lit1 to lit4, else refused) and, when the report's
# KN_MEM is below the floor, submits a copy of the report with KN_MEM raised to the floor (logged); a higher tier stays.
# Refused (fix round 1, F6): KN_D5_IDENTITY_JOB, APPTAINERENV_KN_D5_IDENTITY_JOB or SINGULARITYENV_KN_D5_IDENTITY_JOB set in
# the environment (sbatch --export=ALL would hand it to every task and switch the L2 gate off).
# Order: for L2 rows the L2 identity gate (hpc/d5_gate_check.sh <KN_DIR>/lib_d5_l2, exit 0) first; the table (and the pilot
# list) against its manifest; the memory floor; then hpc/run2_submit.sh with the fixed settings. Every other option is
# refused. The log log/d5_submissions/<time>__<mode>.txt holds the gate output, the floor, the exact command and
# run2_submit.sh's output.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
for v in KN_D5_IDENTITY_JOB APPTAINERENV_KN_D5_IDENTITY_JOB SINGULARITYENV_KN_D5_IDENTITY_JOB \
         KN_D5T_ROOT APPTAINERENV_KN_D5T_ROOT SINGULARITYENV_KN_D5T_ROOT KN_D5_DESIGN_ROOT APPTAINERENV_KN_D5_DESIGN_ROOT SINGULARITYENV_KN_D5_DESIGN_ROOT; do
  [[ -z "${!v:-}" ]] || { echo "refused: ${v} is set in the environment; it would switch the L2 identity gate off in the tasks (unset it)" >&2; exit 1; }
done
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: d5_submit_Ver2.sh pilot cal-S|cal-T|modes|only|d8|modes-forms|ref [--mem TIER] [--time HH:MM:SS] [--dry-run] | array cal|d8|modes-default|modes-forms --report FILE.env [--array LIST] [--mem TIER] [--final] [--supersede] [--dry-run] | ref --report FILE.env [--array LIST] [--mem TIER] [--final] [--supersede] [--dry-run]"
mode="${1:?${usage}}"; shift
[[ "${mode}" == pilot || "${mode}" == array || "${mode}" == ref ]] || { echo "refused: the mode is pilot, array or ref (${usage})" >&2; exit 1; }
which=""
if [[ "${mode}" != ref ]]; then which="${1:?${usage}}"; shift; fi
tdir=results/run2/tables
# table, pilot list, manifest; `modes` 1 for the modes tables (floors one tier up); `pfloor` the highest floor of the table's rates
case "${mode}:${which}" in
  pilot:cal-S) table=${tdir}/tasks_d5_cal.tsv; plist=${tdir}/d5_pilot_cal_S.txt; manifest=${tdir}/d5_tables_manifest_cal.tsv; modes=0; pfloor=32G ;;
  pilot:cal-T) table=${tdir}/tasks_d5_cal.tsv; plist=${tdir}/d5_pilot_cal_T.txt; manifest=${tdir}/d5_tables_manifest_cal.tsv; modes=0; pfloor=32G ;;
  pilot:only)  table=${tdir}/tasks_d5_pilot_only.tsv; plist=${tdir}/d5_pilot_only.txt; manifest=${tdir}/d5_tables_manifest_cal.tsv; modes=0; pfloor=16G ;;
  pilot:modes) table=${tdir}/tasks_d5_modes_default.tsv; plist=${tdir}/d5_pilot_modes.txt; manifest=${tdir}/d5_tables_manifest_modes.tsv; modes=1; pfloor=64G ;;
  pilot:d8)    table=${tdir}/tasks_d5_d8.tsv; plist=${tdir}/d5_pilot_d8.txt; manifest=${tdir}/d5_tables_manifest_d8.tsv; modes=0; pfloor=32G ;;
  pilot:modes-forms) table=${tdir}/tasks_d5_modes_forms.tsv; plist=${tdir}/d5_pilot_modes_forms.txt; manifest=${tdir}/d5_tables_manifest_d8.tsv; modes=1; pfloor=64G ;;
  pilot:ref)   table=${tdir}/tasks_d5_d8_ref.tsv; plist=${tdir}/d5_pilot_ref.txt; manifest=${tdir}/d5_tables_manifest_d8.tsv; modes=0; pfloor=16G ;;
  array:cal) table=${tdir}/tasks_d5_cal.tsv; manifest=${tdir}/d5_tables_manifest_cal.tsv; modes=0 ;;
  array:d8) table=${tdir}/tasks_d5_d8.tsv; manifest=${tdir}/d5_tables_manifest_d8.tsv; modes=0 ;;
  array:modes-default) table=${tdir}/tasks_d5_modes_default.tsv; manifest=${tdir}/d5_tables_manifest_modes.tsv; modes=1 ;;
  array:modes-forms) table=${tdir}/tasks_d5_modes_forms.tsv; manifest=${tdir}/d5_tables_manifest_d8.tsv; modes=1 ;;
  ref:) table=${tdir}/tasks_d5_d8_ref.tsv; manifest=${tdir}/d5_tables_manifest_d8.tsv; modes=0 ;;
  *) echo "refused: ${mode} ${which} is not a table of this wrapper (${usage})" >&2; exit 1 ;;
esac
stage2=0; [[ "${mode}" == ref || ( "${mode}" == pilot && "${which}" == ref ) ]] && stage2=1
extra=(); mem=""; report=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --mem) mem="${2:?}"; shift 2 ;;
    --dry-run) extra+=("$1"); shift ;;
    --final|--supersede) [[ "${mode}" != pilot ]] || { echo "refused: $1 not in mode pilot" >&2; exit 1; }; extra+=("$1"); shift ;;
    --time) [[ "${mode}" == pilot ]] || { echo "refused: --time only in mode pilot (a report sets the time)" >&2; exit 1; }; extra+=("$1" "${2:?}"); shift 2 ;;
    --report) [[ "${mode}" != pilot ]] || { echo "refused: --report not in mode pilot" >&2; exit 1; }; report="${2:?}"; shift 2 ;;
    --array) [[ "${mode}" != pilot ]] || { echo "refused: the pilot's tasks come from its pilot list" >&2; exit 1; }; extra+=("$1" "${2:?}"); shift 2 ;;
    *) echo "refused: $1 is not an option of this wrapper (plug-in, library, table and manifest are fixed; ${usage})" >&2; exit 1 ;;
  esac
done
source "${here}/d5_floor.sh"                                   # the memory floors of note 8.5 (fix round 1, F1)
cd "${KN_DIR}"
if [[ "${stage2}" == 1 ]]; then plugins=R/kn_d2_plugins.R; lib="${KN_DIR}/lib_d2_oracle"; else plugins=R/kn_d5_plugins.R; lib="${KN_DIR}/lib_d5_l2"; fi
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/d5_submissions
slog="log/d5_submissions/${stamp}__${mode}${which:+_${which}}.txt"
echo "# d5_submit_Ver2 ${stamp}: mode ${mode} ${which}; plug-in ${plugins}; library ${lib}" > "${slog}"
# ---- Ver2 (A2 of log/D5_TAB_A.md): the D8 tables only under the ledger tie, made by R/kn_d5_make_tables_Ver2.R ----
if [[ "$(basename "${manifest}")" == d5_tables_manifest_d8.tsv ]]; then
  kn_load_hpc; kn_verify_sif                                   # the container for kn_rscript (hpc/run2_submit.sh does the same)
  st_t=0; tie_out="$(kn_rscript R/kn_d5t_tie_check.R "${tdir}" 2>&1)" || st_t=$?
  { echo "## R/kn_d5t_tie_check.R ${tdir}"; echo "${tie_out}"; echo "exit ${st_t}"; } >> "${slog}"
  if [[ ${st_t} -ne 0 ]] || ! grep -qx "TIE CHECK PASS" <<< "${tie_out}"; then
    echo "refused: the D8 tables are not tied to the ledger (R/kn_d5t_tie_check.R exit ${st_t}); see ${slog}" >&2; echo "${tie_out}" >&2; exit 1
  fi
fi
# ---- the L2 identity gate first (L2 rows); the D8 references are checked by stage 2's plug-in against log/gate_d2_identity.txt ----
if [[ "${stage2}" == 0 ]]; then
  st_g=0; gate_out="$(bash hpc/d5_gate_check.sh "${lib}" 2>&1)" || st_g=$?
  { echo "## hpc/d5_gate_check.sh ${lib}"; echo "${gate_out}"; echo "exit ${st_g}"; } >> "${slog}"
  if [[ ${st_g} -ne 0 ]]; then echo "refused: the L2 identity gate does not pass (exit ${st_g}); see ${slog}" >&2; echo "${gate_out}" >&2; exit 1; fi
fi
# ---- the table and the pilot list against the manifest ----
[[ -f "${table}" && -f "${manifest}" ]] || { echo "refused: ${table} or ${manifest} is missing (Rscript R/kn_d5_make_tables.R)" >&2; exit 1; }
mf_sha() { awk -F'\t' -v b="$(basename "$1")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1; }
for f in "${table}" $([[ "${mode}" == pilot ]] && echo "${plist}"); do
  [[ -f "${f}" ]] || { echo "refused: ${f} is missing" >&2; exit 1; }
  s="$(sha256sum "${f}" | awk '{print $1}')"; m="$(mf_sha "${f}")"
  [[ -n "${m}" && "${m}" == "${s}" ]] || { echo "refused: ${f} is not the manifest's output (sha256 ${s}, manifest ${m:-none})" >&2; exit 1; }
  echo "# ${f} sha256 ${s} = manifest ${manifest}" >> "${slog}"
done
cmd=(fit "${table}")
if [[ "${mode}" == pilot ]]; then
  pmem="${mem:-128G}"
  [[ "$(d5_tier_idx "${pmem}")" -ge "$(d5_tier_idx "${pfloor}")" ]] || { echo "refused: --mem ${pmem} is below the floor ${pfloor} of note 8.5 for the rates of this pilot (F1)" >&2; exit 1; }
  echo "# memory ${pmem}; the highest floor of note 8.5 among the table's rates is ${pfloor}" >> "${slog}"
  cmd+=(--pilot --method karst --array "$(cat "${plist}")" --mem "${pmem}")
else
  [[ -n "${report}" && -f "${report}" ]] || { echo "refused: mode ${mode} needs --report FILE.env" >&2; exit 1; }
  fl=0; fl_out="$(d5_floor_report "${report}" "${modes}" "log/d5_submissions/${stamp}__report_floor.env")" || fl=$?
  [[ ${fl} -eq 0 ]] || exit 1
  report="$(sed -n 1p <<< "${fl_out}")"
  { echo "# memory floor (note 8.5, F1): $(sed -n 2p <<< "${fl_out}")"; echo "# report submitted: ${report}"; cat "${report}"; } >> "${slog}"
  cmd+=(--report "${report}"); [[ -z "${mem}" ]] || cmd+=(--mem "${mem}")
fi
cmd+=(--plugins "${plugins}" --lib "${lib}" --manifest "${manifest}" ${extra[@]+"${extra[@]}"})
# rule 9 of PLAN_Ver6 section 5 (an exclusion by exact path with its reason, log/D6.md): the path check of
# scripts/kn_static_check.sh reads line 3 of the copied engine (unchanged, sha256 6630b2e4...), a comment that points to the
# multi-mode study's own plan one folder up, as a path relative to the study folder, which names a sealed root. It is a
# comment, not a read.
if [[ "${stage2}" == 0 ]]; then cmd+=(--exclude-path R/copied/multimode/mm_engine.R); fi
echo "## bash hpc/run2_submit.sh ${cmd[*]}" >> "${slog}"
st=0; out="$(bash hpc/run2_submit.sh "${cmd[@]}" 2>&1)" || st=$?
{ echo "${out}"; echo "## run2_submit.sh exit ${st}"; } >> "${slog}"
echo "${out}"; echo "d5_submit: run2_submit.sh exit ${st}; log ${slog}"
exit "${st}"
