# kn_ua_2a2_score_Ver2.R -- from R/kn_ua_2a2_score.R (sha256 cf110e3ccd3893e1603f0a5e74e7346c6dacc9f5292933219a1c04c8a9aa9e6e), by step 2A.9f (briefs/UA_2A.9f_fix.md, after log/UA_2A.9c_audit.md). Changed:
# the 50-draw line needs 6 bases on both main sets (M1); V3 without an interval is "not read" (M2); D and I of X on the units of both X (M5); a score without a distance is counted and above 5% the
# signal readings cannot be read (S1); absent bundles of the default rate and the 40 remakes of 10.6 (b) are asked for (S2, S3); K_h has 2A-1's key and units (S5); the later scorings take the
# reading of the guardrails of the main scoring (S7); F-d has no "open" state (F1); the table of the rule of 5.2 says it is a proposal (F2); the sheet of branch 1 without an answer is said (R4).
# kn_ua_2a2_score -- the scorer of line UA, stage 2A-2 (design/D_UA_STAGE2A2_r4.md 2.4, 3, 4, 5, 8, 9, 10.6 c; where silent design/D_UA_STAGE2A_r3.md 1.3, 1.4, 6, 7). A new file of step 2A.9 part B,
# after R/kn_ua_s2a_score_Ver2.R (named in results_local/ua/code/code_set_ua_s2a_AB_Ver2.txt; not sourced). Each set of arms is scored once, into its own folder score_<set>. The rule of part 6
# (stage 2B) is not coded. Values go into the tables only; the screen gets words, decisions and counts.
#
#   Rscript R/kn_ua_2a2_score_Ver2.R --root ROOT --tag uN --set main|draws50|runs20|default --step-guardrails own|r3 [--outcomes FILE] [--tao-decision FILE] [--cells FILE]
#     --step-guardrails  which reading of the guardrails of a step decides: own (spec 4.2) or r3 (D_UA_STAGE2A_r3 7: against K0, all starting cells, above neutral). Both are computed and written.
#                        No default (T2 is Tao's).
# Exit codes: 0 done, 1 refused or a failed check, 3 an input is missing, 5 a guard refused a read.

# ---- the frame ---------------------------------------------------------------------------------------------------------------------------------

# One row per data set, member and day. `cells`: the truth-invalid cells, for records without a truth_valid of their own.
kub22_frame <- function(recs, cells = NULL) {
  one <- lapply(recs, function(r) {
    m <- r$members
    out <- data.frame(dataset_id = r$dataset_id, set = r$pilot_set, base = as.character(r$base_seed), design_id = r$design_id, condition_id = r$condition_id, generator = r$generator,
                      rate_id = r$rate_id, horizon = m$horizon, arm = m$arm, engine = m$engine, fit = m$fit, scored = m$scored, status = m$status, ls = as.numeric(m$log_score),
                      per_major = as.numeric(m$per_major), start_share = as.numeric(m$start_share), lost = as.numeric(m$lost), n_live = m$n_live, n_draw = m$n_draw, fm_ok = as.logical(m$fm_ok),
                      stringsAsFactors = FALSE)
    for (q in c("d_true", "d_all", "d_own", "d_still", "d_true_own", "d_score")) out[[q]] <- as.numeric(m[[q]])
    out$n_major <- r$n_major
    out$d_error <- if (is.null(m$d_error)) NA_character_ else as.character(m$d_error)
    out$truth_valid <- if (is.null(r$truth_valid)) NA else unname(r$truth_valid[as.character(out$horizon)])
    out
  })
  W <- do.call(rbind, one); rownames(W) <- NULL
  need <- is.na(W$truth_valid)
  if (any(need)) {
    if (is.null(cells)) kua2_defect("the cells file is needed for the truth validity of records without one")
    W$truth_valid[need] <- ke4_join_cells(W[need, , drop = FALSE], cells)$truth_valid
  }
  W$valid <- W$truth_valid %in% TRUE & W$scored %in% TRUE
  W$ls[!(W$status %in% "ok" & is.finite(W$ls) & !(W$fm_ok %in% FALSE))] <- NA_real_
  W$uid <- paste(W$dataset_id, W$horizon, sep = "\r")
  W$s_base <- NA_real_; W$s_pred0 <- NA_real_
  W
}
# The stored distances of 2A-1 (d_base and pred0 of its unit records, made without a seed) beside the new ones: columns s_base, s_pred0 of the arms that 2A-1 has (spec 10.6 c).
kub22_add_stored <- function(W, old) {
  k <- match(paste(W$uid, W$arm, W$engine, sep = "\r"), paste(old$dataset_id, old$horizon, old$arm, old$engine, sep = "\r"))
  W$s_base <- old$d_base[k]; W$s_pred0 <- old$pred0[k]
  W
}
kub22_stored_frame <- function(records) {
  kub22_bind(lapply(records, function(r) {
    m <- r$members
    data.frame(dataset_id = r$dataset_id, horizon = m$horizon, arm = m$arm, engine = m$engine, d_base = as.numeric(m$d_base), pred0 = as.numeric(m$pred0), ls = as.numeric(m$log_score),
               stringsAsFactors = FALSE)
  }))
}

kub22_arm <- function(W, set, engine, arm) W[W$set == set & W$engine == engine & W$arm == arm, , drop = FALSE]
# S1: valid units with a finite score but without a distance, by set, engine, arm and day; above 5% of the valid units of the arm on a day, the signal readings that use the arm cannot be read.
KUB22_SIGNAL_DIST <- c("d_true", "d_all", "d_own", "d_still", "d_true_own")
kub22_no_dist <- function(x) is.finite(x$ls) & !Reduce(`&`, lapply(KUB22_SIGNAL_DIST, function(q) is.finite(x[[q]])))
kub22_no_distance <- function(W) {
  y <- W[W$valid %in% TRUE, , drop = FALSE]
  if (!nrow(y)) return(data.frame(empty = character(0)))
  bad <- kub22_no_dist(y)
  out <- kub22_bind(lapply(split(seq_len(nrow(y)), list(y$set, y$engine, y$arm, y$horizon), drop = TRUE), function(i) {
    k <- i[bad[i]]
    msg <- if (is.null(y$d_error)) character(0) else unique(y$d_error[k][!is.na(y$d_error[k])])
    data.frame(set = y$set[i[1L]], engine = y$engine[i[1L]], arm = y$arm[i[1L]], horizon = y$horizon[i[1L]], n_valid = length(i), n_score_no_distance = length(k), share = length(k) / length(i),
               above_5pct = if (100 * length(k) > KUB22$lost_percent * length(i)) "yes" else "no", message = paste(msg, collapse = " | "), stringsAsFactors = FALSE)
  }))
  out[order(out$set, out$engine, out$arm, out$horizon, method = "radix"), , drop = FALSE]
}
kub22_lost_distance <- function(W, set, engine, arms) {
  any(vapply(unique(arms), function(a) {
    x <- kub22_arm(W, set, engine, a); x <- x[x$valid %in% TRUE, , drop = FALSE]
    if (!nrow(x)) return(FALSE)
    bad <- kub22_no_dist(x)
    any(vapply(unique(x$horizon), function(h) 100 * sum(bad[x$horizon == h]) > KUB22$lost_percent * sum(x$horizon == h), NA))
  }, NA))
}
kub22_unread <- function(r) { r$estimate <- NA_real_; r$lo <- NA_real_; r$hi <- NA_real_; r$status <- "not read"; r }
# The units of a comparison (spec 1.3 of r3): valid truth and a finite score of every arm of `arms`. Returns the frames, row for row the same units.
kub22_common <- function(W, set, engine, arms) {
  arms <- unique(arms)
  fr <- lapply(stats::setNames(arms, arms), function(a) kub22_arm(W, set, engine, a))
  ids <- Reduce(intersect, lapply(fr, function(x) x$uid[x$valid & is.finite(x$ls)]))
  ids <- sort(ids, method = "radix")
  lapply(fr, function(x) x[match(ids, x$uid), , drop = FALSE])
}
# The matched references of an arm: K0, N, T of its fit. T is left out where no true-landscape forecast is stored at all (the default rate).
kub22_suffix <- function(a) if (grepl("+", a, fixed = TRUE)) sub("^[^+]*", "", a) else ""
kub22_refs <- function(W, set, engine, a, b = NULL) {
  s <- kub22_suffix(a); if (nzchar(s)) s <- "+default"
  r <- paste0(KUB22$refs, s)
  r <- r[r %in% W$arm[W$set == set & W$engine == engine] | !grepl("^T", r)]
  unique(c(a, b, r))
}
# The keys of the resamples. A number that 2A-1 already has keeps its old key; every other one has the key of this stage.
kub22_is_old <- function(engine, a, b = NULL) engine %in% c("abm5", "det") && all(c(a, b) %in% KUB22$old_arms)
kub22_key <- function(set, engine, a, b = NULL) paste(if (kub22_is_old(engine, a, b)) "UA|2A" else "UA|2A2", set, engine, if (is.null(b)) a else paste0(a, "-", b), sep = "|")
# The key of a quantity that only this stage has (spec 8: k(A,B) = "UA|2A2|<set>|<engine>|<A>-<B>").
kub22_new_key <- function(set, engine, a, b = NULL) paste("UA|2A2", set, engine, if (is.null(b)) a else paste0(a, "-", b), sep = "|")

# ---- log score ---------------------------------------------------------------------------------------------------------------------------------

# A - B on the log score: units of A, B and the matched K0, N, T; gamma = T - B; the word. `units`: a filter of the units (day, rate), as a function of a frame of one arm.
kub22_compare <- function(W, set, engine, a, b, n_boot, cache = ka4s_new_cache(), keep = NULL, tag = "", col = "ls") {
  x <- kub22_common(W, set, engine, kub22_refs(W, set, engine, a, b))
  if (!is.null(keep)) { k <- keep(x[[a]]); x <- lapply(x, function(y) y[k, , drop = FALSE]) }
  t_arm <- paste0("T", if (nzchar(kub22_suffix(a))) "+default" else "")
  s <- x[[a]][[col]] - x[[b]][[col]]
  g <- if (col == "ls" && !is.null(x[[t_arm]])) x[[t_arm]]$ls - x[[b]]$ls else rep(NA_real_, length(s))
  ok <- is.finite(s)
  gg <- ifelse(is.finite(g[ok]), g[ok], 0)
  key <- if (nzchar(tag)) paste0(kub22_new_key(set, engine, a, b), tag) else kub22_key(set, engine, a, b)
  st <- ka4s_stat(x[[a]]$base[ok], s[ok], gg, key, n_boot, KUS$conf, cache)
  if (!any(is.finite(g[ok]))) { st$gamma <- NA_real_; st$g_lo <- NA_real_; st$g_hi <- NA_real_ }
  w <- ka4s_word(st$n_base, st$D, st$lo, st$hi, st$gamma, st$g_lo, min_base = KUS$min_bases)
  if (st$n_base < KUS$min_bases) for (q in c("lo", "hi", "g_lo", "g_hi")) st[[q]] <- NA_real_
  data.frame(set = set, engine = engine, arm = a, ref = b, n_units = sum(ok), n_base = st$n_base, D = st$D, lo = st$lo, hi = st$hi, gamma = st$gamma, g_lo = st$g_lo, g_hi = st$g_hi,
             word = w$word, why = w$why, stringsAsFactors = FALSE)
}

