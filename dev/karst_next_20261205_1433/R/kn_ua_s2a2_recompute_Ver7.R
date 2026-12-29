# kn_ua_s2a2_recompute_Ver7.R -- line UA, steps 2A.6 and 2A.7: the second program. Written from design/D_UA_STAGE2A_r3.md,
# briefs/UA_2A.6_formats.md and the rulings of main in briefs/UA_2A.6_answers.md (8, 12, 13, 15-18, 4) only.
# Ver3: after a reversal nothing moves up and there is no `S also` row (ruling of main after Ver2); `maps` prints the number of records read
# Ver4: `observed_level` of a bundle is c(log_birth, sd); the level of F1c is its element log_birth (found by the early run of part B)
# Ver5: `draw` only. The two guardrail tables are joined on their keys (the rows against K0m depend on the draw too, so the
# tables need not have the same rows); the comparison with the scorer is unchanged from Ver4
# Ver6: the failure table counts the records planned; `abm20first5` (the first five of the 20 runs) is no record of its own
# (found by the comparison of part B: two rows on my side only)
# Ver7: layer: an arm whose level is not positive (or that has no start cell on the map) has no score (spec part 3),
# even where the stored record of an earlier study holds a forecast (found by the layer of part B: one row on my side only) (no look into the scorer, the unit script, the sheet or their libraries).
# Everything is computed here; taken from the study: resample indices (fm_boot_indices), fm_w1 / fm_unit_measures /
# fm_neutral, and the guarded readers. Own names start with u2r_ / U2R.
#
# usage (from the study folder):
#   kn_ua_s2a2_recompute_Ver7.R PART [--out DIR] [--chunk I --of N] [--only early]
#   PART = setup | tables --set S | fig2d --set S | cross | sheet | maps --chunk I --of N |
#          layer --chunk I --of N | draw | compare [--only early]
# `sheet` and `maps` open no unit record (they need no score)
# Only compare reads the scorer's tables, and it prints counts and differences only.

U2R <- new.env()
U2R$n_boot <- 10000L
U2R$min_base <- 6L
U2R$min_units_rho <- 20L
U2R$margin <- 0.10
U2R$label <- "results_hpc/ua/ua_s2a_20261225"
U2R$stage1 <- "results_hpc/ua/ua_s1_20261225"
U2R$gap <- "results_hpc/l2d/l2d_gap_20261224"
U2R$sets <- c("pilot_own_pool3", "pilot_cpl_old15", "pilot_bg-G", "pilot_bg-MG")
U2R$main <- c("pilot_own_pool3", "pilot_cpl_old15")
U2R$controls <- c("pilot_bg-G", "pilot_bg-MG")
U2R$days <- c(11, 26, 70)
U2R$intervals <- c(11, 26, 70)
U2R$arms <- c("K0", "K0m", "F1a-g0", "F1a-m", "F1b-g0", "F1b-m", "F1c-g0", "F1c-m", "N", "T", "N-g0", "N-gm")
U2R$options <- c("F1a-m", "F1b-m", "F1c-m")
U2R$quantities <- c("ratio_g0", "ratio_m", "node_le0_g0", "cell_le0_g0", "cell_gt1_g0", "cell_gt1_m")
U2R$strata <- c("majors", "domain_with_cells", "domain_without_cells", "dropped", "outside_without_cells")
U2R$denoms <- c("s_floor", "s_model", "s_cal")
U2R$level_msg <- "mean level not positive"
U2R$cells_file <- "results/qualification/truth_invalid_cells.tsv"
U2R$cells_sha <- "cc84881a96a2258c1e7cf07b865ba5b0b3cd194c2b21b937bd51c259a5e19d6d"
U2R$cells_label <- "truth-invalid at this design"
U2R$sourced <- c("R/kn_boot_guard.R", "R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_e4_lib.R", "R/kn_l2d_gap_lib.R",
                 "R/kn_l2d_gap_io.R", "R/kn_ua_s1_lib.R", "R/kn_ua_s1_io.R", "R/kn_measures.R", "R/kn_forecast_measures.R")

# ---- small helpers ----------------------------------------------------------------------------------------
u2r_rbind <- function(x) { x <- Filter(function(z) !is.null(z) && nrow(z) > 0L, x); if (!length(x)) return(NULL); r <- do.call(rbind, x); rownames(r) <- NULL; r }
u2r_radix <- function(x) sort(unique(as.character(x)), method = "radix")
u2r_interval_of <- function(design_id) {
  if (!all(grepl("^T2-i[1-3]-d[1-3]$", design_id))) stop("a design_id is not T2-i<1-3>-d<1-3>", call. = FALSE)
  U2R$intervals[as.integer(substr(design_id, 5L, 5L))]
}
u2r_bin <- function(day, interval) { r <- day / interval; ifelse(r < 1, "below1", ifelse(r <= 3, "1to3", "above3")) }

# ---- statistics -------------------------------------------------------------------------------------------
u2r_base_means <- function(x, base) {
  ids <- u2r_radix(base)
  v <- vapply(split(x, factor(as.character(base), levels = ids)), mean, numeric(1L))
  stats::setNames(unname(v), ids)
}
# medians of the rows of v[idx]
u2r_boot_median <- function(v, idx) {
  n <- ncol(idx); B <- nrow(idx)
  m <- v[idx]
  s <- matrix(m[order(rep(seq_len(B), n), m)], nrow = n)
  (s[(n + 1L) %/% 2L, ] + s[n %/% 2L + 1L, ]) / 2
}
u2r_ci <- function(x) {
  x <- x[is.finite(x)]
  if (!length(x)) return(c(NA_real_, NA_real_))
  a <- (1 - 0.95) / 2
  unname(stats::quantile(x, c(a, 1 - a)))
}
u2r_idx_main <- function(ids, key) fm_boot_indices(ids, key, U2R$n_boot)$idx
# the other draw: own seed, own code
u2r_idx_other <- function(ids, key) {
  n <- length(ids)
  set.seed(strtoi(substr(digest::digest(paste0("UA2A_second|", key), algo = "sha256", serialize = FALSE), 1L, 7L), 16L),
           kind = "Mersenne-Twister")
  matrix(1L + as.integer(floor(stats::runif(n * U2R$n_boot) * n)), nrow = U2R$n_boot)
}
# median over bases of base means of the columns of `x` (a named list), with intervals from the same resamples
u2r_stat <- function(x, base, key, draw = u2r_idx_main) {
  if (!length(base)) return(list(n_base = 0L, value = rep(NA_real_, length(x)), lo = rep(NA_real_, length(x)), hi = rep(NA_real_, length(x))))
  means <- lapply(x, u2r_base_means, base = base)
  ids <- names(means[[1L]]); n <- length(ids)
  value <- vapply(means, stats::median, numeric(1L))
  lo <- hi <- rep(NA_real_, length(x))
  if (n >= U2R$min_base) {
    idx <- draw(ids, key)
    for (j in seq_along(x)) { q <- u2r_ci(u2r_boot_median(unname(means[[j]]), idx)); lo[j] <- q[1L]; hi[j] <- q[2L] }
  }
  list(n_base = n, value = unname(value), lo = lo, hi = hi)
}
u2r_word <- function(D, lo, hi, gamma, g_lo, n_base) {
  if (n_base < U2R$min_base) return("not read")
  m <- U2R$margin * gamma
  room <- isTRUE(g_lo > 0)
  if (room && D > m && lo > 0) return("better")
  if (room && D < -m && hi < 0) return("worse")
  if (room && lo >= -m && hi <= m) return("no difference")
  if (lo > 0) return("ahead, size open")
  if (hi < 0) return("behind, size open")
  "not decided"
}
u2r_why <- function(word, n_base) if (identical(word, "not read")) sprintf("%d bases", n_base) else ""

# ---- unit records -> long tables --------------------------------------------------------------------------
u2r_cells_index <- function(cells) {
  cells <- cells[cells$rate_set == "main" & cells$measure %in% paste0("forecast_h", 1:3), , drop = FALSE]
  k <- paste(cells$condition_id, cells$design_id, cells$generator, cells$measure, sep = "\r")
  if (anyDuplicated(k)) stop("the cells file gives a cell twice", call. = FALSE)
  stats::setNames(as.character(cells$label), k)
}
u2r_truth_valid <- function(rec, cells) {
  vapply(seq_along(U2R$days), function(j) {
    tv <- rec$truth_valid
    if (!is.null(tv)) {
      v <- unname(tv[as.character(U2R$days[j])])
      if (length(v) == 1L && !is.na(v)) return(isTRUE(as.logical(v)))
    }
    k <- paste(rec$condition_id, rec$design_id, rec$generator, paste0("forecast_h", j), sep = "\r")
    if (!k %in% names(cells)) stop("a unit has no row in the cells file", call. = FALSE)
    !identical(unname(cells[k]), U2R$cells_label)
  }, logical(1L))
}
u2r_counts_score <- function(status, log_score, fm_ok) status %in% "ok" & is.finite(log_score) & !(fm_ok %in% FALSE)

u2r_prepare_one <- function(r, cells) {
  one <- function(n) { v <- r[[n]]; if (is.null(v) || !length(v)) NA else v[[1L]] }
  meta <- data.frame(dataset_id = as.character(r$dataset_id), base = as.character(one("base_seed")),
                     set = as.character(one("pilot_set")), design_id = as.character(one("design_id")),
                     timing = as.character(one("timing")), rate_id = as.character(one("rate_id")),
                     n_major = as.numeric(one("n_major")), stringsAsFactors = FALSE)
  add <- function(d) if (is.null(d) || !nrow(d)) NULL else cbind(meta[rep(1L, nrow(d)), c("dataset_id", "base", "set", "design_id", "timing", "n_major")], d, row.names = NULL)
  m <- as.data.frame(r$members, stringsAsFactors = FALSE)
  m$arm <- as.character(m$arm); m$engine <- as.character(m$engine); m$status <- as.character(m$status)
  if (anyDuplicated(paste(m$arm, m$engine, m$horizon))) stop("two member rows of one arm, engine and day", call. = FALSE)
  tv <- u2r_truth_valid(r, cells)
  sc <- vapply(U2R$days, function(d) any(m$scored[m$horizon == d] %in% TRUE), logical(1L))
  split_scored <- sum(vapply(U2R$days, function(d) length(unique(m$scored[m$horizon == d] %in% TRUE)) > 1L, logical(1L)))
  m$valid <- (tv & sc)[match(m$horizon, U2R$days)]
  m$cnt <- u2r_counts_score(m$status, m$log_score, m$fm_ok)
  list(meta = meta, mem = add(m), state = add(as.data.frame(r$state, stringsAsFactors = FALSE)),
       kh = add(if (is.null(r$kh)) NULL else as.data.frame(r$kh, stringsAsFactors = FALSE)),
       levels = add(if (is.null(r$levels)) NULL else as.data.frame(r$levels, stringsAsFactors = FALSE)),
       split_scored = split_scored)
}
u2r_prepare <- function(records, cells) {
  p <- lapply(records, u2r_prepare_one, cells = cells)
  D <- lapply(stats::setNames(nm = c("meta", "mem", "state", "kh", "levels")), function(n) u2r_rbind(lapply(p, `[[`, n)))
  if (anyDuplicated(D$meta$dataset_id)) stop("a data set stands twice in the unit records", call. = FALSE)
  D$split_scored <- sum(vapply(p, `[[`, numeric(1L), "split_scored"))
  D
}

