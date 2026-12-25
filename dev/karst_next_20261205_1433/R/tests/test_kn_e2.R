# Tests of the stage-2 method plug-ins (step E2): unit tests and an end-to-end run through the shared runner (R/kn_run2_task.R).
#   KN_E2_LIB_KARST=<library with karst 1.1.4 rc> KN_E2_LIB_DEV=<library with alfakR f93b2d2> KN_E2_LIB_MAIN=<library with alfakR 4ad82b0> \\
#     Rscript R/tests/test_kn_e2.R
#   (alfakR libraries built from the public repository https://github.com/Richard-Beck/alfakR, git archive of the two commits)
#   (both optional: a group whose library is missing is reported as SKIP, never as PASS)
# SYNTHETIC data only: populations are made-up mixtures of a founder and its neighbours that grow by the real landscape of a
# calibration base seed (160001-160003, never a design seed), with cell counts drawn from them. No population or data set of
# the study is read. Child processes are the runners themselves (each installs both guards); one child at a time.
# The forecast engine runs with KN_E2_TEST_ENGINE_POP (a small ABM population) so that the test is short; the full-size engine
# is timed once by hand (log/E2.md).
lib_karst <- Sys.getenv("KN_E2_LIB_KARST", ""); lib_main <- Sys.getenv("KN_E2_LIB_MAIN", ""); lib_dev <- Sys.getenv("KN_E2_LIB_DEV", "")
.libPaths(c(lib_karst[nzchar(lib_karst)], lib_dev[nzchar(lib_dev)], .libPaths()))                         # before the guard is installed (rule 1)
have_karst <- nzchar(lib_karst) && requireNamespace("karst", quietly = TRUE)
have_main <- nzchar(lib_main) && dir.exists(file.path(lib_main, "alfakR"))
have_alfak <- nzchar(lib_dev) && requireNamespace("alfakR", quietly = TRUE)
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- if (nzchar(Sys.getenv("KN_E2_TMP"))) Sys.getenv("KN_E2_TMP") else file.path(tempdir(), "e2_dry")   # KN_E2_TMP: keep the results for a look afterwards
dir.create(tmp_out, recursive = TRUE, showWarnings = FALSE)
rvsim_v4 <- file.path(study, "build", "lib_rvsim_kn_V4")
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out, RVSIM_LIB = rvsim_v4)
source(file.path(study, "R", "kn_task_common.R"))
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_forecast_measures.R"))
source(file.path(study, "R", "kn_run2_truth_lib.R"))
source(file.path(study, "R", "kn_e2_plugins.R"))
kn_split_guard_start()
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L; n_skip <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
skip <- function(msg) { cat("SKIP ", msg, "\n", sep = ""); n_skip <<- n_skip + 1L }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))

cat("== 1. registry and pure helpers ==\n")
reg <- kn_run2_registered()
ok(setequal(reg, c(paste0("fit|", KR2$fit_methods), paste0("forecast|", c(KR2$fit_methods, KR2$references)))), "registered: fit karst, alfak-dev, alfak-main; forecast the three methods and the two references")
ok(all(vapply(KR2$fit_methods, function(m) identical(kn_run2_plugin("fit", m)$variants, "default"), NA)) &&
   all(vapply(KR2$references, function(m) isTRUE(kn_run2_plugin("forecast", m)$needs_truth), NA)) &&
   !any(vapply(KR2$fit_methods, function(m) isTRUE(kn_run2_plugin("forecast", m)$needs_truth) || isTRUE(kn_run2_plugin("fit", m)$needs_truth), NA)),
   "fit plug-ins run `default` only (oracle variants are D2's); the references need the truth, the methods do not")
ok(all(unlist(lapply(c("fit", "forecast"), function(k) lapply(c(KR2$fit_methods, if (k == "forecast") KR2$references), function(m) {
  f <- kn_run2_abs(kn_run2_plugin(k, m)$code_files, study); all(file.exists(f)) }))) ), "every code file a plug-in names exists (they enter its method hash)")
ok(all(kn_run2_plugin("forecast", "karst")$variants %in% fm_rules$variants) && all(kn_run2_plugin("forecast", "ref_neutral")$variants == "none"),
   "forecast variants are E1's names")
ok(KE2$minobs == 10L && KE2$n0 == 5e4 && KE2$nb == 2e6 && identical(KE2$abm$abm_pop_size, 2e5) && identical(KE2$abm$abm_max_pop, 2e7) && KE2$abm$abm_delta_t == 0.1 &&
   KE2$abm$abm_culling_survival == 0.01 && KE2$abm$abm_record_interval == 10 && KR2$replicates == 5L, "constants: minobs 10, n0 5e4, nb 2e6, the paper's forecast_abm settings, 5 replicates")
set.seed(7)
rr <- lapply(1:6, function(i) { x <- stats::runif(5); names(x) <- sample(letters[1:8], 5); if (i == 3) NULL else x })
ok(isTRUE(all.equal(kn_e2_replicate_mean(rr), fm_replicate_mean(rr))) && is.null(kn_e2_replicate_mean(list(NULL, NULL))) && identical(kn_e2_replicate_mean(rr), fm_replicate_mean(rr)),
   "kn_e2_replicate_mean equals E1's fm_replicate_mean (an extinct replicate adds 0; all extinct: NULL)")
