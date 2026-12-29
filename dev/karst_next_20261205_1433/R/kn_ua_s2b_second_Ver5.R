# Ver5 (briefs/UA_2B.1e_fix.md): from R/kn_ua_s2b_second_Ver4.R (sha256 411193c35ba6a263aa705a7f1f0be447848a1f277e67fe067a56a96612637c8a).
# Ver5: ua_no_distance and ua_close_pairs take the valid units of the arm at both rates (UA_2A.12 answers, 11).
# Ver4 (briefs/UA_2B.1d_fix.md): from R/kn_ua_s2b_second_Ver3.R (sha256 a4d5b07a1f70cbc01e9695c3b5a48d0af0f5f3466f470197a25e5ef7edc07d20).
# Ver4: ua_no_distance and ua_close_pairs cover both rates.
# Ver3 (briefs/UA_2B.1c_fix.md): from R/kn_ua_s2b_second_Ver2.R (sha256 dac341715c86d581dae0b3c1d1e00100bb6a30a3ed09e452e234a237e7b451cc).
# Ver3: references at the default rate come from the def_ columns; units --rate; compare needs both layer files; a part stops if its output exists.
# Ver2 (rulings of main, briefs/UA_2B.1b_answers.md, point 4): from R/kn_ua_s2b_second.R (sha256 dad563df0d7a93513ccd4fa7dd178142423b3b3366618a0a2644cecc84f86b1f).
# kn_ua_s2b_second.R -- line UA, stage 2B: the second program (check A5 and check B5). Written from design/D_UA_STAGE2B_r3.md
# (sha256 aa1c42a3...), D_UA_STAGE2A2_r4.md, D_UA_STAGE2A_r3.md, log/UA_2B.1_formats.md and briefs/UA_2A.12_formats.md and
# _answers.md only. No look into the scorer of stage 2B or 2A-2 or their libraries.
# The blocks marked "copied" come from R/kn_ua_2a2_second_Ver2.R
# (sha256 b568984ef060f6381324ed705e0d1d21d2d8ba0cb1c4f337b4e0542bdf7c967c); everything else is new here.
# Taken from the study: resample indices (fm_boot_indices), fm_w1, fm_cn, fm_on, kn_run2_seed, ke4_run_defect, guarded readers.
#
# usage (from the study folder):
#   kn_ua_s2b_second.R PART [--pilot] [--label L] [--tag u1] [--words new|old] [--alfak-key suffix|plain] [--out DIR] [--score DIR]
#   PART = setup | tables | units | compare; units also takes --rate true|default|both (default both)
# --pilot: the records of stage 2A-2 (338 pilot data sets), set names pilot_*. Without it: the held-out records of the label,
# only with the opening gate. compare reads the scorer's tables (--score) and prints counts and differences only.

U3 <- new.env()
U3$n_boot <- 10000L
U3$min_base <- 6L
U3$min_units <- 20L
U3$margin <- 0.10
U3$days <- c(11, 26, 70)
U3$engine <- "abm5"
U3$words <- "new"
U3$alfak_key <- "suffix"
U3$C <- c(C1 = "K0m", C2 = "F1b-m")
U3$arms_true <- c("K0", "N", "T", "K0m", "F1b-m")
U3$arms_def <- paste0(c("K0", "N", "K0m", "F1b-m"), "+default")
U3$old_arms <- c("K0", "N", "T", "K0m", "F1b-m")      # arms that stage 2A-1 had: old plain key UA|2A
U3$spec_sha <- "aa1c42a36090a7df00e9ab5226bb1d79c719ccb7c8bc1997046c08b93e65ddf3"
U3$label_pilot <- "results_hpc/ua/ua_s2a2_20261226"
U3$label1 <- "results_hpc/ua/ua_s2a_20261225"
U3$cells_file <- "results/qualification/truth_invalid_cells.tsv"
U3$cells_sha <- "cc84881a96a2258c1e7cf07b865ba5b0b3cd194c2b21b937bd51c259a5e19d6d"
U3$cells_label <- "truth-invalid at this design"
U3$level_msg <- "mean level not positive"
U3$dist <- c("d_true", "d_all", "d_own", "d_still", "d_true_own", "d_score")
U3$sourced <- c("R/kn_boot_guard.R", "R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_e4_lib.R", "R/kn_l2d_gap_lib.R",
                "R/kn_l2d_gap_io.R", "R/kn_ua_s1_lib.R", "R/kn_ua_s1_io.R", "R/kn_measures.R", "R/kn_forecast_measures.R")
U3$code_list <- "results_local/ua/code/code_set_ua_s2b_second_Ver5.txt"
U3$own_groups <- c("iso", "chr", "ctx")
U3$cpl_levels <- c("str", "m0p50", "m0p25", "p0p00", "p0p25")
U3$n_main <- c(635L, 843L, 82L, 126L)
u3_set_names <- function(pilot) {
  U3$pilot <- pilot
  U3$sets <- if (pilot) c("pilot_own_pool3", "pilot_cpl_old15", "pilot_bg-G", "pilot_bg-MG") else
    c("held_own_pool3", "held_cpl_old15", "all_bg-G", "all_bg-MG")
  U3$main <- U3$sets[1:2]
  U3$controls <- U3$sets[3:4]
}
u3_set_names(FALSE)

# ---- keys (spec part 3): the word UA|2B; in the old mode the words of 2A-2 ----------------------------------------------------
u3_old <- function(a, engine) a %in% U3$old_arms && engine == "abm5"
u3_tail <- function(set, engine, a, b) paste0(set, "|", engine, "|", a, if (!is.null(b)) paste0("-", b))
u3_k <- function(set, engine, a, b = NULL) {
  word <- if (U3$words == "new") "2B" else if (u3_old(a, engine) && (is.null(b) || u3_old(b, engine))) "2A" else "2A2"
  paste0("UA|", word, "|", u3_tail(set, engine, a, b))
}
u3_new <- function(set, engine, a, b = NULL) paste0("UA|", if (U3$words == "new") "2B" else "2A2", "|", u3_tail(set, engine, a, b))

# ---- copied: helpers, statistics, records, tables of one set ------------------------------------------------------------------
# ---- small helpers ----------------------------------------------------------------------------------------
u3_rbind <- function(x) {
  x <- Filter(function(z) !is.null(z) && nrow(z) > 0L, x)
  if (!length(x)) return(NULL)
  r <- do.call(rbind, x); rownames(r) <- NULL; r
}
u3_row <- function(...) data.frame(..., stringsAsFactors = FALSE, check.names = FALSE)
u3_radix <- function(x) sort(unique(as.character(x)), method = "radix")
u3_interval_of <- function(design_id) {
  ok <- grepl("^T2-i[1-3]-d[1-3]$", design_id)
  if (!all(ok)) stop("a design_id is not T2-i<1-3>-d<1-3>", call. = FALSE)
  U3$days[as.integer(substr(design_id, 5L, 5L))]
}

u3_bin <- function(day, interval) { r <- day / interval; ifelse(r < 1, "below1", ifelse(r <= 3, "1to3", "above3")) }
u3_nofit <- function(a) sub("\\+(default|balance_free)$", "", a)

u3_base_means <- function(x, base) {
  ids <- u3_radix(base)
  v <- vapply(split(x, factor(as.character(base), levels = ids)), mean, numeric(1L))
  stats::setNames(unname(v), ids)
}
u3_boot_median <- function(v, idx) {
  n <- ncol(idx); B <- nrow(idx)
  m <- v[idx]
  s <- matrix(m[order(rep(seq_len(B), n), m)], nrow = n)
  (s[(n + 1L) %/% 2L, ] + s[n %/% 2L + 1L, ]) / 2
}
u3_ci <- function(x) {
  x <- x[is.finite(x)]
  if (!length(x)) return(c(NA_real_, NA_real_))
  unname(stats::quantile(x, c((1 - 0.95) / 2, 1 - (1 - 0.95) / 2)))
}
u3_idx_main <- function(ids, key) fm_boot_indices(ids, key, U3$n_boot)$idx

u3_stat <- function(x, base, key, draw = u3_idx_main) {
  k <- length(x)
  if (!length(base)) return(list(n_base = 0L, value = rep(NA_real_, k), lo = rep(NA_real_, k), hi = rep(NA_real_, k)))
  means <- lapply(x, u3_base_means, base = base)
  ids <- names(means[[1L]]); n <- length(ids)
  value <- vapply(means, stats::median, numeric(1L))
  lo <- hi <- rep(NA_real_, k)
  if (n >= U3$min_base) {
    idx <- draw(ids, key)
    for (j in seq_len(k)) { q <- u3_ci(u3_boot_median(unname(means[[j]]), idx)); lo[j] <- q[1L]; hi[j] <- q[2L] }
  }
  list(n_base = n, value = unname(value), lo = lo, hi = hi)
}
u3_word <- function(D, lo, hi, gamma, g_lo, n_base) {
  if (n_base < U3$min_base) return("not read")
  m <- U3$margin * gamma
  room <- isTRUE(g_lo > 0)
  if (room && D > m && lo > 0) return("better")
  if (room && D < -m && hi < 0) return("worse")
  if (room && lo >= -m && hi <= m) return("no difference")
  if (isTRUE(lo > 0)) return("ahead, size open")
  if (isTRUE(hi < 0)) return("behind, size open")
  "not decided"
}
u3_spearman <- function(base, pred) {
  if (length(base) < 3L || all(base == base[1L])) return(NA_real_)
  if (all(pred == pred[1L])) return(0)
  stats::cor(rank(base), rank(pred))
}

u3_signal <- function(base, day, terms, key, rule = "new", draw = u3_idx_main) {
  ok <- rep(TRUE, length(base))
  for (t in terms) ok <- ok & is.finite(t$x) & is.finite(t$p)
  base <- as.character(base)[ok]; day <- day[ok]
  terms <- lapply(terms, function(t) list(x = t$x[ok], p = t$p[ok], sign = t$sign))
  out <- list(n_units = length(base), n_base = length(unique(base)), estimate = NA_real_, lo = NA_real_, hi = NA_real_,
              status = "not read", horizons = "", days = NULL)
  if (!length(base)) return(out)
  days <- sort(unique(day))
  tab <- lapply(days, function(d) {
    r <- which(day == d)
    list(horizon = d, n_units = length(r), rho = vapply(terms, function(t) u3_spearman(t$x[r], t$p[r]), numeric(1L)))
  })
  names(tab) <- as.character(days)
  out$days <- tab
  keep <- if (rule == "new") U3$days else days[vapply(tab, function(z) z$n_units, 0L) >= U3$min_units]
  out$horizons <- paste(keep, collapse = ";")
  enough <- if (rule == "new") all(vapply(U3$days, function(d) sum(day == d) >= U3$min_units, logical(1L))) else length(keep) > 0L
  if (rule == "new" && (!enough || out$n_base < U3$min_base)) return(out)
  sg <- vapply(terms, function(t) t$sign, numeric(1L))
  est <- if (length(keep)) mean(vapply(as.character(keep), function(d) sum(sg * tab[[d]]$rho), numeric(1L))) else NA_real_
  out$estimate <- est
  if (!is.finite(est) || out$n_base < U3$min_base || !length(keep)) return(out)
  ids <- u3_radix(base)
  idx <- draw(ids, key)
  rows <- lapply(keep, function(d) { j <- which(day == d); split(j, factor(base[j], levels = ids)) })
  xs <- lapply(terms, `[[`, "x"); ps <- lapply(terms, `[[`, "p"); nk <- length(terms); nh <- length(rows)
  boot <- apply(idx, 1L, function(ix) {
    s <- 0
    for (h in seq_len(nh)) {
      r <- unlist(rows[[h]][ix], use.names = FALSE)
      for (k in seq_len(nk)) s <- s + sg[k] * u3_spearman(xs[[k]][r], ps[[k]][r])
    }
    s / nh
  })
  q <- u3_ci(boot); out$lo <- q[1L]; out$hi <- q[2L]; out$status <- "ok"
  out
}

u3_cells_index <- function(cells) {
  cells <- cells[cells$rate_set == "main" & cells$measure %in% paste0("forecast_h", 1:3), , drop = FALSE]
  k <- paste(cells$condition_id, cells$design_id, cells$generator, cells$measure, sep = "\r")
  stats::setNames(as.character(cells$label), k)
}
u3_truth_valid <- function(rec, cells) {
  vapply(seq_along(U3$days), function(j) {
    tv <- rec$truth_valid
    if (!is.null(tv)) {
      v <- unname(tv[as.character(U3$days[j])])
      if (length(v) == 1L && !is.na(v)) return(isTRUE(as.logical(v)))
    }
    k <- paste(rec$condition_id, rec$design_id, rec$generator, paste0("forecast_h", j), sep = "\r")
    if (!k %in% names(cells)) stop("a unit has no row in the cells file", call. = FALSE)
    !identical(unname(cells[k]), U3$cells_label)
  }, logical(1L))
}
u3_counts_score <- function(status, log_score, fm_ok) status %in% "ok" & is.finite(log_score) & !(fm_ok %in% FALSE)

