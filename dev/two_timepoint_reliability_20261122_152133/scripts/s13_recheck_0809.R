# Step 13, part 2: independent recomputation of the step 08 and 09 tables.
# Sourced by scripts/s13_recheck.R (local = TRUE) after its step 05-07
# checks; reuses only that script's own row rebuild (RECHECK_06: fold test
# rows T, fold parameters F, targets TG from p1/collect, lev(), logscore()),
# never score_lib.R. Each table check compares the recomputed values with the
# delivered table and reports the largest absolute difference.
with(RECHECK_06, {
  mx <- function(a, b) { ok <- is.finite(a) | is.finite(b); if (!any(ok)) return(0); max(abs(a[ok] - b[ok])) }
  MP <- T[T$pair, ]
  MP$pi <- vapply(MP$source, function(s) F[[s]][["pi"]], 0)
  MP$stratum <- as.character(cut(MP$days, c(0, 15, 30, 60), labels = c("(0,15]", "(15,30]", "(30,60]")))
  fbk <- T; for (v in c("S", "N", "K", "W")) fbk[[v]][!fbk$pair] <- fbk$P[!fbk$pair]

  ## ---------- 09: future by horizon, by source ----------
  FH <- read.delim("p1/reliability/future_by_horizon.tsv", stringsAsFactors = FALSE, check.names = FALSE)
  dsc <- dgn <- dgp <- dwin <- 0; nrow_bad <- 0
  for (h in c("(0,15]", "(15,30]", "(30,60]", "all main")) {
    d <- if (h == "all main") MP else MP[MP$stratum == h, ]
    for (m in c("P", "N", "K", "W", "S")) {
      fh <- FH[FH$horizon == h & FH$method == m, ]
      dsc <- max(dsc, abs(lev(d, m)$mean - fh$score_per_cell))
      x <- d; x$z <- x[[m]] - x$N; dgn <- max(dgn, abs(lev(x, "z")$mean - fh$gain_vs_N))
      x$z <- x[[m]] - x$P; dgp <- max(dgp, abs(lev(x, "z")$mean - fh$gain_vs_P))
      if (m != "P") { tg <- tapply(d[[m]] - d$P, paste(d$source, d$uid), mean); dwin <- max(dwin, abs(mean(tg > 0) - fh$target_win_rate_vs_P)) }
      nrow_bad <- nrow_bad + (nrow(d) != fh$rows) + (length(unique(paste(d$source, d$uid))) != fh$targets)
    }
  }
  chk("09", "future_by_horizon score per cell, max |diff| over 20 cells", dsc, 0, 1e-10, "p1/reliability/future_by_horizon.tsv")
  chk("09", "future_by_horizon gain vs N, max |diff|", dgn, 0, 1e-10, "p1/reliability/future_by_horizon.tsv")
  chk("09", "future_by_horizon gain vs P, max |diff|", dgp, 0, 1e-10, "p1/reliability/future_by_horizon.tsv")
  chk("09", "future_by_horizon target win rate vs P, max |diff|", dwin, 0, 1e-12, "p1/reliability/future_by_horizon.tsv")
  chk("09", "future_by_horizon rows and targets mismatches", nrow_bad, 0, 0, "p1/reliability/future_by_horizon.tsv")
  x <- fbk; x$z <- x$K - x$N
  chk("09", "future_by_horizon K fallback gain vs N (all main)", lev(x, "z")$mean,
      FH$fallback_gain_vs_N[FH$horizon == "all main" & FH$method == "K"], 1e-10, "p1/reliability/future_by_horizon.tsv")
  FS <- read.delim("p1/reliability/future_by_source.tsv", stringsAsFactors = FALSE)
  dd <- 0
  for (m in c("P", "N", "K", "W", "S")) { x <- MP; x$z <- x[[m]] - x$N; h <- lev(x, "z")$src
    dd <- max(dd, mx(unname(h[FS$source[FS$method == m]]), FS$gain_vs_N[FS$method == m])) }
  chk("09", "future_by_source gain vs N, max |diff| over 30 cells", dd, 0, 1e-10, "p1/reliability/future_by_source.tsv")

  ## ---------- 09: ploidy, calibration, intervals, majors (method N) ----------
  ev <- list(); pr <- list()
  for (i in seq_len(nrow(MP))) {
    k <- MP$key[i]; tg <- TG[[k]]; f <- getf(tg, "N"); pi <- MP$pi[i]
    Q <- (1 - pi) * (0.99 * f$q_major + 0.01 / tg$nE); o <- tg$y_major / tg$cells
    if (length(Q)) ev[[i]] <- data.frame(source = MP$source[i], uid = MP$uid[i], key = k, Q = Q, o = o, y = tg$y_major, n = tg$cells)
    lo <- (1 - pi) * 0.99 * f$q_low; QO <- pi + (1 - pi) * 0.99 * f$u; wl <- (tg$obs_low_E + tg$obs_low_other) / tg$cells
    pr[[i]] <- data.frame(source = MP$source[i], uid = MP$uid[i], pred_low = lo, pred_other = QO, obs_low = tg$obs_low_E / tg$cells,
                          obs_whole_low = wl, inr = wl >= lo - 1e-12 & wl <= lo + QO + (1 - pi) * 0.01 + 1e-12)
  }
  EVn <- do.call(rbind, ev); PRn <- do.call(rbind, pr)
  PL <- read.delim("p1/reliability/ploidy.tsv", stringsAsFactors = FALSE); pln <- PL[PL$method == "N", ]
  chk("09", "ploidy N predicted low ploidy in E_AC", lev(PRn, "pred_low")$mean, pln$pred_low_E, 1e-10, "p1/reliability/ploidy.tsv")
  chk("09", "ploidy N predicted OTHER (= fold pi, u = 0)", lev(PRn, "pred_other")$mean, pln$pred_other, 1e-10, "p1/reliability/ploidy.tsv")
  chk("09", "ploidy observed low ploidy in E_AC", lev(PRn, "obs_low")$mean, pln$obs_low_E, 1e-10, "p1/reliability/ploidy.tsv")
  chk("09", "ploidy observed whole low-ploidy group", lev(PRn, "obs_whole_low")$mean, pln$obs_whole_low, 1e-10, "p1/reliability/ploidy.tsv")
  chk("09", "ploidy N share of rows inside the logical range", mean(PRn$inr), pln$share_rows_whole_low_in_range, 1e-12, "p1/reliability/ploidy.tsv")
  EVn$e <- EVn$Q - EVn$o
  CAL <- read.delim("p1/reliability/calibration.tsv", stringsAsFactors = FALSE)
  chk("09", "calibration N major karyotype bias (all)", lev(EVn, "e")$mean,
      CAL$bias[CAL$method == "N" & CAL$event == "major karyotype" & CAL$bin == "all"], 1e-10, "p1/reliability/calibration.tsv")
  IV <- read.delim("p1/reliability/interval_checks.tsv", stringsAsFactors = FALSE)
  for (lv in c(0.8, 0.95)) {
    a <- (1 - lv) / 2; p <- pmin(pmax(EVn$Q, 0), 1)
    EVn$cv <- as.numeric(EVn$y >= qbinom(a, EVn$n, p) & EVn$y <= qbinom(1 - a, EVn$n, p))
    chk("09", paste0("interval check N major karyotype coverage ", lv), lev(EVn, "cv")$mean,
        IV[[paste0("coverage_", if (lv == 0.8) "80" else "95")]][IV$method == "N" & IV$event == "major karyotype"], 1e-10,
        "p1/reliability/interval_checks.tsv")
  }
  EVn$ae <- abs(EVn$e)
  rw <- do.call(rbind, lapply(split(EVn, EVn$key), function(z) data.frame(source = z$source[1], uid = z$uid[1],
                                                                        mae = mean(z$ae), tot = sum(z$Q))))
  MJ <- read.delim("p1/reliability/major_karyotypes.tsv", stringsAsFactors = FALSE)
  mj <- MJ[MJ$method == "N" & MJ$horizon == "all main", ]
  chk("09", "major karyotypes N MAE (row mean, all main)", lev(rw, "mae")$mean, mj$mae, 1e-10, "p1/reliability/major_karyotypes.tsv")
  chk("09", "major karyotypes N predicted total mass", lev(rw, "tot")$mean, mj$pred_total, 1e-10, "p1/reliability/major_karyotypes.tsv")
  chk("09", "major karyotypes rows without a major", nrow(MP) - nrow(rw), mj$rows_without_major, 0, "p1/reliability/major_karyotypes.tsv")

  ## ---------- 09: input quality flag (shared karyotypes, from the raw two-point inputs) ----------
  inp <- readRDS("p1/inventory/inputs_two_point.rds")
  IQ <- read.delim("p1/reliability/input_quality.tsv", stringsAsFactors = FALSE)
  ns <- vapply(IQ$traj_id, function(id) { x <- as.matrix(inp[[id]]$x); sum(x[, 1] > 0 & x[, 2] > 0) }, 0)
  chk("09", "input quality: trajectories whose shared-karyotype count differs", sum(ns != IQ$shared_karyotypes), 0, 0,
      "p1/reliability/input_quality.tsv")
  noshare <- IQ$traj_id[ns == 0]
  chk("09", "input quality: main rows without a shared karyotype", sum(MP$traj %in% noshare), 66, 0, "p1/reliability/input_quality_bins.tsv")

  ## ---------- 09: fitness truth, parsed again from the report ----------
  rep <- readLines("../../benchmark/sparse_two_timepoint/docs/report_6ae2a24.md")
  i5 <- grep("^## 5\\.", rep)[1]; l <- grep("^\\| 0\\.8 ", rep[i5:length(rep)], value = TRUE)[1]
  v <- as.numeric(sub(" \\[.*", "", trimws(strsplit(l, "\\|")[[1]])[-1])[3])
  FT <- read.delim("p1/reliability/fitness_truth.tsv", stringsAsFactors = FALSE)
  chk("09", "fitness truth: neighbour direction lambda 0.8, distance 1", v,
      FT$value[FT$lambda == 0.8 & FT$distance_to_nearest_observed == 1 & grepl("direction", FT$measure)], 0, "p1/reliability/fitness_truth.tsv")
  chk("09", "fitness truth rows (3 measures x 5 lambda x 5 distances)", nrow(FT), 75, 0, "p1/reliability/fitness_truth.tsv")

  ## ---------- 08B: interpolation ----------
  mp <- read.delim("p1/inventory/multitime_paths.tsv", stringsAsFactors = FALSE)
  og <- read.delim("p1/inventory/origins.tsv", stringsAsFactors = FALSE)
  srcI <- setNames(og$source, og$traj_id)
  IR <- list(); IT <- list()
  for (cc in cols) { q <- mp$queue[mp$traj_id == cc$traj_id]; if (!length(q) || !(q[1] %in% c("primary", "supplementary"))) next
    for (tg in cc$targets) if (tg$kind == "interp") { k <- paste(cc$traj_id, tg$target_uid, sep = "|"); IT[[k]] <- c(tg, nE = cc$nE)
      IR[[k]] <- data.frame(key = k, source = unname(srcI[cc$traj_id]), uid = tg$target_uid, queue = q[1], cells = tg$cells, y_other = tg$y_other) } }
  IR <- do.call(rbind, IR)
  IR$pi <- NA_real_
  for (qq in c("primary", "supplementary")) for (H in unique(IR$source)) {
    tr <- IR[IR$queue == qq & IR$source != H, ]; tr$r <- tr$y_other / tr$cells
    IR$pi[IR$queue == qq & IR$source == H] <- min(max(lev(tr, "r")$mean, 0.001), 0.999)
  }
  ITD <- read.delim("p1/interpolation/targets.tsv", stringsAsFactors = FALSE)
  chk("08B", "interpolation rows", nrow(IR), nrow(ITD), 0, "p1/interpolation/targets.tsv")
  chk("08B", "pi_interp per row, max |diff|", mx(IR$pi, ITD$pi[match(IR$key, ITD$key)]), 0, 1e-12, "p1/interpolation/targets.tsv")
  for (m in c("K", "N")) IR[[m]] <- vapply(seq_len(nrow(IR)), function(i) logscore(IT[[IR$key[i]]], IT[[IR$key[i]]]$nE, getf(IT[[IR$key[i]]], m), IR$pi[i]), 0)
  IR$A <- vapply(seq_len(nrow(IR)), function(i) logscore(IT[[IR$key[i]]], IT[[IR$key[i]]]$nE, IT[[IR$key[i]]]$hold_A, IR$pi[i]), 0)
  IR$L <- vapply(seq_len(nrow(IR)), function(i) logscore(IT[[IR$key[i]]], IT[[IR$key[i]]]$nE, IT[[IR$key[i]]]$linear, IR$pi[i]), 0)
  SU <- read.delim("p1/interpolation/summary.tsv", stringsAsFactors = FALSE)
  for (qq in c("primary", "supplementary")) {
    d <- IR[IR$queue == qq, ]
    for (cmpn in list(c("K_lin", "K", "L"), c("N_lin", "N", "L"), c("K_A", "K", "A"), c("lin_A", "L", "A"), c("K_N", "K", "N"))) {
      x <- d; x$z <- x[[cmpn[2]]] - x[[cmpn[3]]]
      chk("08B", paste(qq, cmpn[1]), lev(x, "z")$mean, SU$value[SU$queue == qq & SU$measure == cmpn[1]], 1e-10, "p1/interpolation/summary.tsv")
    }
    x <- d; for (m in c("K", "N")) x[[m]][!is.finite(x[[m]])] <- x$A[!is.finite(x[[m]])]; x$z <- x$K - x$N
    chk("08B", paste(qq, "fb_K_N (missing -> hold_A)"), lev(x, "z")$mean, SU$value[SU$queue == qq & SU$measure == "fb_K_N"], 1e-10,
        "p1/interpolation/summary.tsv")
  }

  ## ---------- 08A: multi-time-point arms on the same future ----------
  XR <- read.delim("p1/multitime/rows.tsv", stringsAsFactors = FALSE)
  XR <- XR[XR$window == "main", ]; XR$uid <- XR$target_uid
  XR$pi_re <- vapply(XR$source, function(s) F[[s]][["pi"]], 0)
  chk("08A", "fold pi of 08A rows, max |diff|", mx(XR$pi_re, XR$pi), 0, 1e-12, "p1/multitime/rows.tsv")
  arms <- c("multi_anchored", "multi_pairwise", "multi_state_space")
  for (a in c("K", arms)) {
    re <- vapply(seq_len(nrow(XR)), function(i) { tg <- TG[[XR$key[i]]]; logscore(tg, tg$nE, getf(tg, a), XR$pi_re[i]) }, 0)
    XR[[paste0("re_", a)]] <- re
    chk("08A", paste("score of", a, "per row, max |diff|"), mx(re, XR[[paste0("S_", a)]]), 0, 1e-10, "p1/multitime/rows.tsv")
  }
  PF <- read.delim("p1/multitime/paired_future.tsv", stringsAsFactors = FALSE)
  allc <- c("re_K", paste0("re_", arms))
  avail <- rowSums(!is.finite(as.matrix(XR[, c(allc, "S_N", "S_P", "S_S", "S_W")]))) == 0
  x <- XR; x$z <- x$re_multi_anchored - x$re_K
  chk("08A", "multi_anchored - K, all requested", lev(x, "z")$mean,
      PF$difference[PF$comparison == "multi_anchored - K" & PF$subset == "all requested"], 1e-10, "p1/multitime/paired_future.tsv")
  chk("08A", "multi_anchored - K, all arms available", lev(x[avail, ], "z")$mean,
      PF$difference[PF$comparison == "multi_anchored - K" & PF$subset == "all arms available"], 1e-10, "p1/multitime/paired_future.tsv")
  chk("08A", "rows with every arm available", sum(avail),
      PF$rows[PF$comparison == "multi_anchored - K" & PF$subset == "all arms available"], 0, "p1/multitime/paired_future.tsv")
  x <- XR; for (v in allc) { m <- !is.finite(x[[v]]); x[[v]][m] <- x$S_P[m] }; x$z <- x$re_multi_anchored - x$re_K
  chk("08A", "multi_anchored - K, full queue with fallback to P", lev(x, "z")$mean,
      PF$difference[PF$comparison == "multi_anchored - K" & PF$subset == "full queue, failures fall back to P"], 1e-10,
      "p1/multitime/paired_future.tsv")
  x <- XR; x$z <- x$re_multi_state_space - x$re_multi_anchored
  chk("08A", "multi_state_space - multi_anchored, all requested", lev(x, "z")$mean,
      PF$difference[PF$comparison == "multi_state_space - multi_anchored" & PF$subset == "all requested"], 1e-10,
      "p1/multitime/paired_future.tsv")
  # probability sums of the multi forecasts (mass in E_AC + mass outside = 1)
  mm <- 0; for (k in XR$key) for (a in arms) { f <- getf(TG[[k]], a); if (!is.null(f)) mm <- max(mm, abs(f$q_low + f$q_high + f$u - 1)) }
  chk("08A", "max |mass in E_AC + u - 1| over multi forecasts", mm < 1e-9, TRUE, 0)
  # 08A.5: rows against the historical paired table (s08_history_diff.R), rebuilt
  # from the inventory and the historical per-task rows
  HD <- read.delim("p1/multitime/history_diff.tsv", stringsAsFactors = FALSE)
  Hh <- readRDS("../../validation/sparse_joint/salehi_horizon/results/6ae2a24/report_all/rows.Rds")$all_vs_ends
  hk <- unique(paste(Hh$id, Hh$uid, sep = "|"))
  mpi <- read.delim("p1/inventory/multitime_paths.tsv", stringsAsFactors = FALSE)
  fti <- read.delim("p1/inventory/future_targets.tsv", stringsAsFactors = FALSE)
  fti <- fti[fti$traj_id %in% mpi$traj_id[mpi$queue == "primary"] & fti$target_status == "ok" &
               fti$window %in% c("main", "long"), ]
  ok8 <- unique(paste(fti$traj_id, fti$target_uid, sep = "|"))
  r8 <- unique(read.delim("p1/multitime/rows.tsv", stringsAsFactors = FALSE)$key)
  chk("08A", "history: 08A rows rebuilt from the inventory = rows.tsv", setequal(ok8, r8), TRUE, 0, "p1/multitime/rows.tsv")
  chk("08A", "history: rows new in this run", length(setdiff(ok8, hk)), sum(!HD$in_history), 0, "p1/multitime/history_diff.tsv")
  chk("08A", "history: rows in history only", length(setdiff(hk, ok8)), sum(!HD$in_this_run), 0, "p1/multitime/history_diff.tsv")
  hr <- "external/salehi_horizon_6ae2a24_rows"
  five <- c("rows_all/%s__all__karst__m%d.Rds", "rows_all/%s__all__karst_state_space__m%d.Rds",
            "rows_all/%s__all__alfak__m%d.Rds", "rows/%s__ends__karst__m%d.Rds", "rows/%s__ends__alfak__m%d.Rds")
  bad <- 0
  for (k in setdiff(ok8, hk)) {
    id <- sub("[|].*$", "", k); u <- as.integer(sub("^.*[|]", "", k))
    for (mo in c(5L, 10L, 20L)) {
      fin <- vapply(five, function(p) {
        f <- file.path(hr, sprintf(p, id, mo)); if (!file.exists(f)) return(FALSE)
        z <- readRDS(f)$rows; if (is.null(z) || is.null(z$ll_fc_s_e2)) return(FALSE)
        z <- z[z$uid == u, ]; any(is.finite(z$ll_fc_s_e2 - z$ll_p0_s_e2))
      }, TRUE)
      if (all(fin)) bad <- bad + 1
    }
  }
  chk("08A", "history: new rows with all five historical arms scored at some minobs", bad, 0, 0,
      "p1/multitime/history_diff.tsv")
})
