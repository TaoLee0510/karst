# Independent re-computation: M2/M3 (coupling) and M4/M5 on one-sided units with a level. L2D_C.14.
rc_units1 <- function(u) {
  x <- u[class_p %in% c("gain_only","loss_only")]
  gi <- x$inf_side == "gain"
  x[, `:=`(gi = gi)]
  x[, `:=`(t_inf = ifelse(gi, t_gain, t_loss), t_unf = ifelse(gi, t_loss, t_gain),
           e_inf = ifelse(gi, err_gain, err_loss), e_unf = ifelse(gi, err_loss, err_gain),
           off_inf = ifelse(gi, off_gain, off_loss), off_unf = ifelse(gi, off_loss, off_gain),
           g_inf = ifelse(gi, g_gain, g_loss), g_unf = ifelse(gi, g_loss, g_gain),
           inf_major = ifelse(gi, gain_is_major, loss_is_major))]
  x[, `:=`(p_inf = t_inf + e_inf, p_unf = t_unf + e_unf)]
  x[, has_lev := !is.na(lev_fit)]
  x
}
rc_m_values <- function(x, measure) {
  # x: one-sided units (already restricted to the cell); returns per-base values with n and nd
  z <- switch(measure,
    m2_slope = { y <- x[has_lev & !inf_major]; list(y, (y$p_unf - y$lev_fit) * (y$p_inf - y$lev_fit), (y$p_inf - y$lev_fit)^2) },
    m2_net = { y <- x[has_lev & !inf_major]; list(y, ((y$p_unf - y$off_unf) - y$levn_fit) * ((y$p_inf - y$off_inf) - y$levn_fit), ((y$p_inf - y$off_inf) - y$levn_fit)^2) },
    m2_g = { y <- x[has_lev & !inf_major & is.finite(g_inf) & is.finite(g_unf) & !is.na(levg_fit_p)]; list(y, (y$g_unf - y$levg_fit_p) * (y$g_inf - y$levg_fit_p), (y$g_inf - y$levg_fit_p)^2) },
    m2_split = { y <- x[!is.na(levA_fit) & !is.na(levB_fit) & !inf_major]; list(y, (y$p_unf - y$levB_fit) * (y$p_inf - y$levA_fit), (y$p_inf - y$levA_fit) * (y$p_inf - y$levB_fit)) },
    m3_slope = { y <- x[!is.na(lev_true) & !inf_major]; list(y, (y$t_unf - y$lev_true) * (y$t_inf - y$lev_true), (y$t_inf - y$lev_true)^2) },
    m3_split = { y <- x[!is.na(levA_true) & !is.na(levB_true) & !inf_major]; list(y, (y$t_unf - y$levB_true) * (y$t_inf - y$levA_true), (y$t_inf - y$levA_true) * (y$t_inf - y$levB_true)) })
  d <- data.table(base_id = z[[1]]$base_id, dataset_id = z[[1]]$dataset_id, num = z[[2]], den = z[[3]])
  r <- d[, .(num = sum(num), den = sum(den), n = .N, nd = uniqueN(dataset_id)), by = base_id][n >= 20L & nd >= 3L & den > 0]
  r[, value := num / den][order(base_id)]
}
rc_m4_values <- function(xx, measure) {
  y <- xx[which(xx$has_lev)]
  f <- sub("^(A0|A1|ratio|msU|cross|low_A0|high_A0|low_A1|high_A1)_", "", measure); k <- sub("_(raw|s|n)$", "", measure); sf <- sub(".*_(raw|s|n)$", "\\1", measure)
  e0 <- if (sf == "n") y$err_A0n else y$err_A0
  e1 <- switch(sf, raw = y$err_A1, s = y$err_A1s, n = y$err_A1n)
  d <- data.table(base_id = y$base_id, dataset_id = y$dataset_id, e0 = e0, e1 = e1, low0 = if (sf == "n") y$low_A0n else y$low_A0, hi0 = if (sf == "n") y$high_A0n else y$high_A0,
                  low1 = if (sf == "n") y$low_A1n else y$low_A1, hi1 = if (sf == "n") y$high_A1n else y$high_A1)
  r <- d[, .(A0 = sqrt(mean(e0^2)), A1 = sqrt(mean(e1^2)), msU = mean((e0 - e1)^2), cross = mean((e0 - e1) * (-e1)), low_A0 = mean(low0), high_A0 = mean(hi0), low_A1 = mean(low1), high_A1 = mean(hi1),
            n = .N, nd = uniqueN(dataset_id)), by = base_id][n >= 20L & nd >= 3L & A1 > 0]
  r[, ratio := A0 / A1]
  kk <- sub("_(raw|s|n)$", "", measure)
  r[, value := get(kk)][order(base_id)]
}
rc_cells_M <- function(U, strata, arms, splits, forms, mmeas, m4meas, B = 10000L, verbose = TRUE, prefix = "d1|table|l2d_cpl|cell") {
  out <- list(); k <- 0L
  for (st in strata) for (arm_i in arms) {
    Ua <- U[which(U[["arm"]] == arm_i & U[[paste0("in_", st)]])]
    if (!nrow(Ua)) next
    for (sp in splits) {
      lv <- rc_split_level(Ua, sp)
      for (lvl in sort(unique(lv[!is.na(lv)]))) {
        Ul <- Ua[which(lv == lvl)]
        for (f in forms) {
          Uf <- Ul[Ul$form == f]
          for (mn in c(mmeas, m4meas)) {
            bv <- if (mn %in% mmeas) rc_m_values(Uf, mn) else rc_m4_values(Uf, mn)
            if (!nrow(bv)) next
            key <- paste(prefix, st, arm_i, "lit1-3", "common", sp, lvl, f, mn, sep = "|")
            ce <- rc_cell(bv$value, bv$base_id, key, B)
            k <- k + 1L
            out[[k]] <- data.table(stratum_set = st, arm = arm_i, rate_set = "lit1-3", unit_set = "common", split_by = sp, level = lvl, form = f, measure = mn,
              n_base = nrow(bv), n_base_lt10 = nrow(bv) >= 5L && nrow(bv) < 10L, n_units = sum(bv$n), n_datasets = sum(bv$nd),
              median = ce$median, lo = ce$lo, hi = ce$hi, status = if (nrow(bv) >= 5L) "ok" else "insufficient", keystr = key, seed = ce$seed)
          }
        }
      }
    }
    if (verbose) cat(format(Sys.time(), "%H:%M:%S"), st, arm_i, "cells", k, "\n")
  }
  r <- rbindlist(out); setnames(r, "keystr", "key"); r
}
