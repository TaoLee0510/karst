# Tests of the fit side and the truth step of line TRJ (step 2.2): R/kn_trj_plugins.R, R/kn_trj_task.R, R/kn_trj_truth.R.
#   KN_TRJ_LIB_KARST=<library with karst 1.1.4 rc2 (db9893c)> [KN_TRJ_LIB_DEV=<library with alfakR f93b2d2>] Rscript R/tests/test_kn_trj_fit.R
#   (a group whose library is missing is reported as SKIP, never as PASS. karst: git archive of db9893c, R CMD INSTALL --library=<folder>.)
# SYNTHETIC data only: populations are made-up mixtures of a founder and its neighbours, with the real landscape of a calibration base seed
# (160001, 160002; never a design seed); the data sets are made by the WRITER's own functions (draw_full and draw_depth parsed out of R/kn_dataset_task.R).
# No population, data set, truth object, fit, forecast or target of the study is read. Child processes are the scripts themselves (each installs both guards);
# one child at a time, at most one heavy R process besides it. The forecast engine runs with KN_E2_TEST_ENGINE_POP (a small ABM population).
lib_karst <- Sys.getenv("KN_TRJ_LIB_KARST", ""); lib_dev <- Sys.getenv("KN_TRJ_LIB_DEV", "")
.libPaths(c(lib_karst[nzchar(lib_karst)], lib_dev[nzchar(lib_dev)], .libPaths()))                         # before the guard is installed (rule 1)
have_karst <- nzchar(lib_karst) && requireNamespace("karst", quietly = TRUE)
have_alfak <- requireNamespace("alfakR", quietly = TRUE) && all(c("correct_efflux", "landscape_data_output") %in% names(formals(alfakR::alfak)))
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "trj_fit"); dir.create(tmp_out, recursive = TRUE)
rvsim_v4 <- file.path(study, "build", "lib_rvsim_kn_V4")
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out, RVSIM_LIB = rvsim_v4)
# The simulators are needed for the landscape evaluator only (the truth objects); the ABMs of alfak and KARST are not run here. rv_load_simulators() needs the compiled
# library, which it checks against the sources including the archive env/src/alfakR_4ad82b0.tar.gz; that archive is not on the Mac (the folder was cleaned on
# 2026-12-17) and the old library was built by another R. So on a machine without the archive the evaluator (landscape_eval.cpp) and KARST's ABM (abm_karst/abm.cpp) are
# compiled from the study's own sources with Rcpp::sourceCpp, in a cache folder, and alfak's ABM is a stub that stops. rv_load_simulators() returns at once when the
# functions exist. On the HPC the archive is there and nothing is preloaded. The same file is run by every child process (through a wrapper, below).
need_preload <- !file.exists(file.path(study, "landscape", "code", "env", "src", "alfakR_4ad82b0.tar.gz"))
sim_cache <- if (nzchar(Sys.getenv("KN_TRJ_SIM_CACHE"))) Sys.getenv("KN_TRJ_SIM_CACHE") else file.path(tmp_out, "sim_build")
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
source(file.path(study, "R", "kn_trj_plugins.R"))                  # registers the plug-ins; stops (a defect) if package E's statement is not found once
KTRJ_TRUTH_LIB_ONLY <- TRUE                                        # the functions of the truth step only, no task
source(file.path(study, "R", "kn_trj_truth.R"))
kn_split_guard_start()                                             # last setup step: the guard is on for every read below
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L; n_skip <- 0L; n_mut <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
mut <- function(cond, msg) { n_mut <<- n_mut + 1L; ok(cond, paste0("MUTATION caught: ", msg)) }        # a mutation test passes when the mutant is caught
skip <- function(msg) { cat("SKIP ", msg, "\n", sep = ""); n_skip <<- n_skip + 1L }
err_of <- function(expr) tryCatch({ expr; NULL }, error = function(e) e)
is_fail <- function(expr) !is.null(err_of(expr))
dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)

# ---- 1. registry and constants -------------------------------------------------------------------------------------------------------------
cat("== 1. registry, variants, code files ==\n")
reg <- kn_run2_registered()
ok(setequal(reg, c(paste0("fit|", KR2$fit_methods), paste0("forecast|", c(KR2$fit_methods, "ref_neutral")))), "registered: the three fit plug-ins; the three method forecast plug-ins and ref_neutral (ref_true_landscape is the next step's)")
ok(identical(kn_run2_plugin("fit", "karst")$variants, KTRJ$fit_variants) && identical(kn_run2_plugin("fit", "alfak-dev")$variants, c("TRJ-C", "TRJ-B-default")) &&
   identical(kn_run2_plugin("fit", "alfak-main")$variants, c("TRJ-C", "TRJ-B-default")) && !any(c("default", "none") %in% unlist(lapply(reg, function(k) { z <- strsplit(k, "|", fixed = TRUE)[[1L]]; kn_run2_plugin(z[1L], z[2L])$variants }))),
   "fit variants: karst the five of the note (2.2), the alfak builds TRJ-C and TRJ-B-default; no package E variant name in any TRJ plug-in")
ok(all(kn_run2_plugin("forecast", "karst")$variants %in% KTRJ$fc_variants) && !("TRJ-BC" %in% kn_run2_plugin("forecast", "karst")$variants) && identical(kn_run2_plugin("forecast", "ref_neutral")$variants, c("TRJ-A", "TRJ-BC", "TRJ-A-repro")) &&
   isTRUE(kn_run2_plugin("forecast", "ref_neutral")$needs_truth) && !isTRUE(kn_run2_plugin("fit", "karst")$needs_truth), "forecast variants: methods all but TRJ-BC, the reference TRJ-A, TRJ-BC, TRJ-A-repro")
ok(all(unlist(lapply(reg, function(k) { z <- strsplit(k, "|", fixed = TRUE)[[1L]]; file.exists(kn_run2_abs(kn_run2_plugin(z[1L], z[2L])$code_files, study)) }))), "every code file a plug-in names exists (they enter its method hash)")
ok(identical(kn_run2_plugin("fit", "karst")$packages, "karst") && identical(kn_run2_plugin("fit", "alfak-main")$packages, c("alfakR", "fields")) && is.function(kn_run2_plugin("fit", "karst")$predict), "packages and predict() as package E's")

# ---- 2. the one-statement extension of package E's function (N 4.2, F14) --------------------------------------------------------------------
cat("== 2. kn_e2_run_karst extended by exactly one statement ==\n")
bl <- deparse(body(kn_e2_run_karst)); bx <- deparse(body(ktrj_e2_karst))
d_i <- which(bl != bx[seq_along(bl)])
ok(length(bl) == length(bx) && length(d_i) == 1L && grepl("args$series <- \"anchored\"", bl[d_i], fixed = TRUE) && grepl("args$series <- trj_series", bx[d_i], fixed = TRUE) &&
   identical(sub("\"anchored\"", "trj_series", bl[d_i], fixed = TRUE), bx[d_i]), "the deparsed body differs from package E's in that one line only (\"anchored\" -> trj_series)")
ok(identical(names(formals(ktrj_e2_karst)), c("input", "ctx", "trj_series")) && identical(formals(ktrj_e2_karst)$trj_series, "anchored") && identical(environment(ktrj_e2_karst), environment(kn_e2_run_karst)) &&
   identical(names(formals(kn_e2_run_karst)), c("input", "ctx")), "one formal is added (trj_series = \"anchored\"); package E's function itself is untouched; same environment")
ok(identical(KTRJP$from, quote(if (ncol(counts) > 2L) args$series <- "anchored")) && sum(vapply(as.list(body(kn_e2_run_karst)), function(s) identical(s, KTRJP$from), NA)) == 1L, "the statement occurs exactly once in package E's function")
e1 <- err_of(ktrj_extend_e2(function(input, ctx) { x <- 1; x }))
e2 <- err_of(ktrj_extend_e2(function(input, ctx) { if (ncol(counts) > 2L) args$series <- "anchored"; if (ncol(counts) > 2L) args$series <- "anchored" }))
e3 <- err_of(ktrj_extend_e2(function(input) { if (ncol(counts) > 2L) args$series <- "anchored" }))
e4 <- err_of(ktrj_extend_e2(function(input, ctx) { if (ncol(counts) > 3L) args$series <- "anchored" }))
mut(inherits(e1, "kn_run2_fail") && inherits(e2, "kn_run2_fail") && inherits(e3, "kn_run2_fail") && inherits(e4, "kn_run2_fail"),
    "the extension stops as a defect when the statement is missing, occurs twice, has changed (3L), or the formals are not (input, ctx)")
