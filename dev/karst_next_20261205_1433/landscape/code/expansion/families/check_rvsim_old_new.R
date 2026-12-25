# Part E, E1 regression on the production build: the rvsim build made from the
# pre-E1 sources (Code/env/lib/rvsim_pre_e1) against the rebuilt one
# (Code/env/lib/rvsim), both compiled by Code/env/build_libs.sh with the same
# flags. For the families of the review round (G at four wavelengths, A, E, D
# at both levels, N; two U0/U2 seeds each):
#   fitness (both GRF styles) and viability on 5,000 random karyotypes (copy
#   numbers 0-10) plus the founder's 44 neighbours;
#   both simulators, 30 days at beta 2e-3 from 5e3 founders, population cap
#   2e5 (records on days 10, 20, 30, passage records to day 30): populations,
#   passages, passage snapshots.
#
#   Rscript expansion/families/check_rvsim_old_new.R run LIB OUT.rds   one build's values
#   Rscript expansion/families/check_rvsim_old_new.R compare A.rds B.rds OUT.tsv
# Each `run` loads only the rvsim namespace in LIB (one build per process).
args <- commandArgs(trailingOnly = TRUE)
home <- Sys.getenv("ROUND_HOME")
bench <- Sys.getenv("BENCH_HOME")
mode <- args[[1L]]
if (mode == "run") {
  lib <- args[[2L]]; out <- args[[3L]]
  Sys.unsetenv("RVSIM_LIB")
  source(file.path(home, "sim", "sim_api.R"))
  ns <- loadNamespace("rvsim", lib.loc = lib)
  for (f in c("rv_abm_alfak_cpp", "rv_abm_karst_cpp", "rv_landscape_fitness_cpp", "rv_landscape_viable_cpp"))
    assign(f, get(f, envir = ns), envir = globalenv())
  targets <- utils::read.delim(file.path(bench, "Results", "expansion", "families", "family_targets_4w.tsv"))
  t08 <- targets[targets$wavelength == 0.8, ]
  spec <- data.frame(family = c(rep("G", 8), rep("A", 4), rep("E", 4), rep("D", 4), rep("N", 2)),
                     level = c(rep(c("0.2", "0.4", "0.8", "1.6"), each = 2), rep(c("3", "8"), each = 2),
                               rep(c("10", "40"), each = 2), rep(c("weak", "strong"), each = 2), "flat", "flat"),
                     seed = c(910001, 910002, 910026, 910027, 910051, 910052, 910076, 910077, 910101, 910102,
                              910116, 910117, 910131, 910132, 910146, 910147, 910161, 910162, 910176, 910177,
                              910281, 910282), stringsAsFactors = FALSE)
  set.seed(20261203L)
  k <- matrix(sample(0:10, 5000L * 22L, replace = TRUE), ncol = 22L)
  k <- rbind(k, rv_one_step(rep(2L, 22L)))
  res <- list()
  for (i in seq_len(nrow(spec))) {
    s <- spec[i, ]
    x <- rv_landscape_new(s$family, s$level, s$seed, t08)
    nm <- paste(s$family, s$level, s$seed, sep = "_")
    sims <- lapply(c("abm_alfak", "abm_karst"), function(sim) {
      r <- rv_sim_run(sim, x, stats::setNames(5e3, paste(rep(2L, 22), collapse = ".")), beta = 2e-3, seed = 1L,
                      record_days = c(10, 20, 30), passages_until = 30, end_day = 30,
                      abm = rv_abm_settings(max_pop = 2e5))
      r$settings <- NULL
      r
    })
    res[[nm]] <- list(f0 = rv_fitness(x, k, 0L), f1 = rv_fitness(x, k, 1L), viable = rv_viable(x, k),
                      alfak = sims[[1]], karst = sims[[2]])
  }
  saveRDS(list(lib = lib, sources = utils::read.delim(system.file("sources.tsv", package = "rvsim", lib.loc = lib)),
               values = res), out)
  cat("wrote", out, "\n")
} else if (mode == "compare") {
  a <- readRDS(args[[2L]]); b <- readRDS(args[[3L]])
  stopifnot(identical(names(a$values), names(b$values)))
  rows <- do.call(rbind, lapply(names(a$values), function(n) {
    x <- a$values[[n]]; y <- b$values[[n]]
    data.frame(landscape = n, fitness_style0 = identical(x$f0, y$f0), fitness_style1 = identical(x$f1, y$f1),
               max_abs_diff = max(abs(c(x$f0 - y$f0, x$f1 - y$f1))), viable = identical(x$viable, y$viable),
               sim_alfak = identical(x$alfak, y$alfak), sim_karst = identical(x$karst, y$karst))
  }))
  utils::write.table(rows, args[[4L]], sep = "\t", quote = FALSE, row.names = FALSE)
  print(rows, row.names = FALSE)
  ok <- all(rows$fitness_style0, rows$fitness_style1, rows$viable, rows$sim_alfak, rows$sim_karst)
  cat(if (ok) "PASS" else "FAIL", "\n")
  if (!ok) quit(status = 1L)
}