u3_prepare_one <- function(r, cells) {
  one <- function(n) { v <- r[[n]]; if (is.null(v) || !length(v)) NA else v[[1L]] }
  meta <- data.frame(dataset_id = as.character(r$dataset_id), base = as.character(one("base_seed")),
                     set = as.character(one("pilot_set")), design_id = as.character(one("design_id")),
                     rate_id = as.character(one("rate_id")), n_major = as.numeric(one("n_major")),
                     land_valid = isTRUE(as.logical(one("land_valid"))), stringsAsFactors = FALSE)
  add <- function(d) if (is.null(d) || !nrow(d)) NULL else
    cbind(meta[rep(1L, nrow(d)), ], d[, setdiff(names(d), names(meta)), drop = FALSE], row.names = NULL)
  df <- function(x) if (is.null(x)) NULL else as.data.frame(x, stringsAsFactors = FALSE)
  m <- df(r$members)
  m$arm <- as.character(m$arm); m$engine <- as.character(m$engine); m$status <- as.character(m$status)
  if (anyDuplicated(paste(m$arm, m$engine, m$horizon))) stop("two member rows of one arm, engine and day", call. = FALSE)
  for (cn in c(U3$dist, "per_major", "start_share", "lost")) if (is.null(m[[cn]])) m[[cn]] <- NA_real_
  tv <- u3_truth_valid(r, cells)
  sc <- vapply(U3$days, function(d) any(m$scored[m$horizon == d] %in% TRUE), logical(1L))
  m$valid <- (tv & sc)[match(m$horizon, U3$days)]
  m$cnt <- u3_counts_score(m$status, m$log_score, m$fm_ok)
  st <- df(r$state)
  if (!is.null(st)) { st$arm <- as.character(st$arm); st$engine <- as.character(st$engine) }
  list(meta = meta, mem = add(m), state = add(st), kh = add(df(r$kh)), fa = add(df(r$fa)), map_acc = add(df(r$map_acc)))
}
u3_prepare <- function(records, cells) {
  p <- lapply(records, u3_prepare_one, cells = cells)
  D <- lapply(stats::setNames(nm = c("meta", "mem", "state", "kh", "fa", "map_acc")), function(n) u3_rbind(lapply(p, `[[`, n)))
  if (anyDuplicated(D$meta$dataset_id)) stop("a data set stands twice in the unit records", call. = FALSE)
  D
}

# valid units of an arm: the valid units for which it has a row in members
u3_valid_of <- function(W, a) W$units$valid %in% TRUE & W$A[[a]]$has
# arms whose distances are missing for more than 5% of the valid units on any day
u3_bad_arms <- function(W) {
  if (is.null(W$units)) return(character(0))
  W$arms[vapply(W$arms, function(a) {
    s <- W$A[[a]]
    miss <- s$cnt & !(is.finite(s$d_true) & is.finite(s$d_all) & is.finite(s$d_own) & is.finite(s$d_still) & is.finite(s$d_true_own))
    any(vapply(U3$days, function(d) {
      v <- u3_valid_of(W, a) & W$units$horizon == d
      any(v) && 100 * sum(miss[v]) > 5 * sum(v)
    }, logical(1L)))
  }, logical(1L))]
}

u3_tab_value <- function(W, column, tag, refk) {
  u3_rbind(lapply(W$arms, function(a) {
    i <- u3_comp(W, c(a, refk))
    x <- if (length(i)) W$A[[a]][[column]][i] else numeric(0)
    k <- is.finite(x); i <- i[k]; x <- x[k]
    s <- u3_stat(list(x), W$units$base[i], paste0(u3_k(W$set, W$engine, a), tag))
    u3_row(set = W$set, engine = W$engine, arm = a, n_units = length(i), n_base = s$n_base, value = s$value, lo = s$lo, hi = s$hi)
  }))
}
# difference of the log score (column), with the possible gain T - ref
u3_diff_one <- function(W, a, b, i = u3_comp(W, c(a, b)), key = u3_k(W$set, W$engine, a, b), draw = u3_idx_main) {
  d <- g <- numeric(0)
  T_ <- if ("T" %in% u3_refs(W) && "T" %in% W$arms) "T" else NULL
  if (length(i)) {
    d <- W$A[[a]]$log_score[i] - W$A[[b]]$log_score[i]
    g <- if (!is.null(T_)) W$A[[T_]]$log_score[i] - W$A[[b]]$log_score[i] else rep(NA_real_, length(i))
  }
  s <- u3_stat(if (is.null(T_) && length(i)) list(d) else list(d, g), W$units$base[i], key, draw)
  if (length(s$value) < 2L) { s$value[2L] <- NA_real_; s$lo[2L] <- NA_real_; s$hi[2L] <- NA_real_ }
  w <- u3_word(s$value[1L], s$lo[1L], s$hi[1L], s$value[2L], s$lo[2L], s$n_base)
  u3_row(set = W$set, engine = W$engine, arm = a, ref = b, n_units = length(i), n_base = s$n_base, D = s$value[1L], lo = s$lo[1L],
         hi = s$hi[1L], gamma = s$value[2L], g_lo = s$lo[2L], g_hi = s$hi[2L], word = w,
         why = if (w == "not read") sprintf("%d bases", s$n_base) else "")
}

u3_per_major_one <- function(W, a, b) {
  i <- u3_comp(W, c(a, b))
  nwo <- if (length(i)) length(unique(W$units$dataset_id[i][W$units$n_major[i] %in% 0])) else 0L
  if (length(i)) i <- i[is.finite(W$A[[a]]$per_major[i]) & is.finite(W$A[[b]]$per_major[i])]
  if (!length(i)) return(u3_row(set = W$set, engine = W$engine, arm = a, ref = b, n_units = 0L, n_base = 0L, arm_median = NA_real_,
                                ref_median = NA_real_, ratio = NA_real_, n_data_sets_without_major = nwo))
  base <- W$units$base[i]
  am <- stats::median(u3_base_means(W$A[[a]]$per_major[i], base)); rm_ <- stats::median(u3_base_means(W$A[[b]]$per_major[i], base))
  u3_row(set = W$set, engine = W$engine, arm = a, ref = b, n_units = length(i), n_base = length(unique(base)), arm_median = am,
         ref_median = rm_, ratio = am / rm_, n_data_sets_without_major = nwo)
}

u3_tab_beside <- function(W) {
  refs <- u3_refs(W); k0 <- refs[1L]
  one <- function(a, by) {
    i <- u3_comp(W, c(a, k0))
    if (!length(i)) return(NULL)
    u3_rbind(lapply(u3_radix(W$units[[by]][i]), function(g) {
      j <- i[W$units[[by]][i] == g]
      s <- u3_stat(list(W$A[[a]]$log_score[j] - W$A[[k0]]$log_score[j]), W$units$base[j], paste0(u3_k(W$set, W$engine, a), "|", g))
      u3_row(set = W$set, engine = W$engine, arm = a, ref = k0, group = g, n_units = length(j), n_base = s$n_base, value = s$value, lo = s$lo, hi = s$hi)
    }))
  }
  design <- u3_rbind(lapply(setdiff(W$arms, refs), one, by = "design_id"))
  bins <- u3_rbind(lapply(setdiff(W$arms, refs), one, by = "bin"))
  if (!is.null(design)) names(design)[names(design) == "group"] <- "design_id"
  if (!is.null(bins)) { names(bins)[names(bins) == "group"] <- "bin"; bins$ref <- NULL }
  list(ua_beside_design = design, ua_beside_bins = bins)
}

u3_sel_row <- function(W, a, ref, kind, s) u3_row(set = W$set, engine = W$engine, arm = a, ref = ref, kind = kind,
  n_units = s$n_units, n_base = s$n_base, estimate = if (s$status == "ok") s$estimate else NA_real_, lo = s$lo, hi = s$hi, status = s$status)
u3_not_read <- function(s) { s$status <- "not read"; s$estimate <- s$lo <- s$hi <- NA_real_; s }
# signal from the own start: one arm (b NULL) or a difference, on units i
u3_own <- function(W, a, b = NULL, i = u3_comp(W, c(a, if (is.null(b)) u3_refs(W)[1L] else b)), key, draw = u3_idx_main) {
  A <- W$A[[a]]
  terms <- list(list(x = A$d_true[i], p = A$d_own[i], sign = 1))
  if (!is.null(b)) terms <- c(terms, list(list(x = A$d_true[i], p = W$A[[b]]$d_own[i], sign = -1)))
  u3_signal(W$units$base[i], W$units$horizon[i], terms, key, "new", draw)
}

u3_byday <- function(W, a, b, i) {
  A <- W$A[[a]]
  ok <- is.finite(A$d_true[i]) & is.finite(A$d_own[i]) & is.finite(A$d_all[i])
  if (!is.null(b)) ok <- ok & is.finite(W$A[[b]]$d_own[i]) & is.finite(W$A[[b]]$d_all[i])
  i <- i[ok]
  u3_rbind(lapply(U3$days, function(h) {
    r <- i[W$units$horizon[i] == h]
    v <- function(col, arm) u3_spearman(A$d_true[r], W$A[[arm]][[col]][r])
    own <- v("d_own", a); all_ <- v("d_all", a)
    if (!is.null(b)) { own <- own - v("d_own", b); all_ <- all_ - v("d_all", b) }
    u3_row(set = W$set, engine = W$engine, arm = a, ref = if (is.null(b)) "-" else b, horizon = h, n_units = length(r), own = own, all = all_)
  }))
}

u3_d_i_one <- function(W, a, N_, i, units, reading, bad, draw = u3_idx_main) {
  A <- W$A[[a]]
  if (reading == "D") {
    terms <- list(list(x = A$d_true[i], p = A$d_all[i], sign = 1), list(x = A$d_true[i], p = A$d_still[i], sign = -1))
    key <- paste0(u3_new(W$set, W$engine, a), "|sel:D"); used <- a
  } else {
    terms <- list(list(x = A$d_true_own[i], p = A$d_own[i], sign = 1), list(x = A$d_true[i], p = W$A[[N_]]$d_all[i], sign = -1))
    key <- paste0(u3_new(W$set, W$engine, a, N_), "|sel:I"); used <- c(a, N_)
  }
  s <- u3_signal(W$units$base[i], W$units$horizon[i], terms, key, "new", draw)
  if (any(used %in% bad)) s <- u3_not_read(s)
  u3_row(set = W$set, engine = W$engine, arm = a, reading = reading, units = units, n_units = s$n_units, n_base = s$n_base,
         estimate = if (s$status == "ok") s$estimate else NA_real_, lo = s$lo, hi = s$hi, status = s$status)
}

u3_guard52_one <- function(W, C, i, bad, draw = u3_idx_main) {
  refs <- u3_refs(W); K0_ <- refs[1L]; N_ <- refs[2L]
  get <- function(b) {
    s <- u3_own(W, C, b, i, paste0(u3_new(W$set, W$engine, C, b), "|sel"), draw)
    if (C %in% bad || b %in% bad) s <- u3_not_read(s)
    s
  }
  n <- get(N_); k <- get(K0_)
  p1 <- if (n$status != "ok") "cannot be read" else if (isTRUE(n$lo > 0)) "met" else "not met"
  p2 <- if (k$status != "ok") "cannot be read" else if (isTRUE(k$hi < 0) && isTRUE(k$estimate < -0.03)) "broken" else "not broken"
  state <- if (p1 == "cannot be read" || p2 == "cannot be read") "cannot be read" else if (p1 == "not met" || p2 == "broken") "broken" else "holds"
  v <- function(s, f) if (s$status == "ok") s[[f]] else NA_real_
  hangs <- any(abs(c(n$lo, n$hi, k$lo, k$hi)) <= 0.01, na.rm = TRUE)
  u3_row(set = W$set, engine = W$engine, C = C, n_units = n$n_units, n_base = n$n_base,
         minus_N = v(n, "estimate"), minus_N_lo = n$lo, minus_N_hi = n$hi,
         minus_K0 = v(k, "estimate"), minus_K0_lo = k$lo, minus_K0_hi = k$hi,
         part1 = p1, part2 = p2, state = state, hangs = if (hangs) "hangs on the resampling" else "", note = "")
}
# one row of ua_sel on the units of 5.2
u3_sel52 <- function(W, a, b, i, bad, draw = u3_idx_main) {
  s <- u3_own(W, a, b, i, paste0(u3_new(W$set, W$engine, a, b), "|sel52"), draw)
  if (a %in% bad || b %in% bad) s <- u3_not_read(s)
  u3_sel_row(W, a, b, "difference on the units of 5.2", s)
}

