# Step 07 (RED): the KARST fit of one Oracle unit, blind. Reads only
# p1_oracle/blind/<alias>.rds (anonymous id, A/C counts, interval, beta).
#   Rscript scripts/o_fit.R TASK_FILE ID      (task column: alias)
# fit_sparse_joint(beta from the file, asserted 5e-5; birth_rate 1, balance,
# min_cn 1, max_cn 8: stt_method_karst_sparse_joint's settings);
# as_alfak(minobs 10, nboot 500, n0 5e4, nb 2e6 (the generator's sizes),
# correct_efflux TRUE, xval FALSE, first_time 0) after set.seed(1);
# align_karst_landscape() on E = align_list(counts)$E (division rates per day,
# efflux-corrected); N_const = minobs-10 landscape mean weighted by C's counts.
# Output RUN_RESULTS/p1_oracle/fits/<alias>/{fitness_K.rds, status.rds}
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
task <- task_row(commandArgs(TRUE)[[1]], commandArgs(TRUE)[[2]])
alias <- task$alias
b <- readRDS(file.path(run_results, "p1_oracle", "blind", paste0(alias, ".rds")))
stopifnot(identical(sort(names(b)), sort(c("id", "counts", "interval", "beta"))), identical(b$id, alias), b$beta == 5e-5)
out <- file.path(run_results, "p1_oracle", "fits", alias)
dir.create(out, recursive = TRUE, showWarnings = FALSE)
done <- function(status, ...) {
  run_save_rds(c(list(alias = alias, status = status, host = Sys.info()[["nodename"]], peak_mb = peak_rss_mb()), list(...)),
               file.path(out, "status.rds"))
  cat(alias, status, "\n"); quit(save = "no")
}
x <- as.matrix(b$counts); storage.mode(x) <- "double"
stopifnot(identical(canon(rownames(x)), rownames(x)))
t0 <- proc.time()[["elapsed"]]
fit <- tryCatch(karst::fit_sparse_joint(x, dt = b$interval, beta = b$beta, birth_rate = 1, initial_state = "balance",
                                        min_cn = 1L, max_cn = 8L), error = function(e) e)
fit_seconds <- proc.time()[["elapsed"]] - t0
if (inherits(fit, "error")) done("fit_failed", message = conditionMessage(fit), fit_seconds = fit_seconds)
dir10 <- file.path(out, "minobs_10")
ex <- tryCatch({ set.seed(1L)
  a <- karst::as_alfak(fit, minobs = 10, nboot = 500, n0 = 5e4, nb = 2e6, correct_efflux = TRUE, xval = FALSE, first_time = 0)
  karst::write_alfak_outputs(a, dir10); TRUE }, error = function(e) e)
if (inherits(ex, "error")) done("export_failed", message = conditionMessage(ex), fit_seconds = fit_seconds, fit_beta = fit$data$beta)
E <- align_list(x)$E
K <- align_karst_landscape(fit, dir10, E, correct_efflux = TRUE)
lsc <- readRDS(file.path(dir10, "landscape.Rds"))
x1 <- canon_counts(x[, ncol(x)], rownames(x)); x0 <- x1 / sum(x1)
po <- x1[as.character(lsc$k)]; po[is.na(po)] <- 0
N_const <- if (sum(po) > 0) sum(po * lsc$mean) / sum(po) else NA_real_
mK_C <- sum(x0 * K$mean[match(names(x0), E)])
run_save_rds(list(alias = alias, E = E, mean = K$mean, N_const = N_const, N_cells = sum(po), x0 = x0, K_C_weighted_mean = mK_C,
                  orig_k = as.character(lsc$k), orig_mean = lsc$mean, check_original = K$check_original),
             file.path(out, "fitness_K.rds"))
done(if (K$check_original <= 1e-8 && is.finite(N_const)) "ok" else "check_failed", fit_seconds = fit_seconds,
     fit_beta = fit$data$beta, n_E = length(E), n_orig = nrow(lsc), N_const = N_const, K_C_weighted_mean = mK_C,
     diagnostics = fit$diagnostics[c("convergence", "n_states", "n_major", "domain_coverage")])
