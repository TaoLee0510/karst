# L2D_6.14a: independent re-computation of stage 6's fit results (written from the rules, not from the scorer).
# Part 1: tables, seeds, bootstrap, word rules.
suppressPackageStartupMessages({library(data.table); library(digest)})

RC_TAB  <- Sys.getenv("RC_TAB",  "results_hpc/l2d/l2d_s6_20261220/tables")
RC_UNITS <- Sys.getenv("RC_UNITS", "results_local/l2d_s6_recompute/input/l2d_s6_units.tsv.gz")
RC_OUT  <- Sys.getenv("RC_OUT",  "results_local/l2d_s6_recompute")

rc_read <- function(name) {
  f <- file.path(RC_TAB, name)
  fread(f, sep = "\t", na.strings = "NA", data.table = TRUE, showProgress = FALSE)
}

# seed: first 8 hex digits of SHA-256 of "karst_next|<key>" (UTF-8, no serialisation);
# first 4 hex digits * 65536 + next 4 hex digits, modulo 2^31 - 1.
rc_seed <- function(key) {
  h <- digest(paste0("karst_next|", key), algo = "sha256", serialize = FALSE)
  hi <- strtoi(substr(h, 1, 4), 16L); lo <- strtoi(substr(h, 5, 8), 16L)
  as.integer((as.numeric(hi) * 65536 + lo) %% (2^31 - 1))
}