# one set and engine: a table of units and, per arm, the member rows aligned to it
u2r_wide <- function(D, set, engine) {
  m <- D$mem[D$mem$set %in% set & D$mem$engine == engine, , drop = FALSE]
  if (is.null(m) || !nrow(m)) return(list(units = NULL, arms = character(0)))
  key <- paste(m$dataset_id, m$horizon, sep = "\r")
  u <- m[!duplicated(key), c("dataset_id", "base", "design_id", "horizon", "valid", "n_major"), drop = FALSE]
  uk <- paste(u$dataset_id, u$horizon, sep = "\r")
  u$interval <- u2r_interval_of(u$design_id); u$bin <- u2r_bin(u$horizon, u$interval)
  arms <- intersect(U2R$arms, unique(m$arm))
  A <- lapply(stats::setNames(nm = arms), function(a) {
    s <- m[m$arm == a, , drop = FALSE]
    s <- s[match(uk, paste(s$dataset_id, s$horizon, sep = "\r")), , drop = FALSE]
    s$cnt <- s$cnt %in% TRUE
    s
  })
  list(units = u, arms = arms, A = A)
}
# units of the comparison a - b: valid truth and a counting score of a, b, K0, N and T
u2r_comp <- function(W, a, b) {
  n <- if (is.null(W$units)) 0L else nrow(W$units)
  keep <- if (n) W$units$valid %in% TRUE else logical(0)
  for (z in unique(c(a, b, "K0", "N", "T"))) keep <- keep & (if (z %in% W$arms) W$A[[z]]$cnt else rep(FALSE, n))
  which(keep)
}
u2r_refs <- function(arm, refs) { if (startsWith(arm, "F1")) refs <- c(refs, "K0m"); setdiff(refs, arm) }
u2r_row <- function(...) data.frame(..., stringsAsFactors = FALSE, check.names = FALSE)

# ---- tables of one set ------------------------------------------------------------------------------------
u2r_tab_value <- function(W, set, engine, column, tag) {
  u2r_rbind(lapply(W$arms, function(a) {
    i <- u2r_comp(W, a, "K0")
    x <- if (length(i)) W$A[[a]][[column]][i] else numeric(0)
    k <- is.finite(x); i <- i[k]; x <- x[k]
    s <- u2r_stat(list(x), W$units$base[i], paste0("UA|2A|", set, "|", engine, "|", a, tag))
    u2r_row(set = set, engine = engine, arm = a, n_units = length(i), n_base = s$n_base, value = s$value, lo = s$lo, hi = s$hi)
  }))
}
u2r_diff_one <- function(W, set, engine, a, b, draw = u2r_idx_main) {
  i <- u2r_comp(W, a, b)
  d <- g <- numeric(0)
  if (length(i)) {
    d <- W$A[[a]]$log_score[i] - W$A[[b]]$log_score[i]
    g <- W$A[["T"]]$log_score[i] - W$A[[b]]$log_score[i]
  }
  s <- u2r_stat(list(d, g), W$units$base[i], paste0("UA|2A|", set, "|", engine, "|", a, "-", b), draw)
  w <- u2r_word(s$value[1L], s$lo[1L], s$hi[1L], s$value[2L], s$lo[2L], s$n_base)
  u2r_row(set = set, engine = engine, arm = a, ref = b, n_units = length(i), n_base = s$n_base, D = s$value[1L], lo = s$lo[1L],
          hi = s$hi[1L], gamma = s$value[2L], g_lo = s$lo[2L], g_hi = s$hi[2L], word = w, why = u2r_why(w, s$n_base))
}
u2r_tab_diff <- function(W, set, engine, draw = u2r_idx_main) {
  u2r_rbind(lapply(W$arms, function(a) u2r_rbind(lapply(u2r_refs(a, c("K0", "N", "T")), function(b) u2r_diff_one(W, set, engine, a, b, draw)))))
}
u2r_per_major_one <- function(W, set, engine, a, b) {
  i <- u2r_comp(W, a, b)
  nwo <- if (length(i)) length(unique(W$units$dataset_id[i][W$units$n_major[i] %in% 0])) else 0L
  if (length(i)) i <- i[is.finite(W$A[[a]]$per_major[i]) & is.finite(W$A[[b]]$per_major[i])]
  if (!length(i)) return(u2r_row(set = set, engine = engine, arm = a, ref = b, n_units = 0L, n_base = 0L, arm_median = NA_real_,
                                 ref_median = NA_real_, ratio = NA_real_, n_data_sets_without_major = nwo))
  base <- W$units$base[i]
  am <- stats::median(u2r_base_means(W$A[[a]]$per_major[i], base)); rm_ <- stats::median(u2r_base_means(W$A[[b]]$per_major[i], base))
  u2r_row(set = set, engine = engine, arm = a, ref = b, n_units = length(i), n_base = length(unique(base)), arm_median = am,
          ref_median = rm_, ratio = am / rm_, n_data_sets_without_major = nwo)
}
u2r_tab_per_major <- function(W, set, engine) {
  u2r_rbind(lapply(W$arms, function(a) u2r_rbind(lapply(u2r_refs(a, c("K0", "N", "T")), function(b) u2r_per_major_one(W, set, engine, a, b)))))
}
u2r_tab_lost <- function(W, set) {
  u2r_rbind(lapply(W$arms, function(a) u2r_rbind(lapply(U2R$days, function(d) {
    x <- W$A[[a]]$lost
    i <- which(W$units$horizon == d & is.finite(x))
    if (!length(i)) return(NULL)
    s <- u2r_stat(list(x[i]), W$units$base[i], paste0("UA|2A|", set, "|det|", a, "|lost|", d))
    u2r_row(set = set, engine = "det", arm = a, horizon = d, n_units = length(i), n_base = s$n_base, value = s$value, lo = s$lo, hi = s$hi)
  }))))
}
u2r_beside_one <- function(W, set, engine, a, b, by, key) {
  i <- u2r_comp(W, a, b)
  if (!length(i)) return(NULL)
  u2r_rbind(lapply(u2r_radix(W$units[[by]][i]), function(g) {
    j <- i[W$units[[by]][i] == g]
    s <- u2r_stat(list(W$A[[a]]$log_score[j] - W$A[[b]]$log_score[j]), W$units$base[j], paste0(key, "|", g))
    u2r_row(set = set, engine = engine, arm = a, ref = b, group = g, n_units = length(j), n_base = s$n_base, value = s$value, lo = s$lo, hi = s$hi)
  }))
}
u2r_tab_beside <- function(W, set, engine) {
  pre <- paste0("UA|2A|", set, "|", engine, "|")
  design <- u2r_rbind(lapply(W$arms, function(a) u2r_rbind(lapply(setdiff(c("K0", if (a %in% c("N-g0", "N-gm")) "N"), a), function(b)
    u2r_beside_one(W, set, engine, a, b, "design_id", if (b == "K0") paste0(pre, a) else paste0(pre, a, "-", b))))))
  bins <- u2r_rbind(lapply(setdiff(W$arms, "K0"), function(a) u2r_beside_one(W, set, engine, a, "K0", "bin", paste0(pre, a))))
  if (!is.null(design)) names(design)[names(design) == "group"] <- "design_id"
  if (!is.null(bins)) { names(bins)[names(bins) == "group"] <- "bin"; bins$ref <- NULL }
  list(design = design, bins = bins)
}

# ---- Fig. 2d ----------------------------------------------------------------------------------------------
u2r_spearman <- function(base, pred0) {
  if (length(base) < 3L || all(base == base[1L])) return(NA_real_)
  if (all(pred0 == pred0[1L])) return(0)
  stats::cor(rank(base), rank(pred0))
}
u2r_fig2d_one <- function(W, set, engine, a, b, by_day = TRUE, draw = u2r_idx_main) {
  i <- u2r_comp(W, a, b)
  u <- NULL
  if (length(i)) {
    u <- data.frame(base = W$units$base[i], day = W$units$horizon[i], x = W$A[[a]]$d_base[i], pa = W$A[[a]]$pred0[i],
                    pb = W$A[[b]]$pred0[i], xb = W$A[[b]]$d_base[i])
    u <- u[is.finite(u$x) & is.finite(u$pa) & is.finite(u$pb), , drop = FALSE]
  }
  out <- u2r_row(set = set, engine = engine, arm = a, ref = b, n_units = 0L, n_base = 0L, estimate = NA_real_, ci_low = NA_real_,
                 ci_high = NA_real_, horizons = "", status = "not evaluable")
  if (is.null(u) || !nrow(u)) return(list(row = out, days = NULL))
  days <- sort(unique(u$day))
  tab <- do.call(rbind, lapply(days, function(d) {
    x <- u[u$day == d, ]
    data.frame(set = set, engine = engine, arm = a, ref = b, horizon = d, n_units = nrow(x), rho_a = u2r_spearman(x$x, x$pa), rho_b = u2r_spearman(x$x, x$pb))
  }))
  tab$diff <- tab$rho_a - tab$rho_b
  keep <- tab$horizon[tab$n_units >= U2R$min_units_rho]
  est <- if (length(keep)) { z <- tab$diff[match(keep, tab$horizon)]; if (all(is.finite(z))) mean(z) else NA_real_ } else NA_real_
  ids <- u2r_radix(u$base)
  out$n_units <- nrow(u); out$n_base <- length(ids); out$estimate <- est; out$horizons <- paste(keep, collapse = ";")
  if (length(ids) >= U2R$min_base && length(keep) && is.finite(est)) {
    idx <- draw(ids, paste0("UA|2A|", set, "|", engine, "|", a, "-", b, "|fig2d"))
    rows <- lapply(keep, function(d) { j <- which(u$day == d); split(j, factor(u$base[j], levels = ids)) })
    boot <- apply(idx, 1L, function(ix) {
      s <- 0
      for (h in seq_along(rows)) { r <- unlist(rows[[h]][ix], use.names = FALSE); s <- s + u2r_spearman(u$x[r], u$pa[r]) - u2r_spearman(u$x[r], u$pb[r]) }
      s / length(rows)
    })
    q <- u2r_ci(boot); out$ci_low <- q[1L]; out$ci_high <- q[2L]; out$status <- "ok"
  }
  list(row = out, days = if (by_day) tab else NULL, d_base_differs = sum(u$x != u$xb, na.rm = TRUE))
}
u2r_tab_fig2d <- function(W, set, engine) {
  res <- list()
  for (a in W$arms) for (b in u2r_refs(a, c("K0", "N"))) res <- c(res, list(u2r_fig2d_one(W, set, engine, a, b)))
  list(ua_fig2d = u2r_rbind(lapply(res, `[[`, "row")), ua_fig2d_by_day = u2r_rbind(lapply(res, `[[`, "days")),
       d_base_differs = sum(unlist(lapply(res, `[[`, "d_base_differs"))))
}

