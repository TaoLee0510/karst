# Ver4 of R/kn_ua_m2_score_Ver3.R (sha256 40758d0d858092d055a32649a181e631584d0a2a2190a2168c7ccc995ebaf142): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# kn_ua_m2_score_Ver4.R -- line UA, module M2: the one scoring. All tables of spec parts 3 to 5 and 7; the verdict is a pure function of the tables. A new file of UA_M2.3D.
#
#   Rscript R/kn_ua_m2_score_Ver4.R --root ROOT --tag uN [--outcomes FILE] [--cells FILE] [--restart]
#
# Every record is checked before any value is used; a second scoring is refused; the screen gets states and counts only.

KUM_FAULTS <- data.frame(fault = c("E", "S", "W"), cell = c("event", "onesided", "onesided"), stringsAsFactors = FALSE)
# The readings of the line of the map (spec part 3): point 1 "a fault falls" (three), point 2 "no fault is shown to rise" (ten).
kum_readings <- function() {
  p1 <- data.frame(point = 1L, fault = c("E", "S", "S"), set = c("own_pool3", "own_pool3", "cpl_old15"), rate = c("true", "default", "default"), stringsAsFactors = FALSE)
  p2 <- data.frame(point = 2L, fault = rep(c("E", "S", "S", "W", "W"), each = 2L), set = rep(c("own_pool3", "own_pool3", "cpl_old15", "own_pool3", "cpl_old15"), each = 2L),
                   rate = rep(c("true", "default"), 5L), stringsAsFactors = FALSE)
  rbind(p1, p2)
}
KUM_CONF_FALL <- 1 - 2 * 0.05 / 6      # tails 0.05 / 6
KUM_CONF_RISE <- 1 - 2 * 0.0025        # tails 0.0025
KUM_FALL_SHARE <- 0.1
KUM_RISE_MIN <- 0.01
KUM_MIN_BASES <- 6L
KUM_EPS <- 1e-12                        # a value that equals its bound in decimals is on the bound
kum_arm_of <- function(rate) c(true = "oracle", default = "default")[[rate]]

# ---- states -------------------------------------------------------------------------------------------------------------------------------------

kum_state_fall <- function(n_base, hi, diff_mean, share_default) {
  if (!isTRUE(n_base >= KUM_MIN_BASES) || !is.finite(hi)) return("cannot pass")
  if (hi < 0 && diff_mean <= -KUM_FALL_SHARE * share_default + KUM_EPS) "falls" else "not shown"
}
kum_state_rise <- function(n_base, lo, diff_mean) {
  if (!isTRUE(n_base >= KUM_MIN_BASES) || !is.finite(lo)) return("cannot be read")
  if (lo > 0 && diff_mean > KUM_RISE_MIN + KUM_EPS) "rises" else "not shown to rise"
}
# A guardrail: `value` against `bound` ("<=" or ">=").
kum_state_guard <- function(n_base, value, bound, sense) {
  if (!isTRUE(n_base >= KUM_MIN_BASES) || !is.finite(value)) return("cannot be read")
  ok <- if (sense == "<=") value <= bound + KUM_EPS else value >= bound - KUM_EPS
  if (ok) "holds" else "broken"
}

# ---- the map ----------------------------------------------------------------------------------------------------------------------------------------

# Mean and median over bases of `d`, with intervals from 10,000 resamples of whole bases (mean: `conf`; median: 95%). Intervals only with 6 or more bases.
kum_diff_stats <- function(base, d, key, conf, n_boot = KUM$n_boot) {
  o <- order(as.character(base), method = "radix")
  base <- as.character(base)[o]; d <- d[o]
  out <- list(n_bases = length(base), diff_mean = NA_real_, lo = NA_real_, hi = NA_real_, diff_median = NA_real_, med_lo = NA_real_, med_hi = NA_real_)
  if (!length(base)) return(out)
  out$diff_mean <- mean(d); out$diff_median <- stats::median(d)
  if (length(base) < KUM_MIN_BASES) return(out)
  idx <- fm_boot_indices(base, key, n_boot)$idx
  m <- matrix(d[idx], nrow = n_boot)
  ci <- fm_interval(rowMeans(m), conf); out$lo <- ci[1L]; out$hi <- ci[2L]
  md <- fm_interval(.ka4s_rowmed(m), KUS$conf); out$med_lo <- md[1L]; out$med_hi <- md[2L]
  out
}

