# test_kn_l2d_a4_units.R -- the unit step of stage 1 of amendment 4 (line L2d, step 1.2 part b, L2D_A4_1.2b): the units table, the record of one data set and arm, and the whole step on a made-up world on disk:
# make-tasks, the protocol file, one fresh `Rscript --vanilla` process per task as the job runs it, then the scorer on the records. SYNTHETIC data only.
#   Rscript R/tests/test_kn_l2d_a4_units.R      (KN_L2D_A4_SECTIONS=1,2 runs some sections; KN_L2D_A4_SCRATCH names the scratch folder, default <study>/results_local/l2d_a4_score_dev/units_test)
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
SCR <- Sys.getenv("KN_L2D_A4_SCRATCH", file.path(study, "results_local", "l2d_a4_score_dev", "units_test"))
sections <- as.integer(strsplit(Sys.getenv("KN_L2D_A4_SECTIONS", "1,2"), ",", fixed = TRUE)[[1L]])
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L; invisible(p) }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))

suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib.R", "kn_l2d_a4_units_own.R")) source(file.path(study, "R", f))
.ksg_build <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE); .ksg_lookup <- .ksg_build
kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)
source(file.path(here, "l2d_a4_fixtures.R"))
QL <- c(K0 = 0.5, U1 = 0.8, U2 = 0.8, U3 = 0.8, U4a = 0.8, U4b = 0.8, Am = 0.3, Ad = 0.35, N = 0.05, T = 1)
BETA <- c(lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, r1 = 5e-5)

# rows of part a's form forecast tables for data sets `ds` (dataset_id, base_seed, group, rate_id, arms)
fc_rows <- function(ds) do.call(rbind, lapply(seq_len(nrow(ds)), function(i) {
  d <- ds[i, ]; arms <- strsplit(d$arms, ";", fixed = TRUE)[[1L]]
  x <- expand.grid(arm = arms, variant = unname(KA4U$fc_variant[KA4U$new_forms]), stringsAsFactors = FALSE)
  data.frame(dataset_id = d$dataset_id, population_id = paste0("syn_pop_", d$base_seed), base_seed = d$base_seed, condition_id = "C1", set = "core", rate_id = d$rate_id, generator = "abm_karst", design_id = "D1",
             split = "development", cutoff_day = "20", n_tp = "2", beta_own = BETA[[d$rate_id]], arm = x$arm, group = d$group, variant = x$variant, stringsAsFactors = FALSE)
}))
DS <- data.frame(dataset_id = c("syn_a", "syn_b", "syn_c", "syn_d"), base_seed = c("100000", "102", "103", "104"), group = c("iso", "chr", "bg-G", "ctx"), rate_id = c("lit1", "lit2", "r1", "lit3"),
                 arms = c("default;oracle", "oracle", "both", "default;oracle"), stringsAsFactors = FALSE)

