#!/usr/bin/env Rscript
# Collect of dev/improve/sdcal/PLAN.md on the HPC (8 CPUs), one fit set and multiple:
#   per dataset: meta, observables, checks;
#   per dataset and distance: the current symmetric interval (inner and outer
#     misses, opposite sign), Z' calls (frozen t2b c_d) and z >= 1.96 calls, and
#     a table by current z;
#   per dataset, distance, floor constant f and deficit d on a grid: calls,
#     wrong calls, hits and inner misses of the inner side
#     sqrt(model sd^2 + (d * relative)^2 + (f * birth rate * (1 + shell))^2),
#     the outer side being the reported sd. All against KARST's reference.
#   Rscript dev/improve/sdcal/collect_sdcal.R TASK_FILE ID   (columns: set, multiple)
# Output: DEV_RESULTS/improve/sdcal/collect_<set>_x<m>.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
th <- readRDS(imp_path("t2b", "thresholds.rds"))
z <- stats::qnorm(0.975)
G <- seq(0, 2.5, by = 0.025)
Fv <- c(0, 0.003, 0.006, 0.009, 0.0135, 0.018)
stats_names <- c("calls", "wrong", "hit", "miss")
m <- as.integer(task$multiple)
dir <- imp_path("sdcal", "fits", task$set, sprintf("x%02d", m))
files <- list.files(dir, pattern = "[.]rds$", full.names = TRUE)
cat(task$set, "x", m, ": files", length(files), "\n")
old_file <- function(id) imp_path("fits", "sim", "x01", paste0(gsub("[^A-Za-z0-9_.-]", "_", id), ".rds"))
count_above <- function(thr) {   # number of nodes with thr > G[j], for every j
  i <- findInterval(thr, G, left.open = TRUE)
  rev(cumsum(rev(tabulate(i, nbins = length(G)))))
}

