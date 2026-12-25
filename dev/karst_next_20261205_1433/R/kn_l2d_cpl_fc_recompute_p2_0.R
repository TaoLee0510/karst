# L2D_C.F11 part 2, library 0: read the 1,980 unit records (through the split guard's wrapped readers)
Sys.setenv(KN_STUDY = normalizePath("."))
source("R/kn_l2d_cpl_fc_recompute_0.R")
P2 <- new.env(); P2$D <- "results_local/l2d_cpl_fc_recompute/input2"; P2$OUT <- "results_local/l2d_cpl_fc_recompute/part2"
dir.create(P2$OUT, showWarnings = FALSE)
read_records <- function() {
  fs <- sort(list.files(file.path(P2$D, "units/lit2"), pattern = "\\.rds$", full.names = TRUE))
  stopifnot(length(fs) == 1980L)
  L <- lapply(fs, function(f) { stopifnot(kn_split_guard_active()); x <- readRDS(f); r <- x$records[[1]]
    stopifnot(length(x$records) == 1L)
    id <- r$id[1, ]
    mem <- r$members; for (n in c("dataset_id", "base_id", "group", "set_id", "level", "event", "generator", "design_id", "stage")) mem[[n]] <- id[[n]]
    list(id = id, members = mem, miss = r$miss, parts = r$parts, f0 = r$f0_left_out, mc = r$miss_counts, pair = r$pair, item_d = r$item_d, nsh = r$n_scored_horizons) })
  L
}
