# W1.4a B7b diagnostic: the measures of every fit, and the influx check (exploratory, Mac fits, not a result).
#
#   Rscript checks/b7b_diag/analyse.R          (no fit; reads out/ and the saved Mac fits)
#
# Fits read per data set:
#   new (this folder, W1.2's runner, lib_bp): B7b (planned B7b.A0), B7b_sd3 (probe), A0 where no saved one exists;
#   saved Mac fits: A0 and B7 of checks/w11/out (i1/bp_unset, opt/B7; whole fits, lib_bp);
#   saved Mac dry-run records (results/step1/dryrun/out_before_buildhash; extract and prediction only): A0, B7.
# Writes out/fits.tsv, out/influx.tsv, out/influx_states.tsv, out/summary.txt.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), "..", ".."))
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"))
Sys.setenv(BP_STUDY = study, BP_DRV = drv)
.libPaths(c(file.path(study, "lib_bp"), .libPaths()))
suppressPackageStartupMessages(library(karst)); k <- asNamespace("karst")
source(file.path(study, "R", "bp_common.R")); source(file.path(study, "R", "bp_measures.R"))
bp_source_drv(drv)                                  # dl_true_rate(), read only
out_dir <- file.path(study, "checks", "b7b_diag", "out")
tasks <- utils::read.delim(file.path(study, "results/step1/tasks.tsv"), stringsAsFactors = FALSE, na.strings = "NA")
ids <- c("drv_L14_b_A3_T50_sparse", "drv_L10_b_A3_T50_main", "drv_L13_a_A3_T50_main", "drv_L01_a_A3_T50_main",
         "drv_L12_b_A3_T85_main", "drv_L01_a_A1_T50_sparse", "drv_L05_b_A3_T85_main", "drv_L01_a_A1_T85_main")
dry <- file.path(study, "results/step1/dryrun/out_before_buildhash/results/step1/fits")
w11 <- file.path(study, "checks/w11/out")
log_phi1 <- function(a, b, dt) { gap <- (a - b) * dt; x <- sqrt(gap^2 + 1e-12); 0.5 * (a + b) * dt + 0.5 * x + log(dt) + log((1 - exp(-x)) / x) }
lse <- function(v) { m <- max(v); m + log(sum(exp(v - m))) }

# A normalised record: states (summary columns), prediction (karyotype, fitness), diagnostics, the fit if whole.
rec_from_fit <- function(fit, nodes, source, seconds = NA_real_) {
  p <- predict(fit, nodes)
  d <- fit$diagnostics
  list(source = source, fit = fit, states = fit$summary, prediction = data.frame(karyotype = p$karyotype, fitness = p$relative_fitness),
       code = d$convergence, message = d$message, opt = d$optimisation, scales = fit$trend$scales, objective = d$objective,
       posterior_objective = d$posterior_objective, seconds = if (is.na(seconds)) d$seconds else seconds, history = d$history,
       profile = d$history_profile)
}
rec_from_result <- function(r, source) {
  ex <- r$extract
  list(source = source, fit = r$fit, states = ex$states, prediction = r$prediction, code = ex$convergence, message = ex$message,
       opt = ex$optimisation, scales = ex$scales, objective = ex$objective, posterior_objective = ex$posterior_objective,
       seconds = r$seconds, history = ex$history, profile = ex$history_profile)
}
load_recs <- function(id, ds) {
  nodes <- ds$nodes$karyotype
  recs <- list()
  f <- file.path(out_dir, "A0", paste0(id, ".rds"))
  if (file.exists(f)) recs$A0 <- rec_from_result(readRDS(f), "new Mac fit (diag)")
  else if (file.exists(f <- file.path(w11, "i1/bp_unset", paste0(id, ".rds")))) recs$A0 <- rec_from_fit(readRDS(f)$fit, nodes, "saved Mac fit (W1.1 I1)")
  else if (file.exists(f <- file.path(dry, "tbd_base/A0", paste0(id, ".rds")))) recs$A0 <- rec_from_result(readRDS(f), "saved Mac dry-run record (W1.2)")
  if (file.exists(f <- file.path(out_dir, "B7", paste0(id, ".rds")))) recs$B7 <- rec_from_result(readRDS(f), "new Mac fit (diag)")
  else if (file.exists(f <- file.path(w11, "opt/B7", paste0(id, ".rds")))) recs$B7 <- rec_from_fit(readRDS(f)$fit, nodes, "saved Mac fit (W1.1 check 3)")
  else if (file.exists(f <- file.path(dry, "tbd_var_A0/B7.A0", paste0(id, ".rds")))) recs$B7 <- rec_from_result(readRDS(f), "saved Mac dry-run record (W1.2)")
  for (v in c("B7b", "B7b_sd3")) if (file.exists(f <- file.path(out_dir, v, paste0(id, ".rds")))) recs[[v]] <- rec_from_result(readRDS(f), "new Mac fit (diag)")
  recs
}