# ---- levels and K_h ---------------------------------------------------------------------------------------
u2r_tab_levels <- function(D, set) {
  l <- D$levels[D$levels$set %in% set, , drop = FALSE]
  if (is.null(l) || !nrow(l)) return(NULL)
  u2r_rbind(lapply(u2r_radix(l$design_id), function(des) u2r_rbind(lapply(intersect(U2R$quantities, names(l)), function(q) {
    x <- l[l$design_id == des, , drop = FALSE]; k <- is.finite(x[[q]])
    u2r_row(set = set, design_id = des, quantity = q, n_data_sets = sum(k), n_base = length(unique(x$base[k])),
            value = if (any(k)) stats::median(u2r_base_means(x[[q]][k], x$base[k])) else NA_real_)
  }))))
}
u2r_tab_kh <- function(D, set) {
  kh <- D$kh[D$kh$set %in% set, , drop = FALSE]
  if (is.null(kh) || !nrow(kh)) return(NULL)
  W <- list(abm5 = u2r_wide(D, set, "abm5"), det = u2r_wide(D, set, "det"))
  uk <- function(x, y) paste(x, y, sep = "\r")
  k0 <- kh[kh$arm == "K0" & kh$nodes == "all" & kh$version == "map", ]
  k0n <- stats::setNames(k0$n_S, uk(k0$dataset_id, k0$horizon))
  out <- list()
  for (a in intersect(U2R$arms, unique(kh$arm))) {
    w <- if (a %in% W$abm5$arms) W$abm5 else W$det
    i <- u2r_comp(w, a, "K0")
    units <- w$units[i, , drop = FALSE]
    ka <- kh[kh$arm == a, , drop = FALSE]
    for (ver in intersect(c("map", "clamp"), ka$version)) for (nd in intersect(c("all", "common", "added"), ka$nodes)) {
      x <- ka[ka$version == ver & ka$nodes == nd, , drop = FALSE]
      j <- match(uk(units$dataset_id, units$horizon), uk(x$dataset_id, x$horizon))
      un <- units[!is.na(j), , drop = FALSE]; x <- x[j[!is.na(j)], , drop = FALSE]
      if (!nrow(x)) next
      n0 <- unname(k0n[uk(x$dataset_id, x$horizon)])
      few <- is.na(n0) | n0 < 2 | is.na(x$n_S) | x$n_S < 2
      readings <- c(stats::setNames(lapply(U2R$days, function(d) un$horizon == d), paste0("day", U2R$days)),
                    stats::setNames(lapply(c("below1", "1to3", "above3"), function(b) un$bin == b), paste0("bin:", c("below1", "1to3", "above3"))))
      for (rd in names(readings)) {
        s <- which(readings[[rd]])
        if (!length(s)) next
        v <- s[!few[s] & is.finite(x$Kh[s])]
        ve <- s[!few[s] & is.finite(x$Kh_eq[s])]
        vc <- s[is.finite(x$C[s])]
        med <- function(z, ix) if (length(ix)) stats::median(u2r_base_means(z[ix], un$base[ix])) else NA_real_
        st <- u2r_stat(list(x$Kh[v]), un$base[v], paste0("UA|2A|Kh|", set, "|", a, "|", rd, "|", ver, "|", nd))
        ratio <- NA_real_
        both <- intersect(v, ve)
        if (length(both)) {
          r <- u2r_base_means(x$Kh[both], un$base[both]) / u2r_base_means(x$Kh_eq[both], un$base[both])
          r <- r[is.finite(r)]; if (length(r)) ratio <- stats::median(r)
        }
        out <- c(out, list(u2r_row(set = set, arm = a, reading = rd, version = ver, nodes = nd, n_units = length(v), n_base = st$n_base,
                                   n_units_few = sum(few[s]), Kh = st$value, Kh_lo = st$lo, Kh_hi = st$hi, Kh_eq = med(x$Kh_eq, ve),
                                   ratio = ratio, C = med(x$C, vc), n_nofinite = sum(x$n_nofinite[s], na.rm = TRUE))))
      }
    }
  }
  u2r_rbind(out)
}

# ---- tables over sets: guardrails, ladder, V2, V3, counts, failures ----------------------------------------
u2r_guard_rows <- function(W, set, arm, ref, cache = new.env(), draw = u2r_idx_main) {
  row <- function(id, value, bound, n_base, n_units, state)
    u2r_row(arm = arm, ref = ref, set = set, id = id, value = value, bound = bound, n_base = n_base, n_units = n_units, state = state)
  state <- function(readable, ok) if (!readable) "unreadable" else if (ok) "holds" else "broken"
  memo <- function(k, f) { if (is.null(cache[[k]])) cache[[k]] <- f(); cache[[k]] }
  out <- list()
  if (set %in% U2R$controls) {
    d <- u2r_diff_one(W, set, "abm5", arm, ref, draw)
    out <- c(out, list(row("F-b log score", d$lo, -0.02, d$n_base, d$n_units, state(d$n_base >= U2R$min_base, isTRUE(d$lo >= -0.02)))))
  }
  if (set %in% U2R$main) {
    f <- memo(paste(set, arm, "N"), function() u2r_fig2d_one(W, set, "abm5", arm, "N", FALSE, draw)$row)
    out <- c(out, list(row("F-c Fig. 2d above N", f$ci_low, 0, f$n_base, f$n_units, state(f$status == "ok", isTRUE(f$ci_low > 0)))))
    f <- memo(paste(set, arm, ref), function() u2r_fig2d_one(W, set, "abm5", arm, ref, FALSE, draw)$row)
    out <- c(out, list(row("F-c Fig. 2d against the reference", f$estimate, -0.03, f$n_base, f$n_units,
                           state(f$status == "ok", isTRUE(f$estimate >= -0.03)))))
    p <- u2r_per_major_one(W, set, "abm5", arm, ref)
    out <- c(out, list(row("F-c per-major error", p$arm_median, 1.05 * p$ref_median, p$n_base, p$n_units,
                           state(p$n_base >= U2R$min_base && !is.na(p$ratio), isTRUE(p$arm_median <= 1.05 * p$ref_median)))))
  }
  v <- which(W$units$valid %in% TRUE)
  have <- if (length(v)) W$A[[arm]]$cnt[v] else logical(0)
  share <- if (length(v)) mean(!have) else NA_real_
  bad <- any(W$A[[arm]]$fm_ok %in% FALSE)
  nb <- length(unique(W$units$base[v]))
  out <- c(out, list(row("F-d missing units and fm_check_run", share, 0.05, nb, length(v), state(nb >= U2R$min_base, isTRUE(share <= 0.05) && !bad))))
  u2r_rbind(out)
}
u2r_tab_guardrails <- function(Ws, draw = u2r_idx_main) {
  cache <- new.env()
  rows <- function(pairs) u2r_rbind(lapply(names(Ws), function(set) u2r_rbind(lapply(pairs, function(p)
    if (p[1L] %in% Ws[[set]]$arms) u2r_guard_rows(Ws[[set]], set, p[1L], p[2L], cache, draw)))))
  G <- rows(c(list(c("K0m", "K0")), lapply(U2R$options, function(o) c(o, "K0"))))
  if (u2r_k0m_breaks(G)) G <- rbind(G, rows(lapply(U2R$options, function(o) c(o, "K0m"))))
  G
}
u2r_k0m_breaks <- function(G) any(G$state[G$arm == "K0m" & G$ref == "K0"] == "broken")
u2r_guard_state <- function(G, arm, ref) {
  s <- G$state[G$arm == arm & G$ref == ref]
  if (!length(s)) "" else if (any(s == "broken")) "broken" else if (any(s == "unreadable")) "unreadable" else "holds"
}
# Ws: named list by set (abm5). G: the guardrail table.
u2r_tab_ladder <- function(Ws, G) {
  words <- function(a, b) vapply(U2R$main, function(s) u2r_diff_one(Ws[[s]], s, "abm5", a, b)$word, "")
  up <- function(w) any(w == "better") && all(w %in% c("better", "ahead, size open"))
  k0m_breaks <- u2r_k0m_breaks(G)
  row <- function(rung, option, against, w, decision, after)
    u2r_row(rung = rung, option = option, against = against, word_pool3 = w[[1L]], word_stageC_old = w[[2L]],
            step_up = if (up(w)) "yes" else "no", guard_K0 = u2r_guard_state(G, option, "K0"),
            guard_K0m = if (option == "K0m" || !k0m_breaks) "-" else u2r_guard_state(G, option, "K0m"),
            decision = decision, current_after = if (reversal) "" else after)
  w <- words("K0m", "K0")
  reversal <- all(w == "worse")
  out <- list(row("L", "K0m", "K0", w, if (reversal) "reversal: stop" else "take K0m", "K0m"))
  not_read <- any(w == "not read")          # a main set not read at this or an earlier step
  current <- "K0m"
  opts <- intersect(U2R$options, unlist(lapply(Ws[U2R$main], `[[`, "arms")))
  shown <- list()
  for (i in seq_along(opts)) {
    o <- opts[i]; w <- words(o, current); g <- u2r_guard_state(G, o, "K0")
    not_read <- not_read || any(w == "not read")
    moves <- up(w) && g == "holds" && !k0m_breaks && !not_read && !reversal
    against <- current
    if (moves) current <- o
    out <- c(out, list(row("S", o, against, w, if (reversal) "shown, not decided" else if (moves) "moves up" else "stays", current)))
    if (up(w) && g == "unreadable" && !k0m_breaks && !not_read && !reversal && i < length(opts))
      for (r in opts[(i + 1L):length(opts)]) shown <- c(shown, list(row("S also", r, o, words(r, o), "shown, no decision", current)))
  }
  u2r_rbind(c(out, shown))
}
u2r_tab_v3 <- function(Ws, Wd, ladder) {
  steps <- ladder[ladder$rung %in% c("L", "S"), c("option", "against")]
  u2r_rbind(lapply(seq_len(nrow(steps)), function(k) u2r_rbind(lapply(U2R$main, function(s) {
    a <- steps$option[k]; b <- steps$against[k]
    x <- u2r_diff_one(Ws[[s]], s, "abm5", a, b); d <- u2r_diff_one(Wd[[s]], s, "det", a, b)
    res <- if (isTRUE(x$lo > 0)) { if (isTRUE(d$D > 0)) "agree" else "disagree" } else
      if (isTRUE(x$hi < 0)) { if (isTRUE(d$D < 0)) "agree" else "disagree" } else "interval holds 0"
    u2r_row(arm = a, ref = b, set = s, abm_D = x$D, abm_lo = x$lo, abm_hi = x$hi, det_D = d$D, result = res)
  }))))
}
u2r_tab_v2 <- function(D) {
  m <- D$mem[D$mem$timing %in% "yes", , drop = FALSE]
  out <- list()
  for (map in c("K0", "K0m")) for (label in c("log score", "W1")) {
    q <- if (label == "W1") "w1" else "log_score"
    x <- m[m$arm == map & m$engine %in% c("abm20first5", "abm20", "det"), , drop = FALSE]
    x$has <- x$valid %in% TRUE & x$status == "ok" & !(x$fm_ok %in% FALSE) & is.finite(x[[q]])
    ds <- u2r_radix(x$dataset_id[x$engine == "abm20"])
    d_days <- d_mean <- matrix(NA_real_, length(ds), 2L)
    for (i in seq_along(ds)) {
      y <- x[x$dataset_id == ds[i] & x$has, ]
      v <- lapply(c("abm20first5", "abm20", "det"), function(e) y[[q]][y$engine == e][match(U2R$days, y$horizon[y$engine == e])])
      k <- !is.na(v[[1L]]) & !is.na(v[[2L]]) & !is.na(v[[3L]])
      if (!any(k)) next
      for (j in 1:2) { z <- v[[j]][k] - v[[3L]][k]; d_days[i, j] <- mean(abs(z)); d_mean[i, j] <- abs(mean(z)) }
    }
    for (dn in c("days", "mean")) {
      z <- if (dn == "days") d_days else d_mean
      out <- c(out, list(u2r_row(map = map, quantity = label, distance = dn, n_data_sets = length(ds), n_complete = sum(!is.na(z[, 1L])),
                                 n_closer = sum(z[, 2L] < z[, 1L], na.rm = TRUE))))
    }
  }
  u2r_rbind(out)
}
u2r_status_of <- function(s) { x <- as.character(s$run_status); x[is.na(x) | x == ""] <- "no status"; x[!(s$completed %in% TRUE)] <- "absent"; x }
u2r_tab_counts <- function(D) {
  s <- D$state
  s$status <- u2r_status_of(s); s$message <- ifelse(is.na(s$message), "", as.character(s$message))
  k <- paste(s$set, s$arm, s$engine, s$status, s$message, sep = "\r")
  u2r_rbind(lapply(split(s, k), function(x) u2r_row(set = x$set[1L], arm = x$arm[1L], engine = x$engine[1L], status = x$status[1L],
                                                     message = x$message[1L], n = nrow(x), n_map_out = sum(x$n_map_out, na.rm = TRUE))))
}
u2r_tab_failures <- function(D) {
  s <- D$state[D$state$engine != "abm20first5", , drop = FALSE]     # the records planned
  s$failed <- !(s$completed %in% TRUE) | !(as.character(s$run_status) %in% c("ok", "partial"))
  s$notpos <- s$failed & grepl(U2R$level_msg, ifelse(is.na(s$message), "", s$message), fixed = TRUE)
  u2r_rbind(lapply(split(s, paste(s$arm, s$engine, sep = "\r")), function(x)
    u2r_row(arm = x$arm[1L], engine = x$engine[1L], n_planned = nrow(x), n_failed = sum(x$failed), n_not_positive = sum(x$notpos),
            n_other_failure = sum(x$failed & !x$notpos), above_5pct = if (mean(x$failed) > 0.05) "yes" else "no")))
}