# ============================================================ 1: pure =====================================================================================================
if (1L %in% sections) {
cat("== 1. the units table and the record of one data set and arm ==\n")
fc <- fc_rows(DS)
al <- list(`alfak-dev` = data.frame(dataset_id = c("syn_a", "syn_b"), arm = c("oracle", "oracle"), fit_from = c("label", "run2"), stringsAsFactors = FALSE))
u <- ka4u_units_table(fc, al, expected = c(datasets = 4L, rows = 6L))
ok(nrow(u) == 4L && identical(u$arms, c("default;oracle", "oracle", "both", "default;oracle")) && identical(u$task, 1:4), "one row per data set, with the planned arms")
ok(identical(u$ad_from_oracle, c("new_label", "new_run2", "", "run2")) && identical(u$am_from_default, c("run2", "", "", "run2")) && identical(u$ad_from_both, c("", "", "run2", "")), "where alfak's record and fit come from, per arm")
ok(identical(u$base_seed[1L], "100000"), "a base seed of 100000 stays text")
ok(grepl("exactly the four forms", err_msg(ka4u_units_table(fc[-1L, ], list(), NULL))), "made to fail: a (data set, arm) row without one form")
bad <- fc; bad$split[1L] <- "sealed"; ok(grepl("not development", err_msg(ka4u_units_table(bad, list(), NULL))), "made to fail: a row that is not development")
bad <- fc; bad$arm[bad$dataset_id == "syn_c"] <- "oracle"; ok(grepl("an arm is not", err_msg(ka4u_units_table(bad, list(), NULL))), "made to fail: r1 with arm oracle")
ok(grepl("S-A4-2", err_msg(ka4u_units_table(fc, list(), c(datasets = 5L, rows = 6L)))), "made to fail: the counts of the frame")
ok(grepl("fit_from", err_msg(ka4u_units_table(fc, list(`alfak-dev` = data.frame(dataset_id = "syn_a", arm = "oracle", fit_from = "x")), NULL))), "made to fail: an unknown fit_from")

tg <- mk_target("syn_a"); id <- mk_id("syn_a", "101", "own", "iso", "lit2", "abm_karst", "yes", beta_own = BETA[["lit2"]])
p <- mk_pieces("syn_a", "oracle", "lit2", BETA[["lit2"]], tg, QL)
rec <- function(p, arm = "oracle", stored = list()) ka4u_record(id, arm, p$recs, p$fits, p$facts, tg, NULL, stored)
ck <- function(r, m) r$checks[r$checks$member == m, ]
r <- rec(p)
ok(all(r$checks$usable) && identical(r$checks$member, KA4U$members) && all(r$members$status == "ok") && nrow(r$members) == 33L, "eleven members with three horizons, every check passes")
ok(ck(r, "U1")$id_a && ck(r, "U1")$id_b && ck(r, "U1")$id_c && ck(r, "Am")$id_a && ck(r, "Am")$id_b && is.na(ck(r, "Am")$id_c), "checks (a), (b), (c) for the forms; (a) and (b) for alfak")
ok(all(r$members$member[r$members$member == "P"] == "P") && all(is.finite(r$members$log_score[r$members$member == "P"])), "no change is scored")
q <- p; q$fits$U3$sha_now <- "S_changed"; x <- rec(q); ok(isFALSE(ck(x, "U3")$id_a) && isFALSE(ck(x, "U3")$usable) && ck(x, "U1")$usable, "identity (a) fails for one form only")
q <- p; q$recs$U4a$rec$engine$abm_seeds <- q$recs$U4a$rec$engine$abm_seeds + 1L; x <- rec(q); ok(isFALSE(ck(x, "U4a")$id_b) && grepl("b3", ck(x, "U4a")$reason), "identity (b) fails")
q <- p; q$recs$U4b$rec$x0 <- rev(q$recs$U4b$rec$x0); x <- rec(q); ok(isFALSE(ck(x, "U4b")$id_c), "identity (c) fails")
q <- p; q$recs$K0 <- NULL; q$recs$U0r <- mk_info(mk_run("syn_a", tg, "karst", KA4U$replacement, "oracle", BETA[["lit2"]], q$fits$default$id, q$fits$default$sha_now, w = 0.5, tag = "K0"), ka4u_fc_id("syn_a", "oracle", "lit2", "U0r"))
x <- rec(q); ok(all(x$members$source_member[x$members$member == "K0"] == KA4U$replacement) && all(x$members$status[x$members$member == "K0"] == "ok"), "the default falls back to stage 4's replacement (S4 9.1)")
q <- p; q$recs$K0 <- NULL; x <- rec(q); ok(all(x$members$status[x$members$member == "K0"] == "missing"), "no default at all: missing, not an error")
q <- p; q$facts$U2 <- list(has_map = TRUE, map_outside_Rd = 3L); ok(ck(rec(q), "U2")$map_outside_Rd == 3L, "map_outside_Rd is taken from the fit record")
q <- p; q$recs$U1$rec$arm <- "default"; ok(grepl("not the record of its place", err_msg(rec(q))), "made to fail: a record of another arm in a slot")
stored <- list(K0 = ka4u_units_of(p$recs$K0$rec, tg, ke4_target_horizons(tg)$scored))
x <- rec(p, stored = stored); s <- x$item_s; ok(all(s$compared[s$member == "K0"]) && kl1f_item_s_judge(s[s$compared, ])$n_equal == 3L && !any(s$compared[s$member == "N"]), "item S: compared where a stored score exists, else not compared")
q <- p; q$recs$U1 <- q$recs$K0; q$recs$U1$rec$variant <- "F-L2d-U1"; q$fits$U1 <- q$fits$default; x <- rec(q); ok(x$item_d$n_compared == 1L && x$item_d$n_equal == 1L, "item D: equal rate and map, equal forecast")
x <- ka4u_record(id, "oracle", list(), p$fits, p$facts, NULL, "no target record: x", list())
ok(all(x$members$status == "no target record: x") || all(x$members$status[x$members$member != "P"] == "missing"), "a data set without a target: no error")
ok(ka4u_label_ok("l2d_a4own_20261224") && !ka4u_label_ok("l2d_a4cpl_20261224") && !ka4u_label_ok("l2d_s6_20261224") && !ka4u_label_ok("l2d_a4own_2026122"), "a label of another stage is refused")
ok(identical(ka4u_arm_key("both", "r1", "karst"), "both") && identical(ka4u_arms_of("r1"), "both") && ka4u_beta_row("default", 0.01) == 5e-5 && ka4u_beta_row("oracle", 0.01) == 0.01, "arms and rates")
}

