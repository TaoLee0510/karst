# Tables of step 3 (PLAN.md) from step3/*.rds: report/step3_fits.tsv (cause,
# re-optimised scales, karst's restarts, change of relative fitness) and
# report/step3_truth.tsv. Rscript R/step3_summary.R [step3 dir]
args <- commandArgs(trailingOnly = TRUE)
dir <- if (length(args)) args[[1L]] else "step3"
files <- list.files(dir, pattern = "\\.rds$", full.names = TRUE)
num <- function(x) if (is.null(x) || !length(x)) NA_real_ else as.numeric(x[[1L]])
chr <- function(x) if (is.null(x) || !length(x)) NA_character_ else paste(as.character(x), collapse = "; ")
rows <- list()
truth <- list()
for (f in files) {
  r <- readRDS(f)
  if (!is.null(r$error)) {
    rows[[length(rows) + 1L]] <- data.frame(id = r$id, error = r$error, stringsAsFactors = FALSE)
    next
  }
  a <- r$cause
  b <- r$rescale
  d <- r$restart
  rep_obj <- num(r$reported$objective)
  values <- a$values
  rows[[length(rows) + 1L]] <- data.frame(
    id = r$id, error = NA_character_, kind = r$kind, n_states = r$n_states, n_major = r$n_major,
    history = num(r$reported$history), reported_objective = rep_obj,
    cause_reproduced = isTRUE(a$reproduced), cause_error = chr(a$error), cause_fn = a$n_fn, cause_gr = a$n_gr,
    cause_nan_values = sum(is.nan(values)), cause_best_value = suppressWarnings(min(values, na.rm = TRUE)),
    cause_last_grad = suppressWarnings(max(abs(a$last_gr))), cause_last_par = paste(sprintf("%.3g", a$last_gr_par), collapse = ","),
    cause_seconds = num(a$seconds),
    rescaled_value = num(b$value), rescaled_delta = num(b$value) - rep_obj, rescaled_usable = isTRUE(b$usable),
    rescaled_grad = num(b$grad_end), rescaled_eigen = num(b$min_eigen_end), rescaled_message = chr(b$message),
    rescaled_scale_gradient = num(b$scale_gradient), rescaled_par = paste(sprintf("%.3g", b$par), collapse = ","),
    restart_status = chr(d$status), restart_stage = chr(d$stage), restart_reasons = chr(d$reasons),
    restart_value = num(d$objective), restart_delta = num(d$objective) - rep_obj, restart_eigen = num(d$min_eigen),
    change_rescaled_major = num(r$change_rescaled[["major"]]), change_rescaled_all = num(r$change_rescaled[["all"]]),
    change_restart_major = num(r$change_restart[["major"]]), change_restart_all = num(r$change_restart[["all"]]),
    seconds = num(r$seconds_total), node = chr(r$node), stringsAsFactors = FALSE)
  if (!is.null(r$truth)) truth[[length(truth) + 1L]] <- r$truth
}
bind <- function(x) {
  columns <- unique(unlist(lapply(x, names)))
  do.call(rbind, lapply(x, function(y) { for (n in setdiff(columns, names(y))) y[[n]] <- NA; y[columns] }))
}
fits <- bind(rows)
dir.create("report", showWarnings = FALSE)
utils::write.table(fits, "report/step3_fits.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
if (length(truth)) {
  truth <- do.call(rbind, truth)
  utils::write.table(truth, "report/step3_truth.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
}
options(width = 200)
print(fits[, c("id", "cause_reproduced", "cause_error", "cause_fn", "cause_nan_values", "reported_objective",
               "rescaled_delta", "rescaled_usable", "restart_status", "restart_delta",
               "change_rescaled_major", "change_restart_major")], digits = 3, row.names = FALSE)
if (length(truth)) print(truth[truth$set == "majors", ], digits = 3, row.names = FALSE)
