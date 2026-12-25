# test_kn_l2d_a4n_chain.R -- the whole chain of part b of step 3.1 (line L2d, Amendment 4) on a made-up mirror under the label of this step: tables, fits, classification, start check, T, reference check,
# N, forecasts, classification, per-forecast check, units, state count. Every script runs in a fresh `Rscript --vanilla` process as its job calls it. All data are synthetic. Each check is also run with
# its inputs taken away or changed: it must stop. Form fits are the made-up records of stage C's test builder (no lib_l2d_form3 here); alfak-dev fits are real (the installed alfakR); alfak-main records
# are made up from alfak-dev's (alfak-main cannot be fitted on the Mac). Every forecast is real.
#   Rscript --vanilla R/tests/test_kn_l2d_a4n_chain.R [world tables fits fc checks units]    (default: all; a later section runs on the records that the earlier ones stored)
# Needs <scratch>/libs/lib_l2d_cpl_{code,rvsim} and the two code lists. One heavy R process at a time (the caller holds results_local/l2d_mac_r_lock).
local({
  a <- commandArgs(FALSE); source(file.path(dirname(normalizePath(sub("^--file=", "", a[grep("^--file=", a)]))), "kn_l2d_a4n_test_mirror.R"), local = globalenv())
})
SECTIONS <- commandArgs(trailingOnly = TRUE); if (!length(SECTIONS)) SECTIONS <- c("world", "tables", "fits", "fc", "checks", "units")
ms <- if ("world" %in% SECTIONS) make_mirror() else normalizePath(mirror_dir())
load_world_code(ms)
root <- file.path(ms, "results_hpc", "l2d", LAB); rel <- function(p) sub(paste0("^", ms, "/"), "", p)
RL <- rel(root); TB <- file.path(root, "tables")
pin <- file.path(ms, "lib_alfak_dev_f93b2d2")
tab <- function(n) read_tsv(file.path(TB, n))
ft <- function(n) tab(sprintf("tasks_l2d_a4n_fit_%s.tsv", n)); ct <- function(n) tab(sprintf("tasks_l2d_a4n_fc_%s.tsv", n))
rec <- function(method, id, kind = "forecast") kn_run2_out_file(root, list(kind = kind, method = method, rate_id = "lit2", row_id = id))
fit_rec <- function(d, arm, v, method = "karst") rec(method, kn_run2_fit_id(d, method, arm, v), "fit")
fc_rec <- function(d, arm, v, method = "karst") rec(method, kn_run2_fc_id(d, method, arm, v))
FIT_TABLES <- c("first_forms", "first_u1", "first_alfak_dev", "first_alfak_main", "modes_forms", "main_forms", "main_u1", "main_alfak_dev", "main_alfak_main", "mainu4_forms")
FC_TABLES <- c("T", "N", "forms", "formsu4", "alfak_dev", "alfak_main")
sacct <- function(name, n, state = rep("COMPLETED", n), exit = rep("0:0", n)) {
  writeLines(sprintf("9001_%d|%s|16G|%s", seq_len(n), state, exit), file.path(ms, paste0(name, "_states.txt"))); writeLines("9001\t0\t1", file.path(ms, paste0(name, "_jobs.txt")))
  c("--states", paste0(name, "_states.txt"), "--jobs", paste0(name, "_jobs.txt"))
}
checks <- function(mode, extra = character()) { Sys.sleep(1.05); run_r(ms, "kn_l2d_a4n_checks.R", c(mode, "--l2d-root", RL, extra), SMALL) }
classify <- function(kind, name, ...) {
  t <- if (kind == "fit") ft(name) else ct(name)
  checks(paste0(kind, "_classify"), c("--tasks", sprintf("%s/tables/tasks_l2d_a4n_%s_%s.tsv", RL, kind, name), sacct(paste0(kind, "_", name), nrow(t), ...)))
}
newest_end <- function(kind, name) { f <- sort(list.files(file.path(root, "failed"), pattern = sprintf("^tasks_l2d_a4n_%s_%s__[0-9]{8}T[0-9]{6}__%s_begin[.]txt$", kind, name, kind)), method = "radix")
  e <- file.path(root, "failed", sub("_begin[.]txt$", "_end.txt", f[length(f)])); if (file.exists(e)) readLines(e)[1L] else "unfinished" }