cnt <- matrix(c(30, 2, 0, 1, 25, 5, 0, 12, 3), 3, 3, dimnames = list(c("2.2.2", "3.2.2", "2.2.3"), c("0", "5", "9")))
rd <- kn_e2_Rd(cnt)
ok(all(rownames(cnt)[rowSums(cnt) >= 10] %in% rd) && !any(grepl("(^|[.])0([.]|$)", rd)) && !anyDuplicated(rd) && "4.2.2" %in% rd && "2.2.2" %in% rd,
   "R_d: frequent karyotypes (>= minobs over the time points), their neighbours and neighbours of neighbours, no copy number below 1, no repeat")
if (have_karst) {
  ids <- rownames(cnt)[rowSums(cnt) >= 10]; nn <- karst:::alfak_neighbours(ids)
  ok(setequal(rd, unique(c(ids, nn, karst:::alfak_neighbours(nn)))), "R_d equals karst's own construction (alfak_neighbours twice) on a small input")
} else skip("R_d against karst's alfak_neighbours (no karst library)")
sup <- kn_e2_support(c(`2.2.2` = 50, `3.2.2` = 5), cnt, "x")
ok(all(c("2.2.2", "3.2.2") %in% sup$U) && all(rd %in% sup$U) && !anyDuplicated(sup$U) && identical(sup$U, sort(sup$U)) &&
   identical(sup$U, kn_e2_support(c(`2.2.2` = 50, `3.2.2` = 5), cnt, "x")$U), "U_d from counts: parent, neighbour set (seeded by E1|support|id) and R_d; repeatable")
ok(nzchar(err_msg(kn_e2_defect("x"))) && inherits(tryCatch(kn_e2_defect("x"), error = identity), "kn_run2_fail") && kn_run2_fatal_error(tryCatch(kn_e2_defect("x"), error = identity)),
   "a wrong library is a defect that fails the task (exit 1), not a recorded outcome")

cat("== 1b. recorded outcomes of the engine (no engine run) ==\n")
par0 <- c(`2.2.2` = 40, `3.2.2` = 10)
e1 <- kn_e2_engine(data.frame(k = "9.9.9", mean = 0.1, stringsAsFactors = FALSE), par0, 5e-5, c(11, 26, 70), 1:5, as.character(1:5))
ok(identical(names(e1$status), c("11", "26", "70")) && all(e1$status == "no start cell on the map") && is.null(e1$q) && e1$start_share == 0, "no start cell on the map: a recorded outcome at every horizon")
e2 <- kn_e2_engine(data.frame(k = c("2.2.2", "3.2.2"), mean = c(0.1, NA), stringsAsFactors = FALSE), par0, 5e-5, c(11, 26, 70), 1:5, as.character(1:5))
e3 <- kn_e2_engine(NULL, par0, 5e-5, c(11, 26, 70), 1:5, as.character(1:5))
e4 <- kn_e2_engine(data.frame(k = c("2.2.2", "2.2.2"), mean = c(0.1, 0.2), stringsAsFactors = FALSE), par0, 5e-5, c(11, 26, 70), 1:5, as.character(1:5))
ok(all(e2$status == "map empty or not finite") && all(e3$status == "map empty or not finite") && all(e4$status == "map empty or not finite"), "a map that is empty, has a missing value or repeats a karyotype: the recorded outcome 'map empty or not finite'")
ok(inherits(tryCatch(kn_e2_engine(data.frame(k = "2.2.2", mean = 0.1, stringsAsFactors = FALSE), par0, NA_real_, c(11, 26, 70), 1:5, as.character(1:5)), error = identity), "kn_run2_fail"),
   "a forecast without its beta_forecast is a defect (the task fails)")