# guardrail states that rest on an interval, of the two draws, joined on the keys of the rows
u2r_draw_guardrails <- function(g1, g2) {
  iv <- c("F-b log score", "F-c Fig. 2d above N")
  g1 <- g1[g1$id %in% iv, , drop = FALSE]; g2 <- g2[g2$id %in% iv, , drop = FALSE]
  key <- function(g) paste(g$arm, g$ref, g$set, g$id, sep = "\r")
  j <- match(key(g1), key(g2))
  d <- which(!is.na(j) & g1$state != g2$state[j])
  list(n_compared = sum(!is.na(j)), n_one_side = sum(is.na(j)) + sum(!key(g2) %in% key(g1)),
       differs = data.frame(g1[d, c("set", "arm", "ref", "id", "state"), drop = FALSE], other = g2$state[j[d]], stringsAsFactors = FALSE))
}

# ---- the check sheet (spec 9.1) ---------------------------------------------------------------------------
u2r_birth <- function(birth_rate, nodes) {
  if (length(birth_rate) == 1L) return(rep(unname(birth_rate), nrow(nodes)))
  if (!is.null(names(birth_rate))) return(unname(birth_rate[as.character(nodes$k)]))
  if (length(birth_rate) == nrow(nodes)) return(birth_rate)
  stop("birth_rate has an unknown shape", call. = FALSE)
}
u2r_cells_t <- function(nodes) rowSums(as.matrix(nodes[, grep("^cells_t[0-9]+$", names(nodes)), drop = FALSE]))
u2r_stratum <- function(nodes) {
  has <- u2r_cells_t(nodes) > 0
  ifelse(nodes$major %in% TRUE, "majors",
         ifelse(nodes$in_domain %in% TRUE, ifelse(has, "domain_with_cells", "domain_without_cells"),
                ifelse(has, "dropped", "outside_without_cells")))
}
u2r_wmean <- function(x, c) sum(c * x) / sum(c)
# w of every node for the three denominators
u2r_z_w <- function(b) {
  n <- b$nodes
  f <- n$mean_model; c0 <- n$cells_p0
  delta <- f - u2r_wmean(f, c0)
  s <- list(s_floor = sqrt(n$sd_model^2 + (0.009 * u2r_birth(b$birth_rate, n) * (1 + n$shell) / n$v)^2),
            s_model = n$sd_model, s_cal = n$sd_cal)
  lapply(s, function(se) { z <- abs(delta) / se; ifelse(delta == 0, 0, pmax(0, 1 - 2 / z^2)) })
}
u2r_z_one <- function(b, draws = NULL) {
  n <- b$nodes; st <- u2r_stratum(n); w <- u2r_z_w(b); c0 <- n$cells_p0
  share <- do.call(rbind, lapply(U2R$denoms, function(dn) do.call(rbind, lapply(c(U2R$strata, "all"), function(s) {
    k <- if (s == "all") rep(TRUE, nrow(n)) else st == s
    if (!any(k)) return(NULL)
    x <- w[[dn]][k]; cc <- c0[k]; has <- sum(cc) > 0
    cls <- list(x == 0, x > 0 & x < 0.9, x >= 0.9)
    cs <- vapply(cls, function(z) if (has) sum(cc[z %in% TRUE]) / sum(cc) else NA_real_, numeric(1L))
    ns <- vapply(cls, mean, numeric(1L))
    data.frame(denominator = dn, stratum = s, cells_w0 = cs[1L], cells_mid = cs[2L], cells_hi = cs[3L], node_w0 = ns[1L], node_mid = ns[2L], node_hi = ns[3L])
  }))))
  sdt <- NULL
  if (!is.null(draws)) {
    d <- as.matrix(draws$model) + b$F / n$v                       # a draw at the level mean_model
    d <- sweep(d, 2L, colSums(d * c0) / sum(c0), "-")             # each column minus its own start-weighted mean
    sdn <- apply(d, 1L, stats::sd)
    sdt <- do.call(rbind, lapply(U2R$strata, function(s) { k <- st == s; if (!any(k)) return(NULL); data.frame(stratum = s, sd_delta = mean(sdn[k]), s_model = mean(n$sd_model[k])) }))
  }
  list(share = share, sd = sdt)
}
# items: list of list(dataset_id, base, set, share, sd)
u2r_z_tables <- function(items) {
  tag <- function(x, d) if (is.null(d)) NULL else cbind(data.frame(set = x$set, base = x$base, dataset_id = x$dataset_id), d)
  S <- u2r_rbind(lapply(items, function(x) tag(x, x$share)))
  V <- u2r_rbind(lapply(items, function(x) tag(x, x$sd)))
  med <- function(x, base) { k <- is.finite(x); if (!any(k)) NA_real_ else stats::median(u2r_base_means(x[k], base[k])) }
  cols <- c("cells_w0", "cells_mid", "cells_hi", "node_w0", "node_mid", "node_hi")
  shares <- u2r_rbind(lapply(split(S, paste(S$set, S$denominator, S$stratum, sep = "\r")), function(x) {
    hc <- is.finite(x$cells_w0)
    out <- u2r_row(set = x$set[1L], denominator = x$denominator[1L], stratum = x$stratum[1L], n_data_sets_cells = sum(hc), n_data_sets_node = nrow(x),
                   n_base_cells = length(unique(x$base[hc])), n_base_node = length(unique(x$base)))
    for (cn in cols) out[[cn]] <- med(x[[cn]], x$base)
    out$read_nodes <- if (out$n_base_node >= U2R$min_base) "yes" else "no"
    out
  }))
  sd <- if (is.null(V)) NULL else u2r_rbind(lapply(split(V, paste(V$set, V$stratum, sep = "\r")), function(x)
    u2r_row(set = x$set[1L], stratum = x$stratum[1L], n_data_sets = nrow(x), n_base = length(unique(x$base)),
            sd_delta = med(x$sd_delta, x$base), s_model = med(x$s_model, x$base))))
  list(ua_z_shares = shares, ua_z_sd = sd, ua_z_rules = u2r_z_rules(shares))
}
u2r_z_rules <- function(sh) {
  get <- function(set, dn, s) sh[sh$set == set & sh$denominator == dn & sh$stratum == s, , drop = FALSE]
  yn <- function(x) if (x) "yes" else "no"
  out <- list()
  for (dn in c("s_floor", "s_model")) {
    neutral <- sapply(U2R$main, function(set) sapply(U2R$strata, function(s) {
      r <- get(set, dn, s)
      if (!nrow(r) || r$n_base_node < U2R$min_base) "not read" else yn(r$node_w0 >= 0.95)
    }))
    noeff <- sapply(U2R$main, function(set) {
      a <- get(set, dn, "all")
      if (!nrow(a) || a$n_base_cells < U2R$min_base) return("not read")
      un <- lapply(c("domain_without_cells", "outside_without_cells"), function(s) get(set, dn, s))
      read <- vapply(un, function(r) nrow(r) == 1L && r$n_base_node >= U2R$min_base, logical(1L))
      if (!any(read)) return("not read")
      yn(a$cells_hi >= 0.95 && all(vapply(un[read], function(r) r$node_hi >= 0.95, logical(1L))))
    })
    row <- function(rule, stratum, v) u2r_row(denominator = dn, rule = rule, stratum = stratum, pool3 = v[[1L]], stageC_old = v[[2L]], both = yn(all(v == "yes")))
    for (s in U2R$strata) out <- c(out, list(row("stratum at neutral", s, neutral[s, ])))
    out <- c(out, list(row("no effect", "-", noeff)))
  }
  u2r_rbind(out)
}