newest_dir <- function(base) { a <- sort(list.files(base), method = "radix"); file.path(base, a[length(a)]) }

# ============================================================ world ===================================================================================================
if ("world" %in% SECTIONS) {
  note("== world")
  dir.create(root, recursive = TRUE, showWarnings = FALSE)
  w <- mirror_world(ms, ms, bases = BASES, special = list(), designs = function(bi, cid) if (bi == 2L) integer(0) else 2L, label = LAB, forms = c("U0", "U1", "U2", "U3", "U4a", "U4b"))
  d <- w$ds
  ok(nrow(d) == 8L && all(d$generator == "abm_karst"), "the made-up world has 8 data sets of KARST's simulator")
  d$stage <- ifelse(as.character(d$base_seed) == as.character(BASES[1L]), "first", "main")
  d$group <- ifelse(grepl("-chr-x2$", d$condition_id), "cpl-chr", "cpl")
  d$cpl_level_id <- sub("^CPL-J3P4g-([a-z0-9]+).*$", "\\1", d$condition_id)
  write_tsv(d, file.path(TB, "l2d_a4n_datasets.tsv")); write_tsv(w$pops, file.path(TB, "l2d_a4n_populations.tsv"))
  # the 7 most frequent karyotypes of each made-up data set (seconds per fit and forecast), and the node files where the truth task of the real chain puts them
  for (i in seq_len(nrow(d))) {
    f <- file.path(root, "datasets", d$generator[i], paste0(d$dataset_id[i], ".rds")); x <- readRDS(f)
    keep <- sort(order(rowSums(x$counts), decreasing = TRUE, method = "radix")[1:7]); x$counts <- x$counts[keep, , drop = FALSE]; x$depth <- colSums(x$counts)
    stopifnot(all(x$depth > 0)); saveRDS(x, f); mw_runrec(f, "ok")
    write_tsv(data.frame(karyotype = rownames(x$counts)), file.path(root, "truths", d$generator[i], paste0(d$dataset_id[i], "__nodes.tsv")))
  }
  # the form fits of the builder (oracle arm): the fields the checks read, and the default arm as a shifted copy
  for (id in d$dataset_id) for (fm in c("U0", "U1", "U2", "U3", "U4a", "U4b")) {
    f <- fit_rec(id, "oracle", paste0("L2d-", fm))
    edit_rec(f, function(r) { r$extra$map_outside_Rd <- 0L; r$extra$l2d$objective <- 100; r$extra$l2d$structure_ok <- TRUE; r$extra$l2d$scale_dosage <- 0.3; r$extra$l2d$scale_step <- 0.2; r })
    copy_rec(f, fit_rec(id, "default", paste0("L2d-", fm)), function(r) { r$map$mean <- r$map$mean + 0.001; r })
  }
}

