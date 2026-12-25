# Test of L2D-M1 fix3 (step M1.7 of line L2d): gate 6 end to end, through kn_l2d_g_run_sim("g6", ...) of R/kn_l2d_m1_gates_<Ver>.R, on SYNTHETIC fixtures.
#   Rscript R/tests/test_kn_l2d_m1_gate6_Ver3.R
# The defect (job 25493140): gate 6 passed the file <dataset_id>__truth.rds to kn_l2d_g6_check() as the truth object, but the truth task saves a RECORD
# list(dataset_id, row_id, status, message, truth, ...); `truth$generator` was NULL and switch(NULL, ...) in rv_grf_style() stopped: "EXPR must be a length 1 vector".
# Ver2 of the gates file must fail this test's gate-6 run with that message; Ver3 must pass it. The fixtures are made up in a temporary folder: three truth records and three
# populations (a toy GRF landscape of the simulators' own code, the nodes of a few karyotypes), one per true rule wuni, wlin3, wlen, and a data-set table with the columns the g6
# branch reads (no `split` column; it is a plain data frame in memory and is never written). The split guard is NOT started and the real guard functions are replaced by tripwires
# (as R/tests/test_kn_l2d_s4.R does); the study's design tables are not read. No population, data set, fit, truth object or table of the study is read. One R process at a time.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
dev <- file.path(study, "results_local", "l2d_m1_dev")
scratch <- file.path(dev, "test_gate6_Ver3_scratch"); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE)
lib_rate_base <- Sys.getenv("KN_L2D_RATE_BASE_LIB", file.path(dev, "lib_base")); lib_rvsim <- Sys.getenv("KN_L2D_M1B_RVSIM_LIB", file.path(dev, "lib_rvsim"))
for (d in c(lib_rate_base, lib_rvsim, file.path(dev, "rvhome"))) if (!dir.exists(d)) stop("a local build is missing (see log/L2D_M1.7.md): ", d, call. = FALSE)
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
rscript <- file.path(R.home("bin"), "Rscript")

# The child: builds the fixture under its own temporary study folder, then runs the g6 branch of the gates file named in its first argument, for the scenario named in the second.
child_code <- '
a <- commandArgs(TRUE); gates_file <- a[1L]; scenario <- a[2L]; out_rds <- a[3L]
.libPaths(c(Sys.getenv("R_LIBS"), .libPaths())); suppressPackageStartupMessages({ library(digest); library(karst) })
S <- Sys.getenv("KN_STUDY"); home <- file.path(Sys.getenv("KN_DEV"), "rvhome"); Sys.setenv(ROUND_HOME = home, RVSIM_LIB = file.path(Sys.getenv("KN_DEV"), "lib_rvsim"))
source(file.path(home, "sim", "sim_api.R")); source(file.path(home, "sim", "landscape", "kn_landscape.R")); rv_load_simulators()
source(file.path(S, "R", "kn_tables_lib.R")); source(file.path(S, "R", "kn_run2_lib.R")); source(file.path(S, "R", "kn_l2d_rate_plugins_Ver2.R"))
source(file.path(S, "R", "kn_run2_truth_lib.R")); source(file.path(S, "R", gates_file))
# tripwires: the real guard functions must never run here; the guard check of the readers is counted
guard_calls <- 0L; path_checks <- character(0)
kn_run2_assert_guard <- function() { guard_calls <<- guard_calls + 1L; invisible(TRUE) }
kn_assert_dev_path <- function(path) { path_checks <<- c(path_checks, path); invisible(TRUE) }   # the real one reads the lookup of the split guard, which is built from the design tables: not here
kn_split_guard_start <- function(...) stop("TRIPWIRE: kn_split_guard_start() called in a test", call. = FALSE)
kn_dev_rows <- function(...) stop("TRIPWIRE: kn_dev_rows() called in a test", call. = FALSE)
tmp <- Sys.getenv("KN_TMP"); stud <- file.path(tmp, "study"); dir.create(file.path(stud, "log"), recursive = TRUE)
troot <- file.path(tmp, "truths"); proot <- file.path(tmp, "populations"); gen <- "abm_karst"
dir.create(file.path(troot, gen), recursive = TRUE); dir.create(file.path(proot, gen), recursive = TRUE)
ls <- rv_landscape_grf(3, 0.8); dip <- rep(2L, 22)
labs <- c(paste(dip, collapse = "."), vapply(1:5, function(c) { v <- dip; v[c] <- 3L; paste(v, collapse = ".") }, ""), vapply(1:3, function(c) { v <- dip; v[c] <- 1L; paste(v, collapse = ".") }, ""))
beta <- kt_beta("lit2"); f <- as.numeric(rv_fitness(ls, labs, rv_grf_style(gen)))
rules <- c("wuni", "wlin3", "wlen"); tab <- data.frame(stringsAsFactors = FALSE, base_seed = KL2DG$gate_seeds[1L], design_id = KL2DG$gate_dataset_design, generator = gen, rate_id = "lit2", rule_id = rules,
                                                    dataset_id = paste0("toy_ds_", rules), population_id = paste0("toy_pop_", rules))
