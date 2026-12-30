# L2: one fit at a fixed fraction of the simulated rate, on the frozen
# held-out roster. Uses the frozen own benchmark's algorithms and truth.
# Rscript wp5_rate/31_own_low_task.R DATASET_ID METHOD MULTIPLE [PILOT_ROOT]
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(3L, 4L))
id <- args[[1L]]
method <- args[[2L]]
multiple <- as.numeric(args[[3L]])
stopifnot(startsWith(id, "heldout_"), method %in% c("karst_sparse_joint_balance", "alfak_minobs10"),
          multiple %in% c(0.25, 0.5))
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
env <- new.env()
code <- file.path(rc, "Code", "own", "benchmark", "sparse_two_timepoint")
for (part in c("landscape.R", "config.R", "generate.R", "methods.R", "score.R")) sys.source(file.path(code, part), envir = env)
source(file.path(home, "lib", "methods.R"))
tag <- paste0("x1_", as.integer(1 / multiple))
root <- if (length(args) == 4L) args[[4L]] else file.path(home, "work", "own_rate_low")
fit_path <- file.path(root, tag, "fits", paste0(id, "__", method, ".rds"))
scores <- if (length(args) == 4L) file.path(root, "score_rows") else file.path(home, "scores", "wp5", "own_rate_low", "rows")
score_path <- file.path(scores, tag, paste0(id, "__", method, ".rds"))
if (file.exists(score_path) && file.exists(fit_path)) quit(save = "no")
started <- proc.time()[["elapsed"]]
data_dir <- file.path(rc, "data", "own_benchmark")
config <- env$stt_config(output_dir = root, data_dir = data_dir)
observed <- readRDS(env$stt_dataset_path(config, id))
nodes <- readRDS(file.path(data_dir, "nodes", paste0(id, ".rds")))
truth <- env$stt_true_growth_rate(nodes$karyotype, observed$truth)
observed$beta <- observed$beta * multiple
if (file.exists(fit_path)) {
  fit <- readRDS(fit_path)
} else {
  work_dir <- file.path(tempdir(), paste(id, method, sep = "__"))
  dir.create(work_dir, recursive = TRUE, showWarnings = FALSE)
  set.seed(observed$seed)
  fit <- env$stt_run_method(config$methods[[method]], observed, nodes, work_dir)
  fit$dataset_id <- id
  fit$method <- method
  fit$beta_multiple <- multiple
  fit$beta_fitted <- observed$beta
  rv_save_atomic(fit, fit_path)
}
pred <- if (is.null(fit$prediction)) data.frame(karyotype = character(), fitness = numeric()) else fit$prediction
score <- env$stt_score_predictions(nodes, truth, pred, config$scoring$reference_min_count)

# Direction uses the frozen rate grid's tolerance and half credit for ties.
cn <- env$stt_parse_karyotypes(score$nodes$karyotype)
lookup <- stats::setNames(seq_len(nrow(cn)), score$nodes$karyotype)
edges <- do.call(rbind, lapply(seq_len(ncol(cn)), function(chr) {
  up <- cn
  up[, chr] <- up[, chr] + 1L
  to <- as.integer(lookup[env$stt_format_karyotypes(up)])
  from <- which(!is.na(to))
  cbind(from = from, to = to[from])
}))
df <- score$nodes
distance <- pmax(df$distance[edges[, "from"]], df$distance[edges[, "to"]])
actual <- df$truth_relative[edges[, "to"]] - df$truth_relative[edges[, "from"]]
predicted <- df$pred_relative[edges[, "to"]] - df$pred_relative[edges[, "from"]]
correct <- ifelse(abs(predicted) < 1e-12, 0.5, as.numeric(sign(predicted) == sign(actual)))
direction <- do.call(rbind, lapply(0:2, function(i) {
  use <- distance == i & actual != 0
  data.frame(stratum = paste0("d", i), n_pairs = sum(use), direction = if (any(use)) mean(correct[use]) else NA_real_)
}))
meta <- data.frame(dataset_id = id, method = method, multiple = multiple, status = fit$status, seconds = fit$seconds)
elapsed <- proc.time()[["elapsed"]] - started
rv_save_atomic(list(metrics = cbind(meta, score$metrics), direction = cbind(meta, direction),
                    elapsed = elapsed, peak_mb = rv_peak_mb()), score_path)
cat(sprintf("L2 %s %s %s: %s in %.2f s (peak %.1f MB)\n", id, method, tag, fit$status, elapsed, rv_peak_mb()))
