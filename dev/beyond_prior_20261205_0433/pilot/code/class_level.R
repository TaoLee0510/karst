# Class-level quantities of every stored KARST fit of the single-driver arms A1-A3 (main set),
# with the truth taken on the same majors and with the same weights. Run from the pilot folder.
study <- "/Users/4482173/Documents/GitHub/karst/dev/driver_landscape_20261204_1610"
man <- read.delim(file.path(study, "results/step1/manifest.tsv"), stringsAsFactors = FALSE)
man <- man[man$set == "main" & man$role == "driver" & man$arm %in% c("A1", "A2", "A3"), ]
one <- function(id) {
  d <- readRDS(file.path(study, "results/step1/datasets", paste0(id, ".rds")))
  chr <- d$driver$chr[1]; ref <- d$driver$ref[1]; dir <- d$driver$dir[1]; truth <- d$nodes
  out <- list()
  for (ft in c("karst_default", "karst_known")) {
    e <- readRDS(file.path(study, "results/step1/fits", ft, paste0(id, ".rds")))$extract; s <- e$states
    k <- do.call(rbind, strsplit(s$karyotype, ".", fixed = TRUE)); u <- dir * (as.integer(k[, chr]) - ref)
    w0 <- s$major & u == 0; w1 <- s$major & u >= 1; wt <- s$count_t0 + s$count_t1
    tr <- truth$truth_rate[match(s$karyotype, truth$karyotype)]
    co <- e$coefficients; dos <- co$estimate[co$term == "dosage" & co$chromosome %in% chr]; cur <- co$estimate[co$term == "curvature" & co$chromosome %in% chr]
    xb <- e$centre[chr]
    rising <- s$major & s$count_t0 <= 2 & s$count_t1 / sum(d$counts[, 2]) >= 0.01      # majors that rise from at most 2 cells
    out[[ft]] <- data.frame(dataset_id = id, fit = ft, timing = d$timing, arm = d$arm, tp = d$timepoint_label, depth = d$depth_label, landscape = d$landscape_id,
      interval = d$interval, history = e$history, conv = e$convergence, n_major_ref = sum(w0), n_major_fav = sum(w1),
      delta_d = if (any(w0) && any(w1)) weighted.mean(s$fitness_mean[w1], wt[w1]) - weighted.mean(s$fitness_mean[w0], wt[w0]) else NA,
      true_delta_major = if (any(w0) && any(w1)) weighted.mean(tr[w1], wt[w1]) - weighted.mean(tr[w0], wt[w0]) else NA,
      d_ref = if (any(w0)) weighted.mean(s$fitness_mean[w0], wt[w0]) else NA, true_ref = if (any(w0)) weighted.mean(tr[w0], wt[w0]) else NA,
      obs_t0_fav = sum(s$count_t0[u >= 1]), exp_t0_fav = sum(s$expected_t0[u >= 1]), obs_t1_fav = sum(s$count_t1[u >= 1]), exp_t1_fav = sum(s$expected_t1[u >= 1]),
      obs_t0_rising = sum(s$count_t0[rising]), exp_t0_rising = sum(s$expected_t0[rising]), n_rising = sum(rising),
      step_g = dos * dir + cur * ((ref + dir - xb)^2 - (ref - xb)^2), s_true = log(d$driver$m[1]),
      sig_d = e$scales[["dosage"]], sig_r = e$scales[["residual"]], n_states = nrow(s), n_dropped = length(e$dropped),
      cells_t0 = sum(d$counts[, 1]), cells_t1 = sum(d$counts[, 2]), cells_t0_in_domain = sum(s$count_t0), cells_t1_in_domain = sum(s$count_t1), stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}
res <- do.call(rbind, lapply(man$dataset_id, function(id) tryCatch(one(id), error = function(e) NULL)))
write.table(res, "out/class_level.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
vis <- read.delim("out/raw_step.tsv")[, c("dataset_id", "visibility_c1", "raw_est", "raw_true")]
x <- merge(res, vis, by = "dataset_id")
x$rec_major <- x$delta_d / x$true_delta_major
x$rec_g <- x$step_g / x$s_true
x$log_inflation_t0 <- log((x$exp_t0_fav + 0.5) / (x$obs_t0_fav + 0.5))
x$level_ratio <- x$d_ref / x$true_ref
x$domain_share_t0 <- x$cells_t0_in_domain / x$cells_t0
med <- function(v) round(median(v, na.rm = TRUE), 3)
p <- x[x$depth == "main" & x$tp %in% c("T15", "T50", "T85") & x$visibility_c1 == "visible" & is.finite(x$rec_major) & x$true_delta_major > 0, ]
# per landscape mean, then median over landscapes
lm <- aggregate(cbind(rec_major, rec_g, log_inflation_t0, level_ratio, domain_share_t0) ~ fit + timing + arm + landscape, p, mean)
t3 <- aggregate(cbind(rec_major, rec_g, log_inflation_t0, level_ratio, domain_share_t0) ~ fit + timing + arm, lm, med)
t3$n_landscapes <- aggregate(rec_major ~ fit + timing + arm, lm, length)$rec_major
t3$n_datasets <- aggregate(rec_major ~ fit + timing + arm, p, length)$rec_major
t3$share_history_longer <- round(aggregate(I(history > interval + 1e-9) ~ fit + timing + arm, p, mean)[[4]], 3)
t3$median_obs_t0_fav <- aggregate(obs_t0_fav ~ fit + timing + arm, p, med)$obs_t0_fav
t3$median_exp_t0_fav <- aggregate(exp_t0_fav ~ fit + timing + arm, p, med)$exp_t0_fav
t3 <- t3[order(t3$timing, t3$arm, t3$fit), ]
write.table(t3, "out/T3_class_level.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
p$h <- ifelse(p$history > p$interval + 1e-9, "history longer than interval", "history = interval")
t3c <- aggregate(cbind(rec_major, log_inflation_t0) ~ fit + timing + h, p, med); t3c$n <- aggregate(rec_major ~ fit + timing + h, p, length)$rec_major
write.table(t3c, "out/T3c_by_history.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
t3b <- aggregate(cbind(rec_major, log_inflation_t0) ~ fit + timing + tp, p, med)
write.table(t3b, "out/T3b_by_timepoint.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
options(width = 220); print(t3, row.names = FALSE); print(t3c, row.names = FALSE); print(t3b, row.names = FALSE)
# Share of data sets with no favoured cell counted at the first time point (default fit rows; the counts do not depend on the fit)
z <- aggregate(I(obs_t0_fav == 0) ~ timing + arm, p[p$fit == "karst_default", ], function(v) round(mean(v), 3)); names(z)[3] <- "share_no_favoured_cell_at_t0"
write.table(z, "out/T3d_zero_share.tsv", sep = "\t", quote = FALSE, row.names = FALSE); print(z)