# bootstrap median of whole bases. vals: named by base id or plain vector with ids.
# returns list(n, median, lo, hi). Follows rules (1) to (8) of the brief.
rc_boot <- function(vals, ids, key, B = 10000L) {
  o <- order(as.character(ids), method = "radix")
  v <- vals[o]
  v <- v[is.finite(v)]
  n <- length(v)
  if (n < 5L) return(list(n = n, median = NA_real_, lo = NA_real_, hi = NA_real_, seed = rc_seed(key)))
  med <- stats::median(v)
  if (n == 5L) return(list(n = n, median = med, lo = min(v), hi = max(v), seed = rc_seed(key)))
  had <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  if (had) old <- get(".Random.seed", envir = .GlobalEnv)
  on.exit(if (had) assign(".Random.seed", old, envir = .GlobalEnv) else if (exists(".Random.seed", envir = .GlobalEnv)) rm(".Random.seed", envir = .GlobalEnv))
  sd <- rc_seed(key)
  set.seed(sd, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  idx <- sample.int(n, n * B, replace = TRUE)
  m <- matrix(v[idx], nrow = B)
  meds <- if (requireNamespace("matrixStats", quietly = TRUE)) matrixStats::rowMedians(m) else apply(m, 1L, stats::median)
  q <- stats::quantile(meds, c(0.025, 0.975), type = 7, names = FALSE)
  list(n = n, median = med, lo = q[1], hi = q[2], seed = sd)
}

# words of 6.1 of stage 4: tolerance t
rc_word <- function(m, lo, hi, n, t) {
  if (n < 5L || !is.finite(m) || !is.finite(lo) || !is.finite(hi)) return("open")
  if (m > 1 + t && lo > 1) return("cost")
  if (m < 1 - t && hi < 1) return("help")
  if (lo >= 1 - t && hi <= 1 + t) return("none")
  "open"
}
rc_sign <- function(lo, hi, about, n) {
  if (n < 5L || !is.finite(lo) || !is.finite(hi)) return("too little to tell")
  if (lo > about) return("higher")
  if (hi < about) return("lower")
  "no difference shown"
}

# comparison helper
rc_cmp <- function(mine, stored, keys, cols, tol = 1e-10, label = "") {
  m <- merge(mine, stored, by = keys, suffixes = c(".mine", ".st"), all = TRUE)
  res <- list()
  for (cn in cols) {
    a <- m[[paste0(cn, ".mine")]]; b <- m[[paste0(cn, ".st")]]
    if (is.numeric(a) || is.numeric(b) || is.integer(a) || is.integer(b)) {
      a <- as.numeric(a); b <- as.numeric(b)
      both <- is.finite(a) & is.finite(b)
      bad <- (is.na(a) != is.na(b)) | (both & abs(a - b) > tol * pmax(1, 0))
      bad[is.na(bad)] <- FALSE
      bad <- bad | (is.infinite(a) != is.infinite(b))
    } else {
      a <- as.character(a); b <- as.character(b)
      bad <- !((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b))
    }
    res[[cn]] <- data.table(col = cn, n_compared = length(a), n_differ = sum(bad), first_bad = which(bad)[seq_len(min(5, sum(bad)))])
  }
  list(merged = m, summary = rbindlist(res))
}

# ---- units ---------------------------------------------------------------------------------------
rc_units <- function() {
  u <- fread(RC_UNITS, sep = "\t", na.strings = "NA", data.table = TRUE, showProgress = FALSE)
  u
}
RC_STRAT <- c(avg = "in_avg", avg_core = "in_avg_core", evt = "in_evt", bkg = "in_bkg", hng = "in_hng")
# rows of the units table for a stratum, arm and rate set
rc_sub <- function(u, stratum, arm_, rate_) {
  keep <- u[[RC_STRAT[[stratum]]]] & u[["arm"]] == arm_
  if (rate_ != "lit1-3") keep <- keep & u[["rate_id"]] == rate_
  u[keep]
}

# unit-level facts that do not depend on the form (is_form_ref is NA on U0 rows: copy it over)
rc_prep_units <- function(u) {
  u[, ukey := paste(dataset_id, arm, major, chrom, sep = "|")]
  r <- u[!is.na(is_form_ref), .(is_ref = is_form_ref[1L]), by = ukey]
  u[r, is_ref := i.is_ref, on = "ukey"]
  u[, one_sided := class_p %in% c("gain_only", "loss_only")]
  u[, has_lev := is.finite(lev_fit)]
  u
}

# split filter: returns logical over rows of x. Splits and levels as the tables name them.
rc_split_keep <- function(x, split_by, level, one_sided_only = FALSE) {
  k <- switch(split_by,
    none = rep(TRUE, nrow(x)),
    reference = if (level == "reference") x$is_ref %in% TRUE else x$is_ref %in% FALSE,
    x_bin = x$x_bin == level,
    group = x$group == level,
    generator = x$generator == level,
    rate = x$rate_id == level,
    evt_mark = if (level == "none") x$marked_side %in% c("none", "uninformed") else x$marked_side == level,
    hinge = x$hinge == level,
    hinge_major = (x$hinge == "off_hinge") & (if (level == "major") (x$informed_is_major %in% TRUE) else (x$informed_is_major %in% FALSE)),
    d1_class = x$d1_class %in% level,
    d1_crossed = { p <- strsplit(level, ":", fixed = TRUE)[[1]]; (x$d1_class %in% p[1]) & (x$crossed %in% identical(p[2], "crossed")) },
    stop("unknown split ", split_by))
  k
}

# ---- unit subsets for a cell ---------------------------------------------------------------------
# unit_set: common, pair (same rows here: the units table holds the common set only), common_lev / pair_lev
# (one-sided units whose major has a level), datasets and evt_units are handled elsewhere.
rc_cell_units <- function(u, stratum, arm_, rate_, unit_set, split_by, level) {
  xs <- rc_sub(u, stratum, arm_, rate_)
  if (unit_set %in% c("common_lev", "pair_lev")) xs <- xs[xs$has_lev & xs$one_sided]
  if (split_by %in% c("evt_mark")) xs <- xs[xs$one_sided]
  xs[rc_split_keep(xs, split_by, level)]
}

# ---- Cu / Ci family -------------------------------------------------------------------------------
rc_cu_family <- function(xs, F, R) {
  U <- xs[one_sided == TRUE, .(base_id, form, dataset_id, e = err_unf, en = errn_unf)]
  g <- xs[gain_obs == TRUE, .(base_id, form, dataset_id, e = err_gain, en = err_gain - off_gain)]
  l <- xs[loss_obs == TRUE, .(base_id, form, dataset_id, e = err_loss, en = err_loss - off_loss)]
  I <- rbind(g, l)
  agg <- function(S, f) S[form == f, .(ss = sum(e^2), ssn = sum(en^2), n = .N, nd = uniqueN(dataset_id)), by = base_id]
  out <- list()
  for (nm in c("u", "i")) {
    S <- if (nm == "u") U else I
    m <- merge(agg(S, F), agg(S, R), by = "base_id", suffixes = c("", ".r"))
    tot <- c(ss = sum(m$ss), ss.r = sum(m$ss.r), ssn = sum(m$ssn), ssn.r = sum(m$ssn.r))  # all sides of the cell, before the base rule
    m <- m[n >= 20 & nd >= 3 & ss.r > 0]
    attr(m, "tot") <- tot
    m[, `:=`(C = sqrt(ss / ss.r), Cn = sqrt(ssn / ssn.r), EF = sqrt(ss / n), E0 = sqrt(ss.r / n),
             EFn = sqrt(ssn / n), E0n = sqrt(ssn.r / n))]
    out[[nm]] <- m
  }
  out
}

# ---- M4 family ---------------------------------------------------------------------------------------
rc_m4_family <- function(xs, F) {
  z <- xs[form == F & one_sided == TRUE & has_lev == TRUE]
  res <- list()
  for (sc in c("raw", "s", "n")) {
    e0 <- if (sc == "n") z$err_A0n else z$err_A0
    e1 <- switch(sc, raw = z$err_A1, s = z$err_A1s, n = z$err_A1n)
    d <- data.table(base_id = z$base_id, dataset_id = z$dataset_id, theta = z$theta, e0 = e0, e1 = e1)
    a <- d[, .(n = .N, nd = uniqueN(dataset_id), A0 = sqrt(mean(e0^2)), A1 = sqrt(mean(e1^2)),
               msU = mean((e0 - e1)^2), cross = mean((e0 - e1) * (-e1)),
               low_A0 = mean(e0 <= -theta), high_A0 = mean(e0 >= theta),
               low_A1 = mean(e1 <= -theta), high_A1 = mean(e1 >= theta)), by = base_id]
    a <- a[n >= 20 & nd >= 3 & A1 > 0]
    a[, ratio := A0 / A1]
    a[, scale := sc]
    res[[sc]] <- a
  }
  rbindlist(res)
}

# ---- M2 / M3 (coupling) --------------------------------------------------------------------------------
# One-sided units whose major has a level and whose informed side is not a major. Informed side: gain for gain_only.
rc_m23_family <- function(xs, F) {
  z <- xs[form == F & one_sided == TRUE & has_lev == TRUE & informed_is_major %in% FALSE]
  gi <- z$class_p == "gain_only"
  p_inf <- ifelse(gi, z$p_gain, z$p_loss);  p_unf <- ifelse(gi, z$p_loss, z$p_gain)
  o_inf <- ifelse(gi, z$off_gain, z$off_loss); o_unf <- ifelse(gi, z$off_loss, z$off_gain)
  t_inf <- ifelse(gi, z$t_gain, z$t_loss);  t_unf <- ifelse(gi, z$t_loss, z$t_gain)
  g_inf <- ifelse(gi, z$g_gain, z$g_loss);  g_unf <- ifelse(gi, z$g_loss, z$g_gain)
  d <- data.table(base_id = z$base_id, dataset_id = z$dataset_id,
    I = p_inf - z$lev_fit, U = p_unf - z$lev_fit,
    In = (p_inf - o_inf) - z$levn_fit, Un = (p_unf - o_unf) - z$levn_fit,
    Ig = g_inf - z$levg_fit_p, Ug = g_unf - z$levg_fit_p,
    sI = p_inf - z$levA_fit, sI2 = p_inf - z$levB_fit, sU = p_unf - z$levB_fit,
    tI = t_inf - z$lev_true, tU = t_unf - z$lev_true,
    tsI = t_inf - z$levA_true, tsI2 = t_inf - z$levB_true, tsU = t_unf - z$levB_true)
  slope <- function(num, den) { ok <- is.finite(num) & is.finite(den); list(n = sum(ok), s_num = sum(num[ok]), s_den = sum(den[ok])) }
  a <- d[, {
    r1 <- slope(U * I, I^2); r2 <- slope(Un * In, In^2); r3 <- slope(Ug * Ig, Ig^2)
    r4 <- slope(sU * sI, sI * sI2); r5 <- slope(tU * tI, tI^2); r6 <- slope(tsU * tsI, tsI * tsI2)
    .(n1 = r1$n, d1 = r1$s_den, v1 = r1$s_num / r1$s_den, n2 = r2$n, d2 = r2$s_den, v2 = r2$s_num / r2$s_den,
      n3 = r3$n, d3 = r3$s_den, v3 = r3$s_num / r3$s_den, n4 = r4$n, d4 = r4$s_den, v4 = r4$s_num / r4$s_den,
      n5 = r5$n, d5 = r5$s_den, v5 = r5$s_num / r5$s_den, n6 = r6$n, d6 = r6$s_den, v6 = r6$s_num / r6$s_den,
      nd1 = uniqueN(dataset_id[is.finite(U * I)]), nd2 = uniqueN(dataset_id[is.finite(Un * In)]),
      nd3 = uniqueN(dataset_id[is.finite(Ug * Ig)]), nd4 = uniqueN(dataset_id[is.finite(sU * sI * sI2)]),
      nd5 = uniqueN(dataset_id[is.finite(tU * tI)]), nd6 = uniqueN(dataset_id[is.finite(tsU * tsI * tsI2)]))
  }, by = base_id]
  mk <- function(i, name) { w <- a[get(paste0("n", i)) >= 20 & get(paste0("nd", i)) >= 3 & get(paste0("d", i)) > 0, .(base_id, value = get(paste0("v", i)), n = get(paste0("n", i)), nd = get(paste0("nd", i)))]; w[, measure := name]; w }
  rbind(mk(1, "m2_slope"), mk(2, "m2_net"), mk(3, "m2_g"), mk(4, "m2_split"), mk(5, "m3_slope"), mk(6, "m3_split"))
}

# ---- package D: per-data-set paired table (from dscores) ---------------------------------------------
RC_PAIRS <- list(c("U2", "U0"), c("U3", "U0"), c("U4a", "U0"), c("U4b", "U0"), c("U3", "U2"), c("U4a", "U3"), c("U4b", "U4a"))
RC_GAIN_SCORES <- c("rmse_d0", "rmse_d1", "rmse_d2", "edge_rmse_d0", "edge_rmse_d1", "edge_rmse_d2")
rc_d_table <- function(ds) {
  skip <- c("dataset_id", "base_id", "arm", "form", "fit_id", "status", "truth_valid", "group", "rate_id", "theta")
  scores <- setdiff(names(ds)[vapply(ds, is.numeric, TRUE)], skip)
  out <- list()
  for (p in RC_PAIRS) {
    a <- ds[form == p[1]]; r <- ds[form == p[2]]
    m <- merge(a, r, by = c("dataset_id", "arm"), suffixes = c(".a", ".r"))
    for (s in scores) {
      va <- m[[paste0(s, ".a")]]; vr <- m[[paste0(s, ".r")]]
      ok <- (m$truth_valid.a %in% TRUE) & (m$status.a == "ok") & (m$status.r == "ok") & is.finite(va) & is.finite(vr)
      dif <- ifelse(ok, va - vr, NA_real_)
      gn <- if (s %in% RC_GAIN_SCORES) ifelse(ok & vr != 0, 1 - va / vr, NA_real_) else rep(NA_real_, length(va))
      out[[length(out) + 1L]] <- data.table(dataset_id = m$dataset_id, base_id = m$base_id.a, arm = m$arm,
        form = if (p[2] == "U0") p[1] else paste0(p[1], ":", p[2]), score = s,
        value = ifelse(ok, va, NA_real_), value_ref = ifelse(ok, vr, NA_real_), diff = dif, gain = gn, evaluable = ok)
    }
  }
  rbindlist(out)
}

# data set attributes (strata flags, rate, group, generator) from the fits table
rc_dataset_attr <- function(fits) {
  fl <- c("in_avg", "in_avg_core", "in_evt", "in_bkg", "in_hng")
  a <- fits[, c("dataset_id", "arm", "group", "rate_id", "generator", fl), with = FALSE]
  a[!duplicated(a[, .(dataset_id, arm)])]
}
# datasets of a cell
rc_cell_datasets <- function(attr, stratum, arm_, rate_, split_by, level) {
  k <- attr[[RC_STRAT[[stratum]]]] & attr$arm == arm_
  if (rate_ != "lit1-3") k <- k & attr$rate_id == rate_
  if (split_by == "group") k <- k & attr$group == level
  if (split_by == "generator") k <- k & attr$generator == level
  attr[k]
}
# per-base package-D values of one cell: D:, G:, R_d
rc_d_family <- function(dtab, ds, dsets, form_) {
  fr <- strsplit(form_, ":", fixed = TRUE)[[1]]; F <- fr[1]; R <- if (length(fr) > 1) fr[2] else "U0"
  key <- dsets[, .(dataset_id, arm)]
  x <- dtab[form == form_][key, on = c("dataset_id", "arm"), nomatch = 0][evaluable == TRUE]
  a <- x[, .(value = mean(diff), n = .N), by = .(base_id, score)]
  a[, measure := paste0("D:", score)]
  g <- x[!is.na(gain), .(value = mean(gain), n = .N), by = .(base_id, score)]
  g[, measure := paste0("G:", score)]
  # R_d
  fa <- ds[form == F][key, on = c("dataset_id", "arm"), nomatch = 0]
  fr_ <- ds[form == R][key, on = c("dataset_id", "arm"), nomatch = 0]
  m <- merge(fa, fr_, by = c("dataset_id", "arm"), suffixes = c(".a", ".r"))
  rl <- list()
  for (dd in 0:2) {
    nn <- m[[paste0("n_nodes_d", dd, ".a")]]; nr <- m[[paste0("n_nodes_d", dd, ".r")]]
    ra <- m[[paste0("rmse_d", dd, ".a")]]; rr <- m[[paste0("rmse_d", dd, ".r")]]
    ok <- (m$truth_valid.a %in% TRUE) & (m$status.a == "ok") & (m$status.r == "ok") & is.finite(ra) & is.finite(rr) & is.finite(nn)
    if (any(ok & nn != nr, na.rm = TRUE)) stop("n_nodes_d differs between forms")
    t <- data.table(base_id = m$base_id.a, ok = ok, num = nn * ra^2, den = nn * rr^2, nn = nn)[ok == TRUE]
    r <- t[, .(value = sqrt(sum(num) / sum(den)), nsum = sum(nn), n = .N, den = sum(den)), by = base_id]
    r <- r[nsum >= 20 & n >= 3 & den > 0]
    r[, measure := paste0("R_d", dd)]
    rl[[dd + 1]] <- r[, .(base_id, value, n, measure)]
  }
  rbind(a[, .(base_id, value, n, measure)], g[, .(base_id, value, n, measure)], rbindlist(rl))
}

# ---- Tao's point (evt units) ---------------------------------------------------------------------------
# level text: <mark>;<at_reference>;<hinge>;<rule>. mark all/informed/both; at_reference all/yes; hinge all/at_hinge/off_hinge.
rc_evt_family <- function(xs, F, level, nd_min = 3L) {
  p <- strsplit(level, ";", fixed = TRUE)[[1]]
  mark <- p[1]; atref <- p[2]; hing <- p[3]; rule <- p[4]
  min_units <- if (grepl("^10 units", rule)) 10L else 20L
  z <- xs[evt_unit == TRUE]
  if (mark != "all") z <- z[marked_side == mark]
  if (atref == "yes") z <- z[is_ref %in% TRUE]
  if (hing != "all") z <- z[hinge == hing]
  u0 <- z[form == "U0", .(ukey, base_id, dataset_id, theta, low0 = errn_unf <= -theta, low0r = err_unf <= -theta)]
  uf <- z[form == F, .(ukey, lowF = errn_unf <= -theta, lowFr = err_unf <= -theta)]
  m <- merge(u0, uf, by = "ukey")
  res <- list()
  for (sc in c("raw", "net")) {
    a0 <- if (sc == "raw") m$low0r else m$low0; aF <- if (sc == "raw") m$lowFr else m$lowF
    d <- data.table(base_id = m$base_id, dataset_id = m$dataset_id, a0 = a0, aF = aF)
    r <- d[, .(n = .N, nd = uniqueN(dataset_id), diff = mean(aF) - mean(a0), sF = mean(aF), s0 = mean(a0),
               c_u0 = sum(a0 & !aF), c_f = sum(!a0 & aF), c_b = sum(a0 & aF), c_n = sum(!a0 & !aF)), by = base_id]
    r <- r[n >= min_units & nd >= nd_min]
    r[, scale := sc]
    res[[sc]] <- r
  }
  list(base = rbindlist(res), n_units_all = nrow(m), pool = m)
}

# ---- U4: silent-data reference, flags, displacement -------------------------------------------------------
RC_T1a <- 0.0212; RC_T2a <- 0.0283; RC_Tb <- 0.0528; RC_T2b <- 0.0576; RC_DELTA <- 0.05
# derivative of P in pi (up to the positive factor 1 / (2 * 1.5^2) * 1/2): u/pi - v/(1-pi)
rc_dP <- function(pi_, T, p) {
  u <- log(T * sqrt(pi_)) - log(0.01 * sqrt(2) * sqrt(p)); v <- log(T * sqrt(1 - pi_)) - log(0.01 * sqrt(2) * sqrt(1 - p))
  u / pi_ - v / (1 - pi_)
}
# stationary points of P on (0, 1): minima and maxima (saddles)
rc_stationary <- function(T, p) {
  g <- plogis(seq(-30, 30, length.out = 60001)); d <- rc_dP(g, T, p)
  s <- sign(d); idx <- which(s[-1] != s[-length(s)] & is.finite(d[-1]) & is.finite(d[-length(d)]))
  roots <- vapply(idx, function(i) uniroot(function(x) rc_dP(x, T, p), c(g[i], g[i + 1]), tol = 1e-15)$root, 0)
  mn <- roots[vapply(idx, function(i) d[i] < 0 && d[i + 1] > 0, TRUE)]
  mx <- roots[vapply(idx, function(i) d[i] > 0 && d[i + 1] < 0, TRUE)]
  list(min = sort(mn), max = sort(mx))
}
# one U4 fit: setting "a" (p = 0.5) or "b" (p = 0.1); sd, ss = fitted scales; returns flag, kind, pi_ref, branch, pi_ref_in
rc_u4_fit <- function(setting, sd_, ss_) {
  p <- if (setting == "U4a") 0.5 else 0.1
  T <- sqrt(sd_^2 + ss_^2); pi_ <- sd_^2 / T^2
  bnd <- function(x) any(abs(log(x) - log(c(1e-4, 0.5))) < 1e-6)
  out <- list(total = T, share = pi_, flag = NA_character_, kind = NA_character_, pi_ref = NA_real_, pi_ref_in = NA_real_)
  if (bnd(sd_) || bnd(ss_)) { out$flag <- "bound"; return(out) }
  st <- rc_stationary(T, p)
  if (setting == "U4a") {
    if (T < RC_T1a) { out$flag <- "one"; out$pi_ref <- 0.5 }
    else if (T <= RC_T2a) { out$flag <- "edge"; out$kind <- "threshold" }
    else if (pi_ > 0.5 + RC_DELTA) { out$flag <- "upper"; out$pi_ref <- max(st$min) }
    else if (pi_ < 0.5 - RC_DELTA) { out$flag <- "lower"; out$pi_ref <- min(st$min) }
    else { out$flag <- "edge"; out$kind <- "saddle" }
  } else {
    if (T < RC_Tb) { out$flag <- "one"; out$pi_ref <- st$min[1] }
    else {
      pi_s <- st$max[1]
      if (pi_ < pi_s - RC_DELTA) { out$flag <- "lower"; out$pi_ref <- min(st$min) }
      else if (pi_ > pi_s + RC_DELTA && T > RC_T2b) { out$flag <- "upper"; out$pi_ref <- max(st$min) }
      else { out$flag <- "edge"; out$kind <- if (T <= RC_T2b) "threshold" else "saddle" }
    }
  }
  out$pi_ref_in <- out$pi_ref
  if (out$flag == "edge" && identical(out$kind, "saddle")) out$pi_ref_in <- if (pi_ >= 0.5) max(st$min) else min(st$min)
  out
}