# The pooled share by base of one fault, both forms, and the differences. `x`: rows of the counts (rule "four", node set "study", one arm, one cell) with base, form and the counts.
# `what`: the numerator: "fault" (E: wrongly low; S: wrong sign; W: wrongly low and high), "low" or "high" (W apart).
kum_bases <- function(x, fault, what = "fault") {
  one <- function(fo) {
    y <- x[x$form == fo, , drop = FALSE]
    y$den <- if (fault == "S") y$n_sign_den else y$n_low_den
    y$num <- if (what == "low") y$n_low else if (what == "high") y$n_high else if (fault == "S") y$n_sign else if (fault == "E") y$n_low else y$n_low + y$n_high
    kax_pooled(y[, c("base", "den", "num"), drop = FALSE])
  }
  a <- one("U0"); b <- one("U3")
  if (!setequal(a$base, b$base) || !identical(a$den[order(a$base)], b$den[order(b$base)])) kum_stop("the two forms do not have the same pairs by base")
  j <- match(a$base, b$base)
  data.frame(base = a$base, v0 = a$value, v1 = b$value[j], den = a$den, n_ds = a$n_ds, stringsAsFactors = FALSE)
}

# One row of a map table. `C`: counts with set, base and the class columns; rows of one reading or a part of it.
kum_map_row <- function(x, fault, key, conf, what = "fault", n_boot = KUM$n_boot) {
  b <- kum_bases(x, fault, what)
  s <- kum_diff_stats(b$base, b$v1 - b$v0, key, conf, n_boot)
  data.frame(n_bases = s$n_bases, n_data_sets = sum(b$n_ds), n_pairs = sum(b$den), share_default = if (nrow(b)) mean(b$v0) else NA_real_, share_g3 = if (nrow(b)) mean(b$v1) else NA_real_,
             diff_mean = s$diff_mean, conf = conf, lo = s$lo, hi = s$hi, diff_median = s$diff_median, med_lo = s$med_lo, med_hi = s$med_hi, stringsAsFactors = FALSE)
}
kum_pick <- function(C, fault, set, rate) C[C$rule == "four" & C$nodes == "study" & C$cell == KUM_FAULTS$cell[KUM_FAULTS$fault == fault] & C$set == set & C$arm == kum_arm_of(rate), , drop = FALSE]

# `C`: the counts of the map records joined to the data sets' set, base, rate_id, group, level.
kum_map_table_m2 <- function(C, n_boot = KUM$n_boot) {
  R <- kum_readings()
  do.call(rbind, lapply(seq_len(nrow(R)), function(i) {
    r <- R[i, ]
    y <- kum_map_row(kum_pick(C, r$fault, r$set, r$rate), r$fault, paste("UA|3M2|map", r$set, sep = "|"), if (r$point == 1L) KUM_CONF_FALL else KUM_CONF_RISE, n_boot = n_boot)
    state <- if (r$point == 1L) kum_state_fall(y$n_bases, y$hi, y$diff_mean, y$share_default) else kum_state_rise(y$n_bases, y$lo, y$diff_mean)
    cbind(r, y, state = state, stringsAsFactors = FALSE)
  }))
}
# Beside: the readings of point 2 by true rate, class of landscape and coupling strength, "wrongly low" and "wrongly high" apart, and the controls. Intervals of 95%.
kum_map_by_table <- function(C, n_boot = KUM$n_boot) {
  out <- list()
  R <- kum_readings(); R <- R[R$point == 2L, c("fault", "set", "rate")]
  for (s in KUM$bg_sets) R <- rbind(R, data.frame(fault = rep(c("S", "W"), each = 2L), set = s, rate = rep(c("true", "default"), 2L), stringsAsFactors = FALSE))
  for (i in seq_len(nrow(R))) {
    r <- R[i, ]
    x <- kum_pick(C, r$fault, r$set, r$rate)
    add <- function(by, level, y, what = "fault") {
      key <- paste("UA|3M2|map", r$set, sep = "|")
      out[[length(out) + 1L]] <<- cbind(r, by = by, level = level, kum_map_row(y, r$fault, key, KUS$conf, what, n_boot), stringsAsFactors = FALSE)
    }
    add("all", "all", x)
    if (r$fault == "W") { add("direction", "low", x, "low"); add("direction", "high", x, "high") }
    for (v in c("rate_id", "group", "level")) {
      vals <- sort(unique(x[[v]][!is.na(x[[v]])]), method = "radix")
      for (k in vals) add(c(rate_id = "true_rate", group = "class", level = "coupling")[[v]], k, x[x[[v]] %in% k, , drop = FALSE])
    }
  }
  do.call(rbind, out)
}
# Pairs that change from the default trend to G3, by reading. `G`: the change rows joined to set.
kum_changes_table <- function(G) {
  R <- unique(kum_readings()[, c("fault", "set", "rate")])
  for (s in KUM$bg_sets) R <- rbind(R, data.frame(fault = rep(c("S", "W"), each = 2L), set = s, rate = rep(c("true", "default"), 2L), stringsAsFactors = FALSE))
  do.call(rbind, lapply(seq_len(nrow(R)), function(i) {
    r <- R[i, ]
    x <- G[G$set == r$set & G$arm == kum_arm_of(r$rate) & G$fault == r$fault, , drop = FALSE]
    cbind(r, n_data_sets = sum(x$n_elig > 0), n_pairs = sum(x$n_elig), n_fault_default = sum(x$n_default), n_fault_g3 = sum(x$n_new_form), n_repaired = sum(x$n_repaired), n_new = sum(x$n_new))
  }))
}