mut(!any(vapply(1:3, function(i) identical(deparse(body(ktrj_extend_e2(function(input, ctx) { if (ncol(counts) > 2L) args$series <- "anchored"; 1 }))), deparse(body(function(input, ctx) { if (ncol(counts) > 2L) args$series <- "anchored"; 1 }))), NA)),
    "the extended copy is not the original (a mutant extension that changed nothing would be caught)")
# the view and the series table
tr0 <- list(counts = matrix(c(5, 2, 3, 2,  1, 0, 4, 3,  0, 3, 2, 6), 3, 4, byrow = TRUE, dimnames = list(c("a", "b", "c"), c("0", "26", "52", "78"))), days = c(0, 26, 52, 78), days_rel = c(0, 26, 52, 78), depth = 220, cutoff_day = 78, t0 = 0, dataset_id = "x")
vC <- ktrj_fit_train(tr0, "TRJ-C", "1,4")
ok(identical(vC$counts, ktrj_view(tr0, c(1L, 4L))$counts) && identical(colnames(vC$counts), c("0", "78")) && identical(rownames(vC$counts), c("a", "b", "c")) && all(rowSums(vC$counts) > 0) && identical(vC$days, c(0, 78)) &&
   identical(vC$dataset_id, "x") && identical(vC$depth, 220) && identical(vC$cutoff_day, 78), "case C's view equals columns 1 and 4 (times 0 and 78), no all-zero row; id, depth, cutoff unchanged")
tr1 <- tr0; tr1$counts[3, c(1, 4)] <- 0; vC1 <- ktrj_fit_train(tr1, "TRJ-C", "1,4")
ok(identical(rownames(vC1$counts), c("a", "b")), "a karyotype with no cell at tp1 and tp4 is dropped from case C's view, the row order is kept")
ok(identical(ktrj_fit_train(tr0, "TRJ-B-default", "1,2,3,4"), tr0) && identical(ktrj_fit_train(tr0, "TRJ-B-pairwise", "1,2,3,4"), tr0) && identical(ktrj_fit_train(tr0, "TRJ-B-state_space", "1,2,3,4"), tr0),
   "every other variant sees the data set itself, the same object")
mut(is_fail(ktrj_fit_train(tr0, "TRJ-C", "1,2")) && is_fail(ktrj_fit_train(tr0, "TRJ-B-default", "1,4")) && is_fail(ktrj_fit_train(tr0, "TRJ-B-default", "1,2,3")), "a row whose `cols` is not its variant's is a defect")
ok(identical(KTRJP$series, c(`TRJ-C` = "anchored", `TRJ-B-pairwise` = "pairwise", `TRJ-B-state_space` = "state_space", `TRJ-B-default` = "anchored", `TRJ-A-default` = "anchored")) && setequal(names(KTRJP$series), KTRJ$fit_variants), "the series of each karst variant (N 2.2)")
# what the plug-ins hand to package E's functions (the two functions are replaced by recorders for this block, then restored)
seen <- new.env()
keep_k <- get("ktrj_e2_karst", envir = globalenv()); keep_a <- get("kn_e2_run_alfak", envir = globalenv())
assign("ktrj_e2_karst", function(input, ctx, trj_series = "anchored") { seen$karst <- list(train = input$train, series = trj_series, seed = input$seed, seed_key = input$seed_key); list(status = "ok", extra = list(series = "anchored")) }, envir = globalenv())
assign("kn_e2_run_alfak", function(method, input, ctx) { seen$alfak <- list(method = method, train = input$train); list(status = "ok", extra = list()) }, envir = globalenv())
mkrow <- function(variant, cols, series = NA_character_, case = "B") data.frame(variant = variant, cols = cols, series = series, trj_case = case, stringsAsFactors = FALSE)
p_k <- kn_run2_plugin("fit", "karst"); p_d <- kn_run2_plugin("fit", "alfak-dev"); p_m <- kn_run2_plugin("fit", "alfak-main")
inp <- function(row) list(row = row, train = tr0, beta = 5e-5, seed = 11L, seed_key = "fit|x|karst|k")
r_c <- p_k$run(inp(mkrow("TRJ-C", "1,4", case = "C")), NULL)
ok(identical(seen$karst$train$counts, vC$counts) && identical(seen$karst$series, "anchored") && identical(seen$karst$seed_key, "fit|x|karst|k") && identical(r_c$extra$series, NA_character_) && identical(r_c$extra$series_e2_literal, "anchored") &&
   identical(r_c$extra$trj$cols, "1,4") && r_c$extra$trj$n_columns == 2L && identical(r_c$extra$trj$note_sha256, KTRJ$note_sha256), "TRJ-C (karst): package E's function gets the two-column view; extra$series NA (two columns), the literal kept, extra$trj says what was seen")
r_p <- p_k$run(inp(mkrow("TRJ-B-pairwise", "1,2,3,4", "pairwise")), NULL)
ok(identical(seen$karst$series, "pairwise") && identical(seen$karst$train, tr0) && identical(r_p$extra$series, "pairwise") && identical(r_p$extra$series_e2_literal, "anchored"), "TRJ-B-pairwise: the four columns, series pairwise; the literal 'anchored' of package E is kept beside the series used")
r_s <- p_k$run(inp(mkrow("TRJ-B-state_space", "1,2,3,4", "state_space")), NULL)
ok(identical(seen$karst$series, "state_space") && identical(r_s$extra$series, "state_space"), "TRJ-B-state_space: series state_space")
r_b <- p_k$run(inp(mkrow("TRJ-B-default", "1,2,3,4", "anchored")), NULL)
ok(identical(seen$karst$series, "anchored") && identical(r_b$extra$series, "anchored") && identical(seen$karst$seed, 11L), "TRJ-B-default: anchored; the seed given by the runner is passed on")
mut(is_fail(p_k$run(inp(mkrow("TRJ-B-pairwise", "1,2,3,4", "state_space")), NULL)) && is_fail(p_k$run(inp(mkrow("default", "1,2,3,4", "anchored")), NULL)), "a row whose `series` is not its variant's, or a variant the plug-in does not know, is a defect")
r_da <- p_d$run(inp(mkrow("TRJ-C", "1,4", case = "C")), NULL)
ok(identical(seen$alfak$method, "alfak-dev") && identical(seen$alfak$train$counts, vC$counts) && identical(colnames(seen$alfak$train$counts), c("0", "78")) && identical(r_da$extra$trj$cols, "1,4"), "TRJ-C (alfak-dev): package E's function gets the same view")
r_ma <- p_m$run(inp(mkrow("TRJ-B-default", "1,2,3,4", "anchored")), NULL)
ok(identical(seen$alfak$method, "alfak-main") && identical(seen$alfak$train, tr0), "TRJ-B-default (alfak-main): the data set itself")
mut(is_fail(p_d$run(inp(mkrow("TRJ-B-pairwise", "1,2,3,4", "pairwise")), NULL)), "alfak has no series variant")
assign("ktrj_e2_karst", keep_k, envir = globalenv()); assign("kn_e2_run_alfak", keep_a, envir = globalenv())
ok(identical(get("ktrj_e2_karst", envir = globalenv()), keep_k) && identical(get("kn_e2_run_alfak", envir = globalenv()), keep_a), "the recorders are removed again")

# ---- 3. synthetic worlds: populations, the writer's own draws, data sets ------------------------------------------------------------------
cat("== 3. synthetic populations and data sets made by the writer's own functions ==\n")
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
# The writer's own draw_full and draw_depth, parsed out of R/kn_dataset_task.R and evaluated with the objects they use (t, pop, D3, depths)
writer_env <- function(pop) {
  env <- new.env(parent = globalenv())
  env$t <- list(population_id = pop$row$population_id); env$pop <- pop; env$D3 <- 640L; env$depths <- depths
  ex <- parse(file.path(study, "R", "kn_dataset_task.R"))
  for (nm in c("draw_full", "draw_depth")) for (e in ex) if (is.call(e) && identical(e[[1L]], as.name("<-")) && identical(e[[2L]], as.name(nm))) assign(nm, eval(e[[3L]], env), envir = env)
  stopifnot(is.function(env$draw_full), is.function(env$draw_depth))
  env
}
# a data set as the writer assembles it (R/kn_dataset_task.R lines 90-117; the counts, status, targets and flags)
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
W1 <- mk_world(mk_pop(20261218L, 160002L, 14L, 12L))          # larger: many karyotypes; no fit is made on it
W2 <- mk_world(mk_pop(20261219L, 160001L, 4L, 0L))            # small: five karyotypes; the fits and the runners use it
ok(all(vapply(list(W1$A, W1$B, W1$E), function(d) !is.null(d$counts) && all(colSums(d$counts) == 220), NA)) && ncol(W1$E$counts) == 8L && ncol(W1$B$counts) == 4L && ncol(W1$A$counts) == 2L &&
   nrow(W1$E$counts) > nrow(W2$E$counts) && sum(rowSums(W2$B$counts) >= 10) >= 4L && !is.null(W1$A$targets[[dkey(tp_days[3])]]$d3) && sum(W1$A$targets[[dkey(tp_days[3])]]$d3) == 640 && sum(W1$B$targets[[dkey(tp_days[5])]]$d2) == 220,
   sprintf("the worlds: dsA 2, dsB 4, ds8 8 columns of 220 cells; stored 640-cell draws at tp3 (dsA) and tp5 (dsB); %d and %d karyotypes in ds8", nrow(W1$E$counts), nrow(W2$E$counts)))