cat("== 2. synthetic populations and data sets ==\n")
set.seed(20261212)
cond <- utils::read.delim(file.path(study, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE)
ls_m <- kn_build_landscape(cond[cond$condition_id == "MG-J3-P4-g", ], 160002L, cond)
ls_g <- kn_build_landscape(cond[cond$condition_id == "G-w0p8", ], 160003L, cond)
ls_d <- kn_build_landscape(cond[cond$condition_id == "MD-J3P4g-chr-x2", ], 160001L, cond)
K0 <- matrix(2L, 1, 22); founder <- paste(rep(2, 22), collapse = ".")
nb1 <- kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(K0, 1, 8))
pop_days <- c(0, 30, 41, 52, 56, 67, 100, 111, 126, 170)
mk_pop <- function(gen, cid, S, rate, landscape) {
  k1 <- sample(nb1, 14)
  k2 <- sample(setdiff(kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(kn_run2_stt_parse_karyotypes(k1), 1, 8)), c(founder, nb1)), 12)
  ks <- c(founder, k1, k2)
  f <- rv_fitness(landscape, ks, rv_grf_style(gen)); s <- (f - f[1L]); s <- s / stats::sd(s) * 0.03
  p0 <- c(0.3, stats::rlnorm(length(ks) - 1L, 0, 0.8)); p0[-1L] <- p0[-1L] / sum(p0[-1L]) * 0.7
  snaps <- stats::setNames(lapply(pop_days, function(d) { p <- p0 * exp(s * d); p <- p / sum(p); x <- stats::setNames(round(1e5 * p), ks); x[x > 0] }), as.character(pop_days))
  pid <- kt_population_id(gen, kt_landscape_id(cid, S), rate)
  list(row = data.frame(population_id = pid, generator = gen, beta = KR2$beta_levels[[rate]], stringsAsFactors = FALSE), landscape = landscape, snapshots = snaps, digests = "synthetic")
}
draw <- function(snap, n) { x <- stats::rmultinom(1, n, snap / sum(snap))[, 1]; x[x > 0] }
mk_ds <- function(pop, design, days, depth, cutoff) {
  cols <- lapply(days, function(d) draw(pop$snapshots[[as.character(d)]], depth))
  labs <- unique(unlist(lapply(cols, names)))
  m <- vapply(cols, function(x) { o <- stats::setNames(numeric(length(labs)), labs); o[names(x)] <- x; o }, numeric(length(labs)))
  m <- matrix(m, nrow = length(labs), dimnames = list(labs, as.character(days - days[1])))
  m <- m[order(-rowSums(m), rownames(m)), , drop = FALSE]
  tdays <- cutoff + c(11, 26, 70)
  targets <- stats::setNames(lapply(tdays, function(d) list(d1 = NULL, d2 = NULL, d3 = { x <- draw(pop$snapshots[[as.character(d)]], 640L); x[order(names(x))] })), as.character(tdays))
  list(dataset_id = kt_dataset_id(pop$row$population_id, design), counts = m, days = days, days_rel = days - days[1], depth = depth, depths = c(65L, 220L, 640L),
       targets = targets, scored_fit = TRUE, scored_forecast = stats::setNames(rep(TRUE, 3L), as.character(tdays)), first_invalid_day = NA_real_,
       cutoff_day = cutoff, t0 = days[1], status = data.frame(day = days, status = "ok"))
}
P <- list(mk_pop("abm_karst", "MG-J3-P4-g", 160002L, "lit2", ls_m), mk_pop("abm_alfak", "G-w0p8", 160003L, "lit1", ls_g), mk_pop("abm_karst", "MD-J3P4g-chr-x2", 160001L, "r1", ls_d))
D <- list(mk_ds(P[[1]], "T2-i2-d2", c(30, 41), 640L, 41), mk_ds(P[[2]], "T2-i1-d2", c(30, 41), 220L, 41), mk_ds(P[[3]], "S4-d2", c(0, 30, 56, 100), 220L, 100))
wr_rec <- function(f) writeLines(c("item\tvalue", "status\tsynthetic"), paste0(f, ".run.tsv"))
D[[4]] <- mk_ds(P[[1]], "T2-i1-d1", c(30, 41), 6L, 41)                               # six cells per time point: no karyotype reaches minobs 10
for (i in 1:4) {
  pi_ <- if (i == 4L) 1L else i
  g <- P[[pi_]]$row$generator
  pf <- file.path(tmp_out, "populations", g, paste0(P[[pi_]]$row$population_id, ".rds")); dir.create(dirname(pf), recursive = TRUE, showWarnings = FALSE); saveRDS(P[[pi_]], pf); wr_rec(pf)
  df <- file.path(tmp_out, "datasets", g, paste0(D[[i]]$dataset_id, ".rds")); dir.create(dirname(df), recursive = TRUE, showWarnings = FALSE); saveRDS(D[[i]], df); wr_rec(df)
}
D[[2]]$scored_forecast[["111"]] <- FALSE                                              # the 70-day target of data set 2 is not scored (truth-invalid)
saveRDS(D[[2]], file.path(tmp_out, "datasets", P[[2]]$row$generator, paste0(D[[2]]$dataset_id, ".rds")))
dsr <- data.frame(dataset_id = vapply(D, `[[`, "", "dataset_id"), population_id = c(vapply(P, function(p) p$row$population_id, ""), P[[1]]$row$population_id),
                  base_seed = c(160002L, 160003L, 160001L, 160002L), condition_id = c("MG-J3-P4-g", "G-w0p8", "MD-J3P4g-chr-x2", "MG-J3-P4-g"), set = c("M-G patchy", "M-G controls", "M-D", "M-G patchy"),
                  rate_id = c("lit2", "lit1", "r1", "lit2"), generator = c("abm_karst", "abm_alfak", "abm_karst", "abm_karst"), design_id = c("T2-i2-d2", "T2-i1-d2", "S4-d2", "T2-i1-d1"),
                  split = "development", cutoff_day = c(41, 41, 100, 41), n_tp = c(2L, 2L, 4L, 2L), stringsAsFactors = FALSE)
dsr$beta_own <- KR2$beta_levels[dsr$rate_id]
ok(all(vapply(D, function(d) ncol(d$counts) == length(d$days) && all(colSums(d$counts) == d$depth), NA)) && all(rowSums(D[[1]]$counts) >= 0) && sum(rowSums(D[[1]]$counts) >= 10) >= 4L,
   sprintf("synthetic data sets: counts with the design depth; %d frequent karyotypes (>= 10 cells) in the first", sum(rowSums(D[[1]]$counts) >= 10)))

tdir <- file.path(tmp_out, "tables"); dir.create(tdir)
R_ <- function(ds, ...) kn_run2_rows(ds, ...)
fit_tab <- kn_run2_finish(list(
  R_(dsr[1, ], "fit", "E2", "karst", "default", "default"), R_(dsr[1, ], "fit", "E2", "karst", "oracle", "default"), R_(dsr[1, ], "fit", "E2", "alfak-main", "default", "default"),
  R_(dsr[2, ], "fit", "E2", "alfak-dev", "default", "default"), R_(dsr[2, ], "fit", "E2", "alfak-main", "default", "default"), R_(dsr[2, ], "fit", "E2", "karst", "default", "default"),
  R_(dsr[3, ], "fit", "E2", "karst", "default", "default"), R_(dsr[3, ], "fit", "E2", "alfak-dev", "default", "default"),
  R_(dsr[1, ], "fit", "test", "karst", "default", "B7b"), R_(dsr[4, ], "fit", "E2", "karst", "default", "default")))                           # a variant the plug-in does not run
