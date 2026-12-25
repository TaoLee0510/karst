# End-to-end test of line TRJ (fix round 2.4 after audit 2.6, finding 10): ONE synthetic population goes through the writers and readers in order:
#   truth step (R/kn_trj_truth.R) -> package E's truth object and true-landscape runs (R/kn_run2_truth.R, R/kn_run2_task.R) -> the TRJ runner (R/kn_trj_task.R: the true-landscape
#   runs of cases A and B/C, KARST forecasts on stored synthetic fits) -> unit step (R/kn_trj_units.R) -> table step (R/kn_trj_score.R --tables).
#   Rscript R/tests/test_kn_trj_e2e.R   [KN_TRJ_LIB_DEV=<alfakR library>] [KN_TRJ_SIM_CACHE=<cache folder>] [KN_TRJ_E2E_UNITS_SCRIPT=R/kn_trj_units_r0.R  (shows the old step fails)]
# Every file the unit step reads is written by the real writer, so the layout is the real one: truth objects of cases B and C are extra outputs of the truth step's record (no run
# record of their own); package E's target record <ds>__fc_targets.rds is an extra output of package E's true-landscape run. A fit is a stored synthetic record (the true fitness on its
# support), as in R/tests/test_kn_trj_fc.R; the repro file of the table step is a synthetic table (item R is not part of this test). SYNTHETIC data only: the population is a made-up
# mixture of a founder and its neighbours on the landscape of a calibration base seed (160001, 160002; never a design seed); the data sets are made by the WRITER's own functions
# (draw_full and draw_depth parsed out of R/kn_dataset_task.R). No population, data set, truth object, fit, forecast or target record of the study is read, and no study table. The
# engine runs with KN_E2_TEST_ENGINE_POP (a small ABM population); the compiled simulators are cached under trj_local/test_fc/sim_cache; everything else lies in the session's
# temporary folder. One child process at a time.
lib_dev <- Sys.getenv("KN_TRJ_LIB_DEV", "")
.libPaths(c(lib_dev[nzchar(lib_dev)], .libPaths()))                                       # before the guard is installed (rule 1)
have_alfak <- requireNamespace("alfakR", quietly = TRUE) && all(c("correct_efflux", "landscape_data_output") %in% names(formals(alfakR::alfak)))
if (!have_alfak) stop("the forecast engine (alfakR with correct_efflux and landscape_data_output) is needed", call. = FALSE)
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "trj_e2e"); dir.create(tmp_out, recursive = TRUE)
rvsim_v4 <- file.path(study, "build", "lib_rvsim_kn_V4")
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out, RVSIM_LIB = rvsim_v4, KN_E2_TEST_ENGINE_POP = "2000")
units_script <- if (nzchar(Sys.getenv("KN_TRJ_E2E_UNITS_SCRIPT"))) Sys.getenv("KN_TRJ_E2E_UNITS_SCRIPT") else "R/kn_trj_units.R"
need_preload <- !file.exists(file.path(study, "landscape", "code", "env", "src", "alfakR_4ad82b0.tar.gz"))
sim_cache <- if (nzchar(Sys.getenv("KN_TRJ_SIM_CACHE"))) Sys.getenv("KN_TRJ_SIM_CACHE") else file.path(study, "trj_local", "test_fc", "sim_cache")
preload_file <- file.path(tmp_out, "sim_preload.R")
writeLines(c(
  "sd <- file.path(Sys.getenv('KN_STUDY'), 'landscape', 'code', 'sim'); cache <- Sys.getenv('KN_TRJ_SIM_CACHE')",
  "stage <- function(name, f) { d <- file.path(cache, name); dir.create(d, recursive = TRUE, showWarnings = FALSE); file.copy(file.path(sd, 'landscape', 'landscape.h'), d, overwrite = TRUE); file.copy(f, d, overwrite = TRUE); file.path(d, basename(f)) }",
  "Rcpp::sourceCpp(stage('landscape', file.path(sd, 'landscape', 'landscape_eval.cpp')), cacheDir = file.path(cache, 'cache_landscape'), env = globalenv())",
  "Rcpp::sourceCpp(stage('abm_karst', file.path(sd, 'abm_karst', 'abm.cpp')), cacheDir = file.path(cache, 'cache_karst'), env = globalenv())",
  "rv_abm_alfak_cpp <- function(...) stop('the alfak ABM is not built on this machine (no source archive)', call. = FALSE)"), preload_file)
