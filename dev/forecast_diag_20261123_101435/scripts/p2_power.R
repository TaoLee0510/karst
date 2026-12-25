# Step 09.3-09.6 (local): power of the new P2 confirmation, from the OLD landscape
# table only (p2_design/old_landscapes.tsv, "all scorable"; 20 landscapes per lambda).
#   Rscript scripts/p2_power.R [R_OUTER] [SEED]        (defaults 2000, 300001)
# Designs n = 20, 40, 60, 80, 100 new landscapes per lambda. Each outer replicate draws
# n whole landscapes per lambda with replacement (every scenario and method of a
# landscape together) and calls p2_verdict() (scripts/p2_stat.R; the function of the
# step 10 verdict) with an inner bootstrap of 1000 within-lambda landscape resamples
# (inner indices drawn per outer replicate). Not evaluable counts as not passing.
# Main alternative (paired random label swap): each drawn landscape swaps T <-> B (H1)
#   and, with the same flag, C1 <-> B (H2) with probability (1 - k)/2; flags drawn in the
#   outer replicate, fixed in the inner one. k = 1 (OLD effect), 0.5 (half), 0, and the
#   k giving an expected H1 of 0.05 and an expected H2 ratio of 0.95.
# Sensitivity (independent): H1 landscape differences shifted per lambda by half their
#   OLD lambda mean (dir_T' = dir_B + d - m/2); H2 C1 MSE scaled per lambda by
#   c = (mean C + mean B) / (2 mean C), which halves the paired mean difference and
#   keeps within-lambda variation and non-negativity. No swaps.
# Output p2_design/power_grid.tsv, power_checks.tsv, power_sensitivity_tables.tsv
source("scripts/p2_stat.R")
args <- commandArgs(TRUE)
R_out <- if (length(args) >= 1) as.integer(args[[1]]) else 2000L
seed0 <- if (length(args) >= 2) as.integer(args[[2]]) else 300001L
B_in <- 1000L; designs <- c(20L, 40L, 60L, 80L, 100L); lams <- c(0.2, 0.4, 0.8, 1.2, 1.6); smooth <- c(1.2, 1.6)
H <- utils::read.delim("p2_design/old_landscapes.tsv", stringsAsFactors = FALSE)
H <- H[H$subset == "all scorable", ]
stopifnot(nrow(H) == 100L, all(table(H$lambda) == 20L))
lm_ <- function(x, col) mean(tapply(x[[col]], x$lambda, mean, na.rm = TRUE))
H$d <- H$dir_T - H$dir_B
eff1 <- lm_(H, "d")
sm <- H[H$lambda %in% smooth, ]
SB <- sum(tapply(sm$mse_B, sm$lambda, mean, na.rm = TRUE)); SC <- sum(tapply(sm$mse_C, sm$lambda, mean, na.rm = TRUE))
exp_ratio <- function(k) { p <- (1 - k) / 2; sqrt(((1 - p) * SC + p * SB) / ((1 - p) * SB + p * SC)) }
k_H1 <- 0.05 / eff1
k_H2 <- stats::uniroot(function(k) exp_ratio(k) - 0.95, c(0, 1))$root
ks <- c(old = 1, half = 0.5, zero = 0, threshold_H1 = k_H1, threshold_H2 = k_H2)
# sensitivity table
S <- H
for (l in lams) { i <- S$lambda == l
  m <- mean(S$d[i], na.rm = TRUE); S$dir_T[i] <- S$dir_B[i] + S$d[i] - m / 2
  if (l %in% smooth) { cB <- mean(S$mse_B[i], na.rm = TRUE); cC <- mean(S$mse_C[i], na.rm = TRUE); S$mse_C[i] <- S$mse_C[i] * (cB + cC) / (2 * cC) } }
sens_tab <- do.call(rbind, lapply(lams, function(l) { i <- H$lambda == l
  data.frame(lambda = l, H1_old_mean_diff = mean(H$d[i], na.rm = TRUE), H1_new_mean_diff = mean(S$dir_T[i] - S$dir_B[i], na.rm = TRUE),
             H1_out_of_range = sum(S$dir_T[i] < 0 | S$dir_T[i] > 1, na.rm = TRUE),
             H2_scale = if (l %in% smooth) mean(S$mse_C[i], na.rm = TRUE) / mean(H$mse_C[i], na.rm = TRUE) else NA,
             H2_old_mean_diff = if (l %in% smooth) mean(H$mse_C[i] - H$mse_B[i], na.rm = TRUE) else NA,
             H2_new_mean_diff = if (l %in% smooth) mean(S$mse_C[i] - S$mse_B[i], na.rm = TRUE) else NA,
             H2_new_var_C = if (l %in% smooth) stats::var(S$mse_C[i], na.rm = TRUE) else NA,
             H2_new_cov_CB = if (l %in% smooth) stats::cov(S$mse_C[i], S$mse_B[i], use = "complete.obs") else NA,
             H2_nonnegative = if (l %in% smooth) all(S$mse_C[i] >= 0, na.rm = TRUE) else NA) }))