fc_tab <- kn_run2_finish(list(
  R_(dsr[1, ], "forecast", "E2", "karst", "default", "none"), R_(dsr[1, ], "forecast", "E2", "karst", "oracle", "R_forecast"), R_(dsr[1, ], "forecast", "E2", "alfak-main", "default", "none"),
  R_(dsr[1, ], "forecast", "E2", "ref_true_landscape", "default", "none"), R_(dsr[1, ], "forecast", "E2", "ref_neutral", "default", "none"), R_(dsr[1, ], "forecast", "E2", "ref_neutral", "oracle", "none"),
  R_(dsr[2, ], "forecast", "E2", "alfak-dev", "default", "none"), R_(dsr[2, ], "forecast", "E2", "alfak-main", "default", "none"), R_(dsr[2, ], "forecast", "E2", "ref_true_landscape", "default", "none"),
  R_(dsr[3, ], "forecast", "E2", "karst", "default", "none"), R_(dsr[3, ], "forecast", "E2", "ref_true_landscape", "default", "none"),
  R_(dsr[4, ], "forecast", "E2", "karst", "default", "none")))
truth_tab <- kn_run2_table_truth(dsr)
for (nm in c("fit", "fc", "truth")) kn_run2_write_tsv(get(paste0(nm, "_tab")), file.path(tdir, paste0("e2_", nm, ".tsv")))

child <- function(script, table, task, kind, method, libs = character(0), env = character(0), out_root = NULL, plugins = "R/kn_e2_plugins.R") {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), paste0("RVSIM_LIB=", rvsim_v4), paste0("KN_RUN2_PLUGINS=", plugins),
         paste0("KN_RUN2_KIND=", kind), paste0("KN_RUN2_METHOD=", method), "KN_E2_TEST_ENGINE_POP=2000",
         if (length(libs)) paste0("R_LIBS=", paste(libs, collapse = ":")), if (!is.null(out_root)) paste0("KN_RUN2_OUT=", out_root), env)
  t0 <- proc.time()[["elapsed"]]
  o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", script), file.path(tdir, table), task), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o, seconds = proc.time()[["elapsed"]] - t0)
}
tk <- function(tab, id) tab$task[tab$row_id == id]
out_of <- function(tab, id, root = file.path(tmp_out, "run2")) kn_run2_out_file(root, tab[tab$row_id == id, ])
rec_of <- function(tab, id) kn_run2_read_record(paste0(out_of(tab, id), ".run.tsv"))
libs_for <- function(m) switch(m, karst = lib_karst, `alfak-main` = c(lib_main, lib_dev), lib_dev)
can <- function(m) switch(m, karst = have_karst, `alfak-main` = have_main, `alfak-dev` = have_alfak)
fid <- function(i, m, arm = "default") kn_run2_fit_id_for(dsr$dataset_id[i], m, arm, "default", dsr$rate_id[i])
run_fit <- function(i, m, arm = "default", ...) {
  id <- fid(i, m, arm)
  r <- child("kn_run2_task.R", "e2_fit.tsv", tk(fit_tab, id), "fit", m, libs_for(m), "KN_RUN2_REQUIRE_NODES=1", ...)
  cat(sprintf("   | %s: exit %d in %.0f s; %s\n", id, r$status, r$seconds, utils::tail(r$out, 1)))
  r
}

cat("== 3. truth objects (the runner of RUN-2) ==\n")
for (i in c(1:2, 4)) { r <- child("kn_run2_truth.R", "e2_truth.tsv", tk(truth_tab, paste0(dsr$dataset_id[i], "__truth")), "truth", "none"); ok(r$status == 0L, sprintf("truth object %d: exit 0", i)) }
tobj <- lapply(1:2, function(i) readRDS(out_of(truth_tab, paste0(dsr$dataset_id[i], "__truth")))$truth)   # by data set, not by table order
ok(identical(tobj[[1]]$dataset_id, dsr$dataset_id[1]) && identical(tobj[[2]]$dataset_id, dsr$dataset_id[2]), "the truth objects are those of data sets 1 and 2")
tobj4 <- readRDS(out_of(truth_tab, paste0(dsr$dataset_id[4], "__truth")))$truth

fcid <- function(i, m, arm, v = "none") kn_run2_fc_id(dsr$dataset_id[i], m, kn_run2_arm_key(arm, dsr$rate_id[i], m), v)
run_fc <- function(id, m) {
  r <- child("kn_run2_task.R", "e2_fc.tsv", tk(fc_tab, id), "forecast", m, lib_dev[nzchar(lib_dev)])
  cat(sprintf("   | %s: exit %d in %.0f s; %s\n", id, r$status, r$seconds, utils::tail(r$out, 1)))
  r
}
cat("== 4. fit plug-ins end to end (karst, alfak-dev, alfak-main; two-time-point and series designs) ==\n")
spec4 <- c("dataset_id", "population_id", "base_seed", "base_id", "condition_id", "set", "rate_id", "rate_level", "generator", "design_id", "split", "cutoff_day", "n_tp",
           "fit_id", "row_id", "method", "variant", "arm", "arms_served", "plugin", "beta_given", "status", "message", "convergence", "minobs", "minobs_source", "map", "domain",
           "prediction", "prediction_on", "extra", "state", "seed", "seed_key", "scored_fit", "seconds", "peak_memory", "memory_tier", "code_hash", "runner_hash", "method_hash",
           "library_hash", "node", "truth_read", "warnings", "record_spec", "runner_version")