one <- function(p) {
  f <- readRDS(p)
  ob <- if (is.null(f$observables)) NULL else f$observables
  meta <- data.frame(dataset_id = f$dataset_id, family = f$family, design = f$design %||% NA_character_,
                     landscape_id = f$landscape_id %||% NA_character_, wavelength = f$wavelength %||% NA_real_,
                     truth_multiple = f$truth_multiple %||% NA_real_, depth_t0 = f$depth_t0 %||% NA_real_,
                     depth_t1 = f$depth_t1 %||% NA_real_, interval = f$interval %||% NA_real_, status = f$status,
                     seconds = f$seconds %||% NA_real_, S_B = f$S_B %||% NA_real_,
                     obs_snr = ob$obs_snr %||% NA_real_, obs_spread = ob$obs_spread %||% NA_real_,
                     trend_resid = ob$trend_resid %||% NA_real_, birth_rate = ob$birth_rate %||% NA_real_,
                     ref_check = f$checks$reference %||% NA_real_, sd_check = f$checks$sd %||% NA_real_,
                     old_pred_diff = NA_real_, stringsAsFactors = FALSE)
  if (!identical(f$status, "ok")) return(list(meta = meta))
  nd <- f$nodes
  if (task$set == "v7" && m == 1L && file.exists(old_file(f$dataset_id))) {
    o <- readRDS(old_file(f$dataset_id))
    if (identical(o$status, "ok") && nrow(o$nodes) == nrow(nd))
      meta$old_pred_diff <- max(abs(o$nodes$pred - nd$pred_score), na.rm = TRUE)
  }
  b <- meta$birth_rate
  r <- nd$rel; t <- nd$truth_karst; ms <- nd$model_sd; s <- nd$sd
  ok <- nd$available & is.finite(r) & r != 0 & is.finite(ms) & is.finite(s) & s > 0 & is.finite(t)
  sg <- sign(r)
  wrong <- sg != sign(t) | abs(t) < imp_null_band
  effect <- abs(t) >= imp_power_effect
  hit <- effect & sg == sign(t)
  lo <- r - z * s; hi <- r + z * s
  inner <- ifelse(sg > 0, t < lo, t > hi); outer <- ifelse(sg > 0, t > hi, t < lo)
  opposite <- sign(t) != sg & abs(t) >= imp_null_band
  zc <- abs(r) / s
  zp <- zc >= unname(th$c[as.character(nd$distance)])
  z196 <- zc >= z
  dist <- do.call(rbind, lapply(0:2, function(d) { k <- ok & nd$distance == d
    data.frame(dataset_id = f$dataset_id, distance = d, nodes = sum(k), effect = sum(k & effect),
               inner_cur = sum(k & inner), outer_cur = sum(k & outer), opposite = sum(k & opposite),
               zp_calls = sum(k & zp), zp_wrong = sum(k & zp & wrong), zp_hit = sum(k & zp & hit),
               z196_calls = sum(k & z196), z196_wrong = sum(k & z196 & wrong),
               sd_mismatch = sum(k & abs(nd$sd_recon - s) > 1e-8 * pmax(1, s), na.rm = TRUE))
  }))
  zb <- cut(zc, c(0, 0.25, 0.5, 0.75, 1, 1.25, 1.5, 1.75, 2, Inf), right = FALSE)
  zbin <- do.call(rbind, lapply(0:2, function(d) { k <- ok & nd$distance == d
    if (!any(k)) return(NULL)
    a <- data.frame(bin = zb[k], inner = inner[k], opposite = opposite[k], wrong = wrong[k])
    g <- split(a, a$bin, drop = TRUE)
    data.frame(dataset_id = f$dataset_id, distance = d, bin = names(g), nodes = vapply(g, nrow, integer(1)),
               inner = vapply(g, function(y) sum(y$inner), integer(1)),
               opposite = vapply(g, function(y) sum(y$opposite), integer(1)),
               wrong = vapply(g, function(y) sum(y$wrong), integer(1)), stringsAsFactors = FALSE)
  }))
  h <- array(0L, c(3L, length(Fv), length(G), 4L), dimnames = list(0:2, Fv, G, stats_names))
  gin <- (r - t) * sg
  for (fi in seq_along(Fv)) {
    fl <- Fv[fi] * b * (1 + nd$shell)
    a_call <- 1 / z^2 - (ms^2 + fl^2) / r^2
    d_call <- ifelse(ok & a_call > 0, sqrt(pmax(a_call, 0)), -1)
    a_miss <- ifelse(gin > 0, (gin^2 / z^2 - ms^2 - fl^2) / r^2, -1)
    d_miss <- ifelse(ok & a_miss > 0, sqrt(pmax(a_miss, 0)), -1)
    for (d in 0:2) {
      k <- nd$distance == d
      h[d + 1L, fi, , "calls"] <- count_above(d_call[k])
      h[d + 1L, fi, , "wrong"] <- count_above(d_call[k & wrong])
      h[d + 1L, fi, , "hit"] <- count_above(d_call[k & hit])
      h[d + 1L, fi, , "miss"] <- count_above(d_miss[k])
    }
  }
  list(meta = meta, dist = dist, zbin = zbin, hist = h)
}
`%||%` <- function(a, b) if (is.null(a)) b else a
res <- parallel::mclapply(files, function(p) tryCatch(one(p), error = function(e) e), mc.cores = 8L, mc.preschedule = TRUE)
bad <- vapply(res, inherits, logical(1), "error")
if (any(bad)) stop(sum(bad), " errors, first: ", conditionMessage(res[[which(bad)[1]]]))
meta <- do.call(rbind, lapply(res, `[[`, "meta"))
dist <- do.call(rbind, lapply(res, `[[`, "dist"))
zbin <- do.call(rbind, lapply(res, `[[`, "zbin"))
okh <- vapply(res, function(x) !is.null(x$hist), logical(1))
hist <- array(0L, c(sum(okh), 3L, length(Fv), length(G), 4L))
for (i in seq_len(sum(okh))) hist[i, , , , ] <- res[okh][[i]]$hist
dimnames(hist) <- list(vapply(res[okh], function(x) x$meta$dataset_id, ""), 0:2, Fv, G, stats_names)
dev_save_rds(list(meta = meta, dist = dist, zbin = zbin, hist = hist, grid = G, floors = Fv),
             imp_path("sdcal", sprintf("collect_%s_x%02d.rds", task$set, m)))
cat("datasets", nrow(meta), " ok", sum(meta$status == "ok"), " with hist", sum(okh), "\n")
print(table(meta$status))
