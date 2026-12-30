# Environment probe of benchmark_rc (M0): what an R process sees through
# bench_rscript. Writes Results/00_provenance/env_probe_<alfak>.rds and prints
# a summary. Checks:
#   - the R profile ran (rc_repro attached, RNG seeded from the task key)
#   - the seed derivation in R equals the one in bash (RC_TASK_SEED)
#   - two draws after rc_set_seed() of the same stage are identical
#   - builds of karst, alfakR, rvsim and the image's library paths
#   - one thread for the numerical libraries
#   - old result folders are not visible inside the container
home <- Sys.getenv("BENCH_HOME")
stopifnot("rc_repro" %in% search())
r_seed <- rc_seed_of(paste("benchmark_rc", Sys.getenv("RC_TASK_KEY"), sep = "|"))
bash_seed <- as.integer(Sys.getenv("RC_TASK_SEED"))
a <- { rc_set_seed("probe"); stats::runif(5) }
b <- { rc_set_seed("probe"); stats::runif(5) }
pk <- function(p) if (requireNamespace(p, quietly = TRUE))
  paste(as.character(utils::packageVersion(p)), find.package(p)) else NA_character_
visible <- c(review_2026_12 = dir.exists("/share/lab_crd/taoli/Project/karst/benchmark/review_2026_12"),
             rc_results = dir.exists("/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/results_rc"))
res <- list(info = rc_task_info(), r_seed = r_seed, bash_seed = bash_seed, seed_match = identical(r_seed, bash_seed),
            draws_equal = identical(a, b), rng = RNGkind(),
            packages = c(karst = pk("karst"), alfakR = pk("alfakR"), rvsim = pk("rvsim"), glmmTMB = pk("glmmTMB"),
                         digest = pk("digest"), TMB = pk("TMB"), deSolve = pk("deSolve"), fields = pk("fields"),
                         transport = pk("transport"), data.table = pk("data.table")),
            lib_paths = .libPaths(), old_folders_visible = visible,
            blas = tryCatch(sessionInfo()$BLAS, error = function(e) NA))
out <- file.path(home, "Results", "00_provenance", paste0("env_probe_", Sys.getenv("ALFAK", "dev"), ".rds"))
saveRDS(res, out)
cat("seed R/bash:", r_seed, bash_seed, " match:", res$seed_match, " repeat draws equal:", res$draws_equal, "\n")
cat("RNGkind:", paste(res$rng, collapse = "/"), "\n")
print(res$packages)
cat("old folders visible:", paste(names(visible), visible, collapse = ", "), "\n")
cat("threads:", paste(res$info$threads, collapse = " "), "\n")
stopifnot(res$seed_match, res$draws_equal, !any(visible))