fits <- list()
jobs <- list(list(1, "karst", "default"), list(1, "karst", "oracle"), list(1, "alfak-main", "default"),
             list(2, "alfak-dev", "default"), list(2, "alfak-main", "default"), list(2, "karst", "default"), list(3, "karst", "default"), list(3, "alfak-dev", "default"))
for (j in jobs) {
  i <- j[[1]]; m <- j[[2]]; arm <- j[[3]]; tag <- paste(m, arm, dsr$design_id[i])
  if (!can(m)) { skip(sprintf("fit %s (library missing)", tag)); next }
  r <- run_fit(i, m, arm)
  id <- fid(i, m, arm); f <- if (file.exists(out_of(fit_tab, id))) readRDS(out_of(fit_tab, id)) else NULL
  fits[[id]] <- f
  ok(r$status == 0L && !is.null(f) && f$status == "ok", sprintf("fit %s: exit 0, status ok (%s)", tag, if (is.null(f)) "no record" else f$message))
  if (is.null(f) || f$status != "ok") next
  ok(all(spec4 %in% names(f)) && f$method == m && f$variant == "default" && f$beta_given == (if (arm == "oracle") dsr$beta_own[i] else if (dsr$rate_id[i] == "r1") 5e-5 else 5e-5) &&
     f$minobs == 10L && is.character(f$minobs_source) && is.null(f$state) && f$seed == kn_run2_seed(kn_run2_fit_seed_key(dsr$dataset_id[i], m, "default")), sprintf("  %s: every field of RECORD_SPEC 4, beta given, minobs 10, seed from the key, state dropped", tag))
  mp <- f$map
  ok(is.data.frame(mp) && all(c("k", "mean") %in% names(mp)) && !anyDuplicated(mp$k) && all(is.finite(mp$mean)) && f$extra$map_outside_Rd == 0L && f$extra$n_map == nrow(mp), sprintf("  %s: map on R_d (%d karyotypes, all finite, none outside R_d)", tag, nrow(mp)))
  if (m == "karst") {
    ok(is.logical(mp$in_domain) && !anyNA(mp$in_domain) && is.character(f$domain) && length(f$domain) > 0 && sum(mp$in_domain) > 0 && sum(mp$in_domain) <= length(f$domain) && all(mp$k[mp$in_domain] %in% f$domain), sprintf("  %s: in_domain on every row (%d inside), domain labels (%d)", tag, sum(mp$in_domain), length(f$domain)))
    ok(is.integer(f$extra$as_alfak_seed) || is.numeric(f$extra$as_alfak_seed), sprintf("  %s: as_alfak seed recorded (%s; seed argument %s)", tag, f$extra$as_alfak_seed, f$extra$as_alfak_seed_arg))
  } else {
    ok(is.logical(mp$fq) && is.logical(mp$nn) && all(mp$source == "table") && sum(mp$fq) > 0, sprintf("  %s: fq (%d) and nn (%d) flags, source 'table' in the map", tag, sum(mp$fq), sum(mp$nn)))
  }
  if (dsr$n_tp[i] == 2L) {
    pr <- f$prediction; nodes <- tobj[[i]]$nodes$karyotype
    ok(f$prediction_on == "nodes" && setequal(pr$karyotype, nodes) && all(c("karyotype", "fitness", "sd") %in% names(pr)), sprintf("  %s: prediction on the node table (%d nodes)", tag, length(nodes)))
    if (m == "karst") ok(all(c("sd_model", "in_domain") %in% names(pr)) && mean(is.finite(pr$fitness)) == 1 && all(is.finite(pr$sd)), sprintf("  %s: fitness and sd at every node, sd_model, in_domain", tag))
    else {
      tb <- table(factor(pr$source, levels = c("table", "kriging"), exclude = NULL), useNA = "ifany")
      ok(all(pr$source %in% c("table", "kriging", "kriging_reconstructed", NA)) && all(is.na(pr$fitness) == is.na(pr$source)) &&
         all(is.na(pr$sd[pr$source %in% c("kriging", "kriging_reconstructed")])) && any(pr$source %in% "table") && all(f$map$source == "table"),
         sprintf("  %s: source per value (table %d, kriging %d, reconstructed %d, none %d); the map holds table rows only", tag, sum(pr$source %in% "table"),
                 sum(pr$source %in% "kriging"), sum(pr$source %in% "kriging_reconstructed"), sum(is.na(pr$source))))
      if (m == "alfak-main") ok(any(pr$source %in% "kriging_reconstructed") && !any(pr$source %in% "kriging") && is.integer(f$extra$krig_seed) && f$extra$krig_seed == kn_run2_seed(paste0(f$seed_key, "|krig")),
                                "  alfak-main: the reconstruction has its own label and its seed in extra$krig_seed (E3 F6)")
      if (m == "alfak-dev") ok(any(pr$source %in% "kriging") && !any(pr$source %in% "kriging_reconstructed"), "  alfak-dev: the build's own kriging object gives values where the table has none")
    }
  } else ok(is.null(f$prediction) && f$prediction_on == "none", sprintf("  %s: series design, no node table, no prediction", tag))
}
if (have_karst) {
  id <- fid(3, "karst"); f <- fits[[id]]
  ok(!is.null(f) && identical(f$extra$series, "anchored") && is.character(f$domain), "karst on the four-time-point design: series 'anchored'")
}
r <- child("kn_run2_task.R", "e2_fit.tsv", tk(fit_tab, kn_run2_fit_id(dsr$dataset_id[1], "karst", "default", "B7b")), "fit", "karst", libs_for("karst"))
ok(r$status == 1L && any(grepl("does not run variant B7b", r$out)), "an oracle variant is refused by the default plug-in (D2's plug-in runs it)")
if (have_alfak && have_main) {
  r <- child("kn_run2_task.R", "e2_fit.tsv", tk(fit_tab, fid(2, "alfak-main")), "fit", "alfak-main", lib_dev,
             c("KN_RUN2_REQUIRE_NODES=1", paste0("KN_RUN2_NODES=", file.path(tmp_out, "run2", "truths", "truth"))), out_root = file.path(tmp_out, "run2_wrong"))
  ok(r$status == 1L && any(grepl("newer build", r$out)), "alfak-main with the other build first in R_LIBS stops (a defect: wrong library), exit 1")
}