# ---- guardrails N-a to N-d (package D of line L2d; G3 = U3 against the default U0; point value = median over bases of the per-base value) --------------------

# `D`: the dscores rows (dataset_id, base, set, arm, form, status, truth_valid, interval, measures). `H`: the health rows.
kum_guard_table <- function(D, H) {
  out <- list()
  add <- function(id, measure, set, arm, distance, value, bound, sense, n_base, n_ds) {
    rule <- arm == "oracle"
    out[[length(out) + 1L]] <<- data.frame(id = id, measure = measure, set = set, rate = if (rule) "true" else "default", role = if (rule) "rule" else "beside", distance = distance,
                                           value = value, bound = bound, sense = sense, n_bases = as.integer(n_base), n_data_sets = as.integer(n_ds),
                                           state = kum_state_guard(n_base, value, bound, sense), stringsAsFactors = FALSE)
  }
  rd <- function(x) {                        # R_d: the pooled error ratio of package D, by base
    if (!nrow(x)) return(NULL)
    KUM_S6$kn_l2d_rd_datasets(data.frame(dataset_id = x$dataset_id, arm = x$arm, base_id = x$base, group = x$group, rate_id = x$rate_id, form = x$form, truth_valid = x$truth_valid,
                                         status = x$status, x[, c(paste0("n_nodes_d", 0:2), paste0("rmse_d", 0:2)), drop = FALSE], stringsAsFactors = FALSE), "U3", "U0")
  }
  ratios <- function(id, x, set, arm) {
    r <- rd(x)
    for (d in 0:2) {
      y <- if (is.null(r)) NULL else r[r$d == d & r$in_pool, , drop = FALSE]
      b <- if (is.null(y) || !nrow(y)) NULL else KUM_S6$kn_l2d_rd_bases(y$base_id, y$dataset_id, y$n, y$s2, y$s0)
      add(id, "error ratio", set, arm, d, if (is.null(b)) NA_real_ else stats::median(b$value), 1.02, "<=", if (is.null(b)) 0L else nrow(b), if (is.null(b)) 0L else sum(b$n_datasets))
    }
  }
  # a paired measure: per base the mean over data sets of G3 - default (type "difference") or of G3 / default (type "ratio"); then the median over bases
  paired <- function(id, measure, x, column, type, bound, sense, set, arm, distance) {
    p <- NULL
    if (nrow(x) && column %in% names(x)) {
      st <- data.frame(dataset_id = x$dataset_id, base_id = x$base, variant = x$form, status = x$status, truth_valid = x$truth_valid, value = x[[column]], stringsAsFactors = FALSE)
      p <- km_pair(st, "U3", "U0", "value", if (type == "ratio") "rmse_gain" else "difference")
    }
    v <- if (is.null(p) || !nrow(p)) numeric(0) else if (type == "ratio") 1 - p$paired else p$paired
    lm <- if (length(v)) km_landscape_means(p$base_id, v) else data.frame(value = numeric(0), n_datasets = integer(0))
    add(id, measure, set, arm, distance, if (nrow(lm)) stats::median(lm$value) else NA_real_, bound, sense, nrow(lm), sum(lm$n_datasets))
  }
  health <- function(set, arm) {
    h <- H[H$set == set & H$arm == arm, , drop = FALSE]
    a <- h[h$form == "U0", , drop = FALSE]; b <- h[h$form == "U3", , drop = FALSE]
    b <- b[match(a$dataset_id, b$dataset_id), , drop = FALSE]
    nb <- length(unique(a$base))
    fa <- sum(a$status != "ok"); fb <- sum(!(b$status %in% "ok"))
    add("N-c", "failed fits, G3 minus default", set, arm, NA_integer_, fb - fa, 0, "<=", nb, nrow(a))
    share <- function(y) { k <- y$status %in% "ok"; if (any(k)) sum(y$convergence[k] %in% 1) / sum(k) else NA_real_ }
    add("N-c", "share of convergence code 1, G3 minus default", set, arm, NA_integer_, share(b) - share(a), 0.05, "<=", nb, nrow(a))
    k <- a$status == "ok" & b$status %in% "ok" & is.finite(a$t_fit) & is.finite(b$t_fit) & a$t_fit > 0
    add("N-c", "fitting time, median of G3 / default by data set (different runs)", set, arm, NA_integer_, if (any(k)) stats::median(b$t_fit[k] / a$t_fit[k]) else NA_real_, 2, "<=",
        length(unique(a$base[k])), sum(k))
  }
  for (arm in c("oracle", "default")) {
    for (s in KUM$main_sets) {
      x <- D[D$set == s & D$arm == arm, , drop = FALSE]
      ratios("N-a", x, s, arm)
      paired("N-a", "rank correlation, G3 minus default", x, "spearman_d0", "difference", -0.01, ">=", s, arm, 0L)
      for (d in 0:2) paired("N-a", "coverage, G3 minus default", x, paste0("coverage95_d", d), "difference", -0.02, ">=", s, arm, d)
      y <- x[x$interval == 11, , drop = FALSE]
      ratios("N-b", y, s, arm)
      paired("N-b", "one-step sign accuracy, G3 minus default", y, "edge_sign_accuracy_d1", "difference", -0.01, ">=", s, arm, 1L)
      health(s, arm)
    }
    for (s in KUM$bg_sets) {
      x <- D[D$set == s & D$arm == arm, , drop = FALSE]
      paired("N-d", "one-step error relative to zero, G3 / default", x, "edge_rmse_rel_zero_d1", "ratio", 1.02, "<=", s, arm, 1L)
      paired("N-d", "share of steps called large, G3 minus default", x, "det_share_called_base", "difference", 0.01, "<=", s, arm, NA_integer_)
    }
  }
  do.call(rbind, out)
}

