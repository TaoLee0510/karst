#!/usr/bin/env bash
set -euo pipefail
umask 077

round=${1:?}
freeze=${2:?}
run_dir=${3:?}
runtime=${round}/Data/software/runtime_efadf216
reference=${round}/Data/reference/rebuild_grf_l001
core=${run_dir}/core_${REBUILD_CORE_JOB:?}
root=${run_dir}/sensitivity_${SLURM_JOB_ID:?}
test -s "${core}/Results/12_report/forecast_panel.tsv"
test ! -e "${root}"
mkdir -p "${root}/Results/02_landscape_truth" "${root}/Results/10_missegregation"
awk -F '\t' 'NR == 1 || ($7 == "G-w0p8__L001" && $4 == "explore")' \
  "${round}/data/sim/design/landscapes.tsv" > "${root}/landscape_input.tsv"
test "$(wc -l < "${root}/landscape_input.tsv")" -eq 2

env -u APPTAINER_BIND -u APPTAINER_BINDPATH -u SINGULARITY_BIND -u SINGULARITY_BINDPATH \
  apptainer exec --cleanenv --containall --no-mount cwd,hostfs,bind-paths --pwd / \
    --bind "${runtime}:/pinned:ro" --bind "${core}:/rebuild:ro" --bind "${root}:/sensitivity" \
    --bind "${reference}:/rebuild/Data/reference:ro" \
    --env "HISTORICAL_ROUND=${round}" --env "HISTORICAL_FREEZE=${freeze}" \
    --env OMP_NUM_THREADS=1 --env OPENBLAS_NUM_THREADS=1 --env ALFAK=dev \
    "${runtime}/runtime.sif" /bin/bash -c '
      set -eo pipefail
      test ! -e "$HISTORICAL_ROUND"
      test ! -e "$HISTORICAL_FREEZE"
      source /usr/local/lib/pancankfls-runtime-env.sh
      export R_LIBS_USER=/pinned/lib/karst_50e5889:/pinned/lib/extra_r:${R_LIBS_USER:-}
      export ROUND_HOME=/rebuild/compat RC_HOME=/rebuild/Code/legacy/frozen RVSIM_LIB=/pinned/lib/rvsim
      r=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
      "${r}" --vanilla -e '\''
        source(file.path(Sys.getenv("ROUND_HOME"), "sim", "sim_api.R"))
        d <- read.delim("/sensitivity/landscape_input.tsv", stringsAsFactors = FALSE)
        stopifnot(nrow(d) == 1L, d$family == "G", d$split == "explore")
        x <- rv_landscape_grf(d$landscape_seed, as.numeric(d$level))
        x$landscape_id <- d$landscape_id
        original <- file.path("/rebuild/Data/reference/design/landscapes", paste0(d$landscape_id, ".rds"))
        stopifnot(identical(x, readRDS(original)))
        saveRDS(x, "/sensitivity/Results/02_landscape_truth/G-w0p8__L001.rds")
      '\''
      echo "PASS: the original landscape was regenerated exactly from its frozen seed."

      out=/sensitivity/Results/10_missegregation
      id=abm_alfak__U1__G-w0p8__L001__r1__D-s0060-N2
      input=/rebuild/Results/04_observation/abm_alfak/datasets/U1/${id}.rds
      "${r}" --vanilla "${ROUND_HOME}/lib/fit_task.R" "$input" karst 2.5e-5 10 "${out}/fits"
      record=${out}/fits/U1/karst__b2.5e-05/${id}/run.Rds
      "${r}" --vanilla -e '\''
        z <- readRDS(commandArgs(TRUE)[[1L]])
        stopifnot(identical(z$status, "ok"), z$settings$pm == 2.5e-5)
      '\'' "$record"
      printf "dataset_id\tmethod\tbeta\tset\tminobs\tout_root\n%s\tkarst\t2.5e-5\tU1\t10\t%s\n" \
        "$id" "${out}/fits" > "$out/roster.tsv"
      "${r}" --vanilla "${ROUND_HOME}/lib/forecast_sim_task.R" "$input" "$out/roster.tsv" "$out/forecasts"
      "${r}" --vanilla -e '\''
        a <- commandArgs(TRUE)
        scores <- function(path) {
          x <- readRDS(path)$scores
          x <- x[x$target == "later" & x$method == "karst", ]
          stopifnot(nrow(x) > 0L, !anyDuplicated(x$days), all(is.finite(x$log_score)))
          x[order(x$days), ]
        }
        low <- scores(a[[1L]]); default <- scores(a[[2L]])
        stopifnot(identical(low$days, default$days), identical(low$actual_cells, default$actual_cells))
        tab <- data.frame(days = low$days, score_beta_5e_5 = default$log_score,
                          score_beta_2_5e_5 = low$log_score)
        write.table(tab, a[[3L]], sep = "\t", quote = FALSE, row.names = FALSE)
      '\'' "${out}/forecasts/U1/${id}.rds" "/rebuild/Results/06_forecasts/U1/${id}.rds" "${out}/fixed_rate_sensitivity.tsv"
      echo "PASS: fixed-rate sensitivity retained the same forecast targets and scored cell counts."
    '