# Value of a base = mean over its values; the median over bases, with the interval of the resamples of whole bases when 6 or more bases have a value.
kub22_med <- function(base, value, key, n_boot) {
  ok <- is.finite(value)
  s <- ka4s_stat(as.character(base)[ok], value[ok], value[ok], key, n_boot, KUS$conf)
  if (s$n_base < KUS$min_bases) { s$lo <- NA_real_; s$hi <- NA_real_ }
  data.frame(n_units = sum(ok), n_base = s$n_base, value = s$D, lo = s$lo, hi = s$hi)
}

# ---- the selection signal ------------------------------------------------------------------------------------------------------------------------

# The mean over the days of rho(b1, p1) - rho(b2, p2) (b2, p2 absent: rho(b1, p1) alone), with the interval of the resamples of whole bases. Read only with 6 or more bases and 20 or more units on
# each of the three days (spec 5.2, "Least data"). `u`: data frame base_id, horizon, b1, p1[, b2, p2].
kub22_rho <- function(u, key, n_boot, days = KUB22$days) {
  two <- !is.null(u$b2)
  ok <- is.finite(u$b1) & is.finite(u$p1) & (if (two) is.finite(u$b2) & is.finite(u$p2) else TRUE)
  u <- u[ok, , drop = FALSE]
  per_day <- vapply(days, function(h) sum(u$horizon == h), 0L)
  n_base <- length(unique(u$base_id))
  value <- function(r) {
    d <- vapply(days, function(h) {
      i <- r[u$horizon[r] == h]
      a <- fm_spearman(u$b1[i], u$p1[i])
      if (two) a - fm_spearman(u$b2[i], u$p2[i]) else a
    }, 0)
    if (all(is.finite(d))) mean(d) else NA_real_
  }
  out <- data.frame(n_units = nrow(u), n_base = n_base, estimate = NA_real_, lo = NA_real_, hi = NA_real_, status = "not read", stringsAsFactors = FALSE)
  if (n_base < KUB22$min_bases || any(per_day < KUB22$min_units)) return(out)
  out$estimate <- value(seq_len(nrow(u)))
  if (!is.finite(out$estimate)) return(out)
  bi <- fm_boot_indices(u$base_id, key, n_boot)
  rows_of <- split(seq_len(nrow(u)), factor(as.character(u$base_id), levels = bi$base))
  boot <- apply(bi$idx, 1L, function(ix) value(unlist(rows_of[ix], use.names = FALSE)))
  ci <- fm_interval(boot, KUS$conf)
  out$lo <- ci[1L]; out$hi <- ci[2L]; out$status <- "ok"
  out
}
# S(A) - S(B) from the own start (spec 5.2): base = D_true (all starting cells to the truth), predicted = D_own (the forecast's own start to the forecast). `x`: the common frames.
kub22_own_units <- function(x, a, b = NULL) {
  u <- data.frame(base_id = x[[a]]$base, horizon = x[[a]]$horizon, b1 = x[[a]]$d_true, p1 = x[[a]]$d_own, stringsAsFactors = FALSE)
  if (!is.null(b)) { u$b2 <- x[[b]]$d_true; u$p2 <- x[[b]]$d_own }
  u
}
kub22_own_diff <- function(W, set, engine, a, b, n_boot, keep = NULL, tag = "|sel") {
  x <- kub22_common(W, set, engine, kub22_refs(W, set, engine, a, b))
  if (!is.null(keep)) { k <- keep(x[[a]]); x <- lapply(x, function(y) y[k, , drop = FALSE]) }
  cbind(data.frame(set = set, engine = engine, arm = a, ref = b, stringsAsFactors = FALSE), kub22_rho(kub22_own_units(x, a, b), paste0(kub22_new_key(set, engine, a, b), tag), n_boot))
}
# The signal of r3 (from all starting cells): the statistic of fm_stat_rho. For a pair of arms that 2A-1 has, on the stored distances and under the old key (10.6 c).
kub22_old_units <- function(x, a, b, stored) {
  u <- data.frame(unit_id = x[[a]]$uid, base_id = x[[a]]$base, horizon = x[[a]]$horizon, base = if (stored) x[[a]]$s_base else x[[a]]$d_true,
                  pred0_a = if (stored) x[[a]]$s_pred0 else x[[a]]$d_all, pred0_b = if (stored) x[[b]]$s_pred0 else x[[b]]$d_all, stringsAsFactors = FALSE)
  u[is.finite(u$base) & is.finite(u$pred0_a) & is.finite(u$pred0_b), , drop = FALSE]
}
kub22_fig2d <- function(W, set, engine, a, b, n_boot, stored = kub22_is_old(engine, a, b)) {
  x <- kub22_common(W, set, engine, kub22_refs(W, set, engine, a, b))
  u <- kub22_old_units(x, a, b, stored)
  rules <- fm_rules; rules$n_boot <- n_boot
  row <- fm_stat_rho(u, paste0(kub22_key(set, engine, a, b), "|fig2d"), rules)
  by <- fm_rho_diff(u, rules)$by_horizon
  head <- data.frame(set = set, engine = engine, arm = a, ref = b, distances = if (stored) "stored" else "seeded", stringsAsFactors = FALSE)
  list(row = cbind(head, row[, c("n_units", "n_base", "estimate", "ci_low", "ci_high", "horizons", "status")]),
       by_day = if (nrow(by)) cbind(head[rep(1L, nrow(by)), ], by) else NULL)
}
# Readings D and I (spec 8). D(A) = rho[W(x_all,p), W(x_all,q(A))] - rho[W(x_all,p), W(x_all,x0(A))]. I(A) = rho[W(x0(A),p), W(x0(A),q(A))] - rho[W(x_all,p), W(x_all,q(N))]. `ids`: the arms whose finite score a unit needs.
kub22_d_i <- function(W, set, engine, a, ids, n_boot, units = "C") {
  x <- kub22_common(W, set, engine, c(a, ids))
  if (is.null(x$N)) return(NULL)
  ud <- data.frame(base_id = x[[a]]$base, horizon = x[[a]]$horizon, b1 = x[[a]]$d_true, p1 = x[[a]]$d_all, b2 = x[[a]]$d_true, p2 = x[[a]]$d_still, stringsAsFactors = FALSE)
  ui <- data.frame(base_id = x[[a]]$base, horizon = x[[a]]$horizon, b1 = x[[a]]$d_true_own, p1 = x[[a]]$d_own, b2 = x$N$d_true, p2 = x$N$d_all, stringsAsFactors = FALSE)
  key <- function(q) paste0(paste("UA|2A2", set, engine, if (q == "D") a else paste0(a, "-N"), sep = "|"), "|sel:", q)
  d <- kub22_rho(ud, key("D"), n_boot); i <- kub22_rho(ui, key("I"), n_boot)
  if (kub22_lost_distance(W, set, engine, a)) d <- kub22_unread(d)
  if (kub22_lost_distance(W, set, engine, c(a, "N"))) i <- kub22_unread(i)
  rbind(cbind(data.frame(set = set, engine = engine, arm = a, reading = "D", units = units, stringsAsFactors = FALSE), d),
        cbind(data.frame(set = set, engine = engine, arm = a, reading = "I", units = units, stringsAsFactors = FALSE), i))
}

# ---- per-major error, F-a, guardrails --------------------------------------------------------------------------------------------------------------

kub22_major_pair <- function(W, set, engine, a, b) {
  x <- kub22_common(W, set, engine, kub22_refs(W, set, engine, a, b))
  ok <- is.finite(x[[a]]$per_major) & is.finite(x[[b]]$per_major)
  base <- x[[a]]$base[ok]
  med <- function(v) if (length(v)) stats::median(as.numeric(tapply(v, factor(base), mean))) else NA_real_
  no <- unique(x[[a]]$dataset_id[x[[a]]$n_major == 0])
  list(n_base = length(unique(base)), n_units = sum(ok), a = med(x[[a]]$per_major[ok]), b = med(x[[b]]$per_major[ok]), n_no_major = length(no))
}

# F-a (spec 2.4). `fa`: data frame dataset_id, set, base, branch, arm, nodes, distance, rmse (valid truth only). Ratio of a base = mean rmse of `a` over mean rmse of `b` on the data sets with both;
# the median over bases. A distance without a value in a data set leaves both sides.
kub22_fa_ratio <- function(fa, set, a, b, distance, nodes = "all") {
  g <- function(arm) fa[fa$set == set & fa$arm == arm & fa$distance == distance & fa$nodes == nodes, , drop = FALSE]
  x <- g(a); y <- g(b)
  y <- y[match(x$dataset_id, y$dataset_id), , drop = FALSE]
  ok <- is.finite(x$rmse) & is.finite(y$rmse)
  none <- list(n_base = 0L, n_data_sets = 0L, n_left = sum(!ok), ratio = NA_real_, base = character(0), r = numeric(0))
  if (!any(ok)) return(none)
  f <- factor(as.character(x$base[ok]))
  r <- as.numeric(tapply(x$rmse[ok], f, mean)) / as.numeric(tapply(y$rmse[ok], f, mean))
  list(n_base = length(r), n_data_sets = sum(ok), n_left = sum(!ok), ratio = stats::median(r), base = levels(f), r = r)
}

kub22_guard_row <- function(id, set, readable, met, value, bound, n_base, n_units) {
  data.frame(id = id, set = set, value = value, bound = bound, n_base = as.integer(n_base), n_units = as.integer(n_units),
             state = if (!isTRUE(readable)) "unreadable" else if (isTRUE(met)) "holds" else "broken", stringsAsFactors = FALSE)
}
kub22_fd <- function(W, set, engine, arm) {
  x <- kub22_arm(W, set, engine, arm)
  valid <- sum(x$valid); missing <- sum(x$valid & !is.finite(x$ls))
  kub22_guard_row("F-d missing units and fm_check_run", set, valid > 0, 100 * missing <= KUB22$missing_percent * valid && !any(x$fm_ok %in% FALSE),
                  if (valid) missing / valid else NA_real_, KUB22$missing_percent / 100, length(unique(x$base[x$valid])), valid)
}
# The guardrails of the step from `ref` to `new` on `engine`, in one reading: own (spec 4.2, against `ref`) or r3 (against K0, from all starting cells, above neutral). F-a on rung Z only, against the
# base of the branch in both readings. `ctx`: list(W, fa, n_boot, cache). Returns the rows.
kub22_guardrails <- function(ctx, new, ref, engine, reading, rung, base) {
  W <- ctx$W; n <- ctx$n_boot; out <- list()
  add <- function(x) out[[length(out) + 1L]] <<- x
  against <- if (reading == "r3") "K0" else ref
  if (rung == "Z") for (s in KUB22$main_sets) for (d in KUB22$distances) {
    r <- kub22_fa_ratio(ctx$fa, s, new, base, d)
    add(kub22_guard_row(paste("F-a error of the map, distance", d), s, r$n_base >= KUB22$min_bases, r$ratio <= KUB22$fa_bound, r$ratio, KUB22$fa_bound, r$n_base, r$n_data_sets))
  }
  for (s in KUB22$bg_sets) {
    r <- kub22_compare(W, s, engine, new, against, n, ctx$cache)
    add(kub22_guard_row("F-b log score", s, is.finite(r$lo), r$lo >= KUB22$fb_bound, r$lo, KUB22$fb_bound, r$n_base, r$n_units))
  }
  for (s in KUB22$main_sets) {
    f <- kub22_fig2d(W, s, engine, new, against, n)$row
    kept <- !kub22_lost_distance(W, s, engine, c(new, against))           # S1: too many units without a distance: unreadable, not broken
    if (reading == "own") {
      o <- kub22_own_diff(W, s, engine, new, against, n)
      add(kub22_guard_row("F-c signal from the own start", s, kept && o$status == "ok", o$estimate >= KUB22$fig_bound, o$estimate, KUB22$fig_bound, o$n_base, o$n_units))
      add(kub22_guard_row("F-c signal from all starting cells", s, kept && f$status == "ok" && is.finite(f$estimate), f$estimate >= KUB22$fig_bound, f$estimate, KUB22$fig_bound, f$n_base, f$n_units))
    } else {
      a <- kub22_fig2d(W, s, engine, new, "N", n)$row
      add(kub22_guard_row("F-c Fig. 2d above N", s, !kub22_lost_distance(W, s, engine, c(new, "N")) && a$status == "ok" && is.finite(a$ci_low), a$ci_low > 0, a$ci_low, 0, a$n_base, a$n_units))
      add(kub22_guard_row("F-c Fig. 2d against K0", s, kept && f$status == "ok" && is.finite(f$estimate), f$estimate >= KUB22$fig_bound, f$estimate, KUB22$fig_bound, f$n_base, f$n_units))
    }
    p <- kub22_major_pair(W, s, engine, new, against)
    add(kub22_guard_row("F-c per-major error", s, p$n_base >= KUB22$min_bases && is.finite(p$a) && is.finite(p$b), p$a <= KUB22$major_factor * p$b, p$a, KUB22$major_factor * p$b, p$n_base, p$n_units))
  }
  for (s in c(KUB22$main_sets, KUB22$bg_sets)) add(kub22_fd(W, s, engine, new))
  out <- kub22_bind(out)
  # F-a is read against the base of the branch in both readings (spec 2.4)
  cbind(data.frame(arm = new, ref = ifelse(startsWith(out$id, "F-a"), base, against), engine = engine, reading = reading, rung = rung, stringsAsFactors = FALSE), out)
}
kub22_guard_state <- function(g) {
  b <- g[g$state == "broken", ]; u <- g[g$state == "unreadable", ]
  lab <- function(x) paste(sprintf("%s on %s against %s", x$id, x$set, x$ref), collapse = "; ")
  if (nrow(b)) list(state = "broken", text = lab(b)) else if (nrow(u)) list(state = "unreadable", text = lab(u)) else list(state = "holds", text = "")
}