# Expected t1 intensity of every state at a fit's mode, split into own growth and influx (the template's formula).
intensity_parts <- function(fit) {
  pr <- k$sparse_joint_problem(fit$data, fit$settings); td <- pr$tmb_data; po <- fit$posterior
  zeta <- po$zeta; g <- po$g; dt <- td$dt
  net <- (2 * exp(td$log_self) - 1) * exp(g)
  centre <- net[td$reference + 1L] * dt
  from <- td$edge_from + 1L; to <- td$edge_to + 1L
  term <- log(2) + td$edge_log_prob + g[from] + zeta[from] + log_phi1(net[to], net[from], dt)
  n <- length(zeta)
  own <- zeta + net * dt
  infl <- vapply(seq_len(n), function(j) if (any(to == j)) lse(term[to == j]) else -Inf, numeric(1))
  shift <- -centre + po$theta1
  total <- vapply(seq_len(n), function(j) lse(c(own[j], infl[j])), numeric(1)) + shift
  rb <- k$sparse_joint_rebuild(fit)
  check <- max(abs(total - as.numeric(rb$objective$report(rb$objective$env$par)$log_intensity1)))
  list(labels = pr$domain$labels, y0 = pr$domain$y0, y1 = pr$domain$y1, own = exp(own + shift), influx = exp(infl + shift),
       total = exp(total), check = check, td = td, domain = pr$domain)
}

# First-order prediction of the t1 shares within the domain under the TRUTH: true t0 abundances (f x depth), true division
# rates (dl_true_rate: background x driver), the kernel at the data's beta (5e-5), the closed form of the template.
truth_first_order <- function(ds, parts) {
  td <- parts$td; labels <- parts$labels
  b <- dl_true_rate(labels, ds$truth$centroids, ds$truth$wavelength, ds$truth$driver, ds$truth$abm_delta_t)
  nb <- ds$nodes$truth_rate[match(labels, ds$nodes$karyotype)]
  agree <- max(abs(b - nb), na.rm = TRUE)
  f0 <- ds$truth$frequency_t0[labels]; f0[is.na(f0)] <- 0
  n0 <- as.numeric(f0) * sum(ds$counts[, 1L])
  d <- (2 * exp(td$log_self) - 1) * b
  from <- td$edge_from + 1L; to <- td$edge_to + 1L
  dt <- td$dt
  infl_term <- 2 * exp(td$edge_log_prob) * b[from] * exp(log_phi1(d[to], d[from], dt)) * n0[from]
  infl <- vapply(seq_along(labels), function(j) sum(infl_term[to == j]), numeric(1))
  own <- exp(d * dt) * n0
  n1 <- own + infl
  f1 <- ds$truth$frequency_t1[labels]; f1[is.na(f1)] <- 0
  list(pred_share = n1 / sum(n1), true_share = as.numeric(f1) / sum(f1), obs_share = parts$y1 / sum(parts$y1), present = f0 > 0,
       own = own, infl = infl, rate_check = agree, true_t1_in_domain = sum(f1))
}

