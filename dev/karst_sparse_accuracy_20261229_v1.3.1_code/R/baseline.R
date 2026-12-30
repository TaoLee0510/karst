# baseline.R -- tables of the baseline stages (plan 4): what ran, what failed and why, landscape and forecast scores by group and rate, what the supplied rate costs, the common shift, the share of the supplied rate, changes in the stored fits. Description only: no ranking, no choice.
# One value per family (equal weight at every level inside it, R/aggregate.R), then the median over families; intervals need 6 families.

ua_acc_group <- function(x) ifelse(x$panel == "TRJ", ifelse(startsWith(x$condition_id, "MF"), "TRJ structured", "TRJ patchy"), x$panel)
UA_ACC_GROUP_TEXT <- c(A = "own landscapes with a driver event", B = "coupled landscapes, five strengths, no event", C1 = "one smooth random field", C2 = "patchy mixture of three fields", `TRJ patchy` = "other patchy mixtures", `TRJ structured` = "structured landscapes")
ua_acc_fam <- function(x, value) { x$level_id <- x$condition_id; x$population_id <- sub("__[TS][248]-?[^_]*$", "", x$dataset_id); ua_acc_family_means(x, value) }
# One matrix of draws per set of families, the same for every method, measure and day (plan 3.5); kept while the table is made.
ua_acc_drawn <- local({ kept <- new.env(); function(f) { k <- paste(sort(f, method = "radix"), collapse = "|"); if (is.null(kept[[k]])) kept[[k]] <- ua_acc_draws(f, rep("all", length(f)), "baseline"); kept[[k]] } })
# Median over families with its interval, for the rows x (one method), value column v. planned: families planned in the cell.
ua_acc_med <- function(x, v, log = FALSE, planned = length(unique(x$family_id))) {
  m <- if (nrow(x) && any(is.finite(x[[v]]))) ua_acc_fam(x, v) else NULL; if (is.null(m)) return(data.frame(estimate = NA_real_, ci_low = NA_real_, ci_high = NA_real_, n_family = 0L, n_sets = 0L))
  e <- stats::setNames(m[[v]], m$family_id); s <- ua_acc_summary(e, ua_acc_drawn(names(e)), planned, "guard", log = log); data.frame(s[c("estimate", "ci_low", "ci_high", "n_family")], n_sets = sum(is.finite(x[[v]])))
}
# Every combination of the grouping columns `by`, with a row "all rates" beside the single rates.
ua_acc_cells <- function(x, by, f) { y <- rbind(x, transform(x[x$rate_id != "r1", ], rate_id = "lit1 to lit3")); k <- do.call(paste, c(y[by], sep = "\r")); do.call(rbind, lapply(split(seq_len(nrow(y)), factor(k, unique(k))), function(i) cbind(y[i[1L], by, drop = FALSE], f(y[i, , drop = FALSE]), row.names = NULL))) }

# Steps on the edges where every named view has a value: the only fair comparison of maps with different reach.
ua_acc_matched <- function(s, views) {
  p <- s$steps[views]; if (any(vapply(p, is.null, NA))) return(NULL); e <- s$steps$table; ok <- Reduce(`&`, lapply(p, is.finite)); n <- sum(ok); o <- lapply(names(p), function(v) { z <- ua_acc_edge_scores(e[ok, , drop = FALSE], p[[v]][ok]); data.frame(view = v, matched = n, edges = nrow(e), rmse = z[["rmse"]], rmse_zero = z[["rmse_zero"]], BA = z[["BA"]], slope_large = z[["slope_large"]], wrong_large = z[["wrong_large"]], n_large = z[["n_large"]], stringsAsFactors = FALSE) })
  do.call(rbind, o)
}
UA_ACC_MATCH <- c("K0 map", "R2 map", "AD table", "AM table")

