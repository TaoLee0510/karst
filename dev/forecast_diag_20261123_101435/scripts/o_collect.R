# Step 07.4-07.5 (RED, one job after the forecasts): scores of every Oracle unit,
# horizon, arm and seed block on E + OTHER (E = align_list of the blind A/C counts).
#   Rscript scripts/o_collect.R
# Score scale as P1: Q_k = (1 - pi)(0.99 q_k + 0.01/|E|), Q_OTHER = pi + (1 - pi) 0.99 u;
# pi of a landscape from the other 14 landscapes' sampled D (y_OTHER / n; rows ->
# landscape equal -> landscapes equal; clipped to [0.001, 0.999]).
# score_obs: per sampled D cell; score_true: expected per cell under the true D
# population; TV (raw, no floor) to the sampled and to the true composition;
# TV between arms; u = forecast mass outside E; major MAE on the Q scale.
# Output RUN_RESULTS/p1_oracle/collect/{rows.rds, tv_pairs.rds, units.rds}
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
load_stt_helpers(compile = FALSE)
D <- readRDS(file.path(run_code, "inputs", "oracle_design.rds"))
arms <- c("Oracle", "Oracle_mean", "K", "N", "Oracle_native", "Native_trueC")
hz <- c("15", "30", "60")
blocks <- list(all = 1:10, b1 = 1:5, b2 = 6:10)
U <- list()
for (i in seq_len(nrow(D))) {
  u <- D[i, ]
  b <- readRDS(file.path(run_results, "p1_oracle", "blind", paste0(u$alias, ".rds")))
  tr <- readRDS(file.path(run_results, "p1_oracle", "truth_units", paste0(u$unit, ".rds")))
  x <- as.matrix(b$counts); storage.mode(x) <- "double"
  E <- align_list(x)$E
  cA <- canon_counts(x[, 1], rownames(x)); cC <- canon_counts(x[, 2], rownames(x))
  lab <- sort(union(names(cA), names(cC)))
  cnt <- cbind(cA[lab], cC[lab]); cnt[is.na(cnt)] <- 0; rownames(cnt) <- lab
  majors <- karst:::sparse_joint_major(cnt, 0.01, 3, 5000, 0L, as.integer(max(karst:::parse_karyotypes(lab)) + 1L))
  U[[u$unit]] <- list(unit = u$unit, E = E, nE = length(E), majors = majors, pC = cC / sum(cC), tr = tr)
}
# pi per landscape (leave one landscape out)
ro <- do.call(rbind, lapply(U, function(z) do.call(rbind, lapply(hz, function(h) {
  y <- z$tr$D_obs[[h]]; ie <- names(y) %in% z$E
  data.frame(unit = z$unit, landscape_id = D$landscape_id[D$unit == z$unit], h = h, r = sum(y[!ie]) / sum(y)) }))))
lands <- sort(unique(D$landscape_id))
pi_of <- stats::setNames(vapply(lands, function(L) {
  d <- ro[ro$landscape_id != L, ]; m <- tapply(d$r, d$landscape_id, mean); min(max(mean(m), 0.001), 0.999) }, 0), lands)
