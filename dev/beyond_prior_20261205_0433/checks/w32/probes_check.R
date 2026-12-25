# W3.2 check 5: the implementation against W3.1's probes (both are Mac fits).
#
#   Rscript checks/w32/probes_check.R fit <probe_label> <dataset_id>
#       the step-3 form that the probe stood for, fitted with lib_s3 on the same data set, against the
#       probe's saved fit (step3/design/probes/out/fits/<label>/<id>.rds, read only):
#         unset -> none, K0a_t5 -> K0a, K0b -> K0bd (the probe kept nlminb's default limits),
#         A0_trend_start -> A0s2 (the second start of A0s), K1a_majors -> K1a, K1a_wide -> K1aw
#   Rscript checks/w32/probes_check.R k1d
#       K1d (karst:::sparse_joint_unseen_range()) on the three saved Mac default fits the K1d probe used,
#       against probes/out/probe_k1d.tsv (rounded to 4 decimals there)
#   Rscript checks/w32/probes_check.R summary      (loads no karst)
# Saves checks/w32/out/probes/<label>__<id>.rds, probes/k1d.rds; writes out/probes.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
args <- commandArgs(TRUE)
what <- args[[1L]]
probes <- file.path(s3_study, "step3", "design", "probes")
form_of <- c(unset = "none", K0a_t5 = "K0a", K0b = "K0bd", A0_trend_start = "A0s2", K1a_majors = "K1a", K1a_wide = "K1aw")
numeric_columns <- function(df) df[vapply(df, is.numeric, logical(1))]

if (what == "fit") {
  label <- args[[2L]]; id <- args[[3L]]
  s3_setup("s3", wrapper = TRUE)
  source(file.path(s3_study, "checks", "w32", "opt_lib.R"))
  probe <- readRDS(file.path(probes, "out", "fits", label, paste0(id, ".rds")))
  dataset <- s3_dataset(id)
  variant <- form_of[[label]]
  extra <- if (variant == "none") list() else s3_variant_arguments(variant, dataset)
  started <- proc.time()[["elapsed"]]
  fit <- withCallingHandlers(s3_call(dataset, extra, key = paste("w32_probe", label, id, sep = "|")),
                             warning = function(w) invokeRestart("muffleWarning"))
  seconds <- proc.time()[["elapsed"]] - started
  a <- probe$fit; b <- fit
  same_without_settings <- function(x, y) {
    x$settings <- NULL; y$settings <- NULL
    x$diagnostics$seconds <- NULL; y$diagnostics$seconds <- NULL
    for (extra_part in c("initial_pool", "initial_pool_states")) y$diagnostics[[extra_part]] <- NULL
    identical(x, y)
  }
  row <- data.frame(
    probe = label, form = variant, dataset_id = id, probe_seconds = probe$seconds, seconds = seconds,
    probe_convergence = a$diagnostics$convergence, convergence = b$diagnostics$convergence,
    probe_history = a$diagnostics$history, history = b$diagnostics$history,
    probe_V = a$diagnostics$posterior_objective, V = b$diagnostics$posterior_objective,
    V_difference = b$diagnostics$posterior_objective - a$diagnostics$posterior_objective,
    identical_without_settings = same_without_settings(a, b),
    identical_summary = identical(a$summary, b$summary),
    summary_max_abs = s3_max_abs(numeric_columns(a$summary), numeric_columns(b$summary)),
    relative_fitness_max_abs = s3_max_abs(a$summary$relative_fitness, b$summary$relative_fitness),
    scales_max_abs = s3_max_abs(a$trend$scales, b$trend$scales),
    probe_level = if (is.null(a$posterior$zeta_level)) NA_real_ else a$posterior$zeta_level,
    level = if (is.null(b$posterior$zeta_level)) NA_real_ else b$posterior$zeta_level,
    stringsAsFactors = FALSE)
  print(row)
  s3_save(list(row = row, fit = fit, session = s3_session()), "probes", paste0(label, "__", id, ".rds"))
  quit(save = "no")
}