# ---- the forecast ------------------------------------------------------------------------------------------------------------------------------------

kum_sfx <- function(rate) if (rate == "default") "+default" else ""
# Valid units with a finite score of F1b-m, and those of them without a score of G3 (spec part 4, "Records").
kum_record_counts <- function(W, set, rate) {
  sfx <- kum_sfx(rate)
  a <- kub22_arm(W, set, "abm5", paste0(KUM$fc_arm, sfx)); g <- kub22_arm(W, set, "abm5", paste0(KUM$arm, sfx))
  a <- a[a$valid & is.finite(a$ls), , drop = FALSE]
  v <- g$ls[match(a$uid, g$uid)]
  list(n = nrow(a), missing = sum(!is.finite(v)), n_base = length(unique(a$base)))
}

# The lines of the forecast (spec part 4): log score G3 - F1b-m, and the records line.
kum_fc_table <- function(W, n_boot = KUM$n_boot, cache = ka4s_new_cache()) {
  out <- list()
  for (rate in c("true", "default")) {
    w <- W[W$fit == rate, , drop = FALSE]
    for (s in KUM$sets) {
      rule <- s %in% KUM$main_sets
      r <- kub22_compare(w, s, "abm5", paste0(KUM$arm, kum_sfx(rate)), paste0(KUM$fc_arm, kum_sfx(rate)), n_boot, cache)
      state <- if (r$n_base < KUS$min_bases) "cannot be read" else if (rate == "true") { if (r$word %in% c("worse", "behind")) "broken" else if (r$word == "not read") "cannot be read" else "holds" }
               else if (!is.finite(r$hi)) "cannot be read" else if (r$hi < 0) "broken" else "holds"
      out[[length(out) + 1L]] <- data.frame(kind = "log_score", set = s, rate = rate, role = if (rule) "rule" else "beside", arm = r$arm, ref = r$ref, n_units = r$n_units, n_base = r$n_base,
                                            D = r$D, lo = r$lo, hi = r$hi, gamma = r$gamma, g_lo = r$g_lo, g_hi = r$g_hi, word = r$word, n_missing = NA_integer_, share = NA_real_,
                                            state = state, stringsAsFactors = FALSE)
      k <- kum_record_counts(w, s, rate)
      share <- if (k$n) k$missing / k$n else NA_real_
      out[[length(out) + 1L]] <- data.frame(kind = "records", set = s, rate = rate, role = "rule", arm = paste0(KUM$arm, kum_sfx(rate)), ref = paste0(KUM$fc_arm, kum_sfx(rate)), n_units = k$n,
                                            n_base = k$n_base, D = NA_real_, lo = NA_real_, hi = NA_real_, gamma = NA_real_, g_lo = NA_real_, g_hi = NA_real_, word = NA_character_,
                                            n_missing = k$missing, share = share, state = if (!k$n) "cannot be read" else if (100 * k$missing <= KUM$max_fail_percent * k$n) "holds" else "broken",
                                            stringsAsFactors = FALSE)
    }
  }
  do.call(rbind, out)
}

