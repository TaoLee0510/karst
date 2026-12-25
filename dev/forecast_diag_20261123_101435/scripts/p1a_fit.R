# Step 04.3-04.4 (RED): one fit of one panel origin. The A/C input is rebuilt
# independently from the paper's raw Salehi input file: canonical labels, rows
# of the same label summed, rows zero at both ends dropped, ordered by A + C
# descending then label. K and ALFAK share this input and its ordered list E.
#   Rscript scripts/p1a_fit.R TASK_FILE ID        (task columns: traj_id, method)
# method K: karst::fit_sparse_joint(beta 5e-5, birth_rate 1, balance, min_cn 0);
#   as_alfak(minobs 10, nboot 500, n0 1e5, nb 1e7, correct_efflux TRUE, xval FALSE,
#   first_time) after set.seed(1); align_karst_landscape() on E; N_const = the
#   minobs-10 landscape's mean weighted by C's counts on that list.
# method ALFAK: alfakR::alfak(minobs 10, nboot 500, n0 1e5, nb 1e7, pm 5e-5,
#   correct_efflux TRUE, landscape_data_output TRUE) after set.seed(1);
#   align_alfak_landscape() on E (own list: its mean; elsewhere stable Kriging).
# Never reads a target's counts. Output RUN_RESULTS/p1_alfak/{inputs,fits}/...
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$traj_id; method <- task$method
out <- file.path(run_results, "p1_alfak", "fits", id)
status_file <- file.path(out, paste0("status_", method, ".rds"))
dir.create(out, recursive = TRUE, showWarnings = FALSE)
done <- function(status, ...) {
  run_save_rds(c(list(id = id, method = method, status = status, host = Sys.info()[["nodename"]],
                      job = Sys.getenv("SLURM_JOB_ID"), peak_mb = peak_rss_mb(), finished = format(Sys.time())), list(...)), status_file)
  cat(id, method, status, "\n"); quit(save = "no")
}
## ---- rebuild the input (the same code for both methods) ----
rebuild_input <- function(id) {
  yi <- readRDS(file.path(paths$salehi_inputs, paste0(id, ".Rds")))
  raw <- as.matrix(yi$x)
  if (ncol(raw) != 2L) stop("not a native two-point input: ", ncol(raw), " time points")
  lab <- canon(rownames(raw))
  cnt <- rowsum(matrix(as.numeric(raw), nrow = nrow(raw)), lab, reorder = FALSE)
  cnt <- cnt[rowSums(cnt) > 0, , drop = FALSE]
  o <- order(-rowSums(cnt), rownames(cnt), method = "radix")
  x <- cnt[o, , drop = FALSE]; colnames(x) <- colnames(raw)
  yi2 <- yi; yi2$x <- x
  list(yi = yi2, x = x, times = input_times(yi2), raw_times = input_times(yi), raw_rows = nrow(raw), dt = yi$dt)
}
inp <- rebuild_input(id)
x <- inp$x
E <- align_list(x)$E
ttr <- readRDS(file.path(ttr_results, "p1", "inventory", "inputs_two_point.rds"))[[id]]
tx <- as.matrix(ttr$x); storage.mode(tx) <- "double"
reg <- list(times_equal_ttr = isTRUE(all.equal(inp$times, ttr$times)),
            A_counts_equal_ttr = identical(counts_hash(canon_counts(x[, 1], rownames(x))), counts_hash(canon_counts(tx[, 1], rownames(tx)))),
            C_counts_equal_ttr = identical(counts_hash(canon_counts(x[, 2], rownames(x))), counts_hash(canon_counts(tx[, 2], rownames(tx)))),
            E_set_equal_ttr = setequal(E, align_list(tx)$E), E_order_equal_ttr = identical(E, align_list(tx)$E),
            rows_rebuilt = nrow(x), rows_raw = inp$raw_rows, rows_ttr = nrow(tx))
if (method == "K") run_save_rds(c(inp, list(id = id, E = E, E_hash = obj_hash(E), future_days = ttr$future_days, regression = reg)),
                                file.path(run_results, "p1_alfak", "inputs", paste0(id, ".rds")))