# ---- the words of the rules ------------------------------------------------------------------------------------------------------------------------

# Step-up (spec 4.1): better on one main set, at least ahead on the other.
kub22_step_up <- function(words) any(words == "better") && all(words %in% c("better", "ahead"))
# Trigger (spec 3.3): better on one main set, neither worse nor behind on the other; a set not read does not hold.
kub22_trigger_words <- function(words) any(words == "better") && !any(words %in% c("worse", "behind", "not read"))
# The configuration of a branch after rung Z: list(moved, X_star, why). `z_read`: the sheet of branch 1 did not say "no effect" on both main sets (branch 2: TRUE).
kub22_rung_z <- function(base, words, state, z_read) {
  moved <- isTRUE(z_read) && kub22_step_up(words) && state == "holds"
  why <- if (!isTRUE(z_read)) "not read: no effect on the sheet of branch 1 (spec 2.2); X-z stands beside" else if (moved) "moves up" else
    if (!kub22_step_up(words)) "stays: the step-up words do not hold" else if (state == "broken") "stays: a guardrail is broken" else "stays: a guardrail cannot be read"
  list(moved = moved, X_star = if (moved) paste0(base, "-z") else base, why = why)
}
kub22_draws_arm <- function(base, X_star) paste0(base, if (X_star == base) "-p" else "-zp")
# V3 on the Z step of one branch (spec 4.3). `abm`, `det`: data frames with set, D, lo, hi of the two main sets.
kub22_v3 <- function(abm, det) {
  res <- vapply(seq_len(nrow(abm)), function(i) {
    x <- abm[i, ]; y <- det[det$set == x$set, ]
    side <- if (isTRUE(x$lo > 0)) 1 else if (isTRUE(x$hi < 0)) -1 else 0
    if (!is.finite(x$lo)) "no interval" else if (side == 0) "interval holds 0" else if (!isTRUE(is.finite(y$D))) "no DET value" else if (sign(y$D) == side) "same sign" else "other sign"
  }, "")
  verdict <- if (any(res == "other sign")) "failed" else if (any(res %in% c("no interval", "no DET value"))) "not read" else if (any(res == "same sign")) "passed" else "no interval leaves out 0: V3 of 2A-1 stands"
  list(rows = res, verdict = verdict)
}
# The 50-draw line (spec 3.2): |median over bases of the mean difference| at most 0.005 on each main set. Without a value, or with fewer than 6 bases, on a main set it is not read (M1).
kub22_line50 <- function(D, n_base) {
  if (length(D) != 2L || length(n_base) != 2L || !all(is.finite(D)) || any(!is.finite(n_base) | n_base < KUB22$min_bases)) return("not read")
  if (all(abs(D) <= KUB22$line50)) "holds" else "fails"
}
# The trigger of a branch from the line, V3 and the words.
kub22_trigger <- function(line50, v3, words) {
  if (v3 %in% c("failed", "not read")) return("not read: V3 (Tao decides)")
  if (line50 == "not read") return("not read: the 50-draw line cannot be read (Tao decides)")
  if (line50 == "fails") return("not read: the 50-draw line fails")
  if (kub22_trigger_words(words)) "yes" else "no"
}
# F-d of the default rate (spec 9) from the rows of C - K0 on the two main sets. With a true-landscape forecast: neither worse nor behind (not read: unreadable). Without one: an interval wholly
# below 0 counts as broken.
kub22_fd_default <- function(rows) {
  state <- vapply(seq_len(nrow(rows)), function(i) {
    r <- rows[i, ]
    if (is.finite(r$gamma)) { if (r$word %in% c("worse", "behind")) "broken" else if (r$word == "not read") "unreadable" else "holds" }
    else { if (!is.finite(r$hi)) "unreadable" else if (r$hi < 0) "broken" else "holds" }
  }, "")
  if (any(state == "broken")) "broken" else if (any(state == "unreadable")) "unreadable" else "holds"
}

# ---- the gates and the checks before a record is read ------------------------------------------------------------------------------------------------

kub22_score_gates <- function(study, det_lib_sha, set) {
  kub22_gate(study, KUB22$spec_gate, KUA22$spec_sha256, "the spec gate")
  lf <- file.path(study, KUB22$list)
  if (!file.exists(lf)) kua2_defect("refused: the code list is missing")
  sha <- kn_run2_sha256(lf)
  kub22_gate(study, KUB22$code_gate, sha, "the code gate")
  kub22_check_list(study, kub22_code_files(study, "score"))
  kub22_gate(study, KUB22$det2_gate, det_lib_sha, "the gate of the second implementation")
  g <- c(spec = kn_run2_sha256(file.path(study, KUB22$spec_gate)), code = kn_run2_sha256(file.path(study, KUB22$code_gate)), det2 = kn_run2_sha256(file.path(study, KUB22$det2_gate)), code_list = sha)
  if (set == "runs20") {
    if (!kua22_runs20_ok(study)) kua2_defect("refused: the 20-run part is not released")
    g <- c(g, runs20 = kn_run2_sha256(file.path(study, KUA22$gate_runs20)))
  }
  g
}
kub22_v1 <- function(study) {
  f <- file.path(kub22_in(study), "det_checks", "V1", "v1_summary.tsv")
  if (!file.exists(f)) kua2_missing(paste("refused: the DET check V1 of 2A-1 is missing:", f))
  v1 <- kl2g_read_plain(f)
  lib <- unique(as.character(v1$det_lib_sha256))
  if (!nrow(v1) || !all(as.character(v1$pass) == "TRUE") || length(lib) != 1L) kua2_defect("refused: V1 of 2A-1 did not pass or names no single DET library")
  list(det_lib = lib, sha = kn_run2_sha256(f))
}
# The planned members of the units table: one row per data set and member, with the file.
kub22_planned <- function(ctx, units) {
  do.call(rbind, lapply(seq_len(nrow(units)), function(i) {
    row <- as.list(units[i, ])
    m <- kub22_members(row$members)
    file <- vapply(seq_len(nrow(m)), function(j) {
      if (m$source[j] == "new") return(kua22_fc_file(ctx$root, m$arm[j], m$engine[j], row$rate_id, row$dataset_id, m$fit[j]))
      if (m$source[j] == "s2a") return(kua2_fc_file(ctx$in_root, m$arm[j], m$engine[j], row$rate_id, row$dataset_id))
      cols <- if (m$fit[j] == "true") c(K0 = "k", N = "n", T = "t")[[m$arm[j]]] else c(K0 = "def_k", N = "def_n", T = "def_t")[[m$arm[j]]]
      kua2_record_file(ctx$study, row[[paste0(cols, "_root")]], "forecast", c(K0 = "karst", N = "ref_neutral", T = "ref_true_landscape")[[m$arm[j]]], row$rate_id, row[[paste0(cols, "_id")]])
    }, "")
    data.frame(dataset_id = row$dataset_id, set = row$pilot_set, arm = m$arm, engine = m$engine, fit = m$fit, source = m$source, file = file, stringsAsFactors = FALSE)
  }))
}
# The unit records are of this mode, table and code, and their inputs are unchanged.
kub22_tie <- function(recs, units, planned, ctx) {
  sha_of <- function(f) kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "result_sha256")
  for (i in seq_len(nrow(units))) {
    r <- recs[[i]]; d <- units$dataset_id[i]
    if (!identical(r$format, KUB22$format_units) || !identical(as.character(r$dataset_id), as.character(d))) kua2_defect(paste("a unit record is not the one of its place:", d))
    if (!identical(r$unit_mode, ctx$mode)) kua2_defect(paste("a unit record is of another mode:", d))
    if (!identical(r$code_hash, ctx$unit_hash)) kua2_defect(paste("a unit record was made with another code version:", d))
    if (!identical(r$manifest_sha, ctx$manifest_sha)) kua2_defect(paste("a unit record was made from another manifest of the tables:", d))
    p <- planned[planned$dataset_id == d, ]
    for (j in seq_len(nrow(p))) {
      key <- paste(kub22_arm_name(p$arm[j], p$fit[j]), p$engine[j], sep = "@")
      there <- file.exists(paste0(p$file[j], ".run.tsv")) && file.exists(p$file[j])
      used <- key %in% names(r$inputs)
      if (there != used) kua2_defect(sprintf("the unit record of %s and the records of %s do not agree: run the unit step again in a new tag", d, key))
      if (used && !identical(unname(r$inputs[[key]]), sha_of(p$file[j]))) kua2_defect(sprintf("the record of %s of %s changed after its unit record", key, d))
    }
    for (f in intersect(names(KUA22$fit_args), sub("^bundle\\+", "", grep("^bundle\\+", names(r$inputs), value = TRUE)))) {
      b <- kua22_bundle_file(ctx$in_root, ctx$root, f, units$rate_id[i], d)
      if (!identical(unname(r$inputs[[paste0("bundle+", f)]]), sha_of(b))) kua2_defect(paste("a bundle changed after its unit record:", d))
    }
    if (ctx$mode == "default") for (f in names(KUA22$fit_args)) {
      b <- kua22_bundle_file(ctx$in_root, ctx$root, f, units$rate_id[i], d)
      there <- file.exists(b) && file.exists(paste0(b, ".run.tsv"))
      if (there && (f != "initial_free" || isTRUE(r$land_valid)) && !(paste0("bundle+", f) %in% names(r$inputs)))
        kua2_defect(sprintf("the unit record of %s was made without the %s bundle that is there: run the unit step again in a new tag", d, f))
    }
  }
  invisible(TRUE)
}
# A table of the scoring of 2A-1, as its manifest names it.
kub22_stage1_table <- function(study, name) {
  dir <- file.path(kub22_in(study), "score")
  m <- kl2g_read_plain(file.path(dir, "ua_manifest.tsv"))
  f <- file.path(dir, paste0(name, ".tsv"))
  k <- which(m$role == "output" & m$file == basename(f))
  if (length(k) != 1L || !identical(kn_run2_sha256(f), m$sha256[k])) kua2_defect(paste("a table of the scoring of 2A-1 differs from its manifest:", name))
  kl2g_read_plain(f)
}

