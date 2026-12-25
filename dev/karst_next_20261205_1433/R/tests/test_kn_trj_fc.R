# Tests of the forecast and target side and of the HPC scripts of line TRJ (step 2.3): R/kn_trj_target.R, R/kn_trj_fc_plugins.R, hpc/trj_*.sh.
#   Rscript R/tests/test_kn_trj_fc.R        [KN_TRJ_LIB_DEV=<library with alfakR f93b2d2>] [KN_TRJ_SIM_CACHE=<cache folder>]
# Needs alfakR with correct_efflux (the forecast engine). No karst library: the fits the forecasts read are synthetic maps (the true fitness on U).
# SYNTHETIC data only: populations are made-up mixtures of a founder and its neighbours on the landscape of a calibration base seed (160002); the data sets are
# made by the WRITER's own functions (draw_full and draw_depth parsed out of R/kn_dataset_task.R, as R/tests/test_kn_trj_fit.R does). No population, data set,
# truth object, fit, forecast or target record of the study is read. Child processes are the scripts themselves; one child at a time. The engine runs with a
# small population (KN_E2_TEST_ENGINE_POP = 2000). The compiled simulators are cached under trj_local/test_fc/sim_cache (default); everything else the test
# writes lies in the session's temporary folder and is not kept.
lib_dev <- Sys.getenv("KN_TRJ_LIB_DEV", "")
.libPaths(c(lib_dev[nzchar(lib_dev)], .libPaths()))                                       # before the guard is installed (rule 1)
have_alfak <- requireNamespace("alfakR", quietly = TRUE) && all(c("correct_efflux", "landscape_data_output") %in% names(formals(alfakR::alfak)))
if (!have_alfak) stop("the forecast engine (alfakR with correct_efflux and landscape_data_output) is needed", call. = FALSE)
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "trj_fc"); dir.create(tmp_out, recursive = TRUE)
rvsim_v4 <- file.path(study, "build", "lib_rvsim_kn_V4")
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out, RVSIM_LIB = rvsim_v4, KN_E2_TEST_ENGINE_POP = "2000")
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
source(file.path(study, "R", "kn_trj_fc_plugins.R"))               # sources R/kn_trj_plugins.R (step 2.2) and R/kn_trj_target.R; registers ref_true_landscape
kn_split_guard_start()                                             # last setup step: the guard is on for every read below
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L; n_mut <- 0L; notes <- character(0)
ok <- function(cond, msg, r = NULL) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L
  if (!p && !is.null(r)) cat(paste0("  | ", utils::tail(r$out, 25L), "\n"), sep = "") }
mut <- function(cond, msg, r = NULL) { n_mut <<- n_mut + 1L; ok(cond, paste0("MUTATION caught: ", msg), r) }        # passes when the mutant is caught
note <- function(msg) { cat("NOTE ", msg, "\n", sep = ""); notes <<- c(notes, msg) }
err_of <- function(expr) tryCatch({ expr; NULL }, error = function(e) e)
is_defect <- function(expr, pattern = NULL) { e <- err_of(expr); !is.null(e) && inherits(e, "kn_run2_fail") && isTRUE(kn_run2_fatal_error(e)) && (is.null(pattern) || grepl(pattern, conditionMessage(e))) }
dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
# the assignments `name <- ...` anywhere in a parsed file, and the calls of a function anywhere in a function body
find_assign <- function(file, name) {
  out <- list()
  walk <- function(e) { if (!is.call(e)) return(invisible()); if (identical(e[[1L]], as.name("<-")) && is.name(e[[2L]]) && as.character(e[[2L]]) == name) out[[length(out) + 1L]] <<- e
    for (k in seq_along(e)[-1L]) if (!identical(e[[k]], quote(expr = ))) walk(e[[k]]) }
  for (e in parse(file, keep.source = FALSE)) walk(e)
  out
}
find_call <- function(f, fname) {
  out <- list()
  walk <- function(e) { if (!is.call(e)) return(invisible()); if (identical(e[[1L]], as.name(fname))) out[[length(out) + 1L]] <<- e
    for (k in seq_along(e)) if (!identical(e[[k]], quote(expr = ))) walk(e[[k]]) }
  walk(body(f)); out
}

# ---- 1. registry ----------------------------------------------------------------------------------------------------------------------------
cat("== 1. registry: step 2.2's plug-ins and ref_true_landscape ==\n")
reg <- kn_run2_registered()
ok(setequal(reg, c(paste0("fit|", KR2$fit_methods), paste0("forecast|", c(KR2$fit_methods, "ref_neutral", "ref_true_landscape")))), "registered: three fit plug-ins; the three method forecast plug-ins, ref_neutral and ref_true_landscape")
pT <- kn_run2_plugin("forecast", "ref_true_landscape")
ok(identical(pT$variants, c("TRJ-A", "TRJ-BC", "TRJ-A-repro")) && isTRUE(pT$needs_truth) && all(c("R/kn_trj_target.R", "R/kn_trj_plugins.R", "R/kn_e2_forecast.R") %in% pT$code_files) &&
   all(file.exists(kn_run2_abs(pT$code_files, study))), "ref_true_landscape: variants TRJ-A, TRJ-BC, TRJ-A-repro; needs the truth; its code files (the target code, step 2.2's file, package E's forecast code) exist")
same_run <- function(m) { p <- kn_run2_plugin("forecast", m); e <- if (m %in% KR2$fit_methods) kn_e2_forecast_fit_plugin(m) else kn_e2_forecast_ref_plugin(m)
  identical(deparse(p$run), deparse(e$run)) && all(KTRJF$code_files %in% p$code_files) && all(file.exists(kn_run2_abs(p$code_files, study))) }
ok(all(vapply(c(KR2$fit_methods, "ref_neutral"), same_run, NA)), "step 2.2's forecast plug-ins keep package E's run() (same text); their code files now cover R/kn_trj_plugins.R and R/kn_trj_target.R")
ok(identical(deparse(environment(pT$run)$run0), deparse(kn_e2_forecast_ref_plugin("ref_true_landscape")$run)), "the true-landscape plug-in wraps package E's own run() (run0) and adds only the target record")

# ---- 2. what step 2.2 gives the engine: horizons and seeds (N 4.4, N 10) --------------------------------------------------------------------
cat("== 2. step 2.2's runner and plug-ins: the case's horizons and package E's seeds ==\n")
th <- find_assign(file.path(study, "R", "kn_trj_task.R"), "trj_horizons"); env_h <- new.env(); if (length(th) == 1L) eval(th[[1L]], env_h)
ok(length(th) == 1L && identical(env_h$trj_horizons("TRJ-A"), 26 * (1:6)) && identical(env_h$trj_horizons("TRJ-A-repro"), c(11, 26, 70)) &&
   all(vapply(c("TRJ-B", "TRJ-B-pairwise", "TRJ-B-state_space", "TRJ-C", "TRJ-BC"), function(v) identical(env_h$trj_horizons(v), 26 * (1:4)), NA)),
   "the runner checks a row's horizons against its variant's: A 26..156, B, C, BC, pairwise, state_space 26..104, item R 11, 26, 70 (N 2.2, 4.5 item 8)")
sk <- find_assign(file.path(study, "R", "kn_trj_task.R"), "seed_keys")
ok(length(sk) == 1L && identical(sk[[1L]][[3L]], quote(if (row$kind == "fit") row$seed_key else kn_run2_fc_seed_keys(row$dataset_id))) &&
   identical(kn_run2_fc_seed_keys("dsX"), sprintf("E1|forecast_abm|dsX|%d", 1:5)), "the runner seeds a forecast row with E1|forecast_abm|<base data set id>|i, i = 1..5 (N 10)")
eng_ok <- function(f) { cl <- find_call(f, "kn_e2_engine"); length(cl) == 1L && identical(cl[[1L]][[5L]], quote(input$horizons)) && identical(cl[[1L]][[6L]], quote(input$replicate_seeds)) &&
  identical(cl[[1L]][[7L]], quote(input$replicate_seed_keys)) && identical(cl[[1L]][[4L]], quote(input$beta_forecast)) }
ok(eng_ok(kn_run2_plugin("forecast", "karst")$run) && eng_ok(kn_run2_plugin("forecast", "alfak-main")$run) && eng_ok(kn_run2_plugin("forecast", "ref_neutral")$run) && eng_ok(environment(pT$run)$run0),
   "every forecast plug-in calls kn_e2_engine with input$horizons, input$beta_forecast and the runner's replicate seeds and keys")

