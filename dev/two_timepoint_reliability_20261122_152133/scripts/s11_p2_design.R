# Step 11.6-11.7: budget per design, the seed block of a future P2 confirmation
# and its collision check, and the frozen candidate configuration (design only:
# nothing is generated or submitted).
#   Rscript scripts/s11_p2_design.R        (run in the run folder; after s11_p2_power.R)
# Resource figures are the OLD confirmation's (per landscape: generation of 10
# datasets, 10 KARST fits, evaluation), from its status records.
P <- utils::read.delim("p2_design/power_grid.tsv", stringsAsFactors = FALSE)
fs <- lapply(list.files("../p1_p2_20261121_2328/p2/confirm/fit_status", full.names = TRUE), readRDS)
fit_s <- vapply(fs, function(x) x$seconds, 0); fit_mb <- vapply(fs, function(x) x$peak_mb, 0)
gen_s_mean <- 47.24483; gen_s_max <- 173.662          # OLD gen/status (HPC), 100 landscapes
disk_mb_per_landscape <- (205 + 214 + 68) / 100         # OLD gen + fits + eval (du -sm, HPC)
per_land_cpu_h <- (gen_s_mean + 10 * mean(fit_s) + 10 * 1) / 3600
designs <- sort(unique(P$landscapes_per_lambda))
budget <- data.frame(landscapes_per_lambda = designs, total_landscapes = 5 * designs, datasets = 50 * designs,
                     core_datasets = 40 * designs, cpu_hours = round(5 * designs * per_land_cpu_h, 1),
                     disk_gb = round(5 * designs * disk_mb_per_landscape / 1024, 2),
                     max_fit_seconds_old = max(fit_s), max_fit_peak_mb_old = round(max(fit_mb)),
                     array_tasks = 5 * designs * (1 + 10 + 10))
half <- P[P$scenario == "half", ]
budget$H1_pass_half <- half$H1_pass[match(designs, half$landscapes_per_lambda)]
budget$H2_pass_half <- half$H2_pass[match(designs, half$landscapes_per_lambda)]
budget$H1_not_evaluable <- half$H1_not_evaluable[match(designs, half$landscapes_per_lambda)]
thr <- P[P$scenario == "threshold_H2", ]
budget$H1_pass_at_k_H2_line <- thr$H1_pass[match(designs, thr$landscapes_per_lambda)]
rule_n <- min(designs[budget$H1_pass_half >= 0.8 & budget$H2_pass_half >= 0.8])
budget$meets_registered_rule <- budget$landscapes_per_lambda == rule_n
utils::write.table(budget, "p2_design/budget.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- seed block and collision check (derivations as the OLD p2_seed_check.R) ----
first <- 287001L; n_max <- 5L * max(designs); new <- first + seq_len(n_max) - 1L
derive <- function(ls, patients = 1:8, scen = 1:14) {
  key <- ls %% 100000L
  abm <- as.numeric(ls) * 100 + rep(patients, each = length(ls))
  ds <- as.numeric(outer(outer(key * 1000L, 20L * patients, "+"), scen, "+"))
  list(landscape = ls, key = key, abm = abm, dataset = unique(c(ds, ds + 1, ds + 2)))
}
bases <- c(61000, 62000, 63000, 64000, 71000, 82000, seq(93000, 99000, 1000), seq(100000, 104000, 1000),
           111000, 112000, 131000, 141000, 151000)
hist_ls <- unique(c(71001:71015, 82001:82500, 276001:276100, as.vector(outer(bases, 0:999, "+"))))
h <- derive(hist_ls); nn <- derive(new, patients = 1L, scen = c(1:8, 11L, 14L))
coll <- c(landscape = length(intersect(nn$landscape, h$landscape)), key = length(intersect(nn$key, h$key)),
          abm = length(intersect(nn$abm, h$abm)), dataset = length(intersect(nn$dataset, h$dataset)),
          cross_abm_dataset = length(intersect(nn$abm, h$dataset)) + length(intersect(nn$dataset, h$abm)),
          sealed_98000 = sum(new %/% 1000 == 98 | (new %% 100000) %/% 1000 == 98))
seed_check <- data.frame(first_seed = first, last_seed = max(new), check = names(coll), collisions = as.integer(coll))
utils::write.table(seed_check, "p2_design/seed_check.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- frozen candidate configuration ----
cfg <- list(
  status = "design only; not generated, not submitted",
  generator = list(source = "snapshot/benchmark/sparse_two_timepoint (sha256 in manifest/code_sha256.tsv)",
                   chromosomes = 22, founder_cn = 2, waves = 10, beta = 5e-5, t0_days = 1440, patient = 1L,
                   platform = "RED, SIF cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2 (generate and fit on the same platform)"),
  lambdas = c(0.2, 0.4, 0.8, 1.2, 1.6), landscapes_per_lambda = rule_n,
  seeds = list(first = first, order = "lambda 0.2 -> 1.6, consecutive blocks of landscapes_per_lambda",
               reserved_up_to = max(new), collisions = as.list(coll)),
  scenarios = list(core = 1:8, stress = c(shift_500_700_360d = 11L, turned_3000_100_360d = 14L)),
  fit = "stt_method_karst_sparse_joint() settings (balance, min_cn 1, max_cn 8, beta 5e-5, birth_rate 1/day); one fit per dataset; fit sees counts, interval, beta and id only",
  methods = list(B = "predict()$relative_fitness", C1 = "OLD alpha = 1 formula and its six fallbacks (OLD p2/freeze/freeze.json)",
                 T = "full trend on native D, B elsewhere"),
  H1 = list(statistic = "T - B neighbour-edge direction accuracy, dataset -> landscape -> lambda, five lambdas equal",
            pass = "point >= 0.05 and one-sided lower bound > 0 (alpha 0.025, Bonferroni of 2)",
            secondary = c("T - C1", "C1 - B", "per lambda", "improvement over ties", "T RMSE")),
  H2 = list(statistic = "lambda 1.2 and 1.6 only: sqrt(mean_lambda MSE_C1) / sqrt(mean_lambda MSE_B)",
            pass = "ratio <= 0.95 and one-sided upper bound < 1 (alpha 0.025, Bonferroni of 2)",
            reported = "lambda 0.2, 0.4, 0.8 the same measure and direction; absolute RMSE and D counts"),
  interval = "within each lambda, landscapes resampled with replacement (whole landscapes), 2000 resamples, percentile",
  coverage_gates = "per lambda >= ceiling(n/2) landscapes with D and >= ceiling(n/4) with scorable edges; otherwise not evaluable",
  failure_rules = list(core_fit_rate = ">= 0.95 returning scorable results", convergence = "all scorable fits in the main analysis; the subset passing the scale check reported",
                       resubmit = "start failure, OOM, TIMEOUT only; NODE_FAIL left to Slurm"),
  transfer = "non-GRF family with known truth (dev/R/families.R NK design) scored with the same observation and scoring definitions; its own seed block; family claims need that family's own result")
writeLines(jsonlite::toJSON(cfg, auto_unbox = TRUE, pretty = TRUE), "p2_design/candidate_config.json")
print(budget); print(seed_check); cat("registered rule picks", rule_n, "landscapes per lambda\n")