# Check 10.6 (c): K0m - K0 and F1b-m - K0m of 2A-1 within 1e-12: log score rows from the new unit records, signal rows from the stored distances. Any other difference stops. The difference on the new
# distances is only reported.
kub22_repro <- function(W, ls_old, fig_old, n_boot, cache, tol = KUB22$tol_repro) {
  near <- function(a, b) { a <- as.numeric(a); b <- as.numeric(b); (is.na(a) && is.na(b)) || isTRUE(abs(a - b) <= tol) }
  out <- list(); bad <- character(0)
  for (s in KUB22$sets) for (e in c("abm5", "det")) for (p in list(c("K0m", "K0"), c("F1b-m", "K0m"))) {
    a <- p[1L]; b <- p[2L]
    pick <- function(t) t[t$set == s & t$engine == e & t$arm == a & t$ref == b, , drop = FALSE]
    if (!nrow(kub22_arm(W, s, e, a))) next
    new <- kub22_compare(W, s, e, a, b, n_boot, cache); old <- pick(ls_old)
    if (nrow(old) != 1L) { bad <- c(bad, sprintf("%s %s %s-%s: no log score row of 2A-1", s, e, a, b)); next }
    same <- all(vapply(c("n_units", "n_base", "D", "lo", "hi", "gamma", "g_lo", "g_hi"), function(q) near(new[[q]], old[[q]]), NA)) && identical(new$word, as.character(old$word))
    if (!same) bad <- c(bad, sprintf("%s %s %s-%s: log score", s, e, a, b))
    f <- kub22_fig2d(W, s, e, a, b, n_boot, stored = TRUE)$row; fo <- pick(fig_old)
    fsame <- nrow(fo) == 1L && all(vapply(c("n_units", "n_base", "estimate", "ci_low", "ci_high"), function(q) near(f[[q]], fo[[q]]), NA))
    if (!fsame) bad <- c(bad, sprintf("%s %s %s-%s: signal on the stored distances", s, e, a, b))
    fn <- kub22_fig2d(W, s, e, a, b, n_boot, stored = FALSE)$row
    out[[length(out) + 1L]] <- data.frame(set = s, engine = e, arm = a, ref = b, D = new$D, D_2a1 = as.numeric(old$D[1L]), signal_stored = f$estimate, signal_seeded = fn$estimate,
                                          difference = fn$estimate - f$estimate, stringsAsFactors = FALSE)
  }
  if (length(bad)) kua2_defect(paste("check 10.6 (c) fails:", paste(bad, collapse = "; ")))
  kub22_bind(out)
}

# Pairs of data sets whose predicted distances of a day differ by less than 1e-6 (spec 10.4), by set, engine, arm and day.
kub22_close <- function(W, tol = KUB22$close) {
  y <- W[W$valid, , drop = FALSE]
  if (!nrow(y)) return(data.frame(empty = character(0)))
  kub22_bind(lapply(split(y, list(y$set, y$engine, y$arm, y$horizon), drop = TRUE), function(x) {
    n <- function(v) { v <- sort(v[is.finite(v)]); if (length(v) < 2L) 0L else sum(vapply(seq_along(v), function(i) sum(v > v[i] - tol & v < v[i] + tol) - 1L, 0L)) %/% 2L }
    data.frame(set = x$set[1L], engine = x$engine[1L], arm = x$arm[1L], horizon = x$horizon[1L], n_data_sets = nrow(x), pairs_all = n(x$d_all), pairs_own = n(x$d_own), stringsAsFactors = FALSE)
  }))
}

# ---- K_h, counts ------------------------------------------------------------------------------------------------------------------------------------

kub22_kh_table <- function(recs, W, n_boot) {
  kh <- do.call(rbind, lapply(recs, function(r) if (is.null(r$kh)) NULL else
    cbind(dataset_id = r$dataset_id, set = r$pilot_set, base = as.character(r$base_seed), design_id = r$design_id, r$kh, stringsAsFactors = FALSE)))
  if (is.null(kh)) return(data.frame(empty = character(0)))
  # ruling 8 of briefs/UA_2A.6_formats.md: the K0 row of the same unit (at the default rate K0+default), the arm's units of its comparison with K0 on abm5 where it has them, else on det
  suffix <- vapply(as.character(kh$arm), function(a) if (nzchar(kub22_suffix(a))) "+default" else "", "", USE.NAMES = FALSE)
  k0 <- kh[kh$arm %in% c("K0", "K0+default") & kh$nodes == "all" & kh$version == "map", ]
  n0 <- k0$n_S[match(paste(kh$dataset_id, kh$horizon, paste0("K0", suffix)), paste(k0$dataset_id, k0$horizon, k0$arm))]
  few <- kh$n_S < 2 | is.na(n0) | n0 < 2
  kh$few <- few; kh$Kh[few] <- NA_real_; kh$Kh_eq[few] <- NA_real_
  # the units of the arm's log score table
  uids <- unique(W[, c("set", "arm")])
  keep <- unlist(lapply(seq_len(nrow(uids)), function(i) {
    have <- unique(W$engine[W$set == uids$set[i] & W$arm == uids$arm[i]])
    e <- c(intersect(c("abm5", "det"), have), sort(setdiff(have, c("abm5", "det")), method = "radix"))[1L]
    u <- kub22_common(W, uids$set[i], e, kub22_refs(W, uids$set[i], e, uids$arm[i], paste0("K0", if (nzchar(kub22_suffix(uids$arm[i]))) "+default" else "")))[[uids$arm[i]]]
    if (nrow(u)) paste(uids$set[i], uids$arm[i], u$uid, sep = "\r")
  }))
  kh <- kh[paste(kh$set, kh$arm, paste(kh$dataset_id, kh$horizon, sep = "\r"), sep = "\r") %in% keep, ]
  if (!nrow(kh)) return(data.frame(empty = character(0)))
  day <- paste0("day", kh$horizon); bin <- paste0("bin:", kus_bin_of(kh$horizon, kus_interval_of(kh$design_id)))
  x <- rbind(cbind(kh, reading = day), cbind(kh, reading = bin))
  kub22_bind(lapply(split(x, list(x$set, x$arm, x$reading, x$version, x$nodes), drop = TRUE), function(y) {
    key <- paste(if (y$arm[1L] %in% KUB22$old_arms) "UA|2A|Kh" else "UA|2A2|Kh", y$set[1L], y$arm[1L], y$reading[1L], y$version[1L], y$nodes[1L], sep = "|")
    a <- kub22_med(y$base, y$Kh, key, n_boot); ok <- !y$few
    med <- function(v) { k <- is.finite(v); if (any(k)) stats::median(as.numeric(tapply(v[k], y$base[k], mean))) else NA_real_ }
    ra <- if (any(ok)) tapply(y$Kh[ok], y$base[ok], mean) / tapply(y$Kh_eq[ok], y$base[ok], mean) else NA_real_
    data.frame(set = y$set[1L], arm = y$arm[1L], reading = y$reading[1L], version = y$version[1L], nodes = y$nodes[1L], n_units = a$n_units, n_base = a$n_base, n_units_few = sum(y$few),
               Kh = a$value, Kh_lo = a$lo, Kh_hi = a$hi, Kh_eq = med(y$Kh_eq), ratio = stats::median(ra), C = med(y$C), n_nofinite = sum(y$n_nofinite), stringsAsFactors = FALSE)
  }))
}
kub22_counts <- function(state) {
  state$status <- ifelse(!state$completed, "absent", ifelse(is.na(state$run_status), "no status", state$run_status))
  state$message <- ifelse(is.na(state$message), "", state$message)
  by <- c("set", "arm", "engine", "status", "message")
  g <- do.call(paste, c(state[by], sep = "\r"))
  out <- do.call(rbind, lapply(split(state, factor(g, unique(g))), function(x) cbind(x[1L, by], n = nrow(x), n_map_out = sum(x$n_map_out, na.rm = TRUE))))
  rownames(out) <- NULL
  out
}

# ---- the tables of the main scoring (spec 8) ---------------------------------------------------------------------------------------------------------

# The comparisons of one set and engine: every arm against K0, N, T (and K0m for the F1 forms), and the steps inside a branch.
kub22_pairs <- function(arms) {
  p <- list()
  add <- function(a, b) if (a != b && a %in% arms && b %in% arms) p[[length(p) + 1L]] <<- c(a, b)
  for (a in arms) { for (b in c(KUB22$refs, if (startsWith(a, "F1")) "K0m")) add(a, b) }
  for (x in KUB22$bases) {
    add(paste0(x, "-z"), x); for (s in KUB22$settings) add(paste0(x, "-z.", s), x)
    add(paste0(x, "-p"), x); add(paste0(x, "-zp"), paste0(x, "-z")); add(paste0(x, "-zp"), x); add(paste0(x, "-p.cal"), x)
    add(paste0(x, "-p50"), paste0(x, "-p")); add(paste0(x, "-zp50"), paste0(x, "-zp"))
  }
  p <- p[!duplicated(vapply(p, paste, "", collapse = "\r"))]
  p
}
kub22_arm_order <- function(a) a[order(match(sub("\\+.*$", "", a), c(KUB22$old_arms, kua22_arms$arm[!kua22_arms$arm %in% KUB22$old_arms])), a, method = "radix")]

