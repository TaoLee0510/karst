# L2D_4.14: independent re-computation of stage 4 (fits and forecasts) from the tables alone.
# Written from the rules of PLAN_L2d_AMENDMENT_2_r2.md sections 4-5, design/D2d_STAGE4_r2.md sections 5-7, 9.5-9.6, 10,
# design/E1_FORECAST_MEASURES.md 2, 6, 7 and design/D1_MEASURES.md 6-8. No stage-4 scorer code was read.
# Usage: Rscript R/kn_l2d_s4_recompute.R <part>   with part in {fits, forecasts}
suppressMessages({library(data.table); library(digest)})
STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
ROOT  <- file.path(STUDY, "results_hpc/l2d/l2d_s4_20261219")
TAB   <- file.path(ROOT, "tables")
FCD   <- file.path(ROOT, "fc_score/s413c")
OUT   <- file.path(STUDY, "results_local/l2d_s4_recompute")
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NB <- 10000L

# ---- seed rule (brief): first 8 hex of SHA-256 of "karst_next|<key>", first 4 hex * 65536 + next 4, mod 2^31-1
km_seed <- function(key) {
  h <- digest(paste0("karst_next|", key), algo = "sha256", serialize = FALSE)
  as.integer((strtoi(substr(h, 1, 4), 16L) * 65536 + strtoi(substr(h, 5, 8), 16L)) %% (2^31 - 1))
}
with_boot_rng <- function(seed, expr) {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  if (had) old <- get(".Random.seed", envir = globalenv())
  on.exit({ if (had) assign(".Random.seed", old, envir = globalenv()) else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv()) })
  suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection"))
  set.seed(seed)
  force(expr)
}
# fits: median with interval from per-base values (brief rules 1-9)
boot_median <- function(vals, ids, key, B = NB) {
  o <- order(as.character(ids), method = "radix"); vals <- vals[o]
  vals <- vals[is.finite(vals)]; n <- length(vals)
  seed <- km_seed(key)
  if (n < 5) return(list(n = n, median = NA_real_, lo = NA_real_, hi = NA_real_, seed = seed))
  med <- stats::median(vals)
  if (n == 5) return(list(n = n, median = med, lo = min(vals), hi = max(vals), seed = seed))
  meds <- with_boot_rng(seed, {
    idx <- matrix(sample.int(n, n * B, replace = TRUE), nrow = B)
    matrixStats::rowMedians(matrix(vals[idx], nrow = B))
  })
  q <- stats::quantile(meds, c(0.025, 0.975), type = 7, names = FALSE)
  list(n = n, median = med, lo = q[1], hi = q[2], seed = seed)
}

# ======================= FITS =======================
GRP <- list(pool3 = c("iso", "chr", "ctx"), all5 = c("iso", "chr", "ctx", "bg-G", "bg-MG"),
            iso = "iso", chr = "chr", ctx = "ctx", `bg-G` = "bg-G", `bg-MG` = "bg-MG")
ARMRATE <- list(c("oracle", "lit1-3"), c("oracle", "lit1"), c("oracle", "lit2"), c("oracle", "lit3"),
                c("default", "lit1-3"), c("default", "lit1"), c("default", "lit2"), c("default", "lit3"),
                c("both", "r1"))
rate_ids <- function(rs) if (rs == "lit1-3") c("lit1", "lit2", "lit3") else rs

rmse <- function(x) sqrt(mean(x^2))
word_of <- function(m, lo, hi, n, t) {          # note 6.1
  if (n < 5 || !is.finite(m) || !is.finite(lo) || !is.finite(hi)) return("open")
  if (m > 1 + t && lo > 1) return("cost")
  if (m < 1 - t && hi < 1) return("help")
  if (lo >= 1 - t && hi <= 1 + t) return("none")
  "open"
}

read_units_raw <- function() fread(cmd = paste0("gzip -dc ", file.path(TAB, "l2d_s4_units.tsv.gz")), sep = "\t", data.table = TRUE)
load_units <- function() {
  u <- read_units_raw()
  u <- u[in_pair == TRUE & has_value == TRUE]
  key <- c("dataset_id", "arm", "major", "chrom")
  u0 <- u[form == "U0"]; u2 <- u[form == "U2"]
  setkeyv(u0, key); setkeyv(u2, key)
  stopifnot(nrow(u0) == nrow(u2), identical(u0[, ..key], u2[, ..key]))
  W <- u2[, .(dataset_id, arm, major, chrom, base_id, group, rate_id, generator, in_pilot, x_bin, marked_side, class_p,
              ref = is_form_ref, theta, gain_obs, loss_obs, lev = !is.na(lev_fit_pair))]
  W[, `:=`(
    u_e2 = u2$err_unf, u_e0 = u0$err_unf, u_n2 = u2$errn_unf, u_n0 = u0$errn_unf,
    g_e2 = u2$err_gain, g_e0 = u0$err_gain, g_n2 = u2$err_gain - u2$off_gain, g_n0 = u0$err_gain - u0$off_gain,
    l_e2 = u2$err_loss, l_e0 = u0$err_loss, l_n2 = u2$err_loss - u2$off_loss, l_n0 = u0$err_loss - u0$off_loss)]
  W
}

# side-level tables
make_sides <- function(W) {
  attr <- c("dataset_id", "base_id", "group", "rate_id", "generator", "in_pilot", "x_bin", "marked_side", "ref", "lev", "arm", "class_p")
  SU <- W[!is.na(u_e2), c(attr, "u_e2", "u_e0", "u_n2", "u_n0"), with = FALSE]
  setnames(SU, c("u_e2", "u_e0", "u_n2", "u_n0"), c("e2", "e0", "n2", "n0"))
  G <- W[gain_obs == TRUE, c(attr, "g_e2", "g_e0", "g_n2", "g_n0"), with = FALSE]
  L <- W[loss_obs == TRUE, c(attr, "l_e2", "l_e0", "l_n2", "l_n0"), with = FALSE]
  setnames(G, c("g_e2", "g_e0", "g_n2", "g_n0"), c("e2", "e0", "n2", "n0"))
  setnames(L, c("l_e2", "l_e0", "l_n2", "l_n0"), c("e2", "e0", "n2", "n0"))
  SI <- rbind(G, L)
  list(U = SU, I = SI)
}
split_levels <- list(
  none = "all",
  reference = c("reference", "other_major"),
  x_bin = c("lt0.05", "0.05-0.25", "ge0.25"),
  evt_mark = c("none", "informed", "both"),
  pilot = c("in", "out"),
  generator = c("abm_alfak", "abm_karst"))
split_filter <- function(D, split, level) {
  switch(split,
    none = D,
    reference = D[ref == (level == "reference")],
    x_bin = D[x_bin == level],
    evt_mark = D[(if (level == "none") marked_side %in% c("none", "uninformed") else marked_side == level) & class_p %in% c("gain_only", "loss_only")],   # note 5.2: one-sided units only
    pilot = D[in_pilot == (level == "in")],
    generator = D[generator == level])
}
# one cell of Cu / Ci family: returns per-base table for measures
ratio_family <- function(D, tag) {   # tag "u" or "i"
  if (nrow(D) == 0) return(NULL)
  r <- D[, .(n_sides = .N, n_datasets = uniqueN(dataset_id), E_F = rmse(e2), E_0 = rmse(e0), E_Fn = rmse(n2), E_0n = rmse(n0),
                sF = sum(e2^2), s0 = sum(e0^2), sFn = sum(n2^2), s0n = sum(n0^2)), by = base_id]
  r <- r[n_sides >= 20 & n_datasets >= 3 & E_0 > 0 & E_0n > 0]
  if (nrow(r) == 0) return(NULL)
  r[, `:=`(C = E_F / E_0, Cn = E_Fn / E_0n)]
  pr <- c(sum(D$e2^2), sum(D$e0^2), sum(D$n2^2), sum(D$n0^2))   # pooled over every side of the cell
  nm <- if (tag == "u") c("Cu", "Cu_n", "E_F_u", "E_0_u") else c("Ci", "Ci_n", "E_F_i", "E_0_i")
  rbind(r[, .(base_id, measure = nm[1], value = C, n_sides, n_units = n_sides, n_datasets, num = sF, den = s0, pnum = pr[1], pden = pr[2])],
        r[, .(base_id, measure = nm[2], value = Cn, n_sides, n_units = n_sides, n_datasets, num = sFn, den = s0n, pnum = pr[3], pden = pr[4])],
        r[, .(base_id, measure = nm[3], value = E_F, n_sides, n_units = n_sides, n_datasets, num = NA_real_, den = NA_real_, pnum = NA_real_, pden = NA_real_)],
        r[, .(base_id, measure = nm[4], value = E_0, n_sides, n_units = n_sides, n_datasets, num = NA_real_, den = NA_real_, pnum = NA_real_, pden = NA_real_)])
}
compute_ratio_bases <- function(W) {
  S <- make_sides(W); out <- list(); k <- 0L
  for (gs in names(GRP)) for (ar in ARMRATE) {
    spl <- if (gs %in% c("pool3", "all5")) names(split_levels) else "none"
    for (sp in spl) for (lv in split_levels[[sp]]) for (us in c("pair", "pair_lev")) {
      if (us == "pair_lev" && sp != "none") next
      pick <- function(X) { X <- X[group %in% GRP[[gs]] & arm == ar[1] & rate_id %in% rate_ids(ar[2])]; split_filter(X, sp, lv) }
      DU <- pick(S$U); DI <- pick(S$I)
      if (us == "pair_lev") { DU <- DU[lev == TRUE]; DI <- DI[0] }
      for (tag in c("u", "i")) {
        r <- ratio_family(if (tag == "u") DU else DI, tag)
        if (is.null(r)) next
        k <- k + 1L
        out[[k]] <- cbind(group_set = gs, arm = ar[1], rate_set = ar[2], unit_set = us, split_by = sp, level = lv, form = "U2", r)
      }
    }
  }
  rbindlist(out)
}

