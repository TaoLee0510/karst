# T01 (builds): the right library is recognised and a wrong one refused; with no switch on, patched-off and research fit exactly like the baseline (two and three time points, neutral and matched map).
source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({
  run <- Sys.getenv("RUN"); a <- commandArgs(TRUE); prof <- c("baseline", "patched-off", "research")
  if (length(a)) {                                                    # child: one profile
    ua_acc_boot(own = "build_check.R"); ua_acc_check_build(a[1L]); h <- new.env(parent = asNamespace("karst")); sys.source(file.path(run, "build", a[1L], "src", "tests", "testthat", "helper-sparse-joint.R"), envir = h)
    one <- function(counts, dt, ...) { set.seed(11); f <- karst::fit_sparse_joint(counts, dt = dt, beta = 5e-4, ...); m <- karst::as_alfak(f, minobs = 10, nboot = 20, n0 = 5e4, nb = 2e6, correct_efflux = TRUE, first_time = 0, xval = FALSE, seed = 3L)
      list(summary = f$summary, posterior = f$posterior, trend = f$trend, objective = f$diagnostics$objective, convergence = f$diagnostics$convergence, settings = f$settings, map = m$landscape) }
    x <- h$simulate_sparse_joint_counts(); y <- h$simulate_series_counts(times = c(0, 20, 40)); cn <- function(z) if (is.list(z) && !is.null(z$counts)) z$counts else z
    r <- list(two = one(cn(x), 60), three = one(cn(y), c(20, 20), series = "anchored")); ua_acc_write_rds(r, file.path(run, "tmp", paste0("t01_", a[1L], "_", a[2L], ".rds"))); quit(status = 0L)
  }
  ua_acc_boot(own = "build_check.R"); source(file.path(Sys.getenv("CODE"), "tests", "helper.R")); t_start("T01_builds"); tag <- Sys.getpid()
  child <- function(p, lib) system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(file.path(Sys.getenv("CODE"), "tests", "T01.R")), p, paste0(tag, if (p != lib) "w")), stdout = file.path(run, "logs", sprintf("t01_%s_%s.log", p, lib)), stderr = file.path(run, "logs", sprintf("t01_%s_%s.log", p, lib)), env = paste0("R_LIBS=", shQuote(paste(c(file.path(run, "build", lib, "lib"), Sys.getenv("ACC_R_LIBS_BASE")), collapse = ":"))))
  ex <- unlist(parallel::mclapply(1:4, function(i) child(c(prof, "baseline")[i], c(prof, "research")[i]), mc.cores = if (nzchar(Sys.getenv("SLURM_JOB_ID"))) 1L else 3L))
  t_ok("right_library_accepted", all(ex[1:3] == 0L), paste(ex, collapse = " ")); t_ok("wrong_library_refused", ex[4L] == 1L && any(grepl("wrong build", readLines(file.path(run, "logs", "t01_baseline_research.log")))))
  r <- lapply(prof, function(p) readRDS(file.path(run, "tmp", sprintf("t01_%s_%d.rds", p, tag)))); t_ok("fits_are_real", nrow(r[[1L]]$two$summary) > 3L && all(vapply(r[[1L]]$two[c("summary", "map")], NROW, 1L) > 0L) && !identical(r[[1L]]$two$summary, r[[1L]]$three$summary), paste(nrow(r[[1L]]$two$summary), "and", nrow(r[[1L]]$three$summary), "karyotypes"))
  t_ok("every_compared_item_is_present", all(lengths(unlist(lapply(r, function(x) c(x$two, x$three)), recursive = FALSE)) > 0L) && is.finite(r[[1L]]$two$objective) && r[[1L]]$two$convergence == 0, paste(names(r[[1L]]$two), collapse = " "))
  for (i in 2:3) for (n in c("two", "three")) t_ok(paste(prof[i], n, "bitwise_equal_to_baseline", sep = "_"), identical(r[[1L]][[n]], r[[i]][[n]]))
  b <- lapply(prof, function(p) ua_acc_build_record(run, p)); t_ok("same_sources_without_patches", length(unique(vapply(b, `[[`, "", "tree_sha256"))) == 1L && all(vapply(b, `[[`, "", "patches") == "none"))
  t_end()
})