cat("== 4b. a KARST fit without an alfak-format map (Tao 2026-12-12, E3 F4; RECORD_SPEC 10) ==\n")
if (have_karst) {
  id <- fid(4, "karst"); r <- run_fit(4, "karst"); f <- if (file.exists(out_of(fit_tab, id))) readRDS(out_of(fit_tab, id)) else NULL
  ok(r$status == 0L && !is.null(f) && f$status == "ok" && is.null(f$map) && grepl("no frequent karyotypes", f$no_map_reason, fixed = TRUE) && identical(f$map_status, "none") &&
     f$prediction_on == "nodes" && setequal(f$prediction$karyotype, tobj4$nodes$karyotype) && is.character(f$domain) && isTRUE(f$extra$no_map) && all(is.finite(f$prediction$fitness)),
     "karst, six cells per time point: status ok, map NULL with the reason, map_status 'none', the prediction on the nodes (package D scores it), domain kept")
  fcid4 <- kn_run2_fc_id(dsr$dataset_id[4], "karst", kn_run2_arm_key("default", dsr$rate_id[4], "karst"), "none")
  r <- run_fc(fcid4, "karst"); q <- if (file.exists(out_of(fc_tab, fcid4))) readRDS(out_of(fc_tab, fcid4)) else NULL
  ok(r$status == 0L && !is.null(q) && all(grepl("^fit has no map: no frequent karyotypes", q$status)) && identical(q$run_status, "error") && is.null(q$q), "its forecast: every horizon 'fit has no map: <reason>', no engine run (written by the runner)")
  fits[[id]] <- f
} else skip("fit without a map (no karst library)")

cat("== 5. determinism of the fits (same seed, new results root) ==\n")
alt <- file.path(tmp_out, "run2_again")
for (j in list(list(1, "karst"), list(2, "alfak-dev"), list(2, "alfak-main"))) {
  i <- j[[1]]; m <- j[[2]]; id <- fid(i, m)
  if (!can(m) || is.null(fits[[id]])) { skip(sprintf("determinism %s", m)); next }
  r <- child("kn_run2_task.R", "e2_fit.tsv", tk(fit_tab, id), "fit", m, libs_for(m), c("KN_RUN2_REQUIRE_NODES=1", paste0("KN_RUN2_NODES=", file.path(tmp_out, "run2", "truths", "truth"))), out_root = alt)
  g <- if (file.exists(out_of(fit_tab, id, alt))) readRDS(out_of(fit_tab, id, alt)) else NULL
  f <- fits[[id]]
  same <- !is.null(g) && identical(g$map$k, f$map$k) && isTRUE(all.equal(g$map$mean, f$map$mean, tolerance = 1e-10))
  ok(r$status == 0L && same, sprintf("rerun of %s: %s", m, if (same) "the map is identical (same seed)" else sprintf("the map differs: max |difference| %s", if (is.null(g)) "no record" else format(max(abs(g$map$mean - f$map$mean[match(g$map$k, f$map$k)]))))))
  if (!is.null(g) && !is.null(f$prediction)) ok(isTRUE(all.equal(g$prediction$fitness, f$prediction$fitness, tolerance = 1e-10)), sprintf("  rerun of %s: the prediction on the nodes is identical", m))
}

