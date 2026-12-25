# Unit tests of the step-3 development analysis (brief W3.4s): every rule on toy data with a known answer,
# the exact quantile against brute-force enumeration and Monte Carlo, plus checks on stored step-1 records
# and values (development data only). Written by W3.4s (claude-opus-5-5). Light R, one process.
#
#   Rscript checks/unit_s3.R
# Output: checks/out_s3/unit_s3.txt and unit_s3.tsv (and the console).

file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (!length(file_arg)) file_arg <- paste0("--file=", normalizePath("checks/unit_s3.R"))
study <- normalizePath(file.path(dirname(normalizePath(sub("^--file=", "", file_arg[1L]))), ".."))
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"))
repo <- normalizePath(file.path(study, "..", ".."))
source(file.path(study, "R", "bp_measures.R"))
source(file.path(study, "R", "bp_analyse.R"))
source(file.path(study, "R", "s3_analyse.R"))
bp_source_drv(drv, repo)

out_dir <- file.path(study, "checks", "out_s3")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
log_lines <- character()
say <- function(...) { line <- paste0(...); cat(line, "\n"); log_lines <<- c(log_lines, line) }
results <- data.frame(test = character(), pass = logical(), detail = character(), stringsAsFactors = FALSE)
check <- function(name, cond, detail = "") {
  ok <- isTRUE(cond)
  results[nrow(results) + 1L, ] <<- list(name, ok, detail)
  say(sprintf("[%s] %s%s", if (ok) "PASS" else "FAIL", name, if (nzchar(detail)) paste0("  (", detail, ")") else ""))
}
near <- function(a, b, tol = 1e-12) length(a) == length(b) && isTRUE(all(abs(a - b) < tol))
say("unit_s3.R run at ", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"))

# ==== 1. Exact bootstrap quantile ===========================================================================

say("\n== 1. Exact quantile")
# 1a. Against brute-force enumeration of every resample (count vectors with multinomial probabilities),
# n = 1..8, values with ties, the whole distribution.
set.seed(20261206)
worst <- 0
for (n in 1:8) for (r in 1:4) {
  z <- round(stats::rnorm(n), 1)
  e <- s3_exact_distribution(z)
  b <- s3_bruteforce_distribution(z)
  d <- max(abs(vapply(e$value, function(v) sum(b$prob[b$value <= v + 1e-9]), numeric(1)) - e$cdf))
  worst <- max(worst, d)
}
check("exact CDF of the median = brute-force enumeration, n = 1..8, 4 draws each, with ties", worst < 1e-12, sprintf("max |diff| %.1e", worst))
qb_ok <- TRUE
for (n in 2:8) {
  z <- round(stats::rnorm(n), 2)
  b <- s3_bruteforce_distribution(z)
  for (p in c(0.025, 0.1, 0.5, 0.9, 0.975)) {
    qb <- b$value[which(b$cdf >= p - 1e-12)[1L]]
    qe <- s3_exact_quantile(z, p)
    if (!isTRUE(abs(qb - qe) < 1e-9)) qb_ok <- FALSE
  }
}
check("exact p-quantiles (p = 0.025, 0.1, 0.5, 0.9, 0.975) = brute force, n = 2..8", qb_ok)
check("1:15: 2.5% point is the 4th value, 97.5% the 12th; P(median <= 11) = 0.97455 (G3a)",
      near(s3_exact_quantile(1:15, c(0.025, 0.975)), c(4, 12)) && abs(s3_median_cdf(1:15, 11) - 0.97455) < 5e-6,
      sprintf("P = %.5f", s3_median_cdf(1:15, 11)))
check("1:14: [4, 11]", near(s3_exact_quantile(1:14, c(0.025, 0.975)), c(4, 11)))
check("one value: the interval is that value", near(s3_exact_quantile(3.2, c(0.025, 0.975)), c(3.2, 3.2)))
check("order does not matter", near(s3_exact_quantile(c(5, 1, 3, 2, 4, 9, 7, 8, 6, 10), c(0.025, 0.975)),
                                    s3_exact_quantile(1:10, c(0.025, 0.975))))

# 1b. Against W3.1's function (probes/code/p0_k0c_emulate.R, the function only; G3a checked it), n = 10..15.
src <- parse(file.path(study, "step3", "design", "probes", "code", "p0_k0c_emulate.R"))
w31 <- new.env()
for (ex in src) if (is.call(ex) && identical(ex[[1L]], as.name("<-")) && identical(ex[[2L]], as.name("exact_median_q"))) eval(ex, w31)
same <- TRUE
for (n in 10:15) for (r in 1:5) {
  z <- round(stats::rnorm(n, 0.1, 0.2), 3)
  for (p in c(0.025, 0.975)) if (!isTRUE(abs(w31$exact_median_q(z, p) - s3_exact_quantile(z, p)) < 1e-12)) same <- FALSE
}
check("equal to W3.1's exact_median_q() for n = 10..15 (5 draws each, both bounds)", same)

# 1c. Monte Carlo, n = 10..15: 200,000 resamples each; at the exact 2.5% (97.5%) point the Monte Carlo
# P(median <= q) is >= p and P(median < q) < p, within 4 Monte Carlo standard errors; the Monte Carlo
# quantile is reported.
mc_ok <- TRUE
mc_detail <- character()
for (n in 10:15) {
  z <- sort(round(stats::rnorm(n, 0.1, 0.2), 3))
  d <- matrix(sample.int(n, n * 200000L, replace = TRUE), ncol = n)
  med <- matrixStats::rowMedians(matrix(z[d], ncol = n))
  for (p in c(0.025, 0.975)) {
    q <- s3_exact_quantile(z, p)
    se <- sqrt(p * (1 - p) / length(med))
    le <- mean(med <= q + 1e-12); lt <- mean(med < q - 1e-12)
    ok <- le >= p - 4 * se && lt <= p + 4 * se
    qmc <- as.numeric(stats::quantile(med, p, type = 1))
    if (!ok) mc_ok <- FALSE
    mc_detail <- c(mc_detail, sprintf("n=%d p=%.3f exact %.3f MC %.3f%s", n, p, q, qmc, if (abs(q - qmc) > 1e-9) "*" else ""))
    # also the exact CDF at q against Monte Carlo
    if (abs(s3_median_cdf(z, q) - le) > 4 * sqrt(le * (1 - le) / length(med)) + 1e-9) mc_ok <- FALSE
  }
}
check("Monte Carlo (200,000 draws), n = 10..15: exact points and CDF within 4 SE", mc_ok, paste(mc_detail, collapse = "; "))

# 1d. Missing landscapes: left out first and counted.
lv <- stats::setNames(c(0.1, NA, 0.3, 0.2, NA, 0.5, 0.4, 0.6, 0.7, 0.8, 0.9, 1.0), sprintf("L%02d", 1:12))
ec <- s3_exact_cell(lv)
check("missing landscapes left out and counted: n = 10, n_missing = 2, interval of the 10 values",
      ec$n_landscapes == 10 && ec$n_missing == 2 && near(c(ec$ci_low, ec$ci_high), s3_exact_quantile(lv[!is.na(lv)], c(0.025, 0.975))) &&
        near(ec$median, stats::median(lv, na.rm = TRUE)) && ec$enough)
ec9 <- s3_exact_cell(lv[1:11])
check("9 landscapes with a value: not enough (status 'not evaluable' in rules)", ec9$n_landscapes == 9 && !ec9$enough)
b_ref <- bp_boot_median(unname(lv[!is.na(lv)]))
check("fixed-seed bootstrap beside = step 1's bp_boot_median() on the same values (seed 20261205)",
      near(c(ec$seed_ci_low, ec$seed_ci_high), c(b_ref$ci_low, b_ref$ci_high)))
check("share above 1.5 counted on the landscapes with a value", near(s3_exact_cell(c(1, 1.6, NA, 2, rep(1, 7)))$share_above, 2 / 10))

# ==== 2. A constructed development world ===================================================================

say("\n== 2. Criteria on a constructed world")
L <- sprintf("L%02d", 1:15)
make_info <- function(n_land = 15) {
  rows <- list()
  for (l in L[seq_len(n_land)]) {
    for (tm in c("a", "b")) for (ts in c("P-A", "P-B")) for (e in c(1.1, 1.3, 2))
      rows[[length(rows) + 1L]] <- data.frame(dataset_id = paste(l, tm, ts, e, sep = "_"), set = "TB-D", landscape_id = l, timing = tm,
                                              effect = e, role = "driver", test = ts, interval = 50, scenario = NA_character_,
                                              scenario_class = NA_character_, stringsAsFactors = FALSE)
    for (tm in c("a", "b")) rows[[length(rows) + 1L]] <- data.frame(dataset_id = paste(l, tm, "ctl", sep = "_"), set = "TB-D", landscape_id = l,
                                                                     timing = tm, effect = NA_real_, role = "control", test = NA_character_,
                                                                     interval = if (tm == "b") 10 else 100, scenario = NA_character_,
                                                                     scenario_class = NA_character_, stringsAsFactors = FALSE)
  }
  for (l in L[1:12]) for (sc in c("typical_500_700_360d", "sparse_200_200_180d", "short_500_700_30d", "short_500_700_60d"))
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = paste(l, sc, sep = "_"), set = "TB-O", landscape_id = l, timing = NA_character_,
                                            effect = NA_real_, role = "control", test = NA_character_, interval = 30, scenario = sc,
                                            scenario_class = if (grepl("^short", sc)) "stress" else "core", stringsAsFactors = FALSE)
  out <- do.call(rbind, rows)
  out$driver_chr <- ifelse(out$role == "driver", "3", NA_character_)
  out
}
info <- make_info()
lidx <- function(ids) match(info$landscape_id[match(ids, info$dataset_id)], L)
drv_ids <- info$dataset_id[info$role == "driver"]
all_ids <- info$dataset_id
score_m <- c(paste0("rmse_d", 0:2), "spearman_d0", paste0("coverage95_d", 0:2), paste0("edge_sign_accuracy_d", 0:2), "edge_rmse_rel_zero_d1")
score_base <- c(1, 1, 1, 0.5, 0.9, 0.9, 0.9, 0.8, 0.8, 0.8, 1)
vrow <- function(ids, label, measure, value) data.frame(dataset_id = ids, label = label, measure = measure, value = value, n = NA_real_,
                                                         stringsAsFactors = FALSE)
