#!/usr/bin/env bash
set -euo pipefail
umask 077

round=${1:?}
freeze=${2:?}
run_dir=${3:?}
runtime=${round}/Data/software/runtime_efadf216
reference=${round}/Data/reference/rebuild_grf_l001
root=${run_dir}/core_${SLURM_JOB_ID:?}
test ! -e "${root}"
test ! -e "${reference}"
mkdir -p "${root}/Code/legacy/round" "${root}/Code/legacy/frozen" "${root}/compat/data/sim" \
  "${root}/compat/env" "${root}/Data/reference" "${root}/Results" "${reference}/design/landscapes"

# Stage selected unmodified producers and dependency files. The design creator
# is deliberately absent. The shard retains the selected IDs and seeds verbatim.
(cd "${round}" && cp --parents \
  sim/{sim_api.R,20_trajectory.R,30_datasets.R} sim/abm_alfak/extensions.patch sim/abm_karst/abm.cpp \
  sim/landscape/{landscape.R,landscape.h,landscape_eval.cpp} \
  lib/{methods,fit_task,forecast_sim_task,sim_wasserstein,score_task,scoring,retrospective_sim,profile}.R \
  wp2_realdata/wp2_lib.R wp6_uncertainty/{20_contrast_task,contrasts}.R "${root}/Code/legacy/round/")
(cd "${freeze}" && cp --parents Code/own/benchmark/sparse_two_timepoint/{landscape,score}.R \
  Code/paper/R/{config,fit,salehi,coverage,metrics_salehi,wasserstein,metrics_abm}.R "${root}/Code/legacy/frozen/")
(cd "${round}/Code" && cp --parents config/isolated_rebuild.R \
  steps/00_provenance/fingerprint_rebuild.R steps/12_report/render_rebuild_panel.R "${root}/Code/")
for component in lib sim wp2_realdata wp6_uncertainty; do
  ln -s "../Code/legacy/round/${component}" "${root}/compat/${component}"
done
ln -s ../../../Data/reference/design "${root}/compat/data/sim/design"
ln -s /pinned/source "${root}/compat/env/src"

design=${round}/data/sim/design
cp "${design}/record_days.txt" "${reference}/design/"
cp "${design}/landscapes/G-w0p8__L001.rds" "${reference}/design/landscapes/"
awk -F '\t' 'NR == 1 {if ($2 != "landscape_id" || $4 != "rate_condition" || $11 != "trajectory_id") exit 2}
  NR == 1 || ($2 == "G-w0p8__L001" && $4 == "r1")' \
  "${design}/trajectories.tsv" > "${reference}/design/trajectories.tsv"
awk -F '\t' 'NR == 1 {if ($7 != "dataset_id" || $9 != "dataset_seed" || $10 != "split") exit 2}
  NR == 1 || ($3 == "G-w0p8__L001" && $10 == "explore" &&
  (($5 == "U1" && $6 == "D-s0060-N2") || ($2 == "abm_alfak" && $5 == "U0" && $6 == "P-w2_ends")))' \
  "${design}/datasets.tsv" > "${reference}/design/datasets.tsv"
if [[ $(wc -l < "${reference}/design/trajectories.tsv") -ne 3 || $(wc -l < "${reference}/design/datasets.tsv") -ne 4 ]]; then
  printf 'The frozen input shard must contain two trajectories and three exploratory datasets.\n' >&2
  exit 1
fi
cp "${design}/designs.tsv" "${reference}/design/"
(cd "${root}/Code" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) > "${root}/code_sha256.txt"

