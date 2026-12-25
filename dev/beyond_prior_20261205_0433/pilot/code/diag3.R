man <- read.delim("results/step1/manifest.tsv", stringsAsFactors = FALSE)
man <- man[man$set == "main" & man$role == "driver" & man$arm %in% c("A1","A2","A3"), ]
one <- function(id) {
  d <- readRDS(file.path("results/step1/datasets", paste0(id, ".rds")))
  chr <- d$driver$chr[1]; ref <- d$driver$ref[1]; dir <- d$driver$dir[1]; s_true <- log(d$driver$m[1])
  out <- list()
  for (ft in c("karst_default", "karst_known")) {
    p <- file.path("results/step1/fits", ft, paste0(id, ".rds")); if (!file.exists(p)) next
    e <- readRDS(p)$extract; s <- e$states
    k <- do.call(rbind, strsplit(s$karyotype, ".", fixed = TRUE)); u <- dir * (as.integer(k[, chr]) - ref)
    w0 <- s$major & u == 0; w1 <- s$major & u == 1; wt <- s$count_t0 + s$count_t1
    co <- e$coefficients; dos <- co$estimate[co$term == "dosage" & co$chromosome %in% chr]; cur <- co$estimate[co$term == "curvature" & co$chromosome %in% chr]
    xb <- e$centre[chr]
    step_g <- dos * dir + cur * ((ref + dir - xb)^2 - (ref - xb)^2)
    out[[ft]] <- data.frame(dataset_id = id, fit = ft, timing = d$timing, arm = d$arm, tp = d$timepoint_label, depth = d$depth_label, landscape = d$landscape_id,
      interval = d$interval, history = e$history, conv = e$convergence, n_major0 = sum(w0), n_major1 = sum(w1),
      d_ref = if (any(w0)) weighted.mean(s$fitness_mean[w0], wt[w0]) else NA, d_fav = if (any(w1)) weighted.mean(s$fitness_mean[w1], wt[w1]) else NA,
      obs_t0_fav = sum(s$count_t0[u >= 1]), exp_t0_fav = sum(s$expected_t0[u >= 1]), obs_t1_fav = sum(s$count_t1[u >= 1]), exp_t1_fav = sum(s$expected_t1[u >= 1]),
      obs_t0_ref = sum(s$count_t0[u <= 0]), exp_t0_ref = sum(s$expected_t0[u <= 0]), obs_t1_ref = sum(s$count_t1[u <= 0]), exp_t1_ref = sum(s$expected_t1[u <= 0]),
      step_g = step_g, s_true = s_true, sig_d = e$scales[["dosage"]], sig_r = e$scales[["residual"]], n_states = nrow(s), n_dropped = length(e$dropped),
      cells_t0 = sum(d$counts[, 1]), cells_t1 = sum(d$counts[, 2]), stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}
res <- do.call(rbind, lapply(man$dataset_id, function(id) tryCatch(one(id), error = function(e) NULL)))
write.table(res, "/private/tmp/claude-107865/s/229659456413/scratchpad/diag3.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat(nrow(res), "rows\n")
