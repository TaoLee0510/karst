# baseline_more.R -- tables added after the independent review of G0 (step 5.2). Reads the score records of version 2; changes no score. Description only.
# (1) every landscape measure by the family rule of plan 3.5: ratio of the family's mean errors, balanced accuracy from weighted counts; (2) apart inside and outside the fitted domain and with both ends seen;
# (3) a missing step is no longer counted as "not wrong"; (4) KARST against both alfak versions on the same steps, paired; (5) how much of the whole error the steps at a frequent karyotype and their common shift hold;
# (6) log scores and errors of the frequent karyotypes against the unit records of line UA.
UA_ACC_PARTS <- c("all steps", "inside the fitted domain", "outside the fitted domain", "both ends seen")
ua_acc_part_rows <- function(e) list(rep(TRUE, nrow(e)), e$both_in_domain, !e$both_in_domain, e$n_observed == 2L)
# Counts and errors of the steps `use` of one set and one view. Large steps by the threshold of the whole set.
ua_acc_part_scores <- function(e, p, use, theta) {
  t <- e$t[use]; p <- p[use]; fin <- is.finite(p); pos <- t > 0; neg <- t < 0; large <- is.finite(theta) & abs(t) >= theta; hit <- fin & p * t > 0; enough <- sum(fin) >= UA_ACC_SCORE$min_edges; lf <- large & fin
  data.frame(n_edges = length(t), n_finite = sum(fin), rmse = if (enough) sqrt(mean((p - t)[fin]^2)) else NA_real_, rmse_zero = if (enough) sqrt(mean(t[fin]^2)) else NA_real_, n_pos = sum(pos), hit_pos = sum(hit & pos), n_neg = sum(neg), hit_neg = sum(hit & neg),
    n_large = sum(large), large_fitted = sum(lf), wrong_large = sum(lf & p * t < 0), hit_large = sum(large & hit), slope_large = if (sum(lf) >= UA_ACC_SCORE$min_edges) sum(p[lf] * t[lf]) / sum(t[lf]^2) else NA_real_)
}
ua_acc_parts_table <- function(S) do.call(rbind, lapply(S, function(s) { e <- s$steps$table; th <- ua_acc_theta(e$t); use <- ua_acc_part_rows(e); id <- as.data.frame(s$id, stringsAsFactors = FALSE)
  do.call(rbind, lapply(setdiff(names(s$steps), "table"), function(v) do.call(rbind, lapply(seq_along(use), function(i) cbind(id, view = v, part = UA_ACC_PARTS[i], ua_acc_part_scores(e, s$steps[[v]], use[[i]], th), stringsAsFactors = FALSE, row.names = NULL))))) }))
ua_acc_fam_rows <- function(x) { x$level_id <- x$condition_id; x$population_id <- sub("__[TS][248]-?[^_]*$", "", x$dataset_id); x }
# One value per family. ratio: mean error of the family over mean reference error of the same sets. BA: weighted counts (ua_acc_family_ba).
ua_acc_fam_ratio <- function(x, a, b) { x <- ua_acc_fam_rows(x[is.finite(x[[a]]) & is.finite(x[[b]]), , drop = FALSE]); if (!nrow(x)) return(numeric(0)); m <- ua_acc_family_means(x, a); n <- ua_acc_family_means(x, b); stopifnot(identical(m$family_id, n$family_id)); stats::setNames(ua_acc_effect(m[[a]], n[[b]], "log_ratio"), m$family_id) }
ua_acc_fam_ba <- function(x) { x <- x[x$n_edges > 0, , drop = FALSE]; if (!nrow(x)) return(numeric(0)); b <- ua_acc_family_ba(ua_acc_fam_rows(x)); stats::setNames(b$BA, b$family_id) }
ua_acc_fam_mean <- function(x, v) { x <- x[is.finite(x[[v]]), , drop = FALSE]; if (!nrow(x)) return(numeric(0)); m <- ua_acc_family_means(ua_acc_fam_rows(x), v); stats::setNames(m[[v]], m$family_id) }
ua_acc_fam_row <- function(measure, e, log = FALSE) { e <- e[!is.na(e)]; if (!length(e)) return(data.frame(measure = measure, estimate = NA_real_, ci_low = NA_real_, ci_high = NA_real_, n_family = 0L)); s <- ua_acc_summary(e, ua_acc_drawn(names(e)), length(e), "guard", log = log); cbind(measure = measure, s[c("estimate", "ci_low", "ci_high", "n_family")]) }
ua_acc_land_rows <- function(x) { x$wrong <- ifelse(x$large_fitted > 0, x$wrong_large / x$large_fitted, NA); x$missed <- ifelse(x$n_large > 0, 1 - x$hit_large / x$n_large, NA); x$coverage <- ifelse(x$n_edges > 0, x$n_finite / x$n_edges, NA)
  cbind(rbind(ua_acc_fam_row("ratio", ua_acc_fam_ratio(x, "rmse", "rmse_zero"), TRUE), ua_acc_fam_row("BA", ua_acc_fam_ba(x)), ua_acc_fam_row("wrong large", ua_acc_fam_mean(x, "wrong")), ua_acc_fam_row("missed large", ua_acc_fam_mean(x, "missed")), ua_acc_fam_row("slope large", ua_acc_fam_mean(x, "slope_large")), ua_acc_fam_row("coverage", ua_acc_fam_mean(x, "coverage"))), n_sets = nrow(x), steps = sum(x$n_edges)) }
