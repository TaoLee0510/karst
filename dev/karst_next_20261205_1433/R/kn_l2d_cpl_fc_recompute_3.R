# L2D_C.F11 library 3: cells (5.1, 5.2, 5.8)
source("R/kn_l2d_cpl_fc_recompute_2.R")
cls_status <- function(s) ifelse(s == "ok", "ok", ifelse(grepl("^fit failed", s), "fit failed", ifelse(grepl("^fit has no map", s), "no map",
  ifelse(grepl("^no start cell", s), "no start cell", ifelse(grepl("^not scored", s), "not scored", ifelse(grepl("extinct|no positive", s), "extinct", ifelse(grepl("engine error", s), "engine error", "other")))))))

# splits: list of (split_by, at, logical selector on w)
split_defs <- function(w) {
  kept_ds <- tapply(!grepl("^fit failed", w$st_default), w$dataset_id, all)   # reading: kept = default fit not failed (see log)
  list(list("none", "all", rep(TRUE, nrow(w))),
       list("horizon", "11", w$horizon == 11), list("horizon", "26", w$horizon == 26), list("horizon", "70", w$horizon == 70),
       list("generator", "abm_karst", w$generator == "abm_karst"), list("generator", "abm_alfak", w$generator == "abm_alfak"),
       list("kept", "in", unname(kept_ds[w$dataset_id])))
}
axis_of <- function(set) {
  lev <- sub("_chr$", "", set)
  if (set == "hng") return(list(group = "cpl-hng", level = "hng", axis = KR$axis_hng, label = "realised coupling at the frequent karyotypes", own = NA_real_))
  chr <- grepl("_chr$", set)
  list(group = if (chr) "cpl-chr" else "cpl", level = lev, axis = KR$axis[[lev]],
       label = if (chr) "coupling of the level, measured without events" else "realised coupling at the frequent karyotypes",
       own = if (chr && lev %in% names(KR$own_event)) KR$own_event[[lev]] else NA_real_)
}
# axis label of hng in the stored table is 'realised coupling at the frequent karyotypes' (checked later against the table)

cell_one <- function(s, f, measure, pair, set, split_by, at, bm = "default") {
  mf <- s[[paste0(measure, "_", f)]]; md <- s[[paste0(measure, "_", bm)]]; mT <- s[[paste0(measure, "_T")]]
  okf <- s[[paste0("ok_", f)]] & is.finite(mf); okd <- s[[paste0("ok_", bm)]] & is.finite(md); okT <- s$ok_T & is.finite(mT)
  tv <- s$truth_valid
  ev <- tv & okf & okd & okT
  eab <- tv & okf & okd
  nm <- (!okf) + (!okd) + (!okT)
  v <- tv
  res <- list(n_units = sum(ev), n_units_ab = sum(eab),
              n_lost_first = sum(v & nm == 1 & !okf), n_lost_baseline = sum(v & nm == 1 & !okd), n_lost_T = sum(v & nm == 1 & !okT), n_lost_several = sum(v & nm >= 2))
  key <- sprintf("L2F|boot|%s|l2d_cpl|%s|oracle|lit2|%s|%s|%s", pair, set, split_by, at, measure)
  res$key <- key
  d <- (mf - md)[ev]; g <- (mT - md)[ev]; b <- s$base_id[ev]
  dv <- tapply(d, b, mean); gv <- tapply(g, b, mean)
  res$n_base <- length(dv)
  res$status <- if (length(dv) >= 6) "ok" else "not evaluable"
  blank <- list(D = NA_real_, D_low = NA_real_, D_high = NA_real_, gamma = NA_real_, gamma_low = NA_real_, gamma_high = NA_real_, ratio = NA_real_, ratio_low = NA_real_,
                ratio_high = NA_real_, n_boot_gamma_nonpos = NA_integer_, seed = NA_real_)
  if (res$status == "ok") {
    r <- dg_cell(dv, gv, key)
    res[names(blank)] <- r[names(blank)]
    if (!(is.finite(r$gamma_low) && r$gamma_low > 0)) { res$ratio <- NA_real_; res$ratio_low <- NA_real_; res$ratio_high <- NA_real_ }
  } else { res[names(blank)] <- blank; res$seed <- km_seed(key) }
  # D_wide
  dw <- tapply((mf - md)[eab], s$base_id[eab], mean)
  kw <- sprintf("L2F|boot|%s|l2d_cpl|%s|oracle|lit2|%s_wide|%s|%s", pair, set, split_by, at, measure)
  if (length(dw) >= 6) { m <- med_cell(dw, kw); res$D_wide <- m[["est"]]; res$D_wide_low <- m[["low"]]; res$D_wide_high <- m[["high"]] } else { res$D_wide <- res$D_wide_low <- res$D_wide_high <- NA_real_ }
  res$n_base_wide <- length(dw)
  # D_all (log score only): a missing forecast is scored as no change
  if (measure == "log_score") {
    nc <- s$log_score_NC; ff <- ifelse(okf, mf, nc); dd <- ifelse(okd, md, nc)
    ea <- tv & is.finite(ff) & is.finite(dd)
    da <- tapply((ff - dd)[ea], s$base_id[ea], mean)
    res$n_base_all <- length(da)
    ka <- sprintf("L2F|boot|%s|l2d_cpl|%s|oracle|lit2|%s_all|%s|%s", pair, set, split_by, at, measure)
    if (length(da) >= 6) { m <- med_cell(da, ka); res$D_all <- m[["est"]]; res$D_all_low <- m[["low"]]; res$D_all_high <- m[["high"]] } else res$D_all <- res$D_all_low <- res$D_all_high <- NA_real_
  } else { res$n_base_all <- NA; res$D_all <- res$D_all_low <- res$D_all_high <- NA_real_ }
  res
}

