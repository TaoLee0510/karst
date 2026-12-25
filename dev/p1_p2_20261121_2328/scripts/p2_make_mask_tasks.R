# P2 development: the mask task table, from the full fits of the core datasets.
#   Rscript scripts/p2_make_mask_tasks.R FIT_TASK_FILE OUT_TASK_FILE
# One row per (core dataset with a fit, block). Also writes
# RUN_RESULTS/p2/dev/mask_blocks.tsv: the karyotypes masked with each block
# (the major and the seen karyotypes given to it at distance 1).
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
source(file.path(run_code, "scripts", "p2_lib.R"))
args <- commandArgs(TRUE)
ft <- utils::read.delim(args[[1]], stringsAsFactors = FALSE)
ft <- ft[ft$role == "core", ]
rows <- list(); groups <- list()
for (i in seq_len(nrow(ft))) {
  f <- file.path(run_results, "p2", ft$split[i], "fits", paste0(ft$dataset_id[i], ".rds"))
  if (!file.exists(f)) next
  fit <- readRDS(f)
  inp <- readRDS(file.path(run_code, ft$input_file[i]))
  counts <- inp$counts; rownames(counts) <- canon(rownames(counts))
  seen <- rownames(counts)[rowSums(counts) > 0]
  blocks <- p2_blocks(fit, seen)
  for (j in seq_along(blocks)) {
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = ft$dataset_id[i], split = ft$split[i],
                                            input_file = ft$input_file[i], block = j, major = blocks[[j]]$major,
                                            n_masked = length(blocks[[j]]$masked), stringsAsFactors = FALSE)
    groups[[length(groups) + 1L]] <- data.frame(dataset_id = ft$dataset_id[i], block = j, major = blocks[[j]]$major,
                                                karyotype = blocks[[j]]$masked, stringsAsFactors = FALSE)
  }
}
tasks <- do.call(rbind, rows)
utils::write.table(tasks[, c("dataset_id", "split", "input_file", "block", "major")], args[[2]], sep = "\t",
                   quote = FALSE, row.names = FALSE)
utils::write.table(do.call(rbind, groups), file.path(run_results, "p2", "dev", "mask_blocks.tsv"), sep = "\t",
                   quote = FALSE, row.names = FALSE)
cat("mask tasks:", nrow(tasks), " datasets:", length(unique(tasks$dataset_id)), "\n")
print(summary(tasks$n_masked))