ua_acc_baseline_tables <- function(S) {
  bind <- function(n) do.call(rbind, lapply(S, `[[`, n)); E <- bind("edges"); N <- bind("nodes"); F <- bind("forecasts"); B <- bind("split"); P <- bind("parts"); P$part <- P$group; for (n in c("E", "N", "F", "B", "P")) { x <- get(n); x$group <- ua_acc_group(x); assign(n, x) }
  E$ratio <- ifelse(E$rmse_zero > 0, E$rmse / E$rmse_zero, NA); E$wrong_large_share <- ifelse(E$n_large > 0, E$wrong_large / E$n_large, NA); E$miss_large_share <- ifelse(E$n_large > 0, E$wrong_or_zero_large / E$n_large, NA); by <- c("group", "rate_id", "beta_input", "method", "scale")
  L <- ua_acc_cells(E, by, function(x) { v <- c("rmse", "rmse_zero", "ratio", "BA", "recall_pos", "recall_neg", "recall_fav", "wrong_large_share", "miss_large_share", "slope_large", "coverage", "F_shift"); do.call(rbind, lapply(v, function(n) cbind(measure = n, ua_acc_med(x, n)))) })
  M <- do.call(rbind, lapply(S, function(s) { m <- ua_acc_matched(s, UA_ACC_MATCH); if (is.null(m) || !m$matched[1L]) NULL else cbind(as.data.frame(s$id, stringsAsFactors = FALSE), m, row.names = NULL) })); if (!is.null(M)) { M$group <- ua_acc_group(M); M$ratio <- ifelse(M$rmse_zero > 0, M$rmse / M$rmse_zero, NA); M$reach <- M$matched / M$edges
    M <- ua_acc_cells(M, c("group", "rate_id", "beta_input", "view"), function(x) do.call(rbind, lapply(c("rmse", "ratio", "BA", "slope_large", "reach"), function(n) cbind(measure = n, ua_acc_med(x, n))))) }
  # forecasts against no change, equal rates (on the common graph; on the graph of the repaired map) and the true landscape, on the sets and days where both exist
  id <- c("dataset_id", "beta_input", "horizon"); G <- NULL; for (r in c("NC", "N0", "Nmatch", "T")) { y <- F[F$method == r & F$status == "ok", ]; for (m in setdiff(unique(F$method), r)) { x <- F[F$method == m & F$status == "ok", ]; j <- match(do.call(paste, x[id]), do.call(paste, y[id])); k <- !is.na(j); if (any(k)) G <- rbind(G, cbind(x[k, c("dataset_id", "family_id", "panel", "condition_id", "generator", "rate_id", "design_id", "beta_input", "horizon", "group", "method")], against = r, gain = x$ls[k] - y$ls[j[k]], stringsAsFactors = FALSE)) } }
  W <- G; W <- stats::aggregate(gain ~ dataset_id + family_id + panel + condition_id + generator + rate_id + design_id + beta_input + group + method + against, W, function(v) if (length(v) == 3L) mean(v) else NA_real_, na.action = stats::na.pass); W$horizon <- "mean of 11, 26, 70"; G$horizon <- as.character(G$horizon); G <- rbind(G, W[names(G)])
  G <- ua_acc_cells(G, c("group", "rate_id", "beta_input", "horizon", "method", "against"), function(x) cbind(ua_acc_med(x, "gain"), worse = sum(x$gain < 0, na.rm = TRUE)))
  flow <- ua_acc_cells(F, c("group", "rate_id", "beta_input", "method", "horizon"), function(x) { t <- table(x$status); data.frame(status = names(t), sets = as.integer(t), stringsAsFactors = FALSE) })
  B$beta_share <- ifelse(B$total > 0, B$beta / B$total, NA); B$estimate_share <- ifelse(B$total > 0, B$estimate / B$total, NA); B <- ua_acc_cells(B, by, function(x) do.call(rbind, lapply(c("beta_share", "estimate_share"), function(n) cbind(measure = n, ua_acc_med(x, n)))))
  P <- ua_acc_cells(P, c("rate_id", "beta_input", "method", "horizon", "group", "part"), function(x) data.frame(sets = nrow(x), true_mass = mean(x$P), forecast_mass = mean(x$Q), mass_term = mean(x$mass_term), within_term = mean(x$within_term)))
  use <- do.call(rbind, lapply(split(F, F$beta_input), function(x) { m <- setdiff(unique(x$method), c("N0", "NC", "N", "T")); x <- x[x$method %in% c(m, "N0", "NC"), ]; u <- ua_acc_use_flow(x, m); i <- match(u$unit, paste(x$dataset_id, x$horizon, sep = "|")); cbind(u, x[i, c("group", "rate_id", "beta_input", "horizon")], row.names = NULL) }))
  flat <- data.frame(dataset_id = vapply(S, function(s) s$id$dataset_id, ""), arm = vapply(S, function(s) s$id$beta_input, ""), flat = vapply(S, `[[`, NA, "flat"), n_truth = vapply(S, `[[`, 1L, "n_truth"), n_benchmark = vapply(S, `[[`, 1L, "n_benchmark"), unscored = vapply(S, function(s) paste(s$unscored, collapse = ";"), ""), stringsAsFactors = FALSE)
  # what the supplied rate costs: the same set and method with the default rate against the true rate (rates above 5e-5 only)
  two <- function(X, v, key, log) { d <- X[X$beta_input == "D" & X$rate_id != "r1", ]; o <- X[X$beta_input == "O", ]; j <- match(do.call(paste, d[key]), do.call(paste, o[key])); a <- d[[v]]; b <- o[[v]][j]; d$gain <- if (log) ua_acc_effect(a, b, "log_ratio") else a - b; d$gain[!is.finite(d$gain)] <- NA; d }
  arm <- function(X, v, key, log, by, name) ua_acc_cells(two(X, v, key, log), by, function(x) cbind(measure = name, ua_acc_med(x, "gain", log = log), worse = sum(if (name == "rmse ratio" || name == "wrong large") x$gain > 0 else x$gain < 0, na.rm = TRUE)))
  ek <- c("dataset_id", "method", "scale"); eb <- c("group", "rate_id", "method", "scale"); A <- rbind(arm(E, "rmse", ek, TRUE, eb, "rmse ratio"), arm(E, "BA", ek, FALSE, eb, "BA difference"), arm(E, "wrong_large_share", ek, FALSE, eb, "wrong large"))
  z <- F; z$ls[z$status != "ok"] <- NA; z <- stats::aggregate(ls ~ dataset_id + family_id + panel + condition_id + generator + rate_id + design_id + beta_input + group + method, z, function(v) if (length(v) == 3L) mean(v) else NA_real_, na.action = stats::na.pass); z$scale <- "forecast"; A <- rbind(A, arm(z, "ls", c("dataset_id", "method"), FALSE, eb, "log score difference"))
  list(arms = A, landscape = L, matched = M, gain = G, flow = flow, split = B, parts = P, use = use, sets = flat)
}
