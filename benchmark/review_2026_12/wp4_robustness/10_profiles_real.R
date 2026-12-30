# WP4a: data characteristics of the real data sets (lib/profile.R), at the
# full depth and at matched depths of 200 and 1,000 cells per time point.
#
#   Rscript wp4_robustness/10_profiles_real.R
#
# Inputs (read only):
#   Salehi   rc freeze data/paper/processed/salehi/alfak_inputs/*.Rds (277
#            trajectories; every passage of each)
#   cohorts  rc freeze data/pancan/processed/ALFA_K/<cancer>/ALFA-K_inputs/*.Rds
#            (GBM, ovarian, HNSC, melanoma; two time points each)
#   Curtis   data/real/curtis/<culture>__{own09,clone}.tsv (WP3b counts)
# Output: tables/wp4/profiles_real.tsv (one row per data set x input x depth;
# Salehi trajectories overlap, so `subline` is given for counting independent
# units).
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "lib", "profile.R"))
rc <- Sys.getenv("RC_HOME", file.path(home, "..", "rc_1.1.4"))
inputs <- list()
sal <- list.files(file.path(rc, "data", "paper", "processed", "salehi", "alfak_inputs"), pattern = "\\.Rds$", full.names = TRUE)
for (f in sal) inputs[[length(inputs) + 1L]] <- list(dataset = "Salehi", input = sub("\\.Rds$", "", basename(f)),
                                                     counts = as.matrix(readRDS(f)$x))
for (cancer in c("GBM", "Ovarian", "HNSC", "Melanoma")) {
  for (f in list.files(file.path(rc, "data", "pancan", "processed", "ALFA_K", cancer, "ALFA-K_inputs"), pattern = "\\.Rds$", full.names = TRUE)) {
    inputs[[length(inputs) + 1L]] <- list(dataset = cancer, input = sub("\\.Rds$", "", basename(f)),
                                          counts = as.matrix(readRDS(f)$x))
  }
}
for (f in list.files(file.path(home, "data", "real", "curtis"), pattern = "__(own09|clone)\\.tsv$", full.names = TRUE)) {
  x <- utils::read.delim(f, check.names = FALSE, stringsAsFactors = FALSE)
  m <- as.matrix(x[, -1L, drop = FALSE]); rownames(m) <- x[[1L]]
  inputs[[length(inputs) + 1L]] <- list(dataset = paste0("Curtis_", sub(".*__", "", sub("\\.tsv$", "", basename(f)))),
                                        input = sub("__.*", "", basename(f)), counts = m)
}
rows <- list()
for (i in seq_along(inputs)) {
  x <- inputs[[i]]
  for (d in list(NULL, 200L, 1000L)) {
    p <- tryCatch(rv_profile(x$counts, depth = d, seed = i), error = function(e) NULL)
    if (is.null(p)) next
    rows[[length(rows) + 1L]] <- cbind(data.frame(dataset = x$dataset, input = x$input,
                                                  subline = if (x$dataset == "Salehi") sub("_X.*", "", x$input) else x$input,
                                                  depth_label = if (is.null(d)) "full" else as.character(d)), p)
  }
}
res <- do.call(rbind, rows)
dir.create(file.path(home, "tables", "wp4"), recursive = TRUE, showWarnings = FALSE)
utils::write.table(res, file.path(home, "tables", "wp4", "profiles_real.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(stats::aggregate(cbind(n_karyotypes, top1_last, singleton_kary_last, tv_first_last, new_cells_last, domain_last) ~ dataset,
                       data = res[res$depth_label == "full", ], FUN = stats::median))
