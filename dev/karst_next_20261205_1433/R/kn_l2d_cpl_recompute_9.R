# Independent re-computation: package D cells (D:, G:, R_d). L2D_C.14.
rc_cells_D <- function(d, ds, fits, strata_arms, B = 10000L, rate_sets = "lit1-3") {
  # d: per-dataset score rows (dataset_id, base_id, arm, form, score, value, value_ref, diff, gain, evaluable); ds: per-fit scores
  mapds <- unique(fits[, .(dataset_id, level_id, cond_group, generator, rate_id)])
  mapds[, sset := ifelse(cond_group == "cpl-chr", paste0(level_id, "_chr"), level_id)]
  if (all(is.na(mapds$level_id))) mapds[, sset := sub(".*__G-(w[0-9p]+)__.*", "\\1", dataset_id)]
  stopifnot(!anyDuplicated(mapds$dataset_id))
  d <- merge(d, mapds[, .(dataset_id, sset, generator, rate_id)], by = "dataset_id")
  ds <- merge(ds[, .(dataset_id, base_id, arm, form, n_nodes_d0, n_nodes_d1, n_nodes_d2, rmse_d0, rmse_d1, rmse_d2)], mapds[, .(dataset_id, sset, generator, rate_id)], by = "dataset_id")
  out <- list(); basev <- list()
  add <- function(st, arm_i, sp, lvl, form, meas, vals, ids, nds) {
    key <- paste("d1|table|l2d_cpl|cell", st, arm_i, rs,  "datasets", sp, lvl, form, meas, sep = "|")
    n <- length(vals); ce <- rc_cell(vals, ids, key, B)
    out[[length(out) + 1L]] <<- data.table(stratum_set = st, arm = arm_i, rate_set = rs, unit_set = "datasets", split_by = sp, level = lvl, form = form, measure = meas,
      n_base = n, n_base_lt10 = n >= 5L && n < 10L, n_datasets = nds, median = ce$median, lo = ce$lo, hi = ce$hi, status = if (n >= 5L) "ok" else "insufficient", keystr = key, seed = ce$seed)
    basev[[length(basev) + 1L]] <<- data.table(stratum_set = st, arm = arm_i, unit_set = "datasets", split_by = sp, level = lvl, form = form, measure = meas, base_id = ids, value = vals)
  }
  for (sa in strata_arms) {
    st <- sa[1]; arm_i <- sa[2]
    for (rs in rate_sets) {
    d1 <- d[sset == st & arm == arm_i & evaluable == TRUE & (rs == "lit1-3" | rate_id == rs)]
    dsr <- ds[sset == st & arm == arm_i & (rs == "lit1-3" | rate_id == rs)]
    for (sp in c("none", "generator")) {
      lv <- if (sp == "none") "all" else sort(unique(d1$generator))
      if (sp == "generator" && (rs != "lit1-3" || !(st %in% c("str","m0p50","m0p25","p0p00","p0p25","w0p2","w0p4","w0p8","w1p6")))) next
      for (l in lv) {
        dd <- if (sp == "none") d1 else d1[generator == l]
        pm <- dd[, .(D = mean(diff), G = if (all(is.na(gain))) NA_real_ else mean(gain, na.rm = TRUE), n = .N, ng = sum(is.finite(gain))), by = .(form, score, base_id)]
        pml <- split(pm, list(pm$form, pm$score), drop = TRUE)
        for (x in pml) {
          fm <- x$form[1]; sc <- x$score[1]
          if (any(is.finite(x$D))) add(st, arm_i, sp, l, fm, paste0("D:", sc), x$D[is.finite(x$D)], x$base_id[is.finite(x$D)], sum(x$n))
          if (any(is.finite(x$G))) add(st, arm_i, sp, l, fm, paste0("G:", sc), x$G[is.finite(x$G)], x$base_id[is.finite(x$G)], sum(x$ng))
        }
        # R_d (pooled error ratio), forms against U0 and form against form
        ss <- dsr[(sp == "none" | generator == l)]
        pairs <- list(c("U2","U0"), c("U3","U0"), c("U4a","U0"), c("U4b","U0"), c("U3","U2"), c("U4a","U3"), c("U4b","U4a"))
        for (p in pairs) for (k in 0:2) {
          nn <- paste0("n_nodes_d", k); rr <- paste0("rmse_d", k)
          a <- ss[form == p[1], c("dataset_id","base_id", nn, rr), with = FALSE]; setnames(a, c("dataset_id","base_id","na","ra"))
          b <- ss[form == p[2], c("dataset_id", nn, rr), with = FALSE]; setnames(b, c("dataset_id","nb","rb"))
          m <- merge(a, b, by = "dataset_id"); m <- m[is.finite(ra) & is.finite(rb) & is.finite(na) & na > 0]
          if (!nrow(m)) next
          v <- m[, .(v = sqrt(sum(na * ra^2) / sum(nb * rb^2)), n = .N), by = base_id][is.finite(v)]
          fname <- if (p[2] == "U0") p[1] else paste0(p[1], ":", p[2])
          if (nrow(v)) add(st, arm_i, sp, l, fname, paste0("R_d", k), v$v, v$base_id, nrow(m))
        }
      }
    }
    }
  }
  cl <- rbindlist(out); setnames(cl, "keystr", "key")
  list(cell = cl, base = rbindlist(basev))
}
