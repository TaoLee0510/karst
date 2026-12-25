# kn_d5_analysis_lib.R -- the pure parts of the L2 calibration (design/D5_L2.md 7.1 to 7.4) and of the modes check
# (8.2): rules on data frames in memory, no file read or written (step D6 of karst_next, PLAN_Ver6 11.4 step 2.3b).
# The readers are R/kn_d5_calibration.R and R/kn_d5_modes_analyse.R; R/tests/test_kn_d5.R tests these functions on
# constructed rows.
#
# Calibration rows (one per data set, arm and form; kn_d5_cal_rows of R/kn_d5_calibration.R makes them) have the columns
#   dataset_id, form ("S" or "T"), variant, nu (T), arm ("default", "oracle", "both"), rate_id, interval_days, depth,
#   generator, group, default_status ("ok", "error" or NA when E2's record is missing), status (the L2 record: "ok", "error"
#   or NA when missing), T1 (S), n_released (T).
# A data set whose default fit has a recorded error is out of every count (note 7.1). A task that ends with an error where the
# default fit is "ok" counts as a move or a release (T1 = +Inf). A missing record (default or L2) is "missing": a full
# analysis needs none.

KD5A <- list(
  version = "D6 analysis Ver1",
  target_c1 = 0.02, target_c2 = 0.05,
  tau_floor = 14.006, tau_step = 0.1,
  nu_grid = c(5, 7, 10),
  intervals = c(11, 26, 70),
  main_rates = c("lit1", "lit2", "lit3", "lit4"),
  # planned data sets per cell (note 7.2, 7.1): C1 300, C1r 120; C2 the null set by rate level
  planned_c1 = 300L, planned_c1r = 120L, planned_c2 = c(lit1 = 234L, lit2 = 225L, lit3 = 198L, lit4 = 243L, r1 = 360L),
  # modes (note 8.2): the two limits, the engine failures above which a comparison is not evaluable
  modes_limit_peaks = 0.03, modes_limit_flat = 0.05, modes_max_failures = 14L
)

# The event of an L2-T row: TRUE (a release), FALSE, or NA (out: a default error; or missing). A task that failed where the
# default is ok counts as a release.
kn_d5_cal_event <- function(x) {
  ev <- rep(NA, nrow(x))
  inn <- x$default_status %in% "ok" & x$status %in% c("ok", "error")
  ev[inn & x$status == "error"] <- TRUE
  ok <- inn & x$status == "ok"
  ev[ok] <- x$n_released[ok] > 0
  ev
}
# T1 of an L2-S row for the rule: +Inf for a task that failed where the default is ok; NA when out or missing.
kn_d5_cal_T1 <- function(x) {
  out <- rep(NA_real_, nrow(x))
  inn <- x$default_status %in% "ok" & x$status %in% c("ok", "error")
  out[inn & x$status == "error"] <- Inf
  ok <- inn & x$status == "ok"
  out[ok] <- as.numeric(x$T1[ok])
  out
}

# The cells of note 7.2 for the rows `x` of one form: a data frame of cell, arm, rate_id, interval_days, target, n_planned
# and the row indices (`rows`, a list). C1: interval x arm over lit1-4 (6); C1r: r1 by interval (3); C2: rate level x arm (9).
kn_d5_cal_cells <- function(x, main_rates = KD5A$main_rates) {
  cells <- list()
  add <- function(cell, arm, rate, iv, target, planned, idx) cells[[length(cells) + 1L]] <<- list(cell = cell, arm = arm, rate_id = rate, interval_days = iv,
                                                                                                  target = target, n_planned = planned, rows = idx)
  main <- x$rate_id %in% main_rates
  for (arm in c("default", "oracle")) for (iv in KD5A$intervals)
    add("C1", arm, paste(main_rates, collapse = "+"), iv, KD5A$target_c1, if (identical(main_rates, KD5A$main_rates)) KD5A$planned_c1 else NA_integer_,
        which(main & x$arm == arm & x$interval_days == iv))
  for (iv in KD5A$intervals) add("C1r", "both", "r1", iv, KD5A$target_c1, KD5A$planned_c1r, which(x$rate_id == "r1" & x$interval_days == iv))
  for (rate in main_rates) for (arm in c("default", "oracle"))
    add("C2", arm, rate, NA_real_, KD5A$target_c2, KD5A$planned_c2[[rate]], which(x$rate_id == rate & x$arm == arm))
  add("C2", "both", "r1", NA_real_, KD5A$target_c2, KD5A$planned_c2[["r1"]], which(x$rate_id == "r1"))
  cells
}