u3_tab_kh <- function(D, set, Ws) {
  kh <- D$kh[D$kh$set %in% set, , drop = FALSE]
  if (is.null(kh) || !nrow(kh)) return(NULL)
  kh$arm <- as.character(kh$arm)
  uk <- function(x, y) paste(x, y, sep = "\r")
  out <- list()
  for (a in u3_radix(kh$arm)) {
    w <- if (a %in% Ws$abm5$arms) Ws$abm5 else Ws$det
    if (!a %in% w$arms) next
    k0arm <- u3_refs(w)[1L]
    k0 <- kh[kh$arm == k0arm & kh$nodes == "all" & kh$version == "map", ]
    k0n <- stats::setNames(k0$n_S, uk(k0$dataset_id, k0$horizon))
    i <- u3_comp(w, c(a, k0arm))
    units <- w$units[i, , drop = FALSE]
    ka <- kh[kh$arm == a, , drop = FALSE]
    for (ver in intersect(c("map", "clamp"), ka$version)) for (nd in intersect(c("all", "common", "added"), ka$nodes)) {
      x <- ka[ka$version == ver & ka$nodes == nd, , drop = FALSE]
      j <- match(uk(units$dataset_id, units$horizon), uk(x$dataset_id, x$horizon))
      un <- units[!is.na(j), , drop = FALSE]; x <- x[j[!is.na(j)], , drop = FALSE]
      if (!nrow(x)) next
      n0 <- unname(k0n[uk(x$dataset_id, x$horizon)])
      few <- is.na(n0) | n0 < 2 | is.na(x$n_S) | x$n_S < 2
      readings <- c(stats::setNames(lapply(U3$days, function(d) un$horizon == d), paste0("day", U3$days)),
                    stats::setNames(lapply(c("below1", "1to3", "above3"), function(b) un$bin == b), paste0("bin:", c("below1", "1to3", "above3"))))
      for (rd in names(readings)) {
        s <- which(readings[[rd]])
        if (!length(s)) next
        v <- s[!few[s] & is.finite(x$Kh[s])]
        ve <- s[!few[s] & is.finite(x$Kh_eq[s])]
        vc <- s[is.finite(x$C[s])]
        med <- function(z, ix) if (length(ix)) stats::median(u3_base_means(z[ix], un$base[ix])) else NA_real_
        pre <- if (U3$words == "new") "UA|2B|Kh|" else if (a %in% U3$old_arms) "UA|2A|Kh|" else "UA|2A2|Kh|"
        st <- u3_stat(list(x$Kh[v]), un$base[v], paste0(pre, set, "|", a, "|", rd, "|", ver, "|", nd))
        ratio <- NA_real_
        both <- intersect(v, ve)
        if (length(both)) {
          r <- u3_base_means(x$Kh[both], un$base[both]) / u3_base_means(x$Kh_eq[both], un$base[both])
          r <- r[is.finite(r)]; if (length(r)) ratio <- stats::median(r)
        }
        out <- c(out, list(u3_row(set = set, arm = a, reading = rd, version = ver, nodes = nd, n_units = length(v), n_base = st$n_base,
          n_units_few = sum(few[s]), Kh = st$value, Kh_lo = st$lo, Kh_hi = st$hi, Kh_eq = med(x$Kh_eq, ve),
          ratio = ratio, C = med(x$C, vc), n_nofinite = sum(x$n_nofinite[s], na.rm = TRUE))))
      }
    }
  }
  u3_rbind(out)
}
u3_tab_counts <- function(D) {
  s <- D$state
  x <- as.character(s$run_status); x[is.na(x) | x == ""] <- "no status"; x[!(s$completed %in% TRUE)] <- "absent"
  s$status <- x; s$message <- ifelse(is.na(s$message), "", as.character(s$message))
  k <- paste(s$set, s$arm, s$engine, s$status, s$message, sep = "\r")
  u3_rbind(lapply(split(s, k), function(x) u3_row(set = x$set[1L], arm = x$arm[1L], engine = x$engine[1L], status = x$status[1L],
    message = x$message[1L], n = nrow(x), n_map_out = sum(x$n_map_out, na.rm = TRUE))))
}
u3_tab_failures <- function(D) {
  s <- D$state[D$state$engine != "abm20first5", , drop = FALSE]
  s$failed <- !(s$completed %in% TRUE) | !(as.character(s$run_status) %in% c("ok", "partial"))
  s$notpos <- s$failed & grepl(U3$level_msg, ifelse(is.na(s$message), "", s$message), fixed = TRUE)
  u3_rbind(lapply(split(s, paste(s$arm, s$engine, sep = "\r")), function(x)
    u3_row(arm = x$arm[1L], engine = x$engine[1L], n_planned = nrow(x), n_failed = sum(x$failed), n_not_positive = sum(x$notpos),
           above_5pct = if (100 * sum(x$failed) > 5 * nrow(x)) "yes" else "no")))
}
# units of one arm and day for ua_no_distance and ua_close_pairs, at both rates: every valid unit for which the arm has a row in
# members, with or without a score (UA_2A.12 answers, 11; ruling of UA_2B.1e)
u3_units_day <- function(W, a, d) u3_valid_of(W, a) & W$units$horizon == d
u3_tab_no_distance <- function(W) {
  u3_rbind(lapply(W$arms, function(a) u3_rbind(lapply(U3$days, function(d) {
    s <- W$A[[a]]
    v <- u3_units_day(W, a, d)
    if (!any(v)) return(NULL)
    miss <- v & s$cnt & !(is.finite(s$d_true) & is.finite(s$d_all) & is.finite(s$d_own) & is.finite(s$d_still) & is.finite(s$d_true_own))
    u3_row(set = W$set, engine = W$engine, arm = a, horizon = d, n_valid = sum(v), n_score_no_distance = sum(miss),
           share = sum(miss) / sum(v), above_5pct = if (100 * sum(miss) > 5 * sum(v)) "yes" else "no", message = "")
  }))))
}
u3_close <- function(x) {
  x <- sort(x[is.finite(x)])
  if (length(x) < 2L) return(0)
  j <- findInterval(x + 1e-6, x, left.open = TRUE)
  sum(pmax(j - seq_along(x), 0))
}
u3_tab_close <- function(W) {
  u3_rbind(lapply(W$arms, function(a) u3_rbind(lapply(U3$days, function(d) {
    s <- W$A[[a]]
    r <- which(u3_units_day(W, a, d))
    if (!length(r)) return(NULL)
    u3_row(set = W$set, engine = W$engine, arm = a, horizon = d, n_data_sets = length(r), pairs_all = u3_close(s$d_all[r]),
           pairs_own = u3_close(s$d_own[r]))
  }))))
}

u3_x0 <- function(parent, map_k) {
  x <- stats::setNames(numeric(length(map_k)), map_k)
  h <- intersect(names(parent), map_k); x[h] <- parent[h]
  if (sum(x) <= 0) return(NULL)
  x / sum(x)
}

u3_log_score <- function(truth_on_U, q, S_size, truth_out, eps = 0.01) {
  q <- q[is.finite(q)]; q <- q / sum(q)
  qt <- unname(q[names(truth_on_U)]); qt[is.na(qt)] <- 0
  fl <- eps / S_size
  (sum(truth_on_U * log((1 - eps) * qt + fl)) + truth_out * log(fl)) / (sum(truth_on_U) + truth_out)
}
u3_per_major_value <- function(majors, q, truth_on_U, truth_cells) {
  if (!length(majors)) return(NA_real_)
  q <- q / sum(q)
  get <- function(x) { v <- unname(x[majors]); v[is.na(v)] <- 0; v }
  mean(abs(get(q) - get(truth_on_U) / truth_cells))
}

u3_w1 <- function(a, b, ds, h, arm, engine, quantity) {
  a <- a[a > 0]; b <- b[b > 0]                      # as in the record, not divided by the sum (fm_w1 does that)
  ks <- sort(unique(c(names(a), names(b))), method = "radix")
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv()) else NULL
  kind <- RNGkind()
  on.exit({
    do.call(RNGkind, as.list(kind))
    if (had) assign(".Random.seed", old, envir = globalenv()) else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv())
  })
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(kn_run2_seed(paste0("UA|w1|", ds, "|", h, "|", arm, "|", engine, "|", quantity)))
  fm_w1(fm_cn(ks), fm_on(a, ks), fm_on(b, ks))
}
# the six distances of one arm and day. x_all: all starting cells; x0: the arm's start; q: forecast; p: true population (draw)
u3_dist <- function(x_all, x0, q, p, ds, h, arm, engine) {
  a <- u3_nofit(arm)
  x_all <- x_all[x_all > 0]; x0 <- x0[x0 > 0]; q <- q[q > 0]; p <- p[p > 0]
  full <- all(names(x_all) %in% names(x0))
  d_true <- u3_w1(p, x_all, ds, h, "-", "-", "true")
  d_all <- u3_w1(x_all, q, ds, h, a, engine, "all")
  out <- c(d_true = d_true, d_all = d_all,
           d_own = if (full) d_all else u3_w1(x0, q, ds, h, a, engine, "own"),
           d_still = if (full) 0 else u3_w1(x_all, x0, ds, h, a, engine, "still"),
           d_true_own = if (full) d_true else u3_w1(p, x0, ds, h, a, engine, "true_own"),
           d_score = u3_w1(p, q, ds, h, a, engine, "score"))
  out
}
u3_kh <- function(values, ref_set, truth_on_U, truth_cells, day) {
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
u3_check <- function(quantity, mine, theirs, tol) {
  mine <- as.numeric(mine); theirs <- as.numeric(theirs)
  if (length(mine) != length(theirs)) return(data.frame(quantity = quantity, n = 0L, n_over = 0L, n_le_1e6 = 0L, max_abs = 0, one_side = max(1L, abs(length(mine) - length(theirs)))))
  one <- sum(is.na(mine) != is.na(theirs))
  k <- !is.na(mine) & !is.na(theirs)
  d <- ifelse(mine[k] == theirs[k], 0, abs(mine[k] - theirs[k]))
  data.frame(quantity = quantity, n = sum(k), n_over = sum(d > tol), n_le_1e6 = sum(d > tol & d <= 1e-6), max_abs = if (any(k)) max(d) else 0, one_side = one)
}
u3_check_named <- function(quantity, mine, theirs, tol, fill = NA_real_) {
  k <- union(names(mine), names(theirs))
  a <- unname(mine[k]); b <- unname(theirs[k])
  a[is.na(a)] <- fill; b[is.na(b)] <- fill
  u3_check(quantity, a, b, tol)
}
u3_miss <- function(q) data.frame(quantity = q, n = 0L, n_over = 0L, n_le_1e6 = 0L, max_abs = 0, one_side = 1L)
# one data set of the layer. B bundle, DR draws, TG target, UR unit record, TR truth node table, rec(arm, engine) forecast record or NULL;
# propagate = TRUE for the data sets of the second propagator

u3_layer_sum <- function(x) u3_rbind(lapply(split(x, x$quantity), function(z)
  data.frame(quantity = z$quantity[1L], n = sum(z$n), n_over = sum(z$n_over), n_le_1e6 = sum(z$n_le_1e6), max_abs = max(z$max_abs), one_side = sum(z$one_side))))

u3_write <- function(x, dir, name) {
  if (is.null(x)) return(invisible(NULL))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(dir, name)
  if (file.exists(f)) stop("refused: ", f, " exists", call. = FALSE)
  for (cn in names(x)) if (is.double(x[[cn]])) x[[cn]] <- ifelse(is.na(x[[cn]]), "NA", sprintf("%.17g", x[[cn]]))
  utils::write.table(x, f, sep = "\t", row.names = FALSE, quote = FALSE, na = "NA")
  invisible(f)
}

# a record with its run file: checked by hash; without one: NULL for forecasts, read otherwise
u3_read_rec <- function(f, need_run = TRUE) {
  if (!file.exists(f)) return(NULL)
  if (file.exists(paste0(f, ".run.tsv"))) {
    if (!is.na(kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "result_sha256"))) return(kus_read_completed(f)$rec)
  }
  if (need_run) return(NULL)
  readRDS(f)
}