# The selection signal from the own start of one arm (b NULL: kub22_own_diff() takes pairs only; these are its steps) or the difference of a pair.
kum_signal <- function(W, set, a, b, n_boot) {
  if (!is.null(b)) return(kub22_own_diff(W, set, "abm5", a, b, n_boot))
  x <- kub22_common(W, set, "abm5", kub22_refs(W, set, "abm5", a))
  kub22_rho(kub22_own_units(x, a), paste0(kub22_new_key(set, "abm5", a), "|sel"), n_boot)
}

# Beside (spec part 4): by class of landscape, true rate, coupling strength, day; pilot and other bases; G3 and F1b-m against N, K0 and T; the selection signal from the own start; the error at
# frequent karyotypes. `info`: kua2b_info(units).
kum_fc_by_table <- function(W, info, n_boot = KUM$n_boot, cache = ka4s_new_cache()) {
  out <- list()
  add <- function(set, rate, by, level, measure, arm, ref, n_units, n_base, value, lo = NA_real_, hi = NA_real_, gamma = NA_real_, g_lo = NA_real_, g_hi = NA_real_, word = NA_character_)
    out[[length(out) + 1L]] <<- data.frame(set = set, rate = rate, by = by, level = level, measure = measure, arm = arm, ref = ref, n_units = as.integer(n_units), n_base = as.integer(n_base),
                                           value = value, lo = lo, hi = hi, gamma = gamma, g_lo = g_lo, g_hi = g_hi, word = word, stringsAsFactors = FALSE)
  cmp <- function(w, set, rate, by, level, a, b, keep = NULL) {
    r <- kub22_compare(w, set, "abm5", a, b, n_boot, cache, keep = keep, tag = if (by == "all") "" else paste0("|", by, ":", level))
    add(set, rate, by, level, "log_score", a, b, r$n_units, r$n_base, r$D, r$lo, r$hi, r$gamma, r$g_lo, r$g_hi, r$word)
  }
  for (rate in c("true", "default")) {
    sfx <- kum_sfx(rate)
    w <- W[W$fit == rate, , drop = FALSE]
    g <- paste0(KUM$arm, sfx); f <- paste0(KUM$fc_arm, sfx)
    for (s in KUM$sets) {
      x <- info[info$set == s, , drop = FALSE]
      if (!nrow(x)) next
      refs <- c("N", "K0", if (rate == "true") "T")
      for (ref in paste0(refs, sfx)) for (a in c(g, f)) cmp(w, s, rate, "all", "all", a, ref)
      cls <- kua2b_classes(info, s)
      for (k in names(cls)) cmp(w, s, rate, "class", k, g, f, local({ ids <- cls[[k]]; function(y) y$dataset_id %in% ids }))
      for (k in sort(unique(x$rate_id), method = "radix")) cmp(w, s, rate, "true_rate", k, g, f, local({ ids <- x$dataset_id[x$rate_id == k]; function(y) y$dataset_id %in% ids }))
      for (k in sort(unique(x$level[!is.na(x$level)]), method = "radix")) cmp(w, s, rate, "coupling", k, g, f, local({ ids <- x$dataset_id[x$level %in% k]; function(y) y$dataset_id %in% ids }))
      for (h in KUB22$days) cmp(w, s, rate, "day", as.character(h), g, f, local({ day <- h; function(y) y$horizon == day }))
      if (s %in% KUM$main_sets) for (k in c("pilot", "other")) {
        ids <- x$dataset_id[if (k == "pilot") x$ua_half == "pilot" else x$ua_half != "pilot"]
        cmp(w, s, rate, "half", k, g, f, local({ ids <- ids; function(y) y$dataset_id %in% ids }))
      }
      for (p in list(list(g, f), list(g, NULL), list(f, NULL))) {
        r <- kum_signal(w, s, p[[1L]], p[[2L]], n_boot)
        add(s, rate, "all", "all", "selection_signal", p[[1L]], if (is.null(p[[2L]])) "-" else p[[2L]], r$n_units, r$n_base, r$estimate, r$lo, r$hi, word = r$status)
      }
      m <- kub22_major_pair(w, s, "abm5", g, f)
      add(s, rate, "all", "all", "error_frequent", g, f, m$n_units, m$n_base, m$a)
      add(s, rate, "all", "all", "error_frequent", f, g, m$n_units, m$n_base, m$b)
    }
  }
  do.call(rbind, out)
}