# A label's values: driver measures `drv_fun(ids)` on driver data sets; scores = the base on every data set.
label_values <- function(label, drv_fun, ids_all = all_ids) {
  out <- list()
  for (m in c("major_recovery", "driver_part_all", "m1_all")) out[[m]] <- vrow(drv_ids, label, m, drv_fun(drv_ids, m))
  for (j in seq_along(score_m)) out[[score_m[j]]] <- vrow(ids_all, label, score_m[j], score_base[j])
  do.call(rbind, out)
}
spread <- function(ids) 0.01 * (lidx(ids) - 8)          # -0.07 .. +0.07 by landscape: an interval of width ~0.07
world <- function() {
  v <- list(label_values("A0", function(ids, m) rep(0.5, length(ids))),
            label_values("A1", function(ids, m) rep(0.9, length(ids)), drv_ids),
            label_values("B7b@A0", function(ids, m) rep(0.9, length(ids)), drv_ids),
            label_values("B7@A0", function(ids, m) rep(0.9, length(ids)), drv_ids))
  for (f in c("K0a", "K0b", "K0c")) {
    v[[length(v) + 1L]] <- label_values(paste0(f, "@A0"), function(ids, m) 0.7 + spread(ids))
    v[[length(v) + 1L]] <- label_values(paste0(f, "@B7b"), function(ids, m) rep(0.9, length(ids)), drv_ids)
    v[[length(v) + 1L]] <- label_values(paste0(f, "@B7"), function(ids, m) rep(0.9, length(ids)), drv_ids)
  }
  for (f in c("K1a", "K1a_wide")) {
    v[[length(v) + 1L]] <- label_values(paste0(f, "@A0"), function(ids, m) 0.7 + spread(ids))
    v[[length(v) + 1L]] <- label_values(paste0(f, "@A1"), function(ids, m) rep(0.9, length(ids)), drv_ids)
  }
  v[[length(v) + 1L]] <- label_values("A0s", function(ids, m) rep(0.5, length(ids)))
  values <- do.call(rbind, v)
  labs <- unique(values$label)
  fits <- do.call(rbind, lapply(labs, function(l) {
    ids <- unique(values$dataset_id[values$label == l])
    data.frame(dataset_id = ids, label = l, fit_label = l, kind = "plain", available = TRUE, status = "ok", failed = FALSE, fail_reason = "ok",
               b8_nan_average = FALSE, convergence = 0L, code1 = FALSE, seconds = 10, history = 100, history_key = "100 div",
               base_label = NA_character_, history_key_base = NA_character_, history_tied = FALSE, history_switch = NA,
               initial_state = "balance", cpu_model = "cpu", host = "h", build_hash = "b", so_hash = "s", stringsAsFactors = FALSE)
  }))
  list(values = values, fits = fits)
}
setv <- function(w, label, measure, ids, value) {
  i <- w$values$label == label & w$values$measure == measure & w$values$dataset_id %in% ids
  w$values$value[i] <- if (is.function(value)) value(w$values$dataset_id[i]) else value
  w
}
crit <- function(w, form, code0 = FALSE) {
  ctx <- s3_context(info, w$values, w$fits, s3_rules, code0)
  s3_form_criteria(ctx, s3_forms[s3_forms$form == form, ])
}
ids_of <- function(tm = NULL, ts = NULL, e = NULL, role = "driver") {
  x <- info[info$role %in% role & info$set == "TB-D", , drop = FALSE]
  if (!is.null(tm)) x <- x[x$timing %in% tm, ]
  if (!is.null(ts)) x <- x[x$test %in% ts, ]
  if (!is.null(e)) x <- x[x$effect %in% e, ]
  x$dataset_id
}
w0 <- world()
for (f in s3_forms$form) {
  fc <- crit(w0, f)
  check(sprintf("baseline world: %s passes 8.3 (conditions 1-3) and N-a..N-d", f),
        fc$summary$pass_8.3 && fc$summary$N_all && near(fc$summary$gain, 0.2, 1e-9),
        sprintf("gain %.3f [%.3f, %.3f]", fc$summary$gain, fc$summary$gain_ci_low, fc$summary$gain_ci_high))
}

# 2a. G-a pass and fail.
w <- setv(w0, "K1a@A0", "major_recovery", ids_of("a", "P-A", c(1.3, 2)), function(ids) 0.5 + 0.09 + spread(ids))
s <- crit(w, "K1a")$summary
check("G-a fails at a gain of 0.09 (median below 0.10)", !s$c1 && s$c1_status == "fail" && near(s$gain, 0.09, 1e-9))
w <- setv(w0, "K1a@A0", "major_recovery", ids_of("a", "P-A", c(1.3, 2)), function(ids) 0.5 + 0.10 + spread(ids))
s <- crit(w, "K1a")$summary
check("G-a passes at a gain of exactly 0.10 with the interval above 0", s$c1 && near(s$gain, 0.10, 1e-9))
w <- setv(w0, "K1a@A0", "major_recovery", ids_of("a", "P-A", c(1.3, 2)), function(ids) 0.5 + ifelse(lidx(ids) <= 7, -0.5, 0.12))
s <- crit(w, "K1a")$summary
check("G-a fails when the median is 0.12 but the exact 2.5% point is below 0", !s$c1 && s$gain_ci_low < 0,
      sprintf("%.3f [%.3f, %.3f]", s$gain, s$gain_ci_low, s$gain_ci_high))
w <- setv(w0, "K1a@A0", "major_recovery", ids_of("a", "P-A", c(1.3, 2))[lidx(ids_of("a", "P-A", c(1.3, 2))) > 9], NA)
s <- crit(w, "K1a")$summary
check("G-a with 9 landscapes: not evaluable = not passed", !s$c1 && s$c1_status == "not evaluable" && s$gain_n == 9)
w <- setv(w0, "K1a@A0", "major_recovery", ids_of("a", "P-A", c(1.3)), function(ids) 0.5 + 0.30 + spread(ids))
w <- setv(w, "K1a@A0", "major_recovery", ids_of("a", "P-A", c(2)), function(ids) 0.5 + 0.10 + spread(ids))
s <- crit(w, "K1a")$summary
check("G-a pools x1.3 and x2 per landscape (mean of the two effects): gain 0.20", near(s$gain, 0.20, 1e-9))

# 2b. G-c pass and fail.
w <- setv(w0, "K0a@A0", "m1_all", ids_of("b", "P-A", 2), function(ids) 0.5 + 0.09 + spread(ids))
s <- crit(w, "K0a")$summary
check("G-c fails at 0.09 in b x2 P-A", !s$c1 && near(s$gain, 0.09, 1e-9))
w <- setv(w0, "K0a@A0", "m1_all", ids_of("a", "P-B", 1.1), function(ids) 0.5 - 0.2 + spread(ids))
fc <- crit(w, "K0a")
check("G-c fails on a paired loss with the interval below 0 in another primary test (a x1.1 P-B)",
      !fc$summary$c1 && any(fc$rows$criterion == "G-c" & fc$rows$part == "no loss" & fc$rows$status == "fail" & fc$rows$timing == "a" &
                             fc$rows$effect == "1.1" & fc$rows$cell == "P-B"))
w <- setv(w0, "K0a@A0", "m1_all", ids_of("a", "P-B", 1.1), function(ids) 0.5 + ifelse(lidx(ids) <= 8, -0.3, 0.1))
fc <- crit(w, "K0a")
check("G-c: a loss whose interval reaches 0 is not a loss (median -0.3, ci_high > 0)", fc$summary$c1)
w <- setv(w0, "K0a@A0", "m1_all", ids_of("b", "P-B", 1.3)[lidx(ids_of("b", "P-B", 1.3)) > 9], NA)
s <- crit(w, "K0a")$summary
check("G-c: one primary test with 9 landscapes makes G-c not evaluable = not passed", !s$c1 && s$c1_status == "not evaluable")
w <- setv(w0, "K0a@A0", "major_recovery", ids_of(), 0.2)
s <- crit(w, "K0a")$summary
check("G-c reads M1_all, not major-level recovery (a loss there does not fail condition 1)", s$c1)

# 2c. 8.3 condition 2.
w <- setv(w0, "K0b@B7b", "major_recovery", ids_of("b", "P-A", c(1.3, 2)), function(ids) 0.9 - 0.02 + spread(ids))
check("8.3-2 passes at a median of -0.02 under B7b", crit(w, "K0b")$summary$c2)
w <- setv(w0, "K0b@B7b", "major_recovery", ids_of("b", "P-A", c(1.3, 2)), function(ids) 0.9 - 0.04 + spread(ids))
check("8.3-2 fails at -0.04 in timing b, major-level recovery", !crit(w, "K0b")$summary$c2)
w <- setv(w0, "K1a@A1", "driver_part_all", ids_of("a", "P-A", c(1.3, 2)), function(ids) 0.9 - 0.04 + spread(ids))
check("8.3-2 for P1 reads (form + A1) - A1: -0.04 on the driver part fails", !crit(w, "K1a")$summary$c2)
w <- setv(w0, "K0b@B7", "major_recovery", ids_of("b", "P-A", c(1.3, 2)), function(ids) 0.9 - 0.20)
fc <- crit(w, "K0b")
check("8.3-2 under B7 is reported beside and does not decide (a fail there leaves the form passing)",
      fc$summary$pass_8.3 && any(fc$rows$criterion == "8.3-2 under B7 (beside)" & fc$rows$status == "fail" & !fc$rows$decides))

# 2d. 8.3 condition 3: overshoot.
w <- setv(w0, "K0c@B7b", "major_recovery", ids_of("a", "P-A", 2), 1.10)
check("8.3-3 passes at a median level of 1.10", crit(w, "K0c")$summary$c3)
w <- setv(w0, "K0c@B7b", "major_recovery", ids_of("a", "P-A", 2), 1.20)
fc <- crit(w, "K0c")
check("8.3-3 fails at a median level of 1.20 in one cell (a x2 P-A)", !fc$summary$c3 &&
        any(fc$rows$criterion == "8.3-3" & fc$rows$status == "fail" & fc$rows$timing == "a" & fc$rows$effect == "2"))
