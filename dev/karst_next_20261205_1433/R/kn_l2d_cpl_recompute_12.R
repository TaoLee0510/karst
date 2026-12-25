# Independent re-computation: U4's share table (n_fits, displacement, R, G). L2D_C.14.
rc_share_cells <- function(f, strata, arms, min_disp = 1L, min_R = 3L, B = 10000L, rate_sets = "lit1-3") {
  allr <- list()
  for (rs in rate_sets) { fr <- if (rs == "lit1-3") f else f[rate_id == rs]; r <- rc_share_cells1(fr, strata, arms, min_disp, min_R, B, rs); r[, rate_set := rs]; allr[[length(allr) + 1L]] <- r }
  rbindlist(allr)
}
rc_share_cells1 <- function(f, strata, arms, min_disp = 1L, min_R = 3L, B = 10000L, rs = "lit1-3") {
  out <- list()
  addrow <- function(st, arm_i, saddle, item, setting, level, v, ids, key, nb = NA) {
    ce <- if (!is.na(key)) rc_cell(v, ids, key, B) else list(median = NA_real_, lo = NA_real_, hi = NA_real_)
    out[[length(out) + 1L]] <<- data.table(stratum_set = st, arm = arm_i, saddle = saddle, item = item, setting = setting, level = level,
      value = ce$median, lo = ce$lo, hi = ce$hi, n_base = if (is.na(nb)) length(v) else nb)
  }
  for (st in strata) for (arm_i in arms) {
    x <- f[sset == st & arm == arm_i]
    if (!nrow(x)) next
    # counts of fits by flag and kind
    for (se in c("U4a","U4b")) { y <- x[setting == se]
      cnt <- y[, .N, by = .(fl = ifelse(flag == "edge", paste0("edge:", flag_kind), paste0(flag, ":NA")))]
      for (i in seq_len(nrow(cnt))) out[[length(out) + 1L]] <- data.table(stratum_set = st, arm = arm_i, saddle = "all", item = "n_fits", setting = se, level = cnt$fl[i], value = cnt$N[i], lo = NA_real_, hi = NA_real_, n_base = NA_integer_)
      # share of upper among branch fits (flag upper or lower)
      br <- y[flag %in% c("upper","lower")]
      if (nrow(br)) out[[length(out) + 1L]] <- data.table(stratum_set = st, arm = arm_i, saddle = "all", item = "share_upper_among_branch", setting = se, level = "all", value = mean(br$flag == "upper"), lo = NA_real_, hi = NA_real_, n_base = NA_integer_)
    }
    # pair a with b per dataset
    a <- x[setting == "U4a"]; b <- x[setting == "U4b"]
    m <- merge(a[, .(dataset_id, base_id, flag_a = flag, kind_a = flag_kind, share_a = share, ref_a = pi_ref, refin_a = pi_ref_in, nboth = n_both)],
               b[, .(dataset_id, flag_b = flag, kind_b = flag_kind, share_b = share, ref_b = pi_ref, refin_b = pi_ref_in)], by = "dataset_id")
    bound <- m$flag_a == "bound" | m$flag_b == "bound"
    thr <- !bound & ((m$flag_a == "edge" & m$kind_a %in% "threshold") | (m$flag_b == "edge" & m$kind_b %in% "threshold"))
    sad <- !bound & !thr & ((m$flag_a == "edge" & m$kind_a %in% "saddle") | (m$flag_b == "edge" & m$kind_b %in% "saddle"))
    for (sd in c("out","in")) {
      use <- !bound & !thr & (if (sd == "out") !sad else TRUE)
      out[[length(out) + 1L]] <- data.table(stratum_set = st, arm = arm_i, saddle = sd, item = "datasets_bound", setting = "U4a-U4b", level = "all", value = sum(bound), lo = NA_real_, hi = NA_real_, n_base = NA_integer_)
      out[[length(out) + 1L]] <- data.table(stratum_set = st, arm = arm_i, saddle = sd, item = "datasets_edge_threshold", setting = "U4a-U4b", level = "all", value = sum(thr), lo = NA_real_, hi = NA_real_, n_base = NA_integer_)
      out[[length(out) + 1L]] <- data.table(stratum_set = st, arm = arm_i, saddle = sd, item = "datasets_saddle_left_out", setting = "U4a-U4b", level = "all", value = if (sd == "out") sum(sad) else 0, lo = NA_real_, hi = NA_real_, n_base = NA_integer_)
      out[[length(out) + 1L]] <- data.table(stratum_set = st, arm = arm_i, saddle = sd, item = "datasets_used", setting = "U4a-U4b", level = "all", value = sum(use), lo = NA_real_, hi = NA_real_, n_base = NA_integer_)
      mm <- m[use]
      ra <- if (sd == "out") mm$ref_a else mm$refin_a; rb <- if (sd == "out") mm$ref_b else mm$refin_b
      mm[, `:=`(g = share_a - share_b, g0 = ra - rb)]
      mm <- mm[is.finite(g) & is.finite(g0)]
      Rof <- function(d) { r <- d[, .(R = sum(g) / sum(g0), g0m = mean(g0), n = .N), by = base_id][n >= min_R & g0m >= 0.1 & is.finite(R)]; r }
      qs <- if (nrow(m)) quantile(m$nboth, c(1, 2) / 3, type = 7, names = FALSE, na.rm = TRUE) else c(NA, NA)
      th <- function(v) ifelse(v <= qs[1], "low", ifelse(v <= qs[2], "middle", "high"))
      keyR <- function(lvl) paste("d1|table|l2d_cpl|cell", st, arm_i, rs, "datasets", paste0("saddle_", sd), lvl, "U4", "R", sep = "|")
      r <- Rof(mm); addrow(st, arm_i, sd, "R", "U4a-U4b", "all", r$R, r$base_id, keyR("all"))
      for (fl in c("one","upper","lower")) { r <- Rof(mm[flag_a == fl]); addrow(st, arm_i, sd, "R_within_flag_of_U4a", "U4a-U4b", fl, r$R, r$base_id, keyR(paste0("U4a_", fl))) }
      for (tl in c("low","middle","high")) { r <- Rof(mm[th(nboth) == tl]); addrow(st, arm_i, sd, "R_in_thirds_of_n_both", "U4a-U4b", tl, r$R, r$base_id, keyR(paste0("n_both_", tl))) }
      # displacement medians per setting
      for (se in c("U4a","U4b")) {
        y <- x[setting == se]; dcol <- if (sd == "out") "displacement" else "displacement_in"
        y <- y[is.finite(get(dcol))]; y[, dv := get(dcol)]
        keyD <- function(lvl) paste("d1|table|l2d_cpl|cell", st, arm_i, rs, "datasets", paste0("saddle_", sd), lvl, se, "displacement", sep = "|")
        r <- y[, .(m = median(dv), n = .N), by = base_id][n >= min_disp]; addrow(st, arm_i, sd, "displacement_median", se, "all", r$m, r$base_id, keyD("all"))
        for (tl in c("low","middle","high")) { r <- y[th(n_both) == tl][, .(m = median(dv), n = .N), by = base_id][n >= min_disp]; addrow(st, arm_i, sd, "displacement_median_in_thirds_of_n_both", se, tl, r$m, r$base_id, keyD(paste0("n_both_", tl))) }
      }
    }
    # plain gap G: per base the median share of U4a minus the median share of U4b, over every data set with both fits
    gg <- m[is.finite(share_a) & is.finite(share_b), .(a = median(share_a), b = median(share_b)), by = base_id]
    if (nrow(gg)) { v <- gg$a - gg$b; out[[length(out) + 1L]] <- data.table(stratum_set = st, arm = arm_i, saddle = "all", item = "plain_gap_G", setting = "U4a-U4b", level = "all", value = median(v), lo = NA_real_, hi = NA_real_, n_base = length(v))
      out[[length(out) + 1L]] <- data.table(stratum_set = st, arm = arm_i, saddle = "all", item = "plain_gap_G_over_0.4", setting = "U4a-U4b", level = "all", value = median(v) / 0.4, lo = NA_real_, hi = NA_real_, n_base = length(v)) }
  }
  rbindlist(out, fill = TRUE)
}