# whether rung Z runs (spec 9.1), from the rows of s_floor: skipped only if "no effect" holds in both main sets and no
# stratum is at neutral in both
u2r_rung_z <- function(rules) {
  r <- rules[rules$denominator == "s_floor", , drop = FALSE]
  ne <- r[r$rule == "no effect", ]; nt <- r[r$rule == "stratum at neutral", ]
  runs <- function(noeff, neutral) if (noeff == "yes" && !any(neutral == "yes")) "skipped" else "runs"
  c(pool3 = runs(ne$pool3, nt$pool3), stageC_old = runs(ne$stageC_old, nt$stageC_old), both = runs(ne$both, nt$both))
}

# ---- the layer below the units ----------------------------------------------------------------------------
u2r_log_score <- function(truth_on_U, q, S_size, truth_out, eps = 0.01) {
  q <- q[is.finite(q)]; q <- q / sum(q)
  qt <- unname(q[names(truth_on_U)]); qt[is.na(qt)] <- 0
  fl <- eps / S_size
  (sum(truth_on_U * log((1 - eps) * qt + fl)) + truth_out * log(fl)) / (sum(truth_on_U) + truth_out)
}
u2r_per_major_value <- function(majors, q, truth_on_U, truth_cells) {
  if (!length(majors)) return(NA_real_)
  q <- q / sum(q)
  get <- function(x) { v <- unname(x[majors]); v[is.na(v)] <- 0; v }
  mean(abs(get(q) - get(truth_on_U) / truth_cells))
}
u2r_coef <- function(trend, nchr) {
  pick <- function(n) { k <- intersect(n, names(trend)); if (!length(k)) stop("the trend has no field ", n[1L], call. = FALSE); unname(trend[[k[1L]]]) }
  b <- pick(c("coefficients", "coef", "coefficient", "beta")); x <- pick(c("centre", "center"))
  if (length(b) != 2L * nchr + 2L || length(x) != nchr) stop("the trend has an unexpected length", call. = FALSE)
  # intercept, group 1 (dosage), group 2 (curvature), shell
  list(b1 = b[1L + seq_len(nchr)], b2 = b[1L + nchr + seq_len(nchr)], x = x)
}
u2r_eta <- function(k, co) {
  cn <- matrix(as.numeric(unlist(strsplit(k, ".", fixed = TRUE))), nrow = length(k), byrow = TRUE)
  d <- sweep(cn, 2L, co$x, "-")
  as.vector(d %*% co$b1 + d^2 %*% co$b2)
}
# the fit's observed level on the log birth scale: element log_birth of `observed_level` (NULL or NA: the fit has none)
u2r_obs <- function(ol) {
  if (is.null(ol) || all(is.na(ol))) return(NA_real_)
  if (!"log_birth" %in% names(ol)) stop("observed_level has no element log_birth", call. = FALSE)
  unname(ol[["log_birth"]])
}
# the map of a method arm (or the common value of a level-neutral arm) from the bundle alone
u2r_map <- function(b, arm) {
  n <- b$nodes
  level <- if (arm %in% c("K0", "N-g0") || endsWith(arm, "-g0")) "g0" else "m"
  val <- if (level == "g0") n$mean_g0 else n$mean_model
  on <- n$on_rd %in% TRUE
  c0 <- n$cells_p0
  k <- as.character(n$k)
  ret <- function(map = NULL, outcome = "ok", constant = NA_real_) list(map = map, outcome = outcome, constant = constant)
  if (arm %in% c("N-g0", "N-gm")) {
    s <- on & c0 > 0
    if (!any(s)) return(ret(outcome = "no start cell on the map"))
    m <- u2r_wmean(val[s], c0[s])
    return(ret(outcome = if (m > 0) "ok" else U2R$level_msg, constant = m))
  }
  if (arm %in% c("K0", "K0m")) return(ret(data.frame(k = k[on], mean = val[on])))
  if (startsWith(arm, "F1a")) {
    s <- on & c0 > 0
    if (all(on)) return(ret(data.frame(k = k, mean = val)))
    if (!any(s)) return(ret(outcome = "no start cell on the map"))
    m <- u2r_wmean(val[s], c0[s])
    if (m <= 0) return(ret(outcome = U2R$level_msg, constant = m))
    val[!on] <- m
    return(ret(data.frame(k = k, mean = val), constant = m))
  }
  if (startsWith(arm, "F1b")) return(ret(data.frame(k = k, mean = val)))
  if (startsWith(arm, "F1c")) {
    D <- which(n$dropped %in% TRUE & n$on_p0 %in% TRUE & !on)
    ol <- u2r_obs(b$observed_level)
    if (length(D) > 1L && is.finite(ol)) {
      nchr <- length(strsplit(k[1L], ".", fixed = TRUE)[[1L]])
      eta <- u2r_eta(k[D], u2r_coef(b$trend, nchr))
      o <- eta - u2r_wmean(eta, c0[D])
      r <- (2 * n$self[D] - 1) * exp(ol + o) - b$F
      val[D] <- (r + (if (level == "g0") b$L else b$F)) / n$v[D]
    }
    return(ret(data.frame(k = k, mean = val)))
  }
  stop("no map from the bundle for arm ", arm, call. = FALSE)
}
u2r_x0 <- function(parent, map_k) {
  x <- stats::setNames(numeric(length(map_k)), map_k)
  h <- intersect(names(parent), map_k); x[h] <- parent[h]
  if (sum(x) <= 0) return(NULL)
  x / sum(x)
}
# K_h of a map (named values) for one day
u2r_kh <- function(values, ref_set, truth_on_U, truth_cells, day) {
  w <- unname(truth_on_U[names(values)]) / truth_cells
  s <- which(!is.na(w) & w > 0)
  f <- ref_set$fitness[match(names(values)[s], ref_set$karyotype)]
  fin <- is.finite(f)
  nof <- sum(!fin); s <- s[fin]; f <- f[fin]
  if (!length(s)) return(list(n_S = 0L, C = 0, Kh = NA_real_, Kh_eq = NA_real_, n_nofinite = nof))
  p <- w[s] / sum(w[s])
  kh <- function(v) { e <- v - f; a <- log(p) + day * e; m <- max(a); m + log(sum(exp(a - m))) - day * sum(p * e) }
  list(n_S = length(s), C = sum(w[s]), Kh = kh(unname(values[s])), Kh_eq = kh(rep(1, length(s))), n_nofinite = nof)
}
# the readings of `levels` for one data set (starting cells on R_d; nodes of R_d)
u2r_levels <- function(b, parent, ref_set) {
  n <- b$nodes; on <- n$on_rd %in% TRUE; c0 <- n$cells_p0; s <- on & c0 > 0
  r <- ref_set[is.finite(ref_set$fitness) & ref_set$viable %in% TRUE, , drop = FALSE]
  x <- parent[intersect(names(parent), r$karyotype)]
  f0 <- if (length(x) && sum(x) > 0) sum(x * r$fitness[match(names(x), r$karyotype)]) / sum(x) else NA_real_
  wm <- function(v) if (any(s)) u2r_wmean(v[s], c0[s]) else NA_real_
  c(ratio_g0 = wm(n$mean_g0) / f0, ratio_m = wm(n$mean_model) / f0, node_le0_g0 = mean(n$mean_g0[on] <= 0),
    cell_le0_g0 = wm(as.numeric(n$mean_g0 <= 0)), cell_gt1_g0 = wm(as.numeric(n$mean_g0 > 1)), cell_gt1_m = wm(as.numeric(n$mean_model > 1)))
}
# compare one quantity; NA on both sides is agreement
u2r_check <- function(quantity, mine, theirs, tol) {
  mine <- as.numeric(mine); theirs <- as.numeric(theirs)
  one <- sum(is.na(mine) != is.na(theirs))
  k <- !is.na(mine) & !is.na(theirs)
  d <- ifelse(mine[k] == theirs[k], 0, abs(mine[k] - theirs[k]))
  data.frame(quantity = quantity, n = sum(k), n_over = sum(d > tol), max_abs = if (any(k)) max(d) else 0, one_side = one)
}
u2r_check_named <- function(quantity, mine, theirs, tol) {
  k <- union(names(mine), names(theirs))
  r <- u2r_check(quantity, mine[k], theirs[k], tol)
  r
}
# one data set of the layer. B bundle, TG target, UR unit record, rec(arm, engine) -> forecast record or NULL
u2r_layer_one <- function(B, TG, UR, rec) {
  out <- list(); add <- function(x) out[[length(out) + 1L]] <<- x
  parent <- TG$parent
  mem <- as.data.frame(UR$members, stringsAsFactors = FALSE)
  majors <- if (is.null(B$nodes)) character(0) else as.character(B$nodes$k)[B$nodes$major %in% TRUE & B$nodes$cells_p0 > 0]
  if (!is.null(B$nodes)) {
    add(u2r_check("n_major", length(majors), UR$n_major, 0))
    add(u2r_check_named("parent_bundle", B$parent[B$parent > 0], parent[parent > 0], 1e-9))
  }
  maps <- list()
  combos <- unique(mem[, c("arm", "engine")])
  cache <- new.env()
  for (i in seq_len(nrow(combos))) {
    a <- as.character(combos$arm[i]); e <- as.character(combos$engine[i])
    m <- mem[mem$arm == a & mem$engine == e, , drop = FALSE]
    r <- rec(a, if (e == "abm20first5") "abm5" else e)
    if (is.null(r)) { if (any(m$status == "ok")) add(data.frame(quantity = paste0("record_missing:", e), n = 0L, n_over = 0L, max_abs = 0, one_side = 1L)); next }
    refarm <- a %in% c("N", "T", "N-g0", "N-gm")
    mine <- if (!refarm && !is.null(B$nodes)) u2r_map(B, a) else NULL
    if (!is.null(r$map)) {
      theirs <- stats::setNames(r$map$mean, as.character(r$map$k))
      if (!is.null(mine) && !is.null(mine$map)) add(u2r_check_named(paste0("map:", a), stats::setNames(mine$map$mean, mine$map$k), theirs, 1e-10))
      if (a %in% c("N-g0", "N-gm") && !is.null(B$nodes)) {
        v <- u2r_map(B, a)$constant
        add(u2r_check(paste0("common_value:", a), rep(v, length(theirs)), theirs, 1e-10))
      }
      x0 <- u2r_x0(parent, if (!is.null(mine) && !is.null(mine$map)) mine$map$k else names(theirs))
      if (!is.null(x0) && !is.null(r$x0)) {
        k <- union(names(x0), names(r$x0)); z <- function(y) { v <- unname(y[k]); v[is.na(v)] <- 0; v }
        add(u2r_check("x0", z(x0), z(r$x0), 1e-10))
      }
      if (e != "abm20first5" && is.null(maps[[a]])) maps[[a]] <- if (!is.null(mine) && !is.null(mine$map)) stats::setNames(mine$map$mean, mine$map$k) else theirs
    }
    map_k <- if (!is.null(mine) && !is.null(mine$map)) mine$map$k else if (!is.null(r$map)) as.character(r$map$k) else NULL
    outcome <- if (!is.null(B$nodes) && (startsWith(a, "F1a") || a %in% c("N-g0", "N-gm"))) u2r_map(B, a)$outcome else "ok"
    share <- if (is.null(map_k)) NA_real_ else sum(parent[intersect(names(parent), map_k)]) / sum(parent)
    for (j in seq_len(nrow(m))) {
      h <- as.character(m$horizon[j]); th <- TG$horizons[[h]]
      st <- unname(r$status[h]); q <- r$q[[h]]
      if (!identical(outcome, "ok") || is.null(th) || !isTRUE(th$scored_forecast) || !identical(as.character(st), "ok") || is.null(q) || !sum(q) > 0) {
        if (m$status[j] == "ok" && is.finite(m$log_score[j])) add(data.frame(quantity = "scored_only_in_unit_record", n = 0L, n_over = 0L, max_abs = 0, one_side = 1L))
        next
      }
      um <- fm_unit_measures(parent, th$draw, q, th$truth_on_U, th$truth_out_cells, th$S_size)
      add(u2r_check("log_score", u2r_log_score(th$truth_on_U, q, th$S_size, th$truth_out_cells), m$log_score[j], 1e-9))
      add(u2r_check("w1", um$wasserstein_pred, m$w1[j], 1e-9))
      add(u2r_check("pred0", um$pred0, m$pred0[j], 1e-9))
      add(u2r_check("d_base", um$base, m$d_base[j], 1e-9))
      add(u2r_check("per_major", u2r_per_major_value(majors, q, th$truth_on_U, th$truth_cells), m$per_major[j], 1e-9))
      add(u2r_check("start_share", share, m$start_share[j], 1e-9))
      if (e == "det" && !is.null(r$extra$lost)) add(u2r_check("lost", r$extra$lost[[h]], m$lost[j], 1e-9))
    }
  }
  # K_h and C from the maps
  if (!is.null(UR$kh)) {
    kh <- as.data.frame(UR$kh, stringsAsFactors = FALSE)
    on_rd <- if (is.null(B$nodes)) character(0) else as.character(B$nodes$k)[B$nodes$on_rd %in% TRUE]
    for (j in seq_len(nrow(kh))) {
      a <- as.character(kh$arm[j]); v <- maps[[a]]; h <- as.character(kh$horizon[j]); th <- TG$horizons[[h]]
      if (is.null(v) || is.null(th)) { add(data.frame(quantity = "kh_without_map", n = 0L, n_over = 0L, max_abs = 0, one_side = 1L)); next }
      if (kh$nodes[j] == "common") v <- v[names(v) %in% on_rd]
      if (kh$nodes[j] == "added") v <- v[!names(v) %in% on_rd]
      if (kh$version[j] == "clamp") v <- stats::setNames(pmax(v, 0), names(v))
      z <- u2r_kh(v, TG$ref_set, th$truth_on_U, th$truth_cells, as.numeric(h))
      add(u2r_check("kh_n_S", z$n_S, kh$n_S[j], 0))
      add(u2r_check("kh_n_nofinite", z$n_nofinite, kh$n_nofinite[j], 0))
      add(u2r_check("kh_C", z$C, kh$C[j], 1e-9))
      if (z$n_S >= 2L) { add(u2r_check("kh_Kh", z$Kh, kh$Kh[j], 1e-9)); add(u2r_check("kh_Kh_eq", z$Kh_eq, kh$Kh_eq[j], 1e-9)) }
    }
  }
  if (!is.null(B$nodes) && !is.null(UR$levels)) {
    l <- u2r_levels(B, parent, TG$ref_set)
    for (q in intersect(names(l), names(UR$levels))) add(u2r_check(paste0("levels:", q), l[[q]], UR$levels[[q]][1L], 1e-9))
  }
  do.call(rbind, out)
}
# the bundle part alone: maps, common values and starting shares of every record that is there
u2r_maps_one <- function(B, rec) {
  out <- list(); add <- function(x) out[[length(out) + 1L]] <<- x
  if (is.null(B$nodes)) return(NULL)
  parent <- B$parent
  for (a in U2R$arms) for (e in c("abm5", "det")) {
    r <- rec(a, e)
    if (is.null(r) || is.null(r$map)) next
    theirs <- stats::setNames(r$map$mean, as.character(r$map$k))
    mine <- if (a %in% c("N", "T", "N-g0", "N-gm")) NULL else u2r_map(B, a)
    if (!is.null(mine$map)) add(u2r_check_named(paste0("map:", a), stats::setNames(mine$map$mean, mine$map$k), theirs, 1e-10))
    if (a %in% c("N-g0", "N-gm")) add(u2r_check(paste0("common_value:", a), rep(u2r_map(B, a)$constant, length(theirs)), theirs, 1e-10))
    x0 <- u2r_x0(parent, if (!is.null(mine$map)) mine$map$k else names(theirs))
    if (!is.null(x0) && !is.null(r$x0)) {
      k <- union(names(x0), names(r$x0)); z <- function(y) { v <- unname(y[k]); v[is.na(v)] <- 0; v }
      add(u2r_check("x0", z(x0), z(r$x0), 1e-10))
    }
  }
  u2r_rbind(out)
}
u2r_layer_sum <- function(x) u2r_rbind(lapply(split(x, x$quantity), function(z)
  data.frame(quantity = z$quantity[1L], n = sum(z$n), n_over = sum(z$n_over), max_abs = max(z$max_abs), one_side = sum(z$one_side))))
