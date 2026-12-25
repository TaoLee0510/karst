# W3.2 checks 3 and 4: the table of every option fit (from checks/w32/out/opt/), with the criteria of
# opt_fit.R's header. Loads no karst.
#
#   Rscript checks/w32/opt_summary.R
#
# Writes out/opt.tsv and out/opt.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
s3_setup(NULL)
files <- list.files(file.path(s3_out, "opt"), pattern = "\\.rds$", recursive = TRUE, full.names = TRUE)
pick <- function(x, ...) {
  for (name in c(...)) { if (is.null(x)) return(NA); x <- x[[name]] }
  if (is.null(x) || !length(x)) NA else x
}
rows <- lapply(files, function(path) {
  x <- readRDS(path)
  p <- x$proof
  number <- function(v) if (is.null(v) || all(is.na(v))) NA_real_ else max(abs(as.numeric(v)), na.rm = TRUE)
  flag <- function(v) if (is.null(v)) NA else all(as.logical(v))
  data.frame(
    variant = x$variant, dataset_id = x$dataset_id, seconds = round(x$seconds, 1),
    convergence = x$general$convergence, history = x$general$history, states = x$general$n_states,
    objectives_finite = x$general$objectives_finite, prediction_finite = x$general$prediction_finite,
    settings_hold = x$general$settings_hold, rebuild_pass = x$rebuild_pass, rebuild_gradient = signif(x$rebuild$gradient, 3),
    rebuild_largest = signif(max(unlist(x$rebuild[c("mode_g", "expected", "log_birth_sd", "relative_fitness", "covariance")])), 3),
    K0a_density_error = number(pick(p, "K0a", "error")), K0a_curvature_error = number(pick(p, "K0a", "curvature_error")),
    K0a_covariance_by_hand = number(pick(p, "K0a", "covariance_by_hand")),
    K0b_scales = pick(p, "K0b", "n_scales"), K0b_free = pick(p, "K0b", "n_free"), K0b_mapping = flag(pick(p, "K0b", "mapping_by_hand")),
    K0b_density_error = number(pick(p, "K0b", "error")),
    K0b_released = if (is.null(p$K0b)) NA_character_ else paste(p$K0b$released_dosage, p$K0b$released_curvature, sep = "/"),
    K0c_G_error = number(pick(p, "K0c", "G_error")), K0c_eligible = flag(pick(p, "K0c", "eligible_by_hand")),
    K0c_chosen = flag(pick(p, "K0c", "chosen_by_hand")),
    K0c_returned = if (is.null(p$K0c)) NA_character_ else paste(p$K0c$returned_stage, p$K0c$returned_by_hand, sep = "/"),
    K0c_S0_default = flag(pick(p, "K0c", "S0_identical_default")), K0c_returned_path = flag(pick(p, "K0c", "returned_identical_path")),
    K0c_path_rebuild = flag(pick(p, "K0c", "path_rebuild")), K0c_S1_known = flag(pick(p, "K0c", "S1_identical_driver_known")),
    K0c_path = if (is.null(p$K0c)) NA_character_ else paste(p$K0c$path$chromosomes, collapse = " > "),
    A0s_kept = if (is.null(p$A0s)) NA_character_ else paste(p$A0s$kept, p$A0s$kept_by_hand, sep = "/"),
    A0s_first_default = flag(pick(p, "A0s", "first_identical_default")),
    A0s_returned_kept = flag(pick(p, "A0s", "returned_identical_kept")), A0s_second_rebuild = flag(pick(p, "A0s", "second_rebuild")),
    K1_pooled = if (!is.null(p$K1a)) p$K1a$pooled else if (!is.null(p$K1aw)) p$K1aw$pooled else NA_integer_,
    K1_pooled_fed = if (!is.null(p$K1aw)) p$K1aw$pooled_fed else if (!is.null(p$K1a)) p$K1a$pooled_fed else NA_integer_,
    K1_pool_by_hand = flag(if (!is.null(p$K1a)) p$K1a$pool_by_hand else p$K1aw$pool_by_hand),
    K1_mu = if (!is.null(p$K1a)) p$K1a$diagnostics[["level"]] else if (!is.null(p$K1aw)) p$K1aw$diagnostics[["level"]] else NA_real_,
    K1_m0_error = if (!is.null(p$K1a)) abs(p$K1a$m0 - p$K1a$m0_hand) else if (!is.null(p$K1aw)) abs(p$K1aw$m0 - p$K1aw$m0_hand) else NA_real_,
    K1_density_error = number(if (!is.null(p$K1a)) p$K1a$error else p$K1aw$error),
    K1_balance_residual_pooled_fed = number(if (!is.null(p$K1aw)) p$K1aw$balance_residual_pooled_fed else p$K1a$balance_residual_pooled_fed),
    K1a_empty_default = flag(pick(p, "K1a", "empty_pool_identical_default")),
    K1d_unseen = if (is.null(p$K1d)) NA_integer_ else nrow(p$K1d$table),
    K1d_failed = if (is.null(p$K1d)) NA else any(p$K1d$scenarios$failed),
    K1d_restart = if (is.null(p$K1d)) NA else any(p$K1d$scenarios$inner_restart %in% TRUE),
    K1d_without_output = flag(pick(p, "K1d", "without_output_identical")),
    K1d_pin_distance = number(pick(p, "K1d", "pin_mode_distance")),
    K1d_order = if (is.null(p$K1d$order)) NA_character_ else paste(sum(p$K1d$order %in% TRUE), sum(!is.na(p$K1d$order)), sep = "/"),
    K1d_in_bracket = if (is.null(p$K1d$in_bracket)) NA_character_ else paste(sum(p$K1d$in_bracket %in% TRUE), sum(!is.na(p$K1d$in_bracket)), sep = "/"),
    stringsAsFactors = FALSE)
})
opt <- do.call(rbind, rows)
opt <- opt[order(opt$variant, opt$dataset_id), ]
utils::write.table(opt, file.path(s3_out, "opt.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")

within <- function(v, limit) all(is.na(v) | v <= limit)
pass_general <- with(opt, objectives_finite & prediction_finite & settings_hold & rebuild_pass)
checks <- c(
  general = all(pass_general),
  K0a = within(opt$K0a_density_error, 1e-8) && within(opt$K0a_curvature_error, 1e-8) && within(opt$K0a_covariance_by_hand, 1e-8),
  K0b = all(opt$K0b_scales[!is.na(opt$K0b_scales)] == 48) && all(opt$K0b_free[!is.na(opt$K0b_free)] == 45) &&
    all(opt$K0b_mapping, na.rm = TRUE) && within(opt$K0b_density_error, 1e-8),
  K0c = within(opt$K0c_G_error, 1e-12) && all(c(opt$K0c_eligible, opt$K0c_chosen, opt$K0c_S0_default, opt$K0c_returned_path,
                                                  opt$K0c_path_rebuild, opt$K0c_S1_known), na.rm = TRUE),
  A0s = all(c(opt$A0s_first_default, opt$A0s_returned_kept, opt$A0s_second_rebuild), na.rm = TRUE) &&
    all(vapply(strsplit(stats::na.omit(opt$A0s_kept), "/"), function(x) x[[1L]] == x[[2L]], logical(1))),
  K1 = all(opt$K1_pool_by_hand, na.rm = TRUE) && within(opt$K1_m0_error, 0) && within(opt$K1_density_error, 1e-8) &&
    within(opt$K1_balance_residual_pooled_fed, 0) && all(opt$K1a_empty_default, na.rm = TRUE),
  K1d = !any(opt$K1d_failed, na.rm = TRUE) && all(opt$K1d_without_output, na.rm = TRUE))
op <- options(width = 300)
lines <- c("W3.2 checks 3 and 4: the step-3 options set (lib_s3)",
           sprintf("Summarised at %s from %d fits", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), nrow(opt)), "",
           sprintf("%-8s %s", ifelse(checks, "PASS", "FAIL"), names(checks)), "",
           "General (every fit):",
           utils::capture.output(print(opt[c("variant", "dataset_id", "seconds", "states", "convergence", "history", "objectives_finite",
                                             "prediction_finite", "settings_hold", "rebuild_pass", "rebuild_gradient", "rebuild_largest")],
                                       row.names = FALSE)), "",
           "K0a / K0b:",
           utils::capture.output(print(opt[!is.na(opt$K0a_density_error) | !is.na(opt$K0b_scales),
                                           c("variant", "dataset_id", "K0a_density_error", "K0a_curvature_error", "K0a_covariance_by_hand",
                                             "K0b_scales", "K0b_free", "K0b_mapping", "K0b_density_error", "K0b_released")], row.names = FALSE)), "",
           "K0c / A0s:",
           utils::capture.output(print(opt[!is.na(opt$K0c_G_error) | !is.na(opt$A0s_kept),
                                           c("variant", "dataset_id", "K0c_G_error", "K0c_eligible", "K0c_chosen", "K0c_returned", "K0c_S0_default",
                                             "K0c_returned_path", "K0c_path_rebuild", "K0c_S1_known", "K0c_path", "A0s_kept", "A0s_first_default",
                                             "A0s_returned_kept", "A0s_second_rebuild")], row.names = FALSE)), "",
           "K1a / wide pool / K1d:",
           utils::capture.output(print(opt[!is.na(opt$K1_pooled) | !is.na(opt$K1d_unseen),
                                           c("variant", "dataset_id", "K1_pooled", "K1_pooled_fed", "K1_pool_by_hand", "K1_mu", "K1_m0_error",
                                             "K1_density_error", "K1_balance_residual_pooled_fed", "K1a_empty_default", "K1d_unseen", "K1d_failed",
                                             "K1d_restart", "K1d_without_output", "K1d_pin_distance", "K1d_order", "K1d_in_bracket")],
                                       row.names = FALSE)))
options(op)
writeLines(lines, file.path(s3_out, "opt.txt"))
cat(lines, sep = "\n")