# ============================================================ tables ==================================================================================================
if ("tables" %in% SECTIONS) {
  note("== tables")
  targ <- function(r = RL) c("tables", "--l2d-root", r)
  run_tab <- function(r = RL, env = SMALL) run_r(ms, "kn_l2d_a4n_fit_tables.R", targ(r), env)
  for (l in c("l2d_20261217b", "l2d_s3_20261218", "l2d_cpl_20261220", "l2d_a4cpl_20261223")) { r <- run_tab(file.path("results_hpc", "l2d", l)); ok(r$status != 0L && grepl("is not a label folder|refused", r$out), paste("the label of another stage is refused:", l)) }
  r <- run_tab(env = c(SMALL, "KN_SUPERSEDE=1")); ok(r$status != 0L && grepl("KN_SUPERSEDE", r$out), "KN_SUPERSEDE is refused")
  r <- run_tab(env = character(0)); ok(r$status != 0L && grepl("expected", r$out) && !file.exists(file.path(TB, "tasks_l2d_a4n_manifest.tsv")), "without the test switches the made-up counts stop the table maker")
  d1 <- tab("l2d_a4n_datasets.tsv")[1L, ]; dsf <- file.path(root, "datasets", d1$generator, paste0(d1$dataset_id, ".rds"))
  r <- without(dsf, run_tab()); ok(r$status != 0L && grepl("lack their dataset file", r$out), "a data set without its file: stop")
  r <- run_tab(); ok(r$status == 0L, paste("the tables are made", if (r$status) show_tail(r)))
  n <- vapply(FIT_TABLES, function(x) nrow(ft(x)), 0L); note("fit rows: %s", paste(FIT_TABLES, n, collapse = ", "))
  ok(identical(unname(n[-5L]), c(40L, 8L, 8L, 8L, 24L, 8L, 8L, 8L, 16L)), "first: 4 data sets x 2 arms x (5 forms, U1, two alfak); main: x (3 forms, U1, two alfak, U4 two forms)")
  m <- vapply(FC_TABLES, function(x) nrow(ct(x)), 0L); ok(identical(unname(m), c(8L, 16L, 64L, 32L, 16L, 16L)), paste("forecast rows T N forms formsu4 alfak:", paste(m, collapse = " ")))
  links <- Sys.glob(file.path(root, "truths", "truth", "lit2", "*"))
  ok(length(links) == 24L && all(nzchar(Sys.readlink(links))), "24 links to truth records and node files")
  r <- run_tab(); ok(r$status != 0L && grepl("the tables of this label are complete", r$out), "a second run on complete tables: refused")
  # a run that died before its manifests: run again; a changed table is a stop, not overwritten
  mans <- file.path(TB, c("tasks_l2d_a4n_manifest.tsv", "tasks_l2d_a4n_fc_manifest.tsv")); before <- vapply(mans, sha, "")
  unlink(mans); r <- run_tab(); ok(r$status == 0L && identical(vapply(mans, sha, ""), before), paste("a run that died (no manifests) is run again and gives the same manifests", if (r$status) show_tail(r)))
  unlink(mans); f <- file.path(TB, "tasks_l2d_a4n_fit_main_u1.tsv"); x <- readLines(f); writeLines(x[-length(x)], f)
  r <- run_tab(); ok(r$status != 0L && grepl("differs from what this run would write", r$out) && !file.exists(mans[1L]), "a partial table left behind: stop, nothing overwritten")
  unlink(f); r <- run_tab(); ok(r$status == 0L && identical(vapply(mans, sha, ""), before), "after it is taken away the run completes")
}