kub22_tables_of <- function(W, n_boot, cache) {
  l <- new.env(parent = emptyenv())
  add <- function(name, x) l[[name]] <- c(l[[name]], list(x))
  for (s in KUB22$sets) for (e in sort(unique(W$engine), method = "radix")) {
    arms <- kub22_arm_order(unique(W$arm[W$set == s & W$engine == e]))
    if (!length(arms)) next
    for (a in arms) {
      h <- data.frame(set = s, engine = e, arm = a, stringsAsFactors = FALSE)
      x <- kub22_common(W, s, e, kub22_refs(W, s, e, a))[[a]]
      key <- kub22_key(s, e, a)
      add("ua_ls", cbind(h, kub22_med(x$base, x$ls, key, n_boot)))
      add("ua_w1", cbind(h, kub22_med(x$base, x$d_score, paste0(key, "|w1"), n_boot)))
      add("ua_start_share", cbind(h, kub22_med(x$base, x$start_share, paste0(key, "|start"), n_boot)))
      if (e == "det") for (hz in sort(unique(x$horizon))) {
        y <- kub22_arm(W, s, e, a); y <- y[y$horizon == hz, ]
        add("ua_lost", cbind(h, horizon = hz, kub22_med(y$base, y$lost, paste0(key, "|lost|", hz), n_boot)))
      }
      # the signal of the arm, all days and by day
      o <- kub22_rho(kub22_own_units(list(a = x), "a"), paste0(paste("UA|2A2", s, e, a, sep = "|"), "|sel"), n_boot)
      add("ua_sel", cbind(data.frame(set = s, engine = e, arm = a, ref = "-", kind = "signal from the own start", stringsAsFactors = FALSE), o))
      for (hz in KUB22$days) { y <- x[x$horizon == hz, ]
        add("ua_sel_by_day", data.frame(set = s, engine = e, arm = a, ref = "-", horizon = hz, n_units = nrow(y), own = fm_spearman(y$d_true, y$d_own), all = fm_spearman(y$d_true, y$d_all), stringsAsFactors = FALSE)) }
      if (!(a %in% KUB22$refs) && sub("\\+.*$", "", a) != "K0") {
        z <- kub22_common(W, s, e, kub22_refs(W, s, e, a, "K0"))
        d <- z[[a]]; d$d <- z[[a]]$ls - z[["K0"]]$ls
        bin <- if (nrow(d)) kus_bin_of(d$horizon, kus_interval_of(d$design_id)) else character(0)
        for (g in sort(unique(d$design_id), method = "radix")) add("ua_beside_design", cbind(h, ref = "K0", design_id = g, kub22_med(d$base[d$design_id == g], d$d[d$design_id == g], paste0(key, "|", g), n_boot)))
        for (g in intersect(KUS_BINS, bin)) add("ua_beside_bins", cbind(h, bin = g, kub22_med(d$base[bin == g], d$d[bin == g], paste0(key, "|", g), n_boot)))
      }
    }
    for (p in kub22_pairs(arms)) {
      a <- p[1L]; b <- p[2L]
      k <- kub22_key(s, e, a, b)
      h <- data.frame(set = s, engine = e, arm = a, ref = b, stringsAsFactors = FALSE)
      add("ua_diff", kub22_compare(W, s, e, a, b, n_boot, cache))
      for (hz in KUB22$days) add("ua_diff_by_day", cbind(kub22_compare(W, s, e, a, b, n_boot, cache, keep = function(y) y$horizon == hz, tag = paste0("|day", hz)), horizon = hz))
      w <- kub22_compare(W, s, e, a, b, n_boot, cache, tag = "|w1", col = "d_score")
      add("ua_w1_diff", w[, c("set", "engine", "arm", "ref", "n_units", "n_base", "D", "lo", "hi")])
      pm <- kub22_major_pair(W, s, e, a, b)
      add("ua_per_major", cbind(h, n_units = pm$n_units, n_base = pm$n_base, arm_median = pm$a, ref_median = pm$b, ratio = pm$a / pm$b, n_data_sets_without_major = pm$n_no_major))
      x <- kub22_common(W, s, e, kub22_refs(W, s, e, a, b))
      for (r in sort(unique(x[[a]]$rate_id), method = "radix")) {
        add("ua_by_rate", cbind(kub22_compare(W, s, e, a, b, n_boot, cache, keep = function(y) y$rate_id == r, tag = paste0("|rate:", r)), rate_id = r, reading = "log score"))
      }
      if (b != "T") {
        f <- kub22_fig2d(W, s, e, a, b, n_boot)
        add("ua_fig2d", f$row); if (!is.null(f$by_day)) add("ua_fig2d_by_day", f$by_day)
        o <- kub22_own_diff(W, s, e, a, b, n_boot)
        add("ua_sel", cbind(o[, c("set", "engine", "arm", "ref")], kind = "difference from the own start", o[, c("n_units", "n_base", "estimate", "lo", "hi", "status")]))
        add("ua_sel", data.frame(f$row[, c("set", "engine", "arm", "ref")], kind = "difference from all starting cells", n_units = f$row$n_units, n_base = f$row$n_base,
                                 estimate = f$row$estimate, lo = f$row$ci_low, hi = f$row$ci_high, status = f$row$status, stringsAsFactors = FALSE))
        for (hz in KUB22$days) { y <- lapply(x, function(z) z[z$horizon == hz, ])
          add("ua_sel_by_day", data.frame(set = s, engine = e, arm = a, ref = b, horizon = hz, n_units = nrow(y[[a]]),
                                          own = fm_spearman(y[[a]]$d_true, y[[a]]$d_own) - fm_spearman(y[[b]]$d_true, y[[b]]$d_own),
                                          all = fm_spearman(y[[a]]$d_true, y[[a]]$d_all) - fm_spearman(y[[b]]$d_true, y[[b]]$d_all), stringsAsFactors = FALSE)) }
        for (r in sort(unique(x[[a]]$rate_id), method = "radix"))
          add("ua_sel_rate", cbind(kub22_own_diff(W, s, e, a, b, n_boot, keep = function(y) y$rate_id == r, tag = paste0("|rate:", r, "|sel")), rate_id = r))
      }
    }
    # the three forms against each other, from the stored forecasts, beside
    if (e == "abm5") for (p in list(c("F1a-m", "F1b-m"), c("F1a-m", "F1c-m"), c("F1b-m", "F1c-m"))) {
      if (!all(p %in% arms)) next
      a <- p[1L]; b <- p[2L]
      v <- kub22_compare(W, s, e, a, b, n_boot, cache, tag = "|forms:ls")
      w <- kub22_compare(W, s, e, a, b, n_boot, cache, tag = "|forms:w1", col = "d_score")
      o <- kub22_own_diff(W, s, e, a, b, n_boot, tag = "|forms:sel")
      f <- kub22_fig2d(W, s, e, a, b, n_boot)$row
      add("ua_forms", data.frame(set = s, engine = e, arm = a, ref = b, reading = c("log score", "W1", "signal from the own start", "signal from all starting cells"),
                                 value = c(v$D, w$D, o$estimate, f$estimate), lo = c(v$lo, w$lo, o$lo, f$ci_low), hi = c(v$hi, w$hi, o$hi, f$ci_high), stringsAsFactors = FALSE))
    }
  }
  stats::setNames(lapply(sort(ls(l), method = "radix"), function(n) kub22_bind(l[[n]])), sort(ls(l), method = "radix"))
}
# F-a by branch, set, arm and distance: the ratio against the base of the branch, and the errors themselves; added nodes apart.
kub22_fa_table <- function(fa, n_boot) {
  if (!nrow(fa)) return(data.frame(empty = character(0)))
  out <- list()
  keys <- unique(fa[, c("set", "branch", "arm", "nodes", "distance")])
  for (i in seq_len(nrow(keys))) {
    k <- keys[i, ]
    base <- names(KUA22$branch_of)[KUA22$branch_of == k$branch]
    r <- kub22_fa_ratio(fa, k$set, k$arm, base, k$distance, k$nodes)
    med <- kub22_med(fa$base[fa$set == k$set & fa$arm == k$arm & fa$nodes == k$nodes & fa$distance == k$distance],
                     fa$rmse[fa$set == k$set & fa$arm == k$arm & fa$nodes == k$nodes & fa$distance == k$distance], paste0(paste("UA|2A2", k$set, "-", k$arm, sep = "|"), "|fa:", k$distance, "|", k$nodes), n_boot)
    q <- kub22_med(r$base, r$r, paste0(paste("UA|2A2", k$set, "-", paste0(k$arm, "-", base), sep = "|"), "|fa:", k$distance, "|", k$nodes), n_boot)
    out[[i]] <- data.frame(k, ref = base, n_data_sets = med$n_units, n_base = med$n_base, rmse = med$value, rmse_lo = med$lo, rmse_hi = med$hi, n_data_sets_ratio = r$n_data_sets,
                           n_data_sets_left = r$n_left, n_base_ratio = r$n_base, ratio = r$ratio, ratio_lo = q$lo, ratio_hi = q$hi, stringsAsFactors = FALSE)
  }
  kub22_bind(out)
}
# 50 against 20 draws (spec 3.2) for X and X-z of both branches, with the share of draws at 0 or less.
kub22_draws_table <- function(W, recs, n_boot, cache) {
  out <- list()
  for (base in KUB22$bases) for (suf in c("-p", "-zp")) {
    a <- paste0(base, suf, "50"); b <- paste0(base, suf)
    for (s in KUB22$sets) {
      if (!nrow(kub22_arm(W, s, "det", a))) next
      r <- kub22_compare(W, s, "det", a, b, n_boot, cache, tag = "|draws:50")
      x <- kub22_common(W, s, "det", kub22_refs(W, s, "det", a, b))
      d <- if (nrow(x[[a]])) as.numeric(tapply(x[[a]]$ls - x[[b]]$ls, factor(x[[a]]$dataset_id), mean)) else numeric(0)
      out[[length(out) + 1L]] <- data.frame(set = s, arm = a, ref = b, reading = "50 against 20 draws", n_data_sets = length(d), n_base = r$n_base, value = r$D, lo = r$lo, hi = r$hi,
                                            abs_median = if (length(d)) stats::median(abs(d)) else NA_real_, abs_p90 = if (length(d)) unname(stats::quantile(abs(d), 0.9)) else NA_real_, stringsAsFactors = FALSE)
    }
  }
  st <- kub22_bind(lapply(recs, function(r) cbind(dataset_id = r$dataset_id, set = r$pilot_set, base = as.character(r$base_seed), r$state, stringsAsFactors = FALSE)))
  st <- st[is.finite(st$share_le0), ]
  if (nrow(st)) for (g in split(st, list(st$set, st$arm, st$engine), drop = TRUE)) {
    m <- kub22_med(g$base, g$share_le0, paste0(paste("UA|2A2", g$set[1L], g$engine[1L], g$arm[1L], sep = "|"), "|draws:le0"), n_boot)
    out[[length(out) + 1L]] <- data.frame(set = g$set[1L], arm = g$arm[1L], ref = "-", reading = "share of draw values at 0 or less", n_data_sets = m$n_units, n_base = m$n_base, value = m$value,
                                          lo = m$lo, hi = m$hi, abs_median = NA_real_, abs_p90 = NA_real_, stringsAsFactors = FALSE)
  }
  kub22_bind(out)
}
# The signal reading 5.2 of C1 and C2 against N and K0 (units: finite score of C1, C2, K0, N, T), and D and I for X, C1, C2. Readings of spec 5 and 8; no decision of stage 2B is coded.
kub22_readings <- function(W, C, n_boot) {
  sel <- list(); di <- list(); g52 <- list()
  for (s in KUB22$sets) for (e in c("abm5", "det")) {
    have <- unique(W$arm[W$set == s & W$engine == e])
    cc <- intersect(unique(C), have)
    if (!length(cc) || !all(c("K0", "N") %in% have)) next
    ids <- c(cc, intersect(KUB22$refs, have))
    x <- kub22_common(W, s, e, ids)
    for (a in c(cc, "K0")) for (b in c("N", "K0")) {
      if (a == b) next
      o <- kub22_rho(kub22_own_units(x, a, b), paste0(paste("UA|2A2", s, e, paste0(a, "-", b), sep = "|"), "|sel52"), n_boot)
      if (kub22_lost_distance(W, s, e, c(a, b))) o <- kub22_unread(o)
      sel[[length(sel) + 1L]] <- cbind(data.frame(set = s, engine = e, arm = a, ref = b, kind = "difference on the units of 5.2", stringsAsFactors = FALSE), o)
    }
    for (a in cc) di[[length(di) + 1L]] <- kub22_d_i(W, s, e, a, ids, n_boot, "C")
    # M5: X on the units with a finite score of both X, K0, N, T (part 8); an X that is a C has the row on its units of 5.2 as well
    xs <- intersect(KUB22$bases, have)
    for (a in xs) di[[length(di) + 1L]] <- kub22_d_i(W, s, e, a, c(xs, intersect(KUB22$refs, have)), n_boot, "X")
    if (s %in% KUB22$main_sets) g52[[length(g52) + 1L]] <- kub22_rule52(W, s, e, cc, n_boot)
  }
  g <- kub22_bind(g52)
  if ("state" %in% names(g)) g$note <- KUB22$note52
  list(sel = kub22_bind(sel), di = kub22_bind(di), guard52 = g)
}

# ---- the reading of spec 5.2 -----------------------------------------------------------------------------------------------------------------------

