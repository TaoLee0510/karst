# kn_l2d_gap_score_lib_Ver2.R -- Ver2 of R/kn_l2d_gap_score_lib.R (which stays). Differs: the split table has one more column, n_resamples_left_out (audit R1): the resamples with a mean gap at or below 0,
# left out of the share intervals; NA where no share interval is made. Nothing else differs.
#
# The statistic, the words and the loss tables of plan L2d-GAP; pure (it reads nothing). The words of question C (Amendment 4, 2.1) are ka4s_stat / ka4s_word_c /
# ka4s_place_word of R/kn_l2d_a4_score_lib_Ver3.R, sourced unchanged by the caller; the resamples are fm_boot_indices of R/kn_forecast_measures.R.
# There is no overall verdict and no count of wins.
# Needs, sourced by the caller before the functions are CALLED: R/kn_run2_lib.R, R/kn_forecast_measures.R, R/kn_e4_lib.R, R/kn_l2d_a4_score_lib_Ver3.R, R/kn_l2d_gap_lib.R.

KL2GS <- list(forecasts = c("K", "T", "N", "Tstart", "Tmap", "Nmap", "Kfill"), min_bases = 6L, conf = 0.95, n_boot = 10000L, half = 0.5, tol_sum = 1e-9, horizons = c(11, 26, 70))

kl2g_boot_key <- function(set, reading) paste("L2G|boot", set, reading, sep = "|")

# One row per unit (data set, horizon): the attributes and, per forecast, the log score (NA unless the status is ok and the score finite) and the status.
# `recs`: unit records of R/kn_l2d_gap_units.R. `cells`: package E's cells (needed for the own landscapes, whose records hold no truth validity).
kl2g_wide <- function(recs, cells = NULL) {
  one <- lapply(recs, function(r) {
    m <- r$members
    hz <- KL2GS$horizons
    get <- function(member) { x <- m[m$member == member, , drop = FALSE]; if (nrow(x) != length(hz)) kl2g_defect(paste(r$dataset_id, "member", member, "has not one row per horizon")); x[match(hz, x$horizon), , drop = FALSE] }
    out <- data.frame(dataset_id = r$dataset_id, main_set = r$main_set, group = r$group, rate_id = r$rate_id, level = r$level, event = r$event, seeds = r$seeds, generator = r$generator,
                      base = as.character(r$base_seed), condition_id = r$condition_id, design_id = r$design_id, horizon = hz, scored = get("K")$scored, stringsAsFactors = FALSE)
    for (f in KL2GS$forecasts) {
      x <- get(f)
      ls <- as.numeric(x$log_score); ok <- x$status == "ok" & is.finite(ls)
      out[[paste0("LS_", f)]] <- ifelse(ok, ls, NA_real_)
      out[[paste0("ST_", f)]] <- ifelse(ok, "ok", ifelse(x$status == "ok", "log score not finite", x$status))
    }
    out$truth_valid <- if (is.null(r$truth_valid)) NA else unname(r$truth_valid[as.character(hz)])
    out
  })
  W <- do.call(rbind, one); rownames(W) <- NULL
  need <- is.na(W$truth_valid)
  if (any(need)) {
    if (is.null(cells)) kl2g_defect("the cells file of package E is needed for the truth validity of the own landscapes")
    z <- ke4_join_cells(W[need, , drop = FALSE], cells)
    W$truth_valid[need] <- z$truth_valid
  }
  W$truth_valid <- W$truth_valid %in% TRUE
  W
}

kl2g_lacking <- function(W) {
  M <- sapply(KL2GS$forecasts, function(f) is.na(W[[paste0("LS_", f)]]))
  if (is.null(dim(M))) M <- matrix(M, 1L, dimnames = list(NULL, KL2GS$forecasts))
  M
}
# A unit counts if the truth is valid and all seven log scores are finite.
kl2g_counted <- function(W) W$truth_valid & !rowSums(kl2g_lacking(W))

# The split of the gap T - K per unit: a = T - Tstart, b = Tstart - Tmap, c = Tmap - K; a + b + c = T - K to 1e-9 (a defect otherwise).
kl2g_split_units <- function(W) {
  u <- W[kl2g_counted(W), , drop = FALSE]
  u$a <- u$LS_T - u$LS_Tstart; u$b <- u$LS_Tstart - u$LS_Tmap; u$c <- u$LS_Tmap - u$LS_K; u$gap <- u$LS_T - u$LS_K
  if (nrow(u) && max(abs(u$a + u$b + u$c - u$gap)) > KL2GS$tol_sum) kl2g_defect("the three parts do not add up to the gap T - K (1e-9)")
  u
}

