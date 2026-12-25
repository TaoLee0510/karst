# W1.1 check 5: B4 (`initial_centring = "none"`) reproduces the pilot's
# in-memory replacement of the prior on the hard case, drv_L10_a_A3_T50_main.
#
#   Rscript checks/w11/check5.R fit <variant>     one fit with lib_bp
#   Rscript checks/w11/check5.R compare           (loads no karst)
#
#   variant   known_hint_nc   driver known, history = interval, no centring
#             def_hint_nc     default prior, history = interval, no centring
#             known_free_nc   driver known, free initial state, no centring
#
# The pilot (pilot/code/mech2.R) and W0.1 (w01/code/refit.R) replaced
# sparse_joint_initial_prior_matrix() in the loaded namespace of lib_known;
# here the same fits are made with the argument. W0.1's refits are Mac fits
# of 2026-12-05 (w01/refits/<id>__<variant>.rds); the comparison is
# identical() on what W0.1 saved: the fit's summary, the predictions on the
# scored karyotypes, the history, the convergence code, the fitted birth
# rate, the dropped karyotypes and the scales. The rows of W0.1's table
# (w01/tables/T4_refits.tsv) and of the pilot's (pilot/out/mech2_<id>.tsv)
# are recomputed from this fit with their formulas.
# Writes out/check5.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
args <- commandArgs(TRUE)
id <- "drv_L10_a_A3_T50_main"
variants <- c("known_hint_nc", "def_hint_nc", "known_free_nc")
parse_k <- function(x) do.call(rbind, lapply(strsplit(x, ".", fixed = TRUE), as.integer))

if (args[[1L]] == "fit") {
  variant <- args[[2L]]
  if (!variant %in% variants) stop("unknown variant ", variant)
  bp_setup("bp")
  dataset <- bp_dataset(id)
  extra <- list(initial_centring = "none")
  if (grepl("_hint", variant)) extra$history <- dataset$interval
  if (grepl("_free", variant)) extra$initial_state <- "free"
  if (startsWith(variant, "known")) extra$driver_chromosomes <- sort(as.integer(dataset$driver$chr))
  started <- proc.time()[["elapsed"]]
  fit <- bp_call(dataset, extra)
  prediction <- stats::predict(fit, dataset$nodes$karyotype)
  # What W0.1's refit.R saved, in its form.
  result <- list(dataset_id = id, variant = variant, status = "ok", seconds = proc.time()[["elapsed"]] - started,
                 summary = fit$summary, prediction = prediction[c("karyotype", "relative_fitness", "relative_sd", "shell")],
                 history = fit$diagnostics$history, history_profile = fit$diagnostics$history_profile,
                 convergence = fit$diagnostics$convergence, fitted_birth_rate = fit$diagnostics$fitted_birth_rate,
                 dropped = fit$dropped, scales = fit$trend$scales,
                 settings_initial_centring = fit$settings$initial_centring, session = bp_session())
  bp_save(result, "check5", paste0(variant, ".rds"))
  cat(sprintf("%s: %.1f s, convergence %d, history %s\n", variant, result$seconds, result$convergence, format(result$history)))
  quit(save = "no")
}

if (args[[1L]] != "compare") stop("unknown mode ", args[[1L]])
bp_setup(NULL)
dataset <- bp_dataset(id)
table_w01 <- utils::read.delim(file.path(bp_study, "w01", "tables", "T4_refits.tsv"), stringsAsFactors = FALSE)
table_pilot <- utils::read.delim(file.path(bp_study, "pilot", "out", paste0("mech2_", id, ".tsv")), stringsAsFactors = FALSE)
pilot_name <- c(known_hint_nc = "known_histdt_nolater", def_hint_nc = "histdt_nolater", known_free_nc = "known_free_nolater")