build_cells <- function(w) {
  out <- list(); sp <- split_defs(w)
  for (f in KR$forms) for (set in KR$sets_all) {
    ws <- w[w$set == set, ]
    spw <- lapply(split_defs(w), function(z) z); 
    for (z in sp) {
      sel <- z[[3]] & w$set == set
      s <- w[sel, ]
      ax <- axis_of(set)
      nds <- length(unique(s$dataset_id))
      nup <- if (z[[1]] == "horizon") nds else nds * 3L
      for (me in KR$measures) {
        r <- cell_one(s, f, me, paste0(f, "-U0"), set, z[[1]], z[[2]])
        r <- c(list(pair = paste0(f, "-U0"), member = paste0("F-L2d-", f), set = set, split_by = z[[1]], at = z[[2]], measure = me,
                    group = ax$group, level = ax$level, axis = ax$axis, axis_label = ax$label, axis_own_event = ax$own,
                    main = (z[[1]] == "none" && me == "log_score" && set %in% KR$sets_free),
                    n_ds_planned = nds, n_units_planned = nup, fewer_than_10_bases = r$n_base >= 6 && r$n_base < 10), r)
        out[[length(out) + 1L]] <- r
      }
    }
  }
  do.call(rbind, lapply(out, function(r) as.data.frame(lapply(r, function(x) if (is.null(x)) NA else x), stringsAsFactors = FALSE)))
}

# direct pairs of forms (U3-U2, U4a-U3, U4b-U4a); log score
build_diff <- function(w) {
  out <- list(); sp <- split_defs(w)
  prs <- list(c("U3", "U2"), c("U4a", "U3"), c("U4b", "U4a"))
  for (p in prs) for (set in KR$sets_all) for (z in sp) {
    s <- w[z[[3]] & w$set == set, ]; ax <- axis_of(set); nds <- length(unique(s$dataset_id)); nup <- if (z[[1]] == "horizon") nds else nds * 3L
    pair <- paste0(p[1], "-", p[2])
    r <- cell_one(s, p[1], "log_score", pair, set, z[[1]], z[[2]], bm = p[2])
    r <- c(list(pair = pair, member = paste0("F-L2d-", p[1]), baseline = paste0("F-L2d-", p[2]), kind = "direct", set = set, group = ax$group, level = ax$level, axis = ax$axis, axis_label = ax$label, axis_own_event = ax$own,
                split_by = z[[1]], at = z[[2]], measure = "log_score", main = FALSE, n_ds_planned = nds, n_units_planned = nup, fewer_than_10_bases = r$n_base >= 6 && r$n_base < 10), r)
    out[[length(out) + 1L]] <- r
  }
  do.call(rbind, lapply(out, function(r) as.data.frame(lapply(r, function(x) if (is.null(x)) NA else x), stringsAsFactors = FALSE)))
}