# The (a + 1)-th largest of `v` (a + 1 <= length(v)); NA when there are fewer.
kn_d5_kth_largest <- function(v, k) { v <- sort(v, decreasing = TRUE); if (length(v) >= k) v[[k]] else NA_real_ }

# The smallest multiple of 0.1 (k / 10, a double that reads as the decimal) that is not below `raw` (fix round 1, F5 d: a
# rounding of raw * 10 could fall below raw when raw lies a few 1e-11 above a multiple of 0.1, so that the cell holding raw
# had a + 1 moves at the frozen tau). Compared as doubles, k / 10 >= raw, so every T1 of a cell's (a + 1) largest is <= tau.
kn_d5_round_up <- function(raw) {
  if (!is.finite(raw)) return(Inf)
  steps <- round(1 / KD5A$tau_step)
  k <- floor(raw * steps) - 1
  while (k / steps < raw) k <- k + 1
  k / steps
}

# L2-S (note 7.2, 7.3): per cell n (evaluable rows), a = floor(target n), the (a + 1)-th largest T1 (tau_cell), the missing
# rows; tau = max(14.006, every tau_cell), rounded up to a multiple of 0.1; +Inf when a cell has more failed tasks than a
# ("not calibratable"); and the moves (T1 > tau) per cell at tau. `main_rates`: the rates of the C1 and C2 cells
# (without lit4 for the value beside).
kn_d5_cal_tau <- function(x, main_rates = KD5A$main_rates) {
  x <- x[x$form == "S", , drop = FALSE]
  t1 <- kn_d5_cal_T1(x)
  cells <- kn_d5_cal_cells(x, main_rates)
  tab <- do.call(rbind, lapply(cells, function(c) {
    v <- t1[c$rows]; e <- v[!is.na(v)]
    n <- length(e); a <- floor(c$target * n + 1e-9)
    data.frame(cell = c$cell, arm = c$arm, rate_id = c$rate_id, interval_days = c$interval_days, target = c$target, n_planned = c$n_planned,
               n_rows = length(c$rows), n = n, a = a, missing = sum(is.na(x$status[c$rows]) | is.na(x$default_status[c$rows])),
               default_error = sum(x$default_status[c$rows] %in% "error"), failed = sum(is.infinite(e)),
               tau_cell = if (n) kn_d5_kth_largest(e, a + 1L) else NA_real_, stringsAsFactors = FALSE)
  }))
  raw <- max(c(KD5A$tau_floor, tab$tau_cell), na.rm = TRUE)
  tau <- kn_d5_round_up(raw)
  tab$count <- vapply(cells, function(c) { v <- t1[c$rows]; sum(v[!is.na(v)] > tau) }, 0)
  tab$meets <- tab$count <= tab$a
  # fix round 1 (F5 c): a cell without an evaluable data set cannot show the target; it is named here and the freeze refuses it
  list(tau = tau, raw = raw, status = if (is.finite(tau)) "calibrated" else "not calibratable", cells = tab, empty_cells = sum(tab$n == 0L))
}

# L2-T (note 7.2, 7.3): per nu and cell n, a and the releases; nu = the smallest grid value such that it and every larger
# grid value meet the target in every cell; NA ("not calibratable") when none does.
kn_d5_cal_nu <- function(x, grid = KD5A$nu_grid, main_rates = KD5A$main_rates) {
  tabs <- lapply(grid, function(nu) {
    y <- x[x$form == "T" & x$nu == nu, , drop = FALSE]
    ev <- kn_d5_cal_event(y)
    cells <- kn_d5_cal_cells(y, main_rates)
    do.call(rbind, lapply(cells, function(c) {
      e <- ev[c$rows]; e <- e[!is.na(e)]; n <- length(e); a <- floor(c$target * n + 1e-9)
      data.frame(nu = nu, cell = c$cell, arm = c$arm, rate_id = c$rate_id, interval_days = c$interval_days, target = c$target,
                 n_planned = c$n_planned, n_rows = length(c$rows), n = n, a = a,
                 missing = sum(is.na(y$status[c$rows]) | is.na(y$default_status[c$rows])), default_error = sum(y$default_status[c$rows] %in% "error"),
                 failed = sum(y$status[c$rows] %in% "error" & y$default_status[c$rows] %in% "ok"), count = sum(e), stringsAsFactors = FALSE)
    }))
  })
  tab <- do.call(rbind, tabs)
  tab$meets <- tab$count <= tab$a
  meets <- vapply(grid, function(nu) all(tab$meets[tab$nu == nu]), NA)
  chosen <- NA_real_
  for (i in seq_along(grid)) if (all(meets[i:length(grid)])) { chosen <- grid[[i]]; break }
  list(nu = chosen, status = if (is.na(chosen)) "not calibratable" else "calibrated", meets = stats::setNames(meets, grid), cells = tab,
       empty_cells = sum(tab$n == 0L))
}