w <- setv(w0, "K0c@B7b", "driver_part_all", ids_of("b", "P-B", 1.1), function(ids) ifelse(lidx(ids) <= 3, 1.6, 1.0))
fc <- crit(w, "K0c")
r <- fc$rows[fc$rows$criterion == "8.3-3" & fc$rows$timing == "b" & fc$rows$effect == "1.1" & fc$rows$cell == "P-B" & fc$rows$measure == "driver_part_all", ]
check("overshoot share: 3 of 15 landscapes above 1.5 = 0.20 passes", fc$summary$c3 && near(r$share_above_1.5, 0.2))
w <- setv(w0, "K0c@B7b", "driver_part_all", ids_of("b", "P-B", 1.1), function(ids) ifelse(lidx(ids) <= 4, 1.6, 1.0))
fc <- crit(w, "K0c")
r <- fc$rows[fc$rows$criterion == "8.3-3" & fc$rows$timing == "b" & fc$rows$effect == "1.1" & fc$rows$cell == "P-B" & fc$rows$measure == "driver_part_all", ]
check("overshoot share: 4 of 15 (0.267) fails while the median (1.0) is fine", !fc$summary$c3 && near(r$share_above_1.5, 4 / 15) && near(r$median, 1))
w <- setv(w0, "K0c@B7b", "major_recovery", ids_of("a", "P-B", 1.1)[lidx(ids_of("a", "P-B", 1.1)) > 9], NA)
fc <- crit(w, "K0c")
check("8.3-3: a cell with 9 landscapes is not evaluable = not passed", !fc$summary$c3 &&
        any(fc$rows$criterion == "8.3-3" & fc$rows$status == "not evaluable" & fc$rows$decides))
w <- setv(w0, "K0c@B7b", "major_recovery", ids_of("a", "P-A", c(1.3, 2)), 1.14)
check("8.3-3: 1.14 everywhere in a x1.3 and x2 passes (threshold 1.15)", crit(w, "K0c")$summary$c3)

# 2e. N-a.
w <- setv(w0, "K1a@A0", "rmse_d1", info$dataset_id[info$set == "TB-O" & info$scenario_class == "core"], 1.03)
check("N-a fails at an RMSE ratio of 1.03 at d1 on TB-O core", !crit(w, "K1a")$summary$N_a)
w <- setv(w0, "K1a@A0", "rmse_d1", info$dataset_id[info$set == "TB-O" & info$scenario_class == "core"], 1.02)
check("N-a passes at an RMSE ratio of exactly 1.02", crit(w, "K1a")$summary$N_a)
w <- setv(w0, "K1a@A0", "rmse_d0", info$dataset_id[info$set == "TB-O" & info$scenario_class == "stress"], 1.5)
check("N-a reads core scenarios only (1.5 on stress short scenarios does not fail N-a)", crit(w, "K1a")$summary$N_a)
w <- setv(w0, "K1a@A0", "spearman_d0", info$dataset_id[info$set == "TB-O" & info$scenario_class == "core"], 0.5 - 0.02)
check("N-a fails when Spearman at d0 drops by 0.02", !crit(w, "K1a")$summary$N_a)
w <- setv(w0, "K1a@A0", "coverage95_d2", info$dataset_id[info$set == "TB-O" & info$scenario_class == "core"], 0.9 - 0.03)
check("N-a fails when coverage at d2 drops by 0.03", !crit(w, "K1a")$summary$N_a)
w <- setv(w0, "K1a@A0", "coverage95_d2", info$dataset_id[info$set == "TB-O" & info$scenario_class == "core"], 0.9 - 0.02)
check("N-a passes when coverage drops by exactly 0.02", crit(w, "K1a")$summary$N_a)

# 2f. N-b.
w <- setv(w0, "K1a_wide@A0", "rmse_d0", ids_of("b", role = "control"), 1.03)
check("N-b fails at an RMSE ratio of 1.03 on TB-D controls with an interval <= 14 d", !crit(w, "K1a_wide")$summary$N_b)
w <- setv(w0, "K1a_wide@A0", "rmse_d0", ids_of("a", role = "control"), 1.03)
fc <- crit(w, "K1a_wide")
check("N-b ignores controls with an interval > 14 d (timing a controls, 100 d)", fc$summary$N_b)
w <- setv(w0, "K1a_wide@A0", "edge_sign_accuracy_d1", info$dataset_id[info$scenario %in% "short_500_700_60d"], 0.8 - 0.02)
check("N-b fails when sign accuracy of one-step pairs drops by 0.02 on short_60d", !crit(w, "K1a_wide")$summary$N_b)
info_save <- info
info <- info[!(info$scenario %in% "short_500_700_30d"), ]
check("N-b with a short scenario missing: not evaluable = not passed", !crit(w0, "K1a_wide")$summary$N_b)
info <- info_save

# 2g. N-c.
w <- w0
i <- which(w$fits$label == "K1a@A0" & w$fits$dataset_id == ids_of("a", "P-A", 2)[1])
w$fits$failed[i] <- TRUE; w$fits$fail_reason[i] <- "error"
w$values <- w$values[!(w$values$label == "K1a@A0" & w$values$dataset_id == ids_of("a", "P-A", 2)[1]), ]
fc <- crit(w, "K1a")
check("a failed fit: its pairs drop out (n_pairs 29 of 30 in the G-a cell) and N-c fails (one more failed fit)",
      !fc$summary$N_c && fc$rows$n_pairs[fc$rows$criterion == "G-a"] == 29 && fc$summary$c1)
w <- w0
k <- which(w$fits$label == "K1a@A0")
w$fits$convergence[k[seq_len(ceiling(0.06 * length(k)))]] <- 1L
check("N-c fails when the code-1 share is 0.06 above the default's", !crit(w, "K1a")$summary$N_c)
w <- w0
w$fits$convergence[k[seq_len(floor(0.05 * length(k)))]] <- 1L
check("N-c passes at a code-1 share at most 0.05 above", crit(w, "K1a")$summary$N_c)
w <- w0; w$fits$seconds[k] <- 25
check("N-c fails when the median time is 2.5 times the default's", !crit(w, "K1a")$summary$N_c)
w <- w0; w$fits$seconds[k] <- 20
check("N-c passes at exactly twice", crit(w, "K1a")$summary$N_c)
# Tao 2026-12-06 (choice b): for K0c only, the median-seconds part of N-c is reported and does not decide.
kc <- which(w0$fits$label == "K0c@A0")
w <- w0; w$fits$seconds[kc] <- 30
fc <- crit(w, "K0c"); tr <- fc$rows[fc$rows$criterion == "N-c" & fc$rows$part == "median seconds", ]
check("K0c (b): median time 3 times the default's: the time row fails, is marked not deciding, and N-c passes",
      length(kc) > 0 && nrow(tr) == 1 && !tr$pass && !tr$decides && fc$summary$N_c)
w <- w0; w$fits$seconds[kc] <- 30; i <- kc[1]
w$fits$failed[i] <- TRUE; w$fits$fail_reason[i] <- "error"
w$values <- w$values[!(w$values$label == "K0c@A0" & w$values$dataset_id == w$fits$dataset_id[i]), ]
check("K0c (b): failed fits still decide N-c (one more failed fit fails N-c)", !crit(w, "K0c")$summary$N_c)
w <- w0; w$fits$seconds[k] <- 30
fc <- crit(w, "K1a"); tr <- fc$rows[fc$rows$criterion == "N-c" & fc$rows$part == "median seconds", ]
check("(b) applies to K0c only: K1a's time row still decides and fails N-c at 3 times", tr$decides && !fc$summary$N_c)

# 2h. N-d (P0 only).
w <- setv(w0, "K0a@A0", "edge_rmse_rel_zero_d1", ids_of(role = "control"), 1.03)
check("N-d fails at an edge RMSE ratio of 1.03 at d1 on TB-D controls", !crit(w, "K0a")$summary$N_d)
w <- setv(w0, "K0a@A0", "edge_rmse_rel_zero_d1", info$dataset_id[info$set == "TB-O" & info$scenario_class == "core"], 1.03)
check("N-d fails at 1.03 on TB-O core", !crit(w, "K0a")$summary$N_d)
w <- setv(w0, "K1a@A0", "edge_rmse_rel_zero_d1", ids_of(role = "control"), 1.5)
check("N-d does not apply to a P1 form", is.na(crit(w, "K1a")$summary$N_d) && crit(w, "K1a")$summary$N_all)

# ==== 3. The choice within a place (8.2) and the tightening ===================================================

say("\n== 3. Choice within a place")
sm <- function(form, place, order, gain, p83 = TRUE, N = TRUE, mcmc = "not required")
  data.frame(form = form, place = place, order = order, gain = gain, pass_8.3 = p83, N_all = N, mcmc = mcmc, stringsAsFactors = FALSE)
