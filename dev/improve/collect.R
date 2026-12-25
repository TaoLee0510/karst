#!/usr/bin/env Rscript
# Collection of dev/improve/PLAN.md on the HPC (8 CPUs): one row per v7
# dataset with the counts of item 2 (calls of forms P and I, baseline x1 and
# robust over x1, x4, x16) and the outcome and features of item 3 (the x1
# fit's R and status, count and fit features, S_B and the high-frequency share
# from the v7 statistics); and the real-data and paper records.
#   Rscript dev/improve/collect.R TASK_FILE ID   (column: part = sim | real)
# Output: DEV_RESULTS/improve/collect/<part>.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
source(file.path(dev_repo, "dev", "realdata", "noise", "v7", "common_v7.R"))
fits_dir <- imp_path("fits")
read_or_null <- function(p) if (file.exists(p)) readRDS(p) else NULL
fit_file <- function(kind, m, id) file.path(fits_dir, kind, sprintf("x%02d", as.integer(m)), paste0(gsub("[^A-Za-z0-9_.-]", "_", id), ".rds"))
# v7 statistics: S_B and the high-frequency share, by family and id
stats <- unlist(lapply(list.files(v7_path("stats"), pattern = "[.]rds$", full.names = TRUE), readRDS), recursive = FALSE)
stats <- Filter(function(r) identical(r$status, "ok"), stats)
st_key <- vapply(stats, function(r) paste(r$family, r$dataset_id), "")
st_SB <- vapply(stats, function(r) r$stats$S_B, 0)
st_H <- vapply(stats, function(r) r$stats$H / (r$stats$n0 + r$stats$n1), 0)
names(st_SB) <- names(st_H) <- st_key
calls <- function(f, form) {
  if (form == "P") abs(f$pred) >= imp_delta else is.finite(f$sd) & f$sd > 0 & abs(f$pred) > stats::qnorm(0.975) * f$sd
}

