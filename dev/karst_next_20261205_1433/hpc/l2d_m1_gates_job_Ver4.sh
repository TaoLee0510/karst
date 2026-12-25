#!/usr/bin/env bash
# L2D-M1 S3 (step M1.16, brief L2D_M1.S3): Ver4 of hpc/l2d_m1_gates_job_Ver3.sh (unchanged). Changes (marked `L2D-M1 S3`): the gates script it runs (R/kn_l2d_m1_gates_Ver4.R), the groups, the label check for l2d_m1c_*, the work folder of the new gates.
# Ver4 runs ONLY the core's new gates: g6b (gate 6b), compute8br1 (one task of gate 8b at r1, an array task), judge8br1 (its verdict) and coresummary (the core's summary). The pilot's groups (maps, rate, engine, sim, truth, judge8b, summary) are refused here:
# they stand as the pilot ran them (hpc/l2d_m1_gates_job_Ver3.sh), and `maps` would rewrite gate_inputs.rds in the pilot's work folder.
# The gates of the core, as sbatch jobs (design/D2d_RATE_M1_core_decisions.md items 9 and 10). Submit with hpc/l2d_m1_job_submit_Ver4.sh (it checks, appends the estimate line first, and submits the add-hours monitor), or by hand after writing the estimate line:
#   (cd KN_DIR; sbatch --qos=xxlarge --time=12:00:00 --mem=16G --cpus-per-task=1 --job-name=kn2_l2d_m1_gates_<group> --export=ALL,KN_GATE_GROUP=<group>,... hpc/l2d_m1_gates_job_Ver4.sh)
# Run from KN_DIR through a login shell. One job (or one array task) per group; every step is one R process (kn_rscript) with the library the gate needs:
#   g6b          gate 6b: needs KN_M1_TABLES (the core's tables folder, results_hpc/l2d/<label>/tables) and KN_L2D_LABEL (l2d_m1c_<date>); the core's first populations, data sets and truth objects must exist; optional KN_G6B_CELLS (a comma list of cells; default all seven)
#   compute8br1  one task of gate 8b at rate r1 (5e-5), an array task: KN_GATE_TABLE (a stage-2 development table, as for the pilot's gate 8b), task = (block - 1) * 9 + engine index * 3 + map (engines old, new, old12; 200 replicates), as hpc/l2d_m1_array_task_Ver2.sh does for the pilot's 8b
#   judge8br1    gate 8b at r1: verdict from the blocks in KN_GATE_BLOCKS (an explicit list, as for the pilot's judge8b); KN_GATE_TABLE
#   coresummary  the core's summary: the pilot's ten verdicts (KN_PILOT_VERDICTS, a folder; default results_hpc/l2d/l2d_m1_gates; optional KN_PILOT_SUMMARY, the pilot's summary file with the sha256 of each) plus 6b and 8b_r1 (log/); writes log/l2d_m1c_gates_summary.tsv
# Inputs: KN_GATE_TABLE is read only through kn_split_guard_start. The 8b work folder is the pilot's (results_hpc/l2d/l2d_m1g_gates/gates, whose gate_inputs.rds is read, never written); the r1 blocks go to its subfolder g8b_r1.
# Verdicts: log/l2d_m1_gate6b.txt, log/l2d_m1_gate8b_r1.txt, never the pilot's l2d_m1_gate6.txt or l2d_m1_gate8b.txt. The estimate line is written BEFORE sbatch by hpc/l2d_m1_job_submit_Ver4.sh; the lines this job writes are records of the start and the end.
#SBATCH --job-name=kn2_l2d_m1_gates
#SBATCH --output=logs/l2d_m1_gates_%j.out
#SBATCH --error=logs/l2d_m1_gates_%j.err
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/l2d_m1_common.sh"
kn_m1_init
group="${KN_GATE_GROUP:?KN_GATE_GROUP must be g6b, compute8br1, judge8br1 or coresummary}"   # L2D-M1 S3
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
work="${KN_DIR}/results_hpc/l2d/l2d_m1g_gates/gates"; mkdir -p "${KN_DIR}/log"   # L2D-M1 S3: no mkdir of the work folder (it exists; a missing one is a mistake)
case "${group}" in
  g6b)         est="gate 6b: up to 21 truth objects and populations read and checked, a few minutes"; cpu=0.2 ;;   # L2D-M1 S3
  compute8br1) est="gate 8b at r1, one task (200 replicates of one map and one engine); the pilot's nine tasks took 26.7 CPU-h at 0.00049, longest 7.5 h; about 13 CPU-h expected for the nine at 5e-5"; cpu=3 ;;   # L2D-M1 S3
  judge8br1)   est="gate 8b at r1 judge: 2,000 bootstrap pairs over 189 comparisons, minutes"; cpu=0.2 ;;   # L2D-M1 S3
  coresummary) est="the core summary of twelve verdict files: seconds"; cpu=0.01 ;;   # L2D-M1 S3
  *) echo "refused: group ${group}: this job runs g6b, compute8br1, judge8br1 and coresummary only; the pilot's groups stand and are not rerun (hpc/l2d_m1_gates_job_Ver3.sh)" >&2; exit 1 ;;   # L2D-M1 S3
