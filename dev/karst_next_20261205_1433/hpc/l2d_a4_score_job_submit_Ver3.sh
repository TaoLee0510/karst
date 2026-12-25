#!/usr/bin/env bash
# L2D-A4s fix2: Ver3 of hpc/l2d_a4_score_job_submit_Ver2.sh (unchanged on disk): MODE score only, with the gate of the scorer (hpc/l2d_a4_score_gate_Ver3.sh, code list v3) and the third version of the job. The units table
# (make-units-tasks) stays with the second version. Changed lines are marked `L2D-A4s fix2`.
# L2D-A4s fix1: Ver2 of hpc/l2d_a4_score_job_submit.sh (unchanged on disk): the second versions; ARGS takes --fit-rows-file, --plan-ruling, --units-code-hash and no longer --without-stagec. Changed lines are marked `L2D-A4s fix1`.
# hpc/l2d_a4_score_job_submit_Ver3.sh -- submit the single jobs of the unit and score side of amendment 4 (line L2d): the units table and the scorer (step 1.2 part b, L2D_A4_1.2b).
# A marked copy of hpc/l2d_s6_fc_job_submit_Ver5.sh (sha256 e0a401b4bcc529e2ff92f361841f48bafb993bd67b0f9aef5d9ebb524ec415cf), changed for amendment 4: two modes, qos xlarge through hpc/qos_xlarge_v2/sbatch,
# at most 4 hours, the protocol file of a score lists every code file, the code list, the units tables and every input file.
#   (MODE make-units-tasks: hpc/l2d_a4_score_job_submit_Ver2.sh)   # L2D-A4s fix2
#   l2d_a4_score_job_submit_Ver3.sh score --fc-label l2d_a4own_<date> --score-label S [--mem 32G] [--time HH:MM:SS] --estimate TEXT [--dry-run] -- ARGS
# ARGS: --units ROOT,TAG,TABLE (repeatable) [--truth-cells F] [--rows-file F ...] [--fit-rows-file F ...] [--stagec-table F] [--plan-ruling F] [--units-code-hash HASH ...] [--dagger F] [--open-checks F]; every path relative to the study folder.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"; source "${here}/l2d_a4_score_gate_Ver3.sh"   # L2D-A4s fix2
usage="usage: l2d_a4_score_job_submit_Ver3.sh score --fc-label l2d_a4own_<date> [--score-label S] [--mem TIER] [--time HH:MM:SS] --estimate TEXT [--dry-run] [-- ARGS]"
mode="${1:?${usage}}"; shift
label=""; slabel=""; mem=""; tl="04:00:00"; dry=0; estimate=""; args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --fc-label) label="${2:?}"; shift 2 ;; --score-label) slabel="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --) shift; args=("$@"); break ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
case "${mode}" in score) ;; make-units-tasks) echo "refused: MODE make-units-tasks belongs to hpc/l2d_a4_score_job_submit_Ver2.sh (the unit step stays with code list v2)" >&2; exit 1 ;; *) echo "refused: MODE ${mode} (${usage})" >&2; exit 1 ;; esac   # L2D-A4s fix2
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
[[ -n "${mem}" ]] || { [[ "${mode}" == score ]] && mem=32G || mem=8G; }
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
l2d_a4s_time_ok "${tl}" || exit 1
l2d_a4s_label_ok "${label}" || { echo "refused: --fc-label must be l2d_a4own_<date>" >&2; exit 1; }
root="results_hpc/l2d/${label}"
inputs=()
if [[ "${mode}" == score ]]; then
  [[ "${slabel}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: MODE score needs --score-label S (letters, digits, _ . -; not beginning with a dot)" >&2; exit 1; }
  [[ ${#args[@]} -gt 0 ]] || { echo "refused: MODE score needs ARGS after --" >&2; exit 1; }
  joined="${args[*]}"
  [[ "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
  n_units=0
  for (( i = 0; i < ${#args[@]}; i++ )); do
    k="${args[$i]}"
    case "${k}" in
      --units|--truth-cells|--rows-file|--fit-rows-file|--stagec-table|--plan-ruling|--units-code-hash|--dagger|--open-checks) ;;   # L2D-A4s fix1
      *) echo "refused: ${k} is not for ARGS (the folders, the protocol and the test options are fixed by this script)" >&2; exit 1 ;;
    esac
    v="${args[$((i + 1))]:-}"; [[ -n "${v}" && "${v}" != --* ]] || { echo "refused: ${k} needs a value" >&2; exit 1; }
    [[ "${v}" != /* && "${v}" != *..* && "${v}" != *",/"* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${v})" >&2; exit 1; }
    if [[ "${k}" == --units ]]; then
      IFS=, read -r u_root u_tag u_table u_more <<< "${v}"
      [[ -n "${u_table}" && -z "${u_more}" && "${u_tag}" =~ ^u[0-9]+$ ]] || { echo "refused: --units takes ROOT,TAG,TABLE (${v})" >&2; exit 1; }
      inputs+=("${u_table}" "${u_root}/protocol_sha256_a4u_${u_tag}.txt"); n_units=$((n_units + 1))
    elif [[ "${k}" == --units-code-hash ]]; then                                   # L2D-A4s fix1: a value, not a file
      [[ "${v}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: --units-code-hash takes a sha256 (${v})" >&2; exit 1; }
    else
      inputs+=("${v}")
    fi
    i=$((i + 1))
  done
  (( n_units > 0 )) || { echo "refused: ARGS names no --units" >&2; exit 1; }
else
  [[ ${#args[@]} -eq 0 && -z "${slabel}" ]] || { echo "refused: MODE make-units-tasks takes no ARGS and no score label" >&2; exit 1; }
  joined=""
fi
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
fc_out="${KN_DIR}/${root}"
l2d_a4s_gate "${KN_DIR}" "${label}" || exit 1
for f in ${inputs[@]+"${inputs[@]}"}; do [[ -f "${f}" ]] || { echo "refused: the input file is missing: ${f}" >&2; exit 1; }; done
if [[ "${mode}" == make-units-tasks ]]; then
  [[ -f "${root}/tables/tasks_l2d_a4o_fc_manifest.tsv" ]] || { echo "refused: the forecast task tables of the label are missing" >&2; exit 1; }
  [[ ! -e "${root}/tables/tasks_l2d_a4o_units.tsv" && ! -e "${root}/tables/tasks_l2d_a4o_units_manifest.tsv" ]] || { echo "refused: the units table exists (never overwritten)" >&2; exit 1; }
  outdir=""
else
  outdir="${root}/a4_score/${slabel}"
  [[ ! -e "${outdir}/checks.txt" && -z "$(ls "${outdir}" 2>/dev/null)" ]] || { echo "refused: ${outdir} holds files already (never overwritten)" >&2; exit 1; }
  [[ ! -e "${fc_out}/protocol_sha256_a4s_${slabel}.txt" ]] || { echo "refused: the protocol file of score label ${slabel} exists; take a new score label" >&2; exit 1; }
fi
st1=0; out1="$(bash scripts/kn_static_check.sh "${l2d_a4s_score_files[@]}" hpc/l2d_a4_score_job_submit_Ver3.sh hpc/l2d_a4_score_job_Ver3.sh hpc/l2d_a4_score_gate_Ver3.sh hpc/l2d_a4_score_gate_Ver2.sh 2>&1)" || st1=$?
[[ ${st1} -eq 0 ]] || { echo "${out1}" >&2; echo "refused: the static check failed" >&2; exit 1; }
if [[ "${mode}" == score ]]; then code_hash="$(l2d_a4s_code_hash "${KN_DIR}" "${l2d_a4s_score_files[@]}")"; else code_hash="$(l2d_a4s_code_hash "${KN_DIR}" "${l2d_a4s_units_files[@]}")"; fi
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_a4"
case "${mode}" in score) cpu=10 ;; *) cpu=0.2 ;; esac
name="kn2_l2d_a4o_${mode//-/_}"
est_line="- ${stamp} ${name}: 1 job (MODE ${mode}${slabel:+, score label ${slabel}}), memory ${mem}, wall time limit ${tl}, one CPU, CPU hours about ${cpu} (amendment 7: score about 10, at most 20); ${estimate}"
echo "label ${label}; mode ${mode}; memory ${mem}; time ${tl}; code hash ${code_hash}; ARGS ${joined:-none}"
if [[ ${dry} == 1 ]]; then echo "dry run: nothing submitted, nothing written"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
sbatch_w="${KN_DIR}/hpc/qos_xlarge_v2/sbatch"
mkdir -p "${logd}/submissions" "${logd}/slurm" "${fc_out}"
prot=""; prot_sha=""
if [[ "${mode}" == score ]]; then
  prot="${root}/protocol_sha256_a4s_${slabel}.txt"
  mapfile -t listed < <(l2d_a4s_list_paths "${KN_DIR}")
  l2d_a4s_protocol_make "${KN_DIR}" "${KN_DIR}/${prot}" "${listed[@]}" "${l2d_a4s_code_list}" "${inputs[@]}" log/sif_verified.txt || exit 1
  prot_sha="$(l2d_a4s_sha1 "${prot}")"
fi
slog="${logd}/submissions/${stamp}__${mode}.txt"
{ echo "# l2d_a4_score_job_submit ${stamp}: MODE ${mode}, label ${label}, score label ${slabel:-none}, ARGS ${joined:-none}, memory ${mem}, time ${tl}"
  echo "# protocol ${prot:-none} ${prot_sha}; code hash ${code_hash}"; } > "${slog}"
echo "${est_line}" >> log/L2D_hpc_estimates.md
export KN_L2D_A4_MODE="${mode}" KN_L2D_A4_ARGS="${joined}" KN_L2D_LABEL="${label}" KN_L2D_SLABEL="${slabel}" KN_L2D_A4_PROTOCOL="${prot}" KN_L2D_A4_PROTOCOL_SHA="${prot_sha}" KN_CODE_HASH="${code_hash}" KN_SUPERSEDE=""
job=$("${sbatch_w}" --parsable --qos=xlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_a4_score_job_Ver3.sh")
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id" >&2; exit 1; }
now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime %s\tlabel %s\n' "${job}" "${now_s}" "${mode}" "${slabel:-none}" "${mem}" "${tl}" "${label}" | tee -a "${logd}/score_jobs.tsv" >> "${slog}"
if ! monitor=$(l2d_a4s_monitor "${sbatch_w}" "${add_hours}" "${job}") || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a "${logd}/score_jobs.tsv" >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  ${sbatch_w} --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a "${logd}/score_jobs.tsv" >> "${slog}"
cat "${slog}"
