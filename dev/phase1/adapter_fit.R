#!/usr/bin/env Rscript
# One fit (or a range "a-b") of any evaluation set through dev/R/adapters.R.
#   Rscript dev/phase1/adapter_fit.R TASK_FILE ID
# Task columns: method, lib, kind, dataset_id, extra. `extra` is an R
# expression giving a list of further fit_sparse_joint arguments; it may use
# `a`, the adapter (e.g. "list(miscall = a$meta$call_error)").
# Output: DEV_RESULTS/phase1/fits/<method>/<kind>/<dataset_id>.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
for (f in c("eset.R", "devbench.R", "adapters.R")) source(file.path(dev_repo, "dev", "R", f))
args <- commandArgs(TRUE)
tasks <- utils::read.delim(args[[1L]], stringsAsFactors = FALSE)
ids <- if (grepl("-", args[[2L]], fixed = TRUE)) {
  r <- as.integer(strsplit(args[[2L]], "-", fixed = TRUE)[[1L]]); seq(r[[1L]], r[[2L]])
} else as.integer(args[[2L]])
library_dir <- Sys.getenv("DEV_LIBDIR", "")
if (!nzchar(library_dir)) library_dir <- file.path(dev_results, "lib", tasks$lib[[ids[[1L]]]])
if (!dir.exists(file.path(library_dir, "karst"))) stop("No karst in ", library_dir)
.libPaths(c(library_dir, .libPaths()))
loadNamespace("karst")
for (i in ids[ids <= nrow(tasks)]) {
  task <- tasks[i, , drop = FALSE]
  if (basename(library_dir) != task$lib) stop("Task ", i, " needs library ", task$lib, ", loaded ", library_dir)
  path <- file.path(dev_results, "phase1", "fits", task$method, task$kind, paste0(task$dataset_id, ".rds"))
  if (file.exists(path)) next
  started <- proc.time()[["elapsed"]]
  result <- tryCatch({
    a <- dev_adapter(task$kind, task$dataset_id)
    extra <- if (!is.na(task$extra) && nzchar(task$extra)) eval(parse(text = task$extra)) else list()
    fit <- suppressWarnings(do.call(karst::fit_sparse_joint, utils::modifyList(a$args, extra)))
    scored <- dev_adapter_score(a, stats::predict(fit, a$nodes$karyotype))
    list(status = "ok", objective = fit$diagnostics$objective, history = fit$diagnostics$history,
         metrics = scored$metrics, nodes = scored$nodes, meta = a$meta, extra = extra)
  }, error = function(e) list(status = "failed", detail = conditionMessage(e)))
  result <- c(list(method = task$method, kind = task$kind, dataset_id = task$dataset_id,
                   seconds = proc.time()[["elapsed"]] - started), result)
  dev_save_rds(result, path)
}
