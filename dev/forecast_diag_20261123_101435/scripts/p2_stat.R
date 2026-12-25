# P2 statistics shared by the power study (step 09) and the confirmation verdict
# (step 10): the landscape table from per-dataset evaluation records, and the one
# verdict function p2_verdict(). Definitions inherited from OLD
# (p1_p2_20261121_2328/scripts/p2_confirm_aggregate.R, p2/freeze/freeze.json):
#   native D: core nodes of category "D"; squared error per node; node -> dataset
#     -> landscape means; direction: edges between two observed karyotypes one copy
#     apart with at least one end in D, true ties dropped, |predicted diff| < 1e-12
#     scores 0.5; edge -> dataset -> landscape means.
#   H1: T - B direction accuracy, landscape -> lambda (five lambdas equal);
#       pass: point >= 0.05 and one-sided lower bound (2.5% quantile) > 0.
#   H2: lambda 1.2 and 1.6 only: sqrt(mean over the two lambdas of the landscape-mean
#       MSE of C1) / sqrt(same for B); pass: ratio <= 0.95 and upper bound (97.5%) < 1.
#   Intervals: within each lambda whole landscapes resampled with replacement,
#       B resamples; a resample is valid when the statistic is finite; < 95% valid
#       resamples makes the hypothesis not evaluable.
#   Gates: core scorable rate >= 0.95 (both); H1 each lambda >= ceiling(n/2) landscapes
#       with native D and >= ceiling(n/4) with scorable edges; H2 lambda 1.2 and 1.6
#       each >= ceiling(n/2) with native D. n = landscapes per lambda of the design.
p2_lambda <- function(w) as.numeric(sub("^w", "", w))

# eval records (list of per-dataset rds) + manifest -> landscape table
p2_landscape_table <- function(ev, man, conv = NULL, subset_conv0 = FALSE) {
  ok <- ev[vapply(ev, function(e) identical(e$status, "ok"), logical(1))]
  if (subset_conv0) ok <- ok[vapply(ok, function(e) isTRUE(conv[[e$dataset_id]] == 0L), logical(1))]
  NODES <- do.call(rbind, lapply(ok, function(e) { n <- e$nodes
    n$dataset_id <- e$dataset_id; n$landscape_id <- e$landscape_id; n$lambda <- p2_lambda(e$wavelength_class); n$role <- e$role; n }))
  EDGES <- do.call(rbind, lapply(ok, function(e) if (is.null(e$edges) || !nrow(e$edges)) NULL else
    cbind(dataset_id = e$dataset_id, landscape_id = e$landscape_id, lambda = p2_lambda(e$wavelength_class), role = e$role,
          e$edges, stringsAsFactors = FALSE)))
  D <- NODES[NODES$category == "D" & NODES$role == "core", ]
  D$se_B <- (D$B - D$truth)^2; D$se_C <- (D$C1.00 - D$truth)^2; D$se_T <- (D$T - D$truth)^2; D$se_F <- (D$Freq - D$truth)^2
  eA <- if (is.null(EDGES)) EDGES else EDGES[EDGES$role == "core" & (EDGES$cat_from == "D" | EDGES$cat_to == "D"), ]
  true_ties <- if (is.null(eA)) 0L else sum(eA$dt == 0)
  eD <- if (is.null(eA)) eA else eA[eA$dt != 0, ]
  sc <- function(dp, dt) { dp[abs(dp) < 1e-12] <- 0; ifelse(dp == 0, 0.5, as.numeric(sign(dp) == sign(dt))) }
  if (!is.null(eD) && nrow(eD)) { eD$s_B <- sc(eD$dp_B, eD$dt); eD$s_C <- sc(eD$dp_C1.00, eD$dt); eD$s_T <- sc(eD$dp_T, eD$dt); eD$s_F <- sc(eD$dp_Freq, eD$dt) }
  core <- man[man$role == "core", ]
  land <- unique(core[, c("landscape_id", "wavelength_class")]); land$lambda <- p2_lambda(land$wavelength_class)
  ok_ids <- vapply(ok, function(e) e$dataset_id, "")
  a <- if (nrow(D)) stats::aggregate(cbind(se_B, se_C, se_T, se_F) ~ dataset_id + landscape_id, D, mean) else NULL
  b <- if (!is.null(a)) stats::aggregate(cbind(se_B, se_C, se_T, se_F) ~ landscape_id, a, mean) else NULL
  c1 <- if (!is.null(eD) && nrow(eD)) stats::aggregate(cbind(s_B, s_C, s_T, s_F) ~ dataset_id + landscape_id, eD, mean) else NULL
  d1 <- if (!is.null(c1)) stats::aggregate(cbind(s_B, s_C, s_T, s_F) ~ landscape_id, c1, mean) else NULL
  out <- land
  out$n_core <- vapply(out$landscape_id, function(l) sum(core$landscape_id == l), 0L)
  out$core_ok <- vapply(out$landscape_id, function(l) sum(core$landscape_id == l & core$dataset_id %in% ok_ids), 0L)
  out$datasets_with_D <- vapply(out$landscape_id, function(l) if (is.null(a)) 0L else sum(a$landscape_id == l), 0L)
  out$datasets_with_edges <- vapply(out$landscape_id, function(l) if (is.null(c1)) 0L else sum(c1$landscape_id == l), 0L)
  out$n_D <- vapply(out$landscape_id, function(l) sum(D$landscape_id == l), 0L)
  out$n_edges <- vapply(out$landscape_id, function(l) if (is.null(eD)) 0L else sum(eD$landscape_id == l), 0L)
  for (v in c("se_B", "se_C", "se_T", "se_F")) out[[sub("se_", "mse_", v)]] <- if (is.null(b)) NA_real_ else b[[v]][match(out$landscape_id, b$landscape_id)]
  for (v in c("s_B", "s_C", "s_T", "s_F")) out[[sub("s_", "dir_", v)]] <- if (is.null(d1)) NA_real_ else d1[[v]][match(out$landscape_id, d1$landscape_id)]
  out$fallback_D <- vapply(out$landscape_id, function(l) sum(D$landscape_id == l & !(D$reason %in% c("", NA))), 0L)
  attr(out, "totals") <- list(native_D = nrow(D), edges = if (is.null(eD)) 0L else nrow(eD), true_ties = true_ties,
                              core = nrow(core), core_ok = sum(core$dataset_id %in% ok_ids), D = D, eD = eD)
  out
}

