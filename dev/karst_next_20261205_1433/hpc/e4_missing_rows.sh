#!/usr/bin/env bash
# Failed-row lists, tier reruns and the 5% stop rule of one E4 task table (step E4; fix round 1, F3). Run on the HPC login node.
#   bash hpc/e4_missing_rows.sh TABLE [--tasks LIST] [--label NAME]
#     TABLE  an E4 score table (tasks_e4_score_*.tsv: one array task = one chunk; LIST and the rerun lists are chunk numbers) or
#            the attribution forecast table (tasks_e4_att_forecast.tsv: one task = one run)
# A copy of hpc/run2_missing_rows.sh (RUN-2; not edited) with two changes: the arrays of TABLE come from log/e4_jobs.tsv (lines
# "array" written by hpc/e4_submit.sh: job id, offset, order of submission) and the classification is R/kn_e4_missing.R (for a
# score table it classifies chunks, see its header). sacct gives JobID, State, ReqMem, ExitCode (SLURM_BITSTR_LEN=0 so that range
# records are whole). Rows that are RUNNING, PENDING, requeued or NODE_FAIL are left alone (Slurm requeues NODE_FAIL itself; a
# second writer on one file is never started). Then rerun the listed OOM chunks or rows at their next tier with
#   bash hpc/e4_submit.sh score|forecast TABLE --mem <next tier> --list <list> [--final at 1000G]
# A died score chunk (crash, timeout, a file not completed) is rerun at the tier it had (--mem of its array, logged in
# log/e4_jobs.tsv); an OOM chunk at the next tier; a defect chunk only after its run is fixed, with --supersede.
# The written summary (<KN_OUT>/run2/failed/<table stem>__<label>__summary.tsv) is what R/kn_e4_tables.R --missing-final cites.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh" || exit 1
table="${1:?TABLE}"; shift
kn_load_hpc; kn_verify_sif; cd "${KN_DIR}"
mkdir -p "${KN_OUT}/run2/usage"
state="${KN_OUT}/run2/usage/states_e4_$$.txt"; jobs="${KN_OUT}/run2/usage/jobs_e4_$$.txt"
awk -F'\t' -v t="${table}" '$3 == "array" && $4 == t { n++; print $1 "\t" $6 "\t" n }' log/e4_jobs.tsv > "${jobs}" 2>/dev/null || : > "${jobs}"
ids="$(cut -f1 "${jobs}" | paste -sd, -)"
if [[ -n "${ids}" ]]; then SLURM_BITSTR_LEN=0 sacct -j "${ids}" -P -n -X --format=JobID,State,ReqMem,ExitCode > "${state}"; else : > "${state}"; fi
st=0; kn_rscript R/kn_e4_missing.R "${table}" "${state}" "${jobs}" "$@" || st=$?
rm -f "${state}" "${jobs}"
exit "${st}"
