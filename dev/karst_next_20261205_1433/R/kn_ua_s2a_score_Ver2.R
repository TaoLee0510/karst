# kn_ua_s2a_score_Ver2.R -- Ver2 after the audit of step 2A.3 (log/UA_2A.3_audit_B.md: M1, M2, S1 to S6). The scorer of line UA, stage 2A-1 (design/D_UA_STAGE2A_r3.md 1.3, 1.4, 6, 7): the tables of the four pilot sets and both engines, the words, the guardrails, the ladder,
# V3 and the counts of V2 for the log score and W1. A new file of step 2A.2 part B. It runs once per label; before it reads a record it checks the gate files, the manifest, the tables, the
# counts and that every planned record is there (or is a declared outcome). Values are written into its own tables only; the screen gets counts and words of the checks.
#
#   Rscript R/kn_ua_s2a_score_Ver2.R --root ROOT --tag uN --rung-s-after-failure next --f1c yes|no [--v2-cause FILE] [--outcomes FILE] [--tao-decision FILE] [--cells FILE]
#     --rung-s-after-failure  the reading of rung S after a failed option (spec 7), confirmed in log/gate_ua_s2a_spec.txt: next = the failed option is skipped. Only next; no default.
# Before G1 (log/gate_ua_s2a_g1.txt) the scorer does not run.
#     --f1c                   whether F1c is entered (told at G1). No default.
#     --v2-cause              the written explanation that V2's outcome "passed once the cause is explained in writing" needs.
#     --outcomes              tsv dataset_id, arm, engine, outcome: planned records that are not there.
#     --tao-decision          needed above 5% failures of an arm.
# Exit codes: 0 done, 1 refused or a failed check, 3 an input is missing, 5 a guard refused a read.

kub_uid <- function(x) paste(x$dataset_id, x$horizon, sep = "\r")