# the writer's functions are the ones parsed from the file: its seed statements are in the text
wtxt <- readLines(file.path(study, "R", "kn_dataset_task.R"))
ok(any(grepl("kn_set_seed(sprintf(\"obs|%s|%s|%d\", t$population_id", wtxt, fixed = TRUE)) && any(grepl("stats::rmultinom(1L, D3, p / sum(p))", wtxt, fixed = TRUE)) && any(grepl("kn_set_seed(sprintf(\"obs_sub|%s|%s|%d\", t$population_id", wtxt, fixed = TRUE)) &&
   any(grepl("sample(rep(names(parent), parent), depth)", wtxt, fixed = TRUE)) && any(grepl("x[order(names(x))]", wtxt, fixed = TRUE)), "the writer's text holds the statements that ktrj_regen_draw copies (seed keys, rmultinom on p / sum(p), the subsample, the name order)")
# the rebuilt draw equals the writer's, day by day (the writer: its own function; the rebuild: ktrj_regen_draw with the writer's kn_set_seed)
pid1 <- W1$pop$row$population_id
same_all <- all(vapply(tp_days, function(d) {
  fw <- W1$we$draw_full(d); rb <- ktrj_regen_draw(W1$pop$snapshots[[dkey(d)]], pid1, d)
  identical(rb$draw640, fw$counts) && identical(rb$draw220, W1$we$draw_depth(fw, d, 220L))
}, NA))
ok(same_all, "ktrj_regen_draw (the writer's kn_set_seed) equals the writer's draw_full and draw_depth on all eight tp days, bit for bit (names, values, order)")
# O18: kn_set_seed pins the generator kind, so the result does not depend on the session's RNG kind
d1 <- ktrj_regen_draw(W1$pop$snapshots[[dkey(tp_days[3])]], pid1, tp_days[3])
suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rounding")); d2 <- ktrj_regen_draw(W1$pop$snapshots[[dkey(tp_days[3])]], pid1, tp_days[3]); k_after <- RNGkind()[3L]
RNGkind("Mersenne-Twister", "Inversion", "Rejection")
ok(identical(d1, d2) && identical(k_after, "Rejection"), "O18: a session with the old sample kind ('Rounding') gives the same rebuilt draw: kn_set_seed pins RNGkind(Mersenne-Twister, Inversion, Rejection)")
ok(identical(kn_seed("obs|p|30|640"), as.integer((strtoi(substr(digest::digest(enc2utf8("karst_next|obs|p|30|640"), algo = "sha256", serialize = FALSE), 1L, 4L), 16L) * 65536 + strtoi(substr(digest::digest(enc2utf8("karst_next|obs|p|30|640"), algo = "sha256", serialize = FALSE), 5L, 8L), 16L)) %% 2147483647)),
   "O18: kn_seed(key) = first 8 hex digits of SHA-256('karst_next|<key>') modulo 2^31 - 1 (no path, no R-version dependence)")

# ---- 4. item R5: passes on the writer's draws, fails on damage ----------------------------------------------------------------------------
cat("== 4. item R5 (N 5.2, 9.2) ==\n")
st_of <- function(W) list(A = .ktrj_stored_draw(W$A, tp_days[3L]), B = .ktrj_stored_draw(W$B, tp_days[5L]))
r5 <- function(W, snaps = W$pop$snapshots, pid = W$pop$row$population_id, E = W$E, A = W$A, B = W$B, stored = st_of(W), set_seed = NULL, order_fn = function(n) order(n))
  ktrj_r5(snaps, pid, T0, list(counts = E$counts, days = E$days), list(counts = A$counts, days = A$days), list(counts = B$counts, days = B$days), stored, set_seed, order_fn)
x5 <- r5(W1)
ok(ktrj_checks_pass(x5$checks) && sum(x5$checks$ok %in% TRUE) == 12L && !anyNA(x5$checks$ok) && identical(x5$checks$part[x5$checks$ok %in% TRUE][1:8], paste0("R5a_tp", 1:8)), "R5 passes on the writer's draws: parts a (8 tp days), b (tp3 of dsA, tp5 of dsB), c (dsA, dsB): 12 of 12")
ok(!is.null(.ktrj_stored_draw(W1$A, tp_days[3L])) && is.null(.ktrj_stored_draw(W1$A, tp_days[8L])), "the stored draws exist at tp3 (dsA) and tp5 (dsB) and nowhere else")
x5b <- r5(W2); ok(ktrj_checks_pass(x5b$checks) && sum(x5b$checks$ok %in% TRUE) == 12L, "R5 passes on the second world too")
E_d <- W1$E; E_d$counts[1L, 3L] <- E_d$counts[1L, 3L] + 1; E_d$counts[2L, 3L] <- E_d$counts[2L, 3L] - 1
mut(!ktrj_checks_pass(r5(W1, E = E_d)$checks) && identical(r5(W1, E = E_d)$checks$part[r5(W1, E = E_d)$checks$ok %in% FALSE], "R5a_tp3"), "R5 with one cell moved in ds8 at tp3 fails at R5a_tp3 only")
st_d <- st_of(W1); st_d$A$draw640[1L] <- st_d$A$draw640[1L] + 1
mut(identical(r5(W1, stored = st_d)$checks$part[r5(W1, stored = st_d)$checks$ok %in% FALSE], "R5b_A_tp3"), "R5 with one cell changed in the stored 640-cell draw of dsA fails at R5b_A_tp3")
A_d <- W1$A; A_d$counts[1L, 1L] <- A_d$counts[1L, 1L] + 1
mut("R5c_A" %in% r5(W1, A = A_d)$checks$part[r5(W1, A = A_d)$checks$ok %in% FALSE], "R5 with a changed dsA column fails at R5c_A")
mut(!ktrj_checks_pass(r5(W1, pid = "another_population")$checks), "R5 with another population id (another seed key) fails")
mut(!ktrj_checks_pass(r5(W1, set_seed = function(key) set.seed(1L))$checks), "R5 with another seed rule fails")
sn_sorted <- lapply(W1$pop$snapshots, function(s) s[order(names(s), method = "radix")])
mut(!ktrj_checks_pass(r5(W1, snaps = sn_sorted)$checks), "R5 with the snapshots in another name order (rmultinom runs in the order of p) fails")
mut(!ktrj_checks_pass(r5(W1, order_fn = function(n) rev(order(n)))$checks), "R5 with another order of the karyotype names (a stand-in for another collation locale) fails: the order decides which cells the 220 subsample takes (O18)")
sn_x <- W1$pop$snapshots; sn_x[[dkey(tp_days[4])]] <- NULL
mut("R5a_tp4" %in% r5(W1, snaps = sn_x)$checks$part[r5(W1, snaps = sn_x)$checks$ok %in% FALSE], "R5 with a missing snapshot where ds8 has cells fails (an extinct day is not assumed)")
E_x <- W1$E; E_x$counts <- NULL
ok(all(is.na(r5(W1, E = E_x)$checks$ok[1:8])) && ktrj_checks_pass(r5(W1, E = E_x)$checks), "ds8 without counts (an extinct tp day): part a is not applicable (NA), the rest holds")

