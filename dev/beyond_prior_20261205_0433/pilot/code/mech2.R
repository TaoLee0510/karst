.libPaths(c("lib_known", .libPaths()))
suppressPackageStartupMessages(library(karst)); source("R/dl_karst_fit.R")
args <- commandArgs(TRUE); id <- args[[1]]
d <- readRDS(file.path("results/step1/datasets", paste0(id, ".rds")))
counts <- d$counts; storage.mode(counts) <- "integer"
chr <- d$driver$chr; ref <- d$driver$ref; dir <- d$driver$dir
orig <- get("sparse_joint_initial_prior_matrix", asNamespace("karst"))
no_later <- function(y, initial_frequency, depth = colSums(y)) {   # in-memory only: no "seen later" centring
  y0 <- y[, 1L]; seen <- y0 > 0
  list(mean = ifelse(seen, log(pmax(y0, 1)), log(depth[[1L]]) + initial_frequency[[1L]]), sd = ifelse(seen, 10, initial_frequency[[2L]]))
}
variants <- list(
  known_histdt_nolater   = list(over = TRUE,  a = list(initial_state = "balance", history = d$interval, driver_chromosomes = chr)),
  known_free_nolater     = list(over = TRUE,  a = list(initial_state = "free", driver_chromosomes = chr)),
  known_free_nolater_1e7 = list(over = TRUE,  a = list(initial_state = "free", driver_chromosomes = chr, initial_frequency = c(mean = log(1e-7), sd = 3))),
  known_histdt_bsd3      = list(over = FALSE, a = list(initial_state = "balance", history = d$interval, driver_chromosomes = chr, balance_sd = 3)),
  histdt_nolater         = list(over = TRUE,  a = list(initial_state = "balance", history = d$interval)),
  free_nolater_1e7       = list(over = TRUE,  a = list(initial_state = "free", initial_frequency = c(mean = log(1e-7), sd = 3)))
)
truth <- d$nodes; out <- list()
for (v in names(variants)) {
  assignInNamespace("sparse_joint_initial_prior_matrix", if (variants[[v]]$over) no_later else orig, "karst")
  set.seed(1); t0 <- proc.time()[["elapsed"]]
  fit <- tryCatch(suppressWarnings(do.call(karst::fit_sparse_joint, c(list(counts, dt = d$interval, beta = d$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L), variants[[v]]$a))), error = function(e) e)
  if (inherits(fit, "error")) { cat(v, "ERROR", conditionMessage(fit), "\n"); next }
  p <- predict(fit, truth$karyotype); ex <- dl_karst_extract(fit); s <- ex$states
  k <- do.call(rbind, strsplit(s$karyotype, ".", fixed = TRUE)); u <- dir * (as.integer(k[, chr]) - ref)
  w0 <- s$major & u == 0; w1 <- s$major & u >= 1; wt <- s$count_t0 + s$count_t1
  kk <- do.call(rbind, strsplit(truth$karyotype, ".", fixed = TRUE)); storage.mode(kk) <- "integer"; uu <- dir * (kk[, chr] - ref)
  lo <- which(uu == 0); hi_lab <- vapply(lo, function(i) { x <- kk[i, ]; x[chr] <- x[chr] + dir; paste(x, collapse = ".") }, "")
  m <- match(hi_lab, truth$karyotype); ok <- !is.na(m)
  dp <- p$relative_fitness[m[ok]] - p$relative_fitness[lo[ok]]; dr <- truth$truth_rate[m[ok]] - truth$truth_rate[lo[ok]]; fin <- is.finite(dp) & is.finite(dr)
  out[[v]] <- data.frame(id = id, variant = v, seconds = round(proc.time()[["elapsed"]] - t0), conv = fit$diagnostics$convergence,
    delta_d = weighted.mean(s$fitness_mean[w1], wt[w1]) - weighted.mean(s$fitness_mean[w0], wt[w0]), d_ref = weighted.mean(s$fitness_mean[w0], wt[w0]),
    exp_t0_fav = sum(s$expected_t0[u >= 1]), obs_t0_fav = sum(s$count_t0[u >= 1]), exp_t0_fav_major = sum(s$expected_t0[w1]), obs_t0_fav_major = sum(s$count_t0[w1]),
    M1_all = sum(dp[fin] * dr[fin]) / sum(dr[fin]^2), sig_d = ex$scales[["dosage"]], sig_r = ex$scales[["residual"]])
  print(out[[v]], row.names = FALSE, digits = 3)
}
write.table(do.call(rbind, out), file.path("/private/tmp/claude-107865/s/229659456413/scratchpad", paste0("mech2_", id, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
cat("true mean rate diff:", mean(dr[fin]), "\n")