ch <- s3_choice(rbind(sm("K0a", "P0", 1, 0.30, N = FALSE), sm("K0b", "P0", 2, 0.20), sm("K0c", "P0", 3, 0.25, N = FALSE)))
check("tightening: K0a (0.30) fails N, K0b (0.20) passes N -> K0b chosen", identical(ch$chosen, "K0b"))
ch <- s3_choice(rbind(sm("K0a", "P0", 1, 0.30, N = FALSE), sm("K0b", "P0", 2, 0.20, N = FALSE)))
check("tightening: no eligible form passes N -> the largest gain (K0a)", identical(ch$chosen, "K0a") && grepl("no eligible form passes", ch$reason))
ch <- s3_choice(rbind(sm("K0a", "P0", 1, 0.30, N = FALSE), sm("K0c", "P0", 3, 0.40, p83 = FALSE, N = TRUE)))
check("tightening: a form failing 8.3 that passes N does not block (K0a chosen)", identical(ch$chosen, "K0a"))
ch <- s3_choice(rbind(sm("K0a", "P0", 1, 0.150), sm("K0b", "P0", 2, 0.155)))
check("tie within 0.01: the simpler form (K0a, 0.150) beats K0b (0.155)", identical(ch$chosen, "K0a"))
ch <- s3_choice(rbind(sm("K0a", "P0", 1, 0.150), sm("K0b", "P0", 2, 0.160)))
check("tie at exactly 0.01: the simpler form wins", identical(ch$chosen, "K0a"))
ch <- s3_choice(rbind(sm("K0a", "P0", 1, 0.15), sm("K0b", "P0", 2, 0.17)))
check("no tie (0.02 apart): the larger gain (K0b)", identical(ch$chosen, "K0b"))
ch <- s3_choice(rbind(sm("K1a", "P1", 1, 0.12, p83 = FALSE), sm("K1a_wide", "P1", 2, 0.2, p83 = FALSE)))
check("no form passes 8.3: the place closes (P1-7)", is.na(ch$chosen) && grepl("closes", ch$reason))
ch <- s3_choice(rbind(sm("K0a", "P0", 1, 0.30, mcmc = "fail"), sm("K0b", "P0", 2, 0.20)))
check("K0a failing its MCMC check is not eligible", identical(ch$chosen, "K0b"))
ch <- s3_choice(rbind(sm("K0a", "P0", 1, 0.30, mcmc = "pending"), sm("K0b", "P0", 2, 0.20)))
check("K0a with the MCMC check pending stays eligible; the choice is marked provisional", identical(ch$chosen, "K0a") && ch$provisional)
ch <- s3_choice(rbind(sm("K0a", "P0", 1, 0.30, mcmc = "not runnable"), sm("K0b", "P0", 2, 0.20)))
check("K0a with the MCMC check not runnable stays eligible, not provisional", identical(ch$chosen, "K0a") && !ch$provisional)
ch <- s3_choice(rbind(sm("K0a", "P0", 1, 0.2), sm("K1a", "P1", 1, 0.15), sm("K1a_wide", "P1", 2, 0.5)))
check("one choice per place (P0 K0a, P1 K1a_wide)", identical(ch$chosen, c("K0a", "K1a_wide")))

# A0s reported beside, deciding nothing.
w <- setv(w0, "A0s", "m1_all", ids_of(), 0.95)
w <- setv(w, "A0s", "major_recovery", ids_of(), 0.95)
ctx <- s3_context(info, w$values, w$fits)
a0r <- s3_a0s_beside(ctx, unique(w$fits$label))
summ <- do.call(rbind, lapply(s3_forms$form, function(f) s3_form_criteria(ctx, s3_forms[s3_forms$form == f, ])$summary))
check("A0s beside: rows for A0s vs A0 (G-c, G-a, G-b) and every form vs A0s, none deciding",
      all(!a0r$decides) && any(a0r$form == "A0s" & a0r$criterion == "G-c") && any(a0r$form == "K0a" & a0r$comparator == "A0s") &&
        near(a0r$median[a0r$form == "A0s" & a0r$criterion == "G-c" & a0r$part == "gain b x2 P-A"], 0.45, 1e-9))
check("A0s gaining 0.45 changes no form's verdict (all still pass 8.3)", all(summ$pass_8.3))

# ==== 4. K0c: gains, T, readings ==============================================================================

say("\n== 4. K0c")
C <- s3_rules$k0c_C
check("C = (log 0.01)^2 / (2 * 1.5^2) = 4.712798", abs(C - 4.712798) < 1e-6)
mk_k0c_raw <- function(V0, stages, path_ok = 3) {
  path <- lapply(0:3, function(s) if (s <= path_ok) list(S = if (s) seq_len(s) else integer(), V = NA, status = "ok", seconds = 10 + s,
                                                          prediction = NULL, extract = NULL) else list(status = "not reached"))
  path[[1L]]$V <- V0
  list(status = "ok", forms = list(k0c_stages = stages, k0c_path = path))
}
# Stage 1: candidates 1, 2, 3 with V 98, 99, 100 (V0 = 100): gains 2 + C, 1 + C, C; chosen 1. Stage 2: from V = 98,
# candidates V 97.5 (gain 0.5), 99; stage 3: V 97.4 (gain 0.1).
st <- data.frame(stage = c(1, 1, 1, 2, 2, 2, 3, 3, 3), S_before = c("", "", "", "1", "1", "1", "1;2", "1;2", "1;2"),
                 candidate = c(1, 2, 3, 2, 3, 4, 3, 4, 5), V = c(98, 99, 100, 97.5, 99, 98.5, 97.4, 99, 98),
                 eligible = TRUE, chosen = c(TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE),
                 seconds = 5, min_eigen = 0.01, status = "ok")
st$G <- c(100 - st$V[1:3] + C, 98 - st$V[4:6], 97.5 - st$V[7:9])
raw <- mk_k0c_raw(100, st)
sm <- s3_k0c_summary(raw)
check("K0c gains recomputed from the V's: g = (2 + C, 0.5, 0.1), C only at stage 1", near(sm$g, c(2 + C, 0.5, 0.1), 1e-9) && !any(sm$g_mismatch),
      paste(sprintf("%.4f", sm$g), collapse = ", "))
check("K0c reading: T = 0 -> S3; T = 0.3 -> S2; T = 1 -> S1; T = 10 -> S0",
      s3_k0c_reading(sm$g, sm$eligible_any, 0) == 3 && s3_k0c_reading(sm$g, sm$eligible_any, 0.3) == 2 &&
        s3_k0c_reading(sm$g, sm$eligible_any, 1) == 1 && s3_k0c_reading(sm$g, sm$eligible_any, 10) == 0)
check("K0c reading: g equal to T does not move (strictly greater)", s3_k0c_reading(c(2, 1, 1), c(TRUE, TRUE, TRUE), 2) == 0)
st2 <- st; st2$eligible[st2$stage == 2] <- FALSE; st2$chosen[st2$stage == 2] <- FALSE; st2 <- st2[st2$stage <= 2, ]
sm2 <- s3_k0c_summary(mk_k0c_raw(100, st2, path_ok = 1))
check("K0c: a stage without an eligible candidate ends the path (T = 0 -> S1)", s3_k0c_reading(sm2$g, sm2$eligible_any, 0) == 1 && !sm2$run[3])
st3 <- st; st3$G[1] <- st3$G[1] + 0.5
check("K0c: a stored gain that differs from the V's is flagged", s3_k0c_summary(mk_k0c_raw(100, st3))$g_mismatch[1])
st4 <- st; st4$min_eigen[2] <- 1e-3
check("K0c: a stored eligibility against min_eigen < 2e-3 is flagged", s3_k0c_summary(mk_k0c_raw(100, st4))$eligible_mismatch[1] == 1)
st5 <- st; st5$eligible[1:3] <- FALSE; st5$chosen[1:3] <- FALSE
check("K0c G1 = -Inf when no stage-1 candidate is eligible", s3_k0c_g1(s3_k0c_summary(mk_k0c_raw(100, st5))) == -Inf)
# W3.3b m2: k* recomputed from the gains, the stored `chosen` flag checked against it.
stw <- st; stw$chosen[1:3] <- c(FALSE, TRUE, FALSE)                    # flag on candidate 2 (gain 1 + C), k* = candidate 1 (2 + C)
smw <- s3_k0c_summary(mk_k0c_raw(100, stw))
check("m2: a flag on the wrong candidate: chosen_mismatch at stage 1; g_1 is k*'s gain (2 + C), not the flagged one's",
      smw$chosen_mismatch[1] && near(smw$g[1], 2 + C, 1e-9) && smw$chosen[1] == "1")
st0 <- st; st0$chosen[1:3] <- FALSE
sm0 <- s3_k0c_summary(mk_k0c_raw(100, st0))
check("m2: no flag in a stage with eligible candidates: chosen_mismatch, and the stage still reads k* (no silent 'no eligible')",
      sm0$chosen_mismatch[1] && sm0$eligible_any[1] && near(sm0$g[1], 2 + C, 1e-9))
st2f <- st; st2f$chosen[1:3] <- c(TRUE, TRUE, FALSE)
check("m2: two flags in a stage: chosen_mismatch", s3_k0c_summary(mk_k0c_raw(100, st2f))$chosen_mismatch[1])
check("m2: the correct single flag: no chosen_mismatch at any stage", !any(s3_k0c_summary(mk_k0c_raw(100, st))$chosen_mismatch))
stne <- st5; stne$chosen[1] <- TRUE
check("m2: a flag where no candidate is eligible: chosen_mismatch", s3_k0c_summary(mk_k0c_raw(100, stne))$chosen_mismatch[1])
# T from G1: 96 values.
g1 <- c(rep(-1, 86), 0.5, 1.5, 2.5, 3.5, 3.6, 4.5, 4.6, 7, 9, 12)   # above 3: 7; above 4: 5; above 5: 3
th <- s3_k0c_threshold(g1)
check("K0c T: at most 4 of 96 above T -> T = 5 (above 4: 5 data sets, above 5: 3)", th$calibratable && th$T == 5 && th$allowed == 4)
g1b <- c(rep(-Inf, 90), 0.2, 0.4, 0.6, 0.8, 1.2, 11)
check("K0c T: 6 above 0, 2 above 1 -> T = 1; -Inf (no eligible candidate) counts as no move",
      s3_k0c_threshold(g1b)$T == 1)