# ---- new: arms, units, pairs ---------------------------------------------------------------------------------------------------
u3_suffix <- function(a) ifelse(grepl("\\+", a), sub("^[^+]*", "", a), "")
u3_refs <- function(W) if (any(grepl("\\+default$", W$arms))) c("K0+default", "N+default") else c("K0", "N", "T")
# units of a comparison: valid truth and a counting score of every named arm and of the references
u3_comp <- function(W, arms, refs = u3_refs(W)) {
  n <- if (is.null(W$units)) 0L else nrow(W$units)
  keep <- if (n) W$units$valid %in% TRUE else logical(0)
  for (z in unique(c(arms, refs))) keep <- keep & (if (z %in% W$arms) W$A[[z]]$cnt else rep(FALSE, n))
  which(keep)
}
# one set: a table of units and, per arm, the member rows aligned to it
u3_wide <- function(D, set) {
  m <- D$mem[D$mem$set %in% set, , drop = FALSE]
  if (is.null(m) || !nrow(m)) return(list(set = set, engine = U3$engine, units = NULL, arms = character(0), A = list()))
  key <- paste(m$dataset_id, m$horizon, sep = "\r")
  u <- m[!duplicated(key), c("dataset_id", "base", "design_id", "rate_id", "horizon", "valid", "n_major"), drop = FALSE]
  u <- u[order(paste(u$dataset_id, u$horizon, sep = "\r"), method = "radix"), , drop = FALSE]
  uk <- paste(u$dataset_id, u$horizon, sep = "\r")
  u$interval <- u3_interval_of(u$design_id); u$bin <- u3_bin(u$horizon, u$interval)
  arms <- u3_radix(m$arm)
  A <- lapply(stats::setNames(nm = arms), function(a) {
    s <- m[m$arm == a, , drop = FALSE]
    j <- match(uk, paste(s$dataset_id, s$horizon, sep = "\r"))
    s <- s[j, , drop = FALSE]
    s$has <- !is.na(j)
    s$cnt <- s$cnt %in% TRUE
    s
  })
  list(set = set, engine = U3$engine, units = u, arms = arms, A = A)
}
u3_Ws <- function(D) lapply(stats::setNames(nm = U3$sets), function(s) u3_wide(D, s))
# only the arms of part 1 and abm5
u3_keep_arms <- function(D, arms) {
  for (n in c("mem", "state", "kh")) if (!is.null(D[[n]])) {
    x <- D[[n]]; k <- x$arm %in% arms
    if (!is.null(x$engine)) k <- k & x$engine == U3$engine
    D[[n]] <- x[k, , drop = FALSE]
  }
  D
}
# the pairs of 2A-2: every arm against K0, N, T; F1 arms also against K0m
u3_pairs <- function(W) {
  sfx <- u3_suffix(W$arms)
  u3_rbind(lapply(W$arms, function(a) {
    s <- u3_suffix(a)
    r <- u3_refs(W)
    if (startsWith(a, "F1")) r <- c(r, paste0("K0m", s))
    r <- setdiff(unique(r[r %in% W$arms]), a)
    if (length(r)) data.frame(arm = a, ref = r, stringsAsFactors = FALSE) else NULL
  }))
}
# the pairs of spec part 6 for ua_diff: C1, C2 against K0, N, T; C2 - C1; K0 - N
u3_diff_pairs <- function(W) {
  s <- if (any(grepl("\\+default$", W$arms))) "+default" else ""
  p <- list(c("K0m", "K0"), c("K0m", "N"), c("K0m", "T"), c("F1b-m", "K0"), c("F1b-m", "N"), c("F1b-m", "T"), c("F1b-m", "K0m"), c("K0", "N"))
  u3_rbind(lapply(p, function(z) {
    z <- paste0(z, s)
    if (all(z %in% W$arms)) u3_row(arm = z[1L], ref = z[2L]) else NULL
  }))
}
# mark a row required when its pair stands in the list
u3_req <- function(x, P, cols = c("arm", "ref")) {
  if (is.null(x)) return(x)
  x$req <- paste(x[[cols[1L]]], x[[cols[2L]]]) %in% paste(P$arm, P$ref)
  x
}

# ---- new: signals (true rate) --------------------------------------------------------------------------------------------------
# Fig. 2d on the seeded distances (A5: both programs take them)
u3_fig2d_one <- function(W, a, b, draw = u3_idx_main) {
  i <- u3_comp(W, c(a, b)); A <- W$A[[a]]; B <- W$A[[b]]
  x <- A$d_true[i]
  s <- u3_signal(W$units$base[i], W$units$horizon[i], list(list(x = x, p = A$d_all[i], sign = 1), list(x = x, p = B$d_all[i], sign = -1)),
                 paste0(u3_k(W$set, W$engine, a, b), "|fig2d"), "fig2d", draw)
  row <- u3_row(set = W$set, engine = W$engine, arm = a, ref = b, distances = "seeded", n_units = s$n_units, n_base = s$n_base,
                estimate = s$estimate, ci_low = s$lo, ci_high = s$hi, horizons = s$horizons, status = if (s$status == "ok") "ok" else "not evaluable")
  days <- u3_rbind(lapply(s$days, function(z) u3_row(set = W$set, engine = W$engine, arm = a, ref = b, horizon = z$horizon,
            n_units = z$n_units, rho_a = z$rho[1L], rho_b = z$rho[2L], diff = z$rho[1L] - z$rho[2L], distances = "seeded")))
  list(row = row, days = days)
}
# by rate with fewer than 6 bases (spec part 6, "values without interval and word"; main, S-10): the point value where each of the three
# days gives one, no least number of units; status "value only"
u3_value_only <- function(s) {
  if (s$n_base >= U3$min_base || !all(as.character(U3$days) %in% names(s$days))) return(s)
  d <- vapply(as.character(U3$days), function(h) s$days[[h]]$rho[1L] - s$days[[h]]$rho[2L], numeric(1L))
  if (all(is.finite(d))) { s$estimate <- mean(d); s$status <- "value only" }
  s
}
u3_tab_signal <- function(W, rate = FALSE) {
  if (is.null(W$units)) return(list())
  k0 <- u3_refs(W)[1L]
  P <- u3_pairs(W); P <- P[P$ref != "T", , drop = FALSE]
  DP <- u3_diff_pairs(W); DP <- DP[DP$ref != "T", , drop = FALSE]
  fig <- lapply(seq_len(NROW(P)), function(j) u3_fig2d_one(W, P$arm[j], P$ref[j]))
  sel <- list(); byday <- list(); rt_rows <- list()
  for (a in W$arms) {
    i <- u3_comp(W, c(a, k0))
    s <- u3_own(W, a, NULL, i, paste0(u3_new(W$set, W$engine, a), "|sel"))
    sel <- c(sel, list(u3_sel_row(W, a, "-", "signal from the own start", s)))
    byday <- c(byday, list(u3_byday(W, a, NULL, i)))
  }
  for (j in seq_len(NROW(P))) {
    a <- P$arm[j]; b <- P$ref[j]; i <- u3_comp(W, c(a, b))
    sel <- c(sel, list(u3_sel_row(W, a, b, "difference from the own start", u3_own(W, a, b, i, paste0(u3_new(W$set, W$engine, a, b), "|sel")))))
    f <- fig[[j]]$row
    sel <- c(sel, list(u3_row(set = W$set, engine = W$engine, arm = a, ref = b, kind = "difference from all starting cells",
      n_units = f$n_units, n_base = f$n_base, estimate = f$estimate, lo = f$ci_low, hi = f$ci_high, status = f$status)))
    byday <- c(byday, list(u3_byday(W, a, b, i)))
    if (rate) for (rt in u3_radix(W$units$rate_id[i])) {
      s <- u3_own(W, a, b, i[W$units$rate_id[i] == rt], paste0(u3_new(W$set, W$engine, a, b), "|rate:", rt, "|sel"))
      s <- u3_value_only(s)
      rt_rows <- c(rt_rows, list(u3_row(set = W$set, engine = W$engine, arm = a, ref = b, rate_id = rt, n_units = s$n_units, n_base = s$n_base,
                  estimate = if (s$status %in% c("ok", "value only")) s$estimate else NA_real_, lo = s$lo, hi = s$hi, status = s$status)))
    }
  }
  list(ua_fig2d = u3_rbind(lapply(fig, `[[`, "row")), ua_fig2d_by_day = u3_rbind(lapply(fig, `[[`, "days")), ua_sel = u3_rbind(sel),
       ua_sel_by_day = u3_rbind(byday), ua_sel_rate = u3_req(u3_rbind(rt_rows), DP))
}
# readings D and I for C1, C2 (units of 5.2; required) and for the same arms as bases (units X; beside, not required)
u3_tab_d_i <- function(W) {
  if (is.null(W$units) || !all(U3$C %in% W$arms)) return(NULL)
  N_ <- u3_refs(W)[2L]; bad <- u3_bad_arms(W)
  i <- u3_comp(W, U3$C)
  c_rows <- u3_rbind(lapply(unname(U3$C), function(a) u3_rbind(lapply(c("D", "I"), function(r) u3_d_i_one(W, a, N_, i, "C", r, bad)))))
  x_rows <- u3_rbind(lapply(unname(U3$C), function(a) u3_rbind(lapply(c("D", "I"), function(r) u3_d_i_one(W, a, N_, u3_comp(W, a), "X", r, bad)))))
  c_rows$req <- TRUE; x_rows$req <- FALSE
  rbind(c_rows, x_rows)
}
# rows on the units of 5.2 (all sets) and ua_guard52 (main sets)
u3_tab_c <- function(Ws) {
  g <- list(); sel <- list()
  for (W in Ws) {
    if (is.null(W$units) || !all(U3$C %in% W$arms)) next
    refs <- u3_refs(W); K0_ <- refs[1L]; N_ <- refs[2L]
    i <- u3_comp(W, U3$C); bad <- u3_bad_arms(W)
    for (cc in unname(U3$C)) {
      if (W$set %in% U3$main) g <- c(g, list(u3_guard52_one(W, cc, i, bad)))
      sel <- c(sel, list(u3_sel52(W, cc, N_, i, bad), u3_sel52(W, cc, K0_, i, bad)))
    }
    sel <- c(sel, list(u3_sel52(W, K0_, N_, i, bad)))
  }
  list(ua_guard52 = u3_rbind(g), ua_sel52 = u3_rbind(sel))
}

# ---- new: tables without signals -----------------------------------------------------------------------------------------------
u3_tab_diff <- function(W, rate_set) {
  P <- u3_pairs(W); DP <- u3_diff_pairs(W)
  A <- unique(rbind(DP, P))
  one <- function(a, b) u3_diff_one(W, a, b)
  main <- u3_rbind(lapply(seq_len(NROW(A)), function(j) one(A$arm[j], A$ref[j])))
  byday <- u3_rbind(lapply(seq_len(NROW(A)), function(j) {
    a <- A$arm[j]; b <- A$ref[j]; i <- u3_comp(W, c(a, b))
    u3_rbind(lapply(U3$days, function(h) {
      r <- u3_diff_one(W, a, b, i[W$units$horizon[i] == h], paste0(u3_new(W$set, W$engine, a, b), "|day", h))
      cbind(r[, 1:4], horizon = h, r[, -(1:4)])
    }))
  }))
  res <- list(ua_diff = u3_req(main, DP), ua_diff_by_day = u3_req(byday, DP))
  if (rate_set) res$ua_by_rate <- u3_req(u3_rbind(lapply(seq_len(NROW(A)), function(j) {
    a <- A$arm[j]; b <- A$ref[j]; i <- u3_comp(W, c(a, b))
    u3_rbind(lapply(u3_radix(W$units$rate_id[i]), function(rt) {
      r <- u3_diff_one(W, a, b, i[W$units$rate_id[i] == rt], paste0(u3_new(W$set, W$engine, a, b), "|rate:", rt))
      cbind(r[, 1:4], rate_id = rt, reading = "log score", r[, -(1:4)])
    }))
  })), DP)
  res$ua_w1_diff <- u3_rbind(lapply(seq_len(NROW(P)), function(j) {
    a <- P$arm[j]; b <- P$ref[j]; i <- u3_comp(W, c(a, b))
    d <- W$A[[a]]$d_score[i] - W$A[[b]]$d_score[i]; k <- is.finite(d); i <- i[k]; d <- d[k]
    s <- u3_stat(list(d), W$units$base[i], paste0(u3_new(W$set, W$engine, a, b), "|w1"))
    u3_row(set = W$set, engine = W$engine, arm = a, ref = b, n_units = length(i), n_base = s$n_base, D = s$value, lo = s$lo, hi = s$hi)
  }))
  res
}
u3_tables_set <- function(W, true_rate) {
  if (is.null(W$units)) return(list())
  k0 <- u3_refs(W)[1L]
  res <- list(ua_ls = u3_tab_value(W, "log_score", "", k0), ua_w1 = u3_tab_value(W, "d_score", "|w1", k0),
              ua_start_share = u3_tab_value(W, "start_share", "|start", k0))
  d <- u3_tab_diff(W, true_rate && W$set == U3$main[1L])
  if (!true_rate) d <- d[c("ua_diff", "ua_diff_by_day")]
  res <- c(res, d)
  if (true_rate) {
    P <- u3_pairs(W)
    res$ua_per_major <- u3_rbind(lapply(seq_len(NROW(P)), function(j) u3_per_major_one(W, P$arm[j], P$ref[j])))
    res <- c(res, u3_tab_beside(W))
  }
  res
}

