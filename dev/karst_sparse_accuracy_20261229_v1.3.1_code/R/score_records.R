# score_records.R -- from the truth record and the method records of one data set and arm to tables of scores (plan 3). Uses the fixed scoring functions; adds no rule of its own.

# Every landscape that is scored: which record, which values, and on which scale. native: the model's own division rates; map: the rates handed to the forecast engine, only where they are handed over.
# AD and AM have no value of the first kind; "map" is their table with interpolated values, "table" the table alone.
ua_acc_views <- function(b, fits) {
  k <- b$nodes; na <- rep(NA_real_, length(k)); v <- list(); put <- function(method, scale, value, H = NULL, source = NULL) v[[length(v) + 1L]] <<- list(method = method, scale = scale, value = value, H = H, source = source)
  for (m in c("U0", "UAC")) { f <- fits[[m]]; n <- f$nodes; i <- if (is.null(n)) NA else match(k, n$karyotype); if (identical(f$reason, "unsupported_K")) next
    put(m, "native", if (is.null(n)) na else n$b_native[i], H = if (!is.null(n)) n$H[i]); put(if (m == "U0") "R2" else "UAC", "map", if (is.null(n)) na else ifelse(n$delivered[i], n$b_fc[i], NA_real_)); if (m == "U0") put("K0", "map", if (is.null(n)) na else n$K0[i]) }
  for (m in c("AD", "AM")) { n <- fits[[m]]$nodes; i <- if (is.null(n)) NA else match(k, n$karyotype); put(m, "map", if (is.null(n)) na else n$b_fc[i], source = if (!is.null(n)) n$prediction_source[i]); put(m, "table", if (is.null(n)) na else ifelse(n$prediction_source[i] == "table", n$b_fc[i], NA_real_)) }
  put("N0", "native", rep(1, length(k))); v
}
ua_acc_score_landscapes <- function(tr, b, arm, fits) {
  t <- tr$nodes; t <- t[match(b$nodes, t$karyotype), ]; if (anyNA(t$karyotype)) ua_acc_stop("the blind record and the truth record hold other benchmark karyotypes"); bg <- b$beta[[arm]]; first <- NULL; ns <- es <- sp <- list(); st <- list()
  for (v in ua_acc_views(b, fits)) {
    n <- ua_acc_node_table(t, data.frame(karyotype = b$nodes, b_native = v$value, stringsAsFactors = FALSE), bg, tr$beta_own, tr$generator); if (!is.null(v$H)) n$H <- v$H
    if (is.null(first)) { e <- ua_acc_edges(n, b$major, b$domain); first <- n[c("karyotype", "distance", "count", "b_true", "G_true", "truth_valid")] } else if (!identical(first$G_true, n$G_true)) ua_acc_stop("the truth differs between two methods")
    id <- data.frame(method = v$method, scale = v$scale, stringsAsFactors = FALSE); p <- ua_acc_step(e, n, "G_native"); s <- ua_acc_edge_scores(e, p); z <- ua_acc_star_shift(e, p)
    ns[[length(ns) + 1L]] <- cbind(id, ua_acc_node_scores(n, "G_native")); st[[paste(v$method, v$scale)]] <- p
    part <- function(use) unname(ua_acc_edge_scores(e[use, , drop = FALSE], p[use])[c("n_edges", "rmse")]); q <- rbind(inside = part(e$both_in_domain), outside = part(!e$both_in_domain), both_seen = part(e$n_observed == 2L), one_seen = part(e$n_observed == 1L), at_major = part(e$n_major > 0L))
    es[[length(es) + 1L]] <- cbind(id, as.data.frame(as.list(s)), as.data.frame(as.list(z)), illegal = sum(n$illegal & n$truth_valid), interpolated = if (is.null(v$source)) NA else mean(grepl("^kriging", v$source)), as.data.frame(stats::setNames(as.list(c(t(q))), paste0(rep(rownames(q), each = 2L), c("_n", "_rmse")))))
    sp[[length(sp) + 1L]] <- cbind(id, as.data.frame(as.list(ua_acc_beta_split(e, n))))
    if (!is.null(v$H)) { h <- n$H[e$hi] - n$H[e$lo]; h[!is.finite(h)] <- NA_real_; ht <- ua_acc_net(n$b_true, t$karyotype, tr); w <- ht[e$hi] - ht[e$lo]; g <- data.frame(H = sign(h * w), B = sign((v$value[e$hi] - v$value[e$lo]) * (n$b_true[e$hi] - n$b_true[e$lo])), G = sign(p * e$t))
      st[[paste(v$method, "scales")]] <- as.data.frame(table(H = factor(g$H, -1:1, c("wrong", "zero", "right")), B = factor(g$B, -1:1, c("wrong", "zero", "right")), G = factor(g$G, -1:1, c("wrong", "zero", "right")), useNA = "no"), stringsAsFactors = FALSE) }
  }
  list(nodes = do.call(rbind, ns), edges = do.call(rbind, es), split = do.call(rbind, sp), steps = c(list(table = e), st[!grepl("scales$", names(st))]), transitions = st[grepl("scales$", names(st))], flat = ua_acc_flat(e), n_truth = sum(first$truth_valid), n_benchmark = nrow(first))
}
# The historical true rate per day at the true rate of missegregation (stored nodes$rate): log(1 + delta b (1 - beta for abm_alfak)) / delta, without the staying probability.
ua_acc_net <- function(b, k, tr) log1p(UA_ACC_SCORE$delta * b * if (tr$generator == "abm_alfak") 1 - tr$beta_own else 1) / UA_ACC_SCORE$delta