# ---- 5. the truth step on objects --------------------------------------------------------------------------------------------------------
cat("== 5. the truth step (cases B and C), finding 8a ==\n")
pops_rows <- function(W, set = "M-G patchy", rate = "lit2", S = 160002L) {
  p <- W$pop$row
  do.call(rbind, lapply(c(W$A$dataset_id, W$B$dataset_id, W$E$dataset_id), function(id) { des <- sub("^.*__", "", id)
    data.frame(dataset_id = id, population_id = p$population_id, base_seed = S, condition_id = "MG-J3-P4-g", set = set, rate_id = rate, generator = p$generator, design_id = des, split = "development",
               cutoff_day = c(`T2-i2-d2` = cutA, `S4-d2` = cutB, `S8-d2` = tp_days[8L])[[des]], n_tp = c(`T2-i2-d2` = 2L, `S4-d2` = 4L, `S8-d2` = 8L)[[des]], beta_own = p$beta, stringsAsFactors = FALSE) }))
}
ds_rows <- rbind(pops_rows(W1, S = 160002L), pops_rows(W2, S = 160001L))
tt <- ktrj_task_tables(ds_rows, r_ids = W2$pop$row$population_id)
row1 <- tt$truth[tt$truth$population_id == pid1, ]
ok(nrow(tt$truth) == 2L && identical(row1$row_id, paste0(W1$B$dataset_id, "__trj_truth")) && row1$ds_t2 == W1$A$dataset_id && row1$ds_s8 == W1$E$dataset_id, "the truth rows come from the maker of step 2.1: one per population, row id <dsB>__trj_truth")
res1 <- ktrj_truth_step(W1$A, W1$B, W1$E, W1$pop, row1)
ok(res1$status == "ok" && res1$r2_ok && res1$r5_ok && !is.null(res1$truth$B) && !is.null(res1$truth$C) && !any(res1$checks$ok %in% FALSE) && all(c("R2", "R5") %in% res1$checks$item), sprintf("the step on the first world: status ok, %d checks, none failed, both truth objects made", nrow(res1$checks)))
tB <- res1$truth$B; tC <- res1$truth$C; nB <- tB$nodes; nC <- tC$nodes
m4 <- as.matrix(W1$B$counts)
ok(identical(tB$dataset_id, W1$B$dataset_id) && identical(tB$trj_case, "B") && identical(tC$trj_case, "C") && identical(tB$design_id, "S4-d2") && isTRUE(tB$truth_valid) && identical(tB$node_seed_key, paste0("nodes|", W1$B$dataset_id, "|trj|B")) &&
   identical(tC$node_seed_key, paste0("nodes|", W1$B$dataset_id, "|trj|C")) && identical(tB$last_training_day, tp_days[4L]) && identical(tC$last_training_day, tp_days[4L]), "the objects: dataset_id is dsB again; trj_case; the node seed keys are nodes|<dsB>|trj|B and |C; last training day tp4")
d0B <- nB[nB$distance == 0L, ]; d0C <- nC[nC$distance == 0L, ]
ok(all(d0B$count_t0 == m4[d0B$karyotype, 1L]) && all(d0B$count_t1 == rowSums(m4[d0B$karyotype, 2:4, drop = FALSE])) && setequal(d0B$karyotype, rownames(m4)) &&
   all(d0C$count_t0 == m4[d0C$karyotype, 1L]) && all(d0C$count_t1 == m4[d0C$karyotype, 4L]) && setequal(d0C$karyotype, rownames(m4)[m4[, 1L] + m4[, 4L] > 0]),
   "case B: count_t0 = tp1, count_t1 = tp2 + tp3 + tp4, distance 0 = a cell at any of the four input time points; case C: count_t0 = tp1, count_t1 = tp4 (N 7.1)")
ok(sum(nB$distance == 2L) <= KR2T$d_cap && sum(nB$distance == 2L) > 0L && !identical(sort(nB$karyotype), sort(nC$karyotype)), "the node tables of B and C differ (the sample under the two seed keys; the observed sets differ)")
# finding 8a: the tagged data-set id is used only for the node seed key and the two fields the note names
row_un <- row1; view_B <- ktrj_case_view(W1$B, "B")
tr_tag <- kn_run2_truth_object(view_B, W1$pop, ktrj_case_row(row1, "B")); tr_un <- kn_run2_truth_object(view_B, W1$pop, row_un)
tr_other <- kn_run2_truth_object(view_B, W1$pop, { z <- row1; z$dataset_id <- "an_entirely_different_id"; z })
rm_f <- function(x) { x[c("nodes", "summary", "dataset_id", "node_seed_key")] <- NULL; x }
ok(identical(tr_tag$node_seed_key, paste0("nodes|", row1$dataset_id, "|trj|B")) && identical(tr_un$node_seed_key, paste0("nodes|", row1$dataset_id)) && identical(tr_tag$dataset_id, paste0(row1$dataset_id, "|trj|B")) &&
   identical(rm_f(tr_tag), rm_f(tr_un)) && identical(rm_f(tr_tag), rm_f(tr_other)),
   "8a: with the tagged id, the untagged id or any other id the object is the same but for the node sample, its summary and the two id fields (dataset_id, node_seed_key)")
ok(identical(tr_tag$nodes[tr_tag$nodes$distance == 0L, ], tr_un$nodes[tr_un$nodes$distance == 0L, ]) && !identical(sort(tr_tag$nodes$karyotype[tr_tag$nodes$distance == 2L]), sort(tr_un$nodes$karyotype[tr_un$nodes$distance == 2L])) &&
   sum(tr_tag$nodes$distance == 2L) == KR2T$d_cap, "8a: the observed nodes are the same; the distance-2 sample (2,000 of more) differs: the id decides the node seed and nothing else")
bt <- gsub("\\s+", " ", paste(deparse(body(kn_run2_truth_object)), collapse = " "))
n_use <- lengths(regmatches(bt, gregexpr("row\\$dataset_id", bt)))
ok(n_use == 3L && grepl("seed = km_seed(paste0(\"nodes|\", row$dataset_id))", bt, fixed = TRUE) && grepl("dataset_id = row$dataset_id", bt, fixed = TRUE) && grepl("node_seed_key = paste0(\"nodes|\", row$dataset_id)", bt, fixed = TRUE),
   "8a: in the body of kn_run2_truth_object `row$dataset_id` occurs three times: the node seed, the field dataset_id, the field node_seed_key")
helpers <- c("kn_run2_stt_scoring_nodes", "kn_run2_partners", "kn_run2_viable", "kn_run2_true_rate", "kn_run2_softmax", "kn_run2_component_class", "kn_run2_patches_crossed", "km_group_of", "km_check_truth", "kn_run2_truth_summary", "km_edge_truth")
ok(all(vapply(helpers, function(f) !any(grepl("dataset_id", deparse(get(f)))), NA)), "8a: none of the functions it calls (nodes, partners, viability, rates, components, patches, group, the truth check, the summary, the edges) mentions a data-set id")
mut({ f_bad <- function(ds, pop, row) { r <- kn_run2_truth_object(ds, pop, row); r$beta_own <- r$beta_own * nchar(row$dataset_id); r }
      !identical(rm_f(f_bad(view_B, W1$pop, ktrj_case_row(row1, "B"))), rm_f(f_bad(view_B, W1$pop, row_un))) }, "a function that used the id for anything else would be caught by the comparison of 8a")
# damage: the step stops (S-T2) and writes no truth object; a data set without counts is a recorded error
A_dm <- W1$A; A_dm$counts[1L, 1L] <- A_dm$counts[1L, 1L] + 1
rd <- ktrj_truth_step(A_dm, W1$B, W1$E, W1$pop, row1)
mut(rd$status == "defect" && is.null(rd$truth) && !rd$r5_ok && grepl("stop S-T2", rd$message) && grepl("R5:R5c_A", rd$message) && !is.null(rd$r5$alt_radix) && isFALSE(rd$r5$alt_radix$pass), "a damaged dsA column: status defect, no truth object, the message names the part, the C-locale order is tried as a diagnostic (and fails too)")
pop_e <- W1$pop; pop_e$snapshots[[dkey(tp_days[3L])]] <- numeric(0)                      # the population is extinct on tp3
We <- mk_world(pop_e)
re <- ktrj_truth_step(We$A, We$B, We$E, We$pop, row1)
ok(is.null(We$B$counts) && is.null(We$E$counts) && !is.null(We$A$counts) && !We$B$scored_fit && re$status == "error" && is.null(re$truth) && grepl("unusable", re$message) && re$r5_ok && re$r2_ok && sum(is.na(re$checks$ok)) > 0L,
   "an extinct tp day (dsB and ds8 without counts): status error (a recorded outcome, as package E's truth step), no truth object; the checks that cannot run are not applicable (NA), none fails")
ok(identical(res1$r5$collation, Sys.getlocale("LC_COLLATE")) && length(res1$r5$rebuilt) == 8L && is.null(res1$r5$alt_radix) && identical(res1$r5$rebuilt[[3L]]$draw640, d1$draw640), "the R5 file's content: eight rebuilt draws, the collation locale, no alternative when R5 passed")
ok(identical(ktrj_r5_file("R", "lit2", "d"), "R/truths/trj/lit2/d__trjr5.rds") && identical(ktrj_truth_dir("R", "lit2"), "R/truths/trj/lit2") && startsWith(basename(ktrj_r5_file("R", "lit2", "dsB__x")), "dsB__x__"), "file names: under truths/trj/<rate>/, beginning with the data-set id (rule 5)")