# ---- new: classes, halves, alfak -----------------------------------------------------------------------------------------------
# meta: dataset_id set rate_id group level event half. Returns class -> data sets, for one main set
u3_classes <- function(meta, set) {
  m <- meta[meta$set == set, , drop = FALSE]
  if (!nrow(m)) return(list())
  if (set == U3$main[1L]) {
    if (!all(m$group %in% U3$own_groups)) stop("an own data set has a group that is not iso, chr or ctx", call. = FALSE)
    cl <- c(split(m$dataset_id, m$group), split(m$dataset_id, paste(m$group, m$rate_id, sep = ":")))
  } else {
    if (!all(m$level %in% U3$cpl_levels) || !all(m$event %in% c("yes", "no"))) stop("a coupled data set has an unknown level or event", call. = FALSE)
    cl <- split(m$dataset_id, paste0(m$level, ":event_", m$event))
  }
  cl[sort(names(cl), method = "radix")]
}
# D, lo, hi of one pair on the units `i` with the given key
u3_cut <- function(W, a, b, i, key) {
  d <- if (length(i)) W$A[[a]]$log_score[i] - W$A[[b]]$log_score[i] else numeric(0)
  s <- u3_stat(list(d), W$units$base[i], key)
  list(n_data_sets = length(unique(W$units$dataset_id[i])), n_units = length(i), n_base = s$n_base, D = s$value, lo = s$lo, hi = s$hi)
}
u3_cut_row <- function(..., z) cbind(u3_row(...), u3_row(n_data_sets = z$n_data_sets, n_units = z$n_units, n_base = z$n_base, D = z$D, lo = z$lo, hi = z$hi))
u3_tab_landscape <- function(Ws, meta, rate) {
  sfx <- if (rate == "default") "+default" else ""
  pairs <- list(c("K0m", "K0"), c("F1b-m", "K0"), c("F1b-m", "K0m"), c("K0m", "N"), c("F1b-m", "N"))
  u3_rbind(lapply(U3$main, function(set) {
    W <- Ws[[set]]
    if (is.null(W$units)) return(NULL)
    cl <- u3_classes(meta, set)
    u3_rbind(lapply(names(cl), function(k) u3_rbind(lapply(pairs, function(p) {
      a <- paste0(p[1L], sfx); b <- paste0(p[2L], sfx)
      if (!all(c(a, b) %in% W$arms)) return(NULL)
      i <- u3_comp(W, c(a, b)); i <- i[W$units$dataset_id[i] %in% cl[[k]]]
      if (!length(i)) return(NULL)
      u3_cut_row(set = set, rate = rate, class = k, arm = a, ref = b, z = u3_cut(W, a, b, i, paste0(u3_k(set, W$engine, a, b), "|land:", k)))
    }))))
  }))
}
u3_tab_halves <- function(Ws, meta) {
  u3_rbind(lapply(U3$controls, function(set) {
    W <- Ws[[set]]
    if (is.null(W$units)) return(NULL)
    m <- meta[meta$set == set, , drop = FALSE]
    if (!all(m$half %in% c("heldout", "pilot"))) stop("an unknown half", call. = FALSE)
    u3_rbind(lapply(u3_radix(m$half), function(h) u3_rbind(lapply(unname(U3$C), function(a) u3_rbind(lapply(c("K0", "N"), function(b) {
      i <- u3_comp(W, c(a, b)); i <- i[W$units$dataset_id[i] %in% m$dataset_id[m$half == h]]
      if (!length(i)) return(NULL)
      name <- paste0(set, ":", h)
      u3_cut_row(set = name, arm = a, ref = b, z = u3_cut(W, a, b, i, u3_k(name, W$engine, a, b)))
    }))))))
  }))
}
# alf: dataset_id rate (true|default) member (Am|Ad) horizon status log_score
u3_tab_alfak <- function(Ws, alf, rate) {
  if (is.null(alf)) alf <- data.frame(dataset_id = character(0), rate = character(0), member = character(0), horizon = numeric(0), status = character(0), log_score = numeric(0))
  sfx <- if (rate == "default") "+default" else ""
  u3_rbind(lapply(U3$sets, function(set) {
    W <- Ws[[set]]
    if (is.null(W$units)) return(NULL)
    u3_rbind(lapply(c("Am", "Ad"), function(mem) {
      x <- alf[alf$rate == rate & alf$member == mem, , drop = FALSE]
      j <- match(paste(W$units$dataset_id, W$units$horizon), paste(x$dataset_id, x$horizon))
      score <- ifelse(x$status[j] %in% "ok" & is.finite(x$log_score[j]), x$log_score[j], NA_real_)
      v <- W$units$valid %in% TRUE
      with_alf <- unique(W$units$dataset_id[v & is.finite(score)])
      without <- length(setdiff(unique(W$units$dataset_id[v]), with_alf))
      u3_rbind(lapply(paste0(c("K0m", "F1b-m", "K0"), sfx), function(a) {
        if (!a %in% W$arms) return(NULL)
        i <- u3_comp(W, a, refs = paste0(c("K0", "N"), sfx)); i <- i[is.finite(score[i])]
        d <- W$A[[a]]$log_score[i] - score[i]
        key <- paste0(u3_k(set, W$engine, a, paste0(mem, if (U3$alfak_key == "suffix") sfx else "")))
        s <- u3_stat(list(d), W$units$base[i], key)
        u3_row(set = set, arm = a, ref = mem, n_data_sets = length(unique(W$units$dataset_id[i])), n_units = length(i), n_base = s$n_base,
               D = s$value, lo = s$lo, hi = s$hi, n_without_alfak = without)
      }))
    }))
  }))
}

# ---- new: guardrails of part 4 -------------------------------------------------------------------------------------------------
u3_guard_row <- function(C, id, set, value, bound, n_base, n_units, state, hangs = "")
  u3_row(C = C, id = id, set = set, value = value, bound = bound, n_base = n_base, n_units = n_units, state = state, hangs = hangs)
u3_st <- function(readable, broken) if (!isTRUE(readable)) "cannot be read" else if (broken) "broken" else "holds"
# Wt, Wd: wide tables by set at the true and the default rate
u3_guardrails <- function(Wt, Wd) {
  out <- list()
  add <- function(...) out[[length(out) + 1L]] <<- u3_guard_row(...)
  for (C in names(U3$C)) {
    a <- unname(U3$C[C])
    for (set in U3$controls) {
      W <- Wt[[set]]
      d <- if (!is.null(W$units) && all(c(a, "K0") %in% W$arms)) u3_diff_one(W, a, "K0") else NULL
      if (is.null(d)) add(C, "F-b log score C-K0, lower end", set, NA_real_, -0.02, 0L, 0L, "cannot be read") else
        add(C, "F-b log score C-K0, lower end", set, d$lo, -0.02, d$n_base, d$n_units, u3_st(d$n_base >= U3$min_base && is.finite(d$lo), isTRUE(d$lo < -0.02)))
    }
    for (set in U3$main) {
      W <- Wt[[set]]
      p <- if (!is.null(W$units) && all(c(a, "K0") %in% W$arms)) u3_per_major_one(W, a, "K0") else NULL
      if (is.null(p)) add(C, "error at frequent karyotypes", set, NA_real_, NA_real_, 0L, 0L, "cannot be read") else
        add(C, "error at frequent karyotypes", set, p$arm_median, 1.05 * p$ref_median, p$n_base, p$n_units,
            u3_st(p$n_base >= U3$min_base && is.finite(p$arm_median) && is.finite(p$ref_median), isTRUE(p$arm_median > 1.05 * p$ref_median)))
    }
    for (set in U3$sets) {
      W <- Wt[[set]]
      v <- if (!is.null(W$units) && a %in% W$arms) which(u3_valid_of(W, a)) else integer(0)
      nb <- length(unique(W$units$base[v]))
      if (!length(v)) add(C, "F-d records without a score or failing fm_check_run", set, NA_real_, 0.05, 0L, 0L, "cannot be read") else {
        has <- W$A[[a]]$cnt[v]; wrong <- any(W$A[[a]]$fm_ok %in% FALSE)
        add(C, "F-d records without a score or failing fm_check_run", set, mean(!has), 0.05, nb, length(v),
            u3_st(nb >= U3$min_base, 100 * sum(!has) > 5 * length(v) || wrong))
      }
    }
    for (set in U3$main) {
      W <- Wd[[set]]; ad <- paste0(a, "+default")
      d <- if (!is.null(W$units) && all(c(ad, "K0+default") %in% W$arms)) u3_diff_one(W, ad, "K0+default") else NULL
      if (is.null(d)) add(C, "F-d default rate, C-K0 upper end", set, NA_real_, 0, 0L, 0L, "cannot be read") else
        add(C, "F-d default rate, C-K0 upper end", set, d$hi, 0, d$n_base, d$n_units, u3_st(d$n_base >= U3$min_base && is.finite(d$hi), isTRUE(d$hi < 0)))
    }
    for (set in U3$main) {
      W <- Wt[[set]]
      if (is.null(W$units) || !all(U3$C %in% W$arms)) { add(C, "4.2 selection signal", set, NA_real_, 0, 0L, 0L, "cannot be read"); next }
      g <- u3_guard52_one(W, a, u3_comp(W, U3$C), u3_bad_arms(W))
      add(C, "4.2 selection signal", set, g$minus_N_lo, 0, g$n_base, g$n_units, g$state, g$hangs)
    }
  }
  u3_rbind(out)
}
u3_state_of <- function(states) if (any(states == "broken")) "broken" else if (any(states == "cannot be read")) "cannot be read" else "holds"

# ---- new: naming and verdict of part 5 (pure) ----------------------------------------------------------------------------------
u3_short <- function(w) sub(", size open$", "", w)
# words: cc (C2-C1), c1 (C1-K0), c2 (C2-K0), each a vector over the two main sets; g: list(C1 = states, C2 = states), a state per guardrail row
u3_judge <- function(cc, c1, c2, g) {
  cc <- u3_short(cc); c1 <- u3_short(c1); c2 <- u3_short(c2)
  s2 <- u3_state_of(g$C2)
  step <- if (any(cc == "not read")) 1L else if (!(any(cc == "better") && all(cc %in% c("better", "ahead")))) 2L else
    if (s2 == "broken") 3L else if (s2 == "cannot be read") 4L else 5L
  named <- c("nothing", "C1", "C1", "nothing", "C2")[step]
  both <- if (step == 2L && any(cc == "better") && any(!cc %in% c("better", "ahead"))) "yes" else "no"
  verdict <- "nothing is named; Tao decides"; reasons <- character(0)
  if (named != "nothing") {
    w <- if (named == "C1") c1 else c2
    s <- g[[named]]
    not_better <- w != "not read" & w != "better"
    broken <- any(s == "broken")
    unread <- any(w == "not read") || any(s == "cannot be read")
    verdict <- if (any(not_better) || broken) "not verified" else if (unread) "not verified, not readable" else "verified on development data"
    reasons <- c(if (any(not_better)) "word of C-K0 is not better on a main set", if (broken) "a guardrail is broken",
                 if (any(w == "not read")) "a word of C-K0 cannot be read", if (any(s == "cannot be read")) "a guardrail cannot be read")
  }
  list(step = step, named = named, both = both, verdict = verdict, reasons = reasons)
}
u3_position <- function(lo, hi) if (isTRUE(lo > 0)) "above" else if (isTRUE(hi < 0)) "below" else "not shown to differ"
u3_tab_decision <- function(Wt, Wd, G) {
  word <- function(W, a, b) if (is.null(W$units) || !all(c(a, b) %in% W$arms)) "not read" else u3_diff_one(W, a, b)$word
  words <- function(Ws, a, b) vapply(U3$main, function(s) word(Ws[[s]], a, b), "")
  cc <- words(Wt, "F1b-m", "K0m"); c1 <- words(Wt, "K0m", "K0"); c2 <- words(Wt, "F1b-m", "K0")
  g <- lapply(stats::setNames(nm = c("C1", "C2")), function(C) G$state[G$C == C])
  J <- u3_judge(cc, c1, c2, g)
  rows <- list()
  add <- function(item, set, value) rows[[length(rows) + 1L]] <<- u3_row(item = item, set = set, value = value)
  for (j in seq_along(U3$main)) { add("word C2-C1", U3$main[j], cc[[j]]); add("word C1-K0", U3$main[j], c1[[j]]); add("word C2-K0", U3$main[j], c2[[j]]) }
  add("guardrails C1", "-", u3_state_of(g$C1)); add("guardrails C2", "-", u3_state_of(g$C2))
  add("naming step", "-", as.character(J$step)); add("named", "-", J$named); add("both words of C2-C1 on the first page", "-", J$both)
  add("verdict", "-", J$verdict)
  for (r in J$reasons) add("reason", "-", r)
  if (J$named != "nothing") {
    a <- unname(U3$C[J$named]); ad <- paste0(a, "+default")
    for (set in U3$main) {
      for (rr in list(list("against neutral, true rate", Wt[[set]], a, "N"), list("against neutral, default rate", Wd[[set]], ad, "N+default"))) {
        W <- rr[[2L]]
        d <- if (!is.null(W$units) && all(c(rr[[3L]], rr[[4L]]) %in% W$arms)) u3_diff_one(W, rr[[3L]], rr[[4L]]) else list(lo = NA, hi = NA)
        add(rr[[1L]], set, u3_position(d$lo, d$hi))
      }
      add("word C-K0, default rate", set, word(Wd[[set]], ad, "K0+default"))
    }
    # one row for both main sets (broken before cannot be read before holds)
    add("F-d default rate of the named", "-", u3_state_of(G$state[G$C == J$named & G$id == "F-d default rate, C-K0 upper end"]))
  }
  u3_rbind(rows)
}

