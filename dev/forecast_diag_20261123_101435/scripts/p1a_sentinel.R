# Step 04.3 negative control (RED, one job; outside the panel): a development
# sentinel with a hidden time point B. The A/C input is rebuilt from the raw file
# as for the panel (first and last time points only). A copy of the raw input
# with B's counts scrambled (reversed and doubled) must give the identical rebuilt
# input, E, KARST fit, minobs-10 export and seed-1 forecast; the fit and forecast
# code never reads target counts (checked by a source scan of p1a_fit.R and
# p1a_forecast.R for the inventory's targets file).
#   Rscript scripts/p1a_sentinel.R
# Output RUN_RESULTS/p1_alfak/sentinel.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
mp <- utils::read.delim(file.path(ttr_results, "p1", "inventory", "multitime_paths.tsv"), stringsAsFactors = FALSE)
cand <- mp[mp$n_timepoints == 3L & mp$source %in% c("SA906", "SA1035"), ]
cand <- cand[order(cand$cells_A + cand$cells_C, cand$traj_id), ]
id <- cand$traj_id[1]
rebuild <- function(yi) {
  raw <- as.matrix(yi$x); raw <- raw[, c(1L, ncol(raw)), drop = FALSE]
  lab <- canon(rownames(raw))
  cnt <- rowsum(matrix(as.numeric(raw), nrow = nrow(raw)), lab, reorder = FALSE)
  cnt <- cnt[rowSums(cnt) > 0, , drop = FALSE]
  x <- cnt[order(-rowSums(cnt), rownames(cnt), method = "radix"), , drop = FALSE]; colnames(x) <- colnames(raw)
  yi2 <- yi; yi2$x <- x; list(x = x, times = input_times(yi2))
}
yi <- readRDS(file.path(paths$salehi_inputs, paste0(id, ".Rds")))
stopifnot(ncol(yi$x) == 3L)
ym <- yi; ym$x[, 2] <- rev(ym$x[, 2]) * 2
pipeline <- function(y) {
  inp <- rebuild(y); x <- inp$x; E <- align_list(x)$E
  fit <- karst::fit_sparse_joint(x, dt = diff(inp$times), beta = 5e-5, birth_rate = 1, initial_state = "balance", min_cn = 0)
  d <- file.path(tempdir(), paste0("sent_", sample.int(1e9, 1))); set.seed(1L)
  a <- karst::as_alfak(fit, minobs = 10, nboot = 500, n0 = 1e5, nb = 1e7, correct_efflux = TRUE, xval = FALSE, first_time = inp$times[1])
  karst::write_alfak_outputs(a, d)
  K <- align_karst_landscape(fit, d, E, correct_efflux = TRUE)
  x1 <- canon_counts(x[, 2], rownames(x))
  fc <- align_abm_forecast(E, K$mean, x1 / sum(x1), 0:15, 5e-5, 1e5, 0.1, 1e7, 0.01, 10, 1L)
  list(x = x, times = inp$times, E = E, rel = fit$summary$relative_fitness, lsc = readRDS(file.path(d, "landscape.Rds")), mean = K$mean, fc = fc$freq[[16]])
}
p0 <- pipeline(yi); p1 <- pipeline(ym)
src <- c(readLines(file.path(run_code, "scripts", "p1a_fit.R")), readLines(file.path(run_code, "scripts", "p1a_forecast.R")))
res <- data.frame(item = c("sentinel trajectory", "B counts changed (cells)", "rebuilt input identical", "times identical", "E identical",
                           "fit relative fitness identical", "minobs-10 landscape identical", "K on E identical", "seed-1 day-15 forecast identical",
                           "fit/forecast code reads targets.rds"),
                  value = c(id, sum(abs(ym$x[, 2] - yi$x[, 2])), identical(p0$x, p1$x), identical(p0$times, p1$times), identical(p0$E, p1$E),
                            identical(p0$rel, p1$rel), identical(p0$lsc, p1$lsc), identical(p0$mean, p1$mean), identical(p0$fc, p1$fc),
                            any(grepl("targets\\.rds", src))))
run_save_rds(res, file.path(run_results, "p1_alfak", "sentinel.rds"))
print(res)
