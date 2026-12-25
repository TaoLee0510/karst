# G3b condition C-2 (brief W3.5m, coordinator message of 2026-12-06): landscapes with a usable value per test, from the data sets and their truth only. NO FIT.
#   Rscript scripts/cf_count_cells.R tbd | tbd2
# A data set is "usable" in its test when its favoured-step edge table (the driver study's dl_edge_table(), truth only) has at least 5 edges with finite dr and sum(dr^2) > 0
# (bp_ratio_recovery()'s rule for m1_all; the prediction is made on every node, so dp is finite on every edge). Test, timing and effect as bp_dataset_info() assigns them.
# Cell = timing x effect x test (P-A, P-B), the 12 tests of G-c; also the pooled x1.3 + x2 cells; N-b's cell = controls with interval <= 14 days.
# Writes results/step3/confirm/frame/counts_<set>_datasets.tsv (one row per data set) and counts_<set>_cells.tsv.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(BP_STUDY = study); what <- commandArgs(TRUE)[[1L]]; stopifnot(what %in% c("tbd", "tbd2"))
source(file.path(study, "R", "bp_common.R")); source(file.path(study, "R", "bp_measures.R")); source(file.path(study, "R", "bp_analyse.R"))
drv <- bp_drv_dir(study); bp_source_drv(drv, normalizePath(file.path(study, "..", "..")))
fr <- utils::read.delim(file.path(study, "results", if (what == "tbd") "step1" else file.path("step3", "confirm"), "frame", if (what == "tbd") "tbd.tsv" else "tbd2.tsv"), stringsAsFactors = FALSE)
base <- if (what == "tbd") drv else study
rows <- lapply(seq_len(nrow(fr)), function(i) {
  ds <- readRDS(file.path(base, fr$source_file[[i]])); stopifnot(identical(ds$dataset_id, fr$dataset_id[[i]]))
  info <- bp_dataset_info(ds, what)
  e <- dl_edge_table(ds); f <- e[e$favoured, , drop = FALSE]
  ok <- is.finite(f$dr); n <- sum(ok); den <- sum(f$dr[ok]^2)
  data.frame(info[c("dataset_id", "landscape_id", "timing", "arm", "effect", "role", "timepoint_label", "depth_label", "visibility_c1", "interval", "test")],
             n_fav_edges = nrow(f), n_edges_finite = n, usable = n >= bp_rules$min_edges && den > 0, stringsAsFactors = FALSE)
})
d <- do.call(rbind, rows)
cells <- list()
for (tm in c("a", "b")) for (ts in c("P-A", "P-B")) for (e in c(1.1, 1.3, 2)) {
  s <- d[d$timing == tm & d$test %in% ts & d$effect %in% e, ]
  cells[[length(cells) + 1L]] <- data.frame(cell = paste(tm, e, ts), timing = tm, effect = as.character(e), test = ts, data_sets = nrow(s), landscapes_with_data_set = length(unique(s$landscape_id)),
                                             data_sets_usable = sum(s$usable), landscapes_usable = length(unique(s$landscape_id[s$usable])))
}
for (tm in c("a", "b")) for (ts in c("P-A", "P-B")) {
  s <- d[d$timing == tm & d$test %in% ts & d$effect %in% c(1.3, 2), ]
  cells[[length(cells) + 1L]] <- data.frame(cell = paste(tm, "pooled_1.3_2", ts), timing = tm, effect = "pooled_1.3_2", test = ts, data_sets = nrow(s), landscapes_with_data_set = length(unique(s$landscape_id)),
                                             data_sets_usable = sum(s$usable), landscapes_usable = length(unique(s$landscape_id[s$usable])))
}
ctl <- d[d$role == "control" & d$interval <= 14, ]
for (tm in c("a", "b", "all")) { s <- if (tm == "all") ctl else ctl[ctl$timing == tm, ]
  cells[[length(cells) + 1L]] <- data.frame(cell = paste("N-b controls <= 14 d", tm), timing = tm, effect = NA_character_, test = "control<=14d", data_sets = nrow(s), landscapes_with_data_set = length(unique(s$landscape_id)),
                                             data_sets_usable = NA_integer_, landscapes_usable = NA_integer_) }
cells <- do.call(rbind, cells)
out <- file.path(study, "results", "step3", "confirm", "frame"); dir.create(out, recursive = TRUE, showWarnings = FALSE)
utils::write.table(d, file.path(out, sprintf("counts_%s_datasets.tsv", what)), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(cells, file.path(out, sprintf("counts_%s_cells.tsv", what)), sep = "\t", quote = FALSE, row.names = FALSE)
print(cells, row.names = FALSE)
