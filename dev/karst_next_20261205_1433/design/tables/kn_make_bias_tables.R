# kn_make_bias_tables.R -- the table of the biased-sampling arm (package S, step S6, part 2; start/BIAS_ARM.md revision 2, sections 2, 6.1, 6.2).
#
#   Rscript design/tables/kn_make_bias_tables.R                    (cwd: the study folder) production: design/tables/datasets_bias.tsv and manifest_bias.tsv
#   Rscript design/tables/kn_make_bias_tables.R dry_v4             the dry-run table design/tables/dry_v4/datasets_bias.tsv, built from that folder's tables (no manifest)
#   Rscript design/tables/kn_make_bias_tables.R [dry_v4] --out DIR  write into DIR instead (DIR must be named in KN_EXTRA_ALLOWED: strict guard); for the rebuild check T5
#
# Reads datasets.tsv, populations.tsv and observation_designs.tsv of the folder. It adds a file and edits none: the existing tables and manifest.tsv are only read.
# One row per biased data set: the fair rows of the designs T2-i1-d2 and T2-i2-d2, times the four levels s0p5, s1, s2, miss; 8 rows per population.
#   bias_task = 50000 + 8 * (population_task - 1) + 4 * (a - 1) + l     (a = 1, 2 the design; l = 1..4 the level)
# Same input, same bytes: no time, no random number. manifest_bias.tsv: the sha256 of the inputs, of the code files of the arm and of the table.
Sys.setenv(KN_STUDY = normalizePath("."))
source(file.path(normalizePath("."), "R", "kn_boot_guard.R"))
study <- normalizePath(".")
source(file.path(study, "R", "kn_tables_lib.R")); source(file.path(study, "R", "kn_tables_v4.R")); source(file.path(study, "R", "kn_bias_lib.R"))
args <- commandArgs(trailingOnly = TRUE)
out_dir_arg <- NULL
if ("--out" %in% args) { i <- match("--out", args); out_dir_arg <- args[i + 1L]; args <- args[-c(i, i + 1L)] }
dry <- length(args) == 1L && args[1L] == "dry_v4"
stopifnot(length(args) == 0L || dry)
tab <- if (dry) file.path(study, "design", "tables", "dry_v4") else file.path(study, "design", "tables")
out_dir <- if (is.null(out_dir_arg)) tab else out_dir_arg
rd <- function(f, ...) utils::read.delim(file.path(tab, f), stringsAsFactors = FALSE, ...)
ds <- rd("datasets.tsv", colClasses = c(train_days = "character", target_days = "character")); pops <- rd("populations.tsv")
fair <- ds[ds$design_id %in% KB$designs, ]
fair <- fair[order(fair$population_task, match(fair$design_id, KB$designs)), ]
stopifnot(nrow(fair) == 2L * nrow(pops), identical(unique(fair$population_task), pops$task), !anyDuplicated(fair$dataset_id))
L <- KB$levels
b <- fair[rep(seq_len(nrow(fair)), each = nrow(L)), ]
b$bias_level <- rep(L$level, nrow(fair)); b$bias_kind <- rep(L$kind, nrow(fair)); b$sigma <- rep(L$sigma, nrow(fair))
a <- match(b$design_id, KB$designs); l <- match(b$bias_level, L$level)
b$bias_task <- 50000L + 8L * (b$population_task - 1L) + 4L * (a - 1L) + l
b$bias_dataset_id <- paste0(b$dataset_id, "__bias-", b$bias_level)
b$biased_days <- b$t0
b$fair_dataset_id <- b$dataset_id; b$fair_dataset_task <- b$dataset_task
keep <- c("population_id", "population_task", "design_id", "generator", "condition_id", "set", "split", "base_seed", "rate_id", "t0", "n_tp", "interval_days", "depth", "depth_max",
          "cutoff_day", "train_days", "target_days")
bt <- b[, c("bias_task", "bias_dataset_id", "bias_level", "bias_kind", "sigma", "biased_days", "fair_dataset_id", "fair_dataset_task", keep)]
rownames(bt) <- NULL
stopifnot(identical(bt$bias_task, seq(50001L, by = 1L, length.out = nrow(bt))), !anyDuplicated(bt$bias_dataset_id), !any(bt$bias_dataset_id %in% ds$dataset_id),
          all(bt$biased_days == as.integer(sub(";.*", "", bt$train_days))))
kt_write_tsv(bt, file.path(out_dir, "datasets_bias.tsv"))
cat(sprintf("%s: %d rows (%d populations x 2 designs x %d levels), bias_task %d to %d\n", if (dry) "dry_v4/datasets_bias.tsv" else "datasets_bias.tsv", nrow(bt), nrow(pops), nrow(L), min(bt$bias_task), max(bt$bias_task)))

if (!dry) {
  rel <- function(p) sub(paste0("^", study, "/"), "", p)
  inputs <- file.path(study, c("design/tables/datasets.tsv", "design/tables/populations.tsv", "design/tables/observation_designs.tsv", "design/tables/manifest.tsv", "design/tables/dry_v4/bias_timing_dry.tsv", "design/tables/kn_make_bias_tables.R"))
  code <- file.path(study, c("R/kn_bias_lib.R", "R/kn_dataset_bias_task.R", "R/kn_code_hash_bias.R", "R/kn_resources_bias.R", "R/kn_resources_bias_postmaint.R", "R/kn_missing_bias.R", "R/kn_replay_bias.R", "R/kn_bias_pair_check.R", "R/kn_c14_bias.R", "R/kn_bias_build_report.R",
                             "design/seed_check/kn_seed_check_bias.R",
                             "hpc/sync_bias_to_hpc.sh", "hpc/submit_bias.sh", "hpc/submit_bias_postmaint.sh", "hpc/array_task_bias.sh", "hpc/resources_bias.sh", "hpc/missing_rows_bias.sh", "hpc/replay_gate_bias.sh", "hpc/pair_check_bias.sh", "hpc/c14_bias.sh", "hpc/build_report_bias.sh", "hpc/queue_check_bias_remote.sh", "hpc/lock_sealed_bias.sh"))
  stopifnot(all(file.exists(inputs)), all(file.exists(code)))
  outs <- file.path(out_dir, "datasets_bias.tsv")
  kt_write_tsv(data.frame(role = c(rep("input", length(inputs)), rep("code", length(code)), "output"), file = rel(c(inputs, code, file.path(tab, "datasets_bias.tsv"))),
                          sha256 = kt_sha256(c(inputs, code, outs)), stringsAsFactors = FALSE), file.path(out_dir, "manifest_bias.tsv"))
  cat("manifest_bias.tsv written\n")
}
