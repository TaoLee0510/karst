# Independent re-computation: U4 readings (r3 8.6 items 4 and 5; COUPLING 13.2, 14.2). L2D_C.14.
rc_u4_prep <- function(fits) {
  f <- fits[form == "U4"]
  f[, sset := ifelse(cond_group == "cpl-chr", paste0(level_id, "_chr"), level_id)]
  f[, cond := cond_group]
  f[, used := !(flag == "bound" | (flag == "edge" & flag_kind %in% "saddle"))]
  f
}
# per-level cells: share, total, displacement (median over bases of the per-base median)
rc_u4_levels <- function(f, min_n = 3L, min_n_disp = 1L) {
  out <- list()
  for (st in c("U4a","U4b")) for (arm_i in c("oracle","default")) for (cd in c("cpl","cpl-chr")) for (lv in LEVELS) {
    x <- f[setting == st & arm == arm_i & cond == cd & level_id == lv]
    if (!nrow(x)) next
    nfl <- function(a) sum(x$flag == a, na.rm = TRUE)
    for (stat in c("share","total","displacement")) {
      u <- if (stat == "displacement") x[flag == "one"] else x[used == TRUE]
      v <- u[[stat]]
      b <- data.table(base_id = u$base_id, v = v)[is.finite(v), .(m = median(v), n = .N), by = base_id][n >= (if (stat == "displacement") min_n_disp else min_n)]
      key <- paste("d1|table|l2d_cpl|u4", st, arm_i, cd, lv, stat, sep = "|")
      ce <- rc_cell(b$m, b$base_id, key)
      out[[length(out) + 1L]] <- data.table(setting = st, arm = arm_i, condition = cd, level_id = lv, stat = stat, n_fits = nrow(u), n_one = nfl("one"), n_upper = nfl("upper"),
        n_lower = nfl("lower"), n_edge = nfl("edge"), n_bound = nfl("bound"), n_base = nrow(b), median = ce$median, lo = ce$lo, hi = ce$hi, keystr = key)
    }
  }
  r <- rbindlist(out); setnames(r, "keystr", "key"); r
}
# per-base per-level medians for the slopes
rc_u4_slopes <- function(f, axis, min_n = 3L) {
  out <- list(); words <- list()
  lv_low <- c("str","m0p50","m0p25","p0p00")
  A <- axis[, .(base_id, level_id, axis, pi_add)]
  for (st in c("U4a","U4b")) for (arm_i in c("oracle","default")) for (cd in c("cpl","cpl-chr")) {
    x <- f[setting == st & arm == arm_i & cond == cd]
    # displacement
    d <- x[flag == "one" & level_id %in% lv_low & is.finite(displacement), .(y = median(displacement), n = .N), by = .(base_id, level_id)][n >= min_n]
    d <- merge(d, A, by = c("base_id","level_id"))
    t1 <- rc_trend(d[, .(base_id, level_id, x = axis, y)], paste("d1|table|l2d_cpl|slope", st, "displacement", arm_i, cd, sep = "|"))
    # branch: share of upper among fits flagged upper or lower
    b <- x[flag %in% c("upper","lower") & level_id %in% lv_low, .(y = mean(flag == "upper"), n = .N), by = .(base_id, level_id)][n >= min_n]
    b <- merge(b, A, by = c("base_id","level_id"))
    t2 <- rc_trend(b[, .(base_id, level_id, x = axis, y)], paste("d1|table|l2d_cpl|slope", st, "branch", arm_i, cd, sep = "|"))
    wd <- function(t, kind) { if (t$n_base < 5L) "too little to tell" else if (t$hi < 0) (if (kind == "d") "follows" else "the branch follows") else if (t$lo > 0) "goes the other way" else "no trend shown" }
    for (nm in c("displacement","branch")) { t <- if (nm == "displacement") t1 else t2
      words[[length(words) + 1L]] <- data.table(setting = st, arm = arm_i, condition = cd, reading = nm, n_base = t$n_base, n_base_lt10 = t$n_base >= 5L && t$n_base < 10L,
        median_slope = t$median, lo = t$lo, hi = t$hi, word = wd(t, substr(nm, 1, 1)), keystr = paste("d1|table|l2d_cpl|slope", st, nm, arm_i, cd, sep = "|")) }
  }
  w <- rbindlist(words); setnames(w, "keystr", "key"); w
}
# beside: slope of the plain share and of pi_ref on the axis and on pi_add (levels: all five)
rc_u4_beside <- function(f, axis, levels_use = LEVELS, min_n = 3L) {
  out <- list(); A <- axis[, .(base_id, level_id, axis, pi_add)]
  for (st in c("U4a","U4b")) for (arm_i in c("oracle","default")) for (cd in c("cpl","cpl-chr")) {
    x <- f[setting == st & arm == arm_i & cond == cd & used == TRUE & level_id %in% levels_use]
    for (rd in c("share","pi_ref")) {
      d <- x[is.finite(get(rd)), .(y = median(get(rd)), n = .N), by = .(base_id, level_id)][n >= min_n]
      d <- merge(d, A, by = c("base_id","level_id"))
      for (xx in c("axis","pi_add")) {
        key <- paste("d1|table|l2d_cpl|slope", st, rd, arm_i, cd, sep = "|"); if (xx == "pi_add") key <- paste0(key, "|pi_add")
        t <- rc_trend(d[, .(base_id, level_id, x = get(xx), y)], key)
        out[[length(out) + 1L]] <- data.table(setting = st, arm = arm_i, condition = cd, reading = rd, x = xx, n_base = t$n_base, median_slope = t$median, lo = t$lo, hi = t$hi, keystr = key)
      }
    }
  }
  w <- rbindlist(out); setnames(w, "keystr", "key"); w
}
