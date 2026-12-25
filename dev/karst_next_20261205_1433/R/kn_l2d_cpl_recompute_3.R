# Independent re-computation: the cell grid for the ratio measures (Cu, Ci, net forms, E values). L2D_C.14.
rc_cells_ratio <- function(S, strata, arms, unit_sets, splits, forms_main, forms_pair, lev_sets_forms, prefix = "d1|table|l2d_cpl|cell",
                           B = 10000L, verbose = TRUE, rate_sets = "lit1-3") {
  out <- list(); basev <- list(); k <- 0L
  MEAS <- list(Cu = c("u", FALSE, "ratio"), Cu_n = c("u", TRUE, "ratio"), Ci = c("i", FALSE, "ratio"), Ci_n = c("i", TRUE, "ratio"),
               E_F_u = c("u", FALSE, "EF"), E_0_u = c("u", FALSE, "E0"), E_F_i = c("i", FALSE, "EF"), E_0_i = c("i", FALSE, "E0"))
  for (st in strata) for (arm_i in arms) {
    flag <- paste0("in_", st)
    Sa <- S[which(S[["arm"]] == arm_i & S[[flag]])]
    if (!nrow(Sa)) next
    Sa0 <- Sa
    for (rs in rate_sets) {
    Sa <- if (rs == "lit1-3") Sa0 else Sa0[which(Sa0[["rate_id"]] == rs)]
    if (!nrow(Sa)) next
    for (sp in splits) {
      lv <- rc_split_level(Sa, sp)
      for (lvl in sort(unique(lv[!is.na(lv)]))) {
        Sl <- Sa[which(lv == lvl)]
        for (us in unit_sets) {
          Su <- if (grepl("_lev$", us)) Sl[Sl$has_lev] else Sl
          fpairs <- if (grepl("_lev$", us)) lapply(lev_sets_forms, function(f) c(f, "U0"))
                    else if (us == "pair") lapply(forms_pair, function(f) c(f, "U0"))
                    else c(lapply(forms_pair, function(f) c(f, "U0")), forms_main)
          for (fp in fpairs) {
            F <- fp[1]; G <- fp[2]; fname <- if (G == "U0") F else paste0(F, ":", G)
            for (mn in names(MEAS)) {
              if (grepl("_lev$", us) && !(mn %in% c("Cu","Cu_n","E_F_u","E_0_u"))) next
              m <- MEAS[[mn]]; kd <- m[1]; net <- m[2] == "TRUE"
              bv <- rc_base_values(Su, kd, F, G, net)
              if (!nrow(bv)) next
              key <- paste(prefix, st, arm_i, rs, us, sp, lvl, fname, mn, sep = "|")
              val <- switch(m[3], ratio = bv$value, EF = bv$EF, E0 = bv$E0)
              ce <- rc_cell(val, bv$base_id, key, B)
              dsn <- uniqueN(Su[Su$kind == kd & Su$base_id %in% bv$base_id]$dataset_id)
              k <- k + 1L
              out[[k]] <- data.table(stratum_set = st, arm = arm_i, rate_set = rs, unit_set = us, split_by = sp, level = lvl,
                form = fname, measure = mn, n_base = nrow(bv), n_base_lt10 = nrow(bv) >= 5L && nrow(bv) < 10L, n_units = sum(bv$n), n_datasets = dsn,
                median = ce$median, lo = ce$lo, hi = ce$hi,
                pooled = if (m[3] == "ratio") attr(bv, "pooled_all") else NA_real_,
                status = if (nrow(bv) >= 5L) "ok" else "insufficient", keystr = key, seed = ce$seed)
              if (m[3] == "ratio" && mn %in% c("Cu","Ci","Cu_n","Ci_n"))
                basev[[length(basev) + 1L]] <- data.table(stratum_set = st, arm = arm_i, rate_set = rs, unit_set = us, split_by = sp,
                  level = lvl, form = fname, measure = mn, base_id = bv$base_id, value = bv$value, n_sides = bv$n, n_units = bv$n, n_datasets = bv$nd)
            }
          }
        }
      }
    }
    }
    if (verbose) cat(format(Sys.time(), "%H:%M:%S"), st, arm_i, "cells so far", k, "\n")
  }
  cl <- rbindlist(out); setnames(cl, "keystr", "key")
  list(cell = cl, base = rbindlist(basev))
}
