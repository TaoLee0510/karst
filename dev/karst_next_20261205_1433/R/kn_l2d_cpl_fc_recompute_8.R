# L2D_C.F11 library 8: counts, default share, position, fig 2d, map facts, identity (5.3, 5.7)
source("R/kn_l2d_cpl_fc_recompute_7.R")

build_counts <- function(w) {
  out <- list()
  for (f in KR$forms) {
    okf <- w[[paste0("ok_", f)]] & is.finite(w[[paste0("log_score_", f)]]); okd <- w$ok_default & is.finite(w$log_score_default); okT <- w$ok_T & is.finite(w$log_score_T)
    stf <- cls_status(w[[paste0("st_", f)]]); std <- cls_status(w$st_default)
    cl <- character(nrow(w)); cause <- rep("", nrow(w))
    # tested from the top (5.3); "a training day without cells" is not visible in these inputs
    cl[] <- "unit"
    cl[w$truth_valid & !okT] <- "no_target"
    cl[w$truth_valid & okT & !okd & okf] <- "default_only_missing"; cause[cl == "default_only_missing"] <- std[cl == "default_only_missing"]
    cl[w$truth_valid & okT & okd & !okf] <- "form_only_missing"; cause[cl == "form_only_missing"] <- stf[cl == "form_only_missing"]
    nb <- w$truth_valid & okT & !okd & !okf; cl[nb] <- "none_both"; cause[nb] <- stf[nb]
    lt <- w$truth_valid & okd & okf & !okT; cl[lt] <- "lost_T"
    cl[!w$truth_valid] <- "truth_invalid"; cause[!w$truth_valid] <- ""
    df <- data.frame(form = f, set = w$set, generator = w$generator, horizon = w$horizon, class = cl, cause = cause, stringsAsFactors = FALSE)
    out[[f]] <- aggregate(n ~ form + set + generator + horizon + class + cause, data = cbind(df, n = 1L), FUN = sum)
  }
  do.call(rbind, out)
}
build_default_share <- function(w) {
  r <- do.call(rbind, lapply(KR$sets_all, function(s) { x <- w[w$set == s & w$truth_valid, ]
    nm <- sum(!(x$ok_default & is.finite(x$log_score_default)))
    data.frame(set = s, n_valid = nrow(x), n_default_missing = nm, share = nm / nrow(x), stringsAsFactors = FALSE) }))
  sh <- r$share[r$set %in% KR$sets_free]; gap <- max(sh) - min(sh)
  r$gap_event_free <- gap; r$gap_over_bound <- gap > 0.10
  r
}

