#!/usr/bin/env bash
# L2D-M1 fix3: this file is hpc/l2d_m1_gates_job_Ver2.sh with one change, the gates script it runs (R/kn_l2d_m1_gates_Ver2.R -> R/kn_l2d_m1_gates_Ver3.R, two lines marked below); Ver2 is unchanged.
# The gates of stage M1 of line L2d, as sbatch jobs (step M1.7; design/D2d_RATE_M1_r2.md section 6: all nine gates run on RED on the study's builds; a failure is a stop).
#   Submit with hpc/l2d_m1_job_submit_Ver2.sh (it appends the estimate line first), or by hand after writing the estimate line:
#   (cd KN_DIR; sbatch --qos=xxlarge --time=12:00:00 --mem=64G --cpus-per-task=1 --job-name=kn2_l2d_m1_gates_<group> \
#        --export=ALL,KN_GATE_GROUP=<group>,KN_GATE_TABLE=<a stage-2 development table, relative to KN_DIR>[,KN_M1_TABLES=<folder of the round's M1 tables>][,KN_GATE_BLOCKS=1] hpc/l2d_m1_gates_job_Ver2.sh)
# Run from KN_DIR through a login shell (ssh <host> 'bash -lc "cd <study folder> && sbatch ..."'). One job per group; every step is one R process (kn_rscript) with the library the gate needs:
#   maps      the gate maps and the gate data set (stored KARST maps, arm both, variant default, design T2-i2-d3, base seeds 165201 ...), then gate 9
#   rate      gate 2, gate 1 (base lib_l2d_rate_base, patched lib_l2d_rate, judge), gate 3 (fit, reload, unpatched, judge)
#   engine    gate 7 (the wrapper in lib_l2d_engine; kn_e2_engine in the image's own alfakR; judge) and gate 8a (one division against the closed form, 1,000,000 divisions per setting)
#   sim       gate 4 (generator law) and gate 5 (population task, old path); needs the stored populations of stage 2
#   truth     gate 6 (the three new truth objects of base seed 165201); needs the M1 tables and the truth objects of the timing unit (KN_M1_TABLES, KN_L2D_LABEL of the timing round)
#   judge8b   gate 8b verdict from the blocks in KN_GATE_BLOCKS, an explicit list: 1 for the first test, 2 alone for the rerun with new seeds, 1,2 or 1,2,3,4 pooled for the sensitivity steps (the
#             200-replicate tasks are an array: hpc/l2d_m1_submit_Ver2.sh gate8b ...); the verdict writes which rule was applied
#   summary   the nine verdict files and their hashes (log/l2d_m1_gates_summary.tsv); stops unless every gate passed
# Inputs: KN_GATE_TABLE is read only through kn_split_guard_start; data sets and stored fits come from the stage-2 results (KN_OUT/datasets, KN_OUT/run2; set KN_RUN2_DATASETS / KN_RUN2_OUT
# if they live elsewhere). Work files: results_hpc/l2d/l2d_m1g_gates/gates. Verdicts: log/l2d_m1_gate<N>.txt. The estimate line is written BEFORE sbatch by hpc/l2d_m1_job_submit_Ver2.sh (audit finding 7); the lines this job writes are records of the start and the end.
#SBATCH --job-name=kn2_l2d_m1_gates
#SBATCH --output=logs/l2d_m1_gates_%j.out
#SBATCH --error=logs/l2d_m1_gates_%j.err
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/l2d_m1_common.sh"
kn_m1_init
group="${KN_GATE_GROUP:?KN_GATE_GROUP must be maps, rate, engine, sim, truth, judge8b or summary}"
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
work="${KN_DIR}/results_hpc/l2d/l2d_m1g_gates/gates"; mkdir -p "${work}" "${KN_DIR}/log"
case "${group}" in
  maps)    est="gate maps and gate 9: a few minutes (reads three stored fits and data sets)"; cpu=0.2 ;;
  rate)    est="gates 2, 1, 3: four fits of 6 to 600 s and four as_alfak exports (500 bootstrap replicates each), about 1 hour"; cpu=1 ;;
  engine)  est="gate 7 (two sessions x 3 maps x 5 replicates x 125 CPU-s = 1.1 CPU-h) and gate 8a (nine settings x 1e6 divisions, about 1 minute)"; cpu=1.5 ;;
  sim)     est="gate 4 (two simulators x two rules, one step of 1e6 cells: minutes) and gate 5 (two populations, the old path, 180 to 210 days: the stored populations' own cost, about 1 to 4 CPU-h)"; cpu=4 ;;
  truth)   est="gate 6: three truth objects read, a few minutes"; cpu=0.1 ;;
  judge8b) est="gate 8b judge: 2,000 bootstrap pairs over 189 comparisons, minutes"; cpu=0.2 ;;
  summary) est="the summary of the nine verdict files: seconds"; cpu=0.01 ;;
  *) echo "refused: group ${group}" >&2; exit 1 ;;
