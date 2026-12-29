# kn_ua_2a2_second.R -- line UA, step 2A.12s: the second program of stage 2A-2. Written from design/D_UA_STAGE2A2_r4.md,
# design/D_UA_STAGE2A_r3.md, briefs/UA_2A.12_formats.md, briefs/UA_2A.6_formats.md, the answers of main (2A.6, 2A.9) and the
# section "Conventions for the second program" only.
# Ver2: the rulings of main on the open readings (briefs/UA_2A.12_answers.md, parts 1 to 3): default records in their own
# folder; copies of ua_fig2d; the rule of 5.2 and its mark; beside tables without references; guardrail rows always written;
# 50-draw line, trigger, row of rung P, V3 results; units of 5.2 in all sets; valid units of an arm; sheet rows; distances
# from the vectors as they stand in the records. Original: kn_ua_2a2_second.R (list d579d5ef...). Starting point: kn_ua_s2a2_recompute_Ver7.R (the second program of
# 2A-1, copied and extended). No look into the scorer or any library of stage 2A-2.
# Taken from the study: resample indices (fm_boot_indices), fm_w1, fm_cn, fm_on, kn_run2_seed, guarded readers, and the
# second propagator kua_det2 (R/kn_ua_det_check2.R). Everything else is computed here. Names start with u3_ / U3.
#
# usage (from the study folder):
#   kn_ua_2a2_second.R PART [--set S] [--engine E] [--chunk I --of N] [--out DIR] [--scoring main|default]
#   PART = setup | tables | signal (both need --set --engine) | sheet | cross (needs sheet) | draw |
#          layer --chunk I --of N | compare
# Only compare reads the scorer's tables, and it prints counts and differences only.

U3 <- new.env()
U3$n_boot <- 10000L
U3$min_base <- 6L
U3$min_units <- 20L
U3$margin <- 0.10
U3$label <- "results_hpc/ua/ua_s2a2_20261226"
U3$label1 <- "results_hpc/ua/ua_s2a_20261225"
U3$sets <- c("pilot_own_pool3", "pilot_cpl_old15", "pilot_bg-G", "pilot_bg-MG")
U3$main <- U3$sets[1:2]
U3$controls <- U3$sets[3:4]
U3$engines <- c("abm5", "det")
U3$days <- c(11, 26, 70)
U3$old_arms <- c("K0", "N", "T", "K0m", "F1a-m", "F1b-m", "F1c-m")
U3$bases_arm <- c("1" = "K0m", "2" = "F1b-m")
U3$shr <- c("z", "z.c1", "z.c4", "z.sm", "z.tier")
U3$draw_sfx <- c("p", "zp", "p.cal", "p50", "zp50")
U3$dist <- c("d_true", "d_all", "d_own", "d_still", "d_true_own", "d_score")
U3$strata <- c("majors", "domain_with_cells", "domain_without_cells", "dropped", "outside_without_cells")
U3$denoms <- c("s_floor", "s_model", "s_cal")
U3$cells_file <- "results/qualification/truth_invalid_cells.tsv"
U3$cells_sha <- "cc84881a96a2258c1e7cf07b865ba5b0b3cd194c2b21b937bd51c259a5e19d6d"
U3$cells_label <- "truth-invalid at this design"
U3$level_msg <- "mean level not positive"
U3$sourced <- c("R/kn_boot_guard.R", "R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_e4_lib.R", "R/kn_l2d_gap_lib.R",
                "R/kn_l2d_gap_io.R", "R/kn_ua_s1_lib.R", "R/kn_ua_s1_io.R", "R/kn_measures.R", "R/kn_forecast_measures.R",
                "R/kn_ua_det_check2.R")
U3$code_list <- "results_local/ua/code/code_set_ua_2a2_second_Ver2.txt"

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
u3_suffix <- function(a) ifelse(grepl("\\+", a), sub("^[^+]*", "", a), "")

# base arm and setting of an arm name (without the fit)
u3_parse <- function(arm) {
  a <- u3_nofit(arm)
  for (b in c("F1b-m", "K0m")) {
    if (a == b) return(list(base = b, setting = "", branch = if (b == "K0m") "1" else "2"))
    if (startsWith(a, paste0(b, "-"))) {
      s <- substring(a, nchar(b) + 2L)
      if (s %in% c(U3$shr, U3$draw_sfx)) return(list(base = b, setting = s, branch = if (b == "K0m") "1" else "2"))
    }
  }
  list(base = a, setting = "", branch = NA_character_)
}
u3_is_draw <- function(arm) u3_parse(arm)$setting %in% U3$draw_sfx

# ---- statistics -------------------------------------------------------------------------------------------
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
# the other draw: own seed, own code
u3_idx_other <- function(ids, key) {
  n <- length(ids)
  set.seed(strtoi(substr(digest::digest(paste0("UA2A2_second|", key), algo = "sha256", serialize = FALSE), 1L, 7L), 16L),
           kind = "Mersenne-Twister")
  matrix(1L + as.integer(floor(stats::runif(n * U3$n_boot) * n)), nrow = U3$n_boot)
}
# median over bases of base means of the columns of `x` (a list), intervals from the same resamples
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
# terms: list of list(x, p, sign); the statistic is the mean over days of sum_k sign_k * rho(x_k, p_k)
# rule "new": 6 bases and 20 units on EACH of the days 11, 26, 70; rule "fig2d": the days with 20 units, fixed by the full table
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
# keys (formats 4)
u3_old <- function(a, engine) a %in% U3$old_arms && engine %in% U3$engines
u3_k <- function(set, engine, a, b = NULL) {
  old <- u3_old(a, engine) && (is.null(b) || u3_old(b, engine))
  paste0(if (old) "UA|2A|" else "UA|2A2|", set, "|", engine, "|", a, if (!is.null(b)) paste0("-", b))
}
u3_new <- function(set, engine, a, b = NULL) paste0("UA|2A2|", set, "|", engine, "|", a, if (!is.null(b)) paste0("-", b))

# ---- unit records -> long tables --------------------------------------------------------------------------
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
# stored distances of 2A-1 (unit records of stage 2A-1): dataset_id, arm, engine, horizon, d_base, pred0
u3_old_table <- function(records) u3_rbind(lapply(records, function(r) {
  m <- as.data.frame(r$members, stringsAsFactors = FALSE)
  data.frame(dataset_id = as.character(r$dataset_id), arm = as.character(m$arm), engine = as.character(m$engine),
             horizon = m$horizon, d_base = m$d_base, pred0 = m$pred0, stringsAsFactors = FALSE)
}))

