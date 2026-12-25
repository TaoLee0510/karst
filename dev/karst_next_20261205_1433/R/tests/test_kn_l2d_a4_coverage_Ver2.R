# L2D_A4_1.1 fix1: Ver2 of R/tests/test_kn_l2d_a4_coverage.R (unchanged; sha256 2ccefd84a8141a64ad898d85dd346a56924814eed7e25eec21dcf3ce277b5b4d): it tests R/kn_l2d_a4_coverage_Ver2.R
#   and adds one test per fix and one for stage 1's column drop_reason. Changed lines are marked `L2D_A4_1.1 fix1`.
# Tests of R/kn_l2d_a4_coverage.R (line L2d, Amendment 4 step 1.1; brief L2D_A4_1.1).
#   Rscript R/tests/test_kn_l2d_a4_coverage.R          (KN_A4_SCRATCH: scratch folder, default tempdir())
# SYNTHETIC only: a made-up study folder in the scratch folder with its own made-up design tables (so the real split guard runs on them), made-up stage-4 and stage-1
# tables, made-up fit, forecast and run records of the real shape, and two tiny libraries named alfakR. The script runs as the job calls it: a fresh `Rscript --vanilla` process.
# The real study's design tables and records are never read: this process starts the split guard on the made-up design tables only (tables_dir given).
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
suppressPackageStartupMessages(library(digest))

fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
scratch <- Sys.getenv("KN_A4_SCRATCH", file.path(tempdir(), "a4_cov_test"))
unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE); scratch <- normalizePath(scratch)
rscript <- file.path(R.home("bin"), "Rscript")
wtab <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE) }
rtab <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "")

# ---- the made-up study -----------------------------------------------------------------------------------------------------------
fx <- file.path(scratch, "study")
for (d in c("R", "isolation", "design/tables", "results_local")) dir.create(file.path(fx, d), recursive = TRUE)
code <- c("kn_l2d_a4_coverage_Ver2.R", "kn_boot_guard.R", "kn_guard.R", "kn_split_guard.R", "kn_run2_lib.R", "kn_run2_task.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R",   # L2D_A4_1.1 fix1
          "kn_e2_lib.R", "kn_e2_fit.R", "kn_e2_forecast.R", "kn_e2_plugins.R", "kn_run2_truth_lib.R", "kn_l2d_fc_lib_Ver2.R", "kn_l1e_fc_lib.R", "kn_l2d_fc_units_Ver3.R", "kn_l2d_fc_make_tasks_Ver2.R")
stopifnot(all(file.copy(file.path(study, "R", code), file.path(fx, "R", code))))
wtab(data.frame(root = file.path(scratch, "no_such_sealed_root"), match = "prefix", date = "2026-12-23", kind = "sealed"), file.path(fx, "isolation", "SEALED.tsv"))

Sys.setenv(KN_STUDY = fx)
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_e2_lib.R", "kn_e2_fit.R")) source(file.path(fx, "R", f))

