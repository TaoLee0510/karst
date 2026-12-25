# W0.1: tables of the refits (survey 4.4 and 4.6) from w01/refits/*.rds.
# Written by W0.1 (claude-opus-5-5) before reading pilot/code/. Light; one process.

STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433"
DRV <- "/Users/4482173/Documents/GitHub/karst/dev/driver_landscape_20261204_1610"
BENCH <- "/Users/4482173/Documents/GitHub/karst/benchmark/benchmark_rc/Code/rc/own/benchmark/sparse_two_timepoint"
source(file.path(BENCH, "landscape.R"))   # stt_parse_karyotypes, stt_format_karyotypes
source(file.path(BENCH, "score.R"))       # stt_score_predictions
OUT <- file.path(STUDY, "w01/tables")
parse_k <- function(x) do.call(rbind, lapply(strsplit(x, ".", fixed = TRUE), as.integer))

args <- commandArgs(trailingOnly = TRUE)
SRC <- if (length(args)) args[[1]] else "refits"   # "refits" (Mac refits) or "stored" (HPC fits)
TAG <- if (SRC == "refits") "" else paste0("_", SRC)
files <- list.files(file.path(STUDY, "w01", SRC), pattern = "__.*\\.rds$", full.names = TRUE)
drv_rows <- list(); ctl_rows <- list()
for (f in files) {
  r <- readRDS(f)
  d <- readRDS(file.path(DRV, "results/step1/datasets", paste0(r$dataset_id, ".rds")))
  if (r$status != "ok") { cat("FAILED", r$dataset_id, r$variant, r$message, "\n"); next }
  nodes <- d$nodes
  truth <- setNames(nodes$truth_rate, nodes$karyotype)
  pred <- setNames(r$prediction$relative_fitness, r$prediction$karyotype)
  st <- r$summary
  # stored HPC fit of the same data set, for the reproduction check
  stored <- NA_real_
  sm <- c(def = "karst_default", known = "karst_known")[r$variant]
  if (!is.na(sm)) {
    sf <- file.path(DRV, "results/step1/fits", sm, paste0(r$dataset_id, ".rds"))
    if (file.exists(sf)) {
      s <- readRDS(sf)$prediction
      stored <- max(abs(s$fitness - pred[s$karyotype]))
    }
  }
  if (identical(d$role, "control")) {
    p <- data.frame(karyotype = names(pred), fitness = unname(pred))
    b <- nodes[nodes$benchmark_set, ]
    sc <- stt_score_predictions(b, b$truth_rate, p)$metrics
    sc <- sc[sc$stratum %in% c("d0", "d1", "d2"), ]
    ctl_rows[[length(ctl_rows) + 1]] <- data.frame(
      dataset_id = r$dataset_id, variant = r$variant, history = r$history, convergence = r$convergence,
      rel_d0 = sc$rmse[1] / sc$rmse_zero[1], rel_d1 = sc$rmse[2] / sc$rmse_zero[2], rel_d2 = sc$rmse[3] / sc$rmse_zero[3],
      max_abs_diff_stored = stored)
    next
  }
  chr <- d$driver$chr; dir <- d$driver$dir; ref <- d$driver$ref
  kk <- parse_k(st$karyotype)
  st$u <- dir * (kk[, chr] - ref)
  st$truth <- truth[st$karyotype]
  maj <- st[st$major, ]
  fav <- maj[maj$u >= 1, ]; ref0 <- maj[maj$u == 0, ]
  w <- function(x) x$count_t0 + x$count_t1
  wm <- function(x, col) sum(w(x) * x[[col]]) / sum(w(x))
  true_diff <- wm(fav, "truth") - wm(ref0, "truth")
  fit_diff <- wm(fav, "relative_fitness") - wm(ref0, "relative_fitness")
  favd <- st[st$u >= 1, ]
  # all favoured-step pairs among the scored karyotypes
  kn <- parse_k(nodes$karyotype)
  un <- dir * (kn[, chr] - ref)
  lo <- which(un == 0)
  hi_k <- kn[lo, , drop = FALSE]; hi_k[, chr] <- hi_k[, chr] + dir
  hi_lab <- stt_format_karyotypes(hi_k)
  hit <- hi_lab %in% nodes$karyotype
  lo_lab <- nodes$karyotype[lo][hit]; hi_lab <- hi_lab[hit]
  dr <- truth[hi_lab] - truth[lo_lab]; dp <- pred[hi_lab] - pred[lo_lab]
  ok <- is.finite(dp) & is.finite(dr)
  drv_rows[[length(drv_rows) + 1]] <- data.frame(
    dataset_id = r$dataset_id, variant = r$variant, history = r$history, convergence = r$convergence,
    n_fav_major = nrow(fav), n_ref_major = nrow(ref0),
    true_major_diff = true_diff, major_recovery = fit_diff / true_diff,
    counted_fav_t0 = sum(favd$count_t0), expected_fav_t0 = sum(favd$expected_t0),
    expected_fav_major_t0 = sum(fav$expected_t0),
    all_pairs = sum(dp[ok] * dr[ok]) / sum(dr[ok]^2), n_pairs = sum(ok),
    residual_scale = unname(r$scales["residual"]), fitted_birth_rate = r$fitted_birth_rate,
    max_abs_diff_stored = stored)
}
drv <- do.call(rbind, drv_rows); ctl <- do.call(rbind, ctl_rows)
order_v <- c("def", "known", "known_hint", "known_free", "known_hint_nc", "known_hint_bsd3", "known_free_nc",
             "known_free_nc_l7", "def_free_nc_l7", "def_nc", "def_hint", "def_free", "def_free_nc")
drv <- drv[order(drv$dataset_id, match(drv$variant, order_v)), ]
ctl <- ctl[order(ctl$dataset_id, match(ctl$variant, order_v)), ]
write.table(drv, file.path(OUT, paste0("T4_refits", TAG, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
write.table(ctl, file.path(OUT, paste0("T46_controls", TAG, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
options(width = 200)
print(format(drv, digits = 3)); print(format(ctl, digits = 3))