# one set and engine: a table of units and, per arm, the member rows aligned to it
u3_wide <- function(D, set, engine) {
  m <- D$mem[D$mem$set %in% set & D$mem$engine == engine, , drop = FALSE]
  if (is.null(m) || !nrow(m)) return(list(set = set, engine = engine, units = NULL, arms = character(0), A = list()))
  key <- paste(m$dataset_id, m$horizon, sep = "\r")
  u <- m[!duplicated(key), c("dataset_id", "base", "design_id", "rate_id", "horizon", "valid", "n_major"), drop = FALSE]
  u <- u[order(paste(u$dataset_id, u$horizon, sep = "\r"), method = "radix"), , drop = FALSE]
  uk <- paste(u$dataset_id, u$horizon, sep = "\r")
  u$interval <- u3_interval_of(u$design_id); u$bin <- u3_bin(u$horizon, u$interval)
  old <- D$old
  if (!is.null(old)) old <- old[old$engine == engine, , drop = FALSE]
  arms <- u3_radix(m$arm)
  A <- lapply(stats::setNames(nm = arms), function(a) {
    s <- m[m$arm == a, , drop = FALSE]
    j <- match(uk, paste(s$dataset_id, s$horizon, sep = "\r"))
    s <- s[j, , drop = FALSE]
    s$has <- !is.na(j)
    s$cnt <- s$cnt %in% TRUE
    s$d_base_old <- NA_real_; s$pred0_old <- NA_real_
    if (!is.null(old) && a %in% U3$old_arms) {
      o <- old[old$arm == a, , drop = FALSE]
      j <- match(uk, paste(o$dataset_id, o$horizon, sep = "\r"))
      s$d_base_old <- o$d_base[j]; s$pred0_old <- o$pred0[j]
    }
    s
  })
  list(set = set, engine = engine, units = u, arms = arms, A = A)
}
# references of the arm's scoring: K0, N, T; at the default rate K0+default, N+default (T only where stored)
u3_refs <- function(W) {
  if (any(grepl("\\+default$", W$arms))) c("K0+default", "N+default") else c("K0", "N", "T")
}
# units of a comparison: valid truth and a counting score of every named arm and of the references
u3_comp <- function(W, arms) {
  n <- if (is.null(W$units)) 0L else nrow(W$units)
  keep <- if (n) W$units$valid %in% TRUE else logical(0)
  for (z in unique(c(arms, u3_refs(W)))) keep <- keep & (if (z %in% W$arms) W$A[[z]]$cnt else rep(FALSE, n))
  which(keep)
}
# pairs (formats 5)
u3_pairs <- function(W) {
  arms <- W$arms; refs <- u3_refs(W)
  u3_rbind(lapply(arms, function(a) {
    pa <- u3_parse(a); sfx <- u3_suffix(a)
    r <- refs
    if (startsWith(a, "F1")) r <- c(r, paste0("K0m", sfx))
    if (!is.na(pa$branch) && nzchar(pa$setting)) {
      s <- pa$setting; X <- pa$base
      if (s %in% c(U3$shr, "p", "zp", "p.cal")) r <- c(r, paste0(X, sfx))
      if (s == "zp") r <- c(r, paste0(X, "-z", sfx))
      if (s == "p50") r <- c(r, paste0(X, "-p", sfx))
      if (s == "zp50") r <- c(r, paste0(X, "-zp", sfx))
    }
    r <- setdiff(unique(r[r %in% arms]), a)
    if (length(r)) data.frame(arm = a, ref = r, stringsAsFactors = FALSE) else NULL
  }))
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

# ---- tables without signals, one set and engine -------------------------------------------------------------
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
u3_tab_diff <- function(W, P = u3_pairs(W)) {
  main <- u3_rbind(lapply(seq_len(NROW(P)), function(j) u3_diff_one(W, P$arm[j], P$ref[j])))
  byday <- u3_rbind(lapply(seq_len(NROW(P)), function(j) {
    a <- P$arm[j]; b <- P$ref[j]; i <- u3_comp(W, c(a, b))
    u3_rbind(lapply(U3$days, function(h) {
      r <- u3_diff_one(W, a, b, i[W$units$horizon[i] == h], paste0(u3_new(W$set, W$engine, a, b), "|day", h))
      cbind(r[, 1:4], horizon = h, r[, -(1:4)])
    }))
  }))
  byrate <- u3_rbind(lapply(seq_len(NROW(P)), function(j) {
    a <- P$arm[j]; b <- P$ref[j]; i <- u3_comp(W, c(a, b))
    u3_rbind(lapply(u3_radix(W$units$rate_id[i]), function(rt) {
      r <- u3_diff_one(W, a, b, i[W$units$rate_id[i] == rt], paste0(u3_new(W$set, W$engine, a, b), "|rate:", rt))
      cbind(r[, 1:4], rate_id = rt, reading = "log score", r[, -(1:4)])
    }))
  }))
  w1 <- u3_rbind(lapply(seq_len(NROW(P)), function(j) {
    a <- P$arm[j]; b <- P$ref[j]; i <- u3_comp(W, c(a, b))
    d <- W$A[[a]]$d_score[i] - W$A[[b]]$d_score[i]; k <- is.finite(d); i <- i[k]; d <- d[k]
    s <- u3_stat(list(d), W$units$base[i], paste0(u3_new(W$set, W$engine, a, b), "|w1"))
    u3_row(set = W$set, engine = W$engine, arm = a, ref = b, n_units = length(i), n_base = s$n_base, D = s$value, lo = s$lo, hi = s$hi)
  }))
  list(ua_diff = main, ua_diff_by_day = byday, ua_by_rate = byrate, ua_w1_diff = w1)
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
u3_tab_lost <- function(W) {
  if (W$engine != "det") return(NULL)
  u3_rbind(lapply(W$arms, function(a) u3_rbind(lapply(U3$days, function(d) {
    x <- W$A[[a]]$lost
    i <- which(W$units$horizon == d & is.finite(x))
    if (!length(i)) return(NULL)
    s <- u3_stat(list(x[i]), W$units$base[i], paste0(u3_k(W$set, "det", a), "|lost|", d))
    u3_row(set = W$set, engine = "det", arm = a, horizon = d, n_units = length(i), n_base = s$n_base, value = s$value, lo = s$lo, hi = s$hi)
  }))))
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
u3_tables_set <- function(W) {
  if (is.null(W$units)) return(list())
  k0 <- u3_refs(W)[1L]
  P <- u3_pairs(W)
  res <- list(ua_ls = u3_tab_value(W, "log_score", "", k0), ua_w1 = u3_tab_value(W, "d_score", "|w1", k0),
              ua_start_share = u3_tab_value(W, "start_share", "|start", k0))
  res <- c(res, u3_tab_diff(W, P))
  res$ua_per_major <- u3_rbind(lapply(seq_len(NROW(P)), function(j) u3_per_major_one(W, P$arm[j], P$ref[j])))
  res$ua_lost <- u3_tab_lost(W)
  c(res, u3_tab_beside(W))
}

# ---- signal tables --------------------------------------------------------------------------------------
u3_both_old <- function(W, a, b) u3_old(a, W$engine) && u3_old(b, W$engine)
# Fig. 2d (rule of 2A-1); stored distances where both arms are of 2A-1
u3_fig2d_one <- function(W, a, b, draw = u3_idx_main) {
  i <- u3_comp(W, c(a, b))
  stored <- u3_both_old(W, a, b)
  A <- W$A[[a]]; B <- W$A[[b]]
  x <- if (stored) A$d_base_old[i] else A$d_true[i]
  pa <- if (stored) A$pred0_old[i] else A$d_all[i]
  pb <- if (stored) B$pred0_old[i] else B$d_all[i]
  s <- u3_signal(W$units$base[i], W$units$horizon[i], list(list(x = x, p = pa, sign = 1), list(x = x, p = pb, sign = -1)),
                 paste0(u3_k(W$set, W$engine, a, b), "|fig2d"), "fig2d", draw)
  src <- if (stored) "stored" else "seeded"
  row <- u3_row(set = W$set, engine = W$engine, arm = a, ref = b, distances = src, n_units = s$n_units, n_base = s$n_base,
                estimate = s$estimate, ci_low = s$lo, ci_high = s$hi, horizons = s$horizons,
                status = if (s$status == "ok") "ok" else "not evaluable")
  days <- u3_rbind(lapply(s$days, function(z) u3_row(set = W$set, engine = W$engine, arm = a, ref = b, horizon = z$horizon,
            n_units = z$n_units, rho_a = z$rho[1L], rho_b = z$rho[2L], diff = z$rho[1L] - z$rho[2L], distances = src)))
  list(row = row, days = days)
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
# signal from the own start of every arm (units: the comparison with K0), with its values by day
u3_tab_own_arm <- function(W) {
  k0 <- u3_refs(W)[1L]
  sel <- list(); byday <- list()
  for (a in W$arms) {
    i <- u3_comp(W, c(a, k0))
    s <- u3_own(W, a, NULL, i, paste0(u3_new(W$set, W$engine, a), "|sel"))
    sel <- c(sel, list(u3_sel_row(W, a, "-", "signal from the own start", s)))
    byday <- c(byday, list(u3_byday(W, a, NULL, i)))
  }
  list(sel = sel, byday = byday)
}
u3_tab_signal <- function(W) {
  if (is.null(W$units)) return(list())
  refs <- u3_refs(W); k0 <- refs[1L]
  P <- u3_pairs(W); P <- P[P$ref != "T", , drop = FALSE]
  fig <- lapply(seq_len(NROW(P)), function(j) u3_fig2d_one(W, P$arm[j], P$ref[j]))
  ua_fig2d <- u3_rbind(lapply(fig, `[[`, "row")); ua_fig2d_by_day <- u3_rbind(lapply(fig, `[[`, "days"))
  own <- u3_tab_own_arm(W)
  sel <- own$sel; byday <- own$byday; rate <- list()
  byday_of <- function(a, b, i) u3_byday(W, a, b, i)
  for (j in seq_len(NROW(P))) {
    a <- P$arm[j]; b <- P$ref[j]; i <- u3_comp(W, c(a, b))
    key <- paste0(u3_new(W$set, W$engine, a, b), "|sel")
    sel <- c(sel, list(u3_sel_row(W, a, b, "difference from the own start", u3_own(W, a, b, i, key))))
    f <- fig[[j]]$row
    sel <- c(sel, list(u3_row(set = W$set, engine = W$engine, arm = a, ref = b, kind = "difference from all starting cells",
      n_units = f$n_units, n_base = f$n_base, estimate = f$estimate, lo = f$ci_low, hi = f$ci_high, status = f$status)))
    byday <- c(byday, list(byday_of(a, b, i)))
    for (rt in u3_radix(W$units$rate_id[i])) {
      s <- u3_own(W, a, b, i[W$units$rate_id[i] == rt], paste0(u3_new(W$set, W$engine, a, b), "|rate:", rt, "|sel"))
      rate <- c(rate, list(u3_row(set = W$set, engine = W$engine, arm = a, ref = b, rate_id = rt, n_units = s$n_units, n_base = s$n_base,
                                  estimate = if (s$status == "ok") s$estimate else NA_real_, lo = s$lo, hi = s$hi, status = s$status)))
    }
  }
  res <- list(ua_fig2d = ua_fig2d, ua_fig2d_by_day = ua_fig2d_by_day, ua_sel = u3_rbind(sel), ua_sel_by_day = u3_rbind(byday),
              ua_sel_rate = u3_rbind(rate))
  if (W$engine == "abm5") res$ua_forms <- u3_tab_forms(W)
  res
}
u3_tab_forms <- function(W) {
  pairs <- list(c("F1a-m", "F1b-m"), c("F1a-m", "F1c-m"), c("F1b-m", "F1c-m"))
  u3_rbind(lapply(pairs, function(p) {
    a <- p[1L]; b <- p[2L]
    if (!all(p %in% W$arms)) return(NULL)
    i <- u3_comp(W, p)
    row <- function(reading, value, lo, hi) u3_row(set = W$set, engine = W$engine, arm = a, ref = b, reading = reading, value = value, lo = lo, hi = hi)
    ls <- u3_stat(list(W$A[[a]]$log_score[i] - W$A[[b]]$log_score[i]), W$units$base[i], paste0(u3_new(W$set, W$engine, a, b), "|forms:ls"))
    d <- W$A[[a]]$d_score[i] - W$A[[b]]$d_score[i]; k <- is.finite(d)
    w1 <- u3_stat(list(d[k]), W$units$base[i][k], paste0(u3_new(W$set, W$engine, a, b), "|forms:w1"))
    s <- u3_own(W, a, b, i, paste0(u3_new(W$set, W$engine, a, b), "|forms:sel"))
    f <- u3_fig2d_one(W, a, b)$row
    rbind(row("log score", ls$value, ls$lo, ls$hi), row("W1", w1$value, w1$lo, w1$hi),
          row("signal from the own start", if (s$status == "ok") s$estimate else NA_real_, s$lo, s$hi),
          row("signal from all starting cells", f$estimate, f$ci_low, f$ci_high))
  }))
}

# ---- readings D and I, the rule of 5.2 ------------------------------------------------------------------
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
# arms: for units X the two bases; for units C the two configurations
u3_tab_d_i <- function(W, arms, units, draw = u3_idx_main) {
  if (is.null(W$units) || !all(arms %in% W$arms)) return(NULL)
  N_ <- u3_refs(W)[2L]
  i <- u3_comp(W, arms); bad <- u3_bad_arms(W)
  u3_rbind(lapply(unique(arms), function(a) u3_rbind(lapply(c("D", "I"), function(r) u3_d_i_one(W, a, N_, i, units, r, bad, draw)))))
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
# C = c(C1, C2). ua_guard52: main sets; the rows on the units of 5.2 in ua_sel and ua_d_i: every set of Ws
u3_tab_c <- function(Ws, C, draw = u3_idx_main, with_sel = TRUE) {
  g <- list(); sel <- list(); di <- list()
  for (W in Ws) {
    if (is.null(W$units) || !all(C %in% W$arms)) next
    refs <- u3_refs(W); K0_ <- refs[1L]; N_ <- refs[2L]
    i <- u3_comp(W, C); bad <- u3_bad_arms(W)
    for (cc in unique(C)) {
      if (W$set %in% U3$main) g <- c(g, list(u3_guard52_one(W, cc, i, bad, draw)))
      if (with_sel) sel <- c(sel, list(u3_sel52(W, cc, N_, i, bad, draw), u3_sel52(W, cc, K0_, i, bad, draw)))
    }
    if (with_sel && all(c(K0_, N_) %in% W$arms)) sel <- c(sel, list(u3_sel52(W, K0_, N_, i, bad, draw)))
    di <- c(di, list(u3_tab_d_i(W, C, "C", draw)))
  }
  list(ua_guard52 = u3_rbind(g), ua_sel52 = u3_rbind(sel), ua_d_i_C = u3_rbind(di))
}

# ---- F-a ----------------------------------------------------------------------------------------------------
# fa: rows of the unit records (branch arm nodes distance n_nodes rmse) with meta columns, one set
u3_fa_values <- function(fa) {
  fa$rmse[!(fa$n_nodes >= 5)] <- NA_real_
  fa
}
u3_tab_fa <- function(D, set, draw = u3_idx_main) {
  fa <- D$fa
  if (is.null(fa)) return(NULL)
  fa <- u3_fa_values(fa[fa$set %in% set & fa$land_valid %in% TRUE, , drop = FALSE])
  if (!nrow(fa)) return(NULL)
  fa$arm <- as.character(fa$arm); fa$branch <- as.character(fa$branch); fa$nodes <- as.character(fa$nodes)
  groups <- unique(fa[, c("branch", "arm", "nodes", "distance")])
  u3_rbind(lapply(seq_len(nrow(groups)), function(j) {
    g <- groups[j, ]
    pick <- function(a) fa[fa$arm == a & fa$branch == g$branch & fa$nodes == g$nodes & fa$distance == g$distance, , drop = FALSE]
    x <- pick(g$arm); base_arm <- u3_parse(g$arm)$base; y <- pick(base_arm)
    ha <- x[is.finite(x$rmse), , drop = FALSE]
    key <- paste0("UA|2A2|", set, "|-|", g$arm, "|fa:", g$distance, "|", g$nodes)
    s <- u3_stat(list(ha$rmse), ha$base, key, draw)
    ids <- union(x$dataset_id, y$dataset_id)
    va <- x$rmse[match(ids, x$dataset_id)]; vb <- y$rmse[match(ids, y$dataset_id)]
    bs <- c(x$base, y$base)[match(ids, c(x$dataset_id, y$dataset_id))]
    both <- is.finite(va) & is.finite(vb)
    r <- c(value = NA_real_, lo = NA_real_, hi = NA_real_); nb <- 0L
    if (any(both)) {
      ma <- u3_base_means(va[both], bs[both]); mb <- u3_base_means(vb[both], bs[both])
      rat <- ma / mb; rat <- rat[is.finite(rat)]; nb <- length(rat)
      if (nb) r["value"] <- stats::median(rat)
      if (nb >= U3$min_base) {
        idx <- draw(u3_radix(names(rat)), paste0("UA|2A2|", set, "|-|", g$arm, "-", base_arm, "|fa:", g$distance, "|", g$nodes))
        r[c("lo", "hi")] <- u3_ci(u3_boot_median(unname(rat[u3_radix(names(rat))]), idx))
      }
    }
    u3_row(set = set, branch = g$branch, arm = g$arm, nodes = g$nodes, distance = g$distance, ref = base_arm,
           n_data_sets = nrow(ha), n_base = s$n_base, rmse = s$value, rmse_lo = s$lo, rmse_hi = s$hi,
           n_data_sets_ratio = sum(both), n_data_sets_left = length(ids) - sum(both), n_base_ratio = nb,
           ratio = unname(r["value"]), ratio_lo = unname(r["lo"]), ratio_hi = unname(r["hi"]))
  }))
}

# ---- guardrails, steps, V3, 50-draw line, trigger, configurations ----------------------------------------
u3_signal_ids <- c("F-c signal from the own start", "F-c signal from all starting cells")
# one comparison of guardrails; Ws: list by set of wide tables of the engine; fa: list by main set of ua_fa
u3_guard_rows <- function(Ws, fa, arm, ref, reading, rung, engine, cache = new.env(), draw = u3_idx_main) {
  row <- function(set, id, value, bound, n_base, n_units, state)
    u3_row(arm = arm, ref = ref, engine = engine, reading = reading, rung = rung, id = id, set = set, value = value,
           bound = bound, n_base = n_base, n_units = n_units, state = state)
  st <- function(readable, ok) if (!readable) "unreadable" else if (ok) "holds" else "broken"
  memo <- function(k, f) { if (is.null(cache[[k]])) cache[[k]] <- f(); cache[[k]] }
  out <- list()
  basearm <- u3_parse(arm)$base
  for (set in names(Ws)) {
    W <- Ws[[set]]
    have_arm <- !is.null(W$units) && arm %in% W$arms
    have <- have_arm && ref %in% W$arms
    refs <- if (is.null(W$units)) c("K0", "N") else u3_refs(W)
    N_ <- refs[2L]
    bad <- if (is.null(W$units)) character(0) else u3_bad_arms(W)
    none <- function(id, bound) row(set, id, NA_real_, bound, 0L, 0L, "unreadable")
    if (set %in% U3$main && rung == "Z") {
      for (d in 0:2) {
        f <- fa[[set]]
        r <- if (is.null(f)) NULL else f[f$arm == arm & f$nodes == "all" & f$distance == d, , drop = FALSE]
        nb <- if (NROW(r)) r$n_base_ratio else 0L; v <- if (NROW(r)) r$ratio else NA_real_
        out <- c(out, list(u3_row(arm = arm, ref = basearm, engine = engine, reading = reading, rung = rung,
          id = paste("F-a error of the map, distance", d), set = set, value = v, bound = 1.02, n_base = nb,
          n_units = if (NROW(r)) r$n_data_sets_ratio else 0L, state = st(nb >= U3$min_base && is.finite(v), isTRUE(v <= 1.02)))))
      }
    }
    if (set %in% U3$controls) {
      if (have) {
        d <- memo(paste("diff", set, arm, ref), function() u3_diff_one(W, arm, ref, draw = draw))
        out <- c(out, list(row(set, "F-b log score", d$lo, -0.02, d$n_base, d$n_units, st(d$n_base >= U3$min_base, isTRUE(d$lo >= -0.02)))))
      } else out <- c(out, list(none("F-b log score", -0.02)))
    }
    if (set %in% U3$main) {
      sig <- function(id, s, value, bound, ok, used) {
        readable <- s$status == "ok" && !any(used %in% bad)
        row(set, id, value, bound, s$n_base, s$n_units, st(readable, ok))
      }
      fig <- function(b) memo(paste("fig", set, arm, b), function() {
        f <- u3_fig2d_one(W, arm, b, draw)$row
        list(status = if (f$status == "ok") "ok" else "not read", n_base = f$n_base, n_units = f$n_units, estimate = f$estimate, lo = f$ci_low)
      })
      if (reading == "own") {
        if (have) {
          s <- memo(paste("own", set, arm, ref), function() u3_own(W, arm, ref, key = paste0(u3_new(set, engine, arm, ref), "|sel"), draw = draw))
          out <- c(out, list(sig("F-c signal from the own start", s, s$estimate, -0.03, isTRUE(s$estimate >= -0.03), c(arm, ref))))
          f <- fig(ref)
          out <- c(out, list(sig("F-c signal from all starting cells", f, f$estimate, -0.03, isTRUE(f$estimate >= -0.03), c(arm, ref))))
        } else out <- c(out, list(none("F-c signal from the own start", -0.03), none("F-c signal from all starting cells", -0.03)))
      } else {
        if (have_arm && N_ %in% W$arms) {
          f <- fig(N_)
          out <- c(out, list(sig("F-c Fig. 2d above N", f, f$lo, 0, isTRUE(f$lo > 0), c(arm, N_))))
        } else out <- c(out, list(none("F-c Fig. 2d above N", 0)))
        if (have) {
          f <- fig(ref)
          out <- c(out, list(sig("F-c Fig. 2d against K0", f, f$estimate, -0.03, isTRUE(f$estimate >= -0.03), c(arm, ref))))
        } else out <- c(out, list(none("F-c Fig. 2d against K0", -0.03)))
      }
      if (have) {
        p <- u3_per_major_one(W, arm, ref)
        out <- c(out, list(row(set, "F-c per-major error", p$arm_median, 1.05 * p$ref_median, p$n_base, p$n_units,
                               st(p$n_base >= U3$min_base && !is.na(p$ratio), isTRUE(p$arm_median <= 1.05 * p$ref_median)))))
      } else out <- c(out, list(none("F-c per-major error", NA_real_)))
    }
    v <- if (have_arm) which(u3_valid_of(W, arm)) else integer(0)
    if (length(v)) {
      has_score <- W$A[[arm]]$cnt[v]
      wrong <- any(W$A[[arm]]$fm_ok %in% FALSE)
      out <- c(out, list(row(set, "F-d missing units and fm_check_run", mean(!has_score), 0.05, length(unique(W$units$base[v])), length(v),
                             st(TRUE, 100 * sum(!has_score) <= 5 * length(v) && !wrong))))
    } else out <- c(out, list(none("F-d missing units and fm_check_run", 0.05)))
  }
  u3_rbind(out)
}
# state of a set of guardrail rows: broken before unreadable
u3_state_of <- function(g, sets = U3$sets) {
  if (is.null(g)) return("unreadable")
  if (any(g$state == "broken")) "broken" else if (any(g$state == "unreadable")) "unreadable" else "holds"
}
u3_up <- function(w) any(w == "better") && all(w %in% c("better", "ahead, size open"))
u3_words <- function(Ws, a, b, draw = u3_idx_main) vapply(U3$main, function(s) {
  W <- Ws[[s]]
  if (is.null(W$units) || !all(c(a, b) %in% W$arms)) "not read" else u3_diff_one(W, a, b, draw = draw)$word
}, "")
# V3 of the Z step of one branch: one row for each main set
u3_v3 <- function(Wa, Wd, branch) {
  X <- unname(U3$bases_arm[branch]); Z <- paste0(X, "-z")
  there <- function(W) !is.null(W$units) && all(c(X, Z) %in% W$arms)
  rows <- u3_rbind(lapply(U3$main, function(s) {
    x <- if (there(Wa[[s]])) u3_diff_one(Wa[[s]], Z, X) else list(D = NA_real_, lo = NA_real_, hi = NA_real_)
    d <- if (there(Wd[[s]])) u3_diff_one(Wd[[s]], Z, X)$D else NA_real_
    res <- if (!is.finite(x$lo) || !is.finite(x$hi)) "no interval" else if (x$lo > 0 || x$hi < 0) {
      if (!is.finite(d)) "no DET value" else if ((x$lo > 0 && d > 0) || (x$hi < 0 && d < 0)) "agree" else "disagree"
    } else "interval holds 0"
    u3_row(branch = branch, set = s, abm_D = x$D, abm_lo = x$lo, abm_hi = x$hi, det_D = d, result = res)
  }))
  rows$verdict <- u3_v3_verdict(rows)
  rows
}
u3_v3_verdict <- function(rows) {
  if (any(rows$result == "disagree")) "failed" else if (any(rows$result %in% c("no interval", "no DET value"))) "not read" else
    if (any(rows$result == "agree")) "passed" else "V3 of 2A-1 stands"
}
# 50 draws against 20 and the share of values at or below 0
u3_tab_draws <- function(D, Ws, draw = u3_idx_main) {
  out <- list()
  for (s in names(Ws)) {
    W <- Ws[[s]]
    if (is.null(W$units)) next
    for (a50 in grep("-z?p50$", W$arms, value = TRUE)) {
      a20 <- sub("50$", "", a50)
      if (!a20 %in% W$arms) next
      i <- u3_comp(W, c(a50, a20))
      d <- W$A[[a50]]$log_score[i] - W$A[[a20]]$log_score[i]
      st <- u3_stat(list(d), W$units$base[i], paste0(u3_new(s, "det", a50, a20), "|draws:50"), draw)
      per <- if (length(i)) vapply(split(d, W$units$dataset_id[i]), mean, 0) else numeric(0)
      out <- c(out, list(u3_row(set = s, arm = a50, ref = a20, reading = "50 against 20", n_data_sets = length(per), n_base = st$n_base,
        value = st$value, lo = st$lo, hi = st$hi, abs_median = if (length(per)) stats::median(abs(per)) else NA_real_,
        abs_p90 = if (length(per)) unname(stats::quantile(abs(per), 0.9)) else NA_real_)))
    }
    st0 <- D$state[D$state$set %in% s & D$state$engine == "det", , drop = FALSE]
    for (a in u3_radix(st0$arm)) {
      if (!u3_is_draw(a)) next
      x <- st0[st0$arm == a & is.finite(st0$share_le0), , drop = FALSE]
      q <- u3_stat(list(x$share_le0), x$base, paste0(u3_new(s, "det", a), "|draws:le0"), draw)
      out <- c(out, list(u3_row(set = s, arm = a, ref = "-", reading = "share at 0 or less", n_data_sets = nrow(x), n_base = q$n_base,
        value = q$value, lo = q$lo, hi = q$hi, abs_median = NA_real_, abs_p90 = NA_real_)))
    }
  }
  u3_rbind(out)
}
# line of 0.005 for the arm of X*: |value| <= 0.005 on each main set; not read as soon as one main set cannot be read
u3_line50 <- function(draws, arm50) {
  r <- if (is.null(draws)) NULL else draws[draws$arm == arm50 & draws$reading == "50 against 20" & draws$set %in% U3$main, , drop = FALSE]
  if (NROW(r) < 2L || any(r$n_base < U3$min_base) || any(!is.finite(r$value))) return("not read")
  if (all(abs(r$value) <= 0.005)) "holds" else "fails"
}
# V3 is named first, then the line
u3_trigger_of <- function(line, v3, words) {
  if (v3 %in% c("failed", "not read")) return("not read: V3")
  if (line == "fails") return("not read: line fails")
  if (line == "not read") return("not read: line not read")
  if (any(words == "better") && !any(words %in% c("worse", "behind, size open", "not read"))) "yes" else "no"
}
# the whole decision chain for one setting of --step-guardrails
u3_decide <- function(Wa, Wd, fa, draws, sheet_state, setting, cache = new.env(), draw = u3_idx_main) {
  steps <- list(); trig <- list(); conf <- list(); guard <- list(); v3 <- list()
  for (br in c("1", "2")) {
    X <- unname(U3$bases_arm[br]); Z <- paste0(X, "-z")
    z_read <- !(br == "1" && identical(sheet_state, "not read"))
    wz <- u3_words(Wa, Z, X, draw)
    g_own <- u3_guard_rows(Wa, fa, Z, X, "own", "Z", "abm5", cache, draw)
    g_r3 <- u3_guard_rows(Wa, fa, Z, "K0", "r3", "Z", "abm5", cache, draw)
    so <- u3_state_of(g_own); sr <- u3_state_of(g_r3)
    deciding <- if (setting == "own") so else sr
    move <- z_read && u3_up(wz) && deciding == "holds"
    Xs <- if (move) Z else X
    steps <- c(steps, list(u3_row(branch = br, rung = "Z", new = Z, ref = X, engine = "abm5", word_pool3 = wz[[1L]], word_stageC_old = wz[[2L]],
      step_up_words = if (u3_up(wz)) "yes" else "no", guard_own = so, guard_r3 = sr, decides = setting,
      decision = if (!z_read) "stays: rung Z not read" else if (move) "moves up" else "stays", current_after = Xs)))
    V <- u3_v3(Wa, Wd, br); v3 <- c(v3, list(V))
    verdict <- V$verdict[1L]
    P <- if (Xs == X) paste0(X, "-p") else paste0(X, "-zp")
    wp <- u3_words(Wd, P, Xs, draw)
    p_own <- u3_guard_rows(Wd, fa, P, Xs, "own", "P", "det", cache, draw)
    if (Xs != X) p_own <- rbind(p_own, u3_guard_rows(Wd, fa, P, X, "own", "P", "det", cache, draw))
    p_r3 <- u3_guard_rows(Wd, fa, P, "K0", "r3", "P", "det", cache, draw)
    line <- u3_line50(draws, paste0(P, "50"))
    tr <- u3_trigger_of(line, verdict, wp)
    steps <- c(steps, list(u3_row(branch = br, rung = "P", new = P, ref = Xs, engine = "det", word_pool3 = wp[[1L]], word_stageC_old = wp[[2L]],
      step_up_words = "-", guard_own = paste("beside:", u3_state_of(p_own)), guard_r3 = paste("beside:", u3_state_of(p_r3)), decides = "-",
      decision = paste("trigger:", tr), current_after = Xs)))
    trig <- c(trig, list(u3_row(branch = br, base = X, X_star = Xs, draws_arm = P, line50 = line, v3 = verdict,
      word_pool3 = wp[[1L]], word_stageC_old = wp[[2L]], trigger = tr)))
    conf <- c(conf, list(u3_row(branch = br, base = X, C = Xs, state = if (tr == "yes") "open" else "fixed")))
    guard <- c(guard, list(g_own, g_r3, p_own, p_r3))
  }
  G <- u3_rbind(guard); G <- G[!duplicated(G[, c("arm", "ref", "engine", "reading", "rung", "id", "set")]), , drop = FALSE]
  list(ua_steps = u3_rbind(steps), ua_trigger = u3_rbind(trig), ua_config = u3_rbind(conf), ua_guardrails = G,
       ua_v3 = u3_rbind(v3), C = u3_rbind(conf)$C)
}

# ---- tables over sets: kh, counts, failures, distances -------------------------------------------------------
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
        pre <- if (a %in% U3$old_arms) "UA|2A|Kh|" else "UA|2A2|Kh|"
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
u3_tab_no_distance <- function(W) {
  u3_rbind(lapply(W$arms, function(a) u3_rbind(lapply(U3$days, function(d) {
    s <- W$A[[a]]
    v <- u3_valid_of(W, a) & W$units$horizon == d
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
    r <- which(u3_valid_of(W, a) & W$units$horizon == d)
    if (!length(r)) return(NULL)
    u3_row(set = W$set, engine = W$engine, arm = a, horizon = d, n_data_sets = length(r), pairs_all = u3_close(s$d_all[r]),
           pairs_own = u3_close(s$d_own[r]))
  }))))
}

# ---- the check sheet of branch 1 (rules of spec 2A 9.1, nodes on KARST's map) -----------------------------
u3_birth <- function(birth_rate, nodes) {
  if (length(birth_rate) == 1L) return(rep(unname(birth_rate), nrow(nodes)))
  if (!is.null(names(birth_rate))) return(unname(birth_rate[as.character(nodes$k)]))
  if (length(birth_rate) == nrow(nodes)) return(birth_rate)
  stop("birth_rate has an unknown shape", call. = FALSE)
}
u3_cells_t <- function(nodes) rowSums(as.matrix(nodes[, grep("^cells_t[0-9]+$", names(nodes)), drop = FALSE]))
u3_stratum <- function(nodes) {
  has <- u3_cells_t(nodes) > 0
  ifelse(nodes$major %in% TRUE, "majors",
         ifelse(nodes$in_domain %in% TRUE, ifelse(has, "domain_with_cells", "domain_without_cells"),
                ifelse(has, "dropped", "outside_without_cells")))
}
u3_wmean <- function(x, c) sum(c * x) / sum(c)
u3_z_one <- function(b, draws = NULL) {
  keep <- which(b$nodes$on_rd %in% TRUE)
  if (!sum(b$nodes$cells_p0[keep]) > 0) return(NULL)        # no starting cell on KARST's map: left out
  n <- b$nodes[keep, , drop = FALSE]
  br <- u3_birth(b$birth_rate, b$nodes)[keep]
  f <- n$mean_model; c0 <- n$cells_p0
  delta <- f - u3_wmean(f, c0)
  se <- list(s_floor = sqrt(n$sd_model^2 + (0.009 * br * (1 + n$shell) / n$v)^2), s_model = n$sd_model, s_cal = n$sd_cal)
  w <- lapply(se, function(s) { z <- abs(delta) / s; ifelse(delta == 0, 0, pmax(0, 1 - 2 / z^2)) })
  st <- u3_stratum(n)
  share <- do.call(rbind, lapply(U3$denoms, function(dn) do.call(rbind, lapply(c(U3$strata, "all"), function(s) {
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
    d <- as.matrix(draws$model)[keep, , drop = FALSE] + b$F / n$v
    d <- sweep(d, 2L, colSums(d * c0) / sum(c0), "-")
    sdn <- apply(d, 1L, stats::sd)
    sdt <- do.call(rbind, lapply(U3$strata, function(s) { k <- st == s; if (!any(k)) return(NULL)
      data.frame(stratum = s, sd_delta = mean(sdn[k]), s_model = mean(n$sd_model[k])) }))
  }
  list(share = share, sd = sdt)
}
u3_z_tables <- function(items) {
  items <- Filter(Negate(is.null), items)
  tag <- function(x, d) if (is.null(d)) NULL else cbind(data.frame(set = x$set, base = x$base, dataset_id = x$dataset_id), d)
  S <- u3_rbind(lapply(items, function(x) tag(x, x$share)))
  V <- u3_rbind(lapply(items, function(x) tag(x, x$sd)))
  med <- function(x, base) { k <- is.finite(x); if (!any(k)) NA_real_ else stats::median(u3_base_means(x[k], base[k])) }
  cols <- c("cells_w0", "cells_mid", "cells_hi", "node_w0", "node_mid", "node_hi")
  grid <- expand.grid(stratum = c(U3$strata, "all"), denominator = U3$denoms, set = U3$sets, stringsAsFactors = FALSE)
  shares <- u3_rbind(lapply(seq_len(nrow(grid)), function(j) {
    g <- grid[j, ]
    x <- if (is.null(S)) NULL else S[S$set == g$set & S$denominator == g$denominator & S$stratum == g$stratum, , drop = FALSE]
    hc <- if (NROW(x)) is.finite(x$cells_w0) else logical(0)
    out <- u3_row(set = g$set, denominator = g$denominator, stratum = g$stratum, n_data_sets_cells = sum(hc), n_data_sets_node = NROW(x),
                  n_base_cells = length(unique(x$base[hc])), n_base_node = length(unique(x$base)))
    for (cn in cols) out[[cn]] <- if (NROW(x)) med(x[[cn]], x$base) else NA_real_
    out$read_nodes <- if (out$n_base_node >= U3$min_base) "yes" else "not read"
    out
  }))
  sdg <- expand.grid(stratum = U3$strata, set = U3$sets, stringsAsFactors = FALSE)
  sd <- u3_rbind(lapply(seq_len(nrow(sdg)), function(j) {
    g <- sdg[j, ]
    x <- if (is.null(V)) NULL else V[V$set == g$set & V$stratum == g$stratum, , drop = FALSE]
    u3_row(set = g$set, stratum = g$stratum, n_data_sets = NROW(x), n_base = length(unique(x$base)),
           sd_delta = if (NROW(x)) med(x$sd_delta, x$base) else NA_real_, s_model = if (NROW(x)) med(x$s_model, x$base) else NA_real_)
  }))
  rules <- u3_z_rules(shares)
  list(ua_z_shares = shares, ua_z_sd = sd, ua_z_rules = rules, ua_z_verdict = u3_z_verdict(rules))
}
u3_z_rules <- function(sh) {
  get <- function(set, dn, s) sh[sh$set == set & sh$denominator == dn & sh$stratum == s, , drop = FALSE]
  yn <- function(x) if (x) "yes" else "no"
  out <- list()
  for (dn in c("s_floor", "s_model")) {
    neutral <- sapply(U3$main, function(set) sapply(U3$strata, function(s) {
      r <- get(set, dn, s)
      yn(nrow(r) == 1L && r$n_base_node >= U3$min_base && isTRUE(r$node_w0 >= 0.95))     # a stratum not read is not at neutral
    }))
    noeff <- sapply(U3$main, function(set) {
      a <- get(set, dn, "all")
      if (!nrow(a) || a$n_base_cells < U3$min_base) return("")
      un <- lapply(c("domain_without_cells", "outside_without_cells"), function(s) get(set, dn, s))
      read <- vapply(un, function(r) nrow(r) == 1L && r$n_base_node >= U3$min_base, logical(1L))
      if (!any(read)) return("")
      yn(a$cells_hi >= 0.95 && all(vapply(un[read], function(r) r$node_hi >= 0.95, logical(1L))))
    })
    row <- function(rule, stratum, v) u3_row(denominator = dn, rule = rule, stratum = stratum, pool3 = v[[1L]], stageC_old = v[[2L]],
                                              both = if (any(v == "")) "" else yn(all(v == "yes")))
    for (s in U3$strata) out <- c(out, list(row("stratum at neutral", s, neutral[s, ])))
    out <- c(out, list(row("no effect", "-", noeff)))
  }
  u3_rbind(out)
}
u3_z_verdict <- function(rules) {
  r <- rules[rules$rule == "no effect", , drop = FALSE]
  u3_rbind(lapply(seq_len(nrow(r)), function(j) {
    ne <- if (r$both[j] == "") "not given" else r$both[j]
    u3_row(denominator = r$denominator[j], no_effect = ne, rung_Z_b1 = if (ne == "yes") "not read" else "read")
  }))
}

# ---- scoring default (section 6) ---------------------------------------------------------------------------
# configurations: C1, C2 as arm names without the fit
u3_tab_default <- function(Ws, C, draw = u3_idx_main) {
  def <- list(); fd <- list()
  for (br in 1:2) {
    a <- paste0(C[br], "+default")
    for (arm in c(a, paste0(C[br], "+balance_free"))) for (W in Ws) {
      if (is.null(W$units) || !arm %in% W$arms) next
      def <- c(def, list(cbind(branch = as.character(br), u3_diff_one(W, arm, "K0+default", draw = draw))))
    }
    eng <- if (u3_is_draw(C[br])) "det" else "abm5"
    x <- u3_rbind(lapply(Ws, function(W) if (W$engine == eng && W$set %in% U3$main && !is.null(W$units) && a %in% W$arms)
      u3_diff_one(W, a, "K0+default", draw = draw)))
    st <- if (is.null(x)) "unreadable" else if (any(x$hi < 0 & x$n_base >= U3$min_base, na.rm = TRUE)) "broken" else
      if (nrow(x) < 2L || any(x$n_base < U3$min_base)) "unreadable" else "holds"
    fd <- c(fd, list(u3_row(branch = as.character(br), C = C[br], engine = eng, state = st, no_margin_reading = st, abm5_margin_reading = "")))
  }
  list(ua_default = u3_rbind(def), ua_fd = u3_rbind(fd))
}
u3_tab_map <- function(D, set, draw = u3_idx_main) {
  m <- D$map_acc
  if (is.null(m)) return(NULL)
  m <- m[m$set %in% set & m$land_valid %in% TRUE, , drop = FALSE]
  if (!nrow(m)) return(NULL)
  m$fit <- as.character(m$fit); m$quantity <- as.character(m$quantity)
  u3_rbind(lapply(u3_radix(m$quantity), function(q) u3_rbind(lapply(u3_radix(m$fit), function(f) {
    x <- m[m$quantity == q & m$fit == f & is.finite(m$value), , drop = FALSE]
    one <- function(v, base, key, kind) {
      s <- u3_stat(list(v), base, key, draw)
      u3_row(set = set, quantity = q, fit = f, kind = kind, n_data_sets = length(v), n_base = s$n_base, value = s$value, lo = s$lo, hi = s$hi)
    }
    r <- one(x$value, x$base, paste0("UA|2A2|map|", set, "|", q, "|", f), "value")
    if (f != "default") {
      y <- m[m$quantity == q & m$fit == "default" & is.finite(m$value), , drop = FALSE]
      j <- match(x$dataset_id, y$dataset_id); k <- !is.na(j)
      r <- rbind(r, one(x$value[k] - y$value[j[k]], x$base[k], paste0("UA|2A2|map|", set, "|", q, "|", f, "-default"), "minus default"))
    }
    r
  }))))
}

# ---- the layer below the units ----------------------------------------------------------------------------
# F-a of one arm: truth node table, values (named, the arm's map at mean_model level), v (named), F
u3_fa_rmse <- function(tn, f, v, F, min_nodes = 5L) {
  tn$karyotype <- as.character(tn$karyotype)
  t <- tn[tn$in_benchmark %in% TRUE & tn$karyotype %in% names(f) & is.finite(tn$rate), , drop = FALSE]
  cells <- t$count_t0 + t$count_t1
  ref <- which(t$distance == 0 & cells >= 5)
  if (!length(ref)) ref <- which(t$distance == 0)
  pred <- unname(v[t$karyotype]) * unname(f[t$karyotype]) - F
  if (!length(ref) || !sum(cells[ref]) > 0) return(data.frame(distance = 0:2, n_nodes = 0L, rmse = NA_real_))
  cp <- pred - sum(cells[ref] * pred[ref]) / sum(cells[ref])
  ct <- t$rate - sum(cells[ref] * t$rate[ref]) / sum(cells[ref])
  do.call(rbind, lapply(0:2, function(d) {
    k <- which(t$distance == d)
    data.frame(distance = d, n_nodes = length(k), rmse = if (length(k) >= min_nodes) sqrt(mean((cp[k] - ct[k])^2)) else NA_real_)
  }))
}
u3_branch_nodes <- function(B, branch) if (branch == "1") which(B$nodes$on_rd %in% TRUE) else seq_len(nrow(B$nodes))
# m, delta, s, w and the shrunk values of one branch for one setting
u3_shrink <- function(B, branch, setting = "z") {
  i <- u3_branch_nodes(B, branch); n <- B$nodes[i, , drop = FALSE]
  br <- u3_birth(B$birth_rate, B$nodes)[i]
  f <- n$mean_model
  if (any(!is.finite(n$sd_model)) || any(!is.finite(n$shell)) || any(!is.finite(br))) stop("a non-finite sd_model, shell or birth_rate", call. = FALSE)
  m <- u3_wmean(f, n$cells_p0)
  delta <- f - m
  s <- if (setting == "z.sm") n$sd_model else sqrt(n$sd_model^2 + (0.009 * br * (1 + n$shell) / n$v)^2)
  cc <- rep(switch(setting, "z.c1" = 1, "z.c4" = 4, 2), length(f))
  none <- u3_cells_t(n) == 0
  if (setting == "z.tier") cc[none] <- 4
  w <- ifelse(delta == 0, 0, pmax(0, 1 - cc * s^2 / delta^2))
  step <- w * delta
  if (setting == "z.tier") step[none] <- pmax(step[none], -pmax(2 * s[none], 0.05))
  list(i = i, k = as.character(n$k), m = m, delta = delta, s = s, w = w, value = m + step, point = f)
}
# the map of an arm (named vector) from the bundle; NULL for arms without one (references)
u3_map <- function(B, arm) {
  p <- u3_parse(arm); a <- u3_nofit(arm); n <- B$nodes; k <- as.character(n$k)
  if (a == "K0") return(stats::setNames(n$mean_g0[n$on_rd %in% TRUE], k[n$on_rd %in% TRUE]))
  if (a == "F1a-m") {
    val <- n$mean_model; on <- n$on_rd %in% TRUE; s <- on & n$cells_p0 > 0
    if (!all(on)) {
      if (!any(s)) return(NULL)
      m <- u3_wmean(val[s], n$cells_p0[s]); if (m <= 0) return(NULL)
      val[!on] <- m
    }
    return(stats::setNames(val, k))
  }
  if (a == "F1c-m") {
    val <- n$mean_model; on <- n$on_rd %in% TRUE
    D <- which(n$dropped %in% TRUE & n$on_p0 %in% TRUE & !on)
    ol <- u3_obs(B$observed_level)
    if (length(D) > 1L && is.finite(ol)) {
      nchr <- length(strsplit(k[1L], ".", fixed = TRUE)[[1L]])
      eta <- u3_eta(k[D], u3_coef(B$trend, nchr))
      o <- eta - u3_wmean(eta, n$cells_p0[D])
      val[D] <- ((2 * n$self[D] - 1) * exp(ol + o) - B$F + B$F) / n$v[D]
    }
    return(stats::setNames(val, k))
  }
  if (is.na(p$branch)) return(NULL)
  i <- u3_branch_nodes(B, p$branch)
  if (p$setting %in% c("", "p", "p50", "p.cal")) return(stats::setNames(n$mean_model[i], k[i]))
  sh <- u3_shrink(B, p$branch, if (p$setting %in% c("zp", "zp50")) "z" else p$setting)
  stats::setNames(sh$value, sh$k)
}
u3_coef <- function(trend, nchr) {
  pick <- function(n) { k <- intersect(n, names(trend)); if (!length(k)) stop("the trend has no field ", n[1L], call. = FALSE); unname(trend[[k[1L]]]) }
  b <- pick(c("coefficients", "coef", "coefficient", "beta")); x <- pick(c("centre", "center"))
  if (length(b) != 2L * nchr + 2L || length(x) != nchr) stop("the trend has an unexpected length", call. = FALSE)
  list(b1 = b[1L + seq_len(nchr)], b2 = b[1L + nchr + seq_len(nchr)], x = x)
}
u3_eta <- function(k, co) {
  cn <- matrix(as.numeric(unlist(strsplit(k, ".", fixed = TRUE))), nrow = length(k), byrow = TRUE)
  d <- sweep(cn, 2L, co$x, "-")
  as.vector(d %*% co$b1 + d^2 %*% co$b2)
}
u3_obs <- function(ol) {
  if (is.null(ol) || all(is.na(ol))) return(NA_real_)
  if (!"log_birth" %in% names(ol)) stop("observed_level has no element log_birth", call. = FALSE)
  unname(ol[["log_birth"]])
}
# the matrix of draw values (nodes by n) of a draw arm
u3_draw_matrix <- function(B, D, arm) {
  p <- u3_parse(arm); s <- p$setting
  n_draw <- if (s %in% c("p50", "zp50")) 50L else 20L
  i <- u3_branch_nodes(B, p$branch); n <- B$nodes[i, , drop = FALSE]
  X <- as.matrix(if (s == "p.cal") D$cal else D$model)[i, seq_len(n_draw), drop = FALSE] + B$F / n$v
  if (s %in% c("zp", "zp50")) {
    sh <- u3_shrink(B, p$branch, "z")
    X <- sh$value + sqrt(sh$w) * (X - n$mean_model)
  }
  dimnames(X) <- list(as.character(n$k), NULL)
  X
}
u3_effective <- function(V, h, clamp = FALSE) {
  X <- h * (if (clamp) pmax(V, 0) else V)
  m <- apply(X, 1L, max)
  (m + log(rowMeans(exp(X - m)))) / h
}
u3_share_le0 <- function(V, c0) sum(c0 * rowMeans(V <= 0)) / sum(c0)
u3_x0 <- function(parent, map_k) {
  x <- stats::setNames(numeric(length(map_k)), map_k)
  h <- intersect(names(parent), map_k); x[h] <- parent[h]
  if (sum(x) <= 0) return(NULL)
  x / sum(x)
}
# the share vectors of the draws of a record: list by day of a list of named vectors (one per draw). Three shapes are read:
# (a) a list of draws, each a list by day (or with element q by day); (b) a list by day of matrices (karyotype by draw) or of lists
u3_reps <- function(replicates) {
  days <- as.character(U3$days)
  if (is.null(replicates)) return(NULL)
  if (!is.null(names(replicates)) && any(days %in% names(replicates))) {
    return(lapply(stats::setNames(nm = days), function(d) {
      x <- replicates[[d]]
      if (is.matrix(x)) lapply(seq_len(ncol(x)), function(j) stats::setNames(x[, j], rownames(x))) else x
    }))
  }
  one <- lapply(replicates, function(r) if (!is.null(r$q)) r$q else r)
  lapply(stats::setNames(nm = days), function(d) lapply(one, function(r) r[[d]]))
}
u3_live <- function(x) Filter(function(v) !is.null(v) && all(is.finite(v)) && sum(v) > 0, x)
u3_mean_shares <- function(x) {
  x <- u3_live(x)
  if (!length(x)) return(NULL)
  k <- unique(unlist(lapply(x, names)))
  Reduce(`+`, lapply(x, function(v) { y <- unname(v[k]); y[is.na(y)] <- 0; stats::setNames(y, k) })) / length(x)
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
# seeded Wasserstein distance (spec 10.3): first argument truth or start, second the other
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
u3_layer_one <- function(B, DR, TG, UR, TR, rec, propagate = FALSE) {
  out <- list(); add <- function(x) out[[length(out) + 1L]] <<- x
  parent <- TG$parent
  ds <- as.character(UR$dataset_id)
  mem <- as.data.frame(UR$members, stringsAsFactors = FALSE)
  majors <- as.character(B$nodes$k)[B$nodes$major %in% TRUE & B$nodes$cells_p0 > 0]
  add(u3_check("n_major", length(majors), UR$n_major, 0))
  vmap <- list(); mats <- list()
  combos <- unique(mem[, c("arm", "engine")])
  for (i in seq_len(nrow(combos))) {
    a <- as.character(combos$arm[i]); e <- as.character(combos$engine[i])
    m <- mem[mem$arm == a & mem$engine == e, , drop = FALSE]
    r <- rec(a, e)
    if (is.null(r)) { if (any(m$status == "ok")) add(u3_miss(paste0("record_missing:", e))); next }
    isd <- u3_is_draw(a)
    mine <- if (u3_nofit(a) %in% c("N", "T")) NULL else u3_map(B, a)
    theirs <- if (is.null(r$map)) NULL else stats::setNames(r$map$mean, as.character(r$map$k))
    if (!is.null(mine) && !is.null(theirs) && !isd) add(u3_check_named(paste0("map:", a), mine, theirs, 1e-10))
    nodes <- if (!is.null(mine)) names(mine) else names(theirs)
    x0 <- u3_x0(parent, nodes)
    if (!is.null(x0) && !is.null(r$x0)) add(u3_check_named("x0", x0, r$x0, 1e-10, 0))
    q_rec <- r$q
    if (isd) {
      V <- mats[[a]]
      if (is.null(V)) V <- mats[[a]] <- u3_draw_matrix(B, DR, a)
      reps <- u3_reps(r$replicates)
      c0 <- B$nodes$cells_p0[match(rownames(V), as.character(B$nodes$k))]
      sh <- u3_share_le0(V, c0)
      if (!is.null(r$extra$draws$share_le0)) add(u3_check("share_le0:record", sh, r$extra$draws$share_le0, 1e-10))
      st <- as.data.frame(UR$state, stringsAsFactors = FALSE)
      s0 <- st$share_le0[st$arm == a & st$engine == e]
      if (length(s0) == 1L) add(u3_check("share_le0:unit", sh, s0, 1e-10))
      eff <- r$extra$effective
      if (is.null(eff)) add(u3_miss("no_effective")) else for (h in U3$days) for (cl in c(FALSE, TRUE)) {
        col <- paste0(if (cl) "acted" else "eff", h)
        add(u3_check_named(if (cl) "draws:acted" else "draws:effective", u3_effective(V, h, cl),
                           stats::setNames(eff[[col]], as.character(eff$k)), 1e-10))
      }
      if (is.null(reps)) add(u3_miss("no_replicates")) else {
        for (h in as.character(U3$days)) {
          mq <- u3_mean_shares(reps[[h]])
          if (!is.null(mq) && !is.null(q_rec[[h]])) add(u3_check_named("draws:mean_of_replicates", mq, q_rec[[h]], 1e-12, 0))
          if (length(reps[[h]]) != ncol(V)) add(u3_miss("draws:count"))
        }
        if (propagate && sub("\\+.*$", "", a) %in% c("K0m-p", "K0m-zp", "F1b-m-p", "F1b-m-zp") && e == "det") {
          s0x <- x0[rownames(V)]; s0x[is.na(s0x)] <- 0
          for (j in c(1L, 7L, 20L)) {
            z <- kua_det2(rownames(V), unname(V[, j]), unname(s0x), r$beta_forecast)
            for (h in seq_along(U3$days)) add(u3_check_named("draws:second_propagator", z$shares[, h], reps[[h]][[j]], 1e-10, 0))
          }
        }
      }
    }
    if (is.null(vmap[[a]])) vmap[[a]] <- if (!is.null(mine)) mine else theirs
    share <- if (is.null(nodes)) NA_real_ else sum(parent[intersect(names(parent), nodes)]) / sum(parent)
    for (j in seq_len(nrow(m))) {
      h <- as.character(m$horizon[j]); th <- TG$horizons[[h]]
      st <- unname(r$status[h]); q <- q_rec[[h]]
      if (is.null(th) || !isTRUE(th$scored_forecast) || !identical(as.character(st), "ok") || is.null(q) || !sum(q) > 0) {
        if (m$status[j] == "ok" && is.finite(m$log_score[j])) add(u3_miss("scored_only_in_unit_record"))
        next
      }
      qn <- q[q > 0] / sum(q[q > 0])
      add(u3_check("log_score", u3_log_score(th$truth_on_U, qn, th$S_size, th$truth_out_cells), m$log_score[j], 1e-9))
      add(u3_check("per_major", u3_per_major_value(majors, qn, th$truth_on_U, th$truth_cells), m$per_major[j], 1e-9))
      add(u3_check("start_share", share, m$start_share[j], 1e-9))
      d <- u3_dist(parent, if (!is.null(r$x0)) r$x0 else x0, q, th$draw, ds, h, a, e)
      for (cn in U3$dist) add(u3_check(cn, d[[cn]], m[[cn]][j], 1e-9))
    }
  }
  # F-a of every arm in the fa table (values at the arm's map)
  fa <- as.data.frame(UR$fa, stringsAsFactors = FALSE)
  if (!is.null(TR) && !is.null(UR$fa) && nrow(fa)) {
    n <- B$nodes; k <- as.character(n$k); v <- stats::setNames(n$v, k)
    on_rd <- k[n$on_rd %in% TRUE]
    for (a in unique(as.character(fa$arm))) {
      f <- u3_map(B, a)
      full <- u3_fa_rmse(TR, f, v, B$F)
      # nodes off KARST's map apart: same cut table and centring, the classes read over the added nodes only
      added <- u3_fa_added(TR, f, v, B$F, on_rd)
      x <- fa[fa$arm == a, , drop = FALSE]
      for (j in seq_len(nrow(x))) {
        tab <- if (x$nodes[j] == "added") added else full
        r <- tab[tab$distance == x$distance[j], ]
        add(u3_check("fa:n_nodes", r$n_nodes, x$n_nodes[j], 0))
        add(u3_check("fa:rmse", r$rmse, x$rmse[j], 1e-9))
      }
    }
  }
  # K_h and C
  if (!is.null(UR$kh)) {
    kh <- as.data.frame(UR$kh, stringsAsFactors = FALSE)
    on_rd <- as.character(B$nodes$k)[B$nodes$on_rd %in% TRUE]
    cache <- new.env()
    for (j in seq_len(nrow(kh))) {
      a <- as.character(kh$arm[j]); v <- vmap[[a]]; h <- as.character(kh$horizon[j]); th <- TG$horizons[[h]]
      if (is.null(v) || is.null(th)) { add(u3_miss("kh_without_map")); next }
      cl <- kh$version[j] == "clamp"
      if (u3_is_draw(a)) {
        key <- paste(a, h, cl)
        if (is.null(cache[[key]])) cache[[key]] <- u3_effective(mats[[a]], as.numeric(h), cl)
        v <- cache[[key]]
      } else if (cl) v <- stats::setNames(pmax(v, 0), names(v))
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
u3_fa_added <- function(tn, f, v, F, on_rd, min_nodes = 5L) {
  tn$karyotype <- as.character(tn$karyotype)
  t <- tn[tn$in_benchmark %in% TRUE & tn$karyotype %in% names(f) & is.finite(tn$rate), , drop = FALSE]
  cells <- t$count_t0 + t$count_t1
  ref <- which(t$distance == 0 & cells >= 5)
  if (!length(ref)) ref <- which(t$distance == 0)
  if (!length(ref) || !sum(cells[ref]) > 0) return(data.frame(distance = 0:2, n_nodes = 0L, rmse = NA_real_))
  pred <- unname(v[t$karyotype]) * unname(f[t$karyotype]) - F
  cp <- pred - sum(cells[ref] * pred[ref]) / sum(cells[ref])
  ct <- t$rate - sum(cells[ref] * t$rate[ref]) / sum(cells[ref])
  do.call(rbind, lapply(0:2, function(d) {
    k <- which(t$distance == d & !t$karyotype %in% on_rd)
    data.frame(distance = d, n_nodes = length(k), rmse = if (length(k) >= min_nodes) sqrt(mean((cp[k] - ct[k])^2)) else NA_real_)
  }))
}
u3_layer_sum <- function(x) u3_rbind(lapply(split(x, x$quantity), function(z)
  data.frame(quantity = z$quantity[1L], n = sum(z$n), n_over = sum(z$n_over), n_le_1e6 = sum(z$n_le_1e6), max_abs = max(z$max_abs), one_side = sum(z$one_side))))
u3_layer_sample <- function(meta) {
  h <- vapply(paste0("UA|recompute2A2|", meta$dataset_id), function(z) digest::digest(z, algo = "sha256", serialize = FALSE), "")
  s <- lapply(U3$sets, function(s) {
    k <- which(meta$set == s); k <- k[order(h[k], method = "radix")]
    meta$dataset_id[head(k, if (s %in% U3$main) 20L else 10L)]
  })
  list(pick = unlist(s), propagate = unlist(lapply(s, head, 1L)))
}

# ---- comparison with the scorer's tables -------------------------------------------------------------------
u3_keys <- list(
  ua_ls = c("set", "engine", "arm"), ua_w1 = c("set", "engine", "arm"), ua_start_share = c("set", "engine", "arm"),
  ua_lost = c("set", "engine", "arm", "horizon"), ua_beside_design = c("set", "engine", "arm", "ref", "design_id"),
  ua_beside_bins = c("set", "engine", "arm", "bin"), ua_per_major = c("set", "engine", "arm", "ref"),
  ua_counts = c("set", "arm", "engine", "status", "message"), ua_kh = c("set", "arm", "reading", "version", "nodes"),
  ua_diff = c("set", "engine", "arm", "ref"), ua_diff_by_day = c("set", "engine", "arm", "ref", "horizon"),
  ua_by_rate = c("set", "engine", "arm", "ref", "rate_id", "reading"), ua_w1_diff = c("set", "engine", "arm", "ref"),
  ua_fig2d = c("set", "engine", "arm", "ref"), ua_fig2d_by_day = c("set", "engine", "arm", "ref", "horizon"),
  ua_sel = c("set", "engine", "arm", "ref", "kind"), ua_sel_by_day = c("set", "engine", "arm", "ref", "horizon"),
  ua_sel_rate = c("set", "engine", "arm", "ref", "rate_id"), ua_forms = c("set", "engine", "arm", "ref", "reading"),
  ua_d_i = c("set", "engine", "arm", "reading", "units"), ua_guard52 = c("set", "engine", "C"),
  ua_fa = c("set", "branch", "arm", "nodes", "distance"), ua_draws = c("set", "arm", "ref", "reading"),
  ua_guardrails = c("arm", "ref", "engine", "reading", "rung", "id", "set"), ua_steps = c("branch", "rung"),
  ua_v3 = c("branch", "set"), ua_trigger = c("branch"), ua_config = c("branch"), ua_failures = c("arm", "engine"),
  ua_no_distance = c("set", "engine", "arm", "horizon"), ua_close_pairs = c("set", "engine", "arm", "horizon"),
  ua_z_shares = c("set", "denominator", "stratum"), ua_z_rules = c("denominator", "rule", "stratum"), ua_z_sd = c("set", "stratum"),
  ua_z_verdict = c("denominator"),
  ua_default = c("branch", "set", "engine", "arm", "ref"), ua_fd = c("branch", "C", "engine"),
  ua_map_accuracy = c("set", "quantity", "fit", "kind"))
u3_sheet_names <- c("ua_z_shares", "ua_z_rules", "ua_z_sd", "ua_z_verdict")
u3_default_only <- c("ua_default", "ua_fd", "ua_map_accuracy")
u3_default_names <- c(u3_default_only, "ua_ls", "ua_w1", "ua_start_share", "ua_lost", "ua_counts", "ua_failures", "ua_kh",
                      "ua_no_distance", "ua_close_pairs", "ua_sel", "ua_sel_by_day")
u3_interval_cols <- c("lo", "hi", "g_lo", "g_hi", "ci_low", "ci_high", "Kh_lo", "Kh_hi", "abm_lo", "abm_hi", "rmse_lo", "rmse_hi",
                      "ratio_lo", "ratio_hi", "minus_N_lo", "minus_N_hi", "minus_K0_lo", "minus_K0_hi")
u3_skip_cols <- c("why", "note", "message")
u3_norm_trigger <- function(lx) ifelse(grepl("^yes", lx), "yes", ifelse(grepl("not read", lx),
  paste0("not read:", ifelse(grepl("v3", lx), "v3", ifelse(grepl("fail", lx), "fails", "line"))), ifelse(grepl("^no", lx), "no", lx)))
u3_norm <- function(table, col, x) {
  x <- trimws(as.character(x)); x[is.na(x) | x == "NA"] <- ""
  if (col %in% c("word", "word_pool3", "word_stageC_old")) x <- sub(", size open$", "", x)
  x <- ifelse(toupper(x) == "TRUE", "yes", ifelse(toupper(x) == "FALSE", "no", x))
  lx <- tolower(x)
  if (startsWith(col, "guard_")) x <- sub("[^a-z].*$", "", sub("^beside: *", "", lx))
  if (col == "branch") x <- gsub("[^12]", "", x)
  if (col == "horizons") x <- vapply(regmatches(x, gregexpr("[0-9]+", x)), paste, "", collapse = ";")
  if (table == "ua_draws" && col == "reading") x <- ifelse(grepl("50", lx), "50", ifelse(grepl("le0|0 or less|zero", lx), "le0", x))
  if (table == "ua_steps" && col == "decision") x <- ifelse(startsWith(lx, "trigger:"), paste("trigger", u3_norm_trigger(sub("^trigger: *", "", lx))),
    ifelse(grepl("stay|not ", lx), "stays", ifelse(grepl("move|up|take", lx), "up", paste0("unrecognised:", lx))))
  if (col %in% c("verdict", "v3")) x <- ifelse(grepl("2a-1|stands", lx), "stands", ifelse(grepl("not read", lx), "not read",
                                        ifelse(grepl("fail", lx), "failed", ifelse(grepl("pass", lx), "passed", lx))))
  if (table == "ua_v3" && col == "result") x <- ifelse(grepl("no det", lx), "no det value", ifelse(grepl("no interval", lx), "no interval",
    ifelse(grepl("disagree|opposite|other sign|differ|fail", lx), "disagree",
    ifelse(grepl("holds 0|holds zero|not read|no sign|touches|not tested", lx), "zero", ifelse(grepl("agree|same|pass", lx), "agree", paste0("unrecognised:", nchar(x)))))))
  if (col == "trigger") x <- u3_norm_trigger(lx)
  if (col == "hangs") x <- ifelse(x %in% c("", "no", "-"), "", "hangs")
  x
}
u3_read_tsv <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA", check.names = FALSE)
u3_compare_table <- function(name, mine, theirs) {
  keys <- u3_keys[[name]]
  res <- data.frame(table = name, rows = 0L, max_value = 0, max_interval = 0, n_value_over = 0L, words_differ = 0L,
                    only_mine = 0L, only_theirs = 0L, columns_missing = 0L)
  if (is.null(mine)) mine <- theirs[0, , drop = FALSE]
  if (is.null(theirs)) theirs <- mine[0, , drop = FALSE]
  if (!all(keys %in% names(theirs)) || !all(keys %in% names(mine))) {
    res$columns_missing <- sum(!keys %in% names(theirs)); res$only_mine <- nrow(mine); res$only_theirs <- nrow(theirs); return(res)
  }
  one_stratum <- function(d) { if (name == "ua_z_rules" && nrow(d)) d$stratum[d$rule == "no effect"] <- "-"; d }
  mine <- one_stratum(mine); theirs <- one_stratum(theirs)
  # the state column of ua_config is free text; the reference of a base arm's own row in ua_fa is not ruled
  if (name == "ua_config") { mine$state <- NULL }
  if (name == "ua_fa" && nrow(mine) && "ref" %in% names(theirs)) {
    own <- mine$arm == mine$ref
    k <- function(d) paste(d$set, d$branch, d$arm, d$nodes, d$distance, sep = "\r")
    j <- match(k(mine), k(theirs))
    mine$ref[own & !is.na(j)] <- theirs$ref[j[own & !is.na(j)]]
  }
  # the configuration may be named C1 / C2 by the scorer
  for (cn in intersect(c("C", "arm"), names(mine))) if (name %in% c("ua_guard52", "ua_d_i", "ua_fd") && any(theirs[[cn]] %in% c("C1", "C2"))) {
    lab <- attr(mine, "C_names")
    if (!is.null(lab)) {
      sel <- if (name == "ua_d_i") mine$units == "C" else rep(TRUE, nrow(mine))
      m <- match(mine[[cn]][sel], lab); mine[[cn]][sel] <- ifelse(is.na(m), mine[[cn]][sel], paste0("C", m))
    }
  }
  kf <- function(d) if (!nrow(d)) character(0) else do.call(paste, c(lapply(keys, function(k) u3_norm(name, k, d[[k]])), sep = "\r"))
  a <- kf(mine); b <- kf(theirs)
  if (anyDuplicated(a) || anyDuplicated(b)) { res$columns_missing <- -1L; res$only_mine <- sum(duplicated(a)); res$only_theirs <- sum(duplicated(b)); return(res) }
  common <- intersect(a, b)
  res$rows <- length(common); res$only_mine <- length(setdiff(a, b)); res$only_theirs <- length(setdiff(b, a))
  mine <- mine[match(common, a), , drop = FALSE]; theirs <- theirs[match(common, b), , drop = FALSE]
  cols <- setdiff(names(mine), c(keys, u3_skip_cols))
  res$columns_missing <- sum(!cols %in% names(theirs))
  num <- function(x) { x <- as.character(x); x[is.na(x) | x == ""] <- "NA"; suppressWarnings(as.numeric(x)) }
  isnum <- function(x) { y <- as.character(x); y <- y[!is.na(y) & !y %in% c("NA", "", "NaN")]; !length(y) || !anyNA(suppressWarnings(as.numeric(y))) }
  for (cn in intersect(cols, names(theirs))) {
    x <- mine[[cn]]; y <- theirs[[cn]]
    if (!cn %in% c("horizons", "result", "hangs") && isnum(x) && isnum(y)) {
      x <- num(x); y <- num(y)
      d <- ifelse(is.na(x) & is.na(y), 0, ifelse(is.na(x) | is.na(y), Inf, ifelse(x == y, 0, abs(x - y))))
      iv <- cn %in% u3_interval_cols || (name == "ua_guardrails" && cn == "value")
      tol <- if (iv) 1e-9 else 1e-12
      if (length(d)) { if (iv) res$max_interval <- max(res$max_interval, d) else res$max_value <- max(res$max_value, d) }
      res$n_value_over <- res$n_value_over + sum(d > tol)
    } else res$words_differ <- res$words_differ + sum(u3_norm(name, cn, x) != u3_norm(name, cn, y))
  }
  res
}

# ---- files ------------------------------------------------------------------------------------------------
u3_write <- function(x, dir, name) {
  if (is.null(x)) return(invisible(NULL))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(dir, name)
  if (file.exists(f)) stop("refused: ", f, " exists", call. = FALSE)
  for (cn in names(x)) if (is.double(x[[cn]])) x[[cn]] <- ifelse(is.na(x[[cn]]), "NA", sprintf("%.17g", x[[cn]]))
  utils::write.table(x, f, sep = "\t", row.names = FALSE, quote = FALSE, na = "NA")
  invisible(f)
}
# my tables of one name, over the parts of one folder
u3_mine <- function(dir, name) {
  f <- sort(list.files(dir, pattern = paste0("^", name, "(__[^.]*)?\\.tsv$"), full.names = TRUE), method = "radix")
  u3_rbind(lapply(f, u3_read_tsv))
}
u3_scorer_file <- function(root, scoring, name) {
  if (name %in% u3_sheet_names) return(file.path(root, "zsheet_b1", paste0(name, ".tsv")))
  d <- file.path(root, if (scoring == "main") "score_main" else "score_default")
  file.path(if (name == "ua_kh") file.path(d, "kh") else d, paste0(name, ".tsv"))
}
# compare all tables; `out` holds common/, own/, r3/
u3_compare <- function(out, root, scoring = "main") {
  nm <- if (scoring == "main") setdiff(names(u3_keys), u3_default_only) else u3_default_names
  steps_f <- u3_scorer_file(root, "main", "ua_steps")
  setting <- character(0)
  if (file.exists(steps_f)) { z <- u3_read_tsv(steps_f); setting <- unique(z$decides[z$rung == "Z"]) }   # rung P decides nothing
  if (length(setting) != 1L || !setting %in% c("own", "r3")) stop("the scorer's column decides is not own or r3", call. = FALSE)
  conf <- u3_mine(file.path(out, setting), "ua_config")
  if (scoring == "default") conf <- u3_mine(file.path(dirname(out), "second_u1", setting), "ua_config")
  r <- lapply(nm, function(name) {
    mine <- u3_rbind(list(u3_mine(file.path(out, "common"), name), u3_mine(file.path(out, setting), name)))
    if (name == "ua_sel") mine <- u3_rbind(list(mine, u3_mine(file.path(out, setting), "ua_sel52")))
    if (name == "ua_d_i") mine <- u3_rbind(list(mine, u3_mine(file.path(out, setting), "ua_d_i_C")))
    if (name == "ua_guardrails") mine <- u3_mine(file.path(out, setting), name)
    if (!is.null(mine) && !is.null(conf)) attr(mine, "C_names") <- conf$C[order(conf$branch)]
    f <- u3_scorer_file(root, scoring, name)
    if (!file.exists(f)) return(data.frame(table = name, rows = NA, max_value = NA, max_interval = NA, n_value_over = NA, words_differ = NA,
                                          only_mine = NROW(mine), only_theirs = NA, columns_missing = NA))
    u3_compare_table(name, mine, u3_read_tsv(f))
  })
  list(table = do.call(rbind, r), setting = setting)
}

# ---- setup and readers ------------------------------------------------------------------------------------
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
# a record with its run file: checked by hash; without one: NULL for forecasts, read otherwise
u3_read_rec <- function(f, need_run = TRUE) {
  if (!file.exists(f)) return(NULL)
  if (file.exists(paste0(f, ".run.tsv"))) {
    if (!is.na(kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "result_sha256"))) return(kus_read_completed(f)$rec)
  }
  if (need_run) return(NULL)
  readRDS(f)
}
u3_load_records <- function(study, label, tag, folder = "units_u1") {
  root <- file.path(study, label, folder)
  f <- sort(list.files(root, pattern = paste0("__", tag, "\\.rds$"), recursive = TRUE, full.names = TRUE), method = "radix")
  if (!length(f)) stop("no unit record in ", label, "/", folder, call. = FALSE)
  recs <- lapply(f, u3_read_rec, need_run = FALSE)
  names(recs) <- vapply(recs, function(r) as.character(r$dataset_id), "")
  recs
}
u3_data <- function(study, scoring = "main", records = FALSE) {
  cf <- file.path(study, U3$cells_file)
  if (!identical(kn_run2_sha256(cf), U3$cells_sha)) stop("the cells file differs from its frozen sha256", call. = FALSE)
  cells <- u3_cells_index(kl2g_read_plain(cf))
  # the records of the scoring default are files of their own; every arm in them has its suffix
  recs <- u3_load_records(study, U3$label, "ua_s2a2_units", if (scoring == "main") "units_u1" else "units_u1_default")
  D <- u3_prepare(recs, cells)
  if (any(grepl("\\+", D$mem$arm) != (scoring != "main"))) stop("an arm of the other rate in the unit records", call. = FALSE)
  if (scoring == "main") D$old <- u3_old_table(u3_load_records(study, U3$label1, "ua_s2a_units"))
  if (records) D$records <- recs
  D
}
u3_Ws <- function(D, engine, sets = U3$sets) lapply(stats::setNames(nm = sets), function(s) u3_wide(D, s, engine))
u3_bundle_file <- function(study, what, rate_id, ds) file.path(study, U3$label1, what, rate_id, paste0(ds, "__ua__", c(maps = "bundle", draws = "draws")[[what]], ".rds"))
u3_tasks <- function(study) {
  t <- kl2g_read_table(file.path(study, U3$label, "tables", "tasks_ua_s2a2_units.tsv"))
  if (anyDuplicated(t$dataset_id)) stop("the task table gives a data set twice", call. = FALSE)
  t
}
# forecast record of an arm and engine for one task-table row (scoring main)
u3_record_of <- function(study, row) function(arm, engine) {
  stored <- function(root, method, id, sha) kl2g_read_record(root, study, method, row$rate_id, id, row$dataset_id, sha)$rec
  if (engine == "abm5") {
    if (arm == "K0") return(stored(row$k_root, "karst", row$k_id, row$k_sha))
    if (arm == "N") return(stored(row$n_root, "ref_neutral", row$n_id, row$n_sha))
    if (arm == "T") return(stored(row$t_root, "ref_true_landscape", row$t_id, row$t_sha))
  }
  dir <- if (engine == "det") "det" else "forecasts"
  name <- file.path(dir, arm, row$rate_id, paste0(row$dataset_id, "__fc__ua__", arm, "__", engine, ".rds"))
  # arms of 2A-1 are read where they were stored (the 10 data sets made again in the new folder are no arm of the scoring)
  for (label in if (arm %in% U3$old_arms) c(U3$label1, U3$label) else c(U3$label, U3$label1)) {
    r <- u3_read_rec(file.path(study, label, name))
    if (!is.null(r)) return(r)
  }
  NULL
}

# ---- main -------------------------------------------------------------------------------------------------
u3_main <- function(args) {
  opt <- list(set = NA_character_, engine = NA_character_, chunk = "1", of = "1", out = NA_character_, scoring = "main")
  what <- args[1L]; i <- 2L
  while (i < length(args)) { n <- sub("^--", "", args[i]); if (!n %in% names(opt)) stop("unknown option ", args[i], call. = FALSE); opt[[n]] <- args[i + 1L]; i <- i + 2L }
  study <- normalizePath(getwd())
  u3_setup(study)
  scoring <- opt$scoring
  out <- if (is.na(opt$out)) file.path(study, U3$label, "second_u1", if (scoring == "default") "default" else "") else opt$out
  out <- sub("/+$", "", out)
  if (scoring == "default" && is.na(opt$out)) out <- file.path(study, U3$label, "second_u1_default")
  set <- opt$set; engine <- opt$engine
  if (what %in% c("tables", "signal") && (!set %in% U3$sets || !engine %in% U3$engines)) stop("--set and --engine", call. = FALSE)
  suf <- if (is.na(set)) "" else paste0("__", set, "_", engine)
  wr <- function(x, name, sub = "common", s = suf) u3_write(x, file.path(out, sub), paste0(name, s, ".tsv"))
  if (what == "setup") {
    cat("setup ok\n")
  } else if (what == "tables") {
    D <- u3_data(study, scoring)
    W <- u3_wide(D, set, engine)
    res <- u3_tables_set(W)
    if (scoring == "default" && !is.null(W$units)) {
      own <- u3_tab_own_arm(W)
      res$ua_sel <- u3_rbind(own$sel); res$ua_sel_by_day <- u3_rbind(own$byday)
    }
    for (n in names(res)) if (scoring == "main" || n %in% u3_default_names) wr(res[[n]], n)
    cat("tables written:", length(res), "\n")
  } else if (what == "signal") {
    D <- u3_data(study, scoring)
    W <- u3_wide(D, set, engine)
    res <- u3_tab_signal(W)
    res$ua_d_i <- u3_tab_d_i(W, unname(U3$bases_arm), "X")
    for (n in names(res)) wr(res[[n]], n)
    cat("signal tables written:", length(res), "\n")
  } else if (what == "sheet") {
    tasks <- u3_tasks(study)
    n_none <- 0L
    items <- lapply(seq_len(nrow(tasks)), function(j) {
      r <- tasks[j, , drop = FALSE]; ds <- as.character(r$dataset_id)
      b <- u3_read_rec(u3_bundle_file(study, "maps", r$rate_id, ds), need_run = FALSE)
      if (is.null(b) || is.null(b$nodes)) { n_none <<- n_none + 1L; return(NULL) }
      d <- u3_read_rec(u3_bundle_file(study, "draws", r$rate_id, ds), need_run = FALSE)
      if (!is.null(d) && !identical(as.character(if (is.data.frame(d$nodes)) d$nodes$k else d$nodes), as.character(b$nodes$k))) stop("the draws have other nodes than the bundle", call. = FALSE)
      z <- u3_z_one(b, d)
      if (is.null(z)) return(NULL)
      list(dataset_id = ds, base = as.character(r$base_seed), set = as.character(r$pilot_set), share = z$share, sd = z$sd)
    })
    n_none <- sum(vapply(items, is.null, logical(1L)))
    res <- u3_z_tables(items)
    for (n in names(res)) wr(res[[n]], n, "common", "")
    cat("sheet written; data sets left out (no bundle, no nodes, or no starting cell on the map):", n_none, "\n")
  } else if (what %in% c("cross", "draw")) {
    D <- u3_data(study, scoring)
    Wa <- u3_Ws(D, "abm5"); Wd <- u3_Ws(D, "det")
    if (scoring == "default") {
      conf <- lapply(c("own", "r3"), function(s) u3_mine(file.path(study, U3$label, "second_u1", s), "ua_config"))
      names(conf) <- c("own", "r3")
      for (setting in names(conf)) {
        C <- conf[[setting]]$C[order(conf[[setting]]$branch)]
        res <- u3_tab_default(c(Wa, Wd), C)
        for (n in names(res)) wr(res[[n]], n, setting, "")
      }
      wr(u3_rbind(lapply(U3$sets, function(s) u3_tab_map(D, s))), "ua_map_accuracy", "common", "")
      wr(u3_rbind(lapply(U3$sets, function(s) u3_tab_kh(D, s, list(abm5 = Wa[[s]], det = Wd[[s]])))), "ua_kh", "common", "")
      wr(u3_tab_counts(D), "ua_counts", "common", ""); wr(u3_tab_failures(D), "ua_failures", "common", "")
      W <- c(Wa, Wd); W <- Filter(function(w) !is.null(w$units), W)
      wr(u3_rbind(lapply(W, u3_tab_no_distance)), "ua_no_distance", "common", "")
      wr(u3_rbind(lapply(W, u3_tab_close)), "ua_close_pairs", "common", "")
      cat("default cross tables written\n")
      return(invisible(TRUE))
    }
    sheet <- u3_mine(file.path(out, "common"), "ua_z_verdict")
    if (is.null(sheet)) stop("the sheet has not been written", call. = FALSE)
    sheet_state <- sheet$rung_Z_b1[sheet$denominator == "s_floor"]
    fa <- lapply(stats::setNames(nm = U3$main), function(s) u3_tab_fa(D, s))
    draws <- u3_tab_draws(D, Wd)
    if (what == "cross") {
      wr(u3_rbind(lapply(U3$sets, function(s) u3_tab_fa(D, s))), "ua_fa", "common", "")
      wr(draws, "ua_draws", "common", "")
      wr(u3_rbind(lapply(U3$sets, function(s) u3_tab_kh(D, s, list(abm5 = Wa[[s]], det = Wd[[s]])))), "ua_kh", "common", "")
      wr(u3_tab_counts(D), "ua_counts", "common", ""); wr(u3_tab_failures(D), "ua_failures", "common", "")
      W <- Filter(function(w) !is.null(w$units), c(Wa, Wd))
      wr(u3_rbind(lapply(W, u3_tab_no_distance)), "ua_no_distance", "common", "")
      wr(u3_rbind(lapply(W, u3_tab_close)), "ua_close_pairs", "common", "")
      cache <- new.env()
      for (setting in c("own", "r3")) {
        r <- u3_decide(Wa, Wd, fa, draws, sheet_state, setting, cache)
        for (n in c("ua_steps", "ua_trigger", "ua_config", "ua_guardrails", "ua_v3")) wr(r[[n]], n, setting, "")
        cc <- u3_tab_c(c(Wa, Wd), r$C)
        for (n in names(cc)) wr(cc[[n]], n, setting, "")
      }
      cat("cross tables written\n")
    } else {
      res <- list()
      for (setting in c("own", "r3")) {
        r1 <- u3_decide(Wa, Wd, fa, draws, sheet_state, setting, new.env())
        r2 <- u3_decide(Wa, Wd, fa, draws, sheet_state, setting, new.env(), u3_idx_other)
        cmp <- function(what, a, b, keys, col) {
          k <- function(d) do.call(paste, c(lapply(keys, function(x) as.character(d[[x]])), sep = "\r"))
          j <- match(k(a), k(b))
          u3_row(setting = setting, what = what, compared = sum(!is.na(j)), differ = sum(a[[col]][!is.na(j)] != b[[col]][j[!is.na(j)]]),
                 one_draw_only = sum(is.na(j)) + sum(!k(b) %in% k(a)))
        }
        res <- c(res, list(cmp("step words pool3", r1$ua_steps, r2$ua_steps, c("branch", "rung"), "word_pool3"),
                           cmp("step words stageC_old", r1$ua_steps, r2$ua_steps, c("branch", "rung"), "word_stageC_old"),
                           cmp("guardrail states", r1$ua_guardrails, r2$ua_guardrails, c("arm", "ref", "engine", "reading", "rung", "id", "set"), "state"),
                           cmp("configurations", r1$ua_config, r2$ua_config, "branch", "C")))
        c1 <- u3_tab_c(c(Wa, Wd), r1$C, with_sel = FALSE)
        c2 <- u3_tab_c(c(Wa, Wd), r1$C, u3_idx_other, with_sel = FALSE)
        if (!is.null(c1$ua_guard52)) res <- c(res, list(cmp("ua_guard52 states", c1$ua_guard52, c2$ua_guard52, c("set", "engine", "C"), "state")))
        yes <- function(d) { d$yes <- ifelse(d$status != "ok", "not read", ifelse(d$lo > 0, "holds", "not shown")); d }
        x1 <- u3_rbind(list(c1$ua_d_i_C, u3_rbind(lapply(c(Wa, Wd), u3_tab_d_i, arms = unname(U3$bases_arm), units = "X"))))
        x2 <- u3_rbind(list(c2$ua_d_i_C, u3_rbind(lapply(c(Wa, Wd), u3_tab_d_i, arms = unname(U3$bases_arm), units = "X", draw = u3_idx_other))))
        if (!is.null(x1)) res <- c(res, list(cmp("D and I", yes(x1), yes(x2), c("set", "engine", "arm", "reading", "units"), "yes")))
      }
      r <- u3_rbind(res)
      u3_write(r, out, "draw_depends.tsv")
      print(r, row.names = FALSE)
    }
  } else if (what == "layer") {
    D <- u3_data(study, "main", records = TRUE)
    pk <- u3_layer_sample(D$meta)
    pick <- pk$pick[(seq_along(pk$pick) - 1L) %% as.integer(opt$of) == as.integer(opt$chunk) - 1L]
    tasks <- u3_tasks(study)
    res <- lapply(pick, function(ds) {
      row <- tasks[tasks$dataset_id == ds, , drop = FALSE]
      if (nrow(row) != 1L) stop("the task table has no single row for a data set", call. = FALSE)
      UR <- D$records[[ds]]
      B <- u3_read_rec(u3_bundle_file(study, "maps", row$rate_id, ds), need_run = FALSE)
      DR <- u3_read_rec(u3_bundle_file(study, "draws", row$rate_id, ds), need_run = FALSE)
      TG <- kus_read_target(study, row$target_root, row$rate_id, ds)$target
      tf <- file.path(kl2g_abs(row$truth_root, study), "truths", "truth", row$rate_id, paste0(ds, "__truth.rds"))
      TR <- if (file.exists(tf)) readRDS(tf)$truth$nodes else NULL
      if (is.null(B) || is.null(B$nodes) || is.null(TG)) return(u3_miss(if (is.null(TG)) "no_target" else "no_bundle"))
      r <- u3_layer_one(B, DR, TG, UR, TR, u3_record_of(study, row), ds %in% pk$propagate)
      if (is.null(TR)) r <- rbind(r, u3_miss("no_truth"))
      r
    })
    s <- u3_layer_sum(u3_rbind(res))
    u3_write(s, file.path(out, "common"), paste0("layer__", opt$chunk, ".tsv"))
    cat("layer: data sets", length(pick), "; values", sum(s$n), "; over tolerance", sum(s$n_over), "; one side only", sum(s$one_side), "\n")
  } else if (what == "compare") {
    r <- u3_compare(out, file.path(study, U3$label), scoring)
    free <- function(stem) { n <- paste0(stem, ".tsv"); i <- 1L; while (file.exists(file.path(out, n))) { i <- i + 1L; n <- paste0(stem, "_", i, ".tsv") }; n }
    u3_write(r$table, out, free("compare"))
    cat("setting that decides:", r$setting, "\n")
    print(r$table, row.names = FALSE)
    ok <- all(!is.na(r$table$rows)) && sum(r$table$n_value_over, r$table$words_differ, r$table$only_mine, r$table$only_theirs, abs(r$table$columns_missing)) == 0
    if (scoring == "main") {
      l <- u3_mine(file.path(out, "common"), "layer")
      if (!is.null(l)) {
        for (cn in c("n", "n_over", "n_le_1e6", "max_abs", "one_side")) l[[cn]] <- as.numeric(l[[cn]])
        s <- u3_layer_sum(l); u3_write(s, out, free("compare_layer")); cat("layer below the units:\n"); print(s, row.names = FALSE)
      }
      ok <- ok && !is.null(l) && sum(s$n_over, s$one_side) == 0
    }
    cat(if (isTRUE(ok)) "agrees\n" else "does not agree\n")
  } else stop("unknown part: ", what, call. = FALSE)
  invisible(TRUE)
}

if (!nzchar(Sys.getenv("U3_NO_MAIN")) && sys.nframe() == 0L) u3_main(commandArgs(trailingOnly = TRUE))