# ---- 3. synthetic worlds --------------------------------------------------------------------------------------------------------------------
cat("== 3. synthetic populations and data sets made by the writer's own functions ==\n")
cond <- utils::read.delim(file.path(study, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE)         # no split column
ls_m <- kn_build_landscape(cond[cond$condition_id == "MG-J3-P4-g", ], 160002L, cond)
K0 <- matrix(2L, 1, 22); founder <- paste(rep(2, 22), collapse = ".")
nb1 <- kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(K0, 1, 8))
T0 <- 30; depths <- c(65L, 220L, 640L)
tp_days <- T0 + 26 * (0:7); cutA <- tp_days[2]; cutB <- tp_days[4]
pop_days <- sort(unique(c(tp_days, cutA + c(11, 26, 70), cutB + c(11, 26, 70))))
mk_pop <- function(seed, S, n1, n2, rate = "lit2", gen = "abm_karst", fi = NA_real_, extinct = numeric(0)) {
  set.seed(seed)
  k1 <- sample(nb1, n1)
  k2 <- if (n2 > 0L) sample(setdiff(kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(kn_run2_stt_parse_karyotypes(k1), 1, 8)), c(founder, nb1)), n2) else character(0)
  ks <- c(founder, k1, k2)
  s <- stats::rnorm(length(ks), 0, 0.02); s[1L] <- 0
  p0 <- c(0.4, stats::rlnorm(length(ks) - 1L, 0, 0.6)); p0[-1L] <- p0[-1L] / sum(p0[-1L]) * 0.6
  snaps <- stats::setNames(lapply(pop_days, function(d) { if (d %in% extinct) return(stats::setNames(numeric(0), character(0)))
    p <- p0 * exp(s * d); p <- p / sum(p); x <- stats::setNames(round(1e5 * p), ks); x[x > 0] }), dkey(pop_days))
  pid <- kt_population_id(gen, kt_landscape_id("MG-J3-P4-g", S), rate)
  list(row = data.frame(population_id = pid, generator = gen, beta = KR2$beta_levels[[rate]], stringsAsFactors = FALSE), landscape = ls_m, snapshots = snaps,
       first_invalid_day = fi, missing_days = numeric(0), digests = "synthetic")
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
  usable <- !any(vapply(cols, is.null, TRUE)); counts <- NULL
  if (usable) {
    labs <- unique(unlist(lapply(cols, names)))
    m <- vapply(cols, function(x) { o <- stats::setNames(numeric(length(labs)), labs); o[names(x)] <- x; o }, numeric(length(labs)))
    m <- matrix(m, nrow = length(labs), dimnames = list(labs, as.character(train - train[1L])))
    counts <- m[order(-rowSums(m), rownames(m)), , drop = FALSE]
  }
  targets <- stats::setNames(lapply(target, function(d) stats::setNames(lapply(depths, function(b) we$draw_depth(full[[dkey(d)]], d, b)), paste0("d", seq_along(depths)))), dkey(target))
  fi <- pop$first_invalid_day
  scored_fit <- usable && (is.na(fi) || all(train < fi))
  scored_forecast <- stats::setNames(vapply(target, function(d) status$status[status$day == d] == "ok" && scored_fit && (is.na(fi) || d < fi), TRUE), dkey(target))
  list(dataset_id = kt_dataset_id(pop$row$population_id, design), counts = counts, days = train, days_rel = train - train[1L], depth = depth, depths = depths, status = status, targets = targets,
       scored_fit = scored_fit, scored_forecast = scored_forecast, first_invalid_day = fi, cutoff_day = cutoff, t0 = train[1L])
}
mk_world <- function(pop) {
  we <- writer_env(pop)
  list(pop = pop, we = we, A = mk_ds(pop, we, "T2-i2-d2", tp_days[1:2], cutA + c(11, 26, 70), cutA), B = mk_ds(pop, we, "S4-d2", tp_days[1:4], cutB + c(11, 26, 70), cutB),
       E = mk_ds(pop, we, "S8-d2", tp_days, numeric(0), tp_days[8L]))
}
W1 <- mk_world(mk_pop(20261218L, 160002L, 14L, 12L))                                           # many karyotypes
W2 <- mk_world(mk_pop(20261219L, 160001L, 4L, 0L))                                             # small: the child processes use it
W3 <- mk_world(mk_pop(20261220L, 160001L, 6L, 4L, rate = "lit3", fi = tp_days[7L], extinct = tp_days[8L]))   # truth-invalid from tp7, no cells at tp8
pid1 <- W1$pop$row$population_id; pid2 <- W2$pop$row$population_id; pid3 <- W3$pop$row$population_id
pops_rows <- function(W, set = "M-G patchy", rate = "lit2", S = 160002L) {
  p <- W$pop$row
  do.call(rbind, lapply(c(W$A$dataset_id, W$B$dataset_id, W$E$dataset_id), function(id) { des <- sub("^.*__", "", id)
    data.frame(dataset_id = id, population_id = p$population_id, base_seed = S, condition_id = "MG-J3-P4-g", set = set, rate_id = rate, generator = p$generator, design_id = des, split = "development",
               cutoff_day = c(`T2-i2-d2` = cutA, `S4-d2` = cutB, `S8-d2` = tp_days[8L])[[des]], n_tp = c(`T2-i2-d2` = 2L, `S4-d2` = 4L, `S8-d2` = 8L)[[des]], beta_own = p$beta, stringsAsFactors = FALSE) }))
}
ds_rows <- rbind(pops_rows(W1, S = 160002L), pops_rows(W2, S = 160001L), pops_rows(W3, rate = "lit3", S = 160001L))
tt <- ktrj_task_tables(ds_rows, r_ids = c(pid1, pid2, pid3))
r5_of <- function(W) ktrj_r5(W$pop$snapshots, W$pop$row$population_id, T0, list(counts = W$E$counts, days = W$E$days), list(counts = W$A$counts, days = W$A$days),
                             list(counts = W$B$counts, days = W$B$days), list(A = list(draw640 = W$A$targets[[dkey(tp_days[3])]]$d3, draw220 = W$A$targets[[dkey(tp_days[3])]]$d2),
                                                                              B = list(draw640 = W$B$targets[[dkey(tp_days[5])]]$d3, draw220 = W$B$targets[[dkey(tp_days[5])]]$d2)))$checks
ok(ktrj_checks_pass(r5_of(W1)) && ktrj_checks_pass(r5_of(W2)) && ktrj_checks_pass(r5_of(W3)) && is.null(W3$E$counts) && !is.null(W3$B$counts) && length(W3$pop$snapshots[[dkey(tp_days[8])]]) == 0L &&
   nrow(tt$forecast) > 0L && all(c("TRJ-A", "TRJ-BC", "TRJ-A-repro") %in% tt$forecast$variant[tt$forecast$method == "ref_true_landscape"]),
   "three worlds (R5 holds on each; world 3 has no cells at tp8, so its ds8 has no counts, and is truth-invalid from tp7); the forecast rows come from step 2.1's maker")

fc_row <- function(W, method, variant) {
  ds <- if (grepl("^TRJ-A", variant)) W$A$dataset_id else W$B$dataset_id
  r <- tt$forecast[tt$forecast$dataset_id == ds & tt$forecast$method == method & tt$forecast$variant == variant & tt$forecast$arm %in% c("default", "both"), , drop = FALSE]
  stopifnot(nrow(r) == 1L); r
}
base_of <- function(W, row) if (identical(row$dataset_id, W$A$dataset_id)) W$A else W$B
mk_input <- function(W, row, fits = list(), horizons = NULL) {
  ds <- base_of(W, row)
  train <- list(dataset_id = ds$dataset_id, counts = ds$counts, days = ds$days, days_rel = ds$days_rel, depth = ds$depth, cutoff_day = ds$cutoff_day, t0 = ds$t0)
  x <- ds$counts[, ncol(ds$counts)]; keys <- kn_run2_fc_seed_keys(row$dataset_id)
  list(row = row, train = train, beta_fit = row$beta_fit, beta_forecast = row$beta_forecast, parent = x[x > 0],
       horizons = if (is.null(horizons)) as.numeric(strsplit(row$horizons, ";", fixed = TRUE)[[1L]]) else horizons,
       replicate_seeds = kn_run2_seed(keys), replicate_seed_keys = keys, fits = fits)
}
mk_ctx <- function(W, row, A = W$A, B = W$B, E = W$E, pop = W$pop) {
  by_id <- stats::setNames(list(A, B, E), c(W$A$dataset_id, W$B$dataset_id, W$E$dataset_id))
  list(tmp = tempfile("trj_fc_"), log = function(msg) invisible(NULL),
       dataset_full = function() if (identical(row$dataset_id, W$A$dataset_id)) A else B, read_population = function() pop,
       trj_dataset = function(id) { if (!(id %in% c(row$ds_t2, row$ds_s4, row$ds_s8))) stop("not a data set of this population"); by_id[[id]] })
}
pE_T <- kn_e2_forecast_ref_plugin("ref_true_landscape")
# a synthetic fit record: the true fitness on package E's support U of the data set (what a perfect fit would map)
mk_fit <- function(W, ds, method = "karst") {
  x <- ds$counts[, ncol(ds$counts)]; U <- kn_e2_support(x[x > 0], ds$counts, ds$dataset_id)$U
  K <- kn_run2_stt_parse_karyotypes(U); storage.mode(K) <- "integer"
  f <- as.numeric(rv_landscape_parts(W$pop$landscape, K, rv_grf_style(W$pop$row$generator))$fitness)
  list(status = "ok", message = "", map = data.frame(k = U, mean = f, stringsAsFactors = FALSE), minobs = 10L, method = method, variant = "default")
}

# ---- 4. the true-landscape reference and the trajectory target record (N 4.4, 5) -----------------------------------------------------------
cat("== 4. ref_true_landscape and the trajectory target record ==\n")
hz_A <- as.character(26 * (1:6)); hz_B <- as.character(26 * (1:4))
rowA1 <- fc_row(W1, "ref_true_landscape", "TRJ-A"); inA1 <- mk_input(W1, rowA1); cxA1 <- mk_ctx(W1, rowA1)
rA1 <- pT$run(inA1, cxA1); eA1 <- pE_T$run(inA1, cxA1); tg <- rA1$extra_outputs$trj_targets; e2A1 <- eA1$extra_outputs$fc_targets
ok(identical(names(rA1$extra_outputs), "trj_targets") && identical(rA1[setdiff(names(rA1), "extra_outputs")], eA1[setdiff(names(eA1), "extra_outputs")]),
   "the plug-in's forecast is package E's run bit for bit; its only extra output is trj_targets (package E's fc_targets is not written)")
ok(identical(names(rA1$status), hz_A) && all(rA1$status == "ok") && length(rA1$replicates) == 5L && all(vapply(rA1$replicates, function(r) identical(names(r), hz_A) && !any(vapply(r, is.null, NA)), NA)) &&
   identical(names(rA1$q), hz_A), "case A: horizons 26..156, every replicate reports every trajectory day (O16), q at each")