# The state of one configuration on one main set. part1, part2: the rows of kub22_rho for S(C) - S(N) and S(C) - S(K0). "cannot be read": the guardrail does not hold and is not called broken.
kub22_state52 <- function(part1, part2) {
  read <- part1$status == "ok" && part2$status == "ok"
  p1 <- if (part1$status != "ok") "cannot be read" else if (part1$lo > 0) "met" else "not met"
  p2 <- if (part2$status != "ok") "cannot be read" else if (part2$hi < 0 && part2$estimate < KUB22$fig_bound) "broken" else "not broken"
  state <- if (!read) "cannot be read" else if (p1 == "met" && p2 == "not broken") "holds" else "broken"
  ends <- c(part1$lo, part1$hi, part2$lo, part2$hi)
  data.frame(part1 = p1, part2 = p2, state = state, hangs = if (any(abs(ends[is.finite(ends)]) <= KUB22$hangs)) "hangs on the resampling" else "-", stringsAsFactors = FALSE)
}
# Every configuration of `C` against N and K0 on the units of all of `C`, K0, N, T (valid truth and finite score).
kub22_rule52 <- function(W, set, engine, C, n_boot) {
  have <- unique(W$arm[W$set == set & W$engine == engine])
  C <- intersect(unique(C), have)
  if (!length(C) || !all(c("K0", "N") %in% have)) return(NULL)
  x <- kub22_common(W, set, engine, c(C, intersect(KUB22$refs, have)))
  do.call(rbind, lapply(C, function(a) {
    part <- function(b) {
      r <- kub22_rho(kub22_own_units(x, a, b), paste0(kub22_new_key(set, engine, a, b), "|sel"), n_boot)
      if (kub22_lost_distance(W, set, engine, c(a, b))) kub22_unread(r) else r
    }
    p1 <- part("N"); p2 <- part("K0")
    cbind(data.frame(set = set, engine = engine, C = a, n_units = p1$n_units, n_base = p1$n_base, minus_N = p1$estimate, minus_N_lo = p1$lo, minus_N_hi = p1$hi,
                     minus_K0 = p2$estimate, minus_K0_lo = p2$lo, minus_K0_hi = p2$hi, stringsAsFactors = FALSE), kub22_state52(p1, p2))
  }))
}

# ---- the decisions -----------------------------------------------------------------------------------------------------------------------------------

# Rungs Z and P of both branches from the frame (main scoring). `ctx`: W, fa, n_boot, cache, step_guardrails, z_read_b1.
kub22_main_steps <- function(ctx) {
  W <- ctx$W; n <- ctx$n_boot
  words <- function(a, b, e) vapply(KUB22$main_sets, function(s) kub22_compare(W, s, e, a, b, n, ctx$cache)$word, "")
  rows <- list(); guards <- list(); v3 <- list(); trig <- list(); cfg <- list()
  for (base in KUB22$bases) {
    branch <- unname(KUA22$branch_of[base])
    z <- paste0(base, "-z")
    w <- words(z, base, "abm5")
    g <- list(own = kub22_guardrails(ctx, z, base, "abm5", "own", "Z", base), r3 = kub22_guardrails(ctx, z, base, "abm5", "r3", "Z", base))
    guards <- c(guards, g)
    st <- lapply(g, kub22_guard_state)
    used <- st[[ctx$step_guardrails]]$state
    R <- kub22_rung_z(base, w, used, branch != 1L || ctx$z_read_b1)
    rows <- c(rows, list(data.frame(branch = branch, rung = "Z", new = z, ref = base, engine = "abm5", word_pool3 = w[[1L]], word_stageC_old = w[[2L]], step_up_words = if (kub22_step_up(w)) "yes" else "no",
                                    guard_own = paste(st$own$state, st$own$text), guard_r3 = paste(st$r3$state, st$r3$text), decides = ctx$step_guardrails, decision = R$why, current_after = R$X_star, stringsAsFactors = FALSE)))
    ab <- do.call(rbind, lapply(KUB22$main_sets, function(s) kub22_compare(W, s, "abm5", z, base, n, ctx$cache)))
    dt <- do.call(rbind, lapply(KUB22$main_sets, function(s) kub22_compare(W, s, "det", z, base, n, ctx$cache)))
    V <- kub22_v3(ab, dt)
    v3[[length(v3) + 1L]] <- data.frame(branch = branch, set = ab$set, abm_D = ab$D, abm_lo = ab$lo, abm_hi = ab$hi, det_D = dt$D, result = V$rows, verdict = V$verdict, stringsAsFactors = FALSE)
    X <- R$X_star; P <- kub22_draws_arm(base, X)
    x50 <- kub22_bind(lapply(KUB22$main_sets, function(s) if (nrow(kub22_arm(W, s, "det", paste0(P, "50")))) kub22_compare(W, s, "det", paste0(P, "50"), P, n, ctx$cache, tag = "|draws:50")[, c("D", "n_base")] else
      data.frame(D = NA_real_, n_base = 0L)))
    line <- kub22_line50(x50$D, x50$n_base)
    wp <- words(P, X, "det")
    tr <- kub22_trigger(line, V$verdict, wp)
    gp <- list(own = kub22_guardrails(ctx, P, X, "det", "own", "P", base), r3 = kub22_guardrails(ctx, P, X, "det", "r3", "P", base))
    if (R$moved) gp$own <- rbind(gp$own, kub22_guardrails(ctx, P, base, "det", "own", "P", base))
    guards <- c(guards, gp)
    sp <- lapply(gp, kub22_guard_state)
    rows <- c(rows, list(data.frame(branch = branch, rung = "P", new = P, ref = X, engine = "det", word_pool3 = wp[[1L]], word_stageC_old = wp[[2L]], step_up_words = "-",
                                    guard_own = paste("beside:", sp$own$state, sp$own$text), guard_r3 = paste("beside:", sp$r3$state, sp$r3$text), decides = "-",
                                    decision = paste("trigger:", tr), current_after = X, stringsAsFactors = FALSE)))
    trig[[length(trig) + 1L]] <- data.frame(branch = branch, base = base, X_star = X, draws_arm = P, line50 = line, v3 = V$verdict, word_pool3 = wp[[1L]], word_stageC_old = wp[[2L]], trigger = tr, stringsAsFactors = FALSE)
    cfg[[length(cfg) + 1L]] <- data.frame(branch = branch, base = base, C = X, state = if (tr == "yes") "rung P waits for the 20-run part and Tao" else if (startsWith(tr, "not read")) paste("rung P", tr) else "final: draws stay out", stringsAsFactors = FALSE)
  }
  list(ua_steps = kub22_bind(rows), ua_guardrails = kub22_bind(guards), ua_v3 = kub22_bind(v3), ua_trigger = kub22_bind(trig), ua_config = kub22_bind(cfg))
}
# Step 2A.12t: the trigger of a branch whose line failed, read once on the 50 draws.
kub22_draws50_steps <- function(ctx, prev) {
  W <- ctx$W; n <- ctx$n_boot
  rows <- list(); trig <- prev; cfg <- list()
  for (i in seq_len(nrow(prev))) {
    y <- prev[i, ]
    if (y$line50 == "fails") {
      P <- paste0(y$draws_arm, "50"); X <- y$X_star
      w <- vapply(KUB22$main_sets, function(s) kub22_compare(W, s, "det", P, X, n, ctx$cache)$word, "")
      tr <- if (y$v3 %in% c("failed", "not read")) "not read: V3 (Tao decides)" else if (kub22_trigger_words(w)) "yes" else "no"
      trig$word_pool3[i] <- w[[1L]]; trig$word_stageC_old[i] <- w[[2L]]; trig$trigger[i] <- tr
      rows[[length(rows) + 1L]] <- data.frame(branch = y$branch, rung = "P", new = P, ref = X, engine = "det", word_pool3 = w[[1L]], word_stageC_old = w[[2L]], decision = paste("trigger on 50 draws:", tr), stringsAsFactors = FALSE)
    }
    tr <- trig$trigger[i]
    cfg[[i]] <- data.frame(branch = y$branch, base = y$base, C = y$X_star, state = if (tr == "yes") "rung P waits for the 20-run part and Tao" else if (startsWith(tr, "not read")) paste("rung P", tr) else "final: draws stay out", stringsAsFactors = FALSE)
  }
  list(ua_steps = kub22_bind(rows), ua_trigger = trig, ua_config = kub22_bind(cfg))
}
# Step 2A.14: rung P decided on 20 (or 50) runs: draws, one run each, against point values; guardrails against X* and, after a moved Z, against X too.
kub22_runs20_steps <- function(ctx, prev) {
  W <- ctx$W; n <- ctx$n_boot
  rows <- list(); guards <- list(); cfg <- list()
  for (i in seq_len(nrow(prev))) {
    y <- prev[i, ]
    base <- y$base; X <- y$X_star
    if (y$trigger != "yes") { cfg[[i]] <- data.frame(branch = y$branch, base = base, C = X, state = paste("no 20-run part:", y$trigger), stringsAsFactors = FALSE); next }
    e <- if (y$line50 == "fails") "abm50" else "abm20"
    P <- if (e == "abm50") paste0(y$draws_arm, "50") else y$draws_arm
    w <- vapply(KUB22$main_sets, function(s) kub22_compare(W, s, e, P, X, n, ctx$cache)$word, "")
    g <- list(own = kub22_guardrails(ctx, P, X, e, "own", "P", base), r3 = kub22_guardrails(ctx, P, X, e, "r3", "P", base))
    if (X != base) g$own <- rbind(g$own, kub22_guardrails(ctx, P, base, e, "own", "P", base))
    guards <- c(guards, g)
    st <- lapply(g, kub22_guard_state)
    used <- st[[ctx$step_guardrails]]$state
    moved <- kub22_step_up(w) && used == "holds"
    decision <- if (moved) "moves up" else if (!kub22_step_up(w)) "stays: the step-up words do not hold" else if (used == "broken") "stays: a guardrail is broken" else "stays: a guardrail cannot be read"
    C <- if (moved) P else X
    rows[[length(rows) + 1L]] <- data.frame(branch = y$branch, rung = "P", new = P, ref = X, engine = e, word_pool3 = w[[1L]], word_stageC_old = w[[2L]], step_up_words = if (kub22_step_up(w)) "yes" else "no",
                                            guard_own = paste(st$own$state, st$own$text), guard_r3 = paste(st$r3$state, st$r3$text), decides = ctx$step_guardrails, decision = decision, current_after = C, stringsAsFactors = FALSE)
    cfg[[i]] <- data.frame(branch = y$branch, base = base, C = C, state = "final", stringsAsFactors = FALSE)
  }
  list(ua_steps = kub22_bind(rows), ua_guardrails = kub22_bind(guards), ua_config = kub22_bind(cfg))
}

