#!/usr/bin/env Rscript
# dev/improve/t2c/PLAN.md on the HPC (8 CPUs): robust calls over x1 and x4 only,
# with the frozen thresholds of t2b (results/improve/t2b/thresholds.rds).
#   mode v7 | v8: per dataset, counts of P', Z' and the first round's P
#                 (0.02/day): baseline (x1), robust (x1 and x4), and the calls of
#                 the fit at the true rate when it was fitted ("known beta":
#                 x4 for true x4; v8 also x2 for true x2) -> t2c/collect_<mode>.rds
#   mode salehi:  the same calls on the observed karyotypes of the Salehi fits
#                 (distance-0 thresholds) -> t2c/salehi.rds
#   Rscript dev/improve/t2c/calls_t2c.R TASK_FILE ID   (column: mode)
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
out <- function(name) imp_path("t2c", name)
th <- readRDS(imp_path("t2b", "thresholds.rds"))
fit_file <- function(root, m, id) file.path(root, "sim", sprintf("x%02d", as.integer(m)), paste0(gsub("[^A-Za-z0-9_.-]", "_", id), ".rds"))
read_or_null <- function(p) if (file.exists(p)) readRDS(p) else NULL
depth_class <- function(n) { n <- as.numeric(n); ifelse(n < sqrt(50 * 100), 50, ifelse(n < sqrt(100 * 200), 100, ifelse(n < sqrt(200 * 500), 200, 500))) }
interval_class <- function(dt) ifelse(as.numeric(dt) <= 60, "short", "long")
delta_of <- function(distance, dclass, iclass) {
  s <- paste(distance, dclass, iclass, sep = "|"); v <- unname(th$delta[s])
  other <- paste(distance, dclass, ifelse(iclass == "short", "long", "short"), sep = "|")
  v[is.na(v)] <- unname(th$delta[other[is.na(v)]]); v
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
    f1 <- read_or_null(fit_file(root, 1, id)); f4 <- read_or_null(fit_file(root, 4, id))
    base <- data.frame(dataset_id = id, family = f1$family, design = f1$design, half = f1$half, landscape_id = f1$landscape_id,
                       wavelength = f1$wavelength, truth_multiple = f1$truth_multiple, depth_t0 = f1$depth_t0,
                       depth_t1 = f1$depth_t1, interval = f1$interval, status1 = f1$status,
                       status4 = if (is.null(f4)) "missing" else f4$status, stringsAsFactors = FALSE)
    if (!identical(f1$status, "ok")) return(base)
    nd <- f1$nodes; use <- nd$available & nd$distance <= 2L
    dl <- delta_of(nd$distance, depth_class(min(f1$depth_t0, f1$depth_t1)), interval_class(f1$interval))
    ok4 <- !is.null(f4) && identical(f4$status, "ok") && identical(f4$node_id, f1$node_id)
    kb <- if (f1$truth_multiple %in% c(2, 4)) read_or_null(fit_file(root, f1$truth_multiple, id)) else NULL
    okk <- !is.null(kb) && identical(kb$status, "ok") && identical(kb$node_id, f1$node_id)
    effect <- abs(nd$truth) >= imp_power_effect
    right <- function(s) s == sign(nd$truth) & abs(nd$truth) >= imp_null_band
    sb <- sign(nd$pred)
    for (form in forms) {
      cb <- use & cond(nd, form, dl)
      cr <- if (ok4) cb & cond(f4$nodes, form, dl) & sign(f4$nodes$pred) == sb & sb != 0 else rep(FALSE, length(cb))
      base[[paste0(form, "_nodes")]] <- sum(use); base[[paste0(form, "_effect")]] <- sum(use & effect)
      base[[paste0(form, "_base_calls")]] <- sum(cb); base[[paste0(form, "_base_wrong")]] <- sum(cb & !right(sb))
      base[[paste0(form, "_base_hit")]] <- sum(cb & effect & sb == sign(nd$truth))
      base[[paste0(form, "_rob_calls")]] <- sum(cr); base[[paste0(form, "_rob_wrong")]] <- sum(cr & !right(sb))
      base[[paste0(form, "_rob_hit")]] <- sum(cr & effect & sb == sign(nd$truth))
      if (okk) {
        sk <- sign(kb$nodes$pred); ck <- use & cond(kb$nodes, form, dl)
        base[[paste0(form, "_known_calls")]] <- sum(ck); base[[paste0(form, "_known_wrong")]] <- sum(ck & !right(sk))
        base[[paste0(form, "_known_hit")]] <- sum(ck & effect & sk == sign(nd$truth))
      }
    }
    base$robust_ok <- ok4; base$known_ok <- okk
    base
  }
  rows <- parallel::mclapply(ids, one, mc.cores = 8L, mc.preschedule = TRUE)
  bad <- vapply(rows, inherits, logical(1), "try-error")
  if (any(bad)) stop(sum(bad), " errors, first: ", as.character(rows[[which(bad)[1]]]))
  cols <- unique(unlist(lapply(rows, names)))
  res <- do.call(rbind, lapply(rows, function(r) { r[setdiff(cols, names(r))] <- NA; r[cols] }))
  dev_save_rds(res, out(sprintf("collect_%s.rds", task$mode)))
  cat("rows", nrow(res), "\n"); print(table(res$status1, paste(res$family, res$truth_multiple)))
} else if (task$mode == "salehi") {
  R <- readRDS(imp_path("collect", "real.rds"))
  ft <- R$features[R$features$kind == "salehi", ]
  calls <- lapply(names(R$salehi_calls), function(id) {
    x <- R$salehi_calls[[id]]; fr <- ft[ft$dataset_id == id, ]
    dl <- delta_of(rep(0L, nrow(x)), depth_class(min(exp(fr$log_n0), exp(fr$log_n1))), interval_class(exp(fr$log_dt)))
    one_form <- function(form) {
      mk <- function(p, s) cond(data.frame(pred = p, sd = s, distance = 0L), form, dl)
      b <- mk(x$pred1, x$sd1); r <- b & mk(x$pred4, x$sd4) & sign(x$pred4) == sign(x$pred1)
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