ua_acc_word <- function(s) if (s == "ok" || s %in% c(UA_ACC_SCIENTIFIC, UA_ACC_TECHNICAL)) s else ua_acc_stop(paste("a status without a class:", s))
# fc: forecasts by method (list(status, q, ...)). One support for all methods of a set and day.
ua_acc_score_forecasts <- function(tr, b, fc) {
  U <- tr$reference$karyotype; P <- tr$start; rows <- parts <- list()
  for (h in names(tr$horizons)) { z <- tr$horizons[[h]]; if (!z$scored) next; S <- ua_acc_support(U, z$population, z$draw); top <- names(sort(-tr$start))[seq_len(min(5L, length(P)))]; new <- setdiff(names(z$population), names(P)); g <- list(start = names(P), near = setdiff(U, names(P)))
    for (m in names(fc)) { f <- fc[[m]]; s <- ua_acc_word(unname(f$status[[h]])); q <- if (s == "ok") f$q[[h]]; if (s == "ok" && is.null(q)) ua_acc_stop("a forecast is marked ok but holds none")
      o <- if (s == "ok") c(ls = ua_acc_ls(z$population, q, S)$ls, ls_draw = ua_acc_ls(z$draw, q, S)$ls, tv = ua_acc_tv(z$population, q), major_error = ua_acc_major_error(b$major, z$population, q), ua_acc_change(P, z$population, q)) else c(ls = NA, ls_draw = NA, tv = NA, major_error = NA, cosine = NA, angle = NA, length_ratio = NA)
      rows[[length(rows) + 1L]] <- data.frame(method = m, horizon = as.integer(h), status = s, as.data.frame(as.list(o)), start_share = f$start_share, n_map = f$n_map, support = length(S), true_new_mass = sum(z$population[new]) / sum(z$population), stringsAsFactors = FALSE)
      if (s == "ok") parts[[length(parts) + 1L]] <- cbind(method = m, horizon = as.integer(h), ua_acc_ls_parts(z$population, q, S, g)) } }
  r <- do.call(rbind, rows); list(scores = r, parts = do.call(rbind, parts), unscored = names(tr$horizons)[!vapply(tr$horizons, `[[`, NA, "scored")])
}