check("K0c T: exactly 4 above 0 -> T = 0", s3_k0c_threshold(c(rep(0, 92), 1, 2, 3, 4))$T == 0)
check("K0c T: G1 exactly equal to a grid value is not above it (five at 1: T = 1, not 2)", s3_k0c_threshold(c(rep(0, 91), 1, 1, 1, 1, 1))$T == 1)
th <- s3_k0c_threshold(c(rep(0, 91), 11, 12, 13, 14, 15))
check("K0c not calibratable when T = 10 leaves 5 of 96 above", !th$calibratable && is.na(th$T))
# Calibration from records.
recs <- list()
for (i in 1:96) {
  # Stage 1 only: candidate 1 has gain G1, candidates 2 and 3 have G1 - 1 and G1 - 2 (so candidate 1 is k*).
  s <- st[st$stage == 1, ]; s$V <- 100 - (g1[i] - C) + c(0, 1, 2); s$G <- g1[i] - c(0, 1, 2)
  recs[[sprintf("ds%02d", i)]] <- mk_k0c_raw(100, s, path_ok = 1)
}
cal <- s3_k0c_calibrate(recs, sprintf("ds%02d", 1:96))
check("K0c calibration from 96 constructed records: T = 5", cal$status == "calibrated" && cal$T == 5, paste(cal$problems, collapse = ";"))
cal2 <- s3_k0c_calibrate(recs[-3], sprintf("ds%02d", 1:96))
check("K0c calibration refuses with a missing record", cal2$status == "refused" && is.na(cal2$T))
recs_w <- recs; recs_w[["ds50"]]$forms$k0c_stages$chosen[1:3] <- c(FALSE, TRUE, FALSE)
cal_w <- s3_k0c_calibrate(recs_w, sprintf("ds%02d", 1:96))
check("m2: calibration refuses when a stored `chosen` flag is not k*", cal_w$status == "refused" && any(grepl("chosen", cal_w$problems)))
# Ruling 10 (plan log 04:28): a failed K0c calibration task counts as a move (G1 = +Inf).
recs3 <- recs
recs3[["ds01"]] <- list(status = "failed", detail = "error")       # both were G1 = -1
recs3[["ds02"]] <- list(status = "failed", detail = "error")
cal3 <- s3_k0c_calibrate(recs3, sprintf("ds%02d", 1:96))
check("ruling 10: two failed calibration tasks count as moves (G1 = +Inf): above 5 now 5, above 6 5, above 8 4, so T = 8 (was 5); not refused",
      cal3$status == "calibrated" && cal3$T == 8 && is.infinite(cal3$table$G1[1]) && cal3$table$G1[1] > 0 &&
        cal3$table$status[1] == "failed task: counted as a move", sprintf("T = %s", cal3$T))
recs4 <- recs3; for (i in 2:6) recs4[[sprintf("ds%02d", i)]] <- list(status = "failed")
cal4 <- s3_k0c_calibrate(recs4, sprintf("ds%02d", 1:96))
check("ruling 10: six failed tasks plus the real moves leave more than 4 above T = 10: not calibratable", cal4$status == "not calibratable" && is.na(cal4$T))
# Reading at T from per-stage values, seconds at T.
k0 <- cbind(data.frame(dataset_id = "D1", label = "K0c@A0", base = "A0", stringsAsFactors = FALSE), sm,
            S_after = c("1", "1;2", "1;2;3"), seconds_S_before = c(10, 11, 12), seconds_S0 = 10, stage_columns_missing = "")
vals <- rbind(vrow("D1", "K0c@A0", "m1_all", 0.1), vrow("D1", "K0c.S0@A0", "m1_all", 0.1), vrow("D1", "K0c.S1@A0", "m1_all", 0.6),
              vrow("D1", "K0c.S2@A0", "m1_all", 0.7), vrow("D1", "K0c.S3@A0", "m1_all", 0.8))
ft <- w0$fits[1:5, ]; ft$dataset_id <- "D1"; ft$label <- c("K0c@A0", "K0c.S0@A0", "K0c.S1@A0", "K0c.S2@A0", "K0c.S3@A0"); ft$fit_label <- ft$label
ft$convergence <- c(0L, 0L, 1L, 0L, 0L)
inf1 <- data.frame(dataset_id = "D1", driver_chr = "1", stringsAsFactors = FALSE)
ap <- s3_k0c_apply(vals, ft, k0, inf1, T = 1)
check("K0c at T = 1: the label K0c@A0 takes S1's values (0.6) and convergence (1)",
      near(ap$values$value[ap$values$label == "K0c@A0"], 0.6) && ap$fits$convergence[ap$fits$label == "K0c@A0"] == 1L)
check("K0c at T = 1: seconds = F(S0) 10 + stages 1 and 2 (15 + 15) = 40; moved {1}, the driver",
      ap$fits$seconds[ap$fits$label == "K0c@A0"] == 40 && ap$readings$moved == "1" && ap$readings$moved_driver && !ap$readings$moved_other)
ap <- s3_k0c_apply(vals, ft, k0, inf1, T = 0)
check("K0c at T = 0: S3 values (0.8), seconds 10 + 45 = 55, moved another chromosome too",
      near(ap$values$value[ap$values$label == "K0c@A0"], 0.8) && ap$fits$seconds[ap$fits$label == "K0c@A0"] == 55 && ap$readings$moved_other)
ap <- s3_k0c_apply(vals, ft, k0, data.frame(dataset_id = "D1", driver_chr = NA_character_), T = 10)
check("K0c at T = 10: S0 values (0.1); seconds 10 + 15 (stage 1 run, stopped there); no move", near(ap$values$value[ap$values$label == "K0c@A0"], 0.1) &&
        ap$fits$seconds[ap$fits$label == "K0c@A0"] == 25 && ap$readings$n_moved == 0 && !ap$readings$moved_other)
ft3 <- ft[ft$label != "K0c.S0@A0", ]; vals3 <- vals[vals$label != "K0c.S0@A0", ]
ap3 <- s3_k0c_apply(vals3, ft3, k0, inf1, T = 10)
check("m3: a stage-0 reading whose path fit is not scored counts as failed (and gives no values)",
      isTRUE(ap3$fits$failed[ap3$fits$label == "K0c@A0"]) && !any(ap3$values$label == "K0c@A0"))

# ==== 5. A0s keep rule ===========================================================================================

say("\n== 5. A0s keep rule")
check("A0s: both code 0 -> the lower V", s3_a0s_keep(c(10, 9), c(0L, 0L), c(1, 1))$keep == 2)
check("A0s: only one code 0 -> that one, even with the higher V", s3_a0s_keep(c(10, 9), c(0L, 1L), c(1, 1))$keep == 1)
check("A0s: none accepted -> the healthy one (min_eigen >= 2e-3)", s3_a0s_keep(c(10, 9), c(1L, 1L), c(3e-3, 1e-4))$keep == 1)
check("A0s: none accepted, none healthy -> the lower V", s3_a0s_keep(c(10, 9), c(1L, 1L), c(1e-5, 1e-4))$keep == 2)
check("A0s: tie in V -> the first start (the default's)", s3_a0s_keep(c(9, 9), c(0L, 0L), c(1, 1))$keep == 1)

say("\n== 5b. Provenance of the calibration records (W3.3b N9)")
td <- file.path(tempdir(), "prov"); dir.create(td, showWarnings = FALSE)
pf <- file.path(td, sprintf("r%d.rds", 1:3)); for (i in 1:3) saveRDS(list(i = i), pf[i])
pv1 <- s3_records_provenance(c("b", "a", "c"), pf)
pv1b <- s3_records_provenance(c("a", "b", "c"), pf[c(2, 1, 3)])
saveRDS(list(i = 99), pf[2]); pv2 <- s3_records_provenance(c("b", "a", "c"), pf)
pv3 <- s3_records_provenance(c("b", "a", "c"), c(pf[1:2], file.path(td, "none.rds")))
check("N9: provenance = record count and hash; independent of row order; a changed record changes the hash; a missing one is not counted",
      pv1$n_records == 3 && identical(pv1$records_md5, pv1b$records_md5) && !identical(pv1$records_md5, pv2$records_md5) && pv3$n_records == 2)

# ==== 6. K1d ======================================================================================================

say("\n== 6. K1d")
br <- s3_k1d_bracket(bound = c(0.1, 0.5, 0.2), sd_bound = c(0.1, 0.1, 0.1), new = c(0.6, 0.3, NA), sd_new = c(0.1, 0.1, NA),
                     attainable = c(TRUE, TRUE, FALSE))
check("K1d bracket bound <= new: [bound - 1.96 sd_b, new + 1.96 sd_n]", near(c(br$lo[1], br$hi[1]), c(0.1 - 0.196, 0.6 + 0.196), 1e-12))
check("K1d bracket bound > new (F9): [new - 1.96 sd_n, bound + 1.96 sd_b]", near(c(br$lo[2], br$hi[2]), c(0.3 - 0.196, 0.5 + 0.196), 1e-12))
check("K1d bracket 'new' not attainable: [bound - 1.96 sd_b, Inf)", near(br$lo[3], 0.2 - 0.196, 1e-12) && is.infinite(br$hi[3]))
check("K1d bare bracket beside: [min, max] of the ends", near(c(br$bare_lo[2], br$bare_hi[2]), c(0.3, 0.5)))
check("K1d true status classes", identical(s3_k1d_status(c(0, 0.05, 0.1, 0.49, 0.5, 3)), c("absent", "<0.1", "0.1-0.5", "0.1-0.5", ">=0.5", ">=0.5")))
# Rows with truth from a constructed data set: majors A (seen), B (unseen); truth rates 1.0 and 1.3; weights 10, 2.
dsk <- list(dataset_id = "K1", nodes = data.frame(karyotype = c("2.2", "3.2"), truth_rate = c(1.0, 1.3)),
            truth = list(frequency_t0 = c("2.2" = 0.99, "3.2" = 0.001)), counts = matrix(c(100, 0, 90, 10), 2))
stk <- data.frame(karyotype = c("2.2", "3.2"), major = TRUE, count_t0 = c(100, 0), count_t1 = c(90, 10))
ur <- data.frame(karyotype = "3.2", count_t1 = 10, relative_fitness = 0.2, relative_sd = 0.05, relative_fitness_bound = 0.1,
                 relative_sd_bound = 0.05, relative_fitness_new = 0.4, relative_sd_new = 0.05, new_attainable = TRUE, inner_restart = FALSE)
kr <- s3_k1d_rows(ur, dsk, stk, NULL, "A0")
tw <- (190 * 1.0 + 10 * 1.3) / 200
check("K1d truth = true rate - weighted mean true rate of the majors (weights count_t0 + count_t1 when not stored)",
      near(kr$truth, 1.3 - tw) && kr$weights == "count_t0 + count_t1")