u2r_layer_sample <- function(meta) {
  h <- vapply(paste0("UA|recompute2A|", meta$dataset_id), function(z) digest::digest(z, algo = "sha256", serialize = FALSE), "")
  unlist(lapply(U2R$sets, function(s) {
    k <- which(meta$set == s); k <- k[order(h[k], method = "radix")]
    meta$dataset_id[head(k, if (s %in% U2R$main) 20L else 10L)]
  }))
}

# ---- comparison with the scorer's tables -------------------------------------------------------------------
u2r_keys <- list(ua_ls = c("set", "engine", "arm"), ua_w1 = c("set", "engine", "arm"), ua_start_share = c("set", "engine", "arm"),
  ua_diff = c("set", "engine", "arm", "ref"), ua_fig2d = c("set", "engine", "arm", "ref"), ua_fig2d_by_day = c("set", "engine", "arm", "ref", "horizon"),
  ua_per_major = c("set", "engine", "arm", "ref"), ua_lost = c("set", "engine", "arm", "horizon"),
  ua_beside_design = c("set", "engine", "arm", "ref", "design_id"), ua_beside_bins = c("set", "engine", "arm", "bin"),
  ua_guardrails = c("arm", "ref", "set", "id"), ua_ladder = c("rung", "option", "against"), ua_v2_ls_w1 = c("map", "quantity", "distance"),
  ua_v3 = c("arm", "ref", "set"), ua_counts = c("set", "arm", "engine", "status", "message"), ua_failures = c("arm", "engine"),
  ua_levels = c("set", "design_id", "quantity"), ua_kh = c("set", "arm", "reading", "version", "nodes"),
  ua_z_shares = c("set", "denominator", "stratum"), ua_z_rules = c("denominator", "rule", "stratum"), ua_z_sd = c("set", "stratum"))