for (i in seq_along(rules)) {
  w <- kn_l2d_rate_weights(rules[i])
  nodes <- data.frame(karyotype = labs, fitness = f, rate = kn_run2_true_rate(f, gen, beta), stringsAsFactors = FALSE)
  truth <- list(dataset_id = tab$dataset_id[i], generator = gen, nodes = nodes, beta_own = beta, rate_id = "lit2", beta_own_chr = kn_l2d_beta_chr(beta, w), rate_rule_own = rules[i])
  rec <- list(dataset_id = tab$dataset_id[i], row_id = paste0(tab$dataset_id[i], "__truth"), status = "ok", message = "", truth = truth, seconds = 1, code_hash = "toy")   # the record, as kn_l2d_m1_truth_task_Ver2.R saves it
  if (scenario == "rate_off" && i == 3L) { rec$truth$nodes$rate[2L] <- rec$truth$nodes$rate[2L] + 1e-9 }
  if (scenario == "chr_off" && i == 2L) { rec$truth$beta_own_chr[3L] <- rec$truth$beta_own_chr[3L] * (1 + 1e-12) }
  if (scenario == "status_error" && i == 1L) { rec$status <- "error"; rec$message <- "data set unusable"; rec$truth <- NULL }
  if (scenario == "missing" && i == 2L) next
  saveRDS(rec, file.path(troot, gen, paste0(tab$dataset_id[i], "__truth.rds")))
  saveRDS(list(row = tab[i, ], landscape = ls), file.path(proot, gen, paste0(tab$population_id[i], ".rds")))
}
Sys.setenv(KN_L2D_M1_TRUTH = troot, KN_L2D_M1_POPULATIONS = proot)
res <- tryCatch({ kn_l2d_g_run_sim("g6", list(), tab, file.path(tmp, "work"), stud, tmp); list(error = NA_character_) }, error = function(e) list(error = conditionMessage(e), class = class(e)))
vf <- file.path(stud, "log", "l2d_m1_gate6.txt")
res$verdict <- if (file.exists(vf)) readLines(vf) else character(0)
res$guard_calls <- guard_calls; res$path_checks <- length(path_checks); res$has_helper <- exists("kn_l2d_g6_truth_of", mode = "function")
saveRDS(res, out_rds); cat("done\\n")'
cf <- file.path(scratch, "child_g6.R"); writeLines(child_code, cf)
run_child <- function(gates_file, scenario) {
  tmp <- file.path(scratch, paste0(sub("\\.R$", "", gates_file), "_", scenario)); unlink(tmp, recursive = TRUE); dir.create(tmp, recursive = TRUE)
  rds <- file.path(tmp, "result.rds")
  out <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(cf), gates_file, scenario, shQuote(rds)),
                                  env = c(paste0("R_LIBS=", lib_rate_base), paste0("KN_STUDY=", study), paste0("KN_DEV=", dev), paste0("KN_TMP=", tmp)), stdout = TRUE, stderr = TRUE))
  st <- attr(out, "status"); if (is.null(st)) st <- 0L
  list(status = st, out = out, res = if (file.exists(rds)) readRDS(rds) else NULL)
}
verdict1 <- function(r) if (length(r$res$verdict)) r$res$verdict[1L] else NA_character_

