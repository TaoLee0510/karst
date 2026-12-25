#!/usr/bin/env Rscript
# dev/improve/t2b/PLAN.md on the HPC (8 CPUs).
#   mode calibrate:  thresholds of P' (delta by distance x depth class x interval
#                    class) and Z' (c by distance) from the x1 fits of the v7 e3
#                    datasets at x1 (both halves) -> t2b/thresholds.rds
#   mode v7 | v8:    per dataset, the call counts of P', Z' and the first round's
#                    P (0.02/day), baseline (x1) and robust (x1, x4, x16)
#                    -> t2b/collect_<mode>.rds
#   mode salehi:     calls of P', Z', P on the observed karyotypes of the Salehi
#                    fits (distance-0 thresholds) -> t2b/salehi.rds
#   Rscript dev/improve/t2b/calls_t2b.R TASK_FILE ID   (column: mode)
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
out <- function(name) imp_path("t2b", name)
fit_file <- function(root, kind, m, id) file.path(root, kind, sprintf("x%02d", as.integer(m)), paste0(gsub("[^A-Za-z0-9_.-]", "_", id), ".rds"))
read_or_null <- function(p) if (file.exists(p)) readRDS(p) else NULL
depth_class <- function(n) { n <- as.numeric(n); ifelse(n < sqrt(50 * 100), 50, ifelse(n < sqrt(100 * 200), 100, ifelse(n < sqrt(200 * 500), 200, 500))) }
interval_class <- function(dt) ifelse(as.numeric(dt) <= 60, "short", "long")
stratum <- function(distance, dclass, iclass) paste(distance, dclass, iclass, sep = "|")

if (task$mode == "calibrate") {
  S <- readRDS(imp_path("collect", "sim.rds"))
  e3 <- S[S$design %in% "e3" & S$truth_multiple == 1 & S$status1 == "ok", ]
  cat("e3 x1 datasets:", nrow(e3), "\n")
  rows <- parallel::mclapply(seq_len(nrow(e3)), function(i) {
    f <- readRDS(fit_file(imp_path("fits"), "sim", 1, e3$dataset_id[i]))
    nd <- f$nodes; use <- nd$available & nd$distance <= 2L
    data.frame(distance = nd$distance[use], abs_pred = abs(nd$pred[use]), z = abs(nd$pred[use]) / nd$sd[use],
               dclass = depth_class(min(e3$depth_t0[i], e3$depth_t1[i])), iclass = interval_class(e3$interval[i]))
  }, mc.cores = 8L)
  N <- do.call(rbind, rows)
  N$s <- stratum(N$distance, N$dclass, N$iclass)
  delta <- tapply(N$abs_pred, N$s, stats::quantile, 0.95, names = FALSE)
  nodes_per <- table(N$s)
  zok <- is.finite(N$z) & N$z >= 0
  cz <- tapply(N$z[zok], N$distance[zok], stats::quantile, 0.95, names = FALSE)
  th <- list(delta = delta, nodes = nodes_per, c = cz, n_datasets = nrow(e3), n_nodes = nrow(N), sd_ok = mean(zok))
  dev_save_rds(th, out("thresholds.rds"))
  print(data.frame(stratum = names(delta), delta = signif(delta, 3), nodes = as.integer(nodes_per[names(delta)])), row.names = FALSE)
  cat("c by distance:\n"); print(signif(cz, 3)); cat("share of nodes with a usable sd:", round(mean(zok), 4), "\n")
  quit(save = "no")
}

th <- readRDS(out("thresholds.rds"))
delta_of <- function(distance, dclass, iclass) {
  s <- stratum(distance, dclass, iclass)
  v <- unname(th$delta[s])
  other <- stratum(distance, dclass, ifelse(iclass == "short", "long", "short"))
  v[is.na(v)] <- unname(th$delta[other[is.na(v)]])
  v
}
cond <- function(nd, form, dl) switch(form,
  Pp = abs(nd$pred) >= dl,
  Zp = is.finite(nd$sd) & nd$sd > 0 & abs(nd$pred) / nd$sd >= unname(th$c[as.character(nd$distance)]),
  P = abs(nd$pred) >= imp_delta)
