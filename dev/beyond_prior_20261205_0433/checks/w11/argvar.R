# W1.1, supplementary to check 2: with every option of the study unset, lib_bp
# gives the fits of lib_known also for the argument variants of the plan
# (B1 history = interval, B3 free initial state, B6 balance SD 3), on the hard
# case drv_L10_a_A3_T50_main.
#
#   Rscript checks/w11/argvar.R fit <variant>     one fit with lib_bp
#   Rscript checks/w11/argvar.R compare           (loads no karst)
#
#   variant   def_hint          default prior, history = interval
#             def_free          default prior, free initial state
#             known_hint        driver known, history = interval
#             known_free        driver known, free initial state
#             known_hint_bsd3   driver known, history = interval, balance SD 3
#
# The reference fits are W0.1's refits of 2026-12-05 on this Mac with
# lib_known and the same arguments (w01/code/refit.R; w01/refits/
# <id>__<variant>.rds). The comparison is identical() on what W0.1 saved: the
# fit's summary, the predictions on the scored karyotypes, the history, the
# convergence code, the fitted birth rate, the dropped karyotypes, the scales.
# Writes out/argvar.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
args <- commandArgs(TRUE)
id <- "drv_L10_a_A3_T50_main"
variants <- c("def_hint", "def_free", "known_hint", "known_free", "known_hint_bsd3")

if (args[[1L]] == "fit") {
  variant <- args[[2L]]
  if (!variant %in% variants) stop("unknown variant ", variant)
  bp_setup("bp")
  dataset <- bp_dataset(id)
  # W0.1's variant_spec(), word for word in effect.
  extra <- list()
  if (grepl("_hint", variant)) extra$history <- dataset$interval
  if (grepl("_free", variant)) extra$initial_state <- "free"
  if (grepl("_bsd3", variant)) extra$balance_sd <- 3
  if (startsWith(variant, "known")) extra$driver_chromosomes <- sort(as.integer(dataset$driver$chr))
  started <- proc.time()[["elapsed"]]
  fit <- suppressWarnings(bp_call(dataset, extra))
  prediction <- stats::predict(fit, dataset$nodes$karyotype)
  result <- list(dataset_id = id, variant = variant, status = "ok", seconds = proc.time()[["elapsed"]] - started,
                 summary = fit$summary, prediction = prediction[c("karyotype", "relative_fitness", "relative_sd", "shell")],
                 history = fit$diagnostics$history, history_profile = fit$diagnostics$history_profile,
                 convergence = fit$diagnostics$convergence, fitted_birth_rate = fit$diagnostics$fitted_birth_rate,
                 dropped = fit$dropped, scales = fit$trend$scales, settings = names(fit$settings),
                 session = bp_session())
  bp_save(result, "argvar", paste0(variant, ".rds"))
  cat(sprintf("%s: %.1f s, convergence %d, history %s\n", variant, result$seconds, result$convergence, format(result$history)))
  quit(save = "no")
}

if (args[[1L]] != "compare") stop("unknown mode ", args[[1L]])
bp_setup(NULL)
study_options <- c("initial_centring", "initial_prior_override", "history_combine", "driver_step",
                   "chromosome_effect", "domain", "domain_observed", "major_residual_scale")
lines <- c("W1.1, supplementary to check 2: argument variants with every study option unset, lib_bp against W0.1's lib_known refits, hard case",
           sprintf("Compared at %s; data set %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), id), "")
all_pass <- TRUE
done <- 0L
for (variant in variants) {
  if (!bp_have("argvar", paste0(variant, ".rds"))) next
  done <- done + 1L
  mine <- bp_read("argvar", paste0(variant, ".rds"))
  w01 <- readRDS(file.path(bp_study, "w01", "refits", paste0(id, "__", variant, ".rds")))
  parts <- c("summary", "prediction", "history", "history_profile", "convergence", "fitted_birth_rate", "dropped", "scales")
  same <- vapply(parts, function(p) identical(mine[[p]], w01[[p]]), logical(1))
  pass <- all(same) && !length(intersect(mine$settings, study_options))
  all_pass <- all_pass && pass
  lines <- c(lines,
    sprintf("%s  %-16s identical(): %s; %d states, convergence %d, history %s; largest absolute difference: summary %.3g, predictions %.3g",
            if (pass) "PASS" else "FAIL", variant, paste(sprintf("%s %s", parts, same), collapse = ", "),
            nrow(mine$summary), mine$convergence, format(mine$history),
            bp_max_abs(mine$summary[vapply(mine$summary, is.numeric, logical(1))],
                       w01$summary[vapply(w01$summary, is.numeric, logical(1))]),
            bp_max_abs(mine$prediction$relative_fitness, w01$prediction$relative_fitness)))
}
lines <- c(lines, "", sprintf("%s: %d of %d variants compared", if (all_pass && done == length(variants)) "PASS" else "FAIL",
                              done, length(variants)))
writeLines(lines, file.path(bp_out, "argvar.txt"))
cat(lines, sep = "\n")
