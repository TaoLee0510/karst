# P1 step 2b: alfak's landscape on E for one trajectory, from the extend
# re-run of alfak (karst_dev/results/realdata/extend/alfak/<id>/minobs_10, read
# only; fit_alfak() settings: minobs 10, nboot 500, n0 1e5, nb 1e7, pm 5e-5,
# correct_efflux TRUE, landscape_data_output TRUE), via align_alfak_landscape().
#   Rscript scripts/p1_alfak_E.R TASK_FILE ID     (task column: id)
# Output RUN_RESULTS/p1/fits/<id>/fitness_A.rds, status_A.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$id
out <- file.path(run_results, "p1", "fits", id)
status_file <- file.path(out, "status_A.rds")
if (file.exists(status_file)) quit(save = "no")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
done <- function(status, ...) {
  save_rds_atomic(c(list(id = id, status = status, host = Sys.info()[["nodename"]], peak_mb = peak_rss_mb()),
                    list(...)), status_file)
  cat(id, status, "\n"); quit(save = "no")
}
dev_ro <- Sys.getenv("DEV_RESULTS_RO")
dir <- file.path(dev_ro, "realdata", "extend", "alfak", id, "minobs_10")
run <- tryCatch(readRDS(file.path(dir, "run.Rds")), error = function(e) NULL)
if (is.null(run)) done("no_alfak_run")
if (!identical(run$status, "ok") || !file.exists(file.path(dir, "bootstrap_res.Rds")))
  done("alfak_fit_failed_historical", message = run$message)
yi <- salehi_input(id, ends = TRUE, paths)
x <- as.matrix(yi$x); storage.mode(x) <- "double"
E <- align_list(x)$E
t0 <- proc.time()[["elapsed"]]
A <- tryCatch(align_alfak_landscape(dir, E), error = function(e) e)
if (inherits(A, "error")) done("align_failed", message = conditionMessage(A))
lsc <- readRDS(file.path(dir, "landscape.Rds"))
reg <- list(run_package = run$package, run_seed = run$seed)
hf <- file.path(dev_ro, "realdata", "extend", "fitness", "alfak", paste0(id, ".rds"))
if (file.exists(hf)) {
  h <- readRDS(hf)
  if (identical(h$status, "ok")) {
    hl <- readRDS(file.path(dev_ro, "realdata", "extend", "lists", "two_step", paste0(id, ".rds")))
    reg$E_identical_to_extend <- identical(hl$E, E)
    reg$extend_E_mean_max_diff <- if (reg$E_identical_to_extend) max(abs(h$E_mean - A$mean)) else NA
  } else reg$extend_fitness_status <- h$status
}
save_rds_atomic(list(id = id, E = E, mean = A$mean, source = A$source, agreement = A$agreement,
                     orig_k = as.character(lsc$k)), file.path(out, "fitness_A.rds"))
done(if (all(is.finite(A$mean))) "ok" else "nonfinite", seconds = proc.time()[["elapsed"]] - t0,
     agreement = A$agreement, n_E = length(E), n_orig = nrow(lsc), regression = reg)