# Two sides of a pair on the same sets: a over b.
ua_acc_pair_rows <- function(a, b) { k <- is.finite(a$rmse) & is.finite(b$rmse); a <- a[k, , drop = FALSE]; b <- b[k, , drop = FALSE]; if (!nrow(a)) return(NULL); y <- a; y$ref <- b$rmse; w <- function(x) ifelse(x$large_fitted > 0, x$wrong_large / x$large_fitted, NA); y$dw <- w(a) - w(b); u <- ua_acc_fam_ba(a); v <- ua_acc_fam_ba(b)
  cbind(rbind(ua_acc_fam_row("error ratio", ua_acc_fam_ratio(y, "rmse", "ref"), TRUE), ua_acc_fam_row("BA difference", u - v[names(u)]), ua_acc_fam_row("wrong large difference", ua_acc_fam_mean(y, "dw"))), n_sets = nrow(a)) }
# KARST against alfak on the steps where all four maps have a value.
ua_acc_versus <- function(S) { v <- UA_ACC_MATCH; x <- do.call(rbind, lapply(S, function(s) { p <- s$steps[v]; if (any(vapply(p, is.null, NA))) return(NULL); e <- s$steps$table; ok <- Reduce(`&`, lapply(p, is.finite)); if (!any(ok)) return(NULL); th <- ua_acc_theta(e$t); id <- as.data.frame(s$id, stringsAsFactors = FALSE)
    do.call(rbind, lapply(v, function(n) cbind(id, view = n, ua_acc_part_scores(e, p[[n]], ok, th), row.names = NULL))) })); x$group <- ua_acc_group(x)
  do.call(rbind, lapply(c("K0 map", "R2 map"), function(k) do.call(rbind, lapply(c("AD table", "AM table"), function(r) cbind(view = k, against = r, ua_acc_cells(x, c("group", "rate_id", "beta_input"), function(y) { a <- y[y$view == k, ]; b <- y[y$view == r, ]; stopifnot(identical(a$dataset_id, b$dataset_id)); z <- ua_acc_pair_rows(a, b); if (is.null(z)) cbind(ua_acc_fam_row("error ratio", numeric(0)), n_sets = 0L) else z }), row.names = NULL))))) }