forms <- c("Pp", "Zp", "P")

if (task$mode %in% c("v7", "v8")) {
  root <- if (task$mode == "v7") imp_path("fits") else imp_path("v8", "fits")
  ids <- sub("[.]rds$", "", list.files(file.path(root, "sim", "x01"), pattern = "[.]rds$"))
  cat(task$mode, "datasets with a x1 record:", length(ids), "\n")
  one <- function(id) {
    f <- lapply(imp_multiples, function(m) read_or_null(fit_file(root, "sim", m, id)))
    f1 <- f[[1]]
    base <- data.frame(dataset_id = id, family = f1$family, design = f1$design, half = f1$half, landscape_id = f1$landscape_id,
                       wavelength = f1$wavelength, truth_multiple = f1$truth_multiple, depth_t0 = f1$depth_t0,
                       depth_t1 = f1$depth_t1, interval = f1$interval, status1 = f1$status, stringsAsFactors = FALSE)
    if (!identical(f1$status, "ok")) return(base)
    nd <- f1$nodes; use <- nd$available & nd$distance <= 2L
    dl <- delta_of(nd$distance, depth_class(min(f1$depth_t0, f1$depth_t1)), interval_class(f1$interval))
    robust_ok <- all(vapply(f[2:3], function(g) !is.null(g) && identical(g$status, "ok") && identical(g$node_id, f1$node_id), logical(1)))
    effect <- abs(nd$truth) >= imp_power_effect
    sb <- sign(nd$pred)
    wrong <- function(cl) cl & !(sb == sign(nd$truth) & abs(nd$truth) >= imp_null_band)
    for (form in forms) {
      cb <- use & cond(nd, form, dl)
      cr <- if (robust_ok) cb & cond(f[[2]]$nodes, form, dl) & cond(f[[3]]$nodes, form, dl) &
        sign(f[[2]]$nodes$pred) == sb & sign(f[[3]]$nodes$pred) == sb & sb != 0 else rep(FALSE, length(cb))
      base[[paste0(form, "_nodes")]] <- sum(use)
      base[[paste0(form, "_base_calls")]] <- sum(cb); base[[paste0(form, "_base_wrong")]] <- sum(wrong(cb))
      base[[paste0(form, "_rob_calls")]] <- sum(cr); base[[paste0(form, "_rob_wrong")]] <- sum(wrong(cr))
      base[[paste0(form, "_effect")]] <- sum(use & effect)
      base[[paste0(form, "_base_hit")]] <- sum(cb & effect & sb == sign(nd$truth))
      base[[paste0(form, "_rob_hit")]] <- sum(cr & effect & sb == sign(nd$truth))
    }
    base$robust_ok <- robust_ok
    base
  }
  rows <- parallel::mclapply(ids, one, mc.cores = 8L, mc.preschedule = TRUE)
  bad <- vapply(rows, inherits, logical(1), "try-error")
  if (any(bad)) stop(sum(bad), " errors, first: ", as.character(rows[[which(bad)[1]]]))
  cols <- unique(unlist(lapply(rows, names)))
  res <- do.call(rbind, lapply(rows, function(r) { r[setdiff(cols, names(r))] <- NA; r[cols] }))
  dev_save_rds(res, out(sprintf("collect_%s.rds", task$mode)))
  cat("rows", nrow(res), "\n"); print(table(res$status1, res$family))
} else if (task$mode == "oracle") {
  # Post hoc (report_t2b only, not a criterion): on v7 datasets with true x4 or
  # x16, the calls of the fit at the true rate alone ("known beta").
  root <- imp_path("fits")
  S <- readRDS(imp_path("collect", "sim.rds"))
  S <- S[S$truth_multiple %in% c(4, 16) & S$status1 == "ok", ]
  rows <- parallel::mclapply(seq_len(nrow(S)), function(i) {
    f <- read_or_null(fit_file(root, "sim", S$truth_multiple[i], S$dataset_id[i]))
    if (is.null(f) || !identical(f$status, "ok")) return(NULL)
    nd <- f$nodes; use <- nd$available & nd$distance <= 2L
    dl <- delta_of(nd$distance, depth_class(min(S$depth_t0[i], S$depth_t1[i])), interval_class(S$interval[i]))
    sb <- sign(nd$pred); effect <- abs(nd$truth) >= imp_power_effect
    r <- data.frame(dataset_id = S$dataset_id[i], family = S$family[i], design = S$design[i], truth_multiple = S$truth_multiple[i])
    for (form in forms) {
      cb <- use & cond(nd, form, dl)
      r[[paste0(form, "_calls")]] <- sum(cb)
      r[[paste0(form, "_wrong")]] <- sum(cb & !(sb == sign(nd$truth) & abs(nd$truth) >= imp_null_band))
      r[[paste0(form, "_nullband")]] <- sum(cb & abs(nd$truth) < imp_null_band)
      r[[paste0(form, "_effect")]] <- sum(use & effect); r[[paste0(form, "_hit")]] <- sum(cb & effect & sb == sign(nd$truth))
    }
    r
  }, mc.cores = 8L)
  res <- do.call(rbind, Filter(Negate(is.null), rows))
  dev_save_rds(res, out("oracle_v7.rds"))
  share <- function(a, b) sum(a) / max(1, sum(b))
  print(do.call(rbind, lapply(split(res, list(res$family, res$truth_multiple), drop = TRUE), function(y) data.frame(
    family = y$family[1], multiple = y$truth_multiple[1], datasets = nrow(y),
    Pp_wrong = share(y$Pp_wrong, y$Pp_calls), Pp_nullband = share(y$Pp_nullband, y$Pp_calls), Pp_power = share(y$Pp_hit, y$Pp_effect),
    Zp_wrong = share(y$Zp_wrong, y$Zp_calls), Zp_power = share(y$Zp_hit, y$Zp_effect)))), digits = 3, row.names = FALSE)
} else if (task$mode == "salehi") {
  R <- readRDS(imp_path("collect", "real.rds"))
  ft <- R$features[R$features$kind == "salehi", ]
  calls <- lapply(names(R$salehi_calls), function(id) {
    x <- R$salehi_calls[[id]]; fr <- ft[ft$dataset_id == id, ]
    dl <- delta_of(rep(0L, nrow(x)), depth_class(min(exp(fr$log_n0), exp(fr$log_n1))), interval_class(exp(fr$log_dt)))
    one_form <- function(form) {
      mk <- function(p, s) cond(data.frame(pred = p, sd = s, distance = 0L), form, dl)
      b <- mk(x$pred1, x$sd1)
      r <- b & mk(x$pred4, x$sd4) & mk(x$pred16, x$sd16) & sign(x$pred4) == sign(x$pred1) & sign(x$pred16) == sign(x$pred1)
      b[is.na(b)] <- FALSE; r[is.na(r)] <- FALSE
      data.frame(base = b, robust = r)
    }
    cbind(data.frame(karyotype = x$karyotype, sign = sign(x$pred1), stringsAsFactors = FALSE),
          stats::setNames(one_form("Pp"), c("Pp_base", "Pp_rob")), stats::setNames(one_form("Zp"), c("Zp_base", "Zp_rob")),
          stats::setNames(one_form("P"), c("P_base", "P_rob")))
  })
  names(calls) <- names(R$salehi_calls)
  dev_save_rds(calls, out("salehi.rds"))
  cat("salehi trajectories with calls:", length(calls), "\n")
} else stop("unknown mode")
