# P2 confirmation: after generation, the dataset manifest and the fit and
# evaluation task tables. Fit tasks point at fit_inputs (counts, interval,
# beta, id); evaluation tasks at the generator's dataset files (with truth).
#   Rscript scripts/p2_confirm_manifest.R OUT_TASK_DIR
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
out <- commandArgs(TRUE)[[1]]
gen <- file.path(run_results, "p2", "confirm", "gen")
st <- lapply(list.files(file.path(gen, "status"), full.names = TRUE), readRDS)
man <- do.call(rbind, lapply(st, function(s) s$datasets))
man <- man[order(man$landscape_id, man$scenario_number), ]
man$fit_input <- file.path(gen, "fit_inputs", paste0(man$dataset_id, ".rds"))
man$dataset_file <- file.path(gen, "datasets", paste0(man$dataset_id, ".rds"))
man$nodes_file <- file.path(gen, "nodes", paste0(man$dataset_id, ".rds"))
stopifnot(all(file.exists(man$fit_input)), all(file.exists(man$dataset_file)), all(file.exists(man$nodes_file)))
man$fit_input_md5 <- unname(tools::md5sum(man$fit_input))
utils::write.table(man, file.path(run_results, "p2", "confirm", "dataset_manifest.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(data.frame(dataset_id = man$dataset_id, split = "confirm", input_file = man$fit_input),
                   file.path(out, "p2_fit_confirm.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(data.frame(dataset_id = man$dataset_id, split = "confirm", input_file = man$dataset_file, role = man$role,
                              landscape_id = man$landscape_id, wavelength_class = man$wavelength_class,
                              nodes_file = man$nodes_file, truth_file = ""),
                   file.path(out, "p2_eval_confirm.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("datasets:", nrow(man), "\n"); print(table(man$wavelength_class, man$role))
