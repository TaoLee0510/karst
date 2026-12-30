args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) stop("Usage: Rscript run_x6_fit.R PROJECT TASK_ID")
project <- args[[1L]]
task_id <- args[[2L]]
round <- Sys.getenv("ROUND_HOME")
design <- file.path(project, "Results/02_design")
tasks <- read.delim(file.path(design, "x6_exploration_fits.tsv"))
task <- tasks[tasks$task_id == task_id, , drop = FALSE]
stopifnot(nrow(task) == 1L, task$split == "exploration",
          Sys.getenv("ALFAK") == if (task$method == "alfak_main") "main" else "dev")
source(file.path(round, "lib/methods.R"))
source(file.path(round, "lib/scoring.R"))
source(file.path(project, "Code/config/experiment_design.R"))

data <- readRDS(file.path(project, "Results/04_observation/X6", paste0(task$tissue, ".rds")))
stopifnot(data$set == "exploration", data$dataset_id == task$tissue,
          ncol(data$counts) == 2L, all(colSums(data$counts) == 1000L))
stt <- rv_stt_env()
observations <- read.delim(file.path(design, "exploration.tsv"))
seed <- observations$observation_seed[match(task$tissue, observations$tissue)]
stopifnot(length(seed) == 1L, !is.na(seed))
nodes <- stt$stt_scoring_nodes(data$counts, min_cn = data$min_cn, max_cn = data$max_cn,
                               d1_cap = process_defaults$score_neighbor_limit,
                               d2_cap = process_defaults$score_neighbor_limit, seed = seed)
limits <- list(min_cn = data$min_cn, max_cn = data$max_cn)
settings <- list(n0 = process_defaults$fit_n0, nb = process_defaults$fit_nb, pm = task$fit_beta,
                 minobs = process_defaults$minobs, origin = "sim",
                 karst_args = limits, dataset_id = task$tissue, fit_beta = task$fit_beta)
fit_dir <- file.path(project, "Results/05_fits/X6", task_id)
score_dir <- file.path(project, "Results/07_scores/X6")
dir.create(score_dir, recursive = TRUE, showWarnings = FALSE)

status_path <- file.path(fit_dir, "run.Rds")
if (!file.exists(status_path)) {
  set.seed(seed)
  rv_fit_method(data$counts, task$method, settings, fit_dir, nodes = nodes$karyotype)
}
fit <- readRDS(status_path)
if (!identical(fit$status, "ok")) stop("Fit failed: ", fit$message)
stopifnot(identical(fit$settings$pm, task$fit_beta))

started <- proc.time()[["elapsed"]]
draw_dir <- file.path(fit_dir, paste0("minobs_", process_defaults$minobs))
landscape <- readRDS(file.path(draw_dir, "landscape.Rds"))
draws <- as.matrix(readRDS(file.path(draw_dir, "landscape_posterior_samples.Rds")))
labels <- as.character(landscape$k)
stopifnot(nrow(draws) == length(labels), ncol(draws) > 1L, !anyDuplicated(labels))
if (!is.null(rownames(draws)) && all(labels %in% rownames(draws))) {
  draws <- draws[match(labels, rownames(draws)), , drop = FALSE]
}

# Generate each undirected edge once by increasing one chromosome by one copy.
common <- nodes$karyotype
copies <- stt$stt_parse_karyotypes(common)
matches <- match(common, labels)
n_edges <- n_eval <- n_false <- 0L
for (index in seq_along(common)) {
  first <- copies[index, ]
  neighbors <- matrix(rep(first, length(first)), nrow = length(first), byrow = TRUE)
  diag(neighbors) <- diag(neighbors) + 1L
  candidates <- match(stt$stt_format_karyotypes(neighbors), common)
  candidates <- candidates[!is.na(candidates)]
  n_edges <- n_edges + length(candidates)
  if (is.na(matches[[index]])) next
  for (other in candidates) {
    if (is.na(matches[[other]])) next
    diff <- draws[matches[[other]], ] - draws[matches[[index]], ]
    if (!all(is.finite(diff))) next
    interval <- quantile(diff, c(0.025, 0.975), names = FALSE)
    n_eval <- n_eval + 1L
    n_false <- n_false + as.integer(interval[[1L]] > 0 || interval[[2L]] < 0)
  }
}
result <- cbind(task, data.frame(n_edges, n_eval, n_false,
                                false_positive_fraction = if (n_eval) n_false / n_eval else NA_real_,
                                fit_seconds = fit$seconds, fit_peak_mib = fit$peak_mb,
                                score_seconds = proc.time()[["elapsed"]] - started,
                                score_peak_mib = rv_peak_mb(), n_draws = ncol(draws)))
score_path <- file.path(score_dir, paste0(task_id, ".tsv"))
tmp <- paste0(score_path, ".", Sys.getpid(), ".part")
write.table(result, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "")
stopifnot(file.rename(tmp, score_path))
print(result)