cat("== 6. kriging reconstruction for alfak-main against the build's own table ==\n")
if (have_main) {
  chk <- tempfile(fileext = ".R")
  writeLines(c(
    "source(file.path(Sys.getenv('KN_STUDY'), 'R', 'kn_e2_lib.R'))",
    "suppressPackageStartupMessages(library(alfakR))",
    "set.seed(11); K <- 12; ks <- c('2.2.2.2', '3.2.2.2', '2.3.2.2', '2.2.3.2', '2.2.2.3', '1.2.2.2', '2.1.2.2', '2.2.1.2', '2.2.2.1', '3.3.2.2', '2.3.3.2', '3.2.3.2')",
    "x <- matrix(rpois(K * 3, c(300, 60, 50, 40, 30, 25, 20, 15, 12, 10, 10, 8) * 2), K, 3, dimnames = list(ks, c('0', '4', '8')))",
    "d <- file.path(tempdir(), 'chk'); alfak(list(x = data.frame(x, check.names = FALSE), dt = 1), d, c(0, 4, 8), minobs = 10, nboot = 45, n0 = 5e4, nb = 2e6, pm = 5e-5)",
    "ls <- readRDS(file.path(d, 'landscape.Rds')); fb <- readRDS(file.path(d, 'bootstrap_res.Rds'))",
    "kmat <- do.call(rbind, lapply(strsplit(ls$k, '.', fixed = TRUE), as.numeric))",
    "v <- kn_e2_krig_main_predict(fb, kmat, 45L, 5L)",
    "cat(sprintf('KRIGCHECK n=%d cor=%.4f maxdiff=%.4f sd_table=%.4f\\n', nrow(ls), stats::cor(v, ls$mean), max(abs(v - ls$mean)), stats::sd(ls$mean)))",
    "w <- kn_e2_krig_main_predict(fb, kmat, 45L, 5L); cat(sprintf('KRIGREPEAT %s\\n', identical(v, w)))"), chk)
  o <- suppressWarnings(system2("Rscript", c("--vanilla", chk), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_STUDY=", study), paste0("R_LIBS=", lib_main))))
  l <- grep("^KRIGCHECK", o, value = TRUE); cc <- as.numeric(sub(".*cor=([-0-9.]+) .*", "\\1", l)); md <- as.numeric(sub(".*maxdiff=([-0-9.]+) .*", "\\1", l)); sdt <- as.numeric(sub(".*sd_table=([-0-9.]+).*", "\\1", l))
  ok(length(l) == 1L && is.finite(cc) && cc > 0.95 && md < 2 * sdt && any(grepl("KRIGREPEAT TRUE", o)), sprintf("reconstructed kriging at the table's karyotypes: %s; repeatable with its seed", sub("^KRIGCHECK ", "", l)))
} else skip("kriging reconstruction (no alfak-main library)")

cat("== 6b. the forecast engine must be alfak-dev's build (E3 F5) ==\n")
if (have_main) {
  id <- kn_run2_fc_id(dsr$dataset_id[1], "ref_neutral", "default", "none")
  r <- child("kn_run2_task.R", "e2_fc.tsv", tk(fc_tab, id), "forecast", "ref_neutral", c(lib_main, lib_dev), out_root = file.path(tmp_out, "run2_wrong"))
  ok(r$status == 1L && any(grepl("alfak-dev's alfakR", r$out, fixed = TRUE)), "a forecast array with the alfak-main library first stops (a defect: wrong engine), exit 1")
  ok(isTRUE(kn_e2_check_engine_build()) && all(c("correct_efflux", "landscape_data_output") %in% names(formals(alfakR::alfak))), "with the alfak-dev library the engine check passes (the loaded alfakR has correct_efflux and landscape_data_output)")
}

cat("== 7. forecast plug-ins end to end (small engine population) ==\n")
tg <- NULL
# the true-landscape reference first: it writes the target record
for (i in c(1, 2, 3)) {
  id <- fcid(i, "ref_true_landscape", "default"); r <- run_fc(id, "ref_true_landscape")
  rec <- if (file.exists(out_of(fc_tab, id))) readRDS(out_of(fc_tab, id)) else NULL
  xt <- file.path(dirname(out_of(fc_tab, id)), paste0(dsr$dataset_id[i], "__fc_targets.rds"))
  tgi <- if (file.exists(xt)) readRDS(xt) else NULL
  if (i == 1L) tg <- tgi
  ok(r$status == 0L && !is.null(rec) && !nzchar(err_msg(fm_check_run(rec, tgi$U))), sprintf("true landscape, data set %d: exit 0; the record passes fm_check_run on U", i))
  ok(!is.null(tgi) && !nzchar(err_msg(fm_check_target(tgi))) && isTRUE(rec$truth_read) && rec$beta_forecast == dsr$beta_own[i] && rec$arm == "both" &&
     grepl("__fc_targets.rds=", kn_run2_record_value(rec_of(fc_tab, id), "extra_outputs"), fixed = TRUE) && setequal(names(tgi$horizons), if (i == 2L) c("11", "26") else c("11", "26", "70")) && identical(tgi$unscored_horizons, if (i == 2L) "70" else character(0)),
     sprintf("  data set %d: target record passes fm_check_target; the reference runs at the own rate %g, arm 'both', truth read recorded, sha256 in the run record", i, dsr$beta_own[i]))
  if (!is.null(rec)) ok(identical(names(rec$status), c("11", "26", "70")) && all(rec$status == "ok") && sum(rec$x0) > 0.999 && rec$start_share > 0 && length(rec$replicates) == 5L && identical(rec$seeds, kn_run2_seed(kn_run2_fc_seed_keys(dsr$dataset_id[i]))) &&
     all(rec$engine$abm_seeds == rec$seeds %% 2147483646L + 1L) && isTRUE(rec$engine$test_override), sprintf("  data set %d: statuses ok at 11, 26, 70; 5 replicates; seeds of E1's keys; engine settings and the test override recorded", i))
  if (!is.null(rec) && !is.null(tgi)) {
    q <- rec$q[["26"]]; th <- tgi$horizons[["26"]]
    ls_ <- fm_log_score(th$truth_on_U[names(th$truth_on_U) %in% tgi$U], q[names(q) %in% tgi$U], th$S_size, th$truth_out_cells)
    ok(is.finite(ls_) && ls_ < 0 && th$truth_cells == sum(P[[i]]$snapshots[[as.character(dsr$cutoff_day[i] + 26)]]) && sum(th$draw) == 640 && length(setdiff(names(q), tgi$U)) == 0L,
       sprintf("  data set %d: the log score at 26 days is computed from the target record (%.3f); the true population has %d cells; the forecast lies on U", i, ls_, th$truth_cells))
  }
}
cs <- list(list(1, "karst", "default", "none"), list(1, "karst", "oracle", "R_forecast"), list(1, "alfak-main", "default", "none"), list(2, "alfak-dev", "default", "none"), list(2, "alfak-main", "default", "none"), list(3, "karst", "default", "none"))
for (j in cs) {
  i <- j[[1]]; m <- j[[2]]; arm <- j[[3]]; v <- j[[4]]; id <- fcid(i, m, arm, v); tag <- paste(m, arm, v, dsr$design_id[i])
  fit_f <- fits[[fid(i, m, arm)]]
  if (is.null(fit_f)) { skip(sprintf("forecast %s (no fit record: library missing)", tag)); next }
  r <- run_fc(id, m)
  rec <- if (file.exists(out_of(fc_tab, id))) readRDS(out_of(fc_tab, id)) else NULL
  tgi <- readRDS(file.path(dirname(out_of(fc_tab, fcid(i, "ref_true_landscape", "default"))), paste0(dsr$dataset_id[i], "__fc_targets.rds")))
  ok(r$status == 0L && !is.null(rec) && !nzchar(err_msg(fm_check_run(rec, tgi$U))) && identical(names(rec$status), c("11", "26", "70")), sprintf("forecast %s: exit 0; the record passes fm_check_run on U", tag))
  if (is.null(rec)) next
  ok(all(rec$status == "ok") && abs(sum(rec$x0) - 1) < 1e-9 && rec$beta_forecast == fit_f$beta_given * (if (v == "R_forecast") 1 else 1) && isTRUE(rec$engine$beta == rec$beta_forecast) &&
     identical(rec$fit_ids$fit_id, fid(i, m, arm)) && identical(rec$fit_ids$sha256, kn_run2_sha256(out_of(fit_tab, fid(i, m, arm)))) && !isTRUE(rec$truth_read) && is.null(rec$extra$fc_targets),
     sprintf("  %s: statuses ok, start sums to 1, engine beta = row beta_forecast (%g), its fit with sha256, no truth read", tag, rec$beta_forecast))
  ok(identical(sort(rec$map$k), sort(fit_f$map$k)) && all(names(rec$q[["70"]]) %in% rec$map$k) && abs(sum(rec$q[["70"]]) - 1) < 1e-9 && rec$start_share > 0 &&
     isTRUE(all.equal(rec$start_share, sum(D[[i]]$counts[rownames(D[[i]]$counts) %in% rec$map$k, ncol(D[[i]]$counts)]) / sum(D[[i]]$counts[, ncol(D[[i]]$counts)]))),
     sprintf("  %s: the forecast lies on the fit's map; start share %.3f is the parent's share on the map", tag, rec$start_share))
}
# neutral reference: default arm at beta_d, oracle arm at the own level; flat map at the start-weighted true fitness
for (arm in c("default", "oracle")) {
  id <- fcid(1, "ref_neutral", arm); r <- run_fc(id, "ref_neutral")
  rec <- if (file.exists(out_of(fc_tab, id))) readRDS(out_of(fc_tab, id)) else NULL
  ok(r$status == 0L && !is.null(rec) && isTRUE(rec$truth_read) && rec$beta_forecast == (if (arm == "oracle") dsr$beta_own[1] else 5e-5) && length(unique(rec$map$mean)) == 1L && is.finite(rec$extra$f0) &&
     isTRUE(all.equal(rec$map$mean[1], rec$extra$f0)) && all(rec$status == "ok") && !nzchar(err_msg(fm_check_run(rec, tg$U))),
     sprintf("neutral reference, %s arm: flat map at f0 = %.4f, beta_forecast %g, truth read recorded", arm, if (is.null(rec)) NA else rec$extra$f0, if (is.null(rec)) NA else rec$beta_forecast))
}
rt <- readRDS(out_of(fc_tab, fcid(1, "ref_true_landscape", "default")))
rs <- tg$ref_set; okk <- is.finite(rs$fitness) & rs$viable
x <- fm_on(tg$parent, rs$karyotype[okk]); f0 <- sum(x * rs$fitness[okk]) / sum(x)
ok(isTRUE(all.equal(f0, rt$extra$f0)) && identical(rt$map$k, rs$karyotype[okk]) && identical(fm_neutral(tg$parent, rs)$f0, f0), "target record: f0 of the reference set equals E1's fm_neutral and the true-landscape map is the reference set's finite viable part")
ok(all(rt$map$k %in% tg$U) && setequal(tg$U, union(tg$U, rd <- kn_e2_Rd(D[[1]]$counts))), "the reference set and R_d of the data set lie in U")

cat("== 8. the end-to-end result is checked against the specification once more ==\n")
bad <- character(0)
for (id in fit_tab$row_id) if (file.exists(out_of(fit_tab, id))) { r_ <- rec_of(fit_tab, id); if (!all(c("cmp:code_hash", "cmp:method_hash", "cmp:library_hash", "cmp:seed", "status", "result_sha256", "peak_memory_mb") %in% r_$item)) bad <- c(bad, id) }
ok(!length(bad), "every completed fit has a run record with seed, the three code hashes, status, result sha256 and peak memory")
lh <- unique(vapply(fit_tab$row_id[file.exists(vapply(fit_tab$row_id, function(i) out_of(fit_tab, i), ""))], function(i) kn_run2_record_value(rec_of(fit_tab, i), "cmp:library_hash"), ""))
ok(length(lh) >= 1L && all(nzchar(lh) & lh != "none"), "the library hash of each plug-in names the loaded build (not 'none')")

cat(sprintf("\n%d passed, %d failed, %d skipped\n", n_ok, fails, n_skip))
if (fails) quit(status = 1L)
