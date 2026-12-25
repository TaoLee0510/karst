# L2D-M1 score fix3 (step M1.13d, Ver4 set): the Ver3 set (unchanged) pointed at R/kn_l2d_m1_score_Ver4.R, plus tests at the end of part 10 that the new tables (per-unit forecast table, per-base-seed s_b, bootstrap settings, Q3/Q4 unit differences)
# rebuild the outcome rows exactly on the synthetic round, and that Ver4 changes no computation (its outcomes and C1-C5 are identical to Ver3's).
# L2D-M1 score fix2 (step M1.13d, brief L2D_M1.13d): the Ver3 set. It is the Ver2 set (unchanged) pointed at R/kn_l2d_m1_score_Ver4.R, with (a) the truth stubs of the collector in the REAL nested shape of the truth record
# (status, truth = list(truth_valid, scored_fit, ...); and a NULL truth with status error), and (b) a new part 10: the scorer on records of the real shape through `collect` and `analyse` on a synthetic round of 12 base seeds
# (n_base > 0 for the read cells, the two STOPs, fits without a map, runs with no start cell, a fit in error, read-outs missing, nothing of the truth object but the two flags printed or kept). No split guard is called on the
# study's design tables: the collector takes its records through a stub `io`; part 9 starts the guard on a synthetic table in the scratch folder only (as in Ver2).
# Tests of the fix round L2D_M1.7_fix of step M1.7 of line L2d (the Ver2 set; test_kn_l2d_m1_c.R tests the first set and is unchanged)
# Tests of step M1.7 of line L2d (stage M1, a missegregation rate per chromosome): the engine patch (route E-b), the forecast task, the nine gates, the scorer and the
# HPC scripts (design/D2d_RATE_M1_r2.md, sha256 efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c, sections 3.7, 3.8, 4, 6, 7, 8, 9, 11).
#   Rscript R/tests/test_kn_l2d_m1_c_Ver4.R        (KN_L2D_M1C_PARTS=1,2,... selects parts; default all, part 10 included)
# SYNTHETIC fixtures only: toy count tables, toy maps, a toy landscape, made-up records. No population, data set, fit, forecast or design table with a `split` column is read and
# the split guard is not started (nothing here reads one); the only files read from the study are the frozen tables, code files, the public alfakR source (scratch clone) and
# the simulators' sources. Scratch under results_local/l2d_m1_dev/ (builds of alfakR f93b2d2 as it is and with the patch, the karst libraries of step M1.5, an rvsim library of
# step M1.6). One R process at a time: child R processes (one library each) run one after the other.
#
# Parts: 1 the patch (applies to the public source, four files, old path draw for draw, new path, validation); 2 gate 8a on the test export (and a wrong sampler fails);
# 3 gate 9 and gate 2 (and their negative controls); 4 gates 1, 3, 7 across two sessions (toy fit, toy map); 5 gate 8b judge, gate 4 and the pure parts of gates 5 and 6;
# 6 the forecast plug-ins (rows, rules, refusals); 7 the scorer on synthetic records; 8 the HPC scripts (syntax and rules); 9 static guard check and hashes.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
dev <- file.path(study, "results_local", "l2d_m1_dev")
scratch <- file.path(dev, "test_c_scratch"); dir.create(scratch, recursive = TRUE, showWarnings = FALSE)
parts <- as.integer(strsplit(Sys.getenv("KN_L2D_M1C_PARTS", "1,2,3,4,5,6,7,8,9,10"), ",", fixed = TRUE)[[1L]])
lib_rate <- Sys.getenv("KN_L2D_RATE_LIB", file.path(dev, "lib")); lib_rate_base <- Sys.getenv("KN_L2D_RATE_BASE_LIB", file.path(dev, "lib_base"))
lib_eng <- Sys.getenv("KN_L2D_ENGINE_LIB", file.path(dev, "alf_lib_patched2")); lib_eng_base <- Sys.getenv("KN_L2D_ENGINE_BASE_LIB", file.path(dev, "alf_lib_base"))
lib_rvsim <- Sys.getenv("KN_L2D_M1B_RVSIM_LIB", file.path(dev, "lib_rvsim"))
Sys.setenv(KN_STUDY = study, KN_L2D_TEST = "1")
suppressPackageStartupMessages(library(digest))
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
err_class <- function(expr) tryCatch({ expr; character(0) }, error = function(e) class(e))
has_err <- function(expr) length(err_class(expr)) > 0L
rscript <- file.path(R.home("bin"), "Rscript")
sha <- function(f) digest::digest(file = f, algo = "sha256")
# one child R process (one library at a time): `code` is the script text; `libs` the R_LIBS; returns list(status, out)
child <- function(code, libs, args = character(0), env = character(0)) {
  f <- tempfile("child_", scratch, fileext = ".R"); writeLines(code, f)
  out <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(f), args), env = c(paste0("R_LIBS=", paste(libs, collapse = ":")), paste0("KN_STUDY=", study), "KN_L2D_TEST=1", env), stdout = TRUE, stderr = TRUE))
  list(status = attr(out, "status") %||% 0L, out = out)
}
`%||%` <- function(a, b) if (is.null(a)) b else a
need <- function(d) { if (!dir.exists(d)) stop("a library is missing (build it first, see the log): ", d, call. = FALSE); invisible(d) }
need(lib_rate); need(lib_rate_base); need(lib_eng); need(lib_eng_base)
src <- file.path(dev, "alfakR_src")
stopifnot(identical(system2("git", c("-C", shQuote(src), "rev-parse", "HEAD"), stdout = TRUE), "f93b2d28550d8a39a9cfff22edf53cf4a50c875a"))
patch_file <- file.path(study, "R", "kn_l2d_m1_engine_Ver2.patch")
last_ok_ <- function(r) identical(tail(r$out, 1L), "done")

# ---- 1. the patch --------------------------------------------------------------------------------------------------------------------------------------------
if (1L %in% parts) {
cat("== 1. the engine patch ==\n")
tree <- file.path(scratch, "tree"); unlink(tree, recursive = TRUE); dir.create(tree)
system2("bash", c("-c", shQuote(sprintf("git -C %s archive --format=tar f93b2d2 | tar -x -C %s", src, tree))))
before <- vapply(list.files(tree, recursive = TRUE), function(f) sha(file.path(tree, f)), "")
st <- system2("bash", c("-c", shQuote(sprintf("cd %s && patch -p1 --batch < %s", tree, patch_file))), stdout = TRUE, stderr = TRUE)
ok(is.null(attr(st, "status")), "the patch applies to the public source at f93b2d2 (git archive) with `patch -p1`")
after <- vapply(list.files(tree, recursive = TRUE), function(f) sha(file.path(tree, f)), "")
changed <- names(after)[!(names(after) %in% names(before)) | after != before[names(after)]]
ok(setequal(changed, c("R/RcppExports.R", "R/prediction_functions.R", "src/RcppExports.cpp", "src/abm_core.cpp")) && length(changed) == 4L, "exactly four files change: the two generated Rcpp files, prediction_functions.R and abm_core.cpp")
hdr <- grep("^\\+\\+\\+ ", readLines(patch_file), value = TRUE)
ok(setequal(sub("^\\+\\+\\+ b/", "", hdr), changed), "the patch's own file list is the same four files")
pl <- readLines(patch_file)
rm_core <- pl[grepl("^-", pl) & !grepl("^---", pl)]
ok(any(grepl("division_error_count_dist", rm_core)) && sum(grepl("division_error_count_dist", rm_core)) == 2L, "the old inline draw is the one change of the old path's text (E5): its lines are moved into draw_error_count_scalar")
# the patched source builds into the same tree as the test library: compare with a fresh `Rcpp::compileAttributes` result (the generated files are what the compiler tool makes)
gen <- child(sprintf('Rcpp::compileAttributes("%s"); cat("done\\n")', tree), .libPaths())
ok(identical(tail(gen$out, 1L), "done") && identical(sha(file.path(tree, "src", "RcppExports.cpp")), after[["src/RcppExports.cpp"]]) && identical(sha(file.path(tree, "R", "RcppExports.R")), after[["R/RcppExports.R"]]),
   "the generated files in the patch are what Rcpp::compileAttributes makes from the patched C++ (rerun gives the same bytes)")
ok(file.exists(file.path(lib_eng, "alfakR", "R", "alfakR.rdb")) && file.exists(file.path(lib_eng_base, "alfakR", "R", "alfakR.rdb")), "the two alfakR builds (f93b2d2 as it is; with the patch) are installed in scratch with the same flags")
# a toy landscape on 22 chromosomes and the same call in both libraries: the old path draw for draw
toy <- '
.libPaths(c(Sys.getenv("R_LIBS"), .libPaths())); suppressPackageStartupMessages(library(alfakR))
dip <- rep(2L, 22); k0 <- paste(dip, collapse = ".")
nb <- c(); for (c in c(1, 2, 5, 21)) for (d in c(-1, 1)) { v <- dip; v[c] <- v[c] + d; nb <- c(nb, paste(v, collapse = ".")) }
ls <- data.frame(k = c(k0, nb), mean = c(0.5, 0.5, 0.52, 0.48, 0.5, 0.51, 0.49, 0.5, 0.2), stringsAsFactors = FALSE)
x0 <- setNames(c(1, rep(0, 8)), ls$k)
run <- function(p, seed, pop = 4000, mx = 40000, extra = list()) do.call(predict_evo, c(list(ls, p, c(0, 11, 26), x0, prediction_type = "ABM", abm_pop_size = pop, abm_max_pop = mx, abm_delta_t = 0.1,
         abm_culling_survival = 0.1, abm_record_interval = 10, abm_seed = seed), extra))
res <- list()
for (s in c(1, 7, 99)) for (p in c(0, 5e-5, 0.01, 0.2)) res[[paste(s, p)]] <- tryCatch(suppressMessages(run(p, s)), error = function(e) conditionMessage(e))   # a run that dies stops with a message, in both builds
res$extinct <- tryCatch(suppressMessages(run(0.01, 5, pop = 50, mx = 40000)), error = function(e) conditionMessage(e))   # the original stops with a message when every cell is gone
res$culled <- tryCatch(suppressMessages(run(0.01, 3, pop = 20000, mx = 30000)), error = function(e) conditionMessage(e))
saveRDS(res, commandArgs(TRUE)[1L]); cat("done\\n")'
r1 <- child(toy, lib_eng_base, file.path(scratch, "old_base.rds")); r2 <- child(toy, lib_eng, file.path(scratch, "old_patched.rds"))
ok(identical(tail(r1$out, 1L), "done") && identical(tail(r2$out, 1L), "done"), "the toy forecasts ran in both libraries")
a <- readRDS(file.path(scratch, "old_base.rds")); b <- readRDS(file.path(scratch, "old_patched.rds"))
ok(all(vapply(names(a), function(n) { x <- b[[n]]; if (is.data.frame(x)) attr(x, "misseg_path") <- NULL; identical(a[[n]], x) }, NA)), sprintf("OLD PATH, draw for draw: %d forecasts (3 seeds x rates 0, 5e-5, 0.01, 0.2; an extinct run; a culled run) are identical to the unpatched library's (the new attribute removed)", length(a)))
ok(all(vapply(b[vapply(b, is.data.frame, NA)], function(x) identical(attr(x, "misseg_path"), "scalar"), NA)), "every old-path result carries misseg_path = scalar")
ok(is.null(attr(a[[1L]], "misseg_path")), "the unpatched library carries no such attribute")
# the new path and the validation
chk <- '
.libPaths(c(Sys.getenv("R_LIBS"), .libPaths())); suppressPackageStartupMessages(library(alfakR))
dip <- rep(2L, 22); k0 <- paste(dip, collapse = "."); nb <- c(); for (c in c(1, 2)) for (d in c(-1, 1)) { v <- dip; v[c] <- v[c] + d; nb <- c(nb, paste(v, collapse = ".")) }
ls <- data.frame(k = c(k0, nb), mean = c(0.5, 0.5, 0.5, 0.5, 0.5), stringsAsFactors = FALSE); x0 <- setNames(c(1, 0, 0, 0, 0), ls$k)
f <- function(...) suppressMessages(predict_evo(ls, 0.01, c(0, 20), x0, prediction_type = "ABM", abm_pop_size = 4000, abm_max_pop = 40000, abm_delta_t = 0.1, abm_culling_survival = 0.1, abm_record_interval = 10, abm_seed = 4, ...))
msg <- function(e) tryCatch({ e; "no error" }, error = function(z) conditionMessage(z))
o <- list(chr = f(p_chr = rep(0.01, 22)), chr2 = f(p_chr = rep(0.01, 22)), skew = f(p_chr = c(0.2, rep(0.0001, 21))), scalar = f(),
          e21 = msg(f(p_chr = rep(0.01, 21))), e1 = msg(f(p_chr = c(1, rep(0.01, 21)))), eneg = msg(f(p_chr = c(-0.1, rep(0.01, 21)))), ena = msg(f(p_chr = c(NA, rep(0.01, 21)))), echar = msg(f(p_chr = "a")),
          eode = msg(predict_evo(ls, 0.01, c(0, 20), x0, prediction_type = "ODE", p_chr = rep(0.01, 22))),
          zero = f(p_chr = rep(0, 22)), scal0 = suppressMessages(predict_evo(ls, 0, c(0, 20), x0, prediction_type = "ABM", abm_pop_size = 4000, abm_max_pop = 40000, abm_delta_t = 0.1, abm_culling_survival = 0.1, abm_record_interval = 10, abm_seed = 4)),
          marker = alfakR:::kn_l2d_engine_patch)
saveRDS(o, commandArgs(TRUE)[1L]); cat("done\\n")'
r3 <- child(chk, lib_eng, file.path(scratch, "new_path.rds")); o <- readRDS(file.path(scratch, "new_path.rds"))
ok(identical(attr(o$chr, "misseg_path"), "chr") && identical(attr(o$scalar, "misseg_path"), "scalar"), "p_chr = 22 equal rates runs the chr sampler (misseg_path chr); no argument runs the scalar one")
ok(identical(o$chr, o$chr2), "the new path is reproducible (same seed, same result)")
ok(!identical(unname(as.matrix(o$chr[, -1])), unname(as.matrix(o$scalar[, -1]))), "the new path under 22 equal rates is not routed to the old code (other draws)")
ok(sum(o$skew[2L, 3:4]) > 10 * max(sum(o$skew[2L, 5:6]), 1e-9), "a rate on one chromosome only moves cells on that chromosome (the neighbours on chromosome 1 appear, those on chromosome 2 hardly)")
ok(isTRUE(grepl("one value per chromosome type", o$e21)) && isTRUE(grepl("p_chr", o$e1)) && isTRUE(grepl("p_chr", o$eneg)) && isTRUE(grepl("p_chr", o$ena)) && isTRUE(grepl("p_chr", o$echar)), "wrong p_chr (21 values, 1, negative, NA, text) is refused with a message")
ok(isTRUE(grepl("ABM", o$eode)), "p_chr with the ODE type stops")
ok(identical(unname(as.matrix(o$zero)), unname(as.matrix(o$scal0))), "all-zero rates on the chr path consume the same draws as the scalar path at 0 (identical forecasts)")
ok(identical(o$marker, "D2d_RATE_M1_r2 engine2"), "the marker object has the value the wrapper expects")
# audit finding 3: the R default of beta_chr evaluates, and the exported run_abm_simulation_grf (which does not pass the argument) runs and equals the unpatched build's
grf <- '
.libPaths(c(Sys.getenv("R_LIBS"), .libPaths())); suppressPackageStartupMessages(library(alfakR))
d <- tryCatch(eval(formals(alfakR:::run_karyotype_abm)$beta_chr), error = function(e) "ERROR")
r <- run_abm_simulation_grf(matrix(2, 1, 4), 1, 0.01, c(0, 5), c(`2.2.2.2` = 1), abm_pop_size = 1000, abm_max_pop = 1e5, abm_seed = 3)
saveRDS(list(d = d, r = r), commandArgs(TRUE)[1L]); cat("done\\n")'
g1 <- child(grf, lib_eng, file.path(scratch, "grf_new.rds")); g2 <- child(grf, lib_eng_base, file.path(scratch, "grf_old.rds"))
gn <- readRDS(file.path(scratch, "grf_new.rds")); go <- readRDS(file.path(scratch, "grf_old.rds"))
ok(last_ok_(g1) && identical(gn$d, numeric(0)), "finding 3: the R default of beta_chr in the generated file evaluates (an empty numeric vector)")
ok(identical(gn$r, go$r), "finding 3: run_abm_simulation_grf (exported; no beta_chr argument) runs in the engine library and gives the unpatched library's result")
ok(!grepl("numericVector\\(0\\)", paste(readLines(patch_file), collapse = "\n")), "the patch holds no numericVector(0) default")
}