if (need_preload) { Sys.setenv(KN_TRJ_SIM_CACHE = sim_cache); source(preload_file) }
source(file.path(study, "R", "kn_task_common.R"))                  # kn_guard, simulators, landscape code (kn_set_seed), kn_guard again
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_forecast_measures.R"))
source(file.path(study, "R", "kn_run2_truth_lib.R"))
source(file.path(study, "R", "kn_trj_lib.R"))
source(file.path(study, "R", "kn_trj_fc_plugins.R"))               # registers the TRJ forecast plug-ins (used here only for the names of ids and rows)
source(file.path(study, "R", "kn_trj_score_lib.R"))
kn_split_guard_start()
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L; n_mut <- 0L
ok <- function(cond, msg, r = NULL) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L
  if (!p && !is.null(r)) cat(paste0("  | ", utils::tail(r$out, 25L), "\n"), sep = "") }
dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
finish <- function() { cat(sprintf("\n%d checks passed, %d failed (units step: %s)\n", n_ok, fails, units_script)); quit(status = if (fails) 1L else 0L) }

# ---- 1. one synthetic population, made by the writer's own functions ---------------------------------------------------------------------------------------
cat("== 1. the synthetic population and its three data sets ==\n")
cond <- utils::read.delim(file.path(study, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE)         # no split column
ls_m <- kn_build_landscape(cond[cond$condition_id == "MG-J3-P4-g", ], 160002L, cond)
K0 <- matrix(2L, 1, 22); founder <- paste(rep(2, 22), collapse = ".")
nb1 <- kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(K0, 1, 8))
T0 <- 30; depths <- c(65L, 220L, 640L)
tp_days <- T0 + 26 * (0:7); cutA <- tp_days[2]; cutB <- tp_days[4]
pop_days <- sort(unique(c(tp_days, cutA + c(11, 26, 70), cutB + c(11, 26, 70))))
mk_pop <- function(seed, S, n1, n2, rate = "lit2", gen = "abm_karst") {
  set.seed(seed)
  k1 <- sample(nb1, n1)
  k2 <- if (n2 > 0L) sample(setdiff(kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(kn_run2_stt_parse_karyotypes(k1), 1, 8)), c(founder, nb1)), n2) else character(0)
  ks <- c(founder, k1, k2)
  s <- stats::rnorm(length(ks), 0, 0.02); s[1L] <- 0
  p0 <- c(0.4, stats::rlnorm(length(ks) - 1L, 0, 0.6)); p0[-1L] <- p0[-1L] / sum(p0[-1L]) * 0.6
  snaps <- stats::setNames(lapply(pop_days, function(d) { p <- p0 * exp(s * d); p <- p / sum(p); x <- stats::setNames(round(1e5 * p), ks); x[x > 0] }), dkey(pop_days))
  pid <- kt_population_id(gen, kt_landscape_id("MG-J3-P4-g", S), rate)
  list(row = data.frame(population_id = pid, generator = gen, beta = KR2$beta_levels[[rate]], stringsAsFactors = FALSE), landscape = ls_m, snapshots = snaps,
       first_invalid_day = NA_real_, missing_days = numeric(0), digests = "synthetic")
}
writer_env <- function(pop) {
  env <- new.env(parent = globalenv())
  env$t <- list(population_id = pop$row$population_id); env$pop <- pop; env$D3 <- 640L; env$depths <- depths
  ex <- parse(file.path(study, "R", "kn_dataset_task.R"))
  for (nm in c("draw_full", "draw_depth")) for (e in ex) if (is.call(e) && identical(e[[1L]], as.name("<-")) && identical(e[[2L]], as.name(nm))) assign(nm, eval(e[[3L]], env), envir = env)
  stopifnot(is.function(env$draw_full), is.function(env$draw_depth))
  env
}
mk_ds <- function(pop, we, design, train, target, cutoff, depth = 220L) {
  all_days <- sort(unique(c(train, target)))
  full <- stats::setNames(lapply(all_days, we$draw_full), dkey(all_days))
  status <- data.frame(day = all_days, role = ifelse(all_days %in% train, "train", "target"), status = vapply(full, function(z) z$status, ""), stringsAsFactors = FALSE)
  cols <- lapply(train, function(d) we$draw_depth(full[[dkey(d)]], d, depth))
  labs <- unique(unlist(lapply(cols, names)))
  m <- vapply(cols, function(x) { o <- stats::setNames(numeric(length(labs)), labs); o[names(x)] <- x; o }, numeric(length(labs)))
  m <- matrix(m, nrow = length(labs), dimnames = list(labs, as.character(train - train[1L])))
  counts <- m[order(-rowSums(m), rownames(m)), , drop = FALSE]
  targets <- stats::setNames(lapply(target, function(d) stats::setNames(lapply(depths, function(b) we$draw_depth(full[[dkey(d)]], d, b)), paste0("d", seq_along(depths)))), dkey(target))
  fi <- pop$first_invalid_day
  scored_forecast <- stats::setNames(vapply(target, function(d) status$status[status$day == d] == "ok", TRUE), dkey(target))
  list(dataset_id = kt_dataset_id(pop$row$population_id, design), counts = counts, days = train, days_rel = train - train[1L], depth = depth, depths = depths, status = status, targets = targets,
       scored_fit = TRUE, scored_forecast = scored_forecast, first_invalid_day = fi, cutoff_day = cutoff, t0 = train[1L])
}
pop <- mk_pop(20261219L, 160001L, 4L, 0L); we <- writer_env(pop)
W <- list(pop = pop, A = mk_ds(pop, we, "T2-i2-d2", tp_days[1:2], cutA + c(11, 26, 70), cutA), B = mk_ds(pop, we, "S4-d2", tp_days[1:4], cutB + c(11, 26, 70), cutB),
          E = mk_ds(pop, we, "S8-d2", tp_days, numeric(0), tp_days[8L]))