u2r_sheet_names <- c("ua_z_shares", "ua_z_rules", "ua_z_sd")
u2r_interval_cols <- c("lo", "hi", "g_lo", "g_hi", "ci_low", "ci_high", "Kh_lo", "Kh_hi", "abm_lo", "abm_hi")
u2r_skip_cols <- c("why", "decision")
u2r_norm_word <- function(col, x) {
  x <- trimws(as.character(x)); x[is.na(x) | x == "NA"] <- ""
  x <- sub(", size open$", "", x)
  x <- ifelse(toupper(x) == "TRUE", "yes", ifelse(toupper(x) == "FALSE", "no", x))
  if (startsWith(col, "guard_")) x <- sub("[^a-z].*$", "", x)
  if (col == "horizons") x <- vapply(regmatches(x, gregexpr("[0-9]+", x)), paste, "", collapse = ";")
  if (col == "quantity") { x <- tolower(x); x[x %in% c("ls", "logscore", "log score")] <- "log_score" }
  if (col == "result") x <- ifelse(grepl("disagree|opposite|other sign|differ|fail", x), "disagree",
                                   ifelse(grepl("holds 0|holds zero|not read|no sign|touches|not tested", x), "zero",
                                          ifelse(grepl("agree|same|pass", x), "agree", paste0("unrecognised:", nchar(x)))))
  x
}
u2r_compare_table <- function(name, mine, theirs) {
  keys <- u2r_keys[[name]]
  res <- data.frame(table = name, rows = 0L, max_value = 0, max_interval = 0, n_value_over = 0L, words_differ = 0L,
                    only_mine = 0L, only_theirs = 0L, columns_missing = 0L)
  if (is.null(mine)) mine <- theirs[0, , drop = FALSE]
  if (!all(keys %in% names(theirs))) { res$columns_missing <- sum(!keys %in% names(theirs)); res$only_mine <- nrow(mine); res$only_theirs <- nrow(theirs); return(res) }
  # the sheet's rule "no effect" is joined on the rule alone (its stratum may name unread strata)
  one_stratum <- function(d) { if (name == "ua_z_rules" && nrow(d)) d$stratum[d$rule == "no effect"] <- "-"; d }
  mine <- one_stratum(mine); theirs <- one_stratum(theirs)
  kf <- function(d) if (!nrow(d)) character(0) else do.call(paste, c(lapply(keys, function(k) u2r_norm_word(k, d[[k]])), sep = "\r"))
  a <- kf(mine); b <- kf(theirs)
  if (anyDuplicated(a) || anyDuplicated(b)) stop("duplicated keys in ", name, call. = FALSE)
  common <- intersect(a, b)
  res$rows <- length(common); res$only_mine <- length(setdiff(a, b)); res$only_theirs <- length(setdiff(b, a))
  mine <- mine[match(common, a), , drop = FALSE]; theirs <- theirs[match(common, b), , drop = FALSE]
  cols <- setdiff(names(mine), c(keys, u2r_skip_cols))
  res$columns_missing <- sum(!cols %in% names(theirs))
  num <- function(x) { x <- as.character(x); x[is.na(x) | x == ""] <- "NA"; suppressWarnings(as.numeric(x)) }
  isnum <- function(x) { y <- as.character(x); y <- y[!is.na(y) & !y %in% c("NA", "")]; !length(y) || !anyNA(suppressWarnings(as.numeric(y)[!y %in% "NaN"])) }
  for (cn in intersect(cols, names(theirs))) {
    x <- mine[[cn]]; y <- theirs[[cn]]
    if (!cn %in% c("horizons", "result") && isnum(x) && isnum(y)) {
      x <- num(x); y <- num(y)
      d <- ifelse(is.na(x) & is.na(y), 0, ifelse(is.na(x) | is.na(y), Inf, ifelse(x == y, 0, abs(x - y))))
      iv <- cn %in% u2r_interval_cols || (name == "ua_guardrails" && cn == "value")
      tol <- if (iv) 1e-9 else 1e-12
      if (length(d)) { if (iv) res$max_interval <- max(res$max_interval, d) else res$max_value <- max(res$max_value, d) }
      res$n_value_over <- res$n_value_over + sum(d > tol)
    } else res$words_differ <- res$words_differ + sum(u2r_norm_word(cn, x) != u2r_norm_word(cn, y))
  }
  res
}

# ---- files ------------------------------------------------------------------------------------------------
u2r_write <- function(x, dir, name) {
  if (is.null(x)) return(invisible(NULL))
  f <- file.path(dir, name)
  if (file.exists(f)) stop("refused: ", f, " exists", call. = FALSE)
  for (cn in names(x)) if (is.double(x[[cn]])) x[[cn]] <- ifelse(is.na(x[[cn]]), "NA", sprintf("%.17g", x[[cn]]))
  utils::write.table(x, f, sep = "\t", row.names = FALSE, quote = FALSE, na = "NA")
  invisible(f)
}
u2r_read_tsv <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA", check.names = FALSE)
# my tables of one name, over the parts
u2r_mine <- function(dir, name) {
  f <- sort(list.files(dir, pattern = paste0("^", name, "(__[^.]*)?\\.tsv$"), full.names = TRUE), method = "radix")
  u2r_rbind(lapply(f, u2r_read_tsv))
}
u2r_compare <- function(mine_dir, score_dir, sheet_dir, names_ = names(u2r_keys)) {
  out <- list()
  for (name in names_) {
    root <- if (name %in% u2r_sheet_names) sheet_dir else score_dir
    f <- file.path(if (name == "ua_kh") file.path(root, "kh") else root, paste0(name, ".tsv"))
    f <- f[file.exists(f)]
    mine <- u2r_mine(mine_dir, name)
    if (length(f) != 1L) { out <- c(out, list(data.frame(table = name, rows = NA, max_value = NA, max_interval = NA, n_value_over = NA, words_differ = NA,
                                                         only_mine = if (is.null(mine)) 0L else nrow(mine), only_theirs = NA, columns_missing = NA))); next }
    theirs <- u2r_read_tsv(f)
    out <- c(out, list(u2r_compare_table(name, mine, theirs)))
  }
  do.call(rbind, out)
}

# ---- setup and readers ------------------------------------------------------------------------------------
u2r_setup <- function(study) {
  Sys.setenv(KN_STUDY = study)
  list_file <- file.path(study, "results_local/ua/code/code_set_ua_s2a2_recompute_Ver7.txt")
  if (!file.exists(list_file)) stop("the code list is missing", call. = FALSE)
  suppressPackageStartupMessages(library(digest))
  l <- readLines(list_file, warn = FALSE)
  path <- sub("^[0-9a-f]{64} +", "", l); sha <- substr(l, 1L, 64L)
  for (i in seq_along(path)) if (!identical(digest::digest(file = file.path(study, path[i]), algo = "sha256"), sha[i])) stop("differs from the code list: ", path[i], call. = FALSE)
  if (!all(U2R$sourced %in% path)) stop("a sourced file is not in the code list", call. = FALSE)
  # sourced files of the gap experiment: the hash of its frozen list
  gap <- file.path(study, "results_local/l2d_gap/code_set_gap_v3.txt")
  if (!identical(digest::digest(file = gap, algo = "sha256"), "b2cc592b39c738cd036d0dc93852ce4e775c27be6cee3e8267c7a3131112bbf5")) stop("the gap code list differs from the pinned sha256", call. = FALSE)
  g <- readLines(gap, warn = FALSE); gp <- sub("^[0-9a-f]{64} +", "", g)
  for (f in intersect(U2R$sourced, gp)) if (!identical(digest::digest(file = file.path(study, f), algo = "sha256"), substr(g[match(f, gp)], 1L, 64L))) stop("differs from the gap code list: ", f, call. = FALSE)
  if (!requireNamespace("transport", quietly = TRUE)) stop("package transport is missing", call. = FALSE)
  source(file.path(study, "R/kn_boot_guard.R"), local = FALSE)
  for (f in setdiff(U2R$sourced, "R/kn_boot_guard.R")) sys.source(file.path(study, f), envir = globalenv())
  kl2g_guard(study)
  kn_split_guard_start()
  if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active", call. = FALSE)
  invisible(TRUE)
}
U2R$read <- new.env()
U2R$read$no_run_file <- 0L
# a record with its run file: checked by hash; without one: NULL for forecasts, read and counted otherwise
u2r_read_rec <- function(f, need_run = TRUE) {
  if (!file.exists(f)) return(NULL)
  if (file.exists(paste0(f, ".run.tsv"))) {
    if (!is.na(kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "result_sha256"))) return(kus_read_completed(f)$rec)
  }
  if (need_run) return(NULL)
  U2R$read$no_run_file <- U2R$read$no_run_file + 1L
  readRDS(f)
}
u2r_load_units <- function(study) {
  root <- file.path(study, U2R$label, "units_u1")
  f <- sort(list.files(root, pattern = "__ua_s2a_units\\.rds$", recursive = TRUE, full.names = TRUE), method = "radix")
  if (!length(f)) stop("no unit record", call. = FALSE)
  cf <- file.path(study, U2R$cells_file)
  if (!identical(kn_run2_sha256(cf), U2R$cells_sha)) stop("the cells file differs from its frozen sha256", call. = FALSE)
  cells <- u2r_cells_index(kl2g_read_plain(cf))
  recs <- lapply(f, u2r_read_rec, need_run = FALSE)
  names(recs) <- vapply(recs, function(r) as.character(r$dataset_id), "")
  list(recs = recs, cells = cells)
}
u2r_data <- function(study) { x <- u2r_load_units(study); u2r_prepare(x$recs, x$cells) }
u2r_Ws <- function(D, engine, sets = U2R$sets) lapply(stats::setNames(nm = sets), function(s) u2r_wide(D, s, engine))
u2r_bundle_file <- function(study, what, rate_id, ds) file.path(study, U2R$label, what, rate_id, paste0(ds, "__ua__", c(maps = "bundle", draws = "draws")[[what]], ".rds"))

# forecast record of an arm and engine for one task-table row
u2r_record_of <- function(study, row) function(arm, engine) {
  stored <- function(root, method, id, sha) kl2g_read_record(root, study, method, row$rate_id, id, row$dataset_id, sha)$rec
  one_glob <- function(dir) {
    f <- Sys.glob(file.path(dir, row$rate_id, paste0(row$dataset_id, "__*.rds")))
    if (length(f) > 1L) stop("two records of one data set in ", dir, call. = FALSE)
    if (length(f)) u2r_read_rec(f) else NULL
  }
  if (engine == "abm5") {
    if (arm == "K0") return(stored(row$k_root, "karst", row$k_id, row$k_sha))
    if (arm == "N") return(stored(row$n_root, "ref_neutral", row$n_id, row$n_sha))
    if (arm == "T") return(stored(row$t_root, "ref_true_landscape", row$t_id, row$t_sha))
    if (arm == "F1a-g0") return(one_glob(file.path(study, U2R$gap, "forecasts", "Kfill")))
    if (arm == "N-g0") return(one_glob(file.path(study, U2R$stage1, "forecasts", "Ng0")))
  }
  dir <- if (engine == "det") "det" else "forecasts"
  u2r_read_rec(file.path(study, U2R$label, dir, arm, row$rate_id, paste0(row$dataset_id, "__fc__ua__", arm, "__", engine, ".rds")))
}