run_container() {
  local flavour=${1:?}
  shift
  env -u APPTAINER_BIND -u APPTAINER_BINDPATH -u SINGULARITY_BIND -u SINGULARITY_BINDPATH \
    apptainer exec --cleanenv --containall --no-mount cwd,hostfs,bind-paths --pwd / \
      --bind "${runtime}:/pinned:ro" --bind "${root}:/rebuild" --bind "${root}/Code:/rebuild/Code:ro" \
      --env "HISTORICAL_ROUND=${round}" --env "HISTORICAL_FREEZE=${freeze}" \
      --env "ALFAK=${flavour}" --env OMP_NUM_THREADS=1 --env OPENBLAS_NUM_THREADS=1 \
      "$@"
}

# Produce compact expectations before the rebuild, in a distinct container
# invocation. Only the approved historical synthetic inputs are read here.
run_container dev --bind "${reference}:/rebuild/Data/reference" \
  --bind "${round}/data/sim:/historical_sim:ro" --bind "${round}/scores/sim/forecasts:/historical_forecasts:ro" \
  "${runtime}/runtime.sif" /bin/bash -c '
    set -eo pipefail
    source /usr/local/lib/pancankfls-runtime-env.sh
    r=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
    fp=/rebuild/Code/steps/00_provenance/fingerprint_rebuild.R
    tests=/rebuild/Data/reference
    tail -n +2 "${tests}/design/trajectories.tsv" | while read -r line; do
      sim=$(printf "%s\n" "$line" | cut -f1)
      id=$(printf "%s\n" "$line" | cut -f11)
      "${r}" --vanilla "${fp}" truth "/historical_sim/${sim}/truth/${id}.rds" > "${tests}/${id}.sha256"
    done
    tail -n +2 "${tests}/design/datasets.tsv" | while read -r line; do
      sim=$(printf "%s\n" "$line" | cut -f2)
      set=$(printf "%s\n" "$line" | cut -f5)
      id=$(printf "%s\n" "$line" | cut -f7)
      "${r}" --vanilla "${fp}" observation "/historical_sim/${sim}/datasets/${set}/${id}.rds" > "${tests}/${id}.sha256"
    done
    "${r}" --vanilla -e '\''
      x <- readRDS("/historical_forecasts/U1/abm_alfak__U1__G-w0p8__L001__r1__D-s0060-N2.rds")$scores
      cols <- c("target", "days", "method", "actual_cells", "log_score", "log_gain", "w1", "angle", "overlap")
      x <- as.data.frame(x)
      saveRDS(list(scores = x[x$method == "no_change", cols]), "/rebuild/Data/reference/persistence.rds")
    '\''
  '
(cd "${reference}" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) \
  > "${round}/Data/manifests/rebuild_grf_l001.sha256"
test -z "$(ls -A "${root}/Results")"