pid <- pop$row$population_id; rate <- "lit2"
ds_rows <- do.call(rbind, lapply(c(W$A$dataset_id, W$B$dataset_id, W$E$dataset_id), function(id) { des <- sub("^.*__", "", id)
  data.frame(dataset_id = id, population_id = pid, base_seed = 160001L, condition_id = "MG-J3-P4-g", set = "M-G patchy", rate_id = rate, generator = pop$row$generator, design_id = des, split = "development",
             cutoff_day = c(`T2-i2-d2` = cutA, `S4-d2` = cutB, `S8-d2` = tp_days[8L])[[des]], n_tp = c(`T2-i2-d2` = 2L, `S4-d2` = 4L, `S8-d2` = 8L)[[des]], beta_own = pop$row$beta, stringsAsFactors = FALSE) }))
tt <- ktrj_task_tables(ds_rows, r_ids = character(0))
ok(!is.null(W$A$counts) && !is.null(W$B$counts) && !is.null(W$E$counts) && nrow(tt$truth) == 1L && nrow(tt$units) == 1L && sum(tt$forecast$method == "ref_true_landscape") >= 2L,
   "one population, three data sets made by the writer's functions; the TRJ task tables (step 2.1's maker) hold one truth row, one unit row and the forecast rows")

# ---- 2. the tree on disk: the writers' own layout ---------------------------------------------------------------------------------------------------------------
cat("== 2. the stored inputs and the child processes ==\n")
run2 <- file.path(tmp_out, "run2"); lab <- "e2e"; trj <- file.path(run2, "trj", lab); tdir <- file.path(tmp_out, "tables"); dir.create(tdir)
put <- function(obj, file, status = "ok", extra = character(0)) {                  # a stored record with a completed run record that names its sha256 (as the runner writes it)
  kn_run2_atomic_rds(obj, file)
  kn_run2_write_tsv(kn_run2_info(status = status, message = "", result_sha256 = kn_run2_sha256(file), extra_outputs = paste(extra, collapse = ";")), paste0(file, ".run.tsv")); invisible(file)
}
wr_rec <- function(f) writeLines(c("item\tvalue", "status\tsynthetic"), paste0(f, ".run.tsv"))
g <- pop$row$generator
pf <- file.path(tmp_out, "populations", g, paste0(pid, ".rds")); dir.create(dirname(pf), recursive = TRUE, showWarnings = FALSE); saveRDS(pop, pf); wr_rec(pf)
for (d in list(W$A, W$B, W$E)) { df <- file.path(tmp_out, "datasets", g, paste0(d$dataset_id, ".rds")); dir.create(dirname(df), recursive = TRUE, showWarnings = FALSE); saveRDS(d, df); wr_rec(df) }
e2_fc <- kn_run2_table_forecast_baseline(ds_rows); e2_truth <- kn_run2_table_truth(ds_rows[ds_rows$n_tp == 2L, ])             # package E's own task tables (true-landscape run, truth object of dsA)
kn_run2_write_tsv(tt$truth, file.path(tdir, "tasks_trj_truth.tsv")); kn_run2_write_tsv(tt$fit, file.path(tdir, "tasks_trj_fit.tsv")); kn_run2_write_tsv(tt$forecast, file.path(tdir, "tasks_trj_forecast.tsv"))
kn_run2_write_tsv(tt$units, file.path(tdir, "tasks_trj_units.tsv")); kn_run2_write_tsv(e2_fc, file.path(tdir, "tasks_e2_fc.tsv")); kn_run2_write_tsv(e2_truth, file.path(tdir, "tasks_e2_truth.tsv"))
wrapper <- file.path(tmp_out, "wrap_child.R")
writeLines(c("script <- commandArgs(TRUE)[1L]; rest <- commandArgs(TRUE)[-1L]", "source(Sys.getenv('KN_TRJ_PRELOAD'))",
             "commandArgs <- function(trailingOnly = FALSE) if (trailingOnly) rest else c('R', paste0('--file=', script), '--args', rest)",
             "source(script)"), wrapper)
