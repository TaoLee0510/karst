# test_kn_l2d_a4o_fix1.R -- one test for each of the findings M1, M2, S1 (in the shell test), S2, S3, S4 and S6 of log/L2D_A4_1.3a.md (line L2d, amendment 4, step 1.2 part a), on a copy of the
# synthetic mirror left by R/tests/test_kn_l2d_a4o_fc_Ver2.R (run the fits and the fc test first). L2D-A4o fix1
#   Rscript R/tests/test_kn_l2d_a4o_fix1.R                             the second version: every check passes
#   KN_L2D_A4O_SUF=v1 Rscript R/tests/test_kn_l2d_a4o_fix1.R           the first version's scripts: the checks of the findings must fail
a_ <- commandArgs(FALSE)
source(file.path(dirname(normalizePath(sub("^--file=", "", a_[grep("^--file=", a_)]))), "kn_l2d_a4o_test_mirror.R"))
SUF <- if (identical(Sys.getenv("KN_L2D_A4O_SUF"), "v1")) "" else "_Ver2"
scr <- function(stem) paste0(stem, SUF, ".R")
cat("version under test:", if (nzchar(SUF)) "second" else "first", "\n")

base <- Sys.getenv("KN_L2D_A4O_TEST_SCRATCH", file.path(study, "results_local", "l2d_a4o_dev"))
src <- file.path(base, "t_fc")
if (!file.exists(file.path(src, "results_hpc", "l2d", LAB, "tables", "tasks_l2d_a4o_fc_first.tsv"))) { cat("FAIL run R/tests/test_kn_l2d_a4o_fc_Ver2.R first\n"); quit(status = 1L) }
ms <- file.path(base, paste0("t_fix1", SUF)); unlink(ms, recursive = TRUE); dir.create(ms); invisible(file.copy(list.files(src, full.names = TRUE), ms, recursive = TRUE)); ms <- normalizePath(ms)
invisible(file.copy(list.files(file.path(study, "R"), pattern = "\\.(R|patch)$", full.names = TRUE), file.path(ms, "R"), overwrite = TRUE))
root <- file.path("results_hpc", "l2d", LAB); aroot <- file.path(ms, root); tabs <- file.path(root, "tables"); atabs <- file.path(ms, tabs)
run2 <- file.path(ms, "results", "run2"); s3 <- file.path("results_hpc", "l2d", "l2d_s3_20261218"); s6 <- file.path("results_hpc", "l2d", "l2d_s6_20261220")
small <- c("KN_L2D_TEST=1", "KN_L2D_TEST_SMALL=1"); form <- form_lib(ms)
# what the fc test left behind that is not part of the label's arrays
unlink(file.path(atabs, list.files(atabs, "^l2d_a4o_(fc_perfc|fc_compare|fc_rerun_rows|carry|fc_probe)|^tasks_l2d_a4o_fc_(alfak|rerun)")))
unlink(file.path(aroot, c("failed", "rerun")), recursive = TRUE)

set_run <- function(f, item, value) { x <- read_tsv(paste0(f, ".run.tsv")); x$value[x$item == item] <- value; kn_run2_write_tsv_plain(x, paste0(f, ".run.tsv")) }
run_value <- function(f, item) { x <- read_tsv(paste0(f, ".run.tsv")); x$value[x$item == item][1L] }
edit_rec <- function(f, fn) { x <- fn(readRDS(f)); saveRDS(x, f); set_run(f, "result_sha256", sha(f)); invisible(x) }
# evaluate `code` and put the files (records and their run records) back afterwards
keeping <- function(files, code) {
  all_ <- c(files, paste0(files, ".run.tsv")); all_ <- all_[file.exists(all_)]; keep <- paste0(all_, ".keep")
  invisible(file.copy(all_, keep, overwrite = TRUE)); on.exit({ invisible(file.copy(keep, all_, overwrite = TRUE)); unlink(keep) })
  code
}
# a fit record changed, and the forecast that names it follows (identity (a) still holds)
edit_fit <- function(fit, fc, fn) { edit_rec(fit, fn); if (length(fc)) edit_rec(fc, function(z) { z$fit_ids$sha256 <- sha(fit); z }) }
tf <- read_tsv(file.path(atabs, "tasks_l2d_a4o_fc_first.tsv")); tr <- read_tsv(file.path(atabs, "tasks_l2d_a4o_fc_rest.tsv"))
rec_file <- function(r, b) kn_run2_out_file(b, r)
ffiles <- vapply(seq_len(nrow(tf)), function(i) rec_file(tf[i, ], aroot), "")
fit_of <- function(t, i, b = aroot) kn_run2_out_file(b, list(kind = "fit", method = "karst", rate_id = t$rate_id[i], row_id = t$fit_ids[i]))
k0_of <- function(t, i) kn_run2_out_file(run2, list(kind = "forecast", method = "karst", rate_id = t$rate_id[i], row_id = kn_run2_fc_id(t$dataset_id[i], "karst", t$arm[i], "none")))
j <- which(tf$variant == "F-L2d-U3" & tf$dataset_id == "syn_ds_a")[1L]
chk <- function(mode, extra = character(), env = small) run_r(ms, scr("kn_l2d_a4o_fc_checks"), c(mode, "--l2d-root", root, "--run2-root", run2, extra), env = env, libs = form)
perfc_tab <- file.path(atabs, "l2d_a4o_fc_perfc.tsv")
pc <- function() { unlink(perfc_tab); chk("perfc") }
counts <- function() { f <- file.path(atabs, "l2d_a4o_fc_perfc_counts.tsv"); if (file.exists(f)) read_tsv(f) else data.frame() }

