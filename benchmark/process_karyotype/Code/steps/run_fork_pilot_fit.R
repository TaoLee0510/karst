args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% c(5L, 6L)) {
  stop("Usage: Rscript run_fork_pilot_fit.R PROJECT ARM REGIME RATE METHOD [timing]")
}
project <- args[[1L]]
arm_id <- args[[2L]]
regime <- match.arg(args[[3L]], c("two", "three", "four"))
rate_id <- match.arg(args[[4L]], c("generating", "fixed_sensitivity"))
method <- args[[5L]]
timing <- length(args) == 6L
if (timing) stopifnot(args[[6L]] == "timing")

round <- Sys.getenv("ROUND_HOME")
source(file.path(round, "lib/methods.R"))
source(file.path(round, "lib/scoring.R"))
source(file.path(project, "Code/config/experiment_design.R"))
source(file.path(project, "Code/steps/fork_pilot_data.R"))
stopifnot(method %in% rv_methods,
          regime != "two" || !method %in% c("karst_pairwise", "karst_state_space"),
          Sys.getenv("ALFAK") == if (method == "alfak_main") "main" else "dev")

data <- process_fork_pilot_data(project, arm_id, timing)
arm <- data$arm
counts <- process_fork_training_counts(data, regime)
task <- paste(arm_id, regime, rate_id, method, sep = "__")
rates <- read.delim(file.path(project, "Results/02_design/fit_rates.tsv"))
rate <- rates[rates$condition == arm$condition & rates$rate_id == rate_id, ]
stopifnot(nrow(rate) == 1L, rate$fit_beta > 0)
seed <- data$tissue$observation_seed
stt <- rv_stt_env()
limits <- list(min_cn = 1L, max_cn = process_defaults$max_cn)
nodes <- stt$stt_scoring_nodes(counts, min_cn = limits$min_cn, max_cn = limits$max_cn,
                               d1_cap = process_defaults$score_neighbor_limit,
                               d2_cap = process_defaults$score_neighbor_limit, seed = seed)
settings <- list(n0 = process_defaults$fit_n0, nb = process_defaults$fit_nb, pm = rate$fit_beta,
                 minobs = process_defaults$minobs, origin = "sim", karst_args = limits,
                 dataset_id = arm_id, regime = regime)
destination <- if (timing) "fork_preflight" else "fork"
fit_dir <- file.path(project, "Results/05_fits", destination, task)
status_path <- file.path(fit_dir, "run.Rds")
if (!file.exists(status_path)) {
  set.seed(seed)
  rv_fit_method(counts, method, settings, fit_dir, nodes = nodes$karyotype)
}
fit <- readRDS(status_path)
if (!identical(fit$status, "ok")) stop("Fit failed: ", fit$message)
stopifnot(identical(fit$method, method), identical(fit$settings, settings))
row <- data.frame(task, arm_id, experiment = arm$experiment, regime, method,
                  rate_id, beta = rate$fit_beta, timepoints = ncol(counts),
                  observed = nrow(counts), score_nodes = nrow(nodes),
                  fit_seconds = fit$seconds, peak_mib = fit$peak_mb)
write.table(row, file.path(fit_dir, "timing.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(row)