child <- function(script, table_or_args, task = NULL, env = character(0), trj_out = trj, plugins = NULL, kind = NULL, method = NULL, test = TRUE) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), paste0("RVSIM_LIB=", rvsim_v4), paste0("KN_TRJ_PRELOAD=", preload_file), paste0("KN_TRJ_SIM_CACHE=", sim_cache),
         paste0("KN_RUN2_OUT=", run2), if (!is.null(trj_out)) paste0("KN_TRJ_OUT=", trj_out), paste0("KN_RUN2_DATASETS=", file.path(tmp_out, "datasets")), paste0("KN_RUN2_POPULATIONS=", file.path(tmp_out, "populations")),
         if (!is.null(kind)) c(paste0("KN_RUN2_PLUGINS=", plugins), paste0("KN_RUN2_KIND=", kind), paste0("KN_RUN2_METHOD=", method)), "KN_E2_TEST_ENGINE_POP=2000", if (test) c("KN_TRJ_TEST=1", "KN_TRJ_NBOOT=100"),
         if (nzchar(lib_dev)) paste0("R_LIBS=", lib_dev), env)
  a <- if (is.null(task)) table_or_args else c(file.path(tdir, table_or_args), task)
  s <- if (grepl("^/", script)) script else file.path(study, script)
  o <- suppressWarnings(system2("Rscript", c(if (need_preload && !grepl("kn_trj_(units|score)", script)) wrapper, s, a), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
tk <- function(tab, ds, method = NULL, variant = NULL) { x <- tab[tab$dataset_id == ds, , drop = FALSE]; if (!is.null(method)) x <- x[x$method == method, , drop = FALSE]; if (!is.null(variant)) x <- x[x$variant == variant, , drop = FALSE]; x }
srcs <- function(r) cat(sprintf("   | %s: exit %d; %s\n", r$what, r$status, utils::tail(r$out, 1L)))

# truth step (R/kn_trj_truth.R)
r_truth <- child("R/kn_trj_truth.R", "tasks_trj_truth.tsv", tt$truth$task[1L]); r_truth$what <- "TRJ truth step"; srcs(r_truth)
ts_file <- file.path(trj, "truths", "trj", rate, paste0(ktrj_truth_row_id(W$B$dataset_id), ".rds"))
ok(r_truth$status == 0L && file.exists(ts_file) && !file.exists(paste0(ktrj_truth_file(trj, rate, W$B$dataset_id, "B"), ".run.tsv")), "the truth step runs (exit 0); it gives the truth objects of cases B and C no run record of their own", r_truth)
# package E: the truth object of dsA and the true-landscape runs of dsA and dsB (R/kn_run2_truth.R, R/kn_run2_task.R)
r_e_truth <- child("R/kn_run2_truth.R", "tasks_e2_truth.tsv", e2_truth$task[e2_truth$dataset_id == W$A$dataset_id][1L], kind = "truth", method = "none", plugins = "R/kn_e2_plugins.R"); r_e_truth$what <- "package E truth object"; srcs(r_e_truth)
ok(r_e_truth$status == 0L, "package E's truth object of dsA is written (kn_run2_truth.R, exit 0)", r_e_truth)
r_e_ref <- list()
for (ds in c(W$A$dataset_id, W$B$dataset_id)) {
  rw <- tk(e2_fc, ds, "ref_true_landscape"); stopifnot(nrow(rw) >= 1L)
  r <- child("R/kn_run2_task.R", "tasks_e2_fc.tsv", rw$task[1L], kind = "forecast", method = "ref_true_landscape", plugins = "R/kn_e2_plugins.R"); r$what <- paste("package E true-landscape run", ds); srcs(r); r_e_ref[[ds]] <- r
}
fct <- function(ds) file.path(run2, "forecasts", "ref_true_landscape", rate, paste0(ds, "__fc_targets.rds"))
ref_rec <- function(ds) kn_run2_out_file(run2, list(kind = "forecast", method = "ref_true_landscape", rate_id = rate, row_id = ktrj_fc_id(ds, "ref_true_landscape", "both", "none")))
ok(all(vapply(r_e_ref, function(r) r$status == 0L, NA)) && all(file.exists(fct(W$A$dataset_id), fct(W$B$dataset_id))) && !any(file.exists(paste0(fct(W$A$dataset_id), ".run.tsv"), paste0(fct(W$B$dataset_id), ".run.tsv"))) &&
   all(vapply(c(W$A$dataset_id, W$B$dataset_id), function(ds) grepl(paste0(basename(fct(ds)), "=[0-9a-f]{64}"), kn_run2_record_value(kn_run2_read_record(paste0(ref_rec(ds), ".run.tsv")), "extra_outputs")), NA)),
   "package E's true-landscape runs write <ds>__fc_targets.rds as an extra output named in their run record, with no run record of its own", r_e_ref[[1L]])
# stored synthetic fits (the true fitness on the support), as the runner would read them; package E's default fits of dsA and dsB and the TRJ-B-default refit
tA <- readRDS(kn_run2_out_file(run2, list(kind = "truth", method = "truth", rate_id = rate, row_id = paste0(W$A$dataset_id, "__truth"))))$truth
tB <- readRDS(ktrj_truth_file(trj, rate, W$B$dataset_id, "B"))$truth
mk_fit <- function(ds, truth, method = "karst") {
  x <- ds$counts[, ncol(ds$counts)]; U <- kn_e2_support(x[x > 0], ds$counts, ds$dataset_id)$U
  K <- kn_run2_stt_parse_karyotypes(U); storage.mode(K) <- "integer"
  f <- as.numeric(rv_landscape_parts(pop$landscape, K, rv_grf_style(pop$row$generator))$fitness)
  nd <- truth$nodes
  list(status = "ok", message = "", map_status = "ok", map = data.frame(k = U, mean = f, stringsAsFactors = FALSE), minobs = 10L, method = method, variant = "default", prediction_on = "nodes", n_tp = ncol(ds$counts),
       prediction = data.frame(karyotype = nd$karyotype, fitness = nd$fitness + 0.01 * sin(seq_len(nrow(nd))), sd = NA_real_, stringsAsFactors = FALSE))
}
fit_file <- function(root, case, variant) kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = rate, row_id = ktrj_fit_id(if (case == "A") W$A$dataset_id else W$B$dataset_id, "karst", "default", variant)))
fitA <- mk_fit(W$A, tA); fitB <- mk_fit(W$B, tB)
put(c(fitA, list(fit_id = basename(fit_file(run2, "A", "default")))), fit_file(run2, "A", "default"))
put(c(fitB, list(fit_id = "e_B")), fit_file(run2, "B", "default"))                                   # package E's stored default fit of dsB
put(c(fitB, list(fit_id = "trj_B")), fit_file(trj, "B", "TRJ-B-default"))                            # the TRJ-B-default refit: the same map (identity (e))
# the TRJ runner: the true-landscape runs of cases A and B/C, and KARST forecasts of cases A and B on those fits
fc_run <- function(method, variant) { r <- tk(tt$forecast, if (grepl("^TRJ-A", variant)) W$A$dataset_id else W$B$dataset_id, method, variant); r <- r[r$arm %in% c("default", "both"), , drop = FALSE]; stopifnot(nrow(r) == 1L)
  x <- child("R/kn_trj_task.R", "tasks_trj_forecast.tsv", r$task, kind = "forecast", method = method, plugins = "R/kn_trj_fc_plugins.R"); x$what <- paste(method, variant); srcs(x); x }