# position (5.7): from "no change" (0) to T (1)
position_cell <- function(s, f, set, split_by, at) {
  mem <- c("default", paste0("F-L2d-", f), "NC", "T"); id <- c("default", f, "NC", "T")
  ok <- s$truth_valid; for (m in id) ok <- ok & s[[paste0("ok_", m)]] & is.finite(s[[paste0("log_score_", m)]])
  e <- s[ok, ]
  key <- sprintf("L2F|boot|%s-U0-position|l2d_cpl|%s|oracle|lit2|%s|%s|nc", f, set, split_by, at)
  if (split_by == "none") key <- sprintf("L2F|boot|%s-U0-position|l2d_cpl|%s|oracle|lit2|none|all|nc", f, set)
  bases <- sort(unique(e$base_id), method = "radix"); nb <- length(bases)
  res <- list()
  if (nb < 1) return(res)
  seed <- km_seed(key)
  # per-base values
  pb <- function(v) { x <- tapply(v, e$base_id, mean); x[bases] }
  Gm <- lapply(setNames(id, mem), function(m) pb(e[[paste0("log_score_", m)]] - e$log_score_NC))
  lvl <- lapply(setNames(id, mem), function(m) pb(e[[paste0("log_score_", m)]]))
  rat <- lapply(setNames(id, mem), function(m) { x <- tapply(e[[paste0("ratio_", m)]], e$base_id, stats::median, na.rm = TRUE); x[bases] })
  idx <- if (nb >= 6) boot_idx(nb, seed) else NULL
  bm <- function(v) if (is.null(idx)) c(NA_real_, NA_real_) else q95(rowmed(matrix(v[idx], nrow = nrow(idx))))
  GT <- Gm[["T"]]; GTs <- if (is.null(idx)) NULL else rowmed(matrix(GT[idx], nrow = nrow(idx)))
  gT_low <- if (is.null(idx)) NA_real_ else q95(GTs)[1]
  if (nb < 6) {  # not evaluable: only the counts and the key stand
    return(do.call(rbind, lapply(mem, function(m) data.frame(form = f, set = set, split_by = split_by, at = at, member = m, measure = "log_score", n_units = nrow(e), n_base = nb,
      mean_level = NA_real_, G = NA_real_, G_low = NA_real_, G_high = NA_real_, pos = NA_real_, pos_low = NA_real_, pos_high = NA_real_, ratio_median = NA_real_, ratio_low = NA_real_, ratio_high = NA_real_,
      key = key, seed = seed, stringsAsFactors = FALSE))))
  }
  for (j in seq_along(mem)) { m <- mem[j]
    g <- Gm[[m]]; est <- stats::median(g); qi <- bm(g)
    if (!is.null(idx) && is.finite(gT_low) && gT_low > 0) {
      if (m == "NC") ps <- c(0, 0, 0) else if (m == "T") ps <- c(1, 1, 1) else { gs <- rowmed(matrix(g[idx], nrow = nrow(idx))); okk <- GTs > 0; q <- q95(gs[okk] / GTs[okk]); ps <- c(est / stats::median(GT), q) }
    } else ps <- c(NA_real_, NA_real_, NA_real_)
    rr <- rat[[m]]; rq <- bm(rr)
    res[[j]] <- data.frame(form = f, set = set, split_by = split_by, at = at, member = mem[j], measure = "log_score", n_units = nrow(e), n_base = nb,
      mean_level = stats::median(lvl[[m]]), G = est, G_low = qi[1], G_high = qi[2], pos = ps[1], pos_low = ps[2], pos_high = ps[3],
      ratio_median = stats::median(rr, na.rm = TRUE), ratio_low = rq[1], ratio_high = rq[2], key = key, seed = seed, stringsAsFactors = FALSE)
  }
  do.call(rbind, res)
}
build_position <- function(w) {
  out <- list(); sp <- split_defs(w)[1:6]
  for (f in KR$forms) for (set in KR$sets_all) for (z in sp) {
    s <- w[z[[3]] & w$set == set, ]; out[[length(out) + 1L]] <- position_cell(s, f, set, z[[1]], z[[2]])
  }
  do.call(rbind, out)
}

