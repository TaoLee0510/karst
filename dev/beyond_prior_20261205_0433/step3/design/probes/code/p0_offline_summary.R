# W3.1, exploratory, no fit: summaries of p0_fits.tsv and p0_chromosomes.tsv (made by p0_offline.R).
#   Rscript step3/design/probes/code/p0_offline_summary.R > step3/design/probes/out/p0_offline_summary.txt
study <- normalizePath(".")
out_dir <- file.path(study, "step3", "design", "probes", "out")
fits <- utils::read.delim(file.path(out_dir, "p0_fits.tsv"), stringsAsFactors = FALSE)
chrs <- utils::read.delim(file.path(out_dir, "p0_chromosomes.tsv"), stringsAsFactors = FALSE)
const <- (log(0.01))^2 / (2 * 1.5^2)
q <- function(x, p = c(0, 0.05, 0.25, 0.5, 0.75, 0.95, 1)) round(stats::quantile(x, p, na.rm = TRUE, names = FALSE), 3)
qs <- function(x) paste(format(q(x), nsmall = 3), collapse = "  ")
cat("quantiles shown: min 5% 25% 50% 75% 95% max\n")

cat("\n== 1. Fitted scales of A0 (sigma dosage / curvature / residual), by set and role\n")
a0 <- fits[fits$label == "A0", ]
a0$group <- ifelse(a0$set == "TB-O", paste("TB-O", a0$scenario_class), paste("TB-D", a0$role, a0$timing))
for (g in sort(unique(a0$group))) {
  s <- a0[a0$group == g, ]
  cat(sprintf("%-22s n=%3d  dosage: %s\n", g, nrow(s), qs(s$sigma_dosage)))
  cat(sprintf("%-22s        curvat: %s\n", "", qs(s$sigma_curvature)))
  cat(sprintf("%-22s        resid : %s\n", "", qs(s$sigma_residual)))
}

cat("\n== 2. Exact gain of naming the true driver: V(A0) - V(A1) + 4.712798 (posterior_objective), TB-D drivers\n")
w <- merge(fits[fits$label == "A0", c("dataset_id", "posterior_objective", "convergence", "history", "sigma_dosage")],
           fits[fits$label == "A1", c("dataset_id", "posterior_objective", "convergence", "history", "sigma_dosage", "timing", "effect",
                                     "test", "landscape_id", "timepoint_label", "depth_label", "driver_chr")],
           by = "dataset_id", suffixes = c("_A0", "_A1"))