r_trj <- list(fc_run("ref_true_landscape", "TRJ-A"), fc_run("ref_true_landscape", "TRJ-BC"), fc_run("karst", "TRJ-A"), fc_run("karst", "TRJ-B"))
tgA_f <- file.path(trj, "forecasts", "ref_true_landscape", rate, paste0(W$A$dataset_id, "__trj_targets.rds")); tgB_f <- file.path(trj, "forecasts", "ref_true_landscape", rate, paste0(W$B$dataset_id, "__trj_targets.rds"))
ok(all(vapply(r_trj, function(r) r$status == 0L, NA)) && file.exists(tgA_f) && file.exists(tgB_f), "the TRJ runner: the two true-landscape runs write <dsA>__trj_targets.rds and <dsB>__trj_targets.rds; KARST forecasts of cases A and B run on the stored fits", r_trj[[which(vapply(r_trj, function(r) r$status != 0L, NA))[1L]]])
if (fails) { cat("the earlier steps failed: the unit step is not run\n"); finish() }

# ---- 3. the unit step and the table step ------------------------------------------------------------------------------------------------------------------------
cat("== 3. the unit step and the table step on what the writers wrote ==\n")
# the forecasts of this test were made with the engine's test population size (engine$test_override TRUE): outside a test (no KN_TRJ_TEST) the unit step refuses them (audit 2.6, finding 16)
r_nt <- child(units_script, "tasks_trj_units.tsv", tt$units$task[1L], test = FALSE); r_nt$what <- "unit step without KN_TRJ_TEST"; srcs(r_nt)
uf <- ktrj_units_file(trj, rate, pid)
ok(r_nt$status == 1L && any(grepl("test_override", r_nt$out)) && !file.exists(uf), "without KN_TRJ_TEST a forecast record with engine$test_override TRUE is a defect of the unit step (exit 1, no unit record)", r_nt)
if (file.exists(uf)) invisible(file.remove(uf, paste0(uf, ".run.tsv")))            # (the old step has no such rule: its record is removed so that the next run is a fresh one)
r_u <- child(units_script, "tasks_trj_units.tsv", tt$units$task[1L]); r_u$what <- paste("unit step", units_script); srcs(r_u)
ok(r_u$status == 0L && file.exists(uf), sprintf("the unit step (%s) runs on the writers' output (exit 0)", units_script), r_u)
rec <- if (file.exists(uf)) readRDS(uf) else NULL
if (is.null(rec)) finish()
Id <- rec$identity; Fm <- rec$fits; U <- rec$units
ok(all(Id$ok[Id$part %in% c("d_vs_E_A", "d_vs_E_B")] %in% TRUE) && sum(Id$part %in% c("d_vs_E_A", "d_vs_E_B")) == 2L,
   "R2 d is compared, not skipped: the TRJ target entry at h = 26 equals package E's record <ds>__fc_targets.rds, read through package E's run record (audit 2.6, finding 2)")