# fig 2d: Spearman of observed distance moved (base) and predicted (pred0)
rho_fun <- function(b, p) { n <- length(b); if (n < 3 || stats::sd(b) == 0) return(NA_real_); if (stats::sd(p) == 0) return(0); suppressWarnings(stats::cor(b, p, method = "spearman")) }
fig2d_cell <- function(s, f, set, B = KR$B) {
  ok <- s$truth_valid & s$ok_default & s[[paste0("ok_", f)]] & s$ok_T & is.finite(s$log_score_default) & is.finite(s[[paste0("log_score_", f)]]) & is.finite(s$log_score_T)
  e <- s[ok, ]
  hs <- c(11, 26, 70)
  rowsl <- list()
  rho <- function(e, h, m) { x <- e[e$horizon == h, ]; rho_fun(x$base_default, x[[paste0("pred0_", m)]]) }
  # base is common to all members of a unit (observed distance moved)
  e$base_default <- e$base_default
  rd <- sapply(hs, function(h) rho(e, h, "default")); rf <- sapply(hs, function(h) rho(e, h, f)); nh <- sapply(hs, function(h) sum(e$horizon == h))
  use <- nh >= 20 & is.finite(rd) & is.finite(rf)
  diffall <- if (any(use)) mean(rf[use] - rd[use]) else NA_real_
  key <- sprintf("L2F|boot|%s-U0|l2d_cpl|%s|oracle|lit2|all|all|fig2d", f, set)
  lo <- hi <- NA_real_
  if (any(use) && length(unique(e$base_id)) >= 6) {
    bases <- sort(unique(e$base_id), method = "radix"); nb <- length(bases)
    idx <- boot_idx(nb, km_seed(key), B)
    ub <- split(seq_len(nrow(e)), factor(e$base_id, levels = bases))
    hz <- e$horizon; bd <- e$base_default; pdv <- e$pred0_default; pf <- e[[paste0("pred0_", f)]]
    ds <- numeric(B)
    for (i in seq_len(B)) {
      u <- unlist(ub[idx[i, ]], use.names = FALSE)
      acc <- numeric(0)
      for (k in which(use)) { uk <- u[hz[u] == hs[k]]   # the set of horizons is fixed from the data (no 20-unit re-check inside a resample: this reading reproduces the stored interval)
        a <- rho_fun(bd[uk], pf[uk]); b <- rho_fun(bd[uk], pdv[uk]); if (is.finite(a) && is.finite(b)) acc <- c(acc, a - b) }
      ds[i] <- if (length(acc)) mean(acc) else NA_real_
    }
    q <- q95(ds[is.finite(ds)]); lo <- q[1]; hi <- q[2]
  }
  rows <- list()
  for (m in c("default", f)) for (k in seq_along(hs)) rows[[length(rows) + 1L]] <- data.frame(form = f, set = set, member = if (m == "default") "default" else paste0("F-L2d-", f), horizon = as.character(hs[k]), n_units = nh[k], rho_first = NA_real_, rho_default = NA_real_,
      rho = if (m == "default") rd[k] else rf[k], diff = NA_real_, ci_low = NA_real_, ci_high = NA_real_, status = "ok", stringsAsFactors = FALSE)
  rows[[length(rows) + 1L]] <- data.frame(form = f, set = set, member = "pair", horizon = "all", n_units = nrow(e), rho_first = NA_real_, rho_default = NA_real_, rho = NA_real_, diff = diffall, ci_low = lo, ci_high = hi, status = "ok", stringsAsFactors = FALSE)
  for (k in seq_along(hs)) rows[[length(rows) + 1L]] <- data.frame(form = f, set = set, member = "pair", horizon = as.character(hs[k]), n_units = nh[k], rho_first = rf[k], rho_default = rd[k], rho = NA_real_, diff = rf[k] - rd[k], ci_low = NA_real_, ci_high = NA_real_, status = "ok", stringsAsFactors = FALSE)
  do.call(rbind, rows)
}

build_mapfacts <- function(p) {
  out <- list()
  for (m in unique(p$member)) for (set in KR$sets_all) {
    x <- p[p$member == m & p$set == set, ]; wm <- !is.na(x$n_map)
    sm <- function(c) { v <- x[[c]]; if (all(is.na(v))) NA_real_ else sum(v, na.rm = TRUE) }
    md <- function(c) { v <- x[[c]]; if (all(is.na(v))) NA_real_ else stats::median(v, na.rm = TRUE) }
    mx <- function(c) { v <- x[[c]]; if (all(is.na(v))) NA_real_ else max(v, na.rm = TRUE) }
    out[[length(out) + 1L]] <- data.frame(member = sub("F-L2d-", "", m), set = set, n_pairs = nrow(x), n_with_maps = sum(wm), n_keys_differ = sum(x$same_keys == FALSE, na.rm = TRUE),
      n_in = sm("n_in"), median_share_diff_in = md("share_diff_in"), max_abs_in = mx("max_abs_in"), n_out_in = sm("n_out_in"), median_share_diff_out_in = md("share_diff_out_in"), max_abs_out_in = mx("max_abs_out_in"),
      n_out_out = sm("n_out_out"), median_share_diff_out_out = md("share_diff_out_out"), max_abs_out_out = mx("max_abs_out_out"), n_out = sm("n_out"), median_share_diff_out = md("share_diff_out"), max_abs_out = mx("max_abs_out"), stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}
