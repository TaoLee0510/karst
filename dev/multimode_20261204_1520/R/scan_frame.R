# Sampling frame of the paper round of benchmark_rc: one row per KARST fit
# (the lowest minobs copy; the fit is the same file under every minobs).
# Reads run.Rds and the fit's diagnostics; writes frame/paper_frame.tsv.
# Rscript R/scan_frame.R  (BRC from the environment)
brc <- Sys.getenv("BRC", "/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc")
root <- file.path(brc, "Results/rc/part1_paper/round_6ae2a24/fits")
runs <- list.files(root, pattern = "^run\\.Rds$", recursive = TRUE, full.names = FALSE)
runs <- runs[grepl("/karst[^/]*/minobs_[0-9]+/run\\.Rds$", runs)]
# One copy per fit: the lowest minobs present (misseg has only minobs_10).
fit_key <- dirname(dirname(runs))
minobs <- as.integer(sub(".*/minobs_([0-9]+)/run\\.Rds$", "\\1", runs))
runs <- runs[order(fit_key, minobs)]
runs <- runs[!duplicated(dirname(dirname(runs)))]
parts <- strsplit(runs, "/", fixed = TRUE)
num <- function(x) if (is.null(x) || !length(x)) NA_real_ else as.numeric(x[[1L]])
rows <- lapply(seq_along(runs), function(i) {
  p <- parts[[i]]
  dir <- file.path(root, dirname(runs[[i]]))
  r <- tryCatch(readRDS(file.path(dir, "run.Rds")), error = function(e) NULL)
  fit_file <- file.path(dir, "karst_fit.Rds")
  restart <- NA_real_
  n_states <- NA_real_
  n_major <- NA_real_
  if (!is.null(r) && identical(r$status, "ok") && file.exists(fit_file)) {
    d <- tryCatch(readRDS(fit_file)$diagnostics, error = function(e) NULL)
    if (!is.null(d)) {
      restart <- if (is.null(d$posterior_restart)) 0 else 1
      n_states <- num(d$n_states)
      n_major <- num(d$n_major)
    }
  }
  data.frame(source = p[1], input = p[2], design = p[3], method = p[4],
             status = if (is.null(r)) "unreadable" else as.character(r$status),
             has_fit = file.exists(fit_file),
             convergence = num(r$convergence), min_eigen = num(r$optimisation$min_eigen),
             rebuild_gradient = num(r$rebuild$gradient), posterior_restart = restart,
             posterior_objective = num(r$posterior_objective), n_states = n_states, n_major = n_major,
             samples = num(r$samples), fit_seconds = num(r$fit_seconds), fit_peak_mb = num(r$fit_peak_mb),
             path = dir, stringsAsFactors = FALSE)
})
frame <- do.call(rbind, rows)
dir.create("frame", showWarnings = FALSE)
utils::write.table(frame, "frame/paper_frame.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat(nrow(frame), "fits;", sum(frame$has_fit), "with karst_fit.Rds\n")
print(table(frame$source, frame$method))
print(table(convergence = frame$convergence, restart = frame$posterior_restart, useNA = "ifany"))