ok(identical(rA1$engine$replicate_seed_keys, kn_run2_fc_seed_keys(W1$A$dataset_id)) && identical(rA1$engine$abm_seeds, as.integer(kn_run2_seed(kn_run2_fc_seed_keys(W1$A$dataset_id)) %% 2147483646L + 1L)) &&
   identical(rA1$engine$settings[setdiff(names(KE2$abm), c("abm_pop_size", "abm_max_pop"))], KE2$abm[setdiff(names(KE2$abm), c("abm_pop_size", "abm_max_pop"))]) && identical(rA1$engine$settings$abm_record_interval, KE2$abm$abm_record_interval),
   "case A: seeds of dsA (N 10); engine settings are package E's but for the test population size (record interval unchanged)")
tr <- tg$trajectory
ok(identical(tr$h, 26 * (1:6)) && identical(as.integer(tr$tp), 3:8) && identical(tr$day, tp_days[3:8]) && all(tr$scored) && all(tr$day_status == "ok") && all(tr$r5a) &&
   identical(names(tg$horizons), hz_A) && identical(tg$unscored_horizons, character(0)) && identical(tg$trj_case, "A") && identical(tg$trj_variant, "TRJ-A") && is.na(tg$first_invalid_day) && identical(tg$T0, T0),
   "trajectory of case A: tp3..tp8, all scored, R5 a repeated at every tp day; record fields trj_case, trj_variant, T0, first_invalid_day")
ok(identical(unname(tg$trj_datasets), c(W1$A$dataset_id, W1$B$dataset_id, W1$E$dataset_id)) && identical(tg$e2_entries_checked, "26") && identical(names(e2A1$horizons), "26"),
   "the record names dsA, dsB, ds8; package E's record of the same run holds only h = 26 (tp3, F6) and that entry was compared")
hdr <- c("dataset_id", "parent", "U", "ref_set", "f0", "shell_sizes", "minobs", "support_seed_key", "beta_own", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "U_scope", "record_note")
ok(identical(tg[hdr], e2A1[hdr]), "the header is package E's as its code made it (U, ref_set, f0, identity fields, shell sizes, minobs, support seed key, beta_own)")
ent_ok <- vapply(names(tg$horizons), function(h) { e <- tg$horizons[[h]]; tp <- e$tp; day <- tp_days[tp]
  fw <- W1$we$draw_full(day)
  sum(e$draw) == 640 && identical(e$draw, fw$counts) && identical(e$draw_source, "rebuilt") && sum(e$draw220) == 220 && identical(e$draw220_source, "stored") &&
    identical(e$draw220, ktrj_col_counts(W1$E$counts, tp)) && identical(e$target_day, day) && isTRUE(e$scored_forecast) &&
    identical(e$truth_cells, sum(W1$pop$snapshots[[dkey(day)]])) && all(names(e$truth_on_U) %in% tg$U) && isTRUE(e$draw_in_truth) && length(e$truth_centroid) == 22L &&
    sum(e$truth_out_hist$n_karyotypes) == e$truth_out_karyotypes && abs(sum(e$truth_out_hist$count^2 * e$truth_out_hist$n_karyotypes) - e$truth_out_sumsq) < 1e-9 &&
    e$S_size == length(union(tg$U, c(names(W1$pop$snapshots[[dkey(day)]]), names(e$draw)))) }, NA)
ok(all(ent_ok), "every entry: target (i) = the writer's own 640-cell draw of that day (rebuilt), target (ii) = column tp of ds8, target (iii) with truth_out_hist, sum of squares, centroid, S_size (N 5.3)")
ok(identical(unname(vapply(tg$horizons, function(e) e$draw_stored_identical, NA)), c(TRUE, NA, TRUE, NA, NA, NA)) &&
   all(vapply(KTRJG$e1_fields, function(f) identical(tg$horizons[["26"]][[f]], e2A1$horizons[["26"]][[f]]), NA)),
   "draw_stored_identical TRUE at tp3 (dsA's d3) and tp5 (dsB's d3), NA elsewhere; the h = 26 entry equals package E's in draw, truth_on_U, out cells and karyotypes, S_size, truth_cells")
# case BC
rowB1 <- fc_row(W1, "ref_true_landscape", "TRJ-BC"); inB1 <- mk_input(W1, rowB1); rB1 <- pT$run(inB1, mk_ctx(W1, rowB1)); tgB <- rB1$extra_outputs$trj_targets
ok(identical(names(rB1$status), hz_B) && identical(as.integer(tgB$trajectory$tp), 5:8) && all(tgB$trajectory$scored) && identical(tgB$trj_case, "BC") && identical(names(tgB$horizons), hz_B) &&
   identical(unname(vapply(tgB$horizons, function(e) e$draw_stored_identical, NA)), c(TRUE, NA, NA, NA)) && identical(tgB$e2_entries_checked, "26") &&
   identical(rB1$engine$replicate_seed_keys, kn_run2_fc_seed_keys(W1$B$dataset_id)) && !identical(rB1$engine$abm_seeds, rA1$engine$abm_seeds),
   "case BC: horizons 26..104 (tp5..tp8), stored copy at tp5, dsB's seeds (they differ from case A's)")
# world 3: truth-invalid from tp7, no cells at tp8
rowB3 <- fc_row(W3, "ref_true_landscape", "TRJ-BC"); tgB3 <- pT$run(mk_input(W3, rowB3), mk_ctx(W3, rowB3))$extra_outputs$trj_targets
ok(identical(tgB3$trajectory$scored, c(TRUE, TRUE, FALSE, FALSE)) && identical(tgB3$trajectory$day_status, c("ok", "ok", "ok", "extinct")) && grepl("first truth-invalid", tgB3$trajectory$reason[3L]) &&
   identical(tgB3$unscored_horizons, c("78", "104")) && identical(names(tgB3$horizons), c("26", "52")) && all(is.na(tgB3$trajectory$r5a)) &&
   all(vapply(tgB3$horizons, function(e) identical(e$draw220_source, "rebuilt") && sum(e$draw220) == 220, NA)) && identical(tgB3$first_invalid_day, tp_days[7L]),
   "scored-day status (finding 3): tp7 not before the first truth-invalid day, tp8 extinct (its own status); ds8 without counts: target (ii) rebuilt, R5 a not applicable")
rowA3 <- fc_row(W3, "ref_true_landscape", "TRJ-A"); tgA3 <- pT$run(mk_input(W3, rowA3), mk_ctx(W3, rowA3))$extra_outputs$trj_targets
ok(identical(tgA3$trajectory$scored, c(TRUE, TRUE, TRUE, TRUE, FALSE, FALSE)) && identical(tgA3$trajectory$day_status, c(rep("ok", 5L), "extinct")) && identical(tgA3$unscored_horizons, c("130", "156")),
   "world 3, case A: tp3..tp6 scored, tp7 truth-invalid, tp8 extinct")

# ---- 5. a run with package E's horizons equals package E's function (item R1) ----------------------------------------------------------------
cat("== 5. package E's horizons 11, 26, 70: the TRJ plug-ins give package E's function output ==\n")
rowR <- fc_row(W1, "ref_true_landscape", "TRJ-A-repro"); inR <- mk_input(W1, rowR); cxR <- mk_ctx(W1, rowR)
rR <- pT$run(inR, cxR); eR <- pE_T$run(inR, cxR); tgR <- rR$extra_outputs$trj_targets_repro
ok(identical(names(rR$extra_outputs), "trj_targets_repro") && identical(inR$horizons, c(11, 26, 70)) && identical(rR[setdiff(names(rR), "extra_outputs")], eR[setdiff(names(eR), "extra_outputs")]) && isTRUE(ktrj_item_r1c(tgR, eR$extra_outputs$fc_targets)$ok) &&
   identical(names(eR$extra_outputs$fc_targets$horizons), c("11", "26", "70")),
   "ref_true_landscape TRJ-A-repro: the forecast is package E's; the target record passes R1 c against package E's record (header, unscored horizons, every kept entry)")
ok(identical(as.integer(tgR$trajectory$tp), c(NA, 3L, NA)) && all(tgR$trajectory$draw_stored_identical) && identical(unname(vapply(tgR$horizons, function(e) e$draw220_source, "")), c("rebuilt", "stored", "rebuilt")),
   "item R days: 11 and 70 are not tp days (tp NA, the 220 cells rebuilt and checked against the stored d2); all three equal the stored draws")
fitA1 <- mk_fit(W1, W1$A)
for (m in c("karst", "alfak-dev")) {
  rowM <- fc_row(W1, m, "TRJ-A-repro"); inM <- mk_input(W1, rowM, fits = stats::setNames(list(fitA1), rowM$fit_ids))
  ok(identical(kn_run2_plugin("forecast", m)$run(inM, NULL), kn_e2_forecast_fit_plugin(m)$run(inM, NULL)), sprintf("%s TRJ-A-repro: identical to package E's function output (map, x0, replicates, q, status, engine)", m))
}
rowN <- fc_row(W1, "ref_neutral", "TRJ-A-repro"); inN <- mk_input(W1, rowN); cxN <- mk_ctx(W1, rowN)
rN <- kn_run2_plugin("forecast", "ref_neutral")$run(inN, cxN)
ok(identical(rN, kn_e2_forecast_ref_plugin("ref_neutral")$run(inN, cxN)) && identical(rN$engine$abm_seeds, rR$engine$abm_seeds), "ref_neutral TRJ-A-repro: identical to package E's function output; same seeds as the true-landscape run")