# Within-lambda bootstrap means of a landscape vector v (NA = no D / no edges),
# idx a B x n matrix of resampled positions. Returns a length-B vector (NaN when
# a resample has no finite value).
p2_boot_mean <- function(v, idx) {
  vv <- v[idx]; ok <- !is.na(vv); vv[!ok] <- 0
  dim(vv) <- dim(idx); dim(ok) <- dim(idx)
  rowSums(vv) / rowSums(ok)
}

# The verdict. L: landscape table (lambda, n_core, core_ok, n_D, n_edges, mse_B, mse_C,
# dir_B, dir_T); n: landscapes per lambda of the design; B resamples; seed or a list
# of pre-drawn index matrices per lambda (idx).
p2_verdict <- function(L, n, B = 2000L, seed = 51122L, idx = NULL, smooth = c(1.2, 1.6),
                       lambdas = c(0.2, 0.4, 0.8, 1.2, 1.6), min_valid = 0.95) {
  by <- lapply(stats::setNames(lambdas, lambdas), function(l) L[L$lambda == l, , drop = FALSE])
  if (is.null(idx)) {
    set.seed(seed)
    idx <- lapply(by, function(x) matrix(sample.int(nrow(x), nrow(x) * B, replace = TRUE), B, nrow(x)))
  }
  core_rate <- sum(L$core_ok) / sum(L$n_core)
  gate_core <- core_rate >= 0.95
  gate_H1 <- all(vapply(by, function(x) sum(x$n_D > 0) >= ceiling(n / 2) && sum(x$n_edges > 0) >= ceiling(n / 4), logical(1)))
  gate_H2 <- all(vapply(by[as.character(smooth)], function(x) sum(x$n_D > 0) >= ceiling(n / 2), logical(1)))
  dT <- lapply(by, function(x) x$dir_T - x$dir_B)
  lam_mean <- function(v) mean(v, na.rm = TRUE)
  p1 <- mean(vapply(dT, function(v) if (any(is.finite(v))) lam_mean(v) else NA_real_, 0))
  b1 <- rowMeans(sapply(names(by), function(l) p2_boot_mean(dT[[l]], idx[[l]])))
  v1 <- mean(is.finite(b1))
  lo1 <- if (v1 > 0) unname(stats::quantile(b1, 0.025, na.rm = TRUE)) else NA_real_
  hi1 <- if (v1 > 0) unname(stats::quantile(b1, 0.975, na.rm = TRUE)) else NA_real_
  sb <- sum(vapply(by[as.character(smooth)], function(x) lam_mean(x$mse_B), 0))
  sc <- sum(vapply(by[as.character(smooth)], function(x) lam_mean(x$mse_C), 0))
  r2 <- sqrt(sc) / sqrt(sb)
  bb <- rowSums(sapply(as.character(smooth), function(l) p2_boot_mean(by[[l]]$mse_B, idx[[l]])))
  bc <- rowSums(sapply(as.character(smooth), function(l) p2_boot_mean(by[[l]]$mse_C, idx[[l]])))
  rb <- sqrt(bc) / sqrt(bb)
  v2 <- mean(is.finite(rb))
  lo2 <- if (v2 > 0) unname(stats::quantile(rb, 0.025, na.rm = TRUE)) else NA_real_
  hi2 <- if (v2 > 0) unname(stats::quantile(rb, 0.975, na.rm = TRUE)) else NA_real_
  ev1 <- gate_core && gate_H1 && v1 >= min_valid && is.finite(p1)
  ev2 <- gate_core && gate_H2 && v2 >= min_valid && is.finite(r2)
  list(core_rate = core_rate, gate_core = gate_core, gate_H1 = gate_H1, gate_H2 = gate_H2,
       H1 = p1, H1_lower = lo1, H1_upper = hi1, H1_valid = v1, H1_evaluable = ev1,
       H1_pass = ev1 && p1 >= 0.05 && lo1 > 0,
       H2 = r2, H2_lower = lo2, H2_upper = hi2, H2_valid = v2, H2_evaluable = ev2,
       H2_pass = ev2 && r2 <= 0.95 && hi2 < 1)
}