# two tiny libraries, one per build
libs <- c(`alfak-main` = file.path(fx, "lib_main"), `alfak-dev` = file.path(fx, "lib_dev"))
for (m in names(libs)) {
  src <- file.path(scratch, paste0("src_", m), "alfakR"); dir.create(file.path(src, "R"), recursive = TRUE); dir.create(libs[[m]])
  writeLines(c("Package: alfakR", paste("Version:", if (m == "alfak-main") "1.0" else "2.0"), "Title: Made Up", "Description: Made up.", "License: GPL-2", "Author: t", "Maintainer: t <t@example.org>"), file.path(src, "DESCRIPTION"))
  writeLines("export(alfak)", file.path(src, "NAMESPACE"))
  writeLines(sprintf("alfak <- function(x) '%s'", m), file.path(src, "R", "a.R"))
  st <- system2(file.path(R.home("bin"), "R"), c("CMD", "INSTALL", "--no-test-load", "-l", shQuote(libs[[m]]), shQuote(src)), stdout = FALSE, stderr = FALSE)
  stopifnot(st == 0L)
}
build <- lapply(stats::setNames(names(libs), names(libs)), function(m) {
  old <- .libPaths(); on.exit(.libPaths(old)); .libPaths(c(libs[[m]], old))
  list(id = kn_e2_build_id("alfakR"), lib = kn_run2_code_hashes(kn_e2_fit_plugin(m), "R/kn_e2_plugins.R", fx)$library,
       runner = kn_run2_code_hashes(kn_e2_fit_plugin(m), "R/kn_e2_plugins.R", fx)$runner, method = kn_run2_code_hashes(kn_e2_fit_plugin(m), "R/kn_e2_plugins.R", fx)$method)
})
ok(build[["alfak-main"]]$id != build[["alfak-dev"]]$id && build[["alfak-main"]]$lib != build[["alfak-dev"]]$lib, "the two made-up builds have different build ids and library hashes")
hm <- build[["alfak-main"]]$lib; hd <- build[["alfak-dev"]]$lib
early <- paste0("7d8f9bd3", strrep("0", 56))

# frame and left-out data sets
frame <- data.frame(dataset_id = c("dok", "dmfit", "dmfc", "derr", "dchg", "dbuild", "dseed", "drate", "dout", "dr1", "dorph"),   # L2D_A4_1.1 fix1
                    group = c("iso", "iso", "chr", "ctx", "bg-G", "bg-MG", "iso", "iso", "iso", "chr", "iso"), rate_id = c(rep("lit1", 9), "r1", "lit1"), stringsAsFactors = FALSE)   # L2D_A4_1.1 fix1
u2 <- do.call(rbind, lapply(seq_len(nrow(frame)), function(i) data.frame(frame[i, ], arm = if (frame$rate_id[i] == "r1") "both" else c("oracle", "default"), row.names = NULL, stringsAsFactors = FALSE)))
u2$beta_own <- ifelse(u2$rate_id == "r1", 5e-5, 0.00011); u2$split <- "development"; u2$task <- seq_len(nrow(u2))
left <- data.frame(dataset_id = c("lhas", "lnone"), group = c("iso", "ctx"), rate_id = "lit3", stringsAsFactors = FALSE)
write_s4 <- function(dir, tab) {
  f <- file.path(dir, "tables", "tasks_l2d_s4_fc_u2.tsv"); wtab(tab, f)
  wtab(data.frame(role = c("output", "provisional"), file = c("tables/tasks_l2d_s4_fc_u2.tsv", "no"), sha256 = c(digest::digest(file = f, algo = "sha256"), "NA")), file.path(dir, "tables", "tasks_l2d_s4_fc_manifest.tsv"))
}
write_s4(file.path(fx, "s4"), u2)
write_s4(file.path(fx, "s4_sealed"), rbind(u2, data.frame(dataset_id = "zsealed", group = "iso", rate_id = "lit1", arm = "oracle", beta_own = 0.00011, split = "development", task = 99L)))
s1 <- rbind(data.frame(frame, split = "development", kept = "TRUE", drop_reason = "", err_status = "0.5"),
            data.frame(left, split = "development", kept = "FALSE", drop_reason = c("karst default fit failed", "karst default fit failed"), err_status = "0.7"),
            data.frame(dataset_id = "zsealed", group = "iso", rate_id = "lit3", split = "sealed", kept = "FALSE", drop_reason = "never shown", err_status = "0.9"))