# ---- 2. gate 8a: one division against the closed form ---------------------------------------------------------------------------------------------------------
if (2L %in% parts) {
cat("== 2. gate 8a on the test export ==\n")
g8 <- '
.libPaths(c(Sys.getenv("R_LIBS"), .libPaths())); suppressPackageStartupMessages({ library(alfakR); library(karst); library(digest) })
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_run2_lib.R")); source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_m1_engine_Ver2.R")); source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_m1_gates_Ver2.R"))
mode <- commandArgs(TRUE)[1L]; n <- as.numeric(commandArgs(TRUE)[2L]); KL2DG$g8a$n <- n
w <- list(wuni = kn_l2d_rate_weights("wuni"), wlen = kn_l2d_rate_weights("wlen"))
fn_new <- function(k, rates, seed) alfakR:::kn_division_outcomes(as.integer(strsplit(k, ".", fixed = TRUE)[[1L]]), mean(rates), as.numeric(rates), n, as.integer(seed))
fn_old <- function(k, beta, seed) alfakR:::kn_division_outcomes(as.integer(strsplit(k, ".", fixed = TRUE)[[1L]]), beta, numeric(0), n, as.integer(seed))
if (mode == "wrong") fn_new <- function(k, rates, seed) alfakR:::kn_division_outcomes(as.integer(strsplit(k, ".", fixed = TRUE)[[1L]]), 0.01, rep(0.01, 22), n, as.integer(seed))   # equal rates in place of wlen
if (mode == "oldscalar") fn_new <- fn_old_as_new <- function(k, rates, seed) alfakR:::kn_division_outcomes(as.integer(strsplit(k, ".", fixed = TRUE)[[1L]]), 0.01, numeric(0), n, as.integer(seed))
t0 <- proc.time()[[3L]]; r <- kn_l2d_g8a_run(fn_new, fn_old, w)
saveRDS(r[c("pass", "why", "n_cases", "n_repeated", "min_p", "max_abs_z_joint")], commandArgs(TRUE)[3L]); saveRDS(r$cases, paste0(commandArgs(TRUE)[3L], ".cases")); cat(sprintf("seconds %.0f\\ndone\\n", proc.time()[[3L]] - t0))'
r <- child(g8, c(lib_eng, lib_rate_base), c("good", "1000000", file.path(scratch, "g8a_good.rds"))); cat("   ", tail(r$out, 2L)[1L], "\n")
ok(identical(tail(r$out, 1L), "done"), "gate 8a ran at 1,000,000 divisions per setting (nine settings)")
g <- readRDS(file.path(scratch, "g8a_good.rds")); cs <- readRDS(file.path(scratch, "g8a_good.rds.cases"))
ok(isTRUE(g$pass) && g$n_cases == 198L, sprintf("gate 8a passes: 198 cases (132 new-sampler cases, 66 old-sampler cases); %d case(s) repeated with the second seed; smallest final p %.4f; largest |z| of the joint check %.2f", g$n_repeated, g$min_p, g$max_abs_z_joint))
ok(sum(startsWith(cs$setting, "new-")) == 132L && sum(cs$setting == "old") == 66L, "the cases are 3 karyotypes x 2 rules x 22 chromosomes and 3 x 22")
r <- child(g8, c(lib_eng, lib_rate_base), c("wrong", "1000000", file.path(scratch, "g8a_wrong.rds")))
w <- readRDS(file.path(scratch, "g8a_wrong.rds"))
ok(!isTRUE(w$pass) && grepl("below p = 0.001", w$why), "NEGATIVE CONTROL: equal rates in place of wlen fail gate 8a (power: a wrong weight is seen)")
r <- child(g8, c(lib_eng, lib_rate_base), c("oldscalar", "1000000", file.path(scratch, "g8a_oldscalar.rds")))
w <- readRDS(file.path(scratch, "g8a_oldscalar.rds"))
ok(!isTRUE(w$pass) && grepl("misseg_path", w$why), "NEGATIVE CONTROL: weights 1 routed to the old code fail (misseg_path is not chr)")
# pooling rule: cells with expected below 5 are pooled from the tail toward 0, never with d = 0
src_env <- new.env(); sys.source(file.path(study, "R", "kn_l2d_m1_gates_Ver2.R"), src_env, keep.source = FALSE)
pl <- src_env$kn_l2d_g8a_pool(-3:3, c(1, 2, 80, 9000, 90, 3, 0), c(0.5, 2.5, 85, 9000, 85, 2.5, 0.4))
ok(nrow(pl) == 3L && pl[nrow(pl), "e"] == 9000 && isTRUE(all.equal(sum(pl[, "e"]), 9175.9)) && sum(pl[, "o"]) == 9176, "the pooling merges the small tail cells inward on each side and keeps d = 0 alone")
}

# ---- common pieces of the next parts: the toy item (a toy count table, a toy map) and the gate code in a child ---------------------------------------------------------
toy_counts <- { x <- readRDS(file.path(dev, "test_scratch", "toy_counts.rds")); colnames(x) <- c("0", "30"); x }
toy_item <- local({
  labs <- rownames(toy_counts); set.seed(11)
  list(base_seed = 1L, dataset_id = "toy_dataset", rate_id = "r1", generator = "abm_karst", row_id = "toy_fit", parent = { v <- toy_counts[, 2L]; v[v > 0] },
       map = data.frame(k = labs, mean = 0.45 + 0.1 * stats::runif(length(labs)), in_domain = TRUE, stringsAsFactors = FALSE),
       train = list(dataset_id = "toy_dataset", counts = toy_counts, days = c(0, 30), days_rel = c(0, 30), depth = 640, cutoff_day = 30, t0 = 0))
})
saveRDS(toy_item, file.path(scratch, "toy_item.rds"))
gate_child <- function(body, libs, args = character(0), env = character(0), eng = FALSE)
  child(paste0('.libPaths(c(Sys.getenv("R_LIBS"), .libPaths())); suppressPackageStartupMessages({ library(digest); ', if (eng) 'library(alfakR) })\n' else 'library(karst) })\n',
               'S <- Sys.getenv("KN_STUDY"); source(file.path(S, "R", "kn_run2_lib.R")); source(file.path(S, "R", "kn_l2d_m1_engine_Ver2.R")); source(file.path(S, "R", "kn_l2d_m1_gates_Ver2.R"))\n',
               'KE2$nboot_karst <- 20L; item <- readRDS(file.path(Sys.getenv("KN_SCRATCH"), "toy_item.rds"))\n', body), libs, args, c(paste0("KN_SCRATCH=", scratch), env))
last_ok <- function(r) identical(tail(r$out, 1L), "done")
source(file.path(study, "R", "kn_run2_lib.R")); source(file.path(study, "R", "kn_l2d_m1_gates_Ver2.R"))