# W0.1's quantities (w01/code/refit_tables.R), from a saved result.
quantities <- function(r) {
  truth <- stats::setNames(dataset$nodes$truth_rate, dataset$nodes$karyotype)
  pred <- stats::setNames(r$prediction$relative_fitness, r$prediction$karyotype)
  st <- r$summary
  chr <- dataset$driver$chr; dir <- dataset$driver$dir; ref <- dataset$driver$ref
  st$u <- dir * (parse_k(st$karyotype)[, chr] - ref)
  st$truth <- truth[st$karyotype]
  major <- st[st$major, ]
  fav <- major[major$u >= 1, ]; ref0 <- major[major$u == 0, ]
  weighted <- function(x, column) sum((x$count_t0 + x$count_t1) * x[[column]]) / sum(x$count_t0 + x$count_t1)
  kn <- parse_k(dataset$nodes$karyotype)
  lo <- which(dir * (kn[, chr] - ref) == 0)
  hi <- kn[lo, , drop = FALSE]; hi[, chr] <- hi[, chr] + dir
  hi_label <- apply(hi, 1L, paste, collapse = ".")
  hit <- hi_label %in% dataset$nodes$karyotype
  dr <- truth[hi_label[hit]] - truth[dataset$nodes$karyotype[lo][hit]]
  dp <- pred[hi_label[hit]] - pred[dataset$nodes$karyotype[lo][hit]]
  ok <- is.finite(dp) & is.finite(dr)
  c(major_recovery = (weighted(fav, "relative_fitness") - weighted(ref0, "relative_fitness")) /
      (weighted(fav, "truth") - weighted(ref0, "truth")),
    expected_fav_t0 = sum(st$expected_t0[st$u >= 1]), expected_fav_major_t0 = sum(fav$expected_t0),
    all_pairs = sum(dp[ok] * dr[ok]) / sum(dr[ok]^2), residual_scale = unname(r$scales["residual"]),
    fitted_birth_rate = r$fitted_birth_rate)
}

lines <- c("W1.1 check 5: `initial_centring = \"none\"` (lib_bp) against the in-memory replacement of the pilot and of W0.1 (lib_known), hard case",
           sprintf("Compared at %s; data set %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), id), "")
all_pass <- TRUE
for (variant in variants) {
  if (!bp_have("check5", paste0(variant, ".rds"))) next
  mine <- bp_read("check5", paste0(variant, ".rds"))
  w01 <- readRDS(file.path(bp_study, "w01", "refits", paste0(id, "__", variant, ".rds")))
  parts <- c("summary", "prediction", "history", "history_profile", "convergence", "fitted_birth_rate", "dropped", "scales")
  same <- vapply(parts, function(p) identical(mine[[p]], w01[[p]]), logical(1))
  q <- quantities(mine)
  row <- table_w01[table_w01$dataset_id == id & table_w01$variant == variant, ]
  table_error <- max(abs(q - unlist(row[names(q)])) / abs(unlist(row[names(q)])))
  p <- table_pilot[table_pilot$variant == pilot_name[[variant]], ]
  pilot_values <- c(exp_t0_fav = q[["expected_fav_t0"]], exp_t0_fav_major = q[["expected_fav_major_t0"]],
                    M1_all = q[["all_pairs"]], sig_r = q[["residual_scale"]], sig_d = unname(mine$scales["dosage"]))
  pilot_error <- max(abs(pilot_values - unlist(p[names(pilot_values)])) / abs(unlist(p[names(pilot_values)])))
  pass <- all(same) && table_error <= 1e-12 && pilot_error <= 1e-12
  all_pass <- all_pass && pass
  lines <- c(lines,
    sprintf("%s  %s (pilot: %s)", if (pass) "PASS" else "FAIL", variant, pilot_name[[variant]]),
    sprintf("    identical() to W0.1's refit: %s", paste(sprintf("%s %s", parts, same), collapse = "; ")),
    sprintf("    largest absolute difference: summary %.3g, predicted relative fitness %.3g",
            bp_max_abs(mine$summary[vapply(mine$summary, is.numeric, logical(1))],
                       w01$summary[vapply(w01$summary, is.numeric, logical(1))]),
            bp_max_abs(mine$prediction$relative_fitness, w01$prediction$relative_fitness)),
    sprintf("    %d states, %d scored karyotypes, convergence %d, history %s; setting stored: initial_centring = \"%s\"",
            nrow(mine$summary), nrow(mine$prediction), mine$convergence, format(mine$history), mine$settings_initial_centring),
    sprintf("    recomputed: major-level recovery %.4f, expected favoured cells at the first time point %.2f, all pairs %.4f",
            q[["major_recovery"]], q[["expected_fav_t0"]], q[["all_pairs"]]),
    sprintf("    largest relative difference from W0.1's table row %.3g, from the pilot's table row %.3g (tables hold 15 digits)",
            table_error, pilot_error), "")
}
lines <- c(lines, sprintf("Check 5: %s", if (all_pass) "PASS" else "FAIL"))
writeLines(lines, file.path(bp_out, "check5.txt"))
cat(lines, sep = "\n")