sens_tab$H2_ratio_sens <- c(rep(NA, 3), rep(sqrt(sum(tapply(S$mse_C[S$lambda %in% smooth], S$lambda[S$lambda %in% smooth], mean, na.rm = TRUE)) / SB), 2))
utils::write.table(sens_tab, "p2_design/power_sensitivity_tables.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
swap <- function(x, flag) {
  y <- x; y$dir_T[flag] <- x$dir_B[flag]; y$dir_B[flag] <- x$dir_T[flag]
  y$mse_C[flag] <- x$mse_B[flag]; y$mse_B[flag] <- x$mse_C[flag]; y
}
one_rep <- function(tab, n, k) {
  pick <- do.call(rbind, lapply(lams, function(l) { x <- tab[tab$lambda == l, ]; x[sample.int(nrow(x), n, replace = TRUE), ] }))
  if (!is.na(k)) pick <- swap(pick, stats::runif(nrow(pick)) < (1 - k) / 2)
  idx <- lapply(stats::setNames(lams, lams), function(l) matrix(sample.int(n, n * B_in, replace = TRUE), B_in, n))
  v <- p2_verdict(pick, n = n, B = B_in, idx = idx)
  c(H1 = v$H1, H1_lo = v$H1_lower, H1_hi = v$H1_upper, H1_ev = v$H1_evaluable, H1_pass = v$H1_pass,
    H2 = v$H2, H2_lo = v$H2_lower, H2_hi = v$H2_upper, H2_ev = v$H2_evaluable, H2_pass = v$H2_pass)
}
jobs <- c(lapply(designs, function(n) lapply(names(ks), function(kn) list(n = n, scen = paste0("swap_", kn), k = ks[[kn]], tab = "main"))),
          lapply(designs, function(n) list(list(n = n, scen = "sensitivity", k = NA_real_, tab = "sens"))))
jobs <- unlist(jobs, recursive = FALSE)
run_job <- function(j) {
  set.seed(seed0 + 1000L * which(designs == j$n) + match(j$scen, c(paste0("swap_", names(ks)), "sensitivity")))
  tab <- if (j$tab == "main") H else S
  m <- t(vapply(seq_len(R_out), function(r) one_rep(tab, j$n, j$k), numeric(10)))
  se <- function(p) sqrt(p * (1 - p) / R_out)
  data.frame(n_per_lambda = j$n, scenario = j$scen, k = j$k, outer = R_out, inner = B_in,
             H1_pass = mean(m[, "H1_pass"]), H1_pass_se = se(mean(m[, "H1_pass"])), H1_not_evaluable = mean(m[, "H1_ev"] == 0),
             H1_pass_given_evaluable = mean(m[m[, "H1_ev"] == 1, "H1_pass"]), H1_mean = mean(m[, "H1"], na.rm = TRUE),
             H1_interval_ordered = mean(m[, "H1_lo"] <= m[, "H1"] & m[, "H1"] <= m[, "H1_hi"], na.rm = TRUE),
             H2_pass = mean(m[, "H2_pass"]), H2_pass_se = se(mean(m[, "H2_pass"])), H2_not_evaluable = mean(m[, "H2_ev"] == 0),
             H2_pass_given_evaluable = mean(m[m[, "H2_ev"] == 1, "H2_pass"]), H2_mean = mean(m[, "H2"], na.rm = TRUE),
             H2_interval_ordered = mean(m[, "H2_lo"] <= m[, "H2"] & m[, "H2"] <= m[, "H2_hi"], na.rm = TRUE),
             both_pass = mean(m[, "H1_pass"] == 1 & m[, "H2_pass"] == 1), seed = seed0 + 1000L * which(designs == j$n) +
               match(j$scen, c(paste0("swap_", names(ks)), "sensitivity")))
}
t0 <- proc.time()[["elapsed"]]
res <- parallel::mclapply(jobs, run_job, mc.cores = 3L)
P <- do.call(rbind, res)
P$landscapes <- 5L * P$n_per_lambda; P$core_fits <- 40L * P$n_per_lambda; P$stress_fits <- 10L * P$n_per_lambda
P$cpu_hours_est <- round((P$core_fits + P$stress_fits) * 21 / 1000, 1)
out <- if (R_out == 2000L) "p2_design/power_grid.tsv" else sprintf("p2_design/power_grid_outer%d.tsv", R_out)
utils::write.table(P, out, sep = "\t", quote = FALSE, row.names = FALSE)
ck <- data.frame(item = c("OLD H1 effect (T-B)", "OLD H2 ratio", "k at expected H1 = 0.05", "k at expected H2 = 0.95",
                          "expected H2 ratio at k = 0.5", "expected H1 at k = 0.5", "seconds"),
                 value = c(eff1, sqrt(SC / SB), k_H1, k_H2, exp_ratio(0.5), 0.5 * eff1, proc.time()[["elapsed"]] - t0))
utils::write.table(ck, sub("grid", "checks", out), sep = "\t", quote = FALSE, row.names = FALSE)
print(ck); print(P[, c("n_per_lambda", "scenario", "k", "H1_pass", "H1_not_evaluable", "H1_mean", "H2_pass", "H2_not_evaluable", "H2_mean", "both_pass")], row.names = FALSE)