ok(all(Fm$truth_valid[Fm$case %in% c("B", "C")]) && any(Fm$case == "B") && all(Fm$evaluable_fit[Fm$case %in% c("A", "B") & Fm$member == "K" & Fm$support == "record" & Fm$arm == "default"]) && !any(Fm$refit_differs) && any(Fm$case == "B" & Fm$member == "K" & Fm$support == "record" & Fm$arm == "default"),
   "the truth objects of cases B and C were read through the truth step's record (truth_valid), and the stored fits of KARST (cases A and B) are evaluable: refit identical to package E's (audit 2.6, finding 1)")
ok(any(Id$item == "R5") && any(Id$item == "FP") && !any(Id$ok %in% FALSE) && all(Id$split == "development"),
   "identity rows: the truth step's R2 and R5 parts, R2 d and the forecast pairs all hold; the rows carry `split`")
ok(any(U$member == "K" & U$case == "A" & U$status == "ok" & U$scored) && any(U$member == "K" & U$case == "B" & U$status == "ok" & U$scored) && any(U$member == "T" & U$case == "C" & U$status == "ok" & U$scored) &&
     all(U$status[U$member %in% c("A-dev", "N")] == "missing"),
   "unit rows: KARST's forecasts of cases A and B and the true-landscape reference of case C are scored; a member without a forecast record is the outcome `missing`")