# ============================================================ 2: on disk ==================================================================================================
if (2L %in% sections) {
cat("== 2. the step on a made-up world: make-tasks, one fresh process per task, the scorer on the records ==\n")
MS <- file.path(SCR, "mirror"); unlink(MS, recursive = TRUE); mk_mirror(MS, study)
L <- file.path(MS, "results_hpc", "l2d", "l2d_a4own_20261224"); L4 <- file.path(MS, "results_hpc", "l2d", "l2d_s4_20261219"); R2 <- file.path(MS, "run2")
TB <- file.path(L, "tables"); dir.create(TB, recursive = TRUE)
fc <- fc_rows(DS)
wtab(fc[fc$dataset_id %in% c("syn_a", "syn_b"), ], file.path(TB, "tasks_l2d_a4o_fc_first.tsv")); wtab(fc[fc$dataset_id %in% c("syn_c", "syn_d"), ], file.path(TB, "tasks_l2d_a4o_fc_rest.tsv"))
al <- fc[fc$dataset_id == "syn_a" & fc$arm == "oracle", ][1L, ]; al$fit_from <- "label"
wtab(al, file.path(TB, "tasks_l2d_a4o_fc_alfak_dev.tsv"))
mf <- c("tasks_l2d_a4o_fc_first.tsv", "tasks_l2d_a4o_fc_rest.tsv", "tasks_l2d_a4o_fc_alfak_dev.tsv")
wtab(data.frame(role = "output", file = paste0("tables/", mf), sha256 = vapply(file.path(TB, mf), function(z) digest::digest(file = z, algo = "sha256"), "")), file.path(TB, "tasks_l2d_a4o_fc_manifest.tsv"))
# the records on disk
put_fit <- function(root, method, rate, fit_id, outside = 0L) {
  f <- kn_run2_out_file(root, list(kind = "fit", method = method, rate_id = rate, row_id = fit_id)); wrec(f, list(map = data.frame(k = UK), extra = list(map_outside_Rd = outside)))
  digest::digest(file = f, algo = "sha256")
}
put_fc <- function(root, method, rate, fc_id, rec, parent) wrec(kn_run2_out_file(root, list(kind = "forecast", method = method, rate_id = rate, row_id = fc_id)), rec, list(status = rec$run_status, `cmp:input_sha256:dataset` = parent, node = "nodeA"))
targets <- list()
for (i in seq_len(nrow(DS))) {
  d <- DS$dataset_id[i]; rate <- DS$rate_id[i]; tg <- mk_target(d); targets[[d]] <- tg
  for (a in strsplit(DS$arms[i], ";", fixed = TRUE)[[1L]]) {
    places <- ka4u_places(a, rate)
    for (m in c("K0", KA4U$forms, "Am", "Ad", "N", "T")) {
      p <- places[[m]]; ref <- m %in% c("N", "T"); fs <- ka4u_fit_slot(m)
      new_alfak <- d == "syn_a" && a == "oracle" && m == "Ad"
      froot <- if (m == "U2") L4 else if (m %in% KA4U$new_forms || new_alfak) L else R2
      if (d == "syn_b" && m == "U3") next                                     # a missing forecast record
      fid <- ""; fsha <- ""
      if (!ref) { fit <- ka4u_fit_of(d, a, rate, fs); fid <- fit$id; fsha <- put_fit(froot, fit$method, rate, fit$id) }
      beta <- if (m == "T") BETA[[rate]] else ka4u_beta_row(a, BETA[[rate]])
      rec <- mk_run(d, tg, p[["method"]], p[["variant"]], p[["arm"]], beta, fid, fsha, w = QL[[m]], tag = m)
      fc_id <- ka4u_fc_id(d, a, rate, m)
      put_fc(froot, p[["method"]], rate, fc_id, rec, paste0("PAR_", d))
      if (m %in% c("K0", "Am", "N")) { f <- file.path(froot, "scores", p[["method"]], rate, paste0(fc_id, "__score.rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(list(units = ka4u_units_of(rec, tg, ke4_target_horizons(tg)$scored)), f) }
    }
  }
  f <- ke4_target_file(R2, list(rate_id = rate, dataset_id = d)); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(tg, f)
}
env <- c("KN_L2D_TEST=1", "KN_L2D_TEST_SMALL=1", paste0("KN_RUN2_OUT=", R2), paste0("KN_L2D_A4_OUT=", L), paste0("KN_L2D_S4_ROOT=", L4), "KN_L2D_A4_UNITS_TAG=u1", "KN_L2D_A4_PROTOCOL=protocol_sha256_a4u_u1.txt")
r <- fresh(MS, "kn_l2d_a4_units_own.R", c("make-tasks", "--l2d-root", "results_hpc/l2d/l2d_a4own_20261224"), env)
ok(r$status == 0L && file.exists(file.path(TB, "tasks_l2d_a4o_units.tsv")), "make-tasks in a fresh process"); if (r$status != 0L) cat(r$out, "\n")
tab <- utils::read.delim(file.path(TB, "tasks_l2d_a4o_units.tsv"), colClasses = "character")
man <- utils::read.delim(file.path(TB, "tasks_l2d_a4o_units_manifest.tsv"), colClasses = "character")
ok(nrow(tab) == 4L && man$file[man$role == "tasks"] == "4" && man$sha256[man$role == "output"] == digest::digest(file = file.path(TB, "tasks_l2d_a4o_units.tsv"), algo = "sha256"), "the units table, with its sha256 and number of tasks in the manifest")
ok(fresh(MS, "kn_l2d_a4_units_own.R", c("make-tasks", "--l2d-root", "results_hpc/l2d/l2d_a4own_20261224"), env)$status == 1L, "made to fail: the table is never overwritten")
r <- fresh(MS, "kn_l2d_a4_units_own.R", c("results_hpc/l2d/l2d_a4own_20261224/tables/tasks_l2d_a4o_units.tsv", "1"), env)
ok(r$status == 1L && grepl("no task starts without it", r$out), "made to fail: no protocol file, no task")
files <- ka4u_code_files("units")
writeLines(paste0(vapply(file.path(MS, files), function(z) digest::digest(file = z, algo = "sha256"), ""), "  ", files), file.path(L, "protocol_sha256_a4u_u1.txt"))
task <- function(n, e = env) fresh(MS, "kn_l2d_a4_units_own.R", c("results_hpc/l2d/l2d_a4own_20261224/tables/tasks_l2d_a4o_units.tsv", as.character(n)), e)
ok(task(1L, c(env, paste0("KN_CODE_HASH=", strrep("0", 64L))))$status == 1L, "made to fail: a code hash that differs from the array's")
for (n in 1:4) { r <- task(n); ok(r$status == 0L, sprintf("units task %d in a fresh process", n)); if (r$status != 0L) cat(r$out, "\n") }
ok(grepl("EXISTS", task(1L)$out), "a task run again verifies and does nothing")
get_rec <- function(d) readRDS(ka4u_units_file(L, "u1", tab$rate_id[tab$dataset_id == d], ka4u_units_id(d)))
x <- get_rec("syn_a"); arms <- vapply(x$records, function(z) z$arm, "")
ok(identical(arms, c("default", "oracle")) && all(vapply(x$records, function(z) all(z$checks$usable) && all(z$checks$map_outside_Rd[!(z$checks$member %in% c("N", "T", "P"))] == 0L), NA)), "two arms; checks pass; map_outside_Rd read from the fit records")
ok(all(x$records[[1L]]$members$status == "ok") && grepl("l2d_a4own_20261224", "l2d_a4own_20261224") && any(grepl("record:Ad:oracle", names(x$inputs))), "every member scored; the inputs are recorded")
x <- get_rec("syn_b"); ok(all(x$records[[1L]]$members$status[x$records[[1L]]$members$member == "U3"] == "missing"), "a missing forecast record is a state, not an error")
ok(identical(vapply(get_rec("syn_c")$records, function(z) z$arm, ""), "both"), "r1: one record, arm both")
# the scorer on these records
wtab(mk_cells(), file.path(MS, "inputs", "cells.tsv"))
wtab(data.frame(dataset_id = "syn_b", arm = "oracle", method = "karst", variant = "F-L2d-U3", class = "input_missing"), file.path(MS, "inputs", "rows.tsv"))
r <- fresh(MS, "kn_l2d_a4_score.R", c("--out", "out1", "--units", "results_hpc/l2d/l2d_a4own_20261224,u1,results_hpc/l2d/l2d_a4own_20261224/tables/tasks_l2d_a4o_units.tsv", "--truth-cells", "inputs/cells.tsv",
                                      "--rows-file", "inputs/rows.tsv", "--n-boot2", "1000"), "KN_L2D_TEST=1")
ok(r$status == 0L, "the scorer reads the records the unit step wrote"); if (r$status != 0L) cat(r$out, "\n")
if (r$status == 0L) {
  ck <- readLines(file.path(MS, "out1", "checks.txt"))
  ok(any(grepl("item S .*PASS", ck)) && any(grepl("item D .*PASS", ck)), "item S (stored score files on disk) and item D pass")
  C <- utils::read.delim(file.path(MS, "out1", "a4_cells.tsv"), quote = "")
  ok(all(C$word[C$question == "B" & C$main_cell & C$reading == "main"] == "not read"), "too few bases: not read")
}
tg_f <- ke4_target_file(R2, list(rate_id = "lit1", dataset_id = "syn_a")); file.rename(tg_f, paste0(tg_f, ".keep"))
r <- fresh(MS, "kn_l2d_a4_units_own.R", c("results_hpc/l2d/l2d_a4own_20261224/tables/tasks_l2d_a4o_units.tsv", "1"), c(env[!grepl("UNITS_TAG|PROTOCOL", env)], "KN_L2D_A4_UNITS_TAG=u2", "KN_L2D_A4_PROTOCOL=protocol_sha256_a4u_u1.txt"))
ok(r$status == 3L || r$status == 1L, "made to fail: no target record and no completed reference: the task stops")
file.rename(paste0(tg_f, ".keep"), tg_f)
ok(task(1L, sub("l2d_a4own_20261224$", "l2d_s6_20261224", env))$status == 1L, "made to fail: a label of another stage")
ok(task(1L, c(env, "KN_SUPERSEDE=1"))$status == 1L, "made to fail: KN_SUPERSEDE")
x <- utils::read.delim(file.path(TB, "tasks_l2d_a4o_units.tsv"), colClasses = "character"); x$dataset_id[2L] <- "syn_sealed_dataset_id"; wtab(x, file.path(TB, "tasks_sealed.tsv"))
r <- fresh(MS, "kn_l2d_a4_units_own.R", c("results_hpc/l2d/l2d_a4own_20261224/tables/tasks_sealed.tsv", "2"), env)
ok(r$status == 5L, "a row that names a sealed id: the guard refuses (exit 5)")
}
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