# ============================================================ fits, classification, start check ==========================================================================
if ("fits" %in% SECTIONS) {
  note("== fits")
  fit_env <- function(method, plugins) c("KN_RUN2_KIND=fit", paste0("KN_RUN2_METHOD=", method), paste0("KN_RUN2_PLUGINS=", plugins), paste0("KN_RUN2_OUT=", root), paste0("KN_RUN2_DATASETS=", file.path(root, "datasets")),
                                         paste0("KN_RUN2_NODES=", file.path(root, "truths", "truth")), "KN_RUN2_REQUIRE_NODES=1")
  for (nm in c("first_alfak_dev", "main_alfak_dev")) {
    t <- ft(nm)
    res <- lapply(as.integer(t$task), function(i) run_r(ms, "kn_run2_task.R", c(sprintf("%s/tables/tasks_l2d_a4n_fit_%s.tsv", RL, nm), as.character(i)), fit_env("alfak-dev", "R/kn_e2_plugins.R")))
    files <- vapply(seq_len(nrow(t)), function(i) fit_rec(t$dataset_id[i], t$arm[i], t$variant[i], "alfak-dev"), "")
    good <- all(vapply(res, `[[`, 0L, "status") == 0L) && all(file.exists(files)) && all(vapply(files, function(f) identical(readRDS(f)$status, "ok"), NA))
    ok(good, sprintf("%s: %d real alfak-dev fits on the tables of this step, all ok %s", nm, nrow(t), if (!good) show_tail(res[[1L]]) else ""))
    for (i in seq_len(nrow(t))) { d <- t$dataset_id[i]; a <- t$arm[i]; edit_rec(files[i], function(r) { r$extra$map_outside_Rd <- 0L; r })
      copy_rec(files[i], fit_rec(d, a, "default", "alfak-main"), function(x) { x$method <- "alfak-main"; x$row_id <- x$fit_id <- kn_run2_fit_id(d, "alfak-main", a, "default"); x }) }
  }
  # the extra starts: made up from the standard fit of the same form
  t <- ft("modes_forms")
  for (i in seq_len(nrow(t))) { form <- sub("-m[1-4]$", "", t$variant[i]); copy_rec(fit_rec(t$dataset_id[i], "oracle", form), fit_rec(t$dataset_id[i], "oracle", t$variant[i])) }
  note("extra starts: %d", nrow(t))
  for (nm in FIT_TABLES) { r <- classify("fit", nm); ok(r$status == 0L && newest_end("fit", nm) == "PASS", paste("fit classification passes:", nm, if (r$status) show_tail(r, 400L))) }
  nm <- "main_u1"; t <- ft(nm); f1 <- fit_rec(t$dataset_id[1L], t$arm[1L], t$variant[1L])
  r <- without(f1, classify("fit", nm, state = rep("OUT_OF_MEMORY", nrow(t)))); ok(r$status == 1L && newest_end("fit", nm) %in% c("PENDING", "STOP"), "one record away (out of memory): not a pass, and the newest attempt says so")
  r <- classify("fit", nm); ok(r$status == 0L && newest_end("fit", nm) == "PASS", "the same table classified again: the newest attempt passes")
  files <- vapply(seq_len(nrow(t)), function(i) fit_rec(t$dataset_id[i], t$arm[i], t$variant[i]), "")
  r <- without(files, classify("fit", nm)); ok(r$status == 1L, "all records of a table away: not a pass"); r <- classify("fit", nm)
  note("== start check")
  r <- checks("start_check"); d <- newest_dir(file.path(TB, "l2d_a4n_start_check")); txt <- readLines(file.path(d, "start_check.txt"))
  ok(r$status == 0L && grepl("^NOTICE", txt[length(txt)]) && any(grepl("2 event-free data sets", txt)), paste("start check: exit 0, a notice (2 readings of 18 on the made-up world)", if (r$status) show_tail(r)))
  t <- ft("modes_forms"); files <- vapply(seq_len(nrow(t)), function(i) fit_rec(t$dataset_id[i], "oracle", t$variant[i]), "")
  r <- without(files, checks("start_check")); ok(r$status == 1L && grepl("missing or unclassified", r$out), "start check with every extra start away: exit 1")
  r <- checks("start_check"); ok(r$status == 0L, "and again with them: exit 0")
}

# ============================================================ forecasts ===================================================================================================
fc_env <- function(method) c("KN_RUN2_KIND=forecast", paste0("KN_RUN2_METHOD=", method), "KN_RUN2_PLUGINS=R/kn_l2d_a4n_fc_plugins.R", paste0("KN_L2D_A4N_OUT=", root),
  if (method %in% c("ref_neutral", "ref_true_landscape")) c(paste0("KN_CPL_CODE=", file.path(ms, "lib_l2d_cpl_code")), paste0("RVSIM_LIB=", file.path(ms, "lib_l2d_cpl_rvsim"))))