# ---- new: all tables of part 6 --------------------------------------------------------------------------------------------------
# Dt, Dd: prepared unit records of the true and the default rate (arms of part 1 only); meta; alf
u3_all <- function(Dt, Dd, meta, alf) {
  Wt <- u3_Ws(Dt); Wd <- u3_Ws(Dd)
  acc <- list()
  add <- function(res) for (n in names(res)) acc[[n]] <<- c(acc[[n]], list(res[[n]]))
  for (s in U3$sets) {
    add(u3_tables_set(Wt[[s]], TRUE)); add(u3_tables_set(Wd[[s]], FALSE))
    add(u3_tab_signal(Wt[[s]], s == U3$main[1L]))
    add(list(ua_d_i = u3_tab_d_i(Wt[[s]])))
    for (z in list(list(Dt, Wt[[s]]), list(Dd, Wd[[s]]))) add(list(ua_kh = u3_tab_kh(z[[1L]], s, list(abm5 = z[[2L]]))))
  }
  res <- lapply(acc, function(x) {
    x <- Filter(function(z) !is.null(z) && nrow(z) > 0L, x)
    if (!length(x)) return(NULL)
    x <- lapply(x, function(z) { if (is.null(z$req)) z$req <- TRUE; z })
    u3_rbind(x)
  })
  C <- u3_tab_c(Wt)
  res$ua_guard52 <- C$ua_guard52
  res$ua_sel <- rbind(res$ua_sel, cbind(C$ua_sel52, req = TRUE))
  res$ua_by_landscape <- rbind(u3_tab_landscape(Wt, meta, "true"), u3_tab_landscape(Wd, meta, "default"))
  res$ua_controls_by_half <- u3_tab_halves(Wt, meta)
  res$ua_alfak <- rbind(u3_tab_alfak(Wt, alf, "true"), u3_tab_alfak(Wd, alf, "default"))
  G <- u3_guardrails(Wt, Wd)
  res$ua_guardrails <- G
  res$ua_decision <- u3_tab_decision(Wt, Wd, G)
  both <- list(mem = rbind(Dt$mem, Dd$mem), state = rbind(Dt$state, Dd$state))
  res$ua_counts <- u3_tab_counts(both); res$ua_failures <- u3_tab_failures(both)
  W <- Filter(function(w) !is.null(w$units), c(unname(Wt), unname(Wd)))
  res$ua_no_distance <- u3_rbind(lapply(W, u3_tab_no_distance)); res$ua_close_pairs <- u3_rbind(lapply(W, u3_tab_close))
  lapply(res, function(x) { if (!is.null(x) && is.null(x$req)) x$req <- TRUE; x })
}

# ---- new: comparison with the scorer's tables ------------------------------------------------------------------------------------
u3_keys <- list(
  ua_ls = c("set", "engine", "arm"), ua_w1 = c("set", "engine", "arm"), ua_start_share = c("set", "engine", "arm"),
  ua_beside_design = c("set", "engine", "arm", "ref", "design_id"), ua_beside_bins = c("set", "engine", "arm", "bin"),
  ua_per_major = c("set", "engine", "arm", "ref"), ua_counts = c("set", "arm", "engine", "status", "message"),
  ua_kh = c("set", "arm", "reading", "version", "nodes"), ua_diff = c("set", "engine", "arm", "ref"),
  ua_diff_by_day = c("set", "engine", "arm", "ref", "horizon"), ua_by_rate = c("set", "engine", "arm", "ref", "rate_id", "reading"),
  ua_w1_diff = c("set", "engine", "arm", "ref"), ua_fig2d = c("set", "engine", "arm", "ref"),
  ua_fig2d_by_day = c("set", "engine", "arm", "ref", "horizon"), ua_sel = c("set", "engine", "arm", "ref", "kind"),
  ua_sel_by_day = c("set", "engine", "arm", "ref", "horizon"), ua_sel_rate = c("set", "engine", "arm", "ref", "rate_id"),
  ua_d_i = c("set", "engine", "arm", "reading", "units"), ua_guard52 = c("set", "engine", "C"),
  ua_by_landscape = c("set", "rate", "class", "arm", "ref"), ua_controls_by_half = c("set", "arm", "ref"), ua_alfak = c("set", "arm", "ref"),
  ua_guardrails = c("C", "id", "set"), ua_decision = c("item", "set"), ua_failures = c("arm", "engine"),
  ua_no_distance = c("set", "engine", "arm", "horizon"), ua_close_pairs = c("set", "engine", "arm", "horizon"))
u3_interval_cols <- c("lo", "hi", "g_lo", "g_hi", "ci_low", "ci_high", "Kh_lo", "Kh_hi", "minus_N_lo", "minus_N_hi", "minus_K0_lo", "minus_K0_hi")
u3_norm <- function(table, col, x) {
  x <- trimws(as.character(x)); x[is.na(x) | x == "NA"] <- ""
  if (col == "C" || (table == "ua_decision" && col == "value")) { x[x == "K0m"] <- "C1"; x[x == "F1b-m"] <- "C2" }
  if (col == "value" && table == "ua_decision") {
    x <- sub(", size open$", "", x)
    x <- ifelse(grepl("not readable", x), "not verified, not readable", x)
    x <- ifelse(x == "verified", "verified on development data", x)
    x <- ifelse(x == "unreadable", "cannot be read", x)
  }
  if (col == "word") x <- sub(", size open$", "", x)
  if (col %in% c("state", "part1", "part2")) x <- ifelse(x == "unreadable", "cannot be read", x)
  x <- ifelse(toupper(x) == "TRUE", "yes", ifelse(toupper(x) == "FALSE", "no", x))
  if (col == "horizons") x <- vapply(regmatches(x, gregexpr("[0-9]+", x)), paste, "", collapse = ";")
  if (col == "hangs") x <- ifelse(x %in% c("", "no", "-"), "", "hangs")
  if (table == "ua_by_landscape" && col == "rate") x <- ifelse(grepl("def", x), "default", "true")
  if (table == "ua_by_landscape" && col %in% c("arm", "ref")) x <- sub("\\+default$", "", x)
  if (table == "ua_alfak" && col == "ref") x <- sub("\\+default$", "", x)
  x
}
u3_read_tsv <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA", check.names = FALSE)
u3_num <- function(x) { x <- as.character(x); x[is.na(x) | x == ""] <- "NA"; suppressWarnings(as.numeric(x)) }
# a row that carries no number and no word (an empty class, a "-" item)
u3_empty_row <- function(d, keys) {
  if (!nrow(d)) return(logical(0))
  if ("value" %in% names(d) && "item" %in% names(d)) return(d$value %in% c("-", "", NA))
  if (!"n_units" %in% names(d)) return(rep(FALSE, nrow(d)))
  u3_num(d$n_units) %in% 0
}
# rows compared, rows that differ, largest difference. A one-sided row counts, unless it is empty or a row of mine that the spec does not ask
u3_compare_table <- function(name, mine, theirs) {
  keys <- u3_keys[[name]]
  res <- data.frame(table = name, rows = 0L, differ = 0L, max_value = 0, max_interval = 0, only_mine = 0L, only_theirs = 0L,
                    not_asked = 0L, empty_one_side = 0L, columns_missing = 0L)
  if (is.null(mine)) mine <- theirs[0, , drop = FALSE]
  if (name == "ua_decision") { mine <- mine[mine$item != "reason", , drop = FALSE]; theirs <- theirs[theirs$item != "reason", , drop = FALSE] }
  if (!all(keys %in% names(theirs)) || (nrow(mine) && !all(keys %in% names(mine)))) {
    res$columns_missing <- sum(!keys %in% names(theirs)); res$only_mine <- nrow(mine); res$only_theirs <- nrow(theirs); return(res)
  }
  kf <- function(d) if (!nrow(d)) character(0) else do.call(paste, c(lapply(keys, function(k) u3_norm(name, k, d[[k]])), sep = "\r"))
  a <- kf(mine); b <- kf(theirs)
  if (anyDuplicated(a) || anyDuplicated(b)) { res$columns_missing <- -1L; res$only_mine <- sum(duplicated(a)); res$only_theirs <- sum(duplicated(b)); return(res) }
  common <- intersect(a, b)
  om <- !a %in% common; ot <- !b %in% common
  em <- u3_empty_row(mine, keys); et <- u3_empty_row(theirs, keys)
  asked <- if (is.null(mine$req)) rep(TRUE, nrow(mine)) else toupper(mine$req) %in% "TRUE"
  res$rows <- length(common)
  res$empty_one_side <- sum(om & em & asked) + sum(ot & et)
  res$not_asked <- sum(om & !asked)
  res$only_mine <- sum(om & asked & !em); res$only_theirs <- sum(ot & !et)
  mine <- mine[match(common, a), , drop = FALSE]; theirs <- theirs[match(common, b), , drop = FALSE]
  cols <- setdiff(names(mine), c(keys, "req", "why", "note"))
  res$columns_missing <- sum(!cols %in% names(theirs))
  bad <- rep(FALSE, length(common))
  isnum <- function(x) { y <- as.character(x); y <- y[!is.na(y) & !y %in% c("NA", "", "NaN")]; !length(y) || !anyNA(suppressWarnings(as.numeric(y))) }
  for (cn in intersect(cols, names(theirs))) {
    x <- mine[[cn]]; y <- theirs[[cn]]
    if (!cn %in% c("horizons", "hangs") && !(name == "ua_decision") && isnum(x) && isnum(y)) {
      x <- u3_num(x); y <- u3_num(y)
      d <- ifelse(is.na(x) & is.na(y), 0, ifelse(is.na(x) | is.na(y), Inf, ifelse(x == y, 0, abs(x - y))))
      iv <- cn %in% u3_interval_cols || (name == "ua_guardrails" && cn == "value")
      if (length(d)) { if (iv) res$max_interval <- max(res$max_interval, d) else res$max_value <- max(res$max_value, d) }
      bad <- bad | d > (if (iv) 1e-9 else 1e-12)
    } else {
      u <- u3_norm(name, cn, x); v <- u3_norm(name, cn, y)
      if (name == "ua_by_rate" && cn == "word") { u[u == "not read"] <- ""; v[v == "not read"] <- "" }
      bad <- bad | u != v
    }
  }
  res$differ <- sum(bad)
  res
}
u3_scorer_file <- function(dir, name) file.path(if (name == "ua_kh") file.path(dir, "kh") else dir, paste0(name, ".tsv"))
u3_compare <- function(out, score) {
  r <- lapply(names(u3_keys), function(name) {
    f <- file.path(out, paste0(name, ".tsv")); g <- u3_scorer_file(score, name)
    mine <- if (file.exists(f)) u3_read_tsv(f) else NULL
    if (!file.exists(g)) return(data.frame(table = name, rows = NA, differ = NA, max_value = NA, max_interval = NA, only_mine = NROW(mine),
                                          only_theirs = NA, not_asked = NA, empty_one_side = NA, columns_missing = NA))
    u3_compare_table(name, mine, u3_read_tsv(g))
  })
  do.call(rbind, r)
}
u3_agrees <- function(r) all(!is.na(r$rows)) && sum(r$differ, r$only_mine, r$only_theirs, abs(r$columns_missing)) == 0

