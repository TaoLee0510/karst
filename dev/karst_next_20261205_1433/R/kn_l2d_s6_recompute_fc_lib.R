# L2D_6.14b: independent re-computation of stage 6's forecast results. Written from the rules (amendment 2 5.4/5.5, amendment 3 6.5,
# U3/U4 note 14.4, stage-4 note 9.5, 9.6, 10, E1 2, 6, 7); none of the scorer's code was read.
suppressPackageStartupMessages({library(data.table); library(digest); library(matrixStats)})
FC <- Sys.getenv("RC_FC", "results_hpc/l2d/l2d_s6_20261220/fc_score/fc_s6_v1")
RC_OUT <- Sys.getenv("RC_OUT", "results_local/l2d_s6_recompute")
fc_read <- function(n) fread(file.path(FC, n), sep = "\t", na.strings = "NA", data.table = TRUE, showProgress = FALSE)
fc_seed <- function(key) { h <- digest(paste0("karst_next|", key), algo = "sha256", serialize = FALSE)
  as.integer((as.numeric(strtoi(substr(h, 1, 4), 16L)) * 65536 + strtoi(substr(h, 5, 8), 16L)) %% (2^31 - 1)) }
# index matrix for a key: bases sorted radix, n of them; B resamples
fc_idx <- function(n, key, B = 10000L) {
  had <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE); if (had) old <- get(".Random.seed", envir = .GlobalEnv)
  set.seed(fc_seed(key), kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  idx <- matrix(sample.int(n, n * B, replace = TRUE), nrow = B)
  if (had) assign(".Random.seed", old, envir = .GlobalEnv) else if (exists(".Random.seed", envir = .GlobalEnv)) rm(".Random.seed", envir = .GlobalEnv)
  idx
}
fc_meds <- function(v, idx) matrixStats::rowMedians(matrix(v[idx], nrow = nrow(idx)))
fc_q <- function(x) { x <- x[is.finite(x)]; if (!length(x)) c(NA_real_, NA_real_) else unname(stats::quantile(x, c(0.025, 0.975), type = 7)) }

MEMBERS <- c(U0 = "default", U2 = "F-L2d-U2", U3 = "F-L2d-U3", U3xb = "F-L2d-U3-xb", U4a = "F-L2d-U4a", U4axb = "F-L2d-U4a-xb", U4b = "F-L2d-U4b", U4bxb = "F-L2d-U4b-xb")
MEASURES <- c("log_score", "wasserstein_pred", "angle", "win_overlap", "win_cosine", "win_euclidean", "win_wasserstein", "ratio")
fc_set_keep <- function(u, set) switch(set, avg = grepl("avg_core|avg_ext", u$strata), avg_core = grepl("avg_core", u$strata), evt = grepl("evt", u$strata), bkg = grepl("bkg", u$strata), hng = grepl("hng", u$strata))

# wide table: one row per (dataset, arm, horizon); columns: <member>__status, <member>__<measure>
fc_wide <- function(u) {
  keys <- c("dataset_id", "arm", "horizon")
  base <- unique(u[member == "default", c(keys, "base_id", "group", "rate_id", "generator", "in_pilot", "strata", "truth_valid"), with = FALSE])
  w <- base
  for (m in unique(u$member)) {
    z <- u[member == m, c(keys, "status", MEASURES), with = FALSE]
    setnames(z, c("status", MEASURES), paste0(m, "__", c("status", MEASURES)))
    w <- merge(w, z, by = keys, all.x = TRUE)
  }
  w
}
ok_val <- function(w, m, meas) !is.na(w[[paste0(m, "__status")]]) & w[[paste0(m, "__status")]] == "ok" & is.finite(w[[paste0(m, "__", meas)]])

