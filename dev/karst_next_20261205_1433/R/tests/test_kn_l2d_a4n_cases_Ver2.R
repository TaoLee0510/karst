# test_kn_l2d_a4n_cases_Ver2.R -- (L2D-A4n fix1: Ver2 of test_kn_l2d_a4n_cases.R, with the data sets without cells) part b of step 3.1 (line L2d, Amendment 4, L2D_A4_3.1b): the counts of the tables on a made-up frame of the real size, the start check case by case, the arm test, labels.
# A new test. In one process, on made-up data only; no fit, no forecast, no engine. Takes about a minute.
#   Rscript --vanilla R/tests/test_kn_l2d_a4n_cases_Ver2.R       (scratch: KN_A4N_TEST_SCRATCH, default results_local/l2d_a4n_fix_dev)
args_ <- commandArgs(FALSE)
study <- normalizePath(file.path(dirname(sub("^--file=", "", args_[grep("^--file=", args_)])), "..", ".."))
Sys.setenv(KN_STUDY = study); Sys.unsetenv(c("KN_L2D_TEST", "KN_L2D_TEST_SMALL", "KN_SUPERSEDE"))
scratch <- Sys.getenv("KN_A4N_TEST_SCRATCH", file.path(study, "results_local", "l2d_a4n_fix_dev"))   # L2D-A4n fix1
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_e2_lib.R", "kn_l2d_a4n_fc_lib.R", "kn_l2d_a4c_fc_checks_Ver2.R", "kn_l2d_s6_checks_Ver2.R", "kn_l2d_a4n_fit_tables_Ver2.R", "kn_l2d_a4n_checks_Ver2.R"))   # L2D-A4n fix1
  source(file.path(study, "R", f))
# the tests read only what they write: the split guard's table lookup must not be used
kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L; invisible(p) }
err <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
quiet <- function(expr) { utils::capture.output(v <- force(expr)); v }
said <- function(expr) { o <- utils::capture.output(v <- force(expr)); list(v = v, out = paste(o, collapse = "\n")) }

# ============================================================ 1: the counts on a frame of the real size =================================================================
cat("== 1. the tables on a made-up frame of 900 data sets ==\n")
levels_ <- c("str", "m0p50", "m0p25", "p0p00", "p0p25"); bases <- as.character(169101:169110)
g <- expand.grid(design = 1:9, event = c(FALSE, TRUE), level = levels_, base = bases, stringsAsFactors = FALSE)
cid <- sprintf("CPL-J3P4g-%s%s", g$level, ifelse(g$event, "-chr-x2", ""))
pid <- sprintf("syn__%s__S%s", cid, g$base)
ds <- data.frame(dataset_id = sprintf("%s__d%d", pid, g$design), population_id = pid, base_seed = g$base, condition_id = cid, set = "main", rate_id = "lit2", generator = "abm_karst",
                 design_id = sprintf("d%d", g$design), split = "development", cutoff_day = 100, n_tp = 2L, stage = ifelse(g$base %in% bases[1:2], "first", "main"),
                 group = ifelse(g$event, "cpl-chr", "cpl"), cpl_level_id = g$level, stringsAsFactors = FALSE)
