# W0.5 step 3: one fit. Rscript scripts/w05_fit.R <dataset_id> <karst|alfak>
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
args <- commandArgs(TRUE); id <- args[[1]]; which <- args[[2]]
lib <- file.path(study, if (which == "karst") "lib_base" else "lib_alfak")
.libPaths(c(lib, .libPaths()))
bench <- file.path(study, "..", "..", "benchmark", "benchmark_rc", "Code")
source(file.path(bench, "common", "repro.R"))
sd <- file.path(bench, "rc", "own", "benchmark", "sparse_two_timepoint")
for (f in c("landscape.R", "config.R", "score.R", "methods.R")) source(file.path(sd, f))
config <- stt_config()
mname <- if (which == "karst") "karst_sparse_joint_balance" else "alfak_minobs20"
dataset <- readRDS(file.path(study, "results/pilot/datasets", paste0(id, ".rds")))
nodes <- dataset$nodes
work_dir <- file.path(tempdir(), paste0(id, "__", mname)); dir.create(work_dir, recursive = TRUE)
rc_task_init(paste("drv_fit", id, mname, sep = "|"))
cat("lib:", find.package(if (which == "karst") "karst" else "alfakR"), "\n")
result <- stt_run_method(config$methods[[mname]], dataset, nodes, work_dir)
result$dataset_id <- id; result$method <- mname
saveRDS(result, file.path(study, "results/pilot/fits", sprintf("%s__%s.rds", id, mname)))
cat(id, mname, result$status, round(result$seconds, 1), "s;", result$detail, "\n")
