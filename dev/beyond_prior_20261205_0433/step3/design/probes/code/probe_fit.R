# W3.1 probe (EXPLORATORY, Mac, scratch library; not a result of the study): one fit of one TB-D data set.
#
#   Rscript step3/design/probes/code/probe_fit.R <dataset_id> <label> '<R list of fit arguments>' '<R list: the probe, or NULL>'
#
# The fit goes through the study's runner bp_karst_fit() (read only), with the scratch library
# step3/design/probes/lib (source: step3/design/probes/src/karst_probe = build/src_bp + the probe edits).
# The probe list is set as options(karst.probe = ...), which the scratch source stores in the fit's settings.
# Saves step3/design/probes/out/fits/<label>/<dataset_id>.rds (the runner's result with the whole fit) and
# appends one line to step3/design/probes/out/probe_runs.tsv.
a <- commandArgs(TRUE)
id <- a[[1L]]; label <- a[[2L]]
fit_args <- eval(parse(text = a[[3L]])); probe <- eval(parse(text = a[[4L]]))
study <- normalizePath(".")
stopifnot(file.exists(file.path(study, "PLAN_Ver4.md")))
probes <- file.path(study, "step3", "design", "probes")
Sys.setenv(BP_STUDY = study, BP_LIB = file.path(probes, "lib"))
source(file.path(study, "R", "bp_common.R")); source(file.path(study, "R", "bp_task.R"))
bp_task_threads()
lib <- bp_task_set_library(study)
bench <- bp_task_load(study)
stopifnot(startsWith(find.package("karst"), normalizePath(file.path(probes, "lib"))))
options(karst.probe = probe)
dataset <- readRDS(file.path(bp_drv_dir(study), "results/step1/datasets", paste0(id, ".rds")))
key <- paste("w31probe", id, label, sep = "|")
task <- data.frame(task_id = key, dataset_id = id, config = label, variant = "probe", oracle = NA_character_, oracle_sha256 = "",
                   args_hex = bp_args_pack(fit_args), task_key = key, stringsAsFactors = FALSE)
started <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")
result <- bp_karst_fit(dataset, task, keep_fit = TRUE)
result$probe <- list(label = label, dataset_id = id, fit_args = fit_args, probe = probe, started = started,
                     so_md5 = unname(tools::md5sum(file.path(lib, "karst", "libs", "karst.so"))))
out <- file.path(probes, "out", "fits", label, paste0(id, ".rds"))
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
saveRDS(result, out)
line <- data.frame(started = started, dataset_id = id, label = label, status = result$status, seconds = round(result$seconds, 1),
                   convergence = if (is.null(result$extract)) NA else result$extract$convergence,
                   history = if (is.null(result$extract)) NA else result$extract$history, detail = result$detail, stringsAsFactors = FALSE)
runs <- file.path(probes, "out", "probe_runs.tsv")
utils::write.table(line, runs, sep = "\t", quote = FALSE, row.names = FALSE, col.names = !file.exists(runs), append = file.exists(runs))
cat(id, label, result$status, round(result$seconds, 1), "s;", result$detail, "\n")