repro_f <- file.path(tmp_out, "repro_ok.tsv")
utils::write.table(data.frame(split = "development", population_id = pid, rate_id = rate, item = c("R1a", "R1b", "R3", "R4", "R5"), part = "p", method = "karst", ok = TRUE, differ = "", detail = "", stringsAsFactors = FALSE), repro_f, sep = "\t", quote = FALSE, row.names = FALSE)
r_s <- child("R/kn_trj_score.R", c("--tables", "--label", lab, "--score-label", "s1", "--units", file.path(tdir, "tasks_trj_units.tsv"), "--repro-file", repro_f)); r_s$what <- "table step"; srcs(r_s)
sd1 <- file.path(trj, "score", "s1")
ok(r_s$status == 0L && file.exists(file.path(sd1, "trj_cells.tsv")) && file.exists(file.path(sd1, "trj_units.tsv.gz")) && file.exists(file.path(sd1, "manifest.tsv")) && file.exists(file.path(sd1, "mirror.sha256")), "the table step runs on the unit record (exit 0) and writes its tables", r_s)
if (file.exists(file.path(sd1, "trj_units.tsv.gz"))) {
  ut <- utils::read.delim(file.path(sd1, "trj_units.tsv.gz"), stringsAsFactors = FALSE); mf <- utils::read.delim(file.path(sd1, "manifest.tsv"), stringsAsFactors = FALSE); it <- utils::read.delim(file.path(sd1, "trj_identity.tsv.gz"), stringsAsFactors = FALSE)
  ok(nrow(ut) == 184L && any(ut$member == "K" & ut$status == "ok") && "split" %in% names(it) && identical(mf$sha256[mf$kind == "unit_records"], kn_run2_sha_text(paste0(pid, "=", kn_run2_sha256(uf)))),
     "the unit table has 184 rows (two arms); the identity table has `split`; the manifest holds the sha256 of the unit record (audit 2.6, findings 7 and 9)")
  allm <- unlist(lapply(file.path(sd1, c(paste0(KTRJS$mirror_names, ".tsv"), "checks.txt")), readLines))
  ok(!any(grepl(pid, allm, fixed = TRUE)) && !any(grepl("development", allm, fixed = TRUE)), "no population id and no split value appears in any mirrored file")
}
finish()