# one cell
fc_cell <- function(w, member, baseline, set, arm_, rate_set, split_by, level, meas, pair, tag = "", B = 10000L) {
  k <- fc_set_keep(w, set) & w$arm == arm_
  k <- k & (if (rate_set == "lit1-3") w$rate_id %in% c("lit1", "lit2", "lit3") else w$rate_id == rate_set)
  if (split_by == "group") k <- k & w$group == level
  if (split_by == "horizon") k <- k & w$horizon == as.integer(level)
  x <- w[k]
  res <- list(n_ds_planned = uniqueN(x$dataset_id), n_units_planned = nrow(x))
  tv <- x$truth_valid %in% TRUE
  fa <- tv & ok_val(x, member, meas); fb <- tv & ok_val(x, baseline, meas); ft <- tv & ok_val(x, "T", meas)
  E <- fa & fb & ft; Eab <- fa & fb
  res$n_units <- sum(E); res$n_units_ab <- sum(Eab)
  nf <- tv & !E; lf <- nf & !fa & fb & ft; lb <- nf & fa & !fb & ft; lt <- nf & fa & fb & !ft
  res$n_lost_first <- sum(lf); res$n_lost_baseline <- sum(lb); res$n_lost_T <- sum(lt); res$n_lost_several <- sum(nf) - sum(lf) - sum(lb) - sum(lt)
  d <- x[[paste0(member, "__", meas)]] - x[[paste0(baseline, "__", meas)]]
  g <- x[[paste0("T__", meas)]] - x[[paste0(baseline, "__", meas)]]
  de <- data.table(base_id = x$base_id[E], d = d[E], g = g[E])[, .(d = mean(d), g = mean(g)), by = base_id]
  de <- de[order(as.character(base_id), method = "radix")]
  nb <- nrow(de); res$n_base <- nb
  key <- paste("L2F|boot", pair, "l2d_s6", set, arm_, rate_set, split_by, level, meas, sep = "|")
  res$key <- key; res$seed <- fc_seed(key)
  nas <- list(D = NA_real_, D_low = NA_real_, D_high = NA_real_, gamma = NA_real_, gamma_low = NA_real_, gamma_high = NA_real_, ratio = NA_real_, ratio_low = NA_real_, ratio_high = NA_real_, n_boot_gamma_nonpos = NA_integer_)
  if (nb < 6) { res$status <- "not evaluable"; res <- c(res, nas, list(D_wide = NA_real_, D_wide_low = NA_real_, D_wide_high = NA_real_)); return(res) }
  idx <- fc_idx(nb, key, B)
  Dm <- fc_meds(de$d, idx); Gm <- fc_meds(de$g, idx)
  D <- median(de$d); G <- median(de$g); dq <- fc_q(Dm); gq <- fc_q(Gm)
  res$status <- "ok"; res$D <- D; res$D_low <- dq[1]; res$D_high <- dq[2]; res$gamma <- G; res$gamma_low <- gq[1]; res$gamma_high <- gq[2]
  res$ratio <- NA_real_; res$ratio_low <- NA_real_; res$ratio_high <- NA_real_
  res$n_boot_gamma_nonpos <- sum(is.finite(Gm) & Gm <= 0)
  if (is.finite(gq[1]) && gq[1] > 0) { res$ratio <- D / G; pos <- is.finite(Gm) & Gm > 0; rq <- fc_q(Dm[pos] / Gm[pos]); res$ratio_low <- rq[1]; res$ratio_high <- rq[2] }
  # wide: units evaluable for the two members whatever T
  dw <- data.table(base_id = x$base_id[Eab], d = d[Eab])[, .(d = mean(d)), by = base_id][order(as.character(base_id), method = "radix")]
  if (nrow(dw) < 6) { res$D_wide <- NA_real_; res$D_wide_low <- NA_real_; res$D_wide_high <- NA_real_ }
  else { kw <- paste("L2F|boot", pair, "l2d_s6", set, arm_, rate_set, paste0(split_by, "_wide"), level, meas, sep = "|")
    iw <- fc_idx(nrow(dw), kw); q <- fc_q(fc_meds(dw$d, iw)); res$D_wide <- median(dw$d); res$D_wide_low <- q[1]; res$D_wide_high <- q[2] }
  res
}