# ---- the verdict (spec part 5): a pure function of the tables ------------------------------------------------------------------------------------------

kum_verdict <- function(map, guard, fc) {
  rows <- list()
  add <- function(item, value) rows[[length(rows) + 1L]] <<- data.frame(item = item, value = value, stringsAsFactors = FALSE)
  p1 <- map[map$point == 1L, , drop = FALSE]; p2 <- map[map$point == 2L, , drop = FALSE]
  g <- guard[guard$role == "rule", , drop = FALSE]; f <- fc[fc$role == "rule", , drop = FALSE]
  mid <- function(x) if (nrow(x)) paste0("map point ", x$point, ": ", x$fault, " ", x$set, " ", x$rate, " rate") else character(0)
  gid <- function(x) if (nrow(x)) paste0("guardrail ", x$id, " ", x$measure, ifelse(is.na(x$distance), "", paste0(" d", x$distance)), ", ", x$set) else character(0)
  fid <- function(x) if (nrow(x)) paste0("forecast ", x$kind, " ", x$set, " ", x$rate, " rate") else character(0)
  broken <- c(mid(p2[p2$state == "rises", ]), gid(g[g$state == "broken", ]), fid(f[f$state == "broken", ]))
  unread <- c(mid(p2[p2$state == "cannot be read", ]), gid(g[g$state == "cannot be read", ]), fid(f[f$state == "cannot be read", ]))
  falls <- p1[p1$state == "falls", , drop = FALSE]
  if (length(broken)) { v <- "does not pass"; why <- "a reading of the map's point 2, a guardrail or the forecast's line is broken" }
  else if (!nrow(falls)) { v <- "does not pass"; why <- "no fault is shown to fall" }
  else if (length(unread)) { v <- "not decided"; why <- "nothing is broken, but a reading of points 2 or 3 or of the forecast cannot be read; Tao decides" }
  else { v <- "passes on development data"; why <- "all hold" }
  add("verdict", v); add("why", why)
  for (b in broken) add("broken", b)
  for (b in unread) add("cannot be read", b)
  for (b in mid(falls)) add("falls", b)
  for (b in mid(p1[p1$state == "cannot pass", ])) add("fewer than 6 bases, cannot pass", b)
  # both words on the first page
  add("map", if (any(p2$state == "rises") || any(g$state == "broken")) "a fault rises or a guardrail is broken" else if (nrow(falls)) "a fault falls" else "no fault is shown to fall")
  lw <- f[f$kind == "log_score", , drop = FALSE]
  add("forecast", paste(sprintf("%s %s rate: %s", lw$set, lw$rate, lw$word), collapse = "; "))
  if (nrow(falls)) {
    if (all(falls$fault == "E" & falls$rate == "true")) add("reading", "this helps a user who knows the rate")
    if (any(falls$fault == "S")) add("reading", "fewer wrong signs (not: the cause is removed)")
  }
  add("known limit", "the forecast's line is met by a module that changes nothing")
  add("known limit", "the mean of E hangs on few bases")
  add("known limit", "the line for E was not written blind")
  add("next", "the module stops at its gate; Tao decides whether the form becomes the fit behind the forecast")
  x <- do.call(rbind, rows)
  cbind(order = seq_len(nrow(x)), x)
}

# ---- the records of the map and the checks --------------------------------------------------------------------------------------------------------------