# ---- 3. gate 9 and gate 2 -----------------------------------------------------------------------------------------------------------------------------------------
if (3L %in% parts) {
cat("== 3. gates 9 and 2 ==\n")
g9 <- kn_l2d_g9_check(study)
ok(isTRUE(g9$pass), sprintf("gate 9 passes on the frozen length table and weights (second computation within %g; max difference by rule: %s); %s", KL2DG$mean_tol, g9$items$max_diff_by_rule, if (g9$pass) "source file found and its sha256 equal" else g9$why))
mir <- file.path(scratch, "g9_mirror"); unlink(mir, recursive = TRUE); dir.create(file.path(mir, "design", "tables", "source"), recursive = TRUE)
for (f in c("l2d_m1_lengths.tsv", "l2d_m1_weights.tsv", "l2d_m1_weights_checks.txt")) file.copy(file.path(study, "design", "tables", f), file.path(mir, "design", "tables", f))
file.copy(file.path(study, "design", "tables", "source", list.files(file.path(study, "design", "tables", "source"))), file.path(mir, "design", "tables", "source"))
ok(isTRUE(kn_l2d_g9_check(mir)$pass), "gate 9 passes on an untouched copy of the tables (the mirror used for the negative controls)")
w <- utils::read.delim(file.path(mir, "design", "tables", "l2d_m1_weights.tsv"), colClasses = c(rule_id = "character")); i <- which(w$rule_id == "wlen")[3L]; w$w[i] <- w$w[i] * (1 + 1e-9)
utils::write.table(w, file.path(mir, "design", "tables", "l2d_m1_weights.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
r <- kn_l2d_g9_check(mir); ok(!r$pass && grepl("second computation", r$why) && grepl("sha256", r$why), "NEGATIVE CONTROL: a weight changed by 1e-9 is seen (second computation and the recorded hash)")
file.copy(file.path(study, "design", "tables", "l2d_m1_weights.tsv"), file.path(mir, "design", "tables", "l2d_m1_weights.tsv"), overwrite = TRUE)
l <- utils::read.delim(file.path(mir, "design", "tables", "l2d_m1_lengths.tsv")); l$length_bp[5L] <- l$length_bp[5L] + 1L
utils::write.table(l, file.path(mir, "design", "tables", "l2d_m1_lengths.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
r <- kn_l2d_g9_check(mir); ok(!r$pass, "NEGATIVE CONTROL: a length changed by one base is seen")
file.copy(file.path(study, "design", "tables", "l2d_m1_lengths.tsv"), file.path(mir, "design", "tables", "l2d_m1_lengths.tsv"), overwrite = TRUE)
unlink(file.path(mir, "design", "tables", "source"), recursive = TRUE)
ok(!kn_l2d_g9_check(mir)$pass, "NEGATIVE CONTROL: without the named source file the gate does not pass")

body2 <- 'r <- kn_l2d_g2_check(list(wlen = kn_l2d_rate_weights("wlen"))); saveRDS(r, commandArgs(TRUE)[1L]); cat("done\\n")'
r <- gate_child(body2, lib_rate, file.path(scratch, "g2_patched.rds")); g2 <- readRDS(file.path(scratch, "g2_patched.rds"))
ok(last_ok(r) && isTRUE(g2$pass), sprintf("gate 2 passes in the rate library: %d edges, three rates, wlen and an arbitrary vector; largest relative difference %.2g (limit 1e-14), on the probability scale", g2$n_edges, g2$worst))
r <- gate_child(body2, lib_rate_base, file.path(scratch, "g2_base.rds")); g2b <- readRDS(file.path(scratch, "g2_base.rds"))
ok(!isTRUE(g2b$pass), "NEGATIVE CONTROL: the unpatched library (which ignores the weights) fails gate 2")
}

# ---- 4. gates 1, 3 and 7 across two sessions -----------------------------------------------------------------------------------------------------------------------
if (4L %in% parts) {
cat("== 4. gates 1, 3, 7 (two sessions each) ==\n")
b1 <- 'res <- kn_l2d_g1_compute(item, commandArgs(TRUE)[2L]); saveRDS(res, commandArgs(TRUE)[1L]); cat("done\\n")'
r <- gate_child(b1, lib_rate_base, c(file.path(scratch, "g1_base.rds"), "base")); ok(last_ok(r), "gate 1, side base (the unpatched library): kernel, self probability, one fit, predict, as_alfak on the toy data set")
r <- gate_child(b1, lib_rate, c(file.path(scratch, "g1_patched.rds"), "patched")); ok(last_ok(r), "gate 1, side patched (the rate library): kernel (a) and (b), one fit with 22 ones, predict, as_alfak")
gb <- readRDS(file.path(scratch, "g1_base.rds")); gp <- readRDS(file.path(scratch, "g1_patched.rds"))
j <- kn_l2d_g1_judge(gb, gp); ok(isTRUE(j$pass), sprintf("gate 1 passes: kernel (a) and (b), self probabilities, the fit (summary, trend, posterior, settings, diagnostics, data apart from the attribute), predict and the map are identical%s", if (j$pass) "" else paste(":", j$why)))
ok(!identical(gb$library_hash, gp$library_hash) && identical(gb$library_path, basename(lib_rate_base)) && identical(gp$library_path, basename(lib_rate)) && !grepl("/", gb$library_path), "the two sessions loaded two different builds of karst")
x <- gp; x$kernel_b$log_prob[1L] <- x$kernel_b$log_prob[1L] + 1e-15; ok(!kn_l2d_g1_judge(gb, x)$pass, "NEGATIVE CONTROL: a kernel entry off by 1e-15 is seen (identical(), not all.equal)")
x <- gp; x$parts$trend$coefficients[1L] <- x$parts$trend$coefficients[1L] + 1e-12; ok(!kn_l2d_g1_judge(gb, x)$pass, "NEGATIVE CONTROL: a trend coefficient off by 1e-12 is seen")
x <- gp; x$beta_attr <- NULL; ok(!kn_l2d_g1_judge(gb, x)$pass, "NEGATIVE CONTROL: a patched fit without the 22 ones on data$beta (the per-chromosome code did not run) is refused")

r <- gate_child('saved <- kn_l2d_g3_fit(item); saveRDS(saved, commandArgs(TRUE)[1L]); cat("done\\n")', lib_rate, file.path(scratch, "g3_fit.rds")); ok(last_ok(r), "gate 3: a fit under wlen, predict and as_alfak in the fitting session, the fit saved")
r <- gate_child('saved <- readRDS(commandArgs(TRUE)[1L]); r <- kn_l2d_g3_reload(saved); saveRDS(r, commandArgs(TRUE)[2L]); cat("done\\n")', lib_rate, c(file.path(scratch, "g3_fit.rds"), file.path(scratch, "g3_reload.rds")))
rl <- readRDS(file.path(scratch, "g3_reload.rds")); ok(last_ok(r) && isTRUE(rl$pass), sprintf("gate 3: in a fresh session predict and as_alfak are identical to the fitting session's; the guard stops with another rule and with another recorded rule%s", if (isTRUE(rl$pass)) "" else paste(":", rl$why)))
r <- gate_child('saved <- readRDS(commandArgs(TRUE)[1L]); r <- kn_l2d_g3_unpatched(saved); saveRDS(r, commandArgs(TRUE)[2L]); cat("done\\n")', lib_rate_base, c(file.path(scratch, "g3_fit.rds"), file.path(scratch, "g3_unpatched.rds")))
un <- readRDS(file.path(scratch, "g3_unpatched.rds")); ok(last_ok(r) && isTRUE(un$pass) && !isTRUE(un$marker_present), "gate 3: in a session with the unpatched library the guard stops (class kn_l2d_rate_mismatch)")

e1 <- 'res <- kn_l2d_g7_compute(list(item), "engine"); saveRDS(res, commandArgs(TRUE)[1L]); cat("done\\n")'
e2 <- 'res <- kn_l2d_g7_compute(list(item), "image"); saveRDS(res, commandArgs(TRUE)[1L]); cat("done\\n")'
r <- gate_child(e1, lib_eng, file.path(scratch, "g7_engine.rds"), "KN_E2_TEST_ENGINE_POP=3000", eng = TRUE); ok(last_ok(r), "gate 7: the wrapper without a rule in the engine library (five replicates on the toy map)")
r <- gate_child(e2, lib_eng_base, file.path(scratch, "g7_image.rds"), "KN_E2_TEST_ENGINE_POP=3000", eng = TRUE); ok(last_ok(r), "gate 7: kn_e2_engine in the other build (stands for the image's alfakR)")
ge <- readRDS(file.path(scratch, "g7_engine.rds")); gi <- readRDS(file.path(scratch, "g7_image.rds"))
ok(!grepl("/", ge$library_path) && !grepl("/", gi$library_path) && identical(ge$library_path, basename(lib_eng)), "no absolute path in the gate-7 records (audit finding 11): the library is written by its folder name")
j7 <- kn_l2d_g7_judge(ge, gi); ok(isTRUE(j7$pass), sprintf("gate 7 passes: every replicate's frequency vector, q and the outcome texts are identical; misseg_path is scalar%s", if (j7$pass) "" else paste(":", j7$why)))
x <- ge; x$maps[[1L]]$replicates[[2L]][["26"]][1L] <- x$maps[[1L]]$replicates[[2L]][["26"]][1L] * (1 + 1e-12); ok(!kn_l2d_g7_judge(x, gi)$pass, "NEGATIVE CONTROL: one frequency off by a factor 1 + 1e-12 is seen")
x <- ge; x$maps[[1L]]$misseg_path <- "chr"; ok(!kn_l2d_g7_judge(x, gi)$pass, "NEGATIVE CONTROL: an engine that ran the chr sampler is not an old-path pass")
r <- gate_child(e1, lib_eng_base, file.path(scratch, "g7_wrong.rds"), "KN_E2_TEST_ENGINE_POP=3000", eng = TRUE)
ok(!last_ok(r) && any(grepl("not the engine library|holds no kn_l2d_engine_patch", r$out)), "NEGATIVE CONTROL: the wrapper refuses a session whose alfakR is not the engine library (E7)")
# the wrapper under a rule: the chr sampler ran, and a rule that is not in the table is refused
e3 <- 'mp <- item$map; keys <- kn_run2_fc_seed_keys("toy"); sd <- kn_run2_seed(keys)
a <- kn_l2d_m1_engine(mp, item$parent, 0.00049, c(11, 26), sd, keys, rule_id = "wuni"); b <- kn_l2d_m1_engine(mp, item$parent, 0.00049, c(11, 26), sd, keys, rule_id = "wlen")
d <- kn_l2d_m1_engine(mp, item$parent, 0.00049, c(11, 26), sd, keys, rule_id = NULL)
bad <- tryCatch(kn_l2d_m1_engine(mp, item$parent, 0.00049, c(11, 26), sd, keys, rule_id = "wzzz"), error = function(e) conditionMessage(e))
saveRDS(list(a = a$engine[c("misseg_path", "beta_chr", "rule_id", "patch_sha256", "build_sha256")], b = b$engine[c("misseg_path", "beta_chr")], d = d$engine[c("misseg_path", "beta_chr")], bad = bad, status = a$status), commandArgs(TRUE)[1L]); cat("done\\n")'
r <- gate_child(e3, lib_eng, file.path(scratch, "g7_rule.rds"), "KN_E2_TEST_ENGINE_POP=2000", eng = TRUE); gr <- readRDS(file.path(scratch, "g7_rule.rds"))
ok(last_ok(r) && identical(gr$a$misseg_path, "chr") && identical(gr$b$misseg_path, "chr") && identical(gr$d$misseg_path, "scalar") && is.null(gr$d$beta_chr), "the wrapper: a rule (also wuni) runs the chr sampler, no rule runs the scalar sampler")
ok(is.character(gr$bad) && grepl("unknown rule", gr$bad), "an unknown rule id is refused")
}

# ---- 5. gate 8b (the judge), gate 4, the pure parts of gates 5 and 6 ------------------------------------------------------------------------------------------------
if (5L %in% parts) {
cat("== 5. gates 8b, 4, 5, 6 ==\n")
set.seed(20261218)
ks <- paste0("k", 1:30); x0 <- stats::setNames(c(1, rep(0, 29)), ks)
mk_block <- function(n, scale = 1, engine = "old", path = "scalar", dead = 0) {
  mu <- c(0.5, 0.2, 0.1, 0.05, rep(0.01, 26)) * c(1, rep(scale, 29))
  reps <- lapply(seq_len(n), function(i) stats::setNames(lapply(c("11", "26", "70"), function(h) {
    if (stats::runif(1) < dead) return(NULL)
    v <- pmax(mu * (1 + 0.15 * stats::rnorm(30)), 1e-6); names(v) <- ks; v / sum(v) }), c("11", "26", "70")))
  list(reps = reps, x0 = x0, misseg_path = path, engine = engine)
}
mk_maps <- function(scale_new = 1, scale_12 = 1.2, n = 200L, dead = 0) lapply(1:2, function(m)
  list(old = list(mk_block(n, 1, "old", "scalar", dead)), new = list(mk_block(n, scale_new, "new", "chr", dead)), old12 = list(mk_block(n, scale_12, "old12", "scalar", dead))))
j <- kn_l2d_g8b_judge(mk_maps())
ok(isTRUE(j$pass) && j$max_abs_z <= 4 && j$sensitivity_share >= 0.95, sprintf("gate 8b judge, equal engines and a factor 1.2 in the third pool: passes (largest |z| %.2f over %d comparisons; sensitivity share %.3f)", j$max_abs_z, j$n_comparisons, j$sensitivity_share))
ok(j$n_comparisons == 2L * 3L * 21L, "the comparisons are the 20 largest karyotypes plus the new mass at each horizon of each map (3 x 21 per map)")
j2 <- kn_l2d_g8b_judge(mk_maps(scale_new = 1.3)); ok(!j2$pass && j2$max_abs_z > 4, "NEGATIVE CONTROL: the new path with every neighbour 30% too frequent fails the z test")
j3 <- kn_l2d_g8b_judge(mk_maps(scale_12 = 1.0)); ok(!j3$pass && grepl("sensitivity", j3$why), "NEGATIVE CONTROL: when the third pool shows no difference the gate does not see a factor 1.2 (sensitivity share below 0.95)")
j4 <- kn_l2d_g8b_judge(mk_maps(dead = 0.2)); ok(!j4$pass && isFALSE(j4$evaluable), "an engine with fewer than 95% of its replicates alive at a horizon is not evaluable (a stop)")
mp <- mk_maps(); mp[[1L]]$new[[1L]]$misseg_path <- "scalar"; j5 <- kn_l2d_g8b_judge(mp); ok(!j5$pass && grepl("per-chromosome sampler", j5$why), "NEGATIVE CONTROL: the new engine routed to the scalar sampler is refused")
za <- kn_l2d_g8b_z(matrix(c(1, 1, 1, 1), 4, 1), matrix(c(1, 1, 1, 1), 4, 1)); zb <- kn_l2d_g8b_z(matrix(c(1, 1, 1, 1), 4, 1), matrix(c(2, 2, 2, 2), 4, 1))
ok(za == 0 && is.infinite(zb), "no spread in either engine: z = 0 when the means are equal, above 4 (counted) when they differ")
ok(grepl("^first test", kn_l2d_g8b_rule(1L)) && grepl("rerun with new seeds: block 2 alone", kn_l2d_g8b_rule(2L)) && grepl("seeds of replicates 201 to 400", kn_l2d_g8b_rule(2L)) && grepl("sensitivity step: blocks 1,2,3,4 pooled \\(800", kn_l2d_g8b_rule(1:4)), "gate 8b (audit finding 8): the verdict names its rule: first test, rerun with new seeds (block 2 alone), sensitivity step (blocks pooled)")
mp2 <- mk_maps(); mp2 <- lapply(mp2, function(m) lapply(m, function(l) l)); j2b <- kn_l2d_g8b_judge(mp2); ok(isTRUE(j2b$pass), "a rerun block judged alone (one block of 200 per engine) is judgeable: the judge takes any list of blocks")
j6 <- kn_l2d_g8b_judge(mk_maps()); ok(identical(j6$sensitivity_share, j$sensitivity_share), "the sensitivity step is reproducible (seeded from a key)")

# gate 4 on the toy GRF landscape, n = 2e5 cells, both simulators, both rules (simulators built in scratch by step M1.6)
g4 <- '
.libPaths(c(Sys.getenv("R_LIBS"), .libPaths())); suppressPackageStartupMessages({ library(digest); library(karst) })
home <- file.path(Sys.getenv("KN_DEV"), "rvhome"); Sys.setenv(ROUND_HOME = home, RVSIM_LIB = file.path(Sys.getenv("KN_DEV"), "lib_rvsim"))
source(file.path(home, "sim", "sim_api.R")); source(file.path(home, "sim", "landscape", "kn_landscape.R")); rv_load_simulators()
S <- Sys.getenv("KN_STUDY"); source(file.path(S, "R", "kn_run2_lib.R")); source(file.path(S, "R", "kn_l2d_rate_plugins_Ver2.R")); source(file.path(S, "R", "kn_l2d_m1_gates_Ver2.R"))
KL2DG$g4$n <- as.numeric(commandArgs(TRUE)[2L])
dip <- paste(rep(2L, 22), collapse = ".")
for (sd in 1:50) { ls <- rv_landscape_grf(sd, 0.8); f <- as.numeric(rv_fitness(ls, dip, 0L)); if (is.finite(f) && f > 0.3) break }
founder <- stats::setNames(KL2DG$g4$n, dip); cases <- list()
for (gen in c("abm_karst", "abm_alfak")) { f0 <- as.numeric(rv_fitness(ls, dip, rv_grf_style(gen)))
  for (rn in c("wuni", "wlen")) { rates <- kn_l2d_beta_chr(KL2DG$g4$beta, kn_l2d_rate_weights(rn))
    sim_run <- function(g, r, seed) { run <- rv_sim_run(g, ls, founder, beta = mean(r), seed = seed, record_days = KL2DG$g4$dt, passages_until = 0, end_day = KL2DG$g4$dt, beta_chr = r); run$snapshots[[1L]] }
    cases[[paste(gen, rn)]] <- kn_l2d_g4_case(gen, rates, f0, sim_run, kn_l2d_g_seed(sprintf("test|gate4|%s|%s", gen, rn))) } }
saveRDS(list(cases = cases, judge = kn_l2d_g4_judge(cases), f0 = f), commandArgs(TRUE)[1L]); cat("done\\n")'
r <- child(g4, lib_rate_base, c(file.path(scratch, "g4.rds"), "200000"), c(paste0("KN_DEV=", dev))); cat("   ", paste(utils::tail(r$out, 3L), collapse = " | "), "\n")
ok(last_ok(r), "gate 4 ran on the simulators (ABM-Karst and ABM-alfak), uniform rates and wlen, 200,000 diploid cells, one step")
if (last_ok(r)) {
  g <- readRDS(file.path(scratch, "g4.rds"))
  ok(isTRUE(g$judge$pass), sprintf("gate 4 passes on the study's simulator build: chi-square p %s%s", paste(sprintf("%s %.3f", names(g$cases), vapply(g$cases, function(x) x$p, 0)), collapse = ", "), if (g$judge$pass) "" else paste("; ", g$judge$why)))
  ok(all(vapply(g$cases, function(x) x$mirror, NA)), "the cells with one copy more and one copy less of a chromosome are as many (the daughters are mirror images) in every case")
  bad <- g$cases; bad[[1L]]$p <- 1e-6; ok(!kn_l2d_g4_judge(bad)$pass, "NEGATIVE CONTROL: a case with p = 1e-6 fails the judge")
  bad <- g$cases; bad[[2L]]$mirror <- FALSE; ok(!kn_l2d_g4_judge(bad)$pass, "NEGATIVE CONTROL: unequal gain and loss counts fail the judge")
  # the closed form tells uniform from per-chromosome rates: the table's own expectation under wlen differs from the one under wuni
  ok(max(abs(g$cases[["abm_karst wlen"]]$table$expected / g$cases[["abm_karst wuni"]]$table$expected - 1)) > 0.3, "the per-chromosome expectation differs from the uniform one by more than 30% on some chromosome (the check can tell the two apart)")
}
# gates 5 and 6: the comparison functions (the runs themselves are the study's tasks, run on RED)
pa <- list(digests = data.frame(day = c(30, 60), md5 = c("a", "b"), stringsAsFactors = FALSE), timeline = data.frame(day = c(30, 60), x = c(1.5, 2.5)), record_days = c(30, 60))
ok(kn_l2d_g5_compare(pa, pa)$pass, "gate 5: equal populations pass")
pb <- pa; pb$digests$md5[2L] <- "c"; ok(!kn_l2d_g5_compare(pb, pa)$pass, "NEGATIVE CONTROL: one record day's md5 differs")
pb <- pa; pb$timeline$x[1L] <- pb$timeline$x[1L] + 1e-12; ok(!kn_l2d_g5_compare(pb, pa)$pass, "NEGATIVE CONTROL: the timeline differs in the last digits")
g6 <- '
.libPaths(c(Sys.getenv("R_LIBS"), .libPaths())); suppressPackageStartupMessages({ library(digest); library(karst) })
home <- file.path(Sys.getenv("KN_DEV"), "rvhome"); Sys.setenv(ROUND_HOME = home, RVSIM_LIB = file.path(Sys.getenv("KN_DEV"), "lib_rvsim"))
source(file.path(home, "sim", "sim_api.R")); source(file.path(home, "sim", "landscape", "kn_landscape.R")); rv_load_simulators()
S <- Sys.getenv("KN_STUDY"); source(file.path(S, "R", "kn_run2_lib.R")); source(file.path(S, "R", "kn_l2d_rate_plugins_Ver2.R")); source(file.path(S, "R", "kn_l2d_m1_gates_Ver2.R")); source(file.path(S, "R", "kn_run2_truth_lib.R"))
ls <- rv_landscape_grf(3, 0.8); dip <- rep(2L, 22); labs <- c(paste(dip, collapse = "."), vapply(1:5, function(c) { v <- dip; v[c] <- 3L; paste(v, collapse = ".") }, ""), paste(rep(0L, 22), collapse = "."))
out <- list()
for (gen in c("abm_karst", "abm_alfak")) {
  f <- as.numeric(rv_fitness(ls, labs, rv_grf_style(gen))); beta <- kt_beta("lit2"); w <- kn_l2d_rate_weights("wlen")
  nodes <- data.frame(karyotype = labs, fitness = f, rate = kn_run2_true_rate(f, gen, beta), stringsAsFactors = FALSE)
  truth <- list(generator = gen, nodes = nodes, beta_own = beta, rate_id = "lit2", beta_own_chr = kn_l2d_beta_chr(beta, w), rate_rule_own = "wlen")
  good <- kn_l2d_g6_check(truth, list(landscape = ls), "wlen")
  t2 <- truth; t2$nodes$rate[2L] <- t2$nodes$rate[2L] + 1e-9; t3 <- truth; t3$beta_own_chr[3L] <- t3$beta_own_chr[3L] * (1 + 1e-12); t4 <- truth; t4$rate_rule_own <- "wuni"
  out[[gen]] <- list(good = good$pass, rate = kn_l2d_g6_check(t2, list(landscape = ls), "wlen")$pass, chr = kn_l2d_g6_check(t3, list(landscape = ls), "wlen")$pass, rule = kn_l2d_g6_check(t4, list(landscape = ls), "wlen")$pass, why = good$why)
}
saveRDS(out, commandArgs(TRUE)[1L]); cat("done\\n")'
r <- child(g6, lib_rate_base, file.path(scratch, "g6.rds"), c(paste0("KN_DEV=", dev)))
if (last_ok(r)) { g <- readRDS(file.path(scratch, "g6.rds"))
  ok(all(vapply(g, function(x) x$good, NA)), "gate 6: rate = log(1 + dt f b) / dt with the simulators' own fitness function (b = 1 for ABM-Karst, 1 - beta for ABM-alfak), beta_own, beta_own_chr and the rule id pass on a toy truth object")
  ok(all(vapply(g, function(x) !x$rate && !x$chr && !x$rule, NA)), "NEGATIVE CONTROLS: a rate off by 1e-9, a recorded rate vector off by a factor 1 + 1e-12 and a wrong rule id are each refused")
} else ok(FALSE, paste("the gate-6 child failed:", paste(utils::tail(r$out, 4L), collapse = " | ")))
}

# ---- 6. the forecast plug-ins ------------------------------------------------------------------------------------------------------------------------------------
if (6L %in% parts) {
cat("== 6. the forecast plug-ins ==\n")
pl <- '
.libPaths(c(Sys.getenv("R_LIBS"), .libPaths())); suppressPackageStartupMessages({ library(digest); library(alfakR) })
S <- Sys.getenv("KN_STUDY"); source(file.path(S, "R", "kn_run2_lib.R")); source(file.path(S, "R", "kn_l2d_m1_engine_Ver2.R"))
item <- readRDS(file.path(Sys.getenv("KN_SCRATCH"), "toy_item.rds"))
reg <- kn_run2_registered()
pk <- kn_run2_plugin("forecast", "karst"); pt <- kn_run2_plugin("forecast", "ref_true_landscape"); pn <- kn_run2_plugin("forecast", "ref_neutral")
row0 <- data.frame(row_id = "toy__fc__karst__f-wuni_e-wlen__none", method = "karst", arm = "f-wuni_e-wlen", variant = "none", fit_rule_id = "wuni", engine_rule_id = "wlen", true_rule_id = "wlen",
                   forecast_kind = "crossing", rate_id = "lit2", beta_own = kt_beta("lit2"), beta_forecast = kt_beta("lit2"), stringsAsFactors = FALSE)
fitrec <- function(rule) list(fit_id = paste0("fit_", rule), arm = rule, method = "karst", variant = "default", map = item$map, minobs = 10L, extra = list(l2d_rate = list(rule_id = rule)))
mkin <- function(row, rule = row$fit_rule_id) list(row = row, train = item$train, beta_fit = row$beta_own, beta_forecast = row$beta_forecast, parent = item$parent, horizons = c(11, 26),
         replicate_seeds = kn_run2_seed(c("a", "b")), replicate_seed_keys = c("a", "b"), fits = stats::setNames(list(fitrec(rule)), paste0("fit_", rule)))
try_run <- function(plugin, input) tryCatch(plugin$run(input, list()), error = function(e) conditionMessage(e))
res <- try_run(pk, mkin(row0))
out <- list(kind_after = Sys.getenv("KN_RUN2_KIND"), registered = reg, name = pk$name, hash_fn = is.function(pk$library_hash), variants = pk$variants, kinds = c(pk$kind, pt$kind, pn$kind), needs_truth = c(pt$needs_truth, pn$needs_truth, pk$needs_truth),
            engine = res$engine[c("rule_id", "misseg_path")], beta_chr_mean = mean(res$engine$beta_chr), extra = res$extra$l2d_rate, status = res$status, hash = pk$library_hash() == kn_l2d_m1_engine_build_sha256(),
            r_arm = try_run(pk, mkin({ r <- row0; r$arm <- "f-wlen_e-wlen"; r })), r_variant = try_run(pk, mkin({ r <- row0; r$variant <- "R_fit"; r })),
            r_fitrule = try_run(pk, mkin(row0, rule = "wlen")), r_beta = try_run(pk, mkin({ r <- row0; r$beta_forecast <- 5e-5; r })),
            r_eng = try_run(pk, mkin({ r <- row0; r$engine_rule_id <- "wzzz"; r$arm <- "f-wuni_e-wzzz"; r })),
            ref_arm = try_run(pt, mkin({ r <- row0; r$method <- "ref_true_landscape"; r$arm <- "e-wuni"; r$fit_rule_id <- NA_character_; r$engine_rule_id <- "wuni"; r })),
            ref_arm2 = try_run(pn, mkin({ r <- row0; r$method <- "ref_neutral"; r$arm <- "f-wuni_e-wlen"; r$fit_rule_id <- NA_character_; r$engine_rule_id <- "wlen"; r })))
saveRDS(out, commandArgs(TRUE)[1L]); cat("done\\n")'
r <- child(pl, lib_eng, file.path(scratch, "plugins.rds"), c(paste0("KN_SCRATCH=", scratch), "KN_RUN2_KIND=forecast", "KN_RUN2_METHOD=karst", "KN_E2_TEST_ENGINE_POP=2000"))
ok(last_ok(r), paste("the engine file is sourced with KN_RUN2_KIND=forecast and KN_RUN2_PLUGINS naming it: nothing is blanked or passed around", if (!last_ok(r)) paste(utils::tail(r$out, 3L), collapse = " | ") else ""))
eng_code <- readLines(file.path(study, "R", "kn_l2d_m1_engine_Ver2.R")); eng_code <- eng_code[!grepl("^\\s*#", eng_code)]
ok(!any(grepl("Sys.setenv|Sys.unsetenv|KN_RUN2_KIND = ", eng_code)), "finding 4: the engine file sets no environment variable")
stp <- function(plugins) { rr <- child('S <- Sys.getenv("KN_STUDY"); suppressPackageStartupMessages(library(digest)); source(file.path(S, "R", "kn_run2_lib.R")); res <- tryCatch({ source(file.path(S, "R", "kn_l2d_rate_plugins_Ver2.R")); "sourced" }, error = function(e) conditionMessage(e)); cat(res, "\\n"); cat("done\\n")', character(0), character(0), c("KN_RUN2_KIND=forecast", paste0("KN_RUN2_PLUGINS=", plugins))); rr$out[1L] }
ok(grepl("holds the fit plug-in of stage M1 only", stp("R/kn_l2d_rate_plugins_Ver2.R")), "finding 4: a forecast array that names the rate plug-in file is stopped (wrong file)")
ok(grepl("^sourced", stp("R/kn_l2d_m1_engine_Ver2.R")) && grepl("^sourced", stp("")), "finding 4: when another file names the array's plug-ins, or none does (gates, scorer), the rate plug-in file is sourced and nothing stops")
if (last_ok(r)) {
  o <- readRDS(file.path(scratch, "plugins.rds"))
  ok(identical(o$kind_after, "forecast"), "KN_RUN2_KIND is still forecast after the file is sourced")
  ok(all(c("forecast|karst", "forecast|ref_true_landscape", "forecast|ref_neutral") %in% o$registered) && all(o$kinds == "forecast") && identical(o$variants, "none") && identical(o$needs_truth, c(TRUE, TRUE, FALSE)), "F3: forecast plug-ins karst, ref_true_landscape and ref_neutral are registered (M1's, over E2's), variant none; the references need the truth")
  ok(isTRUE(o$hash_fn) && isTRUE(o$hash), "the plug-in's library hash is the engine build's (the runner records it)")
  ok(identical(o$engine$rule_id, "wlen") && identical(o$engine$misseg_path, "chr") && abs(o$beta_chr_mean - 0.00049) < 1e-14 * 0.00049, "a crossing (fit rule wuni, engine rule wlen) runs the engine at wlen: chr sampler, 22 rates with mean 0.00049")
  ok(identical(o$extra$rate_rule_own, "wlen") && identical(o$extra$rate_rule_fit, "wuni") && identical(o$extra$rate_rule_engine, "wlen") && identical(o$extra$forecast_kind, "crossing"), "note 4.3: the three rule names are in the record (extra$l2d_rate)")
  ok(all(o$status == "ok"), "the forecast of the toy map gives a status ok at both horizons")
  ok(all(vapply(o[c("r_arm", "r_variant", "r_fitrule", "r_beta", "r_eng", "ref_arm", "ref_arm2")], function(x) is.character(x) && length(x) == 1L, NA)), "each refusal below returns a message")
  ok(grepl("arm", o$r_arm) && grepl("variant none", o$r_variant) && grepl("made under rule", o$r_fitrule) && grepl("own mean rate", o$r_beta) && grepl("not a rule", o$r_eng) && grepl("true rule", o$ref_arm) && grepl("true rule|arm", o$ref_arm2),
     "REFUSALS (defects, exit 1): an arm that is not f-<fit>_e-<engine>; a variant other than none; a fit record made under another rule; a beta that is not the population's own mean rate; an engine rule that is not in the table; a reference at another rule than the true one")
}
}

# ---- 7. the scorer on synthetic records -------------------------------------------------------------------------------------------------------------------------------
if (7L %in% parts) {
cat("== 7. the scorer ==\n")
for (f in c("kn_measures.R", "kn_forecast_measures.R", "kn_l2d_m1_score_Ver4.R")) source(file.path(study, "R", f))
wt <- utils::read.delim(file.path(study, "design", "tables", "l2d_m1_weights.tsv"), colClasses = c(rule_id = "character"))
W <- lapply(stats::setNames(nm = KL2DS$rules), function(r) wt$w[wt$rule_id == r])
beta <- 0.00049
# the reading rule
ok(identical(c(kn_l2d_s_word(0.003, 0.002, 0.004, 0.001), kn_l2d_s_word(-0.003, -0.004, -0.002, 0.001), kn_l2d_s_word(0.0001, -0.0005, 0.0006, 0.001), kn_l2d_s_word(0.002, -0.001, 0.004, 0.001), kn_l2d_s_word(0.0005, 0.0001, 0.002, 0.001)),
          c("UP", "DOWN", "NONE", "UNCLEAR", "UNCLEAR")), "the reading rule: UP (median above +m, lo above 0), DOWN, NONE (interval inside [-m, +m]), UNCLEAR (anything else; a median above m with an interval reaching below 0 is UNCLEAR)")
ok(identical(kn_l2d_s_word(0.003, 0, 0.004, 0.001), "UNCLEAR"), "lo = 0 is not above 0: UNCLEAR (the rule is strict)")
set.seed(5); before <- .Random.seed
o <- kn_l2d_s_outcome(stats::setNames(rep(0.002, 12) + 1e-6 * (1:12), 1:12), 0.001, "Q1-move", "k|1"); ok(identical(.Random.seed, before) && identical(o$row, "UP"), "an outcome row restores the caller's random state; a clear effect reads UP")
o2 <- kn_l2d_s_outcome(stats::setNames(rep(0.002, 12) + 1e-6 * (1:12), 1:12), 0.001, "Q1-move", "k|1"); ok(identical(o$lo, o2$lo) && identical(o$hi, o2$hi), "the interval is reproducible from the key")
o3 <- kn_l2d_s_outcome(stats::setNames(rep(0.002, 8), 1:8), 0.001, "Q1-move", "k|2"); ok(identical(o3$row, "UNCLEAR (counts)") && identical(o3$sentence, "Too little to tell."), "fewer than 10 base seeds: UNCLEAR (counts)")
o4 <- kn_l2d_s_outcome(stats::setNames(rep(0.002, 12), 1:12), 0.001, "Q1-move", "k|3", fail = list(share = 0.08, rule = "wuni", other = "wlen")); ok(identical(o4$row, "fail") && grepl("8.0%", o4$sentence) && grepl("not read", o4$sentence), "the fail row is tested first (more than 5%): the accuracy rows of the pair are not read")
o5 <- kn_l2d_s_outcome(stats::setNames(rep(0.002, 12), 1:12), 0.001, "Q1-move", "k|3", fail = list(share = 0.05, rule = "wuni", other = "wlen")); ok(identical(o5$row, "UP"), "exactly 5% is not above 5%: the fail row does not apply")
o6 <- kn_l2d_s_outcome(stats::setNames(rep(0.002, 5), 1:5), 0.001, "Q1-move", "k|4", no_row = TRUE); ok(grepl("table only", o6$row), "an ABM-alfak cell of the core (5 base seeds) is shown without an outcome row")
ok(identical(kn_l2d_s_word(NA, NA, NA, 0.001), "UNCLEAR"), "a missing value reads UNCLEAR")
# paired read-outs with planted effects
dip <- "dip"
mk_readouts <- function(wA, kappa, qshift, dshift, scale_curv, noise, e_term = FALSE, beta = 0.00049) {
  xt <- kn_l2d_s_xt(wA, W$wuni)
  sig <- -kappa * xt + noise                                                 # symmetric part of the step: planted movement with the weight
  steps <- do.call(rbind, lapply(1:22, function(c) data.frame(major = "m1", chr = c, direction = c(-1L, 1L), neighbour = paste0("n", c, c(-1, 1)), neighbour_cn = c(1L, 3L),
                                                               in_domain = TRUE, relative_fitness_neighbour = sig[c] + c(-0.01, 0.01), relative_fitness_major = 0, residual_neighbour = 0, stringsAsFactors = FALSE)))
  co <- data.frame(name = c("intercept", paste0("dosage_c", 1:22), paste0("curvature_c", 1:22), "shell"), group = c(0, rep(1, 22), rep(2, 22), 4),
                   estimate = c(0, 0.1 + dshift * xt + if (e_term) 2 * beta * (wA - W$wuni) else 0, 0.2 + qshift * xt, 0), stringsAsFactors = FALSE)
  list(majors = "m1", coefficients = co, scales = c(dosage = 0.5, curvature = 0.4 * exp(scale_curv), interaction = 1, residual = 0.3), steps = steps)
}
st <- kn_l2d_s_pair_stats(mk_readouts(W$wlen, 0.003, -0.0024, 0, 0.2, 0), mk_readouts(W$wuni, 0, 0, 0, 0, 0), W$wlen, W$wuni, beta)
ok(abs(st$A1 - 0.003) < 1e-12 && abs(st$Aq - 0.0024) < 1e-12, "A1 and Aq recover the planted slopes (A1 = 0.003, Aq = 0.0024) from the step table and the coefficients")
ok(abs(st$dos_raw) < 1e-12 && abs(st$dlog_scale_curvature - 0.2) < 1e-12 && abs(st$dlog_scale_residual) < 1e-12 && abs(st$dos_net + st$efflux_slope) < 1e-12, "with no dosage movement planted the raw slope is 0 and the net slope is minus the efflux slope; the curvature scale ratio is recovered")
st2 <- kn_l2d_s_pair_stats(mk_readouts(W$wlen, 0, 0, 0, 0, 0, e_term = TRUE), mk_readouts(W$wuni, 0, 0, 0, 0, 0), W$wlen, W$wuni, beta)
ok(abs(st2$dos_net) < 1e-12 && abs(st2$dos_raw - st2$efflux_slope) < 1e-12 && st2$efflux_slope > 0.0007 && st2$efflux_slope < 0.0012, sprintf("the raw dosage slope is the efflux term alone (%.5f, of the order of 2 beta = 0.00098) and the net slope is 0", st2$dos_raw))
st3 <- kn_l2d_s_pair_stats(mk_readouts(W$wlen, 0, 0, 0.002, 0, 0, e_term = TRUE), mk_readouts(W$wuni, 0, 0, 0, 0, 0), W$wlen, W$wuni, beta)
ok(abs(st3$dos_net - 0.002) < 1e-12, "a dosage movement beyond the efflux term is recovered (0.002)")
x <- mk_readouts(W$wlen, 0.003, 0, 0, 0, 0); x$steps <- x$steps[x$steps$chr != 5L, ]; st4 <- kn_l2d_s_pair_stats(x, mk_readouts(W$wuni, 0, 0, 0, 0, 0), W$wlen, W$wuni, beta)
ok(is.finite(st4$A1) && st4$n_pairs == 21L, "a chromosome without both neighbours is left out of the sum (21 pairs)")
ok(abs(sum(kn_l2d_s_xt(W$wlen, W$wuni))) < 1e-12, "x~ is centred over the 22 chromosomes")
# C5
mkfit <- function(maj, dom, h = NULL) list(status = "ok", majors = sort(maj), domain = sort(dom), kernel_sha256 = h)
ok(isTRUE(kn_l2d_s_c5(list(wlen = mkfit("a", c("a", "b"), "h1"), wuni = mkfit("a", c("b", "a"), "h2")), "d")), "C5: equal majors and domain across rules pass (order does not matter)")
ok(has_err(kn_l2d_s_c5(list(wlen = mkfit("a", c("a", "b"), "h1"), wuni = mkfit("b", c("a", "b"), "h2")), "d")) && has_err(kn_l2d_s_c5(list(wlen = mkfit("a", c("a", "b"), "h1"), wuni = mkfit("a", c("a", "c"), "h2")), "d")), "C5: different majors, or a different domain, is a STOP")
ok(isTRUE(kn_l2d_s_c5(list(wlen = mkfit("a", "a", "h1"), wuni = list(status = "error")), "d")), "C5 compares the fits that ended ok only")
b4 <- tryCatch(kn_l2d_s_c5(list(wlen = mkfit("a", "a", "SAME"), wuni = mkfit("a", "a", "SAME"), wlin3 = mkfit("a", "a", "other")), "dsX"), error = function(e) conditionMessage(e))
ok(is.character(b4) && grepl("B4", b4) && grepl("same kernel_sha256", b4) && grepl("wlen, wuni", b4), "B4 (audit finding 1): two ok fits of one data set under different rules with the same kernel_sha256 are a STOP, naming the rules")
ok(has_err(kn_l2d_s_c5(list(wlen = mkfit("a", "a", NULL), wuni = mkfit("a", "a", "h2")), "d")) && has_err(kn_l2d_s_c5(list(wlen = mkfit("a", "a", ""), wuni = mkfit("a", "a", "h2")), "d")), "B4: a fit that records no kernel hash is a STOP")
ok(isTRUE(kn_l2d_s_c5(list(wlen = mkfit("a", "a", "SAME"), wuni = list(status = "error")), "d")), "B4 compares ok fits only: an error fit with the same hash does not stop")
# a whole synthetic round: 12 base seeds x 9 designs, true rule wlen, fit rules wlen, wuni, wlenrev
set.seed(77)
mk_col <- function(n_base = 12L, kappa = 0.003, fail_share = 0, generator = "abm_karst", ls_true = 0.03, ls_cancel = 0.02, ls_wrong = -0.05) {
  fits <- list(); details <- list(); fcs <- list()
  for (b in seq_len(n_base)) for (a in 1:3) for (d in 1:3) {
    id <- sprintf("ds_S%d_T2-i%d-d%d", b, a, d); design <- sprintf("T2-i%d-d%d", a, d)
    for (fr in c("wlen", "wuni", "wlenrev")) {
      err <- fr == "wuni" && (b * 9 + a * 3 + d) %% 100 < fail_share * 100 && fail_share > 0
      k <- switch(fr, wlen = kappa * (1 + 0.25 * (d - 1)), wlenrev = -kappa, wuni = 0)       # movement with the weight, larger with deeper draws; a wrong rule moves the other way
      ro <- mk_readouts(W[[fr]], k, -0.8 * k, 0, if (fr == "wlen") 0 else 0.2, 1e-5 * stats::rnorm(22))
      ro0 <- ro
      details[[paste(id, fr, sep = "|")]] <- list(status = if (err) "error" else "ok", readouts = ro0, majors = "m1", domain = c("m1", "x"))
      fits[[length(fits) + 1L]] <- data.frame(dataset_id = id, population_id = "pop", base_seed = b, true_rule = "wlen", fit_rule = fr, rate_id = "lit2", generator = generator, condition_id = "G-w0p8",
                                              design_id = design, status = if (err) "error" else "ok", no_map = FALSE, row_id = paste(id, fr), truth_valid = TRUE, stringsAsFactors = FALSE)
    }
    for (h in c(11, 26, 70)) for (run in list(c("wlen", "wlen", ls_true), c("wuni", "wuni", 0), c("wuni", "wlen", ls_cancel), c("wlenrev", "wlenrev", ls_wrong)))
      fcs[[length(fcs) + 1L]] <- data.frame(dataset_id = id, base_seed = b, true_rule = "wlen", fit_rule = run[1L], engine_rule = run[2L], method = "karst", kind = "own", rate_id = "lit2", generator = generator,
                                            condition_id = "G-w0p8", design_id = design, horizon = h, status = "ok", scored = TRUE, ls = -2 + as.numeric(run[3L]) + 0.002 * stats::rnorm(1), row_id = "r", truth_valid = TRUE, evaluable = TRUE, stringsAsFactors = FALSE)
  }
  list(fits = do.call(rbind, fits), details = details, fcs = do.call(rbind, fcs))
}
col <- mk_col()
an <- kn_l2d_s_analyse(col, "pilot", weights = W, beta_of_rate = function(r) beta)
oc <- an$outcomes; row_of <- function(stat, pair = NULL) { x <- oc[oc$statistic == stat & (is.null(pair) | grepl(pair, oc$pair)), ]; x[1L, ] }
ok(row_of("Q1-move", "wlen vs wuni")$row == "UP" && abs(row_of("Q1-move", "wlen vs wuni")$median - 0.003 * 1.25) < 2e-4, sprintf("Q1-move on the wlen truth: UP, median %.5f (planted 0.003 x mean depth factor 1.25)", row_of("Q1-move", "wlen vs wuni")$median))
ok(row_of("Q1-depth", "wlen vs wuni")$row == "UP" && abs(row_of("Q1-depth", "wlen vs wuni")$median - 0.003 * 0.5) < 1e-4, "Q1-depth: A1 at 640 cells minus A1 at 65 cells is UP (planted 0.0015)")
ok(row_of("Q2-curv", "wlen vs wuni")$row == "UP" && row_of("Q2-dos", "wlen vs wuni")$row == "NONE", "Q2-curv UP, Q2-dos NONE (nothing beyond the efflux term was planted)")
ok(grepl("mostly in curvature", row_of("Q2-share", "wlen vs wuni")$row), sprintf("Q2-share: %.2f, entirely above 0.5: mostly in curvature", row_of("Q2-share", "wlen vs wuni")$median))
sc <- oc[oc$statistic == "Q2-scale (curvature)" & grepl("^wuni vs wlen$", oc$pair), ]; sr <- oc[oc$statistic == "Q2-scale (residual)" & grepl("^wuni vs wlen$", oc$pair), ]
ok(sc$row == "UP" && abs(sc$median - 0.2) < 1e-9 && sr$row == "NONE", "Q2-scale: the wrong rule (wuni on the wlen truth) inflates the curvature scale by exp(0.2) (UP) and leaves the residual scale (NONE)")
q3 <- oc[oc$statistic == "Q3-gain", ]; q3c <- oc[oc$statistic == "Q3-cancel", ]; q4 <- oc[oc$statistic == "Q4-cost", ]
ok(q3$row == "UP" && abs(q3$median - 0.03) < 5e-3 && q3c$row == "DOWN" && q4$row == "DOWN", sprintf("Q3-gain UP (%.3f), Q3-cancel DOWN (%.3f), Q4-cost DOWN (%.3f) on planted differences of +0.03, -0.02, -0.05", q3$median, q3c$median, q4$median))
ok(!any(oc$statistic %in% c("Q3-gain", "Q3-cancel") & oc$cell != oc$cell[1L]) && nrow(oc[oc$statistic == "Q3-gain", ]) == 1L, "Q3 is read on the non-uniform truth only (one cell here)")
# audit finding 2: Q2-share is read from the Q1-move row that is written; Q1-move is computed once per pair, never re-run
orig_outcome <- kn_l2d_s_outcome; n_q1 <- 0L
kn_l2d_s_outcome <- function(sb, margin, statistic, key, ...) { if (statistic == "Q1-move") n_q1 <<- n_q1 + 1L; orig_outcome(sb, margin, statistic, key, ...) }
an_cnt <- kn_l2d_s_analyse(col, "pilot", weights = W, beta_of_rate = function(r) beta); kn_l2d_s_outcome <- orig_outcome
ok(n_q1 == 2L, sprintf("finding 2: Q1-move is computed once for each of the 2 pairs of the cell (%d calls), not again for Q2-share", n_q1))
share_consistent <- function(o) all(vapply(unique(o$pair[o$statistic == "Q2-share"]), function(pn) { q1 <- o$row[o$statistic == "Q1-move" & o$pair == pn]; sh <- o$row[o$statistic == "Q2-share" & o$pair == pn]
  if (q1 %in% c("UP", "DOWN")) !grepl("^not defined|table only", sh) else grepl("^not defined|table only", sh) }, NA))
col0 <- mk_col(kappa = 0); an0 <- kn_l2d_s_analyse(col0, "pilot", weights = W, beta_of_rate = function(r) beta)
ok(share_consistent(an$outcomes) && share_consistent(an0$outcomes) && any(an0$outcomes$row[an0$outcomes$statistic == "Q1-move"] == "NONE") && all(grepl("^not defined", an0$outcomes$row[an0$outcomes$statistic == "Q2-share" & grepl("wlen vs wuni", an0$outcomes$pair)])),
   "finding 2: Q2-share is defined exactly where the written Q1-move row is UP or DOWN (UP in one fixture, NONE and so not defined in the other)")
ok(is.data.frame(an$c2) && nrow(an$c2) == 27L && all(c("design_id", "fit_rule", "attempted", "ok") %in% names(an$c2)) && length(unique(an$c2$design_id)) == 9L, "finding 9: table C2 (C1 by design: 9 designs x 3 fit rules) is made")
pf <- an$pair_flat
ok(is.data.frame(pf) && nrow(pf) > 0L && all(c("cell", "pair", "design_id", "depth", "interval", "A1", "Aq", "dos_raw", "dos_net", "efflux_slope", "dlog_scale_dosage", "dlog_scale_curvature") %in% names(pf)) && length(unique(pf$design_id)) == 9L,
   "finding 9: the per-data-set pair tables are collected (design, depth, interval, A1, Aq, raw and net dosage, efflux slope, scales)")
colnc <- col; colnc$fcs <- rbind(col$fcs, transform(col$fcs[col$fcs$fit_rule == "wuni" & col$fcs$engine_rule == "wuni", ], method = "ref_true_landscape", ls = -1.5))
colnc$nochange <- data.frame(dataset_id = "ds_S1_T2-i1-d1", base_seed = 1L, true_rule = "wlen", rate_id = "lit2", generator = "abm_karst", condition_id = "G-w0p8", design_id = "T2-i1-d1", horizon = c(11, 26), method = "no_change", scored = TRUE,
                             ls = c(-3, -4), truth_valid = TRUE, evaluable = c(TRUE, TRUE), stringsAsFactors = FALSE)
c4 <- kn_l2d_s_c4(colnc, kn_l2d_s_cells(colnc$fits))
ok(all(c("ref_true_landscape", "no_change") %in% c4$method) && abs(c4$ls_mean[c4$method == "no_change"] + 3.5) < 1e-12 && c4$n_units[c4$method == "no_change"] == 2L, "finding 10: table C4 holds no change beside the references and the fits (LS of q = the parent, mean over its units)")
lvl <- data.frame(true_rule = "wlen", rate_id = "lit2", generator = "abm_karst", condition_id = "G-w0p8", fit_rule = c("wlen", "wlen", "wuni"), rms = c(0.01, 0.03, 0.05), rms_sym = c(0.01, 0.01, 0.02), rms_anti = 0.002, stringsAsFactors = FALSE)
c1l <- kn_l2d_s_c1_with_level(an$c1, lvl); ok("median_rms_step" %in% names(c1l) && abs(c1l$median_rms_step[c1l$fit_rule == "wlen"] - 0.02) < 1e-12 && nrow(c1l) == nrow(an$c1), "remark 15: the level table's medians are joined to table C1")
# a failing rule: 12% of the wuni fits ended in error where the wlen fit succeeded
colf <- mk_col(fail_share = 0.12); anf <- kn_l2d_s_analyse(colf, "pilot", weights = W, beta_of_rate = function(r) beta); of <- anf$outcomes
ok(all(of$row[of$statistic %in% c("Q1-move", "Q1-depth", "Q2-curv", "Q2-dos") & grepl("wlen vs wuni", of$pair)] == "fail") && grepl("wuni fails", of$sentence[of$statistic == "Q1-move"][1L]), "the fail row: 12% of the data sets with the wuni fit in error where the wlen fit succeeds: every accuracy row of that pair reads fail")
ok(all(of$row[of$statistic == "Q4-cost"] == "fail") && all(of$row[of$statistic == "Q2-scale (curvature)" & of$pair == "wlenrev vs wlen"] != "fail"), "the fail row follows the rules of the pair: Q4 (wrong vs wuni) reads fail when wuni fails; a pair without the failing rule (wlenrev vs wlen) is read as usual")
# too few base seeds, and the ABM-alfak cell
cols <- mk_col(n_base = 8L); ans <- kn_l2d_s_analyse(cols, "pilot", weights = W, beta_of_rate = function(r) beta)
ok(all(ans$outcomes$row[ans$outcomes$statistic == "Q1-move" & grepl("wlen vs wuni", ans$outcomes$pair)] == "UNCLEAR (counts)"), "8 base seeds: UNCLEAR (counts) on every row")
cola <- mk_col(n_base = 5L, generator = "abm_alfak"); ana <- kn_l2d_s_analyse(cola, "core", weights = W, beta_of_rate = function(r) beta)
ok(all(grepl("table only", ana$outcomes$row)), "ABM-alfak cell of the core: tables, no outcome row")
ok(nrow(an$c1) == 3L && all(c("attempted", "ok", "no_map", "error", "missing", "share_error_where_other_ok", "ls_own_engine") %in% names(an$c1)) && nrow(an$c3) > 0L, "table C1 (one row per fit rule) and table C3 (fit rule x engine rule) are made")
ok(all(c("kind", "outcome", "n") %in% names(an$c5)), "table C5 counts every recorded outcome")
# the level tables and the true net rate
steps <- data.frame(major = "m", chr = c(1L, 1L, 2L, 2L), direction = c(-1L, 1L, -1L, 1L), neighbour = c("a", "b", "c", "d"), neighbour_cn = 1L, in_domain = TRUE,
                    relative_fitness_neighbour = c(-0.02, 0.03, -0.01, 0.01), relative_fitness_major = 0, residual_neighbour = 0, stringsAsFactors = FALSE)
tr <- c(m = 0.5, a = 0.5 - 0.03, b = 0.5 + 0.0, c = 0.5 - 0.01, d = 0.5 + 0.01)
lv <- kn_l2d_s_level(steps, tr)
ok(abs(lv$rms - sqrt(mean(c(0.01, 0.03, 0, 0)^2))) < 1e-12 && abs(lv$rms_sym - sqrt(mean(c(0.02, 0)^2))) < 1e-12 && abs(lv$rms_anti - sqrt(mean(c(0.01, 0)^2))) < 1e-12 && lv$n_no_true == 0L, "level table: RMS of fitted minus true step, its symmetric and antisymmetric parts, on a hand-made step table")
tr2 <- tr; tr2["a"] <- NA; lv2 <- kn_l2d_s_level(steps, tr2); ok(lv2$n_no_true == 1L, "a neighbour with no true net rate is counted")
ok(abs(kn_l2d_s_crosscheck(c(a = 1, b = 2), data.frame(karyotype = c("b", "c"), fitness = c(2 + 3e-13, 5))) - 3e-13) < 1e-15, "the cross-check of the true fitness reports the largest difference on the shared karyotypes")
nr <- child('.libPaths(c(Sys.getenv("R_LIBS"), .libPaths())); suppressPackageStartupMessages(library(karst)); S <- Sys.getenv("KN_STUDY"); source(file.path(S, "R", "kn_l2d_m1_score_Ver4.R")); beta <- 0.01; dip <- matrix(2L, 1L, 22L)
pij <- get("karst_pij_cpp", envir = asNamespace("karst")); P <- pij(2L, 2L, beta)^22; f <- 0.46
a <- kn_l2d_s_true_net_rate(f, dip, rep(beta, 22), "abm_karst"); b <- kn_l2d_s_true_net_rate(f, dip, rep(beta, 22), "abm_alfak"); c0 <- kn_l2d_s_true_net_rate(-1, dip, rep(beta, 22), "abm_karst")
saveRDS(list(a = a, b = b, c0 = c0, a_ref = log(1 + 0.1 * f * (2 * P - 1)) / 0.1, b_ref = log(1 + 0.1 * f * (2 * P - 1 - beta)) / 0.1, p_ref = (1 - beta)^2 + beta^2 / 2, p = pij(2L, 2L, beta)), commandArgs(TRUE)[1L]); cat("done\\n")', lib_rate_base, file.path(scratch, "netrate.rds"))
if (last_ok(nr)) { z <- readRDS(file.path(scratch, "netrate.rds")); ok(abs(z$a - z$a_ref) < 1e-14 && abs(z$b - z$b_ref) < 1e-14 && is.na(z$c0) && abs(z$p - z$p_ref) < 1e-12, "the true net rate = log(1 + dt f (2 P_kk - 1)) / dt (ABM-alfak: minus the mean rate); NA when f <= 0; P_kk of a diploid chromosome equals (1-b)^2 + b^2/2") } else ok(FALSE, paste("net rate child failed:", paste(utils::tail(nr$out, 3L), collapse = " | ")))
# the collector, on stub records
mkdir <- function(...) { d <- file.path(scratch, "stubs", ...); dir.create(d, recursive = TRUE, showWarnings = FALSE); d }
store <- new.env()
io <- list(fit_file = function(r) paste0("fit/", r$row_id), fc_file = function(r) paste0("fc/", r$row_id), target_file = function(r) paste0("target/", r$dataset_id), truth_file = function(r) paste0("truth/", r$dataset_id),
           has = function(f) !is.null(store[[f]]) || grepl("\\.run\\.tsv$", f) && !is.null(store[[sub("\\.run\\.tsv$", "", f)]]), read = function(f) store[[f]])
dsT <- data.frame(dataset_id = c("d1", "d2"), generator = "abm_karst", stringsAsFactors = FALSE); ftT <- data.frame(dataset_id = c("d1", "d1", "d2", "d2"), population_id = "p", base_seed = c(1L, 1L, 2L, 2L), true_rule_id = "wlen", fit_rule_id = c("wlen", "wuni", "wlen", "wuni"),
                                                                                      rate_id = "lit2", generator = "abm_karst", condition_id = "G-w0p8", design_id = "T2-i1-d1", row_id = paste0("f", 1:4), stringsAsFactors = FALSE)
for (i in 1:4) store[[paste0("fit/f", i)]] <- list(status = if (i == 4L) "error" else "ok", message = "x", map = data.frame(k = "a"), domain = c("m1", "x"), arm = ftT$fit_rule_id[i], seconds = 1,
                                                    extra = list(l2d_m1 = list(majors = "m1"), l2d_rate = list(rule_id = ftT$fit_rule_id[i], kernel_sha256 = paste0("hash_", ftT$fit_rule_id[i]))))
# L2D-M1 score fix2: the REAL nested shape of the truth record (R/kn_run2_truth_lib.R 184-185; R/kn_l2d_m1_truth_task_Ver2.R 92-93): the flags sit in `truth`, `status` at the top; the invented flat stub of Ver2 is gone
store[["truth/d1"]] <- list(dataset_id = "d1", row_id = "d1__truth", status = "ok", message = "", truth = list(dataset_id = "d1", truth_valid = TRUE, truth_valid_scope = "data set", scored_fit = TRUE, first_invalid_day = NA_real_, beta_own = 0.123456789))
store[["truth/d2"]] <- list(dataset_id = "d2", row_id = "d2__truth", status = "ok", message = "", truth = list(dataset_id = "d2", truth_valid = FALSE, truth_valid_scope = "data set", scored_fit = FALSE, first_invalid_day = 30, beta_own = 0.123456789))
tg <- list(parent = c(a = 50, b = 50), horizons = stats::setNames(lapply(1:3, function(i) list(scored_forecast = TRUE, truth_on_U = c(a = 5, b = 5), truth_out_cells = 0, S_size = 10)), c("11", "26", "70")))
store[["target/d1"]] <- tg; store[["target/d2"]] <- tg
fcT <- data.frame(dataset_id = c("d1", "d1", "d2"), base_seed = c(1L, 1L, 2L), true_rule_id = "wlen", fit_rule_id = c("wlen", NA, "wlen"), engine_rule_id = "wlen", method = c("karst", "ref_true_landscape", "karst"),
                  forecast_kind = c("own", "ref_true_landscape", "own"), rate_id = "lit2", generator = "abm_karst", condition_id = "G-w0p8", design_id = "T2-i1-d1", row_id = c("c1", "c2", "c3"), stringsAsFactors = FALSE)
store[["fc/c1"]] <- list(status = c(`11` = "ok", `26` = "ok", `70` = "no positive population at 70 (every replicate extinct)"), q = list(`11` = c(a = 0.5, b = 0.5), `26` = c(a = 0.9, b = 0.1), `70` = NULL))
store[["fc/c2"]] <- list(status = c(`11` = "ok", `26` = "ok", `70` = "ok"), q = list(`11` = c(a = 0.5, b = 0.5), `26` = c(a = 0.5, b = 0.5), `70` = c(a = 0.5, b = 0.5)))
colc <- kn_l2d_s_collect(list(datasets = dsT, fits = ftT, forecasts = fcT), io)
ok(identical(colc$fits$status, c("ok", "ok", "ok", "error")) && identical(colc$fits$truth_valid, c(TRUE, TRUE, FALSE, FALSE)), "the collector reads fit status and the truth's validity flag")
ls1 <- colc$fcs$ls[colc$fcs$row_id == "c1" & colc$fcs$horizon == 11]
ok(abs(ls1 - log(0.99 * 0.5 + 0.001)) < 1e-12, "LS of a run at one horizon is E1's log score per cell (fm_log_score) on the target record")
ok(isTRUE(colc$fcs$evaluable[colc$fcs$row_id == "c1" & colc$fcs$horizon == 26]) && !colc$fcs$evaluable[colc$fcs$row_id == "c1" & colc$fcs$horizon == 70] && !any(colc$fcs$evaluable[colc$fcs$dataset_id == "d2"]) && identical(colc$fcs$status[colc$fcs$row_id == "c3"][1L], "missing"),
   "a unit is evaluable when the run is ok at the horizon, the target is scored and the truth is valid; an extinct horizon, an invalid truth and a missing record are not")
ok(is.data.frame(colc$nochange) && nrow(colc$nochange) == 3L && all(colc$nochange$method == "no_change"), "the collector makes the no-change LS rows (one per horizon of each data set that has a target record: d1 only here)")
ok(abs(colc$nochange$ls[colc$nochange$dataset_id == "d1" & colc$nochange$horizon == 11] - log(0.99 * 0.5 + 0.001)) < 1e-12 && all(colc$nochange$evaluable), "no change: LS of q = the parent's frequencies by E1's own function (hand-computed value at horizon 11)")
ok(as.integer(colc$outcomes[["ok"]]) == 5L && as.integer(colc$outcomes[["missing"]]) == 3L, "every recorded outcome is counted (table C5)")
store[["fit/f2"]]$extra$l2d_rate$kernel_sha256 <- store[["fit/f1"]]$extra$l2d_rate$kernel_sha256       # planted: wuni's kernel hash equals wlen's
b4c <- tryCatch(kn_l2d_s_collect(list(datasets = dsT, fits = ftT, forecasts = fcT), io), error = function(e) conditionMessage(e))
ok(is.character(b4c) && grepl("B4", b4c), "B4 through the collector: a planted equal kernel hash between two rules of one data set stops the scoring")
ok(identical(kn_l2d_s_depth(c("T2-i1-d3", "T2-i3-d1")), c(3L, 1L)) && identical(kn_l2d_s_interval(c("T2-i1-d3", "T2-i3-d1")), c(1L, 3L)), "the design id gives the interval and the depth")
}

# ---- 8. the HPC scripts -------------------------------------------------------------------------------------------------------------------------------------------
if (8L %in% parts) {
cat("== 8. the HPC scripts ==\n")
hs <- file.path(study, "hpc", c("l2d_m1_common.sh", "l2d_m1_build_Ver2.sh", "l2d_m1_array_task_Ver2.sh", "l2d_m1_submit_Ver2.sh", "l2d_m1_gates_job_Ver2.sh", "l2d_m1_job_submit_Ver2.sh", "l2d_m1_sacct.sh"))
ok(all(file.exists(hs)), "the seven HPC scripts exist (build, array task, submit, gates job, job submit, sacct, common lines)")
ok(all(vapply(hs, function(f) system2("bash", c("-n", shQuote(f))) == 0L, NA)), "every script passes `bash -n`")
txt <- lapply(hs, readLines); names(txt) <- basename(hs)
all_txt <- unlist(txt)
ok(grepl("qos=xxlarge", paste(txt$l2d_m1_submit_Ver2.sh, collapse = "\n")) && grepl("qos=small --time=3-00:00:00", paste(txt$l2d_m1_submit_Ver2.sh, collapse = "\n")) && grepl("submit_hourly_add_hours.sh", paste(txt$l2d_m1_submit_Ver2.sh, collapse = "\n")), "arrays: qos xxlarge, and the add-hours monitor (qos small, 3 days, the account's submit_hourly_add_hours.sh) with every array piece")
ok(!any(grepl("--array=\\$\\{alist\\}%|--array=[^ ]*%", txt$l2d_m1_submit_Ver2.sh)) && any(grepl("a % throttle", txt$l2d_m1_submit_Ver2.sh)), "no throttle: a % in the array list is refused")
ok(all(grepl("^kn2_l2d_", c(sub("^#SBATCH --job-name=", "", grep("^#SBATCH --job-name=", all_txt, value = TRUE))))) && any(grepl('name="kn2_l2d_m1_', txt$l2d_m1_submit_Ver2.sh)), "job names start with kn2_l2d_")
ok(all(vapply(c("l2d_m1_build_Ver2.sh", "l2d_m1_array_task_Ver2.sh", "l2d_m1_gates_job_Ver2.sh"), function(n) any(grepl("kn_rscript|apptainer exec", txt[[n]])) && any(grepl("l2d_m1_common.sh", txt[[n]])), NA)), "R runs in the image through kn_rscript (or apptainer exec in the build); each script sources the common lines with the submit-folder check")
ok(any(grepl("login shell", txt$l2d_m1_submit_Ver2.sh)) && any(grepl("bash -lc", txt$l2d_m1_submit_Ver2.sh)) && any(grepl("bash -lc", txt$l2d_m1_gates_job_Ver2.sh)), "the scripts say they run through a login shell (ssh <host> 'bash -lc ...') and only submit on the login node")
ok(any(grepl("L2D_hpc_estimates", txt$l2d_m1_common.sh)) && any(grepl("L2D_hpc_actual", txt$l2d_m1_common.sh)) && any(grepl("kn_m1_estimate", txt$l2d_m1_build_Ver2.sh)) && any(grepl("kn_m1_actual", txt$l2d_m1_build_Ver2.sh)) && any(grepl("kn_m1_estimate", txt$l2d_m1_gates_job_Ver2.sh)) &&
     any(grepl("L2D_hpc_estimates.md", txt$l2d_m1_submit_Ver2.sh)) && any(grepl("L2D_hpc_actual", txt$l2d_m1_sacct.sh)), "an estimate line before and a sacct line after (log/L2D_hpc_estimates.md, log/L2D_hpc_actual.md)")
ok(any(grepl("43200", txt$l2d_m1_submit_Ver2.sh)) && any(grepl("1000G", txt$l2d_m1_submit_Ver2.sh)) && any(grepl("only at the top tier", txt$l2d_m1_submit_Ver2.sh)), "time limit at most 12:00:00; the failed-row record only at the 1000G tier")
ok(any(grepl("NODE_FAIL", txt$l2d_m1_sacct.sh)) && any(grepl("never resubmitted", txt$l2d_m1_submit_Ver2.sh)), "NODE_FAIL tasks are shown, never resubmitted")
ok(!any(grepl("srun|salloc", all_txt[!grepl("^\\s*#", all_txt)])), "no srun or salloc: nothing runs on a login node")
ok(!any(grepl("git (commit|push|add)", all_txt[!grepl("^\\s*#", all_txt)])), "no git command that changes anything")
ok(any(grepl("unset KN_L2D_TEST", txt$l2d_m1_array_task_Ver2.sh)) && any(grepl("unset KN_L2D_TEST", txt$l2d_m1_gates_job_Ver2.sh)), "no test switch reaches the container (the library-folder rules of the plug-ins stay in force)")
ok(any(grepl("results_hpc/l2d/", txt$l2d_m1_array_task_Ver2.sh)) && !any(grepl("results/run2", txt$l2d_m1_array_task_Ver2.sh[!grepl("^\\s*#", txt$l2d_m1_array_task_Ver2.sh)])), "records go under results_hpc/l2d/<label>/, never under the stage-2 folder")
ok(any(grepl("ln -sfn", txt$l2d_m1_submit_Ver2.sh)) && any(grepl("nodes_by_rate", txt$l2d_m1_array_task_Ver2.sh)), "the fit array reads node files through nodes_by_rate/<rate>/ (links to the truth task's files)")
ok(!any(grepl("l2d_m1t", all_txt)) && any(grepl("\\[pcg\\]", txt$l2d_m1_array_task_Ver2.sh)) && any(grepl("share l2d_m1p", txt$l2d_m1_submit_Ver2.sh)), "finding 6: one label for the timing unit and the pilot (l2d_m1p_<date>); no l2d_m1t label is left in any script")
js <- txt$l2d_m1_job_submit_Ver2.sh; i_est <- grep("L2D_hpc_estimates.md", js); i_sb <- grep("sbatch --parsable", js)
ok(length(i_est) >= 1L && length(i_sb) == 1L && max(i_est[!grepl("^\\s*#", js[i_est])]) < i_sb, "finding 7: the job submitter appends the estimate line before sbatch (build and gates)")
ok(any(grepl("nodes-expected", txt$l2d_m1_submit_Ver2.sh)) && any(grepl("node links exist", txt$l2d_m1_submit_Ver2.sh)), "remark 17: a fit array is refused when fewer node links exist than --nodes-expected")
ok(any(grepl("KN_GATE_BLOCKS:\\?", txt$l2d_m1_gates_job_Ver2.sh)) && !any(grepl("seq -s", txt$l2d_m1_gates_job_Ver2.sh)), "finding 8: the gates job takes an explicit list of blocks (no 1 .. N)")
aw <- txt$l2d_m1_submit_Ver2.sh; aw <- aw[!grepl("^\\s*#", aw) & grepl("awk", aw)]
ok(length(aw) >= 1L && all(grepl("manifest|mf_sha|sha256sum", aw)), "finding 5: awk touches the manifest (a plain table) and nothing else")
tb <- readLines(file.path(study, "R", "kn_l2d_m1_tables_Ver2.R")); mr <- tb[grepl("note_sha256 = KL2DM1\\$note_sha256", tb)]
ok(length(mr) == 1L && !grepl('split = "development"', mr), "finding 5: the manifest row of the builder has no split column")
ok(any(grepl("5 3 | 3 \\|4\\|5", txt$l2d_m1_array_task_Ver2.sh)) || any(grepl("3\\|4\\|5\\)", txt$l2d_m1_array_task_Ver2.sh)), "no retry after exit 3, 4 or 5")
}

# ---- 9. static guard check, the gate-map picker behind the guard, hashes -------------------------------------------------------------------------------------------
if (9L %in% parts) {
cat("== 9. static check and the guard ==\n")
source(file.path(study, "R", "kn_split_guard_check.R"))
newf <- file.path(study, "R", c("kn_l2d_m1_engine_Ver2.R", "kn_l2d_m1_gates_Ver2.R", "kn_l2d_m1_score_Ver4.R", "tests/test_kn_l2d_m1_c_Ver4.R"))
chk <- kn_split_guard_static_check(newf)
ok(chk$scanned == 4L && length(chk$unguarded) == 0L, sprintf("static check (kn_split_guard_check.R): scanned %d R files, %d read populations or data sets, %d call the guard, %d do not", chk$scanned, chk$readers, chk$guarded, length(chk$unguarded)))
# the picker of the gate maps, behind a started guard, on synthetic stored records (development ids of the stage-2 form; contents made up)
pick <- '
.libPaths(c(Sys.getenv("R_LIBS"), .libPaths())); Sys.setenv(KN_STUDY = Sys.getenv("KN_STUDY"))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R")); suppressPackageStartupMessages(library(digest))
source(file.path(KN_STUDY, "R", "kn_split_guard.R")); source(file.path(KN_STUDY, "R", "kn_run2_lib.R")); source(file.path(KN_STUDY, "R", "kn_l2d_m1_gates_Ver2.R"))
root <- Sys.getenv("KN_SCRATCH"); kn_guard_install(sealed = file.path(KN_STUDY, "isolation", "SEALED.tsv"), allowed = c(KN_ALLOWED, root), strict = TRUE)
seeds <- 165201:165205; ids <- sprintf("abm_karst__G-w0p8__S%d__r1__T2-i2-d3", seeds)
tab <- data.frame(row_id = paste0(ids, "__fit__karst__both__default"), kind = "fit", method = "karst", arm = "both", variant = "default", rate_id = "r1", generator = "abm_karst", design_id = "T2-i2-d3",
                  condition_id = "G-w0p8", base_seed = seeds, dataset_id = ids, split = "development", task = seq_along(ids), stringsAsFactors = FALSE)
tf <- file.path(root, "pick_table.tsv"); utils::write.table(tab, tf, sep = "\t", quote = FALSE, row.names = FALSE)
dsr <- file.path(root, "pick_datasets"); fr <- file.path(root, "pick_run2"); dir.create(file.path(dsr, "abm_karst"), recursive = TRUE, showWarnings = FALSE); dir.create(file.path(fr, "fits", "karst", "r1"), recursive = TRUE, showWarnings = FALSE)
for (i in seq_along(ids)) {
  cts <- matrix(c(100, 5, 3, 120, 6, 2), 3, 2, dimnames = list(paste0(i, c(".a", ".b", ".c")), c("0", "30")))
  saveRDS(list(dataset_id = ids[i], counts = cts, days = c(0, 30), days_rel = c(0, 30), depth = 640, cutoff_day = 30, t0 = 0), file.path(dsr, "abm_karst", paste0(ids[i], ".rds")))
  f <- file.path(fr, "fits", "karst", "r1", paste0(tab$row_id[i], ".rds"))
  if (i != 2L) { saveRDS(list(status = "ok", map = if (i == 3L) NULL else data.frame(k = rownames(cts), mean = 0.5, in_domain = TRUE)), f); writeLines("done", paste0(f, ".run.tsv")) }       # base seed 2: no record; 3: no map
}
g <- kn_split_guard_start(tf); kn_run2_assert_guard()
sel <- kn_l2d_g_pick_maps(g, dsr, fr)
r1 <- list(seeds = vapply(sel$items, function(i) i$base_seed, 1L), skipped = sel$skipped, active = kn_split_guard_active(), has_parent = all(vapply(sel$items, function(i) length(i$parent) > 0L, NA)))
r2 <- tryCatch(kn_l2d_g_pick_maps(g[g$base_seed %in% 165201:165203, ], dsr, fr), error = function(e) conditionMessage(e))
saveRDS(list(r1 = r1, r2 = r2), commandArgs(TRUE)[1L]); cat("done\\n")'
r <- child(pick, lib_rate_base, file.path(scratch, "pick.rds"), c(paste0("KN_SCRATCH=", scratch)))
if (last_ok(r)) { z <- readRDS(file.path(scratch, "pick.rds"))
  ok(identical(z$r1$seeds, c(165201L, 165204L, 165205L)) && length(z$r1$skipped) == 2L && z$r1$active && z$r1$has_parent, "the gate maps are the first three development base seeds with a completed fit that has a map (165202 has no record, 165203 no map: the next seeds are taken and listed), read behind the started guard")
  ok(is.character(z$r2) && grepl("only 1 gate maps", z$r2), "with too few usable maps the picker stops") } else ok(FALSE, paste("pick child failed:", paste(utils::tail(r$out, 4L), collapse = " | ")))
# hashes of what this step wrote (the log records them again, computed last)
cat("   sha256 of the step's files:\n")
for (f in c("R/kn_l2d_m1_engine_Ver2.patch", "R/kn_l2d_m1_engine_Ver2.R", "R/kn_l2d_m1_gates_Ver2.R", "R/kn_l2d_m1_score_Ver4.R", "R/tests/test_kn_l2d_m1_c_Ver4.R", list.files(file.path(study, "hpc"), "^l2d_m1_.*[.]sh$", full.names = FALSE) |> (\(x) file.path("hpc", x))()))
  cat(sprintf("     %s  %s\n", sha(file.path(study, f)), f))
}
# ---- 10. the scorer on records of the real shape (L2D-M1 score fix2) ----------------------------------------------------------------------------------------------
# Synthetic records only, in the shapes the real tasks write: the fit record (status, map or NULL, domain, extra$l2d_m1 read-outs, extra$l2d_rate), the forecast record (status by horizon, q, or NULL q), the target record, and the
# truth record (status, truth = list(truth_valid, scored_fit, ...); status error with a NULL truth). One round of 12 base seeds x 3 designs; true rule wlen, fit rules wlen, wuni, wlenrev. The collector reads through a stub io; no file,
# no design table and no split guard is touched.
if (10L %in% parts) {
cat("== 10. the scorer on records of the real shape: collect and analyse ==\n")
for (f in c("kn_measures.R", "kn_forecast_measures.R", "kn_l2d_m1_score_Ver4.R")) source(file.path(study, "R", f))
wt <- utils::read.delim(file.path(study, "design", "tables", "l2d_m1_weights.tsv"), colClasses = c(rule_id = "character"))
W <- lapply(stats::setNames(nm = KL2DS$rules), function(r) wt$w[wt$rule_id == r]); beta <- 0.00049
mk_ro <- function(wA, kappa, scale_curv = 0, noise = 0) {
  xt <- kn_l2d_s_xt(wA, W$wuni); sig <- -kappa * xt + noise
  steps <- do.call(rbind, lapply(1:22, function(c) data.frame(major = "m1", chr = c, direction = c(-1L, 1L), neighbour = paste0("n", c, c(-1, 1)), neighbour_cn = c(1L, 3L), in_domain = TRUE,
                                                               relative_fitness_neighbour = sig[c] + c(-0.01, 0.01), relative_fitness_major = 0, residual_neighbour = 0, stringsAsFactors = FALSE)))
  co <- data.frame(name = c("intercept", paste0("dosage_c", 1:22), paste0("curvature_c", 1:22), "shell"), group = c(0, rep(1, 22), rep(2, 22), 4), estimate = c(0, 0.1 + 0 * xt, 0.2 - 0.8 * kappa * xt, 0), stringsAsFactors = FALSE)
  list(majors = "m1", coefficients = co, scales = c(dosage = 0.5, curvature = 0.4 * exp(scale_curv), interaction = 1, residual = 0.3), steps = steps)
}
RULES <- c("wlen", "wuni", "wlenrev"); DESIGNS <- c("T2-i1-d1", "T2-i2-d2", "T2-i3-d3"); N_BASE <- 12L
Q <- list(`wlen|wlen` = c(a = 0.7, b = 0.3), `wuni|wuni` = c(a = 0.5, b = 0.5), `wuni|wlen` = c(a = 0.5, b = 0.5), `wlenrev|wlenrev` = c(a = 0.3, b = 0.7))
HZ <- c("11", "26", "70")
# special data sets of the round, by (base seed, design): error fits, invalid truth, fits without a map, no read-outs, forecasts with no start cell
SP <- list(err = c(1L, 1L), bad = c(2L, 1L), nomap = c(3L, 1L), noro = c(4L, 2L), nostart = c(5L, 3L))
mk_round <- function(truth_kind = "real") {
  set.seed(11); store <- new.env(); ds <- list(); ft <- list(); fc <- list()
  for (b in seq_len(N_BASE)) for (d in 1:3) {
    id <- sprintf("abm_karst__G-w0p8__S%d__lit2__wlen__%s", 165200L + b, DESIGNS[d]); is_sp <- function(k) identical(c(b, d), SP[[k]])
    ds[[id]] <- data.frame(dataset_id = id, generator = "abm_karst", stringsAsFactors = FALSE)
    # the truth record
    nodes <- data.frame(karyotype = c("a", "b"), fitness = c(0.4, 0.5), secret = "SECRET-NODE", stringsAsFactors = FALSE)
    tru <- list(dataset_id = id, truth_valid = !is_sp("bad"), truth_valid_scope = "data set", scored_fit = !is_sp("bad"), first_invalid_day = if (is_sp("bad")) 30 else NA_real_, beta_own = 0.123456789, nodes = nodes)
    store[[paste0("truth/", id)]] <- if (is_sp("err")) list(dataset_id = id, row_id = paste0(id, "__truth"), status = "error", message = "data set unusable: a training day has no cells", truth = NULL)
                                     else list(dataset_id = id, row_id = paste0(id, "__truth"), status = "ok", message = "", truth = tru)
    if (truth_kind == "none") rm(list = paste0("truth/", id), envir = store)
    for (fr in RULES) {
      rid <- paste0(id, "__fit__karst__", fr, "__default")
      ft[[rid]] <- data.frame(dataset_id = id, population_id = paste0("pop", b), base_seed = b, true_rule_id = "wlen", fit_rule_id = fr, rate_id = "lit2", generator = "abm_karst", condition_id = "G-w0p8", design_id = DESIGNS[d], row_id = rid, stringsAsFactors = FALSE)
      k <- switch(fr, wlen = 0.003, wlenrev = -0.003, wuni = 0)
      ro <- if (is_sp("noro")) NULL else mk_ro(W[[fr]], k, if (fr == "wlen") 0 else 0.2, 1e-5 * stats::rnorm(22))
      ex <- list(l2d_m1 = ro, l2d_rate = list(rule_id = fr, kernel_sha256 = paste0("hash_", fr), beta_chr = rep(beta, 22)))
      store[[paste0("fit/", rid)]] <- if (is_sp("err")) list(status = "error", message = "A timepoint has no cell inside the model domain. Timepoint t1: none of its 65 cells lies within one step of a major karyotype", map = NULL, domain = NULL, extra = NULL)
        else if (is_sp("nomap")) list(status = "ok", message = "", map = NULL, no_map_reason = "no frequent karyotypes detected for minobs = 10", domain = c("m1", "x"), arm = fr, seconds = 1, extra = c(ex, list(no_map = TRUE)))
        else list(status = "ok", message = "", map = data.frame(k = c("a", "b"), mean = 0.5, in_domain = TRUE), domain = c("m1", "x"), arm = fr, seconds = 1, extra = ex)
    }
    tg <- list(parent = c(a = 50, b = 50), horizons = stats::setNames(lapply(HZ, function(h) list(scored_forecast = TRUE, truth_on_U = c(a = 7, b = 3), truth_out_cells = 0, S_size = 10)), HZ))
    store[[paste0("target/", id)]] <- tg
    runs <- list(c("wlen", "wlen"), c("wuni", "wuni"), c("wuni", "wlen"), c("wlenrev", "wlenrev"))
    for (j in seq_along(runs)) {
      rid <- sprintf("%s__fc__karst__f-%s_e-%s__none", id, runs[[j]][1L], runs[[j]][2L])
      fc[[rid]] <- data.frame(dataset_id = id, base_seed = b, true_rule_id = "wlen", fit_rule_id = runs[[j]][1L], engine_rule_id = runs[[j]][2L], method = "karst", forecast_kind = "own", rate_id = "lit2", generator = "abm_karst", condition_id = "G-w0p8", design_id = DESIGNS[d], row_id = rid, stringsAsFactors = FALSE)
      msg <- if (is_sp("err")) "fit failed: A timepoint has no cell inside the model domain" else if (is_sp("nomap")) "fit has no map: no frequent karyotypes detected for minobs = 10" else if (is_sp("nostart")) "no start cell on the map" else NA_character_
      store[[paste0("fc/", rid)]] <- if (!is.na(msg)) list(status = stats::setNames(rep(msg, 3L), HZ), q = NULL, run_status = "error", message = msg)
        else list(status = stats::setNames(rep("ok", 3L), HZ), q = stats::setNames(rep(list(Q[[paste(runs[[j]], collapse = "|")]]), 3L), HZ), run_status = "ok", message = "")
    }
    rid <- paste0(id, "__fc__ref_true_landscape__e-wlen__none")
    fc[[rid]] <- data.frame(dataset_id = id, base_seed = b, true_rule_id = "wlen", fit_rule_id = NA_character_, engine_rule_id = "wlen", method = "ref_true_landscape", forecast_kind = "ref_true_landscape", rate_id = "lit2", generator = "abm_karst", condition_id = "G-w0p8", design_id = DESIGNS[d], row_id = rid, stringsAsFactors = FALSE)
    store[[paste0("fc/", rid)]] <- list(status = stats::setNames(rep("ok", 3L), HZ), q = stats::setNames(rep(list(c(a = 0.7, b = 0.3)), 3L), HZ), run_status = "ok", message = "")
  }
  io <- list(fit_file = function(r) paste0("fit/", r$row_id), fc_file = function(r) paste0("fc/", r$row_id), target_file = function(r) paste0("target/", r$dataset_id), truth_file = function(r) paste0("truth/", r$dataset_id),
             has = function(f) !is.null(store[[f]]) || grepl("\\.run\\.tsv$", f) && !is.null(store[[sub("\\.run\\.tsv$", "", f)]]), read = function(f) store[[f]])
  list(tabs = list(datasets = do.call(rbind, ds), fits = do.call(rbind, ft), forecasts = do.call(rbind, fc)), io = io, store = store)
}
rd <- mk_round()
msgs <- character(0)
colr <- withCallingHandlers(kn_l2d_s_collect(rd$tabs, rd$io), message = function(m) { msgs <<- c(msgs, conditionMessage(m)); invokeRestart("muffleMessage") })
tt <- colr$truth_counts
tv <- function(measure) tt$n_fits[tt$measure == measure]
ok(tv("fits") == 108L && tv("truth record found") == 108L && tv("truth valid") == 102L, sprintf("truth counts of the cell: %d fits, %d with a truth record found, %d valid (the real nested record)", tv("fits"), tv("truth record found"), tv("truth valid")))
ok(sum(grepl("^truth not valid: record status error \\(data set unusable", tt$measure)) == 1L && tv(tt$measure[grepl("^truth not valid: record status error", tt$measure)]) == 3L && tv("truth not valid: truth_valid FALSE and scored_fit FALSE") == 3L,
   "not valid by reason: a record with status error and a NULL truth (3 fits), and truth_valid / scored_fit FALSE (3 fits)")
ok(tt$n_data_sets[grepl("^data sets evaluable", tt$measure)] == 34L, "34 of 36 data sets are evaluable (an ok fit and a valid truth; the error data set and the invalid-truth data set are not)")
ok(any(grepl("truth records per cell", msgs)) && any(grepl("forecast units", msgs)), "the counts are printed (per cell, and the forecast units by reason)")
ok(!any(grepl("0.123456789|SECRET-NODE", msgs)) && !any(grepl("0.123456789|SECRET-NODE", unlist(lapply(colr, function(x) if (is.data.frame(x)) unlist(x) else NULL)))) &&
     all(c("truth_valid", "truth_found", "truth_scored_fit", "truth_reason") %in% names(colr$fits)) && !any(c("beta_own", "nodes", "truth_valid_scope", "first_invalid_day") %in% names(colr$fits)),
   "nothing of the truth object but the two flags is printed or kept (no beta_own, no node table, no scope text in the messages or in the tables)")
ok(sum(colr$fits$status == "error") == 3L && sum(colr$fits$no_map) == 3L && all(colr$fits$note[colr$fits$status == "error"] != "") && all(grepl("^no map:", colr$fits$note[colr$fits$no_map])), "the fit table counts the 3 fits in error and the 3 fits without a map, each with a short note")
ur <- colr$unit_reasons; nu <- function(re) sum(ur$n[ur$reason == re & ur$method == "karst"])
ok(nu("run not ok: no start cell on the map") == 12L && nu("run not ok: fit has no map") == 12L && nu("run not ok: fit ended in error") == 12L && nu("truth not valid") == 12L,
   "forecast units are counted by reason: no start cell (12 = 4 runs x 3 horizons), fit has no map (12), fit ended in error (12), truth not valid (12)")
c5 <- kn_l2d_s_c5_table(colr)
ok(all(c("kind", "outcome", "n", "class") %in% names(c5)) && all(c("fit has no map", "no start cell on the map", "fit ended in error") %in% c5$class) && c5$n[c5$class == "no start cell on the map"] == 12L, "table C5 names the classes: fit has no map, no start cell on the map, fit ended in error")
ok(identical(kn_l2d_s_fc_status(c(`11` = "ok"), "26"), "missing horizon in the record") && identical(kn_l2d_s_status_class("missing horizon in the record"), "no entry for the horizon"), "a forecast record without an entry for the horizon is counted, not a subscript error")
an <- kn_l2d_s_analyse(colr, "pilot", weights = W, beta_of_rate = function(r) beta)
oc <- an$outcomes; row_of <- function(stat, pair = NULL) { x <- oc[oc$statistic == stat & (is.null(pair) | grepl(pair, oc$pair)), ]; x[1L, ] }
q1 <- row_of("Q1-move", "wlen vs wuni")
ok(q1$n_base == N_BASE && q1$row == "UP" && abs(q1$median - 0.003) < 1e-4, sprintf("Q1-move on the real shapes: n_base = %d (> 0, all 12 base seeds), UP, median %.5f (planted 0.003)", q1$n_base, q1$median))
ok(all(oc$n_base[oc$statistic %in% c("Q1-move", "Q2-curv", "Q2-dos") & grepl("wlen vs wuni|wlenrev vs wlen|wuni vs wlen", oc$pair)] > 0L, na.rm = TRUE), "n_base > 0 on every Q1 and Q2 row of the read pairs")
ok(row_of("Q2-curv", "wlen vs wuni")$row == "UP" && row_of("Q2-dos", "wlen vs wuni")$row == "NONE" && grepl("mostly in curvature", row_of("Q2-share", "wlen vs wuni")$row), "Q2-curv UP, Q2-dos NONE, Q2-share mostly in curvature")
q3 <- oc[oc$statistic == "Q3-gain", ]; q3c <- oc[oc$statistic == "Q3-cancel", ]; q4 <- oc[oc$statistic == "Q4-cost", ]
ok(q3$n_base == N_BASE && q3$row == "UP" && q3c$n_base == N_BASE && q3c$row == "NONE" && all(q4$n_base == N_BASE) && all(q4$row == "DOWN"), sprintf("Q3-gain UP (%.3f), Q3-cancel NONE, Q4-cost DOWN (%.3f), each on all 12 base seeds (forecast units)", q3$median, q4$median[1L]))
pc <- an$pair_counts; pcn <- function(re, pr = "wlen vs wuni") sum(pc$n[pc$pair == pr & pc$reason == re])
ok(pcn("used") == 32L && pcn("used (a fit without a map; its read-outs are intact)") == 1L && pcn("skipped: a fit of the pair is not ok (error or no completed record)") == 1L && pcn("skipped: truth not valid") == 1L &&
     pcn("skipped: no usable read-outs (no read-outs in the record)") == 1L, "pair counts (wlen vs wuni): 32 used, 1 used with a fit without a map, 1 skipped for a fit in error, 1 for an invalid truth, 1 for missing read-outs; 36 in all")
ok(sum(pc$n[pc$pair == "wlen vs wuni"]) == 36L, "every data set of the cell is counted once in a pair (36)")
# the level table, on stub populations
lvl <- kn_l2d_s_level_table(colr, function(r) list(), function(pop, labs, gen) stats::setNames(0.001 * seq_along(labs), labs), weights = W)
lc <- attr(lvl, "level_counts"); lcn <- function(re) sum(lc$n[startsWith(lc$reason, re)])
ok(nrow(lvl) == 99L && lcn("used") == 99L && lc$n[lc$reason == "used (a fit without a map; its read-outs are intact)"] == 3L && lcn("skipped: fit not ok") == 3L && lcn("skipped: truth not valid") == 3L && lcn("skipped: no usable read-outs") == 3L,
   "level table: 99 fits used (3 of them without a map), 3 skipped (fit not ok), 3 (truth not valid), 3 (no read-outs): each skip counted")
# the cross-check reads the node table in rec$truth
cr <- kn_l2d_s_cross_all(colr, rd$io, function(g, p) list(), function(pop, K, g) c(0.4 + 2e-13, 0.5), function(l) matrix(1L, length(l), 22L))
ok(length(cr) == 34L && all(abs(cr - 2e-13) < 1e-15), "the cross-check reads rec$truth$nodes for the 34 data sets with a valid truth (largest difference 2e-13)")
ok(has_err(kn_l2d_s_cross_all(colr, list(truth_file = function(r) "truth/x", read = function(f) list(status = "ok", truth = list(truth_valid = TRUE)), has = function(f) TRUE), function(g, p) list(), function(pop, K, g) 1, function(l) matrix(1L, length(l), 22L))),
   "a truth object without a node table stops the cross-check with a message")
# the STOPs
stop_msg <- function(expr) tryCatch({ expr; NA_character_ }, error = function(e) conditionMessage(e))
rd2 <- mk_round(); for (id in rd2$tabs$datasets$dataset_id) rd2$store[[paste0("truth/", id)]] <- list(dataset_id = id, row_id = paste0(id, "__truth"), status = "error", message = "data set unusable: a training day has no cells", truth = NULL)
m2 <- stop_msg(kn_l2d_s_collect(rd2$tabs, rd2$io, verbose = FALSE))
ok(grepl("^STOP", m2) && grepl("no evaluable data set", m2) && grepl("record status error", m2), "STOP when a cell with ok fits has no evaluable data set (every truth record has status error): the message names the reason")
rd3 <- mk_round(); rm(list = paste0("truth/", rd3$tabs$datasets$dataset_id[20L]), envir = rd3$store)
m3 <- stop_msg(kn_l2d_s_collect(rd3$tabs, rd3$io, verbose = FALSE)); ok(grepl("^STOP", m3) && grepl("no truth file", m3) && grepl(rd3$tabs$datasets$dataset_id[20L], m3, fixed = TRUE), "STOP when a planned truth file is missing for an ok fit (the id is named)")
rd4 <- mk_round("none"); m4 <- stop_msg(kn_l2d_s_collect(rd4$tabs, rd4$io, verbose = FALSE)); ok(grepl("^STOP", m4) && grepl("no truth file", m4), "STOP when no truth file exists at all")
# a missing truth file for a data set that has no ok fit (all three fits in error) is also a planned truth file, but only ok fits stop the scorer: the error data set (1,1) keeps its record and its fits are not ok
rd5 <- mk_round(); rm(list = paste0("truth/", rd5$tabs$datasets$dataset_id[1L]), envir = rd5$store)
c5b <- tryCatch(kn_l2d_s_collect(rd5$tabs, rd5$io, verbose = FALSE), error = function(e) e)
ok(!inherits(c5b, "error") && any(c5b$truth_counts$measure == "truth not valid: truth file missing"), "a missing truth file of a data set whose fits all ended in error is counted (truth file missing), not a STOP")
# the old invented flat stub, a missing flag, and a flag that only `$` partial matching would find
flat <- function(rec) { r <- mk_round(); for (id in r$tabs$datasets$dataset_id) r$store[[paste0("truth/", id)]] <- rec; r }
rf <- flat(list(truth_valid = TRUE, scored_fit = TRUE)); mf <- stop_msg(kn_l2d_s_collect(rf$tabs, rf$io, verbose = FALSE))
ok(grepl("^STOP", mf) && grepl("record status missing", mf), "the flat stub of Ver2 (flags at the top, no status) is no longer read as valid: not valid with a reason, then the STOP")
rg <- flat(list(status = "ok", message = "", truth = list(nodes = data.frame(karyotype = "a", fitness = 1)))); mg <- stop_msg(kn_l2d_s_collect(rg$tabs, rg$io, verbose = FALSE))
ok(grepl("^STOP", mg) && grepl("flag missing or not TRUE/FALSE", mg), "a truth object with no flags is not valid with a reason (not a silent FALSE), then the STOP")
rp <- flat(list(status = "ok", message = "", truth = list(truth_valid_scope = "data set", scored_fit = TRUE))); mp <- stop_msg(kn_l2d_s_collect(rp$tabs, rp$io, verbose = FALSE))
ok(grepl("^STOP", mp) && grepl("flag missing or not TRUE/FALSE \\(truth_valid bad", mp), "truth_valid absent while truth_valid_scope is present: not matched by `$` partial matching")
ok(identical(kn_l2d_s_truth_read(list(truth_file = function(r) "f", has = function(f) TRUE, read = function(f) list(status = "ok", truth = list(truth_valid = TRUE, scored_fit = FALSE))), NULL)$reason, "scored_fit FALSE"), "truth_valid TRUE with scored_fit FALSE is not valid (reason: scored_fit FALSE)")
# ---- L2D-M1 score fix3: the new tables rebuild the outcome rows -----------------------------------------------------------------------------------------------------
pb <- an$per_base; bs <- an$boot_settings; q34 <- an$q34_units; fu <- an$forecast_units
rows_ok <- oc[is.finite(oc$median) & oc$statistic != "Q2-share", ]
ok(is.data.frame(pb) && is.data.frame(bs) && is.data.frame(q34) && is.data.frame(fu), "analyse returns the four new tables (forecast_units, per_base, boot_settings, q34_units)")
ok(!any(grepl("split", c(names(pb), names(bs), names(q34), names(fu)), ignore.case = TRUE)) && !any(c("beta_own", "nodes", "truth_valid") %in% c(names(pb), names(bs), names(q34), names(fu))), "no `split` column and no truth field in any new table")
rb <- vapply(seq_len(nrow(oc)), function(i) { if (oc$statistic[i] == "Q2-share" || !is.finite(oc$median[i])) return(NA)
  x <- pb[pb$outcome_row == i, ]; nrow(x) == oc$n_base[i] && identical(unname(stats::median(x$s_b)), unname(oc$median[i])) }, NA)
ok(all(rb[!is.na(rb)]) && sum(!is.na(rb)) == nrow(rows_ok) && nrow(rows_ok) >= 12L, sprintf("the median of the per-base-seed s_b equals the outcome row's median exactly, and its count equals n_base, on all %d rows of Q1-Q4", sum(!is.na(rb))))
ok(all(pb$n_units >= 1L, na.rm = TRUE) && !any(is.na(pb$outcome_row)) && all(!is.na(pb$n_units)), "every per-base-seed value has its n (data sets or units) and the row number of outcome_rows")
# Q3/Q4: rebuilt from the per-unit forecast table alone
pspec <- function(txt) { m <- regmatches(txt, regexec("^LS\\(([a-z0-9]+),([a-z0-9]+)\\) - LS\\(([a-z0-9]+),([a-z0-9]+)\\)$", txt))[[1L]]; list(a = m[2:3], b = m[4:5]) }
rebuild_q34 <- function(i) { sp <- pspec(oc$pair[i]); cl <- oc$cell[i]
  f <- fu[fu$cell == cl & fu$method == "karst", ]; pick <- function(r) { x <- f[f$fit_rule == r[1L] & f$engine_rule == r[2L], ]; stats::setNames(x$ls, x$unit) }
  xa <- pick(sp$a); xb <- pick(sp$b); k <- intersect(names(xa), names(xb)); d <- xa[k] - xb[k]; bsd <- f$base_seed[match(sub(" [0-9.]+$", "", k), f$dataset_id)]
  stats::median(tapply(d, bsd, mean)) }
q34i <- which(oc$statistic %in% c("Q3-gain", "Q3-cancel", "Q4-cost"))
ok(length(q34i) == 3L && all(vapply(q34i, function(i) abs(rebuild_q34(i) - oc$median[i]) < 1e-15, NA)), sprintf("the %d Q3/Q4 medians are rebuilt exactly from the per-unit forecast table alone (pair text -> runs -> unit differences -> mean per base seed -> median)", length(q34i)))
ok(all(vapply(q34i, function(i) { u <- q34[q34$outcome_row == i, ]; s <- tapply(u$diff, u$base_seed, mean); pbi <- pb[pb$outcome_row == i, ]; all(abs(unname(s[pbi$base_seed]) - pbi$s_b) < 1e-15) && nrow(u) > 0L }, NA)), "the unit differences of each Q3/Q4 row average, per base seed, to its s_b")
ok(all(c("cell", "unit", "dataset_id", "base_seed", "true_rule", "fit_rule", "engine_rule", "method", "horizon", "ls") %in% names(fu)) && all(is.finite(fu$ls)) && !anyDuplicated(fu[fu$method == "karst", c("unit", "fit_rule", "engine_rule")]) && any(fu$method == "ref_true_landscape"),
   sprintf("the per-unit forecast table: %d evaluable units with the pairing keys (unit, fit rule, engine rule), finite log scores, the references beside", nrow(fu)))
# Q1, Q2: rebuilt from pair_flat (the per-data-set table of the pairs)
pf <- an$pair_flat; i1 <- which(oc$statistic == "Q1-move" & oc$pair == "wlen vs wuni")
x <- pf[pf$pair == "wlen vs wuni", ]; sbv <- tapply(x$A1, x$base_seed, mean)
ok(abs(stats::median(sbv) - oc$median[i1]) < 1e-15 && identical(sort(as.character(pb$base_seed[pb$outcome_row == i1])), sort(names(sbv))), "Q1-move rebuilt from the per-data-set pair table equals the row's median (and the same base seeds)")
# the bootstrap: the settings table reproduces the interval exactly
rb2 <- vapply(seq_len(nrow(oc)), function(i) { if (oc$statistic[i] == "Q2-share" || is.na(oc$lo[i])) return(NA)
  b <- bs[bs$outcome_row == i, ]; x <- pb[pb$outcome_row == i, ]; if (nrow(b) != 1L || b$status != "bootstrapped") return(FALSE)
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE); old <- if (had) get(".Random.seed", envir = globalenv()) else NULL; kd <- RNGkind(); RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(b$seed)
  idx <- matrix(sample.int(b$n_base, b$n_base * b$n_boot, replace = TRUE), nrow = b$n_boot); v <- x$s_b[order(x$position)]
  bm <- if (requireNamespace("matrixStats", quietly = TRUE)) matrixStats::rowMedians(matrix(v[idx], nrow = b$n_boot)) else apply(matrix(v[idx], nrow = b$n_boot), 1L, stats::median)
  q <- stats::quantile(bm, c((1 - b$conf) / 2, 1 - (1 - b$conf) / 2), names = FALSE); do.call(RNGkind, as.list(kd)); if (had) assign(".Random.seed", old, envir = globalenv())
  b$seed == kn_run2_seed(b$key) && b$n_base == length(v) && identical(q[1L], oc$lo[i]) && identical(q[2L], oc$hi[i]) }, NA)
ok(sum(!is.na(rb2)) >= 10L && all(rb2[!is.na(rb2)]), sprintf("the bootstrap settings (key, seed, resampling call, quantile type) reproduce lo and hi exactly on all %d bootstrapped rows", sum(!is.na(rb2))))
shr <- which(oc$statistic == "Q2-share" & grepl("^mostly", oc$row))
if (length(shr)) { i <- shr[1L]; a1 <- pb[pb$outcome_row == i & pb$statistic == "Q2-share:A1", ]; aq <- pb[pb$outcome_row == i & pb$statistic == "Q2-share:Aq", ]
  ok(abs(stats::median(aq$s_b) / stats::median(a1$s_b) - oc$median[i]) < 1e-15 && nrow(bs[bs$outcome_row == i, ]) == 1L, "Q2-share: the ratio of the medians of the Aq and A1 per-base values equals the row; its bootstrap settings are written") }
ok(all(c("seed", "status", "resample_call", "quantile_call", "rng") %in% names(bs)) && all(bs$status %in% c("bootstrapped", "fail", "UNCLEAR (counts)") | grepl("^table only", bs$status)), "the settings table names seed, status, resampling call, quantile call and RNG for every row")
# no computation changed: Ver3 on the same collected records gives the same outcome rows and tables
e3 <- new.env(parent = globalenv()); sys.source(file.path(study, "R", "kn_l2d_m1_score_Ver3.R"), envir = e3)
an3 <- e3$kn_l2d_s_analyse(colr, "pilot", weights = W, beta_of_rate = function(r) beta)
ok(identical(an3$outcomes, an$outcomes) && identical(an3$c1, an$c1) && identical(an3$c2, an$c2) && identical(an3$c3, an$c3) && identical(an3$c4, an$c4) && identical(an3$c5, an$c5) && identical(an3$pair_flat, an$pair_flat) && identical(an3$pair_counts, an$pair_counts),
   "Ver4 changes no computation: outcome rows, C1-C5, the pair table and the pair counts are identical to Ver3's on the same records")
an4b <- kn_l2d_s_analyse(colr, "pilot", weights = W, beta_of_rate = function(r) beta)
ok(identical(an4b$per_base, an$per_base) && identical(an4b$boot_settings, an$boot_settings) && identical(an4b$q34_units, an$q34_units), "a second analyse run gives the same trace tables (the trace is reset, not accumulated)")
# the script file parses and its function names are the ones the job runs
ok(is.expression(parse(file.path(study, "R", "kn_l2d_m1_score_Ver4.R"))), "R/kn_l2d_m1_score_Ver4.R parses")
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
if (fails > 0L) quit(status = 1L)
