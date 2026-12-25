# Step 09.2 + 10.4 (local): the frozen numeric P2 configuration (full precision),
# the new landscapes' seeds in the reserved block 287001-287500 (lambda ascending),
# and the seed collision check against every historical block and this run's own
# Oracle and power seeds.
#   Rscript scripts/p2c_config.R N_PER_LAMBDA
# Output inputs/p2c_config.json (read back and checked), tasks/p2c_generate.tsv,
# p2_confirm/seed_check.tsv
suppressPackageStartupMessages(library(jsonlite))
n <- as.integer(commandArgs(TRUE)[[1]])
source("snapshot/benchmark/sparse_two_timepoint/config.R")
sc <- stt_config(output_dir = "unused")
lams <- c(0.2, 0.4, 0.8, 1.2, 1.6)
core <- which(sc$scenarios$role == "core"); stress <- match(c("shift_500_700_360d", "turned_3000_100_360d"), sc$scenarios$scenario)
stopifnot(identical(core, 1:8), identical(stress, c(11L, 14L)))
cfg <- list(beta = 5e-5, t0 = 1440, n_chr = 22L, founder_cn = 2L, n_waves = 10L, patient = 1L, lambdas = lams,
            landscapes_per_lambda = n, scenarios_core = core, scenarios_stress = stress,
            scenario_names_core = sc$scenarios$scenario[core], scenario_names_stress = sc$scenarios$scenario[stress],
            first_seed = 287001L, reserved_last_seed = 287500L, seed_order = "lambda 0.2 -> 1.6, consecutive blocks of n",
            fit = "p2_fit_counts(): fit_sparse_joint(counts, dt = interval, beta, birth_rate 1, min_cn 1, max_cn 8, initial_state balance)",
            bootstrap = list(replicates = 2000L, seed = 51122L, unit = "landscape within lambda", min_valid = 0.95),
            H1 = "T - B direction accuracy, dataset -> landscape -> five lambdas equal; pass point >= 0.05 and 2.5% quantile > 0",
            H2 = "lambda 1.2, 1.6: sqrt(mean_lambda landscape-mean MSE C1) / sqrt(same B); pass ratio <= 0.95 and 97.5% quantile < 1",
            gates = "core scorable >= 0.95; H1 each lambda >= ceiling(n/2) landscapes with native D and >= ceiling(n/4) with edges; H2 lambda 1.2, 1.6 each >= ceiling(n/2) with native D")
dir.create("inputs", showWarnings = FALSE)
writeLines(jsonlite::toJSON(cfg, auto_unbox = TRUE, pretty = TRUE, digits = NA), "inputs/p2c_config.json")
back <- jsonlite::fromJSON("inputs/p2c_config.json")
stopifnot(identical(back$beta, 5e-5), identical(back$landscapes_per_lambda, n))
new <- 287001L + seq_len(5L * n) - 1L
stopifnot(max(new) <= 287500L)
tasks <- data.frame(landscape_id = sprintf("conf2_L%03d", seq_along(new)), split = "confirm2",
                    wavelength_class = paste0("w", rep(lams, each = n)), wavelength = rep(lams, each = n), landscape_seed = new)
utils::write.table(tasks, "tasks/p2c_generate.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
# collisions (derivations of OLD p2_seed_check.R)
derive <- function(ls, patients = 1:8, scen = 1:14) {
  key <- ls %% 100000L
  abm <- as.numeric(ls) * 100 + rep(patients, each = length(ls))
  ds <- as.numeric(outer(outer(key * 1000L, 20L * patients, "+"), scen, "+"))
  list(landscape = ls, key = key, abm = abm, dataset = unique(c(ds, ds + 1, ds + 2)))
}
bases <- c(61000, 62000, 63000, 64000, 71000, 82000, seq(93000, 99000, 1000), seq(100000, 104000, 1000), 111000, 112000, 131000, 141000, 151000)
hist_ls <- unique(c(71001:71015, 82001:82500, 276001:276100, as.vector(outer(bases, 0:999, "+"))))
h <- derive(hist_ls); nn <- derive(new, patients = 1L, scen = c(1:8, 11L, 14L))
od <- readRDS("inputs/oracle_design.rds")
own <- c(od$seed_truth, od$seed_ac, od$seed_d15, od$seed_d30, od$seed_d60, 294001, 300001:315006, 399001:399006 + 0, 1:10, 51122)
coll <- c(landscape = length(intersect(nn$landscape, h$landscape)), key = length(intersect(nn$key, h$key)),
          abm = length(intersect(nn$abm, h$abm)), dataset = length(intersect(nn$dataset, h$dataset)),
          cross_abm_dataset = length(intersect(nn$abm, h$dataset)) + length(intersect(nn$dataset, h$abm)),
          sealed_98000 = sum(new %/% 1000 == 98 | (new %% 100000) %/% 1000 == 98),
          this_run_oracle_power_seeds = length(intersect(c(nn$landscape, nn$key, nn$abm, nn$dataset), own)),
          oracle_vs_history = length(intersect(c(od$seed_truth, od$seed_ac, od$seed_d15, od$seed_d30, od$seed_d60), c(h$landscape, h$key, h$abm, h$dataset))))
res <- data.frame(first_seed = min(new), last_seed = max(new), check = names(coll), collisions = as.integer(coll))
dir.create("p2_confirm", showWarnings = FALSE)
utils::write.table(res, "p2_confirm/seed_check.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(res); cat(if (all(coll == 0)) "no collision\n" else "COLLISION\n")