check("K1d true expected count at t0 = frequency x cells at t0 (0.001 x 100 = 0.1 -> '0.1-0.5')", near(kr$true_expected_t0, 0.1) && kr$true_status == "0.1-0.5")
check("K1d: truth 0.285 inside [0.1 - 0.098, 0.4 + 0.098]: covered; order ok", kr$covered && kr$order_ok)
kr2 <- s3_k1d_rows(ur, dsk, stk, data.frame(karyotype = c("2.2", "3.2"), weight = c(1, 1)), "A0")
ur2 <- ur; ur2$failed_new <- TRUE; ur2$failed_bound <- FALSE; ur2$inner_restart_bound <- TRUE
kr3 <- s3_k1d_rows(ur2, dsk, stk, NULL, "A0")
check("K1d: W3.2's flags: a failed 'new' search leaves the major without a bracket (covered NA) and flags it; restarts read",
      is.na(kr3$covered) && kr3$scenario_failed && kr3$inner_restart)
check("K1d uses the stored reference weights when given", near(kr2$truth, 1.3 - 1.15) && kr2$weights == "stored")
# The check: 12 landscapes, driver timing a; coverage per landscape.
mkk <- function(n_land, cover_frac, order_bad = 0) {
  rows <- list()
  for (l in seq_len(n_land)) for (j in 1:10) {
    cov <- j <= round(10 * cover_frac)
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = sprintf("k%02d", l), label = "A0", karyotype = paste0("k", j), count_t1 = 5,
      fit = 0, fit_sd = 0.1, bound = if (l <= order_bad && j == 1) 0.5 else 0, sd_bound = 0.1, new = 0.3, sd_new = 0.1, new_attainable = TRUE,
      inner_restart = FALSE, scenario_failed = FALSE, truth = if (cov) 0.1 else 5, true_expected_t0 = 0, true_status = "absent",
      lo = -0.2, hi = 0.5, covered = cov, covered_bare = cov, order_ok = !(l <= order_bad && j == 1), weights = "x", stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}
ik <- data.frame(dataset_id = sprintf("k%02d", 1:12), landscape_id = sprintf("L%02d", 1:12), timing = "a", role = "driver", effect = 2, stringsAsFactors = FALSE)
vk <- vrow(sprintf("k%02d", 1:12), "A0", "major_true_diff", 0.5)
kc <- s3_k1d_check(mkk(12, 0.9), ik, vk)
check("K1d check: coverage 0.90 in every landscape passes C2; usable", isTRUE(kc$pass[kc$check == "C2 bracket" & kc$timing == "a" & kc$role == "driver"]) &&
        isTRUE(kc$pass[kc$check == "K1d usable (C1 and C2)"]))
kc <- s3_k1d_check(mkk(12, 0.8), ik, vk)
check("K1d check: coverage 0.80 fails C2; not usable", isFALSE(kc$pass[kc$check == "C2 bracket" & kc$timing == "a" & kc$role == "driver"]) &&
        isFALSE(kc$pass[kc$check == "K1d usable (C1 and C2)"]))
kc <- s3_k1d_check(mkk(9, 0.5), ik, vk)
check("K1d check: a group with 9 landscapes is not evaluated (NA) and does not decide", is.na(kc$pass[kc$check == "C2 bracket" & kc$timing == "a" & kc$role == "driver"]))
check("K1d check: no group with >= 10 landscapes -> C2 not evaluable -> not usable (smoke chain 06:11)",
      isFALSE(kc$pass[grepl("^K1d usable", kc$check)]) && any(kc$check == "K1d usable (C1 and C2): C2 not evaluable"))
kc <- s3_k1d_check(mkk(12, 1, order_bad = 2), ik, vk)
check("K1d check: order 118/120 = 0.983 fails C1 (>= 0.99)", isFALSE(kc$pass[kc$check == "C1 order"]) && near(kc$value[kc$check == "C1 order"], 118 / 120))
check("K1d check: C4 width = (new - bound) / true difference = 0.6 (median)",
      near(kc$value[kc$check == "C4 median width / true difference" & kc$timing == "a" & kc$role == "driver"], 0.6))

# ==== 7. On stored step-1 values (development data): known answers ==========================================

say("\n== 7. Step-1 values relabelled as step-3 labels (development data; the answers are step 1's)")
s1dir <- file.path(study, "results", "step1", "analysis", "all")
v1 <- utils::read.delim(file.path(s1dir, "values.tsv"), stringsAsFactors = FALSE)
d1 <- utils::read.delim(file.path(s1dir, "datasets.tsv"), stringsAsFactors = FALSE)
f1 <- utils::read.delim(file.path(s1dir, "fits.tsv"), stringsAsFactors = FALSE)
d1 <- d1[d1$set %in% c("TB-D", "TB-O"), ]
d1$effect <- as.numeric(d1$effect)
keep <- c("A0", "A1", "B7b@A0", "B4_free@A0")
v1 <- v1[v1$label %in% keep & v1$dataset_id %in% d1$dataset_id, ]
f1 <- f1[f1$label %in% keep & f1$dataset_id %in% d1$dataset_id, ]
relab <- function(x, from, to) { x$label[x$label == from] <- to; if ("fit_label" %in% names(x)) x$fit_label[x$fit_label == from] <- to; x }
# A1 poses as a P0 form at the default initial state; B7b@A0 poses as a P1 form.
vv <- relab(relab(v1, "A1", "K0a@A0"), "B7b@A0", "K1a@A0")
ff <- relab(relab(f1, "A1", "K0a@A0"), "B7b@A0", "K1a@A0")
ctx <- s3_context(d1, vv, ff)
g <- s3_gc(ctx, "K0a", "K0a@A0")[1L, ]
check("G-c on step-1 values with A1 as the form: b x2 P-A 0.266 [0.103, 0.385] (driver study's exact bounds; NOTE_P0 1.2 c)",
      abs(g$median - 0.266) < 5e-4 && abs(g$ci_low - 0.103) < 5e-4 && abs(g$ci_high - 0.385) < 5e-4 && g$n_landscapes == 15,
      sprintf("%.4f [%.4f, %.4f], n = %d", g$median, g$ci_low, g$ci_high, g$n_landscapes))
ga <- s3_ga(ctx, "K1a", "K1a@A0")
check("G-a on step-1 values with B7b@A0 as the form: +0.322 (step 1, P1 oracle in timing a)", abs(ga$median - 0.322) < 5e-4,
      sprintf("%.4f [%.4f, %.4f]", ga$median, ga$ci_low, ga$ci_high))
c3 <- s3_c3(ctx, "A1", "K0a@A0")
check("8.3-3 on A1 alone (step 1): every cell <= 1.15, none above 1.5 (G3a: largest median 0.965)",
      all(c3$pass[c3$decides]) && max(c3$median[c3$measure == "major_recovery" | c3$measure == "driver_part_all"], na.rm = TRUE) <= 1.15,
      sprintf("largest median %.3f", max(c3$median, na.rm = TRUE)))
vv2 <- relab(v1, "B4_free@A0", "K1a@A0"); ff2 <- relab(f1, "B4_free@A0", "K1a@A0")
na <- s3_na(s3_context(d1, vv2, ff2), "K1a", "K1a@A0")
check("N-a on step-1 values: B4_free fails on TB-O core (step 1: RMSE ratio 1.137 / 1.146 / 1.160)",
      !all(na$pass) && all(abs(na$median[na$measure %in% paste0("rmse_d", 0:2)] - c(1.137, 1.146, 1.160)) < 5e-3),
      paste(sprintf("%.3f", na$median[na$measure %in% paste0("rmse_d", 0:2)]), collapse = " / "))
s1t19 <- file.path(study, "report", "tables")
say("  (step-1 exact bounds of timing b are in report/tables/t19*; G3a and NOTE_P0 quote the b x2 test above)")

# ==== 8. Per data set on stored step-1 records (development data; plumbing) ========================================

say("\n== 8. s3_dataset_task() on stored step-1 records: A0 as A0, A1 as the K0c path fit S1, A0s starts")
id <- "drv_L01_b_A3_T50_main"
ds <- readRDS(file.path(drv, "results", "step1", "datasets", paste0(id, ".rds")))
pA0 <- file.path(study, "results", "step1", "fits", "tbd_base", "A0", paste0(id, ".rds"))
pA1 <- file.path(study, "results", "step1", "fits", "tbd_base", "A1", paste0(id, ".rds"))
rA0 <- readRDS(pA0); rA1 <- readRDS(pA1)
V0 <- rA0$extract$posterior_objective; V1 <- rA1$extract$posterior_objective
me1 <- rA1$extract$optimisation$min_eigen %||% 1
dchr <- ds$driver$chr[[1L]]
# W3.2's / W3.4m's layout: stage column `chromosome`, path entries with posterior_objective (no V), S as W3.2's label "a,b".
stg <- data.frame(stage = 1L, S_before = "", chromosome = c(dchr, 99L, 98L), V = c(V1, V0 + 50, V0 + 60), eligible = c(TRUE, FALSE, FALSE),
                  chosen = c(TRUE, FALSE, FALSE), seconds = c(5, 5, 5), min_eigen = c(max(me1, 1), 1e-5, 1e-5), status = "ok")
stg$G <- V0 - stg$V + C
k0c_raw <- rA0
k0c_raw$forms <- list(k0c_stages = stg, k0c_path = list(
  list(S = "", posterior_objective = V0, status = "ok", seconds = 3, prediction = rA0$prediction, extract = rA0$extract, convergence = rA0$extract$convergence),
  list(S = as.character(dchr), posterior_objective = V1, status = "ok", seconds = 4, prediction = rA1$prediction, extract = rA1$extract, convergence = rA1$extract$convergence),
  list(status = "not reached"), list(status = "not reached")))
a0s_raw <- rA0
a0s_raw$forms <- list(a0s = list(start1 = list(posterior_objective = V0, convergence = rA0$extract$convergence, min_eigen = 1, status = "ok", seconds = 3,
                                               prediction = rA0$prediction, extract = rA0$extract),
                                 start2 = list(posterior_objective = V1, convergence = 1L, min_eigen = 1, status = "ok", seconds = 3,
                                               prediction = rA1$prediction, extract = rA1$extract), kept = 1L))
store <- list(A0 = rA0, K0C = k0c_raw, A0S = a0s_raw, S1 = rA0)
rr <- function(p) if (p %in% names(store)) store[[p]] else NULL
rows <- data.frame(label = c("A0", "K0c@A0", "A0s"), variant = c("A0", "K0c", "A0s"), base = c("", "A0", ""), path = c("A0", "K0C", "A0S"),
                   step1_path = c("S1", NA, NA), stringsAsFactors = FALSE)
res0 <- s3_dataset_task(ds, "TB-D", rows, k0c_frozen = FALSE, read_raw = rr)
check("before T is frozen, K0c rows are skipped (no K0c label scored)", identical(res0$skipped, "K0c@A0") && !any(grepl("K0c", res0$fits$label)))
res <- s3_dataset_task(ds, "TB-D", rows, k0c_frozen = TRUE, read_raw = rr)
check("after T is frozen: labels K0c@A0, K0c.S0@A0, K0c.S1@A0, A0s, A0s.start1, A0s.start2 scored",
      all(c("K0c@A0", "K0c.S0@A0", "K0c.S1@A0", "A0s", "A0s.start1", "A0s.start2") %in% res$fits$label) && !any(res$fits$failed))
gv <- function(l, m) res$values$value[res$values$label == l & res$values$measure == m]
check("the S1 path fit gives A1's M1_all, S0 gives A0's", near(gv("K0c.S1@A0", "m1_all"), gv("A0s.start2", "m1_all")) &&
        near(gv("K0c.S0@A0", "m1_all"), gv("A0", "m1_all")) && !near(gv("K0c.S1@A0", "m1_all"), gv("A0", "m1_all")))
check("K0c path summary: g_1 = V0 - V1 + C, stage 2 not run", near(res$k0c$g[1], V0 - V1 + C, 1e-9) && !res$k0c$run[2] && !res$k0c$g_mismatch[1])
check("edge RMSE values added for every scored fit (edge_rmse_rel_zero_d1)", all(c("A0", "K0c.S1@A0") %in%
        res$values$label[res$values$measure == "edge_rmse_rel_zero_d1"]))
check("platform fields of a sub-record come from the task's sidecar (cpu_model, so_hash present)",
      !anyNA(res$fits$cpu_model[res$fits$label == "K0c.S1@A0"]) && identical(res$fits$so_hash[res$fits$label == "K0c.S1@A0"], res$fits$so_hash[res$fits$label == "A0"]))
check("K0c path set S read from W3.2's label ('11' -> 11)", identical(res$k0c$S_after[1], as.character(dchr)))
dsc <- readRDS(file.path(drv, "results", "step1", "datasets", "drv_L10_b_A0_d12_d19_main.rds"))
resc <- s3_dataset_task(dsc, "TB-D", data.frame(label = "A0", variant = "A0", base = "", path = "NONE", stringsAsFactors = FALSE), read_raw = rr)
check("a control data set carries no driver chromosome for K0c's 'moved the driver' (its landscape's driver record is ignored)",
      !is.null(dsc$driver$chr) && length(dsc$driver$chr) > 0 && is.na(resc$info$driver_chr) && identical(res$info$driver_chr, as.character(dchr)))
check("A0s keep rule re-applied and agrees with the stored choice", res$a0s$keep_rule == 1L && res$a0s$agrees)
check("comparator equality with its step-1 record (the same record): equal", isTRUE(res$equality$equal))
store$S1 <- rA1
res2 <- s3_dataset_task(ds, "TB-D", rows, k0c_frozen = TRUE, read_raw = rr)
check("comparator equality against another record: not equal, prediction difference reported", isFALSE(res2$equality$equal) &&
        res2$equality$max_abs_prediction_diff > 0)
infox <- res$info
ap <- s3_k0c_apply(res$values, res$fits, res$k0c, infox, T = min(5, (V0 - V1 + C) - 0.01))
check(sprintf("K0c at a T below g_1 (%.2f): K0c@A0 = A1's M1_all; the driver (chr %d) moved", V0 - V1 + C, dchr),
      near(ap$values$value[ap$values$label == "K0c@A0" & ap$values$measure == "m1_all"], gv("A0s.start2", "m1_all")) && isTRUE(ap$readings$moved_driver))
ap <- s3_k0c_apply(res$values, res$fits, res$k0c, infox, T = (V0 - V1 + C) + 0.01)
check("K0c at a T above g_1: K0c@A0 = A0's M1_all", near(ap$values$value[ap$values$label == "K0c@A0" & ap$values$measure == "m1_all"], gv("A0", "m1_all")))
stA <- rA0$extract$states
um <- stA$karyotype[stA$major & stA$count_t0 == 0]
if (!length(um)) um <- stA$karyotype[stA$major][1L]
k1a_raw <- rA0
k1a_raw$forms <- list(pool = list(level = -3.2, initial_pool = c(pooled = length(um), level = -3.2, level_sd = 0.4), states = NULL),
                      unseen_range = data.frame(karyotype = um, count_t1 = 5, relative_fitness = 0.1, relative_sd = 0.05,
                                                relative_fitness_bound = 0.05, relative_sd_bound = 0.05, relative_fitness_new = 0.3,
                                                relative_sd_new = 0.05, new_attainable = TRUE, inner_restart_bound = FALSE, inner_restart_new = FALSE,
                                                failed_bound = FALSE, failed_new = FALSE),
                      reference_weights = data.frame(karyotype = stA$karyotype[stA$major], cells = 1, weight = 1))
store$K1A <- k1a_raw
res4 <- s3_dataset_task(ds, "TB-D", data.frame(label = c("A0", "K1a@A0"), variant = c("A0", "K1a"), base = c("", "A0"), path = c("A0", "K1A"),
                                               stringsAsFactors = FALSE), read_raw = rr)
check(sprintf("K1a pool record read from W3.2's slots (level -3.2, level_sd 0.4, %d pooled) and K1d rows with a finite truth", length(um)),
      near(res4$pool$level, -3.2) && near(res4$pool$level_sd, 0.4) && res4$pool$n_pooled == length(um) &&
        nrow(res4$k1d) == length(um) && all(is.finite(res4$k1d$truth)) && all(res4$k1d$weights == "stored"))
store$A0 <- list(status = "failed", prediction = NULL, detail = "error")
res3 <- s3_dataset_task(ds, "TB-D", rows[1, ], read_raw = rr)
check("a failed fit record: failed, reason 'error', no measure values", isTRUE(res3$fits$failed[res3$fits$label == "A0"]) &&
        res3$fits$fail_reason[1] == "error" && !any(res3$values$label %in% "A0"))

# ==== 9. Collect end to end on the constructed world ================================================================

say("\n== 9. s3_collect() on the constructed world (tables written to checks/out_s3/collect_world; NOT A RESULT)")
w <- setv(w0, "K0a@A0", "m1_all", ids_of("b", "P-A", 2), function(ids) 0.5 + 0.30 + spread(ids))
w <- setv(w, "K0a@A0", "rmse_d0", info$dataset_id[info$set == "TB-O" & info$scenario_class == "core"], 1.05)   # K0a fails N-a
w <- setv(w, "K0b@A0", "m1_all", ids_of("b", "P-A", 2), function(ids) 0.5 + 0.25 + spread(ids))
w <- setv(w, "K0c@B7b", "major_recovery", ids_of("a", "P-A", 2), 1.3)                                             # K0c overshoots
w <- setv(w, "K1a_wide@A0", "major_recovery", ids_of("a", "P-A", c(1.3, 2)), function(ids) 0.5 + 0.205 + spread(ids))
res_world <- list(list(info = info, fits = w$fits, values = w$values, skipped = character()))
expected <- unique(w$fits[c("dataset_id", "label")])
cw <- file.path(out_dir, "collect_world")
out <- s3_collect(res_world, expected, cw, T = 1, label_note = "Constructed world of checks/unit_s3.R: NOT A RESULT.")   # K0c labels given directly
ch <- out$choice
check("collect: P0 chooses K0b (K0a fails N-a, K0c fails 8.3-3); P1 chooses K1a (0.200 ties K1a_wide 0.205, simpler)",
      identical(ch$chosen[ch$place == "P0"], "K0b") && identical(ch$chosen[ch$place == "P1"], "K1a") && ch$provisional[ch$place == "P0"] == FALSE,
      paste(ch$place, ch$chosen, ch$reason, collapse = " | "))
need <- c("criteria", "forms", "choice_8_2", "inputs_8_4", "criteria_code0_beside", "forms_code0_beside", "a0s_beside", "fit_health", "checks", "platform", "LABEL")
check("collect writes every table (criteria, forms, choice, 8.4 inputs, code-0 beside, A0s beside, fit health, checks)",
      all(file.exists(file.path(cw, paste0(need, ifelse(need == "LABEL", ".md", ".tsv"))))))
f84 <- utils::read.delim(file.path(cw, "inputs_8_4.tsv"), stringsAsFactors = FALSE)
check("8.4 inputs list the forms that passed 8.3 with their G-b gains (K0a, K0b, K1a, K1a_wide; not K0c)",
      setequal(f84$form, c("K0a", "K0b", "K1a", "K1a_wide")) && all(is.finite(f84$Gb_a)))
cr0 <- utils::read.delim(file.path(cw, "criteria_code0_beside.tsv"), stringsAsFactors = FALSE)
check("code-0 sensitivity rows exist and never decide", nrow(cr0) > 0 && !any(cr0$decides))
crw <- utils::read.delim(file.path(cw, "criteria.tsv"), stringsAsFactors = FALSE)
nc <- crw[crw$criterion == "N-c", ]
check("N14: N-c rows carry the comparator's value in comparator_value, seed_ci_high empty", all(is.na(nc$seed_ci_high)) && all(is.finite(nc$comparator_value)))
check("N7: inputs_8_4.tsv sorted by the timing-(a) G-b median, largest first", !is.unsorted(rev(f84$Gb_a)))
# m1: K0c not evaluated.
wk <- w; wk$values <- wk$values[!grepl("^K0c", wk$values$label), ]; wk$fits <- wk$fits[!grepl("^K0c", wk$fits$label), ]
rk <- list(list(info = info, fits = wk$fits, values = wk$values, skipped = character()))
ek <- unique(wk$fits[c("dataset_id", "label")])
ok0 <- s3_collect(res_world, expected, file.path(out_dir, "collect_world_k0c_dropped"), T = NA_real_, k0c_state = "T not frozen")
check("m1: without a frozen T, K0c records present in the task outputs are dropped from every table (K0c row 'not evaluated')",
      ok0$forms$note[ok0$forms$form == "K0c"] == "not evaluated: T not frozen" && !any(grepl("^K0c", ok0$criteria$label)))
ok1 <- s3_collect(rk, ek, file.path(out_dir, "collect_world_k0c_not_frozen"), T = NA_real_, k0c_state = "T not frozen")
fk <- ok1$forms[ok1$forms$form == "K0c", ]
check("m1: T not frozen -> forms has a K0c row 'not evaluated: T not frozen', not passing; the P0 choice is provisional",
      nrow(fk) == 1 && fk$note == "not evaluated: T not frozen" && !fk$pass_8.3 && ok1$choice$provisional[ok1$choice$place == "P0"] &&
        grepl("T not frozen", ok1$choice$reason[ok1$choice$place == "P0"]) && !ok1$choice$provisional[ok1$choice$place == "P1"])
ok2 <- s3_collect(rk, ek, file.path(out_dir, "collect_world_k0c_not_calibratable"), T = NA_real_, k0c_state = "not calibratable")
fk2 <- ok2$forms[ok2$forms$form == "K0c", ]
ck2 <- utils::read.delim(file.path(out_dir, "collect_world_k0c_not_calibratable", "checks.tsv"), stringsAsFactors = FALSE)
check("m1: not calibratable -> K0c row 'not calibratable: K0c stops', the P0 choice not provisional, checks.tsv says so",
      nrow(fk2) == 1 && grepl("^not calibratable", fk2$note) && !ok2$choice$provisional[ok2$choice$place == "P0"] &&
        grepl("not calibratable", ck2$value[ck2$check == "k0c"]))
# R1: a smoke T leaves its mark.
ok5 <- s3_collect(res_world, expected, file.path(out_dir, "collect_world_smoke"), T = 1, smoke_T = TRUE)
ck5 <- utils::read.delim(file.path(out_dir, "collect_world_smoke", "checks.tsv"), stringsAsFactors = FALSE)
check("R1: a smoke T writes SMOKE_T.md and marks checks (k0c row), forms and choice ('SMOKE T, NOT A RESULT')",
      file.exists(file.path(out_dir, "collect_world_smoke", "SMOKE_T.md")) && grepl("^SMOKE T, NOT A RESULT", ck5$value[ck5$check == "k0c"]) &&
        all(ok5$forms$banner == "SMOKE T, NOT A RESULT") && all(ok5$choice$banner == "SMOKE T, NOT A RESULT"))
ok5b <- s3_collect(res_world, expected, file.path(out_dir, "collect_world_smoke"), T = 1)
check("R1: the same folder collected with a real T loses the banner and the marks", !file.exists(file.path(out_dir, "collect_world_smoke", "SMOKE_T.md")) &&
        all(ok5b$forms$banner == ""))
# R4: inconsistent K0c path records refuse the reading at T.
kbad <- data.frame(dataset_id = ids_of("a", "P-A", 2)[1], label = "K0c@A0", base = "A0", stage = 1:3, run = TRUE, n_candidates = 3L,
                   eligible_any = TRUE, chosen = "1", g = 1, g_stored = 1, g_mismatch = FALSE, eligible_mismatch = 0L,
                   chosen_mismatch = c(TRUE, FALSE, FALSE), candidate_seconds = 1, V_before = 1, V_after = 1, S_after = "1",
                   seconds_S_before = 1, seconds_S0 = 1, stage_columns_missing = "", stringsAsFactors = FALSE)
res_bad <- res_world; res_bad[[1]]$k0c <- kbad
ok6 <- s3_collect(res_bad, expected, file.path(out_dir, "collect_world_k0c_inconsistent"), T = 1)
ck6 <- utils::read.delim(file.path(out_dir, "collect_world_k0c_inconsistent", "checks.tsv"), stringsAsFactors = FALSE)
check("R4: a chosen mismatch in the K0c paths refuses the reading at T: K0c row 'path records inconsistent', no K0c criteria, P0 provisional, checks says refused",
      grepl("inconsistent", ok6$forms$note[ok6$forms$form == "K0c"]) && !any(grepl("^K0c", ok6$criteria$label)) &&
        ok6$choice$provisional[ok6$choice$place == "P0"] && grepl("^refused", ck6$value[ck6$check == "k0c"]) &&
        ck6$value[ck6$check == "k0c_stages_chosen_mismatch"] == "1")
kbad2 <- kbad; kbad2$chosen_mismatch <- FALSE; kbad2$eligible_mismatch[2] <- 1L
res_bad2 <- res_world; res_bad2[[1]]$k0c <- kbad2
ok7 <- s3_collect(res_bad2, expected, file.path(out_dir, "collect_world_k0c_inconsistent2"), T = 1)
check("R4: an eligibility mismatch refuses the reading too", grepl("inconsistent", ok7$forms$note[ok7$forms$form == "K0c"]))
# R1, R2 in the chain script: a smoke T needs S3_ALLOW_INCOMPLETE=1; collect of one set reads T on the whole table.
rs <- function(envs, args) {
  out <- suppressWarnings(system2("env", c(envs, "Rscript", file.path(study, "scripts", "s3_analysis.R"), args), stdout = TRUE, stderr = TRUE))
  list(out = paste(out, collapse = " | "), status = attr(out, "status") %||% 0L)
}
tdir <- file.path(tempdir(), "s3chain"); unlink(tdir, recursive = TRUE); dir.create(tdir)
r1 <- rs(c(paste0("S3_ANALYSIS_DIR=", tdir), "S3_SMOKE_T=3", "S3_ALLOW_INCOMPLETE="), c("collect", "all"))
check("R1: the chain refuses S3_SMOKE_T without S3_ALLOW_INCOMPLETE=1", r1$status != 0 && grepl("S3_SMOKE_T is for smoke chains only", r1$out))
tk <- utils::read.delim(file.path(study, "results", "step3", "dev", "tasks.tsv"), stringsAsFactors = FALSE, colClasses = "character")
root <- file.path(study, "results", "step3", "dev", "dry_run", "out")
cr <- tk[tk$array == "s3_cal", ]
pv <- s3_records_provenance(cr$dataset_id, file.path(root, cr$output))
tf <- file.path(tdir, "k0c_T.tsv")
utils::write.table(data.frame(status = "calibrated", T = 2, n = 96, allowed = 4, n_records = pv$n_records, records_md5 = pv$records_md5,
                              computed = "unit test", tasks_md5 = NA), tf, sep = "\t", quote = FALSE, row.names = FALSE)
r2 <- rs(c(paste0("S3_ANALYSIS_DIR=", tdir), paste0("S3_OUT=", root), paste0("S3_K0C_T_FILE=", tf), "S3_SMOKE_T="), c("collect", "TB-D"))
check("R2: with a T file whose provenance matches, `collect TB-D` reads T (no provenance stop)", r2$status == 0 && grepl("K0c at T = 2", r2$out), r2$out)
r3 <- rs(c(paste0("S3_ANALYSIS_DIR=", tdir), paste0("S3_OUT=", tdir), paste0("S3_K0C_T_FILE=", tf), "S3_SMOKE_T="), c("collect", "TB-D"))
check("R2 (control): the same T file against other records stops on its provenance", r3$status != 0 && grepl("provenance", r3$out))

# N5: fit seconds preferred for N-c.
w6 <- w0; w6$fits$fit_seconds <- w6$fits$seconds; k6 <- w6$fits$label == "K1a@A0"; w6$fits$seconds[k6] <- 100; w6$fits$fit_seconds[k6] <- 15
check("N5: N-c compares the fits' own seconds (fit_seconds 15 vs 10 passes although the task seconds are 100 vs 10)", crit(w6, "K1a")$summary$N_c)
w2 <- w; w2$fits$cpu_model[1] <- "other cpu"
out2 <- s3_collect(list(list(info = info, fits = w2$fits, values = w2$values, skipped = character())), expected, file.path(out_dir, "collect_world_mix"))
ll <- utils::read.delim(file.path(cw, "fit_health_landscapes_lost.tsv"), stringsAsFactors = FALSE)
check("ruling 7: fit health reports the landscapes per test (15 in the frame, 0 lost in the world)",
      nrow(ll) > 0 && all(ll$n_landscapes_frame == 15) && all(ll$n_landscapes_lost == 0))
w5 <- setv(w, "K0a@A0", "m1_all", ids_of("a", "P-B", 1.1)[lidx(ids_of("a", "P-B", 1.1)) > 13], NA)
ctx5 <- s3_context(info, w5$values, w5$fits)
l5 <- s3_landscapes_lost(ctx5, "K0a@A0")
r5 <- l5[l5$measure == "m1_all" & l5$timing == "a" & l5$effect == "1.1" & l5$test == "P-B", ]
check("ruling 7: two landscapes without a value in a x1.1 P-B are reported lost (L14, L15), test still evaluable (13)",
      r5$n_landscapes_lost == 2 && r5$lost == "L14,L15" && r5$evaluable)
check("collect refuses the tables when the platform check fails (two CPU models)", isFALSE(out2$platform_ok) &&
        file.exists(file.path(out_dir, "collect_world_mix", "PLATFORM.md")) && !file.exists(file.path(out_dir, "collect_world_mix", "criteria.tsv")))
out3 <- s3_collect(res_world, rbind(expected, data.frame(dataset_id = "x", label = "K0a@A0")), file.path(out_dir, "collect_world_missing"))
check("collect refuses the tables while an expected fit is missing (INCOMPLETE.md)", isFALSE(out3$complete) &&
        file.exists(file.path(out_dir, "collect_world_missing", "INCOMPLETE.md")) && !file.exists(file.path(out_dir, "collect_world_missing", "criteria.tsv")))

# ==== Done ==========================================================================================================

say(sprintf("\n%d of %d tests passed", sum(results$pass), nrow(results)))
writeLines(log_lines, file.path(out_dir, "unit_s3.txt"))
utils::write.table(results, file.path(out_dir, "unit_s3.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
if (!all(results$pass)) quit(status = 1)