run_container dev --bind "${reference}:/rebuild/Data/reference:ro" \
  "${runtime}/runtime.sif" /bin/bash -c '
    set -eo pipefail
    test ! -e "$HISTORICAL_ROUND"
    test ! -e "$HISTORICAL_FREEZE"
    test ! -e /historical_sim
    test ! -e /historical_forecasts
    source /usr/local/lib/pancankfls-runtime-env.sh
    export ROUND_HOME=/rebuild/compat RC_HOME=/rebuild/Code/legacy/frozen
    export RVSIM_LIB=/pinned/lib/rvsim
    r=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
    fp=/rebuild/Code/steps/00_provenance/fingerprint_rebuild.R
    tests=/rebuild/Data/reference
    out=/rebuild/Results
    export R_LIBS_USER=/pinned/lib/karst_50e5889:/pinned/lib/extra_r:${R_LIBS_USER:-}
    fit_home=${out}/05_fits
    roster=${fit_home}/roster.tsv
    mkdir -p "${fit_home}" "${out}/09_simulation_robustness" "${out}/12_report"
    printf "dataset_id\tmethod\tbeta\tset\tminobs\tout_root\n" > "$roster"

    for sim in abm_alfak abm_karst; do
      id=${sim}__G-w0p8__L001__r1
      "${r}" --vanilla "${ROUND_HOME}/sim/20_trajectory.R" "${id}" "${out}/03_population_simulation"
      "${r}" --vanilla "${fp}" truth "${out}/03_population_simulation/${sim}/truth/${id}.rds" | diff - "${tests}/${id}.sha256"
      "${r}" --vanilla "${ROUND_HOME}/sim/30_datasets.R" "${id}" "${out}/04_observation" "${out}/03_population_simulation"
    done
    tail -n +2 "${tests}/design/datasets.tsv" | while read -r line; do
      sim=$(printf "%s\n" "$line" | cut -f2)
      set=$(printf "%s\n" "$line" | cut -f5)
      id=$(printf "%s\n" "$line" | cut -f7)
      "${r}" --vanilla "${fp}" observation "${out}/04_observation/${sim}/datasets/${set}/${id}.rds" | diff - "${tests}/${id}.sha256"
    done

    id=abm_alfak__U1__G-w0p8__L001__r1__D-s0060-N2
    input=${out}/04_observation/abm_alfak/datasets/U1/${id}.rds
    for method in karst alfak_dev alfak_main; do
      if [[ $method == alfak_main ]]; then
        ALFAK=main R_LIBS_USER=/pinned/lib/alfak_main_4ad82b0:"$R_LIBS_USER" \
          "${r}" --vanilla "${ROUND_HOME}/lib/fit_task.R" "$input" "$method" 5e-5 10 "$fit_home"
      else
        "${r}" --vanilla "${ROUND_HOME}/lib/fit_task.R" "$input" "$method" 5e-5 10 "$fit_home"
      fi
      record=${fit_home}/U1/${method}__b5e-05/${id}/run.Rds
      "${r}" --vanilla -e '\''stopifnot(identical(readRDS(commandArgs(TRUE)[[1L]])$status, "ok"))'\'' "$record"
      printf "%s\t%s\t5e-5\tU1\t10\t%s\n" "$id" "$method" "$fit_home" >> "$roster"
    done

    "${r}" --vanilla "${ROUND_HOME}/lib/forecast_sim_task.R" "$input" "$roster" "${out}/06_forecasts"
    "${r}" --vanilla "${ROUND_HOME}/lib/score_task.R" "$input" "$roster" "${out}/07_benchmark"
    "${r}" --vanilla -e '\''
      a <- commandArgs(TRUE)
      source(file.path(Sys.getenv("ROUND_HOME"), "lib", "profile.R"))
      x <- readRDS(a[[1L]])
      p <- rv_profile(x$counts, depth = 200L, seed = x$seed)
      stopifnot(nrow(p) == 1L)
      write.table(p, a[[2L]], sep = "\t", row.names = FALSE, quote = FALSE)
    '\'' "$input" "${out}/09_simulation_robustness/profile.tsv"

    u0=abm_alfak__U0__G-w0p8__L001__r1__P-w2_ends
    contrast_input=${out}/04_observation/abm_alfak/datasets/U0/${u0}.rds
    "${r}" --vanilla "${ROUND_HOME}/lib/fit_task.R" "$contrast_input" karst 5e-5 10 "$fit_home"
    printf "%s\tkarst\t5e-5\tU0\t10\t%s\n" "$u0" "$fit_home" >> "$roster"
    "${r}" --vanilla "${ROUND_HOME}/wp6_uncertainty/20_contrast_task.R" "$contrast_input" "$roster" "${out}/11_contrast_uncertainty"
    "${r}" --vanilla -e '\''stopifnot(all(readRDS(commandArgs(TRUE)[[1L]])$fits$draw_export_exists))'\'' \
      "${out}/11_contrast_uncertainty/U0/${u0}.rds"

    "${r}" --vanilla /rebuild/Code/steps/12_report/render_rebuild_panel.R \
      "${out}/06_forecasts/U1/${id}.rds" "${tests}/persistence.rds" "${out}/12_report"
    printf "PASS: both exact trajectory and all three observation digests, three fits and regenerated panel.\n"
  '