# The long frame of the unit records: one row per data set, arm, engine and day. `cells`: the truth-invalid cells (data frame), for records without a truth_valid of their own.
kub_frame <- function(recs, cells = NULL) {
  one <- lapply(recs, function(r) {
    m <- r$members
    out <- data.frame(dataset_id = r$dataset_id, set = r$pilot_set, timing = r$timing, base = as.character(r$base_seed), design_id = r$design_id, condition_id = r$condition_id,
                      generator = r$generator, rate_id = r$rate_id, horizon = m$horizon, arm = m$arm, engine = m$engine, scored = m$scored, status = m$status,
                      ls = as.numeric(m$log_score), d_base = as.numeric(m$d_base), pred0 = as.numeric(m$pred0), w1 = as.numeric(m$w1), per_major = as.numeric(m$per_major),
                      start_share = as.numeric(m$start_share), lost = as.numeric(m$lost), fm_ok = as.logical(m$fm_ok), n_major = r$n_major, stringsAsFactors = FALSE)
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
  W
}

# The rows of one arm on one engine of a set, keyed by data set and day.
kub_arm <- function(W, set, engine, arm) { x <- W[W$set == set & W$engine == engine & W$arm == arm, , drop = FALSE]; x$uid <- kub_uid(x); x }

# The units of a comparison (spec 1.3): valid truth and a finite score of every arm of `arms`. Returns the frames, row for row the same units.
kub_common <- function(W, set, engine, arms) {
  fr <- lapply(stats::setNames(arms, arms), function(a) kub_arm(W, set, engine, a))
  ids <- Reduce(intersect, lapply(fr, function(x) x$uid[x$valid & is.finite(x$ls)]))
  ids <- sort(ids, method = "radix")
  lapply(fr, function(x) x[match(ids, x$uid), , drop = FALSE])
}
kub_refs_of <- function(a, b) unique(c(a, b, KUB$ref_arms))
kub_key <- function(set, engine, a, b = NULL) paste("UA|2A", set, engine, if (is.null(b)) a else paste0(a, "-", b), sep = "|")

# A - B on the log score (spec 1.3, 1.4): units of A, B and the matched K0, N, T; gamma = T - B; the word.
kub_compare <- function(W, set, engine, a, b, n_boot, cache = ka4s_new_cache()) {
  x <- kub_common(W, set, engine, kub_refs_of(a, b))
  s <- x[[a]]$ls - x[[b]]$ls; g <- x[["T"]]$ls - x[[b]]$ls
  st <- ka4s_stat(x[[a]]$base, s, g, kub_key(set, engine, a, b), n_boot, KUS$conf, cache)
  w <- ka4s_word(st$n_base, st$D, st$lo, st$hi, st$gamma, st$g_lo, min_base = KUS$min_bases)
  if (st$n_base < KUS$min_bases) for (q in c("lo", "hi", "g_lo", "g_hi")) st[[q]] <- NA_real_   # no interval is read below 6 bases (guardrails, V3)
  data.frame(set = set, engine = engine, arm = a, ref = b, n_units = length(s), n_base = st$n_base, D = st$D, lo = st$lo, hi = st$hi, gamma = st$gamma, g_lo = st$g_lo, g_hi = st$g_hi,
             word = w$word, why = w$why, stringsAsFactors = FALSE)
}

# Fig. 2d of A against B on the units of the comparison: list(row, by_day).
kub_fig2d <- function(W, set, engine, a, b, n_boot) {
  x <- kub_common(W, set, engine, kub_refs_of(a, b))
  u <- data.frame(unit_id = x[[a]]$uid, base_id = x[[a]]$base, horizon = x[[a]]$horizon, base = x[[a]]$d_base, pred0_a = x[[a]]$pred0, pred0_b = x[[b]]$pred0, stringsAsFactors = FALSE)
  u <- u[is.finite(u$base) & is.finite(u$pred0_a) & is.finite(u$pred0_b), , drop = FALSE]
  rules <- fm_rules; rules$n_boot <- n_boot
  key <- paste0(kub_key(set, engine, a, b), "|fig2d")
  row <- fm_stat_rho(u, key, rules)
  by <- fm_rho_diff(u, rules)$by_horizon
  head <- data.frame(set = set, engine = engine, arm = a, ref = b, stringsAsFactors = FALSE)
  list(row = cbind(head, row[, c("n_units", "n_base", "estimate", "ci_low", "ci_high", "horizons", "status")]),
       by_day = if (nrow(by)) cbind(head[rep(1L, nrow(by)), ], by) else NULL)
}

# Value of a base = mean over its values; the median over bases, with the interval of 10,000 resamples of whole bases when 6 or more bases have a value.
kub_med <- function(base, value, key, n_boot) {
  ok <- is.finite(value)
  s <- ka4s_stat(as.character(base)[ok], value[ok], value[ok], key, n_boot, KUS$conf)
  if (s$n_base < KUS$min_bases) { s$lo <- NA_real_; s$hi <- NA_real_ }
  data.frame(n_units = sum(ok), n_base = s$n_base, value = s$D, lo = s$lo, hi = s$hi)
}

# Per-major error of A and of B on the units of the comparison where both have one.
kub_major_pair <- function(W, set, engine, a, b) {
  x <- kub_common(W, set, engine, kub_refs_of(a, b))
  ok <- is.finite(x[[a]]$per_major) & is.finite(x[[b]]$per_major)
  base <- x[[a]]$base[ok]
  med <- function(v) if (length(v)) stats::median(as.numeric(tapply(v, factor(base), mean))) else NA_real_
  no <- unique(x[[a]]$dataset_id[x[[a]]$n_major == 0])
  list(n_base = length(unique(base)), n_units = sum(ok), a = med(x[[a]]$per_major[ok]), b = med(x[[b]]$per_major[ok]), n_no_major = length(no))
}

# ---- guardrails (spec 7) ---------------------------------------------------------------------------------------------------------------------

kub_guard_row <- function(arm, ref, set, id, readable, met, value, bound, n_base, n_units) {
  data.frame(arm = arm, ref = ref, set = set, id = id, value = value, bound = bound, n_base = n_base, n_units = n_units,
             state = if (!isTRUE(readable)) "unreadable" else if (isTRUE(met)) "holds" else "broken", stringsAsFactors = FALSE)
}
# The guardrails of `arm` against the reference `ref` (K0, or K0m for the second showing), 5-run ABM. F-b on the two bg sets, F-c on the two main sets, F-d on all four.
kub_guardrails <- function(W, arm, ref, n_boot) {
  e <- "abm5"
  out <- list()
  for (s in KUB$bg_sets) {
    r <- kub_compare(W, s, e, arm, ref, n_boot)
    out[[length(out) + 1L]] <- kub_guard_row(arm, ref, s, "F-b log score", is.finite(r$lo), r$lo >= KUB$fb_bound, r$lo, KUB$fb_bound, r$n_base, r$n_units)
  }
  for (s in KUB$main_sets) {
    f <- kub_fig2d(W, s, e, arm, "N", n_boot)$row
    out[[length(out) + 1L]] <- kub_guard_row(arm, ref, s, "F-c Fig. 2d above N", f$status == "ok" && is.finite(f$ci_low), f$ci_low > 0, f$ci_low, 0, f$n_base, f$n_units)
    f <- kub_fig2d(W, s, e, arm, ref, n_boot)$row
    out[[length(out) + 1L]] <- kub_guard_row(arm, ref, s, "F-c Fig. 2d against the reference", f$status == "ok" && is.finite(f$estimate), f$estimate >= KUB$fig_bound, f$estimate,
                                             KUB$fig_bound, f$n_base, f$n_units)
    p <- kub_major_pair(W, s, e, arm, ref)
    out[[length(out) + 1L]] <- kub_guard_row(arm, ref, s, "F-c per-major error", p$n_base >= KUS$min_bases && is.finite(p$a) && is.finite(p$b), p$a <= KUB$major_factor * p$b,
                                             p$a, KUB$major_factor * p$b, p$n_base, p$n_units)
  }
  for (s in c(KUB$main_sets, KUB$bg_sets)) {
    x <- kub_arm(W, s, e, arm)
    valid <- sum(x$valid)
    missing <- sum(x$valid & !is.finite(x$ls))
    all_ok <- !any(x$fm_ok %in% FALSE)
    out[[length(out) + 1L]] <- kub_guard_row(arm, ref, s, "F-d missing units and fm_check_run", valid > 0, 100 * missing <= KUB$missing_percent * valid && all_ok,
                                             if (valid) missing / valid else NA_real_, KUB$missing_percent / 100, length(unique(x$base[x$valid])), valid)
  }
  do.call(rbind, out)
}
kub_guard_state <- function(g) {
  b <- g[g$state == "broken", ]; u <- g[g$state == "unreadable", ]
  lab <- function(x) paste(sprintf("%s on %s", x$id, x$set), collapse = "; ")
  if (nrow(b)) list(state = "broken", text = lab(b)) else if (nrow(u)) list(state = "unreadable", text = lab(u)) else list(state = "holds", text = "")
}

# ---- the ladder (spec 7) ---------------------------------------------------------------------------------------------------------------------

kub_step_up <- function(words) any(words == "better") && all(words %in% c("better", "ahead"))

# `words(arm, against)`: the words on the two main sets (in the order of KUB$main_sets); `guards(arm, against)`: the guardrail rows; `setting`: end or next; `options`: the rung S arms in order.
# Returns list(table, current, reversal, k0m_broken, told).
kub_ladder <- function(words, guards, setting, options) {
  if (length(setting) != 1L || !(setting %in% c("end", "next"))) kua2_defect("the reading of rung S after a failed option (end or next) is not set")
  rows <- list(); told <- character(0)
  row <- function(rung, option, against, w, s0, sm, decision, current) rows[[length(rows) + 1L]] <<- data.frame(rung = rung, option = option, against = against,
    word_pool3 = w[[1L]], word_stageC_old = w[[2L]], step_up = if (kub_step_up(w)) "yes" else "no", guard_K0 = s0, guard_K0m = sm, decision = decision, current_after = current,
    stringsAsFactors = FALSE)
  lw <- words("K0m", "K0")
  reversal <- all(lw == "worse")
  kg <- kub_guard_state(guards("K0m", "K0"))
  k0m_broken <- kg$state == "broken"
  if (reversal) told <- c(told, "reversal: K0m against K0 is worse on both main sets")
  if (any(lw == "not read")) told <- c(told, "K0m against K0: a main set is not read; the reversal cannot be judged")
  if (k0m_broken) told <- c(told, paste("K0m breaks a guardrail:", kg$text))
  current <- if (reversal) NA_character_ else "K0m"
  row("L", "K0m", "K0", lw, paste(kg$state, kg$text), "-", if (reversal) "reversal: stop, Tao sets the base" else "K0m taken", current)
  if (reversal) current <- "K0m"                                 # the options are still shown against K0m, without a decision
  ended <- FALSE; not_read <- FALSE; skipped_unread <- character(0)
  for (o in options) {
    w <- words(o, current)
    s0 <- kub_guard_state(guards(o, "K0"))
    sm <- if (k0m_broken) kub_guard_state(guards(o, "K0m")) else NULL
    against <- current
    also <- skipped_unread
    if (reversal) decision <- "shown, not decided (reversal)" else
    if (not_read) { decision <- "no move: a set was not read at an earlier step, Tao is told" } else
    if (ended) { decision <- "beside: rung S has ended" } else
    if (any(w == "not read")) { decision <- "no move: a set is not read, Tao is told"; not_read <- TRUE; told <- c(told, paste(o, "against", current, ": a main set is not read")) } else
    if (k0m_broken) { decision <- "no move on the ladder's word: Tao decides at G2A1" } else
    if (kub_step_up(w) && s0$state == "holds") { decision <- "moves up"; current <- o } else {
      decision <- if (!kub_step_up(w)) "stays: the step-up words do not hold" else if (s0$state == "broken") "stays: a guardrail is broken" else "stays: a guardrail cannot be read"
      if (kub_step_up(w) && s0$state == "unreadable") { skipped_unread <- c(skipped_unread, o); told <- c(told, paste(o, "stopped only by an unread guardrail: Tao decides at G2A1")) }
      if (setting == "end") ended <- TRUE
    }
    row("S", o, against, w, paste(s0$state, s0$text), if (is.null(sm)) "-" else paste(sm$state, sm$text), decision, if (reversal) NA_character_ else current)
    for (a in also) row("S also", o, a, words(o, a), "-", "-", "also shown against the skipped option, no decision", if (reversal) NA_character_ else current)
  }
  tab <- do.call(rbind, rows); rownames(tab) <- NULL
  list(table = tab, current = if (reversal) NA_character_ else current, reversal = reversal, k0m_broken = k0m_broken, told = told)
}

# K_h (D_UA_STAGE1_r4.md 5.2) on the units of the arm's log score table: valid truth, finite score of the arm, K0, N and T. A unit whose S on K0's map holds fewer than 2 karyotypes has no K_h
# value for any arm, a part (common, added) with fewer than 2 has none of its own; both are counted and keep C. By forecast day and by the bins of 5.1.
kub_kh_table <- function(recs, W, n_boot) {
  kh <- do.call(rbind, lapply(recs, function(r) if (is.null(r$kh)) NULL else
    cbind(dataset_id = r$dataset_id, set = r$pilot_set, base = as.character(r$base_seed), design_id = r$design_id, r$kh, stringsAsFactors = FALSE)))
  if (is.null(kh)) return(data.frame(empty = character(0)))
  kh$uid <- kub_uid(kh)
  k0 <- kh[kh$arm == "K0" & kh$nodes == "all" & kh$version == "map", ]
  n0 <- k0$n_S[match(kh$uid, k0$uid)]
  few <- kh$n_S < 2 | is.na(n0) | n0 < 2
  kh$few <- few; kh$Kh[few] <- NA_real_; kh$Kh_eq[few] <- NA_real_
  arms <- unique(W[W$engine %in% KUB$engines, c("set", "arm")])
  keep <- unlist(lapply(seq_len(nrow(arms)), function(i) {
    s <- arms$set[i]; a <- arms$arm[i]
    e <- if (any(W$set == s & W$arm == a & W$engine == "abm5")) "abm5" else "det"
    u <- kub_common(W, s, e, kub_refs_of(a, "K0"))[[a]]$uid
    if (length(u)) paste(a, u, sep = "\r")
  }))
  kh <- kh[paste(kh$arm, kh$uid, sep = "\r") %in% keep, ]
  if (!nrow(kh)) return(data.frame(empty = character(0)))
  day <- paste0("day", kh$horizon); bin <- paste0("bin:", kus_bin_of(kh$horizon, kus_interval_of(kh$design_id)))
  x <- rbind(cbind(kh, reading = day), cbind(kh, reading = bin))
  out <- do.call(rbind, lapply(split(x, list(x$set, x$arm, x$reading, x$version, x$nodes), drop = TRUE), function(y) {
    key <- paste("UA|2A|Kh", y$set[1L], y$arm[1L], y$reading[1L], y$version[1L], y$nodes[1L], sep = "|")
    a <- kub_med(y$base, y$Kh, key, n_boot); ok <- !y$few
    med <- function(v) { k <- is.finite(v); if (any(k)) stats::median(as.numeric(tapply(v[k], y$base[k], mean))) else NA_real_ }
    ra <- if (any(ok)) tapply(y$Kh[ok], y$base[ok], mean) / tapply(y$Kh_eq[ok], y$base[ok], mean) else NA_real_
    data.frame(set = y$set[1L], arm = y$arm[1L], reading = y$reading[1L], version = y$version[1L], nodes = y$nodes[1L], n_units = a$n_units, n_base = a$n_base, n_units_few = sum(y$few),
               Kh = a$value, Kh_lo = a$lo, Kh_hi = a$hi, Kh_eq = med(y$Kh_eq), ratio = stats::median(ra), C = med(y$C), n_nofinite = sum(y$n_nofinite), stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out
}

# The levels of spec part 4: per base the mean over its data sets, then the median over bases, by set and design.
kub_levels_table <- function(recs) {
  x <- do.call(rbind, lapply(recs, function(r) cbind(set = r$pilot_set, base = as.character(r$base_seed), design_id = r$design_id, r$levels, stringsAsFactors = FALSE)))
  qs <- setdiff(names(x), c("set", "base", "design_id"))
  keys <- unique(x[, c("set", "design_id")])
  keys <- keys[order(keys$set, keys$design_id, method = "radix"), ]
  out <- do.call(rbind, lapply(seq_len(nrow(keys)), function(i) {
    y <- x[x$set == keys$set[i] & x$design_id == keys$design_id[i], ]
    do.call(rbind, lapply(qs, function(q) {
      ok <- is.finite(y[[q]])
      data.frame(set = keys$set[i], design_id = keys$design_id[i], quantity = q, n_data_sets = sum(ok), n_base = length(unique(y$base[ok])),
                 value = if (any(ok)) stats::median(as.numeric(tapply(y[[q]][ok], y$base[ok], mean))) else NA_real_, stringsAsFactors = FALSE)
    }))
  }))
  rownames(out) <- NULL
  out
}
# For each arm, the data sets whose map holds a node outside the target's U.
kub_map_out_lines <- function(state) {
  x <- state[!is.na(state$n_map_out) & state$n_map_out > 0, , drop = FALSE]
  if (!nrow(x)) return("none")
  vapply(sort(unique(x$arm), method = "radix"), function(a) {
    d <- sort(unique(x$dataset_id[x$arm == a]), method = "radix")
    sprintf("%s: %d data set(s): %s", a, length(d), paste(d, collapse = ", "))
  }, "")
}
# The counts of the records by set, arm, engine, status and message, with the map nodes outside U summed.
kub_counts <- function(state) {
  state$status <- ifelse(!state$completed, "absent", ifelse(is.na(state$run_status), "no status", state$run_status))
  state$message <- ifelse(is.na(state$message), "", state$message)
  by <- c("set", "arm", "engine", "status", "message")
  g <- do.call(paste, c(state[by], sep = "\r"))
  out <- do.call(rbind, lapply(split(state, factor(g, unique(g))), function(x) cbind(x[1L, by], n = nrow(x), n_map_out = sum(x$n_map_out, na.rm = TRUE))))
  rownames(out) <- NULL
  out
}

# ---- V2 (log score and W1) and V3 (spec 5.4) ---------------------------------------------------------------------------------------------------

# The counts of V2 for the log score and W1 on the timing data sets: q5 = the first five runs, q20 = the 20 runs, and DET, matched days with all three. Two definitions of the per-data-set
# distance: `days` = mean over days of |x - DET|; `mean` = |mean over days of (x - DET)|. Closer: q20's distance below q5's. No decision hangs on it.
kub_v2_ls_w1 <- function(W) {
  out <- list()
  ids <- sort(unique(W$dataset_id[W$timing == "yes"]), method = "radix")
  for (map in KUB$v2_maps) for (q in c("ls", "w1")) {
    d <- lapply(ids, function(i) {
      y <- W[W$dataset_id == i & W$arm == map & W$valid, , drop = FALSE]
      get <- function(e) { z <- y[y$engine == e, , drop = FALSE]; stats::setNames(z[[q]], as.character(z$horizon)) }
      a <- get("abm20first5"); b <- get("abm20"); det <- get("det")
      h <- Reduce(intersect, list(names(a)[is.finite(a)], names(b)[is.finite(b)], names(det)[is.finite(det)]))
      if (!length(h)) return(NULL)
      x5 <- unname(a[h] - det[h]); x20 <- unname(b[h] - det[h])
      data.frame(days = mean(abs(x20)) < mean(abs(x5)), mean = abs(mean(x20)) < abs(mean(x5)))
    })
    d <- do.call(rbind, d)
    for (def in c("days", "mean")) out[[length(out) + 1L]] <- data.frame(map = map, quantity = if (q == "ls") "log score" else "W1", distance = def, n_data_sets = length(ids),
      n_complete = if (is.null(d)) 0L else nrow(d), n_closer = if (is.null(d)) 0L else sum(d[[def]]), stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}

# Whether V2 lets the DET comparisons of each level be used. `v2`: the V2 summary (map, outcome); `explained`: a written explanation is given.
kub_v2_levels <- function(v2, explained = character(0)) {
  ok <- function(map) {
    o <- v2$outcome[v2$map == map]
    if (length(o) != 1L) kua2_defect("the V2 summary names no single outcome of a map")
    identical(o, "passed") || (map %in% explained && startsWith(o, "passed once the cause is explained"))
  }
  c(mean_g0 = ok("K0"), mean_model = ok("K0m"))
}
kub_level_of <- function(arm) if (arm == "K0" || endsWith(arm, "-g0")) "mean_g0" else "mean_model"

# V3: wherever the 5-run interval of a comparison leaves out 0, DET must give the same sign. `steps`: data.frame(arm, ref); `abm(set, a, b)` and `det(set, a, b)`: comparison rows.
kub_v3 <- function(steps, abm, det, levels) {
  rows <- do.call(rbind, lapply(seq_len(nrow(steps)), function(i) {
    a <- steps$arm[i]; b <- steps$ref[i]
    used <- levels[[kub_level_of(a)]] && levels[[kub_level_of(b)]]
    do.call(rbind, lapply(KUB$main_sets, function(s) {
      x <- abm(s, a, b); y <- det(s, a, b)
      side <- if (isTRUE(x$lo > 0)) 1 else if (isTRUE(x$hi < 0)) -1 else 0
      res <- if (!used) "not used (V2 at a level of the comparison)" else if (!isTRUE(is.finite(x$lo))) "no interval" else if (side == 0) "interval holds 0" else
             if (!isTRUE(is.finite(y$D))) "no DET value" else if (sign(y$D) == side) "same sign" else "other sign"
      data.frame(arm = a, ref = b, set = s, abm_D = x$D, abm_lo = x$lo, abm_hi = x$hi, det_D = y$D, result = res, stringsAsFactors = FALSE)
    }))
  }))
  verdict <- if (!levels[["mean_model"]]) "not read: V2 did not pass for K0m, DET stands beside" else if (any(rows$result == "other sign")) "failed" else
             if (any(rows$result == "no DET value")) "not read: a comparison has no DET value" else if (any(rows$result == "same sign")) "passed" else "not tested"
  list(table = rows, verdict = verdict)
}

# ---- the checks before a record is read ----------------------------------------------------------------------------------------------------------

kub_score_gates <- function(study, pilot_sha, det_lib_sha, f1c) {
  kub_gate(study, KUB$spec_gate, KUA2$spec_sha256, "the spec gate")
  lf <- file.path(study, KUB$list)
  if (!file.exists(lf)) kua2_defect("refused: the code list is missing")
  sha <- kn_run2_sha256(lf)
  kub_gate(study, KUB$code_gate, sha, "the code gate")
  kub_check_list(study, kub_code_files("score"), KUB$list, sha)
  kub_gate(study, KUB$det2_gate, det_lib_sha, "the gate of the second implementation")
  l <- kub_gate(study, KUB$g1_gate, paste0("f1c=", f1c), "the G1 gate")
  if (!identical(l[grepl("^f1c=", l)], paste0("f1c=", f1c))) kua2_defect(paste("refused: the G1 gate does not hold the one line f1c=", f1c, sep = ""))
  g <- kus_pilot_gate(study, file.path(study, KUB$pilot_gate), pilot_sha)
  if (!g$ok) kua2_defect(paste("refused:", g$reason))
  c(spec = kn_run2_sha256(file.path(study, KUB$spec_gate)), code = kn_run2_sha256(file.path(study, KUB$code_gate)), det2 = kn_run2_sha256(file.path(study, KUB$det2_gate)),
    g1 = kn_run2_sha256(file.path(study, KUB$g1_gate)), pilot = kn_run2_sha256(file.path(study, KUB$pilot_gate)), code_list = sha)
}
kub_read_checks <- function(root) {
  f1 <- file.path(root, "det_checks", "V1", "v1_summary.tsv"); f2 <- file.path(root, "det_checks", "V2", "v2_summary.tsv")
  for (f in c(f1, f2)) if (!file.exists(f)) kua2_missing(paste("refused: a DET check is missing:", f))
  v1 <- kl2g_read_plain(f1)
  if (!nrow(v1) || !all(as.character(v1$pass) == "TRUE")) kua2_defect("refused: V1 did not pass (stop rule of spec 8)")
  det_lib <- unique(as.character(v1$det_lib_sha256))
  if (!("det_lib_sha256" %in% names(v1)) || length(det_lib) != 1L || is.na(det_lib) || !nzchar(det_lib)) kua2_defect("refused: the V1 summary names no single DET library")
  list(v1 = v1, v2 = kl2g_read_plain(f2), det_lib = det_lib, sha = c(v1 = kn_run2_sha256(f1), v2 = kn_run2_sha256(f2)))
}

# The planned records of the units table: one row per data set and member, with the file.
kub_planned <- function(study, root, units, f1c, gap_root, s1_root) {
  do.call(rbind, lapply(seq_len(nrow(units)), function(i) {
    row <- as.list(units[i, ])
    m <- kub_members(row$pilot_set, row$t_done == "yes", row$timing == "yes")
    if (!f1c) m <- m[!(m$arm %in% KUB$f1c_arms), ]
    data.frame(dataset_id = row$dataset_id, set = row$pilot_set, arm = m$arm, engine = m$engine, source = m$source,
               file = vapply(seq_len(nrow(m)), function(j) kub_member_file(m$arm[j], m$engine[j], m$source[j], row, root, gap_root, s1_root, study), ""), stringsAsFactors = FALSE)
  }))
}

# The unit records are of this table and code, and their inputs are unchanged.
kub_tie <- function(recs, units, planned, ctx) {
  for (i in seq_len(nrow(units))) {
    r <- recs[[i]]; d <- units$dataset_id[i]
    if (!identical(r$format, KUB$format_units) || !identical(as.character(r$dataset_id), as.character(d))) kua2_defect(paste("a unit record is not the one of its place:", d))
    if (!identical(r$code_hash, ctx$code_hash)) kua2_defect(paste("a unit record was made with another code version:", d))
    if (!identical(r$manifest_sha, ctx$manifest_sha)) kua2_defect(paste("a unit record was made from another manifest of the tables:", d))
    if (!identical(unname(r$inputs[["stored_units"]]), as.character(units$unit_sha[i]))) kua2_defect(paste("a unit record was made from another stored unit record:", d))
    p <- planned[planned$dataset_id == d, ]
    b <- kua2_bundle_file(ctx$root, units$rate_id[i], d)
    sha_of <- function(f) kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "result_sha256")
    if (!identical(unname(r$inputs[["bundle"]]), sha_of(b))) kua2_defect(paste("a bundle changed after its unit record:", d))
    for (j in seq_len(nrow(p))) {
      key <- paste(p$arm[j], p$engine[j], sep = "@")
      there <- file.exists(paste0(p$file[j], ".run.tsv")) && file.exists(p$file[j])
      used <- key %in% names(r$inputs)
      if (there != used) kua2_defect(sprintf("the unit record of %s and the records of %s do not agree: run the unit step again in a new tag", d, key))
      if (used && !identical(unname(r$inputs[[key]]), sha_of(p$file[j]))) kua2_defect(sprintf("the record of %s of %s changed after its unit record", key, d))
    }
  }
  invisible(TRUE)
}

# ---- the run ---------------------------------------------------------------------------------------------------------------------------------

kub_score <- function(study, root, tag, rung_s, f1c, v2_cause = NULL, outcomes = NULL, tao = NULL, cells_file = NULL, n_boot = KUS$n_boot) {
  if (!identical(rung_s, "next")) kua2_defect("refused: --rung-s-after-failure next is required (the reading confirmed in log/gate_ua_s2a_spec.txt; 'end' is not accepted, and there is no default)")
  if (is.null(f1c) || !(f1c %in% c("yes", "no"))) kua2_defect("refused: --f1c yes|no is required (told at G1)")
  f1c_word <- f1c
  f1c <- f1c == "yes"
  # a given file that is absent or empty is a mistake, not an absent file: the scorer runs once
  given <- list(`--v2-cause` = v2_cause, `--outcomes` = outcomes, `--tao-decision` = tao, `--cells` = if (is.null(cells_file)) NULL else kl2g_abs(cells_file, study))
  given <- given[!vapply(given, is.null, NA)]
  for (n in names(given)) if (!(file.exists(given[[n]]) && !dir.exists(given[[n]]) && any(nzchar(trimws(readLines(given[[n]], warn = FALSE))))))
    kua2_defect(sprintf("refused: the file of %s is absent or holds no text: %s", n, given[[n]]))
  root <- kub_root(study, root)
  if (!grepl("^u[0-9]+$", tag)) kua2_defect("--tag must be u followed by digits")
  out <- file.path(root, "score"); tmp <- paste0(out, ".partial"); v3dir <- file.path(root, "det_checks", "V3")
  if (file.exists(out) || file.exists(tmp) || file.exists(v3dir)) kua2_defect("refused: the scorer runs once; score/ (or an unfinished score.partial) or det_checks/V3 exists in this label")
  m <- kub_manifest(root)
  checks <- kub_read_checks(root)
  gates <- kub_score_gates(study, kub_man_value(m, "pilot", "sha256"), checks$det_lib, f1c_word)
  units <- kub_man_table(root, "tasks_ua_s2a_units.tsv")
  if (as.character(nrow(units)) == "0") kua2_defect("the units table is empty")
  ctx <- list(root = root, code_hash = kub_code_hash(study, "units"), manifest_sha = kn_run2_sha256(file.path(root, "tables", KUB$manifest)))
  ufiles <- vapply(seq_len(nrow(units)), function(i) kub_units_file(root, tag, units$rate_id[i], units$dataset_id[i]), "")
  gone <- ufiles[!(file.exists(ufiles) & file.exists(paste0(ufiles, ".run.tsv")))]
  if (length(gone)) kua2_missing(sprintf("refused before any record is read: %d of %d unit records are absent (first: %s)", length(gone), length(ufiles), gone[1L]))
  planned <- kub_planned(study, root, units, f1c, kub_man_value(m, "gap_root"), kub_man_value(m, "s1_root"))
  there <- file.exists(planned$file) & file.exists(paste0(planned$file, ".run.tsv"))
  declared <- rep(FALSE, nrow(planned))
  if (!is.null(outcomes)) {
    o <- kl2g_read_plain(outcomes)
    if (!all(c("dataset_id", "arm", "engine", "outcome") %in% names(o))) kua2_defect("the outcomes file needs dataset_id, arm, engine, outcome")
    declared <- paste(planned$dataset_id, planned$arm, planned$engine) %in% paste(o$dataset_id, o$arm, o$engine)
    if (any(declared & there)) kua2_defect("the outcomes file names a record that is there")
  }
  if (any(!there & !declared)) {
    x <- planned[!there & !declared, ]
    cat("## planned records that are absent and not declared, by set, arm, engine\n")
    z <- as.data.frame(table(x$set, x$arm, x$engine), stringsAsFactors = FALSE); names(z) <- c("set", "arm", "engine", "n")
    print(z[z$n > 0, ], row.names = FALSE)
    kua2_missing(sprintf("refused before any record is read: %d planned records are absent", nrow(x)))
  }
  recs <- lapply(seq_along(ufiles), function(i) kua2_read_done(ufiles[i])$rec)
  kub_tie(recs, units, planned, ctx)
  # one DET library for every DET record, the one V1 judged (spec 8: built once, loaded by hash)
  det <- unique(unlist(lapply(recs, function(r) r$det_lib), use.names = FALSE))
  if (length(det) > 1L) kua2_defect("the DET records were made with more than one DET library")
  if (length(det) && !identical(as.character(det), checks$det_lib)) kua2_defect("the DET records were not made with the DET library that V1 judged")

  # failures of the planned new and stored runs: not completed, or a run status that is neither ok nor partial
  state <- do.call(rbind, lapply(recs, function(r) cbind(dataset_id = r$dataset_id, set = r$pilot_set, r$state)))
  st <- state[paste(state$dataset_id, state$arm, state$engine) %in% paste(planned$dataset_id, planned$arm, planned$engine), ]
  st$failed <- !(st$completed %in% TRUE & st$run_status %in% c("ok", "partial"))
  fails <- do.call(rbind, lapply(split(st, list(st$arm, st$engine), drop = TRUE), function(x)
    data.frame(arm = x$arm[1L], engine = x$engine[1L], n_planned = nrow(x), n_failed = sum(x$failed), n_not_positive = sum(x$failed & x$message %in% KUA2$not_positive),
               n_other_failure = sum(x$failed & !(x$message %in% KUA2$not_positive)), above_5pct = if (100 * sum(x$failed) > KUB$max_fail_percent * nrow(x)) "yes" else "no",
               stringsAsFactors = FALSE)))
  rownames(fails) <- NULL
  if (any(fails$above_5pct == "yes")) {
    cat("## failures above 5% (arm, engine, planned, failed, of them mean level not positive, other)\n"); print(fails[fails$above_5pct == "yes", 1:6], row.names = FALSE)
    if (is.null(tao) || !file.exists(tao)) kua2_defect("refused: more than 5% failures of an arm (stop rule of spec 8); Tao's decision file is needed")
  }

  cells <- NULL
  if (any(vapply(recs, function(r) is.null(r$truth_valid) || anyNA(r$truth_valid), NA))) {
    cf <- kl2g_abs(cells_file %||% KL2G$truth_cells, study)
    if (!identical(kn_run2_sha256(cf), KL2G$truth_cells_sha256)) kua2_defect("the cells file is not the one of the earlier scorers (sha256)")
    cells <- kl2g_read_plain(cf)
  }
  W <- kub_frame(recs, cells)
  if (!f1c) W <- W[!(W$arm %in% KUB$f1c_arms), ]
  sets <- unname(KUS$pilot_sets)
  arm_order <- names(KUA2$arms)
  cache <- ka4s_new_cache()

  # the tables of the four sets and both engines
  ls_t <- list(); diff_t <- list(); fig <- list(); fig_day <- list(); w1 <- list(); major <- list(); start <- list(); lost <- list(); design <- list(); bins <- list()
  add <- function(l, x) { l[[length(l) + 1L]] <- x; l }
  for (s in sets) for (e in KUB$engines) {
    arms <- arm_order[arm_order %in% W$arm[W$set == s & W$engine == e]]
    for (a in arms) {
      h <- data.frame(set = s, engine = e, arm = a, stringsAsFactors = FALSE)
      x <- kub_common(W, s, e, kub_refs_of(a, "K0"))[[a]]
      key <- kub_key(s, e, a)
      ls_t <- add(ls_t, cbind(h, kub_med(x$base, x$ls, key, n_boot)))
      w1 <- add(w1, cbind(h, kub_med(x$base, x$w1, paste0(key, "|w1"), n_boot)))
      start <- add(start, cbind(h, kub_med(x$base, x$start_share, paste0(key, "|start"), n_boot)))
      if (e == "det") for (hz in sort(unique(x$horizon))) {
        y <- kub_arm(W, s, e, a); y <- y[y$horizon == hz, ]
        lost <- add(lost, cbind(h, horizon = hz, kub_med(y$base, y$lost, paste0(key, "|lost|", hz), n_boot)))
      }
      for (b in unique(c(KUB$ref_arms, if (startsWith(a, "F1")) "K0m"))) {
        if (a == b) next
        diff_t <- add(diff_t, kub_compare(W, s, e, a, b, n_boot, cache))
        if (b != "T") { f <- kub_fig2d(W, s, e, a, b, n_boot); fig <- add(fig, f$row); if (!is.null(f$by_day)) fig_day <- add(fig_day, f$by_day) }
        p <- kub_major_pair(W, s, e, a, b)
        major <- add(major, data.frame(set = s, engine = e, arm = a, ref = b, n_units = p$n_units, n_base = p$n_base, arm_median = p$a, ref_median = p$b, ratio = p$a / p$b,
                                       n_data_sets_without_major = p$n_no_major, stringsAsFactors = FALSE))
      }
      if (a != "K0") {
        z <- kub_common(W, s, e, kub_refs_of(a, "K0"))
        d <- z[[a]]; d$d <- z[[a]]$ls - z[["K0"]]$ls
        bin <- if (nrow(d)) kus_bin_of(d$horizon, kus_interval_of(d$design_id)) else character(0)
        for (g in sort(unique(d$design_id), method = "radix")) design <- add(design, cbind(h, ref = "K0", design_id = g, kub_med(d$base[d$design_id == g], d$d[d$design_id == g], paste0(key, "|", g), n_boot)))
        for (g in intersect(KUS_BINS, bin)) bins <- add(bins, cbind(h, bin = g, kub_med(d$base[bin == g], d$d[bin == g], paste0(key, "|", g), n_boot)))
      }
    }
  }
  # beside the design rows against K0: the neutral arms at K0's level against N
  for (s in sets) for (e in KUB$engines) for (a in intersect(c("N-g0", "N-gm"), W$arm[W$set == s & W$engine == e])) {
    z <- kub_common(W, s, e, kub_refs_of(a, "N"))
    d <- z[[a]]; d$d <- z[[a]]$ls - z[["N"]]$ls
    for (g in sort(unique(d$design_id), method = "radix")) design <- add(design, cbind(data.frame(set = s, engine = e, arm = a, ref = "N", design_id = g, stringsAsFactors = FALSE),
                                                                        kub_med(d$base[d$design_id == g], d$d[d$design_id == g], paste0(kub_key(s, e, a, "N"), "|", g), n_boot)))
  }
  bind <- function(l) if (length(l)) { x <- do.call(rbind, l); rownames(x) <- NULL; x } else data.frame(empty = character(0))

  # K_h
  # K_h
  kh_t <- kub_kh_table(recs, W, n_boot)

  # the ladder
  options <- if (f1c) KUB$ladder_s else setdiff(KUB$ladder_s, "F1c-m")
  words <- function(a, b) vapply(KUB$main_sets, function(s) kub_compare(W, s, "abm5", a, b, n_boot, cache)$word, "")
  guard_cache <- new.env(parent = emptyenv())
  guards <- function(a, b) { k <- paste(a, b); if (is.null(guard_cache[[k]])) guard_cache[[k]] <- kub_guardrails(W, a, b, n_boot); guard_cache[[k]] }
  lad <- kub_ladder(words, guards, rung_s, options)
  for (a in options) guards(a, "K0")
  g_t <- bind(lapply(sort(ls(guard_cache), method = "radix"), function(k) guard_cache[[k]]))

  # V3 and the counts of V2 for the log score and W1
  cause <- if (is.null(v2_cause)) character(0) else readLines(v2_cause, warn = FALSE)
  explained <- KUB$v2_maps[vapply(KUB$v2_maps, function(k) any(startsWith(cause, paste0(k, ":"))), NA)]
  levels <- kub_v2_levels(checks$v2, explained)
  tested <- lad$table[lad$table$rung %in% c("L", "S"), ]
  steps <- unique(data.frame(arm = tested$option, ref = tested$against, stringsAsFactors = FALSE))
  v3 <- kub_v3(steps, function(s, a, b) kub_compare(W, s, "abm5", a, b, n_boot, cache), function(s, a, b) kub_compare(W, s, "det", a, b, n_boot, cache), levels)
  v2n <- kub_v2_ls_w1(W)
  counts <- kub_counts(state)

  # written into score.partial, then renamed
  dir.create(file.path(tmp, "kh"), recursive = TRUE, showWarnings = FALSE)
  files <- list(ua_ls = bind(ls_t), ua_diff = bind(diff_t), ua_fig2d = bind(fig), ua_fig2d_by_day = bind(fig_day), ua_w1 = bind(w1), ua_per_major = bind(major), ua_start_share = bind(start),
                ua_lost = bind(lost), ua_beside_design = bind(design), ua_beside_bins = bind(bins), ua_guardrails = g_t, ua_ladder = lad$table, ua_v2_ls_w1 = v2n, ua_v3 = v3$table,
                ua_counts = counts, ua_failures = fails, ua_levels = kub_levels_table(recs), `kh/ua_kh` = kh_t)
  for (n in names(files)) { f <- file.path(tmp, paste0(n, ".tsv")); kua2_assert_out(f, root); kn_run2_write_tsv(files[[n]], f) }
  sheet <- c("UA stage 2A-1: scoring", sprintf("data sets %d; rung S after a failed option: %s; F1c entered: %s", nrow(units), rung_s, if (f1c) "yes" else "no"),
             "", "## ladder", sprintf("%s %s against %s: %s / %s; %s", lad$table$rung, lad$table$option, lad$table$against, lad$table$word_pool3, lad$table$word_stageC_old, lad$table$decision),
             sprintf("configuration after rung S: %s", if (is.na(lad$current)) "not set (reversal)" else lad$current), "", "## told to Tao", if (length(lad$told)) lad$told else "none",
             "", sprintf("V2 usable for DET: mean_g0 %s, mean_model %s", levels[["mean_g0"]], levels[["mean_model"]]), sprintf("V3: %s", v3$verdict),
             "", "## failures (planned, failed, of them mean level not positive, other)",
             if (any(fails$n_failed > 0)) with(fails[fails$n_failed > 0, ], sprintf("%s %s: %d, %d, %d, %d", arm, engine, n_planned, n_failed, n_not_positive, n_other_failure)) else "none",
             "", "## map nodes outside the target's U (data sets per arm)", kub_map_out_lines(state),
             "", "## files given", if (length(given)) sprintf("%s %s %s", names(given), unlist(given), vapply(unlist(given), kn_run2_sha256, "")) else "none",
             "", "## hashes", sprintf("code hash %s", kub_code_hash(study, "score")), sprintf("unit code hash %s", ctx$code_hash), sprintf("spec sha256 %s", KUA2$spec_sha256),
             sprintf("manifest of the tables %s", ctx$manifest_sha), sprintf("gate %s %s", names(gates), gates), sprintf("check %s %s", names(checks$sha), checks$sha))
  writeLines(sheet, file.path(tmp, "ua_sheet.txt"))
  written <- c(paste0(names(files), ".tsv"), "ua_sheet.txt")
  kn_run2_write_tsv(data.frame(role = c(rep("output", length(written)), rep("unit_record", length(ufiles)), "code_hash"),
                               file = c(written, substring(ufiles, nchar(root) + 2L), "-"),
                               sha256 = c(vapply(file.path(tmp, written), kn_run2_sha256, ""), vapply(ufiles, kn_run2_sha256, ""), kub_code_hash(study, "score")), stringsAsFactors = FALSE),
                    file.path(tmp, "ua_manifest.tsv"))
  if (!file.rename(tmp, out)) kua2_defect("score.partial could not be renamed")
  dir.create(v3dir, recursive = TRUE, showWarnings = FALSE)
  kn_run2_write_tsv(cbind(v3$table, verdict = v3$verdict), file.path(v3dir, "v3_summary.tsv"))
  cat(sprintf("scored %d data sets; %d tables in %s\n", nrow(units), length(files), out))
  cat(sprintf("V3: %s\n", v3$verdict))
  invisible(list(ladder = lad, v3 = v3, out = out))
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_s2a_score_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  source(file.path(KN_STUDY, "R", "kn_ua_s2a_b_lib_Ver2.R"))
  kub_load(KN_STUDY)
  sys.source(file.path(KN_STUDY, "R", "kn_ua_s2a_units_Ver2.R"), globalenv())
  args <- commandArgs(trailingOnly = TRUE)
  if (identical(args, "--code-hash")) { cat(kub_code_hash(KN_STUDY, "score"), "\n", sep = ""); quit(status = 0L) }
  opt <- function(k) { i <- match(k, args); if (is.na(i)) return(NULL); if (i == length(args)) stop("missing value of ", k, call. = FALSE); args[[i + 1L]] }
  known <- c("--root", "--tag", "--rung-s-after-failure", "--f1c", "--v2-cause", "--outcomes", "--tao-decision", "--cells")
  if (length(args) %% 2L || !all(args[seq(1L, max(length(args), 1L), by = 2L)] %in% known) || is.null(opt("--root")) || is.null(opt("--tag")))
    stop("usage: kn_ua_s2a_score_Ver2.R --root ROOT --tag uN --rung-s-after-failure next --f1c yes|no [--v2-cause FILE] [--outcomes FILE] [--tao-decision FILE] [--cells FILE]", call. = FALSE)
  absp <- function(x) if (is.null(x)) NULL else kl2g_abs(x, KN_STUDY)
  r <- tryCatch({
    root <- kub_root(KN_STUDY, opt("--root"))
    kub_guard_on(KN_STUDY)
    kn_split_guard_start()                                   # the split guard is on before the first record is read
    kub_score(KN_STUDY, root, opt("--tag"), opt("--rung-s-after-failure"), opt("--f1c"), v2_cause = absp(opt("--v2-cause")), outcomes = absp(opt("--outcomes")),
              tao = absp(opt("--tao-decision")), cells_file = opt("--cells"))
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_s2a_score_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