# The readings of a main set.
kl2g_readings <- function(set) {
  r <- data.frame(reading = c("main", "day11", "day26", "day70"), col = c(NA, "horizon", "horizon", "horizon"), value = c(NA, "11", "26", "70"), stringsAsFactors = FALSE)
  add <- function(reading, col, value) data.frame(reading = reading, col = col, value = value, stringsAsFactors = FALSE)
  if (set == "own_pool3") {
    r <- rbind(r, add(KL2G$own_rates, "rate_id", KL2G$own_rates), add(KL2G$own_groups, "group", KL2G$own_groups))
  } else r <- rbind(r, add(c("event_free", "event_with"), "event", c("no", "yes")), add(c("old15", "new10"), "seeds", c("old", "new")))
  rbind(r, add(c("sim_abm_karst", "sim_abm_alfak"), "generator", c("abm_karst", "abm_alfak")))
}
kl2g_in_reading <- function(W, set, col, value) { s <- W$main_set == set; if (!is.na(col)) s <- s & as.character(W[[col]]) == value; s }

# The shares and the word of one (set, reading). `u`: counted units (kl2g_split_units) of the scope.
kl2g_split_stat <- function(u, set, reading, n_boot = KL2GS$n_boot) {
  ids <- sort(unique(u$base), method = "radix"); n <- length(ids)
  f <- factor(u$base, levels = ids)
  per <- lapply(c(a = "a", b = "b", c = "c", gap = "gap"), function(v) as.numeric(tapply(u[[v]], f, mean)))
  out <- data.frame(set = set, reading = reading, n_units = nrow(u), n_bases = n, stringsAsFactors = FALSE)
  put <- function(name, v) out[[name]] <<- v
  mean_of <- if (n) vapply(per, mean, 0) else c(a = NA_real_, b = NA_real_, c = NA_real_, gap = NA_real_)
  med_of <- if (n) vapply(per, stats::median, 0) else mean_of
  g <- mean_of[["gap"]]
  share <- function(x) if (isTRUE(g > 0)) x / g else NA_real_
  put("mean_a", mean_of[["a"]]); put("mean_b", mean_of[["b"]]); put("mean_c", mean_of[["c"]]); put("mean_gap", g)
  put("share_a", share(mean_of[["a"]])); put("share_b", share(mean_of[["b"]])); put("share_c", share(mean_of[["c"]])); put("share_ab", share(mean_of[["a"]] + mean_of[["b"]]))
  put("median_a", med_of[["a"]]); put("median_b", med_of[["b"]]); put("median_c", med_of[["c"]]); put("median_gap", med_of[["gap"]])
  cis <- c("gap", "share_a", "share_b", "share_c", "share_ab", "median_a", "median_b", "median_c", "median_gap")
  ci <- stats::setNames(rep(list(c(NA_real_, NA_real_)), length(cis)), cis)
  word <- "not read"
  left_out <- NA_integer_
  if (n >= KL2GS$min_bases) {
    idx <- fm_boot_indices(ids, kl2g_boot_key(set, reading), n_boot)$idx          # the same resamples for every part and the gap
    boot <- lapply(per, function(v) matrix(v[idx], nrow = n_boot))
    mb <- lapply(boot, rowMeans)
    ci$gap <- fm_interval(mb$gap, KL2GS$conf)
    for (p in c("a", "b", "c", "gap")) ci[[paste0("median_", p)]] <- fm_interval(.ka4s_rowmed(boot[[p]]), KL2GS$conf)
    if (isTRUE(ci$gap[1L] > 0)) {
      pos <- mb$gap > 0
      left_out <- sum(!pos)
      sh <- function(v) fm_interval((v / mb$gap)[pos], KL2GS$conf)
      ci$share_a <- sh(mb$a); ci$share_b <- sh(mb$b); ci$share_c <- sh(mb$c); ci$share_ab <- sh(mb$a + mb$b)
      word <- kl2g_split_word(n, ci$gap[1L], ci$share_ab[1L], ci$share_ab[2L])
    } else word <- kl2g_split_word(n, ci$gap[1L], NA_real_, NA_real_)
  }
  for (p in cis) { out[[paste0(p, "_lo")]] <- ci[[p]][1L]; out[[paste0(p, "_hi")]] <- ci[[p]][2L] }
  out$word <- word
  out$n_resamples_left_out <- left_out
  out
}
# The word of the split: from the interval of (A + B) / G.
kl2g_split_word <- function(n_bases, gap_lo, lo, hi) {
  if (!isTRUE(n_bases >= KL2GS$min_bases)) return("not read")
  if (!isTRUE(gap_lo > 0)) return("no gap to divide")
  if (isTRUE(lo > KL2GS$half)) "mainly reach" else if (isTRUE(hi < KL2GS$half)) "mainly values" else "both, not separated"
}

# The five comparisons of one (set, reading). `s` = first - second per counted unit; the margin's gap is T - K on the same units. `words`: c (question C), place, none.
kl2g_comparisons <- function() data.frame(comparison = c("Kfill-K", "K-Nmap", "Kfill-N", "N-Nmap", "Tmap-Nmap"), first = c("Kfill", "K", "Kfill", "N", "Tmap"), second = c("K", "Nmap", "N", "Nmap", "Nmap"),
                                          words = c("c", "c", "place", "none", "none"), form = c("Kfill", "Nmap", NA, NA, NA), stringsAsFactors = FALSE)