# Step 2A.13b: F-d at the default rate and the map accuracy of the free settings. `C`: the configurations of the two branches.
kub22_default_scoring <- function(W, recs, C, n_boot, cache) {
  words <- list(); fd <- list()
  for (i in seq_len(nrow(C))) {
    arm <- C$C[i]
    e <- if (is.na(kua22_arm(arm)$draws)) "abm5" else "det"
    for (fit in c("default", "balance_free")) {
      a <- kub22_arm_name(arm, fit); b <- "K0+default"
      rows <- do.call(rbind, lapply(KUB22$sets, function(s) kub22_compare(W, s, e, a, b, n_boot, cache)))
      words[[length(words) + 1L]] <- cbind(branch = C$branch[i], rows)
      if (fit == "default") {
        m <- rows[rows$set %in% KUB22$main_sets, ]
        state <- kub22_fd_default(m); other <- NA_character_
        # a configuration with draws is read on the propagator; a true-landscape forecast at the default rate is stored on abm5 only: the second reading takes the margin from there
        if (e == "det" && all(!is.finite(m$gamma))) {
          m5 <- do.call(rbind, lapply(KUB22$main_sets, function(s) {
            x <- kub22_common(W, s, "abm5", c("K0+default", "N+default", "T+default"))
            r <- m[m$set == s, ]
            if (is.null(x[["T+default"]]) || !nrow(x[["T+default"]])) return(r)
            g <- kub22_med(x[["T+default"]]$base, x[["T+default"]]$ls - x[["K0+default"]]$ls, paste("UA|2A2", s, "abm5", "T+default-K0+default", sep = "|"), n_boot)
            r$gamma <- g$value; r$g_lo <- g$lo; r$g_hi <- g$hi
            r$word <- ka4s_word(r$n_base, r$D, r$lo, r$hi, r$gamma, r$g_lo, min_base = KUS$min_bases)$word
            r
          }))
          other <- kub22_fd_default(m5)
        }
        # F1: the state is the reading without a margin; the reading with the margin of abm5 stands beside
        fd[[length(fd) + 1L]] <- data.frame(branch = C$branch[i], C = arm, engine = e, state = state, no_margin_reading = state, abm5_margin_reading = other, stringsAsFactors = FALSE)
      }
    }
  }
  acc <- kub22_bind(lapply(recs, function(r) if (is.null(r$map_acc)) NULL else cbind(dataset_id = r$dataset_id, set = r$pilot_set, base = as.character(r$base_seed), r$map_acc, stringsAsFactors = FALSE)))
  map <- list()
  if (nrow(acc)) for (g in split(acc, list(acc$set, acc$quantity), drop = TRUE)) {
    d <- g[g$fit == "default", ]
    for (fit in unique(g$fit)) {
      y <- g[g$fit == fit, ]
      m <- kub22_med(y$base, y$value, paste("UA|2A2|map", g$set[1L], g$quantity[1L], fit, sep = "|"), n_boot)
      map[[length(map) + 1L]] <- data.frame(set = g$set[1L], quantity = g$quantity[1L], fit = fit, kind = "value", n_data_sets = m$n_units, n_base = m$n_base, value = m$value, lo = m$lo, hi = m$hi, stringsAsFactors = FALSE)
      if (fit == "default") next
      z <- d[match(y$dataset_id, d$dataset_id), ]
      m <- kub22_med(y$base, y$value - z$value, paste("UA|2A2|map", g$set[1L], g$quantity[1L], paste0(fit, "-default"), sep = "|"), n_boot)
      map[[length(map) + 1L]] <- data.frame(set = g$set[1L], quantity = g$quantity[1L], fit = fit, kind = "minus default", n_data_sets = m$n_units, n_base = m$n_base, value = m$value, lo = m$lo, hi = m$hi, stringsAsFactors = FALSE)
    }
  }
  list(ua_default = kub22_bind(words), ua_fd = kub22_bind(fd), ua_map_accuracy = kub22_bind(map))
}

# ---- the run -----------------------------------------------------------------------------------------------------------------------------------------

# The verdict of the sheet of branch 1: TRUE when rung Z of branch 1 is read.
kub22_z_verdict <- function(root) {
  dir <- file.path(root, "zsheet_b1")
  f <- file.path(dir, "ua_z_verdict.tsv"); mf <- file.path(dir, "ua_z_manifest.tsv")
  kua2_need(c(`check sheet of branch 1` = f, `manifest of the sheet` = mf))
  m <- kl2g_read_plain(mf)
  if (!identical(kn_run2_sha256(f), m$sha256[m$role == "output" & m$file == basename(f)])) kua2_defect("the verdict of the sheet differs from its manifest")
  v <- kl2g_read_plain(f)
  x <- v$rung_Z_b1[v$denominator == "s_floor"]
  if (length(x) != 1L || !(x %in% c("read", "not read"))) kua2_defect("the sheet of branch 1 gives no verdict on rung Z")
  list(read = x == "read", given = !identical(as.character(v$no_effect[v$denominator == "s_floor"]), "not given"), sha = kn_run2_sha256(f))
}

kub22_no_distance_lines <- function(x) {
  y <- if ("n_score_no_distance" %in% names(x)) x[x$n_score_no_distance > 0, , drop = FALSE] else x[0L, , drop = FALSE]
  if (!nrow(y)) return("none")
  sprintf("%s %s %s day %s: %d of %d%s", y$set, y$engine, y$arm, y$horizon, y$n_score_no_distance, y$n_valid, ifelse(y$above_5pct == "yes", " (above 5%: signal readings of this arm cannot be read)", ""))
}
# S7: the reading of the guardrails that decided the main scoring, from its ua_steps (checked against its manifest).
kub22_main_decides <- function(root) {
  dir <- file.path(root, "score_main")
  mf <- file.path(dir, "ua_manifest.tsv"); f <- file.path(dir, "ua_steps.tsv")
  kua2_need(c(`manifest of the main scoring` = mf, `steps of the main scoring` = f))
  m <- kl2g_read_plain(mf)
  if (!identical(kn_run2_sha256(f), m$sha256[m$role == "output" & m$file == "ua_steps.tsv"])) kua2_defect("ua_steps of the main scoring differs from its manifest")
  d <- unique(as.character(kl2g_read_plain(f)$decides))
  d <- d[d != "-"]
  if (length(d) != 1L) kua2_defect("the main scoring names no single reading of the guardrails")
  d
}
# S3: every remake of 10.6 (b) has a completed run record of this code. Returns file and sha256.
kub22_remakes <- function(ctx, units) {
  u <- units[units$again == "yes", , drop = FALSE]
  if (!nrow(u)) kua2_defect("refused: the units table marks no data set that is made again (10.6 b)")
  g <- expand.grid(i = seq_len(nrow(u)), arm = KUB22$bases, engine = c("abm5", "det"), stringsAsFactors = FALSE)
  g$file <- vapply(seq_len(nrow(g)), function(k) kua22_fc_file(ctx$root, g$arm[k], g$engine[k], u$rate_id[g$i[k]], u$dataset_id[g$i[k]], "true"), "")
  g$sha <- vapply(g$file, kub22_done_sha, "")
  if (anyNA(g$sha)) kua2_missing(sprintf("refused before any record is read: check 10.6 (b): %d of %d remakes have no completed run record (first: %s)", sum(is.na(g$sha)), nrow(g), g$file[is.na(g$sha)][1L]))
  for (k in seq_len(nrow(g))) {
    r <- readRDS(g$file[k])
    if (!identical(r$code_hash, ctx$fc_hash) || !identical(r$ua_arm, g$arm[k]) || !identical(r$ua_engine, g$engine[k]) || !identical(as.character(r$dataset_id), as.character(u$dataset_id[g$i[k]])))
      kua2_defect(paste("refused: check 10.6 (b): a remake is not of this code or not the one of its place:", basename(g$file[k])))
  }
  data.frame(file = g$file, sha256 = g$sha, stringsAsFactors = FALSE)
}
# S2: the bundles of all three fits at the default rate, one row per data set of the units table and fit; absent ones must be declared (arm "bundle+<fit>", engine "-").
kub22_bundles_planned <- function(ctx, units) {
  g <- expand.grid(i = seq_len(nrow(units)), fit = names(KUA22$fit_args), stringsAsFactors = FALSE)
  data.frame(dataset_id = units$dataset_id[g$i], arm = paste0("bundle+", g$fit), engine = "-",
             file = vapply(seq_len(nrow(g)), function(k) kua22_bundle_file(ctx$in_root, ctx$root, g$fit[k], units$rate_id[g$i[k]], units$dataset_id[g$i[k]]), ""), stringsAsFactors = FALSE)
}