cat("== M1. the per-forecast checks cannot pass with nothing, or less than planned, compared\n")
r <- pc()
ok(r$status == 0L && file.exists(perfc_tab), paste("M1.0 as planned: passes", if (r$status) show_tail(r, 900L) else ""))
cn <- if (file.exists(file.path(atabs, "l2d_a4o_fc_perfc_counts.tsv"))) counts() else NULL
ok(!is.null(cn) && all(c("n_planned", "a_evaluated", "b_evaluated", "c_evaluated") %in% names(cn)) && sum(as.integer(cn$n_planned)) == 36L && all(as.integer(cn$b_evaluated) >= 1L), "M1.1 per form the rows with (a), (b), (c) evaluated against the rows planned")
k0s <- unique(c(vapply(seq_len(nrow(tf)), function(i) k0_of(tf, i), ""), vapply(seq_len(nrow(tr)), function(i) k0_of(tr, i), "")))
k0s <- k0s[file.exists(k0s)]; invisible(file.rename(k0s, paste0(k0s, ".gone")))
r <- pc(); ok(r$status == 1L && !file.exists(perfc_tab), "M1.2 the default forecasts moved away: fails, and the table of the label is not taken")
invisible(file.rename(paste0(k0s, ".gone"), k0s))
moved <- ffiles[file.exists(ffiles)]; invisible(file.rename(moved, paste0(moved, ".gone")))
r <- pc(); ok(r$status == 1L && !file.exists(perfc_tab), "M1.3 the new forecasts moved away and no classification: fails")
invisible(file.rename(paste0(moved, ".gone"), moved))
# one row without a forecast, named by the classification of its table: a final failure passes, a pending one does not
jobs <- file.path(tabs, "jobs.txt"); states <- file.path(tabs, "states.txt")
classify1 <- function(state, code) { s <- rep("COMPLETED", nrow(tf)); e <- rep("0:0", nrow(tf)); s[as.integer(tf$task[j])] <- state; e[as.integer(tf$task[j])] <- code
  writeLines(sprintf("800_%d|%s|8G|%s", seq_len(nrow(tf)), s, e), file.path(ms, states)); writeLines("800\t0\t1", file.path(ms, jobs))
  Sys.sleep(1.1); chk("classify", c("--tasks", file.path(tabs, "tasks_l2d_a4o_fc_first.tsv"), "--states", states, "--jobs", jobs)) }
keeping(ffiles[j], { unlink(c(ffiles[j], paste0(ffiles[j], ".run.tsv")))
  classify1("FAILED", "1:0"); r <- pc(); ok(r$status == 0L, paste("M1.4 a row without a forecast that the classification names as a final failure passes", if (r$status) show_tail(r, 900L) else ""))
  classify1("OUT_OF_MEMORY", "0:125"); r <- pc(); ok(r$status == 1L, "M1.5 the same row while it is pending (out of memory below the top tier) fails") })
unlink(file.path(aroot, "failed"), recursive = TRUE)
drop_map <- function(status) function(z) { z$map <- NULL; z$engine <- NULL; z$x0 <- NULL; z$status <- stats::setNames(rep(status, length(z$status)), names(z$status)); z }
keeping(ffiles[j], { edit_rec(ffiles[j], drop_map("no start cell on the map")); r <- pc()
  ok(r$status == 1L && grepl("S-A4-6", r$out), "M1.6 a U3 forecast without a map where the default has one, and no error of its fit: stops") })
keeping(c(ffiles[j], fit_of(tf, j)), { edit_rec(ffiles[j], drop_map("fit failed: made up")); set_run(fit_of(tf, j), "status", "error"); r <- pc()
  ok(r$status == 0L, paste("M1.7 the same when the fit of that forecast recorded an error: reported, passes", if (r$status) show_tail(r, 900L) else "")) })
