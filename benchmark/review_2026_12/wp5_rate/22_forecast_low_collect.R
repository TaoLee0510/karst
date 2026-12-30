# Assemble L4 outcomes with the frozen true-rate references used by Study B.
# The optional argument is a scratch result directory with a rows/ child.
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
home <- Sys.getenv("ROUND_HOME")
dir <- if (length(args)) args[[1L]] else file.path(home, "scores", "wp5", "forecast_rate_low")
frozen <- file.path(Sys.getenv("RC_FROZEN"), "part4_rate_choice", "forecast_rate", "results", "final")
files <- list.files(file.path(dir, "rows"), pattern = "[.]rds$", full.names = TRUE, recursive = TRUE)
if (!length(files)) stop("no L4 score files in ", dir)
rr <- lapply(files, readRDS)
cols <- c("source", "input", "design", "half", "true_beta", "multiple", "beta", "status", "seconds", "peak_mb",
          "fit_seconds", "horizon", "support_size", "reproduced_counts", "reproduce_max_rel", "fit_error")
status <- rbindlist(lapply(rr, function(r) as.data.table(r[intersect(cols, names(r))])), fill = TRUE)
stopifnot(!anyDuplicated(status[, .(source, input, design, multiple)]))
if (!length(args)) {
  task_dir <- file.path(home, "tasks", "forecast_rate_low")
  expected <- rbindlist(lapply(file.path(task_dir, c("simulation.tsv", "salehi.tsv")), fread))
  missing <- expected[!status, on = .(source, input, design, multiple)]
  fwrite(missing, file.path(dir, "missing.tsv"), sep = "\t")
  if (nrow(missing)) stop(nrow(missing), " L4 tasks have no score record")
}
fwrite(status, file.path(dir, "status.tsv"), sep = "\t", na = "NA")
rows <- rbindlist(lapply(rr, function(r) {
  if (!NROW(r$rows)) return(NULL)
  cbind(as.data.table(r$rows), source = r$source, input = r$input, design = r$design, half = r$half,
        true_beta = r$true_beta, multiple = r$multiple, horizon = r$horizon)
}), fill = TRUE)
if (!nrow(rows)) stop("no L4 rows have forecast scores")
fwrite(rows, file.path(dir, "rows.tsv"), sep = "\t", na = "NA")

sim <- rows[source != "salehi"]
if (nrow(sim)) {
  sim[, true := round(true_beta / 5e-5)]
  sim[, ref := fifelse(arm == "forecast_only", sprintf("f1_g%d", true), sprintf("f%d_g%d", true, true))]
  ref <- fread(file.path(frozen, "sim_rows.tsv"))[, .(source, input = sim_id, design, ref = arm,
                                                      w1_ref = w1, angle_ref = angle, new_err_ref = new_err)]
  stopifnot(!anyDuplicated(ref[, .(source, input, design, ref)]))
  scores <- ref[sim, on = .(source, input, design, ref)]
  scores[, set := fifelse(source == "abm", "main", paste("vM x", true, sep = ""))]
  scores[, usage := fifelse(arm == "forecast_only", "forecast only", "fit and forecast")]
  ratio <- function(a, b, tol = 0) {
    ok <- is.finite(a) & is.finite(b) & b > tol
    stats::median(a[ok] / b[ok])
  }
  q3 <- scores[, .(attempted = .N, inputs = sum(is.finite(w1) & is.finite(w1_ref) & w1_ref > 0),
                   simulations = uniqueN(input[is.finite(w1) & is.finite(w1_ref) & w1_ref > 0]),
                   w1_ratio = ratio(w1, w1_ref), angle_change = stats::median(angle - angle_ref, na.rm = TRUE),
                   new_err_ratio = ratio(new_err, new_err_ref, 1e-9)), by = .(set, usage, given = multiple, true)]
  fwrite(scores, file.path(dir, "paired_sim_rows.tsv"), sep = "\t", na = "NA")
  fwrite(q3, file.path(dir, "q3_low.tsv"), sep = "\t", na = "NA")
}
salehi <- rows[source == "salehi"]
if (nrow(salehi)) {
  summaries <- salehi[, .(windows = uniqueN(input), daughters = .N, n_angle = sum(is.finite(angle)), n_w1 = sum(is.finite(w1)),
                           angle = stats::median(angle, na.rm = TRUE), w1 = stats::median(w1, na.rm = TRUE),
                           overlap = stats::median(overlap, na.rm = TRUE)), by = .(arm, multiple)]
  fwrite(salehi, file.path(dir, "salehi_rows_low.tsv"), sep = "\t", na = "NA")
  fwrite(summaries, file.path(dir, "salehi_summary_low.tsv"), sep = "\t", na = "NA")
}
print(status[, .N, by = .(source, multiple, status)])
