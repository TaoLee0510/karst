.libPaths(c("lib_known", .libPaths()))
suppressPackageStartupMessages(library(karst))
source("R/dl_karst_fit.R")
args <- commandArgs(TRUE); id <- args[[1]]
d <- readRDS(file.path("results/step1/datasets", paste0(id, ".rds")))
counts <- d$counts; storage.mode(counts) <- "integer"
chr <- d$driver$chr; ref <- d$driver$ref; dir <- d$driver$dir
variants <- list(
  hist_dt      = list(initial_state = "balance", history = d$interval),
  free         = list(initial_state = "free"),
  known_histdt = list(initial_state = "balance", history = d$interval, driver_chromosomes = chr),
  known_free   = list(initial_state = "free", driver_chromosomes = chr)
)
truth <- d$nodes
out <- list()
for (v in names(variants)) {
  set.seed(1)
  t0 <- proc.time()[["elapsed"]]
  fit <- tryCatch(do.call(karst::fit_sparse_joint, c(list(counts, dt = d$interval, beta = d$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L), variants[[v]])), error = function(e) e)
  if (inherits(fit, "error")) { cat(v, "ERROR", conditionMessage(fit), "\n"); next }
  p <- predict(fit, truth$karyotype)
  s <- dl_karst_extract(fit)$states
  k <- do.call(rbind, strsplit(s$karyotype, ".", fixed = TRUE)); u <- dir * (as.integer(k[, chr]) - ref)
  w0 <- s$major & u == 0; w1 <- s$major & u >= 1
  wt <- s$count_t0 + s$count_t1
  # edge-level recovery of the driver part over favoured-step edges among scored nodes
  kk <- do.call(rbind, strsplit(truth$karyotype, ".", fixed = TRUE)); storage.mode(kk) <- "integer"
  uu <- dir * (kk[, chr] - ref)
  lo <- which(uu == 0); hi_lab <- vapply(lo, function(i) { x <- kk[i, ]; x[chr] <- x[chr] + dir; paste(x, collapse = ".") }, "")
  m <- match(hi_lab, truth$karyotype); ok <- !is.na(m)
  dp <- p$relative_fitness[m[ok]] - p$relative_fitness[lo[ok]]; dr <- truth$truth_rate[m[ok]] - truth$truth_rate[lo[ok]]
  fin <- is.finite(dp) & is.finite(dr)
  out[[v]] <- data.frame(variant = v, seconds = round(proc.time()[["elapsed"]] - t0), history = fit$diagnostics$history, conv = fit$diagnostics$convergence,
    d_ref = weighted.mean(s$fitness_mean[w0], wt[w0]), d_fav = weighted.mean(s$fitness_mean[w1], wt[w1]),
    exp_t0_fav = sum(s$expected_t0[u >= 1]), obs_t0_fav = sum(s$count_t0[u >= 1]), exp_t1_fav = sum(s$expected_t1[u >= 1]), obs_t1_fav = sum(s$count_t1[u >= 1]),
    M1_all = sum(dp[fin] * dr[fin]) / sum(dr[fin]^2), n_edges = sum(fin),
    sig_d = dl_karst_extract(fit)$scales[["dosage"]], sig_r = dl_karst_extract(fit)$scales[["residual"]])
  out[[v]]$delta_d <- out[[v]]$d_fav - out[[v]]$d_ref
  print(out[[v]], row.names = FALSE)
}
res <- do.call(rbind, out)
tr <- d$nodes; 
cat("true mean rate diff (edges):", mean(dr[fin]), "\n")
write.table(res, file.path("/private/tmp/claude-107865/s/229659456413/scratchpad", paste0("mech1_", id, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
