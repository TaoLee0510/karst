#!/usr/bin/env bash
set -euo pipefail
umask 077

round=${1:?}
freeze=${2:?}
run_dir=${3:?}
runtime=${round}/Data/software/runtime_efadf216
root=${run_dir}/real_${SLURM_JOB_ID:?}
paper=${freeze}/data/paper
curtis=${round}/data/real/curtis
old_tables=${freeze}/results_rc/part1_paper/round_6ae2a24/tables
test ! -e "${root}"
mkdir -p "${root}/Code/legacy/round" "${root}/Code/legacy/frozen" "${root}/compat/data/real/curtis" \
  "${root}/compat/fits" "${root}/Results" "${root}/inputs/paper/processed/salehi/alfak_inputs" \
  "${root}/inputs/paper/raw/salehi" "${root}/Code/legacy/frozen/results_rc/part1_paper/round_6ae2a24/tables"
touch "${root}/inputs/paper/processed/salehi/lineages.Rds" "${root}/inputs/paper/raw/salehi/metadata.csv" \
  "${root}/Code/legacy/frozen/results_rc/part1_paper/round_6ae2a24/tables/salehi_inputs.Rds"
(cd "${round}" && cp --parents lib/methods.R wp2_realdata/{10_inputs,wp2_lib}.R \
  wp3_curtis/{31_pilot_fit,32_pilot_forecast,pilot_lib}.R "${root}/Code/legacy/round/")
(cd "${freeze}" && cp --parents Code/paper/R/{config,fit,salehi,coverage,metrics_salehi,wasserstein}.R \
  "${root}/Code/legacy/frozen/")
for component in lib wp2_realdata wp3_curtis; do
  ln -s "../Code/legacy/round/${component}" "${root}/compat/${component}"
done
ln -s ../../Results/08_real_validation/fits "${root}/compat/fits/curtis"
mounts=(
  --bind "${paper}/processed/salehi/alfak_inputs:/rebuild/inputs/paper/processed/salehi/alfak_inputs:ro"
  --bind "${paper}/processed/salehi/lineages.Rds:/rebuild/inputs/paper/processed/salehi/lineages.Rds:ro"
  --bind "${paper}/raw/salehi/metadata.csv:/rebuild/inputs/paper/raw/salehi/metadata.csv:ro"
  --bind "${old_tables}/salehi_inputs.Rds:/rebuild/Code/legacy/frozen/results_rc/part1_paper/round_6ae2a24/tables/salehi_inputs.Rds:ro"
)
for file in D2C2_R1__own09.tsv D2C2_R2__own09.tsv D2C2_R3__own09.tsv \
            D2C2_R1__passages.tsv D2C2_R2__passages.tsv D2C2_R3__passages.tsv; do
  test -f "${curtis}/${file}"
  touch "${root}/compat/data/real/curtis/${file}"
  mounts+=(--bind "${curtis}/${file}:/rebuild/compat/data/real/curtis/${file}:ro")
done
env -u APPTAINER_BIND -u APPTAINER_BINDPATH -u SINGULARITY_BIND -u SINGULARITY_BINDPATH \
  apptainer exec --cleanenv --containall --no-mount cwd,hostfs,bind-paths --pwd / \
    --bind "${runtime}:/pinned:ro" --bind "${root}:/rebuild" --bind "${root}/Code:/rebuild/Code:ro" \
    "${mounts[@]}" --env "HISTORICAL_ROUND=${round}" --env "HISTORICAL_FREEZE=${freeze}" \
    --env OMP_NUM_THREADS=1 --env OPENBLAS_NUM_THREADS=1 --env ALFAK=dev \
    "${runtime}/runtime.sif" /bin/bash -c '
      set -eo pipefail
      test ! -e "$HISTORICAL_ROUND"
      test ! -e "$HISTORICAL_FREEZE"
      source /usr/local/lib/pancankfls-runtime-env.sh
      export R_LIBS_USER=/pinned/lib/karst_50e5889:/pinned/lib/extra_r:${R_LIBS_USER:-}
      export ROUND_HOME=/rebuild/compat RC_HOME=/rebuild/Code/legacy/frozen RC_DATA=/rebuild/inputs
      export WP2_OUT=/rebuild/Results/01_real_data
      r=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
      "${r}" --vanilla "${ROUND_HOME}/wp2_realdata/10_inputs.R"
      pilot=/rebuild/Results/08_real_validation
      "${r}" --vanilla "${ROUND_HOME}/wp3_curtis/31_pilot_fit.R" D2C2_R1 own09 karst 10 "${pilot}/fits"
      "${r}" --vanilla "${ROUND_HOME}/wp3_curtis/32_pilot_forecast.R" D2C2_R1 own09 karst 10 "${pilot}/forecasts"
      "${r}" --vanilla -e '\''
        a <- readRDS("/rebuild/Results/08_real_validation/forecasts/D2C2_R1__own09__karst__m10.rds")$rows
        persistence <- a[a$arm == "no change", ]
        fitted <- a[a$arm == "fitted", ]
        stopifnot(nrow(fitted) == 2L, nrow(persistence) == 2L,
                  all(persistence$status == "ok"), all(is.finite(persistence$log_score)),
                  all(fitted$status == "ok"), all(is.finite(fitted$log_score)))
      '\''
      printf "PASS: frozen Salehi coverage and one Curtis source with two sister forecasts.\n"
    '