avg <- function(fr, which, h) {
  vs <- lapply(fr[which], function(r) { v <- r[[h]]; v / sum(v) })
  keys <- unique(unlist(lapply(vs, names)))
  acc <- stats::setNames(numeric(length(keys)), keys)
  for (v in vs) { m <- match(names(v), keys); acc[m] <- acc[m] + v }
  acc / length(vs)
}
rows <- list(); pairs <- list()
for (z in U) {
  u <- D[D$unit == z$unit, ]; pi <- pi_of[[u$landscape_id]]; nE <- z$nE; f0 <- 0.01 / nE
  fcs <- lapply(stats::setNames(arms, arms), function(a) {
    f <- file.path(run_results, "p1_oracle", "forecasts", a, paste0(z$unit, ".rds"))
    if (!file.exists(f)) return(NULL); r <- readRDS(f); if (!identical(r$status, "ok")) return(NULL); r })
  for (h in hz) {
    y <- z$tr$D_obs[[h]]; ptrue <- z$tr$D_pop[[h]] / sum(z$tr$D_pop[[h]]); n <- sum(y)
    dists <- list(P = list(all = z$pC, b1 = z$pC, b2 = z$pC))
    for (a in arms) { r <- fcs[[a]]; if (is.null(r)) next
      dists[[a]] <- lapply(blocks, function(bl) if (all(r$valid[bl])) avg(r$freq, bl, h) else NULL) }
    eo <- function(p) { inE <- names(p) %in% z$E; c(p[inE], OTHER = sum(p[!inE])) }
    yEO <- eo(y / n); tEO <- eo(ptrue)
    score <- function(p, target) {   # target on E + OTHER (frequencies), p a forecast on E + OTHER
      lab <- setdiff(names(target), "OTHER"); q <- p[lab]; q[is.na(q)] <- 0
      QE <- (1 - pi) * (0.99 * q + f0); QO <- pi + (1 - pi) * 0.99 * (if ("OTHER" %in% names(p)) p[["OTHER"]] else 0)
      sum(target[lab] * log(QE)) + (if (target[["OTHER"]] > 0) target[["OTHER"]] * log(QO) else 0)
    }
    for (a in names(dists)) for (bl in names(blocks)) { p <- dists[[a]][[bl]]; if (is.null(p)) next
      pe <- eo(p)
      qm <- pe[z$majors]; qm[is.na(qm)] <- 0; Qm <- (1 - pi) * (0.99 * qm + f0)
      om <- y[z$majors]; om[is.na(om)] <- 0; om <- om / n
      tm <- ptrue[z$majors]; tm[is.na(tm)] <- 0
      rows[[length(rows) + 1L]] <- data.frame(unit = z$unit, landscape_id = u$landscape_id, wavelength = u$wavelength, template = u$template,
        horizon = as.integer(h), arm = a, block = bl, pi = pi, nE = nE, cells = n, y_other_frac = yEO[["OTHER"]], true_other = tEO[["OTHER"]],
        score_obs = score(pe, yEO), score_true = score(pe, tEO), tv_obs = tv(pe, yEO), tv_true = tv(pe, tEO), u = pe[["OTHER"]],
        mae_major_obs = mean(abs(Qm - om)), mae_major_true = mean(abs(Qm - tm)), n_major = length(z$majors))
    }
    pr <- list(c("Oracle", "N"), c("K", "N"), c("Oracle", "K"), c("N", "P"), c("Oracle", "Oracle_native"), c("Oracle_native", "Native_trueC"),
               c("Oracle_mean", "N"), c("Oracle", "Oracle_mean"))
    for (p2 in pr) { a <- dists[[p2[1]]]$all; b <- dists[[p2[2]]]$all; if (is.null(a) || is.null(b)) next
      pairs[[length(pairs) + 1L]] <- data.frame(unit = z$unit, horizon = as.integer(h), pair = paste(p2, collapse = "-"), tv_raw = tv(eo(a), eo(b))) }
    for (a in c("Oracle", "N", "K")) { d <- dists[[a]]; if (is.null(d$b1) || is.null(d$b2)) next
      pairs[[length(pairs) + 1L]] <- data.frame(unit = z$unit, horizon = as.integer(h), pair = paste0(a, "1-", a, "2"), tv_raw = tv(eo(d$b1), eo(d$b2))) }
  }
}
RW <- do.call(rbind, rows); PR <- do.call(rbind, pairs)
units <- do.call(rbind, lapply(U, function(z) data.frame(unit = z$unit, nE = z$nE, n_major = length(z$majors),
  C_cells_true = sum(z$tr$C_pop), true_other_15 = { p <- z$tr$D_pop[["15"]]; sum(p[!(names(p) %in% z$E)]) / sum(p) },
  true_other_30 = { p <- z$tr$D_pop[["30"]]; sum(p[!(names(p) %in% z$E)]) / sum(p) },
  true_other_60 = { p <- z$tr$D_pop[["60"]]; sum(p[!(names(p) %in% z$E)]) / sum(p) },
  rate_C_Oracle = { f <- file.path(run_results, "p1_oracle", "forecasts", "Oracle", paste0(z$unit, ".rds")); if (file.exists(f)) readRDS(f)$mean_C_weighted else NA },
  rate_C_K = { f <- file.path(run_results, "p1_oracle", "forecasts", "K", paste0(z$unit, ".rds")); if (file.exists(f)) readRDS(f)$mean_C_weighted else NA },
  rate_C_N = { f <- file.path(run_results, "p1_oracle", "forecasts", "N", paste0(z$unit, ".rds")); if (file.exists(f)) readRDS(f)$mean_C_weighted else NA },
  true_C_rate_effective = { k <- names(z$tr$C_pop); w <- z$tr$C_pop / sum(z$tr$C_pop); sum(w * log1p(pmax(stt_grf_fitness(k, z$tr$centroids, z$tr$wavelength), 0) * 0.1) / 0.1) })))
run_save_rds(list(rows = RW, pairs = PR, units = units, pi = pi_of), file.path(run_results, "p1_oracle", "collect", "collect.rds"))
cat(nrow(RW), "rows,", nrow(PR), "pairs\n")