pops <- data.frame(population_id = unique(pid), beta = unname(KR2$beta_levels[["lit2"]]), split = "development", stringsAsFactors = FALSE)
for (nm in setdiff(KR2$id_fields, names(ds))) ds[[nm]] <- "x"
frame <- quiet(kn_a4n_frame(ds, pops))
ok(nrow(frame) == 900L && sum(frame$stage == "first") == 180L && sum(frame$stage == "main") == 720L && length(unique(frame$base_seed)) == 10L, "900 data sets, 180 first and 720 main, 10 base seeds")
fits <- quiet(kn_a4n_fit_tables(frame)); modes <- quiet(kn_a4n_mode_tables(frame))
forms <- c("first_forms", "first_u1", "main_forms", "main_u1", "mainu4_forms"); alf <- c("first_alfak_dev", "first_alfak_main", "main_alfak_dev", "main_alfak_main")
ok(sum(vapply(fits[forms], nrow, 0L)) == 10800L && sum(vapply(fits[alf], nrow, 0L)) == 3600L, "10,800 form and 3,600 alfak fits")
all_fits <- do.call(rbind, fits)
key <- paste(all_fits$dataset_id, all_fits$arm, all_fits$method, all_fits$variant)
want <- c(as.vector(outer(paste(rep(frame$dataset_id, 2L), rep(c("default", "oracle"), each = 900L), "karst"), paste0("L2d-", c("U0", "U1", "U2", "U3", "U4a", "U4b")), paste)),
          as.vector(outer(paste(rep(frame$dataset_id, 2L), rep(c("default", "oracle"), each = 900L)), c("alfak-dev default", "alfak-main default"), paste)))
ok(!anyDuplicated(key) && !anyDuplicated(all_fits$row_id) && setequal(key, want), "first and main fits together are every data set, arm and member once: none twice, none missing")
ok(nrow(modes$table) + nrow(modes$refused) == 720L && all(modes$table$arm == "oracle") && !any(grepl("-chr-x2", modes$table$dataset_id)) && all(modes$table$dataset_id %in% frame$dataset_id[frame$stage == "first"]),
   sprintf("the extra starts: 720 = %d planned + %d refused, event-free data sets of slots 1 and 2, oracle arm", nrow(modes$table), nrow(modes$refused)))
fc <- lapply(stats::setNames(nm = names(KL2A4N$fc_counts)), function(n) quiet(kn_a4n_fc_table(frame, n)))
ok(identical(unname(vapply(fc, nrow, 0L)), unname(KL2A4N$fc_counts)) && identical(names(fc), names(KL2A4N$fc_counts)), "forecasts: T 900, N 1,800, forms 7,200 and 3,600, alfak 1,800 and 1,800")
ok(!anyDuplicated(unlist(lapply(fc, `[[`, "row_id"))) && all(unlist(lapply(fc[c("forms", "formsu4", "alfak_dev", "alfak_main")], `[[`, "fit_ids")) %in% all_fits$row_id), "no forecast twice; every forecast of a fit reads a planned fit")
e <- err(quiet(kn_a4n_frame(ds[-1L, ], pops))); ok(grepl("899, expected 900", e), "899 data sets: refused")
e <- err(quiet(kn_a4n_frame(transform(ds, stage = ifelse(seq_along(stage) == 1L, "main", stage)), pops))); ok(grepl("expected 180", e), "one data set moved from first to main: refused")

keep <- KL2DC; KL2DC$mode_u_gap <- NULL
ok(grepl("start-check values are not stage C's", err(quiet(kn_a4n_mode_tables(frame)))), "with another file's KL2DC in scope the extra starts are not planned: stop")
KL2DC <- keep

# ============================================================ 2: the arm test ============================================================================================
cat("== 2. the arm test ==\n")
for (n in c("forms", "alfak_dev", "N")) {
  x <- fc[[n]]; ok(err(kn_a4n_check_fc_table(x, n)) == "", paste(n, ": the unchanged table passes"))
  own <- x; i <- which(own$arm == "default")[1L]; own$beta_forecast[i] <- own$beta_own[i]
  ok(grepl("forecast rate is not the arm's", err(kn_a4n_check_fc_table(own, n))), paste(n, ": a default-arm row with the population's own rate stops"))
  dfl <- x; i <- which(dfl$arm == "oracle")[1L]; dfl$beta_forecast[i] <- KR2$beta_default
  ok(grepl("forecast rate is not the arm's", err(kn_a4n_check_fc_table(dfl, n))), paste(n, ": an oracle-arm row with 5e-5 stops"))
}
x <- fc$forms; i <- which(x$arm == "default")[1L]; x$beta_fit[i] <- x$beta_own[i]; ok(grepl("fit rate is not the arm's", err(kn_a4n_check_fc_table(x, "forms"))), "a default-arm row that names a fit of the own rate stops")