cat("== the old file (Ver2): the defect ==\n")
old <- run_child("kn_l2d_m1_gates_Ver2.R", "good")
ok(!is.null(old$res), "the Ver2 child ran the g6 branch to the end of its handler (the error is caught by the child)")
ok(!is.null(old$res) && identical(old$res$error, "EXPR must be a length 1 vector"), sprintf("Ver2 on three well-formed truth records stops with `EXPR must be a length 1 vector` (got: %s)", if (is.null(old$res)) paste(utils::tail(old$out, 3L), collapse = " | ") else old$res$error))
ok(!is.null(old$res) && length(old$res$verdict) == 0L, "Ver2 writes no verdict file (as on RED)")

cat("== the new file (Ver3): the fix ==\n")
new <- run_child("kn_l2d_m1_gates_Ver3.R", "good")
ok(!is.null(new$res) && is.na(new$res$error), sprintf("Ver3 runs gate 6 on the three records without an error (got: %s)", if (is.null(new$res)) paste(utils::tail(new$out, 3L), collapse = " | ") else new$res$error))
ok(identical(verdict1(new), "PASS"), "Ver3 writes PASS on line 1 of the verdict")
v <- new$res$verdict
ok(any(grepl("^n_nodes_checked=27$", v)) && sum(grepl("^truth_sha256:toy_ds_", v)) == 3L && sum(grepl("^population_sha256:toy_pop_", v)) == 3L && any(grepl("^gates_code_version=L2d M1 gates Ver3", v)), "the verdict holds 27 nodes checked (3 x 9), the sha256 of the three truth files and the three populations, and the Ver3 code version")
ok(isTRUE(new$res$has_helper) && new$res$guard_calls >= 12L && new$res$path_checks == 6L, "the helper kn_l2d_g6_truth_of exists; every read (6 files) and every hash of a truth file or population went through the guard check and the dev-path check")
ok(any(grepl("^sha256:R/kn_l2d_m1_gates_Ver3.R=", v)), "the verdict hashes R/kn_l2d_m1_gates_Ver3.R (the code that ran), not Ver2")

cat("== NEGATIVE CONTROLS on Ver3 ==\n")
r1 <- run_child("kn_l2d_m1_gates_Ver3.R", "rate_off")
ok(identical(verdict1(r1), "FAIL") && grepl("wlen", paste(r1$res$verdict, collapse = " ")) && grepl("field rate differs", paste(r1$res$verdict, collapse = " ")) && !is.na(r1$res$error), "a node rate off by 1e-9 in one truth object: gate 6 fails (verdict FAIL, names the rule and the rate)")
r2 <- run_child("kn_l2d_m1_gates_Ver3.R", "chr_off")
ok(identical(verdict1(r2), "FAIL") && grepl("beta_own_chr", paste(r2$res$verdict, collapse = " ")), "a recorded rate vector off by a factor 1 + 1e-12: gate 6 fails")
r3 <- run_child("kn_l2d_m1_gates_Ver3.R", "status_error")
ok(identical(verdict1(r3), "FAIL") && grepl("wuni: the truth file holds no truth object \\(status error\\)", paste(r3$res$verdict, collapse = " ")), "a truth record with status error and no truth: gate 6 fails with a clear reason (not a switch error)")
r4 <- run_child("kn_l2d_m1_gates_Ver3.R", "missing")
ok(identical(verdict1(r4), "FAIL") && grepl("wlin3: truth object or population is missing", paste(r4$res$verdict, collapse = " ")), "a missing truth file: gate 6 fails as before")

cat("== no tripwire fired ==\n")
ok(all(vapply(list(old, new, r1, r2, r3, r4), function(r) !is.null(r$res) && !any(grepl("TRIPWIRE", c(r$res$error, r$out))), NA)), "neither kn_split_guard_start() nor kn_dev_rows() was called in any child")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
if (fails > 0L) quit(status = 1L)
