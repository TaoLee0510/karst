# Check of the Mac dry run of C1 (W3.6m): per C1 record status, convergence, path stages, pool, K0c stage table; and C1's stage S_0 fit against the K1a_wide fit of the same data set
# (both fitted on the Mac with lib_s3 in the same dry-run folder). Rscript scripts/s3_dry_check_84.R <dry-run folder = results/step3/dev/dry_run_84> <rows: comma list of table rows>
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
a <- commandArgs(TRUE)
dry <- normalizePath(if (length(a) >= 1L) a[[1L]] else file.path(study, "results", "step3", "dev", "dry_run_84"))
rows <- as.integer(strsplit(if (length(a) >= 2L) a[[2L]] else "2,15,717,727,754,761", ",")[[1L]])
dev <- file.path(study, "results", "step3", "dev")
t1 <- utils::read.delim(file.path(dev, "tasks_s3_C1_b1.tsv"), stringsAsFactors = FALSE, colClasses = c(args_hex = "character", extra_hex = "character"))
tw <- utils::read.delim(file.path(dev, "tasks_s3_K1a_wide_b1.tsv"), stringsAsFactors = FALSE, colClasses = c(args_hex = "character", extra_hex = "character"))
res <- list()
for (r in rows) {
  tc <- t1[t1$row == r, ]; id <- tc$dataset_id; tk <- tw[tw$dataset_id == id & tw$config == "K1a_wide", ]
  c1 <- readRDS(file.path(dry, "out", tc$output)); w <- readRDS(file.path(dry, "out", tk$output))
  cs <- readRDS(file.path(dry, "out", sub("[.]rds$", ".prov.rds", tc$output)))
  f <- c1$forms; p <- f$k0c_path
  st <- vapply(p, function(x) x$status, ""); cv <- vapply(p, function(x) { v <- x$convergence; if (is.null(v)) NA_integer_ else as.integer(v) }, 0L)
  S <- vapply(p, function(x) paste(x$S, collapse = "+"), "")
  s0 <- p[[1L]]
  # S_0 against the K1a_wide fit: prediction on every node, every extract field (K1a_wide's K1d entries on TB-D left out), convergence, posterior objective
  pw <- w$prediction; ps <- s0$prediction
  ex_w <- w$extract; ex_s <- s0$extract
  # K1a_wide's TB-D rows also carry K1d (unseen_range), C1 does not: leave K1d's own entries out of the K1a_wide side (the table, the pooled_left_* entries of initial_pool)
  ex_w$settings_small$unseen_range <- NULL; ex_w$diagnostics_extra$unseen_range <- NULL
  ip <- ex_w$diagnostics_extra$initial_pool; if (!is.null(ip)) ex_w$diagnostics_extra$initial_pool <- ip[setdiff(names(ip), c("pooled_left_bound", "pooled_left_new"))]
  strip <- function(x) { x$fit_seconds <- NULL; x }
  same_pred <- identical(pw, ps); same_extract <- identical(strip(ex_w), strip(ex_s))
  diffs <- if (same_extract) "" else paste(names(ex_s)[!vapply(names(ex_s), function(n) identical(strip(ex_w)[[n]], strip(ex_s)[[n]]), NA)], collapse = ",")
  maxd <- if (identical(dim(pw), dim(ps))) max(abs(pw$fitness - ps$fitness), na.rm = TRUE) else NA
  wip <- w$forms$pool$initial_pool; wip <- wip[setdiff(names(wip), c("pooled_left_bound", "pooled_left_new"))]
  pool_same <- identical(f$pool$level, w$forms$pool$level) && identical(f$pool$states, w$forms$pool$states) && identical(f$pool$initial_pool, wip)
  k0c_args <- all(c("driver_screen", "initial_pool") %in% names(c1$args)) 
  res[[length(res) + 1L]] <- data.frame(row = r, dataset = id, set = tc$set, role = tc$role, status = c1$status, convergence = c1$extract$convergence, seconds = round(c1$seconds, 1),
    stages = paste(S, collapse = " | "), stage_status = paste(st, collapse = ","), stage_conv = paste(cv, collapse = ","), returned_stage = f$k0c_info$returned_stage,
    gain1 = f$k0c_path_table$gain[f$k0c_path_table$stage == 1][1L], stage_rows = nrow(f$k0c_stages), moved_col = "moved" %in% names(f$k0c_stages),
    pool_level_mu = if (is.null(f$pool$level)) NA_real_ else round(as.numeric(f$pool$level), 4), pool_n = if (is.data.frame(f$pool$states)) nrow(f$pool$states) else NA, pool_kind = paste(names(f$pool$initial_pool), collapse = ","),
    field_errors = paste(f$field_errors, collapse = ";"), k1d = f$k1d_status, wide_status = w$status, wide_conv = w$extract$convergence, wide_seconds = round(w$seconds, 1),
    S0_conv = s0$convergence, S0_equals_wide_prediction = same_pred, S0_equals_wide_extract = same_extract, extract_fields_differing = diffs, max_abs_fitness_diff = maxd, pool_equals_wide = pool_same,
    sidecar_options = cs$options, sidecar_extra = paste(cs$extra_options, collapse = ","), stringsAsFactors = FALSE)
}
out <- do.call(rbind, res)
utils::write.table(out, file.path(dry, "check_84.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(t(out), quote = FALSE)