# ============================================================ 3: labels ==================================================================================================
cat("== 3. labels ==\n")
ok(err(kn_a4c_label_of_root("results_hpc/l2d/l2d_a4new_20261224")) == "", "the new label passes")
for (l in c("l2d_20261217b", "l2d_s3_20261218", "l2d_cpl_20261220", "l2d_a4cpl_20261223", "l2d_a4new_2026122")) {
  ok(nzchar(err(kn_a4c_label_of_root(file.path("results_hpc/l2d", l)))), paste("the label", l, "is refused as a root"))
  ok(grepl("refused", err(kn_a4c_write_ok(file.path(study, "results_hpc", "l2d", l, "tables")))), paste("a write below", l, "is refused"))
}
ok(grepl("refused", err(kn_a4c_write_ok(file.path(study, "results_hpc", "l2d", "l2d_a4new_20261224", "..", "l2d_cpl_20261220")))), "a path with `..` is refused")

# ============================================================ 4: the start check, the pure rules ========================================================================
cat("== 4. the start check: counts and verdicts ==\n")
mk <- function(level = "str", form = "U4a", n_lower = 0L, n_read = 18L, n_saddle = 0L, lower_in_saddle = 0L, refused = 0L, gap = 0.011) {
  d <- sprintf("d%02d", 1:18); saddle <- seq_len(18L) <= n_saddle
  low <- logical(18L); ins <- which(saddle)[seq_len(lower_in_saddle)]; out <- which(!saddle)[seq_len(n_lower - lower_in_saddle)]; low[c(ins, out)] <- TRUE
  unread <- rev(seq_len(18L))[seq_len(18L - n_read)]
  tab <- do.call(rbind, lapply(1:18, function(i) do.call(rbind, lapply(0:4, function(k) data.frame(dataset_id = d[i], level_id = level, form = form, k = k, variant = paste0("v", k),
    J = if (k == 0L) { if (i %in% unread) NA_real_ else 10 } else if (k == 1L && low[i]) 10 - gap else 10, status = "ok", refused_start = k == 4L && i <= refused, structure_ok = TRUE, stringsAsFactors = FALSE)))))
  list(tab = tab, std = data.frame(dataset_id = d, saddle_stay = saddle, stringsAsFactors = FALSE))
}
word <- function(m) { r <- kn_a4n_modes_reading(m$tab, m$std); cn <- r$counts; list(cn = cn, word = kn_a4n_verdict_word(cn[1L, ])) }
x <- word(mk(n_lower = 5L)); ok(x$cn$c_F == 5L && x$word == "ok", "U4a: a lower start in 5 of 18 is no miss")
x <- word(mk(n_lower = 6L)); ok(x$cn$c_F == 6L && x$cn$miss_lower && grepl("NOTICE .lower start in 6 of 18", x$word), "U4a: a lower start in 6 of 18 is a notice")
x <- word(mk(form = "U4b", n_lower = 5L)); ok(x$word == "ok", "U4b: 5 of 18 is no miss")
x <- word(mk(form = "U4b", n_lower = 6L)); ok(x$cn$miss_lower && grepl("NOTICE", x$word), "U4b: 6 of 18 is a notice")
x <- word(mk(n_lower = 6L, gap = 0.0099)); ok(x$cn$c_F == 0L && x$word == "ok", "a start lower by 0.0099 is not `lower` (more than 0.01)")
x <- word(mk(n_read = 15L)); ok(x$cn$n_reading == 15L && x$word == "ok", "15 readable of 18 is no miss")
x <- word(mk(n_read = 14L)); ok(x$cn$miss_readings && grepl("14 readings of 18", x$word), "14 readable of 18 is a notice")
x <- word(mk(n_saddle = 5L)); ok(!x$cn$miss_saddle && x$word == "ok", "case (iii): the saddle kept in 5 of 18 is no miss")
x <- word(mk(n_saddle = 6L)); ok(x$cn$miss_saddle && grepl("saddle kept in 6 of 18", x$word), "case (iii): the saddle kept in 6 of 18 is a notice")
x <- word(mk(form = "U4b", n_saddle = 6L)); ok(!x$cn$miss_saddle, "case (iii) does not apply to U4b")
x <- word(mk(n_saddle = 5L, n_lower = 8L, lower_in_saddle = 3L)); ok(x$cn$c_F == 8L && x$cn$c_outside_saddle == 5L && x$cn$c_by_prior_shape == 3L && x$word == "ok", "U4a counts the lower starts outside the saddle (5); those by the prior's shape (3) are counted apart")
x <- word(mk(refused = 4L)); ok(x$cn$n_refused_starts == 4L && x$word == "ok", "refused starts are counted and are not misses")