# Every task of the two map tables of a tag, checked: completed, of this code and manifest, the data sets of the task.
kum_map_gather <- function(study, root, tag) {
  man_sha <- kn_run2_sha256(kub22_manifest_file(root, "main"))
  m <- kub22_manifest(root, "main")
  recs <- list(); files <- character(0)
  for (pop in c("own", "cpl")) {
    name <- paste0("tasks_ua_m2_map_", pop, ".tsv")
    if (!(name %in% m$file[m$role == "output"])) kum_stop(paste("the manifest names no map table", name))
    tab <- kub22_table(root, name)
    for (k in sort(unique(tab$task))) {
      f <- kum_map_file(root, tag, pop, k)
      if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) kl2g_missing(sprintf("refused before any record is read: the map record of task %d (%s) is absent", k, pop))
      r <- kua2_read_done(f)$rec
      if (!identical(r$format, "ua_m2_map_v1") || !identical(r$pop, pop) || !identical(r$code_hash, kum_map_hash(study)) || !identical(r$manifest_sha, man_sha))
        kum_stop(sprintf("a map record is not of this place, code or manifest: task %d (%s)", k, pop))
      if (!setequal(r$datasets, tab$dataset_id[tab$task == k])) kum_stop(sprintf("a map record holds other data sets than its task: %d (%s)", k, pop))
      recs[[length(recs) + 1L]] <- r; files <- c(files, f)
    }
  }
  bind <- function(n) { l <- Filter(Negate(is.null), lapply(recs, function(r) r[[n]])); if (!length(l)) return(NULL); x <- do.call(rbind, l); rownames(x) <- NULL; x }
  meta <- bind("meta")
  join <- function(t, cols) { j <- match(t$dataset_id, meta$dataset_id); for (n in cols) t[[n]] <- meta[[n]][j]; t }
  C <- bind("counts")
  if (!is.null(C)) C <- join(C, c("set", "base", "rate_id", "group", "level"))
  G <- bind("changes")
  if (!is.null(G)) G <- join(G, c("set", "base", "rate_id"))
  # spec parts 2, 3 (N-c) and 6 (C6): health is read on the data sets on which both forms were tried (own: valid truth and both default fits ok, line L2d fitted U3 only there; coupled: all);
  # a fit record missing there stops the run
  H <- bind("health")
  tried <- meta$dataset_id[meta$pop == "cpl" | (meta$status == "ok" & meta$st_u0_oracle == "ok" & meta$st_u0_default == "ok")]
  H <- H[H$dataset_id %in% tried, , drop = FALSE]
  if (any(H$status == "missing")) kum_stop(sprintf("STOP: %d fit record(s) of the map frame are missing (first: %s)", sum(H$status == "missing"), H$dataset_id[H$status == "missing"][1L]))
  list(meta = meta, health = H, counts = C, changes = G, dscores = bind("dscores"), files = files)
}