# Steps at a frequent karyotype: their share of the steps and of the squared error, and the most that taking away the best common shift of each frequent karyotype could remove from the whole squared error (steps between two frequent karyotypes count for both, so it is an upper bound).
ua_acc_star_rows <- function(s, view) { e <- s$steps$table; p <- s$steps[[view]]; r <- p - e$t; ok <- is.finite(r); m <- e$n_major > 0L & ok; tot <- sum(r[ok]^2); st <- rbind(data.frame(m = e$lo, r = r)[ok & e$n_major > 0L & !e$major_is_hi, ], data.frame(m = e$hi, r = -r)[ok & (e$major_is_hi | e$n_major == 2L), ])
  cbind(as.data.frame(s$id, stringsAsFactors = FALSE), view = view, share_steps = if (any(ok)) sum(m) / sum(ok) else NA_real_, share_error = if (tot > 0) sum(r[m]^2) / tot else NA_real_, removable = if (tot > 0 && nrow(st)) sum(stats::ave(st$r, st$m)^2) / tot else if (tot > 0) 0 else NA_real_) }

# Stored unit records of line UA: log score and error of the frequent karyotypes. The old error took only frequent karyotypes that hold cells at the start, so it is computed that way here.
UA_ACC_OLD_UNITS <- c("ua_s2a2_20261226", "ua_s2b_20261227", "ua_s3m2_20261228")
UA_ACC_OLD_ARMS <- c(K0 = "K0", `F1b-m` = "R2", G3 = "UAC", N = "N", T = "T")
ua_acc_replay_scores <- function(r, arm, scores, truth, major, q_of, get, have) { if (r$rate_id == "r1") return(NULL); out <- NULL
  for (o in UA_ACC_OLD_UNITS) { f <- file.path("results_hpc/ua", o, if (arm == "O") "units_u1" else "units_u1_default", r$rate_id, paste0(r$dataset_id, "__ua_s2a2_units.rds")); if (!have(f)) next; m <- get(f)$members; a <- sub("[+@].*$", "", m$member); plain <- m$engine == "abm5" & grepl(if (arm == "O") "^[^+]+@" else "[+]default@", m$member) & a %in% names(UA_ACC_OLD_ARMS)
    for (i in which(plain)) { n <- UA_ACC_OLD_ARMS[[a[i]]]; h <- as.character(m$horizon[i]); j <- which(scores$method == n & as.character(scores$horizon) == h); new <- if (length(j) == 1L) scores$ls[j] else NA_real_; q <- q_of(n, h); mj <- intersect(major, names(truth$start)[truth$start > 0]); z <- truth$horizons[[h]]$population; e <- if (is.null(q) || !length(mj) || is.null(z)) NA_real_ else ua_acc_major_error(mj, z, q)
      out <- rbind(out, data.frame(dataset_id = r$dataset_id, group = ua_acc_group(r), rate_id = r$rate_id, arm = arm, method = n, horizon = h, round = o, old_log_score = m$log_score[i], new_log_score = new, old_major_error = as.numeric(m$per_major[i]), new_major_error = e, stringsAsFactors = FALSE)) } }
  out }
ua_acc_more_tables <- function(S) {
  P <- ua_acc_parts_table(S); P$group <- ua_acc_group(P); L <- ua_acc_cells(P, c("group", "rate_id", "beta_input", "view", "part"), ua_acc_land_rows)
  d <- P[P$beta_input == "D" & P$rate_id != "r1", ]; o <- P[P$beta_input == "O", ]; k <- function(x) paste(x$dataset_id, x$view, x$part); j <- match(k(d), k(o)); stopifnot(!anyNA(j)); d$row <- j
  A <- ua_acc_cells(d, c("group", "rate_id", "view", "part"), function(x) { z <- ua_acc_pair_rows(x, o[x$row, ]); if (is.null(z)) cbind(ua_acc_fam_row("error ratio", numeric(0)), n_sets = 0L) else z })
  R <- do.call(rbind, lapply(S, function(s) do.call(rbind, lapply(c("U0 native", "R2 map"), function(v) ua_acc_star_rows(s, v))))); R$group <- ua_acc_group(R); R2 <- ua_acc_cells(R, c("group", "rate_id", "beta_input", "view"), function(x) do.call(rbind, lapply(c("share_steps", "share_error", "removable"), function(n) ua_acc_fam_row(n, ua_acc_fam_mean(x, n)))))
  list(landscape = L, arms = A, versus = ua_acc_versus(S), shift = R2, set_parts = P)
}