# ---- 6. the horizons of each case for the methods; O16 ----------------------------------------------------------------------------------------
cat("== 6. horizons of each case; the engine reports every trajectory day (O16) ==\n")
fitB1 <- mk_fit(W1, W1$B); fitC1 <- mk_fit(W1, list(counts = ktrj_view(list(counts = W1$B$counts, days = W1$B$days), c(1L, 4L))$counts, dataset_id = W1$B$dataset_id))
runs <- list()
for (v in c("TRJ-A", "TRJ-B", "TRJ-C", "TRJ-B-pairwise")) {
  rowV <- fc_row(W1, "karst", v); f <- switch(v, `TRJ-A` = fitA1, `TRJ-C` = fitC1, fitB1)
  runs[[v]] <- kn_run2_plugin("forecast", "karst")$run(mk_input(W1, rowV, fits = stats::setNames(list(f), rowV$fit_ids)), NULL)
  want <- if (v == "TRJ-A") hz_A else hz_B
  ok(identical(names(runs[[v]]$status), want) && all(runs[[v]]$status == "ok") && all(vapply(runs[[v]]$replicates, function(r) identical(names(r), want) && !any(vapply(r, is.null, NA)), NA)),
     sprintf("karst %s: status and every replicate at %s (row horizons; no day omitted)", v, paste(want, collapse = ",")))
}
ok(identical(runs[["TRJ-A"]]$engine$abm_seeds, rA1$engine$abm_seeds) && identical(runs[["TRJ-B"]]$engine$abm_seeds, rB1$engine$abm_seeds) && identical(runs[["TRJ-C"]]$engine$abm_seeds, rB1$engine$abm_seeds) &&
   identical(runs[["TRJ-B-pairwise"]]$engine$abm_seeds, rB1$engine$abm_seeds) && identical(rN$engine$abm_seeds, rA1$engine$abm_seeds),
   "seeds shared as N 10 says: every run of case A (methods, references, item R) uses dsA's; B, C, BC and the series fits use dsB's")
mp <- data.frame(k = rA1$map$k, mean = rA1$map$mean, stringsAsFactors = FALSE); fs <- KE2$abm
z_days <- function(hz) suppressMessages(alfakR::predict_evo(mp, 5e-5, c(0, hz), rA1$x0, prediction_type = "ABM", abm_pop_size = 2000, abm_max_pop = 20000, abm_delta_t = fs$abm_delta_t,
                                                             abm_culling_survival = fs$abm_culling_survival, abm_record_interval = fs$abm_record_interval, abm_seed = 7L))$time
ok(all((26 * (1:6)) %in% z_days(26 * (1:6))) && all((26 * (1:4)) %in% z_days(26 * (1:4))) && all(c(11, 26, 70) %in% z_days(c(11, 26, 70))),
   "O16: alfakR::predict_evo with the record interval 10 returns every requested day (multiples of 26 up to 156; 11, 26, 70)")
e_om <- err_of(kn_e2_engine(mp, inA1$parent, 5e-5, c(26, 52.05), inA1$replicate_seeds, inA1$replicate_seed_keys))
if (!is.null(e_om) && grepl("omitted a requested day|align exactly", conditionMessage(e_om))) mut(TRUE, sprintf("O16: a day off the engine's step grid (52.05) stops kn_e2_engine with an error (%s)", conditionMessage(e_om))) else
  note(sprintf("O16 mutant: the engine reported the off-grid day 52.05 too (%s); the omission check could not be provoked this way", if (is.null(e_om)) "no error" else conditionMessage(e_om)))
note("O16 in the runner: kn_e2_engine's stop('forecast omitted a requested day') is a plain error; R/kn_trj_task.R records it as 'engine error caught and recorded: ...' (a recorded outcome, exit 0), not as a defect. The unit step (2.4) must count that text as a defect (note O16).")

# ---- 7. mutations of the target record: each must stop as a defect -----------------------------------------------------------------------------
cat("== 7. mutation tests of the target record (each must be a defect: kn_run2_fail, fatal in the runner) ==\n")
TR <- function(e2 = e2A1, input = inA1, ctx = cxA1, ...) ktrj_target_record(e2, input, ctx, ...)
ok(!is.null(TR()) && identical(TR(), tg), "the record function alone on the unchanged inputs gives the plug-in's record")
mut(is_defect(TR(set_seed = function(key) set.seed(1L))), "another seed rule for the rebuilt draw")
mut(is_defect(TR(order_fn = function(n) rev(order(n)))), "another order of the karyotype names (a stand-in for another collation; O18)")
E_d <- W1$E; E_d$counts[1L, 5L] <- E_d$counts[1L, 5L] + 1; E_d$counts[2L, 5L] <- E_d$counts[2L, 5L] - 1
mut(is_defect(TR(ctx = mk_ctx(W1, rowA1, E = E_d)), "R5 a"), "one cell moved in ds8 at tp5 (R5 a repeated in the plug-in)")
B_d <- W1$B; B_d$targets[[dkey(tp_days[5])]]$d3[1L] <- B_d$targets[[dkey(tp_days[5])]]$d3[1L] + 1L
mut(is_defect(TR(ctx = mk_ctx(W1, rowA1, B = B_d)), "R5 b"), "dsB's stored 640-cell draw at tp5 changed (case A reads dsB's copy)")
A_d <- W1$A; A_d$targets[[dkey(tp_days[3])]]$d2[1L] <- A_d$targets[[dkey(tp_days[3])]]$d2[1L] + 1L
mut(is_defect(TR(ctx = mk_ctx(W1, rowA1, A = A_d))), "dsA's stored 220-cell draw at tp3 changed")
e2m <- e2A1; e2m$horizons[["26"]]$truth_on_U[1L] <- e2m$horizons[["26"]]$truth_on_U[1L] + 1
mut(is_defect(TR(e2 = e2m), "differs from package E's"), "package E's entry with another truth_on_U (the cross-check of N 5.3)")
e2t <- e2A1; e2t$horizons[["26"]]$draw <- if (is.integer(e2t$horizons[["26"]]$draw)) as.numeric(e2t$horizons[["26"]]$draw) else stats::setNames(as.integer(e2t$horizons[["26"]]$draw), names(e2t$horizons[["26"]]$draw))
mut(is_defect(TR(e2 = e2t), "differs from package E's"), "package E's draw of another storage type (identical(), not equality)")
A_f <- W1$A; A_f$scored_forecast[[dkey(cutA + 26)]] <- FALSE
mut(is_defect(TR(ctx = mk_ctx(W1, rowA1, A = A_f)), "scored_forecast"), "the data set's scored_forecast flag disagrees with the rule of N 5.3 (R2 e)")
pop_f <- W1$pop; pop_f$first_invalid_day <- tp_days[8L]
mut(is_defect(TR(ctx = mk_ctx(W1, rowA1, pop = pop_f)), "first_invalid_day"), "the population's first truth-invalid day differs from the data sets'")
pop_i <- W1$pop; pop_i$row$population_id <- "another_population"
mut(is_defect(TR(ctx = mk_ctx(W1, rowA1, pop = pop_i))), "a population object of another id")
A_c <- W1$A; A_c$cutoff_day <- A_c$cutoff_day + 1
mut(is_defect(TR(ctx = mk_ctx(W1, rowA1, A = A_c)), "cutoff"), "a cutoff day that is not tp2")
mut(is_defect(TR(input = { z <- inA1; z$horizons <- 26 * (1:4); z }), "horizons"), "case A's record with case B's horizons")
mut(is_defect(TR(input = { z <- inA1; z$row$variant <- "TRJ-B"; z })), "a row variant that writes no target record (TRJ-B)")
mut(is_defect(TR(input = { z <- inA1; z$parent <- z$parent[-1L]; z }), "parent"), "a parent other than package E's record's")
orig_entry <- ktrj_target_entry
ktrj_target_entry <- function(...) { e <- orig_entry(...); e$truth_out_sumsq <- e$truth_out_sumsq + 1; e }
mut(is_defect(TR(), "target record check"), "an entry whose truth_out_hist disagrees with truth_out_sumsq (ktrj_check_target, turned into a fatal defect)")
ktrj_target_entry <- function(...) { e <- orig_entry(...); e$draw_in_truth <- NULL; e }
mut(is_defect(TR()), "an entry without draw_in_truth")
ktrj_target_entry <- orig_entry
ok(identical(TR(), tg), "after the mutants the record is the plug-in's again")
# fix round after audit 2.6, finding 4 (N 5.3 "else a defect"): an error of the target code that the runner would not treat as fatal becomes kn_e2_defect in the
# plug-in (exit 1 in the runner, never an engine outcome); fatal errors keep their class; errors of package E's run (run0, O16) are not touched.
cat("== 7b. errors inside the target code (audit 2.6, finding 4) ==\n")
orig_regen <- ktrj_regen_draw
ktrj_target_entry <- function(...) stop("a plain error inside the target code")
e4_plain <- err_of(pT$run(inA1, cxA1))
ok(!is.null(e4_plain) && inherits(e4_plain, "kn_run2_fail") && isTRUE(kn_run2_fatal_error(e4_plain)) && identical(e4_plain$exit, 1L) &&
   grepl("trajectory target record: a plain error inside the target code", conditionMessage(e4_plain), fixed = TRUE),
   "finding 4: a plain R error inside ktrj_target_record ends as kn_e2_defect through the plug-in (kn_run2_fail, fatal in the runner, exit 1)")
r0_env <- new.env(parent = globalenv())
for (ex in parse(file.path(study, "R", "kn_trj_fc_plugins_r0.R"), keep.source = FALSE))
  if (is.call(ex) && identical(ex[[1L]], as.name("<-")) && identical(ex[[2L]], as.name("ktrj_true_landscape_plugin"))) eval(ex, r0_env)
e4_r0 <- err_of(r0_env$ktrj_true_landscape_plugin()$run(inA1, cxA1))
mut(!is.null(e4_r0) && !inherits(e4_r0, "kn_run2_fail") && !isTRUE(kn_run2_fatal_error(e4_r0)),
    "the plug-in of R/kn_trj_fc_plugins_r0.R (before the fix) lets the same plain error out as a non-fatal error (the runner would record it as an engine outcome); the check above fails on it")
