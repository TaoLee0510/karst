# Part 2 of PLAN.md: score the own benchmark's held-out main table at every
# multiple, as run.R --stage=score does (stt_score_predictions() on the round's
# nodes and truth), for KARST default and ALFA-K minobs 10, and the round's
# zero prediction. x1 rows are the round's own fits.
#   Rscript own_score.R TASK_FILE ID OUT_DIR      (array of one; OR_CORES workers)
args <- commandArgs(TRUE)
# rc freeze: code Code/own, inputs STT_DATA_DIR, x1 fits OWN_ROUND_FITS (Code/hpc/rc_job.sh)
script_dir <- file.path(Sys.getenv("RC_HOME"), "Code", "rc", "own", "benchmark", "sparse_two_timepoint")
for (part in c("landscape.R", "config.R", "generate.R", "methods.R", "score.R")) source(file.path(script_dir, part))
data_dir <- Sys.getenv("STT_DATA_DIR")
config <- stt_config(output_dir = args[[3]], data_dir = data_dir)
out <- args[[3]]
index <- utils::read.csv(file.path(data_dir, "dataset_index_heldout.csv"), stringsAsFactors = FALSE)
index <- index[index$scoreboard, , drop = FALSE]
methods <- c("karst_sparse_joint_balance", "alfak_minobs10")
cores <- as.integer(Sys.getenv("OR_CORES", "1"))
# benchmark_rc: the fits each (dataset, method, multiple) should have: x1 from
# the round's task tables (and the null predictor on every scoreboard dataset),
# x2-x64 from the grid's tables. A missing fit of these stops the step; other
# pairs are absent by design (ALFA-K is fitted on 8 of the 14 scenarios).
rc_code <- file.path(Sys.getenv("RC_HOME"), "Code", "rc")
read_tab <- function(f) utils::read.delim(f, stringsAsFactors = FALSE)
x1_tables <- file.path(rc_code, "own", "tasks", c("karst_main.tsv", "alfak_main.tsv", "alfak_main_L01_L15.tsv"))
x1 <- do.call(rbind, lapply(x1_tables, function(f) read_tab(f)[c("dataset_id", "method")]))
grid_tables <- list.files(file.path(rc_code, "rc", "tasks"), pattern = "^own_.*_x[0-9]+[.]tsv$", full.names = TRUE)
if (!length(grid_tables)) stop("no grid task tables in ", file.path(rc_code, "rc", "tasks"))
grid <- do.call(rbind, lapply(grid_tables, function(f) read_tab(f)[c("dataset_id", "method", "multiple")]))
expected_key <- unique(c(paste(x1$dataset_id, x1$method, 1), paste(index$dataset_id, "zero", 1),
                         paste(grid$dataset_id, grid$method, grid$multiple)))
fit_dir <- function(m) if (m == 1) Sys.getenv("OWN_ROUND_FITS") else file.path(out, sprintf("x%02d", m), "fits")
rows <- parallel::mclapply(index$dataset_id, function(id) {
  dataset <- readRDS(stt_dataset_path(config, id))
  nodes <- readRDS(file.path(data_dir, "nodes", paste0(id, ".rds")))  # the round's cached nodes (run.R's stt_dataset_nodes)
  truth_rate <- stt_true_growth_rate(nodes$karyotype, dataset$truth)
  r <- list()
  for (m in c(1, 2, 4, 8, 16, 32, 64)) for (meth in c(methods, if (m == 1) "zero")) {
    path <- file.path(fit_dir(m), sprintf("%s__%s.rds", id, meth))
    if (!file.exists(path)) {
      if (paste(id, meth, m) %in% expected_key) stop("missing fit: ", path)
      next  # absent by design
    }
    fit <- readRDS(path)
    pred <- if (is.null(fit$prediction)) data.frame(karyotype = character(), fitness = numeric()) else fit$prediction
    sc <- stt_score_predictions(nodes, truth_rate, pred, config$scoring$reference_min_count)
    r[[length(r) + 1L]] <- cbind(data.frame(dataset_id = id, multiple = m, method = meth, status = fit$status,
                                            seconds = fit$seconds, stringsAsFactors = FALSE), sc$metrics)
  }
  do.call(rbind, r)
}, mc.cores = cores, mc.preschedule = FALSE)
# benchmark_rc: a worker that failed (try-error) or was killed (NULL) stops the step
bad <- vapply(rows, function(r) is.null(r) || inherits(r, "try-error"), logical(1))
if (any(bad)) { print(utils::head(rows[bad], 3)); stop("datasets not scored: ", sum(bad), " of ", length(rows)) }
metrics <- merge(index, do.call(rbind, rows[!bad]), by = "dataset_id")
utils::write.csv(metrics, file.path(out, "metrics_heldout_grid.csv"), row.names = FALSE)
cat("rows", nrow(metrics), "\n"); print(table(metrics$method, metrics$multiple))