if (what == "k1d") {
  s3_setup("s3")
  sources <- c(drv_L01_a_A1_T85_main = "checks/b7b_diag/out/A0/drv_L01_a_A1_T85_main.rds",
               drv_L01_b_A3_T50_main = "checks/w11/out/i1/bp_unset/drv_L01_b_A3_T50_main.rds",
               drv_L10_a_A3_T50_main = "checks/w11/out/i1/bp_unset/drv_L10_a_A3_T50_main.rds")
  reference <- utils::read.delim(file.path(probes, "out", "probe_k1d.tsv"), stringsAsFactors = FALSE)
  rows <- list()
  for (id in names(sources)) {
    x <- readRDS(file.path(s3_study, sources[[id]]))
    fit <- if (!is.null(x$fit)) x$fit else x
    started <- proc.time()[["elapsed"]]
    range <- karst:::sparse_joint_unseen_range(fit)
    seconds <- proc.time()[["elapsed"]] - started
    table <- range$table
    ref <- reference[reference$dataset_id == id, ]
    index <- match(table$karyotype, fit$summary$karyotype)
    ref <- ref[match(index, ref$karyotype_index), ]
    mine <- data.frame(dataset_id = id, karyotype_index = index, count_t1 = table$count_t1,
                       fit = round(table$relative_fitness, 4), bound = round(table$relative_fitness_bound, 4),
                       bound_sd = round(table$relative_sd_bound, 4), new = round(table$relative_fitness_new, 4),
                       new_sd = round(table$relative_sd_new, 4), expected_t1_bound = round(table$expected_t1_bound, 1),
                       expected_t1_new = round(table$expected_t1_new, 1), new_attainable = table$new_attainable,
                       stringsAsFactors = FALSE)
    # The probe reported "new" for every major; the patch sets it NA where "new" is not attainable
    # (NOTE_P1 5.1, a rule that came from this probe). Compared where attainable; elsewhere the probe's
    # expected count is compared and the rule applied by hand to it.
    attainable <- mine$new_attainable %in% TRUE
    mine$same_bound <- mine$bound == ref$bound & mine$bound_sd == ref$bound_sd
    mine$same_new <- ifelse(attainable, mine$new == ref$new & mine$new_sd == ref$new_sd, is.na(mine$new))
    mine$same_expected <- mine$expected_t1_bound == ref$expected_t1_bound & mine$expected_t1_new == ref$expected_t1_new
    mine$same_fit <- mine$fit == ref$fit
    mine$probe_attainable_by_rule <- ref$expected_t1_new >= 0.5 * ref$count_t1
    mine$seconds <- seconds
    mine$restart <- paste(range$scenarios$inner_restart, collapse = "/")
    rows[[id]] <- mine
  }
  k1d <- do.call(rbind, rows)
  rownames(k1d) <- NULL
  op <- options(width = 250); print(k1d); options(op)
  s3_save(list(table = k1d, session = s3_session()), "probes", "k1d.rds")
  quit(save = "no")
}

if (what == "summary") {
  s3_setup(NULL)
  files <- list.files(file.path(s3_out, "probes"), pattern = "__.*\\.rds$", full.names = TRUE)
  fits <- do.call(rbind, lapply(files, function(f) readRDS(f)$row))
  k1d <- if (s3_have("probes", "k1d.rds")) s3_read("probes", "k1d.rds")$table
  op <- options(width = 250)
  lines <- c("W3.2 check 5: the step-3 implementation against W3.1's probes (Mac fits on both sides)",
             sprintf("Summarised at %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S")), "",
             "Fits (the probe's saved fit against lib_s3 with the form's argument):",
             utils::capture.output(print(fits[c("probe", "form", "dataset_id", "probe_convergence", "convergence", "probe_history",
                                                "history", "V_difference", "identical_without_settings", "identical_summary",
                                                "relative_fitness_max_abs", "scales_max_abs", "probe_level", "level")],
                                         row.names = FALSE)),
             "", "K1d on the probe's three saved default fits (rounded as probe_k1d.tsv):",
             if (!is.null(k1d)) utils::capture.output(print(k1d, row.names = FALSE)),
             "",
             sprintf("Fits: %d of %d identical apart from the settings; largest relative-fitness difference %.3g",
                     sum(fits$identical_without_settings), nrow(fits), max(fits$relative_fitness_max_abs)),
             if (!is.null(k1d)) sprintf("K1d: bound equal in %d of %d majors, new equal (or NA where not attainable) in %d of %d, expected counts equal in %d of %d, fit equal in %d of %d",
                                        sum(k1d$same_bound), nrow(k1d), sum(k1d$same_new), nrow(k1d), sum(k1d$same_expected), nrow(k1d),
                                        sum(k1d$same_fit), nrow(k1d)))
  options(op)
  writeLines(lines, file.path(s3_out, "probes.txt"))
  cat(lines, sep = "\n")
  quit(save = "no")
}
stop("unknown mode ", what)