method_of <- c(T = "ref_true_landscape", N = "ref_neutral", forms = "karst", formsu4 = "karst", alfak_dev = "alfak-dev", alfak_main = "alfak-main")
run_fc <- function(name, tasks = NULL, env = fc_env(method_of[[name]]), libs = pin) {
  t <- ct(name); if (is.null(tasks)) tasks <- as.integer(t$task)
  lapply(tasks, function(i) run_r(ms, "kn_l2d_a4n_fc_task.R", c(sprintf("%s/tables/tasks_l2d_a4n_fc_%s.tsv", RL, name), as.character(i)), env, libs))
}
if ("fc" %in% SECTIONS) {
  note("== forecasts")
  r <- run_fc("forms", 1L, env = c(fc_env("karst"), "KN_SUPERSEDE=1"))[[1L]]; ok(r$status != 0L && grepl("KN_SUPERSEDE", r$out), "KN_SUPERSEDE is refused (forecast task)")
  r <- run_fc("forms", 1L, env = sub(LAB, "l2d_cpl_20261220", fc_env("karst")))[[1L]]; ok(r$status != 0L && grepl("l2d_a4new", r$out), "another stage's label as the write folder is refused")
  r <- run_fc("forms", 1L, libs = c(pin, file.path(ms, "lib_l2d_form3")))[[1L]]; ok(r$status != 0L && grepl("stage library", r$out), "a stage library on the path of a forecast is refused")
  r <- classify("fc", "T", state = rep("PENDING", nrow(ct("T")))); ok(r$status == 1L && newest_end("fc", "T") == "PENDING", "T before its forecasts: classified as pending, not a pass")
  for (name in c("T", "N", "forms", "formsu4", "alfak_dev", "alfak_main")) {
    res <- run_fc(name); st <- vapply(res, `[[`, 0L, "status"); ok(length(st) > 0L && all(st == 0L), sprintf("%s: %d forecast(s) exit 0 %s", name, length(st), if (any(st != 0L)) show_tail(res[[which(st != 0L)[1L]]]) else ""))
    t <- ct(name); files <- vapply(seq_len(nrow(t)), function(i) rec(t$method[i], t$row_id[i]), ""); ok(all(file.exists(files)), paste(name, ": every record is there"))
    status <- vapply(files[file.exists(files)], function(f) as.character(readRDS(f)$status %||% readRDS(f)$run_status)[1L], "")
    note("%s statuses: %s", name, paste(names(table(status)), table(status), collapse = ", "))
  }
  tg <- ct("T"); ok(all(file.exists(file.path(root, "forecasts", "ref_true_landscape", "lit2", paste0(tg$dataset_id, "__fc_targets.rds")))), "a target record for every data set")
}