keeping(ffiles[j], { edit_rec(ffiles[j], drop_map("engine error caught and recorded: made up")); r <- pc()
  ok(r$status == 0L && sum(as.integer(counts()$one_sided_engine_error)) == 1L, "M1.8 a caught engine error in one member is counted and left to the 5% rule") })
keeping(c(ffiles[j], fit_of(tf, j)), { edit_fit(fit_of(tf, j), ffiles[j], function(z) { z$extra$map_outside_Rd <- NULL; z }); r <- pc()
  ok(r$status == 1L && grepl("map_outside_Rd", r$out), "M1.9 a completed fit with a map and no map_outside_Rd: stops") })

cat("== M2. the comparison with the stored forecasts\n")
here_node <- run_value(ffiles[j], "node")
kinds <- file.path(tabs, "kinds_fix.tsv")
kn_run2_write_tsv_plain(data.frame(node = c(here_node, "nodeOther"), kind = c("K1", "K2")), file.path(ms, kinds))
cmpf <- file.path(atabs, "l2d_a4o_fc_compare.tsv")
cmp <- function() { unlink(cmpf); chk("compare", c("--s6-root", s6, "--node-kinds", kinds)) }
sfile <- rec_file(tf[j, ], file.path(ms, s6))
r <- cmp(); ok(r$status == 0L && file.exists(cmpf) && grepl("F-L2d-U3: 3 planned: equal 3", r$out), paste("M2.0 complete: passes, with the three counts per form", if (r$status) show_tail(r, 900L) else ""))
invisible(file.rename(sfile, paste0(sfile, ".gone")))
r <- cmp(); ok(r$status == 1L && !file.exists(cmpf), "M2.1 one stored forecast missing: fails, and the table of the label is not taken")
r <- chk("nodes", c("--s6-root", s6)); ok(r$status == 1L, "M2.2 the node list with a stored record missing fails")
invisible(file.rename(paste0(sfile, ".gone"), sfile))
sfit <- fit_of(tf, j, file.path(ms, s6))
keeping(c(ffiles[j], sfile, fit_of(tf, j), sfit), {
  for (f in c(fit_of(tf, j), sfit)) edit_rec(f, function(z) { z$map <- NULL; z })
  for (f in c(ffiles[j], sfile)) edit_rec(f, drop_map("fit has no map: made up"))
  r <- cmp(); ok(r$status == 0L && all(read_tsv(cmpf)$outcome == "equal"), paste("M2.3 the same recorded outcome in both (no map, no start cell) is compared on its fields and counts as equal", if (r$status) show_tail(r, 900L) else "")) })

cat("== S2. the engine-error share\n")
Sys.setenv(KN_STUDY = study)
for (z in c("kn_e2_lib.R", "kn_l2d_a4o_fc_lib.R", "kn_l1e_fc_lib.R")) source(file.path(study, "R", z))
ck <- new.env(); sys.source(file.path(study, "R", scr("kn_l2d_a4o_fc_checks")), envir = ck)
rows <- data.frame(method = "karst", variant = "F-L2d-U1", row_id = c("x1", "x2"), stringsAsFactors = FALSE); cls <- data.frame(class = c("ok", "ok"), stringsAsFactors = FALSE)
sh <- function(m, d) tryCatch(ck$kl2f_shares("first", rows, cls, m, d), error = function(e) e)
ok(!inherits(sh(c("", ""), c("", "")), "error") && !sh(c("", ""), c("", ""))$stop_S_A4_6, "S2.0 with both messages: no stop")
ok(inherits(sh(c("", ""), c("", NA)), "error"), "S2.1 a completed row without its default's message is an error")
e <- "engine error caught and recorded: made up"
z <- sh(c("", ""), c(e, e)); ok(!inherits(z, "error") && isTRUE(z$stop_S_A4_6), "S2.2 completed rows and none in the denominator: not evaluable, stops")

cat("== S3. the classification of a fit table\n")
first_fit <- file.path(tabs, "tasks_l2d_a4o_first.tsv"); ff <- read_tsv(file.path(ms, first_fit))
writeLines(sprintf("900_%d|COMPLETED|16G|0:0", seq_len(nrow(ff))), file.path(ms, states)); writeLines("900\t0\t1", file.path(ms, jobs))
fcl <- function() { Sys.sleep(1.1); run_r(ms, scr("kn_l2d_a4o_checks"), c("classify", "--l2d-root", root, "--tasks", first_fit, "--states", states, "--jobs", jobs), libs = form) }
r <- fcl(); ok(r$status == 0L, paste("S3.0 as fitted: passes", if (r$status) show_tail(r) else ""))
g <- kn_run2_out_file(aroot, ff[1L, ])
keeping(g, { edit_rec(g, function(z) { z$extra$map_outside_Rd <- NULL; z }); r <- fcl()
  ok(r$status == 1L && grepl("S-A4-6", r$out), "S3.1 an ok fit with a map and no map_outside_Rd stops") })