fits_rows <- list(); influx_rows <- list(); state_rows <- list(); frame_checks <- list()
for (id in ids) {
  ds <- readRDS(file.path(drv, "results/step1/datasets", paste0(id, ".rds")))
  truth <- stats::setNames(ds$nodes$truth_rate, ds$nodes$karyotype)
  present <- names(ds$truth$frequency_t0)[ds$truth$frequency_t0 > 0]
  counts <- ds$counts
  absent_t1_cells <- local({ dom <- k$sparse_joint_domain({ c <- counts; storage.mode(c) <- "integer"; c }, 0.01, 3, 5000, 1L, 8L)
    sum(dom$y1[!dom$labels %in% present]) })
  recs <- load_recs(id, ds)
  # The frames the new B7b / B7b_sd3 fits used against W1.2's Mac-written oracle file (written 15:25, after these fits).
  of <- file.path(study, "results/step1/frame/oracle", paste0(id, "__b7b.rds"))
  if (file.exists(of) && !is.null(recs$B7b$fit)) {
    ref <- k$sparse_joint_validate_prior_override(readRDS(of))
    used <- recs$B7b$fit$settings$initial_prior_override
    used3 <- recs$B7b_sd3$fit$settings$initial_prior_override
    frame_checks[[id]] <- data.frame(dataset_id = id, b7b_equals_file = isTRUE(all.equal(used, ref, tolerance = 0)),
      sd3_differs_only_in_sd = isTRUE(all.equal(used3[c("karyotype", "mean")], ref[c("karyotype", "mean")], tolerance = 0)),
      sd3_states = sum(used3$sd != ref$sd), stringsAsFactors = FALSE)
  }
  for (v in names(recs)) {
    r <- recs[[v]]; st <- r$states
    u <- bp_u(st$karyotype, ds$driver, 1L)
    fav <- st$major & u >= 1
    absent_fav <- fav & !st$karyotype %in% present
    free <- setdiff(names(r$scales), "interaction")
    moved <- max(abs(log(as.numeric(r$scales[free])) - log(0.01)))
    rcv <- bp_major_recovery(st, r$prediction, truth, ds$driver)
    o <- r$opt
    tied <- if (!is.null(r$profile) && nrow(r$profile) > 1) diff(range(r$profile$posterior_objective)) < 1e-8 * abs(mean(r$profile$posterior_objective)) else NA
    fits_rows[[length(fits_rows) + 1L]] <- data.frame(
      dataset_id = id, timing = ds$timing, label = ds$timepoint_label, depth = ds$depth_label, absent_t1_cells = absent_t1_cells,
      fit = v, source = r$source, code = r$code, nlminb = if (is.null(o$nlminb_message)) NA else o$nlminb_message,
      reasons = paste(o$reasons, collapse = "; "), scales_moved_log = round(moved, 4), projected_gradient = signif(o$projected_gradient, 3),
      min_eigen = signif(o$min_eigen, 3), objective = round(r$objective, 4), posterior_objective = round(r$posterior_objective, 4),
      seconds = round(r$seconds, 1), history = r$history, candidates_tied = tied,
      fav_majors = sum(fav), fav_count_t0 = sum(st$count_t0[fav]), fav_expected_t0 = round(sum(st$expected_t0[fav]), 4),
      absent_fav_majors = sum(absent_fav), absent_fav_count_t1 = paste(st$count_t1[absent_fav], collapse = "/"),
      absent_fav_expected_t0 = paste(signif(st$expected_t0[absent_fav], 3), collapse = "/"),
      recovery = round(rcv$major_recovery, 4), fit_diff = signif(rcv$fit_diff, 4), true_diff = signif(rcv$true_diff, 4), recovery_note = rcv$reason,
      stringsAsFactors = FALSE)
  }
  # Influx check: absent-at-t0 states with t1 cells.
  for (v in intersect(c("A0", "B7", "B7b", "B7b_sd3"), names(recs))) {
    fit <- recs[[v]]$fit
    if (is.null(fit)) next
    pp <- intensity_parts(fit)
    tr <- truth_first_order(ds, pp)
    sel <- !pp$labels %in% present & pp$y1 > 0
    if (!any(sel)) { influx_rows[[length(influx_rows) + 1L]] <- data.frame(dataset_id = id, fit = v, report_check = signif(pp$check, 3), rate_check = signif(tr$rate_check, 3), states = 0L, stringsAsFactors = FALSE); next }
    infl_rows <- data.frame(dataset_id = id, fit = v, karyotype = pp$labels[sel], major = seq_along(pp$labels)[sel] <= pp$domain$n_major,
                            y1 = pp$y1[sel], fitted_t1 = signif(pp$total[sel], 4), fitted_own = signif(pp$own[sel], 4), fitted_influx = signif(pp$influx[sel], 4),
                            influx_factor_needed = signif(pmax(pp$y1[sel] - pp$own[sel], 0) / pp$influx[sel], 4),
                            truth_pred_share = signif(tr$pred_share[sel], 4), true_share = signif(tr$true_share[sel], 4), obs_share = signif(tr$obs_share[sel], 4),
                            stringsAsFactors = FALSE)
    state_rows[[length(state_rows) + 1L]] <- infl_rows
    influx_rows[[length(influx_rows) + 1L]] <- data.frame(
      dataset_id = id, fit = v, report_check = signif(pp$check, 3), rate_check = signif(tr$rate_check, 3), states = sum(sel),
      y1_absent = sum(pp$y1[sel]), fitted_absent = signif(sum(pp$total[sel]), 4), fitted_own = signif(sum(pp$own[sel]), 4),
      fitted_influx = signif(sum(pp$influx[sel]), 4), y1_over_fitted = signif(sum(pp$y1[sel]) / sum(pp$total[sel]), 4),
      truth_pred_share_absent = signif(sum(tr$pred_share[sel]), 4), true_share_absent = signif(sum(tr$true_share[sel]), 4),
      obs_share_absent = signif(sum(tr$obs_share[sel]), 4), true_over_truthpred = signif(sum(tr$true_share[sel]) / sum(tr$pred_share[sel]), 4),
      truth_pred_vs_true_present_majors = signif(stats::cor(tr$pred_share[tr$present], tr$true_share[tr$present]), 4),
      true_t1_in_domain = signif(tr$true_t1_in_domain, 4), stringsAsFactors = FALSE)
  }
}
fits <- do.call(rbind, fits_rows); influx <- do.call(rbind, lapply(influx_rows, function(r) { for (n in setdiff(names(influx_rows[[which.max(vapply(influx_rows, ncol, 1L))]]), names(r))) r[[n]] <- NA; r })); states <- do.call(rbind, state_rows)
utils::write.table(fits, file.path(out_dir, "fits.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(influx, file.path(out_dir, "influx.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(states, file.path(out_dir, "influx_states.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
fc <- do.call(rbind, frame_checks); utils::write.table(fc, file.path(out_dir, "frame_checks.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
sink(file.path(out_dir, "summary.txt"))
print(fc, row.names = FALSE)
cat("W1.4a B7b diagnostic: EXPLORATORY, Mac fits, not a result.", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n\n")
options(width = 250)
print(fits[, c("dataset_id", "absent_t1_cells", "fit", "code", "nlminb", "scales_moved_log", "projected_gradient", "min_eigen", "seconds",
               "candidates_tied", "fav_expected_t0", "absent_fav_count_t1", "absent_fav_expected_t0", "recovery", "recovery_note")], row.names = FALSE)
cat("\n"); print(influx, row.names = FALSE)
sink()
cat(readLines(file.path(out_dir, "summary.txt")), sep = "\n")