kub22_score <- function(study, root, tag, set, step_guardrails, outcomes = NULL, tao = NULL, cells_file = NULL, n_boot = KUS$n_boot) {
  if (is.null(step_guardrails) || length(step_guardrails) != 1L || !(step_guardrails %in% KUB22$step_guardrails))
    kua2_defect("refused: --step-guardrails own|r3 is required (T2 is Tao's; there is no default)")
  if (is.null(set) || !(set %in% KUB22$modes)) kua2_defect("refused: --set main|draws50|runs20|default is required")
  given <- list(`--outcomes` = outcomes, `--tao-decision` = tao, `--cells` = if (is.null(cells_file)) NULL else kl2g_abs(cells_file, study))
  given <- given[!vapply(given, is.null, NA)]
  for (n in names(given)) if (!(file.exists(given[[n]]) && !dir.exists(given[[n]]) && any(nzchar(trimws(readLines(given[[n]], warn = FALSE))))))
    kua2_defect(sprintf("refused: the file of %s is absent or holds no text: %s", n, given[[n]]))
  root <- kub22_root(study, root)
  if (!grepl("^u[0-9]+$", tag)) kua2_defect("--tag must be u followed by digits")
  out <- file.path(root, paste0("score_", set)); tmp <- paste0(out, ".partial")
  if (file.exists(out) || file.exists(tmp)) kua2_defect("refused: a set of arms is scored once; the score folder (or an unfinished .partial) exists in this label")
  man <- kub22_manifest(root, set)
  v1 <- kub22_v1(study)
  gates <- kub22_score_gates(study, v1$det_lib, set)
  units <- kub22_table(root, kub22_units_table(set))
  if (!nrow(units)) kua2_defect("the units table is empty")
  ctx <- list(study = study, root = root, in_root = kub22_in(study), mode = set, unit_hash = kub22_code_hash(study, "units"), manifest_sha = kn_run2_sha256(kub22_manifest_file(root, set)), fc_hash = kub22_fc_hash(study))
  if (set != "main") {
    d <- kub22_main_decides(root)
    if (!identical(d, step_guardrails)) kua2_defect(sprintf("refused: --step-guardrails %s differs from the reading that decided the main scoring (%s)", step_guardrails, d))
  }
  prev <- NULL
  if (set != "main") {
    f <- kub22_man_value(man, "score")
    if (!identical(kn_run2_sha256(f), kub22_man_value(man, "score", "sha256"))) kua2_defect("the table of the earlier scoring changed after the tables of this mode were made")
    prev <- kl2g_read_plain(f)
  }
  ufiles <- vapply(seq_len(nrow(units)), function(i) kub22_units_file(root, tag, units$rate_id[i], units$dataset_id[i], set), "")
  gone <- ufiles[!(file.exists(ufiles) & file.exists(paste0(ufiles, ".run.tsv")))]
  if (length(gone)) kua2_missing(sprintf("refused before any record is read: %d of %d unit records are absent (first: %s)", length(gone), length(ufiles), gone[1L]))
  planned <- kub22_planned(ctx, units)
  there <- file.exists(planned$file) & file.exists(paste0(planned$file, ".run.tsv"))
  declared <- rep(FALSE, nrow(planned))
  if (!is.null(outcomes)) {
    o <- kl2g_read_plain(outcomes)
    if (!all(c("dataset_id", "arm", "engine", "outcome") %in% names(o))) kua2_defect("the outcomes file needs dataset_id, arm, engine, outcome")
    declared <- paste(planned$dataset_id, kub22_arm_name(planned$arm, planned$fit), planned$engine) %in% paste(o$dataset_id, o$arm, o$engine)
    if (any(declared & there)) kua2_defect("the outcomes file names a record that is there")
  }
  if (any(!there & !declared)) {
    x <- planned[!there & !declared, ]
    cat("## planned records that are absent and not declared, by set, arm, engine\n")
    z <- as.data.frame(table(x$set, x$arm, x$engine), stringsAsFactors = FALSE); names(z) <- c("set", "arm", "engine", "n")
    print(z[z$n > 0, ], row.names = FALSE)
    kua2_missing(sprintf("refused before any record is read: %d planned records are absent", nrow(x)))
  }
  if (set == "default") {
    b <- kub22_bundles_planned(ctx, units)
    b$there <- file.exists(b$file) & file.exists(paste0(b$file, ".run.tsv"))
    b$declared <- if (is.null(outcomes)) rep(FALSE, nrow(b)) else paste(b$dataset_id, b$arm, b$engine) %in% paste(o$dataset_id, o$arm, o$engine)
    if (any(b$declared & b$there)) kua2_defect("the outcomes file names a bundle that is there")
    x <- b[!b$there & !b$declared, ]
    if (nrow(x)) {
      cat("## planned bundles that are absent and not declared, by fit\n"); print(table(x$arm))
      kua2_missing(sprintf("refused before any record is read: %d planned bundles of the default rate are absent (declare them as arm bundle+<fit>, engine -)", nrow(x)))
    }
  }
  remakes <- if (set == "main") kub22_remakes(ctx, units) else NULL                      # S3
  recs <- lapply(seq_along(ufiles), function(i) kua2_read_done(ufiles[i])$rec)
  kub22_tie(recs, units, planned, ctx)
  det <- unique(unlist(lapply(recs, function(r) r$det_lib), use.names = FALSE))
  if (length(det) && !identical(as.character(det), v1$det_lib)) kua2_defect("the DET records were not made with the one DET library that V1 judged")

  state <- kub22_bind(lapply(recs, function(r) cbind(dataset_id = r$dataset_id, set = r$pilot_set, r$state, stringsAsFactors = FALSE)))
  state$failed <- !(state$completed %in% TRUE & state$run_status %in% c("ok", "partial"))
  fails <- kub22_bind(lapply(split(state, list(state$arm, state$engine), drop = TRUE), function(x)
    data.frame(arm = x$arm[1L], engine = x$engine[1L], n_planned = nrow(x), n_failed = sum(x$failed), n_not_positive = sum(x$failed & x$message %in% KUA2$not_positive),
               above_5pct = if (100 * sum(x$failed) > KUB22$max_fail_percent * nrow(x)) "yes" else "no", stringsAsFactors = FALSE)))
  if (any(fails$above_5pct == "yes")) {
    cat("## failures above 5% (arm, engine, planned, failed)\n"); print(fails[fails$above_5pct == "yes", 1:4], row.names = FALSE)
    if (is.null(tao)) kua2_defect("refused: more than 5% failures of an arm; Tao's decision file is needed")
  }

  cells <- NULL
  if (any(vapply(recs, function(r) is.null(r$truth_valid) || anyNA(r$truth_valid), NA))) {
    cf <- kl2g_abs(if (is.null(cells_file)) KL2G$truth_cells else cells_file, study)
    if (!identical(kn_run2_sha256(cf), KL2G$truth_cells_sha256)) kua2_defect("the cells file is not the one of the earlier scorers (sha256)")
    cells <- kl2g_read_plain(cf)
  }
  W <- kub22_frame(recs, cells)
  cache <- ka4s_new_cache()
  fa <- kub22_bind(lapply(recs, function(r) if (is.null(r$fa)) NULL else cbind(dataset_id = r$dataset_id, set = r$pilot_set, base = as.character(r$base_seed), r$fa, stringsAsFactors = FALSE)))
  files <- list()
  zv <- NULL
  if (set == "main") {
    zv <- kub22_z_verdict(root)
    old_recs <- lapply(units$dataset_id, function(d) {
      reuse <- kl2g_read_plain(file.path(root, "tables", "ua_s2a2_reuse.tsv"))
      k <- reuse[reuse$dataset_id == d & reuse$role == "unit_2a1", ]
      x <- kua2_read_done(file.path(study, k$file))
      if (!identical(x$sha, k$sha256)) kua2_defect("a unit record of 2A-1 differs from the one of the table step")
      x$rec
    })
    old <- kub22_stored_frame(old_recs)
    W <- kub22_add_stored(W, old)
    repro <- kub22_repro(W, kub22_stage1_table(study, "ua_diff"), kub22_stage1_table(study, "ua_fig2d"), n_boot, cache)
    S <- kub22_main_steps(list(W = W, fa = fa, n_boot = n_boot, cache = cache, step_guardrails = step_guardrails, z_read_b1 = zv$read))
    C <- S$ua_config$C
    files <- c(kub22_tables_of(W, n_boot, cache), S, list(ua_repro = repro, ua_fa = kub22_fa_table(fa, n_boot), ua_draws = kub22_draws_table(W, recs, n_boot, cache)))
    R <- kub22_readings(W, C, n_boot)
    files$ua_sel <- kub22_bind(list(files$ua_sel, R$sel))
    files$ua_d_i <- R$di
    files$ua_guard52 <- R$guard52
  }
  if (set == "draws50") {
    S <- kub22_draws50_steps(list(W = W, n_boot = n_boot, cache = cache, step_guardrails = step_guardrails), prev)
    files <- c(kub22_tables_of(W, n_boot, cache), S)
  }
  if (set == "runs20") {
    S <- kub22_runs20_steps(list(W = W, fa = fa, n_boot = n_boot, cache = cache, step_guardrails = step_guardrails), prev)
    R <- kub22_readings(W, S$ua_config$C, n_boot)
    files <- c(kub22_tables_of(W, n_boot, cache), S, list(ua_sel_52 = R$sel, ua_d_i = R$di, ua_guard52 = R$guard52))
  }
  if (set == "default") {
    S <- kub22_default_scoring(W, recs, prev, n_boot, cache)
    files <- c(kub22_tables_of(W, n_boot, cache), S)
  }
  files$ua_counts <- kub22_counts(state)
  files$ua_failures <- fails
  files$ua_close_pairs <- kub22_close(W)
  files$ua_no_distance <- kub22_no_distance(W)
  files$`kh/ua_kh` <- kub22_kh_table(recs, W, n_boot)
  short <- W[!is.na(W$n_live) & W$n_live < W$n_draw, c("dataset_id", "set", "arm", "engine", "horizon", "n_live", "n_draw")]
  files$ua_draws_without_population <- if (nrow(short)) short else data.frame(empty = character(0))

  dir.create(file.path(tmp, "kh"), recursive = TRUE, showWarnings = FALSE)
  for (n in names(files)) { f <- file.path(tmp, paste0(n, ".tsv")); kua2_assert_out(f, root); kn_run2_write_tsv(files[[n]], f) }
  steps <- files$ua_steps
  sheet <- c(sprintf("UA stage 2A-2: scoring of the set %s", set), sprintf("data sets %d; the guardrails that decide: %s", nrow(units), step_guardrails),
             if (!is.null(zv)) if (!zv$given) "rung Z of branch 1 is read (the sheet gives no answer)" else sprintf("rung Z of branch 1: %s (the check sheet on its own nodes)", if (zv$read) "read" else "not read"),
             "", "## steps", if (!is.null(steps) && nrow(steps) && "rung" %in% names(steps)) sprintf("branch %s rung %s: %s against %s: %s / %s; %s", steps$branch, steps$rung, steps$new, steps$ref, steps$word_pool3, steps$word_stageC_old, steps$decision) else "none",
             if (!is.null(files$ua_config)) c("", "## configurations", sprintf("branch %s: %s (%s)", files$ua_config$branch, files$ua_config$C, files$ua_config$state)),
             if (set == "default") c("", "## F-d at the default rate", sprintf("branch %s, %s: %s", files$ua_fd$branch, files$ua_fd$C, files$ua_fd$state)),
             if (!is.null(files$ua_guard52) && "state" %in% names(files$ua_guard52)) c("", paste("## selection signal rule of 5.2:", KUB22$note52),
               sprintf("%s %s %s: %s", files$ua_guard52$set, files$ua_guard52$engine, files$ua_guard52$C, files$ua_guard52$state)),
             "", "## valid units with a score but without a distance (set engine arm day: units of valid units)", kub22_no_distance_lines(files$ua_no_distance),
             "", "## forecasts from draws with a draw without a population on a day", as.character(nrow(short)),
             "", "## failures (planned, failed)", if (any(fails$n_failed > 0)) with(fails[fails$n_failed > 0, ], sprintf("%s %s: %d, %d", arm, engine, n_planned, n_failed)) else "none",
             "", "## files given", if (length(given)) sprintf("%s %s %s", names(given), unlist(given), vapply(unlist(given), kn_run2_sha256, "")) else "none",
             "", "## hashes", sprintf("code hash %s", kub22_code_hash(study, "score")), sprintf("unit code hash %s", ctx$unit_hash), sprintf("spec sha256 %s", KUA22$spec_sha256),
             sprintf("manifest of the tables %s", ctx$manifest_sha), sprintf("gate %s %s", names(gates), gates), sprintf("V1 of 2A-1 %s", v1$sha))
  writeLines(sheet, file.path(tmp, "ua_sheet.txt"))
  written <- c(paste0(names(files), ".tsv"), "ua_sheet.txt")
  kn_run2_write_tsv(data.frame(role = c(rep("output", length(written)), rep("unit_record", length(ufiles)), rep("remake", NROW(remakes)), "code_hash"),
                               file = c(written, substring(ufiles, nchar(root) + 2L), substring(as.character(remakes$file), nchar(root) + 2L), "-"),
                               sha256 = c(vapply(file.path(tmp, written), kn_run2_sha256, ""), vapply(ufiles, kn_run2_sha256, ""), as.character(remakes$sha256), kub22_code_hash(study, "score")), stringsAsFactors = FALSE),
                    file.path(tmp, "ua_manifest.tsv"))
  if (!file.rename(tmp, out)) kua2_defect("the partial score folder could not be renamed")
  cat(paste(sheet[seq_len(match("## files given", sheet) - 2L)], collapse = "\n"), "\n", sep = "")
  cat(sprintf("scored %d data sets; %d tables in %s\n", nrow(units), length(files), out))
  invisible(list(files = files, out = out))
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_2a2_score_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  source(file.path(KN_STUDY, "R", "kn_ua_2a2_b_lib_Ver2.R"))
  kub22_load(KN_STUDY, "score")
  args <- commandArgs(trailingOnly = TRUE)
  opt <- function(k) { i <- match(k, args); if (is.na(i)) return(NULL); if (i == length(args)) stop("missing value of ", k, call. = FALSE); args[[i + 1L]] }
  known <- c("--root", "--tag", "--set", "--step-guardrails", "--outcomes", "--tao-decision", "--cells")
  if (length(args) %% 2L || !all(args[seq(1L, max(length(args), 1L), by = 2L)] %in% known) || is.null(opt("--root")) || is.null(opt("--tag")))
    stop("usage: kn_ua_2a2_score_Ver2.R --root ROOT --tag uN --set main|draws50|runs20|default --step-guardrails own|r3 [--outcomes FILE] [--tao-decision FILE] [--cells FILE]", call. = FALSE)
  absp <- function(x) if (is.null(x)) NULL else kl2g_abs(x, KN_STUDY)
  r <- tryCatch({
    root <- kub22_root(KN_STUDY, opt("--root"))
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()                                   # the split guard is on before the first record is read
    kub22_score(KN_STUDY, root, opt("--tag"), opt("--set"), opt("--step-guardrails"), outcomes = absp(opt("--outcomes")), tao = absp(opt("--tao-decision")), cells_file = opt("--cells"))
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_2a2_score_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
