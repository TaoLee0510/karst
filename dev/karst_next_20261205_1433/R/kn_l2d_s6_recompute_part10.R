# part 10: fit health, from the fits table
source("R/kn_l2d_s6_recompute_lib.R")
fits <- rc_read("l2d_s6_fits.tsv"); sh <- rc_read("l2d_s6_health.tsv")
num <- function(x) suppressWarnings(as.numeric(x))
q <- function(x, p) { x <- x[is.finite(x)]; if (!length(x)) NA_real_ else unname(stats::quantile(x, p, type = 7)) }
med <- function(x) { x <- x[is.finite(x)]; if (!length(x)) NA_real_ else median(x) }
rows <- list()
for (i in seq_len(nrow(sh))) {
  f <- sh[i]
  k <- fits$form_key == f$form & fits[[RC_STRAT[[f$stratum_set]]]] & fits$arm == f$arm
  if (f$rate_set != "lit1-3") k <- k & fits$rate_id == f$rate_set
  x <- fits[k]
  ok <- x[status == "ok"]
  msg <- ok$optimiser_message[!is.na(ok$optimiser_message)]
  tb <- sort(table(msg), decreasing = TRUE)
  rows[[i]] <- data.table(n_planned = nrow(x), n_ok = nrow(ok), n_error_recorded = sum(x$status == "error"),
    n_failed_final = sum(!(x$status %in% c("ok", "error")) & !(x$file_state %in% c("started", "absent"))), n_not_complete = sum(x$file_state %in% c("started", "absent")),
    n_conv0 = sum(ok$convergence == 0, na.rm = TRUE), n_conv_other = sum(ok$convergence != 0, na.rm = TRUE), n_restart = sum(ok$restart %in% TRUE),
    n_post_error = sum(!is.na(ok$post_error) & ok$post_error %in% c(TRUE, "TRUE")), n_structure_failed = sum(!(ok$structure_ok %in% TRUE)),
    outer_gradient_max_q25 = q(num(ok$outer_gradient_max), .25), outer_gradient_max_median = q(num(ok$outer_gradient_max), .5), outer_gradient_max_q75 = q(num(ok$outer_gradient_max), .75),
    log_scale_trend_q25 = q(log(num(ok$scale_trend)), .25), log_scale_trend_median = q(log(num(ok$scale_trend)), .5), log_scale_trend_q75 = q(log(num(ok$scale_trend)), .75),
    log_scale_dosage_median = q(log(num(ok$scale_dosage)), .5), log_scale_step_median = q(log(num(ok$scale_step)), .5),
    total_q25 = q(num(ok$total), .25), total_median = q(num(ok$total), .5), total_q75 = q(num(ok$total), .75),
    log_scale_residual_q25 = q(log(num(ok$scale_residual)), .25), log_scale_residual_median = q(log(num(ok$scale_residual)), .5), log_scale_residual_q75 = q(log(num(ok$scale_residual)), .75),
    n_resid_at_bound = sum(ok$resid_at_bound %in% TRUE), n_optimiser_messages = length(tb), optimiser_message_top = if (length(tb)) names(tb)[1] else NA_character_,
    median_t_fit_ratio = med(num(ok$t_fit) / num(ok$stored_seconds)), median_peak_memory_ratio = med(num(ok$peak_memory) / num(ok$stored_peak_memory)))
}
my <- rbindlist(rows); my[, share_error := (n_error_recorded + n_failed_final) / n_planned]
res <- list()
for (cn in setdiff(names(my), "optimiser_message_top")) { a <- num(my[[cn]]); b <- num(sh[[cn]])
  res[[cn]] <- data.table(col = cn, n = length(a), differ = sum((is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-10 * pmax(1, abs(b))))) }
a_ <- my$optimiser_message_top; b_ <- sh$optimiser_message_top
res[["optimiser_message_top"]] <- data.table(col = "optimiser_message_top", n = nrow(my), differ = sum(!((is.na(a_) & is.na(b_)) | (!is.na(a_) & !is.na(b_) & a_ == b_))))
r <- rbindlist(res); print(r[differ > 0]); cat("columns compared:", nrow(r), " differing:", sum(r$differ > 0), "\n")
fwrite(r, file.path(RC_OUT, "parts", "health_compare_summary.tsv"), sep = "\t")