# ============================================================ classification, per-forecast check, reference check =========================================================
if ("checks" %in% SECTIONS) {
  note("== fc classification")
  for (name in c("T", "N", "forms", "formsu4", "alfak_dev", "alfak_main")) { r <- classify("fc", name); ok(r$status == 0L && newest_end("fc", name) == "PASS", paste("fc classification passes:", name, if (r$status) show_tail(r, 500L))) }
  t <- ct("forms"); files <- vapply(seq_len(nrow(t)), function(i) rec(t$method[i], t$row_id[i]), "")
  r <- without(files, classify("fc", "forms", state = rep("FAILED", nrow(t)), exit = rep("1:0", nrow(t)))); ok(r$status == 1L && newest_end("fc", "forms") == "STOP", "all forms records away after crashes: STOP")
  r <- without(files[1L], classify("fc", "forms", state = rep("TIMEOUT", nrow(t)))); ok(r$status == 1L && newest_end("fc", "forms") != "PASS", "one record away: not a pass")
  # fix A1: a forecast that stopped for a missing input, whose fit is a final failure in a classification but has a completed record NOW, is not an outcome
  i <- which(t$variant == "F-L2d-U2" & t$arm == "oracle")[1L]; fid <- t$fit_ids[i]
  fakefit <- file.path(root, "failed", "tasks_l2d_a4n_fit_main_forms__20990101T000000__fit_rows.tsv")
  write_tsv(data.frame(row_id = fid, class = "failed_oom_top"), fakefit)
  r <- without(files[i], classify("fc", "forms", state = ifelse(seq_len(nrow(t)) == i, "FAILED", "COMPLETED"), exit = ifelse(seq_len(nrow(t)) == i, "3:0", "0:0")))
  rows <- read_tsv(sort(Sys.glob(file.path(root, "failed", "tasks_l2d_a4n_fc_forms__*__fc_rows.tsv")), method = "radix", decreasing = TRUE)[1L])
  ok(rows$fit_final[i] == "FALSE" && r$status == 1L, "A1: the fit has a completed record now: the forecast is not counted as an outcome through its fit")
  r <- without(c(files[i], rec("karst", fid, "fit")), classify("fc", "forms", state = ifelse(seq_len(nrow(t)) == i, "FAILED", "COMPLETED"), exit = ifelse(seq_len(nrow(t)) == i, "3:0", "0:0")))
  rows <- read_tsv(sort(Sys.glob(file.path(root, "failed", "tasks_l2d_a4n_fc_forms__*__fc_rows.tsv")), method = "radix", decreasing = TRUE)[1L])
  ok(rows$fit_final[i] == "TRUE", "the same fit without a completed record: an outcome through its fit")
  unlink(fakefit); r <- classify("fc", "forms"); ok(r$status == 0L, "classified again with everything in place: PASS")

  note("== per-forecast check")
  verdict <- function() { d <- newest_dir(file.path(TB, "l2d_a4n_fc_perfc")); f <- file.path(d, "verdict.txt"); if (file.exists(f)) readLines(f)[1L] else "unfinished" }
  perfc <- function() checks("perfc")
  r <- perfc(); ok(r$status == 0L && verdict() == "PASS", paste("per-forecast and neutral checks pass", if (r$status) show_tail(r, 1500L)))
  cnt <- read_tsv(file.path(newest_dir(file.path(TB, "l2d_a4n_fc_perfc")), "counts.tsv")); ok(nrow(cnt) == 16L && all(as.integer(cnt$n_expected) == 8L), "16 members x arms, 8 expected each")
  print(cnt[, c("member", "arm", "n_expected", "a_evaluated", "b_evaluated", "c_evaluated", "bT_evaluated", "n_self", "n_short")], row.names = FALSE)
  all_fc <- unlist(lapply(c("forms", "formsu4", "alfak_dev", "alfak_main"), function(n) { x <- ct(n); vapply(seq_len(nrow(x)), function(i) rec(x$method[i], x$row_id[i]), "") }))
  r <- without(all_fc, perfc()); ok(r$status == 1L && verdict() == "FAIL", "all forecasts away: the check stops")
  x <- ct("alfak_main"); r <- without(vapply(seq_len(nrow(x)), function(i) rec(x$method[i], x$row_id[i]), ""), perfc()); ok(r$status == 1L, "one member away (alfak-main): stops")
  f <- all_fc[grepl("__oracle__", basename(all_fc), fixed = TRUE)]; stopifnot(length(f) > 0L); r <- without(f, perfc()); ok(r$status == 1L, "one arm away (oracle): stops")
  x <- ct("N"); nf <- vapply(seq_len(nrow(x)), function(i) rec(x$method[i], x$row_id[i]), "")
  r <- without(nf, perfc()); ok(r$status == 1L && grepl("PENDING: 16 neutral", r$out), "every N away: pending, not a pass")
  r <- without(nf[x$arm == "default"], perfc()); ok(r$status == 1L && grepl("neutral check compared no forecast in arm.s.: default", r$out), "one arm of N away: stops")
  tg <- ct("T"); t1 <- rec("ref_true_landscape", tg$row_id[1L])
  r <- without(t1, perfc()); ok(r$status == 1L && grepl("pending", r$out) && grepl("T has no completed record", r$out), "one T away: its N forecasts are pending and not an outcome; stop")
  r <- with_rec(rec("ref_neutral", x$row_id[1L]), function(z) { z$map$mean <- z$map$mean + 0.01; z }, perfc()); ok(r$status == 1L && grepl("neutral forecast.s. fail the check", r$out), "a changed neutral map: stops")
  r <- perfc(); ok(r$status == 0L && verdict() == "PASS", "everything back: the newest attempt passes")

  note("== reference check")
  rc <- function(...) { Sys.sleep(1.05); run_r(ms, "kn_l2d_a4n_refcheck.R", c("--l2d-root", RL, ...), SMALL) }
  rcv <- function() { d <- newest_dir(file.path(TB, "l2d_a4n_refcheck", "collect")); f <- if (length(d)) file.path(d, "verdict.txt") else ""; if (file.exists(f)) readLines(f)[1L] else "unfinished" }
  r <- rc("--collect"); ok(r$status != 0L && grepl("reading 1 of the reference check is missing", r$out), "collect before any reading: stops")
  r <- rc(); ok(r$status == 0L, paste("reading 1", if (r$status) show_tail(r)))
  r <- rc("--collect"); ok(r$status == 0L && rcv() == "PASS", paste("collect passes", if (r$status) show_tail(r)))
  tf <- file.path(root, "forecasts", "ref_true_landscape", "lit2", paste0(tg$dataset_id[1L], "__fc_targets.rds"))
  keep <- paste0(tf, ".keep")
  change <- function(fn) { stopifnot(file.copy(tf, keep, overwrite = TRUE)); saveRDS(fn(readRDS(keep)), tf) }
  back <- function() { stopifnot(file.copy(keep, tf, overwrite = TRUE)); unlink(keep) }
  r <- without(vapply(tg$row_id, function(i) rec("ref_true_landscape", i), ""), rc()); ok(r$status == 1L && grepl("STOP S-A4-2", r$out), paste("all T records away: the reference check stops", if (r$status != 1L) show_tail(r)))
  r <- without(t1, rc()); ok(r$status == 1L && grepl("STOP S-A4-2", r$out), "one T record away (C4): stops")
  r <- rc("--collect"); ok(r$status == 1L && rcv() == "FAIL", "and collect on that reading stops: the older pass does not count")
  change(function(z) { z$ref_set$fitness[1L] <- z$ref_set$fitness[1L] + 1e-6; z }); r <- rc(); back()
  ok(r$status == 0L && grepl("KINDS", r$out) || grepl("need the kinds", r$out), "a changed reference fitness (C1): not passed (the node kinds are asked for)")
  r <- rc("--collect"); ok(r$status == 1L && rcv() == "FAIL", "collect with a C1 row not passed: stops")
  change(function(z) { z$parent[1L] <- z$parent[1L] + 1; z }); r <- rc(); back()
  ok(r$status == 1L && grepl("STOP S-A4-2", r$out), paste("a changed target record (C3): stops", if (r$status != 1L) show_tail(r)))
  r <- rc(); ok(r$status == 0L, "reading 1 again with the records as they are"); r <- rc("--collect"); ok(r$status == 0L && rcv() == "PASS", "collect passes again: the newest attempt counts")
  d <- newest_dir(file.path(TB, "l2d_a4n_refcheck", "read")); unlink(file.path(d, "finished.txt"))
  r <- rc("--collect"); ok(r$status != 0L && grepl("did not finish", r$out), "an unfinished newest reading: collect stops instead of taking the older one")
  r <- rc(); r <- rc("--collect"); ok(r$status == 0L && rcv() == "PASS", "a further attempt completes it")
  # the evaluation of the node rule: repeatable, one folder per attempt
  writeLines(tg$dataset_id[1:2], file.path(ms, "rows.txt"))
  ev <- function() { Sys.sleep(1.05); run_r(ms, "kn_l2d_a4n_refcheck.R", c("--l2d-root", RL, "--eval-only", "--rows-file", "rows.txt"), c(SMALL, paste0("KN_CPL_CODE=", file.path(ms, "lib_l2d_cpl_code")), paste0("RVSIM_LIB=", file.path(ms, "lib_l2d_cpl_rvsim")))) }
  r1 <- ev(); r2 <- ev(); ok(r1$status == 0L && r2$status == 0L && length(list.files(file.path(root, "fc_check", "c1_eval"))) == 2L, paste("the evaluation twice: two attempt folders", if (r1$status) show_tail(r1)))
}

