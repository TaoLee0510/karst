#!/usr/bin/env Rscript
# Report-only summaries for the user's questions of 2026-11-21 (after the t2c
# verdict; no new fits, nothing judged):
#   mode v8:     per v8 dataset, form (Zp = the frozen c_d of t2b; Z196 = |pred|/sd >= 1.96
#                at every distance), rule and distance: nodes, effect nodes, calls,
#                wrong calls, hits and the numeric error of the called values.
#                Rules: base = x1 only; robust = x1 and x4 (same sign); triple = x1, x2
#                and x4 (true x2 datasets only, the only ones with a x2 fit); known = the
#                fit at the true multiple (true x2, x4); all = every usable node of the
#                x1 fit (no call). Also the seconds of each fit. -> t2c/extra_v8.rds
#   mode timing: seconds of the v7 fits (x1, x4, x16) and of the Salehi fits (x1, x4,
#                x16) -> t2c/extra_timing.rds
#   Rscript dev/improve/t2c/extra_v8.R TASK_FILE ID   (column: mode)
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
out <- function(name) imp_path("t2c", name)
th <- readRDS(imp_path("t2b", "thresholds.rds"))
safe <- function(id) gsub("[^A-Za-z0-9_.-]", "_", id)
fit_file <- function(root, m, id) file.path(root, sprintf("x%02d", as.integer(m)), paste0(safe(id), ".rds"))
read_or_null <- function(p) if (file.exists(p)) readRDS(p) else NULL
field <- function(f, name) if (is.null(f) || is.null(f[[name]])) NA else f[[name]]
passes <- function(nd, form) {
  thr <- if (form == "Zp") unname(th$c[as.character(nd$distance)]) else rep(1.96, nrow(nd))
  ok <- is.finite(nd$sd) & nd$sd > 0 & is.finite(nd$pred)
  out <- rep(FALSE, nrow(nd)); out[ok] <- abs(nd$pred[ok]) / nd$sd[ok] >= thr[ok]; out
}

if (task$mode == "v8") {
  root <- imp_path("v8", "fits", "sim")
  ids <- sub("[.]rds$", "", list.files(file.path(root, "x01"), pattern = "[.]rds$"))
  cat("v8 datasets with a x1 record:", length(ids), "\n")
  one <- function(id) {
    f1 <- read_or_null(fit_file(root, 1, id)); f4 <- read_or_null(fit_file(root, 4, id)); f2 <- read_or_null(fit_file(root, 2, id))
    info <- data.frame(dataset_id = id, family = f1$family, design = f1$design, landscape_id = f1$landscape_id,
                       wavelength = f1$wavelength, truth_multiple = f1$truth_multiple,
                       status1 = f1$status, status4 = if (is.null(f4)) "missing" else f4$status,
                       status2 = if (is.null(f2)) "missing" else f2$status,
                       sec1 = field(f1, "seconds"), sec4 = field(f4, "seconds"), sec2 = field(f2, "seconds"),
                       stringsAsFactors = FALSE)
    if (!identical(f1$status, "ok")) return(list(info = info, cells = NULL))
    nd <- f1$nodes; use <- nd$available & nd$distance <= 2L
    same <- function(f) !is.null(f) && identical(f$status, "ok") && identical(f$node_id, f1$node_id)
    ok4 <- same(f4); ok2 <- same(f2)
    effect <- abs(nd$truth) >= imp_power_effect
    right <- function(s) s == sign(nd$truth) & abs(nd$truth) >= imp_null_band
    s1 <- sign(nd$pred)
    rows <- list()
    add <- function(form, rule, call, s, pred) {
      for (d in 0:2) {
        k <- nd$distance == d; cl <- call & k; err <- pred - nd$truth
        rows[[length(rows) + 1L]] <<- data.frame(
          dataset_id = id, form = form, rule = rule, distance = d, nodes = sum(use & k), effect = sum(use & k & effect),
          calls = sum(cl), wrong = sum(cl & !right(s)), hit = sum(cl & effect & s == sign(nd$truth)),
          abs_err = sum(abs(err[cl])), sq_err = sum(err[cl]^2), abs_truth = sum(abs(nd$truth[cl])),
          pt = sum(pred[cl] * nd$truth[cl]), tt = sum(nd$truth[cl]^2), stringsAsFactors = FALSE)
      }
    }
    add("none", "all", use & is.finite(nd$pred), s1, nd$pred)
    for (form in c("Zp", "Z196")) {
      c1 <- use & passes(nd, form)
      add(form, "base", c1, s1, nd$pred)
      if (ok4) {
        c4 <- c1 & passes(f4$nodes, form) & sign(f4$nodes$pred) == s1 & s1 != 0
        add(form, "robust", c4, s1, nd$pred)
        if (ok2) add(form, "triple", c4 & passes(f2$nodes, form) & sign(f2$nodes$pred) == s1, s1, nd$pred)
      }
      kb <- if (f1$truth_multiple == 2 && ok2) f2 else if (f1$truth_multiple == 4 && ok4) f4 else NULL
      if (!is.null(kb)) add(form, "known", use & passes(kb$nodes, form), sign(kb$nodes$pred), kb$nodes$pred)
    }
    list(info = info, cells = do.call(rbind, rows))
  }
  res <- parallel::mclapply(ids, function(id) tryCatch(one(id), error = function(e) e), mc.cores = 8L, mc.preschedule = TRUE)
  bad <- vapply(res, inherits, logical(1), "error")
  if (any(bad)) stop(sum(bad), " errors, first: ", conditionMessage(res[[which(bad)[1]]]))
  info <- do.call(rbind, lapply(res, `[[`, "info"))
  cells <- do.call(rbind, lapply(res, `[[`, "cells"))
  dev_save_rds(list(info = info, cells = cells), out("extra_v8.rds"))
  cat("datasets", nrow(info), " cell rows", nrow(cells), "\n")
} else if (task$mode == "timing") {
  read_dir <- function(dir, label) {
    files <- list.files(dir, pattern = "[.]rds$", full.names = TRUE)
    rows <- parallel::mclapply(files, function(p) {
      f <- readRDS(p)
      data.frame(set = label, dataset_id = f$dataset_id, family = field(f, "family"), design = field(f, "design"),
                 truth_multiple = field(f, "truth_multiple"), multiple = f$multiple, status = f$status,
                 seconds = field(f, "seconds"), stringsAsFactors = FALSE)
    }, mc.cores = 8L, mc.preschedule = TRUE)
    do.call(rbind, rows)
  }
  parts <- list()
  for (m in c(1, 4, 16)) {
    parts[[length(parts) + 1L]] <- read_dir(imp_path("fits", "sim", sprintf("x%02d", m)), "v7")
    parts[[length(parts) + 1L]] <- read_dir(imp_path("fits", "salehi", sprintf("x%02d", m)), "salehi")
  }
  tm <- do.call(rbind, parts)
  dev_save_rds(tm, out("extra_timing.rds"))
  print(table(tm$set, tm$multiple, tm$status))
} else stop("mode v8 or timing")
