# P2 development: one block mask of one core dataset. The block (one major and
# the seen karyotypes given to it at distance 1, p2_blocks()) is removed at
# both time points, all-zero rows are dropped, and the counts are refitted with
# the same settings. Truth is not read.
#   Rscript scripts/p2_mask.R TASK_FILE ID   (columns: dataset_id, split, input_file, block, major)
# Output RUN_RESULTS/p2/<split>/masks/<dataset_id>/block_<block>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
source(file.path(run_code, "scripts", "p2_lib.R"))
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
base <- file.path(run_results, "p2", task$split)
out_file <- file.path(base, "masks", task$dataset_id, sprintf("block_%03d.rds", as.integer(task$block)))
if (file.exists(out_file)) quit(save = "no")
inp <- readRDS(if (startsWith(task$input_file, "/")) task$input_file else file.path(run_code, task$input_file))
counts <- inp$counts; interval <- inp$interval; beta <- inp$beta
rm(inp)
rownames(counts) <- canon(rownames(counts))
fit <- readRDS(file.path(base, "fits", paste0(task$dataset_id, ".rds")))
seen <- rownames(counts)[rowSums(counts) > 0]
blocks <- p2_blocks(fit, seen)
b <- blocks[[as.integer(task$block)]]
stopifnot(identical(b$major, task$major))
done <- function(status, ...) {
  save_rds_atomic(c(list(dataset_id = task$dataset_id, block = as.integer(task$block), major = b$major,
                         masked = b$masked, status = status, peak_mb = peak_rss_mb()), list(...)), out_file)
  cat(task$dataset_id, task$block, status, "\n"); quit(save = "no")
}
keep <- !(rownames(counts) %in% b$masked)
mc <- counts[keep, , drop = FALSE]
mc <- mc[rowSums(mc) > 0, , drop = FALSE]
if (!nrow(mc)) done("empty_input")
if (any(colSums(mc) == 0)) done("end_without_cells")
t0 <- proc.time()[["elapsed"]]
mfit <- tryCatch(p2_fit_counts(mc, interval, beta), error = function(e) e)
seconds <- proc.time()[["elapsed"]] - t0
if (inherits(mfit, "error")) done("fit_failed", condition_class = class(mfit)[[1L]], message = conditionMessage(mfit),
                                  seconds = seconds)
if (is.null(mfit$trend$observed_level)) done("no_common_level", seconds = seconds)
in_new <- b$masked %in% mfit$summary$karyotype
stopifnot(!any(b$masked %in% rownames(mc)))
done("ok", seconds = seconds, still_in_domain = b$masked[in_new], pseudo_D = b$masked[!in_new],
     masked_cells = colSums(counts[!keep, , drop = FALSE]), fit = mfit)