# ---- 6. fits with the real karst library: package E's function, anchored, pairwise, state_space (O17) ----------------------------------------
cat("== 6. KARST fits on the synthetic four-time-point data set (O17) ==\n")
cnt4 <- as.matrix(W2$B$counts)
train4 <- list(dataset_id = W2$B$dataset_id, counts = cnt4, days = W2$B$days, days_rel = W2$B$days_rel, depth = 220, cutoff_day = W2$B$cutoff_day, t0 = W2$B$t0)
inp4 <- function(variant, cols, series, train = train4, case = "B") list(row = mkrow(variant, cols, series, case), train = train, beta = 5e-5, seed = 20261218L, seed_key = "fit|synthetic|karst|default")
node_pool <- unique(c(rownames(cnt4), kn_e2_neighbours(rownames(cnt4)[1:3])))[1:60]
if (have_karst) {
  t_e <- system.time(f_e <- kn_e2_run_karst(list(train = train4, beta = 5e-5, seed = 20261218L, seed_key = "fit|synthetic|karst|default"), NULL))
  f_x <- ktrj_e2_karst(list(train = train4, beta = 5e-5, seed = 20261218L, seed_key = "fit|synthetic|karst|default"), NULL, trj_series = "anchored")
  ok(f_e$status == "ok" && !is.null(f_e$map) && nrow(f_e$map) > 100L, sprintf("package E's function runs on the synthetic data set (%d map rows, %.0f s)", nrow(f_e$map), t_e[["elapsed"]]))
  ok(identical(f_e$map, f_x$map) && identical(f_e$domain, f_x$domain) && identical(f_e$convergence, f_x$convergence) && identical(f_e$extra, f_x$extra) && identical(f_e$status, f_x$status) && identical(f_e$minobs, f_x$minobs),
     "series = anchored: the extended function gives package E's output bit for bit (map, domain, convergence, extra, status, minobs)")
  ok(isTRUE(all.equal(f_e$state$fit$summary, f_x$state$fit$summary, tolerance = 0)) && identical(f_e$state$fit$diagnostics$convergence, f_x$state$fit$diagnostics$convergence), "and the stored KARST fit objects agree (summary table exact)")
  mut(!identical(f_e$extra$as_alfak_seed, kn_e2_run_karst(list(train = train4, beta = 5e-5, seed = 20261218L, seed_key = "fit|synthetic|karst|other"), NULL)$extra$as_alfak_seed), "the as_alfak seed follows the seed key (a mutant that ignored it would be caught)")
  pr_e <- kn_e2_predict_karst(f_e$state, node_pool)
  ok(is.data.frame(pr_e) && nrow(pr_e) == length(node_pool) && all(is.finite(pr_e$fitness)), "predict() on node labels works on the anchored fit")
  for (v in c("TRJ-B-pairwise", "TRJ-B-state_space")) {
    ser <- sub("^TRJ-B-", "", v)
    tt_ <- system.time(f_v <- p_k$run(inp4(v, "1,2,3,4", ser), NULL))
    pr_v <- p_k$predict(f_v$state, node_pool)
    ok(f_v$status == "ok" && !is.null(f_v$map) && nrow(f_v$map) > 100L && identical(f_v$extra$series, ser) && identical(f_v$extra$series_e2_literal, "anchored") && f_v$extra$n_map == nrow(f_v$map) && f_v$extra$map_outside_Rd == 0L &&
       all(is.finite(f_v$map$mean)) && is.logical(f_v$map$in_domain) && is.data.frame(pr_v) && identical(pr_v$karyotype, node_pool) && all(is.finite(pr_v$fitness)) && all(c("fitness", "sd", "in_domain") %in% names(pr_v)),
       sprintf("%s: runs through as_alfak and predict() on the four-time-point set (map %d rows, prediction %d nodes, %.0f s) (O17)", v, nrow(f_v$map), nrow(pr_v), tt_[["elapsed"]]))
    ok(!identical(f_v$map$mean, f_e$map$mean[match(f_v$map$k, f_e$map$k)]) || !identical(f_v$map$k, f_e$map$k), sprintf("%s: the series changes the fit (its map is not the anchored one)", v))
  }
  # TRJ-C: the plug-in's fit equals package E's function on columns 1 and 4 made by hand
  f_c <- p_k$run(inp4("TRJ-C", "1,4", NA_character_, case = "C"), NULL)
  tr_man <- train4; tr_man$counts <- cnt4[rowSums(cnt4[, c(1L, 4L)]) > 0, c(1L, 4L), drop = FALSE]; tr_man$days <- train4$days[c(1L, 4L)]
  f_cm <- kn_e2_run_karst(list(train = tr_man, beta = 5e-5, seed = 20261218L, seed_key = "fit|synthetic|karst|default"), NULL)
  ok(identical(f_c$map, f_cm$map) && identical(f_c$domain, f_cm$domain) && identical(f_c$extra$series, NA_character_) && f_c$extra$n_domain == f_cm$extra$n_domain && identical(f_c$extra$trj$days, tp_days[c(1L, 4L)]) && identical(f_c$state$fit$settings$times, f_cm$state$fit$settings$times), "TRJ-C (karst): the fit equals package E's function on columns 1 and 4 made by hand (two time points, 0 and 78 days since the first)")
} else for (m in c("package E's function and the extension", "pairwise and state_space (O17)", "TRJ-C")) skip(paste("KARST fit:", m, "(no karst library: set KN_TRJ_LIB_KARST)"))
if (have_alfak) {
  KE2$nboot_alfak <- 3L                                             # test only: the view and the call, not the bootstrap
  ra <- tryCatch(suppressWarnings(p_d$run(list(row = mkrow("TRJ-C", "1,4", case = "C"), train = train4, beta = 5e-5, seed = 7L, seed_key = "fit|synthetic|alfak-dev|TRJ-C"), list(tmp = tempfile("trjfit_")))), error = function(e) e)
  ok(!inherits(ra, "error") && ra$status == "ok" && identical(ra$extra$trj$cols, "1,4") && ra$extra$map_outside_Rd == 0L, if (inherits(ra, "error")) conditionMessage(ra) else "TRJ-C (alfak-dev, the library's alfakR): runs on the two-column view; map inside R_d of the view's counts")
  KE2$nboot_alfak <- 45L
} else skip("TRJ-C alfak-dev end to end (no alfakR with correct_efflux and landscape_data_output)")

# ---- 7. the scripts as child processes: truth step, runner ------------------------------------------------------------------------------
cat("== 7. the truth script and the runner as child processes (synthetic records) ==\n")
run2 <- file.path(tmp_out, "run2"); lab <- "t1"; trj <- file.path(run2, "trj", lab)
tdir <- file.path(tmp_out, "tables"); dir.create(tdir)
wr_rec <- function(f) writeLines(c("item\tvalue", "status\tsynthetic"), paste0(f, ".run.tsv"))
put_world <- function(W) {
  g <- W$pop$row$generator
  pf <- file.path(tmp_out, "populations", g, paste0(W$pop$row$population_id, ".rds")); dir.create(dirname(pf), recursive = TRUE, showWarnings = FALSE); saveRDS(W$pop, pf); wr_rec(pf)
  for (d in list(W$A, W$B, W$E)) { df <- file.path(tmp_out, "datasets", g, paste0(d$dataset_id, ".rds")); dir.create(dirname(df), recursive = TRUE, showWarnings = FALSE); saveRDS(d, df); wr_rec(df) }
}
put_world(W1); put_world(W2)
kn_run2_write_tsv(tt$truth, file.path(tdir, "tasks_trj_truth.tsv")); kn_run2_write_tsv(tt$fit, file.path(tdir, "tasks_trj_fit.tsv")); kn_run2_write_tsv(tt$forecast, file.path(tdir, "tasks_trj_forecast.tsv"))
libs <- c(lib_karst[nzchar(lib_karst)], lib_dev[nzchar(lib_dev)])
# a child on the Mac preloads the simulator functions (see the top) and then runs the real script with its own command line (the scripts find their folder from --file)
wrapper <- file.path(tmp_out, "wrap_child.R")
writeLines(c("script <- commandArgs(TRUE)[1L]; rest <- commandArgs(TRUE)[-1L]", "source(Sys.getenv('KN_TRJ_PRELOAD'))",
             "commandArgs <- function(trailingOnly = FALSE) if (trailingOnly) rest else c('R', paste0('--file=', script), '--args', rest)",
             "source(script)"), wrapper)