ktrj_target_entry <- orig_entry
ktrj_regen_draw <- function(...) ktrj_defect("a ktrj_defect of ktrj_regen_draw")
e4_kd <- err_of(pT$run(inA1, cxA1))
ok(!is.null(e4_kd) && inherits(e4_kd, "kn_run2_fail") && identical(e4_kd$exit, 1L) && grepl("trajectory target record: a ktrj_defect of ktrj_regen_draw", conditionMessage(e4_kd), fixed = TRUE),
   "finding 4: a ktrj_defect raised by ktrj_regen_draw inside the target code ends as kn_e2_defect (exit 1)")
ktrj_regen_draw <- orig_regen
ktrj_target_entry <- function(...) stop("cannot allocate vector of size 9.9 Gb")
e4_mem <- err_of(pT$run(inA1, cxA1))
ok(!is.null(e4_mem) && !inherits(e4_mem, "kn_run2_fail") && isTRUE(kn_run2_fatal_error(e4_mem)) && identical(conditionMessage(e4_mem), "cannot allocate vector of size 9.9 Gb"),
   "a fatal error inside the target code keeps its class and text (running out of memory stays a memory exit, not a defect)")
ktrj_target_entry <- orig_entry
orig_ref <- kn_e2_forecast_ref_plugin
kn_e2_forecast_ref_plugin <- function(name) { p <- orig_ref(name); p$run <- function(input, ctx) stop("forecast omitted a requested day: 52.05"); p }
e4_o16 <- err_of(ktrj_true_landscape_plugin()$run(inA1, cxA1))
kn_e2_forecast_ref_plugin <- orig_ref
ok(!is.null(e4_o16) && !inherits(e4_o16, "kn_run2_fail") && identical(conditionMessage(e4_o16), "forecast omitted a requested day: 52.05"),
   "an error of package E's run (run0; the O16 text) leaves the plug-in unchanged: still a plain error, recorded by the runner as before")
ok(identical(TR(), tg) && identical(pT$run(inA1, cxA1)$extra_outputs$trj_targets, tg), "after these mutants the record and the plug-in's output are the plug-in's again")

# ---- 8. the runner as a child process (synthetic records) -------------------------------------------------------------------------------------
cat("== 8. R/kn_trj_task.R with the forecast plug-ins (child processes) ==\n")
run2 <- file.path(tmp_out, "run2"); lab <- "f1"; trj <- file.path(run2, "trj", lab)
tdir <- file.path(tmp_out, "tables"); dir.create(tdir)
wr_rec <- function(f) writeLines(c("item\tvalue", "status\tsynthetic"), paste0(f, ".run.tsv"))
put_world <- function(W) {
  g <- W$pop$row$generator
  pf <- file.path(tmp_out, "populations", g, paste0(W$pop$row$population_id, ".rds")); dir.create(dirname(pf), recursive = TRUE, showWarnings = FALSE); saveRDS(W$pop, pf); wr_rec(pf)
  for (d in list(W$A, W$B, W$E)) { df <- file.path(tmp_out, "datasets", g, paste0(d$dataset_id, ".rds")); dir.create(dirname(df), recursive = TRUE, showWarnings = FALSE); saveRDS(d, df); wr_rec(df) }
}
put_world(W1); put_world(W2); put_world(W3)
kn_run2_write_tsv(tt$forecast, file.path(tdir, "tasks_trj_forecast.tsv")); kn_run2_write_tsv(tt$truth, file.path(tdir, "tasks_trj_truth.tsv")); kn_run2_write_tsv(tt$fit, file.path(tdir, "tasks_trj_fit.tsv"))
wrapper <- file.path(tmp_out, "wrap_child.R")
writeLines(c("script <- commandArgs(TRUE)[1L]; rest <- commandArgs(TRUE)[-1L]", "source(Sys.getenv('KN_TRJ_PRELOAD'))",
             "commandArgs <- function(trailingOnly = FALSE) if (trailingOnly) rest else c('R', paste0('--file=', script), '--args', rest)",
             "source(script)"), wrapper)