# cells from per-base tables: one row per (cell key columns, measure)
CELLKEY <- c("group_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "measure")
cell_key_string <- function(d) paste0("d1|table|l2d_s4|cell|", d$group_set, "|", d$arm, "|", d$rate_set, "|", d$unit_set, "|",
                                      d$split_by, "|", d$level, "|", d$form, "|", d$measure)
summarise_cells <- function(Bs, ratio_pool = TRUE) {
  # Bs: base table with CELLKEY, base_id, value, n_sides, n_datasets, num, den
  out <- list()
  g <- split(seq_len(nrow(Bs)), do.call(paste, c(Bs[, ..CELLKEY], sep = "\r")))
  for (ix in g) {
    x <- Bs[ix]
    key <- cell_key_string(x[1])
    bm <- boot_median(x$value, x$base_id, key)
    out[[length(out) + 1L]] <- data.table(x[1, ..CELLKEY], n_base = bm$n, n_base_lt10 = bm$n >= 5 && bm$n < 10,
      n_units = sum(x$n_units), n_datasets = sum(x$n_datasets), median = bm$median, lo = bm$lo, hi = bm$hi,
      pooled = if (all(is.finite(x$pden))) sqrt(x$pnum[1] / x$pden[1]) else NA_real_,
      status = if (bm$n >= 5) "ok" else "insufficient")
    out[[length(out)]][, `:=`(key = key, seed = bm$seed)]
  }
  rbindlist(out)
}

# ---- package D measures (D1 7.1, 8; note 5.4, 6.5)
load_dscores <- function() {
  ds <- fread(cmd = paste0("gzip -dc ", file.path(TAB, "l2d_s4_dscores.tsv.gz")))
  fits <- fread(file.path(TAB, "l2d_s4_fits.tsv"), select = c("dataset_id", "generator", "in_pilot", "form", "arm", "file_state", "status"))
  list(ds = ds, fits = fits)
}
score_cols <- function(ds) { a <- match("n_edges", names(ds)); b <- match("left_out_nonpositive", names(ds)); names(ds)[a:b] }
paired_d <- function(ds) {      # one row per (dataset, arm) with both forms; per-score diff, gain, evaluable
  sc <- score_cols(ds)
  a <- ds[form == "U2"]; z <- ds[form == "U0"]
  setkey(a, dataset_id, arm); setkey(z, dataset_id, arm)
  m <- merge(a, z, by = c("dataset_id", "arm"), suffixes = c("", ".0"))
  m
}
long_d <- function(ds) {        # long table of the d.tsv kind
  m <- paired_d(ds); sc <- score_cols(ds)
  base <- m[, .(dataset_id, base_id, arm, group, rate_id, st2 = status, st0 = status.0, tv = truth_valid & truth_valid.0)]
  out <- vector("list", length(sc))
  for (j in seq_along(sc)) {
    s <- sc[j]; v2 <- as.numeric(m[[s]]); v0 <- as.numeric(m[[paste0(s, ".0")]])
    ok <- base$tv & base$st2 == "ok" & base$st0 == "ok" & is.finite(v2) & is.finite(v0)
    gain <- if (grepl("^(edge_)?rmse_d[012]$", s)) ifelse(ok & v0 != 0, 1 - v2 / v0, NA_real_) else NA_real_
    out[[j]] <- data.table(dataset_id = base$dataset_id, base_id = base$base_id, arm = base$arm, score = s,
                           value = v2, value_U0 = v0, diff = v2 - v0, gain = gain, evaluable = ok)
  }
  rbindlist(out)
}

compute_d_bases <- function(L, Dl) {
  ds <- L$ds; m <- paired_d(ds)
  meta <- unique(L$fits[, .(dataset_id, generator, in_pilot)])
  setkey(meta, dataset_id)
  m <- merge(m, meta, by = "dataset_id")
  Dl <- merge(Dl, m[, .(dataset_id, arm, group, rate_id, generator, in_pilot)], by = c("dataset_id", "arm"))
  # R_d inputs per data set
  Rd <- rbindlist(lapply(0:2, function(d) {
    n2 <- m[[paste0("n_nodes_d", d)]]; n0 <- m[[paste0("n_nodes_d", d, ".0")]]
    r2 <- m[[paste0("rmse_d", d)]]; r0 <- m[[paste0("rmse_d", d, ".0")]]
    ok <- m$truth_valid & m$truth_valid.0 & m$status == "ok" & m$status.0 == "ok" & is.finite(r2) & is.finite(r0)
    if (any(ok & n2 != n0, na.rm = TRUE)) stop("n_nodes_d differs between the forms")
    data.table(dataset_id = m$dataset_id, arm = m$arm, base_id = m$base_id, group = m$group, rate_id = m$rate_id,
               generator = m$generator, in_pilot = m$in_pilot, d = d, ok = ok, n = n2, s2 = n2 * r2^2, s0 = n0 * r0^2)
  }))
  Rd <- Rd[ok == TRUE]
  out <- list(); k <- 0L
  for (gs in names(GRP)) for (ar in ARMRATE) {
    spl <- if (gs %in% c("pool3", "all5")) c("none", "pilot", "generator") else "none"
    for (sp in spl) for (lv in split_levels[[sp]]) {
      pickD <- function(X) {
        X <- X[group %in% GRP[[gs]] & arm == ar[1] & rate_id %in% rate_ids(ar[2])]
        switch(sp, none = X, pilot = X[in_pilot == (lv == "in")], generator = X[generator == lv])
      }
      X <- pickD(Dl[evaluable == TRUE])
      key <- list(group_set = gs, arm = ar[1], rate_set = ar[2], unit_set = "datasets", split_by = sp, level = lv, form = "U2")
      if (nrow(X) > 0) {
        r <- X[, .(value = mean(diff), n_sides = NA_integer_, n_datasets = .N), by = .(base_id, measure = paste0("D:", score))]
        k <- k + 1L; out[[k]] <- cbind(as.data.table(key), r[, .(base_id, measure, value, n_sides, n_datasets)])
        Xg <- X[!is.na(gain)]
        r <- Xg[, .(value = mean(gain), n_sides = NA_integer_, n_datasets = .N), by = .(base_id, measure = paste0("G:", score))]
        k <- k + 1L; out[[k]] <- cbind(as.data.table(key), r[, .(base_id, measure, value, n_sides, n_datasets)])
      }
      Y <- pickD(Rd)
      if (nrow(Y) > 0) {
        r <- Y[, .(value = sqrt(sum(s2) / sum(s0)), n_sides = NA_integer_, n_datasets = .N, nn = sum(n), den = sum(s0)), by = .(base_id, measure = paste0("R_d", d))]
        r <- r[nn >= 20 & n_datasets >= 3 & den > 0]
        if (nrow(r)) { k <- k + 1L; out[[k]] <- cbind(as.data.table(key), r[, .(base_id, measure, value, n_sides, n_datasets)]) }
      }
    }
  }
  B <- rbindlist(out)
  B[, `:=`(n_units = n_datasets, num = NA_real_, den = NA_real_, pnum = NA_real_, pden = NA_real_)]
  B
}

TOL <- c(Cu = 0.05, Ci = 0.02)
make_words <- function(Cc) {
  X <- Cc[measure %in% c("Cu", "Cu_n", "Ci", "Ci_n")]
  X[, `:=`(ratio = substr(measure, 1, 2), scale = ifelse(grepl("_n$", measure), "net", "raw"))]
  X[, t := TOL[ratio]]
  X[, word := mapply(word_of, median, lo, hi, n_base, t)]
  nb <- function(v, t) any(abs(v - c(1 - t, 1, 1 + t)) <= 0.005)
  X[, end_near_bound := mapply(function(l, h, t) (is.finite(l) && nb(l, t)) || (is.finite(h) && nb(h, t)), lo, hi, t)]
  X[, .(group_set, arm, rate_set, unit_set, split_by, level, form, ratio, scale, median, lo, hi, t, n_base, word, end_near_bound)]
}

# a D-measure cell with no evaluable data set still has a row (n_base 0, insufficient)
add_empty_d_cells <- function(Cc, L) {
  sc <- paste0("D:", score_cols(L$ds))
  combos <- unique(Cc[unit_set == "datasets", .(group_set, arm, rate_set, unit_set, split_by, level, form)])
  grid <- combos[, .(measure = sc), by = names(combos)]
  miss <- grid[!Cc, on = CELLKEY]
  if (!nrow(miss)) return(Cc)
  miss[, `:=`(n_base = 0L, n_base_lt10 = FALSE, n_units = 0L, n_datasets = 0L, median = NA_real_, lo = NA_real_, hi = NA_real_,
              pooled = NA_real_, status = "insufficient")]
  miss[, key := cell_key_string(miss)]
  miss[, seed := vapply(key, km_seed, 1L)]
  rbind(Cc, miss[, names(Cc), with = FALSE])
}

# ---- Tao's point (note 5.3): wrongly low at the side without data, one-sided units with the event mark at the informed side or both
compute_evt <- function(W) {
  E <- W[!is.na(u_e2) & marked_side %in% c("informed", "both")]
  E[, `:=`(raw0 = u_e0 <= -theta, raw2 = u_e2 <= -theta, net0 = u_n0 <= -theta, net2 = u_n2 <= -theta)]
  out <- list(); k <- 0L; bout <- list()
  rules <- list(`20 units, 3 data sets` = c(20, 3), `10 units` = c(10, 0))
  for (gs in c("pool3", "all5", "iso", "chr", "ctx")) for (ar in ARMRATE) for (mk in c("all", "informed", "both")) for (atr in c("all", "yes")) {
    X <- E[group %in% GRP[[gs]] & arm == ar[1] & rate_id %in% rate_ids(ar[2])]
    if (mk != "all") X <- X[marked_side == mk]
    if (atr == "yes") X <- X[ref == TRUE]
    if (nrow(X) == 0) next
    for (rn in names(rules)) for (sc in c("raw", "net")) {
      l0 <- X[[paste0(sc, "0")]]; l2 <- X[[paste0(sc, "2")]]
      per <- X[, .(n = .N, nd = uniqueN(dataset_id)), by = base_id]
      per[, `:=`(s0 = tapply(l0, X$base_id, mean)[as.character(base_id)], s2 = tapply(l2, X$base_id, mean)[as.character(base_id)])]
      keepb <- per[n >= rules[[rn]][1] & nd >= rules[[rn]][2]]
      keepb[, diff := s2 - s0]
      kk <- paste0("d1|table|l2d_s4|cell|", gs, "|", ar[1], "|", ar[2], "|evt_units|evt_mark|", mk, ";", atr, ";", rn, "|U2|low_evt_diff_", sc)
      bm <- boot_median(keepb$diff, keepb$base_id, kk)
      if (nrow(keepb)) bout[[length(bout) + 1L]] <- data.table(group_set = gs, arm = ar[1], rate_set = ar[2], unit_set = "evt_units", split_by = "evt_mark",
        level = paste(mk, atr, rn, sep = ";"), form = "U2", measure = paste0("low_evt_diff_", ifelse(sc == "net", "net", "raw")), base_id = keepb$base_id,
        value = keepb$diff, n_sides = keepb$n, n_units = keepb$n, n_datasets = keepb$nd)
      nun <- sum(keepb$n)
      Xin <- X[base_id %in% keepb$base_id]
      word <- if (nun < 100 || bm$n < 5) "too little to tell" else if (bm$hi < 0) "lower" else if (bm$lo > 0) "higher" else "no difference shown"
      k <- k + 1L
      out[[k]] <- data.table(group_set = gs, arm = ar[1], rate_set = ar[2], mark = mk, at_reference = atr, form = "U2", rule = rn, scale = sc,
        n_units = nun, n_units_all = nrow(X), n_base = bm$n, n_base_lt10 = bm$n >= 5 && bm$n < 10,
        median_diff = bm$median, lo = bm$lo, hi = bm$hi, word = word,
        share_form = mean(l2), share_U0 = mean(l0), low_U0_only = sum(l0 & !l2), low_form_only = sum(!l0 & l2),
        low_both = sum(l0 & l2), low_neither = sum(!l0 & !l2))
      out[[k]][, key := kk]
    }
  }
  attr_out <- rbindlist(out); attr(attr_out, "bases") <- rbindlist(bout); attr_out
}

# ---- readings (6.3), row U (6.2), sentences (A 4.3), sign words (6.5), counts
READINGS <- data.table(
  reading = c("main", "default_arm", "r1", "bg-G", "bg-MG", "iso", "chr", "ctx", "lit1", "lit2", "lit3", "pilot_out", "pilot_in"),
  group_set = c("pool3", "pool3", "pool3", "bg-G", "bg-MG", "iso", "chr", "ctx", rep("pool3", 3), "pool3", "pool3"),
  arm = c("oracle", "default", "both", rep("oracle", 10)),
  rate_set = c("lit1-3", "lit1-3", "r1", rep("lit1-3", 5), "lit1", "lit2", "lit3", "lit1-3", "lit1-3"),
  split_by = c(rep("none", 11), "pilot", "pilot"), level = c(rep("all", 11), "out", "in"))
fmt <- function(x) format(signif(x, 4), trim = TRUE)
row_u <- function(rule, share_failed, not_complete, nCu, nCi, nOne, wCu, wCi) {
  if (not_complete > 0) return(list(row = "not_readable", kind = NA_character_))
  if (share_failed > 0.05) return(list(row = "fail", kind = NA_character_))
  if (nCu < 10 || nCi < 10 || nOne < 200) return(list(row = "open", kind = "counts"))
  cost <- wCu == "cost" || wCi == "cost"; help <- wCu == "help" || wCi == "help"
  if (cost && !help) return(list(row = "cost", kind = NA_character_))
  if (help && !cost) return(list(row = "help", kind = NA_character_))
  if (cost && help) return(list(row = "mixed", kind = NA_character_))
  none <- if (rule == "in force") (wCu == "none" && wCi %in% c("none", "open")) else (wCu == "none" && wCi == "none")
  if (none) return(list(row = "none", kind = NA_character_))
  list(row = "open", kind = "other")
}
sentence_u <- function(row, wCu, wCi, mCi, loCi, hiCi, share_failed) {
  switch(row,
    fail = sprintf("U2 fails to fit in %s%% of the data sets where U0 fits. That is a cost of the form or of its plug-in. The accuracy rows are not read.", fmt(100 * share_failed)),
    open = NA_character_,
    cost = { at <- c(if (wCu == "cost") "sides without data", if (wCi == "cost") "sides with data")
             other <- if (wCu == "cost" && wCi == "cost") NA_character_ else if (wCu == "cost") wCi else wCu
             sprintf("U2 costs. On these simulations uncoupling has a material price at %s. The other ratio: %s.", paste(at, collapse = " and "), other) },
    help = { at <- c(if (wCu == "help") "sides without data", if (wCi == "help") "sides with data")
             other <- if (wCu == "help" && wCi == "help") NA_character_ else if (wCu == "help") wCi else wCu
             sprintf("U2 helps at %s on these simulations. The other ratio: %s. The simulator holds no general direction, so this is a property of its landscapes.", paste(at, collapse = " and "), other) },
    mixed = { c1 <- if (wCu == "cost") "sides without data" else "sides with data"; h1 <- if (wCu == "help") "sides without data" else "sides with data"
              sprintf("U2 costs at %s and helps at %s on these simulations.", c1, h1) },
    none = if (wCi == "none") "No material difference. On accuracy U0 stays. U2 is within the tolerance at sides without data and at sides with data: it could be taken for another reason at no measured cost."
           else sprintf("No material difference at sides without data: U2 is within the tolerance there. Sides with data are within no tolerance band but show no material cost: the ratio is %s [%s, %s]. On accuracy U0 stays. U2 could be taken for another reason at no measured cost at sides without data.", fmt(mCi), fmt(loCi), fmt(hiCi)))
}
compute_rows <- function(Cc, Wd, fits, W) {
  out <- list()
  F2 <- fits[form == "U2" & table %in% c("first", "fit")]
  for (i in seq_len(nrow(READINGS))) {
    rd <- READINGS[i]
    cf <- F2[group %in% GRP[[rd$group_set]] & arm == rd$arm & rate_id %in% rate_ids(rd$rate_set)]
    if (rd$split_by == "pilot") cf <- cf[in_pilot == (rd$level == "in")]
    n_planned <- nrow(cf); n_err <- sum(cf$status != "ok" & cf$file_state == "ok"); n_final <- 0L
    n_nc <- sum(cf$file_state %in% c("started", "absent")); share <- (n_err + n_final) / n_planned
    getw <- function(r) Wd[group_set == rd$group_set & arm == rd$arm & rate_set == rd$rate_set & split_by == rd$split_by &
                            level == rd$level & unit_set == "pair" & ratio == r & scale == "raw"]
    wu <- getw("Cu"); wi <- getw("Ci")
    cuc <- Cc[group_set == rd$group_set & arm == rd$arm & rate_set == rd$rate_set & split_by == rd$split_by & level == rd$level &
                unit_set == "pair" & measure == "Cu"]
    for (rule in c("in force", "strict")) {
      r <- row_u(rule, share, n_nc, wu$n_base, wi$n_base, cuc$n_units, wu$word, wi$word)
      sent <- sentence_u(r$row, wu$word, wi$word, wi$median, wi$lo, wi$hi, share)
      if (r$row == "open") sent <- if (r$kind == "counts") "Too little to tell." else "Too little to tell. Stage 4 does not fix the cost of U2 within the tolerance."
      # pair loss share: units with a value under U0 and none under U2 (every unit of the table has a value under both)
      out[[length(out) + 1L]] <- data.table(reading = rd$reading, rule = rule, group_set = rd$group_set, arm = rd$arm, rate_set = rd$rate_set,
        split_by = rd$split_by, level = rd$level, n_planned = n_planned, n_error_recorded = n_err, n_failed_final = n_final,
        n_not_complete = n_nc, share_failed = share, n_base_Cu = wu$n_base, n_base_Ci = wi$n_base, n_one_sided = cuc$n_units,
        word_Cu = wu$word, word_Ci = wi$word, row = r$row, open_kind = r$kind, sentence = sent, main = (rd$reading == "main" && rule == "in force"))
    }
  }
  rbindlist(out)
}
SIGN_SCORES <- c("R_d0", "R_d1", "R_d2", "r_large_all", "r_large_obs", "r_large_unobs", "r_large_event", "r_small", "det_auc",
                 "rmse_d0", "rmse_d1", "rmse_d2", "spearman_d0", "spearman_d1", "spearman_d2", "coverage95_d0", "coverage95_d1", "coverage95_d2")
compute_sign <- function(Cc) {
  out <- list()
  for (i in seq_len(nrow(READINGS))) {
    rd <- READINGS[i]
    for (sc in SIGN_SCORES) {
      ms <- if (grepl("^R_d", sc)) sc else paste0("D:", sc)
      x <- Cc[group_set == rd$group_set & arm == rd$arm & rate_set == rd$rate_set & split_by == rd$split_by & level == rd$level &
                unit_set == "datasets" & measure == ms]
      about <- if (grepl("^R_d", sc)) 1L else 0L
      word <- if (x$n_base < 5 || !is.finite(x$median)) "too little to tell" else if (x$lo > about) "higher" else if (x$hi < about) "lower" else "no difference shown"
      better <- if (grepl("^(R_d|r_small|rmse)", sc)) "lower" else if (grepl("^coverage", sc)) "near 0.95" else "higher"
      out[[length(out) + 1L]] <- data.table(reading = rd$reading, group_set = rd$group_set, arm = rd$arm, rate_set = rd$rate_set,
        split_by = rd$split_by, level = rd$level, score = sc, n_base = x$n_base, median = x$median, lo = x$lo, hi = x$hi,
        about = about, word = word, better_is = better)
    }
  }
  rbindlist(out)
}
compute_counts <- function(fits) {
  u <- read_units_raw()
  out <- list()
  F2 <- fits[form == "U2" & table %in% c("first", "fit")]
  for (gs in names(GRP)) for (ar in ARMRATE) {
    cf <- F2[group %in% GRP[[gs]] & arm == ar[1] & rate_id %in% rate_ids(ar[2])]
    out[[length(out) + 1L]] <- data.table(item = "planned_fits", group_set = gs, arm = ar[1], rate_set = ar[2], form = "U2", level = "all", value = nrow(cf))
    for (fm in c("U0", "U2")) {
      x <- u[form == fm & group %in% GRP[[gs]] & arm == ar[1] & rate_id %in% rate_ids(ar[2])]
      mk <- function(item, level, v) data.table(item = item, group_set = gs, arm = ar[1], rate_set = ar[2], form = fm, level = level, value = as.integer(v))
      out[[length(out) + 1L]] <- rbind(mk("units", "all", nrow(x)), mk("units_with_value", "all", sum(x$has_value)),
        mk("units_dropped_no_value", "all", sum(!x$has_value)), mk("units_in_pair", "all", sum(x$in_pair)),
        rbindlist(lapply(c("both", "gain_only", "loss_only", "none"), function(cl) mk("units_class", cl, sum(x$class_p == cl)))))
    }
  }
  rbindlist(out)
}

# ======================= FORECASTS =======================
FMEAS <- c("log_score", "wasserstein_pred", "angle", "win_overlap", "win_cosine", "win_euclidean", "win_wasserstein")
FGRP <- GRP[c("pool3", "iso", "chr", "ctx", "bg-G", "bg-MG")]
# fm_boot_indices rule (brief): base ids radix-sorted, one index matrix per key
boot_idx <- function(n, key, B = NB) {
  with_boot_rng(km_seed(key), matrix(sample.int(n, n * B, replace = TRUE), nrow = B))
}
interval_fin <- function(x) {    # quantile type 7 at 0.025, 0.975 of the finite resampled statistics; NA if none
  x <- x[is.finite(x)]
  if (!length(x)) return(c(NA_real_, NA_real_))
  stats::quantile(x, c(0.025, 0.975), type = 7, names = FALSE)
}
load_fc <- function() {
  u <- fread(cmd = paste0("gzip -dc ", file.path(FCD, "l2d_s4_fc_units.tsv.gz")), strip.white = TRUE)
  u[, horizon := as.integer(horizon)]
  p <- fread(cmd = paste0("gzip -dc ", file.path(FCD, "l2d_s4_fc_pairs.tsv.gz")), strip.white = TRUE)
  list(u = u, p = p)
}
# wide per (dataset, arm, horizon): members default, F-L2d-U2, N, T
fc_wide <- function(u, meas) {
  cols <- c("dataset_id", "base_id", "group", "rate_id", "generator", "in_pilot", "arm", "horizon")
  w <- NULL
  for (mb in c("default", "F-L2d-U2", "N", "T")) {
    x <- u[member == mb, c(cols, "status", "truth_valid", meas), with = FALSE]
    nm <- c("status", "truth_valid", meas); setnames(x, nm, paste0(nm, ".", mb))
    w <- if (is.null(w)) x else merge(w, x[, c("dataset_id", "arm", "horizon", paste0(nm, ".", mb)), with = FALSE], by = c("dataset_id", "arm", "horizon"), all = TRUE)
  }
  w
}
fc_cell_filter <- function(w, pairs, gs, ar, rs, stratum, level) {
  x <- w[group %in% FGRP[[gs]] & arm == ar & rate_id %in% rate_ids(rs)]
  switch(stratum, all = x, horizon = x[horizon == as.integer(level)], generator = x[generator == level],
         pilot = x[in_pilot == level], support = x[0], stop("stratum"))
}

fc_base_means <- function(base_id, v) {
  ids <- sort(unique(as.character(base_id)), method = "radix")
  m <- tapply(v, as.character(base_id), mean)[ids]
  list(ids = ids, m = as.numeric(m))
}
fc_cell <- function(x, meas, key, planned_units, planned_ds) {
  v <- function(mb) x[[paste0(meas, ".", mb)]]
  st <- function(mb) x[[paste0("status.", mb)]]
  valid <- x$truth_valid.default %in% TRUE
  okf <- function(mb) st(mb) %in% "ok" & is.finite(v(mb))
  oU <- okf("F-L2d-U2"); oD <- okf("default"); oT <- okf("T")
  E <- valid & oU & oD & oT; AB <- valid & oU & oD
  lost <- valid & !E
  nbad <- (!oU) + (!oD) + (!oT)
  res <- list(n_ds_planned = planned_ds, n_units_planned = planned_units, n_units = sum(E), n_units_ab = sum(AB),
              n_lost_first = sum(lost & nbad == 1 & !oU), n_lost_baseline = sum(lost & nbad == 1 & !oD),
              n_lost_T = sum(lost & nbad == 1 & !oT), n_lost_several = sum(lost & nbad >= 2))
  res$n_base <- uniqueN(x$base_id[E])
  na <- list(D = NA_real_, D_low = NA_real_, D_high = NA_real_, D_wide = NA_real_, D_wide_low = NA_real_, D_wide_high = NA_real_,
             gamma = NA_real_, gamma_low = NA_real_, gamma_high = NA_real_, ratio = NA_real_, ratio_low = NA_real_, ratio_high = NA_real_,
             n_boot_gamma_nonpos = NA_integer_)
  res$status <- "not evaluable"
  if (res$n_base < 6) return(c(res, na))
  res$status <- "ok"
  d <- v("F-L2d-U2") - v("default"); g <- v("T") - v("default")
  bd <- fc_base_means(x$base_id[E], d[E]); bg <- fc_base_means(x$base_id[E], g[E])
  stopifnot(identical(bd$ids, bg$ids))
  idx <- boot_idx(length(bd$ids), key)
  bs <- function(m) matrixStats::rowMedians(matrix(m[idx], nrow = NB))
  Ds <- bs(bd$m); Gs <- bs(bg$m)
  D <- median(bd$m); Gm <- median(bg$m)
  ciD <- interval_fin(Ds); ciG <- interval_fin(Gs)
  out <- c(res, list(D = D, D_low = ciD[1], D_high = ciD[2]))
  # D_wide on the units evaluable for the two members, whatever T's status
  bw <- fc_base_means(x$base_id[AB], d[AB]); iw <- boot_idx(length(bw$ids), key)
  Dw <- matrixStats::rowMedians(matrix(bw$m[iw], nrow = NB)); ciW <- interval_fin(Dw)
  out <- c(out, list(D_wide = median(bw$m), D_wide_low = ciW[1], D_wide_high = ciW[2], gamma = Gm, gamma_low = ciG[1], gamma_high = ciG[2]))
  ok <- is.finite(Gs) & Gs > 0
  rr <- Ds[ok] / Gs[ok]; ciR <- interval_fin(rr)
  out <- c(out, list(ratio = if (is.finite(ciG[1]) && ciG[1] > 0) D / Gm else NA_real_, ratio_low = NA_real_, ratio_high = NA_real_,
                     n_boot_gamma_nonpos = sum(!(is.finite(Gs) & Gs > 0))))
  if (is.finite(ciG[1]) && ciG[1] > 0) { out$ratio_low <- ciR[1]; out$ratio_high <- ciR[2] }
  out
}
compute_fc_cells <- function(F) {
  W <- fc_wide(F$u, FMEAS); out <- list()
  strata <- list(list("all", "all"), list("horizon", "11"), list("horizon", "26"), list("horizon", "70"),
                 list("generator", "abm_alfak"), list("generator", "abm_karst"), list("pilot", "in"), list("pilot", "out"), list("support", "differs"))
  for (gs in names(FGRP)) for (ar in ARMRATE) for (stt in strata) for (meas in FMEAS) {
    wm <- fc_wide(F$u, meas)
    x <- fc_cell_filter(wm, F$p, gs, ar[1], ar[2], stt[[1]], stt[[2]])
    # drop pairs failing identity (b) or (c)
    bad <- F$p[id_b %in% FALSE | id_c %in% FALSE, .(dataset_id, arm)]   # NA = check not asked (no map)
    if (nrow(bad)) x <- x[!bad, on = c("dataset_id", "arm")]
    key <- paste0("L2F|boot|U2-U0|", gs, "|", ar[1], "|", ar[2], "|", stt[[1]], "|", stt[[2]], "|", meas)
    pu <- nrow(x); pd <- uniqueN(x$dataset_id)
    r <- fc_cell(x, meas, key, if (stt[[1]] == "support") NA_integer_ else pu, if (stt[[1]] == "support") NA_integer_ else pd)
    out[[length(out) + 1L]] <- data.table(group_set = gs, arm = ar[1], rate_set = ar[2], stratum = stt[[1]], level = stt[[2]], measure = meas,
                                          as.data.table(r), key_ = key, seed = km_seed(key))
  }
  X <- rbindlist(out, fill = TRUE); setnames(X, "key_", "key"); X
}

# ---- row F (note 10)
word_F <- function(n_base, D, Dlo, Dhi, G, Glo) {
  if (n_base < 6) return("open (counts)")
  if (!is.finite(Glo) || Glo <= 0) return("open")
  m <- 0.10 * G
  if (D < -m && Dhi < 0) return("cost")
  if (D > m && Dlo > 0) return("help")
  if (Dlo >= -m && Dhi <= m) return("none")
  "open"
}
FREADINGS <- data.table(
  reading = c("main", "default_arm", "r1", "iso", "chr", "ctx", "bg-G", "bg-MG", "h11", "h26", "h70", "abm_alfak", "abm_karst", "lit1", "lit2", "lit3", "pilot_out"),
  group_set = c("pool3", "pool3", "pool3", "iso", "chr", "ctx", "bg-G", "bg-MG", rep("pool3", 9)),
  arm = c("oracle", "default", "both", rep("oracle", 14)),
  rate_set = c("lit1-3", "lit1-3", "r1", rep("lit1-3", 5), rep("lit1-3", 5), "lit1", "lit2", "lit3", "lit1-3"),
  stratum = c(rep("all", 8), rep("horizon", 3), rep("generator", 2), rep("all", 3), "pilot"),
  level = c(rep("all", 8), "11", "26", "70", "abm_alfak", "abm_karst", rep("all", 3), "out"))
DEFAULT_CAVEAT <- " In the default arm the true-landscape forecast runs at the population's own rate and the two members at 5e-5. The headroom here therefore holds the gap of the rate as well as of the landscape, the margin is wider than in the main cell, and `none` is easier to reach."
compute_rowF <- function(FC, F) {
  W <- fc_wide(F$u, "log_score"); out <- list()
  bad <- F$p[id_b %in% FALSE | id_c %in% FALSE, .(dataset_id, arm)]
  for (i in seq_len(nrow(FREADINGS))) {
    rd <- FREADINGS[i]
    x <- fc_cell_filter(W, F$p, rd$group_set, rd$arm, rd$rate_set, rd$stratum, rd$level)
    if (nrow(bad)) x <- x[!bad, on = c("dataset_id", "arm")]
    ls <- function(mb) x[[paste0("log_score.", mb)]]
    den <- (x$truth_valid.default %in% TRUE) & x$status.default %in% "ok" & is.finite(ls("default"))
    num <- den & !(x[["status.F-L2d-U2"]] %in% "ok" & is.finite(ls("F-L2d-U2")))
    c1 <- FC[group_set == rd$group_set & arm == rd$arm & rate_set == rd$rate_set & stratum == rd$stratum & level == rd$level & measure == "log_score"]
    share <- sum(num) / sum(den)
    w <- word_F(c1$n_base, c1$D, c1$D_low, c1$D_high, c1$gamma, c1$gamma_low)
    row <- if (share > 0.05) "fail" else if (c1$n_base < 6) "open" else w
    sent <- switch(row,
      fail = sprintf("U2 gives no forecast in %s%% of the cases where U0 does. The forecast row is not read.", fmt(100 * share)),
      none = "No material difference in forecasts: the change is within one tenth of the headroom.",
      cost = sprintf("U2 costs in forecasts: the log score falls by %s [%s, %s] nat per cell, which is %s%% of the headroom.", fmt(-c1$D), fmt(c1$D_low), fmt(c1$D_high), fmt(-100 * c1$D / c1$gamma)),
      help = sprintf("U2 helps in forecasts on these simulations: %s [%s, %s], %s%% of the headroom. The simulator holds no general direction, so this is a property of its landscapes.", fmt(c1$D), fmt(c1$D_low), fmt(c1$D_high), fmt(100 * c1$D / c1$gamma)),
      open = "Too little to tell.")
    if (rd$reading == "default_arm") sent <- paste0(sent, DEFAULT_CAVEAT)
    out[[i]] <- data.table(reading = rd$reading, n_fail_den = sum(den), n_fail_num = sum(num), share_no_forecast = share, n_not_complete = 0L,
      n_base = c1$n_base, D = c1$D, D_low = c1$D_low, D_high = c1$D_high, gamma = c1$gamma, gamma_low = c1$gamma_low, gamma_high = c1$gamma_high,
      margin = 0.10 * c1$gamma, ratio = c1$ratio, ratio_low = c1$ratio_low, ratio_high = c1$ratio_high, word = w, row = row, sentence = sent,
      within_margin = (c1$D_low >= -0.10 * c1$gamma && c1$D_high <= 0.10 * c1$gamma), headroom = (c1$gamma_low > 0), main = (rd$reading == "main"))
  }
  rbindlist(out)
}

# ---- position table (note 9.5) and Fig. 2d rank correlations (note 9.5, 9.6; E1 2.5)
compute_position <- function(F) {
  Wl <- fc_wide(F$u, "log_score"); Wr <- fc_wide(F$u, "ratio")
  W <- merge(Wl, Wr[, setdiff(names(Wr), c("base_id", "group", "rate_id", "generator", "in_pilot")), with = FALSE], by = c("dataset_id", "arm", "horizon"), suffixes = c("", ".r"))
  bad <- F$p[id_b %in% FALSE | id_c %in% FALSE, .(dataset_id, arm)]
  if (nrow(bad)) W <- W[!bad, on = c("dataset_id", "arm")]
  strata <- list(list("all", "all"), list("horizon", "11"), list("horizon", "26"), list("horizon", "70"),
                 list("generator", "abm_alfak"), list("generator", "abm_karst"), list("pilot", "in"), list("pilot", "out"))
  out <- list(); mbs <- c("default", "F-L2d-U2", "N", "T")
  for (gs in names(FGRP)) for (ar in ARMRATE) for (stt in strata) {
    x <- fc_cell_filter(W, F$p, gs, ar[1], ar[2], stt[[1]], stt[[2]])
    ls <- lapply(mbs, function(mb) x[[paste0("log_score.", mb)]]); names(ls) <- mbs
    ok <- (x$truth_valid.default %in% TRUE)
    for (mb in mbs) ok <- ok & x[[paste0("status.", mb)]] %in% "ok" & is.finite(ls[[mb]])
    x <- x[ok]
    ls <- lapply(mbs, function(mb) x[[paste0("log_score.", mb)]]); names(ls) <- mbs
    nb <- uniqueN(x$base_id)
    key <- paste0("L2F|boot|position|", gs, "|", ar[1], "|", ar[2], "|", stt[[1]], "|", stt[[2]], "|log_score")
    ids <- sort(unique(as.character(x$base_id)), method = "radix")
    if (nb < 6) {
      for (mb in mbs) out[[length(out) + 1L]] <- data.table(group_set = gs, arm = ar[1], rate_set = ar[2], stratum = stt[[1]], level = stt[[2]], member = mb,
        measure = "log_score", n_units = nrow(x), n_base = nb, key_ = key, seed = km_seed(key))
      next
    }
    idx <- boot_idx(length(ids), key)
    bm <- function(v) as.numeric(tapply(v, as.character(x$base_id), mean)[ids])
    bmed <- function(v) as.numeric(tapply(v, as.character(x$base_id), stats::median)[ids])
    stat <- function(m) list(est = median(m), s = matrixStats::rowMedians(matrix(m[idx], nrow = NB)))
    GT <- stat(bm(ls$T - ls$N)); ciGT <- interval_fin(GT$s)
    for (mb in mbs) {
      Gm <- stat(bm(ls[[mb]] - ls$N)); ci <- interval_fin(Gm$s)
      okp <- is.finite(GT$s) & GT$s > 0
      posok <- is.finite(ciGT[1]) && ciGT[1] > 0
      pr <- Gm$s[okp] / GT$s[okp]; cip <- interval_fin(pr)
      rr <- stat(bmed(x[[paste0("ratio.", mb)]])); cir <- interval_fin(rr$s)
      out[[length(out) + 1L]] <- data.table(group_set = gs, arm = ar[1], rate_set = ar[2], stratum = stt[[1]], level = stt[[2]], member = mb,
        measure = "log_score", n_units = nrow(x), n_base = nb, mean_level = median(bm(ls[[mb]])), G = Gm$est, G_low = ci[1], G_high = ci[2],
        pos = if (posok) Gm$est / GT$est else NA_real_, pos_low = if (posok) cip[1] else NA_real_, pos_high = if (posok) cip[2] else NA_real_,
        ratio_median = rr$est, ratio_low = cir[1], ratio_high = cir[2], key_ = key, seed = km_seed(key))
    }
  }
  X <- rbindlist(out, fill = TRUE); setnames(X, "key_", "key"); X
}

spearman_fc <- function(base, pred0) {     # E1 2.5: ties averaged; flat prediction -> 0; missing if base constant or < 3 units
  if (length(base) < 3 || length(unique(base)) < 2) return(NA_real_)
  if (length(unique(pred0)) < 2) return(0)
  suppressWarnings(stats::cor(base, pred0, method = "spearman"))
}
fig2d_cell <- function(x, key, nboot = TRUE) {
  # x: evaluable units (wide) for one cell; members default and F-L2d-U2; horizons 11, 26, 70
  hs <- c(11L, 26L, 70L)
  rho1 <- function(xx, mb) vapply(hs, function(h) { z <- xx[horizon == h]; if (nrow(z) < 20) NA_real_ else spearman_fc(z[["base.default"]], z[[paste0("pred0.", mb)]]) }, 0)
  rows <- list()
  nh <- vapply(hs, function(h) sum(x$horizon == h), 1L)
  r2 <- rho1(x, "F-L2d-U2"); r0 <- rho1(x, "default")
  # E1 7: the observed distance moved (base) is a property of the unit; both members share it
  ids <- sort(unique(as.character(x$base_id)), method = "radix")
  est <- mean((r2 - r0)[is.finite(r2 - r0)])
  ci <- c(NA_real_, NA_real_)
  if (nboot && length(ids) >= 6) {
    idx <- boot_idx(length(ids), key)
    split_ix <- split(seq_len(nrow(x)), factor(as.character(x$base_id), levels = ids))
    st <- numeric(NB)
    bb <- x$`base.default`; hh <- x$horizon; p2 <- x[["pred0.F-L2d-U2"]]; p0 <- x[["pred0.default"]]
    hix <- lapply(hs, function(h) lapply(split_ix, function(i) i[hh[i] == h]))
    for (r in seq_len(NB)) {
      dd <- numeric(0)
      for (j in seq_along(hs)) {
        u <- unlist(hix[[j]][idx[r, ]], use.names = FALSE)
        if (length(u) < 20) next
        d <- spearman_fc(bb[u], p2[u]) - spearman_fc(bb[u], p0[u])
        if (is.finite(d)) dd <- c(dd, d)
      }
      st[r] <- if (length(dd)) mean(dd) else NA_real_
    }
    ci <- interval_fin(st)
  }
  list(nh = nh, r2 = r2, r0 = r0, est = est, ci = ci)
}

compute_fig2d <- function(F) {
  Wl <- fc_wide(F$u, "log_score"); Wb <- fc_wide(F$u, "base"); Wp <- fc_wide(F$u, "pred0")
  mg <- merge(Wl, Wb[, c("dataset_id", "arm", "horizon", "base.default")], by = c("dataset_id", "arm", "horizon"))
  mg <- merge(mg, Wp[, c("dataset_id", "arm", "horizon", "pred0.default", "pred0.F-L2d-U2")], by = c("dataset_id", "arm", "horizon"))
  bad <- F$p[id_b %in% FALSE | id_c %in% FALSE, .(dataset_id, arm)]
  if (nrow(bad)) mg <- mg[!bad, on = c("dataset_id", "arm")]
  hs <- c(11L, 26L, 70L); out <- list()
  for (gs in names(FGRP)) for (ar in ARMRATE) {
    x <- fc_cell_filter(mg, F$p, gs, ar[1], ar[2], "all", "all")
    ok <- x$truth_valid.default %in% TRUE
    for (mb in c("default", "F-L2d-U2", "T")) ok <- ok & x[[paste0("status.", mb)]] %in% "ok" & is.finite(x[[paste0("log_score.", mb)]])
    e <- x[ok]
    nb <- uniqueN(e$base_id)
    key <- paste0("L2F|boot|U2-U0|", gs, "|", ar[1], "|", ar[2], "|all|all|fig2d")
    cellkey <- list(group_set = gs, arm = ar[1], rate_set = ar[2])
    rr <- list()
    for (mb in c("default", "F-L2d-U2")) for (h in hs) {
      z <- e[horizon == h]
      rho <- if (nrow(z) >= 20) spearman_fc(z[["base.default"]], z[[paste0("pred0.", mb)]]) else NA_real_
      rr[[length(rr) + 1L]] <- data.table(member = mb, horizon = as.character(h), n_units = nrow(z), rho_U2 = NA_real_, rho_default = NA_real_,
        rho = rho, diff = NA_real_, ci_low = NA_real_, ci_high = NA_real_, status = if (nrow(z) >= 20 && is.finite(rho)) "ok" else "not evaluable")
    }
    hd <- numeric(0)
    for (h in hs) {
      z <- e[horizon == h]
      a <- spearman_fc(z[["base.default"]], z[["pred0.F-L2d-U2"]]); b <- spearman_fc(z[["base.default"]], z[["pred0.default"]])
      rr[[length(rr) + 1L]] <- data.table(member = "pair", horizon = as.character(h), n_units = nrow(z), rho_U2 = a, rho_default = b,
        rho = NA_real_, diff = a - b, ci_low = NA_real_, ci_high = NA_real_, status = if (nrow(z) >= 20) "ok" else "below 20 units")
      if (nrow(z) >= 20 && is.finite(a - b)) hd <- c(hd, a - b)
    }
    r <- fig2d_cell(e, key, nboot = (nb >= 6 && length(hd) > 0))
    rr[[length(rr) + 1L]] <- data.table(member = "pair", horizon = "all", n_units = nrow(e), rho_U2 = NA_real_, rho_default = NA_real_, rho = NA_real_,
      diff = if (length(hd)) mean(hd) else NA_real_, ci_low = r$ci[1], ci_high = r$ci[2],
      status = if (nb >= 6 && length(hd) > 0) "ok" else "not evaluable")
    out[[length(out) + 1L]] <- cbind(as.data.table(cellkey), rbindlist(rr))
  }
  rbindlist(out)
}

compute_fc_counts <- function(F) {
  u <- F$u; p <- F$p
  out <- list()
  cls <- function(st) ifelse(st %in% "ok", "ok", paste0("outcome: ", sub(":.*$", "", st)))
  for (g in c("iso", "chr", "ctx", "bg-G", "bg-MG")) for (ar in ARMRATE) for (rid in rate_ids(ar[2])) {
    if (ar[2] == "lit1-3" && FALSE) next
  }
  combos <- unique(p[, .(group, arm, rate_id)])
  for (i in seq_len(nrow(combos))) {
    g <- combos$group[i]; ar <- combos$arm[i]; rid <- combos$rate_id[i]
    pp <- p[group == g & arm == ar & rate_id == rid]; uu <- u[group == g & arm == ar & rate_id == rid]
    mk <- function(member, horizon, status_class, n) data.table(group = g, arm = ar, rate_id = rid, member = member, horizon = horizon, status_class = status_class, n = as.integer(n))
    out[[length(out) + 1L]] <- rbind(mk("(data sets)", "all", "planned", nrow(pp)), mk("(data sets)", "all", "with a unit record", uniqueN(uu$dataset_id)))
    t <- uu[, .N, by = .(member, horizon, status_class = cls(status))]
    out[[length(out) + 1L]] <- t[, .(group = g, arm = ar, rate_id = rid, member, horizon = as.character(horizon), status_class, n = N)]
    out[[length(out) + 1L]] <- rbind(mk("pair", "all", "n_pair", nrow(pp)), mk("pair", "all", "n_fail_a", sum(pp$id_a %in% FALSE)),
      mk("pair", "all", "n_fail_b", sum(pp$id_b %in% FALSE)), mk("pair", "all", "n_fail_c", sum(pp$id_c %in% FALSE)),
      mk("pair", "all", "n_default_L2d", sum(pp$default_source != "E")))
  }
  rbindlist(out)
}

# ======================= COMPARISON HELPERS AND MAIN =======================
DIS <- list(); SUMM <- list()
compare_tab <- function(name, mine, stored, keys, num = character(), chr = character(), tolfun) {
  m <- merge(as.data.table(mine), as.data.table(stored), by = keys, all = TRUE, suffixes = c(".m", ".s"))
  inm <- names(mine); ins <- names(stored)
  n_only_m <- sum(is.na(match(do.call(paste, c(m[, ..keys], sep = "\r")), do.call(paste, c(as.data.table(stored)[, ..keys], sep = "\r")))))
  n_only_s <- sum(is.na(match(do.call(paste, c(m[, ..keys], sep = "\r")), do.call(paste, c(as.data.table(mine)[, ..keys], sep = "\r")))))
  SUMM[[length(SUMM) + 1L]] <<- data.table(table = name, column = "(rows)", n_compared = nrow(m) - n_only_m - n_only_s, n_agree = nrow(m) - n_only_m - n_only_s,
    max_abs_diff = NA_real_, note = sprintf("rows only in mine: %d; rows only in stored: %d", n_only_m, n_only_s))
  if (n_only_m + n_only_s > 0) DIS[[length(DIS) + 1L]] <<- data.table(table = name, row = "(row sets)", column = "(rows)", mine = as.character(n_only_m), stored = as.character(n_only_s), owner = "to decide")
  mm <- m[!is.na(match(do.call(paste, c(m[, ..keys], sep = "\r")), do.call(paste, c(as.data.table(stored)[, ..keys], sep = "\r")))) &
          !is.na(match(do.call(paste, c(m[, ..keys], sep = "\r")), do.call(paste, c(as.data.table(mine)[, ..keys], sep = "\r"))))]
  for (cn in num) {
    a <- as.numeric(mm[[paste0(cn, ".m")]]); b <- as.numeric(mm[[paste0(cn, ".s")]])
    bad <- (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > tolfun(b))
    SUMM[[length(SUMM) + 1L]] <<- data.table(table = name, column = cn, n_compared = nrow(mm), n_agree = sum(!bad), max_abs_diff = suppressWarnings(max(abs(a - b), na.rm = TRUE)), note = "")
    if (any(bad)) DIS[[length(DIS) + 1L]] <<- cbind(data.table(table = name, row = do.call(paste, c(mm[bad, ..keys], sep = " | ")), column = cn,
      mine = format(a[bad], digits = 12), stored = format(b[bad], digits = 12), owner = "to decide"))
  }
  for (cn in chr) {
    a <- as.character(mm[[paste0(cn, ".m")]]); b <- as.character(mm[[paste0(cn, ".s")]])
    bad <- (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & a != b)
    SUMM[[length(SUMM) + 1L]] <<- data.table(table = name, column = cn, n_compared = nrow(mm), n_agree = sum(!bad), max_abs_diff = NA_real_, note = "")
    if (any(bad)) DIS[[length(DIS) + 1L]] <<- data.table(table = name, row = do.call(paste, c(mm[bad, ..keys], sep = " | ")), column = cn, mine = a[bad], stored = b[bad], owner = "to decide")
  }
  invisible(NULL)
}
tol_fit <- function(b) rep(1e-10, length(b))
tol_fc  <- function(b) 1e-9 * pmax(1, abs(b))
wtab <- function(x, f) fwrite(x, file.path(OUT, f), sep = "\t")

# reference (200,000 resamples) for words whose interval end is near a bound
ref_word_fits <- function(Wd, Bs) {
  X <- Wd[end_near_bound == TRUE]
  out <- list()
  for (i in seq_len(nrow(X))) {
    w <- X[i]; ms <- if (w$ratio == "Cu") (if (w$scale == "raw") "Cu" else "Cu_n") else (if (w$scale == "raw") "Ci" else "Ci_n")
    b <- Bs[group_set == w$group_set & arm == w$arm & rate_set == w$rate_set & unit_set == w$unit_set & split_by == w$split_by & level == w$level & measure == ms]
    key <- cell_key_string(data.table(group_set = w$group_set, arm = w$arm, rate_set = w$rate_set, unit_set = w$unit_set, split_by = w$split_by, level = w$level, form = w$form, measure = ms))
    r <- boot_median(b$value, b$base_id, key, B = 200000L)
    out[[i]] <- data.table(w[, .(group_set, arm, rate_set, unit_set, split_by, level, ratio, scale)], word_10k = w$word, lo_10k = w$lo, hi_10k = w$hi,
      lo_200k = r$lo, hi_200k = r$hi, word_200k = word_of(r$median, r$lo, r$hi, r$n, w$t))
  }
  rbindlist(out)
}

main_fits <- function() {
  message("fits: loading"); W <- load_units(); R <- compute_ratio_bases(W)
  L <- load_dscores(); Dl <- long_d(L$ds); B <- compute_d_bases(L, Dl)
  ev <- compute_evt(W); evb <- attr(ev, "bases")
  cols <- c(CELLKEY, "base_id", "value", "n_sides", "n_units", "n_datasets", "num", "den", "pnum", "pden")
  Bs <- rbind(R[, ..cols], B[, ..cols])
  Cc <- add_empty_d_cells(summarise_cells(Bs), L)
  Wd <- make_words(Cc); fits <- fread(file.path(TAB, "l2d_s4_fits.tsv"))
  Rw <- compute_rows(Cc, Wd, fits, W); Sg <- compute_sign(Cc); Cn <- compute_counts(fits)
  # pair_loss_share: units with a value under U0 and none under U2 (every unit of the table has a value under both)
  Rw[, `:=`(pair_loss_share = 0, pair_loss_above_5pct = FALSE)]
  wtab(Bs[, !c("num", "den", "pnum", "pden")], "mine_base.tsv"); wtab(Cc, "mine_cell.tsv"); wtab(Wd, "mine_words.tsv"); wtab(ev, "mine_evt.tsv")
  wtab(Rw, "mine_rows.tsv"); wtab(Sg, "mine_sign.tsv"); wtab(Cn, "mine_counts.tsv"); wtab(Dl, "mine_d.tsv")
  # stored
  sb <- fread(cmd = paste0("gzip -dc ", file.path(TAB, "l2d_s4_base.tsv.gz")))
  covered <- function(m) m %in% c("Cu", "Cu_n", "Ci", "Ci_n", "E_F_u", "E_0_u", "E_F_i", "E_0_i", "R_d0", "R_d1", "R_d2", "low_evt_diff_raw", "low_evt_diff_net") | grepl("^(D|G):", m)
  sb <- sb[covered(measure)]
  k <- c(CELLKEY, "base_id")
  compare_tab("base", rbind(Bs[, c(k, "value", "n_sides", "n_units", "n_datasets"), with = FALSE], evb[, c(k, "value", "n_sides", "n_units", "n_datasets"), with = FALSE]),
              sb, k, num = c("value", "n_units", "n_datasets"), tolfun = tol_fit)
  sc <- fread(file.path(TAB, "l2d_s4_cell.tsv")); sc <- sc[unit_set %in% c("pair", "pair_lev", "datasets") & covered(measure)]
  compare_tab("cell", Cc, sc, CELLKEY, num = c("n_base", "n_units", "n_datasets", "median", "lo", "hi", "pooled", "seed"), chr = c("status", "key", "n_base_lt10"), tolfun = tol_fit)
  sw <- fread(file.path(TAB, "l2d_s4_words.tsv"))
  compare_tab("words", Wd, sw, c("group_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "ratio", "scale"),
              num = c("median", "lo", "hi", "t", "n_base"), chr = c("word", "end_near_bound"), tolfun = tol_fit)
  se <- fread(file.path(TAB, "l2d_s4_evt.tsv"))
  compare_tab("evt", ev, se, c("group_set", "arm", "rate_set", "mark", "at_reference", "form", "rule", "scale"),
              num = c("n_units", "n_units_all", "n_base", "median_diff", "lo", "hi", "share_form", "share_U0", "low_U0_only", "low_form_only", "low_both", "low_neither"),
              chr = c("word", "n_base_lt10", "key"), tolfun = tol_fit)
  sr <- fread(file.path(TAB, "l2d_s4_rows.tsv"))
  compare_tab("rows", Rw, sr, c("reading", "rule"), num = c("n_planned", "n_error_recorded", "n_failed_final", "n_not_complete", "share_failed", "n_base_Cu", "n_base_Ci", "n_one_sided", "pair_loss_share"),
              chr = c("group_set", "arm", "rate_set", "split_by", "level", "word_Cu", "word_Ci", "row", "open_kind", "sentence", "pair_loss_above_5pct", "main"), tolfun = tol_fit)
  ss <- fread(file.path(TAB, "l2d_s4_sign.tsv")); ss <- ss[!is.na(reading)]
  compare_tab("sign", Sg, ss, c("reading", "score"), num = c("n_base", "median", "lo", "hi", "about"), chr = c("group_set", "arm", "rate_set", "split_by", "level", "word", "better_is"), tolfun = tol_fit)
  sk <- fread(file.path(TAB, "l2d_s4_counts.tsv"))
  compare_tab("counts", Cn, sk, c("item", "group_set", "arm", "rate_set", "form", "level"), num = "value", tolfun = tol_fit)
  # d table (long form of the D scores): value, value_U0, diff, gain, evaluable, reason
  sd <- fread(cmd = paste0("gzip -dc ", file.path(TAB, "l2d_s4_d.tsv.gz")))
  m <- paired_d(L$ds)
  rs <- merge(Dl, m[, .(dataset_id, arm, tv = truth_valid & truth_valid.0, st2 = status, st0 = status.0)], by = c("dataset_id", "arm"))
  rs[, reason := ifelse(evaluable, "", ifelse(!tv, "truth_invalid", ifelse(st2 != "ok", "error_a", ifelse(st0 != "ok", "error_b", "value_na"))))]
  sd[is.na(reason), reason := ""]
  compare_tab("d", rs[, .(dataset_id, arm, score, value, value_U0, diff, gain, evaluable, reason)], sd, c("dataset_id", "arm", "score"),
              num = c("value", "value_U0", "diff", "gain"), chr = c("evaluable", "reason"), tolfun = tol_fit)
  # words near a bound against 200,000 resamples
  rw <- ref_word_fits(Wd, Bs); wtab(rw, "ref200k_words_fits.tsv")
  SUMM[[length(SUMM) + 1L]] <<- data.table(table = "words_ref200k", column = "word", n_compared = nrow(rw), n_agree = sum(rw$word_10k == rw$word_200k), max_abs_diff = NA_real_,
                                          note = "words with end_near_bound: 10,000-resample word against the 200,000-resample word")
  invisible(list(Rw = Rw, Wd = Wd))
}

main_forecasts <- function() {
  F <- load_fc(); FC <- compute_fc_cells(F); RF <- compute_rowF(FC, F); P <- compute_position(F); Fg <- compute_fig2d(F); Ct <- compute_fc_counts(F)
  wtab(FC, "mine_fc_cells.tsv"); wtab(RF, "mine_fc_rowF.tsv"); wtab(P, "mine_fc_position.tsv"); wtab(Fg, "mine_fc_fig2d.tsv"); wtab(Ct, "mine_fc_counts.tsv")
  rd <- function(f) fread(file.path(FCD, f), strip.white = TRUE)
  sfc <- rd("l2d_s4_fc_cells.tsv"); k <- c("group_set", "arm", "rate_set", "stratum", "level", "measure")
  compare_tab("fc_cells", FC, sfc, k, num = c("n_ds_planned", "n_units_planned", "n_units", "n_units_ab", "n_lost_first", "n_lost_baseline", "n_lost_T", "n_lost_several", "n_base",
              "D", "D_low", "D_high", "D_wide", "D_wide_low", "D_wide_high", "gamma", "gamma_low", "gamma_high", "ratio", "ratio_low", "ratio_high", "n_boot_gamma_nonpos", "seed"),
              chr = c("status", "key"), tolfun = tol_fc)
  compare_tab("fc_rowF", RF, rd("l2d_s4_fc_rowF.tsv"), "reading", num = c("n_fail_den", "n_fail_num", "share_no_forecast", "n_not_complete", "n_base", "D", "D_low", "D_high", "gamma", "gamma_low",
              "gamma_high", "margin", "ratio", "ratio_low", "ratio_high"), chr = c("word", "row", "sentence", "within_margin", "headroom", "main"), tolfun = tol_fc)
  compare_tab("fc_position", P, rd("l2d_s4_fc_position.tsv"), c("group_set", "arm", "rate_set", "stratum", "level", "member", "measure"),
              num = c("n_units", "n_base", "mean_level", "G", "G_low", "G_high", "pos", "pos_low", "pos_high", "ratio_median", "ratio_low", "ratio_high", "seed"), chr = "key", tolfun = tol_fc)
  compare_tab("fc_fig2d", Fg, rd("l2d_s4_fc_fig2d.tsv"), c("group_set", "arm", "rate_set", "member", "horizon"),
              num = c("n_units", "rho_U2", "rho_default", "rho", "diff", "ci_low", "ci_high"), chr = "status", tolfun = tol_fc)
  compare_tab("fc_counts", Ct, rd("l2d_s4_fc_counts.tsv"), c("group", "arm", "rate_id", "member", "horizon", "status_class"), num = "n", tolfun = tol_fc)
  invisible(NULL)
}

if (!interactive() && sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE); part <- if (length(args)) args[1] else "all"
  if (part %in% c("fits", "all")) main_fits()
  if (part %in% c("forecasts", "all")) main_forecasts()
  S <- rbindlist(SUMM, fill = TRUE); D <- if (length(DIS)) rbindlist(DIS, fill = TRUE) else data.table()
  wtab(S, paste0("comparison_", part, ".tsv")); wtab(D, paste0("disagreements_", part, ".tsv"))
  print(S[, .(n_columns = .N, all_agree = all(n_agree == n_compared)), by = table]); cat("disagreement rows:", nrow(D), "\n")
}
