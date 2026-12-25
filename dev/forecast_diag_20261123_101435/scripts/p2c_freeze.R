# Step 10.5 (local): write the read-only freeze of the P2 confirmation before any new
# landscape is generated: frozen configuration, sample size and its power evidence,
# budget, fit-input whitelist, image, the SHA-256 of every script and generator file
# the confirmation runs, candidate / fallback formulas, scoring and bootstrap code,
# seeds and their collision check, smoke-test results.
#   Rscript scripts/p2c_freeze.R SIF_SHA256
# Output p2_confirm/freeze/freeze.json (then the folder and the scripts are made read-only)
suppressPackageStartupMessages(library(jsonlite))
sif_sha <- commandArgs(TRUE)[[1]]
sha <- function(f) unname(sub(" .*$", "", system2("shasum", c("-a", "256", f), stdout = TRUE)))
files <- c("inputs/p2c_config.json", "scripts/common.R", "scripts/p2c_common.R", "scripts/p2_lib.R", "scripts/p2_stat.R",
           "scripts/p2c_generate.R", "scripts/p2c_fit.R", "scripts/p2c_eval.R", "scripts/p2c_aggregate.R", "scripts/p2c_config.R",
           "scripts/p2c_smoke_check.R", "scripts/p2c_freeze.R", "tasks/p2c_generate.tsv", "hpc/env.sh", "hpc/submit.sh", "hpc/array_task.sh",
           "hpc/sb1.sh", "hpc/single.sh", "snapshot/benchmark/sparse_two_timepoint/config.R", "snapshot/benchmark/sparse_two_timepoint/landscape.R",
           "snapshot/benchmark/sparse_two_timepoint/generate.R", "snapshot/benchmark/sparse_two_timepoint/score.R",
           "snapshot/benchmark/sparse_two_timepoint/methods.R", "snapshot/benchmark/sparse_two_timepoint/abm.cpp",
           "snapshot/pkg/R/sparse-joint.R", "snapshot/pkg/DESCRIPTION")
cfg <- jsonlite::fromJSON("inputs/p2c_config.json")
pw <- utils::read.delim("p2_design/power_decision.tsv", stringsAsFactors = FALSE)
old_freeze <- jsonlite::fromJSON("../p1_p2_20261121_2328/p2/freeze/freeze.json")
smoke <- utils::read.delim("p2_confirm/smoke_check.tsv", stringsAsFactors = FALSE)
seeds <- utils::read.delim("p2_confirm/seed_check.tsv", stringsAsFactors = FALSE)
stopifnot(all(seeds$collisions[seeds$check != "oracle_vs_history"] == 0), all(smoke$pass))
fr <- list(frozen_at = format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"), config = cfg, n_per_lambda = cfg$landscapes_per_lambda,
  expected = list(landscapes = 5L * cfg$landscapes_per_lambda, core = 40L * cfg$landscapes_per_lambda, stress = 10L * cfg$landscapes_per_lambda),
  power_decision = pw, budget_cpu_hours = round(50 * cfg$landscapes_per_lambda * 21 / 1000, 1),
  fit_input_whitelist = c("id", "counts", "interval", "beta"), alias = "x + first 12 hex of md5(salt, dataset_id); salt and key only on the scorer side",
  candidate = old_freeze$candidate, alpha = old_freeze$alpha, D = old_freeze$D, fallback = old_freeze$fallback, truth = old_freeze$truth,
  H1 = cfg$H1, H2 = cfg$H2, gates = cfg$gates, bootstrap = cfg$bootstrap,
  verdict_function = "scripts/p2_stat.R p2_verdict() (the same function as the power study)",
  image = list(path = "/share/lab_crd/taoli/Docker/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif", sha256 = sif_sha),
  library = "RED lib/karst_fd built from snapshot/pkg (karst 1.1.4)", seeds = seeds, smoke = smoke,
  resubmission = "only technical failures (start failure, OOM, TIMEOUT), same id and seed; NODE_FAIL left to Slurm; no landscape replaced for results",
  sha256 = as.list(stats::setNames(vapply(files, sha, ""), files)))
dir.create("p2_confirm/freeze", recursive = TRUE, showWarnings = FALSE)
writeLines(jsonlite::toJSON(fr, auto_unbox = TRUE, pretty = TRUE, digits = NA), "p2_confirm/freeze/freeze.json")
Sys.chmod(c("p2_confirm/freeze/freeze.json", files[startsWith(files, "scripts/") | startsWith(files, "inputs/") | startsWith(files, "tasks/")]), "0444")
cat("frozen:", fr$frozen_at, " n =", fr$n_per_lambda, "\n")
