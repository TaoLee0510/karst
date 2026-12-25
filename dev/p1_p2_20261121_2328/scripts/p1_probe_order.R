# P1 probe: does the order of E change an ABM forecast (same seed)?
#   Rscript scripts/p1_probe_order.R ID
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
id <- commandArgs(TRUE)[[1]]
K <- readRDS(file.path(run_results, "p1", "fits", id, "fitness_K.rds"))
h <- readRDS(file.path(Sys.getenv("DEV_RESULTS_RO"), "realdata", "extend", "lists", "two_step", paste0(id, ".rds")))
yi <- salehi_input(id, ends = TRUE, paths)
x1 <- canon_counts(yi$x[, ncol(yi$x)], rownames(yi$x)); x0 <- x1 / sum(x1)
times <- seq(0, 15, by = 1)
run <- function(E, mean) align_abm_forecast(E, mean, x0, times, p = 5e-5, pop_size = 1e5, delta_t = 0.1, max_pop = 1e7,
                                            culling = 0.01, record_interval = 10, seed = 1L)
a <- run(K$E, K$mean)
b <- run(h$E, K$mean[match(h$E, K$E)])
d <- vapply(seq_along(times), function(i) {
  ks <- union(names(a$freq[[i]]), names(b$freq[[i]]))
  va <- a$freq[[i]][ks]; va[is.na(va)] <- 0; vb <- b$freq[[i]][ks]; vb[is.na(vb)] <- 0
  max(abs(va - vb))
}, numeric(1))
cat("max abs difference by day:", signif(d, 3), "\n")
ia <- alfakR:::prepare_abm_initial_population({v <- stats::setNames(numeric(length(K$E)), K$E); v[names(x0)] <- x0; v}, 1e5)
ib <- alfakR:::prepare_abm_initial_population({v <- stats::setNames(numeric(length(h$E)), h$E); v[names(x0)] <- x0; v}, 1e5)
cat("initial allocations equal (as sets):", identical(unlist(ia)[order(names(ia))], unlist(ib)[order(names(ib))]), "\n")