# ---- new: unit records of 60 data sets from the forecast records -----------------------------------------------------------------
# first by SHA-256 of UA|2B|layer|<id>: 20 per main set, 10 per control
u3_layer_sample <- function(meta) {
  h <- vapply(paste0("UA|2B|layer|", meta$dataset_id), function(z) digest::digest(z, algo = "sha256", serialize = FALSE), "")
  unlist(lapply(U3$sets, function(s) {
    k <- which(meta$set == s); k <- k[order(h[k], method = "radix")]
    meta$dataset_id[head(k, if (s %in% U3$main) 20L else 10L)]
  }))
}
# the map of an arm from the bundle (C1: map values on KARST's map; C2: all nodes); NULL for references other than K0
u3_map <- function(B, arm) {
  a <- u3_nofit(arm); n <- B$nodes; k <- as.character(n$k)
  if (a == "K0") return(stats::setNames(n$mean_g0[n$on_rd %in% TRUE], k[n$on_rd %in% TRUE]))
  if (a == "K0m") return(stats::setNames(n$mean_model[n$on_rd %in% TRUE], k[n$on_rd %in% TRUE]))
  if (a == "F1b-m") return(stats::setNames(n$mean_model, k))
  NULL
}
# one data set and one rate: B bundle, TG target, UR unit record, rec(arm) forecast record or NULL
u3_layer_one <- function(B, TG, UR, rec, tv, tv_record) {
  out <- list(); add <- function(x) out[[length(out) + 1L]] <<- x
  parent <- TG$parent
  ds <- as.character(UR$dataset_id)
  mem <- as.data.frame(UR$members, stringsAsFactors = FALSE)
  arms <- intersect(unique(as.character(mem$arm)), c(U3$arms_true, U3$arms_def))
  mem <- mem[mem$arm %in% arms & mem$engine == U3$engine, , drop = FALSE]
  majors <- as.character(B$nodes$k)[B$nodes$major %in% TRUE & B$nodes$cells_p0 > 0]
  add(u3_check("n_major", length(majors), UR$n_major, 0))
  # tv: the validity by day of the stored record of line L2d or else of the pinned cells file; tv_record: the same reading of the unit record
  add(u3_check("truth_valid", tv, tv_record, 0))
  maps <- list()
  st <- as.data.frame(UR$state, stringsAsFactors = FALSE)
  for (a in arms) {
    m <- mem[mem$arm == a, , drop = FALSE]
    add(u3_check("members_per_arm", nrow(m), length(U3$days), 0))
    r <- rec(a)
    s <- st[st$arm == a & st$engine == U3$engine, , drop = FALSE]
    add(u3_check("state_completed", !is.null(r), isTRUE(as.logical(s$completed[1L])), 0))
    if (is.null(r)) { if (any(m$status == "ok")) add(u3_miss("record_missing")); next }
    add(u3_check("state_run_status", identical(as.character(r$run_status), as.character(s$run_status[1L])), TRUE, 0))
    built <- u3_map(B, a)
    theirs <- if (is.null(r$map)) NULL else stats::setNames(r$map$mean, as.character(r$map$k))
    if (!is.null(built) && !is.null(theirs)) add(u3_check_named(paste0("map:", u3_nofit(a)), built, theirs, 1e-10))
    nodes <- if (!is.null(built)) names(built) else names(theirs)
    x0 <- u3_x0(parent, nodes)
    if (!is.null(x0) && !is.null(r$x0)) add(u3_check_named("x0", x0, r$x0, 1e-10, 0))
    if (!is.null(r$map)) add(u3_check("state_n_map_out", sum(!as.character(r$map$k) %in% as.character(TG$U)), s$n_map_out[1L], 0))
    maps[[a]] <- if (!is.null(theirs)) theirs else built
    bad <- if (nzchar(ke4_run_defect({ r2 <- r; r2$variant <- "none"; r2 }, TG$U))) "record fails fm_check_run" else ""
    share <- sum(parent[intersect(names(parent), nodes)]) / sum(parent)
    for (j in seq_len(nrow(m))) {
      h <- as.character(m$horizon[j]); th <- TG$horizons[[h]]
      st_h <- unname(r$status[h]); q <- r$q[[h]]
      scored <- !is.null(th) && isTRUE(th$scored_forecast)
      add(u3_check("scored", scored, isTRUE(as.logical(m$scored[j])), 0))
      ok <- scored && identical(as.character(st_h), "ok") && !nzchar(bad) && !is.null(q) && sum(q) > 0
      add(u3_check("status_ok", ok, identical(as.character(m$status[j]), "ok") && is.finite(m$log_score[j]), 0))
      if (!ok) next
      qn <- q[q > 0] / sum(q[q > 0])
      add(u3_check("log_score", u3_log_score(th$truth_on_U, qn, th$S_size, th$truth_out_cells), m$log_score[j], 1e-9))
      add(u3_check("per_major", u3_per_major_value(majors, qn, th$truth_on_U, th$truth_cells), m$per_major[j], 1e-9))
      add(u3_check("start_share", share, m$start_share[j], 1e-9))
      d <- u3_dist(parent, if (!is.null(r$x0)) r$x0 else x0, q, th$draw, ds, h, a, U3$engine)
      for (cn in U3$dist) add(u3_check(cn, d[[cn]], m[[cn]][j], 1e-9))
    }
  }
  if (!is.null(UR$kh)) {
    kh <- as.data.frame(UR$kh, stringsAsFactors = FALSE); kh <- kh[kh$arm %in% arms, , drop = FALSE]
    on_rd <- as.character(B$nodes$k)[B$nodes$on_rd %in% TRUE]
    for (j in seq_len(nrow(kh))) {
      v <- maps[[as.character(kh$arm[j])]]; h <- as.character(kh$horizon[j]); th <- TG$horizons[[h]]
      if (is.null(v) || is.null(th)) { add(u3_miss("kh_without_map")); next }
      if (kh$version[j] == "clamp") v <- stats::setNames(pmax(v, 0), names(v))
      if (kh$nodes[j] == "common") v <- v[names(v) %in% on_rd]
      if (kh$nodes[j] == "added") v <- v[!names(v) %in% on_rd]
      z <- u3_kh(v, TG$ref_set, th$truth_on_U, th$truth_cells, as.numeric(h))
      add(u3_check("kh_n_S", z$n_S, kh$n_S[j], 0))
      add(u3_check("kh_n_nofinite", z$n_nofinite, kh$n_nofinite[j], 0))
      add(u3_check("kh_C", z$C, kh$C[j], 1e-9))
      if (z$n_S >= 2L) { add(u3_check("kh_Kh", z$Kh, kh$Kh[j], 1e-9)); add(u3_check("kh_Kh_eq", z$Kh_eq, kh$Kh_eq[j], 1e-9)) }
    }
  }
  do.call(rbind, out)
}

# ---- new: files, setup, readers --------------------------------------------------------------------------------------------------
u3_setup <- function(study) {
  Sys.setenv(KN_STUDY = study)
  suppressPackageStartupMessages(library(digest))
  list_file <- file.path(study, U3$code_list)
  if (!file.exists(list_file)) stop("the code list is missing", call. = FALSE)
  l <- readLines(list_file, warn = FALSE)
  path <- sub("^[0-9a-f]{64} +", "", l); sha <- substr(l, 1L, 64L)
  for (i in seq_along(path)) if (!identical(digest::digest(file = file.path(study, path[i]), algo = "sha256"), sha[i])) stop("differs from the code list: ", path[i], call. = FALSE)
  if (!all(U3$sourced %in% path)) stop("a sourced file is not in the code list", call. = FALSE)
  gap <- file.path(study, "results_local/l2d_gap/code_set_gap_v3.txt")
  if (!identical(digest::digest(file = gap, algo = "sha256"), "b2cc592b39c738cd036d0dc93852ce4e775c27be6cee3e8267c7a3131112bbf5")) stop("the gap code list differs from the pinned sha256", call. = FALSE)
  g <- readLines(gap, warn = FALSE); gp <- sub("^[0-9a-f]{64} +", "", g)
  for (f in intersect(U3$sourced, gp)) if (!identical(digest::digest(file = file.path(study, f), algo = "sha256"), substr(g[match(f, gp)], 1L, 64L))) stop("differs from the gap code list: ", f, call. = FALSE)
  if (!requireNamespace("transport", quietly = TRUE)) stop("package transport is missing", call. = FALSE)
  source(file.path(study, "R/kn_boot_guard.R"), local = FALSE)
  for (f in setdiff(U3$sourced, "R/kn_boot_guard.R")) sys.source(file.path(study, f), envir = globalenv())
  kl2g_guard(study)
  kn_split_guard_start()
  if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active", call. = FALSE)
  invisible(TRUE)
}
# the opening gate, before anything of a held-out label is read (spec 8.4)
u3_gate <- function(study, label_name) {
  if (!grepl("^ua_s2b_[0-9]{8}$", label_name) || label_name == "ua_s2b_20260101") stop("refused: not a main label", call. = FALSE)
  f <- file.path(study, "log", "gate_ua_s2b_open.txt")
  if (!file.exists(f)) stop("refused: the opening gate is missing", call. = FALSE)
  l <- readLines(f, warn = FALSE)
  if (!length(l) || l[1L] != "PASS" || !any(grepl(U3$spec_sha, l, fixed = TRUE)) || !any(grepl(label_name, l, fixed = TRUE))) stop("refused: the opening gate does not name this run", call. = FALSE)
  invisible(TRUE)
}
# paths of the unit tables and records
u3_paths <- function(study, label, tag) {
  root <- file.path(study, label)
  two <- function(x) stats::setNames(x, c("true", "default"))       # file.path() drops names
  list(root = root, tasks = two(file.path(root, "tables", c("tasks_ua_s2a2_units.tsv", "tasks_ua_s2a2_units_default.tsv"))),
       units = two(file.path(root, c(paste0("units_", tag), paste0("units_", tag, "_default")))))
}
u3_tasks <- function(f) {
  t <- kl2g_read_table(f)
  if (anyDuplicated(t$dataset_id)) stop("the task table gives a data set twice", call. = FALSE)
  t
}
# The place of the stored unit record of line L2d: unit_label (2B) or unit_root (2A-1). The units table of 2A-2 has neither, so in the
# pilot mode it is taken from the units table of 2A-1 (`s1`), joined by data set.
u3_meta <- function(tasks, pilot, s1 = NULL) {
  if (!any(c("unit_label", "unit_root") %in% names(tasks)) && pilot && !is.null(s1)) {
    j <- match(tasks$dataset_id, s1$dataset_id)
    if (anyNA(j)) stop("a data set is not in the units table of 2A-1", call. = FALSE)
    for (n in intersect(c("unit_label", "unit_root", "unit_row_id", "unit_sha"), names(s1))) tasks[[n]] <- s1[[n]][j]
  }
  if (!"unit_label" %in% names(tasks) && "unit_root" %in% names(tasks)) tasks$unit_label <- tasks$unit_root
  need <- c("dataset_id", "pilot_set", "rate_id", "group", "level", "event", "unit_label", "unit_row_id", "unit_sha", if (!pilot) "ua_half")
  if (!all(need %in% names(tasks))) stop("the task table lacks columns: ", paste(setdiff(need, names(tasks)), collapse = ", "), call. = FALSE)
  m <- tasks[, need, drop = FALSE]
  m$half <- if (pilot) "pilot" else tasks$ua_half
  names(m)[names(m) == "pilot_set"] <- "set"
  if (!all(m$set %in% U3$sets)) stop("a set name of the task table is unknown", call. = FALSE)
  m
}
u3_unit_files <- function(dir) {
  f <- sort(list.files(dir, pattern = "__ua_[a-z0-9_]*units\\.rds$", recursive = TRUE, full.names = TRUE), method = "radix")
  if (!length(f)) stop("no unit record in ", dir, call. = FALSE)
  stats::setNames(f, sub("__ua_[a-z0-9_]*units\\.rds$", "", basename(f)))
}
u3_data <- function(study, dir, cells, arms, meta) {
  f <- u3_unit_files(dir)
  if (!setequal(names(f), meta$dataset_id)) stop(sprintf("the unit records and the task table name other data sets (%d records, %d rows)", length(f), nrow(meta)), call. = FALSE)
  recs <- lapply(f, u3_read_rec, need_run = FALSE)
  D <- u3_prepare(recs, cells)
  if (!all(D$meta$set == meta$set[match(D$meta$dataset_id, meta$dataset_id)])) stop("a unit record names another set than the task table", call. = FALSE)
  u3_keep_arms(D, arms)
}
# the pinned cells file (spec 8.3)
u3_cells <- function(study) {
  cf <- file.path(study, U3$cells_file)
  if (!identical(kn_run2_sha256(cf), U3$cells_sha)) stop("the cells file differs from its frozen sha256", call. = FALSE)
  u3_cells_index(kl2g_read_plain(cf))
}
# the stored unit record of line L2d of one row of the task table (as kus_stored_unit, all rate arms)
u3_stored <- function(study, row) {
  f <- file.path(study, row$unit_label, paste0("a4_units_", KL2G$src$units_tag), row$rate_id, paste0(row$unit_row_id, ".rds")); rf <- paste0(f, ".run.tsv")
  if (!file.exists(f) || !file.exists(rf)) stop("a stored unit record is missing", call. = FALSE)
  run <- kn_run2_read_record(rf); sha <- kn_run2_sha256(f)
  if (!identical(sha, kn_run2_record_value(run, "result_sha256")) || !identical(sha, row$unit_sha)) stop("a stored unit record differs from its run record or from the task table", call. = FALSE)
  r <- readRDS(f)
  if (!identical(as.character(r$dataset_id), as.character(row$dataset_id))) stop("a stored unit record holds another data set", call. = FALSE)
  r
}
u3_stored_arm <- function(r, rate) {
  want <- c(if (rate == "true") "oracle" else "default", "both")
  a <- Filter(function(z) as.character(z$arm) %in% want, r$records)
  if (length(a) != 1L) stop("a stored unit record has no single record of a rate arm", call. = FALSE)
  a[[1L]]
}
u3_alfak <- function(study, meta) {
  u3_rbind(lapply(seq_len(nrow(meta)), function(i) {
    r <- u3_stored(study, meta[i, , drop = FALSE])
    u3_rbind(lapply(c("true", "default"), function(rt) {
      if (!any(vapply(r$records, function(z) as.character(z$arm) %in% c(if (rt == "true") "oracle" else "default", "both"), NA))) return(NULL)   # no alfak of this rate: counted in n_without_alfak
      m <- as.data.frame(u3_stored_arm(r, rt)$members, stringsAsFactors = FALSE)
      m <- m[m$member %in% c("Am", "Ad"), , drop = FALSE]
      if (!nrow(m)) return(NULL)
      u3_row(dataset_id = meta$dataset_id[i], rate = rt, member = as.character(m$member), horizon = m$horizon, status = as.character(m$status), log_score = m$log_score)
    }))
  }))
}
# root, id and sha256 of the reference record of an arm in one row of a task table. At the default rate the columns def_k_* and def_n_*
# name the record; k_* and n_* hold the record of the true rate in BOTH tables, so there is no fall back on them.
u3_ref_cols <- function(row, arm) {
  a <- u3_nofit(arm); def <- grepl("\\+default$", arm)
  if (def && a == "T") stop("there is no true-landscape record at the default rate: ", arm, call. = FALSE)
  pre <- paste0(if (def) "def_" else "", c(K0 = "k", N = "n", T = "t")[[a]], "_")
  out <- lapply(stats::setNames(nm = c("root", "id", "sha")), function(f) {
    cn <- paste0(pre, f)
    if (!cn %in% names(row)) stop("column absent in the task table: ", cn, call. = FALSE)
    v <- as.character(row[[cn]])
    if (def && (length(v) != 1L || is.na(v) || !nzchar(v))) stop("column empty in the task table: ", cn, call. = FALSE)
    row[[cn]]
  })
  if (grepl("__default__", out$id, fixed = TRUE) != def) stop("the forecast id does not fit the rate of the arm ", arm, call. = FALSE)
  out
}
# forecast record of an arm for one row of the task table of its rate; roots: the label folders, first one that has the file
u3_record_of <- function(study, row, roots) function(arm) {
  a <- u3_nofit(arm)
  if (a %in% c("K0", "N", "T")) {
    z <- u3_ref_cols(row, arm); method <- c(K0 = "karst", N = "ref_neutral", T = "ref_true_landscape")[[a]]
    return(kl2g_read_record(z$root, study, method, row$rate_id, z$id, row$dataset_id, z$sha)$rec)
  }
  def <- grepl("\\+default$", arm)
  name <- if (def) file.path("forecasts_default", "default", a, row$rate_id, paste0(row$dataset_id, "__fc__ua__", a, "__", U3$engine, "__default.rds")) else
    file.path("forecasts", a, row$rate_id, paste0(row$dataset_id, "__fc__ua__", a, "__", U3$engine, ".rds"))
  for (root in roots) { r <- u3_read_rec(file.path(study, root, name)); if (!is.null(r)) return(r) }
  NULL
}
u3_bundle <- function(study, row, roots, rate) {
  dir <- if (rate == "true") "maps" else file.path("maps_default", "default")
  for (root in roots) { b <- u3_read_rec(file.path(study, root, dir, row$rate_id, paste0(row$dataset_id, "__ua__bundle.rds")), need_run = FALSE); if (!is.null(b)) return(b) }
  NULL
}