# The checks of spec part 6 in force: C1 of the test label, C2 to C6 of this label, made with this code list. C3 and C4 that did not pass are accepted only with a file
# log/ua_m2_<check>_explained.txt that holds the sha256 of the check's table ("stop until explained").
kum_checks_read <- function(study, root, list_sha) {
  out <- list()
  for (k in paste0("C", 1:6)) {
    r <- if (k == "C1") file.path(study, "results_hpc", "ua", KUM$test_label) else root
    f <- file.path(r, "checks", paste0(k, ".tsv"))
    if (!file.exists(f)) kum_stop(paste("refused: check", k, "has not been made"))
    x <- kl2g_read_plain(f)
    if (!nrow(x) || !all(x$code_list == list_sha)) kum_stop(paste("refused: check", k, "was made with another code list"))
    pass <- all(x$state == "PASS")
    how <- "passed"
    if (!pass) {
      e <- file.path(study, "log", paste0("ua_m2_", k, "_explained.txt"))
      if (!(k %in% c("C3", "C4")) || !file.exists(e) || !any(grepl(kn_run2_sha256(f), readLines(e, warn = FALSE), fixed = TRUE))) kum_stop(paste("refused: check", k, "did not pass"))
      how <- "explained"
    }
    out[[k]] <- data.frame(check = k, state = how, rows = nrow(x), sha256 = kn_run2_sha256(f), stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}

# ---- the one scoring ----------------------------------------------------------------------------------------------------------------------------------

# The seven tables of the readings and the verdict: from the map records (kum_map_gather), the forecast frame (kub22_frame) and the data sets (kua2b_info).
kum_score_tables <- function(M, W, info, n_boot = KUM$n_boot) {
  cache <- ka4s_new_cache()
  files <- list(m2_map = kum_map_table_m2(M$counts, n_boot), m2_map_by = kum_map_by_table(M$counts, n_boot), m2_changes = kum_changes_table(M$changes),
                m2_guardrails = kum_guard_table(M$dscores, M$health), m2_fc = kum_fc_table(W, n_boot, cache), m2_fc_by = kum_fc_by_table(W, info, n_boot, cache))
  files$m2_verdict <- kum_verdict(files$m2_map, files$m2_guardrails, files$m2_fc)
  files
}

kum_score <- function(study, root, tag, outcomes = NULL, restart = FALSE, n_boot = KUM$n_boot, cells_file = NULL) {
  root <- kua2b_root(study, root)
  run <- kum_start(study, root)
  if (!grepl("^u[0-9]+$", tag)) kum_stop("--tag must be u followed by digits")
  A <- kum_allowed(root)
  if (!identical(A$mode, run)) kum_stop("refused: the tables of this label were made in another mode")
  if (run != "main") kum_stop("refused: the scoring is of the main label only (the test label has no map)")
  list_sha <- kum_code_check(study)
  out <- file.path(root, "score_m2"); tmp <- paste0(out, if (restart) ".partial2" else ".partial")
  if (file.exists(out) || file.exists(tmp) || (!restart && file.exists(paste0(out, ".partial2")))) kum_stop("refused: the data sets are scored once; a score folder (or an unfinished one) exists in this label")
  G <- kua2b_gather(study, root, tag, if (is.null(outcomes)) NULL else kl2g_read_plain(kl2g_abs(outcomes, study)))
  cells <- kua2b_cells(G$recs, study, cells_file)
  M <- kum_map_gather(study, root, tag)
  checks <- kum_checks_read(study, root, list_sha)
  kua2b_started(study, root, list_sha, restart)
  files <- kum_score_tables(M, kub22_frame(G$recs, cells), kua2b_info(G$units), n_boot)
  files$m2_checks <- checks
  dir.create(tmp, recursive = TRUE, showWarnings = FALSE)
  for (n in names(files)) { f <- file.path(tmp, paste0(n, ".tsv")); kua2_assert_out(f, root); kn_run2_write_tsv(files[[n]], f) }
  written <- paste0(names(files), ".tsv")
  records <- c(G$ufiles, M$files)
  kn_run2_write_tsv(data.frame(role = c(rep("output", length(written)), rep("unit_record", length(G$ufiles)), rep("map_record", length(M$files)), "tables_manifest", "code_list", "spec"),
                               file = c(written, substring(records, nchar(root) + 2L), "tables/ua_s2a2_manifest_main.tsv", KUM$list, KUM$spec_file),
                               sha256 = c(vapply(file.path(tmp, written), kn_run2_sha256, ""), vapply(records, kn_run2_sha256, ""), G$man_sha, list_sha, KUM$spec_sha256),
                               stringsAsFactors = FALSE), file.path(tmp, "m2_manifest.tsv"))
  if (!file.rename(tmp, out)) kum_stop("the partial score folder could not be renamed")
  # the screen: states and counts only
  cat(sprintf("module M2: scoring of the label %s; data sets of the forecast %d; map data sets %d\n", basename(root), nrow(G$units), nrow(M$meta)))
  v <- files$m2_verdict
  cat(paste0(v$item[v$item %in% c("verdict", "why")], ": ", v$value[v$item %in% c("verdict", "why")]), sep = "\n")
  s <- function(t) { x <- table(t$state); paste(names(x), as.vector(x), sep = " = ", collapse = "; ") }
  cat(sprintf("map readings: %s\nguardrail rows of the rule: %s\nforecast rows of the rule: %s\n", s(files$m2_map), s(files$m2_guardrails[files$m2_guardrails$role == "rule", ]),
              s(files$m2_fc[files$m2_fc$role == "rule", ])))
  cat(sprintf("tables written: %d in %s\n", length(files) + 1L, out))
  invisible(list(files = files, out = out))
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_m2_score_Ver4.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  source(file.path(KN_STUDY, "R", "kn_ua_m2_lib_Ver4.R"))
  kum_load(KN_STUDY)
  sys.source(file.path(KN_STUDY, "R", "kn_ua_m2_run_Ver4.R"), globalenv())
  args <- commandArgs(trailingOnly = TRUE)
  opt <- function(k, need = TRUE) { i <- match(k, args); if (is.na(i)) { if (need) stop("missing option ", k, call. = FALSE); return(NULL) }; if (i == length(args)) stop("option ", k, " needs a value", call. = FALSE); args[[i + 1L]] }
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  r <- tryCatch({
    root <- kua2b_root(KN_STUDY, opt("--root"))
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()
    kum_score(KN_STUDY, root, opt("--tag"), opt("--outcomes", FALSE), "--restart" %in% args, cells_file = opt("--cells", FALSE))
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_m2_score: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