cat("== S4. the probe\n")
pt_f <- file.path(tabs, "tasks_l2d_a4o_fc_probe.tsv"); pt <- read_tsv(file.path(ms, pt_f))
writeLines(sprintf("700_%d|COMPLETED|8G|0:0", seq_len(nrow(pt))), file.path(ms, states)); writeLines("700\t0\t1", file.path(ms, jobs))
probe_out <- file.path(atabs, "l2d_a4o_fc_probe.tsv")
pchk <- function(env = small) { unlink(probe_out); chk("probe", c("--tasks", pt_f, "--states", states, "--jobs", jobs), env = env) }
r <- pchk(); ok(r$status == 0L, paste("S4.0 as run: the probe passes", if (r$status) show_tail(r, 900L) else ""))
pfile <- rec_file(pt[1L, ], aroot); no_engine <- function(z) { z$engine <- NULL; z$x0 <- NULL; z }
keeping(c(pfile, k0_of(pt, 1L)), { edit_rec(pfile, no_engine); edit_rec(k0_of(pt, 1L), no_engine); r <- pchk()
  ok(r$status == 1L && grepl("check \\(b\\)", r$out), "S4.1 no engine in the probe row and in its default: check (b) not evaluated, the probe does not pass") })
r <- pchk(env = character()); ok(r$status == 1L && grepl("probe table has", r$out) && !file.exists(probe_out), "S4.2 the probe check asks for one row per form and kind of cell (140)")
mk <- function(env = small) { unlink(file.path(ms, pt_f)); run_r(ms, scr("kn_l2d_a4o_fc_make_tasks"), c("probe", "--l2d-root", root, "--run2-root", run2), env = env, libs = form) }
pkeep <- file.path(ms, pt_f); invisible(file.copy(pkeep, paste0(pkeep, ".keep")))
r <- mk(env = character()); ok(r$status == 1L && !file.exists(pkeep), "S4.3 making the probe asks for all 35 kinds of cell of every form")
keeping(k0s, { for (f in k0s) edit_rec(f, function(z) { z$engine <- NULL; z }); r <- mk()
  ok(r$status == 1L && grepl("no eligible probe row", r$out), "S4.4 a row whose default forecast has no engine is not eligible") })
invisible(file.rename(paste0(pkeep, ".keep"), pkeep))

cat("== S6. the carry-over\n")
nodes <- unique(c(here_node, vapply(seq_len(nrow(ff)), function(i) run_value(kn_run2_out_file(aroot, ff[i, ]), "node"), "")))
kn_run2_write_tsv_plain(data.frame(node = nodes, kind = "K1"), file.path(ms, kinds))
carry <- function(env = small) { unlink(file.path(atabs, "l2d_a4o_carryover.tsv")); run_r(ms, scr("kn_l2d_a4o_checks"), c("carryover", "--l2d-root", root, "--s3-root", s3, "--s6-root", s6, "--node-kinds", kinds), env = env, libs = form) }
r <- carry(); ok(r$status == 0L && grepl("12 of 12 fits pass", r$out), paste("S6.0 as stored: every fit passes", if (r$status) show_tail(r, 900L) else ""))
i3 <- which(ff$variant == "L2d-U3")[1L]; nf <- kn_run2_out_file(aroot, ff[i3, ]); of <- kn_run2_out_file(file.path(ms, s6), ff[i3, ])
keeping(c(nf, of), { for (f in c(nf, of)) edit_rec(f, function(z) { z$extra$l2d$reference <- NULL; z }); r <- carry()
  ok(r$status == 1L && grepl("absent: reference", r$out), "S6.1 a required field absent in both records fails") })
as_error <- function(msg) function(z) { z$status <- "error"; z$message <- msg; z$map_status <- "none (fit error)"; z["map"] <- list(NULL); z["domain"] <- list(NULL); z["prediction"] <- list(NULL); z }
keeping(c(nf, of), { edit_rec(nf, as_error("made up A")); edit_rec(of, as_error("made up A")); r <- carry()
  ok(r$status == 0L, paste("S6.2 two records with the same recorded error pass", if (r$status) show_tail(r, 900L) else "")) })
keeping(c(nf, of), { edit_rec(nf, as_error("made up A")); edit_rec(of, as_error("made up B")); r <- carry()
  ok(r$status == 1L && grepl("message", r$out), "S6.3 two records with different errors fail") })
r <- carry(env = character()); ok(r$status == 1L && grepl("2304", r$out), "S6.4 without the test switch the first table must have 2,304 rows, 576 per form")
done_tests()