esac
kn_m1_estimate "RECORD at start (the estimate was written before sbatch by hpc/l2d_m1_job_submit_Ver4.sh) kn2_l2d_m1_gates_${group} (job ${SLURM_JOB_ID:-none}${SLURM_ARRAY_TASK_ID:+, array task ${SLURM_ARRAY_TASK_ID}}): 1 task, memory ${SLURM_MEM_PER_NODE:-64G} (as submitted), wall time limit 12:00:00, CPU hours at most ${cpu}; ${est}"
tab="${KN_GATE_TABLE:-}"
needs_table() { [[ -n "${tab}" ]] || { echo "refused: KN_GATE_TABLE is required for group ${group}" >&2; exit 1; }; [[ -f "${tab}" ]] || { echo "refused: the gate table ${tab} is missing" >&2; exit 1; }; }
LIB_BASE="${KN_DIR}/lib_l2d_rate_base"; LIB_ENG="${KN_DIR}/lib_l2d_engine"
for d in "${LIB_BASE}/karst" "${LIB_ENG}/alfakR"; do [[ "${group}" =~ ^(judge8br1|coresummary)$ || -d "${d}" ]] || { echo "refused: ${d} is not built (hpc/l2d_m1_build_Ver3.sh)" >&2; exit 1; }; done   # L2D-M1 S3
[[ -d "${work}" ]] || { echo "refused: the pilot's gate work folder ${work} is missing" >&2; exit 1; }   # L2D-M1 S3
# gates <libs> <command> [options]: one R process; libs is the R_LIBS of the session ("" = the image's own libraries)
gates() { local libs="$1"; shift; echo "== gates ${*} (R_LIBS=${libs:-image})"; APPTAINERENV_R_LIBS="${libs}" kn_rscript R/kn_l2d_m1_gates_Ver4.R "$@" --work "${work}"; }   # L2D-M1 S3: script name Ver3 -> Ver4
SECONDS=0
case "${group}" in
  g6b)   # L2D-M1 S3
    : "${KN_M1_TABLES:?KN_M1_TABLES is required for gate 6b}" "${KN_L2D_LABEL:?KN_L2D_LABEL of the core round is required for gate 6b}"
    [[ "${KN_L2D_LABEL}" =~ ^l2d_m1c_[A-Za-z0-9_.-]+$ ]] || { echo "refused: gate 6b runs on the core's label l2d_m1c_<date>, not ${KN_L2D_LABEL}" >&2; exit 1; }
    [[ -f "${KN_M1_TABLES}/l2d_m1_datasets.tsv" ]] || { echo "refused: ${KN_M1_TABLES}/l2d_m1_datasets.tsv is missing" >&2; exit 1; }
    export APPTAINERENV_KN_L2D_M1_TRUTH="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}/truths" APPTAINERENV_KN_L2D_M1_POPULATIONS="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}/populations"
    cells=(); [[ -z "${KN_G6B_CELLS:-}" ]] || cells=(--cells "${KN_G6B_CELLS}")
    gates "${LIB_BASE}" g6b --table "${KN_M1_TABLES}/l2d_m1_datasets.tsv" ${cells[@]+"${cells[@]}"} ;;
  compute8br1)   # L2D-M1 S3
    needs_table
    : "${SLURM_ARRAY_TASK_ID:?compute8br1 is an array task}"
    [[ "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ && "${KN_GATE_ARRAY_OFFSET:-0}" =~ ^[0-9]+$ ]] || { echo "refused: array index or offset is not a number" >&2; exit 1; }
    task=$(( SLURM_ARRAY_TASK_ID + ${KN_GATE_ARRAY_OFFSET:-0} ))
    engines=(old new old12); blk=$(( (task - 1) / 9 + 1 )); rem=$(( (task - 1) % 9 )); eng="${engines[$(( rem / 3 ))]}"; map=$(( rem % 3 + 1 ))
    gates "${LIB_ENG}" g8b-r1-compute --table "${tab}" --map "${map}" --engine "${eng}" --block "${blk}" ;;
  judge8br1)   # L2D-M1 S3
    needs_table; gates "${LIB_ENG}" g8b-r1-judge --table "${tab}" --blocks "${KN_GATE_BLOCKS:?KN_GATE_BLOCKS is an explicit list such as 1 or 2 or 1,2,3,4}" ;;
  coresummary)   # L2D-M1 S3
    pdir="${KN_PILOT_VERDICTS:-results_hpc/l2d/l2d_m1_gates}"; [[ -d "${pdir}" ]] || { echo "refused: the pilot's verdict folder ${pdir} is missing" >&2; exit 1; }
    psum=(); [[ -z "${KN_PILOT_SUMMARY:-}" ]] || psum=(--pilot-summary "${KN_PILOT_SUMMARY}")
    kn_rscript R/kn_l2d_m1_gates_Ver4.R core-summary --pilot-dir "${pdir}" ${psum[@]+"${psum[@]}"} ;;
esac
kn_m1_actual "kn2_l2d_m1_gates_${group} (job ${SLURM_JOB_ID:-none}${SLURM_ARRAY_TASK_ID:+, array task ${SLURM_ARRAY_TASK_ID}}): done in ${SECONDS} s wall clock inside the job, CPU hours about $(awk -v s="${SECONDS}" 'BEGIN { printf "%.2f", s / 3600 }') (one core); Slurm's own figures: bash hpc/l2d_m1_sacct.sh ${SLURM_JOB_ID:-none}"