if (task$part == "sim") {
  tasks <- utils::read.delim(file.path(dev_repo, "dev", "improve", "tasks", "fits_sim.tsv"), stringsAsFactors = FALSE)
  ids <- unique(tasks[, c("family", "dataset_id")])
  one <- function(i) {
    fam <- ids$family[i]; id <- ids$dataset_id[i]
    f <- lapply(imp_multiples, function(m) read_or_null(fit_file("sim", m, id)))
    f1 <- f[[1]]
    if (is.null(f1)) return(data.frame(family = fam, dataset_id = id, status1 = "missing", stringsAsFactors = FALSE))
    base <- data.frame(family = fam, dataset_id = id, design = f1$design, half = f1$half, landscape_id = f1$landscape_id,
                       wavelength = f1$wavelength, truth_multiple = f1$truth_multiple, bottleneck = f1$bottleneck,
                       interval = f1$interval, depth_t0 = f1$depth_t0, depth_t1 = f1$depth_t1, status1 = f1$status,
                       status4 = if (is.null(f[[2]])) "missing" else f[[2]]$status,
                       status16 = if (is.null(f[[3]])) "missing" else f[[3]]$status, stringsAsFactors = FALSE)
    base$S_B <- unname(st_SB[paste(fam, id)]); base$high_share <- unname(st_H[paste(fam, id)])
    if (!is.null(f1$features)) base <- cbind(base, f1$features)
    if (!identical(f1$status, "ok")) return(base)
    met <- f1$metrics; ratio <- met$rmse / met$rmse_zero
    base$R <- mean(ratio[is.finite(ratio)]); base$R_d0 <- ratio[met$stratum == "d0"][1]
    base$n_major <- f1$n_major
    nd <- f1$nodes; use <- nd$available & nd$distance <= 2L
    robust_ok <- all(vapply(f[2:3], function(g) !is.null(g) && identical(g$status, "ok") &&
                              identical(g$node_id, f1$node_id), logical(1)))
    effect <- abs(nd$truth) >= imp_power_effect
    for (form in c("P", "I")) {
      cb <- use & calls(nd, form)
      sb <- sign(nd$pred)
      wrong <- function(cl, s) cl & !(s == sign(nd$truth) & abs(nd$truth) >= imp_null_band)
      if (robust_ok) {
        c4 <- calls(f[[2]]$nodes, form); c16 <- calls(f[[3]]$nodes, form)
        same <- sign(f[[2]]$nodes$pred) == sb & sign(f[[3]]$nodes$pred) == sb & sb != 0
        cr <- cb & c4 & c16 & same
      } else cr <- rep(FALSE, length(cb))
      base[[paste0(form, "_nodes")]] <- sum(use)
      base[[paste0(form, "_base_calls")]] <- sum(cb); base[[paste0(form, "_base_wrong")]] <- sum(wrong(cb, sb))
      base[[paste0(form, "_rob_calls")]] <- sum(cr); base[[paste0(form, "_rob_wrong")]] <- sum(wrong(cr, sb))
      base[[paste0(form, "_effect")]] <- sum(use & effect)
      base[[paste0(form, "_base_hit")]] <- sum(cb & effect & sb == sign(nd$truth))
      base[[paste0(form, "_rob_hit")]] <- sum(cr & effect & sb == sign(nd$truth))
    }
    base$robust_ok <- robust_ok
    base
  }
  rows <- parallel::mclapply(seq_len(nrow(ids)), one, mc.cores = 8L, mc.preschedule = TRUE)
  bad <- vapply(rows, inherits, logical(1), "try-error")
  if (any(bad)) stop(sum(bad), " collection errors, first: ", as.character(rows[[which(bad)[1]]]))
  all_cols <- unique(unlist(lapply(rows, names)))
  out <- do.call(rbind, lapply(rows, function(r) { r[setdiff(all_cols, names(r))] <- NA; r[all_cols] }))
  dev_save_rds(out, imp_path("collect", "sim.rds"))
  cat("sim rows", nrow(out), "\n"); print(table(out$status1, useNA = "ifany"))
} else if (task$part == "real") {
  tasks <- utils::read.delim(file.path(dev_repo, "dev", "improve", "tasks", "fits_real.tsv"), stringsAsFactors = FALSE)
  feat_rows <- lapply(which(tasks$multiple == 1), function(i) {
    r <- read_or_null(fit_file(tasks$kind[i], 1, tasks$dataset_id[i]))
    row <- data.frame(kind = tasks$kind[i], dataset_id = tasks$dataset_id[i], status1 = if (is.null(r)) "missing" else r$status,
                      stringsAsFactors = FALSE)
    fam <- tasks$kind[i]
    row$S_B <- unname(st_SB[paste(fam, tasks$dataset_id[i])]); row$high_share <- unname(st_H[paste(fam, tasks$dataset_id[i])])
    if (!is.null(r$features)) row <- cbind(row, r$features)
    if (!is.null(r$truth_multiple)) { row$truth_multiple <- r$truth_multiple; row$window <- r$window; row$depth <- r$depth }
    row
  })
  all_cols <- unique(unlist(lapply(feat_rows, names)))
  feats <- do.call(rbind, lapply(feat_rows, function(r) { r[setdiff(all_cols, names(r))] <- NA; r[all_cols] }))
  sal <- unique(tasks$dataset_id[tasks$kind == "salehi"])
  sal_calls <- lapply(stats::setNames(sal, sal), function(id) {
    f <- lapply(imp_multiples, function(m) read_or_null(fit_file("salehi", m, id)))
    ok <- vapply(f, function(g) !is.null(g) && identical(g$status, "ok"), logical(1))
    if (!ok[1]) return(NULL)
    p1 <- f[[1]]$predictions
    out <- data.frame(karyotype = p1$karyotype, cells = p1$cells, pred1 = p1$pred, sd1 = p1$sd, stringsAsFactors = FALSE)
    for (k in 2:3) {
      if (ok[k]) { pk <- f[[k]]$predictions; j <- match(out$karyotype, pk$karyotype)
        out[[paste0("pred", imp_multiples[k])]] <- pk$pred[j]; out[[paste0("sd", imp_multiples[k])]] <- pk$sd[j]
      } else { out[[paste0("pred", imp_multiples[k])]] <- NA_real_; out[[paste0("sd", imp_multiples[k])]] <- NA_real_ }
    }
    out
  })
  dev_save_rds(list(features = feats, salehi_calls = Filter(Negate(is.null), sal_calls)), imp_path("collect", "real.rds"))
  cat("real feature rows", nrow(feats), "; salehi with calls", sum(!vapply(sal_calls, is.null, logical(1))), "\n")
  print(table(feats$kind, feats$status1))
} else stop("unknown part")
