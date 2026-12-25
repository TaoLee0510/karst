# Step 06.1-06.2 (local): the Oracle design, frozen before any D is generated.
# Two observation templates from the 47 native two-point origins of step 01:
# m = min(cells_A, cells_C); weights equal within a source and equal across
# sources; the weighted 25% and 75% quantiles of m; the template is the actual
# origin whose m is closest (ties: canonical traj_id ascending). Its A and C
# depths and its A -> C days are kept; D is sampled at the template's C depth.
# Horizons 15, 30 (main), 60 days after C. Landscapes: stt_config() split dev,
# patient 1 (L01-L15). Seeds (new block 291000-293999, checked against the
# existing blocks): truth continuation 291000 + 10 L + t, A/C sampling
# 292000 + 10 L + t, D sampling 293000 + 100 L + 10 t + h (h 1, 2, 3 for 15, 30,
# 60 days). Forecast seeds 1-10. Anonymous ids for the fit side: a seeded
# permutation (seed 294001) of o01..o30; the key is kept by the scorer.
#   Rscript scripts/o_design.R
# Output p1_oracle/design.tsv, p1_oracle/templates.tsv, inputs/oracle_design.rds,
# inputs/oracle_key.rds (scorer only), tasks/o_*.tsv
TTR <- "../two_timepoint_reliability_20261122_152133"
o <- utils::read.delim(file.path(TTR, "p1", "inventory", "origins.tsv"), stringsAsFactors = FALSE)
ft <- utils::read.delim(file.path(TTR, "p1", "inventory", "future_targets.tsv"), stringsAsFactors = FALSE)
m <- ft[ft$window == "main" & ft$target_status == "ok", ]
nat <- o[o$n_timepoints == 2L & o$traj_id %in% m$traj_id, ]
stopifnot(nrow(nat) == 47L)
nat$m <- pmin(nat$cells_A, nat$cells_C)
ns <- table(nat$source)
nat$w <- 1 / (length(ns) * as.numeric(ns[nat$source]))
stopifnot(abs(sum(nat$w) - 1) < 1e-12)
wq <- function(x, w, p) { o <- order(x); cw <- cumsum(w[o]); x[o][which(cw >= p - 1e-12)[1]] }
pick <- function(p) {
  q <- wq(nat$m, nat$w, p)
  d <- abs(nat$m - q); cand <- nat[d == min(d), ]
  cand <- cand[order(cand$traj_id, method = "radix"), ][1, ]
  data.frame(template = if (p < 0.5) "shallow" else "deep", quantile = p, weighted_quantile_m = q, traj_id = cand$traj_id,
             source = cand$source, m = cand$m, depth_A = cand$cells_A, depth_C = cand$cells_C, interval = cand$interval_days,
             depth_D = cand$cells_C, stringsAsFactors = FALSE)
}
TP <- rbind(pick(0.25), pick(0.75))
if (TP$depth_A[1] == TP$depth_A[2] && TP$depth_C[1] == TP$depth_C[2] && TP$interval[1] == TP$interval[2]) TP <- TP[1, ]
TP$t <- seq_len(nrow(TP))
dir.create("p1_oracle", showWarnings = FALSE)
utils::write.table(TP, "p1_oracle/templates.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(TP)
# landscapes (the dev split of the snapshot's config)
source("snapshot/benchmark/sparse_two_timepoint/config.R")
cfg <- stt_config(output_dir = "unused")
LS <- cfg$landscapes[cfg$landscapes$split == "dev", ]
stopifnot(nrow(LS) == 15L)
LS$L <- as.integer(sub("^dev_L", "", LS$landscape_id))
D <- merge(LS, TP[, c("t", "template", "depth_A", "depth_C", "depth_D", "interval")], by = NULL)
D <- D[order(D$L, D$t), ]
D$unit <- sprintf("%s_P01_T%d", D$landscape_id, D$t)
D$seed_truth <- 291000L + 10L * D$L + D$t
D$seed_ac <- 292000L + 10L * D$L + D$t
D$seed_d15 <- 293000L + 100L * D$L + 10L * D$t + 1L
D$seed_d30 <- 293000L + 100L * D$L + 10L * D$t + 2L
D$seed_d60 <- 293000L + 100L * D$L + 10L * D$t + 3L
set.seed(294001L)
D$alias <- sprintf("o%02d", sample.int(nrow(D)))
D$truth_source <- ifelse(D$L <= 12L, "OLD inputs/devbench/truth (read only)", "regenerated in this run (stt_generate_truth)")
D$t0 <- cfg$t0; D$beta <- cfg$beta
D$horizons <- "15,30,60"
utils::write.table(D[, c("unit", "landscape_id", "wavelength_class", "wavelength", "landscape_seed", "t", "template", "depth_A",
                         "depth_C", "depth_D", "interval", "t0", "beta", "horizons", "seed_truth", "seed_ac", "seed_d15", "seed_d30",
                         "seed_d60", "truth_source")], "p1_oracle/design.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
dir.create("inputs", showWarnings = FALSE)
saveRDS(D, "inputs/oracle_design.rds")
saveRDS(D[, c("unit", "alias")], "inputs/oracle_key.rds")
utils::write.table(data.frame(landscape_id = sprintf("dev_L%02d", 13:15)), "tasks/o_truth.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(data.frame(unit = D$unit), "tasks/o_simulate.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(data.frame(alias = sort(D$alias)), "tasks/o_fit.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
arms <- c("Oracle", "Oracle_mean", "K", "N", "Oracle_native", "Native_trueC")
utils::write.table(expand.grid(arm = arms, unit = D$unit, stringsAsFactors = FALSE)[, c("unit", "arm")], "tasks/o_forecast.tsv",
                   sep = "\t", quote = FALSE, row.names = FALSE)
cat(nrow(D), "units;", nrow(D) * length(arms), "forecast tasks\n")