# Beside (note 7.4): moves at tau (S) and releases at each nu (T) by one column of the rows (depth, generator, group,
# interval, rate), over the evaluable rows.
kn_d5_cal_by <- function(x, column, tau) {
  out <- list()
  s <- x[x$form == "S", , drop = FALSE]
  if (nrow(s)) {
    t1 <- kn_d5_cal_T1(s); e <- !is.na(t1)
    g <- split(seq_len(nrow(s))[e], s[[column]][e])
    out[[length(out) + 1L]] <- data.frame(form = "S", nu = NA_real_, by = column, level = names(g), n = vapply(g, length, 0L),
                                          count = vapply(g, function(i) sum(t1[i] > tau), 0), stringsAsFactors = FALSE)
  }
  for (nu in sort(unique(x$nu[x$form == "T"]))) {
    y <- x[x$form == "T" & x$nu == nu, , drop = FALSE]
    ev <- kn_d5_cal_event(y); e <- !is.na(ev)
    g <- split(seq_len(nrow(y))[e], y[[column]][e])
    out[[length(out) + 1L]] <- data.frame(form = "T", nu = nu, by = column, level = names(g), n = vapply(g, length, 0L),
                                          count = vapply(g, function(i) sum(ev[i]), 0), stringsAsFactors = FALSE)
  }
  r <- do.call(rbind, out)
  if (!is.null(r)) { r$share <- ifelse(r$n > 0, r$count / r$n, NA_real_); rownames(r) <- NULL }
  r
}

# The free check of note 8.1 item 5 on L2-S records that moved nothing: `l2`, `def` the two predictions (karyotype,
# fitness, sd). TRUE when both hold the same karyotypes and identical fitness and sd.
kn_d5_free_same <- function(l2, def) {
  if (is.null(l2) || is.null(def)) return(FALSE)
  if (!setequal(l2$karyotype, def$karyotype) || anyDuplicated(l2$karyotype) || anyDuplicated(def$karyotype)) return(FALSE)
  m <- match(def$karyotype, l2$karyotype)
  identical(as.numeric(l2$fitness[m]), as.numeric(def$fitness)) && identical(as.numeric(l2$sd[m]), as.numeric(def$sd))
}