child <- function(script, table_or_args, task = NULL, env = character(0), trj_out = trj, plugins = "R/kn_trj_plugins.R", kind = NULL, method = NULL, run2_out = run2) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), paste0("RVSIM_LIB=", rvsim_v4), paste0("KN_TRJ_PRELOAD=", preload_file), paste0("KN_TRJ_SIM_CACHE=", sim_cache), paste0("KN_RUN2_OUT=", run2_out), if (!is.null(trj_out)) paste0("KN_TRJ_OUT=", trj_out),
         if (!is.null(kind)) c(paste0("KN_RUN2_PLUGINS=", plugins), paste0("KN_RUN2_KIND=", kind), paste0("KN_RUN2_METHOD=", method)), "KN_E2_TEST_ENGINE_POP=2000",
         if (length(libs)) paste0("R_LIBS=", paste(libs, collapse = ":")), env)
  a <- if (is.null(task)) table_or_args else c(file.path(tdir, table_or_args), task)
  o <- suppressWarnings(system2("Rscript", c(if (need_preload) wrapper, file.path(study, "R", script), a), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
tno <- function(tab, id) tab$task[tab$row_id == id]
listing <- function(root) sort(list.files(root, recursive = TRUE, all.files = TRUE))
trj_dir1 <- file.path(trj, "truths", "trj", "lit2")
r_t <- child("kn_trj_truth.R", "tasks_trj_truth.tsv", tno(tt$truth, paste0(W2$B$dataset_id, "__trj_truth")))
ok(r_t$status == 0L && any(grepl("trj_truth: ok", r_t$out)), sprintf("truth script, world 2: exit 0 (%s)", utils::tail(r_t$out, 1L)))
want_files <- paste0(W2$B$dataset_id, c("__trj_truth.rds", "__trj_truth.rds.run.tsv", "__trjr5.rds", "__trjtruth_B.rds", "__trjtruth_C.rds", "__trjnodes_B.tsv", "__trjnodes_C.tsv"))
ok(setequal(listing(trj), file.path("truths", "trj", "lit2", want_files)) && identical(listing(run2)[!startsWith(listing(run2), "trj/")], character(0)), "the truth script writes its seven files under <run2>/trj/<label>/truths/trj/<rate>/ and nothing else under run2")
rec_t <- readRDS(file.path(trj_dir1, paste0(W2$B$dataset_id, "__trj_truth.rds"))); r5f <- readRDS(file.path(trj_dir1, paste0(W2$B$dataset_id, "__trjr5.rds")))
tb2 <- readRDS(file.path(trj_dir1, paste0(W2$B$dataset_id, "__trjtruth_B.rds"))); nd_b <- utils::read.delim(file.path(trj_dir1, paste0(W2$B$dataset_id, "__trjnodes_B.tsv")), colClasses = "character")
res2 <- ktrj_truth_step(W2$A, W2$B, W2$E, W2$pop, tt$truth[tt$truth$population_id == W2$pop$row$population_id, ])
ok(rec_t$status == "ok" && rec_t$r5_ok && rec_t$r2_ok && identical(tb2$truth$nodes, res2$truth$B$nodes) && identical(tb2$truth$node_seed_key, paste0("nodes|", W2$B$dataset_id, "|trj|B")) && identical(nd_b$karyotype, sort(tb2$truth$nodes$karyotype)) &&
   length(r5f$rebuilt) == 8L && identical(r5f$rebuilt[[4L]]$draw220, res2$r5$rebuilt[[4L]]$draw220) && nzchar(r5f$collation), "the files hold what the step computes in process: record, truth object B, node labels, the eight rebuilt draws")
rr_ <- kn_run2_read_record(file.path(trj_dir1, paste0(W2$B$dataset_id, "__trj_truth.rds.run.tsv")))
ok(identical(kn_run2_record_value(rr_, "status"), "ok") && identical(kn_run2_record_value(rr_, "r5_pass"), "TRUE") && !is.na(kn_run2_record_value(rr_, "r5_collation")) && grepl("trjnodes_C.tsv=[0-9a-f]{64}", kn_run2_record_value(rr_, "extra_outputs")) && !is.na(kn_run2_record_value(rr_, "cmp:input_sha256:dataset_E")) &&
   !is.na(kn_run2_record_value(rr_, "summary_B:n_nodes")), "the run record: status, R5 verdict, the collation locale, the extra outputs with sha256, the inputs' hashes, the truth summaries")
r_t2 <- child("kn_trj_truth.R", "tasks_trj_truth.tsv", tno(tt$truth, paste0(W2$B$dataset_id, "__trj_truth")))
ok(r_t2$status == 0L && any(grepl("EXISTS, not rerun", r_t2$out)), "a rerun of a completed truth task says EXISTS and does not run again")
r_x1 <- child("kn_trj_truth.R", "tasks_trj_truth.tsv", tno(tt$truth, paste0(W2$B$dataset_id, "__trj_truth")), trj_out = file.path(tmp_out, "elsewhere", lab))
r_x2 <- child("kn_trj_truth.R", "tasks_trj_truth.tsv", tno(tt$truth, paste0(W2$B$dataset_id, "__trj_truth")), trj_out = file.path(run2, "trj", lab, "..", "..", "..", "x"))
r_x3 <- child("kn_trj_truth.R", "tasks_trj_truth.tsv", tno(tt$truth, paste0(W2$B$dataset_id, "__trj_truth")), trj_out = run2)
r_x4 <- child("kn_trj_truth.R", "tasks_trj_truth.tsv", tno(tt$truth, paste0(W2$B$dataset_id, "__trj_truth")), env = "KN_SUPERSEDE=1")
r_x5 <- child("kn_trj_truth.R", "tasks_trj_truth.tsv", tno(tt$truth, paste0(W2$B$dataset_id, "__trj_truth")), trj_out = file.path(run2, "trj", "a", "b"))
mut(r_x1$status != 0L && r_x2$status != 0L && r_x3$status != 0L && r_x5$status != 0L && any(grepl("KN_TRJ_OUT|component", r_x1$out)) && any(grepl("component|KN_TRJ_OUT", r_x2$out)) && !file.exists(file.path(tmp_out, "elsewhere")), "truth script: a write root outside <run2>/trj/<label>, with a .. component, the run2 folder itself, or two levels deep is refused; nothing is written elsewhere")
mut(r_x4$status != 0L && any(grepl("SUPERSEDE", r_x4$out)), "truth script: KN_SUPERSEDE=1 is refused")
# a damaged ds8 (one cell moved): the truth script stops at R5, completes its record with status defect, writes no truth object, exits 1; the rerun exits 1 again
Wd <- W1; Wd$E$counts[1L, 3L] <- Wd$E$counts[1L, 3L] + 1; Wd$E$counts[2L, 3L] <- Wd$E$counts[2L, 3L] - 1
dsd <- file.path(tmp_out, "datasets", Wd$pop$row$generator, paste0(Wd$E$dataset_id, ".rds")); saveRDS(Wd$E, dsd)
r_d <- child("kn_trj_truth.R", "tasks_trj_truth.tsv", tno(tt$truth, paste0(W1$B$dataset_id, "__trj_truth")))
rr_d <- kn_run2_read_record(file.path(trj_dir1, paste0(W1$B$dataset_id, "__trj_truth.rds.run.tsv")))
mut(r_d$status == 1L && any(grepl("stop S-T2", r_d$out)) && identical(kn_run2_record_value(rr_d, "status"), "defect") && identical(kn_run2_record_value(rr_d, "r5_pass"), "FALSE") && identical(kn_run2_record_value(rr_d, "r5_alt_radix_pass"), "FALSE") &&
    !file.exists(file.path(trj_dir1, paste0(W1$B$dataset_id, "__trjtruth_B.rds"))) && !file.exists(file.path(trj_dir1, paste0(W1$B$dataset_id, "__trjnodes_C.tsv"))) && file.exists(file.path(trj_dir1, paste0(W1$B$dataset_id, "__trjr5.rds"))),
    "truth script on a damaged ds8: R5 fails, the record is completed with status defect, no truth object or node file, the R5 file is written, exit 1")
r_d2 <- child("kn_trj_truth.R", "tasks_trj_truth.tsv", tno(tt$truth, paste0(W1$B$dataset_id, "__trj_truth")))
mut(r_d2$status == 1L && any(grepl("record says defect", r_d2$out)), "a rerun of a task whose record says defect fails again (never a quiet EXISTS)")
saveRDS(W1$E, dsd)

# the runner
if (have_karst) {
hc <- child("kn_trj_task.R", c("--code-hash", "fit", "karst", "R/kn_trj_plugins.R"), trj_out = NULL)
ok(hc$status == 0L && grepl("^[0-9a-f]{64}$", hc$out[1L]) && any(grepl("^runner [0-9a-f]{64}$", hc$out)) && any(grepl("^method [0-9a-f]{64}$", hc$out)) && any(grepl("^library [0-9a-f]{64}$", hc$out)) && any(grepl("^code_file R/kn_trj_lib.R$", hc$out)) && any(grepl("^code_file R/kn_e2_fit.R$", hc$out)),
   "--code-hash prints the combined hash, runner, method and library hashes and the code files (the TRJ library and package E's fit code among them); no root and no data needed")
hc2 <- child("kn_trj_task.R", c("--code-hash", "fit", "karst", "R/kn_trj_plugins.R"), trj_out = NULL)
hc3 <- child("kn_trj_task.R", c("--code-hash", "forecast", "karst", "R/kn_trj_plugins.R"), trj_out = NULL)
ok(identical(hc$out, hc2$out) && !identical(hc$out[1L], hc3$out[1L]), "the code hash is reproducible and differs between the fit and the forecast plug-in")
} else skip("--code-hash of the karst plug-in (no karst library)")
fid <- function(ds, m, arm, v) ktrj_fit_id(ds, m, arm, v); fcid <- function(ds, m, arm, v) ktrj_fc_id(ds, m, arm, v)
ds_b2 <- W2$B$dataset_id; ds_a2 <- W2$A$dataset_id
id_fitC <- fid(ds_b2, "karst", "default", "TRJ-C")
fit_run <- function(id, tab = "tasks_trj_fit.tsv", ...) child("kn_trj_task.R", tab, tno(tt$fit, id), kind = "fit", method = "karst", ...)
# missing node file: exit 3
nf <- file.path(trj_dir1, paste0(ds_b2, "__trjnodes_C.tsv")); invisible(file.rename(nf, paste0(nf, ".away")))
r_n <- fit_run(id_fitC); mut(r_n$status == 3L && any(grepl("node file of this fit is missing", r_n$out)), "a TRJ fit whose node file is missing: input missing, exit 3")
invisible(file.rename(paste0(nf, ".away"), nf))
tf <- tt$fit; i_c <- which(tf$row_id == id_fitC)
bad_tab <- function(mod, name) { x <- tf; mod(x) -> x; kn_run2_write_tsv(x, file.path(tdir, name)); name }
t_purpose <- bad_tab(function(x) { x$purpose[i_c] <- "OTHER"; x }, "bad_purpose.tsv"); t_var <- bad_tab(function(x) { x$variant[i_c] <- "default"; x }, "bad_variant.tsv")
t_case <- bad_tab(function(x) { x$node_case[i_c] <- "B"; x }, "bad_nodecase.tsv"); t_ds <- bad_tab(function(x) { x$dataset_id[i_c] <- ds_a2; x }, "bad_dsid.tsv")
mut(fit_run(id_fitC, t_purpose)$status == 1L && fit_run(id_fitC, t_var)$status == 1L && fit_run(id_fitC, t_case)$status == 1L && fit_run(id_fitC, t_ds)$status == 1L, "a row of another purpose, a variant outside the TRJ names, the wrong node case, or the wrong base data set is refused (exit 1)")
r_o <- fit_run(id_fitC, plugins = "R/kn_e2_plugins.R"); r_o2 <- child("kn_trj_task.R", "tasks_trj_fit.tsv", tno(tt$fit, id_fitC), kind = "fit", method = "karst", env = "KN_SUPERSEDE=1")
mut(r_o$status != 0L && any(grepl("kn_trj_plugins.R", r_o$out)) && r_o2$status != 0L && any(grepl("SUPERSEDE", r_o2$out)), "another plug-in file (package E's) is refused; KN_SUPERSEDE=1 is refused")
roots_bad <- list(file.path(tmp_out, "elsewhere2", lab), file.path(run2, "trj", lab, "..", "..", "x"), run2, file.path(run2, "trj"), file.path(run2, "trj", "a", "b"), file.path(run2, "trj", ".hidden"))
rb <- lapply(roots_bad, function(r) fit_run(id_fitC, trj_out = r))
mut(all(vapply(rb, function(z) z$status != 0L, NA)) && !file.exists(file.path(tmp_out, "elsewhere2")) && !file.exists(file.path(run2, "trj", ".hidden")) && !file.exists(file.path(run2, "x")), "the runner refuses a write root that is not exactly <run2>/trj/<label> (outside, .., run2, trj, two deep, a hidden label); nothing is written")
before <- listing(run2)
if (have_karst) {
  r_f <- fit_run(id_fitC)
  rec_c <- if (file.exists(file.path(trj, "fits", "karst", "lit2", paste0(id_fitC, ".rds")))) readRDS(file.path(trj, "fits", "karst", "lit2", paste0(id_fitC, ".rds"))) else NULL
  ok(r_f$status == 0L && !is.null(rec_c) && rec_c$status == "ok" && rec_c$variant == "TRJ-C" && rec_c$trj_case == "C" && rec_c$prediction_on == "nodes" && rec_c$seed == kn_run2_seed(paste0("fit|", ds_b2, "|karst|TRJ-C")) && identical(rec_c$extra$trj$cols, "1,4") &&
     setequal(rec_c$prediction$karyotype, utils::read.delim(nf, colClasses = "character")$karyotype), sprintf("fit TRJ-C (karst) through the runner: exit 0, a TRJ record under the label, prediction on case C's node file, its own seed key (%s)", utils::tail(r_f$out, 1L)))
  tr_in <- list(dataset_id = ds_b2, counts = as.matrix(W2$B$counts), days = W2$B$days, days_rel = W2$B$days_rel, depth = 220, cutoff_day = W2$B$cutoff_day, t0 = W2$B$t0)
  f_ref <- p_k$run(list(row = tt$fit[i_c, ], train = tr_in, beta = tt$fit$beta_fit[i_c], seed = kn_run2_seed(tt$fit$seed_key[i_c]), seed_key = tt$fit$seed_key[i_c]), NULL)
  ok(!is.null(rec_c) && identical(rec_c$map, f_ref$map) && identical(rec_c$domain, f_ref$domain), "the runner's fit equals the plug-in's in process (same seed from the row's seed key): map and domain bit for bit")
  new <- setdiff(listing(run2), before)
  ok(length(new) > 0L && all(startsWith(new, paste0("trj/", lab, "/fits/karst/lit2/"))) && identical(setdiff(before, listing(run2)), character(0)), "every file the fit wrote lies under <run2>/trj/<label>/fits/...; package E's folders are untouched")
  r_f2 <- fit_run(id_fitC); ok(r_f2$status == 0L && any(grepl("EXISTS, not rerun", r_f2$out)), "a rerun of the completed fit says EXISTS")
  # forecast rows: horizons from the row; fit in the TRJ root (TRJ-C) and in package E's root (TRJ-B)
  tfc <- tt$forecast
  fc_run <- function(id, meth, tab = "tasks_trj_forecast.tsv", ...) child("kn_trj_task.R", tab, tno(tfc, id), kind = "forecast", method = meth, ...)
  id_fcC <- fcid(ds_b2, "karst", "default", "TRJ-C")
  r_c <- fc_run(id_fcC, "karst")
  rec_fc <- if (file.exists(file.path(trj, "forecasts", "karst", "lit2", paste0(id_fcC, ".rds")))) readRDS(file.path(trj, "forecasts", "karst", "lit2", paste0(id_fcC, ".rds"))) else NULL
  ok(r_c$status == 0L && !is.null(rec_fc) && identical(names(rec_fc$status), c("26", "52", "78", "104")) && identical(rec_fc$engine$settings$abm_pop_size, 2000) && identical(rec_fc$fit_ids$fit_id, id_fitC) && rec_fc$trj_case == "C" &&
     identical(rec_fc$seed_keys, kn_run2_fc_seed_keys(ds_b2)), sprintf("forecast TRJ-C (karst) reads its fit from the TRJ root: horizons 26, 52, 78, 104 from the row, five replicates seeded E1|forecast_abm|<dsB>|i (%s)", utils::tail(r_c$out, 1L)))
  ok(identical(rec_fc$engine$abm_seeds, as.integer(kn_run2_seed(kn_run2_fc_seed_keys(ds_b2)) %% 2147483646L + 1L)) && length(rec_fc$replicates) == 5L && identical(names(rec_fc$replicates[[1L]]), c("26", "52", "78", "104")), "the replicate seeds are package E's formula on the base data set's keys; one entry per replicate and per horizon of the row")
  new2 <- setdiff(listing(run2), before)
  ok(all(startsWith(new2, paste0("trj/", lab, "/"))), "the forecast also wrote under the TRJ root only")
  # TRJ-B with the fit in package E's root: a stored fit record is put there (a copy of the TRJ-C record under package E's id)
  id_fitE <- fid(ds_b2, "karst", "default", "default"); id_fcB <- fcid(ds_b2, "karst", "default", "TRJ-B")
  ok(identical(tfc$fit_ids[tfc$row_id == id_fcB], id_fitE) && identical(tfc$fit_root[tfc$row_id == id_fcB], "E"), "the table's TRJ-B row names package E's default fit and fit_root E")
  e_fit <- file.path(run2, "fits", "karst", "lit2", paste0(id_fitE, ".rds")); dir.create(dirname(e_fit), recursive = TRUE, showWarnings = FALSE)
  r_e0 <- fc_run(id_fcB, "karst"); mut(r_e0$status == 3L && any(grepl("fit record is missing", r_e0$out)), "a forecast whose fit record is missing: input missing, exit 3")
  e_rec <- rec_c; e_rec$fit_id <- id_fitE; e_rec$row_id <- id_fitE; e_rec$variant <- "default"; saveRDS(e_rec, e_fit); wr_rec(e_fit)
  snap <- listing(run2)
  r_e <- fc_run(id_fcB, "karst")
  rec_e <- if (file.exists(file.path(trj, "forecasts", "karst", "lit2", paste0(id_fcB, ".rds")))) readRDS(file.path(trj, "forecasts", "karst", "lit2", paste0(id_fcB, ".rds"))) else NULL
  inp_e <- kn_run2_record_value(kn_run2_read_record(file.path(trj, "forecasts", "karst", "lit2", paste0(id_fcB, ".rds.run.tsv"))), paste0("cmp:input_sha256:fit:", id_fitE))
  ok(r_e$status == 0L && !is.null(rec_e) && identical(names(rec_e$status), c("26", "52", "78", "104")) && identical(inp_e, digest::digest(file = e_fit, algo = "sha256")) && all(startsWith(setdiff(listing(run2), snap), paste0("trj/", lab, "/"))),
     "forecast TRJ-B reads package E's fit record (its sha256 is an input of the record) and writes under the TRJ root only")
  # a fit with status error in package E's root: every horizon of the row says so (the row's names, not 11, 26, 70)
  e_bad <- list(status = "error", message = "synthetic failure", variant = "default", method = "alfak-dev"); id_fitD <- fid(ds_b2, "alfak-dev", "default", "default"); id_fcD <- fcid(ds_b2, "alfak-dev", "default", "TRJ-B")
  e_f2 <- file.path(run2, "fits", "alfak-dev", "lit2", paste0(id_fitD, ".rds")); dir.create(dirname(e_f2), recursive = TRUE, showWarnings = FALSE); saveRDS(e_bad, e_f2); wr_rec(e_f2)
  r_b <- fc_run(id_fcD, "alfak-dev")
  rec_b <- if (file.exists(file.path(trj, "forecasts", "alfak-dev", "lit2", paste0(id_fcD, ".rds")))) readRDS(file.path(trj, "forecasts", "alfak-dev", "lit2", paste0(id_fcD, ".rds"))) else NULL
  ok(r_b$status == 0L && !is.null(rec_b) && identical(names(rec_b$status), c("26", "52", "78", "104")) && all(rec_b$status == "fit failed: synthetic failure") && identical(rec_b$run_status, "error") && is.null(rec_b$q),
     "a forecast whose fit failed: the runner's own rule with the row's four horizon names (item 11)")
  # the reference: TRJ-BC with the simulators in the child (needs the population)
  id_fcN <- fcid(ds_b2, "ref_neutral", "default", "TRJ-BC")
  r_nn <- fc_run(id_fcN, "ref_neutral")
  rec_n <- if (file.exists(file.path(trj, "forecasts", "ref_neutral", "lit2", paste0(id_fcN, ".rds")))) readRDS(file.path(trj, "forecasts", "ref_neutral", "lit2", paste0(id_fcN, ".rds"))) else NULL
  ok(r_nn$status == 0L && !is.null(rec_n) && identical(names(rec_n$status), c("26", "52", "78", "104")) && isTRUE(rec_n$truth_read),
     sprintf("ref_neutral TRJ-BC on dsB with the four horizons (%s)", utils::tail(r_nn$out, 1L)))
} else skip("runner: fit TRJ-C and the forecast rows (no karst library)")
# horizons: the row's, checked against the variant's
tfc <- tt$forecast; id_x <- fcid(ds_b2, "karst", "default", "TRJ-C"); ix <- which(tfc$row_id == id_x)
t_hz <- { x <- tfc; x$horizons[ix] <- "11;26;70"; kn_run2_write_tsv(x, file.path(tdir, "bad_hz.tsv")); "bad_hz.tsv" }
t_fr <- { x <- tfc; x$fit_root[ix] <- NA; kn_run2_write_tsv(x, file.path(tdir, "bad_fr.tsv")); "bad_fr.tsv" }
mut(child("kn_trj_task.R", t_hz, tno(tfc, id_x), kind = "forecast", method = "karst")$status == 1L && child("kn_trj_task.R", t_fr, tno(tfc, id_x), kind = "forecast", method = "karst")$status == 1L, "a forecast row whose horizons are not its variant's (package E's 11, 26, 70), or whose fit_root is missing, is refused (exit 1)")
# a stub plug-in file named kn_trj_plugins.R: ctx$trj_dataset, the status names, extra outputs
stub_dir <- file.path(tmp_out, "stub"); dir.create(stub_dir)
writeLines(c(
  "mk <- function(mode) list(name = \"karst\", kind = \"forecast\", needs_truth = TRUE, packages = character(0), variants = KTRJ$fc_variants, code_files = character(0),",
  "  run = function(input, ctx) {",
  "    hz <- as.character(input$horizons)",
  "    d <- ctx$trj_dataset(input$row$ds_s8)",
  "    if (mode == \"other\") ctx$trj_dataset(\"not_a_data_set_of_this_population\")",
  "    nm <- if (mode == \"names\") c(\"11\", \"26\", \"70\") else hz",
  "    ex <- if (mode == \"extra\") list(trj_targets = list(ncol = ncol(d$counts), days = input$horizons)) else if (mode == \"badname\") list(`a/b` = 1) else NULL",
  "    list(map = NULL, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL, status = stats::setNames(rep(\"ok\", length(nm)), nm), extra = list(ncol = ncol(d$counts)), extra_outputs = ex)",
  "  })",
  "kn_run2_register(mk(Sys.getenv(\"STUB_MODE\")))"), file.path(stub_dir, "kn_trj_plugins.R"))
id_ref <- fcid(ds_b2, "ref_neutral", "default", "TRJ-BC")
tfc_nofit <- tfc; tfc_nofit$fit_ids[tfc_nofit$row_id == fcid(ds_b2, "karst", "default", "TRJ-B")] <- ""; kn_run2_write_tsv(tfc_nofit, file.path(tdir, "stub_fc.tsv"))
stub_run <- function(mode, lab2) child("kn_trj_task.R", "stub_fc.tsv", tno(tfc, fcid(ds_b2, "karst", "default", "TRJ-B")), kind = "forecast", method = "karst", plugins = file.path(stub_dir, "kn_trj_plugins.R"),
                                       env = paste0("STUB_MODE=", mode), trj_out = file.path(run2, "trj", lab2))
b_stub <- listing(run2)
s1 <- stub_run("extra", "s1")
rs1 <- file.path(run2, "trj", "s1", "forecasts", "karst", "lit2", paste0(fcid(ds_b2, "karst", "default", "TRJ-B"), ".rds"))
ex_f <- file.path(run2, "trj", "s1", "forecasts", "karst", "lit2", paste0(ds_b2, "__trj_targets.rds"))
ok(s1$status == 0L && file.exists(rs1) && file.exists(ex_f) && readRDS(ex_f)$ncol == 8L && identical(readRDS(ex_f)$days, c(26, 52, 78, 104)) && all(startsWith(setdiff(listing(run2), b_stub), "trj/s1/")) &&
   grepl(paste0(W2$E$dataset_id, "=[0-9a-f]{64}"), kn_run2_record_value(kn_run2_read_record(paste0(rs1, ".run.tsv")), "trj_inputs")) &&
   grepl(paste0(ds_b2, "__trj_targets.rds=[0-9a-f]{64}"), kn_run2_record_value(kn_run2_read_record(paste0(rs1, ".run.tsv")), "extra_outputs")),
   "ctx$trj_dataset(<the population's ds8>) reads the other data set through the guarded reader (8 columns); an extra output <dsB>__trj_targets.rds is written beside the record and listed with its sha256; the record names the data set it read, with its sha256; every file lies under the label")
s2 <- stub_run("other", "s2"); mut(s2$status == 1L && any(grepl("not a data set of this population", s2$out)), "ctx$trj_dataset of an id that is not one of the population's three data sets is refused (exit 1)")
s3 <- stub_run("names", "s3"); mut(s3$status == 1L && any(grepl("not the row's horizons", s3$out)), "a plug-in result whose status names are not the row's horizons is a defect (exit 1)")
s4 <- stub_run("badname", "s4"); mut(s4$status == 1L && any(grepl("bad extra output name", s4$out)), "an extra output with a bad name is refused (exit 1)")

cat(sprintf("\n%d passed, %d failed, %d skipped (%d of the passed are mutation tests: the mutant was caught)\n", n_ok, fails, n_skip, n_mut))
if (fails > 0L) quit(status = 1L)