# ---- main -------------------------------------------------------------------------------------------------
u2r_main <- function(args) {
  opt <- list(set = NA_character_, chunk = "1", of = "1", out = NA_character_, only = NA_character_)
  what <- args[1L]; i <- 2L
  while (i < length(args)) { n <- sub("^--", "", args[i]); if (!n %in% names(opt)) stop("unknown option ", args[i], call. = FALSE); opt[[n]] <- args[i + 1L]; i <- i + 2L }
  study <- normalizePath(getwd())
  u2r_setup(study)
  out <- if (is.na(opt$out)) file.path(study, U2R$label, "recompute_u1") else opt$out
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  set <- opt$set
  if (what %in% c("tables", "fig2d") && !set %in% U2R$sets) stop("--set", call. = FALSE)
  suf <- if (is.na(set)) "" else paste0("__", set)
  wr <- function(x, name, s = suf) u2r_write(x, out, paste0(name, s, ".tsv"))
  if (what == "setup") {
    cat("setup ok\n")
  } else if (what == "tables") {
    D <- u2r_data(study)
    res <- list()
    for (e in c("abm5", "det")) {
      W <- u2r_wide(D, set, e)
      res$ua_ls <- rbind(res$ua_ls, u2r_tab_value(W, set, e, "log_score", ""))
      res$ua_w1 <- rbind(res$ua_w1, u2r_tab_value(W, set, e, "w1", "|w1"))
      res$ua_start_share <- rbind(res$ua_start_share, u2r_tab_value(W, set, e, "start_share", "|start"))
      res$ua_diff <- rbind(res$ua_diff, u2r_tab_diff(W, set, e))
      res$ua_per_major <- rbind(res$ua_per_major, u2r_tab_per_major(W, set, e))
      b <- u2r_tab_beside(W, set, e)
      res$ua_beside_design <- rbind(res$ua_beside_design, b$design)
      res$ua_beside_bins <- rbind(res$ua_beside_bins, b$bins)
      if (e == "det") res$ua_lost <- u2r_tab_lost(W, set)
    }
    res$ua_levels <- u2r_tab_levels(D, set)
    res$ua_kh <- u2r_tab_kh(D, set)
    for (n in names(res)) wr(res[[n]], n)
    cat("tables written:", length(res), "; days with mixed `scored`:", D$split_scored, "\n")
  } else if (what == "fig2d") {
    D <- u2r_data(study)
    a <- u2r_tab_fig2d(u2r_wide(D, set, "abm5"), set, "abm5"); b <- u2r_tab_fig2d(u2r_wide(D, set, "det"), set, "det")
    wr(rbind(a$ua_fig2d, b$ua_fig2d), "ua_fig2d"); wr(rbind(a$ua_fig2d_by_day, b$ua_fig2d_by_day), "ua_fig2d_by_day")
    cat("fig2d written; units whose d_base differs between the two arms:", a$d_base_differs + b$d_base_differs, "\n")
  } else if (what == "cross") {
    D <- u2r_data(study)
    Ws <- u2r_Ws(D, "abm5"); Wd <- u2r_Ws(D, "det", U2R$main)
    G <- u2r_tab_guardrails(Ws)
    L <- u2r_tab_ladder(Ws, G)
    wr(G, "ua_guardrails"); wr(L, "ua_ladder"); wr(u2r_tab_v3(Ws, Wd, L), "ua_v3")
    wr(u2r_tab_v2(D), "ua_v2_ls_w1"); wr(u2r_tab_counts(D), "ua_counts"); wr(u2r_tab_failures(D), "ua_failures")
    cat("cross tables written\n")
  } else if (what == "draw") {
    D <- u2r_data(study)
    Ws <- u2r_Ws(D, "abm5")
    w1 <- u2r_rbind(lapply(U2R$main, function(s) u2r_tab_diff(Ws[[s]], s, "abm5")))
    w2 <- u2r_rbind(lapply(U2R$main, function(s) u2r_tab_diff(Ws[[s]], s, "abm5", u2r_idx_other)))
    k <- which(w1$word != w2$word)
    g <- u2r_draw_guardrails(u2r_tab_guardrails(Ws), u2r_tab_guardrails(Ws, u2r_idx_other))
    wr(cbind(w1[k, c("set", "arm", "ref", "word")], other = w2$word[k])[seq_along(k), ], "draw_words")
    wr(g$differs, "draw_guardrails")
    cat("another draw: words compared", nrow(w1), "depend on the draw", length(k), "; guardrail states compared", g$n_compared, "depend on the draw", nrow(g$differs),
        "; rows in one draw only", g$n_one_side, "\n")
  } else if (what == "sheet") {
    tasks <- kl2g_read_table(file.path(study, U2R$label, "tables", "tasks_ua_s2a_units.tsv"))
    if (anyDuplicated(tasks$dataset_id)) stop("the task table gives a data set twice", call. = FALSE)
    n_none <- 0L; n_missing <- 0L
    items <- lapply(seq_len(nrow(tasks)), function(j) {
      r <- tasks[j, , drop = FALSE]
      ds <- as.character(r$dataset_id)
      b <- u2r_read_rec(u2r_bundle_file(study, "maps", r$rate_id, ds), need_run = FALSE)
      if (is.null(b)) { n_missing <<- n_missing + 1L; return(NULL) }
      if (is.null(b$nodes)) { n_none <<- n_none + 1L; return(NULL) }
      d <- u2r_read_rec(u2r_bundle_file(study, "draws", r$rate_id, ds), need_run = FALSE)
      if (!is.null(d) && !identical(as.character(if (is.data.frame(d$nodes)) d$nodes$k else d$nodes), as.character(b$nodes$k))) stop("the draws have other nodes than the bundle", call. = FALSE)
      z <- u2r_z_one(b, d)
      list(dataset_id = ds, base = as.character(r$base_seed), set = as.character(r$pilot_set), share = z$share, sd = z$sd)
    })
    res <- u2r_z_tables(Filter(Negate(is.null), items))
    for (n in names(res)) wr(res[[n]], n)
    z <- u2r_rung_z(res$ua_z_rules)
    f <- file.path(out, "rung_z.txt"); if (file.exists(f)) stop("refused: ", f, " exists", call. = FALSE)
    writeLines(paste(names(z), z, sep = "\t"), f)
    cat("rung Z: computed\n")
    cat("sheet written; data sets without a bundle file:", n_missing, "; without nodes:", n_none, "\n")
  } else if (what == "maps") {
    tasks <- kl2g_read_table(file.path(study, U2R$label, "tables", "tasks_ua_s2a_units.tsv"))
    pick <- u2r_layer_sample(data.frame(dataset_id = tasks$dataset_id, set = tasks$pilot_set))
    pick <- pick[(seq_along(pick) - 1L) %% as.integer(opt$of) == as.integer(opt$chunk) - 1L]
    n_read <- 0L
    res <- lapply(pick, function(ds) {
      row <- tasks[tasks$dataset_id == ds, , drop = FALSE]
      B <- u2r_read_rec(u2r_bundle_file(study, "maps", row$rate_id, ds), need_run = FALSE)
      if (is.null(B)) return(data.frame(quantity = "no_bundle", n = 0L, n_over = 0L, max_abs = 0, one_side = 1L))
      rec <- u2r_record_of(study, row)
      u2r_maps_one(B, function(a, e) { r <- rec(a, e); if (!is.null(r)) n_read <<- n_read + 1L; r })
    })
    s <- u2r_layer_sum(u2r_rbind(res))
    u2r_write(s, out, paste0("layer__maps", opt$chunk, ".tsv"))
    cat("maps: data sets", length(pick), "; records read", n_read, "; values", sum(s$n), "; over tolerance", sum(s$n_over), "; one side only", sum(s$one_side), "\n")
  } else if (what == "layer") {
    x <- u2r_load_units(study)
    meta <- u2r_rbind(lapply(x$recs, function(r) data.frame(dataset_id = as.character(r$dataset_id), set = as.character(r$pilot_set))))
    pick <- u2r_layer_sample(meta)
    pick <- pick[(seq_along(pick) - 1L) %% as.integer(opt$of) == as.integer(opt$chunk) - 1L]
    tasks <- kl2g_read_table(file.path(study, U2R$label, "tables", "tasks_ua_s2a_units.tsv"))
    res <- lapply(pick, function(ds) {
      row <- tasks[tasks$dataset_id == ds, , drop = FALSE]
      if (nrow(row) != 1L) stop("the task table has no single row for a data set", call. = FALSE)
      UR <- x$recs[[ds]]
      B <- u2r_read_rec(u2r_bundle_file(study, "maps", row$rate_id, ds), need_run = FALSE)
      TG <- kus_read_target(study, row$target_root, row$rate_id, ds)$target
      if (is.null(B) || is.null(TG)) return(data.frame(quantity = if (is.null(B)) "no_bundle" else "no_target", n = 0L, n_over = 0L, max_abs = 0, one_side = 1L))
      u2r_layer_one(B, TG, UR, u2r_record_of(study, row))
    })
    s <- u2r_layer_sum(u2r_rbind(res))
    u2r_write(s, out, paste0("layer__", opt$chunk, ".tsv"))
    cat("layer: data sets", length(pick), "; values", sum(s$n), "; over tolerance", sum(s$n_over), "; one side only", sum(s$one_side), "\n")
  } else if (what == "compare") {
    r <- u2r_compare(out, file.path(study, U2R$label, "score"), file.path(study, U2R$label, "zsheet"),
                     if (identical(opt$only, "early")) u2r_sheet_names else names(u2r_keys))
    u2r_write(r, out, "compare.tsv")
    print(r, row.names = FALSE)
    l <- u2r_mine(out, "layer")
    if (!is.null(l)) {
      for (cn in c("n", "n_over", "max_abs", "one_side")) l[[cn]] <- as.numeric(l[[cn]])
      s <- u2r_layer_sum(l); u2r_write(s, out, "compare_layer.tsv"); cat("layer below the units:\n"); print(s, row.names = FALSE)
    }
    ok <- all(!is.na(r$rows)) && sum(r$n_value_over, r$words_differ, r$only_mine, r$only_theirs, r$columns_missing) == 0 &&
      !is.null(l) && sum(s$n_over, s$one_side) == 0
    cat(if (isTRUE(ok)) "agrees\n" else "does not agree\n")
  } else stop("unknown part: ", what, call. = FALSE)
  invisible(TRUE)
}

if (!nzchar(Sys.getenv("U2R_NO_MAIN")) && sys.nframe() == 0L) u2r_main(commandArgs(trailingOnly = TRUE))