s1$base_id <- "169001"
for (g in c("iso", "chr", "ctx", "bg-G", "bg-MG")) wtab(s1[s1$group == g, ], file.path(fx, "s1", g, "l2d_datasets.tsv"))
all_ids <- c(frame$dataset_id, left$dataset_id)
wtab(data.frame(dataset_id = c(all_ids, "zsealed"), split = c(rep("development", length(all_ids)), "sealed")), file.path(fx, "design/tables/datasets.tsv"))
wtab(data.frame(population_id = c("pdev", "zpop"), split = c("development", "sealed")), file.path(fx, "design/tables/populations.tsv"))
wtab(data.frame(bias_dataset_id = "bdev", split = "development"), file.path(fx, "design/tables/datasets_bias.tsv"))
wtab(data.frame(landscape_id = "ldev", split = "development"), file.path(fx, "design/tables/landscapes.tsv"))
kn_split_guard_start(tables_dir = file.path(fx, "design", "tables"))

# ---- the records -----------------------------------------------------------------------------------------------------------------
run2 <- file.path(fx, "results", "run2")
put <- function(kind, method, rate, id, rec, extra_items) {
  f <- file.path(run2, paste0(kind, "s"), method, rate, paste0(id, ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  saveRDS(rec, f)
  items <- c(list(result_sha256 = digest::digest(file = f, algo = "sha256")), extra_items)
  kn_run2_write_tsv(do.call(kn_run2_info, items), paste0(f, ".run.tsv"))
  f
}
ak_of <- function(arm, rate) if (rate == "r1") "both" else arm
beta_of <- function(arm, own) if (arm == "oracle") own else 5e-5
engine_of <- function(d) list(settings = KE2$abm, replicates = 5L, abm_seeds = as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L), build = list(build_id = "engine"), test_override = FALSE)
stat <- function(x = "ok") stats::setNames(rep(x, 3L), c("11", "26", "70"))
put_fit <- function(d, method, arm, rate, status = "ok", lib = build[[method]]$lib, bid = build[[method]]$id, outside = 0L, note = "") {
  id <- kn_run2_fit_id(d, method, ak_of(arm, rate), "default")
  rec <- list(dataset_id = d, method = method, arm = ak_of(arm, rate), variant = "default", status = status, library_hash = lib,
              map = if (status == "ok") data.frame(k = "2.2", mean = 1) else NULL, note = note,
              extra = if (status == "ok") list(build = list(build_id = bid), map_outside_Rd = outside) else NULL)
  f <- put("fit", method, rate, id, rec, list(status = status, `cmp:library_hash` = lib, `cmp:runner_hash` = build[[method]]$runner, `cmp:method_hash` = build[[method]]$method))
  list(id = id, sha = digest::digest(file = f, algo = "sha256"), file = f)
}
put_fc <- function(d, method, arm, rate, fit = NULL, beta = beta_of(arm, if (rate == "r1") 5e-5 else if (rate == "lit3") 0.0022 else 0.00011), engine = engine_of(d), status = stat(), parent = paste0("P_", d), lib = hd) {
  id <- kn_run2_fc_id(d, method, ak_of(arm, rate), "none")
  rec <- list(dataset_id = d, method = method, arm = ak_of(arm, rate), variant = "none", beta_forecast = beta, engine = engine, status = status,
              fit_ids = if (is.null(fit)) NULL else data.frame(fit_id = fit$id, sha256 = fit$sha, stringsAsFactors = FALSE))
  rs <- if (all(status == "ok")) "ok" else if (any(status == "ok")) "partial" else "error"
  put("forecast", method, rate, id, rec, list(status = rs, `cmp:input_sha256:dataset` = parent, `cmp:library_hash` = lib, `cmp:runner_hash` = "r", `cmp:method_hash` = "m", node = "n1"))
}
for (i in seq_len(nrow(u2))) {
  d <- u2$dataset_id[i]; a <- u2$arm[i]; rate <- u2$rate_id[i]; own <- u2$beta_own[i]
  put_fc(d, "karst", a, rate, beta = beta_of(a, own))
  for (m in names(libs)) {
    at <- function(ds, mm, aa) d == ds && m == mm && a == aa
    if (at("dmfit", "alfak-main", "oracle")) next
    if (at("derr", "alfak-main", "oracle")) { ft <- put_fit(d, m, a, rate, status = "error"); put_fc(d, m, a, rate, ft, engine = NULL, status = stat("fit failed: made\nup\there")); next }   # L2D_A4_1.1 fix1
    ft <- if (at("dbuild", "alfak-main", "default")) put_fit(d, m, a, rate, lib = early, bid = "other") else if (at("dout", "alfak-dev", "default")) put_fit(d, m, a, rate, outside = 2L) else put_fit(d, m, a, rate)
    if (at("dmfc", "alfak-dev", "default")) next
    if (at("dorph", "alfak-main", "oracle")) { put_fc(d, m, a, rate, ft); stopifnot(file.rename(paste0(ft$file, ".run.tsv"), paste0(ft$file, ".run.tsv.started"))); next }   # L2D_A4_1.1 fix1
    e <- engine_of(d); b <- beta_of(a, own)
    if (at("dseed", "alfak-dev", "oracle")) e$abm_seeds[3L] <- e$abm_seeds[3L] + 1L
    if (at("drate", "alfak-main", "default")) b <- 6e-5
    ff <- put_fc(d, m, a, rate, ft, beta = b, engine = e)
    if (at("dchg", "alfak-dev", "oracle")) put_fit(d, m, a, rate, note = "written again after the forecast")
    if (at("dmfc", "alfak-main", "oracle")) { x <- readRDS(ff); x$extra <- "changed"; saveRDS(x, ff) }
  }
}
for (a in c("oracle", "default")) { put_fc("lhas", "karst", a, "lit3"); for (m in names(libs)) put_fc("lhas", m, a, "lit3", put_fit("lhas", m, a, "lit3")) }
for (a in c("oracle", "default")) { f <- file.path(run2, "scores", "alfak-dev", "lit1", paste0(kn_run2_fc_id("dok", "alfak-dev", a, "none"), "__score.rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); writeLines("not an rds: never opened", f) }

# ---- the script, as the job calls it ---------------------------------------------------------------------------------------------
run <- function(out, s4 = "s4", expect = "21,11,2", hash_main = hm) {   # L2D_A4_1.1 fix1
  a <- c("--vanilla", shQuote(file.path(fx, "R", "kn_l2d_a4_coverage_Ver2.R")), "--out", out, "--l2d-s4-root", s4, "--s1-dir", "s1", "--run2-root", "results/run2",   # L2D_A4_1.1 fix1
         "--lib-main", "lib_main", "--lib-dev", "lib_dev", "--hash-main", hash_main, "--hash-dev", hd, "--expect", expect)   # L2D_A4_1.1 fix1
  o <- suppressWarnings(system2(rscript, a, stdout = TRUE, stderr = TRUE, env = paste0("KN_OUT=", shQuote(file.path(fx, "results_local")))))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
r <- run("out")
cat(r$out, sep = "\n")
ok(r$status == 0L, "the script ends with exit 0 in a fresh Rscript --vanilla process")
od <- file.path(fx, "out")
rows <- rtab(file.path(od, "a4_cov_rows.tsv"))
one <- function(d, m, a) rows[rows$dataset_id == d & rows$method == m & rows$arm == a, ]
ok(nrow(rows) == 42L && !anyDuplicated(paste(rows$dataset_id, rows$arm, rows$method)), "one row per (data set, arm, build): 21 frame rows x 2")   # L2D_A4_1.1 fix1
x <- one("dok", "alfak-main", "oracle")
ok(x$state == "ok" && x$id_a && x$id_b && x$fit_build_ok && x$fit_library_ok && x$map_outside_Rd == 0L && !x$score_present && one("dok", "alfak-dev", "default")$score_present, "complete records are ok; a score file is noted by existence only")
x <- one("dmfit", "alfak-main", "oracle")
ok(x$state == "missing_fit" && x$need_fit && x$need_forecast && one("dmfit", "alfak-dev", "oracle")$state == "ok", "a missing fit: missing_fit, both needed; the other build is not touched")
x <- one("dmfc", "alfak-dev", "default")
ok(x$state == "missing_forecast" && !x$need_fit && x$need_forecast, "a missing forecast: missing_forecast, the fit is not needed")
x <- one("dmfc", "alfak-main", "oracle")
ok(x$state == "mismatch" && grepl("forecast record differs from its run record", x$reason), "a forecast record that differs from its run record is a mismatch, and the script goes on")
x <- one("derr", "alfak-main", "oracle")
ok(x$state == "ok" && x$fit_status == "error" && !x$fit_map && x$id_a && is.na(x$id_b) && grepl("not comparable", x$id_b_reason), "a recorded method error counts as present; (b) is not comparable")
x <- one("dchg", "alfak-dev", "oracle")
ok(x$state == "mismatch" && !x$id_a && grepl("a: fit_ids sha256 differs", x$reason), "a fit file changed after the forecast fails (a)")
x <- one("dbuild", "alfak-main", "default")
ok(x$state == "mismatch" && !x$fit_build_ok && !x$fit_library_ok, "a wrong build: library_hash and build_id")
x <- one("dseed", "alfak-dev", "oracle"); ok(x$state == "mismatch" && !x$id_b && grepl("b3: abm_seeds", x$reason), "a seed that differs fails (b)")
x <- one("drate", "alfak-main", "default"); ok(x$state == "mismatch" && !x$id_b && grepl("b1: beta_forecast", x$reason), "a rate that differs fails (b)")
x <- one("dout", "alfak-dev", "default"); ok(x$state == "mismatch" && x$map_outside_Rd == 2L, "map_outside_Rd above 0 is a mismatch")
x <- rows[rows$dataset_id == "dr1", ]
ok(nrow(x) == 2L && all(x$arm == "both") && all(x$state == "ok"), "r1: one run serves both arms, one row per build")
ok(sum(rows$state != "ok") == 9L, "no other row is flagged")   # L2D_A4_1.1 fix1
# fix 1   # L2D_A4_1.1 fix1
x <- one("dorph", "alfak-main", "oracle")   # L2D_A4_1.1 fix1
ok(x$state == "mismatch" && !x$fit_completed && x$fc_completed && x$need_fit && x$need_forecast && grepl("forecast completed, fit not completed", x$reason), "fix 1: a completed forecast whose fit is not completed is a mismatch; need_fit and need_forecast stay")   # L2D_A4_1.1 fix1
# fix 2   # L2D_A4_1.1 fix1
x <- one("derr", "alfak-main", "oracle")   # L2D_A4_1.1 fix1
ok(length(readLines(file.path(od, "a4_cov_rows.tsv"))) == 43L && x$fc_status_11 == "fit failed: made up here" && x$fc_status_70 == "fit failed: made up here", "fix 2: a status with a newline and a tab is written on one line")   # L2D_A4_1.1 fix1
# fix 3   # L2D_A4_1.1 fix1
ok(sum(grepl("^today's library hash of .* equals the expected one: yes$", r$out)) == 4L, "fix 3: the job prints that today's library hashes equal the expected ones")   # L2D_A4_1.1 fix1
miss <- rtab(file.path(od, "a4_cov_missing.tsv"))
ok(identical(names(miss), c("dataset_id", "group", "rate_id", "arm", "method", "need_fit", "need_forecast")) && nrow(miss) == 3L && setequal(miss$dataset_id, c("dmfit", "dmfc", "dorph")), "the missing table: the names of step 1.2, the two missing rows")   # L2D_A4_1.1 fix1
cnt <- rtab(file.path(od, "a4_cov_counts.tsv"))
a <- cnt[cnt$group == "all" & cnt$method == "alfak-main", ]
ok(a$rows == 21L && a$missing_fit == 1L && a$mismatch == 4L && abs(a$share_missing - 2 / 21) < 1e-12 && !a$over_limit, "counts per build and the share against the limit")   # L2D_A4_1.1 fix1
oc <- rtab(file.path(od, "a4_cov_outcomes.tsv"))
ok(sum(oc$n[oc$what == "map" & oc$method == "alfak-main"]) == 21L && any(oc$what == "fc_day_11" & oc$value == "outcome: fit failed"), "outcomes: counts add up; status texts are classed")   # L2D_A4_1.1 fix1
lo <- rtab(file.path(od, "a4_cov_leftout.tsv"))
a <- lo[lo$group == "all" & lo$method == "alfak-dev" & lo$arm == "oracle", ]
ok(a$datasets == 2L && a$fit_completed == 1L && a$fit_with_map == 1L && a$fc_completed == 1L && a$fc_engine_result == 1L, "the left-out data sets: counts per build and arm")
re <- rtab(file.path(od, "a4_cov_leftout_reasons.tsv"))
ok(all(re$column == "drop_reason") && sum(re$datasets) == 2L && !any(grepl("never shown", re$value)), "reasons by column name; a numeric column is not shown; the sealed row is not read")
h <- rtab(file.path(od, "a4_cov_hashes.tsv"))
ok(any(h$item == "cmp:library_hash" & h$value == early & !h$expected) && any(h$scope == "library_file" & h$item == "alfakR/R/alfakR.rdb") && any(h$scope == "today"), "hashes: distinct values with counts, the odd one marked, library files listed")
ok(!any(vapply(list.files(od, full.names = TRUE), function(f) "split" %in% names(rtab(f)), NA)) && setequal(list.files(od), c("a4_cov_rows.tsv", "a4_cov_missing.tsv", "a4_cov_counts.tsv",
   "a4_cov_outcomes.tsv", "a4_cov_leftout.tsv", "a4_cov_leftout_reasons.tsv", "a4_cov_hashes.tsv")), "seven tables, none with a split column")

re <- rtab(file.path(od, "a4_cov_leftout_reasons.tsv"))   # L2D_A4_1.1 fix1
ok(identical(unique(re$column), "drop_reason") && sum(re$datasets[re$value == "karst default fit failed"]) == 2L, "stage 1's column drop_reason is read and its values are counted")   # L2D_A4_1.1 fix1
r5 <- run("out_hash", hash_main = early)   # L2D_A4_1.1 fix1
ok(r5$status == 0L && any(r5$out == "today's library hash of alfak-main (fit) equals the expected one: NO") && any(r5$out == "today's library hash of alfak-dev (fit) equals the expected one: yes"), "fix 3: a library that is not the expected one is printed as NO")   # L2D_A4_1.1 fix1

sh <- function() vapply(list.files(od, full.names = TRUE), function(f) digest::digest(file = f, algo = "sha256"), "")
before <- sh(); r2 <- run("out")
ok(r2$status != 0L && any(grepl("nothing is overwritten", r2$out)) && identical(before, sh()), "overwriting is refused and nothing changes")
r3 <- run("out_sealed", s4 = "s4_sealed", expect = "22,12,2")   # L2D_A4_1.1 fix1
ok(r3$status != 0L && any(grepl("sealed id", r3$out)) && !dir.exists(file.path(fx, "out_sealed")), "a sealed row labelled development is refused; nothing is written")
r4 <- run("out_count", expect = "20,11,2")   # L2D_A4_1.1 fix1
ok(r4$status != 0L && any(grepl("expected 20", r4$out)) && !dir.exists(file.path(fx, "out_count")), "a frame of another size is refused")   # L2D_A4_1.1 fix1

cat(sprintf("test_kn_l2d_a4_coverage_Ver2: %d passed, %d failed\n", n_ok, fails))   # L2D_A4_1.1 fix1
quit(status = if (fails) 1L else 0L)