w$gain <- w$posterior_objective_A0 - w$posterior_objective_A1 + const
w$both0 <- w$convergence_A0 == 0 & w$convergence_A1 == 0
w$same_history <- w$history_A0 == w$history_A1
cat("driver data sets with both fits:", nrow(w), "; both code 0:", sum(w$both0), "; same history:", sum(w$same_history), "\n")
for (te in c("P-A", "P-B")) for (ti in c("a", "b")) for (ef in c(1.1, 1.3, 2)) {
  s <- w[w$test == te & w$timing == ti & w$effect == ef, ]
  cat(sprintf("%s %s x%.1f n=%3d gain: %s | share >0: %.2f >2: %.2f >3: %.2f >5: %.2f >8: %.2f | code0 pairs n=%d median %.2f\n",
              te, ti, ef, nrow(s), qs(s$gain), mean(s$gain > 0), mean(s$gain > 2), mean(s$gain > 3), mean(s$gain > 5), mean(s$gain > 8),
              sum(s$both0), stats::median(s$gain[s$both0])))
}
utils::write.table(w, file.path(out_dir, "p0_exact_gain_true_driver.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

cat("\n== 3. The driver's coefficients under A1 (prior N(0,1)): z = estimate / se\n")
d1 <- chrs[chrs$label == "A1" & chrs$is_driver, ]
d1 <- merge(d1, fits[fits$label == "A1", c("dataset_id", "timing", "effect", "test")], by = "dataset_id")
d1$z2d <- (d1$dosage / d1$dosage_se)^2
d1$z2c <- (d1$curvature / d1$curvature_se)^2
for (te in c("P-A", "P-B")) for (ti in c("a", "b")) for (ef in c(1.1, 1.3, 2)) {
  s <- d1[d1$test == te & d1$timing == ti & d1$effect == ef, ]
  cat(sprintf("%s %s x%.1f n=%3d |dosage| med %.3f se med %.3f  z2 dosage: %s | share z2>24 (nu=5): %.2f  >16 (nu=3): %.2f  >8 (nu=1): %.2f\n",
              te, ti, ef, nrow(s), stats::median(abs(s$dosage)), stats::median(s$dosage_se), qs(s$z2d),
              mean(s$z2d > 24), mean(s$z2d > 16), mean(s$z2d > 8)))
}

cat("\n== 4. Under A0: the driver chromosome among the 22 (TB-D drivers)\n")
c0 <- chrs[chrs$label == "A0", ]
c0$absd <- abs(c0$dosage)
c0$zpost <- abs(c0$dosage) / c0$dosage_se
rank_of <- function(v, is) rank(-v, ties.method = "min")[is]
dr <- do.call(rbind, lapply(split(c0[!is.na(c0$driver_chr), ], c0$dataset_id[!is.na(c0$driver_chr)]), function(s) {
  data.frame(dataset_id = s$dataset_id[[1L]], rank_absd = rank_of(s$absd, s$is_driver), rank_gain = rank_of(s$gain, s$is_driver),
             gain_driver = s$gain[s$is_driver], gain_best_other = max(s$gain[!s$is_driver]),
             absd_driver = s$absd[s$is_driver], absd_best_other = max(s$absd[!s$is_driver]),
             ratio_driver_to_sigma = s$absd[s$is_driver], stringsAsFactors = FALSE)
}))
dr <- merge(dr, fits[fits$label == "A0", c("dataset_id", "timing", "effect", "test", "sigma_dosage", "sigma_curvature")], by = "dataset_id")
dr <- merge(dr, w[c("dataset_id", "gain")], by = "dataset_id")
names(dr)[names(dr) == "gain"] <- "exact_gain"
for (te in c("P-A", "P-B")) for (ti in c("a", "b")) for (ef in c(1.1, 1.3, 2)) {
  s <- dr[dr$test == te & dr$timing == ti & dr$effect == ef, ]
  cat(sprintf("%s %s x%.1f n=%3d driver rank 1 by |dosage|: %.2f  by approx gain: %.2f | |dosage|/sigma med %.2f | approx gain driver: %s | cor(approx, exact) %.2f\n",
              te, ti, ef, nrow(s), mean(s$rank_absd == 1), mean(s$rank_gain == 1), stats::median(s$absd_driver / s$sigma_dosage),
              qs(s$gain_driver), suppressWarnings(stats::cor(s$gain_driver, s$exact_gain, method = "spearman"))))
}
utils::write.table(dr, file.path(out_dir, "p0_driver_rank_A0.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

cat("\n== 5. Under A0 on data without a driver: the largest approximate gain over the 22 chromosomes\n")
nul <- do.call(rbind, lapply(split(c0[is.na(c0$driver_chr), ], c0$dataset_id[is.na(c0$driver_chr)]), function(s) {
  o <- order(-s$gain)
  data.frame(dataset_id = s$dataset_id[[1L]], max_gain = s$gain[o[1L]], second_gain = s$gain[o[2L]],
             max_absd = max(s$absd), max_z2 = max(s$z2_dosage + s$z2_curvature), n_pos = sum(s$gain > 0), stringsAsFactors = FALSE)
}))
nul <- merge(nul, a0[c("dataset_id", "group", "sigma_dosage", "convergence", "landscape_id", "scenario")], by = "dataset_id")
for (g in sort(unique(nul$group))) {
  s <- nul[nul$group == g, ]
  cat(sprintf("%-22s n=%3d max approx gain: %s | share >0: %.3f >1: %.3f >2: %.3f >3: %.3f >5: %.3f\n", g, nrow(s), qs(s$max_gain),
              mean(s$max_gain > 0), mean(s$max_gain > 1), mean(s$max_gain > 2), mean(s$max_gain > 3), mean(s$max_gain > 5)))
}
utils::write.table(nul, file.path(out_dir, "p0_null_max_gain_A0.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

cat("\n== 6. Largest |dosage| / shared sigma under A0 (how far the largest coefficient lies in the shared prior)\n")
big <- do.call(rbind, lapply(split(c0, c0$dataset_id), function(s) data.frame(dataset_id = s$dataset_id[[1L]], max_absd = max(s$absd))))
big <- merge(big, a0[c("dataset_id", "group", "sigma_dosage")], by = "dataset_id")
big$ratio <- big$max_absd / big$sigma_dosage
for (g in sort(unique(big$group))) cat(sprintf("%-22s n=%3d max|dosage|/sigma: %s\n", g, sum(big$group == g), qs(big$ratio[big$group == g])))

cat("\n== 7. Fit time of A0 (seconds, HPC) and candidate histories\n")
for (g in sort(unique(a0$group))) cat(sprintf("%-22s seconds: %s | histories median %.0f | states median %.0f\n", g, qs(a0$seconds[a0$group == g]),
                                              stats::median(a0$n_histories[a0$group == g]), stats::median(a0$n_states[a0$group == g])))