kl2g_compare_stat <- function(u, scope_all, set, reading, n_boot = KL2GS$n_boot, cache = ka4s_new_cache()) {
  cm <- kl2g_comparisons()
  base_valid <- scope_all$truth_valid & !is.na(scope_all$LS_K)                   # units with valid truth where K has a result (FC's row state `fail`)
  do.call(rbind, lapply(seq_len(nrow(cm)), function(i) {
    x <- cm[i, ]
    s <- u[[paste0("LS_", x$first)]] - u[[paste0("LS_", x$second)]]
    st <- ka4s_stat(u$base, s, u$gap, kl2g_boot_key(set, reading), n_boot, KL2GS$conf, cache)
    enough <- st$n_base >= KL2GS$min_bases
    lo <- if (enough) st$lo else NA_real_; hi <- if (enough) st$hi else NA_real_
    g_lo <- if (enough) st$g_lo else NA_real_; g_hi <- if (enough) st$g_hi else NA_real_
    share_no_form <- if (is.na(x$form) || !any(base_valid)) NA_real_ else mean(is.na(scope_all[[paste0("LS_", x$form)]][base_valid]))
    word <- switch(x$words,
                   c = ka4s_word_c(st$n_base, st$D, lo, hi, st$gamma, g_lo, FALSE, share_no_form)$word,
                   place = ka4s_place_word(st$n_base, lo, hi),
                   none = "")
    data.frame(set = set, reading = reading, comparison = x$comparison, n_units = nrow(u), n_bases = st$n_base, D = st$D, lo = lo, hi = hi, gamma = st$gamma, gamma_lo = g_lo, gamma_hi = g_hi,
               share_no_form = share_no_form, word = word, stringsAsFactors = FALSE)
  }))
}

# Losses: every planned unit by set and cause (the truth, then the forecasts that have no result), and per forecast the units with valid truth that lack it, by status.
kl2g_losses <- function(W) {
  L <- kl2g_lacking(W)
  cause <- ifelse(!W$truth_valid, "truth invalid", ifelse(rowSums(L) == 0, "counted", paste("lacking:", apply(L, 1L, function(z) paste(KL2GS$forecasts[z], collapse = ",")))))
  t <- as.data.frame(table(set = W$main_set, cause = cause), stringsAsFactors = FALSE)
  t <- t[t$Freq > 0, , drop = FALSE]; names(t)[3L] <- "n_units"
  t <- t[order(t$set, t$cause, method = "radix"), , drop = FALSE]; rownames(t) <- NULL
  mb <- do.call(rbind, lapply(KL2GS$forecasts, function(f) {
    k <- W$truth_valid & L[, f]
    if (!any(k)) return(NULL)
    z <- as.data.frame(table(set = W$main_set[k], status = W[[paste0("ST_", f)]][k]), stringsAsFactors = FALSE)
    z <- z[z$Freq > 0, , drop = FALSE]
    nv <- table(W$main_set[W$truth_valid])
    data.frame(forecast = f, set = z$set, status = z$status, n_units = z$Freq, n_valid_truth = as.integer(nv[z$set]), stringsAsFactors = FALSE)
  }))
  if (is.null(mb)) mb <- data.frame(forecast = character(0), set = character(0), status = character(0), n_units = integer(0), n_valid_truth = integer(0))
  list(cause = t, member = mb)
}

# The score of a wide frame: the split and the comparisons of every set and reading, the losses and the units.
kl2g_score <- function(W, n_boot = KL2GS$n_boot, sets = KL2G$sets) {
  u <- kl2g_split_units(W)
  cache <- ka4s_new_cache()
  split <- list(); cmp <- list()
  for (s in sets[sets %in% W$main_set]) {
    rd <- kl2g_readings(s)
    for (i in seq_len(nrow(rd))) {
      inside <- kl2g_in_reading(W, s, rd$col[i], rd$value[i])
      uu <- u[kl2g_in_reading(u, s, rd$col[i], rd$value[i]), , drop = FALSE]
      split[[length(split) + 1L]] <- kl2g_split_stat(uu, s, rd$reading[i], n_boot)
      cmp[[length(cmp) + 1L]] <- kl2g_compare_stat(uu, W[inside, , drop = FALSE], s, rd$reading[i], n_boot, cache)
    }
  }
  l <- kl2g_losses(W)
  list(split = do.call(rbind, split), compare = do.call(rbind, cmp), losses = l$cause, member_losses = l$member,
       units = u[, c("main_set", "dataset_id", "base", "horizon", "rate_id", "level", "event", "seeds", "generator", "a", "b", "c", "gap")])
}