# The long table of design/D5_L2_calibration.tsv (note 7.4). `tau`, `nu`: the results of kn_d5_cal_tau and kn_d5_cal_nu;
# `beside`: a list of data frames (by depth, generator, group, ...); `tau_lit13`: tau without the lit4 cells; `nd`: the N-d
# quantities at every nu (a data frame with nu, cell, arm, item, value) or NULL; `free`: the free check (n, differences).
kn_d5_cal_long <- function(tau, nu, beside, tau_lit13, nd, free) {
  row <- function(section, form, item, cell = NA, arm = NA, rate_id = NA, interval_days = NA, n_planned = NA, n = NA, a = NA,
                  count = NA, value = NA, status = NA, note = NA)
    data.frame(section = section, form = form, item = item, cell = cell, arm = arm, rate_id = rate_id, interval_days = interval_days,
               n_planned = n_planned, n = n, a = a, count = count, value = value, status = status, note = note, stringsAsFactors = FALSE)
  out <- list(row("frozen", "S", "tau", value = format(tau$tau, digits = 15), status = tau$status,
                  note = sprintf("max(%s, every cell's (a + 1)-th largest T1) = %s, rounded up to a multiple of 0.1", KD5A$tau_floor, format(tau$raw, digits = 15))),
              row("frozen", "T", "nu", value = if (is.na(nu$nu)) "NA" else format(nu$nu), status = nu$status,
                  note = paste0("meets the target: ", paste(names(nu$meets), ifelse(nu$meets, "yes", "no"), sep = " ", collapse = ", "))))
  ct <- tau$cells
  out[[length(out) + 1L]] <- row("cell", "S", "tau_cell", ct$cell, ct$arm, ct$rate_id, ct$interval_days, ct$n_planned, ct$n, ct$a, ct$count,
                                 format(ct$tau_cell, digits = 15), ifelse(ct$meets, "meets", "exceeds"),
                                 sprintf("missing %d, default error %d, failed %d", ct$missing, ct$default_error, ct$failed))
  cn <- nu$cells
  out[[length(out) + 1L]] <- row("cell", "T", paste0("nu", cn$nu), cn$cell, cn$arm, cn$rate_id, cn$interval_days, cn$n_planned, cn$n, cn$a, cn$count,
                                 NA, ifelse(cn$meets, "meets", "exceeds"), sprintf("missing %d, default error %d, failed %d", cn$missing, cn$default_error, cn$failed))
  out[[length(out) + 1L]] <- row("beside", "S", "tau_without_lit4", value = format(tau_lit13$tau, digits = 15), status = tau_lit13$status)
  for (b in beside) if (!is.null(b) && nrow(b))
    out[[length(out) + 1L]] <- row("beside", b$form, paste0("by ", b$by, ifelse(is.na(b$nu), "", paste0(", nu", b$nu))), cell = b$level, n = b$n, count = b$count,
                                   value = format(b$share, digits = 6))
  if (is.null(nd)) out[[length(out) + 1L]] <- row("beside", "T", "N-d", note = "not computed here: needs the D1 scores of the CAL-T records against the default (score scripts of step 2.6a)")
  else out[[length(out) + 1L]] <- row("beside", "T", paste0("N-d nu", nd$nu, ": ", nd$item), cell = nd$cell, arm = nd$arm, value = format(nd$value, digits = 6))
  out[[length(out) + 1L]] <- row("check", "S", "free_check_8.1_item5", n = free$n, count = free$differ, status = if (free$differ == 0L && free$n > 0L) "PASS" else "FAIL",
                                 note = "L2-S-cal prediction (fitness, sd) against E2's default record of the same data set and arm, exactly")
  do.call(rbind, out)
}

# ---- the freeze's checks (fix round 1, F4 and F5) ------------------------------------------------------------------

# What stops a freeze (note 7.4: the values are written once and every later record carries the file's sha256), as a
# character vector of reasons (empty: the freeze may write). `x`: the calibration rows (kn_d5_cal_rows); `tau`, `nu`: the
# results of kn_d5_cal_tau and kn_d5_cal_nu; `expected`: the (dataset_id, arm) keys every variant must have (the null set
# of note 7.1 in both arms: 2,160); `records`: per row the record checks of the reader (columns gate_ok, build_ok, args_ok);
# `nd`: the N-d quantities at every nu (note 7.4, beside) or NULL; `free`: the free check (n, differ).
#   - the N-d table is given, with the columns nu, cell, arm, item, value and at least one row for every nu of the grid (F4);
#   - every variant of the calibration (L2-S-cal, L2-T-nu5, -nu7, -nu10) has exactly the expected rows (F5 b);
#   - no record is missing; every record ran under a passed gate, by the gate's build, with the arguments of its variant
#     (L2-S-cal: tau Inf and max 1; L2-T: its nu) (F5 a);
#   - no cell of either form is empty (F5 c); every cell meets its target at the frozen tau and at the frozen nu (F5 d);
#   - the free check holds on more than 0 records without a difference.
kn_d5_cal_freeze_problems <- function(x, tau, nu, expected, records, nd, free, grid = KD5A$nu_grid) {
  out <- character(0)
  if (is.null(nd)) out <- c(out, "no N-d table (--nd FILE): the N-d quantities at every nu belong to the frozen file (note 7.4)")
  else {
    if (!all(c("nu", "cell", "arm", "item", "value") %in% names(nd))) out <- c(out, "the N-d table lacks one of the columns nu, cell, arm, item, value")
    else if (!all(grid %in% suppressWarnings(as.numeric(nd$nu)))) out <- c(out, sprintf("the N-d table has no row for nu %s", paste(setdiff(grid, as.numeric(nd$nu)), collapse = ", ")))
  }
  want <- sort(unique(expected))
  for (v in c("L2-S-cal", paste0("L2-T-nu", grid))) {
    have <- sort(paste(x$dataset_id, x$arm, sep = "|")[x$variant == v])
    if (!length(have)) out <- c(out, sprintf("the table has no row of %s", v))
    else if (anyDuplicated(have) || !identical(have, want)) out <- c(out, sprintf("the rows of %s are not the expected %d (data set, arm) pairs of the null set (%d rows)", v, length(want), length(have)))
  }
  miss <- sum(is.na(x$status) | is.na(x$default_status))
  if (miss) out <- c(out, sprintf("%d rows have a missing L2 or default record", miss))
  if (!is.null(records)) {
    if (sum(!(records$gate_ok %in% TRUE))) out <- c(out, sprintf("%d L2 records did not run under a passed identity gate", sum(!(records$gate_ok %in% TRUE))))
    if (sum(!(records$build_ok %in% TRUE))) out <- c(out, sprintf("%d L2 records name another build than the gate's", sum(!(records$build_ok %in% TRUE))))
    if (sum(!(records$args_ok %in% TRUE))) out <- c(out, sprintf("%d L2 records were made with other arguments than their variant's", sum(!(records$args_ok %in% TRUE))))
  }
  if (tau$empty_cells) out <- c(out, sprintf("L2-S: %d cells without an evaluable data set", tau$empty_cells))
  if (nu$empty_cells) out <- c(out, sprintf("L2-T: %d cells without an evaluable data set", nu$empty_cells))
  if (identical(tau$status, "calibrated") && !all(tau$cells$meets)) out <- c(out, "L2-S: a cell exceeds its allowed count at the frozen tau")
  if (identical(nu$status, "calibrated") && !all(nu$cells$meets[nu$cells$nu == nu$nu])) out <- c(out, "L2-T: a cell exceeds its allowed count at the frozen nu")
  if (!(free$n > 0L && free$differ == 0L)) out <- c(out, sprintf("the free check: %d records, %d differ", free$n, free$differ))
  out
}

