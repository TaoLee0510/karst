# W3.1, exploratory, no fit: the residuals of the balance prior at the stored posterior modes of the step-1
# A0 fits (HPC, read only), recomputed in R from the extract (log expected count at the first time point, log
# birth rate, chosen history) with the template's formula. For the bend constant of K1b.
#   Rscript step3/design/probes/code/p1_balance_residuals.R > step3/design/probes/out/p1_balance_residuals.txt
# Writes step3/design/probes/out/p1_balance_residuals.tsv (one row per fed state).
study <- normalizePath("."); out_dir <- file.path(study, "step3", "design", "probes", "out")
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"))
.libPaths(c(file.path(study, "lib_bp"), .libPaths())); suppressPackageStartupMessages(library(karst)); k <- asNamespace("karst")
ds <- utils::read.delim(file.path(study, "results/step1/analysis/all/datasets.tsv"), stringsAsFactors = FALSE)
ds <- ds[ds$set %in% c("TB-D", "TB-O"), ]
log_phi1 <- function(a, b, dt) { gap <- (a - b) * dt; x <- sqrt(gap^2 + 1e-12); 0.5 * (a + b) * dt + 0.5 * x + log(dt) + log((1 - exp(-x)) / x) }
lse <- function(v) { m <- max(v); m + log(sum(exp(v - m))) }
rows <- list()
for (i in seq_len(nrow(ds))) {
  id <- ds$dataset_id[[i]]
  f <- if (ds$set[[i]] == "TB-D") file.path(study, "results/step1/fits/tbd_base/A0", paste0(id, ".rds")) else file.path(study, "results/step1/fits/tbo/A0", paste0(id, ".rds"))
  x <- readRDS(f); e <- x$extract; st <- e$states
  if (is.null(st) || !identical(e$initial_state, "balance")) next
  kar <- do.call(rbind, lapply(strsplit(st$karyotype, ".", fixed = TRUE), as.integer))
  ker <- k$sparse_division_kernel(kar, 5e-5)
  n_major <- sum(st$major); stopifnot(all(st$major[seq_len(n_major)]), !any(st$major[-seq_len(n_major)]))
  zeta <- log(st$expected_t0); g <- st$log_birth; h <- e$history
  net <- (2 * exp(ker$log_self) - 1) * exp(g)
  use <- ker$from <= n_major & ker$to > n_major
  term <- log(2) + ker$log_prob[use] + g[ker$from[use]] + zeta[ker$from[use]] - net[ker$from[use]] * h + log_phi1(net[ker$to[use]], net[ker$from[use]], h)
  start <- tapply(term, ker$to[use], lse)
  j <- as.integer(names(start))
  u <- NA
  if (ds$set[[i]] == "TB-D" && ds$role[[i]] == "driver") {
    d <- readRDS(file.path(drv, "results/step1/datasets", paste0(id, ".rds")))
    u <- d$driver$dir[[1L]] * (kar[j, d$driver$chr[[1L]]] - d$driver$ref[[1L]]) >= 1
  }
  rows[[length(rows) + 1L]] <- data.frame(dataset_id = id, set = ds$set[[i]], role = ds$role[[i]], timing = ds$timing[[i]], scenario_class = ds$scenario_class[[i]],
                                          convergence = e$convergence, history = h, interval = ds$interval[[i]],
                                          count_t0 = st$count_t0[j], count_t1 = st$count_t1[j], residual = zeta[j] - as.numeric(start), favoured = u, stringsAsFactors = FALSE)
}
r <- do.call(rbind, rows)
utils::write.table(r, file.path(out_dir, "p1_balance_residuals.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
r$group <- ifelse(r$set == "TB-O", paste("TB-O", r$scenario_class), paste("TB-D", r$role, r$timing))
r$kind <- ifelse(r$count_t0 > 0, "seen at t0", ifelse(r$count_t1 > 0, "seen only later", "never seen"))
q <- function(x) paste(format(round(stats::quantile(x, c(0.01, 0.05, 0.25, 0.5, 0.75, 0.95, 0.99), na.rm = TRUE, names = FALSE), 2), nsmall = 2), collapse = " ")
cat("balance residual = log expected count at the first time point minus its balance value (units of balance_sd = 1)\n")
cat("quantiles: 1% 5% 25% 50% 75% 95% 99%\n\n")
for (g in sort(unique(r$group))) {
  s <- r[r$group == g, ]
  cat(sprintf("%-20s fed states %7d | residual: %s | share |r| > 1: %.4f, > 1.5: %.4f, > 2: %.4f, > 3: %.4f\n", g, nrow(s), q(s$residual), mean(abs(s$residual) > 1), mean(abs(s$residual) > 1.5), mean(abs(s$residual) > 2), mean(abs(s$residual) > 3)))
  for (kd in c("never seen", "seen at t0", "seen only later")) { t <- s[s$kind == kd, ]
    if (nrow(t)) cat(sprintf("   %-16s n=%7d (%.3f) | residual: %s | |r| > 1: %.3f, > 2: %.3f | sum of r^2 share: %.3f\n", kd, nrow(t), nrow(t) / nrow(s), q(t$residual), mean(abs(t$residual) > 1), mean(abs(t$residual) > 2), sum(t$residual^2) / sum(s$residual^2))) }
}
cat("\nTB-D drivers, favoured fed states (u >= 1) against the others:\n")
for (ti in c("a", "b")) for (fv in c(TRUE, FALSE)) { s <- r[r$set == "TB-D" & r$role == "driver" & r$timing == ti & r$favoured %in% fv, ]
  cat(sprintf("   %s favoured=%-5s n=%7d | residual: %s | |r| > 1: %.3f, > 2: %.3f | mean r^2 %.3f\n", ti, fv, nrow(s), q(s$residual), mean(abs(s$residual) > 1), mean(abs(s$residual) > 2), mean(s$residual^2))) }
cat("\nPer data set: share of the summed squared residual carried by states with |r| > 1.5 (median over data sets), and number of such states (median, 95%)\n")
per <- do.call(rbind, lapply(split(r, r$dataset_id), function(s) data.frame(group = s$group[[1L]], share = sum(s$residual[abs(s$residual) > 1.5]^2) / sum(s$residual^2), n_far = sum(abs(s$residual) > 1.5), n = nrow(s), ss = sum(s$residual^2))))
for (g in sort(unique(per$group))) { s <- per[per$group == g, ]
  cat(sprintf("%-20s data sets %3d | share: %.3f | far states: median %.0f, 95%% %.0f | fed states median %.0f | sum r^2 median %.1f\n", g, nrow(s), stats::median(s$share, na.rm = TRUE), stats::median(s$n_far), stats::quantile(s$n_far, 0.95), stats::median(s$n), stats::median(s$ss))) }