# The children run the real plug-in file R/kn_trj_fc_plugins.R (R/kn_trj_task.R after 2.2 fix 1 accepts exactly that file for kind forecast); the small engine
# population comes from KN_E2_TEST_ENGINE_POP, which kn_e2_engine reads.
child <- function(script, table_or_args, task = NULL, env = character(0), trj_out = trj, plugins = "R/kn_trj_fc_plugins.R", kind = NULL, method = NULL) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), paste0("RVSIM_LIB=", rvsim_v4), paste0("KN_TRJ_PRELOAD=", preload_file), paste0("KN_TRJ_SIM_CACHE=", sim_cache),
         paste0("KN_RUN2_OUT=", run2), if (!is.null(trj_out)) paste0("KN_TRJ_OUT=", trj_out), if (!is.null(kind)) c(paste0("KN_RUN2_PLUGINS=", plugins), paste0("KN_RUN2_KIND=", kind), paste0("KN_RUN2_METHOD=", method)),
         "KN_E2_TEST_ENGINE_POP=2000", if (nzchar(lib_dev)) paste0("R_LIBS=", lib_dev), env)
  a <- if (is.null(task)) table_or_args else c(file.path(tdir, table_or_args), task)
  o <- suppressWarnings(system2("Rscript", c(if (need_preload) wrapper, file.path(study, "R", script), a), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
listing <- function(root) sort(list.files(root, recursive = TRUE, all.files = TRUE))
hc <- child("kn_trj_task.R", c("--code-hash", "forecast", "ref_true_landscape", "R/kn_trj_fc_plugins.R"), trj_out = NULL)
ok(hc$status == 0L && grepl("^[0-9a-f]{64}$", hc$out[1L]) && any(hc$out == "code_file R/kn_trj_target.R") && any(hc$out == "code_file R/kn_trj_plugins.R") && any(hc$out == "code_file R/kn_e2_forecast.R"),
   "--code-hash forecast ref_true_landscape: the hash and its code files (the target code, step 2.2's plug-in file, package E's forecast code)")
hc_stub <- { d <- file.path(tmp_out, "elsewhere_plug"); dir.create(d); f <- file.path(d, "kn_trj_fc_plugins.R"); file.copy(file.path(study, "R", "kn_trj_fc_plugins.R"), f)
  child("kn_trj_task.R", c("--code-hash", "forecast", "ref_true_landscape", f), trj_out = NULL) }
hc_fitfile <- child("kn_trj_task.R", c("--code-hash", "forecast", "ref_true_landscape", "R/kn_trj_plugins.R"), trj_out = NULL)
mut(hc_stub$status != 0L && hc_fitfile$status != 0L, "the runner refuses a copy of the forecast plug-in file in another folder, and the fit plug-in file for kind forecast (2.2 fix 1)")
fc_run <- function(W, method, variant, ...) { r <- fc_row(W, method, variant); child("kn_trj_task.R", "tasks_trj_forecast.tsv", r$task, kind = "forecast", method = method, ...) }
fc_file <- function(W, method, variant) { r <- fc_row(W, method, variant); file.path(trj, "forecasts", method, r$rate_id, paste0(r$row_id, ".rds")) }
before <- listing(run2)
rowA2 <- fc_row(W2, "ref_true_landscape", "TRJ-A")
c_A <- fc_run(W2, "ref_true_landscape", "TRJ-A")
fA <- fc_file(W2, "ref_true_landscape", "TRJ-A"); tA_f <- file.path(dirname(fA), paste0(W2$A$dataset_id, "__trj_targets.rds"))
recA <- if (file.exists(fA)) readRDS(fA) else NULL; tgA_c <- if (file.exists(tA_f)) readRDS(tA_f) else NULL
tfc_g <- kn_split_guard_start(file.path(tdir, "tasks_trj_forecast.tsv"))           # the rows as the runner reads them (types and numbers from the table file)
row_g <- function(r) { x <- tfc_g[tfc_g$row_id == r$row_id, , drop = FALSE]; stopifnot(nrow(x) == 1L); x }
rowA2g <- row_g(rowA2); in_A2 <- pT$run(mk_input(W2, rowA2g), mk_ctx(W2, rowA2g))
dA <- c(if (is.null(recA)) "record" else c(if (!identical(recA$q, in_A2$q)) "q", if (!identical(recA$replicates, in_A2$replicates)) "replicates"),
        if (is.null(tgA_c)) "target file" else names(tgA_c)[!vapply(names(tgA_c), function(f) identical(tgA_c[[f]], in_A2$extra_outputs$trj_targets[[f]]), NA)])
if (length(dA)) cat("  | differ: ", paste(dA, collapse = ", "), "\n", sep = "")
rrA <- if (file.exists(paste0(fA, ".run.tsv"))) kn_run2_read_record(paste0(fA, ".run.tsv")) else NULL
ok(c_A$status == 0L && !is.null(recA) && !is.null(tgA_c) && identical(names(recA$status), hz_A) && identical(recA$q, in_A2$q) && identical(recA$replicates, in_A2$replicates) &&
   identical(tgA_c, in_A2$extra_outputs$trj_targets), sprintf("child: ref_true_landscape TRJ-A writes the forecast and <dsA>__trj_targets.rds; both equal the in-process run (%s)", utils::tail(c_A$out, 1L)), r = c_A)
ok(!is.null(rrA) && grepl(paste0(W2$A$dataset_id, "__trj_targets.rds=[0-9a-f]{64}"), kn_run2_record_value(rrA, "extra_outputs")) && !grepl("fc_targets", kn_run2_record_value(rrA, "extra_outputs")) &&
   grepl(paste0(W2$E$dataset_id, "=[0-9a-f]{64}"), kn_run2_record_value(rrA, "trj_inputs")) && grepl(paste0(W2$B$dataset_id, "=[0-9a-f]{64}"), kn_run2_record_value(rrA, "trj_inputs")) &&
   identical(kn_run2_record_value(rrA, "truth_read"), "TRUE"), "the run record lists trj_targets with its sha256 (no fc_targets) and the two other data sets read (ds8, dsB) with theirs")
new <- setdiff(listing(run2), before)
ok(length(new) > 0L && all(startsWith(new, paste0("trj/", lab, "/forecasts/ref_true_landscape/"))), "every file the run wrote lies under <run2>/trj/<label>/forecasts/...")
c_B <- fc_run(W2, "ref_true_landscape", "TRJ-BC"); fB <- fc_file(W2, "ref_true_landscape", "TRJ-BC")
rrB <- if (file.exists(paste0(fB, ".run.tsv"))) kn_run2_read_record(paste0(fB, ".run.tsv")) else NULL
ok(c_B$status == 0L && file.exists(file.path(dirname(fB), paste0(W2$B$dataset_id, "__trj_targets.rds"))) && !is.null(rrB) && !grepl(W2$A$dataset_id, kn_run2_record_value(rrB, "trj_inputs"), fixed = TRUE),
   "child: ref_true_landscape TRJ-BC writes <dsB>__trj_targets.rds; it reads ds8 and not dsA")
rowK <- fc_row(W2, "karst", "TRJ-A"); e_fit <- kn_run2_out_file(run2, list(kind = "fit", method = "karst", rate_id = rowK$rate_id, row_id = rowK$fit_ids))
dir.create(dirname(e_fit), recursive = TRUE, showWarnings = FALSE); saveRDS(c(mk_fit(W2, W2$A), list(fit_id = rowK$fit_ids)), e_fit); wr_rec(e_fit)
c_K <- fc_run(W2, "karst", "TRJ-A"); recK <- if (file.exists(fc_file(W2, "karst", "TRJ-A"))) readRDS(fc_file(W2, "karst", "TRJ-A")) else NULL
ok(c_K$status == 0L && !is.null(recK) && identical(names(recK$status), hz_A) && identical(recK$seed_keys, kn_run2_fc_seed_keys(W2$A$dataset_id)) && identical(recK$engine$abm_seeds, recA$engine$abm_seeds),
   "child: karst TRJ-A on package E's (synthetic) fit: case A's horizons, dsA's seeds, the same ABM seeds as the reference of case A")
c_R <- fc_run(W2, "ref_true_landscape", "TRJ-A-repro"); fR <- fc_file(W2, "ref_true_landscape", "TRJ-A-repro")
fR_t <- file.path(dirname(fR), paste0(W2$A$dataset_id, "__trj_targets_repro.rds"))
tgR_c <- if (file.exists(fR_t)) readRDS(fR_t) else NULL
rowR2 <- row_g(fc_row(W2, "ref_true_landscape", "TRJ-A-repro")); eR2 <- pE_T$run(mk_input(W2, rowR2), mk_ctx(W2, rowR2))
ok(c_R$status == 0L && !is.null(tgR_c) && isTRUE(ktrj_item_r1c(tgR_c, eR2$extra_outputs$fc_targets)$ok) && identical(readRDS(fR)$q, eR2$q),
   "child: TRJ-A-repro writes <dsA>__trj_targets_repro.rds; it passes R1 c, and q equals package E's function run")
c_A2 <- fc_run(W2, "ref_true_landscape", "TRJ-A")
ok(c_A2$status == 0L && any(grepl("EXISTS, not rerun", c_A2$out)) && identical(readRDS(tA_f), tgA_c),
   "the TRJ-A row, rerun after the repro row of the same data set, says EXISTS: the two target records do not share a file")

# ---- 9. hpc/trj_*.sh: --dry-run with stubs (no HPC) -----------------------------------------------------------------------------------------
cat("== 9. hpc/trj_submit.sh and hpc/trj_job_submit.sh --dry-run on synthetic tables, with stub Slurm and container ==\n")
tree <- file.path(tmp_out, "shtree"); for (d in c("hpc", "bin", "log")) dir.create(file.path(tree, d), recursive = TRUE)
# the study's R files are COPIED (the scripts find their folder from their own path, so relative tables resolve inside the tree, as KN_DIR on the HPC);
# scripts, isolation, design and landscape are linked (code, the guard's register and the design tables the split guard reads; no results folder is linked)
dir.create(file.path(tree, "R")); invisible(file.copy(list.files(file.path(study, "R"), pattern = "[.]R$", full.names = TRUE), file.path(tree, "R")))
for (d in c("scripts", "isolation", "design", "landscape")) file.symlink(file.path(study, d), file.path(tree, d))
bash_bin <- unname(Sys.which("bash"))
sh_files <- c("trj_submit.sh", "trj_prep.sh", "trj_array_task.sh", "trj_job_submit.sh", "trj_job.sh")
file.copy(file.path(study, "hpc", sh_files), file.path(tree, "hpc"))
ok(identical(unname(tools::md5sum(file.path(tree, "hpc", sh_files))), unname(tools::md5sum(file.path(study, "hpc", sh_files)))), "the scripts under test are byte copies of hpc/trj_*.sh")
writeLines(c(
  "# stub env.sh of the test: the tree is KN_DIR; no module, no image; kn_rscript runs Rscript on this machine (through the preload wrapper when one is set)",
  "KN_DIR=\"$(cd \"$(dirname \"${BASH_SOURCE[0]}\")/..\" && pwd)\"; KN_OUT=\"${KN_DIR}/results\"; KN_LIB=\"${TRJ_TEST_RVSIM:-}\"; KN_EXCLUDE=none",
  "kn_load_hpc() { :; }; kn_verify_sif() { :; }",
  "kn_rscript() { ( cd \"${KN_DIR}\" && export KN_OUT RVSIM_LIB=\"${KN_LIB}\" KN_EXTRA_ALLOWED=\"${KN_DIR}:${TRJ_TEST_STUDY}\" R_LIBS=\"${APPTAINERENV_R_LIBS:-}\" KN_CODE_HASH=\"${KN_CODE_HASH:-}\" && if [[ -n \"${TRJ_TEST_WRAPPER:-}\" ]]; then exec Rscript --vanilla \"${TRJ_TEST_WRAPPER}\" \"$@\"; else exec Rscript --vanilla \"$@\"; fi ) }"),
  file.path(tree, "hpc", "env.sh"))
writeLines(c("#!/usr/bin/env bash", "# stub sbatch of the test: --wait runs the job script at once (with the test's bash: /etc/profile on macOS puts bash 3.2 first); else prints a made-up id",
             "echo \"sbatch $*\" >> \"${TRJ_TEST_SBATCH_LOG:?}\"", "wait=0; out=/dev/null; err=/dev/null; script=\"\"",
             "while [[ $# -gt 0 ]]; do case \"$1\" in --wait) wait=1; shift ;; --output=*) out=\"${1#--output=}\"; shift ;; --error=*) err=\"${1#--error=}\"; shift ;; -*) shift ;; *) script=\"$1\"; shift; break ;; esac; done",
             "if [[ ${wait} == 1 ]]; then st=0; \"${TRJ_TEST_BASH:-bash}\" \"${script}\" \"$@\" > \"${out}\" 2> \"${err}\" || st=$?; echo 4242; exit ${st}; fi", "echo 4243"), file.path(tree, "bin", "sbatch"))
Sys.chmod(file.path(tree, "bin", "sbatch"), "755")
sb_log <- file.path(tmp_out, "sbatch_calls.txt"); file.create(sb_log)
put_tables <- function(label, provisional = "no", tamper = FALSE) {
  d <- file.path(tree, "results", "run2", "trj", label, "tables"); dir.create(d, recursive = TRUE)
  fs <- c(truth = "tasks_trj_truth.tsv", fit = "tasks_trj_fit.tsv", forecast = "tasks_trj_forecast.tsv")
  kn_run2_write_tsv(tt$truth, file.path(d, fs[["truth"]])); kn_run2_write_tsv(tt$fit, file.path(d, fs[["fit"]])); kn_run2_write_tsv(tt$forecast, file.path(d, fs[["forecast"]]))
  mf <- rbind(data.frame(kind = "provisional", path = provisional, sha256 = "-", stringsAsFactors = FALSE),
              data.frame(kind = "output", path = unname(fs), sha256 = unname(vapply(file.path(d, fs), kn_run2_sha256, "")), stringsAsFactors = FALSE))
  ktrj_write_tsv(mf, file.path(d, "tasks_trj_manifest.tsv"))
  if (tamper) cat("\n", file = file.path(d, fs[["fit"]]), append = TRUE)
  d
}
put_tables("L1"); put_tables("Lprov", provisional = "yes"); put_tables("Lbad", tamper = TRUE)
sh <- function(script, args) {
  e <- c(paste0("PATH=", shQuote(paste(file.path(tree, "bin"), Sys.getenv("PATH"), sep = ":"))), paste0("TRJ_TEST_SBATCH_LOG=", shQuote(sb_log)), paste0("TRJ_TEST_RVSIM=", shQuote(rvsim_v4)),
         paste0("TRJ_TEST_WRAPPER=", shQuote(if (need_preload) wrapper else "")), paste0("KN_TRJ_PRELOAD=", shQuote(preload_file)), paste0("KN_TRJ_SIM_CACHE=", shQuote(sim_cache)), "KN_EXCLUDE=none", paste0("TRJ_TEST_BASH=", shQuote(bash_bin)), paste0("TRJ_TEST_STUDY=", shQuote(study)))
  o <- suppressWarnings(system2(bash_bin, shQuote(c(file.path(tree, "hpc", script), args)), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
n_calls <- function() length(readLines(sb_log))
shown <- function(cond, r) { if (!isTRUE(cond)) cat(paste0("  | ", utils::tail(r$out, 25L), "\n"), sep = ""); cond }
tbl <- function(label, step) file.path("results", "run2", "trj", label, "tables", paste0("tasks_trj_", step, ".tsv"))
# a fit array: alfak-dev, case C, default arm
c0 <- n_calls()
s_fit <- sh("trj_submit.sh", c("fit", tbl("L1", "fit"), "--label", "L1", "--mem", "128G", "--method", "alfak-dev", "--select", "variant=TRJ-C,arm=default", "--dry-run"))
want_tasks <- sort(tt$fit$task[tt$fit$method == "alfak-dev" & tt$fit$variant == "TRJ-C" & tt$fit$arm == "default"])
hc_fit <- child("kn_trj_task.R", c("--code-hash", "fit", "alfak-dev", "R/kn_trj_plugins.R"), trj_out = NULL)
ok(s_fit$status == 0L && any(grepl("^# table sha256 [0-9a-f]{64} = manifest", s_fit$out)) && any(s_fit$out == hc_fit$out[1L]) && any(grepl("kn_static_check: clean", s_fit$out)) &&
   sum(s_fit$out == "exit 0") >= 2L && any(grepl(paste0("^all ", kn_run2_compress(want_tasks), "$"), s_fit$out)) && any(grepl(sprintf("## estimate: tasks %d ", length(want_tasks)), s_fit$out)) &&
   any(s_fit$out == "## dry run: nothing submitted") && n_calls() == c0 + 1L && grepl("--wait", utils::tail(readLines(sb_log), 1L)),
   sprintf("fit dry run: table = manifest, the code hash (= the runner's own --code-hash), both static checks exit 0, %d tasks selected through the guard, the estimate; only the preparation job was submitted", length(want_tasks)), r = s_fit)
sc <- sub(".*scanned ([0-9]+) R file.*", "\\1", grep("## split-guard check scanned", s_fit$out, value = TRUE)); sx <- sub(".*; ([0-9]+) must be scanned", "\\1", grep("## split-guard check scanned", s_fit$out, value = TRUE))
ok(length(sc) == 1L && as.integer(sc) >= as.integer(sx) && as.integer(sx) > 0L && any(grepl("trj_select.R$", s_fit$out)) && any(grepl("^[0-9a-f]{64}  log/trj_submissions/.*trj_select.R$", s_fit$out)),
   "the helpers the preparation job writes are named with their sha256 and scanned by both checks; the split-guard check scanned every R file named", r = s_fit)
# the truth array: the prep's hash is the hash the truth task computes
s_tr <- sh("trj_submit.sh", c("truth", tbl("L1", "truth"), "--label", "L1", "--mem", "128G", "--dry-run"))
h_tr <- { i <- which(s_tr$out == "## code hash; stdout:"); if (length(i)) s_tr$out[i + 1L] else NA_character_ }
ok(s_tr$status == 0L && grepl("^[0-9a-f]{64}$", h_tr) && any(grepl(sprintf("## estimate: tasks %d ", nrow(tt$truth)), s_tr$out)), sprintf("truth dry run: one-line code hash from the truth script's own statements, %d tasks", nrow(tt$truth)), r = s_tr)
tno2 <- tt$truth$task[tt$truth$population_id == pid2]
ct_good <- child("kn_trj_truth.R", "tasks_trj_truth.tsv", tno2, env = paste0("KN_CODE_HASH=", h_tr), trj_out = file.path(run2, "trj", "t_hash"))
ct_bad <- child("kn_trj_truth.R", "tasks_trj_truth.tsv", tno2, env = paste0("KN_CODE_HASH=", paste(rep("0", 64), collapse = "")), trj_out = file.path(run2, "trj", "t_hash2"))
ok(ct_good$status == 0L && any(grepl("trj_truth: ok", ct_good$out)), "the truth task accepts the prep's hash as its KN_CODE_HASH (the array's hash equals the task's own)", r = ct_good)
mut(ct_bad$status != 0L && any(grepl("differs from the array's", ct_bad$out)), "the truth task refuses another KN_CODE_HASH")
# refusals before the preparation job
c1 <- n_calls()
ref <- list(
  provisional = sh("trj_submit.sh", c("fit", tbl("Lprov", "fit"), "--label", "Lprov", "--mem", "128G", "--method", "karst", "--dry-run")),
  sha = sh("trj_submit.sh", c("fit", tbl("Lbad", "fit"), "--label", "Lbad", "--mem", "128G", "--method", "karst", "--dry-run")),
  supersede = sh("trj_submit.sh", c("fit", tbl("L1", "fit"), "--label", "L1", "--mem", "128G", "--method", "karst", "--supersede", "--dry-run")),
  throttle = sh("trj_submit.sh", c("fit", tbl("L1", "fit"), "--label", "L1", "--mem", "128G", "--method", "karst", "--list", "1-5%2", "--dry-run")),
  time = sh("trj_submit.sh", c("fit", tbl("L1", "fit"), "--label", "L1", "--mem", "128G", "--method", "karst", "--time", "12:00:01", "--dry-run")),
  tier = sh("trj_submit.sh", c("fit", tbl("L1", "fit"), "--label", "L1", "--mem", "64G", "--method", "karst", "--dry-run")),
  final = sh("trj_submit.sh", c("fit", tbl("L1", "fit"), "--label", "L1", "--mem", "512G", "--final", "--method", "karst", "--dry-run")),
  label = sh("trj_submit.sh", c("fit", tbl("L1", "fit"), "--label", ".x", "--mem", "128G", "--method", "karst", "--dry-run")),
  other_label = sh("trj_submit.sh", c("fit", tbl("L1", "fit"), "--label", "L2", "--mem", "128G", "--method", "karst", "--dry-run")),
  step_table = sh("trj_submit.sh", c("forecast", tbl("L1", "fit"), "--label", "L1", "--mem", "128G", "--method", "karst", "--dry-run")),
  method = sh("trj_submit.sh", c("fit", tbl("L1", "fit"), "--label", "L1", "--mem", "128G", "--method", "ref_neutral", "--dry-run")),
  truth_method = sh("trj_submit.sh", c("truth", tbl("L1", "truth"), "--label", "L1", "--mem", "128G", "--method", "karst", "--dry-run")),
  list_select = sh("trj_submit.sh", c("fit", tbl("L1", "fit"), "--label", "L1", "--mem", "128G", "--method", "karst", "--list", "1-3", "--select", "arm=default", "--dry-run")),
  select_syntax = sh("trj_submit.sh", c("fit", tbl("L1", "fit"), "--label", "L1", "--mem", "128G", "--method", "karst", "--select", "variant TRJ-C", "--dry-run")),
  dotdot = sh("trj_submit.sh", c("fit", "results/run2/trj/L1/tables/../tables/tasks_trj_fit.tsv", "--label", "L1", "--mem", "128G", "--method", "karst", "--dry-run")))
for (nm in names(ref)) mut(ref[[nm]]$status != 0L && any(grepl("refused", ref[[nm]]$out)), sprintf("trj_submit.sh refuses (%s): %s", nm, utils::tail(grep("refused", ref[[nm]]$out, value = TRUE), 1L)), ref[[nm]])
ok(n_calls() == c1, "none of the refusals submitted anything (not even the preparation job)")
s_sel0 <- sh("trj_submit.sh", c("fit", tbl("L1", "fit"), "--label", "L1", "--mem", "128G", "--method", "alfak-dev", "--select", "variant=TRJ-B-pairwise", "--dry-run"))
mut(s_sel0$status != 0L && any(grepl("task list could not be made", s_sel0$out)), "a selection that matches no row of the method (alfak-dev has no pairwise fit) is refused after the preparation job", r = s_sel0)
s_fc <- sh("trj_submit.sh", c("forecast", tbl("L1", "forecast"), "--label", "L1", "--mem", "128G", "--method", "karst", "--dry-run"))
hc_fc <- child("kn_trj_task.R", c("--code-hash", "forecast", "karst", "R/kn_trj_fc_plugins.R"), trj_out = NULL)
ok(s_fc$status == 0L && any(s_fc$out == hc_fc$out[1L]) && any(grepl("plugins R/kn_trj_fc_plugins.R", s_fc$out, fixed = TRUE)) && any(grepl(sprintf("## estimate: tasks %d ", sum(tt$forecast$method == "karst")), s_fc$out)) &&
   any(s_fc$out == "## dry run: nothing submitted"), "forecast dry run (karst): plug-in file R/kn_trj_fc_plugins.R, the code hash = the runner's own with that file, every karst forecast row", r = s_fc)
# the single jobs
dummy <- file.path(tree, "results", "x_design.tsv"); writeLines("a\tb", dummy)
s_job <- sh("trj_job_submit.sh", c("make-tasks", "--label", "L9", "--dry-run", "--", "--datasets", "results/x_design.tsv"))
ok(s_job$status == 0L && any(grepl("kn_static_check: clean", s_job$out)) && sum(s_job$out == "exit 0") >= 2L && any(grepl("^# --datasets results/x_design.tsv sha256 [0-9a-f]{64}$", s_job$out)) &&
   any(s_job$out == "## dry run: nothing submitted") && any(grepl("must be scanned", s_job$out)), "trj_job_submit.sh make-tasks dry run: the input's sha256, both static checks from the preparation job in the log", r = s_job)
jref <- list(
  no_slabel = sh("trj_job_submit.sh", c("repro", "--label", "L1", "--dry-run", "--", "--tasks", "results/x_design.tsv")),
  abs_path = sh("trj_job_submit.sh", c("make-tasks", "--label", "L9", "--dry-run", "--", "--datasets", dummy)),
  label_arg = sh("trj_job_submit.sh", c("make-tasks", "--label", "L9", "--dry-run", "--", "--label", "X")),
  tier = sh("trj_job_submit.sh", c("make-tasks", "--label", "L9", "--mem", "64G", "--dry-run", "--", "--datasets", "results/x_design.tsv")),
  exists = sh("trj_job_submit.sh", c("make-tasks", "--label", "L1", "--dry-run", "--", "--datasets", "results/x_design.tsv")),
  pairs = sh("trj_job_submit.sh", c("make-tasks", "--label", "L9", "--dry-run", "--", "results/x_design.tsv")))
for (nm in names(jref)) mut(jref[[nm]]$status != 0L && any(grepl("refused", jref[[nm]]$out)), sprintf("trj_job_submit.sh refuses (%s): %s", nm, utils::tail(grep("refused", jref[[nm]]$out, value = TRUE), 1L)))
s_score <- sh("trj_job_submit.sh", c("score", "--label", "L1", "--score-label", "S1", "--dry-run", "--", "--units-table", "results/x_design.tsv"))
if (!file.exists(file.path(study, "R", "kn_trj_score.R"))) ok(s_score$status != 0L && any(grepl("script of MODE score is missing", s_score$out)), "MODE score is refused while R/kn_trj_score.R (step 2.4) does not exist") else
  ok(s_score$status == 0L, "MODE score dry run passes")

# ---- 10. fix round after audit 2.6: the file lists of both checks (finding 5) and the variables kept out of the container (finding 16) ----------------
cat("== 10. audit 2.6 findings 5 and 16 ==\n")
# the `own=(...)` list of a submitter, without the "${script}" token
own_of <- function(f) { x <- readLines(file.path(study, "hpc", f)); i <- grep("^own=\\(", x); stopifnot(length(i) == 1L); j <- i; while (!grepl("\\)\\s*$", x[j])) j <- j + 1L
  tok <- strsplit(trimws(sub("\\)\\s*$", "", sub("^own=\\(", "", paste(x[i:j], collapse = " ")))), "\\s+")[[1L]]; setdiff(tok, "\"${script}\"") }
# the files a script sources (string literals of each source() call: "R", <name> or <name> alone -> R/<name>; "sim", ... -> landscape/code/sim/...), as a closure
src_of <- function(f) {
  out <- character(0)
  walk <- function(e) { if (!is.call(e)) return(invisible())
    if (identical(e[[1L]], as.name("source")) && length(e) >= 2L && is.call(e[[2L]])) {
      s <- unlist(lapply(as.list(e[[2L]])[-1L], function(a) if (is.character(a)) a))
      if (length(s) && grepl("[.]R$", s[length(s)])) out <<- c(out, if (s[1L] == "sim") paste(c("landscape/code", s), collapse = "/") else if (s[1L] == "R") paste(s, collapse = "/") else paste(c("R", s), collapse = "/")) }
    for (k in seq_along(e)) if (!identical(e[[k]], quote(expr = ))) walk(e[[k]]) }
  for (e in parse(file.path(study, f), keep.source = FALSE)) walk(e)
  unique(out)
}
closure <- function(entries) { seen <- character(0); todo <- entries
  while (length(todo)) { f <- todo[1L]; todo <- todo[-1L]; if (f %in% seen) next; seen <- c(seen, f); if (file.exists(file.path(study, f))) todo <- c(todo, setdiff(src_of(f), seen)) }
  seen }
entries <- c("R/kn_trj_truth.R", "R/kn_trj_task.R", "R/kn_trj_plugins.R", "R/kn_trj_fc_plugins.R", "R/kn_trj_units.R", "R/kn_trj_make_tasks.R", "R/kn_trj_score.R", "R/kn_run2_arrays.R")
not_listed <- c("R/kn_tables_lib.R", "R/kn_tables_v4.R")                 # sourced only through R/kn_task_common.R; flagged by the split-guard check (see hpc/trj_submit.sh)
need <- setdiff(closure(entries), not_listed)
own_s <- own_of("trj_submit.sh"); own_j <- own_of("trj_job_submit.sh")
ok(all(c("R/kn_trj_score_lib.R", "R/kn_e2_lib.R", "R/kn_task_common.R", "landscape/code/sim/sim_api.R") %in% need) && length(setdiff(need, own_s)) == 0L && length(setdiff(need, own_j)) == 0L,
   sprintf("finding 5: both submitters' lists hold every one of the %d files the arrays, jobs and preparation job source (closure of the source() calls; missing: %s)", length(need),
           paste(c(setdiff(need, own_s), setdiff(need, own_j)), collapse = ", ")))
ok(setequal(own_s, own_j) && all(file.exists(file.path(study, own_s))) && !any(grepl("_r[0-9]+[.]", own_s)) && all(not_listed %in% closure(entries)) && !any(not_listed %in% own_s),
   "the two lists are equal, name existing files only and no _r0/_r1 copy; the two files left out are the ones sourced through R/kn_task_common.R")
mut(all(c("R/kn_trj_score_lib.R", "R/kn_e2_lib.R") %in% setdiff(need, own_of("trj_submit_r0.sh"))) && all(c("R/kn_trj_score_lib.R", "R/kn_e2_lib.R") %in% setdiff(need, own_of("trj_job_submit_r0.sh"))),
    "the lists before the fix (hpc/trj_submit_r0.sh, hpc/trj_job_submit_r0.sh) miss R/kn_trj_score_lib.R and R/kn_e2_lib.R: the check above fails on them")
prep_units <- { txt <- paste(readLines(file.path(study, "hpc", "trj_prep.sh")), collapse = " "); m <- regmatches(txt, regexpr("code_files=\\(R/kn_trj_units\\.R[^)]*\\)", txt))
  strsplit(trimws(sub("\\)$", "", sub("^code_files=\\(", "", m))), "\\s+")[[1L]] }
ok(length(setdiff(closure("R/kn_trj_units.R"), prep_units)) == 0L, sprintf("finding 5: the preparation job names the unit script and every file it sources as its code files (%d files)", length(prep_units)))
fl <- function(r) { i <- which(r$out == "## files checked:"); j <- which(r$out == "## scripts/kn_static_check.sh:"); if (length(i) && length(j)) r$out[(i[1L] + 1L):(j[1L] - 1L)] else character(0) }
ok(all(need %in% fl(s_fit)) && all(need %in% fl(s_job)) && any(grepl("kn_static_check: clean", s_fit$out)) && any(grepl("kn_static_check: clean", s_job$out)) &&
   sum(s_fit$out == "exit 0") >= 2L && sum(s_job$out == "exit 0") >= 2L,
   "the dry runs above (fit array, make-tasks job) gave every one of these files to both checks, and both exited 0")
# finding 16: hpc/trj_array_task.sh and hpc/trj_job.sh with a stub kn_rscript that prints the APPTAINERENV_ variables it would pass into the container
leak <- c("APPTAINERENV_KN_E2_TEST_ENGINE_POP", "APPTAINERENV_KN_TRJ_TEST", "APPTAINERENV_KN_TRJ_NBOOT", "APPTAINERENV_KN_E2_LOAD_SIM", "APPTAINERENV_KN_RUN2_DATASETS",
          "APPTAINERENV_KN_RUN2_POPULATIONS", "APPTAINERENV_KN_RUN2_NODES")
tree16 <- file.path(tmp_out, "shtree16"); for (d in c("hpc", "R")) dir.create(file.path(tree16, d), recursive = TRUE)
file.copy(file.path(study, "R", "kn_split_guard_check.R"), file.path(tree16, "R"))
writeLines(c("# stub env.sh of the test (finding 16): kn_rscript prints what it would pass into the container and runs nothing",
             "KN_DIR=\"$(cd \"$(dirname \"${BASH_SOURCE[0]}\")/..\" && pwd)\"; KN_OUT=\"${KN_DIR}/results\"",
             "kn_load_hpc() { :; }; kn_verify_sif() { :; }",
             "kn_rscript() { echo \"kn_split_guard_check: scanned 999 R file(s)\"; env | grep '^APPTAINERENV_' | sed 's/^/ENV /'; return 0; }"), file.path(tree16, "hpc", "env.sh"))
kd16 <- normalizePath(tree16)
run16 <- function(script) {
  file.copy(file.path(study, "hpc", script), file.path(tree16, "hpc", script), overwrite = TRUE)
  kv <- c(stats::setNames(rep("1", length(leak)), leak), KN_TABLE = "t.tsv", KN_TRJ_STEP = "truth", KN_CODE_HASH = strrep("a", 64), SLURM_ARRAY_TASK_ID = "1",
          KN_TRJ_MODE = "make-tasks", KN_TRJ_ARGS = "--datasets x.tsv", KN_TRJ_LABEL = "L1", KN_TRJ_OWN = "R/kn_trj_lib.R", SLURM_SUBMIT_DIR = kd16,
          KN_TRJ_OUT = file.path(kd16, "results", "run2", "trj", "L1"))
  o <- suppressWarnings(system2(bash_bin, shQuote(file.path(tree16, "hpc", script)), stdout = TRUE, stderr = TRUE, env = paste0(names(kv), "=", shQuote(kv))))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
leaked <- function(r) intersect(leak, sub("=.*$", "", sub("^ENV ", "", grep("^ENV ", r$out, value = TRUE))))
for (s in c("trj_array_task.sh", "trj_job.sh")) {
  r <- run16(s); r0 <- run16(sub("[.]sh$", "_r0.sh", s))
  ok(r$status == 0L && any(grepl("^ENV APPTAINERENV_KN_TRJ_OUT=", r$out)) && length(leaked(r)) == 0L,
     sprintf("finding 16: hpc/%s passes none of the 7 test-only and root variables into the container (they were set in its environment)", s), r = r)
  mut(r0$status == 0L && length(leaked(r0)) == length(leak), sprintf("hpc/%s before the fix (_r0) passes all 7 of them: the check above fails on it", sub("[.]sh$", "_r0.sh", s)), r = r0)
}

cat(sprintf("\n%d passed, %d failed (%d of the passed are mutation tests: the mutant was caught); %d note(s)\n", n_ok, fails, n_mut, length(notes)))
if (length(notes)) cat(paste0("  NOTE ", notes, "\n"), sep = "")
if (fails > 0L) quit(status = 1L)
