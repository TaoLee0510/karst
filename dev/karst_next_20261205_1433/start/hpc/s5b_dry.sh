#!/usr/bin/env bash
# S5b step 2: end-to-end check of the S4 runner on the dry rows (one small job, one core). New file of S5b-R. Submit from the study folder on the HPC:
#   sbatch --qos=xxlarge --time=02:00:00 --mem=16G --cpus-per-task=1 --job-name=s5b_dry --exclude="${KN_EXCLUDE}" start/hpc/s5b_dry.sh
# The dry material (the study's own dry populations and fair data sets, T0 = 30, lit4, calibration split) is in ${KN_DIR}/results_s5b_dry/. Nothing here reads a production result.
# Every step is run even if an earlier one fails; the exit code of each is written to ${DRY}/steps.tsv and the job exits non-zero if any failed.
source /etc/profile >/dev/null 2>&1 || true
set -uo pipefail
cd "${SLURM_SUBMIT_DIR}"
source hpc/env.sh || exit 1
kn_load_hpc; kn_verify_sif || exit 1
DRY="${KN_DIR}/results_s5b_dry"; export KN_OUT="${DRY}"          # kn_rscript hands KN_OUT to R: the dry root is the only results root of this job
T=design/tables/dry_v4/datasets.tsv; TB=design/tables/dry_v4/datasets_bias.tsv
S="--split calibration"; O="${DRY}/start"; mkdir -p "${O}"
: > "${DRY}/steps.tsv"
step() { local name="$1"; shift; local t0=$SECONDS; echo "=== ${name} ($(date '+%H:%M:%S'))"; "$@"; local st=$?; printf '%s\t%d\t%d\n' "${name}" "${st}" "$((SECONDS - t0))" >> "${DRY}/steps.tsv"; echo "=== ${name} exit ${st}, $((SECONDS - t0)) s"; }
# run_dry.R reads the dry material at log/C5b_V4_work/out/dry_v4final (its fixed path in the study folder): hard links to the copy of this job
mkdir -p log/C5b_V4_work/out/dry_v4final && cp -alf "${DRY}/dry_v4_populations" "${DRY}/dry_v4_datasets" log/C5b_V4_work/out/dry_v4final/ 2>/dev/null || true
step drec     kn_rscript start/kn_drec.R --datasets ${T} --pop-root ${DRY}/dry_v4_populations --out ${O}/drec.tsv ${S}
step method   kn_rscript start/kn_start_s5.R method --datasets ${T} --data-root ${DRY}/dry_v4_datasets --drec ${O}/drec.tsv --out ${O}/method ${S}
step truth    kn_rscript start/kn_start_s5.R truth  --datasets ${T} --data-root ${DRY}/dry_v4_datasets --pop-root ${DRY}/dry_v4_populations --method-dir ${O}/method --out ${O}/truth ${S}
# the biased dry data sets: the production bias task on the dry table (population stem dry_v4_populations; output dry_v4_datasets_bias/<split>/<generator>/)
for b in $(seq 50001 50016); do step "bias_task_${b}" kn_rscript R/kn_dataset_bias_task.R ${TB} ${b}; done
step method_bias kn_rscript start/kn_start_s5.R method --datasets ${TB} --data-root ${DRY}/dry_v4_datasets_bias --drec ${O}/drec.tsv --out ${O}/method_bias ${S}
step truth_bias  kn_rscript start/kn_start_s5.R truth  --datasets ${TB} --data-root ${DRY}/dry_v4_datasets_bias --pop-root ${DRY}/dry_v4_populations --method-dir ${O}/method_bias --out ${O}/truth_bias ${S}
step score    kn_rscript start/kn_start_s5.R score --datasets ${T} --method-dir ${O}/method --truth-dir ${O}/truth --drec ${O}/drec.tsv --out ${O}/score ${S} \
                 --bias-table ${TB} --bias-method-dir ${O}/method_bias --bias-truth-dir ${O}/truth_bias
step score2   kn_rscript start/kn_start_s5.R score --datasets ${T} --method-dir ${O}/method --truth-dir ${O}/truth --drec ${O}/drec.tsv --out ${O}/score_again ${S} \
                 --bias-table ${TB} --bias-method-dir ${O}/method_bias --bias-truth-dir ${O}/truth_bias
step run_dry  kn_rscript start/tests/run_dry.R --out ${O}/run_dry --bias-root ${DRY}
awk -F'\t' '$2 != 0 {bad++} END {exit bad > 0}' "${DRY}/steps.tsv"
