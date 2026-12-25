# W3.1, exploratory, no fit: small numbers for NOTE_P1.
#   Rscript step3/design/probes/code/p1_small_numbers.R > step3/design/probes/out/p1_small_numbers.txt
study <- normalizePath("."); out_dir <- file.path(study, "step3", "design", "probes", "out")
maj <- utils::read.delim(file.path(out_dir, "p1_majors.tsv"), stringsAsFactors = FALSE)
un <- maj[maj$unseen & maj$true_freq_t0 > 0, ]
sdw <- tapply(un$true_zeta, un$dataset_id, function(z) if (length(z) >= 3) stats::sd(z) else NA)
cat("Within-data-set sd of the true log expected count of present unseen majors (data sets with 3 or more):\n")
print(round(stats::quantile(sdw, c(0.05, 0.25, 0.5, 0.75, 0.95), na.rm = TRUE), 2)); cat("data sets:", sum(!is.na(sdw)), "\n")
mu <- tapply(un$true_zeta, un$dataset_id, mean)
cat("Between data sets: per-data-set mean true log expected count of present unseen majors:\n"); print(round(stats::quantile(mu, c(0.05, 0.25, 0.5, 0.75, 0.95)), 2))
cat("  with the never-seen level (log N0 + log 1e-5) subtracted:\n"); lev <- tapply(un$never_level, un$dataset_id, mean); print(round(stats::quantile(mu - lev[names(mu)], c(0.05, 0.25, 0.5, 0.75, 0.95)), 2))
cat("\nLog-cosh loss rho(r) = c^2 log cosh(r / c) (unit curvature at 0): efficiency of the location estimate at the normal, (E psi')^2 / E psi^2, psi = c tanh(r / c)\n")
for (c in c(0.3, 0.5, 1, 1.2, 1.5, 2, 3)) { e1 <- stats::integrate(function(z) (1 / cosh(z / c))^2 * stats::dnorm(z), -Inf, Inf)$value
  e2 <- stats::integrate(function(z) (c * tanh(z / c))^2 * stats::dnorm(z), -Inf, Inf)$value
  cat(sprintf("  c = %.1f: efficiency %.3f; force at r = 0.5, 1, 2, 4: %.2f %.2f %.2f %.2f (normal: 0.5 1 2 4)\n", c, e1^2 / e2, c * tanh(0.5 / c), c * tanh(1 / c), c * tanh(2 / c), c * tanh(4 / c))) }
res <- utils::read.delim(file.path(out_dir, "p1_balance_residuals.tsv"), stringsAsFactors = FALSE)
cat("\nBalance residuals at the default's modes: share of fed states with |r| above c\n")
res$group <- ifelse(res$set == "TB-O", paste("TB-O", res$scenario_class), paste("TB-D", res$role, res$timing))
for (g in sort(unique(res$group))) { s <- res[res$group == g, ]; cat(sprintf("  %-18s |r| > 0.3: %.3f  > 0.5: %.3f  > 1.2: %.4f  > 2: %.4f\n", g, mean(abs(s$residual) > 0.3), mean(abs(s$residual) > 0.5), mean(abs(s$residual) > 1.2), mean(abs(s$residual) > 2))) }
cat("\nTB-O development: majors unseen at the first time point in the A0 fits\n")
ds <- utils::read.delim(file.path(study, "results/step1/analysis/all/datasets.tsv"), stringsAsFactors = FALSE); ds <- ds[ds$set == "TB-O", ]
tab <- do.call(rbind, lapply(seq_len(nrow(ds)), function(i) { st <- readRDS(file.path(study, "results/step1/fits/tbo/A0", paste0(ds$dataset_id[[i]], ".rds")))$extract$states
  data.frame(scenario = ds$scenario[[i]], class = ds$scenario_class[[i]], n_major = sum(st$major), n_unseen = sum(st$major & st$count_t0 == 0),
             later_fed = sum(!st$major & st$count_t0 == 0 & st$count_t1 > 0), fed = sum(!st$major)) }))
for (cl in c("core", "stress")) { s <- tab[tab$class == cl, ]; cat(sprintf("  %-6s data sets %3d | with an unseen major: %.2f | unseen share of majors: %.3f | fed states seen only later per data set: median %.0f (%.3f of fed states)\n", cl, nrow(s), mean(s$n_unseen > 0), sum(s$n_unseen) / sum(s$n_major), stats::median(s$later_fed), sum(s$later_fed) / sum(s$fed))) }
print(aggregate(cbind(n_major, n_unseen) ~ scenario, tab, sum), row.names = FALSE)