# ============================================================ units and state count ======================================================================================
if ("units" %in% SECTIONS) {
  note("== units")
  fs <- file.path(ms, "R", "kn_l2d_a4n_units_settings.R")
  write(c("KL2A4CU$levels <- c('str', 'm0p50')", "KL2A4CU$n_datasets <- 8L", "KL2A4CU$n_bases <- 2L", "KL2A4CU$n_rows <- 16L", "KL2A4CU$n_per_cell <- 2L", "KL2A4CU$n_bases_per_cell <- 2L"), fs, append = TRUE)
  mt <- function(env = character(0)) run_r(ms, "kn_l2d_a4n_units.R", c("make-tasks", "--l2d-root", RL), env)
  r <- mt("KN_SUPERSEDE=1"); ok(r$status != 0L && grepl("KN_SUPERSEDE", r$out), "units table with KN_SUPERSEDE: refused")
  r <- run_r(ms, "kn_l2d_a4n_units.R", c("make-tasks", "--l2d-root", "results_hpc/l2d/l2d_a4cpl_20261223")); ok(r$status != 0L && grepl("must lie below", r$out), "units table under stage 2's label: refused")
  r <- mt(); ok(r$status == 0L && grepl("8 data sets, 0 of the hinge twin, 2 base seeds, 16", r$out), paste("the units table: 8 data sets, 2 bases, 16 (data set, arm) rows", if (r$status) show_tail(r)))
  r <- mt(); ok(r$status != 0L && grepl("exist already", r$out), "made once")
  uf <- file.path(TB, "tasks_l2d_a4n_units.tsv"); h <- sha(uf); unlink(file.path(TB, "tasks_l2d_a4n_units_manifest.tsv"))
  r <- mt(); ok(r$status == 0L && sha(uf) == h, "a run that died before the manifest is run again")
  code <- run_r(ms, "kn_l2d_a4n_units.R", "--code-hash"); HASH <- trimws(code$out); ok(code$status == 0L && grepl("^[0-9a-f]{64}$", HASH), paste("units code hash", HASH))
  e <- new.env(); for (f in c("kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_a4c_units_Ver2.R")) sys.source(file.path(ms, "R", f), envir = e); sys.source(file.path(ms, "R", "kn_l2d_a4n_units.R"), envir = e, keep.source = FALSE)
  files <- e$ka4u_code_files("units")
  writeLines(paste0(vapply(file.path(ms, files), sha, ""), "  ", files), file.path(root, "protocol_sha256_a4u_u1.txt"))
  ut <- tab("tasks_l2d_a4n_units.tsv")
  env <- c(paste0("KN_L2D_A4_OUT=", root), "KN_L2D_A4_UNITS_TAG=u1", "KN_L2D_A4_PROTOCOL=protocol_sha256_a4u_u1.txt")
  res <- lapply(as.integer(ut$task), function(i) run_r(ms, "kn_l2d_a4n_units.R", c(sprintf("%s/tables/tasks_l2d_a4n_units.tsv", RL), as.character(i)), env))
  st <- vapply(res, `[[`, 0L, "status"); ok(length(st) == 8L && all(st == 0L), paste("8 unit tasks exit 0", if (any(st != 0L)) show_tail(res[[which(st != 0L)[1L]]])))
  U <- lapply(list.files(file.path(root, "a4_units_u1", "lit2"), pattern = "[.]rds$", full.names = TRUE), readRDS)
  ok(length(U) == 8L && all(vapply(U, function(z) length(z$records) == 2L && all(vapply(z$records, function(q) all(q$checks$done) && is.null(q$item_s), NA)), NA)), "8 unit records, both arms, every member done, item S not asked")
  r <- run_r(ms, "kn_l2d_a4n_states.R", c("--l2d-root", RL, "--units-tag", "u1", "--table", sprintf("%s/tables/tasks_l2d_a4n_units.tsv", RL), "--states-tag", "s1"))
  ok(r$status == 0L, paste("the state count", if (r$status) show_tail(r)))
}
done_tests()