# position cell: units evaluable for default, member, N and T together
MEMBER_OF <- c(U3 = "F-L2d-U3", U4a = "F-L2d-U4a", U4b = "F-L2d-U4b", U2 = "F-L2d-U2", U3xb = "F-L2d-U3-xb", U4axb = "F-L2d-U4a-xb", U4bxb = "F-L2d-U4b-xb")
fc_position <- function(w, form, set, arm_, rate_set, split_by, level) {
  mem <- MEMBER_OF[[form]]
  k <- fc_set_keep(w, set) & w$arm == arm_ & (if (rate_set == "lit1-3") w$rate_id %in% c("lit1", "lit2", "lit3") else w$rate_id == rate_set)
  if (split_by == "group") k <- k & w$group == level
  if (split_by == "horizon") k <- k & w$horizon == as.integer(level)
  x <- w[k]; E <- (x$truth_valid %in% TRUE) & ok_val(x, "default", "log_score") & ok_val(x, mem, "log_score") & ok_val(x, "N", "log_score") & ok_val(x, "T", "log_score")
  x <- x[E]
  key <- paste("L2F|boot", paste0(form, "-position"), "l2d_s6", set, arm_, rate_set, split_by, level, "log_score", sep = "|")
  members <- c("default", mem, "N", "T")
  nb_ids <- sort(unique(as.character(x$base_id)), method = "radix"); nb <- length(nb_ids)
  out <- list()
  if (nb < 6) { for (m in members) out[[m]] <- data.table(member = m, n_units = nrow(x), n_base = nb, mean_level = if (nrow(x)) mean(x[[paste0(m, "__log_score")]]) else NA_real_, G = NA_real_, G_low = NA_real_, G_high = NA_real_, pos = NA_real_, pos_low = NA_real_, pos_high = NA_real_, ratio_median = NA_real_, ratio_low = NA_real_, ratio_high = NA_real_, key_text = key, seed = fc_seed(key)); r_ <- rbindlist(out); setnames(r_, "key_text", "key"); return(r_) }
  idx <- fc_idx(nb, key); bid <- as.character(x$base_id)
  pbm <- function(v) { s <- tapply(v, factor(bid, levels = nb_ids), mean); as.numeric(s) }
  gm <- lapply(members, function(m) pbm(x[[paste0(m, "__log_score")]] - x[["N__log_score"]])); names(gm) <- members
  Gt <- gm[["T"]]; GtM <- fc_meds(Gt, idx); GtLow <- fc_q(GtM)[1]
  for (m in members) {
    G <- median(gm[[m]]); Gs <- fc_meds(gm[[m]], idx); q <- fc_q(Gs)
    pos <- NA_real_; pl <- NA_real_; ph <- NA_real_
    if (is.finite(fc_q(GtM)[1]) && GtLow > 0) { pos <- G / median(Gt); ok <- is.finite(GtM) & GtM > 0; pq <- fc_q(Gs[ok] / GtM[ok]); pl <- pq[1]; ph <- pq[2] }
    rv <- x[[paste0(m, "__ratio")]]
    rb <- tapply(rv, factor(bid, levels = nb_ids), function(z) { z <- z[is.finite(z)]; if (length(z)) median(z) else NA_real_ }); rb <- as.numeric(rb)
    rq <- if (all(is.finite(rb))) fc_q(fc_meds(rb, idx)) else c(NA_real_, NA_real_)
    out[[m]] <- data.table(member = m, n_units = nrow(x), n_base = nb, mean_level = median(pbm(x[[paste0(m, "__log_score")]])), G = G, G_low = q[1], G_high = q[2], pos = pos, pos_low = pl, pos_high = ph,
      ratio_median = median(rb, na.rm = TRUE), ratio_low = rq[1], ratio_high = rq[2], key_text = key, seed = fc_seed(key))
  }
  r_ <- rbindlist(out); setnames(r_, "key_text", "key"); r_
}

# Fig. 2d: Spearman of the observed distance moved (base) and the predicted one (pred0) per horizon
fc_rho <- function(base, pred0) {
  ok <- is.finite(base) & is.finite(pred0); b <- base[ok]; p <- pred0[ok]
  if (length(b) < 3 || length(unique(b)) < 2) return(NA_real_)
  if (length(unique(p)) < 2) return(0)
  suppressWarnings(stats::cor(rank(b), rank(p)))
}
fc_fig2d <- function(u, form, set, arm_, rate_set) {
  mem <- MEMBER_OF[[form]]
  x <- u[arm == arm_ & fc_set_keep(u, set) & (if (rate_set == "lit1-3") rate_id %in% c("lit1", "lit2", "lit3") else rate_id == rate_set)]
  keys <- c("dataset_id", "arm", "horizon")
  take <- function(m) { z <- x[member == m, c(keys, "base_id", "status", "log_score", "truth_valid", "base", "pred0"), with = FALSE]; setnames(z, c("status", "log_score", "truth_valid", "base", "pred0"), paste0(c("st", "ls", "tv", "base", "pred0"), "_", sub("-", "", m))); z }
  a <- take("default"); b <- take(mem); t_ <- take("T")
  z <- merge(merge(a[, c(keys, "base_id", "st_default", "ls_default", "tv_default", "base_default", "pred0_default"), with = FALSE], b[, -"base_id", with = FALSE], by = keys), t_[, c(keys, "st_T", "ls_T"), with = FALSE], by = keys)
  mn <- sub("-", "", mem)
  E <- (z$tv_default %in% TRUE) & z$st_default == "ok" & is.finite(z$ls_default) & z[[paste0("st_", mn)]] == "ok" & is.finite(z[[paste0("ls_", mn)]]) & z$st_T == "ok" & is.finite(z$ls_T)
  z <- z[E]
  list(z = z, mn = mn)
}