x1 <- canon_counts(x[, ncol(x)], rownames(x)); x0 <- x1 / sum(x1)
stopifnot(all(names(x1) %in% E))
if (method == "K") {
  t0 <- proc.time()[["elapsed"]]
  fit <- tryCatch(karst::fit_sparse_joint(x, dt = diff(inp$times), beta = 5e-5, birth_rate = 1,
                                          initial_state = "balance", min_cn = 0), error = function(e) e)
  fit_seconds <- proc.time()[["elapsed"]] - t0
  if (inherits(fit, "error"))
    done("fit_failed", condition_class = class(fit)[[1L]], message = conditionMessage(fit), fit_seconds = fit_seconds, regression = reg)
  run_save_rds(fit, file.path(out, "karst_fit.rds"))
  dir10 <- file.path(out, "karst_minobs_10")
  t1 <- proc.time()[["elapsed"]]
  ex <- tryCatch({ set.seed(1L)
    a <- karst::as_alfak(fit, minobs = 10, nboot = 500, n0 = 1e5, nb = 1e7, correct_efflux = TRUE, xval = FALSE,
                         first_time = inp$times[1]); karst::write_alfak_outputs(a, dir10); TRUE }, error = function(e) e)
  export_seconds <- proc.time()[["elapsed"]] - t1
  if (inherits(ex, "error"))
    done("export_failed", message = conditionMessage(ex), fit_seconds = fit_seconds, export_seconds = export_seconds,
         diagnostics = fit$diagnostics[c("convergence", "n_states", "n_major", "domain_coverage")], regression = reg)
  t2 <- proc.time()[["elapsed"]]
  K <- align_karst_landscape(fit, dir10, E, correct_efflux = TRUE)
  lsc <- readRDS(file.path(dir10, "landscape.Rds"))
  po <- x1[as.character(lsc$k)]; po[is.na(po)] <- 0
  N_const <- if (sum(po) > 0) sum(po * lsc$mean) / sum(po) else NA_real_
  # regression with the OLD fit of the same trajectory (karst 1.1.3, TTR/OLD inputs)
  oldf <- file.path(old_results, "p1", "fits", id, "fitness_K.rds")
  old <- if (file.exists(oldf)) readRDS(oldf) else NULL
  reg$old_fitness_found <- !is.null(old)
  if (!is.null(old)) {
    mo <- match(old$E, E)
    reg$old_E_same_set <- setequal(old$E, E)
    reg$old_mean_max_abs_diff <- if (all(!is.na(mo))) max(abs(old$mean - K$mean[mo])) else NA_real_
    reg$old_N_const_diff <- old$N_const - N_const
  }
  run_save_rds(list(id = id, E = E, mean = K$mean, level = K$level, level_spread = K$level_spread,
                    check_original = K$check_original, x0 = x0, N_const = N_const, N_cells = sum(po),
                    orig_k = as.character(lsc$k), orig_mean = lsc$mean), file.path(out, "fitness_K.rds"))
  done(if (K$check_original <= 1e-8 && is.finite(N_const)) "ok" else "check_failed",
       fit_seconds = fit_seconds, export_seconds = export_seconds, align_seconds = proc.time()[["elapsed"]] - t2,
       n_E = length(E), n_orig = nrow(lsc), check_original = K$check_original, N_const = N_const, N_cells = sum(po),
       diagnostics = fit$diagnostics[c("convergence", "n_states", "n_major", "domain_coverage", "optimisation")], regression = reg)
}
if (method == "ALFAK") {
  dir <- file.path(out, "alfak_minobs_10")
  t0 <- proc.time()[["elapsed"]]
  res <- tryCatch({ set.seed(1L)
    alfakR::alfak(inp$yi, dir, passage_times = NULL, minobs = 10, nboot = 500, n0 = 1e5, nb = 1e7, pm = 5e-5,
                  correct_efflux = TRUE, landscape_data_output = TRUE); TRUE }, error = function(e) e)
  fit_seconds <- proc.time()[["elapsed"]] - t0
  if (inherits(res, "error")) done("fit_failed", message = conditionMessage(res), fit_seconds = fit_seconds, regression = reg)
  t1 <- proc.time()[["elapsed"]]
  A <- tryCatch(align_alfak_landscape(dir, E), error = function(e) e)
  if (inherits(A, "error")) done("align_failed", message = conditionMessage(A), fit_seconds = fit_seconds, regression = reg)
  lsc <- readRDS(file.path(dir, "landscape.Rds"))
  run_save_rds(list(id = id, E = E, mean = A$mean, source = A$source, agreement = A$agreement, x0 = x0,
                    orig_k = as.character(lsc$k), orig_mean = lsc$mean), file.path(out, "fitness_ALFAK.rds"))
  done(if (all(is.finite(A$mean))) "ok" else "nonfinite", fit_seconds = fit_seconds, align_seconds = proc.time()[["elapsed"]] - t1,
       n_E = length(E), n_orig = nrow(lsc), orig_in_E = mean(lsc$k %in% E), share_kriging = mean(A$source == "kriging"),
       agreement = A$agreement, x0_in_orig = sum(x0[names(x0) %in% lsc$k]),
       alfak_version = as.character(packageVersion("alfakR")), regression = reg)
}
