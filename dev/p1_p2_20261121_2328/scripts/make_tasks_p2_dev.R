# P2 development: dataset manifest and task tables (fits and evaluation).
#   Rscript scripts/make_tasks_p2_dev.R     (run in the run folder)
# scoreboard == TRUE, patient == 1 of inputs/devbench/dataset_index_dev.csv:
# 12 landscapes (lambda 0.4, 0.8, 1.2, 1.6, three each), 8 core + 6 stress each.
idx <- utils::read.csv("inputs/devbench/dataset_index_dev.csv", stringsAsFactors = FALSE)
s <- idx[idx$scoreboard & idx$patient == 1, ]
stopifnot(nrow(s) == 168L, sum(s$role == "core") == 96L, sum(s$role == "stress") == 72L,
          length(unique(s$landscape_id)) == 12L)
s <- s[order(s$landscape_id, s$role, s$scenario), ]
s$input_file <- file.path("inputs", "devbench", "datasets", paste0(s$dataset_id, ".rds"))
s$nodes_file <- file.path("inputs", "devbench", "nodes", paste0(s$dataset_id, ".rds"))
stopifnot(all(file.exists(s$input_file)), all(file.exists(s$nodes_file)))
s$input_md5 <- unname(tools::md5sum(s$input_file))
dir.create("p2/dev", recursive = TRUE, showWarnings = FALSE)
utils::write.table(s[, c("dataset_id", "landscape_id", "wavelength_class", "scenario", "role", "depth_t0", "depth_t1",
                         "input_file", "nodes_file", "input_md5")],
                   "p2/dev/dataset_manifest.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
tasks <- data.frame(dataset_id = s$dataset_id, split = "dev", input_file = s$input_file, role = s$role,
                    landscape_id = s$landscape_id, wavelength_class = s$wavelength_class,
                    nodes_file = s$nodes_file, truth_file = "", stringsAsFactors = FALSE)
utils::write.table(tasks, "tasks/p2_dev.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
one <- tasks[tasks$dataset_id == "dev_L01_P01_typical_500_700_360d", ]
utils::write.table(one, "tasks/p2_dev_single.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("p2 dev tasks:", nrow(tasks), "\n"); print(table(tasks$wavelength_class, tasks$role))