# ---- main ------------------------------------------------------------------------------------------------------------------------
u3_args <- function(args) {
  opt <- list(pilot = FALSE, label = NA_character_, tag = "u1", words = "new", `alfak-key` = "suffix", out = NA_character_, score = NA_character_, rate = "both")
  what <- args[1L]; i <- 2L
  while (i <= length(args)) {
    n <- sub("^--", "", args[i])
    if (n == "pilot") { opt$pilot <- TRUE; i <- i + 1L; next }
    if (!n %in% names(opt) || i == length(args)) stop("unknown option ", args[i], call. = FALSE)
    opt[[n]] <- args[i + 1L]; i <- i + 2L
  }
  if (!opt$words %in% c("new", "old") || !opt$`alfak-key` %in% c("suffix", "plain")) stop("--words new|old, --alfak-key suffix|plain", call. = FALSE)
  if (opt$words == "old" && !opt$pilot) stop("refused: the old key words are for the pilot check only", call. = FALSE)
  if (!opt$rate %in% c("true", "default", "both")) stop("--rate true|default|both", call. = FALSE)
  if (opt$rate != "both" && !identical(what, "units")) stop("refused: --rate is an option of units only", call. = FALSE)
  c(list(what = what), opt)
}
u3_main <- function(args) {
  o <- u3_args(args)
  study <- normalizePath(getwd())
  u3_setup(study)
  u3_set_names(o$pilot); U3$words <- o$words; U3$alfak_key <- o$`alfak-key`
  if (o$what == "setup") { cat("setup ok\n"); return(invisible(TRUE)) }
  label <- if (o$pilot) U3$label_pilot else {
    if (is.na(o$label)) stop("--label", call. = FALSE)
    u3_gate(study, o$label); file.path("results_hpc/ua", o$label)
  }
  out <- if (!is.na(o$out)) o$out else file.path(study, "results_hpc/ua", if (o$pilot) "ua_s2b_20260101" else o$label,
                                                 if (o$pilot) paste0("second_a5_", o$words, "_Ver5") else "second")
  P <- u3_paths(study, label, if (o$pilot) "u1" else o$tag)
  if (o$what == "compare") {
    score <- if (!is.na(o$score)) o$score else file.path(study, "results_hpc/ua", if (o$pilot) "ua_s2b_20260101/a5_new" else file.path(o$label, "score_s2b"))
    r <- u3_compare(out, score)
    lf <- list.files(out, pattern = "^layer(_default)?\\.tsv$", full.names = TRUE)
    u3_write(r, out, u3_free(out, "compare"))
    print(r, row.names = FALSE)
    ok <- u3_agrees(r)
    for (f in lf) {
      s <- u3_read_tsv(f); cat(basename(f), ": values", sum(as.numeric(s$n)), "; over tolerance", sum(as.numeric(s$n_over)), "; one side only", sum(as.numeric(s$one_side)), "\n")
      ok <- ok && sum(as.numeric(s$n_over), as.numeric(s$one_side)) == 0
    }
    missing <- setdiff(c("layer.tsv", "layer_default.tsv"), basename(lf))
    if (length(missing)) { ok <- FALSE; cat("missing:", paste(missing, collapse = ", "), "\n") }
    cat(if (isTRUE(ok)) "agrees\n" else "does not agree\n")
    return(invisible(TRUE))
  }
  # a part that finds its output there already stops, before anything is computed
  rates <- if (o$rate == "both") c("true", "default") else o$rate
  layer_name <- c(true = "layer.tsv", default = "layer_default.tsv")
  have <- if (o$what == "tables") list.files(out, pattern = "^ua_.*\\.tsv$", recursive = TRUE) else
    if (o$what == "units") layer_name[rates][file.exists(file.path(out, layer_name[rates]))] else character(0)
  if (length(have)) stop("refused: the output is there already in ", out, ": ", paste(have, collapse = ", "), call. = FALSE)
  tt <- u3_tasks(P$tasks[["true"]])
  s1 <- if (o$pilot) u3_tasks(file.path(study, U3$label1, "tables", "tasks_ua_s2a_units.tsv")) else NULL
  meta <- u3_meta(tt, o$pilot, s1)
  if (o$what == "tables") {
    td <- u3_tasks(P$tasks[["default"]]); meta_d <- u3_meta(td, o$pilot, s1)
    n <- vapply(U3$sets, function(s) sum(meta$set == s), 0L)
    cat("data sets by set:", paste(U3$sets, n, sep = "=", collapse = " "), "\n")
    if (!o$pilot) cat("counts as in spec part 2:", if (identical(unname(n), U3$n_main)) "yes" else "NO", "\n")
    cells <- u3_cells(study)
    Dt <- u3_data(study, P$units[["true"]], cells, U3$arms_true, meta)
    Dd <- u3_data(study, P$units[["default"]], cells, U3$arms_def, meta_d)
    alf <- u3_alfak(study, meta)
    res <- u3_all(Dt, Dd, meta, alf)
    for (nm in names(res)) u3_write(res[[nm]], if (nm == "ua_kh") file.path(out, "kh") else out, paste0(nm, ".tsv"))
    # ua_kh stands where the scorer has it; a copy at the top for the comparison
    u3_write(res$ua_kh, out, "ua_kh.tsv")
    cat("tables written:", length(res), "\n")
    d <- res$ua_decision; print(d[d$item != "reason", c("item", "set", "value")], row.names = FALSE)
    g <- res$ua_guardrails; print(g[, c("C", "id", "set", "state", "hangs")], row.names = FALSE)
    return(invisible(TRUE))
  }
  if (o$what == "units") {
    pick <- u3_layer_sample(meta)
    cat("data sets:", length(pick), "\n")
    roots <- if (o$pilot) c(label, U3$label1) else label
    cells <- u3_cells(study)
    for (rate in rates) {
      tk <- if (rate == "true") tt else u3_tasks(P$tasks[["default"]])
      files <- u3_unit_files(P$units[[rate]])
      res <- lapply(pick, function(ds) {
        row <- tk[tk$dataset_id == ds, , drop = FALSE]
        if (nrow(row) != 1L) return(u3_miss("no_task_row"))
        UR <- u3_read_rec(files[[ds]], need_run = FALSE)
        B <- u3_bundle(study, row, roots, rate)
        TG <- kus_read_target(study, row$target_root, row$rate_id, ds)$target
        if (is.null(B) || is.null(B$nodes) || is.null(TG)) return(u3_miss(if (is.null(TG)) "no_target" else "no_bundle"))
        sm <- as.data.frame(u3_stored_arm(u3_stored(study, meta[meta$dataset_id == ds, , drop = FALSE]), rate)$members, stringsAsFactors = FALSE)
        stored_tv <- if ("truth_valid" %in% names(sm)) { k0 <- sm[sm$member == "K0", ]; stats::setNames(as.logical(k0$truth_valid), as.character(k0$horizon)) } else NULL
        tv <- u3_truth_valid(list(truth_valid = stored_tv, condition_id = row$condition_id, design_id = row$design_id, generator = row$generator), cells)
        u3_layer_one(B, TG, UR, u3_record_of(study, row, roots), tv, u3_truth_valid(UR, cells))
      })
      s <- u3_layer_sum(u3_rbind(res))
      u3_write(s, out, layer_name[[rate]])
      cat("unit records,", rate, "rate: values", sum(s$n), "; over tolerance", sum(s$n_over), "; one side only", sum(s$one_side), "\n")
      if (sum(s$n_over, s$one_side)) print(s[s$n_over + s$one_side > 0, c("quantity", "n", "n_over", "max_abs", "one_side")], row.names = FALSE)
    }
    return(invisible(TRUE))
  }
  stop("unknown part: ", o$what, call. = FALSE)
}
u3_free <- function(dir, stem) { n <- paste0(stem, ".tsv"); i <- 1L; while (file.exists(file.path(dir, n))) { i <- i + 1L; n <- paste0(stem, "_", i, ".tsv") }; n }

if (!nzchar(Sys.getenv("U3_NO_MAIN")) && sys.nframe() == 0L) u3_main(commandArgs(trailingOnly = TRUE))