esac
kn_m1_estimate "RECORD at start (the estimate was written before sbatch by hpc/l2d_m1_job_submit_Ver2.sh) kn2_l2d_m1_gates_${group} (job ${SLURM_JOB_ID:-none}): 1 task, memory ${SLURM_MEM_PER_NODE:-64G} (as submitted), wall time limit 12:00:00, CPU hours at most ${cpu}; ${est}"
tab="${KN_GATE_TABLE:-}"
needs_table() { [[ -n "${tab}" ]] || { echo "refused: KN_GATE_TABLE is required for group ${group}" >&2; exit 1; }; [[ -f "${tab}" ]] || { echo "refused: the gate table ${tab} is missing" >&2; exit 1; }; }
LIB_RATE="${KN_DIR}/lib_l2d_rate"; LIB_BASE="${KN_DIR}/lib_l2d_rate_base"; LIB_ENG="${KN_DIR}/lib_l2d_engine"
for d in "${LIB_RATE}/karst" "${LIB_BASE}/karst" "${LIB_ENG}/alfakR"; do [[ "${group}" =~ ^(maps|truth|judge8b|summary)$ || -d "${d}" ]] || { echo "refused: ${d} is not built (hpc/l2d_m1_build_Ver2.sh)" >&2; exit 1; }; done
# gates <libs> <command> [options]: one R process; libs is the R_LIBS of the session ("" = the image's own libraries)
gates() { local libs="$1"; shift; echo "== gates ${*} (R_LIBS=${libs:-image})"; APPTAINERENV_R_LIBS="${libs}" kn_rscript R/kn_l2d_m1_gates_Ver3.R "$@" --work "${work}"; }   # L2D-M1 fix3: script name Ver2 -> Ver3
SECONDS=0
case "${group}" in
  maps)
    needs_table; gates "" maps --table "${tab}"; gates "" g9 --table "${tab}" ;;
  rate)
    needs_table
    gates "${LIB_RATE}" g2 --table "${tab}"
    gates "${LIB_BASE}" g1-compute --table "${tab}" --side base; gates "${LIB_RATE}" g1-compute --table "${tab}" --side patched; gates "" g1-judge --table "${tab}"
    gates "${LIB_RATE}" g3-fit --table "${tab}"; gates "${LIB_RATE}" g3-reload --table "${tab}"; gates "${LIB_BASE}" g3-unpatched --table "${tab}"; gates "" g3-judge --table "${tab}" ;;
  engine)
    needs_table
    gates "${LIB_ENG}" g7-engine --table "${tab}"; gates "" g7-image --table "${tab}"; gates "" g7-judge --table "${tab}"
    gates "${LIB_ENG}:${LIB_BASE}" g8a --table "${tab}" ;;
  sim)
    gates "${LIB_BASE}" g4 --table "${KN_DIR}/design/tables/populations.tsv"
    gates "${LIB_BASE}" g5 --table "${KN_DIR}/design/tables/populations.tsv" ;;
  truth)
    : "${KN_M1_TABLES:?KN_M1_TABLES is required for gate 6}" "${KN_L2D_LABEL:?KN_L2D_LABEL of the timing round is required for gate 6}"
    export APPTAINERENV_KN_L2D_M1_TRUTH="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}/truths" APPTAINERENV_KN_L2D_M1_POPULATIONS="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}/populations"
    gates "${LIB_BASE}" g6 --table "${KN_M1_TABLES}/l2d_m1_datasets.tsv" ;;
  judge8b)
    needs_table; gates "${LIB_ENG}" g8b-judge --table "${tab}" --blocks "${KN_GATE_BLOCKS:?KN_GATE_BLOCKS is an explicit list such as 1 or 2 or 1,2,3,4}" ;;
  summary)
    kn_rscript R/kn_l2d_m1_gates_Ver3.R summary ;;   # L2D-M1 fix3: script name Ver2 -> Ver3
esac
kn_m1_actual "kn2_l2d_m1_gates_${group} (job ${SLURM_JOB_ID:-none}): done in ${SECONDS} s wall clock inside the job, CPU hours about $(awk -v s="${SECONDS}" 'BEGIN { printf "%.2f", s / 3600 }') (one core); Slurm's own figures: bash hpc/l2d_m1_sacct.sh ${SLURM_JOB_ID:-none}"