# ---- modes (note 8.2) ------------------------------------------------------------------------------------------------

# Rows of the modes comparison: one per data set, arm (default, oracle) and variant (form of the variant: "default", "S",
# "T"), with `class`, `stored_flat` (kn_d5_modes_class of R/kn_d5_modes.R) or `failed` TRUE. Returns per arm and form the
# shares and the verdict items: (better or comparable) form - default <= 0.03; flat form - default <= 0.05; more than 14 data
# sets with an engine failure for either variant: not evaluable.
kn_d5_modes_verdict <- function(x) {
  out <- list()
  for (arm in c("default", "oracle")) for (form in setdiff(unique(x$form), "default")) {
    d <- x[x$arm == arm & x$form == "default", , drop = FALSE]
    f <- x[x$arm == arm & x$form == form, , drop = FALSE]
    ids <- union(d$dataset_id, f$dataset_id)
    m_d <- match(ids, d$dataset_id); m_f <- match(ids, f$dataset_id)
    bad <- is.na(m_d) | is.na(m_f) | (d$failed[m_d] %in% TRUE) | (f$failed[m_f] %in% TRUE)
    use <- ids[!bad]
    dd <- d[match(use, d$dataset_id), , drop = FALSE]; ff <- f[match(use, f$dataset_id), , drop = FALSE]
    peaks <- function(z) mean(z$class %in% c("better", "comparable"))
    flat <- function(z) mean(z$stored_flat %in% TRUE)
    n <- length(use)
    evaluable <- sum(bad) <= KD5A$modes_max_failures && n > 0L
    dp <- if (n) peaks(ff) - peaks(dd) else NA_real_
    df <- if (n) flat(ff) - flat(dd) else NA_real_
    out[[length(out) + 1L]] <- data.frame(arm = arm, form = form, data_sets = length(ids), failed_either = sum(bad), compared = n,
                                          peaks_default = if (n) peaks(dd) else NA_real_, peaks_form = if (n) peaks(ff) else NA_real_, peaks_difference = dp,
                                          flat_default = if (n) flat(dd) else NA_real_, flat_form = if (n) flat(ff) else NA_real_, flat_difference = df,
                                          evaluable = evaluable, peaks_pass = evaluable && isTRUE(dp <= KD5A$modes_limit_peaks),
                                          flat_pass = evaluable && isTRUE(df <= KD5A$modes_limit_flat), stringsAsFactors = FALSE)
  }
  r <- do.call(rbind, out)
  if (!is.null(r)) r$verdict <- ifelse(!r$evaluable, "not evaluable", ifelse(r$peaks_pass & r$flat_pass, "pass", "fail"))
  r
}
