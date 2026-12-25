# The stored HPC fits of the pilot data sets, measured exactly as code/mech1.R measures its refits.
study <- "/Users/4482173/Documents/GitHub/karst/dev/driver_landscape_20261204_1610"
ids <- unique(sub("^mech[12]_", "", sub("\\.tsv$", "", list.files("out", pattern = "^mech[12]_.*tsv$"))))
rows <- list()
for (id in ids) {
  d <- readRDS(file.path(study, "results/step1/datasets", paste0(id, ".rds")))
  chr <- d$driver$chr; ref <- d$driver$ref; dir <- d$driver$dir; truth <- d$nodes
  kk <- do.call(rbind, strsplit(truth$karyotype, ".", fixed = TRUE)); storage.mode(kk) <- "integer"; uu <- dir * (kk[, chr] - ref)
  lo <- which(uu == 0); hi_lab <- vapply(lo, function(i) { x <- kk[i, ]; x[chr] <- x[chr] + dir; paste(x, collapse = ".") }, "")
  m <- match(hi_lab, truth$karyotype); ok <- !is.na(m)
  dr <- truth$truth_rate[m[ok]] - truth$truth_rate[lo[ok]]
  for (ft in c("karst_default", "karst_known")) {
    f <- readRDS(file.path(study, "results/step1/fits", ft, paste0(id, ".rds"))); s <- f$extract$states
    p <- f$prediction[match(truth$karyotype, f$prediction$karyotype), ]
    dp <- p$fitness[m[ok]] - p$fitness[lo[ok]]; fin <- is.finite(dp) & is.finite(dr)
    k <- do.call(rbind, strsplit(s$karyotype, ".", fixed = TRUE)); u <- dir * (as.integer(k[, chr]) - ref)
    w0 <- s$major & u == 0; w1 <- s$major & u >= 1; wt <- s$count_t0 + s$count_t1
    rows[[length(rows) + 1L]] <- data.frame(id = id, variant = paste0("stored_", sub("karst_", "", ft)), history = f$extract$history, conv = f$extract$convergence,
      delta_d = weighted.mean(s$fitness_mean[w1], wt[w1]) - weighted.mean(s$fitness_mean[w0], wt[w0]), d_ref = weighted.mean(s$fitness_mean[w0], wt[w0]),
      exp_t0_fav = sum(s$expected_t0[u >= 1]), obs_t0_fav = sum(s$count_t0[u >= 1]), M1_all = sum(dp[fin] * dr[fin]) / sum(dr[fin]^2),
      sig_d = f$extract$scales[["dosage"]], sig_r = f$extract$scales[["residual"]], true_delta = mean(dr[fin]), interval = d$interval, n_edges = sum(fin),
      # the true rate difference between the same majors, with the same weights
      true_delta_major = weighted.mean(truth$truth_rate[match(s$karyotype[w1], truth$karyotype)], wt[w1]) -
        weighted.mean(truth$truth_rate[match(s$karyotype[w0], truth$karyotype)], wt[w0]),
      true_ref_rate = weighted.mean(truth$truth_rate[match(s$karyotype[w0], truth$karyotype)], wt[w0]))
  }
}
write.table(do.call(rbind, rows), "out/stored_rows.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
