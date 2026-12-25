# Summary tables of the pilot (read by SURVEY.md). Run from the pilot folder.
med <- function(x) median(x, na.rm = TRUE)
# T1: metric ceiling and driver-part recovery (per landscape mean, then median over landscapes)
per <- read.delim("out/diag1_per_dataset.tsv")
cell <- paste(per$timing, per$arm, per$depth)
agg <- function(v) { l <- tapply(v, list(per$landscape_id, cell), mean, na.rm = TRUE); apply(l, 2, med) }
t1 <- data.frame(cell = sort(unique(cell)))
for (k in c("n", "n_obs", "ceil_driver_only", "m1_def", "m1_known", "drv_def", "drv_known", "drv_alfak", "sd_bg", "mean_drv")) t1[[k]] <- round(agg(per[[k]])[t1$cell], 3)
write.table(t1, "out/T1_ceiling_and_driver_part.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
# T2: recovery by edge class (ratio of sums per landscape, then median)
r <- read.delim("out/diag4.tsv")
g <- aggregate(cbind(num, den, n) ~ grp + fit + timing + arm + landscape_id, r, sum); g$rec <- g$num / g$den
tot <- aggregate(den ~ fit + timing + arm + landscape_id, r, sum); names(tot)[5] <- "den_all"; g <- merge(g, tot); g$weight <- g$den / g$den_all
t2 <- aggregate(cbind(rec, weight, n) ~ grp + fit + timing + arm, g, med); t2$rec <- round(t2$rec, 3); t2$weight <- round(t2$weight, 3)
t2 <- t2[order(t2$timing, t2$arm, t2$fit, t2$grp), ]
write.table(t2, "out/T2_recovery_by_edge_class.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
# T3: class-level counts and rates from the stored fits (primary data sets: main depth, T15/T50/T85, visible)
x <- read.delim("out/diag3.tsv")
raw <- read.delim("out/raw_step.tsv")[, c("dataset_id", "raw_est", "raw_true", "visibility_c1")]
x <- merge(x, raw, by = "dataset_id")
x$rec_d <- (x$d_fav - x$d_ref) / x$raw_true
x$rec_g <- x$step_g / x$s_true
x$log_inflation_t0 <- log((x$exp_t0_fav + 0.5) / (x$obs_t0_fav + 0.5))
x$history_over_interval <- x$history / x$interval
p <- x[x$depth == "main" & x$tp %in% c("T15", "T50", "T85") & x$visibility_c1 == "visible", ]
t3 <- aggregate(cbind(rec_d, rec_g, log_inflation_t0, obs_t0_fav, exp_t0_fav, history, interval, d_ref) ~ fit + timing + arm, p, function(v) round(med(v), 3))
t3$n_datasets <- aggregate(rec_d ~ fit + timing + arm, p, length)$rec_d
t3$share_history_longer <- round(aggregate(I(history > interval + 1e-9) ~ fit + timing + arm, p, mean)[[4]], 3)
t3 <- t3[order(t3$timing, t3$arm, t3$fit), ]
write.table(t3, "out/T3_class_level.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
t3b <- aggregate(cbind(rec_d, log_inflation_t0, history_over_interval) ~ timing + tp, p[p$fit == "karst_default", ], function(v) round(med(v), 3))
write.table(t3b, "out/T3b_by_timepoint_default.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
# T4: refits
fs <- list.files("out", pattern = "^mech[12]_.*tsv$", full.names = TRUE)
cols <- c("id", "variant", "history", "conv", "delta_d", "d_ref", "exp_t0_fav", "obs_t0_fav", "M1_all", "sig_d", "sig_r")
t4 <- do.call(rbind, lapply(fs, function(f) {
  y <- read.delim(f); y$id <- sub("^mech[12]_", "", sub("\\.tsv$", "", basename(f)))
  for (k in setdiff(cols, names(y))) y[[k]] <- NA
  y[cols]
}))
st2 <- read.delim("out/stored_rows.tsv")
truth <- unique(st2[st2$variant == "stored_default", c("id", "true_delta", "true_delta_major", "true_ref_rate", "interval")])
t4$history[is.na(t4$history) & grepl("histdt", t4$variant)] <- -1   # -1: history = interval
t4 <- rbind(st2[cols], t4[cols]); t4 <- merge(t4, truth, by = "id")
sel <- !is.na(t4$history) & t4$history == -1; t4$history[sel] <- t4$interval[sel]
t4$recovery_major <- t4$delta_d / t4$true_delta_major
num <- sapply(t4, is.numeric); t4[num] <- lapply(t4[num], round, 3)
t4 <- t4[order(t4$id, t4$variant), ]
write.table(t4, "out/T4_refits.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(t4, row.names = FALSE)
