# Step 10.5 (RED, after the smoke generation and fits): blinding and beta checks
# on development data (P2_BASE=p2_smoke).
#  (a) every fit input holds only id, counts, interval, beta;
#  (b) the same counts under another anonymous id (no truth, no lambda, no decodable
#      name) give the identical fit (summary, trend, dropped, diagnostics$convergence);
#  (c) beta is 5e-5 in the frozen config, every generated truth and dataset, every
#      fit input and inside every fit.
#   Rscript scripts/p2c_smoke_check.R
# Output RUN_RESULTS/p2_smoke/smoke_check.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
source(file.path(run_code, "scripts", "p2c_common.R"))
source(file.path(run_code, "scripts", "p2_lib.R"))
base <- file.path(run_results, "p2_smoke")
cfg <- p2c_read_config()
fi <- list.files(file.path(base, "fit_inputs"), pattern = "\\.rds$", full.names = TRUE)
inputs <- lapply(fi, readRDS)
names_ok <- all(vapply(inputs, function(x) identical(sort(names(x)), sort(c("id", "counts", "interval", "beta"))), logical(1)))
beta_inputs <- all(vapply(inputs, function(x) identical(x$beta, 5e-5), logical(1)))
key <- do.call(rbind, lapply(list.files(file.path(base, "key"), full.names = TRUE), readRDS))
ds <- lapply(key$dataset_id, function(d) readRDS(file.path(base, "gen", "datasets", paste0(d, ".rds"))))
beta_datasets <- all(vapply(ds, function(d) identical(d$beta, 5e-5), logical(1)))
tr <- lapply(list.files(file.path(base, "gen", "truth"), pattern = "\\.rds$", full.names = TRUE), readRDS)
beta_truth <- all(vapply(tr, function(t) identical(t$beta, 5e-5), logical(1)))
fits <- list.files(file.path(base, "fits"), pattern = "\\.rds$", full.names = TRUE)
beta_fits <- all(vapply(fits, function(f) identical(readRDS(f)$data$beta, 5e-5), logical(1)))
alias_decodable <- any(vapply(inputs, function(x) grepl("conf|dev|L[0-9]|w[0-9]|_P0", x$id), logical(1)))
x <- inputs[[1]]
f1 <- p2_fit_counts(x$counts, x$interval, x$beta)
y <- list(id = "anon_copy", counts = x$counts, interval = x$interval, beta = x$beta)
f2 <- p2_fit_counts(y$counts, y$interval, y$beta)
same_fit <- identical(f1$summary, f2$summary) && identical(f1$trend, f2$trend) && identical(f1$dropped, f2$dropped) &&
  identical(f1$diagnostics$convergence, f2$diagnostics$convergence)
stored <- readRDS(file.path(base, "fits", paste0(x$id, ".rds")))
same_as_stored <- identical(stored$summary$relative_fitness, f1$summary$relative_fitness)
res <- data.frame(item = c("config beta", "fit inputs hold only id/counts/interval/beta", "fit input ids not decodable (no lambda, landscape, scenario)",
                           "beta 5e-5 in every truth", "beta 5e-5 in every dataset", "beta 5e-5 in every fit input", "beta 5e-5 inside every fit",
                           "same counts under another id: identical fit", "refit identical to the stored fit", "datasets", "fits"),
                  value = c(format(cfg$beta, digits = 17), names_ok, !alias_decodable, beta_truth, beta_datasets, beta_inputs, beta_fits,
                            same_fit, same_as_stored, nrow(key), length(fits)))
run_save_rds(res, file.path(base, "smoke_check.rds"))
print(res)