# ============================================================ 5: the start check on records =============================================================================
cat("== 5. the start check on stored records ==\n")
Sys.setenv(KN_L2D_TEST = "1", KN_L2D_TEST_SMALL = "1")        # the made-up counts are not 90 event-free data sets
root <- file.path(scratch, "cases", "results_hpc", "l2d", "l2d_a4new_20990101"); unlink(file.path(scratch, "cases"), recursive = TRUE)
dir.create(file.path(root, "tables"), recursive = TRUE)
fr <- frame[frame$stage == "first" & frame$group == "cpl" & frame$base_seed == bases[1L], ]                 # 45: nine data sets per level
fr <- rbind(fr, frame[frame$stage == "first" & frame$group == "cpl" & frame$base_seed == bases[2L], ])      # 90: eighteen per level
utils::write.table(ds, file.path(root, "tables", "l2d_a4n_datasets.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
list_dead <- function(ids) utils::write.table(kn_a4n_unusable_table(frame[frame$dataset_id %in% ids, , drop = FALSE]), file.path(root, "tables", "l2d_a4n_unusable.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)   # L2D-A4n fix1
list_dead(character(0))                                                                                                                   # L2D-A4n fix1
refused_of <- function(d, fm) kn_l2d_mode_refused_start(d, fm, "cpl")
rec_file <- function(d, fm, k) kn_l2d_record_file(root, "lit2", kn_l2d_fit_id(d, "oracle", if (k == 0L) paste0("L2d-", fm) else sprintf("L2d-%s-m%d", fm, k)))
put <- function(d, fm, k, J = 10, status = "ok") {
  f <- rec_file(d, fm, k); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  saveRDS(list(status = status, extra = list(l2d = list(objective = J, structure_ok = TRUE, scale_dosage = 0.3, scale_step = 0.2))), f); writeLines("item\tvalue\nstatus\tok", paste0(f, ".run.tsv")) }
n_ref <- 0L
for (d in fr$dataset_id) for (fm in c("U4a", "U4b")) for (k in 0:4) if (!(k == 4L && refused_of(d, fm))) put(d, fm, k) else n_ref <- n_ref + 1L
run <- function() { Sys.sleep(1.05); r <- said(kn_a4n_start_check(root)); a <- kn_a4n_attempts(file.path(root, "tables", "l2d_a4n_start_check")); r$dir <- a[length(a)]; r$txt <- readLines(file.path(r$dir, "start_check.txt")); r }
r <- run(); ok(r$v == 0L && tail(r$txt, 1L) == "OK: no miss" && sum(grepl("planned 18, readable 18", r$txt)) == 10L, sprintf("all starts equal: exit 0, ten lines of 18, OK (%d refused starts listed)", n_ref))
ok(any(grepl(sprintf("%d refused; standard fits 180 expected, 180 read", n_ref), r$txt)), "the first line states expected and read")
lv1 <- fr$dataset_id[fr$level == "str"]
for (d in lv1[1:6]) put(d, "U4b", 1L, J = 9.9)
r <- run(); ok(r$v == 0L && grepl("^NOTICE", tail(r$txt, 1L)) && any(grepl("^U4b str: planned 18, readable 18, lower 6 .*NOTICE", r$txt)), "U4b str lower in 6 of 18: notice, exit 0")
ok(length(kn_a4n_attempts(file.path(root, "tables", "l2d_a4n_start_check"))) == 2L, "the second attempt stands beside the first")
for (d in lv1[1:6]) put(d, "U4b", 1L)
away <- rec_file(lv1[1L], "U4a", 2L); file.rename(away, paste0(away, ".away"))
r <- run(); ok(r$v == 1L && tail(r$txt, 1L) == "FAILED" && any(grepl("missing or unclassified", r$txt)), "one start away, not classified: exit 1")
dir.create(file.path(root, "failed"), showWarnings = FALSE)
utils::write.table(data.frame(row_id = kn_l2d_fit_id(lv1[1L], "oracle", "L2d-U4a-m2"), class = kn_a4c_final[1L]), file.path(root, "failed", "tasks_l2d_a4n_fit_modes_forms__20261224T000000__fit_rows.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
r <- run(); ok(r$v == 0L && !any(grepl("^STOP", r$txt)), "the same start as a final failure of the newest classification: counted as failed, exit 0")
file.rename(paste0(away, ".away"), away); unlink(file.path(root, "failed"), recursive = TRUE)
away <- rec_file(lv1[2L], "U4a", 0L); file.rename(away, paste0(away, ".away"))
r <- run(); ok(r$v == 1L && any(grepl("missing or unclassified", r$txt)), "a data set without its standard fit: exit 1")
file.rename(paste0(away, ".away"), away)
all_files <- list.files(file.path(root, "fits"), recursive = TRUE, full.names = TRUE)
move <- function(f) stopifnot(all(file.rename(f, paste0(f, ".away")))); back <- function(f) stopifnot(all(file.rename(paste0(f, ".away"), f)))
move(all_files); r <- run(); ok(r$v == 1L, "all records away: exit 1"); back(all_files)
f4 <- all_files[grepl("U4b", basename(all_files))]; move(f4); r <- run(); ok(r$v == 1L, "one form's records away: exit 1"); back(f4)
r <- run(); ok(r$v == 0L && tail(r$txt, 1L) == "OK: no miss", "everything back: exit 0 again, the newest attempt counts")
d_ref <- fr$dataset_id[vapply(fr$dataset_id, refused_of, NA, fm = "U4a")]
if (length(d_ref)) { put(d_ref[1L], "U4a", 4L); r <- run(); ok(r$v == 1L && any(grepl("refused start\\(s\\) have a record", r$txt)), "a refused start with a record: exit 1") } else cat("NOTE no refused U4a start among these ids\n")

# ============================================================ 6: fix round 1: the data sets without cells and the counts of the starts ====================================
cat("== 6. data sets without cells; the counts of the starts (fix round 1) ==\n")
if (length(d_ref)) unlink(paste0(rec_file(d_ref[1L], "U4a", 4L), c("", ".run.tsv")))     # section 5's last case: the record of a refused start goes
ok(identical(readLines(file.path(root, "tables", "l2d_a4n_unusable.tsv")), paste(c("dataset_id", "population_id", "condition_id", "level", "event", "stage", "group", "cause"), collapse = "\t")), "a list without data sets is a header only")
ok(identical(kn_a4n_unusable_ids(root), character(0)), "and reads as no data set")
dc <- kn_a4n_dead_count(c(TRUE, TRUE, FALSE, FALSE), c(TRUE, FALSE, TRUE, TRUE), c(TRUE, FALSE, FALSE, FALSE)); ok(dc$expected == 2L && dc$found == 1L && dc$without_record == 1L && dc$wrong == 0L, "expected 2, found 1, 1 without a record, none wrong")
ok(kn_a4n_dead_count(c(TRUE, FALSE), c(TRUE, TRUE), c(FALSE, FALSE))$wrong == 1L && kn_a4n_dead_count(c(FALSE, FALSE), c(TRUE, TRUE), c(TRUE, FALSE))$wrong == 1L, "a listed data set that says something else, and the outcome on an unlisted one: wrong")
counts_of <- function(r) utils::read.delim(file.path(r$dir, "start_counts.tsv"), stringsAsFactors = FALSE)
r <- run(); cn <- counts_of(r)
ok(r$v == 0L && nrow(cn) == 10L && all(cn$n_datasets == 18L) && sum(cn$planned) == 720L - n_ref && all(cn$compared == cn$planned) && all(cn$not_lower == cn$planned) && all(cn$not_compared == 0L), "no change: every planned start is compared and not lower, ten lines")
ok(any(grepl("data sets without cells on a training day among the 90: 0$", r$txt)), "the check says 0 data sets without cells")
d <- lv1[3L]; list_dead(d)
r <- run(); ok(r$v == 1L && any(grepl("start\\(s\\) of a data set without cells on a training day have a value", r$txt)), "a listed data set whose starts have values: stop")
for (fm in c("U4a", "U4b")) for (k in 0:4) if (!(k == 4L && refused_of(d, fm))) put(d, fm, k, J = NA_real_, status = "error")
r <- run(); cn <- counts_of(r); z <- cn[cn$level_id == "str", ]
ok(r$v == 0L && all(z$n_datasets_unusable == 1L) && all(z$final_or_error == z$final_or_error_unusable) && all(z$final_or_error > 0L) && all(z$compared == z$planned - z$final_or_error) && all(z$lower + z$not_lower == z$compared),
   "a data set without cells: its starts are recorded errors, counted apart, not compared and never `not lower`")
ok(all(grepl("readable 17", grep("^U4[ab] str: planned", r$txt, value = TRUE))) && any(grepl(paste0("among the 90: 1 (not readable): ", d), r$txt, fixed = TRUE)), "it is not readable by the rule, and the check names it")
ok(sum(grepl("^U4[ab] [a-z0-9]+: data sets 18 ", r$txt)) == 10L, "one line of counts per form and level")
unlink(file.path(root, "tables", "l2d_a4n_unusable.tsv")); e <- err(quiet(kn_a4n_start_check(root))); ok(grepl("list of data sets without cells on a training day is missing", e), "the list away: stop (it is not the same as a list without rows)")
list_dead(character(0))
# every data set of a level without cells: their recorded outcome, a notice, no stop; the same records without the list: the check compared nothing
for (x in lv1) for (fm in c("U4a", "U4b")) for (k in 0:4) if (!(k == 4L && refused_of(x, fm))) put(x, fm, k, J = NA_real_, status = "error")
r <- run(); ok(r$v == 1L && sum(grepl("no extra start could be compared with the standard start", r$txt)) == 2L, "no start value in a whole level with cells: the check compared nothing (both forms), exit 1")
list_dead(lv1)
r <- run(); ok(r$v == 0L && !any(grepl("^STOP", r$txt)) && grepl("^NOTICE", tail(r$txt, 1L)) && any(grepl("^U4a str: planned 18, readable 0, .*NOTICE", r$txt)), "the same level listed as without cells: no stop, a notice of 0 readings")
list_dead(character(0))
for (x in lv1) for (fm in c("U4a", "U4b")) for (k in 0:4) if (!(k == 4L && refused_of(x, fm))) put(x, fm, k)
r <- run(); ok(r$v == 0L && tail(r$txt, 1L) == "OK: no miss", "everything back: OK")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails > 0L) 1L else 0L)
